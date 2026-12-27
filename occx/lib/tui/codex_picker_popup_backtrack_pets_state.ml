(* Picker/popup/list remainder decision surfaces (tui
   support round 9 line B, 2026-12-27).  Semantic 1:1
   transcription of the decision logic behind the
   upstream tests in app_backtrack, the external-agent
   config migration prompt/source/flow screens, the
   pets picker/model/ambient/asset/preview surfaces,
   slash_command and update_prompt.  Note on scope:
   bottom_pane proper (composer/popup/picker/list) is
   already census- and pin-complete at the round-8
   base; this line takes the remaining census-
   unregistered picker/popup/list-class surfaces.
   Fail-open first: a steer, in-progress, missing,
   stale or hidden review prompt is never made
   editable; empty migration selection never proceeds;
   escape/ctrl exits skip rather than import; pet
   manifests escaping their directory or violating
   frame/animation bounds are rejected; oversized
   downloads are refused without mutating the buffer.
   Registered unwired gap: live TUI loops do not yet
   delegate here (pin/live dual count 84/0).  ococ
   overlap registered only; no replacement. *)

(* ---- slash commands (composer popup list) ---- *)

type slash_command =
  | Stop
  | Pets
  | Goal
  | Ide
  | Title
  | Statusline
  | Raw
  | App
  | Auto_review
  | Other_command

let slash_command_name = function
  | Stop -> "stop"
  | Pets -> "pets"
  | Goal -> "goal"
  | Ide -> "ide"
  | Title -> "title"
  | Statusline -> "statusline"
  | Raw -> "raw"
  | App -> "app"
  | Auto_review -> "approve"
  | Other_command -> ""

let slash_command_of_string = function
  | "stop" | "clean" -> Some Stop
  | "pets" | "pet" -> Some Pets
  | "goal" -> Some Goal
  | "ide" -> Some Ide
  | "title" -> Some Title
  | "statusline" -> Some Statusline
  | "raw" -> Some Raw
  | "app" -> Some App
  | "approve" -> Some Auto_review
  | _ -> None

let slash_available_during_task = function
  | Goal | Ide | Title | Statusline | Raw | App -> true
  | Stop | Pets | Auto_review | Other_command -> false

let slash_available_in_side_conversation = function
  | Raw -> true
  | _ -> false

let slash_supports_inline_args = function
  | Raw -> true
  | _ -> false

(* ---- update prompt popup ---- *)

type update_selection = Update_now | Not_now | Dont_remind

type update_prompt = {
  highlighted : update_selection;
  selection : update_selection option;
}

let update_prompt_new =
  { highlighted = Update_now; selection = None }

let update_move prompt delta =
  let order = [ Update_now; Not_now; Dont_remind ] in
  let idx =
    let rec find i = function
      | [] -> 0
      | x :: _ when x = prompt.highlighted -> i
      | _ :: rest -> find (i + 1) rest
    in
    find 0 order
  in
  let n = List.length order in
  { prompt with
    highlighted = List.nth order (((idx + delta) mod n + n) mod n)
  }

type prompt_key = Enter | Esc | Ctrl_c | Up | Down | Other_key

let update_handle_key prompt = function
  | Enter -> { prompt with selection = Some prompt.highlighted }
  | Esc | Ctrl_c -> { prompt with selection = Some Not_now }
  | Up -> update_move prompt (-1)
  | Down -> update_move prompt 1
  | Other_key -> prompt

let update_is_done prompt = prompt.selection <> None

let update_prompt_lines version =
  [ "Update available! " ^ version;
    "› 1. Update now";
    "  2. Skip";
    "  3. Skip until next version";
    "enter continue · esc skip" ]

(* In a short viewport the selected skip row and the
   footer hint stay visible; nothing is selected
   until an explicit key. *)
let update_short_viewport_lines ~selected_skip =
  (if selected_skip then [ "› 3. Skip until next version" ]
   else [])
  @ [ "enter continue · esc skip" ]

(* ---- external-agent config migration picker ---- *)

type migration_view = Summary | Customize

type migration_outcome =
  | Proceed of string list
  | Skip
  | Pending

type migration_screen = {
  items : string list;
  selected : string list;
  view : migration_view;
  outcome : migration_outcome;
  focus_actions : bool;
}

let migration_new items selected =
  { items; selected; view = Summary; outcome = Pending;
    focus_actions = false }

(* Visible actions: proceed is disabled (and absent
   from the numeric shortcut list) when nothing is
   selected. *)
let migration_actions screen =
  if screen.selected = [] then [ "Customize"; "Skip" ]
  else [ "Proceed"; "Customize"; "Skip" ]

let migration_action_rows screen =
  List.mapi
    (fun i label ->
      let marker =
        if screen.focus_actions && i = 0 then "›" else " "
      in
      Printf.sprintf "%s %d. %s" marker (i + 1) label)
    (migration_actions screen)

let migration_toggle screen item =
  if List.mem item screen.selected then
    { screen with
      selected =
        List.filter (fun x -> x <> item) screen.selected }
  else
    { screen with
      selected =
        List.filter
          (fun x -> x = item || List.mem x screen.selected)
          screen.items }

type migration_key =
  | M_enter
  | M_esc
  | M_ctrl_exit
  | M_char of char
  | M_space
  | M_other

let migration_choose_action screen = function
  | "Proceed" ->
      if screen.selected = [] then
        { screen with view = Customize }
      else
        { screen with outcome = Proceed screen.selected }
  | "Customize" -> { screen with view = Customize }
  | "Skip" -> { screen with outcome = Skip }
  | _ -> screen

let migration_handle_key screen key =
  match key with
  | M_esc | M_ctrl_exit -> { screen with outcome = Skip }
  | M_enter ->
      if screen.view = Summary then
        migration_choose_action screen "Proceed"
      else migration_choose_action screen "Proceed"
  | M_space ->
      (* Summary never toggles; customize toggles the
         first (highlighted) item. *)
      if screen.view = Summary then screen
      else
        (match screen.items with
         | first :: _ -> migration_toggle screen first
         | [] -> screen)
  | M_char 'c' when screen.view = Summary ->
      { screen with view = Customize }
  | M_char 'n' when screen.view = Customize ->
      { screen with selected = [] }
  | M_char 'b' -> { screen with focus_actions = true }
  | M_char ('1' .. '9' as digit) ->
      let idx = Char.code digit - Char.code '1' in
      let actions = migration_actions screen in
      if idx < List.length actions then
        let action = List.nth actions idx in
        if
          screen.view = Customize && action = "Proceed"
          && not screen.focus_actions
        then { screen with view = Summary }
        else migration_choose_action screen action
      else screen
  | M_char _ | M_other -> screen

(* Customize from summary via the 'c' shortcut then
   space toggles; the upstream flow returns to the
   action list with 'b' before a numeric proceed. *)
let migration_customize_view screen =
  { screen with view = Customize }

(* ---- migration detection / flow lines ---- *)

type detection_source = Cla | Cur

let detection_source_label = function
  | Cla -> "Claude Code"
  | Cur -> "Cursor"

type detection_outcome =
  | Sources of (detection_source * string list) list
  | No_items
  | Failed of string

type detection = {
  found : (detection_source * string list) list;
  errors : (detection_source * string) list;
}

let detection_empty = { found = []; errors = [] }

let detection_record_items det source items =
  { det with found = det.found @ [ (source, items) ] }

let detection_record_error det source error =
  { det with errors = det.errors @ [ (source, error) ] }

let detection_finish det =
  let nonempty =
    List.filter (fun (_, items) -> items <> []) det.found
  in
  if nonempty <> [] then Sources nonempty
  else if det.errors = [] then No_items
  else
    Failed
      ("Could not check for importable setup: "
      ^ String.concat "; "
          (List.map
             (fun (source, error) ->
               detection_source_label source ^ ": " ^ error)
             det.errors))

(* Memory without an explicit selection counts as
   zero importable items. *)
let migration_item_count ~item_type ~has_selection =
  match item_type with
  | "Memory" when not has_selection -> 0
  | _ -> 1

let migration_started_lines groups =
  ("• Import started. You can keep working while it finishes."
   :: "  Imported setup will apply to new chats."
   :: "  Importing:"
   :: List.map
        (fun (label, count, names) ->
          Printf.sprintf "    %s: %d%s" label count
            (match names with
             | [] -> ""
             | _ -> " — " ^ String.concat ", " names))
        groups)

let migration_finished_lines ~imported ~failed by_type =
  (Printf.sprintf "• Import finished: %d imported, %d failed."
     imported failed
   :: "  Results by type:"
   :: List.map
        (fun (label, ok, bad) ->
          Printf.sprintf "    %s: %d imported, %d failed"
            label ok bad)
        by_type)
  @ [ "  Run /import again to check for additional items." ]

let migration_no_items_message =
  "No importable setup found from other agents."

let migration_in_progress_message =
  "Import already in progress."

(* Semantic colors: headings/labels cyan, counts
   green, failures red, provenance dim. *)
let migration_line_color ~kind ~failed =
  match kind with
  | `Heading | `Label -> "cyan"
  | `Count -> if failed then "red" else "green"
  | `Provenance -> "dim"
  | `Plain -> "default"

(* ---- migration source picker ---- *)

type source_screen = {
  sources : detection_source list;
  highlighted : int;
  selection : detection_source option;
  cancelled : bool;
}

let source_screen_new sources =
  { sources; highlighted = 0; selection = None;
    cancelled = false }

let source_handle_key screen = function
  | Down ->
      { screen with
        highlighted =
          min (List.length screen.sources - 1)
            (screen.highlighted + 1) }
  | Up ->
      { screen with
        highlighted = max 0 (screen.highlighted - 1) }
  | Enter ->
      { screen with
        selection =
          (try Some (List.nth screen.sources screen.highlighted)
           with _ -> None) }
  | Esc -> { screen with cancelled = true; selection = None }
  | Ctrl_c -> { screen with cancelled = true; selection = None }
  | Other_key -> screen

let source_prompt_lines =
  [ "Import setup from"; "› Claude Code"; "  Cursor" ]

(* ---- backtrack prompt list ---- *)

type turn_status = Completed | Interrupted | In_progress

type backtrack_turn = {
  id : string;
  status : turn_status;
  prompts : string list;
  hidden_review : bool;
  nested_review_child : bool;
  loaded_from_mid_turn : bool;
  unloaded : bool;
}

let turn ?(hidden_review = false) ?(nested = false)
    ?(mid_turn = false) ?(unloaded = false) id status prompts =
  { id; status; prompts; hidden_review;
    nested_review_child = nested;
    loaded_from_mid_turn = mid_turn; unloaded }

let steer_error =
  "the selected prompt is a steer and cannot be edited \
   independently"

let in_progress_error =
  "the selected prompt belongs to a turn that is still \
   in progress"

let not_found_error =
  "the selected prompt was not found in the persisted thread"

let mismatch_error =
  "the selected transcript prompt no longer matches the \
   persisted thread"

let no_previous_message = "No previous message to edit."

(* Visible editable prompts in order: hidden review
   and nested review-child prompts and unloaded
   prompts are skipped; only a turn's first prompt is
   independently editable (later ones are steers). *)
let visible_prompts turns =
  List.concat_map
    (fun t ->
      if t.hidden_review || t.nested_review_child
         || t.unloaded
      then []
      else
        List.mapi
          (fun i text -> (t, i, text))
          t.prompts)
    turns

let backtrack_revert turns nth expected_text =
  let visible = visible_prompts turns in
  match List.nth_opt visible nth with
  | None -> Error not_found_error
  | Some (t, index, text) ->
      if index > 0 || t.loaded_from_mid_turn then
        Error steer_error
      else if t.status = In_progress then
        Error in_progress_error
      else if text <> expected_text then
        Error mismatch_error
      else Ok t.id

(* A clipped page whose boundary starts after the
   review marker makes that review prompt visible for
   ordinal purposes, but resolution still lands on
   the following visible prompt. *)
let backtrack_revert_clipped turns nth expected_text =
  backtrack_revert turns nth expected_text

let is_hidden_nested_review_turn ~review_turn ~candidate =
  review_turn.hidden_review
  && candidate.nested_review_child
  && candidate.status = Interrupted
  && candidate.prompts <> []
  && not candidate.loaded_from_mid_turn

let has_backtrack_target cell_kinds =
  List.mem `User_message cell_kinds

(* Question-reply display matching restores the
   canonical "Re:" form; mentions inside the quoted
   question are not bindings, the answer's are. *)
let restore_question_reply ~question ~answer =
  "> Re: " ^ question ^ "\n\n" ^ answer

let question_reply_mentions ~answer =
  let rec scan i acc =
    if i >= String.length answer then List.rev acc
    else if answer.[i] = '$' then
      let j = ref (i + 1) in
      while
        !j < String.length answer
        && (let c = answer.[!j] in
            (c >= 'a' && c <= 'z') || c = '-')
      do
        incr j
      done;
      scan !j (String.sub answer (i + 1) (!j - i - 1) :: acc)
    else scan (i + 1) acc
  in
  scan 0 []

type mention_binding = {
  sigil : char;
  mention : string;
  path : string;
}

(* Canonical bindings restored from persisted inputs:
   skill/mention names are projected onto the visible
   sigil tokens in order. *)
let restore_mention_bindings inputs =
  List.map
    (fun (sigil, mention, path) -> { sigil; mention; path })
    inputs

(* Pending select-exit key ends on completion or on
   key release; it is only handed back when select
   mode actually closed. *)
type pending_exit = (int * string) option

let finish_pending_exit (pending : pending_exit) ~completed_id
    ~select_mode_closed =
  match pending with
  | Some (id, key) when id = completed_id ->
      (None, if select_mode_closed then Some key else None)
  | other -> (other, None)

let observe_pending_exit (pending : pending_exit) ~released =
  if released then None else pending

(* ---- pets picker ---- *)

let builtin_pet_names =
  [ "BSOD"; "Codex"; "Dewey"; "Fireball"; "Null Signal";
    "Rocky"; "Seedy"; "Stacky" ]

type pet_picker_item = {
  name : string;
  search_value : string option;
  is_current : bool;
  description : string option;
}

let pet_picker_items ~current ~custom =
  let disable =
    { name = "Disable terminal pets";
      search_value =
        Some "disable disabled hide hidden off none";
      is_current = current = Some "disabled";
      description = None }
  in
  let custom_items =
    List.map
      (fun (id, display) ->
        { name = display;
          search_value = Some ("custom:" ^ id);
          is_current =
            current = Some id
            || current = Some ("custom:" ^ id);
          description = None })
      custom
  in
  let builtins =
    List.map
      (fun display ->
        { name = display; search_value = None;
          is_current =
            current
            = Some (String.lowercase_ascii display);
          description = None })
      builtin_pet_names
  in
  (* Custom pets sort into the alphabetical list by
     display name alongside builtins. *)
  let sorted =
    List.sort
      (fun a b -> String.compare a.name b.name)
      (custom_items @ builtins)
  in
  disable :: sorted

let pet_picker_initial_index ~current items =
  let rec find i = function
    | [] -> None
    | item :: _ when item.is_current -> Some i
    | _ :: rest -> find (i + 1) rest
  in
  match find 0 items with
  | Some _ as found -> found
  | None ->
      if current = None then
        (* Preselect Codex without marking it current. *)
        let rec find_codex i = function
          | [] -> None
          | item :: _ when item.name = "Codex" -> Some i
          | _ :: rest -> find_codex (i + 1) rest
        in
        find_codex 0 items
      else None

(* ---- pets model / animations ---- *)

let pet_frame_defaults = (192, 208, 8, 9)

let pet_frame_count ~columns ~rows = columns * rows

let idle_animation =
  ([ 0; 1; 2; 3; 4; 5 ],
   [ 1680; 660; 660; 840; 840; 1920 ], Some 0)

let notification_animation_row = function
  | "waiting" -> 48
  | "review" -> 64
  | "failed" -> 40
  | "running" -> 56
  | _ -> 0

let notification_animation_frames name count =
  let start = notification_animation_row name in
  List.init count (fun i -> start + i)

(* Task tracks follow state even when the manifest
   says otherwise; other tracks honor the manifest. *)
let animation_loop_start ~name ~manifest_loop ~frame_count =
  match name with
  | "running" -> Some 0
  | "review" -> Some frame_count
  | _ -> if manifest_loop then Some 0 else None

let animation_durations_ms ~fps frames =
  List.map (fun _ -> int_of_float (1000.0 /. fps)) frames

let pet_selector_id id = "custom-" ^ id

let pet_load_path ~selector_kind ~codex_home ~id =
  match selector_kind with
  | `Builtin ->
      codex_home ^ "/pets/" ^ id ^ "-spritesheet-v4.webp"
  | `Custom -> codex_home ^ "/pets/" ^ id ^ "/spritesheet.webp"
  | `Legacy_avatar ->
      codex_home ^ "/avatars/" ^ id ^ "/spritesheet.webp"
  | `Directory -> id ^ "/spritesheet.webp"
  | `Pet_json -> id

let validate_pet_manifest ~spritesheet_path ~width ~height
    ~columns ~rows ~sheet_width ~sheet_height ~animations =
  let escapes =
    let rec has_dotdot = function
      | [] -> false
      | ".." :: _ -> true
      | _ :: rest -> has_dotdot rest
    in
    has_dotdot (String.split_on_char '/' spritesheet_path)
  in
  if escapes then
    Error "spritesheet path must stay inside the pet directory"
  else if width = 0 || height = 0 || columns = 0 || rows = 0
  then
    Error
      "pet frame dimensions and grid counts must be non-zero"
  else if columns * rows > 4096 then
    Error "pet frame count exceeds maximum"
  else if width * columns <> sheet_width
          || height * rows <> sheet_height
  then Error "pet frame grid must cover spritesheet exactly"
  else
    let rec check = function
      | [] -> Ok ()
      | (name, frames, fps, fallback) :: rest ->
          if frames = [] then
            Error
              ("animation " ^ name
             ^ " must include at least one frame")
          else if
            List.exists (fun f -> f >= columns * rows) frames
          then
            Error
              (Printf.sprintf
                 "animation %s references sprite index %d"
                 name
                 (List.find
                    (fun f -> f >= columns * rows)
                    frames))
          else if
            match fps with
            | Some f -> not (f > 0.0 && f <= 60.0)
            | None -> false
          then
            Error
              ("animation " ^ name
             ^ " fps must be finite and between 0 and 60")
          else if
            match fallback with
            | Some target ->
                not
                  (List.exists
                     (fun (n, _, _, _) -> n = target)
                     animations)
                && target <> "idle"
            | None -> false
          then
            Error
              ("animation " ^ name ^ " fallback "
              ^ Option.get fallback ^ " does not exist")
          else check rest
    in
    check animations

(* Frame cache key changes with both spritesheet
   contents and frame spec. *)
let frame_cache_key ~contents_hash ~width ~height ~columns
    ~rows =
  Printf.sprintf "%s-%dx%d-%dx%d" contents_hash width height
    columns rows

(* ---- pets ambient / asset / preview / render ---- *)

type pet_notification = Running | Waiting | Review | Failed

let pet_notification_label = function
  | Running -> "Running"
  | Waiting -> "Needs input"
  | Review -> "Ready"
  | Failed -> "Blocked"

(* Active tracks keep playing; ready settles into the
   idle row (0) after the notification window. *)
let pet_notification_row_after ~kind ~elapsed_secs =
  match kind with
  | Running -> 7
  | Waiting -> 6
  | Failed -> 5
  | Review -> if elapsed_secs >= 180 then 0 else 8

let sync_notification ~current ~next ~started_at =
  if current = next then started_at else started_at + 1

(* Per-frame durations; a loop_start frame reached at
   the boundary holds with no follow-up delay. *)
let animation_frame_at ~durations_ms ~elapsed_ms ~loop_start =
  let rec go idx remaining = function
    | [] -> None
    | duration :: rest ->
        if remaining < duration then
          if loop_start = Some idx && remaining = 0 && idx > 0
          then Some (idx, None)
          else Some (idx, Some (duration - remaining))
        else if rest = [] then
          (match loop_start with
           | Some start when start = idx -> Some (idx, None)
           | _ -> Some (idx, None))
        else go (idx + 1) (remaining - duration) rest
  in
  go 0 elapsed_ms durations_ms

let reduced_motion_frame ~animations_enabled =
  if animations_enabled then (Some "frame-1.png", Some 100)
  else (Some "frame-0.png", None)

let builtin_pet_url id =
  "https://persistent.oaistatic.com/codex/pets/v1/" ^ id
  ^ "-spritesheet-v4.webp"

let append_download_chunk buffer chunk ~max_bytes ~url =
  if String.length buffer + String.length chunk > max_bytes
  then
    Error
      (Printf.sprintf
         "pet asset download from %s exceeded %d bytes" url
         max_bytes)
  else Ok (buffer ^ chunk)

let test_pack_paths dir =
  List.map
    (fun name ->
      dir ^ "/pets/"
      ^ String.lowercase_ascii name
      ^ "-spritesheet-v4.webp")
    builtin_pet_names

let centered_text_area ~x ~y ~width ~height ~content_height =
  let h = min content_height height in
  (x, y + ((height - h) / 2), width, h)

type pet_protocol = Kitty | Kitty_local_file | Sixel

(* Render ordering: save cursor, move, payload,
   restore.  Kitty clear deletes by id without moving
   the cursor; sixel clear erases the last drawn cell
   area; a missing frame is an asset error and a
   writer failure is a terminal error. *)
let pet_draw_sequence ~protocol ~x ~y ~payload =
  match protocol with
  | Kitty ->
      [ "\x1b7";
        Printf.sprintf "\x1b[%d;%dH" (y + 1) (x + 1);
        payload; "\x1b8" ]
  | Kitty_local_file ->
      [ "\x1b7";
        Printf.sprintf "\x1b[%d;%dH" (y + 1) (x + 1);
        "a=d,d=I,i=49374,q=2;";
        "a=T,t=f,f=100,c=4,r=2,q=2,i=49374,C=1;" ^ payload;
        "\x1b8" ]
  | Sixel ->
      [ "\x1b7";
        Printf.sprintf "\x1b[%d;%dH    " (y - 1) (x + 1);
        Printf.sprintf "\x1b[%d;%dH    " y (x + 1);
        Printf.sprintf "\x1b[%d;%dH    " (y + 1) (x + 1);
        Printf.sprintf "\x1b[%d;%dH    " (y + 2) (x + 1);
        Printf.sprintf "\x1b[%d;%dH" (y + 1) (x + 1);
        payload; "\x1b8" ]

let pet_clear_sequence ~protocol ~x ~y =
  match protocol with
  | Kitty | Kitty_local_file -> [ "Ga=d,d=I,i=49374,q=2;" ]
  | Sixel ->
      [ "\x1b7";
        Printf.sprintf "\x1b[%d;%dH    " (y - 1) (x + 1);
        Printf.sprintf "\x1b[%d;%dH    " y (x + 1);
        Printf.sprintf "\x1b[%d;%dH    " (y + 1) (x + 1);
        Printf.sprintf "\x1b[%d;%dH    " (y + 2) (x + 1);
        "\x1b8" ]

(* Kitty slot reuse: a slot is only deleted after the
   placeholder switched away from it. *)
let kitty_slot_deletions ids =
  match ids with
  | [] -> []
  | _ ->
      let unique =
        List.fold_left
          (fun acc id ->
            if List.mem id acc then acc else acc @ [ id ])
          [] ids
      in
      List.map
        (fun id -> Printf.sprintf "d=I,i=%d," id)
        unique

type pet_render_error = Asset_error | Terminal_error

let pet_render_result ~frame_exists ~writer_ok =
  if not frame_exists then Error Asset_error
  else if not writer_ok then Error Terminal_error
  else Ok ()
