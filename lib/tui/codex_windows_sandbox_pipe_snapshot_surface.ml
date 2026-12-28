(* Windows sandbox prompts, IDE named-pipe transport and
   transcript snapshot retention surface.  Upstream:
   chatwidget/windows_sandbox_prompts.rs (10 residual
   declarations, cfg windows/test bodies plus non-Windows
   no-op stubs), ide_context/windows_pipe.rs (10) and
   transcript_view/snapshot.rs (10) non-test bodies at
   52baeae.  Host OS/view effects are explicit plans; prompt
   wording, pipe validation order and snapshot retention
   follow upstream.  ococ overlap: none beyond generic
   chooser shapes registered only; sandbox, pipe and
   snapshot policy are codex surface. *)

(* ---- windows_sandbox_prompts.rs ---- *)

(* elevated_windows_sandbox_setup_required *)
let elevated_windows_sandbox_setup_required ~requires_elevated
    ~host_is_local ~elevated_setup_complete =
  requires_elevated && ((not host_is_local) || not elevated_setup_complete)

let sandbox_learn_more =
  "Learn more <https://developers.openai.com/codex/windows>"

let enable_header ~allow_unelevated =
  if allow_unelevated then
    [ "Set up the Codex agent sandbox to protect your files and control network access. "
      ^ sandbox_learn_more ]
  else
    [ "Your organization requires the default Codex agent sandbox to continue. Set it up to protect your files and control network access.";
      sandbox_learn_more ]

type sandbox_item = {
  item_name : string;
  counter : string;
  event : string;
  require_explicit_confirmation : bool;
}

let elevated_item =
  { item_name =
      "Set up default sandbox (requires Administrator permissions)";
    counter = "codex.windows_sandbox.elevated_prompt_accept";
    event = "BeginWindowsSandboxElevatedSetup";
    require_explicit_confirmation = false }

let legacy_item =
  { item_name = "Use non-admin sandbox (higher risk if prompt injected)";
    counter = "codex.windows_sandbox.elevated_prompt_use_legacy";
    event = "BeginWindowsSandboxLegacySetup";
    require_explicit_confirmation = true }

let quit_item counter =
  { item_name = "Quit"; counter; event = "ExitShutdownFirst";
    require_explicit_confirmation = false }

(* open_windows_sandbox_enable_prompt items and cancel
   behavior: a required choice reopens on cancel. *)
let enable_prompt_items ~allow_elevated ~allow_unelevated =
  (if allow_elevated then [ elevated_item ] else [])
  @ (if allow_unelevated then [ legacy_item ] else [])
  @ [ quit_item "codex.windows_sandbox.elevated_prompt_quit" ]

let setup_choice_required ~allow_unelevated ~elevated_required =
  (not allow_unelevated) || elevated_required

let enable_prompt_shown_counter =
  "codex.windows_sandbox.elevated_prompt_shown"

let fallback_header ~allow_unelevated =
  [ "Couldn't set up your sandbox with Administrator permissions"; "" ]
  @ [ if allow_unelevated then
        "You can still use Codex in a non-admin sandbox. It carries greater risk if prompt injected."
      else
        "Your organization requires the default sandbox before Codex can continue." ]
  @ [ sandbox_learn_more ]

let fallback_elevated_item =
  { item_name = "Try setting up admin sandbox again";
    counter = "codex.windows_sandbox.fallback_retry_elevated";
    event = "BeginWindowsSandboxElevatedSetup";
    require_explicit_confirmation = false }

let fallback_legacy_item =
  { item_name = "Use Codex with non-admin sandbox";
    counter = "codex.windows_sandbox.fallback_use_legacy";
    event = "BeginWindowsSandboxLegacySetup";
    require_explicit_confirmation = true }

let fallback_prompt_items ~allow_elevated ~allow_unelevated =
  (if allow_elevated then [ fallback_elevated_item ] else [])
  @ (if allow_unelevated then [ fallback_legacy_item ] else [])
  @ [ quit_item "codex.windows_sandbox.fallback_prompt_quit" ]

(* Non-Windows stubs are no-ops. *)
let sandbox_prompt_supported ~is_windows ~is_test = is_windows || is_test

(* maybe_prompt_windows_sandbox_enable: the "auto" preset,
   with approval policy inherited only for untrusted
   projectless configs. *)
let maybe_prompt_windows_sandbox_enable ~show_now ~sandbox_enabled
    ~elevated_required ~auto_preset_present =
  show_now
  && ((not sandbox_enabled) || elevated_required)
  && auto_preset_present

let inherit_approval_policy ~trust_level_present ~projectless =
  (not trust_level_present) && projectless

(* show_windows_sandbox_setup_status: typing is disabled so
   messages cannot queue under an unexpected mode. *)
let setup_status_effects =
  [ `Disable_composer_input "Input disabled until setup completes.";
    `Reset_status_timer_zero; `Ensure_status_indicator;
    `Hide_interrupt_hint;
    `Set_status ("Setting up sandbox...",
                 Some "Hang tight, this may take a few minutes");
    `Request_redraw ]

let clear_windows_sandbox_setup_status_effects =
  [ `Enable_composer_input; `Hide_status_indicator; `Request_redraw ]

(* ---- ide_context/windows_pipe.rs ---- *)

let bool_true = 1
let bool_false = 0

type windows_pipe_stream = { deadline_ms : int }

(* connect flags: GENERIC_READ|WRITE, share read/write,
   OPEN_EXISTING, overlapped + identification-level SQoS so
   the server cannot impersonate beyond identification. *)
let pipe_connect_flags =
  [ "GENERIC_READ"; "GENERIC_WRITE"; "FILE_SHARE_READ";
    "FILE_SHARE_WRITE"; "OPEN_EXISTING"; "FILE_ATTRIBUTE_NORMAL";
    "FILE_FLAG_OVERLAPPED"; "SECURITY_SQOS_PRESENT";
    "SECURITY_IDENTIFICATION" ]

let pipe_connect_plan ~handle_valid =
  if handle_valid then [ `Validate_pipe_server_owner ]
  else [ `Last_os_error ]

type overlapped_operation = { event_present : bool }

(* OverlappedOperation::new: manual-reset event, initially
   unsignaled. *)
let overlapped_new ~event_valid =
  if event_valid then Ok { event_present = true }
  else Error "last_os_error"

let as_mut_ptr operation = operation.event_present

type wait_result =
  | Wait_object_0
  | Wait_timeout
  | Wait_failed
  | Wait_other of int

type complete_decision =
  | Get_overlapped_result
  | Cancel_and_timeout
  | Complete_error of string

(* complete(): immediate success skips the wait; pending
   waits to the deadline (zero wait after it, so pending I/O
   still flows through cancel_and_timeout). *)
let overlapped_complete ~initial_ok ~error_is_io_pending ~wait =
  if initial_ok then Get_overlapped_result
  else if not error_is_io_pending then Complete_error "last_os_error"
  else
    match wait with
    | Wait_object_0 -> Get_overlapped_result
    | Wait_timeout -> Cancel_and_timeout
    | Wait_failed -> Complete_error "last_os_error"
    | Wait_other other ->
        Complete_error
          ("unexpected WaitForSingleObject result: "
           ^ string_of_int other)

let timeout_io_error = "timed out waiting for IDE context"

(* cancel_and_timeout: ERROR_NOT_FOUND means the operation
   completed before cancellation; drain without waiting so
   the timeout path cannot block past the deadline. *)
let cancel_and_timeout ~cancel_ok ~cancel_error_is_not_found =
  if cancel_ok then [ `Drain_waiting; `Timeout_error ]
  else if cancel_error_is_not_found then
    [ `Drain_nonblocking; `Timeout_error ]
  else [ `Cancel_error ]

type token_user_buffer = { buffer_len : int }

let token_user_buffer_too_small = "token user buffer is too small"

(* TokenUserBuffer::sid size guard (unaligned header read
   upstream). *)
let token_user_sid ~buffer_len ~header_size =
  if buffer_len < header_size then Error token_user_buffer_too_small
  else Ok `Sid

let pipe_owner_mismatch_error =
  "IDE context provider is not owned by the current user"

(* validate_pipe_server_owner order: server pid, open
   process (query-limited), both tokens, EqualSid. *)
let validate_pipe_server_owner ~pid_ok ~process_ok ~tokens_ok
    ~sids_equal =
  if not pid_ok then Error "last_os_error"
  else if not process_ok then Error "last_os_error"
  else if not tokens_ok then Error "last_os_error"
  else if not sids_equal then Error pipe_owner_mismatch_error
  else Ok ()

(* open_process_token: TOKEN_QUERY only. *)
let open_process_token ~result_ok =
  if result_ok then Ok `Token else Error "last_os_error"

(* token_user two-call sizing: probe length, allocate, fill;
   a zero probe length is an OS error. *)
let token_user_plan ~probe_length ~fill_ok =
  if probe_length = 0 then Error "last_os_error"
  else if not fill_ok then Error "last_os_error"
  else Ok probe_length

(* remaining_timeout_ms *)
let remaining_timeout_ms ~now_ms ~deadline_ms =
  if now_ms >= deadline_ms then 0 else max 1 (deadline_ms - now_ms)

(* Empty reads/writes complete immediately; lengths clamp to
   u32::MAX. *)
let pipe_transfer_len length = max 0 length

(* ---- transcript_view/snapshot.rs ---- *)

type view_snapshot = {
  aligned_y : int option;
  cells : string list;
  pinned : (string * string) list;
  activities : (string * string list) list;
  search_live : string option;
}

(* visible_dot_message: newest visible Dot message id, from
   the snapshot revision when held. *)
let visible_dot_message ~visible_ids_newest_first =
  match visible_ids_newest_first with
  | [] -> None
  | ids -> List.find_opt (fun id -> id <> None) ids |> Option.join

type refresh_dot_decision =
  | Keep_reading
  | Rebind_to_index of int
  | Jump_to_latest
  | Jump_to_entry of int

(* refresh_dot_reading: a copied selection keeps its
   original text; an ordinary anchor follows edits by ID; a
   deleted message cannot keep the old revision alive. *)
let refresh_dot_reading ~held_snapshot ~is_reading ~found_index
    ~cells_empty ~anchor_index ~cells_len =
  if (not held_snapshot) || not is_reading then Keep_reading
  else
    match found_index with
    | Some index -> Rebind_to_index index
    | None ->
        if cells_empty then Jump_to_latest
        else Jump_to_entry (min anchor_index (cells_len - 1))

(* snapshot()/snapshot_mut(): selection snapshot wins over
   held reading. *)
let snapshot_source ~selection_present ~held_present =
  if selection_present then `Selection
  else if held_present then `Held_reading
  else `None

(* snapshot_cells clones the handle, not the cells. *)
let snapshot_cells snapshot =
  match snapshot with Some snapshot -> Some snapshot.cells | None -> None

(* capture_snapshot pinning: visible layouts/activities, the
   live layout, and the search anchor's underlying revision
   even when the hit moved offscreen, so selection never
   retains a temporary expansion.  Pinned layouts respect
   manual disclosures; Find expansion applies at display. *)
let capture_snapshot ~existing ~cells ~visible ~live ~search_anchor
    ~aligned_y ~search_live =
  let pinned =
    (match existing with Some s -> s.pinned | None -> [])
    @ List.map (fun (key, layout, _) -> (key, layout)) visible
    @ (match live with Some layout -> [ ("live", layout) ] | None -> [])
    @ (match search_anchor with
       | Some (key, layout) -> [ (key, layout) ]
       | None -> [])
  in
  let activities =
    (match existing with Some s -> s.activities | None -> [])
    @ List.map (fun (key, _, ids) -> (key, ids)) visible
  in
  { aligned_y; cells; pinned; activities; search_live }

type take_for_replay_decision =
  | Hold_reading_snapshot
  | Clear_visible
  | Take_as_is

(* take_for_replay: hold the exact revision across a fresh
   subscription; a following view with unloaded history and
   no alignment clears visible rows. *)
let take_for_replay ~is_reading ~has_snapshot ~following
    ~has_unloaded_history ~aligned =
  if is_reading && not has_snapshot then Hold_reading_snapshot
  else if following && has_unloaded_history && not aligned then
    Clear_visible
  else Take_as_is

(* restore_after_replay: only when replay may not have
   output; the live key becomes non-cacheable at this width. *)
let restore_after_replay ~replay_may_have_output =
  if replay_may_have_output then []
  else [ `Set_last_tail; `Set_live_key_non_cacheable ]

type hold_live_decision =
  | Keep_selection
  | Release_reading
  | Capture_and_pin
  | Capture_without_anchor
  | Rejoin_current of int
  | Keep_held

(* hold_live_reading: keep a live/mutable/replaced revision
   while reading inside it; pause new output on scroll for
   aligned views; navigation rejoins surviving cells. *)
let hold_live_reading ~selection_present ~is_reading ~anchor_is_live
    ~mutable_cell ~held_has_anchor ~aligned ~search_active
    ~visible_dot ~held_present ~surviving_index =
  if selection_present then Keep_selection
  else if not is_reading then Release_reading
  else if anchor_is_live || mutable_cell then
    if held_has_anchor then Keep_held else Capture_and_pin
  else if aligned && not search_active && not visible_dot then
    if held_present then Keep_held else Capture_without_anchor
  else if held_present then
    match surviving_index with
    | Some index -> Rejoin_current index
    | None -> Keep_held
  else Keep_held

(* release_live_reading refreshes held search offsets. *)
let release_live_reading ~held_present =
  if held_present then [ `Invalidate_held_search ] else []

(* rewrap_snapshot: dot-frame layouts drop out; the rest and
   search-live rewrap to the new width. *)
let rewrap_snapshot snapshot ~width ~is_dot_frame ~rewrap =
  { snapshot with
    pinned =
      List.filter_map
        (fun (key, layout) ->
          if is_dot_frame layout then None
          else Some (key, rewrap layout width))
        snapshot.pinned;
    search_live =
      (match snapshot.search_live with
       | Some layout -> Some (rewrap layout width)
       | None -> None) }
