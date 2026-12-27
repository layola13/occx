(* Request-user-input overlay decision state (tui support
   round seven line B, 2026-12-27).  Mirrors upstream
   bottom_pane/request_user_input semantics: FIFO request
   queue, interrupt discards queued prompts, auto-resolution
   hidden grace then visible countdown (60s + 60s), snooze on
   interaction, commit rules for options/freeform/notes, and
   long-question paging.  Fail-open first: uncommitted drafts
   and highlighted-but-uncommitted options never submit as
   answers, esc/interrupt drops committed answers and queued
   requests, expiry emits an empty answer only, and a stale
   resolved request never emits an event.  Live bottom pane
   does not yet delegate to this module (live-wired 0). *)

let hidden_grace_secs = 60
let visible_countdown_secs = 60

type timing =
  | Disabled
  | Hidden_grace of int (* remaining secs *)
  | Visible_countdown of int
  | Expired

let timing ~enabled ~snoozed ~elapsed_secs =
  if (not enabled) || snoozed then Disabled
  else if elapsed_secs < hidden_grace_secs then
    Hidden_grace (hidden_grace_secs - elapsed_secs)
  else if elapsed_secs < hidden_grace_secs + visible_countdown_secs
  then
    Visible_countdown
      (hidden_grace_secs + visible_countdown_secs - elapsed_secs)
  else Expired

let next_frame_delay t =
  match t with
  | Disabled | Expired -> None
  | Hidden_grace r -> Some r
  | Visible_countdown _ -> Some 1

let countdown_text t =
  match t with
  | Visible_countdown r ->
      Some (Printf.sprintf "auto-resolves in %dm %02ds" (r / 60) (r mod 60))
  | Disabled | Hidden_grace _ | Expired -> None

let countdown_is_red t =
  match t with Visible_countdown _ -> true | _ -> false

(* Queue: current request plus FIFO of queued request ids. *)
type queue = { current : string option; queued : string list }

let enqueue q id =
  match q.current with
  | None -> { current = Some id; queued = q.queued }
  | Some _ -> { q with queued = q.queued @ [ id ] }

(* Submitting or expiring the current request advances FIFO;
   the next request starts unsnoozed with a fresh timer. *)
let advance q =
  match q.queued with
  | [] -> ({ current = None; queued = [] }, None)
  | next :: rest -> ({ current = Some next; queued = rest }, Some next)

type event = Answer of string * string list | Interrupt | No_event

(* Esc/interrupt: done, queued discarded, interrupt only,
   committed answers dropped. *)
let interrupt _q = ({ current = None; queued = [] }, Interrupt)

(* A resolved (stale) request: removing the current advances
   to the next same-turn prompt without emitting; removing a
   queued one removes only it; unknown ids change nothing. *)
let dismiss_resolved q id =
  if q.current = Some id then
    let q', _ = advance q in
    (q', true, No_event)
  else if List.mem id q.queued then
    ({ q with queued = List.filter (fun x -> x <> id) q.queued },
     true, No_event)
  else (q, false, No_event)

(* Nonblocking question over a picker: it only takes over
   after typing pauses; expiry answers empty and the picker
   underneath stays open.  Paste capture does not block the
   timeout and the composer draft is preserved. *)
let nonblocking_takes_over ~typing_paused = typing_paused

let expiry_answer = []

(* Answer commit state for one question. *)
type answer = {
  selected : int option;
  committed : bool;
  draft : string;
  is_freeform : bool;
  options : string list;
  is_other : bool;
}

let unanswered_count answers =
  List.fold_left
    (fun acc a -> if a.committed then acc else acc + 1)
    0 answers

(* What submit emits for one question: only committed
   answers; highlighted/skipped/freeform drafts submit
   empty.  Notes ride along as a user_note entry. *)
let submitted a =
  if not a.committed then []
  else if a.is_freeform then
    if a.draft = "" then [] else [ a.draft ]
  else
    match a.selected with
    | None -> []
    | Some i ->
        let label =
          if a.is_other && i = List.length a.options then
            "None of the above"
          else List.nth a.options i
        in
        if a.draft = "" then [ label ]
        else [ label; "user_note: " ^ a.draft ]

let other_row_label n = Printf.sprintf "  %d. None of the above" n

(* Enter on options commits the highlighted (default first)
   selection; on the other row it opens notes instead of
   submitting.  Enter on freeform commits only with text;
   shift-enter inserts a newline and never advances. *)
type enter_outcome =
  | Commit_and_advance
  | Commit_and_submit
  | Open_notes
  | Unanswered_advance
  | Insert_newline

let enter ~is_freeform ~draft ~selected_is_other ~is_last ~shift =
  if shift then Insert_newline
  else if selected_is_other then Open_notes
  else if is_freeform && draft = "" then Unanswered_advance
  else if is_last then Commit_and_submit
  else Commit_and_advance

(* Changing a committed freeform draft un-commits it. *)
let draft_changed a new_draft =
  { a with draft = new_draft; committed = false }

type focus = Options | Notes | Freeform

type key_outcome =
  | Interrupt_now
  | Clear_notes_to_options
  | Close_notes_keep_selection
  | Clear_selection
  | Move_question of int
  | Move_selection of int
  | Open_notes_focus
  | Ignored

(* Esc: in options or notes-without-options it interrupts;
   in notes with options it only clears notes and hides the
   notes UI, keeping selection, uncommitted, no event.
   Tab in notes likewise clears; backspace on empty notes
   closes notes keeping selection; backspace in options
   clears the selection.  Typing in options never opens
   notes nor reaches the composer. *)
let esc_outcome ~focus ~has_options =
  match focus with
  | Notes when has_options -> Clear_notes_to_options
  | Options | Notes | Freeform -> Interrupt_now

let tab_outcome ~focus ~has_selection =
  match focus with
  | Notes -> Clear_notes_to_options
  | Options when has_selection -> Open_notes_focus
  | Options | Freeform -> Ignored

let backspace_outcome ~focus ~notes_empty =
  match focus with
  | Options -> Clear_selection
  | Notes when notes_empty -> Close_notes_keep_selection
  | Notes | Freeform -> Ignored

let typing_in_options = Ignored

(* Switching question resets notes focus when notes hidden;
   switching from freeform with text keeps the last option
   empty (uncommitted) until explicitly chosen. *)
let focus_after_switch ~notes_visible =
  if notes_visible then Notes else Options

(* Footer tips wording (snapshot-pinned). *)
let footer_tips ~focus ~is_freeform ~multi ~submit_label
    ~interrupt_label =
  match (focus, is_freeform) with
  | Notes, _ ->
      [ "tab or esc to clear notes"; "enter to submit answer" ]
      @ (if interrupt_label = "esc to interrupt" then []
         else [ interrupt_label ])
  | _, true ->
      if multi then
        [ "enter to submit all"; "\xe2\x8c\x83p / \xe2\x8c\x83n change question";
          interrupt_label ]
      else [ submit_label; interrupt_label ]
  | Options, false ->
      [ "tab to add notes"; "enter to submit answer" ]
      @ (if multi then [ "\xe2\x86\x90/\xe2\x86\x92 to navigate questions" ]
         else [])
      @ [ interrupt_label ]
  | Freeform, false -> [ submit_label; interrupt_label ]

let header ~index ~total ~unanswered =
  Printf.sprintf "Question %d/%d (%d unanswered)" index total
    unanswered

(* Footer wrap: tips never split; each line fits width. *)
let wrap_tips ~width ~separator tips =
  let sep = String.length separator in
  let rec go lines cur used = function
    | [] -> List.rev (if cur = [] then lines else List.rev cur :: lines)
    | tip :: rest ->
        let w = min (String.length tip) width in
        if cur <> [] && used + sep + w > width then
          go (List.rev cur :: lines) [ tip ] w rest
        else
          go lines (tip :: cur)
            (if cur = [] then w else used + sep + w)
            rest
  in
  go [] [] 0 tips

(* Layout: when space allows, options area gets its full
   required height; spacers of 1 around options are kept. *)
let options_area_height ~available ~required =
  min available required

let spacer = 1

(* Selected wrapped option stays visible: scroll offset
   keeps the selected row inside the viewport. *)
let scroll_offset ~selected_row ~viewport_height ~offset =
  if selected_row < offset then selected_row
  else if selected_row >= offset + viewport_height then
    selected_row - viewport_height + 1
  else offset

let selected_visible ~selected_row ~viewport_height ~offset =
  selected_row >= offset
  && selected_row < offset + viewport_height

(* Long-question paging. *)
let page_count ~lines ~page_size =
  if page_size <= 0 then 1
  else max 1 ((lines + page_size - 1) / page_size)

let page_first_line ~page ~page_size = (page - 1) * page_size + 1

(* Resizing keeps the first visible line; page recomputed
   with the new page size. *)
let page_after_resize ~first_line ~new_page_size =
  ((first_line - 1) / new_page_size) + 1

(* One available paging direction cycles through the whole
   question; with both directions it clamps at the ends. *)
let page_next ~page ~pages ~can_cycle =
  if page < pages then page + 1 else if can_cycle then 1 else page

let page_prev ~page ~pages ~can_cycle =
  if page > 1 then page - 1 else if can_cycle then pages else page

(* Custom submit binding wins over paging/navigation keys;
   the fallback paging keys are then displayed. *)
let key_role ~is_submit ~is_paging =
  if is_submit then `Submit
  else if is_paging then `Paging
  else `Other

(* Number keys select+submit only after typing pauses;
   while typing they go to the composer.  A pending chord
   also holds the question back past the idle deadline. *)
let number_key_role ~typing_paused ~chord_pending =
  if chord_pending then `Wait_chord
  else if typing_paused then `Select_option
  else `Composer_text

(* Large paste: placeholder in draft text, full payload in
   pending pastes, expansion restores the original. *)
type paste_draft = {
  text : string;
  pending : (string * string) list;
}

let paste_placeholder = "[Pasted Content]"

let add_large_paste payload =
  { text = paste_placeholder; pending = [ (paste_placeholder, payload) ] }

let expanded d =
  List.fold_left
    (fun acc (ph, payload) ->
      let rec repl s =
        match String.index_opt s ph.[0] with
        | None -> s
        | Some i ->
            if String.length s >= i + String.length ph
               && String.sub s i (String.length ph) = ph then
              String.sub s 0 i ^ payload
              ^ repl
                  (String.sub s (i + String.length ph)
                     (String.length s - i - String.length ph))
            else
              String.sub s 0 (i + 1)
              ^ repl (String.sub s (i + 1) (String.length s - i - 1))
      in
      repl acc)
    d.text d.pending

(* Truncation at a grapheme boundary: a halfwidth sound
   mark stays with its base kana, never split.  Widths:
   ascii 1, halfwidth kana 1 each but the pair is one
   grapheme of width 2. *)
let truncate_grapheme ~max_width s =
  (* split into graphemes: bytes of a UTF-8 char, plus a
     following halfwidth sound mark (ef be 9e / ef be 9f) *)
  let n = String.length s in
  let char_len i =
    let c = Char.code s.[i] in
    if c < 0x80 then 1 else if c < 0xe0 then 2
    else if c < 0xf0 then 3 else 4
  in
  let is_sound_mark i =
    i + 2 < n && s.[i] = '\xef' && s.[i + 1] = '\xbe'
    && (s.[i + 2] = '\x9e' || s.[i + 2] = '\x9f')
  in
  let rec graphemes i acc =
    if i >= n then List.rev acc
    else
      let l = char_len i in
      let j = i + l in
      if j < n && is_sound_mark j then
        graphemes (j + 3) (String.sub s i (l + 3) :: acc)
      else graphemes j (String.sub s i l :: acc)
  in
  let width g =
    (* count codepoints: continuation bytes are not starts *)
    let c = ref 0 in
    String.iter
      (fun ch -> if Char.code ch land 0xc0 <> 0x80 then incr c)
      g;
    !c
  in
  let gs = graphemes 0 [] in
  let total = List.fold_left (fun a g -> a + width g) 0 gs in
  if total <= max_width then s
  else
    let budget = max_width - 1 in
    (* ellipsis width 1 *)
    let rec take used acc = function
      | [] -> List.rev acc
      | g :: rest ->
          let w = width g in
          if used + w <= budget then take (used + w) (g :: acc) rest
          else List.rev acc
    in
    String.concat "" (take 0 [] gs) ^ "\xe2\x80\xa6"

(* Wrapped question keeps the complete URL destination as
   the link target even when visible text wraps. *)
let link_destination url = url

let osc8_prefix url = "\x1b]8;;" ^ url ^ "\x07"
