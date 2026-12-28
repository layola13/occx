(* App config-toggle/feature/feedback orchestration.
   Upstream (52baeae): app/config_toggles.rs (157),
   app/experimental_features.rs (119),
   app/feedback_upload.rs (160),
   app/file_change_approvals.rs (71),
   app/footer_selection.rs (85),
   app/history_completion.rs (48).  Transcription only
   (hard rule until 2026-12-24 07:36 CST).
   ococ reuse (header-named, no dune dep): mini/mini_live,
   tui_notty paint/mouse, tui_input selection/editor,
   tui_dialog picker, permission.ml hybrid approval
   shape, tui_util width.  ococ has no per-backend toggle
   serialization, feature write lock, feedback staging,
   file-change recovery or rendered-selection routing;
   new-written codex surface.  0 lines moved.
   Approximations: BackendId/Uuid strings, async RPC as
   decision plans, JSON values as rendered strings. *)

(* ---- config_toggles.rs ---- *)
type setting = Plugin of string | Hook of string

(* Edit shapes: plugin -> key_path plugins.<id>, value
   {"enabled":bool}; hook -> key_path hooks.state, value
   {<id>:{"enabled":bool}}.  MergeStrategy::Upsert.
   Reload rides the write itself (a later
   ReloadUserConfig would follow focus). *)
let toggle_edit setting enabled =
  let value = Printf.sprintf "{\"enabled\":%b}" enabled in
  match setting with
  | Plugin id -> ("plugins." ^ id, value, "upsert")
  | Hook id ->
      ("hooks.state",
       Printf.sprintf "{\"%s\":%s}" id value, "upsert")

(* Saved result: WriteStatus::Ok -> Some(enabled);
   OkOverridden -> overridden effective_value.enabled
   (may be absent); error -> server source message for
   typed server errors (full RPC error carries untyped
   server data), else cause, else error string.  Only a
   confirmed effective value replaces picker cache. *)
type toggle_write_status = Write_ok | Write_ok_overridden
let toggle_saved_value status enabled effective =
  match status with
  | Write_ok -> Some enabled
  | Write_ok_overridden -> effective

(* set_enabled: existing pending for (backend, setting)
   only queues latest value and transfers editor/plugin
   ownership (most recent editor owns result even if its
   value matches in-flight).  New pending writes at once
   on the originating connection FIFO (generation created
   on first use per backend), even if focus changes. *)
type toggle_pending = {
  in_flight : bool;
  queued : bool option;
  editor_view : string;
}
type set_enabled_plan = Queue_on_pending | Start_write
let set_enabled_plan pending_exists =
  if pending_exists then Queue_on_pending else Start_write

(* finish: unknown key -> ignore.  Queued next writes
   when result is error OR next <> in_flight; on error
   with a queued retry, return before notifying (retry
   owns outcome); on success with queued differing value,
   write next AND still notify current result.  No queued
   (or queued equal + success): remove pending, notify. *)
type finish_plan =
  | Ignore_unknown
  | Write_next_silent
  | Write_next_and_notify
  | Remove_and_notify
let finish_plan ~pending_exists ~queued ~in_flight ~is_error =
  if not pending_exists then Ignore_unknown
  else
    match queued with
    | Some next when is_error || next <> in_flight ->
        if is_error then Write_next_silent
        else Write_next_and_notify
    | _ -> Remove_and_notify

(* Notify routing: success+Hook -> silent return.
   Success+Plugin -> refresh parked inventory for owner;
   if owner not selected stop; else refresh plugin
   mentions + connector mentions (force) on current
   widget, then on_plugin_enabled_set(cwd,id,result)
   when plugin cwd known.  Error -> find editor view
   among thread views incl. voice by (backend, view id);
   absent -> silent; plugin error -> on_plugin_enabled_set;
   hook error -> error message below. *)
let hook_toggle_error error =
  "Failed to update hook config: " ^ error

(* ---- experimental_features.rs ---- *)
(* enable_feature_for_new_threads: only Collab
   ("Subagents") and MemoryTool ("Memories") proceed;
   MemoryTool also writes legacy key memory_tool.
   Configured readback never replaces task state; this
   thread unchanged. *)
let feature_label = function
  | "collab" -> Some "Subagents"
  | "memory_tool" | "memories" -> Some "Memories"
  | _ -> None

let feature_edit_keys feature_key =
  if feature_key = "memory_tool" then [ feature_key; "memory_tool" ]
  else [ feature_key ]

let feature_saved_notice label =
  label
  ^ " setting saved on the server for new threads. This thread is unchanged. Project or task settings may override it."
let feature_overridden_notice label detail =
  label ^ " setting was saved but is overridden: " ^ detail
let feature_failed_notice label detail =
  "Failed to save " ^ label ^ " setting: " ^ detail
(* Overridden/error notices jump transcript to latest
   before inserting; Ok notice does not. *)

(* fetch: waits behind feature_write_lock so a reopened
   popup discovers values after the outstanding save;
   receiver closing first cancels.  Request id pinned. *)
let experimental_features_request_id = "tui-experimental-features"

(* save: try_lock; contended -> warning + Err reply,
   exact wording.  Accepted save finishes even if popup
   closes/navigates; warning (result warning or error)
   inserted as history cell before replying. *)
let feature_save_in_progress =
  "An experimental feature save is still in progress. Retry after it finishes."

(* ---- feedback_upload.rs ---- *)
let max_client_log_size = 1024 * 1024
let feedback_dir = "feedback"
let feedback_upload_request_id uuid = "feedback-upload-" ^ uuid
let feedback_save_request_id uuid = "feedback-save-" ^ uuid
let feedback_staging_dir uuid = "tmp/tui-feedback-" ^ uuid
let feedback_omitted_note =
  "\n\nTUI client logs were omitted because they could not be staged on the app-server."
let feedback_no_home_stage =
  "App server did not report $CODEX_HOME; cannot stage feedback logs"
let feedback_no_home_save =
  "The app server did not report its Codex home directory"
let feedback_zip_update_server =
  "Update the Codex server to save a feedback ZIP"
let feedback_upload_failed = "Failed to upload feedback"
let feedback_zip_failed = "Failed to save feedback ZIP"

(* Log tail: keep last MAX_CLIENT_LOG_SIZE bytes (base64
   keeps fs/writeFile below 16 MiB frame limit). *)
let feedback_log_tail_len len = min len max_client_log_size

(* Staging only when include_logs and CODEX_HOME known;
   snapshot captured before slow mount can displace logs;
   client-logs.txt then tui-logs.txt appended to
   extraLogFiles in that order; recent-log write failure
   warns, and for LocalZip removes partial file (it can
   leave too little space for ZIP); staging failure warns
   and appends omitted note to reason.  Staging dir
   removed after delivery either way; removal failure
   only warns. *)
let feedback_staged_files = [ "client-logs.txt"; "tui-logs.txt" ]

(* ZIP path: <home>/feedback/codex-diagnostics-
   <YYYY-MM-DDTHH-MM-SSZ>-<uuid field0 as %08x>.zip;
   unsupported feedback/save method maps to update-server
   wording, other errors pass through. *)
let feedback_zip_name timestamp suffix =
  Printf.sprintf "codex-diagnostics-%s-%08x.zip" timestamp suffix

type feedback_destination = Openai_share | Local_zip

(* ---- file_change_approvals.rs ---- *)
(* Approval RPC names item but not diff; recover changes
   from thread store by (turn_id, item_id) first.
   Recovery only for FileChangeRequestApproval on the
   active thread; recovered request handled only if still
   pending in app-server requests, else fall through to
   normal event handling.  call_id = item_id.  Startup
   protected boundary + no active modal sets pending
   protected request flag. *)
type file_change_plan =
  | Recover_then_handle_if_pending
  | Handle_event_now
let file_change_plan ~is_file_change_approval ~has_active_thread
    ~changes_found ~still_pending =
  if is_file_change_approval && has_active_thread
     && changes_found && still_pending
  then Recover_then_handle_if_pending
  else Handle_event_now

(* ---- footer_selection.rs ---- *)
(* Rendered-selection routing precedes copy/interrupt/
   click/paste shortcuts.  Gate: owned screen, no overlay,
   and (warnings context OR (no modal/popup AND not
   external-writer view)); failing gate clears selection
   and returns false.  Mouse needing refresh refreshes
   owned transcript first.  Warnings context: PageUp/
   PageDown clears selection, returns false.  Selection
   settings copied from local settings each event:
   copy_on_select, clear-after-copy, primary available. *)
let selection_gate ~owned_screen ~overlay ~warnings
    ~no_modal_or_popup ~external_writer =
  owned_screen && not overlay
  && (warnings || (no_modal_or_popup && not external_writer))

(* Action: warning activity recorded when warnings;
   pending key chord cancelled either way.  Click replays
   to widget warning handler (stationary click).  Selection
   ends transcript selection, cancels search, clears
   activity focus + composer selection; copy (PlainText)
   feedback with character count, else OpenLink opens
   browser.  Frame scheduled; handled = true. *)
type selection_action = Replay_click | Copy_or_open_link
let selection_copy_format = "plain_text"

(* ---- history_completion.rs ---- *)
(* group_turn_items: offsets keyed (turn_id, item_id) ->
   index+1 (ids unique only within turn).  Leading group
   exists when items empty or first turn item is items[0].
   Per turn: last item sets end; itemless turn continues
   unless Interrupted/Failed with loaded items view
   (then end carries over).  Group emitted when
   end >= start; trailing remainder gets None turn. *)
type turn_status = Completed | Interrupted | Failed | In_progress
type turn_items_view = Loaded | Not_loaded
type turn_group_input = {
  turn_id : string;
  first_item : string option;
  last_item : string option;
  status : turn_status;
  items_view : turn_items_view;
}

let group_turn_items items turns =
  let offset turn_id item_id =
    let rec go i = function
      | [] -> None
      | (t, id) :: _ when t = turn_id && id = item_id -> Some (i + 1)
      | _ :: r -> go (i + 1) r
    in
    go 0 items
  in
  let first_key =
    let rec find = function
      | [] -> None
      | t :: rest ->
          (match t.first_item with
           | Some id -> Some (t.turn_id, id)
           | None -> find rest)
    in
    find turns
  in
  let leading =
    items = []
    || (match first_key with
        | Some (t, id) -> offset t id = Some 1
        | None -> false)
  in
  let end_ = ref (if leading then Some 0 else None) in
  let start = ref 0 in
  let groups = ref [] in
  List.iter
    (fun turn ->
      let skip =
        match turn.last_item with
        | Some id ->
            end_ := offset turn.turn_id id; false
        | None ->
            not
              ((turn.status = Interrupted || turn.status = Failed)
               && turn.items_view <> Not_loaded)
      in
      if not skip then
        match !end_ with
        | Some e when e >= !start ->
            groups := (!start, e, Some turn.turn_id) :: !groups;
            start := e
        | _ -> ())
    turns;
  if !start < List.length items then
    groups :=
      (!start, List.length items, None) :: !groups;
  List.rev !groups

let app_config_feedback_pins_hold =
  toggle_edit (Plugin "p") true
  = ("plugins.p", "{\"enabled\":true}", "upsert")
  && max_client_log_size = 1048576
  && feedback_zip_name "2026-12-23T00-00-00Z" 0xab
     = "codex-diagnostics-2026-12-23T00-00-00Z-000000ab.zip"
  && group_turn_items [ ("t1", "a"); ("t1", "b") ]
       [ { turn_id = "t1"; first_item = Some "a";
           last_item = Some "b"; status = Completed;
           items_view = Loaded } ]
     = [ (0, 2, Some "t1") ]
