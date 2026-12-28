(* Completeness deepening round 3 (appserver line): behavioral 1:1
   transcription of generic-note Partial modules
   fuzzy_file_search, thread_attachments, plugins/search,
   command_exec_processor, thread_goal_processor, thread_sample
   (openai/codex 52baeae).  Pure logic, validation order, error
   wording and synchronous state machines behind the async shells;
   live core/sqlite/network backends stay in COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let clamp lo hi v = max lo (min hi v)
let trim = String.trim
let is_blank s = trim s = ""

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

(* ---------- fuzzy_file_search.rs ---------- *)
(* MATCH_LIMIT 50, threads = min(cores,12) at least 1, grapheme
   index unit; empty roots short-circuit; worker error -> empty;
   disconnect sets cancel flag and answers empty; session snapshot
   dropped when canceled or query stale; empty query -> no files;
   results sorted score desc then path asc. *)

let fuzzy_match_limit = 50
let fuzzy_max_threads = 12

let fuzzy_thread_count ~cores = max 1 (min cores fuzzy_max_threads)

type fuzzy_match = {
  root : string;
  path : string;
  match_type : string; (* "file" | "directory" *)
  score : int;
  indices : int list;
}

let fuzzy_file_name path =
  match String.rindex_opt path '/' with
  | Some i when i + 1 < String.length path ->
      String.sub path (i + 1) (String.length path - i - 1)
  | Some _ -> ""
  | None -> path

let fuzzy_collect matches =
  matches
  |> List.map (fun m ->
         J.Object
           [
             ("root", J.String m.root);
             ("path", J.String m.path);
             ("matchType", J.String m.match_type);
             ("fileName", J.String (fuzzy_file_name m.path));
             ("score", J.int m.score);
             ("indices", J.Array (List.map J.int m.indices));
           ])
  |> List.sort (fun a b ->
         let score j = Option.value (J.as_int (Option.value (J.find "score" j) ~default:J.Null)) ~default:0 in
         let path j = Option.value (J.string_field "path" j) ~default:"" in
         let c = compare (score b) (score a) in
         if c <> 0 then c else compare (path a) (path b))

type fuzzy_session = {
  mutable latest_query : string;
  mutable canceled : bool;
}

let fuzzy_session_new () = { latest_query = ""; canceled = false }

let fuzzy_session_update_query session query =
  if not session.canceled then session.latest_query <- query

let fuzzy_session_drop session = session.canceled <- true

(* Returns notification payload or None when suppressed. *)
let fuzzy_session_snapshot session ~session_id ~snapshot_query matches =
  if session.canceled || snapshot_query <> session.latest_query then None
  else
    Some
      (J.Object
         [
           ("sessionId", J.String session_id);
           ("query", J.String session.latest_query);
           ( "files",
             J.Array
               (if session.latest_query = "" then []
                else fuzzy_collect matches) );
         ])

let fuzzy_session_complete session ~session_id =
  if session.canceled then None
  else Some (J.Object [ ("sessionId", J.String session_id) ])

type fuzzy_worker_outcome =
  | Fuzzy_results of fuzzy_match list
  | Fuzzy_empty_on_disconnect
  | Fuzzy_empty_on_error of string

let fuzzy_worker_decide ~cancel_flag ~disconnected ~search_result =
  if disconnected then Fuzzy_empty_on_disconnect
  else if cancel_flag then Fuzzy_results []
  else
    match search_result with
    | Ok matches -> Fuzzy_results matches
    | Error err -> Fuzzy_empty_on_error err

(* ---------- thread_attachments.rs ---------- *)
(* Caps from codex-state: payload 64KiB, type/identity 256 bytes,
   page 100, default limit THREAD_LIST_DEFAULT_LIMIT=25.
   Committed mutations respond before broadcasting; Created/Removed
   notify, Existing/no-op removal do not. *)

let attachment_max_payload_bytes = 64 * 1024
let attachment_max_type_bytes = 256
let attachment_max_identity_key_bytes = 256
let attachment_max_list_page_size = 100
let attachment_default_limit = 25

let unsupported_attachment_operation operation =
  E.method_not_found
    (operation ^ " is not supported by the configured thread store")

let ensure_attachments_supported ~supported operation =
  if supported then Ok () else Error (unsupported_attachment_operation operation)

let validate_attachment_identity ~attachment_type ~identity_key =
  if is_blank attachment_type then
    Error (E.invalid_params "attachmentType must not be empty")
  else if String.length attachment_type > attachment_max_type_bytes then
    Error
      (E.invalid_params
         (Printf.sprintf "attachmentType must not exceed %d bytes"
            attachment_max_type_bytes))
  else if is_blank identity_key then
    Error (E.invalid_params "identityKey must not be empty")
  else if String.length identity_key > attachment_max_identity_key_bytes then
    Error
      (E.invalid_params
         (Printf.sprintf "identityKey must not exceed %d bytes"
            attachment_max_identity_key_bytes))
  else Ok ()

let validate_attachment_payload_bytes len =
  if len > attachment_max_payload_bytes then
    Error
      (E.invalid_params
         (Printf.sprintf "attachment payload must not exceed %d bytes"
            attachment_max_payload_bytes))
  else Ok ()

let attachment_list_limit = function
  | None -> attachment_default_limit
  | Some limit -> clamp 1 attachment_max_list_page_size limit

let attachment_archive_filter = function
  | None -> "all"
  | Some false -> "nonArchived"
  | Some true -> "archived"

type stored_attachment = {
  att_id : string;
  att_thread_id : string;
  att_type : string;
  att_identity_key : string;
  att_payload : J.t;
  att_created_at : int;
}

let api_thread_attachment a =
  J.Object
    [
      ("id", J.String a.att_id);
      ("attachmentType", J.String a.att_type);
      ("identityKey", J.String a.att_identity_key);
      ("payload", a.att_payload);
      ("createdAt", J.int a.att_created_at);
    ]

let attachment_updated_notification a operation =
  J.Object
    [
      ("threadId", J.String a.att_thread_id);
      ("attachmentType", J.String a.att_type);
      ("identityKey", J.String a.att_identity_key);
      ("attachmentId", J.String a.att_id);
      ("operation", J.String operation);
    ]

(* (response outcome, notification option); response sent first. *)
let attachment_add_outcome = function
  | `Created a ->
      ( "created",
        api_thread_attachment a,
        Some (attachment_updated_notification a "created") )
  | `Existing a -> ("existing", api_thread_attachment a, None)

let attachment_remove_notification = function
  | `Removed a -> Some (attachment_updated_notification a "deleted")
  | `Not_removed -> None

let attachment_store_error operation = function
  | `Unsupported -> unsupported_attachment_operation operation
  | `Invalid_request message -> E.invalid_params message
  | `Thread_not_found thread_id ->
      E.invalid_params ("thread not found: " ^ thread_id)
  | `Other message ->
      E.internal_error
        (Printf.sprintf "failed to process %s: %s" operation message)

(* ---------- plugins/search.rs ---------- *)

let plugin_search_default_limit = 16
let plugin_search_max_limit = 1000
let plugin_search_max_local_results = 100
let plugin_search_no_match_rank = 6

let plugin_search_limit = function
  | None -> plugin_search_default_limit
  | Some limit -> clamp 1 plugin_search_max_limit limit

(* Remote scope decision: remote enabled maps Global/Workspace/
   Personal->User (None stays None); disabled allows only
   None/Workspace as Workspace, Global/Personal get no remote. *)
let plugin_remote_scope ~remote_enabled scope =
  if remote_enabled then
    Some
      (match scope with
       | None -> None
       | Some "global" -> Some "global"
       | Some "workspace" -> Some "workspace"
       | Some "personal" -> Some "user"
       | Some other -> Some other)
  else
    match scope with
    | None | Some "workspace" -> Some (Some "workspace")
    | Some _ -> None

let is_openai_curated_marketplace name =
  name = "openai-curated" || name = "openai-api-curated"

let plugin_shared_marketplace name =
  List.mem name
    [
      "workspace-shared-with-me";
      "workspace-shared-with-me-private";
      "workspace-shared-with-me-unlisted";
    ]

let plugin_remote_filtered ~sharing_enabled marketplace_name =
  (not sharing_enabled) && plugin_shared_marketplace marketplace_name

let marketplace_matches_search_scope marketplace_name scope =
  let is_built_in =
    is_openai_curated_marketplace marketplace_name
    || List.mem marketplace_name
         [
           "openai-bundled";
           "openai-bundled-alpha";
           "codex-official";
           "openai-curated-remote";
           "openai-primary-runtime";
         ]
  in
  match scope with
  | None -> true
  | Some "global" -> is_built_in
  | Some "workspace" -> false
  | Some "personal" -> not is_built_in
  | Some _ -> false

let normalize_search_text value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      let c = Char.lowercase_ascii c in
      if (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') then
        Buffer.add_char buf c
      else if Buffer.length buf > 0 && Buffer.nth buf (Buffer.length buf - 1) <> ' '
      then Buffer.add_char buf ' ')
    value;
  let s = Buffer.contents buf in
  if s <> "" && s.[String.length s - 1] = ' ' then
    String.sub s 0 (String.length s - 1)
  else s

type plugin_summary = {
  plugin_id : string;
  plugin_name : string;
  display_name : string option;
  keywords : string list;
  remote_plugin_id : string option;
  share_remote_plugin_id : string option;
  installed : bool;
  local_version : string option;
}

let plugin_search_match_rank plugin normalized_query =
  if normalized_query = "" then None
  else
    let visible =
      normalize_search_text (Option.value plugin.display_name ~default:"")
    in
    let internal = normalize_search_text plugin.plugin_name in
    let keywords = List.map normalize_search_text plugin.keywords in
    let joined =
      normalize_search_text
        (internal ^ " " ^ visible ^ " " ^ String.concat " " keywords)
    in
    let checks =
      [
        visible = normalized_query;
        internal = normalized_query;
        starts_with normalized_query visible
        || starts_with normalized_query internal;
        contains normalized_query visible
        || contains normalized_query internal;
        List.mem normalized_query keywords;
        List.exists (contains normalized_query) keywords
        || contains normalized_query joined;
      ]
    in
    let rec find i = function
      | [] -> None
      | true :: _ -> Some i
      | false :: rest -> find (i + 1) rest
    in
    find 0 checks

(* Local/remote stitching identity + dedupe key (first page only;
   cursor pages return remote results alone). *)
let plugin_local_identity ~marketplace_name plugin =
  match
    (match plugin.remote_plugin_id with
     | Some _ as r -> r
     | None -> plugin.share_remote_plugin_id)
  with
  | Some remote_id -> "remote:" ^ remote_id
  | None ->
      if is_openai_curated_marketplace marketplace_name then
        "curated:" ^ plugin.plugin_name
      else "plugin:" ^ plugin.plugin_id

let plugin_matches_remote ~local_marketplace local ~remote_marketplace remote =
  let local_remote =
    match local.remote_plugin_id with
    | Some _ as r -> r
    | None -> local.share_remote_plugin_id
  in
  (match local_remote with
   | Some rid -> remote.remote_plugin_id = Some rid
   | None -> false)
  || local.plugin_id = remote.plugin_id
  || (is_openai_curated_marketplace local_marketplace
     && remote_marketplace = "openai-curated-remote"
     && local.plugin_name = remote.plugin_name)

(* Search results always report enabled:false. *)
let plugin_search_result_enabled = false

let plugin_search_empty ~search_term ~plugins_enabled =
  is_blank search_term || not plugins_enabled

(* ---------- command_exec_processor.rs ---------- *)
(* Validation order: local env, empty command, permissionProfile+
   sandboxPolicy, size without tty, output cap conflict, timeout
   conflict, then env overrides, non-inheritable strip, timeout
   sign, cap/expiration/capture decisions. *)

let require_local_environment ~configured =
  if configured then Ok ()
  else Error (E.internal_error "local environment is not configured")

type command_exec_params = {
  command : string list;
  tty : bool;
  has_size : bool;
  output_bytes_cap : int option;
  disable_output_cap : bool;
  timeout_ms : int option;
  disable_timeout : bool;
  has_sandbox_policy : bool;
  has_permission_profile : bool;
}

let validate_command_exec p =
  if p.command = [] then
    Error (E.invalid_request "command must not be empty")
  else if p.has_sandbox_policy && p.has_permission_profile then
    Error
      (E.invalid_request
         "`permissionProfile` cannot be combined with `sandboxPolicy`")
  else if p.has_size && not p.tty then
    Error (E.invalid_params "command/exec size requires tty: true")
  else if p.disable_output_cap && p.output_bytes_cap <> None then
    Error
      (E.invalid_params
         "command/exec cannot set both outputBytesCap and disableOutputCap")
  else if p.disable_timeout && p.timeout_ms <> None then
    Error
      (E.invalid_params
         "command/exec cannot set both timeoutMs and disableTimeout")
  else
    match p.timeout_ms with
    | Some ms when ms < 0 ->
        Error
          (E.invalid_params
             (Printf.sprintf
                "command/exec timeoutMs must be non-negative, got %d" ms))
    | _ -> Ok ()

type command_exec_decisions = {
  cap : [ `No_cap | `Cap of int | `Default_cap ];
  expiration : [ `Cancellation | `Timeout_ms of int | `Default_timeout ];
  capture : [ `Full_buffer | `Shell_tool ];
}

let command_exec_decide p =
  {
    cap =
      (if p.disable_output_cap then `No_cap
       else
         match p.output_bytes_cap with
         | Some cap -> `Cap cap
         | None -> `Default_cap);
    expiration =
      (if p.disable_timeout then `Cancellation
       else
         match p.timeout_ms with
         | Some ms -> `Timeout_ms ms
         | None -> `Default_timeout);
    capture = (if p.disable_output_cap then `Full_buffer else `Shell_tool);
  }

(* Env overrides: Some sets, None removes; then non-inheritable
   names are stripped regardless of override. *)
let command_exec_env ~base ~overrides ~is_non_inheritable =
  let env =
    List.fold_left
      (fun env (key, value) ->
        let env = List.remove_assoc key env in
        match value with Some v -> (key, v) :: env | None -> env)
      base overrides
  in
  List.filter (fun (name, _) -> not (is_non_inheritable name)) env

let command_exec_cwd ~config_cwd = function
  | None -> config_cwd
  | Some cwd ->
      if String.length cwd > 0 && cwd.[0] = '/' then cwd
      else config_cwd ^ "/" ^ cwd

let command_exec_sandbox_cwd ~config_cwd ~cwd ~has_permission_profile =
  if has_permission_profile then cwd else config_cwd

let command_exec_permission_profile_warning warnings =
  List.find_opt
    (contains "Configured value for `permission_profile` is disallowed")
    warnings

(* ---------- thread_goal_processor.rs ---------- *)

let goal_feature_gate ~enabled =
  if enabled then Ok ()
  else Error (E.invalid_request "goals feature is disabled")

let goal_resulting_status ~requested ~existing =
  match requested with
  | Some status -> status
  | None -> Option.value existing ~default:"active"

(* Provider check only when resulting status is Active and the
   thread is loaded; stopping stays possible under policy change. *)
let goal_needs_provider_check ~resulting_status ~thread_loaded =
  resulting_status = "active" && thread_loaded

let goal_objective_update = function
  | None -> `Keep
  | Some objective -> `Set (trim objective)

let goal_token_budget_update = function
  | None -> `Keep
  | Some budget -> `Set budget

let goal_records_user_update ~origin_is_user ~objective ~status =
  origin_is_user && (objective <> None || status <> None)

let goal_ephemeral_error thread_id =
  E.invalid_request ("ephemeral thread does not support goals: " ^ thread_id)

let goal_thread_not_found thread_id =
  E.invalid_request ("thread not found: " ^ thread_id)

let goal_metadata_mismatch =
  E.invalid_request "thread metadata does not match requested id"

let goal_state_db_unavailable =
  E.internal_error "sqlite state db unavailable for thread goals"

let goal_service_error = function
  | `Invalid_request message -> E.invalid_request message
  | `Internal message -> E.internal_error message

let goal_status_to_api status =
  if
    List.mem status
      [ "active"; "paused"; "blocked"; "usageLimited"; "budgetLimited"; "complete" ]
  then Some status
  else None

(* Pending resume state: emit only with Goals on; thread db wins
   over processor db. *)
let goal_pending_resume ~goals_enabled ~thread_has_db ~processor_has_db =
  if not goals_enabled then (false, `None)
  else if thread_has_db then (true, `Thread)
  else if processor_has_db then (true, `Processor)
  else (true, `None)

(* Ordered emit: listener channel first, direct notification on
   closed/absent channel. *)
let goal_emit_route ~has_listener ~send_ok =
  if has_listener && send_ok then `Listener else `Direct

(* ---------- thread_sample.rs ---------- *)

let sample_timeout_seconds = 30
let sample_max_output_bytes = 64 * 1024
let sample_delta_channel_buffer = 16

let sample_snapshot_note =
  "\nThis snapshot is a copy of the source thread’s history taken while \
   its turn was still running. Making the copy did not stop the source \
   turn. A tool call that was pending at capture may appear as \
   \"aborted\" in this copy.\n"

let sample_validate_request ~expected_turn_id ~prompt =
  if is_blank expected_turn_id || is_blank prompt then
    Error
      (E.invalid_request
         "thread/sample requires a nonblank expectedTurnId and prompt")
  else Ok ()

let sample_source_gate ~allow_in_progress_turn ~running ~ephemeral
    ~non_root_agent =
  if (not allow_in_progress_turn) && running then
    Error (E.invalid_request "sample source must be idle")
  else if ephemeral || non_root_agent then
    Error
      (E.invalid_request "sample source must be a persistent root thread")
  else Ok ()

(* Latest-turn admission: in-progress latest only with opt-in. *)
let sample_latest_turn_admission ~allow_in_progress_turn ~latest_is_expected
    ~latest_in_progress =
  if not latest_is_expected then
    Error
      (E.invalid_request
         (if allow_in_progress_turn then
            "sample source turn must be the latest turn"
          else "sample source turn must be the latest finished turn"))
  else if latest_in_progress && not allow_in_progress_turn then
    Error
      (E.invalid_request "sample source turn must be the latest finished turn")
  else Ok latest_in_progress

let sample_effort_kept ~supports_updates ~provider_is_openai effort =
  if supports_updates && provider_is_openai then effort else None

let sample_disable_mcp_marker ~disable_mcp ~use_responses_lite
    ~has_additional_tools =
  disable_mcp && use_responses_lite && has_additional_tools

let sample_output_append ~current_bytes ~part_bytes =
  if current_bytes + part_bytes > sample_max_output_bytes then
    Error (E.internal_error "sample output exceeds limit")
  else Ok (current_bytes + part_bytes)

let sample_text_result ~text_only ~text =
  if text_only && not (is_blank text) then Some text else None

let sample_error kind =
  E.internal_error
    (match kind with
     | `Task_stopped -> "sample task stopped"
     | `Timed_out -> "sample timed out"
     | `Canceled -> "sample canceled"
     | `Turn_not_admitted -> "sample turn was not admitted"
     | `Request_stopped -> "sample request stopped"
     | `Turn_stopped -> "sample turn stopped"
     | `Requires_interaction -> "sample turn requires client interaction"
     | `Stream_ended -> "sample stream ended before completion"
     | `Without_response -> "sample completed without a response")

let sample_source_changed = E.invalid_request "sample source changed"

let transcribed_modules =
  [
    ("app-server/src/fuzzy_file_search.rs", 286);
    ("app-server/src/request_processors/thread_attachments.rs", 295);
    ("app-server/src/request_processors/plugins/search.rs", 354);
    ("app-server/src/request_processors/command_exec_processor.rs", 415);
    ("app-server/src/request_processors/thread_goal_processor.rs", 559);
    ("app-server/src/thread_sample.rs", 561);
  ]
