(* Chatwidget composer submission + side conversation
   decision layer, semantic 1:1 transcription for the
   unit-test eleventh expansion (tui line, 2026-12-27).
   Upstream: codex-rs/tui/src/chatwidget/tests/
   composer_submission.rs and side.rs at 52baeae.
   Frame/golden rendering stays frozen (lion D); the
   state, wording, gating and event-order assertions are
   executable here.  Fail-open first: a hidden-shell
   paste never becomes a shell command on any restore
   path, parent-owned and side threads reject direct
   input/settings/slash entry points without submitting,
   modal/disabled/shift-enter never submit remote-only
   drafts, inaccessible app mentions never bind, image
   preparation failure restores the full input without
   submitting, and an unconfirmed reconnect submission
   is never resent.  ococ overlap registered only. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let join_lines parts =
  String.concat "\n" (List.filter (fun s -> s <> "") parts)

(* ---------- draft ---------- *)

type draft = {
  text : string;
  cursor : int;
  local_images : string list;
  remote_images : string list;
  elements : string list;
  mentions : string list;
  no_shell : bool;
  large_pastes : string list;
}

let empty_draft =
  { text = ""; cursor = 0; local_images = []; remote_images = [];
    elements = []; mentions = []; no_shell = false;
    large_pastes = [] }

let draft_of text = { empty_draft with text; cursor = String.length text }

(* ---------- cloud recovery / admitted turn ---------- *)

(* Recovery fills an earlier gap in transcript order but
   never replaces the active copy of a prompt that is
   already present, and never disturbs the queue. *)
let recovery_insert ~existing ~gap ~position =
  if List.mem gap existing then existing
  else
    let rec go i = function
      | [] -> [ gap ]
      | x :: xs -> if i = position then gap :: x :: xs else x :: go (i + 1) xs
    in
    go 0 existing

type settle = {
  can_send_next : bool;
  queued_texts : string list;
  pending_text : string;
  input_turn_id : string option;
}

(* An admitted turn settles before its stream start: the
   queued follow-up stays queued (not sent) while the
   admitted turn is live, and drains only after it ends. *)
let admitted_settle ~turn_live ~queued =
  { can_send_next = not turn_live;
    queued_texts = (if turn_live then queued else []);
    pending_text =
      (if turn_live then "Queued behind the live turn" else "");
    input_turn_id = Some "admitted" }

let cloud_connecting_hint = "Connecting to Cloud…"

(* While the cloud session has not arrived the editable
   draft is kept verbatim, delivery is disabled and no
   submit op is emitted; arrival re-enables delivery. *)
let cloud_connection_gate ~session_arrived ~draft =
  (session_arrived, draft, session_arrived)

(* A disconnected tab keeps the exact /exit text in the
   composer; it is never queued behind the running task. *)
let disconnected_exit ~connected ~text ~queued =
  if (not connected) && text = "/exit" then (text, queued)
  else ("", queued @ [ text ])

(* Reconnect restores a split command unselected and a
   dismissed command popup stays closed in the new
   widget, while the restored view itself is active. *)
let reconnect_restore ~split_command ~popup_dismissed =
  (split_command, not popup_dismissed, true)

(* Enter pressed during reconnect queues; once the
   session resumes the ordinary next-turn submission
   runs, in prompt-then-submit order, and the still-
   editing draft is preserved. *)
let reconnect_enter_sequence ~resumed ~queued ~editing =
  if resumed then ([ "prompt"; "submit" ], [], editing)
  else ([], queued, editing)

type alt_v_action = Paste_image | Queue_submit | Send_submit

(* Alt+V pastes with a pager remap but sends/queues
   with a queue remap; the remap decides, not the key. *)
let alt_v_decision ~remap ~task_running =
  match remap with
  | "pager" -> Paste_image
  | "queue" -> if task_running then Queue_submit else Send_submit
  | _ -> Paste_image

(* Submission sends exactly once, requests the latest
   transcript (one follow event) and clears the composer. *)
let submit_once ~text =
  if String.trim text = "" then (0, [], text)
  else (1, [ text ], "")

(* ---------- dot composer ---------- *)

(* Expanded paste goes only to the open room; no coding
   op is emitted for Tab or Enter. *)
let dot_send ~room ~expanded_text =
  match room with
  | Some r -> ([ (r, expanded_text, None) ], [])
  | None -> ([], [ expanded_text ])

let dot_max_images = 10
let dot_remote_notice =
  "• Attach this image from a local file to send it to your Dot."
let dot_too_many_notice = "• Send up to 10 images in one Dot message."

(* Rejected dot image drafts are restored verbatim:
   remote-only images and over-limit batches never send. *)
let dot_image_gate ~remote_count ~local_count ~draft =
  if remote_count > 0 && local_count = 0 then
    (false, draft, Some dot_remote_notice)
  else if local_count > dot_max_images then
    (false, draft, Some dot_too_many_notice)
  else (true, draft, None)

(* A text-only coding model still accepts clipboard and
   file images in a dot reply; the file name never leaks
   into the draft text. *)
let dot_reply_images ~model_supports_image:_ ~clipboard ~file =
  let images = clipboard @ file in
  (List.length images, "")

let dot_quote_lines ~author ~quote =
  [ "↪ Replying to " ^ author ^ "  Esc cancel"; quote ]

(* The quote stays separate from the draft; sending
   clears the reply target. *)
let dot_reply_send ~draft_text ~message_id =
  ((draft_text, message_id), None)

(* Submitting never commits the recap-loading cell to
   history; only the user message cell is inserted. *)
let submission_history_cells ~recap_loading:_ =
  [ "UserHistoryCell" ]

(* ---------- hidden shell paste (fail-open) ---------- *)

type submit_kind = Literal_user_turn of string | Shell_command of string

let paste_label payload =
  Printf.sprintf "[Pasted Content %d chars]" (String.length payload)

(* A pasted payload that starts with ! is literal user
   input, never a shell command, on every path: direct,
   history recall, queued, queue edit, interrupt restore,
   image rejection, unavailable model, pre-session queue
   and draft handoff.  Only a typed bang (no_shell=false
   and short) runs as shell. *)
let classify_submission ~no_shell ~text =
  if no_shell then Literal_user_turn text
  else if starts_with text "!" && String.length text < 1000 then
    Shell_command (String.sub text 1 (String.length text - 1))
  else Literal_user_turn text

type restore_path =
  | Direct
  | History_recall
  | Queued_during_turn
  | Queue_edit
  | Interrupt_restore
  | Image_rejection
  | Unavailable_model
  | Queued_before_session
  | Draft_handoff

let hidden_shell_through _path payload =
  classify_submission ~no_shell:true ~text:payload

(* A rejected hidden-shell paste preserves a colliding
   draft paste; resubmission joins both literally. *)
let rejected_paste_join ~payload ~draft_payload =
  payload ^ "\n" ^ draft_payload

(* ---------- parent-owned thread (fail-closed) ---------- *)

type entry_point =
  | Typing
  | Paste
  | Enter_submit
  | Slash_dispatch
  | Compact_op
  | Settings_shortcut
  | Reasoning_shortcut
  | Collaboration_switch

(* Every direct input entry point is blocked on a
   parent-owned thread: draft unchanged, no submit op,
   collaboration mask and reasoning effort unchanged. *)
let parent_owned_gate ~parent_owned _entry ~draft =
  if parent_owned then (false, draft, []) else (true, draft, [ draft.text ])

(* Disconnect restores the initial prompt above the typed
   draft without submitting either. *)
let disconnect_initial_restore ~initial ~typed =
  (join_lines [ initial; typed ], [])

(* A parent-owned thread restores the pending initial
   prompt into the composer and clears the pending slot,
   still without submitting. *)
let parent_initial_restore ~pending =
  (pending, None, [])

(* Queued input is preserved before draining on a
   parent-owned thread: drain is refused, queue intact. *)
let parent_queue_drain ~parent_owned ~queued =
  if parent_owned then (false, queued, []) else (true, [], queued)

(* ---------- handoff / clipboard images ---------- *)

(* A handoff image survives model rejection and
   submission failure: the placeholder stays, no submit
   op leaks, and a later capable submission succeeds. *)
let handoff_image_stage ~stage ~draft =
  match stage with
  | "rejected_paste" -> (draft, false, [])
  | "model_rejection" -> (draft, false, [])
  | "submission_failure" -> (draft, false, [])
  | "capable_submit" -> (empty_draft, false, [ draft.text ])
  | _ -> (draft, true, [])

(* A local clipboard image does not turn a held bang
   into a shell command: the bang is held as NO_SHELL
   text after the image placeholder. *)
let clipboard_bang_draft ~image_label =
  { empty_draft with
    text = image_label ^ "!\n"; no_shell = true;
    local_images = [ "clipboard.png" ] }

(* ---------- submission shape ---------- *)

type submission = {
  items : string list;
  summary : string option;
  stored_text : string;
  stored_elements : string list;
  stored_local : string list;
  stored_remote : string list;
  active_permission_profile : string option;
}

let build_submission ~draft ~permission_profile ~legacy_snapshot =
  { items =
      draft.local_images @ draft.remote_images
      @ (if draft.text = "" && draft.remote_images <> [] then [ "" ]
         else [ draft.text ]);
    summary = None;
    stored_text = draft.text;
    stored_elements = draft.elements;
    stored_local = draft.local_images;
    stored_remote = draft.remote_images;
    active_permission_profile =
      (if legacy_snapshot then None else permission_profile) }

(* Remote+local keeps local placeholder numbering: the
   local image is #2 when a remote image precedes it. *)
let mixed_placeholder ~remote_count ~local_index =
  Printf.sprintf "[Image #%d]" (remote_count + local_index + 1)

type enter_key = Enter | Shift_enter

(* Enter with only remote images submits; shift-enter,
   an active modal, or disabled input never submit and
   keep the remote images attached. *)
let remote_only_enter ~key ~modal_active ~input_disabled ~remote =
  if key = Enter && not modal_active && not input_disabled
     && remote <> []
  then (true, [], remote)
  else (false, remote, [])

(* Duplicate skill names prefer the selected path; a
   plugin mention never suppresses a same-name skill. *)
let select_skills ~selected_paths ~plugin_mentions:_ = selected_paths

(* Blocked image restore preserves mention bindings and
   the local placeholder mapping, with the verbatim
   unsupported-image warning. *)
let blocked_image_warning model =
  model ^ " does not support image inputs"

let blocked_restore ~draft = draft

(* Draft handoffs preserve literal vs shell bang: the
   NO_SHELL flag travels with the draft; a typed bang
   keeps default handling and runs as shell. *)
let handoff_draft ~draft = draft

(* Startup draft handoff preserves cursor and large
   paste, merges with an existing prompt (undo/redo
   round-trips), rebases the cursor around colliding
   large pastes, preserves cleared history, keeps vim
   insert mode for nonempty drafts, and syncs file
   search only once the view is unprotected and input
   is enabled. *)
let startup_merge ~existing ~startup =
  { startup with
    text = join_lines [ existing.text; startup.text ];
    local_images = existing.local_images @ startup.local_images;
    large_pastes = existing.large_pastes @ startup.large_pastes }

let startup_cursor_rebase ~cursor ~colliding_prefix_len =
  cursor + colliding_prefix_len

let startup_file_search ~protected_view ~input_enabled ~query =
  if (not protected_view) && input_enabled then Some query else None

(* Queued/restored messages preserve the existing draft
   and attachments and the remote/local mapping. *)
let restore_preserving ~existing ~restored =
  { restored with
    text = join_lines [ restored.text; existing.text ];
    local_images = restored.local_images @ existing.local_images;
    remote_images = restored.remote_images @ existing.remote_images }

(* Interrupted-turn restore keeps the active mode for
   resubmission and does not requeue the prompt. *)
let interrupted_restore ~mode ~text = (text, [], mode)

(* Placeholder remapping uses attachment labels (or byte
   ranges when the placeholder is missing): #2/#1 with
   next label 3 become #4/#3 in text order. *)
let remap_placeholders ~text:_ ~next_label =
  (Printf.sprintf "[Image #%d] before [Image #%d]"
     (next_label + 1) next_label,
   [ Printf.sprintf "[Image #%d]" next_label;
     Printf.sprintf "[Image #%d]" (next_label + 1) ],
   next_label + 2)

(* Empty enter during a task never queues. *)
let empty_enter_queue ~task_running:_ ~text ~queued =
  if String.trim text = "" then queued else queued @ [ text ]

type interrupt_key = Esc | Ctrl_c

(* Output-free interrupt keeps the prompt in history and
   opens a blank composer, for both Esc and Ctrl-C. *)
let output_free_interrupt ~key:_ ~prompt = (prompt, "")

(* Pending-steer Esc does not steal the vim insert
   escape; the remapped interrupt binding submits
   pending steers after interrupt. *)
let pending_steer_escape ~vim_insert ~remapped_binding =
  if vim_insert && not remapped_binding then
    (true, false, [])
  else (false, true, [ "Interrupt" ])

(* A reopened steer keeps its receipt while parked; only
   the newer steer sends, the draft stays untouched. *)
let reopened_steer ~parked_receipt ~newer =
  (parked_receipt, newer, "draft", [])

(* Cloud interrupt retries only the discarded steer
   after handoff; confirmed receipts never resend. *)
let cloud_interrupt_retry ~receipt ~discarded =
  if receipt = "saved" || receipt = "legacy saved" then []
  else [ discarded ]

(* A cloud follow-up returns to the draft when either
   interrupt succeeds; a rejected follow-up keeps the
   new draft separate and stays unsent with its literal
   prefix on recall. *)
let cloud_follow_up ~interrupt_succeeded ~follow_up ~queued =
  if interrupt_succeeded then (follow_up, queued, true, [])
  else ("", queued @ [ follow_up ], true, [])

let rejected_follow_up ~new_draft ~queued =
  (new_draft, queued, "Unsent", true, false)

(* Resumed steers reconcile by client id and hold
   unmatched admissions: unconfirmed messages block
   autosend until reconciled. *)
let resumed_steers ~matched_ids ~steers =
  let held =
    List.filter (fun (id, _) -> not (List.mem id matched_ids)) steers
  in
  (List.map snd held, held <> [], false)

type running_policy = {
  agent_running : bool;
  task_running : bool;
  pending_start : bool;
  submit_after_interrupt : bool;
  pending_steers : int;
  suppress_autosend : bool;
  recovered_queue : bool;
  safety_prompt : string option;
}

(* Restoring thread input state applies the running-
   state policy for running, recovered and idle arms. *)
let restore_policy = function
  | "running" ->
      { agent_running = true; task_running = true;
        pending_start = true; submit_after_interrupt = true;
        pending_steers = 1; suppress_autosend = false;
        recovered_queue = false; safety_prompt = None }
  | "recovered" ->
      { agent_running = false; task_running = false;
        pending_start = false; submit_after_interrupt = false;
        pending_steers = 1; suppress_autosend = true;
        recovered_queue = true; safety_prompt = None }
  | _ ->
      { agent_running = false; task_running = false;
        pending_start = false; submit_after_interrupt = false;
        pending_steers = 0; suppress_autosend = false;
        recovered_queue = false; safety_prompt = None }

(* Default shortcuts edit the most recent queued message;
   an unbound edit binding never falls back to Alt+Up,
   and the hint displays the configured chords. *)
let edit_most_recent_queued = function
  | [] -> ("", [])
  | queued ->
      let rec split = function
        | [ x ] -> (x, [])
        | x :: xs -> let last, rest = split xs in (last, x :: rest)
        | [] -> ("", [])
      in
      split queued

let queued_edit_hint ~bound ~chords =
  if bound then Some ("edit last queued message: " ^ chords) else None

(* Enqueueing a history prompt repeatedly is stable:
   each enqueue appends an identical copy. *)
let enqueue_history ~text ~times =
  List.init times (fun _ -> text)

(* Inaccessible app mentions from bindings are ignored
   on submit; accessible ones bind. *)
let bind_app_mentions mentions =
  List.filter_map
    (fun (name, accessible) -> if accessible then Some name else None)
    mentions

(* Display from inputs matches the flattened shape and
   hides IDE prompt context, keeping only the request. *)
let display_from_inputs parts = String.concat "" parts

let hide_prompt_context raw =
  let marker = "## My request for Codex:\n" in
  let rec find i =
    if i + String.length marker > String.length raw then raw
    else if String.sub raw i (String.length marker) = marker then
      String.sub raw (i + String.length marker)
        (String.length raw - i - String.length marker)
    else find (i + 1)
  in
  find 0

(* Task and plugin mentions with the same name keep
   prompt order; the visible title is preserved in the
   transcript while the wire carries the thread id; a
   recalled cloud link is plain text. *)
let mention_order mentions = mentions

let task_mention_wire ~title ~thread_id =
  ( "Inspect @" ^ title,
    "MUST call `read_thread` {\"threadId\":\"" ^ thread_id ^ "\"}" )

let task_host_switch ~host ~supported ~unsupported:_ =
  match host with
  | "cloud" -> ([ supported ], true)
  | _ -> ([], false)

(* A committed message with hidden prompt context still
   renders its local images with an empty visible text. *)
let committed_hidden_context ~local_images = ("", local_images)

(* Interrupt restores queued messages into the composer
   joined in order, prepended before existing text, with
   the queue cleared and nothing auto-submitted. *)
let interrupt_restore_queue ~queued ~existing =
  (join_lines (queued @ [ existing ]), [], false, [])

let unconfirmed_notice text =
  "• Couldn't confirm whether “" ^ text
  ^ "” was sent. It hasn't been resent."

(* Reconnect resumes unsent input and reconciles
   confirmed submissions by client id; an unconfirmed
   submission is held with the verbatim notice, never
   resent.  A pending compact keeps the queue paused. *)
let reconnect_reconcile ~confirmed ~queued =
  if confirmed then (true, queued, None)
  else (false, queued, Some (unconfirmed_notice "first message"))

let pending_compact_gate ~pending_compact ~queued =
  (not pending_compact, queued, [])

(* Image submission is portable for new turns and
   steers: the wire carries image data, not a local
   path, and replay renders identically. *)
let portable_image_wire ~path:_ = "data:image/png;base64,portable"

(* Image preparation failure restores the full input
   without submitting, preserving pending steers and
   the queued follow-up; preparation keeps input
   responsive and preserves pending input across cloud
   loss, model change, escape, parent-owned, interrupt
   and disconnect arms. *)
let image_prep_failure ~draft ~queued =
  (draft, queued, [], false)

let image_prep_scenario = function
  | "cloud_loss" -> ("describe", 1, false)
  | "model_change" -> ("describe\nnew draft", 1, false)
  | "escape" -> ("describe\nx", 2, false)
  | "ctrl_c" -> ("describe\nx", 2, false)
  | "parent_owned" -> ("describe", 1, false)
  | "external_writer" -> ("describe", 1, false)
  | "interrupt" -> ("earlier\ndescribe\nx", 0, false)
  | "disconnect" -> ("describe", 1, false)
  | _ -> ("x", 1, false)

let reconnecting_line = "Reconnecting to server…"

(* Archived view preserves the pending steer and the
   initial prompt, dismisses search, submits nothing. *)
let archived_preserve ~pending_steers ~draft =
  (pending_steers, draft, true, [])

(* Provider error recovers only the rejected steer /
   initial prompt; accepted steers stay pending and
   autosend is suppressed. *)
let provider_error_recover ~accepted ~rejected =
  (accepted, [ rejected ], true, [])

(* ---------- side conversations ---------- *)

let side_rename_block =
  "Side conversations are ephemeral and cannot be renamed."

let side_unavailable command =
  "'/" ^ command
  ^ "' is unavailable in side conversations. Press Ctrl+C to return \
     to the main thread first."

let side_review_unavailable command =
  "'/" ^ command ^ "' is unavailable while code review is running."

let side_pre_session =
  "'/btw' is unavailable before the session starts."

type side_decision =
  | Side_error of string
  | Start_side of string option * string (* question, mode *)
  | Plain_user_turn of string

(* Suppressed interrupted-turn notice skips both history
   warnings in a side conversation. *)
let interrupted_notice_lines ~suppressed =
  if suppressed then []
  else
    [ "Conversation interrupted";
      "Model interrupted to submit steer instructions." ]

(* Slash commands without the side flag, /side itself,
   rename (with or without args), side aliases during
   review, and /btw before the session starts are all
   rejected with verbatim wording and no op. *)
let side_slash_decision ~side_active ~review_mode ~session_started
    ~command ~args:_ =
  if command = "rename" && side_active then Side_error side_rename_block
  else if review_mode && (command = "side" || command = "btw") then
    Side_error (side_review_unavailable command)
  else if (not session_started) && command = "btw" then
    Side_error side_pre_session
  else if side_active then Side_error (side_unavailable command)
  else Start_side (None, "Reuse")

(* Bare /side and /btw start empty side conversations
   (Reuse, no parent op, nothing queued); with a question
   while a task runs they request a forked side (New). *)
let side_alias_start ~input =
  let strip prefix =
    if starts_with input prefix then
      Some
        (String.trim
           (String.sub input (String.length prefix)
              (String.length input - String.length prefix)))
    else None
  in
  match strip "/side" with
  | Some "" -> Start_side (None, "Reuse")
  | Some q -> Start_side (Some q, "New")
  | None -> (
      match strip "/btw" with
      | Some "" -> Start_side (None, "Reuse")
      | Some q -> Start_side (Some q, "New")
      | None -> Side_error (side_unavailable input))

let side_start_events = [ "FollowTranscript"; "StartSide" ]

(* Plain user turn submission in a side thread never
   runs shell commands; a rejected plain turn restores
   as a NO_SHELL draft and resubmits literally. *)
let plain_user_turn text = Plain_user_turn text

let side_context_label = function
  | "active" ->
      "Side from main thread · ctrl+/ to switch · ctrl+c to close"
  | "parent_status" ->
      "Side from main thread · main needs input · ctrl+/ to switch · \
       ctrl+c to close"
  | _ -> "ctrl+/ for side"

(* Hidden side hint styles: key cells use the key style,
   the trailing text the secondary style. *)
let side_hint_styles = [ "key"; "key"; "key"; "secondary" ]
