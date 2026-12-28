(* Semantic round 18, part B (T8 appserver): cloud backend bodies,
   schema generation bodies, crate goldens semantics, differential
   scan registry extension, precision corners.  Companion to
   codex_appserver_thread_daemon_remote.ml (thread/daemon/remote-control); split only for
   the 2000-line new-file cap.  Pure folds / decision functions /
   ordered plans only: nothing dials cloud, emits schema to disk, or
   runs a login/dialogue flow (12h hard rule to 2026-12-24 07:36
   CST).  All 1:1 first, masking later: upstream embedded constants/
   endpoints in scope are copied verbatim; no credential value
   exists in this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Cloud    app-server-client/src/cloud_backend/mod.rs, idle.rs,
                parked.rs, auth.rs, realtime.rs;
                app-server-client/src/cloud.rs
   - Schema   app-server-protocol/src/export.rs
   - Goldens  per-crate counts measured locally + insta semantics
   - Differential_scan  registry extension, registration only
   - Precision  constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry); Codex_appserver_thread_daemon_remote helpers (trim/starts_with/
   basename/file_stem/extension/sort_dedupe).  ococ has no cloud
   backend, schema generator or insta suite, so those bodies are new
   writes over the reused shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

(* ---------------------------------------------------------------- *)
(* Cloud: cloud_backend mod/idle/parked + cloud.rs surface.        *)
(* ---------------------------------------------------------------- *)

module Cloud = struct
  let origin = "https://codex-cloud-backend.chatgpt.com"
  let reopen_cloud_thread =
    "Cloud stream ended. Reopen the conversation to reconnect."

  let sign_in_again =
    "Your cloud sign-in changed or expired. Sign in again to access this \
     conversation."

  let recovery_failed =
    "Cloud could not restore the reply stream for this conversation."

  let cloud_recovery_network_blocked =
    "The current network policy blocks cloud reconnection."

  let max_recovery_backoff_secs = 30
  let prepared_event_limit = 8
  let realtime_request_timeout_secs = 30
  let reserved_frames_cap = 256
  let idle_stable_secs = 15
  let idle_offer_attach_timeout_secs = 8
  let worker_channel_capacity = 32

  (* set_active: refresh/restored-turn/probe/catching-up/turn-revision/
     reservation/reserved-frames all reset on every install or
     unload; generation wrapping-increments only when installing
     Some; attached flag mirrors active.is_some().  The last observed
     status is kept through EOF until unload (not reset here). *)
  type active_state = {
    generation : int;
    catching_up : bool;
    turn_revision : int;
    reserved_frames : int;
    attached : bool;
  }

  let set_active state ~installing =
    { generation =
        (if installing then state.generation + 1 else state.generation);
      catching_up = false;
      turn_revision = 0;
      reserved_frames = 0;
      attached = installing }

  (* next_foreground_event: a held idle-recovery open is awaited
     first; permit check, then prepared-stream check (reply-stream
     error wording), then commit through the ack -- a closed ack
     (caller timed out) drops the stream uninstalled; install sets
     catching_up when an active attachment exists.  Without a held
     open it is plain forward_next. *)
  let next_foreground_plan ~held =
    if held then
      [ "await held open; take root; held=None";
        "check_permit else ack Err(reason)";
        "check_prepared_stream else ack Err(reply_stream_error)";
        "ack Ok(()) else drop stream uninstalled";
        "installed=now; observed_idle=None; supersede stream loss";
        "install(root, stream, first, restored_turn_id)";
        "catching_up = active.is_some()" ]
    else [ "forward_next(output)" ]

  (* replay_reserved_frames drains in arrival order through
     forward_active. *)
  let replay_reserved_frames frames = frames

  (* forward_next pending-recovery branch: only with no active
     attachment; permit failure and open failure both collapse to
     the loss reason; success installs, then notifies connected
     unless idle was already observed false (a same-thread attach
     can stay quiet). *)
  let forward_pending_plan =
    [ "active none + idle pending: await open; pending=None";
      "permit check maps failure to None reason";
      "ok: installed=now; install(restored=None); notify_connected \
       unless observed_idle=Some(false)";
      "err: state=Inactive; report_loss(root, reason)" ]

  (* Reserved (speculative snapshot) forwarding: inventory changes
     (archived/unarchived/refresh) with no thread status pass through
     immediately; other frames are held, and at 256 held frames the
     reservation is dropped so a busy stream wins; stream end
     replays held frames and makes the ended frame the known
     disconnect on the next write poll. *)
  type reserved_frame = Inventory_pass | Held_frame | Stream_ended

  let reserved_frame_action ~held_count frame =
    match frame with
    | Inventory_pass -> "forward_active immediately"
    | Held_frame ->
        if held_count + 1 >= reserved_frames_cap then
          "push; drop reservation (cap 256)"
        else "push to reserved_frames"
    | Stream_ended ->
        "replace stream with ended frame; replay reserved; drop reservation"

  (* Catching-up drain: only immediately-available frames are
     forwarded (one per poll); a completed restored turn with no
     ready frame refreshes history; otherwise catching_up clears and
     CaughtUp + ThreadStreamReconnected are published.  A suspended
     probe with a newer active turn skips the drain so navigation
     parks the newer reply. *)
  let catching_up_decision ~ready_frame ~completed_turn ~probe_suspended
      ~active_turn =
    if completed_turn && probe_suspended && active_turn then
      "await next frame (park newer reply on navigation)"
    else if ready_frame then "forward one ready frame"
    else if completed_turn then "refresh_history(completed turn)"
    else "catching_up=false; state=CaughtUp(id); ThreadStreamReconnected(id)"

  (* Stream-end handling: voice unloaded; idle state Inactive;
     attempts reset only when the stream lived >= 15s (or install
     time unknown); a recovery offer needs observed_idle=true, no
     completed turn, stability, and a transient error; the reported
     reason prefers blocked-recovery wording, else REOPEN for
     non-transient errors, else None (will_retry). *)
  let stream_end_decision ~lived_secs ~observed_idle ~completed_turn
      ~transient ~blocked_reason =
    let stable =
      match lived_secs with None -> true | Some s -> s >= idle_stable_secs
    in
    let offer = observed_idle && (not completed_turn) && stable && transient in
    let reason =
      match blocked_reason with
      | Some _ -> blocked_reason
      | None -> if transient then None else Some reopen_cloud_thread
    in
    (stable, offer, reason)

  (* refresh_history: takes the active attachment, resets idle
     recovery, unloads voice, reports loss for the turn, unloads. *)
  let refresh_history_plan =
    [ "active.take() else return";
      "idle.reset()";
      "unload_voice(thread_id)";
      "report_loss_for_turn(id, turn_id, reason=None)";
      "set_active(None)" ]

  (* report_loss_for_turn: loss recorded first; unsupported-recovery
     login forces the REOPEN reason; will_retry is exactly
     reason.is_none(); turn id stamped when present. *)
  let report_loss ~reason ~supports_recovery ~turn_id =
    let reason =
      match reason with
      | Some _ -> reason
      | None -> if supports_recovery then None else Some reopen_cloud_thread
    in
    J.Object
      [ ("message", J.String (Option.value reason ~default:reopen_cloud_thread));
        ("willRetry", J.Bool (reason = None));
        ("turnId", J.opt_string turn_id) ]

  (* while_listening: biased select, the future wins ties over
     forwarding the next event. *)
  let while_listening_plan =
    [ "pin future; loop biased select: future ready -> return; \
       next_event -> continue" ]

  (* open_attachment: an already-admitted turn needs no new stream
     (Ok None); otherwise open while listening and validate the
     first frame, mapping stream failure to the activation wording. *)
  let activation_stream_error =
    "Cloud conversation activated but its stream did not connect. Reopen \
     it before sending."

  let open_attachment_plan ~already_admitted =
    if already_admitted then [ "Ok(None): turn already admitted" ]
    else
      [ "stream = while_listening(open)";
        "first = check_reply_stream else activation_stream_error";
        "Ok(Some((stream, first)))" ]

  (* prepare_replacement order: poll outgoing turn, reset idle,
     supersede stream loss, park outgoing, unload voice for the old
     attachment and notify released only when it is a different
     thread, clear latest status.  install_replacement is prepare
     then install with no restored turn. *)
  let prepare_replacement_plan ~old_thread ~new_thread =
    [ "checking = poll_outgoing_turn(output)";
      "idle.reset()";
      "stream_losses.supersede(new_id)";
      "park_outgoing(checking)" ]
    @ (match old_thread with
       | None -> []
       | Some old ->
           [ "unload_voice(" ^ old ^ ")" ]
           @ if old <> new_thread then [ "notify_released(" ^ old ^ ")" ]
             else [])
    @ [ "latest_status = None" ]

  let unload_voice_plan ~has_voice ~thread_id =
    if has_voice then [ "voice.send(Unload(" ^ thread_id ^ "))" ] else []

  (* start_worker: viewer is (non-blank user_id, login account);
     channel capacity 32; idle recovery constructed with the
     reconnect handle; worker spawned, Cloud client returned. *)
  let start_worker_viewer ~user_id ~account =
    match user_id with
    | Some user when H.trim user <> "" -> Some (user, account)
    | _ -> None

  let start_worker_plan =
    [ "viewer = non-blank user_id.map(|u| (u, login.account))";
      "channel_with_native(capacity=32, client, viewer, title, plugins)";
      "requests { client, account, user_config_files, loaded=None, \
       warned_partial_history=None }";
      "replies { idle=Recovery::new(reconnect, client, login), .. }";
      "spawn run_worker(commands, requests, replies, output)" ]

  (* run_worker_with_prepared select arms (biased order as written):
     visibility change (retain preloads, release newly-visible
     settings-changed streams not preloaded), preload commit (only
     when not interrupted), output closed breaks, next event,
     commands.  Voice worker is spawned first with its own stop
     oneshot. *)
  let run_worker_plan =
    [ "spawn realtime voice worker (unbounded commands + stop oneshot)";
      "visibility.mark_changed(); previous = {}";
      "select: visibility.changed -> retain preloads, notify_released \
       newly visible + settings_changed + not preloaded, previous=visible";
      "select: preloads.next (if not interrupted) -> commit.install";
      "select: output.closed -> break";
      "select: replies.next_event -> continue";
      "select: commands -> dispatch (prepared resume honoured)" ]

  (* idle::blocked_recovery: RPC status codes 5/7/16 only. *)
  let blocked_recovery = function
    | Some 5 -> Some "Cloud could not find this conversation."
    | Some 7 ->
        Some "Your account no longer has access to this cloud conversation."
    | Some 16 -> Some sign_in_again
    | _ -> None

  (* supports_recovery: ChatGPT OAuth modes only, not API key / PAT. *)
  let supports_recovery = function
    | "chatgpt" | "chatgptAuthTokens" -> true
    | _ -> false

  (* reply_stream_error: Timeout and RPC code 4 are TimedOut; other
     transient errors ConnectionAborted; the rest Other with blocked
     wording or RECOVERY_FAILED. *)
  type cloud_error_kind =
    | Err_timeout
    | Err_rpc of int
    | Err_transient
    | Err_other

  let reply_stream_error = function
    | Err_timeout -> "TimedOut"
    | Err_rpc 4 -> "TimedOut"
    | Err_transient -> "ConnectionAborted"
    | Err_rpc code ->
        "Other: "
        ^ Option.value (blocked_recovery (Some code)) ~default:recovery_failed
    | Err_other -> "Other: " ^ recovery_failed

  (* check_permit maps any permit rejection to the network-blocked
     wording; history_login only answers for the held root. *)
  let check_permit ~permit_ok =
    if permit_ok then Ok () else Error cloud_recovery_network_blocked

  let history_login ~held_root ~thread_id =
    match held_root with
    | Some root when root = thread_id -> true
    | _ -> false

  (* observe_busy: observed_idle=false; Connected(root) downgrades
     to Opening(root) because a status can overtake the wakeup.
     notify_connected is the inverse Opening->Connected transition
     for the same root and only then emits ThreadStreamReconnected. *)
  let observe_busy_state = function
    | "connected" -> "opening"
    | other -> other

  let notify_connected ~state ~state_root ~id =
    state = "opening" && state_root = id

  (* offer: no-op without recovery support; publishes Offered, the
     pending open waits for Opening with the SAME Arc (ptr_eq),
     attaches under the frozen login permit with an 8s timeout, and
     collapses failures to None except a reasoned failure which
     keeps its wording or the several-attempts fallback. *)
  let offer_plan ~supports =
    if not supports then []
    else
      [ "state = Offered(root)";
        "wait Opening(id) with Arc::ptr_eq(id, root)";
        "permit.run(login.attach(client, root)) with 8s timeout";
        "pending = (root, open)" ]

  let offer_failure_reason = function
    | Some reason -> reason
    | None -> "Cloud did not restore the reply stream after several attempts."

  (* parked: only the foreground attachment admits commands / idle
     recovery.  A terminal frame in a ready burst can be followed by
     a new turn; after parking a known turn only that turn's
     terminal frame releases it.  Inventory (archive) can arrive on
     another stream before the parked task sees it. *)
  let parked_release ~known_turn ~terminal_turn =
    match known_turn with
    | None -> true
    | Some known -> terminal_turn = Some known

  let parked_plan =
    [ "observed_turn_id from transcript update; known_turn tracked";
      "observe_turn: terminal releases only the parked known turn";
      "check_connected / notify_released / retain_for_navigation";
      "poll_outgoing_turn / poll_ready_turn_events (budget exhaustion \
       reported so navigation can defer idle decision)";
      "park_outgoing / park_loaded / promote_parked / connected_parked";
      "observe_inventory: archive on another stream releases parked";
      "forward_active / forward_parked / poll_parked" ]

  (* cloud.rs handle surface: every operation that must not occupy
     the conversation command queue says so; a closed command
     channel is io Other "Cloud backend closed" on the independent
     reads. *)
  let backend_closed_error = "Other: Cloud backend closed"

  let cloud_handle_surface =
    [ ("channel_with_native", "capacity + optional native client/viewer/title/plugins");
      ("reject_server_request", "explicit rejection, never success");
      ("wait_for_skill_download", "cancellable phase; false once prompt cannot be withdrawn");
      ("uploaded_skills", "account skill catalog");
      ("discover_thread", "saved id outside history page, without opening");
      ("has_attachment", "installed reply stream can deliver inventory");
      ("generate_thread_title", "cloud account, outside command queue");
      ("read_native_thread_for_viewing", "paged history metadata; unsupported metadata wording");
      ("read_native_thread_turns", "independent page; stalled items never delay interrupt");
      ("read_file_preview", "user-selected file outside queue");
      ("read_native_thread_preview", "bounded display-only transcript; resume still required");
      ("preview_login_is_current", "revalidate saved credentials in background");
      ("read_native_thread_name", "saved title while another conversation owns attachment");
      ("save_native_thread_name", "automatic name outside queue");
      ("reconnect_idle_thread", "quiet attach only for displayed conversation");
      ("probe_restored_turn", "saved turn headers under installed login");
      ("resume_disconnected_thread", "watchdog timeout is TimedOut");
      ("model_catalog_is_current", "completed read still bound to account");
      ("matches_voice_login", "voice request vs current credential");
      ("list_saved_environments", "invalid credentials error kind");
      ("start_thread_with_environment", "environment-scoped start");
      ("submit_user_message", "stable message id; never auto-resend");
      ("fork_thread", "child without selecting / local launch settings");
      ("set_visible_threads", "false when login cannot recheck auto-attach");
      ("prepare_thread_resume", "snapshot + scoped history handle; drop discards");
      ("prepare_visible_thread", "independent scope; commit parks, no write admission");
      ("commit_prepared_resume", "reports whether reply stream continued");
      ("select_loaded_thread", "loaded stream writable; miss keeps foreground");
      ("select_visible_thread", "background selection");
      ("select_batch", "select without reloading after busy batch");
      ("unsubscribe_if_idle", "receiver identifies live turn or closes on release");
      ("request_page_or_command", "page-or-command dispatch") ]

  let unsupported_metadata_error =
    "The cloud returned unsupported conversation metadata."

  (* Prepared-resume rejection wordings. *)
  let prepared_resume_errors =
    [ "CloudRecoverySignInChanged"; "PreparedResumeEnded" ]
end

(* ---------------------------------------------------------------- *)
(* Schema: export.rs generation bodies.                            *)
(* ---------------------------------------------------------------- *)

module Schema = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
  let ignored_definitions = [ "Option<()>" ]
  let discriminator_keys = [ "type"; "method"; "mode"; "status"; "role"; "reason" ]
  let interface_marker = "export interface"

  (* filter_experimental_type_fields_ts: group fields by type name;
     empty map is a no-op without walking the tree; only files whose
     stem matches a type name are read/rewritten. *)
  let experimental_files_to_filter ~fields_by_type ~paths =
    if fields_by_type = [] then []
    else
      List.filter
        (fun path -> List.mem (H.file_stem path) (List.map fst fields_by_type))
        paths

  let filter_ts_file_errors path =
    [ "Failed to read " ^ path; "Failed to write " ^ path ]

  (* JSON-side field filtering: root schema matched by its title;
     definitions map matched by definition name. *)
  let filter_root_applies ~title ~type_name = title = Some type_name

  (* prune_experimental_methods_inner: arrays retain non-experimental
     variants first, then recurse into survivors; objects recurse
     into values; scalars untouched. *)
  let rec prune_experimental_methods ~is_experimental_variant = function
    | J.Array items ->
        J.Array
          (List.map
             (prune_experimental_methods ~is_experimental_variant)
             (List.filter (fun i -> not (is_experimental_variant i)) items))
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) ->
               (k, prune_experimental_methods ~is_experimental_variant v))
             fields)
    | scalar -> scalar

  (* experimental_method_types collects from all five tables:
     client param/response, dependency, server param/response. *)
  let experimental_method_type_tables =
    [ "EXPERIMENTAL_CLIENT_METHOD_PARAM_TYPES";
      "EXPERIMENTAL_CLIENT_METHOD_RESPONSE_TYPES";
      "EXPERIMENTAL_CLIENT_METHOD_DEPENDENCY_TYPES";
      "EXPERIMENTAL_SERVER_METHOD_PARAM_TYPES";
      "EXPERIMENTAL_SERVER_METHOD_RESPONSE_TYPES" ]

  (* remove_generated_type_files/entries: root, v1 and v2 subdirs,
     in that order; files removed only when present, tree entries
     removed unconditionally. *)
  let generated_type_paths ~out_dir ~type_name ~extension =
    [ H.join_path out_dir (type_name ^ "." ^ extension);
      H.join_path (H.join_path out_dir "v1") (type_name ^ "." ^ extension);
      H.join_path (H.join_path out_dir "v2") (type_name ^ "." ^ extension) ]

  let remove_generated_file_error path = "Failed to remove " ^ path

  (* Directory walks: json recursive is stack-based and UNSORTED;
     ts_files_in is flat + sorted; ts_files_in_recursive is
     stack-based then sorted.  Extension match is exact. *)
  let walk_kinds =
    [ ("json_files_in_recursive", "stack, unsorted, extension=json");
      ("ts_files_in", "flat read_dir, sorted, extension=ts, files only");
      ("ts_files_in_recursive", "stack, sorted at end, extension=ts") ]

  let read_json_value_errors path =
    [ "Failed to read " ^ path; "Failed to parse " ^ path ]

  (* split_type_alias: first '=' and LAST ';'; semi must follow eq;
     prefix includes '=', body between, suffix from ';'. *)
  let split_type_alias content =
    match (H.find_sub content "=", H.rfind_sub content ";") with
    | Some eq, Some semi when semi > eq ->
        Some
          ( String.sub content 0 (eq + 1),
            String.sub content (eq + 1) (semi - eq - 1),
            String.sub content semi (String.length content - semi) )
    | _ -> None

  (* ScanState: strings (both quotes, backslash escape), line and
     block comments are ignored syntax; depth tracks brace/bracket/
     paren/angle with saturating decrements and angle only
     decrementing when positive.  observe() checks comment/string
     state before opener detection via previous_char. *)
  type scan_state = {
    brace : int;
    bracket : int;
    paren : int;
    angle : int;
    string_delim : char option;
    escape : bool;
    block_comment : bool;
    line_comment : bool;
    previous_char : char option;
  }

  let scan_init =
    { brace = 0; bracket = 0; paren = 0; angle = 0; string_delim = None;
      escape = false; block_comment = false; line_comment = false;
      previous_char = None }

  let in_ignored_syntax st =
    st.string_delim <> None || st.block_comment || st.line_comment

  let is_top_level st =
    st.brace = 0 && st.bracket = 0 && st.paren = 0 && st.angle = 0

  let scan_observe st ch =
    if st.line_comment then
      { st with
        line_comment = ch <> '\n';
        previous_char = Some ch }
    else if st.block_comment then
      if st.previous_char = Some '*' && ch = '/' then
        { st with block_comment = false; previous_char = None }
      else { st with previous_char = Some ch }
    else
      match st.string_delim with
      | Some delim ->
          if st.escape then
            { st with escape = false; previous_char = Some ch }
          else if ch = '\\' then
            { st with escape = true; previous_char = Some ch }
          else if ch = delim then
            { st with string_delim = None; previous_char = Some ch }
          else { st with previous_char = Some ch }
      | None ->
          if st.previous_char = Some '/' && ch = '/' then
            { st with line_comment = true; previous_char = Some ch }
          else if st.previous_char = Some '/' && ch = '*' then
            { st with block_comment = true; previous_char = Some ch }
          else
            let st =
              match ch with
              | '"' | '\'' -> { st with string_delim = Some ch }
              | '{' -> { st with brace = st.brace + 1 }
              | '}' -> { st with brace = max 0 (st.brace - 1) }
              | '[' -> { st with bracket = st.bracket + 1 }
              | ']' -> { st with bracket = max 0 (st.bracket - 1) }
              | '(' -> { st with paren = st.paren + 1 }
              | ')' -> { st with paren = max 0 (st.paren - 1) }
              | '<' -> { st with angle = st.angle + 1 }
              | '>' when st.angle > 0 -> { st with angle = st.angle - 1 }
              | _ -> st
            in
            { st with previous_char = Some ch }

  (* find_top_level_brace_span: the opening brace is recorded when
     seen at top level BEFORE observing it; the close is the '}'
     after whose observation depth returns to top level.  A later
     top-level '{' overwrites an unclosed earlier open. *)
  let find_top_level_brace_span input =
    let n = String.length input in
    let rec go i st open_index =
      if i >= n then None
      else
        let ch = input.[i] in
        let open_index =
          if (not (in_ignored_syntax st)) && ch = '{' && is_top_level st then
            Some i
          else open_index
        in
        let st = scan_observe st ch in
        if
          (not (in_ignored_syntax st)) && ch = '}' && is_top_level st
          && open_index <> None
        then
          match open_index with
          | Some open_ -> Some (open_, i)
          | None -> None
        else go (i + 1) st open_index
    in
    go 0 scan_init None

  (* type_body_brace_span: '=' form wins whenever an '=' exists
     anywhere; otherwise the interface marker form. *)
  let type_body_brace_span content =
    match H.find_sub content "=" with
    | Some eq -> (
        let after = String.sub content (eq + 1) (String.length content - eq - 1) in
        match find_top_level_brace_span after with
        | Some (o, c) -> Some (eq + 1 + o, eq + 1 + c)
        | None -> None)
    | None -> (
        match H.find_sub content interface_marker with
        | Some idx ->
            let start = idx + String.length interface_marker in
            let after =
              String.sub content start (String.length content - start)
            in
            (match find_top_level_brace_span after with
             | Some (o, c) -> Some (start + o, start + c)
             | None -> None)
        | None -> None)

  (* parse_string_literal: either quote, backslash escapes the next
     char, literal is the RAW inner text (escapes not decoded),
     consumed includes both quotes. *)
  let parse_string_literal input =
    let n = String.length input in
    if n = 0 then None
    else
      let quote = input.[0] in
      if quote <> '"' && quote <> '\'' then None
      else
        let rec go i escape =
          if i >= n then None
          else if escape then go (i + 1) false
          else if input.[i] = '\\' then go (i + 1) true
          else if input.[i] = quote then
            Some (String.sub input 1 (i - 1), i + 1)
          else go (i + 1) false
        in
        go 1 false

  let is_ident_char ch =
    (ch >= 'a' && ch <= 'z')
    || (ch >= 'A' && ch <= 'Z')
    || (ch >= '0' && ch <= '9')
    || ch = '_'

  (* parse_property_name: quoted name or ident, optional '?' before
     the colon; anything else is None.  parse_property splits at the
     FIRST colon in the whole input. *)
  let parse_property_name input =
    let trimmed = H.trim input in
    if trimmed = "" then None
    else
      match parse_string_literal trimmed with
      | Some (literal, consumed) ->
          let rest =
            H.trim
              (String.sub trimmed consumed (String.length trimmed - consumed))
          in
          if H.starts_with ":" rest then Some literal else None
      | None ->
          let n = String.length trimmed in
          let rec go i =
            if i < n && is_ident_char trimmed.[i] then go (i + 1) else i
          in
          let end_ = go 0 in
          if end_ = 0 then None
          else
            let name = String.sub trimmed 0 end_ in
            let rest = H.trim (String.sub trimmed end_ (n - end_)) in
            let rest =
              if H.starts_with "?" rest then
                H.trim (String.sub rest 1 (String.length rest - 1))
              else rest
            in
            if H.starts_with ":" rest then Some name else None

  let parse_property input =
    match (parse_property_name input, H.find_sub input ":") with
    | Some name, Some colon ->
        let value =
          String.sub input (colon + 1) (String.length input - colon - 1)
        in
        Some (name, H.trim value)
    | _ -> None

  (* strip_leading_block_comments loops over consecutive block
     comments; an unterminated comment returns the input as-is. *)
  let rec strip_leading_block_comments input =
    let rest = H.trim input in
    if not (H.starts_with "/*" rest) then rest
    else
      let after = String.sub rest 2 (String.length rest - 2) in
      match H.find_sub after "*/" with
      | None -> rest
      | Some end_rel ->
          strip_leading_block_comments
            (String.sub after (end_rel + 2)
               (String.length after - end_rel - 2))

  (* extract_discriminator_from_arm over top-level comma fields is
     modelled with a naive comma split of the brace body; the scan
     state above is what makes the upstream split top-level. *)
  let extract_discriminator_from_arm ~arm ~discriminator =
    match find_top_level_brace_span arm with
    | None -> None
    | Some (open_, close) ->
        let inner = String.sub arm (open_ + 1) (close - open_ - 1) in
        List.find_map
          (fun field ->
            match parse_property field with
            | Some (name, value) when name = discriminator -> (
                match parse_string_literal (H.trim value) with
                | Some (literal, _) -> Some literal
                | None -> None)
            | _ -> None)
          (String.split_on_char ',' inner)

  (* Ref collection over JSON values. *)
  let rec collect_refs ~prefix value acc =
    match value with
    | J.Object fields ->
        let acc =
          match J.find "$ref" value with
          | Some (J.String reference) when H.starts_with prefix reference ->
              let name =
                String.sub reference (String.length prefix)
                  (String.length reference - String.length prefix)
              in
              name :: acc
          | _ -> acc
        in
        List.fold_left
          (fun acc (_, child) -> collect_refs ~prefix child acc)
          acc fields
    | J.Array items ->
        List.fold_left (fun acc i -> collect_refs ~prefix i acc) acc items
    | _ -> acc

  (* collect_non_v2_refs_inner excludes #/definitions/v2/... refs. *)
  let collect_non_v2_refs value =
    collect_refs ~prefix:"#/definitions/" value []
    |> List.filter (fun name -> not (H.starts_with "v2/" name))
    |> H.dedupe_preserve

  (* collect_definition_dependencies: transitive closure, unknown
     names are kept in the seen set. *)
  let collect_definition_dependencies ~definitions ~names =
    let rec go seen = function
      | [] -> seen
      | name :: rest ->
          if List.mem name seen then go seen rest
          else
            let deps =
              match List.assoc_opt name definitions with
              | Some schema -> collect_non_v2_refs schema
              | None -> []
            in
            go (name :: seen) (deps @ rest)
    in
    go [] names

  (* collect_missing_definitions: first path segment after
     #/definitions/ is the definition name checked. *)
  let collect_missing_definitions ~definitions value =
    collect_refs ~prefix:"#/definitions/" value []
    |> List.map (fun name ->
           match String.split_on_char '/' name with
           | first :: _ -> first
           | [] -> name)
    |> List.filter (fun name -> not (List.mem name definitions))
    |> H.dedupe_preserve

  (* insert_definition: identical schema is a silent Ok; a different
     schema under the same name is the collision error naming both
     titles (<untitled> fallback) and the schemars rename remedy.
     insert_into_namespace creates the namespace object on demand
     and errors when it exists as a non-object. *)
  let schema_title schema =
    Option.value (J.string_field "title" schema) ~default:"<untitled>"

  let insert_definition ~definitions ~name ~schema ~location =
    match List.assoc_opt name definitions with
    | Some existing when existing = schema -> Ok definitions
    | Some existing ->
        Error
          (Printf.sprintf
             "schema definition collision in %s: %s (existing title: %s, \
              new title: %s); use #[schemars(rename = \"...\")] to rename \
              one of the conflicting schema definitions"
             location name (schema_title existing) (schema_title schema))
    | None -> Ok (definitions @ [ (name, schema) ])

  let insert_into_namespace_error namespace =
    "expected namespace " ^ namespace ^ " to be an object"

  (* Numbered-collision detection panics upstream; here it is the
     exact panic payload as a value.  Both definitions and $defs
     containers are checked. *)
  let detect_numbered_definition_collisions ~schema_name ~defs_key ~names =
    List.find_map
      (fun generated ->
        let base = H.trim_end_digits generated in
        if base = generated || not (List.mem base names) then None
        else
          Some
            (Printf.sprintf
               "Numbered definition naming collision detected: \
                schema=%s|container=%s|generated=%s|base=%s"
               schema_name defs_key generated base))
      names

  let numbered_collision_containers = [ "definitions"; "$defs" ]

  (* string_literal: const wins, else first enum entry; a non-string
     first enum entry yields None even if later entries are strings. *)
  let string_literal value =
    match J.find "const" value with
    | Some (J.String s) -> Some s
    | _ -> (
        match J.find "enum" value with
        | Some (J.Array (J.String s :: _)) -> Some s
        | _ -> None)

  let literal_from_property props key =
    match List.assoc_opt key props with
    | Some v -> string_literal v
    | None -> None

  (* is_method_variant_in_set: properties.method string literal in
     the method set; strip_v1_* are this predicate over the v1
     client/server method tables. *)
  let is_method_variant_in_set ~methods value =
    match J.find "properties" value with
    | Some (J.Object props) -> (
        match literal_from_property props "method" with
        | Some method_ -> List.mem method_ methods
        | None -> false)
    | _ -> false

  (* reachable_local_definitions: refs outside the defs map seed the
     queue, then definitions are expanded transitively. *)
  let reachable_local_definitions ~defs_key ~schema ~definitions =
    let prefix = "#/" ^ defs_key ^ "/" in
    let seed =
      match schema with
      | J.Object fields ->
          List.fold_left
            (fun acc (k, v) ->
              if k = defs_key then acc
              else collect_refs ~prefix v acc)
            [] fields
      | _ -> []
    in
    let rec go seen = function
      | [] -> seen
      | name :: rest ->
          if List.mem name seen then go seen rest
          else
            let deps =
              match List.assoc_opt name definitions with
              | Some def_schema -> collect_refs ~prefix def_schema []
              | None -> []
            in
            go (name :: seen) (deps @ rest)
    in
    go [] seed

  (* rewrite_refs_to_namespace: #/definitions/X -> #/definitions/ns/X
     unless already under ns/.  rewrite_named_ref_to_namespace only
     rewrites the exact name and its sub-paths. *)
  let rec rewrite_refs_to_namespace ~ns = function
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) ->
               match (k, v) with
               | "$ref", J.String reference
                 when H.starts_with "#/definitions/" reference ->
                   let suffix =
                     String.sub reference 14 (String.length reference - 14)
                   in
                   if H.starts_with (ns ^ "/") suffix then (k, v)
                   else
                     ( k,
                       J.String ("#/definitions/" ^ ns ^ "/" ^ suffix) )
               | _ -> (k, rewrite_refs_to_namespace ~ns v))
             fields)
    | J.Array items -> J.Array (List.map (rewrite_refs_to_namespace ~ns) items)
    | scalar -> scalar

  let rec rewrite_named_ref_to_namespace ~ns ~name = function
    | J.Object fields ->
        let direct = "#/definitions/" ^ name in
        let replacement = "#/definitions/" ^ ns ^ "/" ^ name in
        J.Object
          (List.map
             (fun (k, v) ->
               match (k, v) with
               | "$ref", J.String reference when reference = direct ->
                   (k, J.String replacement)
               | "$ref", J.String reference
                 when H.starts_with (direct ^ "/") reference ->
                   let rest =
                     String.sub reference (String.length direct)
                       (String.length reference - String.length direct)
                   in
                   (k, J.String (replacement ^ rest))
               | _ -> (k, rewrite_named_ref_to_namespace ~ns ~name v))
             fields)
    | J.Array items ->
        J.Array (List.map (rewrite_named_ref_to_namespace ~ns ~name) items)
    | scalar -> scalar

  (* collect_namespaced_types: first namespace wins per logical name
     and per definition key (definitions and $defs both).
     namespace_for_definition falls back to the digit-trimmed name. *)
  let collect_namespaced_types schemas =
    List.fold_left
      (fun acc (logical_name, ns, def_keys) ->
        let add acc name =
          if List.mem_assoc name acc then acc else acc @ [ (name, ns) ]
        in
        List.fold_left add (add acc logical_name) def_keys)
      [] schemas

  let namespace_for_definition ~types name =
    match List.assoc_opt name types with
    | Some _ as hit -> hit
    | None ->
        let trimmed = H.trim_end_digits name in
        if trimmed <> name then List.assoc_opt trimmed types else None

  (* annotate: discriminator property titles are owner+PascalCase(key)
     only when the property has a string literal and no title yet;
     variant lists first collect existing titles, then generate
     missing ones, panicking on a generated-title collision with
     the collision key; recursion covers oneOf/anyOf/definitions/
     $defs/properties/items/additionalProperties plus every other
     child exactly once. *)
  let to_pascal_case s =
    if s = "" then s
    else
      String.make 1 (Char.uppercase_ascii s.[0])
      ^ String.sub s 1 (String.length s - 1)

  let discriminator_title ~owner ~key = owner ^ to_pascal_case key

  let set_discriminator_titles ~owner props =
    List.map
      (fun (key, schema) ->
        if
          List.mem key discriminator_keys
          && string_literal schema <> None
          && J.find "title" schema = None
        then
          match schema with
          | J.Object fields ->
              ( key,
                J.Object
                  (fields
                  @ [ ("title", J.String (discriminator_title ~owner ~key)) ])
              )
          | _ -> (key, schema)
        else (key, schema))
      props

  let variant_title value = J.string_field "title" value

  (* variant_title_collision_key parts in upstream order. *)
  let variant_title_collision_key ~base ~generated_name ~variant =
    let parts =
      [ "base=" ^ base; "generated=" ^ generated_name ]
    in
    let props =
      match J.find "properties" variant with
      | Some (J.Object props) -> props
      | _ -> []
    in
    let parts =
      parts
      @ List.filter_map
          (fun key ->
            match literal_from_property props key with
            | Some value -> Some (key ^ "=" ^ value)
            | None -> None)
          discriminator_keys
    in
    let parts =
      parts
      @ List.filter_map
          (fun (key, value) ->
            if List.mem key discriminator_keys then None
            else
              match string_literal value with
              | Some literal -> Some ("literal:" ^ key ^ "=" ^ literal)
              | None -> None)
          props
    in
    let parts =
      match props with
      | [ (key, _) ] -> parts @ [ "only_property=" ^ key ]
      | _ -> parts
    in
    let parts =
      match J.find "required" variant with
      | Some (J.Array [ J.String key ]) -> parts @ [ "required_only=" ^ key ]
      | _ -> parts
    in
    let parts =
      if List.length parts = 2 then parts @ [ "variant=" ^ J.to_string variant ]
      else parts
    in
    String.concat "|" parts

  let variant_collision_panic ~base ~generated_name ~variant =
    Printf.sprintf "Variant title naming collision detected: %s (generated \
                    name: %s)"
      (variant_title_collision_key ~base ~generated_name ~variant)
      generated_name

  let annotate_recursion_keys =
    [ "oneOf"; "anyOf"; "definitions"; "$defs"; "properties"; "items";
      "additionalProperties" ]

  (* Index generation: ts stems sorted+deduped, index and EventMsg
     excluded, v2 namespace re-export appended last; the generated
     header is prepended verbatim. *)
  let index_ts_entries ~paths ~has_v2_ts =
    let stems =
      paths
      |> List.filter (fun p -> H.extension p = Some "ts")
      |> List.map H.file_stem
      |> List.filter (fun stem -> stem <> "index" && stem <> "EventMsg")
      |> H.sort_dedupe
    in
    String.concat ""
      (List.map
         (fun name ->
           Printf.sprintf "export type { %s } from \"./%s\";\n" name name)
         stems)
    ^ if has_v2_ts then "export * as v2 from \"./v2\";\n" else ""

  let generated_index_ts_with_header content = generated_ts_header ^ content
end

(* ---------------------------------------------------------------- *)
(* Goldens: crate goldens semantics, re-measured at 52baeae.       *)
(* ---------------------------------------------------------------- *)

module Goldens = struct
  (* (crate, rs files, rs lines, snap files, tokio tests, unit
     tests) measured locally from the upstream tree; counts include
     test files.  Registration only: no suite or golden was executed
     (hard rule).  websocket-auth joins the round-17 nine crates. *)
  let crates =
    [ ("app-server", 436, 243372, 5, 1668, 163);
      ("app-server-protocol", 98, 43925, 0, 0, 394);
      ("app-server-transport", 37, 19692, 0, 121, 49);
      ("app-server-daemon", 37, 13379, 0, 80, 25);
      ("app-server-client", 36, 14468, 0, 71, 34);
      ("app-server-remote-client", 6, 1923, 0, 2, 5);
      ("app-server-test-client", 9, 3939, 0, 0, 5);
      ("codex-mcp", 73, 36538, 1, 164, 145);
      ("feedback", 16, 4290, 0, 12, 34);
      ("websocket-auth", 2, 769, 0, 0, 14) ]

  let totals =
    List.fold_left
      (fun (rs, lines, snap, tokio, unit) (_, r, l, s, t, u) ->
        (rs + r, lines + l, snap + s, tokio + t, unit + u))
      (0, 0, 0, 0, 0) crates

  (* Complete insta snapshot inventory in scope, unchanged: 5
     app-server suite snapshots + 1 codex-mcp snapshot. *)
  let snapshots =
    [ "app-server/tests/suite/v2/snapshots/all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_resume__account_tests__thread_resume_account_mismatch.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_resume__model_written_goal_as_untrusted_tool_output.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_sample__sample_inherits_parent_context.snap";
      "codex-mcp/src/snapshots/codex_mcp__connection_manager__tests__mcp_init_error_display_quotes_server_names.snap" ]

  (* insta snapshot file shape: a --- delimited YAML-ish header
     (source, expression, optional assertion_line) then the body.
     The header is excluded from body comparison; the expression may
     span lines inside its quoted scalar. *)
  type snapshot = {
    source : string option;
    expression : string option;
    body : string;
  }

  let parse_snapshot content =
    let lines = String.split_on_char '\n' content in
    match lines with
    | "---" :: rest -> (
        let rec collect header = function
          | "---" :: body -> (List.rev header, body)
          | line :: tl -> collect (line :: header) tl
          | [] -> (List.rev header, [])
        in
        let header, body = collect [] rest in
        let field name =
          List.find_map
            (fun line ->
              if H.starts_with (name ^ ": ") line then
                Some
                  (String.sub line (String.length name + 2)
                     (String.length line - String.length name - 2))
              else None)
            header
        in
        { source = field "source";
          expression = field "expression";
          body = String.concat "\n" body })
    | _ -> { source = None; expression = None; body = content }

  (* Snapshot naming: module path segments joined with __, the test
     name last; a leading crate prefix segment is kept for unit
     snapshots (codex_mcp__...) and the suite binary prefix for
     integration snapshots (all__suite__v2__...). *)
  let snapshot_name_segments path =
    H.file_stem path |> String.split_on_char '_'
    |> List.filter (fun s -> s <> "")

  let snapshot_kind path =
    if H.contains_sub path "/tests/suite/" then "suite"
    else if H.contains_sub path "/src/snapshots/" then "unit"
    else "other"

  (* INSTA_UPDATE modes decide write-vs-fail on mismatch; CONTRACT
     section 7 class decides byte vs semantic comparison. *)
  let insta_update_modes =
    [ "auto"; "always"; "new"; "no"; "unseen"; "force-pass" ]

  let insta_update_writes = function
    | "always" | "new" | "unseen" -> true
    | "auto" -> true (* writes .snap.new, fails the test *)
    | _ -> false

  (* Body comparison ignores the header and a single trailing
     newline difference. *)
  let snapshot_bodies_equal a b =
    let norm s =
      if H.ends_with "\n" s then String.sub s 0 (String.length s - 1) else s
    in
    norm (parse_snapshot a).body = norm (parse_snapshot b).body
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.       *)
(* Entries continue round 17's 42; mirrored in COVERAGE.md.          *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "dynamic tool identifier validation|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|escape_default wording pinned";
      "thread unsubscribe teardown|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|notification-order|goal-resume lock held across unsubscribe";
      "thread archive subtree|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|notification-order|descendants reversed, writer locks whole subtree";
      "elicitation counters|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|paused = count > 0 both directions";
      "thread set name + memory mode|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|trim then empty rejected";
      "memory reset order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|state-compare|sqlite rows before directories";
      "thread shell command guards|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|timeoutMs is invalid_params not invalid_request";
      "guardian approve event decode|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|decode precedes load_thread";
      "thread loaded list cursor|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|empty page skips cursor validation";
      "thread search rows status overlay|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|provisional overlays watch status only";
      "thread read live view overlay|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|ephemeral includeTurns rejected";
      "thread list common loop|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_remote Thread_body|jsonrpc-bytes|repeated cursor internal error";
      "daemon remote-control set locked|app-server-daemon/src/lib.rs|codex_appserver_thread_daemon_remote Daemon|state-compare|settings saved before backend stop";
      "daemon operation lock flock|app-server-daemon/src/lib.rs|codex_appserver_thread_daemon_remote Daemon|state-compare|EWOULDBLOCK is false not error";
      "daemon background update check|app-server-daemon/src/update_loop.rs|codex_appserver_thread_daemon_remote Daemon|state-compare|launch at most once, delay cap 1s";
      "daemon installer cancel|app-server-daemon/src/update_loop.rs|codex_appserver_thread_daemon_remote Daemon|state-compare|group SIGTERM, 2s, group SIGKILL unreaped";
      "daemon managed identity hash|app-server-daemon/src/managed_install.rs|codex_appserver_thread_daemon_remote Daemon|file-compare|parallel only at 8MiB and workers>1";
      "remote enable preference inherit|app-server-transport/src/transport/remote_control/mod.rs|codex_appserver_thread_daemon_remote Remote|notification-order|None inherits Some(true) persistence";
      "remote pairing status code|app-server-transport/src/transport/remote_control/mod.rs|codex_appserver_thread_daemon_remote Remote|jsonrpc-bytes|both/neither distinct wordings";
      "remote enrollment reuse identity|app-server-transport/src/transport/remote_control/mod.rs|codex_appserver_thread_daemon_remote Remote|state-compare|identity is account+server+environment";
      "remote websocket connection end|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_thread_daemon_remote Remote|notification-order|biased end-reason order";
      "remote missing app server 404|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_thread_daemon_remote Remote|jsonrpc-bytes|detail string must match exactly";
      "remote client tracker liveness|app-server-transport/src/transport/remote_control/client_tracker.rs|codex_appserver_thread_daemon_remote Remote|state-compare|backend_ relay clients never controllers";
      "remote transport event timeout|app-server-transport/src/transport/remote_control/client_tracker.rs|codex_appserver_thread_daemon_remote Remote|notification-order|connection_closed unbounded, others 5s";
      "cloud set_active reset|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_schema_export Cloud|notification-order|generation increments only on install";
      "cloud reserved frames cap|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_schema_export Cloud|notification-order|inventory passes, cap 256 drops reservation";
      "cloud stream end offer|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_schema_export Cloud|notification-order|stable 15s + idle + transient gates";
      "cloud idle blocked recovery|app-server-client/src/cloud_backend/idle.rs|codex_appserver_cloud_schema_export Cloud|jsonrpc-bytes|rpc codes 5/7/16 only";
      "cloud parked terminal release|app-server-client/src/cloud_backend/parked.rs|codex_appserver_cloud_schema_export Cloud|notification-order|only known turn terminal releases";
      "schema experimental ts filter|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|file stem must match type name";
      "schema ts brace scan|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|strings/comments ignored, angle depth tracked";
      "schema definition collision|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|identical schema silent, different errors";
      "schema numbered collision|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|panic payload shape pinned";
      "schema ref namespace rewrite|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|already-namespaced refs untouched";
      "schema variant title collision|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|collision key part order pinned";
      "schema index entries|app-server-protocol/src/export.rs|codex_appserver_cloud_schema_export Schema|file-compare|EventMsg and index excluded, v2 last" ]

  let count = List.length entries
  let first_index = 43

  let split_entry entry =
    match String.split_on_char '|' entry with
    | [ name; upstream; occx; meth; deviation ] ->
        Some (name, upstream, occx, meth, deviation)
    | _ -> None

  let methods =
    H.dedupe_preserve
      (List.filter_map
         (fun e ->
           match split_entry e with
           | Some (_, _, _, meth, _) -> Some meth
           | None -> None)
         entries)
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                        *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("dynamic_tool_name_max_len", "128");
      ("dynamic_tool_namespace_max_len", "64");
      ("dynamic_tool_namespace_description_max_len", "1024");
      ("thread_list_default_limit", "25");
      ("max_stream_search_term_bytes", "65536");
      ("daemon_start_poll_ms", "50");
      ("daemon_start_timeout_macos_linux_secs", "30");
      ("daemon_operation_lock_timeout_secs", "375");
      ("daemon_control_socket_response_timeout_secs", "2");
      ("daemon_default_update_interval_minutes", "60");
      ("daemon_check_request_bytes", "7");
      ("daemon_parallel_hash_buffer_bytes", "8388608");
      ("remote_client_idle_timeout_secs", "600");
      ("remote_idle_sweep_interval_secs", "30");
      ("remote_transport_event_send_timeout_secs", "5");
      ("remote_pairing_timeout_secs", "30");
      ("remote_segment_target_bytes", "102400");
      ("remote_segment_max_bytes", "153600");
      ("remote_reassembled_max_bytes", "104857600");
      ("remote_segment_count_max", "1024");
      ("remote_websocket_ping_secs", "10");
      ("remote_websocket_pong_timeout_secs", "60");
      ("remote_active_idle_timeout_secs", "30");
      ("cloud_reserved_frames_cap", "256");
      ("cloud_idle_stable_secs", "15");
      ("cloud_idle_offer_attach_timeout_secs", "8");
      ("cloud_worker_channel_capacity", "32");
      ("differential_scan18_entries", string_of_int Differential_scan.count);
      ("goldens18_crates", string_of_int (List.length Goldens.crates)) ]

  (* Embedded constants/endpoints/env names copied verbatim into
     code this round (copy-first rule); no credential value exists
     in this surface. *)
  let embedded_constants =
    [ Codex_appserver_thread_daemon_remote.Daemon.install_url_unix;
      Codex_appserver_thread_daemon_remote.Daemon.install_url_windows;
      Cloud.origin;
      Codex_appserver_thread_daemon_remote.Remote.installation_id_header;
      Codex_appserver_thread_daemon_remote.Remote.subscribe_cursor_header;
      Codex_appserver_thread_daemon_remote.Remote.host_device_kind_header;
      Schema.generated_ts_header ]

  let ordering_corners =
    [ "dynamic tool byte-class check before char-length check";
      "archive id parse says invalid session id, others invalid thread id";
      "archive root read fatal, descendant read warn-and-skip";
      "loaded-list empty page returns before cursor validation";
      "shell timeoutMs negative is invalid_params, empty command invalid_request";
      "guardian event decode before load_thread";
      "daemon settings saved before backend stop on mode change";
      "daemon flock EWOULDBLOCK is false, not an error";
      "background update check launches updater at most once";
      "installer cancel keeps shell unreaped through group SIGKILL";
      "remote retry-after checked before and after lease acquisition";
      "remote enable None preference inherits persisted Some(true)";
      "remote Disabled status clears environment_id, others keep it";
      "enroll ReuseOrCreate no-op precedes desired-state check";
      "cloud generation increments only when installing Some";
      "cloud inventory frames pass reserved hold, others queue to 256";
      "cloud will_retry is exactly reason.is_none()";
      "schema json walk unsorted, ts walks sorted";
      "schema split_type_alias uses first = and last ;";
      "schema string_literal const wins over enum, first enum only";
      "schema identical definition insert is silent Ok";
      "insta header excluded from body compare" ]

  (* Pure self-check values (not executed this round). *)
  let self_checks =
    [ ( "identifier byte check first",
        H.contains_sub
          (match
             Codex_appserver_thread_daemon_remote.Thread_body.validate_dynamic_tool_identifier
               ~value:"a b" ~label:"name" ~max_len:1
           with
           | Error e -> e
           | Ok () -> "")
          "must match" );
      ( "loaded list cursor hit skips cursor",
        Codex_appserver_thread_daemon_remote.Thread_body.thread_loaded_list_page
          ~ids:[ "b"; "a"; "c" ] ~cursor:(Some "a") ~limit:(Some 1)
        = Ok ([ "b" ], Some "b") );
      ( "daemon lock would-block is false",
        Codex_appserver_thread_daemon_remote.Daemon.try_lock_file
          Codex_appserver_thread_daemon_remote.Daemon.Flock_would_block
        = Ok false );
      ( "remote pairing both codes rejected",
        match
          Codex_appserver_thread_daemon_remote.Remote.pairing_status_code
            ~pairing_code:(Some "x") ~manual_pairing_code:(Some "y")
        with
        | Error _ -> true
        | Ok _ -> false );
      ("cloud blocked code 5", Cloud.blocked_recovery (Some 5) <> None);
      ( "schema brace span skips string brace",
        Schema.find_top_level_brace_span "{ a: \"}\" }" = Some (0, 9) );
      ( "schema index excludes EventMsg",
        not
          (H.contains_sub
             (Schema.index_ts_entries
                ~paths:[ "EventMsg.ts"; "Thread.ts" ] ~has_v2_ts:true)
             "EventMsg") );
      ( "scan entries parse",
        List.for_all
          (fun e -> Differential_scan.split_entry e <> None)
          Differential_scan.entries );
      ("goldens snap total", (fun (_, _, s, _, _) -> s) Goldens.totals = 6)
    ]
end
