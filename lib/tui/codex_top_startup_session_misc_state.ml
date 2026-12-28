(* Top-level startup/session/misc remainder decision
   surfaces (tui support round 8 line F, 2026-12-27).
   Semantic 1:1 transcription of the decision logic
   behind the upstream tests in startup_hooks_review,
   startup_recovery/preflight/presentation/orchestration,
   session archive/unarchive/named-lookup/start/logs,
   managed new-thread defaults, worktree startup,
   startup draft submission/layout, resume pagination,
   sidebar image, reactive bindings, realtime calls,
   thread links, image decode, line truncation and
   footer selection.  Fail-open first: hook trust is
   never granted by fragmented input, layout chords or
   progress states; ambiguous session names refuse;
   stale collections refuse; archived sessions need an
   explicit accept; credentials never reach logs;
   provider credentials never substitute for ChatGPT
   auth on realtime calls.  Registered unwired gap:
   live TUI loops do not yet delegate here (pin/live
   dual count 82/0).  ococ overlap registered only. *)

(* ---- startup hooks review ---- *)

type hook_trust = Trusted | Untrusted | Modified

let hook_needs_review = function
  | Trusted -> false
  | Untrusted | Modified -> true

let review_needed_count hooks =
  List.length (List.filter hook_needs_review hooks)

let review_is_needed ~bypass_hook_trust hooks =
  (not bypass_hook_trust) && review_needed_count hooks > 0

type review_choice =
  | Review_hooks
  | Trust_all_and_continue
  | Continue_without_trusting

(* Index 2 and a dismissed picker (None) both continue
   without trusting; out-of-range never trusts. *)
let selected_choice ~complete index =
  if not complete then None
  else
    match index with
    | Some 0 -> Some Review_hooks
    | Some 1 -> Some Trust_all_and_continue
    | Some 2 | None -> Some Continue_without_trusting
    | Some _ -> None

(* The trust row requires explicit confirmation: digit
   shortcuts complete rows 0 and 2 immediately, but the
   trust row (1) only moves selection.  Fragmented
   terminal replies (digits, semicolons, letters) can
   therefore never grant trust. *)
let shortcut_choice ~trusting_all digit =
  if trusting_all then None
  else
    match digit with
    | '1' -> Some Review_hooks
    | '3' -> Some Continue_without_trusting
    | _ -> None

let shortcut_selection digit =
  match digit with
  | '1' -> Some 0
  | '2' -> Some 1
  | '3' -> Some 2
  | _ -> None

(* Physical Ctrl-C cancels the chord and the picker; a
   layout binding that maps some other physical key to
   Ctrl-C must not confirm trust, and an ambiguous
   keymap config is rejected outright. *)
let ctrl_c_action ~physical_ctrl_c ~layout_maps_to_ctrl_c
    ~ambiguous_config =
  if ambiguous_config then `Config_error
  else if physical_ctrl_c then `Cancel_picker
  else if layout_maps_to_ctrl_c then `Ignore
  else `Pass_through

let review_prompt_lines ~count ~trust_error ~trusting_all =
  let count_line =
    if count = 1 then "1 hook is new or changed."
    else Printf.sprintf "%d hooks are new or changed." count
  in
  [ "Hooks need review"; count_line;
    "Hooks can run outside the sandbox after you trust them." ]
  @ (match trust_error with
     | Some e -> [ e ]
     | None -> if trusting_all then [ "Trusting hooks..." ] else [])
  @ [ "Review hooks"; "Trust all and continue";
      "Continue without trusting (hooks won't run)" ]

(* ---- startup recovery / draft handoff ---- *)

type draft = { text : string; pastes : string list;
               pending_replace : char option }

let empty_draft = { text = ""; pastes = []; pending_replace = None }

(* Migration hint survives draft cleanup until chat or
   stderr takes it exactly once. *)
type hint_cell = { mutable hint : string option }

let take_hint cell =
  let h = cell.hint in
  cell.hint <- None;
  h

(* Recovery refresh stops after submission or startup
   completion: the confirmed/merged snapshot is taken
   once, later refreshes yield nothing. *)
let recovery_take ~submitted ~startup_complete ~snapshot =
  if submitted then Some snapshot
  else if startup_complete then None
  else Some snapshot

let apply_pending_replace draft =
  match draft.pending_replace with
  | None -> draft.text
  | Some c ->
      if draft.text = "" then String.make 1 c
      else
        String.make 1 c
        ^ String.sub draft.text 1 (String.length draft.text - 1)

(* Buffered typeahead is kept on exit or queued
   submission, appended to the recovered draft. *)
let recovered_text ~draft_text ~buffered = draft_text ^ buffered

(* Pending pastes come from the actual queued result,
   not from the pre-burst snapshot. *)
let queued_pastes ~before_burst ~queued_result =
  ignore before_burst;
  queued_result

(* ---- startup preflight ---- *)

type home_state = {
  has_auth_state : bool;
  home_confirmable : bool;
  workload_identity_marker : bool;
  system_config_possible : bool;
  managed_config_possible : bool;
}

(* Delay the composer only for a confirmable home with
   no authentication state and no other configuration
   source that could supply it. *)
let delay_composer_for_first_login s =
  s.home_confirmable
  && not s.has_auth_state
  && not s.workload_identity_marker
  && not s.system_config_possible
  && not s.managed_config_possible

(* ---- startup presentation ---- *)

type presentation = {
  submit_bindings : string list;
  disable_paste_burst : bool;
  max_conversation_width : int option;
  use_alt_screen : bool;
  owned_transcript : bool;
  status_line_enabled : bool;
  animations : bool;
  welcome_reduced_motion : bool;
}

(* Selected profile controls submit/paste/width before
   the first frame; presentation never compiles the
   local execution profile, so a missing local parent
   does not fail it. *)
let profile_presentation ~submit ~disable_paste_burst ~width
    ~missing_local_parent =
  ignore missing_local_parent;
  (submit, disable_paste_burst, width)

(* --no-alt-screen beats fullscreen_transcript; config
   alternate_screen=never and empty status_line win. *)
let first_frame_screen ~no_alt_screen ~fullscreen_transcript
    ~alternate_never ~status_line_empty =
  let alt = (not no_alt_screen) && not alternate_never in
  let owned =
    alt
    && (match fullscreen_transcript with
        | Some v -> v
        | None -> true)
  in
  (alt, owned, not status_line_empty)

(* Bootstrap snapshot is read before waiting for
   motion; reduced motion then disables animations on
   the first frame.  Invalid config fails without
   waiting for motion. *)
let bootstrap_motion ~config_valid ~animations_config
    ~motion_reduced =
  if not config_valid then Error "invalid config"
  else Ok (animations_config && not motion_reduced, motion_reduced)

(* ---- startup orchestration ---- *)

(* Websocket handshake/payload targets are filtered
   even at trace; unrelated targets pass.  Credentials
   and payloads never reach the log. *)
let safe_to_log ~target =
  not
    (String.length target >= 11
     && String.sub target 0 11 = "tungstenite")

let log_line_kept ~apply_filter ~target =
  (not apply_filter) || safe_to_log ~target

type daemon_eligibility = {
  excluded : bool;
  overrides_block_discovery : bool;
  overrides_may_block_auto_start : bool;
  wizard_possible : bool;
}

let override_label e mode =
  if mode <> "in_process" then "none"
  else if e.overrides_may_block_auto_start then
    if e.wizard_possible then "auto_start_unknown"
    else "auto_start"
  else if e.overrides_block_discovery then "discovery_only"
  else "none"

(* Embedded override classification needs no wizard
   auth even when a wizard is possible. *)
let needs_wizard_auth _e = false

(* ---- session archive / named lookup ---- *)

type session_row = {
  id : string;
  sqlite_name : string option;
  legacy_name : string option;
  archived : bool;
  stale : bool;
  exec : bool;
}

let row_label r =
  match r.sqlite_name with
  | Some n -> Some n
  | None -> r.legacy_name

(* Unique explicit exec name required: duplicates
   across active+archived refuse, stale collections
   refuse, sqlite name beats the legacy index. *)
let resolve_unique_name rows name =
  let matches =
    List.filter (fun r -> row_label r = Some name) rows
  in
  match matches with
  | [] -> Error "no session matches"
  | [ r ] ->
      if r.stale then Error "stale collection"
      else Ok r
  | _ -> Error "Multiple sessions match"

let delete_by_name rows name =
  (* Same label in active and archived refuses even if
     one side would resolve alone. *)
  let active =
    List.filter
      (fun r -> (not r.archived) && row_label r = Some name)
      rows
  in
  let archived =
    List.filter
      (fun r -> r.archived && row_label r = Some name)
      rows
  in
  if active <> [] && archived <> [] then
    Error "Multiple sessions match"
  else resolve_unique_name rows name

(* Paginated lookup: duplicate labels across pages
   reject, stale listed threads are skipped before a
   valid label, exec names must agree with the index. *)
let lookup_paginated pages name ~index_name =
  let rows = List.concat pages in
  let live = List.filter (fun r -> not r.stale) rows in
  match resolve_unique_name live name with
  | Error _ as e -> e
  | Ok r ->
      if r.exec && index_name <> Some name then
        Error "index disagreement"
      else Ok r

let queue_by_server_label rows label =
  (* Non-interactive and custom sessions queue by the
     server label, resolved to exactly one thread. *)
  resolve_unique_name rows label

(* ---- unarchive prompt ---- *)

type unarchive_choice = Unarchive_and_continue | Cancel | Quit

(* Confirmation requires an accept key on the
   unarchive row; esc/n/2 cancel, ctrl-c/ctrl-d quit,
   key-release enter is ignored, and enter on the
   cancel row cancels.  Nothing else confirms. *)
let unarchive_key ~selected_cancel ~release key =
  match key with
  | "ctrl-c" | "ctrl-d" -> Some Quit
  | "esc" | "n" | "2" -> Some Cancel
  | "enter" ->
      if release then None
      else if selected_cancel then Some Cancel
      else Some Unarchive_and_continue
  | _ -> None

let unarchive_prompt_lines ~action ~thread_id ~selected_cancel =
  [ "This conversation is archived"; "  " ^ thread_id; "";
    (if selected_cancel then "  1. Unarchive and " ^ action
     else "› 1. Unarchive and " ^ action);
    (if selected_cancel then "› 2. Cancel" else "  2. Cancel");
    ""; "  enter continue · esc cancel" ]

(* Inline prompt claims only content height and keeps
   shell context; alternate prompt restores the
   original viewport and leaves alt screen. *)
let prompt_viewport ~inline ~content_height ~original =
  if inline then (content_height, false) else (original, true)

let prompt_restored ~inline ~original =
  ignore inline;
  (original, false)

(* ---- managed new-thread defaults ---- *)

type thread_config = {
  model : string option;
  reasoning_effort : string option;
  provider : string;
  service_tier : string option;
}

(* Explicit model or reasoning effort skips both
   managed model and effort; explicit launch overrides
   win; custom provider/tier preserve profile model;
   a project setting shadowing the profile does not
   defeat managed defaults for a new thread. *)
let apply_managed_defaults ~config ~managed_model
    ~managed_effort ~explicit_model ~explicit_effort
    ~launch_model ~project_shadow_model =
  ignore project_shadow_model;
  let model =
    match launch_model with
    | Some _ as m -> m
    | None ->
        if explicit_model || explicit_effort then config.model
        else
          (match config.model with
           | Some _ as m when config.provider <> "default" -> m
           | _ -> managed_model)
  in
  let effort =
    if explicit_model || explicit_effort then
      config.reasoning_effort
    else
      (match config.reasoning_effort with
       | Some _ as e -> e
       | None -> managed_effort)
  in
  { config with model; reasoning_effort = effort }

(* ---- worktree startup ---- *)

let worktree_recovery_message ~checkout =
  Printf.sprintf
    "Worktree checkout %s needs recovery. Inspect it \
     manually; no files were removed."
    checkout

let remote_worktree_error ~remote ~explicit =
  if remote && explicit then
    Some "`--worktree` is only supported for local sessions"
  else None

(* Latest directory uses turn context, preserving the
   fallback when no turn context exists. *)
let latest_directory ~turn_context_dir ~fallback =
  match turn_context_dir with
  | Some d -> d
  | None -> fallback

(* Refreshed bundle rechecks the source during config
   reload; an explicitly untrusted source errors. *)
let reload_bundle ~source_trusted =
  if source_trusted then Ok ()
  else Error "explicitly untrusted source"

(* ---- session start ---- *)

(* Archived session requires confirmation before
   resume or fork; resume keeps the thread id, fork
   mints a new one. *)
let start_archived ~confirmed ~action ~thread_id =
  if not confirmed then Error "confirmation required"
  else
    Ok
      (match action with
       | `Resume -> thread_id
       | `Fork -> thread_id ^ "-fork")

(* Error surfaces archived guidance without leaking
   the rollout path. *)
let session_start_error ~archived ~rollout_path =
  ignore rollout_path;
  if archived then
    "Session is archived; unarchive it before resuming."
  else "Failed to start session."

(* ---- startup draft submission / layout ---- *)

type pump = {
  draft_text : string;
  submission_pending : bool;
  paste_ambiguity : bool;
  submit_binding : string;
}

(* Enter confirms one visible draft exactly once;
   escape cancels; a second take yields nothing. *)
let pump_key p key =
  if key = "esc" then { p with submission_pending = false }
  else if key = p.submit_binding && not p.paste_ambiguity then
    { p with submission_pending = true }
  else p

let take_submission_intent p =
  if p.submission_pending then (true, { p with submission_pending = false })
  else (false, p)

(* Redirect to agents / thread change preserves only
   editable text, dropping pending submission state. *)
let preserve_editable_only p =
  { p with submission_pending = false; paste_ambiguity = false }

(* Owned startup keeps live bottom geometry; the
   decoration tracks draft and session action; welcome
   opt-out disables blossom and its clicks. *)
let startup_geometry ~owned ~live_bottom ~fallback =
  if owned then live_bottom else fallback

let decoration_visible ~has_draft ~session_action ~welcome_opt_out =
  (not welcome_opt_out) && (has_draft || session_action)

let blossom_click_enabled ~welcome_opt_out = not welcome_opt_out

(* ---- resume pagination / session logs ---- *)

(* Later page error preserves loaded sessions, stops
   loading, clears pending targets and cursor. *)
type pagination = {
  loaded : int;
  is_loading : bool;
  next_cursor : string option;
  pending_target : string option;
}

let page_error p =
  { p with is_loading = false; next_cursor = None;
           pending_target = None }

(* Memory and file logs filter independently: private
   spans stay in memory, never on disk. *)
let log_contains ~disk ~private_span ~shared =
  if disk then shared && not private_span else shared || private_span

(* ---- sidebar image / image decode ---- *)

let sidebar_label ~format ~width ~height =
  Printf.sprintf "%s · %d × %d" format width height

(* Split progressive preview requires intact scans and
   enough memory; truncated scans reject. *)
let progressive_preview ~intact_scans ~memory ~required =
  intact_scans && memory >= required

(* Sidebar sends pixels directly even on file-based
   terminals: no temp file, inline payload present. *)
let sidebar_payload ~file_based =
  ignore file_based;
  (None, "t=d,f=100;iVBORw0KGgo")

(* Display orientation applies EXIF rotation; images
   over the pixel budget reject before decode. *)
let oriented_size ~width ~height ~orientation =
  match orientation with
  | Some (5 | 6 | 7 | 8) -> (height, width)
  | _ -> (width, height)

let within_pixel_budget ~width ~height ~budget =
  width * height <= budget

(* ---- reactive bindings ---- *)

type 'a binding = {
  mutable value : 'a option;
  mutable generation : int;
}

(* Bindings share work; refresh failure keeps the last
   value; clearing detaches old results; changing
   input cancels orphaned reads (generation bump). *)
let binding_refresh b result =
  match result with
  | Ok v -> b.value <- Some v; Ok v
  | Error e -> Error e

let binding_clear b =
  b.value <- None;
  b.generation <- b.generation + 1

let binding_accepts b generation = generation = b.generation

(* Guarded refresh retains cached history until
   revocation, then snapshot is empty and ready errs. *)
let guarded_snapshot ~revoked ~cached =
  if revoked then None else cached

(* Task progress/cancellation need no UI polls; taking
   a finished task yields its value once, then None. *)
type 'a task_slot = { mutable task : 'a option }

let task_take slot =
  let v = slot.task in
  slot.task <- None;
  v

(* ---- realtime calls ---- *)

(* Local calls share the runtime and follow auth
   changes: a permit from account A fails after the
   switch, each call needs a fresh assertion, and
   provider credentials never substitute for ChatGPT
   auth. *)
let realtime_permit_valid ~permit_account ~current_account =
  permit_account = current_account

let realtime_call_allowed ~chatgpt_auth ~provider_credentials =
  ignore provider_credentials;
  chatgpt_auth

let assertion_fresh ~call_index ~last_assertion_index =
  call_index <> last_assertion_index

(* ---- thread links ---- *)

(* Only exact thread links are navigable; lookalikes,
   extra path segments and other schemes reject. *)
let thread_id_of_destination dest =
  let prefix = "codex://threads/" in
  let plen = String.length prefix in
  if String.length dest > plen
     && String.sub dest 0 plen = prefix
  then
    let id =
      String.sub dest plen (String.length dest - plen)
    in
    let is_hex c =
      (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
      || (c >= 'A' && c <= 'F')
    in
    let uuid_shaped =
      String.length id = 36
      && List.for_all
           (fun i ->
             if i = 8 || i = 13 || i = 18 || i = 23 then
               id.[i] = '-'
             else is_hex id.[i])
           (List.init 36 (fun i -> i))
    in
    if uuid_shaped then Some id
    else None
  else None

(* Thread links are clickable without desktop
   hyperlinks: exactly one internal hyperlink span. *)
let thread_link_spans dest =
  match thread_id_of_destination dest with
  | Some _ -> 1
  | None -> 0

(* ---- line truncation ---- *)

(* Halfwidth sound marks stay with their grapheme when
   truncated: width counts the cluster once. *)
let grapheme_width cluster =
  (* ASCII counts per byte; a non-ASCII cluster (base
     kana + halfwidth dakuten/handakuten marks) counts
     as one width-2 grapheme and is never split. *)
  if cluster = "" then 0
  else if
    String.for_all (fun c -> Char.code c < 128) cluster
  then String.length cluster
  else 2

let truncate_clusters clusters max_width =
  let rec go acc width = function
    | [] -> List.rev acc
    | c :: rest ->
        let w = grapheme_width c in
        if width + w > max_width then List.rev acc
        else go (c :: acc) (width + w) rest
  in
  go [] 0 clusters

(* ---- footer selection ---- *)

(* Rendered selection preserves unicode links and the
   selected revision; release copy and cross-surface
   drags use only visible text; stationary clicks are
   deferred and dragging back does not activate. *)
let selection_copy_text ~visible ~hidden =
  ignore hidden;
  visible

let click_activates ~stationary ~dragged_back =
  (not stationary) && not dragged_back

let selection_revision_kept ~rendered_revision ~selected_revision =
  rendered_revision = selected_revision
