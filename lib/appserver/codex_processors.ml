(* Request processors for the 200 client methods (T8 second pass).
   Upstream: app-server/src/message_processor.rs dispatch arms +
   request_processors/*.rs (thread/turn/fs/command_exec/
   process_exec/mcp/config/catalog/environment/git/search/
   account/apps/plugins/marketplace/remote_control/feedback/
   diagnostics/...), wire shapes app-server-protocol v2/*.rs.
   Every registered wire name has an arm here: real in-memory/fs/
   process implementation where the backend is local, otherwise
   the upstream stub shape -32601 "{wire} is not implemented yet"
   with the deep-backend reason in [stub_reason] (registered, not
   silent).  thread/start|resume, turn/start|steer|interrupt,
   model/list, config/read, initialize stay in codex_server.ml.
   Reuse note: fs/command execution shapes mirror ococ lib/tools
   pipe-runner semantics but code is new (opencode tool names
   dropped, lion criterion); MCP via codex_mcp_client. *)

module J = Codex_json
module R = Codex_rpc
module Store = Codex_thread_store
module Mcp = Codex_mcp
module Mcp_client = Codex_mcp_client
module Account_marketplace = Codex_appserver_account_marketplace_processors
module Permissions_history = Codex_appserver_permissions_history_account_semantics
module Archive = Codex_feedback_archive
module Catalog = Codex_appserver_catalog_registry
module Config_origins = Codex_appserver_config_origins
module Account_access =
  Codex_appserver_account_enterprise_access_semantics
module Capability_policy =
  Codex_appserver_capability_feature_policy_semantics
module Live_runtime =
  Codex_appserver_live_thread_client_runtime_decision_semantics
module Project_wiring =
  Codex_appserver_project_production_wiring_semantics
module Env_wiring =
  Codex_appserver_environment_production_wiring_semantics
module Catalog_list_wiring =
  Codex_appserver_catalog_list_production_wiring_semantics
module Content_wiring =
  Codex_appserver_thread_content_production_wiring_semantics
module Remote_image_wiring =
  Codex_appserver_unit_remote_image_gate_semantics
module Direct_input_gate_wiring =
  Codex_appserver_unit_direct_input_gate_arms_semantics
module Search_git_wiring =
  Codex_appserver_search_git_mcp_status_production_wiring_semantics
module Provider_wiring =
  Codex_appserver_provider_catalog_production_wiring_semantics
module Review_feedback_wiring =
  Codex_appserver_review_feedback_memory_production_wiring_semantics
module Command_process_wiring =
  Codex_appserver_command_process_production_wiring_semantics
module Queue_goal_wiring =
  Codex_appserver_thread_queue_goal_mcp_production_wiring_semantics
module Lifecycle_wiring =
  Codex_appserver_thread_lifecycle_list_settings_production_wiring_semantics
module Turn_realtime_wiring =
  Codex_appserver_turn_realtime_verification_production_wiring_semantics
module Search_auth_wiring =
  Codex_appserver_search_auth_environment_production_wiring_semantics
module Unit_params_wiring =
  Codex_appserver_unit_empty_params_memory_read_production_wiring_semantics
module Config_write_wiring =
  Codex_appserver_config_write_production_wiring_semantics
module Resume_decode_wiring =
  Codex_appserver_unit_thread_resume_decode_semantics
module Thread_id_wiring =
  Codex_appserver_unit_thread_id_parse_normalize_semantics
module Project_section_wiring =
  Codex_appserver_project_section_decode_production_wiring_semantics
module Fs_decode_wiring =
  Codex_appserver_fs_decode_production_wiring_semantics
module Unit_mcp_wiring =
  Codex_appserver_unit_mcp_tool_call_decode_semantics
module Settings_value_wiring =
  Codex_appserver_unit_settings_value_semantics
module Feature_gate_wiring =
  Codex_appserver_unit_feature_disabled_gate_semantics
module Goal_budget_wiring =
  Codex_appserver_unit_goal_budget_cap_semantics
module Review_target_wiring =
  Codex_appserver_unit_review_target_semantics
module Fork_boundary_wiring =
  Codex_appserver_unit_thread_fork_boundary_semantics
module Permissions_profile_wiring =
  Codex_appserver_unit_permissions_profile_gate_semantics
module Disabled_plugins_wiring =
  Codex_appserver_unit_disabled_plugin_ids_semantics
module List_filter_wiring =
  Codex_appserver_unit_thread_list_filter_value_semantics
module Command_policy_wiring =
  Codex_appserver_unit_command_exec_policy_semantics
module List_cursor_wiring =
  Codex_appserver_unit_list_cursor_value_semantics
module Thread_list_cursor_wiring =
  Codex_appserver_unit_thread_list_cursor_value_semantics
module Git_origin_wiring =
  Codex_appserver_unit_git_origin_url_value_semantics
module Shell_command_wiring =
  Codex_appserver_unit_shell_command_value_semantics
module Thread_delete_wiring =
  Codex_appserver_unit_thread_delete_saved_side_chat_value_semantics


type command_session = {
  pid : int;
  request_id : R.request_id;
  process_id : string;
  stdin_oc : out_channel option ref;
  stdout_fd : Unix.file_descr;
  stderr_fd : Unix.file_descr;
  stream_stdin : bool;
  stream_output : bool;
  tty : bool;
  mutable size : (int * int) option;
  output_cap : int option;
  deadline : float option;
}

type context = {
  store : Store.store;
  codex_home : string;
  cwd : string;
  cli_version : string;
  default_model_provider : string;
  notify : string -> J.t -> R.message list;
  originator : string option;
  mcp_registry : Mcp_client.registry;
  watches : (string, string) Hashtbl.t;
  fuzzy_sessions : (string, string list) Hashtbl.t;
  processes : (string, int * out_channel * bool * bool) Hashtbl.t;
  config_overrides : (string, J.t) Hashtbl.t;
  experimental : (string, bool) Hashtbl.t;
  environments : (string, string) Hashtbl.t;
  mutable extra_skill_roots : string list;
  backend_state : Account_marketplace.state;
  (* Running auth-policy snapshot taken at context creation
     (auth manager upstream): later requirements.toml edits do
     not move allowedLoginMethods or the login gate. *)
  login_policy : Account_access.login_policy;
  command_sessions : (string, command_session) Hashtbl.t;
  pty_sizes : (string, int * int) Hashtbl.t;
  event_streams : (string, string) Hashtbl.t;
  compaction_states :
    (string, Permissions_history.Processors_semantics.compaction_state) Hashtbl.t;
  (* Queue auto-start / queue/start turn runner supplied by
     codex_server (turn execution + notification fan-out);
     None in bare processor tests, where queued input stays
     queued (entry 646). *)
  mutable start_queued_turn :
    (Store.thread -> J.t -> string -> J.t * R.message list) option;
}

let create_context ~store ~codex_home ~cwd ~cli_version
    ~default_model_provider ~notify ~mcp_registry ?originator () =
  let login_policy = Account_access.login_policy_snapshot codex_home in
  let backend_state = Account_marketplace.create_state () in
  backend_state.Account_marketplace.allowed_login_methods <-
    Account_access.effective_login_methods login_policy;
  {
    store;
    codex_home;
    cwd;
    cli_version;
    default_model_provider;
    notify;
    originator;
    mcp_registry;
    watches = Hashtbl.create 4;
    fuzzy_sessions = Hashtbl.create 4;
    processes = Hashtbl.create 4;
    config_overrides = Hashtbl.create 8;
    experimental = Hashtbl.create 8;
    environments = Hashtbl.create 4;
    extra_skill_roots = [];
    backend_state;
    login_policy;
    command_sessions = Hashtbl.create 4;
    pty_sizes = Hashtbl.create 4;
    event_streams = Hashtbl.create 4;
    compaction_states = Hashtbl.create 4;
    start_queued_turn = None;
  }

let respond id result = R.Response { id; result }
let respond_error id error = R.Error_message { id; error }
let ok id result = [ respond id result ]
let empty id = ok id (J.Object [])
let invalid id message = [ respond_error id (R.invalid_request message) ]


(* Project wire shape (protocol v2/project.rs Project): roots are
   [{path}], metadata a string map, recencyAt null until a member
   thread exists.  Validation wording from
   request_processors/projects.rs (invalid_params = -32602). *)
(* recencyAt: newest non-archived member thread's recency
   (state PROJECT_SELECT MAX(recency_at_ms)), null when no
   member exists; stored thread recency is in seconds. *)
let project_recency_at ctx (p : Store.project) =
  Hashtbl.fold
    (fun _ (thread : Store.thread) acc ->
      if
        thread.Store.project_id = Some p.Store.project_id
        && not thread.Store.archived
      then
        match acc with
        | Some current -> Some (max current thread.Store.recency_at)
        | None -> Some thread.Store.recency_at
      else acc)
    ctx.store.Store.threads None

let project_json ctx (p : Store.project) =
  J.Object
    [
      ("id", J.String p.Store.project_id);
      ("name", J.String p.Store.project_name);
      ( "roots",
        J.Array
          (List.map
             (fun path -> J.Object [ ("path", J.String path) ])
             p.Store.roots) );
      ( "metadata",
        J.Object
          (List.map (fun (k, v) -> (k, J.String v)) p.Store.metadata) );
      ("createdAt", J.int p.Store.created_at);
      ("updatedAt", J.int p.Store.updated_at);
      ("recencyAt",
        match project_recency_at ctx p with
        | Some seconds -> J.int seconds
        | None -> J.Null);
    ]

let invalid_params id message =
  [ respond_error id (R.invalid_params message) ]

(* memory/reset (thread_processor memory_reset_response_inner,
   deepening63): clear the contents of both memory roots
   without creating a missing root and without following
   symlinks; threads and their memory mode are untouched. *)
let rec clear_directory_contents path =
  match Sys.readdir path with
  | exception Sys_error _ -> ()
  | entries ->
      Array.iter
        (fun entry ->
          let child = Filename.concat path entry in
          match (Unix.lstat child).Unix.st_kind with
          | Unix.S_DIR ->
              clear_directory_contents child;
              (try Unix.rmdir child with Unix.Unix_error _ -> ())
          | _ -> (try Unix.unlink child with Unix.Unix_error _ -> ())
          | exception Unix.Unix_error _ -> ())
        entries

let read_file_opt path =
  match open_in_bin path with
  | exception Sys_error _ -> None
  | channel ->
      let length = in_channel_length channel in
      let text = really_input_string channel length in
      close_in channel;
      Some text

let resolve_project_root root =
  match Unix.realpath root with
  | resolved -> Some resolved
  | exception Unix.Unix_error _ -> None

let params_obj = function Some (J.Object _ as p) -> p | _ -> J.Object []
let str_field params key = J.string_field key params
let int_field params key =
  match J.find key params with
  | Some (J.Number n) -> int_of_string_opt n
  | _ -> None

let bool_field params key = J.bool_field key params

(* Stored credential for getAuthStatus/account/read
   (account_processor.rs, deepening62): auth.json written by
   account/login/start (OPENAI_API_KEY or tokens.access_token)
   and the CODEX_ACCESS_TOKEN personal-access-token env.
   Returns (mode, token); the decision core decides export. *)
module Account_mcp_runtime =
  Codex_appserver_account_mcp_runtime_decision_semantics

let stored_auth ctx =
  match Sys.getenv_opt "CODEX_ACCESS_TOKEN" with
  | Some token when token <> "" ->
      (Some Account_mcp_runtime.Personal_access_token, Some token)
  | _ -> (
      match
        Account_access.read_file_opt
          (Filename.concat ctx.codex_home "auth.json")
      with
      | None -> (None, None)
      | Some text -> (
          match J.parse text with
          | Error _ -> (None, None)
          | Ok json -> (
              let access_token =
                match J.find "tokens" json with
                | Some tokens -> J.string_field "access_token" tokens
                | None -> None
              in
              match access_token with
              | Some token when token <> "" ->
                  (Some Account_mcp_runtime.Chatgpt, Some token)
              | _ -> (
                  match J.string_field "OPENAI_API_KEY" json with
                  | Some key when key <> "" ->
                      (Some Account_mcp_runtime.Api_key, Some key)
                  | _ -> (None, None)))))

let user_config_json ctx =
  match
    Codex_appserver_config_origins.load_user_layer
      ~codex_home:ctx.codex_home
  with
  | Some layer -> layer.Codex_appserver_config_origins.value
  | None -> J.Object []

(* Feature resolution (capability/feature/policy deepening):
   explicit [features] table of a parsed config value, bool or
   {enabled = bool} shapes. *)
let explicit_feature_fields config =
  match J.find "features" config with
  | Some (J.Object fields) -> fields
  | _ -> []

let explicit_feature_value fields key =
  match List.assoc_opt key fields with
  | Some (J.Bool b) -> Some b
  | Some (J.Object inner) -> (
      match List.assoc_opt "enabled" inner with
      | Some (J.Bool b) -> Some b
      | _ -> None)
  | _ -> None

(* Managed feature requirements: requirements.toml [features]
   booleans, re-read fresh like the rest of requirements. *)
let requirement_feature_fields ctx =
  match
    Account_access.read_file_opt
      (Filename.concat ctx.codex_home "requirements.toml")
  with
  | None -> []
  | Some text -> (
      match Config_origins.parse_toml text with
      | Ok value -> explicit_feature_fields value
      | Error _ -> [])

(* Feature gate resolution (unit round 9): managed
   requirement, else explicit user config, else runtime
   enablement, else the spec default -- the precedence
   experimentalFeature/list already reports, now also
   enforced fail-closed by the goal / plugin-share /
   memory-import arms instead of assuming defaults. *)
let feature_enabled ctx key =
  Feature_gate_wiring.effective_feature_enabled
    ~requirement:
      (explicit_feature_value (requirement_feature_fields ctx) key)
    ~explicit_config:
      (explicit_feature_value
         (explicit_feature_fields (user_config_json ctx))
         key)
    ~runtime_enablement:(Hashtbl.find_opt ctx.experimental key)
    ~default_enabled:(Feature_gate_wiring.feature_default_enabled key)

(* Managed requirements projection for configRequirements/read
   (config_processor.rs + protocol v2/config.rs): application,
   browserUse, inAppBrowser, agent network, chatgptBaseUrl and
   autoReview fields null-filled like upstream; empty
   browser_use/in_app_browser tables alone collapse to null. *)
module Requirements_policy =
  Codex_appserver_requirements_policy_decision_semantics

let req_field value key =
  match value with
  | J.Object fields -> List.assoc_opt key fields
  | _ -> None

let req_opt value key =
  Option.value (req_field value key) ~default:J.Null

let req_domains value =
  match value with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (domain, permission) ->
             ( Requirements_policy.normalize_application_domain domain,
               permission ))
           fields)
  | _ -> J.Object []

let req_application_wire toml =
  match req_field toml "application" with
  | None -> J.Null
  | Some application ->
      let network =
        match req_field application "network" with
        | None -> J.Null
        | Some network ->
            J.Object
              [
                ( "enabled",
                  match req_field network "enabled" with
                  | Some (J.Bool _ as enabled) -> enabled
                  | _ -> J.Bool true );
                ( "domains",
                  req_domains
                    (Option.value (req_field network "domains")
                       ~default:(J.Object [])) );
              ]
      in
      let storage =
        match req_field application "storage" with
        | None -> J.Null
        | Some storage ->
            J.Object
              [
                ( "defaultProjectParent",
                  req_opt storage "default_project_parent" );
                ( "projectlessWorkspaceRoot",
                  req_opt storage "projectless_workspace_root" );
              ]
      in
      J.Object [ ("network", network); ("storage", storage) ]

let req_browser_use_wire toml =
  match req_field toml "browser_use" with
  | Some (J.Object fields) when fields <> [] ->
      let browser = J.Object fields in
      J.Object
        [
          ("extension", req_opt browser "extension");
          ("allowWebmcp", req_opt browser "allow_webmcp");
          ( "bypassNetworkSandboxPolicy",
            req_opt browser "bypass_network_sandbox_policy" );
          ("allowHistoryAccess", req_opt browser "allow_history_access");
          ("disableAutoReview", req_opt browser "disable_auto_review");
          ( "allowGlobalPersistentApproval",
            req_opt browser "allow_global_persistent_approval" );
          ("defaultOriginPolicy", req_opt browser "default_origin_policy");
          ("origins", req_opt browser "origins");
        ]
  | _ -> J.Null

let req_in_app_browser_wire toml =
  match req_field toml "in_app_browser" with
  | None -> J.Null
  | Some browser ->
      J.Object
        [
          ( "allowExternalBrowserSettingsImport",
            req_opt browser "allow_external_browser_settings_import" );
        ]

let req_agent_network_wire toml =
  let domains_of table =
    match req_field toml table with
    | Some value -> req_field value "domains"
    | None -> None
  in
  let permissions_domains =
    match req_field toml "permissions" with
    | Some permissions -> (
        match req_field permissions "network" with
        | Some network -> req_field network "domains"
        | None -> None)
    | None -> None
  in
  match
    List.find_map Fun.id
      [
        domains_of "network_proxy";
        domains_of "experimental_network";
        permissions_domains;
      ]
  with
  | None -> J.Null
  | Some domains -> J.Object [ ("domains", req_domains domains) ]

let req_auto_review_wire toml =
  match req_field toml "auto_review" with
  | None -> J.Null
  | Some review ->
      J.Object
        [
          ("requiredOnModels", req_opt review "required_on_models");
          ("ignoreRules", req_opt review "ignore_rules");
        ]

(* Fresh-parse validation: wildcard application domains and a
   non-boolean import policy fail the read naming the key. *)
let req_validate toml =
  let application_domains =
    match req_field toml "application" with
    | Some application -> (
        match req_field application "network" with
        | Some network -> (
            match req_field network "domains" with
            | Some (J.Object fields) -> List.map fst fields
            | _ -> [])
        | None -> [])
    | None -> []
  in
  if
    List.exists
      (fun domain ->
        not (Requirements_policy.application_domain_valid domain))
      application_domains
  then Error Requirements_policy.invalid_application_domain_error
  else
    match req_field toml "in_app_browser" with
    | Some browser -> (
        match
          req_field browser "allow_external_browser_settings_import"
        with
        | None | Some (J.Bool _) -> Ok ()
        | Some _ -> Error Requirements_policy.invalid_import_policy_error)
    | None -> Ok ()

let req_meaningful toml =
  match toml with
  | J.Object fields ->
      List.exists
        (fun (key, value) ->
          match (key, value) with
          | ("browser_use" | "in_app_browser"), J.Object [] -> false
          | _ -> true)
        fields
  | _ -> false

(* Trusted thread project config: <cwd>/.codex/config.toml
   [features], only when the user config marks the cwd trusted
   (projects."<cwd>".trust_level = "trusted"). *)
let project_feature_fields ctx thread =
  let user = user_config_json ctx in
  let trusted =
    match J.find "projects" user with
    | Some (J.Object projects) -> (
        match List.assoc_opt thread.Store.cwd projects with
        | Some project ->
            J.string_field "trust_level" project = Some "trusted"
        | None -> false)
    | _ -> false
  in
  if not trusted then []
  else
    match
      Account_access.read_file_opt
        (Filename.concat
           (Filename.concat thread.Store.cwd ".codex")
           "config.toml")
    with
    | None -> []
    | Some text -> (
        match Config_origins.parse_toml text with
        | Ok value -> explicit_feature_fields value
        | Error _ -> [])

let thread_of ctx params =
  match str_field params "threadId" with
  | None -> Error "missing field `threadId`"
  | Some id -> (
      (* load_thread (unit-test round 2): parse first, lookup
         and not-found wording on the normalized id *)
      match Thread_id_wiring.parse_thread_id id with
      | Error message -> Error message
      | Ok normalized -> (
          match Store.find ctx.store normalized with
          | Some thread -> Ok thread
          | None ->
              Error
                (Printf.sprintf "thread not found: %s" normalized)))

let with_thread ctx id params f =
  match thread_of ctx params with
  | Error message -> invalid id message
  | Ok thread -> f thread

(* Per-method missing-thread wording (thread_processor):
   thread/read + turn arms "thread not loaded: {id}",
   thread/resume + paginated lists "no rollout found for
   thread id {id}", most others "thread not found: {id}". *)
let with_thread_missing ctx id params missing f =
  match str_field params "threadId" with
  | None -> invalid id "missing field `threadId`"
  | Some thread_id -> (
      match Thread_id_wiring.parse_thread_id thread_id with
      | Error message -> invalid id message
      | Ok normalized -> (
          match Store.find ctx.store normalized with
          | Some thread -> f thread
          | None -> invalid id (missing normalized)))

(* Ephemeral gates (fix round 12, oracle fresh-home probes):
   goal/queue/section arms reject ephemeral threads with
   per-surface wording before any other validation beyond
   the id parse; turns/list has its own plural wording. *)
let ephemeral_goal_error thread =
  Printf.sprintf "ephemeral thread does not support goals: %s"
    thread.Store.id

let ephemeral_queue_error thread =
  Printf.sprintf
    "ephemeral thread does not support queued submissions: %s"
    thread.Store.id

(* ThreadId::from_string (uuid crate) rejection wording for the
   arms that parse the id before any store lookup
   (thread/unsubscribe, thread/metadata/update,
   thread/memoryMode/set): non-hex characters report the first
   offending character with its 1-based position *)
let thread_id_parse_error thread_id =
  Thread_id_wiring.parse_error thread_id

let normalized_thread_id thread_id =
  Option.value (Thread_id_wiring.normalized thread_id)
    ~default:thread_id

(* Catalog list thread load (deepening72): ThreadId parse
   first, then the store lookup under the normalized
   hyphenated form; the not-found wording prints the
   parsed id, matching hooks/list and app/{list,installed}
   load_thread upstream. *)
let catalog_thread ctx thread_id =
  match thread_id_parse_error thread_id with
  | Some message -> Error message
  | None -> (
      let normalized =
        Option.value
          (Catalog_list_wiring.normalize_thread_id thread_id)
          ~default:thread_id
      in
      match Store.find ctx.store normalized with
      | Some thread -> Ok thread
      | None ->
          Error (Printf.sprintf "thread not found: %s" normalized))

(* ensure_direct_input_allowed (deepening73, unit round
   13): a thread spawned as a subagent rejects direct
   input arms -- every gated wire in
   Direct_input_gate_wiring.gated_arms runs this after the
   thread load; goal get and queue list/delete/reorder
   stay ungated upstream. *)
let direct_input_blocked (thread : Store.thread) =
  (* thread_input.rs can_accept_direct_input: only a
     thread-spawn sub-agent on the v2 runtime (v2 | v3)
     rejects; a v1 sub-agent accepts direct input *)
  Codex_appserver_unit_turn_input_value_semantics
  .direct_input_blocked
    ~subagent_thread_spawn:thread.Store.subagent_thread_spawn
    ~multi_agent_version:thread.Store.multi_agent_version

let thread_json ctx thread =
  Store.thread_json ~cli_version:ctx.cli_version thread

let page items limit =
  match limit with
  | Some n when n >= 0 && List.length items > n ->
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      (take n items, Some (string_of_int n))
  | _ -> (items, None)

(* ---------- fs processor (fs_processor.rs) ---------- *)

let base64_encode = Codex_transport.base64_encode

let base64_decode s =
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let buf = Buffer.create (String.length s * 3 / 4) in
  let acc = ref 0 and bits = ref 0 in
  String.iter
    (fun c ->
      let v = value c in
      if v >= 0 then begin
        acc := (!acc lsl 6) lor v;
        bits := !bits + 6;
        if !bits >= 8 then begin
          bits := !bits - 8;
          Buffer.add_char buf (Char.chr ((!acc lsr !bits) land 0xff))
        end
      end)
    s;
  Buffer.contents buf

let read_file_bytes path =
  let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
  let len = (Unix.fstat fd).Unix.st_size in
  let buf = Bytes.create len in
  let rec fill offset =
    if offset < len then
      let n = Unix.read fd buf offset (len - offset) in
      if n > 0 then fill (offset + n)
  in
  fill 0;
  Unix.close fd;
  Bytes.to_string buf

let write_file_bytes path data =
  let oc = open_out_bin path in
  output_string oc data;
  close_out oc

let rec mkdir_p path =
  if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

(* remove_dir_all semantics: symlinks are unlinked, never
   followed into their target tree (deepening67) *)
let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Array.iter
        (fun name -> remove_tree (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path

(* map_fs_error (fs_processor.rs): InvalidInput -> invalid
   request, everything else internal error; io::Error Display is
   "{strerror} (os error {errno})". *)
let errno_of_unix_error = function
  | Unix.EPERM -> 1
  | Unix.ENOENT -> 2
  | Unix.EIO -> 5
  | Unix.EACCES -> 13
  | Unix.EEXIST -> 17
  | Unix.ENOTDIR -> 20
  | Unix.EISDIR -> 21
  | Unix.EINVAL -> 22
  | Unix.ENOSPC -> 28
  | Unix.EPIPE -> 32
  | Unix.ENAMETOOLONG -> 36
  | Unix.ENOTEMPTY -> 39
  | Unix.ELOOP -> 40
  | _ -> 5

let fs_error id err =
  let message =
    Printf.sprintf "%s (os error %d)" (Unix.error_message err)
      (errno_of_unix_error err)
  in
  if err = Unix.EINVAL then invalid id message
  else [ respond_error id (R.internal_error message) ]

(* fs/copy (fs_processor.rs): directories require recursive,
   may not be copied into themselves/descendants, symlinks are
   preserved with literal targets, standalone special files are
   rejected and special files inside a recursive tree are
   ignored (deepening47). *)
exception Fs_copy_reject of string

let fs_copy_normalize path =
  let n = String.length path in
  if n > 1 && path.[n - 1] = '/' then String.sub path 0 (n - 1) else path

let rec fs_copy_entry ~top ~recursive src dst =
  match (Unix.lstat src).Unix.st_kind with
  | Unix.S_REG -> write_file_bytes dst (read_file_bytes src)
  | Unix.S_LNK ->
      (try Sys.remove dst with Sys_error _ -> ());
      Unix.symlink (Unix.readlink src) dst
  | Unix.S_DIR ->
      if top && not recursive then
        raise
          (Fs_copy_reject
             "fs/copy requires recursive: true when sourcePath is a \
              directory");
      mkdir_p dst;
      Array.iter
        (fun name ->
          fs_copy_entry ~top:false ~recursive
            (Filename.concat src name) (Filename.concat dst name))
        (Sys.readdir src)
  | _ ->
      if top then
        raise
          (Fs_copy_reject
             "fs/copy only supports regular files, directories, and \
              symlinks")

let fs_copy ~recursive src dst =
  let src_n = fs_copy_normalize src and dst_n = fs_copy_normalize dst in
  if
    (Unix.lstat src).Unix.st_kind = Unix.S_DIR
    && (dst_n = src_n
       || String.length dst_n > String.length src_n
          && String.sub dst_n 0 (String.length src_n + 1) = src_n ^ "/")
  then
    raise
      (Fs_copy_reject
         "fs/copy cannot copy a directory to itself or one of its \
          descendants");
  fs_copy_entry ~top:true ~recursive src dst

module Fs_wiring = Codex_appserver_fs_production_wiring_semantics

(* create_dir_all semantics: existing directory is Ok, an
   existing non-directory or a blocked ancestor propagates. *)
let rec create_dir_all path =
  match Unix.mkdir path 0o755 with
  | () -> ()
  | exception Unix.Unix_error (Unix.EEXIST, _, _) ->
      if (Unix.stat path).Unix.st_kind <> Unix.S_DIR then
        raise (Unix.Unix_error (Unix.EEXIST, "mkdir", path))
  | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
      let parent = Filename.dirname path in
      if parent = path then
        raise (Unix.Unix_error (Unix.ENOENT, "mkdir", path))
      else begin
        create_dir_all parent;
        create_dir_all path
      end

let fs_dispatch_body ctx id wire params
    (decoded : Fs_decode_wiring.decoded) =
  let path = decoded.Fs_decode_wiring.path in
  (* AbsolutePathBuf params reject relative/tilde paths at
     deserialization, before the arm runs (deepening67);
     createUniqueDirectory (plain PathBuf) and unwatch (no
     path) are exempt. *)
  let relative_path_rejected =
    match (wire, path) with
    | ( ( "fs/readFile" | "fs/writeFile" | "fs/createDirectory"
        | "fs/getMetadata" | "fs/readDirectory" | "fs/remove"
        | "fs/watch" ),
        Some path ) ->
        not (Fs_wiring.is_absolute_path path)
    | _ -> false
  in
  if relative_path_rejected then invalid id Fs_wiring.absolute_path_error
  else
  match (wire, path) with
  | "fs/readFile", Some path -> (
      try
        ok id
          (J.Object
             [ ("dataBase64", J.String (base64_encode (read_file_bytes path))) ])
      with
      | Unix.Unix_error (err, _, _) -> fs_error id err
      | Sys_error _ -> fs_error id Unix.ENOENT)
  | "fs/writeFile", Some path -> (
      match decoded.Fs_decode_wiring.data_base64 with
      | None -> invalid id "missing field `dataBase64`"
      | Some data -> (
          (* STANDARD decode first; invalid base64 rejects
             before the file is touched (deepening67) *)
          match Fs_wiring.strict_base64_decode data with
          | Error detail ->
              invalid id (Fs_wiring.write_file_base64_error detail)
          | Ok bytes -> (
              try
                write_file_bytes path bytes;
                empty id
              with
              | Unix.Unix_error (err, _, _) -> fs_error id err
              | Sys_error _ -> fs_error id Unix.ENOENT)))
  | "fs/createDirectory", Some path -> (
      (* recursive defaults to true; errors propagate instead
         of an unconditional empty success (deepening67) *)
      try
        if Fs_wiring.default_true decoded.Fs_decode_wiring.recursive then
          create_dir_all path
        else Unix.mkdir path 0o755;
        empty id
      with
      | Unix.Unix_error (err, _, _) -> fs_error id err
      | Sys_error _ -> fs_error id Unix.ENOENT)
  | "fs/createUniqueDirectory", Some path -> (
      (* unique_directory.rs (deepening64): validate every input
         before creating ancestors; only the explicitly named
         resolveSymlinksThrough prefix may redirect, and its
         resolved form must be UTF-8 representable before any
         candidate is claimed (prepare errors carry
         directoryClaimAttempted=false).  Below the prefix,
         traversal is no-follow.  Candidates are base,
         base-2..base-100, then five UUID suffixes; the atomic
         exclusive mkdir is the claim. *)
      let module M =
        Codex_appserver_live_verification_realtime_telemetry_decision_semantics
      in
      let prepare_error message =
        [
          respond_error id
            {
              (R.invalid_request message) with
              R.data =
                Some
                  (J.Object
                     [ ("directoryClaimAttempted", J.Bool false) ]);
            };
        ]
      in
      let valid_name name =
        name <> "" && name <> "." && name <> ".."
        && not
             (String.exists
                (fun c -> c = '/' || c = '\\' || c = ':' || c = '\000')
                name)
      in
      let validate_path value =
        if
          String.length value = 0
          || value.[0] <> '/'
          || String.contains value '\000'
          || List.mem ".." (String.split_on_char '/' value)
        then
          Error "expected an absolute path without parent traversal"
        else Ok ()
      in
      let subdirectories =
        match J.find "subdirectories" params with
        | None | Some J.Null -> Ok []
        | Some (J.Array items) ->
            if
              List.for_all
                (function J.String _ -> true | _ -> false)
                items
            then
              Ok
                (List.filter_map
                   (function J.String name -> Some name | _ -> None)
                   items)
            else Error "subdirectories must be directory names"
        | Some _ -> Error "subdirectories must be directory names"
      in
      let prefix =
        match J.find "resolveSymlinksThrough" params with
        | None | Some J.Null -> Ok None
        | Some (J.String value) -> Ok (Some value)
        | Some _ -> Error "resolveSymlinksThrough must be a path"
      in
      let trimmed =
        let n = String.length path in
        if n > 1 && path.[n - 1] = '/' then String.sub path 0 (n - 1)
        else path
      in
      let base_name = Filename.basename trimmed in
      let parent = Filename.dirname trimmed in
      let validation =
        match (validate_path path, subdirectories, prefix) with
        | (Error _ as e), _, _ -> e
        | _, (Error _ as e), _ -> e
        | _, _, (Error _ as e) -> e
        | Ok (), Ok children, Ok prefix ->
            if
              String.length base_name
              > M.unique_directory_base_name_max_bytes
              || not (valid_name base_name)
            then
              Error
                "path must end in a directory name of up to 218 bytes"
            else if
              List.length children > M.unique_directory_children_max
              || List.exists
                   (fun name ->
                     String.length name > 255 || not (valid_name name))
                   children
              || List.length (List.sort_uniq String.compare children)
                 <> List.length children
            then
              Error
                "subdirectories must contain at most 16 distinct \
                 directory names of up to 255 bytes"
            else
              (match prefix with
              | None -> Ok (children, None, parent)
              | Some prefix -> (
                  match validate_path prefix with
                  | (Error _ as e) -> e
                  | Ok () ->
                      if parent = prefix then Ok (children, Some prefix, "")
                      else if
                        String.length parent > String.length prefix
                        && String.sub parent 0 (String.length prefix + 1)
                           = prefix ^ "/"
                      then
                        Ok
                          ( children,
                            Some prefix,
                            String.sub parent
                              (String.length prefix + 1)
                              (String.length parent
                             - String.length prefix - 1) )
                      else
                        Error
                          "path must be below resolveSymlinksThrough"))
      in
      match validation with
      | Error message -> prepare_error message
      | Ok (children, prefix, relative_parent) -> (
          (* prepare: resolve the permitted prefix, then create
             the parent no-follow *)
          let parent_result =
            try
              let parent =
                match prefix with
                | None -> relative_parent
                | Some prefix ->
                    mkdir_p prefix;
                    let resolved = Unix.realpath prefix in
                    if not (M.is_valid_utf8 resolved) then
                      raise
                        (Failure "expected a UTF-8 path");
                    if relative_parent = "" then resolved
                    else Filename.concat resolved relative_parent
              in
              let components =
                String.split_on_char '/' parent
                |> List.filter (fun part -> part <> "")
              in
              let rec create_no_follow current = function
                | [] -> ()
                | part :: rest ->
                    let next = current ^ "/" ^ part in
                    (match (Unix.lstat next).Unix.st_kind with
                    | Unix.S_DIR -> ()
                    | Unix.S_LNK ->
                        raise
                          (Failure
                             "symlink in unique directory parent")
                    | _ ->
                        raise
                          (Failure
                             "unique directory parent is not a \
                              directory")
                    | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
                        Unix.mkdir next 0o755);
                    create_no_follow next rest
              in
              create_no_follow "" components;
              Ok parent
            with
            | Failure message -> Error message
            | Unix.Unix_error (err, _, _) ->
                Error (Unix.error_message err)
          in
          match parent_result with
          | Error message -> prepare_error message
          | Ok parent ->
              let uuid_v4 () =
                let seed =
                  Unix.getpid ()
                  lxor int_of_float (Unix.gettimeofday () *. 1000.0)
                in
                let bytes =
                  Array.init 16 (fun i ->
                      (Random.int 256 + seed + (i * 37)) land 0xff)
                in
                bytes.(6) <- (bytes.(6) land 0x0f) lor 0x40;
                bytes.(8) <- (bytes.(8) land 0x3f) lor 0x80;
                Printf.sprintf
                  "%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x"
                  bytes.(0) bytes.(1) bytes.(2) bytes.(3) bytes.(4)
                  bytes.(5) bytes.(6) bytes.(7) bytes.(8) bytes.(9)
                  bytes.(10) bytes.(11) bytes.(12) bytes.(13)
                  bytes.(14) bytes.(15)
              in
              let candidates =
                base_name
                :: List.init 99 (fun i ->
                       Printf.sprintf "%s-%d" base_name (i + 2))
                @ List.init M.unique_directory_uuid_candidates
                    (fun _ -> base_name ^ "-" ^ uuid_v4 ())
              in
              let rec claim = function
                | [] ->
                    Error
                      (R.internal_error
                         "unable to create a unique directory")
                | name :: rest -> (
                    let candidate = Filename.concat parent name in
                    match Unix.mkdir candidate 0o755 with
                    | () -> Ok candidate
                    | exception Unix.Unix_error (Unix.EEXIST, _, _) ->
                        claim rest
                    | exception Unix.Unix_error (err, _, _) ->
                        Error (R.internal_error (Unix.error_message err)))
              in
              (match claim candidates with
              | Error error -> [ respond_error id error ]
              | Ok claimed ->
                  let children_created =
                    List.fold_left
                      (fun complete name ->
                        let child = Filename.concat claimed name in
                        let created =
                          try
                            Unix.mkdir child 0o755;
                            (Unix.lstat child).Unix.st_kind = Unix.S_DIR
                          with Unix.Unix_error _ -> false
                        in
                        complete && created)
                      true children
                  in
                  ok id
                    (J.Object
                       [
                         ("path", J.String claimed);
                         ( "subdirectoriesCreated",
                           J.Bool children_created );
                       ]))))
  | "fs/getMetadata", Some path -> (
      (* is_symlink from symlink_metadata, the rest from the
         followed metadata: a broken symlink errors and
         sizeBytes is Some exactly for regular files
         (deepening67) *)
      try
        let link_st = Unix.lstat path in
        let is_symlink = link_st.Unix.st_kind = Unix.S_LNK in
        let st = if is_symlink then Unix.stat path else link_st in
        let is_file = st.Unix.st_kind = Unix.S_REG in
        ok id
          (J.Object
             [
               ("isDirectory", J.Bool (st.Unix.st_kind = Unix.S_DIR));
               ("isFile", J.Bool is_file);
               ("isSymlink", J.Bool is_symlink);
               (* upstream metadata.created() (birthtime); 0
                  when the platform/filesystem does not report
                  it, which is the Linux stat path here *)
               ("createdAtMs", J.int 0);
               ( "modifiedAtMs",
                 J.Number
                   (Int64.to_string
                      (Int64.of_float (st.Unix.st_mtime *. 1000.0))) );
               ( "sizeBytes",
                 match
                   Fs_wiring.size_bytes ~is_file ~size:st.Unix.st_size
                 with
                 | Some size -> J.int size
                 | None -> J.Null );
             ])
      with Unix.Unix_error (err, _, _) -> fs_error id err)
  | "fs/readDirectory", Some path -> (
      (* symlink entries resolve to the target type; broken
         or inaccessible links are omitted, not reported as
         files (deepening67) *)
      try
        let entries =
          Sys.readdir path |> Array.to_list |> List.sort String.compare
          |> List.filter_map (fun name ->
                 let full = Filename.concat path name in
                 match (Unix.lstat full).Unix.st_kind with
                 | Unix.S_LNK -> (
                     match Unix.stat full with
                     | st ->
                         Some
                           (J.Object
                              [
                                ("fileName", J.String name);
                                ( "isDirectory",
                                  J.Bool (st.Unix.st_kind = Unix.S_DIR) );
                                ( "isFile",
                                  J.Bool (st.Unix.st_kind = Unix.S_REG) );
                              ])
                     | exception Unix.Unix_error _ -> None)
                 | kind ->
                     Some
                       (J.Object
                          [
                            ("fileName", J.String name);
                            ("isDirectory", J.Bool (kind = Unix.S_DIR));
                            ("isFile", J.Bool (kind = Unix.S_REG));
                          ])
                 | exception Unix.Unix_error _ -> None)
        in
        ok id (J.Object [ ("entries", J.Array entries) ])
      with
      | Unix.Unix_error (err, _, _) -> fs_error id err
      | Sys_error _ -> fs_error id Unix.ENOENT)
  | "fs/remove", Some path -> (
      (* recursive/force default true; the link itself is
         removed, never its target tree; recursive=false on
         a directory is remove_dir (deepening67) *)
      let recursive =
        Fs_wiring.default_true decoded.Fs_decode_wiring.recursive
      in
      let force =
        Fs_wiring.default_true decoded.Fs_decode_wiring.force
      in
      try
        (match (Unix.lstat path).Unix.st_kind with
        | Unix.S_DIR ->
            if recursive then remove_tree path else Unix.rmdir path
        | _ -> Unix.unlink path);
        empty id
      with
      | Unix.Unix_error (Unix.ENOENT, _, _) when force -> empty id
      | Unix.Unix_error (err, _, _) -> fs_error id err
      | Sys_error _ ->
          if force then empty id else fs_error id Unix.ENOENT)
  | "fs/copy", _ -> (
      match
        ( decoded.Fs_decode_wiring.source_path,
          decoded.Fs_decode_wiring.destination_path )
      with
      | Some src, Some dst
        when not
               (Fs_wiring.is_absolute_path src
               && Fs_wiring.is_absolute_path dst) ->
          invalid id Fs_wiring.absolute_path_error
      | Some src, Some dst -> (
          try
            fs_copy
              ~recursive:decoded.Fs_decode_wiring.copy_recursive
              src dst;
            empty id
          with
          | Fs_copy_reject message -> invalid id message
          | Unix.Unix_error (err, _, _) -> fs_error id err
          | Sys_error _ -> fs_error id Unix.ENOENT)
      | _ -> invalid id "missing field `sourcePath`/`destinationPath`")
  | "fs/watch", Some path -> (
      (* watchId is required and connection-scoped: a
         duplicate registration rejects, the response is
         {path} only (deepening67) *)
      let watch_id = decoded.Fs_decode_wiring.watch_id in
      let already_registered =
        match watch_id with
        | Some watch_id -> Hashtbl.mem ctx.watches watch_id
        | None -> false
      in
      match Fs_wiring.watch_decision ~watch_id ~already_registered with
      | Error message -> invalid id message
      | Ok watch_id ->
          Hashtbl.replace ctx.watches watch_id path;
          ok id (J.Object [ ("path", J.String path) ]))
  | "fs/unwatch", _ -> (
      match
        Fs_wiring.unwatch_decision
          ~watch_id:decoded.Fs_decode_wiring.watch_id
      with
      | Error message -> invalid id message
      | Ok watch_id ->
          Hashtbl.remove ctx.watches watch_id;
          empty id)
  | _, None -> invalid id "missing field `path`"
  | _ -> invalid id "unknown fs method"

(* Strict decode first (deepening87): a wrong-typed
   recursive/force no longer defaults to true on the
   destructive fs/remove arm, and wrong-typed
   path/dataBase64/sourcePath/destinationPath/watchId are
   type errors, not missing fields; decode rejects before
   any filesystem effect or watch registration. *)
let fs_dispatch ctx id wire params =
  match Fs_decode_wiring.decode wire params with
  | Error message -> invalid id message
  | Ok decoded -> fs_dispatch_body ctx id wire params decoded

(* ---------- command / process processors ---------- *)

(* Buffered capture with the requested cwd/env actually
   applied (deepening77): a cwd that cannot be entered or a
   spawn failure rejects instead of running in the server
   cwd with the inherited environment. *)
let run_capture ?timeout_ms argv cwd env =
  let out_read, out_write = Unix.pipe () in
  let err_read, err_write = Unix.pipe () in
  List.iter Unix.set_close_on_exec
    [ out_read; out_write; err_read; err_write ];
  let saved = Sys.getcwd () in
  let spawned =
    match (try Sys.chdir cwd; Ok () with Sys_error msg -> Error msg) with
    | Error _ as err -> err
    | Ok () -> (
        try
          Ok
            (Unix.create_process_env (List.hd argv)
               (Array.of_list argv) env Unix.stdin out_write err_write)
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err))
  in
  Sys.chdir saved;
  match spawned with
  | Error message ->
      Unix.close out_read;
      Unix.close out_write;
      Unix.close err_read;
      Unix.close err_write;
      Error message
  | Ok pid ->
      Unix.close out_write;
      Unix.close err_write;
      Unix.set_nonblock out_read;
      Unix.set_nonblock err_read;
      let stdout_buf = Buffer.create 4096 in
      let stderr_buf = Buffer.create 4096 in
      let chunk = Bytes.create 8192 in
      let deadline =
        Option.map
          (fun ms -> Unix.gettimeofday () +. (float_of_int ms /. 1000.))
          timeout_ms
      in
      let timed_out = ref false in
      let status = ref None in
      let out_open = ref true in
      let err_open = ref true in
      let drain fd buf open_ref =
        try
          let n = Unix.read fd chunk 0 (Bytes.length chunk) in
          if n = 0 then open_ref := false
          else Buffer.add_subbytes buf chunk 0 n
        with
        | Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
        | Unix.Unix_error _ -> open_ref := false
      in
      while !status = None || !out_open || !err_open do
        (match !status with
         | Some _ -> ()
         | None -> (
             match Unix.waitpid [ Unix.WNOHANG ] pid with
             | 0, _ ->
                 (match deadline with
                  | Some limit
                    when (not !timed_out)
                         && Unix.gettimeofday () >= limit ->
                      timed_out := true;
                      (try Unix.kill pid Sys.sigterm with _ -> ())
                  | _ -> ())
             | _, st -> status := Some st
             | exception Unix.Unix_error _ ->
                 status := Some (Unix.WEXITED 0)));
        let fds =
          (if !out_open then [ out_read ] else [])
          @ if !err_open then [ err_read ] else []
        in
        (match fds with
         | [] ->
             if !status = None then
               ignore (Unix.select [] [] [] 0.005)
         | _ -> (
             match Unix.select fds [] [] 0.005 with
             | ready, _, _ ->
                 List.iter
                   (fun fd ->
                     if fd = out_read then
                       drain out_read stdout_buf out_open
                     else drain err_read stderr_buf err_open)
                   ready
             | exception Unix.Unix_error _ -> ()));
        (* Once the child is reaped and both pipes drained
           dry, EOF may never arrive if a grandchild holds
           the write end; stop instead of hanging. *)
        if !status <> None then begin
          drain out_read stdout_buf out_open;
          drain err_read stderr_buf err_open;
          if not !timed_out then begin
            out_open := false;
            err_open := false
          end
        end
      done;
      (try Unix.close out_read with _ -> ());
      (try Unix.close err_read with _ -> ());
      let exit_code =
        if !timed_out then Command_policy_wiring.timeout_exit_code
        else
          match !status with
          | Some (Unix.WEXITED n) -> n
          | Some (Unix.WSIGNALED n) -> 128 + n
          | Some (Unix.WSTOPPED n) -> 128 + n
          | None -> 0
      in
      Ok
        ( exit_code,
          Buffer.contents stdout_buf,
          Buffer.contents stderr_buf )

(* Command/exec sessions (command_exec.rs, deep round): buffered
   execution captures; streamStdoutStderr emits
   command/exec/outputDelta chunks (64KiB hint, base64) and the
   final response carries empty stdout/stderr; streamStdin/tty
   registers a session and defers the exec response until the
   process finishes (observed on write/terminate), matching the
   upstream pending-request shape in this synchronous dispatch.
   PTY allocation itself is the tools track; tty sessions run on
   pipes with size recorded for resize. *)
let drain_fd fd =
  Unix.set_nonblock fd;
  let buf = Buffer.create 4096 in
  let chunk = Bytes.create 8192 in
  (try
     while true do
       let n = Unix.read fd chunk 0 (Bytes.length chunk) in
       if n = 0 then raise End_of_file;
       Buffer.add_subbytes buf chunk 0 n
     done
   with Unix.Unix_error (Unix.EAGAIN, _, _) | End_of_file -> ());
  Buffer.contents buf

let output_delta_messages ctx session ~stream data =
  if data = "" then []
  else
    let rec chunks acc offset =
      if offset >= String.length data then List.rev acc
      else
        let len =
          min Permissions_history.Processors_semantics.output_chunk_size_hint
            (String.length data - offset)
        in
        chunks
          (ctx.notify "command/exec/outputDelta"
             (J.Object
                [
                  ("processId", J.String session.process_id);
                  ("stream", J.String stream);
                  ( "deltaBase64",
                    J.String
                      (base64_encode
                         (String.sub data offset len)) );
                  ("capReached", J.Bool false);
                ])
          @ acc)
          (offset + len)
    in
    chunks [] 0

let finish_command_session ctx session exit_code =
  Hashtbl.remove ctx.command_sessions session.process_id;
  let stdout = drain_fd session.stdout_fd in
  let stderr = drain_fd session.stderr_fd in
  (try Unix.close session.stdout_fd with _ -> ());
  (try Unix.close session.stderr_fd with _ -> ());
  let cap data =
    fst
      (Permissions_history.Processors_semantics.apply_output_cap
         ~cap:session.output_cap ~collected:"" data)
  in
  let stdout = cap stdout and stderr = cap stderr in
  let deltas =
    if session.stream_output then
      output_delta_messages ctx session ~stream:"stdout" stdout
      @ output_delta_messages ctx session ~stream:"stderr" stderr
    else []
  in
  deltas
  @ [
      respond session.request_id
        (J.Object
           [
             ("exitCode", J.int exit_code);
             ( "stdout",
               J.String (if session.stream_output then "" else stdout) );
             ( "stderr",
               J.String (if session.stream_output then "" else stderr) );
           ]);
    ]

let poll_command_session ctx session =
  (match session.deadline with
   | Some limit when Unix.gettimeofday () >= limit ->
       (try Unix.kill session.pid Sys.sigterm with _ -> ())
   | _ -> ());
  match Unix.waitpid [ Unix.WNOHANG ] session.pid with
  | 0, _ -> None
  | _, status ->
      let exit_code =
        match status with
        | Unix.WEXITED n -> n
        | Unix.WSIGNALED n -> 128 + n
        | Unix.WSTOPPED n -> 128 + n
      in
      let exit_code =
        match session.deadline with
        | Some limit when Unix.gettimeofday () >= limit ->
            Command_policy_wiring.timeout_exit_code
        | _ -> exit_code
      in
      Some (finish_command_session ctx session exit_code)
  | exception Unix.Unix_error _ -> None

let command_dispatch ctx id wire params =
  let module Sem = Permissions_history.Processors_semantics in
  match wire with
  | "command/exec" -> (
      (* Strict decode + upstream validation order
         (deepening77): malformed argv/flags/cap/timeout/
         cwd/env/size reject before anything executes. *)
      match Command_process_wiring.command_exec_of_params params with
      | Error message -> invalid id message
      | Ok input -> (
          let argv = input.Command_process_wiring.command in
          let process_id = input.Command_process_wiring.process_id in
          let tty = input.Command_process_wiring.tty in
          let stream_stdin = input.Command_process_wiring.stream_stdin in
          let stream_output =
            input.Command_process_wiring.stream_stdout_stderr
          in
          match
            (* unit round 30: guard order with per-arm codes
               (empty/combination -32600, size/cap/timeout
               -32602), then policy admission, then the
               zero size dims conversion -32602, before
               the manager start arms *)
            match Command_process_wiring.validate_command_exec input with
            | Error _ as err -> err
            | Ok () -> (
                (* unit round 14: sandboxPolicy /
                   permissionProfile admission after the
                   combination/timeout-sign checks and
                   before spawn; an invalid policy or
                   unknown profile never executes. *)
                match
                  ( Command_policy_wiring.validate_sandbox_policy
                      (Command_policy_wiring
                       .sandbox_policy_of_params params),
                    match
                      input.Command_process_wiring.permission_profile
                    with
                    | None -> Ok ()
                    | Some profile ->
                        Command_policy_wiring
                        .validate_permission_profile
                          ~config_profiles:
                            (Command_policy_wiring
                             .config_profiles_of_config
                               (user_config_json ctx))
                          profile )
                with
                | Error message, _ | _, Error message ->
                    Error (-32600, message)
                | Ok (), Ok () -> (
                    match
                      Command_process_wiring.validate_command_exec_size
                        input
                    with
                    | Error _ as err -> err
                    | Ok () -> (
                        match
                          Sem.validate_start ~process_id ~tty
                            ~stream_stdin
                            ~stream_stdout_stderr:stream_output
                            ~is_windows_sandbox:false
                            ~output_bytes_cap_is_default:true
                        with
                        | Error message -> Error (-32600, message)
                        | Ok () -> Ok ())))
          with
          | Error (code, message) ->
              [ respond_error id (R.make_error code message) ]
          | Ok () ->
          if

            match process_id with
            | Some pid -> Hashtbl.mem ctx.command_sessions pid
            | None -> false
          then
            invalid id
              (Sem.duplicate_process_id_error
                 (Sem.process_id_error_repr
                    (Sem.Client
                       (Option.value process_id ~default:""))))
          else
            let stream_stdin, stream_output =
              Sem.effective_streaming ~tty ~stream_stdin
                ~stream_stdout_stderr:stream_output
            in
            let output_cap =
              if input.Command_process_wiring.disable_output_cap then None
              else
                Some
                  (Option.value
                     input.Command_process_wiring.output_bytes_cap
                     ~default:1048576)
            in
            let resolved_cwd =
              Command_process_wiring.resolve_command_cwd
                ~server_cwd:ctx.cwd input.Command_process_wiring.cwd
            in
            let timeout_ms =
              Command_policy_wiring.command_timeout_ms
                ~disable_timeout:
                  input.Command_process_wiring.disable_timeout
                ~timeout_ms:input.Command_process_wiring.timeout_ms
            in
            let spawn_env =
              (* merged_environment scrubs non-inheritable
                 vars; command/exec then injects the
                 apply-patch env (unit round 14). *)
              Command_process_wiring.merged_environment
                input.Command_process_wiring.env
              |> Array.to_list
              |> List.filter_map (fun entry ->
                     match String.index_opt entry '=' with
                     | Some i ->
                         Some
                           ( String.sub entry 0 i,
                             String.sub entry (i + 1)
                               (String.length entry - i - 1) )
                     | None -> None)
              |> Command_policy_wiring.inject_apply_patch_env
              |> List.map (fun (key, value) -> key ^ "=" ^ value)
              |> Array.of_list
            in
            if not stream_stdin then
              (* Buffered or output-streaming: run to completion. *)
              (match run_capture ?timeout_ms argv resolved_cwd spawn_env with
              | Error message ->
                  [ respond_error id
                      (R.invalid_request
                         (Sem.invalid_cwd_error message)) ]
              | Ok (exit_code, stdout, stderr) ->
              let cap data =
                fst
                  (Sem.apply_output_cap ~cap:output_cap
                     ~collected:"" data)
              in
              let stdout = cap stdout and stderr = cap stderr in
              let deltas =
                if stream_output then
                  let session_id =
                    Option.value process_id ~default:""
                  in
                  let fake_session =
                    {
                      pid = 0;
                      request_id = id;
                      process_id = session_id;
                      stdin_oc = ref None;
                      stdout_fd = Unix.stdin;
                      stderr_fd = Unix.stdin;
                      stream_stdin = false;
                      stream_output = true;
                      tty;
                      size = None;
                      output_cap;
                      deadline = None;
                    }
                  in
                  output_delta_messages ctx fake_session
                    ~stream:"stdout" stdout
                  @ output_delta_messages ctx fake_session
                      ~stream:"stderr" stderr
                else []
              in
              deltas
              @ ok id
                  (J.Object
                     [
                       ("exitCode", J.int exit_code);
                       ( "stdout",
                         J.String
                           (if stream_output then "" else stdout) );
                       ( "stderr",
                         J.String
                           (if stream_output then "" else stderr) );
                     ]))
            else
              (* Stdin-streaming session: spawn + register, defer
                 the exec response. *)
              let process_id =
                Option.value process_id ~default:""
              in
              let in_read, in_write = Unix.pipe () in
              let out_read, out_write = Unix.pipe () in
              let err_read, err_write = Unix.pipe () in
              List.iter Unix.set_close_on_exec
                [ in_read; in_write; out_read; out_write; err_read;
                  err_write ];
              let saved = Sys.getcwd () in
              let spawned =
                match
                  (try Sys.chdir resolved_cwd; Ok ()
                   with Sys_error msg -> Error msg)
                with
                | Error _ as err -> err
                | Ok () -> (
                    try
                      Ok
                        (Unix.create_process_env (List.hd argv)
                           (Array.of_list argv) spawn_env in_read
                           out_write err_write)
                    with Unix.Unix_error (err, _, _) ->
                      Error (Unix.error_message err))
              in
              Sys.chdir saved;
              Unix.close in_read;
              Unix.close out_write;
              Unix.close err_write;
              (match spawned with
              | Error message ->
                  Unix.close in_write;
                  Unix.close out_read;
                  Unix.close err_read;
                  [ respond_error id
                      (R.internal_error
                         (Sem.failed_spawn_error message)) ]
              | Ok pid ->
                  let session =
                    {
                      pid;
                      request_id = id;
                      process_id;
                      stdin_oc =
                        ref
                          (Some
                             (Unix.out_channel_of_descr in_write));
                      stdout_fd = out_read;
                      stderr_fd = err_read;
                      stream_stdin = true;
                      stream_output;
                      tty;
                      size = input.Command_process_wiring.size;
                      output_cap;
                      deadline =
                        Option.map
                          (fun ms ->
                            Unix.gettimeofday ()
                            +. (float_of_int ms /. 1000.))
                          timeout_ms;
                    }
                  in
                  Hashtbl.replace ctx.command_sessions process_id
                    session;
                  [])))
  | "command/exec/write" -> (
      (* Strict decode, delta/close requirement and strict
         base64 before the session lookup (deepening77). *)
      match Command_process_wiring.command_write_of_params params with
      | Error message ->
          [ respond_error id (R.invalid_params message) ]
      | Ok write -> (
          let process_id =
            write.Command_process_wiring.write_process_id
          in
          let delta = write.Command_process_wiring.delta in
          let close_stdin = write.Command_process_wiring.close_stdin in
          match Hashtbl.find_opt ctx.command_sessions process_id with
          | None ->
              invalid id
                (Sem.no_active_command_error
                   (Sem.process_id_error_repr (Sem.Client process_id)))
          | Some session ->
              if not session.stream_stdin then
                invalid id Sem.stdin_not_streaming_error
              else
                let write_result =
                  match (!(session.stdin_oc), delta) with
                  | Some oc, Some bytes -> (
                      try
                        output_string oc bytes;
                        flush oc;
                        Ok ()
                      with _ -> Error Sem.stdin_closed_error)
                  | None, Some _ -> Error Sem.stdin_closed_error
                  | _, None -> Ok ()
                in
                (match write_result with
                | Error message -> invalid id message
                | Ok () ->
                    if close_stdin then begin
                      (match !(session.stdin_oc) with
                      | Some oc ->
                          (try close_out oc with _ -> ());
                          session.stdin_oc := None
                      | None -> ())
                    end;
                    let finished =
                      if close_stdin then
                        (* Give the process a bounded chance to
                           exit so the deferred response lands. *)
                        let rec wait attempts =
                          match poll_command_session ctx session with
                          | Some messages -> messages
                          | None ->
                              if attempts <= 0 then []
                              else begin
                                ignore (Unix.select [] [] [] 0.01);
                                wait (attempts - 1)
                              end
                        in
                        wait 100
                      else
                        Option.value
                          (poll_command_session ctx session)
                          ~default:[]
                    in
                    finished @ empty id)))
  | "command/exec/terminate" -> (
      match Command_process_wiring.command_terminate_of_params params with
      | Error message -> invalid id message
      | Ok process_id -> (
          match Hashtbl.find_opt ctx.command_sessions process_id with
          | None ->
              invalid id
                (Sem.no_active_command_error
                   (Sem.process_id_error_repr (Sem.Client process_id)))
          | Some session ->
              (try Unix.kill session.pid Sys.sigterm with _ -> ());
              (match !(session.stdin_oc) with
              | Some oc -> (try close_out oc with _ -> ())
              | None -> ());
              let _, status =
                try Unix.waitpid [] session.pid
                with Unix.Unix_error _ -> (session.pid, Unix.WEXITED 0)
              in
              let exit_code =
                match status with
                | Unix.WEXITED n -> n
                | Unix.WSIGNALED n -> 128 + n
                | Unix.WSTOPPED n -> 128 + n
              in
              finish_command_session ctx session exit_code @ empty id))
  | "command/exec/resize" -> (
      (* Size conversion before the session lookup upstream. *)
      match Command_process_wiring.command_resize_of_params params with
      | Error message ->
          [ respond_error id (R.invalid_params message) ]
      | Ok (process_id, dims) -> (
          match Hashtbl.find_opt ctx.command_sessions process_id with
          | None ->
              invalid id
                (Sem.no_active_command_error
                   (Sem.process_id_error_repr (Sem.Client process_id)))
          | Some session ->
              if not session.tty then
                invalid id
                  (Sem.resize_pty_error "session is not a PTY")
              else begin
                session.size <- Some dims;
                empty id
              end))
  | "process/spawn" -> (
      (* processHandle + AbsolutePathBuf cwd required, argv
         strict, duplicate handles rejected, {} response
         (deepening77). *)
      match Command_process_wiring.process_spawn_of_params params with
      | Error message -> invalid id message
      | Ok input -> (
          (* unit round 29: guard order with per-arm codes
             (empty command/handle -32600, size/timeout/dims
             -32602) before duplicate registration *)
          match Command_process_wiring.validate_process_spawn input with
          | Error (code, message) ->
              [ respond_error id (R.make_error code message) ]
          | Ok () ->
              let handle = input.Command_process_wiring.process_handle in
              if Hashtbl.mem ctx.processes handle then
                invalid id
                  (Command_process_wiring.duplicate_handle_error handle)
              else
                let argv = input.Command_process_wiring.spawn_command in
                let in_read, in_write = Unix.pipe () in
                Unix.set_close_on_exec in_read;
                Unix.set_close_on_exec in_write;
                let saved = Sys.getcwd () in
                let spawned =
                  match
                    (try
                       Sys.chdir
                         input.Command_process_wiring.spawn_cwd;
                       Ok ()
                     with Sys_error msg -> Error msg)
                  with
                  | Error _ as err -> err
                  | Ok () -> (
                      try
                        Ok
                          (Unix.create_process_env (List.hd argv)
                             (Array.of_list argv)
                             (Command_process_wiring.merged_environment
                                input.Command_process_wiring.spawn_env)
                             in_read Unix.stdout Unix.stderr)
                      with Unix.Unix_error (err, _, _) ->
                        Error (Unix.error_message err))
                in
                Sys.chdir saved;
                Unix.close in_read;
                (match spawned with
                | Error message ->
                    Unix.close in_write;
                    [ respond_error id
                        (R.internal_error
                           ("failed to spawn process: " ^ message)) ]
                | Ok pid ->
                    let stream_stdin =
                      input.Command_process_wiring.spawn_tty
                      || input.Command_process_wiring.spawn_stream_stdin
                    in
                    Hashtbl.replace ctx.processes handle
                      ( pid,
                        Unix.out_channel_of_descr in_write,
                        stream_stdin,
                        input.Command_process_wiring.spawn_tty );
                    (match input.Command_process_wiring.spawn_size with
                    | Some dims ->
                        Hashtbl.replace ctx.pty_sizes handle dims
                    | None -> ());
                    empty id)))
  | "process/writeStdin" -> (
      match Command_process_wiring.process_write_of_params params with
      | Error message ->
          [ respond_error id (R.invalid_params message) ]
      | Ok write -> (
          let handle = write.Command_process_wiring.write_process_handle in
          match Hashtbl.find_opt ctx.processes handle with
          | None ->
              invalid id
                (Command_process_wiring.no_active_process_error handle)
          | Some (_, oc, stream_stdin, _) ->
              if not stream_stdin then
                invalid id "stdin streaming is not enabled for this process"
              else begin
                (match write.Command_process_wiring.process_delta with
                | Some bytes ->
                    (try
                       output_string oc bytes;
                       flush oc
                     with _ -> ())
                | None -> ());
                if write.Command_process_wiring.process_close_stdin then
                  (try close_out oc with _ -> ());
                empty id
              end))
  | "process/kill" -> (
      match Command_process_wiring.process_kill_of_params params with
      | Error message -> invalid id message
      | Ok handle -> (
          match Hashtbl.find_opt ctx.processes handle with
          | Some (pid, oc, _, _) ->
              (try Unix.kill pid Sys.sigterm with _ -> ());
              (try close_out oc with _ -> ());
              Hashtbl.remove ctx.processes handle;
              Hashtbl.remove ctx.pty_sizes handle;
              empty id
          | None ->
              invalid id
                (Command_process_wiring.no_active_process_error handle)))
  | "process/resizePty" -> (
      (* Size conversion before the session lookup upstream;
         record it for the PTY session (allocation is tools
         track). *)
      match Command_process_wiring.process_resize_of_params params with
      | Error message ->
          [ respond_error id (R.invalid_params message) ]
      | Ok (handle, dims) ->
          if not (Hashtbl.mem ctx.processes handle) then
            invalid id
              (Command_process_wiring.no_active_process_error handle)
          else begin
            Hashtbl.replace ctx.pty_sizes handle dims;
            empty id
          end)
  | _ -> invalid id "unknown command method"

(* ---------- fuzzy file search (fuzzy_file_search.rs) ---------- *)

let fuzzy_search roots query =
  let results = ref [] in
  let rec walk root dir depth =
    if depth <= 6 && List.length !results < 50 then
      match Sys.readdir dir with
      | exception Sys_error _ -> ()
      | names ->
          Array.iter
            (fun name ->
              if name <> ".git" && name <> "_build" then
                let full = Filename.concat dir name in
                let is_dir =
                  try Sys.is_directory full with Sys_error _ -> false
                in
                if
                  String.lowercase_ascii name
                  |> fun n ->
                  let q = String.lowercase_ascii query in
                  q = ""
                  || (let rec contains i =
                        i + String.length q <= String.length n
                        && (String.sub n i (String.length q) = q
                           || contains (i + 1))
                      in
                      contains 0)
                then
                  results :=
                    J.Object
                      [
                        ("root", J.String root);
                        ("path", J.String full);
                        ( "matchType",
                          J.String (if is_dir then "directory" else "file") );
                        ("fileName", J.String name);
                        ("score", J.int 1);
                        ("indices", J.Array []);
                      ]
                    :: !results;
                if is_dir then walk root full (depth + 1))
            names
  in
  List.iter (fun root -> walk root root 0) roots;
  List.rev !results

(* ---------- skills scan (skills_watcher / catalog) ---------- *)

(* SkillMetadata shape (v2/plugin.rs): name/description from
   SKILL.md YAML frontmatter (metadata.short-description ->
   shortDescription, omitted when absent), interface from
   agents/openai.yaml (display_name/short_description/
   icon_small/icon_large/brand_color/default_prompt, icon paths
   resolved against the skill dir), scope by root, enabled,
   pluginId null for non-plugin skills.  System skills live
   under CODEX_HOME/skills/.system (skills/src/lib.rs
   install_system_skills; asset installation itself is the
   skills track). *)
let read_text_file path =
  match open_in_bin path with
  | exception Sys_error _ -> None
  | ic ->
      let buf = Buffer.create 4096 in
      (try
         while true do
           Buffer.add_channel buf ic 4096
         done
       with End_of_file -> ());
      close_in ic;
      Some (Buffer.contents buf)

let yaml_scalar raw =
  let value = String.trim raw in
  let n = String.length value in
  if n >= 2 && value.[0] = '"' && value.[n - 1] = '"' then
    let inner = String.sub value 1 (n - 2) in
    let buf = Buffer.create n in
    let rec go i =
      if i < String.length inner then begin
        if inner.[i] = '\\' && i + 1 < String.length inner then begin
          (match inner.[i + 1] with
           | 'n' -> Buffer.add_char buf '\n'
           | 't' -> Buffer.add_char buf '\t'
           | c -> Buffer.add_char buf c);
          go (i + 2)
        end
        else begin
          Buffer.add_char buf inner.[i];
          go (i + 1)
        end
      end
    in
    go 0;
    Buffer.contents buf
  else if n >= 2 && value.[0] = '\'' && value.[n - 1] = '\'' then
    String.sub value 1 (n - 2)
  else value

(* Flat "key: value" pairs from a YAML block; nested keys keep
   their leaf name (metadata.short-description and interface.*
   are read by leaf). *)
let yaml_pairs text =
  String.split_on_char '\n' text
  |> List.filter_map (fun line ->
         let line = String.trim line in
         match String.index_opt line ':' with
         | Some i when i > 0 ->
             let key = String.trim (String.sub line 0 i) in
             let value =
               yaml_scalar
                 (String.sub line (i + 1)
                    (String.length line - i - 1))
             in
             if value = "" then None else Some (key, value)
         | _ -> None)

let skill_frontmatter text =
  let lines = String.split_on_char '\n' text in
  match lines with
  | first :: rest when String.trim first = "---" ->
      let rec take acc = function
        | [] -> List.rev acc
        | line :: _ when String.trim line = "---" -> List.rev acc
        | line :: rest -> take (line :: acc) rest
      in
      yaml_pairs (String.concat "\n" (take [] rest))
  | _ -> []

let scan_skills roots =
  let skills =
    List.concat_map
      (fun (root, scope) ->
        match Sys.readdir root with
        | exception Sys_error _ -> []
        | names ->
            Array.to_list names
            |> List.sort String.compare
            |> List.filter_map (fun name ->
                   let dir = Filename.concat root name in
                   let skill_md = Filename.concat dir "SKILL.md" in
                   match read_text_file skill_md with
                   | None -> None
                   | Some text ->
                       let front = skill_frontmatter text in
                       let skill_name =
                         Option.value (List.assoc_opt "name" front)
                           ~default:name
                       in
                       let description =
                         Option.value
                           (List.assoc_opt "description" front)
                           ~default:""
                       in
                       let interface =
                         match
                           read_text_file
                             (Filename.concat
                                (Filename.concat dir "agents")
                                "openai.yaml")
                         with
                         | None -> J.Null
                         | Some yaml ->
                             let pairs = yaml_pairs yaml in
                             let field key =
                               match List.assoc_opt key pairs with
                               | Some value -> J.String value
                               | None -> J.Null
                             in
                             let icon key =
                               match List.assoc_opt key pairs with
                               | Some value ->
                                   let path =
                                     if Filename.is_relative value then
                                       Filename.concat dir value
                                     else value
                                   in
                                   (* normalize ./ segments *)
                                   let parts =
                                     String.split_on_char '/' path
                                     |> List.filter (fun part ->
                                            part <> ".")
                                   in
                                   J.String (String.concat "/" parts)
                               | None -> J.Null
                             in
                             J.Object
                               [
                                 ("displayName", field "display_name");
                                 ( "shortDescription",
                                   field "short_description" );
                                 ("iconSmall", icon "icon_small");
                                 ("iconLarge", icon "icon_large");
                                 ("iconSmallUrl", J.Null);
                                 ("iconLargeUrl", J.Null);
                                 ("brandColor", field "brand_color");
                                 ( "defaultPrompt",
                                   field "default_prompt" );
                               ]
                       in
                       let fields =
                         [
                           ("name", J.String skill_name);
                           ("description", J.String description);
                         ]
                       in
                       let fields =
                         match
                           List.assoc_opt "short-description" front
                         with
                         | Some short ->
                             fields
                             @ [ ("shortDescription", J.String short) ]
                         | None -> fields
                       in
                       Some
                         ( skill_name,
                           J.Object
                             (fields
                              @ [
                                  ("interface", interface);
                                  ("path", J.String skill_md);
                                  ("scope", J.String scope);
                                  ("enabled", J.Bool true);
                                  ("pluginId", J.Null);
                                ]) )))
      roots
  in
  (* first root wins on duplicate names, then name order *)
  let seen = Hashtbl.create 16 in
  skills
  |> List.filter (fun (name, _) ->
         if Hashtbl.mem seen name then false
         else begin
           Hashtbl.add seen name ();
           true
         end)
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  |> List.map snd

(* ---------- stub register ---------- *)


(* feedback/save archive container lives in
   codex_feedback_archive (feedback/src/archive.rs semantics);
   the arm is in dispatch below. *)

(* ---- native-arm wiring layer (deepening round 66) ----
   Five arms that answered an unconditional empty success now
   run their fail-closed decisions
   (codex_appserver_native_arm_wiring_semantics): skills
   config write, provider config write / default set, account
   logout and guardian-denied approval. *)

module Native_wiring = Codex_appserver_native_arm_wiring_semantics

(* ---- thread-attachment wiring layer (deepening round 68) ----
   thread/attachment/{add,list,remove} + attachmentOwner/list
   run the thread_attachments.rs validation order and store
   semantics (codex_appserver_thread_attachment_production_
   wiring_semantics) instead of appending/clearing raw JSON
   and answering empty successes.  Attachments persist on the
   thread record in wire shape {id, attachmentType,
   identityKey, payload, createdAt}. *)

module Attachment_wiring =
  Codex_appserver_thread_attachment_production_wiring_semantics

(* Strict params decode (unit round 26): serde decode of
   the v2/thread_attachment.rs structs runs before the
   handler upstream, rejecting -32600 "Invalid request:
   {err}" with no state moved. *)
module Attachment_decode =
  Codex_appserver_unit_thread_attachment_decode_semantics

let attachment_decode_error id message =
  invalid id ("Invalid request: " ^ message)

(* ---- thread-section wiring layer (deepening round 69) ----
   threadSection/{list,create,update,delete} run the
   thread_sections.rs validation order (decision core in
   codex_appserver_thread_processor_semantics, paging /
   appearance / before-thread decisions in
   codex_appserver_thread_section_production_wiring_
   semantics) instead of answering unconditional empty
   successes for unknown/empty/pinned ids. *)

module Section_wiring =
  Codex_appserver_thread_section_production_wiring_semantics

module Section_core = Codex_appserver_thread_processor_semantics

let section_json (section : Store.section) =
  Section_core.api_thread_section ~id:section.Store.section_id
    ~name:section.Store.section_name
    ~appearance:section.Store.section_appearance

let section_error id error =
  invalid_params id
    (Option.value (J.string_field "message" error) ~default:"")

let sync_section_members ctx (section : Store.section) =
  Hashtbl.iter
    (fun _ (thread : Store.thread) ->
      if thread.Store.section_id = Some section.Store.section_id then begin
        thread.Store.section_name <- Some section.Store.section_name;
        thread.Store.section_appearance <-
          section.Store.section_appearance
      end)
    ctx.store.Store.threads

let attachment_matches attachment_type identity_key attachment =
  str_field attachment "attachmentType" = Some attachment_type
  && str_field attachment "identityKey" = Some identity_key

let attachment_created_at attachment =
  Option.value (int_field attachment "createdAt") ~default:0

let attachment_id_of attachment =
  Option.value (str_field attachment "id") ~default:""

let attachment_updated_notification ctx ~thread_id ~attachment_type
    ~identity_key ~attachment_id ~operation =
  ctx.notify "thread/attachment/updated"
    (J.Object
       [
         ("threadId", J.String thread_id);
         ("attachmentType", J.String attachment_type);
         ("identityKey", J.String identity_key);
         ("attachmentId", J.String attachment_id);
         ("operation", J.String operation);
       ])

(* add: identity, payload cap, thread-id parse, thread
   exists, existing row wins unchanged, 100 cap, response
   before the created broadcast *)
let thread_attachment_add ctx id params =
  match Attachment_decode.add_of_params params with
  | Error message -> attachment_decode_error id message
  | Ok decoded -> (
      let attachment_type = decoded.Attachment_decode.add_attachment_type in
      let identity_key = decoded.Attachment_decode.add_identity_key in
      match
        Attachment_wiring.validate_identity ~attachment_type
          ~identity_key
      with
      | Error message -> invalid_params id message
      | Ok () -> (
          let payload = decoded.Attachment_decode.add_payload in
      match
        Attachment_wiring.validate_payload_bytes
          (String.length (J.to_string payload))
      with
      | Error message -> invalid_params id message
      | Ok () -> (
          let thread_id = decoded.Attachment_decode.add_thread_id in
          match thread_id_parse_error thread_id with
          | Some message -> invalid_params id message
          | None -> (
              let thread_id = normalized_thread_id thread_id in
              match Store.find ctx.store thread_id with
              | None ->
                  invalid_params id
                    (Attachment_wiring.thread_not_found_error thread_id)
              | Some thread -> (
                  let existing =
                    List.find_opt
                      (attachment_matches attachment_type identity_key)
                      thread.Store.attachments
                  in
                  match
                    Attachment_wiring.add_decision
                      ~already_present:(existing <> None)
                      ~count:(List.length thread.Store.attachments)
                  with
                  | Attachment_wiring.Cap_exceeded ->
                      invalid_params id Attachment_wiring.cap_error
                  | Attachment_wiring.Existing ->
                      ok id
                        (J.Object
                           [
                             ("outcome", J.String "existing");
                             ( "attachment",
                               Option.value existing ~default:J.Null );
                           ])
                  | Attachment_wiring.Create ->
                      let attachment =
                        J.Object
                          [
                            ( "id",
                              J.String
                                (Store.fresh_id ctx.store "attachment")
                            );
                            ("attachmentType", J.String attachment_type);
                            ("identityKey", J.String identity_key);
                            ("payload", payload);
                            ("createdAt", J.int (Store.now_seconds ()));
                          ]
                      in
                      thread.Store.attachments <-
                        thread.Store.attachments @ [ attachment ];
                      ok id
                        (J.Object
                           [
                             ("outcome", J.String "created");
                             ("attachment", attachment);
                           ])
                      @ attachment_updated_notification ctx ~thread_id
                          ~attachment_type ~identity_key
                          ~attachment_id:(attachment_id_of attachment)
                          ~operation:"created")))))

(* list: thread-id parse, limit clamp, keyset cursor; the
   thread need not exist (empty page upstream) *)
let thread_attachment_list ctx id params =
  match Attachment_decode.list_of_params params with
  | Error message -> attachment_decode_error id message
  | Ok decoded -> (
      let thread_id = decoded.Attachment_decode.list_thread_id in
      match thread_id_parse_error thread_id with
      | Some message -> invalid_params id message
      | None -> (
          let thread_id = normalized_thread_id thread_id in
          let limit =
            Attachment_wiring.clamp_limit
              decoded.Attachment_decode.list_limit
          in
          let anchor =
            match decoded.Attachment_decode.list_cursor with
        | None -> Ok None
        | Some cursor ->
            Result.map Option.some
              (Attachment_wiring.parse_list_cursor ~thread_id cursor)
      in
      match anchor with
      | Error message -> invalid_params id message
      | Ok anchor ->
          let rows =
            match Store.find ctx.store thread_id with
            | None -> []
            | Some thread ->
                thread.Store.attachments
                |> List.map (fun attachment ->
                       ( attachment_created_at attachment,
                         attachment_id_of attachment,
                         attachment ))
                |> List.sort (fun (c1, i1, _) (c2, i2, _) ->
                       compare (c1, i1) (c2, i2))
          in
          let page_rows, has_more =
            Attachment_wiring.page_after ~limit ~anchor rows
          in
          let next_cursor =
            if has_more then
              match List.rev page_rows with
              | (created_at, attachment_id, _) :: _ ->
                  J.String
                    (Attachment_wiring.list_cursor ~thread_id
                       ~created_at ~attachment_id)
              | [] -> J.Null
            else J.Null
          in
          ok id
            (J.Object
               [
                 ( "data",
                   J.Array
                     (List.map (fun (_, _, a) -> a) page_rows) );
                 ("nextCursor", next_cursor);
               ])))

(* owner/list: identity, archived tri-state, threadId order,
   JSON cursor binding type/key/filter/anchor *)
let thread_attachment_owner_list ctx id params =
  match Attachment_decode.owner_list_of_params params with
  | Error message -> attachment_decode_error id message
  | Ok decoded -> (
      let attachment_type =
        decoded.Attachment_decode.owner_attachment_type
      in
      let identity_key = decoded.Attachment_decode.owner_identity_key in
      match
        Attachment_wiring.validate_identity ~attachment_type
          ~identity_key
      with
      | Error message -> invalid_params id message
      | Ok () -> (
          let archived_filter =
            decoded.Attachment_decode.owner_archived
          in
          let limit =
            Attachment_wiring.clamp_limit
              decoded.Attachment_decode.owner_limit
          in
          let anchor =
            match decoded.Attachment_decode.owner_cursor with
        | None -> Ok None
        | Some cursor -> (
            match J.parse cursor with
            | Ok (J.Object _ as json)
              when str_field json "attachment_type"
                   = Some attachment_type
                   && str_field json "identity_key"
                      = Some identity_key
                   && (match J.find "archived" json with
                      | Some (J.Bool archived) ->
                          archived_filter = Some archived
                      | Some J.Null -> archived_filter = None
                      | _ -> false) -> (
                match str_field json "thread_id" with
                | Some thread_id
                  when thread_id_parse_error thread_id = None ->
                    Ok (Some thread_id)
                | _ -> Error Attachment_wiring.invalid_cursor_error)
            | _ -> Error Attachment_wiring.invalid_cursor_error)
      in
      match anchor with
      | Error message -> invalid_params id message
      | Ok anchor ->
          let owners =
            ctx.store.Store.order
            |> List.filter_map (Store.find ctx.store)
            |> List.filter (fun thread ->
                   Attachment_wiring.owner_matches ~archived_filter
                     ~thread_archived:thread.Store.archived
                   && List.exists
                        (attachment_matches attachment_type identity_key)
                        thread.Store.attachments)
            |> List.sort (fun a b ->
                   String.compare a.Store.id b.Store.id)
            |> List.filter (fun thread ->
                   match anchor with
                   | None -> true
                   | Some anchor -> thread.Store.id > anchor)
          in
          let rec take n = function
            | [] -> []
            | _ :: _ when n <= 0 -> []
            | row :: rest -> row :: take (n - 1) rest
          in
          let page_rows = take limit owners in
          let next_cursor =
            if List.length owners > limit then
              match List.rev page_rows with
              | last :: _ ->
                  J.String
                    (J.to_string
                       (J.Object
                          [
                            ( "attachment_type",
                              J.String attachment_type );
                            ("identity_key", J.String identity_key);
                            ( "archived",
                              match archived_filter with
                              | Some archived -> J.Bool archived
                              | None -> J.Null );
                            ("thread_id", J.String last.Store.id);
                          ]))
              | [] -> J.Null
            else J.Null
          in
          ok id
            (J.Object
               [
                 ( "data",
                   J.Array
                     (List.map
                        (fun thread ->
                          J.Object
                            [
                              ("threadId", J.String thread.Store.id);
                              ( "archived",
                                J.Bool thread.Store.archived );
                            ])
                        page_rows) );
                 ("nextCursor", next_cursor);
               ])))

(* remove: identity, thread-id parse, thread exists, exact
   row only, idempotent when absent, response before the
   deleted broadcast *)
let thread_attachment_remove ctx id params =
  match Attachment_decode.remove_of_params params with
  | Error message -> attachment_decode_error id message
  | Ok decoded -> (
      let attachment_type =
        decoded.Attachment_decode.remove_attachment_type
      in
      let identity_key = decoded.Attachment_decode.remove_identity_key in
      match
        Attachment_wiring.validate_identity ~attachment_type
          ~identity_key
      with
      | Error message -> invalid_params id message
      | Ok () -> (
          let thread_id = decoded.Attachment_decode.remove_thread_id in
      match thread_id_parse_error thread_id with
      | Some message -> invalid_params id message
      | None -> (
          let thread_id = normalized_thread_id thread_id in
          match Store.find ctx.store thread_id with
          | None ->
              invalid_params id
                (Attachment_wiring.thread_not_found_error thread_id)
          | Some thread ->
              let removed =
                List.find_opt
                  (attachment_matches attachment_type identity_key)
                  thread.Store.attachments
              in
              thread.Store.attachments <-
                List.filter
                  (fun attachment ->
                    not
                      (attachment_matches attachment_type identity_key
                         attachment))
                  thread.Store.attachments;
              empty id
              @ (match removed with
                | None -> []
                | Some attachment ->
                    attachment_updated_notification ctx ~thread_id
                      ~attachment_type ~identity_key
                      ~attachment_id:(attachment_id_of attachment)
                      ~operation:"deleted"))))

let config_write_error id code message =
  [
    respond_error id
      {
        (R.invalid_request message) with
        R.data =
          Some
            (J.Object [ ("config_write_error_code", J.String code) ]);
      };
  ]

let ensure_codex_home ctx =
  try Unix.mkdir ctx.codex_home 0o755 with Unix.Unix_error _ -> ()

let apply_config_edits ctx edits =
  ensure_codex_home ctx;
  Config_origins.apply_edits ~codex_home:ctx.codex_home ~file_path:None
    ~expected_version:None edits

let config_edit key_path value =
  { Config_origins.key_path; value; merge_strategy = "replace" }

let requirements_provider_refusal ctx provider_id =
  let requirements =
    match
      Account_access.read_file_opt
        (Filename.concat ctx.codex_home "requirements.toml")
    with
    | None -> J.Object []
    | Some text -> (
        match Config_origins.parse_toml text with
        | Ok value -> value
        | Error _ -> J.Object [])
  in
  let allowed =
    match J.find "allowed_model_providers" requirements with
    | Some (J.Array items) ->
        Some
          (List.filter_map
             (function J.String s -> Some s | _ -> None)
             items)
    | _ -> None
  in
  Native_wiring.provider_requirements_refusal ~allowed
    ~pinned:(J.string_field "model_provider" requirements)
    ~provider_id

let configured_providers ctx =
  match J.find "model_providers" (user_config_json ctx) with
  | Some (J.Object fields) -> fields
  | _ -> []

(* Double-option patch field: absent preserves, null clears,
   a string sets (trimmed upstream). *)
type patch_field = Patch_absent | Patch_clear | Patch_value of string

let patch_field params key =
  match J.find key params with
  | None -> Patch_absent
  | Some J.Null -> Patch_clear
  | Some (J.String value) -> Patch_value (String.trim value)
  | Some _ -> Patch_absent

let patch_edits provider_id fields =
  List.filter_map
    (fun (field, value) ->
      let key_path =
        Printf.sprintf "model_providers.\"%s\".%s" provider_id field
      in
      match value with
      | Patch_absent -> None
      | Patch_clear -> Some (config_edit key_path J.Null)
      | Patch_value value -> Some (config_edit key_path (J.String value)))
    fields

let patch_has_empty_value fields =
  List.exists
    (fun (_, value) -> value = Patch_value "")
    fields

let requirements_json ctx =
  match
    Account_access.read_file_opt
      (Filename.concat ctx.codex_home "requirements.toml")
  with
  | None -> J.Object []
  | Some text -> (
      match Config_origins.parse_toml text with
      | Ok value -> value
      | Error _ -> J.Object [])

let provider_summary_json ctx provider_id =
  let config = user_config_json ctx in
  let configured = List.assoc_opt provider_id (configured_providers ctx) in
  let field key =
    match configured with
    | Some table -> J.string_field key table
    | None -> None
  in
  let name =
    if List.mem provider_id Native_wiring.builtin_provider_ids then
      Native_wiring.provider_display_name provider_id
    else Option.value (field "name") ~default:provider_id
  in
  (* summarize_provider (deepening75): openai shows the
     effective openai_base_url, others their configured
     base_url, and only when it is a safe endpoint. *)
  let base_url =
    let raw =
      if provider_id = "openai" then
        J.string_field "openai_base_url" config
      else field "base_url"
    in
    match raw with
    | Some url when Native_wiring.valid_endpoint url -> J.String url
    | _ -> J.Null
  in
  let settings =
    match provider_id with
    | "openai" -> J.Object [ ("type", J.String "openai") ]
    | "amazon-bedrock" | "amazon-bedrock-runtime" ->
        let aws =
          match configured with
          | Some table -> J.find "aws" table
          | None -> None
        in
        let aws_field key =
          match aws with
          | Some table -> J.opt_string (J.string_field key table)
          | None -> J.Null
        in
        J.Object
          [
            ("type", J.String "bedrock");
            ("profile", aws_field "profile");
            ("region", aws_field "region");
          ]
    | "gcp" ->
        J.Object
          [
            ("type", J.String "gcp");
            ("projectId", J.opt_string (field "project_id"));
            ("location", J.opt_string (field "location"));
            ("credentialFile", J.opt_string (field "credential_file"));
          ]
    | _ ->
        let external_auth =
          List.mem name Native_wiring.reserved_provider_names
          ||
          match configured with
          | Some (J.Object fields) ->
              Provider_wiring.has_external_auth_fields fields
          | _ -> false
        in
        let auth =
          if external_auth then
            J.Object
              [
                ("mode", J.String "externallyConfigured");
                ("envKey", J.opt_string (field "env_key"));
              ]
          else
            match field "env_key" with
            | Some env_key ->
                J.Object
                  [
                    ("mode", J.String "environmentVariable");
                    ("envKey", J.String env_key);
                  ]
            | None -> J.Object [ ("mode", J.String "none") ]
        in
        J.Object
          [ ("type", J.String "customGateway"); ("auth", auth) ]
  in
  let requirements = requirements_json ctx in
  let requirements_restricted =
    Option.is_some (J.find "allowed_model_providers" requirements)
    ||
    match J.find "model_providers" requirements with
    | Some (J.Object fields) -> List.mem_assoc provider_id fields
    | _ -> false
  in
  let can_edit =
    Provider_wiring.provider_can_edit ~provider_id
      ~is_builtin:
        (List.mem provider_id Native_wiring.builtin_provider_ids)
      ~has_auth:
        (match configured with
         | Some (J.Object fields) -> List.mem_assoc "auth" fields
         | _ -> false)
      ~requirements_restricted
  in
  J.Object
    [
      ("id", J.String provider_id);
      ("name", J.String name);
      ("canEdit", J.Bool can_edit);
      ("baseUrl", base_url);
      ("settings", settings);
    ]

let skills_config_write ctx id params =
  (* strict decode first (deepening85): enabled is a required
     bool -- a missing/wrong-typed value must not become a
     persisted skill-disable -- and path/name are
     Option<String>, never silently dropped selectors *)
  match Config_write_wiring.skills_config_write_of_params params with
  | Error message -> invalid id message
  | Ok decoded ->
  let enabled = decoded.Config_write_wiring.skill_enabled in
  match
    Native_wiring.skill_selector
      ~path:decoded.Config_write_wiring.skill_path
      ~name:decoded.Config_write_wiring.skill_name
  with
  | Error (-32602, message) -> invalid_params id message
  | Error (_, message) -> invalid id message
  | Ok selector ->
      let config = user_config_json ctx in
      let skills_fields =
        match J.find "skills" config with
        | Some (J.Object fields) -> fields
        | _ -> []
      in
      let entries =
        match List.assoc_opt "config" skills_fields with
        | Some (J.Array items) ->
            List.filter_map
              (fun item ->
                match J.string_field "path" item with
                | Some path -> Some ("path", path)
                | None -> (
                    match J.string_field "name" item with
                    | Some name -> Some ("name", name)
                    | None -> None))
              items
        | _ -> []
      in
      let next_entries =
        Native_wiring.skill_entries_after_write entries selector ~enabled
      in
      let edits =
        if next_entries = [] then
          if
            List.exists
              (fun (key, _) -> key <> "config")
              skills_fields
          then [ config_edit "skills.config" J.Null ]
          else [ config_edit "skills" J.Null ]
        else
          [
            config_edit "skills.config"
              (J.Array
                 (List.map
                    (fun (key, value) ->
                      J.Object
                        [
                          (key, J.String value);
                          ("enabled", J.Bool false);
                        ])
                    next_entries));
          ]
      in
      (match apply_config_edits ctx edits with
      | Ok _ ->
          ok id
            (J.Object [ ("effectiveEnabled", J.Bool enabled) ])
      | Error err ->
          [
            respond_error id
              (R.internal_error
                 ("failed to update skill settings: "
                 ^ err.Config_origins.message));
          ])

let model_provider_default_set ctx id params =
  (* strict decode first (deepening85): providerId is a
     required String, not "" when missing/wrong-typed *)
  match Config_write_wiring.provider_default_set_of_params params with
  | Error message -> invalid id message
  | Ok provider_id ->
  match requirements_provider_refusal ctx provider_id with
  | Some message ->
      config_write_error id "configRequirementReadonly" message
  | None ->
      let known =
        List.mem provider_id Native_wiring.builtin_provider_ids
        || List.mem_assoc provider_id (configured_providers ctx)
      in
      if not known then
        config_write_error id "configValidationError"
          (Printf.sprintf "Model provider `%s` is not configured."
             provider_id)
      else
        (match
           apply_config_edits ctx
             [ config_edit "model_provider" (J.String provider_id) ]
         with
        | Ok response -> ok id response
        | Error err ->
            config_write_error id err.Config_origins.code
              err.Config_origins.message)

let model_provider_config_write ctx id params =
  (* strict decode first (deepening85): settings is the
     required internally-tagged ProviderSettingsPatch with
     deny_unknown_fields; wrong-typed patch fields, a
     wrong-typed providerId/name and a missing bedrock/gcp
     providerId reject here instead of being dropped,
     defaulted or allocating a new provider *)
  match Config_write_wiring.provider_settings_of_params params with
  | Error message -> invalid id message
  | Ok () ->
  let settings =
    match J.find "settings" params with
    | Some (J.Object _ as value) -> value
    | _ -> J.Object []
  in
  let validation_error message =
    config_write_error id "configValidationError" message
  in
  let finish provider_id fields extra_edits =
    if patch_has_empty_value fields then
      validation_error
        "Configuration values must not be empty; use null to clear a \
         field."
    else
      match requirements_provider_refusal ctx provider_id with
      | Some _ when fields <> [] ->
          config_write_error id "configLayerReadonly"
            "This configuration field is read-only."
      | _ -> (
          match
            apply_config_edits ctx
              (patch_edits provider_id fields @ extra_edits)
          with
          | Ok _ ->
              ok id
                (J.Object
                   [
                     ( "provider",
                       provider_summary_json ctx provider_id );
                   ])
          | Error err ->
              config_write_error id err.Config_origins.code
                err.Config_origins.message)
  in
  match str_field settings "type" with
  | Some "customGateway" -> (
      let target = str_field settings "providerId" in
      let configured = configured_providers ctx in
      let existing =
        Option.bind target (fun provider_id ->
            List.assoc_opt provider_id configured)
      in
      let existing_name =
        Option.bind existing (fun table -> J.string_field "name" table)
      in
      if
        match target with
        | Some provider_id ->
            List.mem provider_id Native_wiring.builtin_provider_ids
            || provider_id
               = Native_wiring.legacy_ollama_chat_provider_id
        | None -> false
      then
        validation_error
          "A custom provider or gateway cannot use a built-in provider \
           ID."
      else if target <> None && existing = None then
        config_write_error id "configPathNotFound" "Unknown provider ID."
      else
        let base_url = patch_field settings "baseUrl" in
        let env_key = patch_field settings "envKey" in
        let name =
          match str_field settings "name" with
          | Some name -> Some (String.trim name)
          | None -> existing_name
        in
        if
          match base_url with
          | Patch_value url -> not (Native_wiring.valid_endpoint url)
          | _ -> false
        then
          validation_error
            "Enter an HTTP(S) base URL without credentials, a query, \
             or a fragment."
        else if
          match env_key with
          | Patch_value key -> not (Native_wiring.valid_env_key key)
          | _ -> false
        then
          validation_error
            "Invalid API key environment variable name."
        else if
          env_key <> Patch_absent
          && (match existing with
             | Some (J.Object fields) ->
                 List.exists
                   (fun key -> List.mem_assoc key fields)
                   [ "auth"; "gateway_oauth"; "aws";
                     "experimental_bearer_token" ]
                 || List.assoc_opt "requires_openai_auth" fields
                    = Some (J.Bool true)
             | _ -> false)
        then
          validation_error
            "Authentication is configured externally. Omit envKey to \
             preserve it."
        else
          match name with
          | None | Some "" -> validation_error "Enter a provider name."
          | Some name
            when List.mem name Native_wiring.reserved_provider_names ->
              validation_error
                "This name is reserved for a built-in provider. Enter \
                 a different custom provider name."
          | Some name -> (
              match target with
              | None
                when (match base_url with
                     | Patch_value _ -> false
                     | _ -> true) ->
                  validation_error
                    "A base URL is required to create a custom provider."
              | _ ->
                  let provider_id =
                    match target with
                    | Some provider_id -> provider_id
                    | None ->
                        Native_wiring.allocate_custom_id name
                          ~is_taken:(fun candidate ->
                            List.mem candidate
                              Native_wiring.builtin_provider_ids
                            || List.mem_assoc candidate configured
                            || J.string_field "model_provider"
                                 (user_config_json ctx)
                               = Some candidate)
                  in
                  let fields =
                    [ ("base_url", base_url); ("env_key", env_key) ]
                    |> List.filter (fun (_, v) -> v <> Patch_absent)
                  in
                  let extra =
                    (if str_field settings "name" <> None then
                       [
                         config_edit
                           (Printf.sprintf
                              "model_providers.\"%s\".name" provider_id)
                           (J.String name);
                       ]
                     else if existing <> None && fields <> [] then
                       [
                         config_edit
                           (Printf.sprintf
                              "model_providers.\"%s\".name" provider_id)
                           (J.String name);
                       ]
                     else [])
                    @
                    if existing = None then
                      [
                        config_edit
                          (Printf.sprintf
                             "model_providers.\"%s\".wire_api"
                             provider_id)
                          (J.String "responses");
                      ]
                    else []
                  in
                  finish provider_id fields extra))
  | Some "bedrock" ->
      let provider_id =
        Option.value (str_field settings "providerId")
          ~default:"amazon-bedrock"
      in
      if
        provider_id <> "amazon-bedrock"
        && provider_id <> "amazon-bedrock-runtime"
      then validation_error "Unknown provider ID."
      else
        let fields =
          [
            ("aws.profile", patch_field settings "profile");
            ("aws.region", patch_field settings "region");
          ]
          |> List.filter (fun (_, v) -> v <> Patch_absent)
        in
        let configured_table =
          List.assoc_opt provider_id (configured_providers ctx)
        in
        let has_auth =
          match configured_table with
          | Some (J.Object fields) -> List.mem_assoc "auth" fields
          | _ -> false
        in
        let has_credential_export =
          match configured_table with
          | Some table -> (
              match J.find "aws" table with
              | Some (J.Object fields) ->
                  List.mem_assoc "credential_export" fields
              | _ -> false)
          | None -> false
        in
        if has_auth && fields <> [] then
          validation_error
            "A supplied field is not editable for this provider."
        else if
          has_credential_export
          && List.mem_assoc "aws.profile" fields
        then
          validation_error
            "A supplied field is not editable for this provider."
        else finish provider_id fields []
  | Some "gcp" ->
      let fields =
        [
          ("project_id", patch_field settings "projectId");
          ("location", patch_field settings "location");
          ("credential_file", patch_field settings "credentialFile");
        ]
        |> List.filter (fun (_, v) -> v <> Patch_absent)
      in
      finish "gcp" fields []
  | _ -> validation_error "Unknown provider settings type."

let account_logout ctx id =
  let marker_present =
    List.exists
      (fun name -> Sys.getenv_opt name <> None)
      Native_wiring.workload_identity_marker_env_vars
  in
  if Native_wiring.logout_refused ~marker_present then
    invalid id Native_wiring.logout_host_owned_error
  else begin
    ctx.backend_state.Account_marketplace.external_auth_active <- false;
    (try Unix.unlink (Filename.concat ctx.codex_home "auth.json")
     with Unix.Unix_error _ -> ());
    (match
       J.string_field "model_provider" (user_config_json ctx)
     with
    | Some provider_id
      when Native_wiring.logout_clears_bedrock_default provider_id ->
        ignore
          (apply_config_edits ctx
             [ config_edit "model_provider" J.Null ])
    | _ -> ());
    let mode, _token = stored_auth ctx in
    let auth_mode =
      Option.map Account_mcp_runtime.auth_mode_wire mode
    in
    empty id
    @ ctx.notify "account/updated"
        (J.Object
           [
             ("reason", J.Null);
             ("authMode", J.opt_string auth_mode);
             ("planType", J.Null);
           ])
  end

(* GuardianAssessmentEvent decode (protocol approvals.rs):
   required id/status/action, snake_case status, action tagged
   by type with per-variant required fields. *)
let guardian_event_error event =
  let string_field_of table key =
    match table with
    | J.Object _ -> J.string_field key table
    | _ -> None
  in
  match event with
  | J.Object _ -> (
      match string_field_of event "id" with
      | None -> Some "missing field `id`"
      | Some _ -> (
          match string_field_of event "status" with
          | None -> Some "missing field `status`"
          | Some status
            when not (List.mem status Native_wiring.guardian_statuses) ->
              Some ("unknown variant `" ^ status ^ "`")
          | Some _ -> (
              match J.find "action" event with
              | None -> Some "missing field `action`"
              | Some (J.Object _ as action) -> (
                  let require_string key =
                    string_field_of action key = None
                  in
                  match string_field_of action "type" with
                  | None -> Some "missing field `type`"
                  | Some kind
                    when not
                           (List.mem kind
                              Native_wiring.guardian_action_types) ->
                      Some ("unknown variant `" ^ kind ^ "`")
                  | Some ("command" | "execve") ->
                      if
                        match string_field_of action "source" with
                        | Some source ->
                            not
                              (List.mem source
                                 Native_wiring.guardian_command_sources)
                        | None -> true
                      then Some "missing or invalid field `source`"
                      else if
                        require_string
                          (if string_field_of action "type"
                              = Some "command"
                           then "command"
                           else "program")
                      then Some "missing field in guardian action"
                      else if require_string "cwd" then
                        Some "missing field `cwd`"
                      else None
                  | Some "write_stdin" ->
                      if
                        require_string "approval_id"
                        || require_string "process_id"
                        || require_string "stdin"
                        || require_string "cwd"
                      then Some "missing field in guardian action"
                      else None
                  | Some "apply_patch" ->
                      if
                        require_string "cwd"
                        || (match J.find "files" action with
                           | Some (J.Array _) -> false
                           | _ -> true)
                      then Some "missing field in guardian action"
                      else None
                  | Some "network_access" ->
                      if
                        require_string "target"
                        || require_string "host"
                        || (match J.find "port" action with
                           | Some (J.Number _) -> false
                           | _ -> true)
                      then Some "missing field in guardian action"
                      else None
                  | Some "mcp_tool_call" ->
                      if
                        require_string "server"
                        || require_string "tool_name"
                      then Some "missing field in guardian action"
                      else None
                  | Some _ ->
                      if
                        match J.find "permissions" action with
                        | Some (J.Object _) -> false
                        | _ -> true
                      then Some "missing field `permissions`"
                      else None)
              | Some _ -> Some "invalid type for `action`")))
  | _ -> Some "invalid type: expected struct GuardianAssessmentEvent"

let stub_reason _wire =
  (* No stub-registered methods remain: account/login/start and
     feedback/upload landed in codex_appserver_account_marketplace_processors (local variants real,
     network steps return upstream error shapes).  Kept for the
     selftest coverage assertion shape. *)
  None

let stub id wire =
  [ respond_error id (R.method_not_found (wire ^ " is not implemented yet")) ]

(* ---------- main dispatch ---------- *)

let dispatch ctx id wire raw_params =
  let params = params_obj raw_params in
  (* strict decode first (deepening81) for the thread
     lifecycle/list/read/settings arms whose bodies read
     fields loosely; decode rejects before guards, loads,
     filters and side effects *)
  let lifecycle_decode =
    match wire with
    | "thread/fork" -> Lifecycle_wiring.fork_of_params params
    | "thread/archive" | "thread/unarchive" | "thread/unsubscribe"
    | "thread/increment_elicitation" | "thread/decrement_elicitation"
    | "thread/memory/read" ->
        Lifecycle_wiring.thread_id_only_of_params params
    (* thread/delete decodes the raw params in its handler
       (unit round 34: seq form + savedSideChatIds guard) *)
    | "thread/metadata/update" ->
        Lifecycle_wiring.metadata_update_of_params params
    | "thread/section/move" ->
        Lifecycle_wiring.section_move_of_params params
    | "thread/settings/update" ->
        Lifecycle_wiring.settings_update_of_params params
    | "thread/read" -> Lifecycle_wiring.read_of_params params
    | "thread/readState/update" ->
        Lifecycle_wiring.read_state_update_of_params params
    | "thread/turns/list" -> Lifecycle_wiring.turns_list_of_params params
    | "thread/items/list" -> Lifecycle_wiring.items_list_of_params params
    | "thread/memoryMode/set" ->
        Lifecycle_wiring.memory_mode_set_of_params params
    | _ -> Ok ()
  in
  (* strict decode first (deepening84) for the Option<()> and
     empty-struct arms: params_obj collapses non-objects to {}
     and those arms never read params, so a malformed params
     value ran destructive arms (memory/reset, account/logout,
     config/mcpServer/reload) instead of rejecting at decode;
     mock/experimentalMethod value is Option<String>. *)
  let unit_decode =
    match wire with
    | "memory/reset" | "rollout/compress"
    | "account/gatewayOAuth/cancel" | "remoteControl/status/read"
    | "config/mcpServer/reload" | "windowsSandbox/readiness"
    | "account/logout" | "account/securitySetup/read"
    | "account/workspaceMessages/read"
    | "externalAgentConfig/import/readHistories"
    | "configRequirements/read" ->
        Unit_params_wiring.unit_params_of_raw raw_params
    | "collaborationMode/list" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"CollaborationModeListParams" raw_params
    | "server/diagnostics" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"ServerDiagnosticsParams" raw_params
    | "thread/realtime/listVoices" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"ThreadRealtimeListVoicesParams" raw_params
    | "modelProvider/list" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"ModelProviderListParams" raw_params
    | "modelProvider/capabilities/read" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"ModelProviderCapabilitiesReadParams"
          raw_params
    | "account/bedrock/discover" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"BedrockDiscoverParams" raw_params
    | "account/bedrock/checkGovCloudRequirements" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"BedrockCheckGovCloudRequirementsParams"
          raw_params
    | "plugin/share/list" ->
        Unit_params_wiring.empty_struct_params_of_raw
          ~struct_name:"PluginShareListParams" raw_params
    | "mock/experimentalMethod" -> (
        match Unit_params_wiring.mock_value_of_raw raw_params with
        | Ok _ -> Ok ()
        | Error _ as error -> error)
    | _ -> Ok ()
  in
  match (lifecycle_decode, unit_decode) with
  | Error message, _ | _, Error message -> invalid id message
  | Ok (), Ok () -> (
  match wire with
  (* --- thread lifecycle (thread_processor/thread_lifecycle) --- *)
  | "thread/fork" ->
      (* prediction guards precede thread lookup
         (thread_fork_inner head, verbatim wordings) *)
      let prediction =
        bool_field params "experimentalPredictionMode" = Some true
      in
      let has_config_overrides =
        List.exists
          (fun key ->
            match J.find key params with
            | Some J.Null | None -> false
            | Some _ -> true)
          [
            "useSearchMcp";
            "model";
            "modelProvider";
            "serviceTier";
            "cwd";
            "runtimeWorkspaceRoots";
            "approvalPolicy";
            "approvalsReviewer";
            "sandbox";
            "permissions";
            "baseInstructions";
            "developerInstructions";
          ]
        ||
        match J.find "config" params with
        | Some (J.Object fields) ->
            List.exists
              (fun (key, _) -> key <> "thread_unload_delay_secs")
              fields
        | _ -> false
      in
      if
        bool_field params "experimentalDisablePredictionMcp"
        = Some true
        && not prediction
      then
        invalid id
          "`experimentalDisablePredictionMcp` requires \
           `experimentalPredictionMode: true`"
      else if prediction && has_config_overrides then
        invalid id
          "`experimentalPredictionMode` cannot be combined with \
           configuration overrides"
      else if
        prediction && bool_field params "ephemeral" <> Some true
      then
        invalid id
          "`experimentalPredictionMode` requires `ephemeral: true`"
      else if
        bool_field params "attachToSource" = Some true
        && (bool_field params "ephemeral" = Some true
           || bool_field params "deferGoalContinuation" = Some true)
      then
        invalid id
          "attachToSource cannot be combined with ephemeral or \
           deferGoalContinuation"
      else if Resume_decode_wiring.sandbox_permissions_conflict params
      then invalid id Resume_decode_wiring.conflict_error
      else if
        (* prediction cutoff precedes the source load
           (thread_fork_inner): prediction forks by thread id
           only, an empty-string path is absent *)
        Fork_boundary_wiring.prediction_cutoff_rejection
          ~prediction ~path:(str_field params "path")
          ~last_turn_id:(str_field params "lastTurnId")
          ~before_turn_id:(str_field params "beforeTurnId")
        <> None
      then invalid id Fork_boundary_wiring.prediction_cutoff_error
      else
      with_thread_missing ctx id params
        (fun thread_id ->
          Printf.sprintf "no rollout found for thread id %s" thread_id)
        (fun thread ->
          (* thread_fork guards (thread_processor fork inner):
             boundary exclusivity, deferGoalContinuation vs
             ephemeral, ephemeral paginated fork needs
             excludeTurns, attachToSource needs paginated parent *)
          let fork_ephemeral =
            bool_field params "ephemeral" = Some true
          in
          let exclude_turns =
            bool_field params "excludeTurns" = Some true
          in
          if
            (* attachToSource conflicts are rejected before the
               paginated-parent check (thread_fork_inner;
               upstream saved_attached_thread_rejects_conflicting
               _fork_and_discovery_filters) *)
            bool_field params "attachToSource" = Some true
            && (fork_ephemeral
               || bool_field params "deferGoalContinuation"
                  = Some true)
          then
            invalid id
              "attachToSource cannot be combined with ephemeral \
               or deferGoalContinuation"
          else if
            (* attach paginated-parent precedes boundary
               exclusivity (thread_fork_inner order) *)
            bool_field params "attachToSource" = Some true
            && thread.Store.history_mode <> "paginated"
          then
            invalid id "attachToSource requires a paginated parent"
          else if
            str_field params "lastTurnId" <> None
            && str_field params "beforeTurnId" <> None
          then
            invalid id Fork_boundary_wiring.boundary_conflict_error
          else if
            fork_ephemeral
            && bool_field params "deferGoalContinuation" = Some true
          then
            invalid id
              "`deferGoalContinuation` cannot be combined with \
               `ephemeral`"
          else if
            fork_ephemeral && not exclude_turns
            && thread.Store.history_mode = "paginated"
          then
            invalid id
              "ephemeral paginated thread/fork requires \
               `excludeTurns: true`"
          else if
            (* fork source must be materialized: a loaded thread
               with no rollout file and no turns has nothing to
               fork from, in either history mode and even for
               ephemeral/excludeTurns forks (upstream
               thread_fork_rejects_unmaterialized_thread;
               oracle probe) *)
            thread.Store.turns = []
            && not thread.Store.list_turns_unsupported
            && (match thread.Store.rollout_path with
               | Some path -> not (Sys.file_exists path)
               | None -> true)
          then
            invalid id
              (Printf.sprintf "no rollout found for thread id %s"
                 thread.Store.id)
          else if
            (* prediction fork: the sole accepted config override,
               thread_unload_delay_secs, must be a non-negative
               integer that does not overflow the monotonic clock
               (thread_fork_inner inheritance; upstream
               inheriting_fork_preserves_parent_config) *)
            prediction
            &&
            match J.find "config" params with
            | Some (J.Object fields) -> (
                match List.assoc_opt "thread_unload_delay_secs" fields with
                | Some (J.Number text) ->
                    Codex_appserver_thread_resume_fork_semantics
                    .unload_delay_error ~value_text:text
                    <> None
                | Some _ -> true
                | None -> false)
            | _ -> false
          then
            invalid id
              (match J.find "config" params with
              | Some (J.Object fields) -> (
                  match
                    List.assoc_opt "thread_unload_delay_secs" fields
                  with
                  | Some (J.Number text) ->
                      Option.value
                        (Codex_appserver_thread_resume_fork_semantics
                         .unload_delay_error ~value_text:text)
                        ~default:
                          "`thread_unload_delay_secs` must be a \
                           non-negative integer"
                  | _ ->
                      "`thread_unload_delay_secs` must be a \
                       non-negative integer")
              | _ ->
                  "`thread_unload_delay_secs` must be a non-negative \
                   integer")
          else if Resume_decode_wiring.roots_gate_error params <> None
          then
            (* native_runtime_workspace_roots after source load
               (round 5): relative roots reject instead of being
               stored verbatim on the fork *)
            invalid id
              (Option.value
                 (Resume_decode_wiring.roots_gate_error params)
                 ~default:"")
          else if
            (* config load before fork creation (unit round
               22): an unresolvable permissions profile
               rejects via config_load_error instead of
               silently inheriting the source sandbox *)
            Permissions_profile_wiring.permissions_gate_error
              ~honor_config_override:true
              ~user_config:(user_config_json ctx) params
            <> None
          then
            invalid id
              (Option.value
                 (Permissions_profile_wiring.permissions_gate_error
                    ~honor_config_override:true
                    ~user_config:(user_config_json ctx) params)
                 ~default:"")
          else if
            (* turn boundary resolves before the fork is
               created (truncate_rollout_after/before_turn_id):
               an unknown or in-progress boundary rejects
               instead of forking full history *)
            match
              Fork_boundary_wiring.resolve_boundary
                ~last_turn_id:(str_field params "lastTurnId")
                ~before_turn_id:(str_field params "beforeTurnId")
                (List.map
                   (fun (turn : Store.turn) ->
                     (turn.Store.id,
                      Store.turn_status_string turn.Store.status))
                   thread.Store.turns)
            with
            | Error _ -> true
            | Ok _ -> false
          then
            invalid id
              (match
                 Fork_boundary_wiring.resolve_boundary
                   ~last_turn_id:(str_field params "lastTurnId")
                   ~before_turn_id:(str_field params "beforeTurnId")
                   (List.map
                      (fun (turn : Store.turn) ->
                        (turn.Store.id,
                         Store.turn_status_string turn.Store.status))
                      thread.Store.turns)
               with
               | Error message -> message
               | Ok _ -> "")
          else
          (* config overrides land on the fork's resolved
             settings (thread_fork_inner override mapping);
             absent fields inherit the source snapshot *)
          let fork =
            Store.create_thread ctx.store
              ~model:
                (match str_field params "model" with
                | Some _ as model -> model
                | None -> thread.Store.model)
              ~model_provider:
                (Option.value (str_field params "modelProvider")
                   ~default:thread.Store.model_provider)
              ~cwd:
                (Option.value (str_field params "cwd")
                   ~default:thread.Store.cwd)
              ~ephemeral:fork_ephemeral
              ~forked_from_id:thread.Store.id
              ?daybreak_enabled:
                (if fork_ephemeral then None
                 else thread.Store.daybreak_enabled)
              ~approval_policy:
                (match J.find "approvalPolicy" params with
                | Some (J.String _ as policy) -> policy
                | Some (J.Object _ as policy) -> policy
                | _ -> thread.Store.approval_policy)
              ~approvals_reviewer:
                (Option.value (str_field params "approvalsReviewer")
                   ~default:thread.Store.approvals_reviewer)
              ~sandbox_policy:
                (match str_field params "sandbox" with
                | Some mode -> Store.sandbox_policy_of_mode mode
                | None -> (
                    match str_field params "permissions" with
                    | Some profile -> (
                        match
                          Store.resolve_permission_profile
                            (Permissions_profile_wiring
                             .profile_config_of_params
                               ~honor_config_override:true
                               ~user_config:(user_config_json ctx)
                               params)
                            profile
                        with
                        | Ok (sandbox, _) -> sandbox
                        | Error _ -> thread.Store.sandbox_policy)
                    | None -> thread.Store.sandbox_policy))
              ~active_permission_profile:
                (match str_field params "sandbox" with
                | Some _ -> J.Null
                | None -> (
                    match str_field params "permissions" with
                    | Some profile -> (
                        match
                          Store.resolve_permission_profile
                            (Permissions_profile_wiring
                             .profile_config_of_params
                               ~honor_config_override:true
                               ~user_config:(user_config_json ctx)
                               params)
                            profile
                        with
                        | Ok (_, active) -> active
                        | Error _ ->
                            thread.Store.active_permission_profile)
                    | None -> thread.Store.active_permission_profile))
              ?reasoning_effort:thread.Store.reasoning_effort
              ~history_mode:thread.Store.history_mode
              ?originator:thread.Store.originator ()
          in
          (* saved side-chat provenance (unit round 34):
             attachToSource attaches the fork to its source,
             threadSource records the feature source;
             thread/delete verifies both before deleting a
             saved side chat with its root *)
          if bool_field params "attachToSource" = Some true then
            fork.Store.attached_to_thread_id <- Some thread.Store.id;
          fork.Store.thread_source <- str_field params "threadSource";
          fork.Store.turns <-
            List.map
              (fun (turn : Store.turn) -> { turn with items = turn.Store.items })
              (match
                 Fork_boundary_wiring.resolve_boundary
                   ~last_turn_id:(str_field params "lastTurnId")
                   ~before_turn_id:(str_field params "beforeTurnId")
                   (List.map
                      (fun (turn : Store.turn) ->
                        (turn.Store.id,
                         Store.turn_status_string turn.Store.status))
                      thread.Store.turns)
               with
               | Ok kept_ids ->
                   List.filter
                     (fun (turn : Store.turn) ->
                       List.mem turn.Store.id kept_ids)
                     thread.Store.turns
               | Error _ -> thread.Store.turns);
          fork.Store.inherited_turns <- List.length fork.Store.turns;
          fork.Store.persisted_turns <- List.length fork.Store.turns;
          fork.Store.next_rollout_ordinal <-
            thread.Store.next_rollout_ordinal;
          (* fork preview carries the source's retained-prompt
             preview through the fork boundary; a beforeTurnId
             cutoff at the first turn excludes it and previews
             empty (upstream
             paginated_thread_fork_previews_only_retained_prompts).
             Name carries over. *)
          fork.Store.preview <-
            (match str_field params "beforeTurnId" with
            | Some before_id
              when (match thread.Store.turns with
                    | first :: _ -> first.Store.id = before_id
                    | [] -> false) ->
                ""
            | _ -> thread.Store.preview);
          fork.Store.name <- thread.Store.name;
          fork.Store.environment_selection <-
            thread.Store.environment_selection;
          (* fork inherits the source disabled-plugin selection
             (unit round 23); clearing the child never reaches
             back to the source record *)
          fork.Store.disabled_plugin_ids <-
            Disabled_plugins_wiring.at_fork
              ~current:thread.Store.disabled_plugin_ids;
          (* goal snapshot inherits only on deferGoalContinuation
             (thread_fork_goal inherit_thread_goal_snapshot:
             verbatim copy retargeted at the fork) *)
          let inherited_goal =
            if
              bool_field params "deferGoalContinuation" = Some true
              && not fork_ephemeral
            then begin
              fork.Store.goal <- thread.Store.goal;
              thread.Store.goal <> None
            end
            else false
          in
          (match Resume_decode_wiring.native_roots_of_params params with
          | Ok (Some roots) ->
              fork.Store.runtime_workspace_roots <- Some roots;
              fork.Store.saved_roots_cwd <- Some fork.Store.cwd
          | _ -> ());
          fork.Store.rollout_path <-
            Store.rollout_path_for ~codex_home:ctx.codex_home fork;
          if not fork_ephemeral then
            ignore
              (Store.persist_thread ~codex_home:ctx.codex_home
                 ~cli_version:ctx.cli_version
                 ~originator:
                   (Option.value ctx.originator
                      ~default:"codex_cli_rs")
                 fork);
          (* paginated full-history deprecation precedes the
             response; response precedes thread/started *)
          (if
             (not exclude_turns)
             && thread.Store.history_mode = "paginated"
           then
             ctx.notify "deprecationNotice"
               (J.Object
                  [
                    ( "summary",
                      J.String
                        "Full-history hydration is deprecated for \
                         paginated threads; use `excludeTurns: true`, \
                         then page with `thread/turns/list` and \
                         `thread/items/list`." );
                    ("details", J.Null);
                  ])
           else [])
          @ ok id
              (J.Object
                 ([
                    ( "thread",
                      Store.thread_json ~cli_version:ctx.cli_version
                        ~include_turns:(not exclude_turns) fork );
                    ( "model",
                      J.String
                        (Option.value fork.Store.model ~default:"") );
                    ("modelProvider", J.String fork.Store.model_provider);
                    ("serviceTier", J.Null);
                    ( "disabledPluginIds",
                      Disabled_plugins_wiring.to_json
                        fork.Store.disabled_plugin_ids );
                    ("cwd", J.String fork.Store.cwd);
                    ( "runtimeWorkspaceRoots",
                      J.Array
                        (List.map (fun root -> J.String root)
                           (Store.effective_roots fork)) );
                    ("instructionSources", J.Array []);
                    ("approvalPolicy", fork.Store.approval_policy);
                    ( "approvalsReviewer",
                      J.String fork.Store.approvals_reviewer );
                    ("sandbox", fork.Store.sandbox_policy);
                    ( "activePermissionProfile",
                      fork.Store.active_permission_profile );
                    ( "reasoningEffort",
                      J.opt_string fork.Store.reasoning_effort );
                    ("multiAgentMode", J.String "explicitRequestOnly");
                  ]))
          (* thread/started follows the response unless the fork
             attaches to its source; prediction forks are
             internal and announce nothing.  An inherited goal
             snapshot follows thread/started. *)
          @ (if
               prediction
               || bool_field params "attachToSource" = Some true
             then []
             else
               ctx.notify "thread/started"
                 (J.Object [ ("thread", thread_json ctx fork) ]))
          @ (if inherited_goal then
               match fork.Store.goal with
               | Some goal ->
                   ctx.notify "thread/goal/updated"
                     (J.Object
                        [
                          ("threadId", J.String fork.Store.id);
                          ("turnId", J.Null);
                          ( "goal",
                            Store.goal_json fork.Store.id goal );
                        ])
               | None -> []
             else []))
  | "thread/archive" ->
      with_thread_missing ctx id params
        (fun thread_id ->
          Printf.sprintf "no rollout found for thread id %s" thread_id)
        (fun thread ->
          (* read_thread(include_archived=false) on the root: an
             already-archived root is "no rollout found" *)
          if thread.Store.archived then
            invalid id
              (Printf.sprintf "no rollout found for thread id %s"
                 thread.Store.id)
          else begin
            (* spawn subtree (list_agent_subtree_thread_ids):
               descendants via parentThreadId, already-archived
               descendants skipped, descendant tail reversed in
               the archive set (thread_archive_response) *)
            let all =
              Store.list_threads ctx.store ~archived:false
              @ Store.list_threads ctx.store ~archived:true
            in
            let rec descendants frontier acc =
              let children =
                List.filter
                  (fun other ->
                    match other.Store.parent_thread_id with
                    | Some parent -> List.mem parent frontier
                    | None -> false)
                  all
                |> List.filter (fun other ->
                       not (List.mem other.Store.id acc))
              in
              if children = [] then acc
              else
                descendants
                  (List.map (fun c -> c.Store.id) children)
                  (acc @ List.map (fun c -> c.Store.id) children)
            in
            let descendant_ids =
              descendants [ thread.Store.id ] []
            in
            let archive_ids =
              thread.Store.id
              :: List.rev
                   (List.filter
                      (fun descendant_id ->
                        match Store.find ctx.store descendant_id with
                        | Some descendant ->
                            not descendant.Store.archived
                        | None -> false)
                      descendant_ids)
            in
            (* materialize before archiving, then move rollouts
               under archived_sessions/; prepare unloads each
               (status/changed notLoaded, root then descendants
               reversed), response precedes thread/archived
               per archived id *)
            let prepare target =
              ignore
                (Store.persist_thread ~codex_home:ctx.codex_home
                   ~cli_version:ctx.cli_version
                   ~originator:
                     (Option.value ctx.originator
                        ~default:"codex_cli_rs")
                   target);
              let was_loaded = target.Store.loaded in
              target.Store.loaded <- false;
              if not was_loaded then []
              else
              ctx.notify "thread/status/changed"
                (J.Object
                   [
                     ("threadId", J.String target.Store.id);
                     ("status", Store.thread_status_json target);
                   ])
            in
            let prepare_messages =
              prepare thread
              @ List.concat_map
                  (fun descendant_id ->
                    match Store.find ctx.store descendant_id with
                    | Some descendant -> prepare descendant
                    | None -> [])
                  (List.rev descendant_ids)
            in
            List.iter
              (fun archive_id ->
                match Store.find ctx.store archive_id with
                | Some target ->
                    target.Store.archived <- true;
                    Store.move_rollout ~codex_home:ctx.codex_home
                      target ~archived:true
                | None -> ())
              archive_ids;
            prepare_messages @ empty id
            @ List.concat_map
                (fun archive_id ->
                  ctx.notify "thread/archived"
                    (J.Object [ ("threadId", J.String archive_id) ]))
                archive_ids
          end)
  | "thread/unarchive" ->
      with_thread_missing ctx id params
        (fun thread_id ->
          Printf.sprintf "no archived rollout found for thread id %s"
            thread_id)
        (fun thread ->
          if not thread.Store.archived && thread.Store.loaded then
            (* unarchive_threads: a loaded thread still holds the
               rollout writer (thread_store_mutation_error) *)
            invalid id
              (Printf.sprintf
                 "thread %s already has an active writer"
                 thread.Store.id)
          else if not thread.Store.archived then
            invalid id
              (Printf.sprintf
                 "no archived rollout found for thread id %s"
                 thread.Store.id)
          else begin
            (* unarchive_threads restores the spawn subtree:
               archived descendants come back with the root,
               one thread/unarchived per restored id after the
               response (thread_unarchive_response) *)
            let all =
              Store.list_threads ctx.store ~archived:false
              @ Store.list_threads ctx.store ~archived:true
            in
            let rec descendants frontier acc =
              let children =
                List.filter
                  (fun other ->
                    match other.Store.parent_thread_id with
                    | Some parent -> List.mem parent frontier
                    | None -> false)
                  all
                |> List.filter (fun other ->
                       not (List.mem other.Store.id acc))
              in
              if children = [] then acc
              else
                descendants
                  (List.map (fun c -> c.Store.id) children)
                  (acc @ List.map (fun c -> c.Store.id) children)
            in
            let restored_ids =
              thread.Store.id
              :: List.filter
                   (fun descendant_id ->
                     match Store.find ctx.store descendant_id with
                     | Some descendant -> descendant.Store.archived
                     | None -> false)
                   (descendants [ thread.Store.id ] [])
            in
            List.iter
              (fun restored_id ->
                match Store.find ctx.store restored_id with
                | Some target ->
                    target.Store.archived <- false;
                    target.Store.loaded <- false;
                    Store.move_rollout ~codex_home:ctx.codex_home
                      target ~archived:false
                | None -> ())
              restored_ids;
            (* restored thread is notLoaded until resumed, turns
               not hydrated in the unarchive response *)
            ok id
              (J.Object
                 [
                   ( "thread",
                     Store.thread_json ~cli_version:ctx.cli_version
                       ~include_turns:false thread );
                 ])
            @ List.concat_map
                (fun restored_id ->
                  ctx.notify "thread/unarchived"
                    (J.Object
                       [ ("threadId", J.String restored_id) ]))
                restored_ids
          end)
  | "thread/delete" -> (
      (* thread_delete_response (unit round 34): strict-decode
         the buffered raw params map or seq form, parse the
         root id, then parse/read/verify every saved side
         chat (attached + forked from root + tui_side_chat
         source) before root validation or any deletion;
         verified children delete before the root and
         thread/deleted notifications follow the response *)
      match Thread_delete_wiring.decode raw_params with
      | Error message -> invalid id message
      | Ok decoded -> (
          match Thread_delete_wiring.root_id_of decoded with
          | Error message -> invalid id message
          | Ok root_id ->
              let saved_ids =
                Option.value decoded.saved_side_chat_ids ~default:[]
              in
              let rec verify acc = function
                | [] -> Ok (List.rev acc)
                | raw :: rest -> (
                    match Thread_delete_wiring.child_id_of raw with
                    | Error message -> Error message
                    | Ok child_id -> (
                        match Store.find ctx.store child_id with
                        | None ->
                            Error
                              (Thread_delete_wiring.child_not_found
                                 child_id)
                        | Some child -> (
                            match
                              Thread_delete_wiring.verify_child
                                ~root_id ~child_id
                                ~attached_to_thread_id:
                                  child.Store.attached_to_thread_id
                                ~forked_from_id:
                                  child.Store.forked_from_id
                                ~thread_source:child.Store.thread_source
                            with
                            | Error message -> Error message
                            | Ok () ->
                                if List.mem child_id acc then
                                  verify acc rest
                                else verify (child_id :: acc) rest)))
              in
              match verify [] saved_ids with
              | Error message -> invalid id message
              | Ok verified_ids -> (
                  let root = Store.find ctx.store root_id in
                  match root with
                  | Some thread when thread.Store.ephemeral ->
                      invalid id
                        (Printf.sprintf
                           "thread is not persisted and cannot be \
                            deleted: %s"
                           root_id)
                  | None when verified_ids = [] ->
                      invalid id
                        (Printf.sprintf
                           "no rollout found for thread id %s"
                           root_id)
                  | _ ->
                      (* preflight: a fork whose history references
                         the root blocks deletion, unless it is a
                         verified saved side chat in this delete *)
                      let blocking_fork =
                        Store.list_threads ctx.store ~archived:false
                        @ Store.list_threads ctx.store ~archived:true
                        |> List.exists (fun other ->
                               other.Store.forked_from_id
                               = Some root_id
                               && not
                                    (List.mem other.Store.id
                                       verified_ids))
                      in
                      if blocking_fork then
                        invalid id
                          (Printf.sprintf
                             "cannot delete thread %s: forked \
                              history still references it"
                             root_id)
                      else begin
                        let delete_order =
                          List.rev verified_ids @ [ root_id ]
                        in
                        let status_messages =
                          List.concat_map
                            (fun tid ->
                              match Store.find ctx.store tid with
                              | None -> []
                              | Some thread ->
                                  let was_loaded = thread.Store.loaded in
                                  thread.Store.loaded <- false;
                                  if was_loaded || tid = root_id then
                                    ctx.notify
                                      "thread/status/changed"
                                      (J.Object
                                         [
                                           ("threadId", J.String tid);
                                           ( "status",
                                             Store.thread_status_json
                                               thread );
                                         ])
                                  else [])
                            delete_order
                        in
                        List.iter
                          (fun tid ->
                            match Store.find ctx.store tid with
                            | None -> ()
                            | Some thread ->
                                Store.delete_thread_projection
                                  ~codex_home:ctx.codex_home thread;
                                Store.delete_rollout_files
                                  ~codex_home:ctx.codex_home thread;
                                ignore (Store.remove ctx.store tid))
                          delete_order;
                        status_messages @ empty id
                        @ List.concat_map
                            (fun tid ->
                              ctx.notify "thread/deleted"
                                (J.Object
                                   [ ("threadId", J.String tid) ]))
                            delete_order
                      end)))
  | "thread/unsubscribe" -> (
      (* thread_unsubscribe_response_inner: id parses first; a
         thread that is not loaded reports notLoaded (not an
         error), a loaded thread reports whether this connection
         was subscribed *)
      match str_field params "threadId" with
      | None -> invalid id "missing field `threadId`"
      | Some thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match Store.find ctx.store thread_id with
              | Some thread when thread.Store.loaded ->
                  let was_subscribed = thread.Store.subscribed in
                  thread.Store.subscribed <- false;
                  ok id
                    (J.Object
                       [
                         ( "status",
                           J.String
                             (if was_subscribed then "unsubscribed"
                              else "notSubscribed") );
                       ])
              | _ ->
                  ok id
                    (J.Object
                       [ ("status", J.String "notLoaded") ]))))
  | "thread/increment_elicitation" ->
      with_thread ctx id params (fun thread ->
          thread.Store.elicitation_count <-
            thread.Store.elicitation_count + 1;
          ok id
            (J.Object
               [
                 ("count", J.int thread.Store.elicitation_count);
                 ( "paused",
                   J.Bool (thread.Store.elicitation_count > 0) );
               ]))
  | "thread/decrement_elicitation" ->
      with_thread ctx id params (fun thread ->
          if thread.Store.elicitation_count = 0 then
            invalid id "out-of-band elicitation count is already zero"
          else begin
            thread.Store.elicitation_count <-
              thread.Store.elicitation_count - 1;
            ok id
              (J.Object
                 [
                   ("count", J.int thread.Store.elicitation_count);
                   ( "paused",
                     J.Bool (thread.Store.elicitation_count > 0) );
                 ])
          end)
  | "thread/name/set" -> (
      (* thread_set_name_response_inner (deepening78): strict
         decode, id parse, normalize (trim, empty rejects),
         then load -- a missing/wrong-typed name no longer
         reads as "" after the lookup. *)
      match Queue_goal_wiring.name_set_of_params params with
      | Error message -> invalid id message
      | Ok (thread_id, raw_name) -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match Queue_goal_wiring.normalize_thread_name raw_name with
              | Error message -> invalid id message
              | Ok name -> (
                  match Store.find ctx.store thread_id with
                  | None ->
                      invalid id
                        (Printf.sprintf
                           "no rollout found for thread id %s" thread_id)
                  | Some thread -> begin
            thread.Store.name <- Some name;
            (* naming materializes the rollout (session_meta),
               so a later resume finds it *)
            ignore
              (Store.persist_thread ~codex_home:ctx.codex_home
                 ~cli_version:ctx.cli_version
                 ~originator:
                   (Option.value ctx.originator
                      ~default:"codex_cli_rs")
                 thread);
            Store.append_thread_name ~codex_home:ctx.codex_home
              ~thread_id:thread.Store.id ~thread_name:name;
            empty id
            @ ctx.notify "thread/name/updated"
                (J.Object
                   [
                     ("threadId", J.String thread.Store.id);
                     ("threadName", J.String name);
                   ])
                  end))))
  | "thread/goal/set" -> (
      (* thread_goal_set_inner + GoalSetRequest (deepening78):
         strict decode first (status/origin enums, objective
         string, tokenBudget double-option i64); objective /
         status / tokenBudget are Keep-or-Set updates against
         the existing goal (absent keeps, explicit null
         budget clears); objective trimmed and validated,
         then budget positivity, then the no-goal gate. *)
      match Queue_goal_wiring.goal_set_of_params params with
      | Error message -> invalid id message
      | Ok input -> (
          (* thread_goal_set_inner: Feature::Goals gate after
             decode, before parse_thread_id (unit round 9) *)
          match
            Feature_gate_wiring.goal_gate_error
              ~goals_enabled:(feature_enabled ctx "goals")
              "thread/goal/set"
          with
          | Some message -> invalid id message
          | None -> (
          match
            thread_id_parse_error
              input.Queue_goal_wiring.goal_thread_id
          with
          | Some message -> invalid id message
          | None -> (
          match Store.find ctx.store input.Queue_goal_wiring.goal_thread_id with
          | None ->
              invalid id
                (Printf.sprintf "thread not found: %s"
                   (normalized_thread_id
                      input.Queue_goal_wiring.goal_thread_id))
          | Some thread ->
              (* GoalAccess::Mutate (unit round 13): direct-input
                 gate before the ephemeral check; goal get is
                 Read and stays ungated *)
              if direct_input_blocked thread then
                invalid id Native_wiring.direct_input_subagent_error
              else if thread.Store.ephemeral then
                invalid id (ephemeral_goal_error thread)
              else
                let objective =
                  Option.map String.trim
                    input.Queue_goal_wiring.goal_objective
                in
                let budget_update =
                  input.Queue_goal_wiring.goal_token_budget
                in
                let budget_value =
                  match budget_update with
                  | Some value -> value
                  | None -> None
                in
                (match objective with
                 | Some "" ->
                     invalid id "goal objective must not be empty"
                 | Some value
                   when (let chars = ref 0 in
                         String.iter
                           (fun c ->
                             if Char.code c land 0xC0 <> 0x80 then
                               incr chars)
                           value;
                         !chars)
                        > 4000 ->
                     invalid id
                       "goal objective must be at most 4000 characters"
                 | _ -> (
                     (* [goals] max_goal_token_budget (unit
                        round 10): cap + default, malformed
                        maximum fails closed instead of
                        dropping the cap *)
                     match
                       Goal_budget_wiring.max_of_config
                         (user_config_json ctx)
                     with
                     | Error message -> invalid id message
                     | Ok maximum -> (
                     match
                       if
                         Goal_budget_wiring.validation_applies
                           ~objective_present:(objective <> None)
                           ~budget_update_present:
                             (budget_update <> None)
                       then
                         Goal_budget_wiring.validate_budget
                           ~maximum budget_value
                       else Ok ()
                     with
                     | Error message -> invalid id message
                     | Ok () -> (
                         let existing = thread.Store.goal in
                         match (objective, existing) with
                         | None, None ->
                             invalid id
                               (Queue_goal_wiring.no_goal_error
                                  thread.Store.id)
                         | _ ->
                             let now = Store.now_seconds () in
                             let goal : Store.goal =
                               {
                                 objective =
                                   (match objective with
                                    | Some value -> value
                                    | None -> (
                                        match existing with
                                        | Some goal -> goal.objective
                                        | None -> ""));
                                 status =
                                   (match
                                      input.Queue_goal_wiring
                                      .goal_status
                                    with
                                    | Some status -> status
                                    | None -> (
                                        match existing with
                                        | Some goal -> goal.status
                                        | None -> "active"));
                                 token_budget =
                                   Goal_budget_wiring
                                   .resolved_budget ~maximum
                                     ~existing_goal:(existing <> None)
                                     ~existing_budget:
                                       (match existing with
                                        | Some goal ->
                                            goal.token_budget
                                        | None -> None)
                                     ~budget_update;
                                 tokens_used =
                                   (match existing with
                                    | Some goal -> goal.tokens_used
                                    | None -> 0);
                                 time_used_seconds =
                                   (match existing with
                                   | Some goal ->
                                       goal.time_used_seconds
                                   | None -> 0);
                                 created_at =
                                   (match existing with
                                    | Some goal -> goal.created_at
                                    | None -> now);
                                 updated_at = now;
                               }
                             in
                             thread.Store.goal <- Some goal;
                             if thread.Store.preview = "" then
                               thread.Store.preview <- goal.objective;
                             ignore
                               (Store.persist_thread
                                  ~codex_home:ctx.codex_home
                                  ~cli_version:ctx.cli_version
                                  ~originator:
                                    (Option.value ctx.originator
                                       ~default:"codex_cli_rs")
                                  thread);
                             Store.append_goal_rollout thread goal;
                             ok id
                               (J.Object
                                  [
                                    ( "goal",
                                      Store.goal_json thread.Store.id
                                        goal );
                                  ])
                             @ ctx.notify "thread/goal/updated"
                                 (J.Object
                                    [
                                      ( "threadId",
                                        J.String thread.Store.id );
                                      ( "goal",
                                        Store.goal_json thread.Store.id
                                          goal );
                                    ])))))))))
  | "thread/goal/get" -> (
      (* strict decode (deepening88): threadId required String
         before load, as goal/clear already decoded; a
         wrong-typed id is not "missing field".  Feature::Goals
         gate after decode, before id parse/load (unit
         round 9), so the raw id is checked here instead of
         inside with_thread. *)
      match Queue_goal_wiring.required_string params "threadId" with
      | Error message -> invalid id message
      | Ok thread_id -> (
          match
            Feature_gate_wiring.goal_gate_error
              ~goals_enabled:(feature_enabled ctx "goals")
              "thread/goal/get"
          with
          | Some message -> invalid id message
          | None -> (
              match thread_id_parse_error thread_id with
              | Some message -> invalid id message
              | None ->
      with_thread ctx id params (fun thread ->
          if thread.Store.ephemeral then
            invalid id (ephemeral_goal_error thread)
          else
          ok id
            (J.Object
               [
                 ( "goal",
                   match thread.Store.goal with
                   | Some goal -> Store.goal_json thread.Store.id goal
                   | None -> J.Null );
               ])))))
  | "thread/goal/clear" -> (
      match Queue_goal_wiring.goal_clear_of_params params with
      | Error message -> invalid id message
      | Ok thread_id -> (
          (* thread_goal_clear_inner: Feature::Goals gate after
             decode, before parse_thread_id (unit round 9) *)
          match
            Feature_gate_wiring.goal_gate_error
              ~goals_enabled:(feature_enabled ctx "goals")
              "thread/goal/clear"
          with
          | Some message -> invalid id message
          | None -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
          match Store.find ctx.store thread_id with
          | None ->
              invalid id
                (Printf.sprintf "thread not found: %s"
                   (normalized_thread_id thread_id))
          | Some thread ->
              (* GoalAccess::Mutate (unit round 13): direct-input
                 gate before the ephemeral check; goal get is
                 Read and stays ungated *)
              if direct_input_blocked thread then
                invalid id Native_wiring.direct_input_subagent_error
              else if thread.Store.ephemeral then
                invalid id (ephemeral_goal_error thread)
              else
                let cleared = thread.Store.goal <> None in
                thread.Store.goal <- None;
                ok id (J.Object [ ("cleared", J.Bool cleared) ])
                @
                if cleared then
                  ctx.notify "thread/goal/cleared"
                    (J.Object
                       [ ("threadId", J.String thread.Store.id) ])
                else []))))
  | "thread/queue/add" | "thread/queue/list"
  | "thread/queue/update" | "thread/queue/delete"
  | "thread/queue/reorder" | "thread/queue/start" -> (
      (* thread_queue_processor (deepening78): strict decode
         per wire before require_thread (id parse, ephemeral
         gate, archived wording); add/update validate image
         URLs at decode, content gates after the lookup;
         QueuedSubmission {id, input, clientUserMessageId,
         responsesapiClientMetadata} wire; queue/changed
         after mutations. *)
      let queue_changed thread =
        ctx.notify "thread/queue/changed"
          (J.Object [ ("threadId", J.String thread.Store.id) ])
      in
      let normalize_input input =
        match input with
        | J.Array items ->
            J.Array
              (List.map
                 (fun item ->
                   match item with
                   | J.Object fields
                     when J.string_field "type" item = Some "text"
                          && List.assoc_opt "text_elements" fields
                             = None ->
                       J.Object
                         (fields @ [ ("text_elements", J.Array []) ])
                   | other -> other)
                 items)
        | other -> other
      in
      let submission_json (q : Store.queued) =
        J.Object
          [
            ("id", J.String q.Store.queue_id);
            ("input", q.Store.input);
            ( "clientUserMessageId",
              J.String q.Store.client_user_message_id );
            ( "responsesapiClientMetadata",
              match q.Store.responsesapi_client_metadata with
              | None -> J.Null
              | Some entries ->
                  J.Object
                    (List.map
                       (fun (key, value) -> (key, J.String value))
                       entries) );
          ]
      in
      let decoded_thread_id =
        match wire with
        | "thread/queue/add" -> (
            match Queue_goal_wiring.queue_add_of_params params with
            | Ok input -> Ok input.Queue_goal_wiring.add_thread_id
            | Error message -> Error message)
        | "thread/queue/list" -> (
            match Queue_goal_wiring.queue_list_of_params params with
            | Ok input -> Ok input.Queue_goal_wiring.list_thread_id
            | Error message -> Error message)
        | "thread/queue/update" -> (
            match Queue_goal_wiring.queue_update_of_params params with
            | Ok input -> Ok input.Queue_goal_wiring.update_thread_id
            | Error message -> Error message)
        | "thread/queue/delete" -> (
            match Queue_goal_wiring.queue_delete_of_params params with
            | Ok (thread_id, _) -> Ok thread_id
            | Error message -> Error message)
        | "thread/queue/reorder" -> (
            match Queue_goal_wiring.queue_reorder_of_params params with
            | Ok (thread_id, _) -> Ok thread_id
            | Error message -> Error message)
        | _ -> (
            match Queue_goal_wiring.queue_start_of_params params with
            | Ok (thread_id, _) -> Ok thread_id
            | Error message -> Error message)
      in
      match decoded_thread_id with
      | Error message -> invalid id message
      | Ok thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match Store.find ctx.store thread_id with
              | None ->
                  invalid id
                    (Printf.sprintf "thread not found: %s" thread_id)
              | Some thread when thread.Store.ephemeral ->
                  invalid id (ephemeral_queue_error thread)
              | Some thread when thread.Store.archived ->
                  invalid id
                    (Printf.sprintf
                       "session %s is archived. Run `codex unarchive %s` to unarchive it first."
                       thread_id thread_id)
              | Some thread
                when (wire = "thread/queue/add"
                     || wire = "thread/queue/update"
                     || wire = "thread/queue/start")
                     && Direct_input_gate_wiring.queue_gate_error
                          ~loaded:thread.Store.loaded
                          ~subagent_thread_spawn:
                            thread.Store.subagent_thread_spawn
                          ~multi_agent_version:
                            thread.Store.multi_agent_version
                        <> None ->
                  (* thread_queue_processor (unit round 13):
                     add/update/start gate after require_thread
                     (ephemeral/archived first); list/delete/
                     reorder ungated; unloaded spawned
                     sub-agent wording *)
                  invalid id
                    (Option.value
                       (Direct_input_gate_wiring.queue_gate_error
                          ~loaded:thread.Store.loaded
                          ~subagent_thread_spawn:
                            thread.Store.subagent_thread_spawn
                          ~multi_agent_version:
                            thread.Store.multi_agent_version)
                       ~default:"")
              | Some thread -> (
                  match wire with
                  | "thread/queue/add" -> (
                      match
                        Queue_goal_wiring.queue_add_of_params params
                      with
                      | Error message -> invalid id message
                      | Ok input -> (
                          match
                            Queue_goal_wiring.validate_queue_content
                              ~item_count:
                                input.Queue_goal_wiring.add_item_count
                              ~text_chars:
                                input.Queue_goal_wiring.add_text_chars
                          with
                          | Error message -> invalid id message
                          | Ok () ->
                              let item : Store.queued =
                                {
                                  queue_id =
                                    Store.fresh_id ctx.store "queue";
                                  input =
                                    normalize_input
                                      input.Queue_goal_wiring.add_input;
                                  client_user_message_id =
                                    input.Queue_goal_wiring
                                    .add_client_user_message_id;
                                  responsesapi_client_metadata =
                                    input.Queue_goal_wiring
                                    .add_metadata;
                                  position =
                                    List.length thread.Store.queue;
                                }
                              in
                              thread.Store.queue <-
                                thread.Store.queue @ [ item ];
                              let response =
                                ok id
                                  (J.Object
                                     [
                                       ( "queuedSubmission",
                                         submission_json item );
                                     ])
                                @ queue_changed thread
                              in
                              (* queue/add on an idle thread
                                 auto-dequeues and starts a turn *)
                              if
                                thread.Store.active_turn_id = None
                                && ctx.start_queued_turn <> None
                              then begin
                                thread.Store.queue <-
                                  List.filter
                                    (fun (q : Store.queued) ->
                                      q.Store.queue_id
                                      <> item.Store.queue_id)
                                    thread.Store.queue;
                                response @ queue_changed thread
                                @ (match ctx.start_queued_turn with
                                  | Some run ->
                                      snd
                                        (run thread item.Store.input
                                           item.Store
                                           .client_user_message_id)
                                  | None -> [])
                              end
                              else response))
                  | "thread/queue/list" -> (
                      match
                        Queue_goal_wiring.queue_list_of_params params
                      with
                      | Error message -> invalid id message
                      | Ok input -> (
                          (* cursor.parse::<usize>() with the
                             ParseIntError display (unit round
                             15): empty/overflow keep their own
                             wording, hex/underscore/"-0"
                             reject instead of paging *)
                          let offset =
                            List_cursor_wiring.queue_offset
                              input.Queue_goal_wiring.list_cursor
                          in
                          match offset with
                          | Error message -> invalid id message
                          | Ok offset ->
                              let limit =
                                List_cursor_wiring.queue_limit
                                  input.Queue_goal_wiring.list_limit
                              in
                              let items =
                                List.filteri
                                  (fun i _ -> i >= offset)
                                  thread.Store.queue
                              in
                              let page_items, next_cursor =
                                if List.length items > limit then
                                  ( List.filteri
                                      (fun i _ -> i < limit)
                                      items,
                                    Some
                                      (string_of_int (offset + limit))
                                  )
                                else (items, None)
                              in
                              ok id
                                (J.Object
                                   [
                                     ( "data",
                                       J.Array
                                         (List.map submission_json
                                            page_items) );
                                     ( "nextCursor",
                                       J.opt_string next_cursor );
                                   ])))
                  | "thread/queue/update" -> (
                      match
                        Queue_goal_wiring.queue_update_of_params
                          params
                      with
                      | Error message -> invalid id message
                      | Ok input -> (
                          match
                            Queue_goal_wiring.validate_queue_content
                              ~item_count:
                                input.Queue_goal_wiring
                                .update_item_count
                              ~text_chars:
                                input.Queue_goal_wiring
                                .update_text_chars
                          with
                          | Error message -> invalid id message
                          | Ok () -> (
                              let qid =
                                input.Queue_goal_wiring
                                .update_queued_submission_id
                              in
                              match
                                List.find_opt
                                  (fun (q : Store.queued) ->
                                    q.Store.queue_id = qid)
                                  thread.Store.queue
                              with
                              | None ->
                                  invalid id
                                    (Printf.sprintf
                                       "queued submission not found: %s"
                                       qid)
                              | Some previous ->
                                  let item =
                                    {
                                      previous with
                                      Store.input =
                                        normalize_input
                                          input.Queue_goal_wiring
                                          .update_input;
                                      responsesapi_client_metadata =
                                        Queue_goal_wiring
                                        .merged_queue_metadata
                                          ~previous:
                                            previous.Store
                                            .responsesapi_client_metadata
                                          input.Queue_goal_wiring
                                          .update_metadata;
                                    }
                                  in
                                  thread.Store.queue <-
                                    List.map
                                      (fun (q : Store.queued) ->
                                        if q.Store.queue_id = qid then
                                          item
                                        else q)
                                      thread.Store.queue;
                                  ok id
                                    (J.Object
                                       [
                                         ( "queuedSubmission",
                                           submission_json item );
                                       ])
                                  @ queue_changed thread)))
                  | "thread/queue/delete" -> (
                      match
                        Queue_goal_wiring.queue_delete_of_params
                          params
                      with
                      | Error message -> invalid id message
                      | Ok (_, qid) ->
                          let deleted =
                            List.exists
                              (fun (q : Store.queued) ->
                                q.Store.queue_id = qid)
                              thread.Store.queue
                          in
                          thread.Store.queue <-
                            List.filter
                              (fun (q : Store.queued) ->
                                q.Store.queue_id <> qid)
                              thread.Store.queue;
                          ok id
                            (J.Object
                               [ ("deleted", J.Bool deleted) ])
                          @ if deleted then queue_changed thread
                            else [])
                  | "thread/queue/reorder" -> (
                      match
                        Queue_goal_wiring.queue_reorder_of_params
                          params
                      with
                      | Error message -> invalid id message
                      | Ok (_, ids) -> (
                          match
                            Queue_goal_wiring.validate_queue_reorder
                              ~current_ids:
                                (List.map
                                   (fun (q : Store.queued) ->
                                     q.Store.queue_id)
                                   thread.Store.queue)
                              ~requested_ids:ids
                          with
                          | Error message -> invalid id message
                          | Ok () ->
                              let ordered =
                                List.filter_map
                                  (fun qid ->
                                    List.find_opt
                                      (fun (q : Store.queued) ->
                                        q.Store.queue_id = qid)
                                      thread.Store.queue)
                                  ids
                              in
                              thread.Store.queue <- ordered;
                              List.iteri
                                (fun i (q : Store.queued) ->
                                  q.Store.position <- i)
                                thread.Store.queue;
                              empty id @ queue_changed thread))
                  | _ (* thread/queue/start *) -> (
                      match
                        Queue_goal_wiring.queue_start_of_params
                          params
                      with
                      | Error message -> invalid id message
                      | Ok (_, selected) -> (
                          match
                            Queue_goal_wiring.queue_start_selection
                              ~current_ids:
                                (List.map
                                   (fun (q : Store.queued) ->
                                     q.Store.queue_id)
                                   thread.Store.queue)
                              selected
                          with
                          | Error message -> invalid id message
                          | Ok qid -> (
                              match
                                List.find_opt
                                  (fun (q : Store.queued) ->
                                    q.Store.queue_id = qid)
                                  thread.Store.queue
                              with
                              | None ->
                                  invalid id
                                    (Printf.sprintf
                                       "queued submission not found: %s"
                                       qid)
                              | Some item ->
                                  thread.Store.queue <-
                                    List.filter
                                      (fun (q : Store.queued) ->
                                        q.Store.queue_id <> qid)
                                      thread.Store.queue;
                                  (match ctx.start_queued_turn with
                                   | Some run ->
                                       let turn_json, messages =
                                         run thread item.Store.input
                                           item.Store
                                           .client_user_message_id
                                       in
                                       ok id
                                         (J.Object
                                            [ ("turn", turn_json) ])
                                       @ queue_changed thread
                                       @ messages
                                   | None ->
                                       let turn =
                                         Store.start_turn ctx.store
                                           thread item.Store.input
                                       in
                                       ok id
                                         (J.Object
                                            [
                                              ( "turn",
                                                Store.turn_json
                                                  ~view:Store.Not_loaded
                                                  ~started_at_override:
                                                    None turn );
                                            ])
                                       @ queue_changed thread
                                       @ ctx.notify
                                           "thread/status/changed"
                                           (J.Object
                                              [
                                                ( "threadId",
                                                  J.String
                                                    thread.Store.id );
                                                ( "status",
                                                  Store
                                                  .thread_status_json
                                                    thread );
                                              ])
                                       @ ctx.notify "turn/started"
                                           (J.Object
                                              [
                                                ( "threadId",
                                                  J.String
                                                    thread.Store.id );
                                                ( "turn",
                                                  Store.turn_json
                                                    ~view:
                                                      Store.Not_loaded
                                                    turn );
                                              ])))))))))
  | "thread/metadata/update" -> (
      (* thread_metadata_update_response_inner order: id parse,
         project existence, at-least-one-field (explicit nulls
         are absent Options), gitInfo patch validation, then the
         store update; response is the stored projection (turns
         not hydrated, canAcceptDirectInput null) *)
      let present name =
        match J.find name params with
        | Some J.Null | None -> None
        | some -> some
      in
      let git_info = present "gitInfo" in
      let project_id = present "projectId" in
      let daybreak = present "daybreakEnabled" in
      match str_field params "threadId" with
      | None -> invalid id "missing field `threadId`"
      | Some thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match project_id with
              | Some (J.String pid)
                when pid <> ""
                     && not
                          (Hashtbl.mem ctx.store.Store.projects pid)
                ->
                  invalid id
                    (Printf.sprintf "project not found: %s" pid)
              | _ ->
                  if
                    git_info = None && project_id = None
                    && daybreak = None
                  then
                    invalid id
                      "thread metadata update must include at least one field"
                  else
                    let git_field name =
                      match git_info with
                      | Some (J.Object fields) -> (
                          match List.assoc_opt name fields with
                          | None -> Git_origin_wiring.Absent
                          | Some J.Null -> Git_origin_wiring.Clear
                          | Some (J.String value) ->
                              Git_origin_wiring.Value value
                          | Some _ -> Git_origin_wiring.Absent)
                      | _ -> Git_origin_wiring.Absent
                    in
                    (* unit round 25: gitInfo at-least-one,
                       originUrl normalize+sanitize (rejects
                       malformed/helper-command origins and
                       strips credentials, only ssh git@
                       preserved), then sha, then branch --
                       all before the store lookup/mutation,
                       so a rejected origin moves nothing. *)
                    let git_patch =
                      match git_info with
                      | None ->
                          Ok
                            {
                              Git_origin_wiring.sha = None;
                              branch = None;
                              origin_url = None;
                            }
                      | Some _ ->
                          Git_origin_wiring.validate_git_info
                            ~sha:(git_field "sha")
                            ~branch:(git_field "branch")
                            ~origin_url:(git_field "originUrl")
                    in
                    match git_patch with
                    | Error message -> invalid id message
                    | Ok patch ->
                        let json_of_patch = function
                          | None -> None
                          | Some None -> Some J.Null
                          | Some (Some value) -> Some (J.String value)
                        in
                        let sha = json_of_patch patch.Git_origin_wiring.sha in
                        let branch =
                          json_of_patch patch.Git_origin_wiring.branch
                        in
                        let origin_url =
                          json_of_patch
                            patch.Git_origin_wiring.origin_url
                        in
                        with_thread ctx id params (fun thread ->
                              if thread.Store.ephemeral then
                                invalid id
                                  (Printf.sprintf
                                     "ephemeral thread does not \
                                      support metadata updates: %s"
                                     thread.Store.id)
                              else begin
                              (match git_info with
                              | Some _ ->
                                  let current =
                                    match thread.Store.git_info with
                                    | J.Object fields -> fields
                                    | _ ->
                                        [
                                          ("sha", J.Null);
                                          ("branch", J.Null);
                                          ("originUrl", J.Null);
                                        ]
                                  in
                                  let set fields key = function
                                    | None -> fields
                                    | Some value ->
                                        List.map
                                          (fun (k, v) ->
                                            if k = key then (k, value)
                                            else (k, v))
                                          fields
                                  in
                                  let updated =
                                    set
                                      (set
                                         (set current "sha" sha)
                                         "branch" branch)
                                      "originUrl" origin_url
                                  in
                                  thread.Store.git_info <-
                                    (if
                                       List.for_all
                                         (fun (_, v) -> v = J.Null)
                                         updated
                                     then J.Null
                                     else J.Object updated)
                              | None -> ());
                              (match daybreak with
                               | Some (J.Bool enabled) ->
                                   thread.Store.daybreak_enabled <-
                                     Some enabled
                               | _ -> ());
                              (* projectId tri-state
                                 (deepening70): absent/null
                                 preserves, "" clears, a
                                 non-empty id assigns; a
                                 change broadcasts
                                 thread/project/updated after
                                 the response. *)
                              let assignment =
                                Project_wiring.assignment_of_param
                                  (match project_id with
                                   | Some (J.String pid) -> Some pid
                                   | _ -> None)
                              in
                              let previous_project_id =
                                thread.Store.project_id
                              in
                              let next_project_id =
                                Project_wiring.apply_assignment
                                  previous_project_id assignment
                              in
                              thread.Store.project_id <-
                                next_project_id;
                              ok id
                                (J.Object
                                   [
                                     ( "thread",
                                       Store.thread_json
                                         ~cli_version:ctx.cli_version
                                         ~include_turns:false
                                         ~stored:true thread );
                                   ])
                              @
                              if
                                assignment
                                <> Project_wiring.Preserve_project
                                && next_project_id
                                   <> previous_project_id
                              then
                                ctx.notify "thread/project/updated"
                                  (J.Object
                                     [
                                       ( "threadId",
                                         J.String thread.Store.id );
                                       ( "projectId",
                                         J.opt_string next_project_id );
                                     ])
                              else []
                              end))))
  | "thread/metadata/list" -> (
      (* thread_metadata_list (deepening73): required
         threadId, optional turnId/cursor strings, limit
         Option<u32> defaulting/capped at 128; response
         {data, nextCursor, unavailableTurnIds}.  Turn
         metadata records stay behind the store; visible
         turns without records report unavailable. *)
      match
        ( Content_wiring.required_string params "threadId",
          Content_wiring.optional_string params "turnId",
          Content_wiring.optional_string params "cursor",
          Content_wiring.optional_u32 params "limit" )
      with
      | Error message, _, _, _ | _, Error message, _, _
      | _, _, Error message, _ | _, _, _, Error message ->
          invalid id message
      | Ok thread_id, Ok turn_id, Ok _cursor, Ok limit -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              let normalized =
                Option.value
                  (Catalog_list_wiring.normalize_thread_id thread_id)
                  ~default:thread_id
              in
              match Store.find ctx.store normalized with
              | None ->
                  invalid id
                    (Printf.sprintf "no rollout found for thread id %s"
                       normalized)
              | Some thread ->
                  let _limit = Content_wiring.metadata_limit limit in
                  let unavailable =
                    thread.Store.turns
                    |> List.filter (fun (turn : Store.turn) ->
                           match turn_id with
                           | None -> true
                           | Some wanted -> turn.Store.id = wanted)
                    |> List.map (fun (turn : Store.turn) ->
                           J.String turn.Store.id)
                  in
                  ok id
                    (J.Object
                       [
                         ("data", J.Array []);
                         ("nextCursor", J.Null);
                         ( "unavailableTurnIds",
                           J.Array unavailable );
                       ]))))
  | "thread/attachment/add" -> thread_attachment_add ctx id params
  | "thread/attachment/list" -> thread_attachment_list ctx id params
  | "thread/attachmentOwner/list" ->
      thread_attachment_owner_list ctx id params
  | "thread/attachment/remove" -> thread_attachment_remove ctx id params
  | "thread/section/move" -> (
      (* thread_section_move validation order: id parse,
         sectionId empty, beforeThreadId requires section,
         before id parse, then the core move (ephemeral /
         missing wording, section/changed after response) *)
      match str_field params "threadId" with
      | None -> invalid id "missing field `threadId`"
      | Some thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              let section_id = str_field params "sectionId" in
              let before_id = str_field params "beforeThreadId" in
              match section_id with
              | Some section
                when Codex_appserver_unit_name_trim_value_semantics
                     .is_blank section ->
                  invalid id "sectionId must not be empty"
              | None when before_id <> None ->
                  invalid id
                    "beforeThreadId requires a non-null sectionId"
              | _ -> (
                  match
                    Option.bind before_id thread_id_parse_error
                  with
                  | Some message ->
                      invalid id
                        (String.concat ""
                           [
                             "invalid before thread id: ";
                             String.sub message
                               (String.length "invalid thread id: ")
                               (String.length message
                               - String.length "invalid thread id: ");
                           ])
                  | None -> (
                      match Store.find ctx.store thread_id with
                      | None ->
                          invalid id
                            (Printf.sprintf "thread not found: %s"
                               thread_id)
                      | Some thread when thread.Store.ephemeral ->
                          invalid id
                            (Printf.sprintf
                               "ephemeral thread does not support section moves: %s"
                               thread_id)
                      | Some _
                        when (match section_id with
                              | Some sid ->
                                  sid
                                  <> "01984de2-8f74-7c91-a3b2-5c5e937cf318"
                                  && not
                                       (Hashtbl.mem
                                          ctx.store.Store.sections sid)
                              | None -> false) ->
                          invalid id
                            (Printf.sprintf "section %s does not exist"
                               (Option.value section_id ~default:""))
                      | Some _
                        when (match (section_id, before_id) with
                              | Some sid, Some before ->
                                  let before_section =
                                    match
                                      Store.find ctx.store before
                                    with
                                    | Some before_thread ->
                                        before_thread.Store.section_id
                                    | None -> None
                                  in
                                  (match
                                     Section_wiring
                                     .before_thread_decision
                                       ~thread_id ~section_id:sid
                                       ~before_thread_id:(Some before)
                                       ~before_section_id:
                                         before_section
                                   with
                                  | Error _ -> true
                                  | Ok () -> false)
                              | _ -> false) ->
                          let sid =
                            Option.value section_id ~default:""
                          in
                          let before =
                            Option.value before_id ~default:""
                          in
                          let before_section =
                            match Store.find ctx.store before with
                            | Some before_thread ->
                                before_thread.Store.section_id
                            | None -> None
                          in
                          (match
                             Section_wiring.before_thread_decision
                               ~thread_id ~section_id:sid
                               ~before_thread_id:(Some before)
                               ~before_section_id:before_section
                           with
                          | Error message -> invalid id message
                          | Ok () -> empty id)
                      | Some thread ->
                          thread.Store.section_id <- section_id;
                          thread.Store.section_appearance <-
                            (match section_id with
                            | Some sid -> (
                                match
                                  Hashtbl.find_opt
                                    ctx.store.Store.sections sid
                                with
                                | Some section ->
                                    section.Store.section_appearance
                                | None -> None)
                            | None -> None);
                          thread.Store.section_name <-
                            (match section_id with
                            | Some
                                "01984de2-8f74-7c91-a3b2-5c5e937cf318" ->
                                Some "Pinned"
                            | Some sid -> (
                                match
                                  Hashtbl.find_opt
                                    ctx.store.Store.sections sid
                                with
                                | Some section ->
                                    Some section.Store.section_name
                                | None -> None)
                            | None -> None);
                          empty id
                          @ ctx.notify "thread/section/changed"
                              (J.Object
                                 [
                                   ( "threadId",
                                     J.String thread.Store.id );
                                   ( "sectionId",
                                     J.opt_string section_id );
                                 ]))))))
  | "thread/settings/update" -> (
      (* thread_settings_update_inner: load (id parse, then
         not-found), permissions/sandboxPolicy conflict, no
         notification for an empty override set, otherwise
         the full ThreadSettings snapshot after the response *)
      match str_field params "threadId" with
      | None -> invalid id "missing field `threadId`"
      | Some thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match Store.find ctx.store thread_id with
              | None ->
                  invalid id
                    (Printf.sprintf "thread not found: %s" thread_id)
              | Some thread when direct_input_blocked thread ->
                  (* thread_settings_update_inner (unit round
                     13): direct-input gate after load, before
                     cwd/environment resolution *)
                  invalid id
                    Native_wiring.direct_input_subagent_error
              | Some thread ->
                  let present name =
                    match J.find name params with
                    | Some J.Null | None -> None
                    | some -> some
                  in
                  if
                    (* resolve_turn_environment_requests runs
                       before build_thread_settings_overrides
                       (round 5): relative environment cwd/root
                       and unknown/duplicate ids reject instead
                       of being stored *)
                    Resume_decode_wiring.environments_gate_error
                      ~known:(fun environment_id ->
                        environment_id = "local"
                        || Hashtbl.mem ctx.environments environment_id)
                      params
                    <> None
                  then
                    invalid id
                      (Option.value
                         (Resume_decode_wiring.environments_gate_error
                            ~known:(fun environment_id ->
                              environment_id = "local"
                              || Hashtbl.mem ctx.environments
                                   environment_id)
                            params)
                         ~default:"")
                  else if
                    present "permissions" <> None
                    && present "sandboxPolicy" <> None
                  then
                    invalid id
                      "`permissions` cannot be combined with `sandboxPolicy`"
                  else if
                    (* SandboxPolicy::try_to_core (round 6):
                       relative writableRoots reject before any
                       mutation instead of landing as a grant
                       under the previous settings *)
                    Settings_value_wiring.sandbox_policy_gate_error
                      params
                    <> None
                  then
                    invalid id
                      (Option.value
                         (Settings_value_wiring
                          .sandbox_policy_gate_error params)
                         ~default:"")
                  else if
                    match str_field params "permissions" with
                    | Some profile -> (
                        match
                          Store.resolve_permission_profile
                            (user_config_json ctx) profile
                        with
                        | Error _ -> true
                        | Ok _ -> false)
                    | None -> false
                  then
                    invalid id
                      (match str_field params "permissions" with
                      | Some profile -> (
                          match
                            Store.resolve_permission_profile
                              (user_config_json ctx) profile
                          with
                          | Error message ->
                              "failed to load configuration: "
                              ^ message
                          | Ok _ -> "")
                      | None -> "")
                  else
                    let override_fields =
                      [
                        "disabledPluginIds"; "cwd"; "environments";
                        "approvalPolicy"; "approvalsReviewer";
                        "sandboxPolicy"; "permissions"; "model";
                        "serviceTier"; "effort"; "summary";
                        "collaborationMode"; "personality";
                      ]
                    in
                    let service_tier_cleared =
                      J.find "serviceTier" params = Some J.Null
                    in
                    let has_overrides =
                      service_tier_cleared
                      || List.exists
                           (fun name -> present name <> None)
                           override_fields
                    in
                    if not has_overrides then empty id
                    else begin
                      (* disabledPluginIds saved list (unit round
                         23): present replaces (empty clears),
                         absent/null preserves, shared with the
                         turn/start sticky arm *)
                      thread.Store.disabled_plugin_ids <-
                        Disabled_plugins_wiring.apply_patch
                          ~current:thread.Store.disabled_plugin_ids
                          params;
                      (match str_field params "model" with
                      | Some model -> thread.Store.model <- Some model
                      | None -> ());
                      (match present "approvalPolicy" with
                      | Some policy ->
                          thread.Store.approval_policy <- policy
                      | None -> ());
                      (match str_field params "approvalsReviewer" with
                      | Some reviewer ->
                          thread.Store.approvals_reviewer <- reviewer
                      | None -> ());
                      (match
                         Settings_value_wiring.sandbox_policy_core
                           params
                       with
                      | Ok (Some policy) ->
                          thread.Store.sandbox_policy <- policy;
                          thread.Store.active_permission_profile <-
                            J.Null
                      | _ -> ());
                      let resolved_cwd =
                        Settings_value_wiring.resolve_cwd_of_params
                          ~current_dir:(Sys.getcwd ())
                          ~home:(Sys.getenv_opt "HOME") params
                      in
                      (match resolved_cwd with
                      | Some cwd -> thread.Store.cwd <- cwd
                      | None -> ());
                      (* explicit environments resolve (roots
                         default/dedupe); a cwd-only update
                         selects the default environments for
                         the resolved directory (round 6) *)
                      let resolved_environments =
                        match
                          Settings_value_wiring.resolved_environments
                            params
                        with
                        | Some _ as resolved -> resolved
                        | None -> (
                            match resolved_cwd with
                            | Some cwd ->
                                Some
                                  (Settings_value_wiring
                                   .default_environments cwd)
                            | None -> None)
                      in
                      (match resolved_environments with
                      | Some selection ->
                          thread.Store.environment_selection <-
                            Some selection
                      | None -> ());
                      (match str_field params "permissions" with
                      | Some profile -> (
                          match
                            Store.resolve_permission_profile
                              (user_config_json ctx) profile
                          with
                          | Ok (sandbox, active) ->
                              thread.Store.sandbox_policy <- sandbox;
                              thread.Store.active_permission_profile <-
                                active
                          | Error _ -> ())
                      | None -> ());
                      (match str_field params "effort" with
                      | Some effort ->
                          thread.Store.reasoning_effort <- Some effort
                      | None -> ());
                      let previous =
                        match thread.Store.settings with
                        | Some (J.Object fields) -> fields
                        | _ -> []
                      in
                      let merged =
                        if service_tier_cleared then
                          ("serviceTier", J.String "default")
                          :: List.remove_assoc "serviceTier" previous
                        else previous
                      in
                      let merged =
                        List.fold_left
                          (fun fields name ->
                            let value =
                              match name with
                              | "cwd" ->
                                  Option.map
                                    (fun cwd -> J.String cwd)
                                    resolved_cwd
                              | "environments" ->
                                  resolved_environments
                              | "sandboxPolicy" -> (
                                  match
                                    Settings_value_wiring
                                    .sandbox_policy_core params
                                  with
                                  | Ok policy -> policy
                                  | Error _ -> None)
                              | _ -> present name
                            in
                            match value with
                            | None -> fields
                            | Some value ->
                                (name, value)
                                :: List.remove_assoc name fields)
                          merged override_fields
                      in
                      thread.Store.settings <- Some (J.Object merged);
                      let prev name =
                        List.assoc_opt name merged
                      in
                      let prev_or name fallback =
                        Option.value (prev name) ~default:fallback
                      in
                      let effort = prev_or "effort" J.Null in
                      let collaboration =
                        match prev "collaborationMode" with
                        | Some (J.Object _ as mode) -> mode
                        | _ ->
                            J.Object
                              [
                                ("mode", J.String "default");
                                ( "settings",
                                  J.Object
                                    [
                                      ( "developer_instructions",
                                        J.Null );
                                      ( "model",
                                        J.String
                                          (Option.value
                                             thread.Store.model
                                             ~default:"") );
                                      ("reasoning_effort", effort);
                                    ] );
                              ]
                      in
                      let active_profile =
                        thread.Store.active_permission_profile
                      in
                      let settings =
                        J.Object
                          [
                            ( "disabledPluginIds",
                              Disabled_plugins_wiring.to_json
                                thread.Store.disabled_plugin_ids );
                            ("cwd", J.String thread.Store.cwd);
                            ( "environments",
                              prev_or "environments" J.Null );
                            ( "approvalPolicy",
                              thread.Store.approval_policy );
                            ( "approvalsReviewer",
                              J.String
                                thread.Store.approvals_reviewer );
                            ( "sandboxPolicy",
                              thread.Store.sandbox_policy );
                            ( "activePermissionProfile",
                              active_profile );
                            ( "model",
                              J.String
                                (Option.value thread.Store.model
                                   ~default:"") );
                            ( "modelProvider",
                              J.String thread.Store.model_provider );
                            ( "serviceTier",
                              prev_or "serviceTier" J.Null );
                            ("effort", effort);
                            ("summary", prev_or "summary" J.Null);
                            ("collaborationMode", collaboration);
                            ( "multiAgentMode",
                              prev_or "multiAgentMode"
                                (J.String "explicitRequestOnly") );
                            ( "personality",
                              prev_or "personality" J.Null );
                          ]
                      in
                      empty id
                      @ ctx.notify "thread/settings/updated"
                          (J.Object
                             [
                               ("threadId", J.String thread.Store.id);
                               ("threadSettings", settings);
                             ])
                    end)))
  | "turn/settings/update" -> (
      (* turn_settings_update: deny-unknown-fields, load thread,
         resolve environments, step_model_switching gate for
         non-reviewer updates, outcome status mapping
         (applied/targetUnavailable; rejected is invalid-request).
         Null model/effort/summary preserve; null serviceTier
         clears.  Live step execution stays behind the outcome. *)
      let module S =
        Codex_appserver_thread_turn_settings_metadata_semantics
      in
      let fields =
        match params with
        | J.Object fields -> List.map fst fields
        | _ -> []
      in
      match S.turn_settings_unknown_field fields with
      | Some field -> invalid id (S.unknown_field_message field)
      | None -> (
          (* strict decode (deepening82) before the thread load:
             wrong-typed fields reject instead of preserving,
             malformed environments entries reject instead of
             dropping, [] clears instead of preserving *)
          match Turn_realtime_wiring.turn_settings_of_params params with
          | Error message -> invalid id message
          | Ok environments_opt -> (
          match str_field params "threadId" with
          | None -> invalid id "missing field `threadId`"
          | Some thread_id -> (
              (* load_thread (round 6): id parses first, then
                 normalized not-found, then environments
                 resolve -- relative cwd/root, oversize cwd
                 and duplicate/unknown ids reject instead of
                 targetUnavailable or applying *)
              match thread_id_parse_error thread_id with
              | Some message -> invalid id message
              | None -> (
              match Store.find ctx.store thread_id with
              | None ->
                  invalid id
                    (Printf.sprintf "thread not found: %s"
                       (normalized_thread_id thread_id))
              | Some thread when direct_input_blocked thread ->
                  (* turn_settings_update (unit round 13):
                     direct-input gate after load, before
                     environment resolution *)
                  invalid id
                    Native_wiring.direct_input_subagent_error
              | Some thread -> (
                  match
                    Resume_decode_wiring.environments_gate_error
                      ~known:(fun environment_id ->
                        environment_id = "local"
                        || Hashtbl.mem ctx.environments environment_id)
                      params
                  with
                  | Some message -> invalid id message
                  | None -> (
                  match str_field params "turnId" with
                  | None -> invalid id "missing field `turnId`"
                  | Some turn_id ->
                      let patch_of name =
                        match J.find name params with
                        | None -> S.Absent
                        | Some J.Null -> S.Null
                        | Some (J.String value) -> S.Value value
                        | Some _ -> S.Absent
                      in
                      let environments =
                        List.map
                          (fun
                            (env :
                              Turn_realtime_wiring.turn_environment)
                          ->
                            {
                              S.environment_id = env.environment_id;
                              cwd = env.cwd;
                              runtime_workspace_roots =
                                env.runtime_workspace_roots;
                            })
                          (Option.value environments_opt ~default:[])
                      in
                      let known_ids =
                        Hashtbl.fold
                          (fun key _ acc -> key :: acc)
                          ctx.environments [ "local" ]
                      in
                      match
                        S.resolve_environment_ids ~known_ids
                          environments
                      with
                      | Error message -> invalid id message
                      | Ok _ ->
                          let patch =
                            {
                              S.p_approvals_reviewer =
                                patch_of "approvalsReviewer";
                              p_environments =
                                (match environments_opt with
                                | None -> S.Absent
                                | Some _ -> S.Value environments);
                              p_model = patch_of "model";
                              p_effort = patch_of "effort";
                              p_summary = patch_of "summary";
                              p_service_tier = patch_of "serviceTier";
                            }
                          in
                          let config = user_config_json ctx in
                          let step_switching =
                            match J.find "features" config with
                            | Some features ->
                                J.bool_field "step_model_switching"
                                  features
                                = Some true
                            | None -> false
                          in
                          match
                            S.turn_settings_gate
                              ~step_model_switching_enabled:
                                step_switching patch
                          with
                          | Error message -> invalid id message
                          | Ok () ->
                              let target_active =
                                List.exists
                                  (fun (turn : Store.turn) ->
                                    turn.Store.id = turn_id
                                    && turn.Store.status
                                       = Store.In_progress)
                                  thread.Store.turns
                              in
                              let outcome =
                                S.turn_settings_outcome
                                  ~target_active ~admission:(Ok ())
                              in
                              (match outcome with
                              | S.Applied -> (
                                  match
                                    str_field params
                                      "approvalsReviewer"
                                  with
                                  | Some reviewer ->
                                      thread.Store.approvals_reviewer
                                        <- reviewer
                                  | None -> ())
                              | S.Target_unavailable
                              | S.Rejected _ -> ());
                              (match S.turn_settings_response outcome with
                              | Ok status ->
                                  ok id
                                    (J.Object
                                       [ ("status", J.String status) ])
                              | Error message -> invalid id message))))))))
  | "thread/memoryMode/set" -> (
      (* thread_memory_mode_set_response_inner: id parses first,
         then update_thread_metadata reports a missing rollout *)
      match str_field params "threadId" with
      | None -> invalid id "missing field `threadId`"
      | Some thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None ->
              with_thread_missing ctx id params
                (fun thread_id ->
                  Printf.sprintf "no rollout found for thread id %s"
                    thread_id)
                (fun thread ->
                  thread.Store.memory_mode <-
                    Option.value (str_field params "mode")
                      ~default:"enabled";
                  empty id)))
  | "thread/memory/read" ->
      (* thread_memory_read (deepening84): load the thread, then
         {summary} only when the MemoryTool feature and
         memories.use_memories are both on, from the resolved
         version directory, no fallback; missing/blank reads
         null.  Fresh-profile v2 selection stays behind the
         version decision. *)
      with_thread ctx id params (fun _thread ->
          let config = user_config_json ctx in
          let memory_tool_enabled =
            Capability_policy.effective_feature_enabled
              ~requirement:
                (explicit_feature_value
                   (requirement_feature_fields ctx) "memories")
              ~explicit_config:
                (explicit_feature_value
                   (explicit_feature_fields config) "memories")
              ~runtime_enablement:
                (Hashtbl.find_opt ctx.experimental "memories")
              ~default_enabled:false
          in
          let memories_config =
            match J.find "memories" config with
            | Some (J.Object _ as value) -> value
            | _ -> J.Object []
          in
          let use_memories =
            match J.find "use_memories" memories_config with
            | Some (J.Bool value) -> value
            | _ -> true
          in
          let directory =
            Unit_params_wiring.memory_directory_of_version
              (J.string_field "version" memories_config)
          in
          let file_contents =
            read_file_opt
              (Filename.concat
                 (Filename.concat ctx.codex_home directory)
                 "memory_summary.md")
          in
          ok id
            (Unit_params_wiring.memory_read_response
               (Unit_params_wiring.memory_summary
                  ~memory_tool_enabled ~use_memories
                  ~file_contents)))
  | "memory/status" -> (
      (* memory_status.rs (deepening63): minimum defaults to
         20 and must be 1..=4096 (invalid_params); fresh
         profiles without a v1 workspace are v2-ready,
         otherwise readiness needs the consolidated count at
         the threshold plus a valid v2 summary artifact.  The
         sqlite consolidated count stays behind the decision
         core (0 locally). *)
      match
        Review_feedback_wiring.memory_status_minimum_of_params params
      with
      | Error message -> invalid id message
      | Ok minimum_opt ->
      let minimum =
        Live_runtime.memory_status_minimum minimum_opt
      in
      match Live_runtime.memory_status_minimum_error minimum with
      | Some message -> invalid_params id message
      | None ->
          let has_v1_workspace =
            Sys.file_exists
              (Filename.concat ctx.codex_home
                 (Live_runtime.memory_directory Live_runtime.V1))
          in
          let summary =
            read_file_opt
              (Filename.concat
                 (Filename.concat ctx.codex_home
                    (Live_runtime.memory_directory Live_runtime.V2))
                 "memory_summary.md")
          in
          let ready =
            Live_runtime.memory_v2_ready ~has_v1_workspace
              ~consolidated:0 ~minimum ~summary
          in
          ok id
            (J.Object
               [
                 ("v2ConsolidatedThreads", J.int 0);
                 ("v2Ready", J.Bool ready);
               ]))
  | "memory/reset" ->
      List.iter
        (fun version ->
          let root =
            Filename.concat ctx.codex_home
              (Live_runtime.memory_directory version)
          in
          if Sys.file_exists root then clear_directory_contents root)
        [ Live_runtime.V1; Live_runtime.V2 ];
      empty id
  | "thread/environment/attach" -> (
      (* thread_environment_attach (deepening71): all four
         params fields decode first, then load_thread, then
         cwd syntax / 8 KiB cap / registered-id resolution,
         then the named turn must still be active. *)
      (* strict decode (deepening85): required strings +
         deny_unknown_fields, wrong type is not missing *)
      match Config_write_wiring.environment_attach_of_params params with
      | Error message -> invalid id message
      | Ok attach ->
          let turn_id = attach.Config_write_wiring.attach_turn_id in
          let environment_id =
            attach.Config_write_wiring.attach_environment_id
          in
          let cwd = attach.Config_write_wiring.attach_cwd in
          with_thread ctx id params (fun thread ->
              let known =
                Hashtbl.mem ctx.environments environment_id
              in
              match
                Env_wiring.validate_attach ~known ~environment_id
                  ~cwd
              with
              | Error message -> invalid id message
              | Ok () ->
                  if thread.Store.active_turn_id <> Some turn_id
                  then
                    invalid id
                      Env_wiring.attach_turn_inactive_error
                  else begin
                    thread.Store.cwd <- cwd;
                    empty id
                  end))
  | "thread/list" -> (
      (* strict decode first (deepening81): wrong-typed filters
         reject instead of widening the listing; the
         double-option sectionId/projectId null selects
         unsectioned/unassigned only *)
      match Lifecycle_wiring.list_of_params params with
      | Error message -> invalid id message
      | Ok (section_selector, project_selector) -> (
      (* unit round 24: thread_list_response_inner filter
         guards in upstream order (filter-id cap/parse,
         originators, projectId, includeAttached/searchTerm,
         relation conflicts/id parses) reject fail-closed
         instead of widening the page; ids are normalized
         for matching. *)
      match
        List_filter_wiring.validate
          ~project_exists:(fun pid ->
            Hashtbl.mem ctx.store.Store.projects pid)
          ~project_selector params
      with
      | Error (code, message) ->
          [ respond_error id (R.make_error code message) ]
      | Ok list_filters ->
      (* thread_list_response_inner: stored threads only (a
         fresh thread has no rollout until its first turn;
         ephemeral threads are never stored), then the
         modelProviders/sourceKinds/searchTerm/cwd/section/
         included/excluded/relation filters and the
         sortKey/sortDirection ordering (created_at desc
         default).  originators filtering is unsupported
         locally, verbatim. *)
      (* unit round 16: strict cursor decode (rollout
         parse_cursor / list_section_threads).  A malformed
         cursor rejects "invalid cursor: {cursor}" instead of
         silently paging from the top; section-position
         sorting without a concrete section filter rejects
         before its cursor is parsed. *)
      let list_sort_key =
        Option.value (str_field params "sortKey")
          ~default:"created_at"
      in
      let cursor_anchor =
        match
          Thread_list_cursor_wiring.section_sort_gate
            ~sort_key:list_sort_key
            ~section_id:section_selector
        with
        | Error _ as error -> error
        | Ok () ->
            Thread_list_cursor_wiring.parse_list_cursor
              ~sort_key:list_sort_key
              ~section_id:section_selector
              (str_field params "cursor")
      in
      if Result.is_error cursor_anchor then
        invalid id
          (match cursor_anchor with
           | Error message -> message
           | Ok _ -> "invalid cursor")
      else
      let archived = bool_field params "archived" = Some true in
      let string_list key =
        match J.find key params with
        | Some (J.Array items) ->
            Some
              (List.filter_map
                 (function J.String v -> Some v | _ -> None)
                 items)
        | _ -> None
      in
      let contains haystack needle =
        let h = String.lowercase_ascii haystack
        and n = String.lowercase_ascii needle in
        let lh = String.length h and ln = String.length n in
        let rec loop i =
          i + ln <= lh && (String.sub h i ln = n || loop (i + 1))
        in
        ln = 0 || loop 0
      in
      let threads =
        Store.list_threads ctx.store ~archived
        |> List.filter (fun thread ->
               (not thread.Store.ephemeral)
               && (archived
                  || str_field params "parentThreadId" <> None
                  || str_field params "ancestorThreadId" <> None
                  || section_selector <> None
                  || project_selector <> None
                  || list_filters.List_filter_wiring.included
                     <> None
                  || thread.Store.preview <> ""))
        |> List.filter (fun thread ->
               match string_list "modelProviders" with
               | None | Some [] -> true
               | Some providers ->
                   List.mem thread.Store.model_provider providers)
        |> List.filter (fun thread ->
               (* filters.rs compute_source_filters: default and
                  empty sourceKinds mean interactive sources
                  (cli/vscode); a parent/ancestor-scoped list
                  without sourceKinds is unfiltered; explicit
                  kinds match source_kind_matches (appServer =
                  mcp, subAgent = any subagent variant) *)
               let parent_scoped =
                 list_filters.List_filter_wiring.parent <> None
                 || list_filters.List_filter_wiring.ancestor
                    <> None
               in
               match string_list "sourceKinds" with
               | None | Some [] ->
                   parent_scoped
                   || List.mem (Store.source_kind_of thread)
                        [ "cli"; "vscode" ]
               | Some kinds ->
                   let kind = Store.source_kind_of thread in
                   List.mem kind kinds
                   || (List.mem "subAgent" kinds
                      && String.length kind > 8
                      && String.sub kind 0 8 = "subAgent"))
        |> List.filter (fun thread ->
               match str_field params "searchTerm" with
               | None -> true
               | Some term ->
                   let term = String.trim term in
                   term = ""
                   || contains thread.Store.preview term
                   || (match thread.Store.name with
                      | Some name -> contains name term
                      | None -> false))
        |> List.filter (fun thread ->
               match J.find "cwd" params with
               | Some (J.String cwd) -> thread.Store.cwd = cwd
               | Some (J.Array items) ->
                   List.exists
                     (function
                       | J.String cwd -> thread.Store.cwd = cwd
                       | _ -> false)
                     items
               | _ -> true)
        |> List.filter (fun thread ->
               match list_filters.List_filter_wiring.included with
               | None -> true
               | Some ids -> List.mem thread.Store.id ids)
        |> List.filter (fun thread ->
               not
                 (List.mem thread.Store.id
                    list_filters.List_filter_wiring.excluded))
        |> List.filter (fun thread ->
               match list_filters.List_filter_wiring.parent with
               | None -> true
               | Some parent ->
                   thread.Store.parent_thread_id = Some parent
                   || thread.Store.forked_from_id = Some parent)
        |> List.filter (fun (thread : Store.thread) ->
               match list_filters.List_filter_wiring.ancestor with
               | None -> true
               | Some ancestor ->
                   let rec is_descendant (current : Store.thread) depth
                       =
                     depth < 64
                     &&
                     match current.Store.parent_thread_id with
                     | Some parent ->
                         parent = ancestor
                         ||
                         (match Store.find ctx.store parent with
                         | Some parent_thread ->
                             is_descendant parent_thread (depth + 1)
                         | None -> false)
                     | None -> false
                   in
                   is_descendant thread 0)
        |> List.filter (fun (thread : Store.thread) ->
               match section_selector with
               | None -> true
               | Some None -> thread.Store.section_id = None
               | Some (Some section) ->
                   thread.Store.section_id = Some section)
        |> List.filter (fun (thread : Store.thread) ->
               match project_selector with
               | None -> true
               | Some None -> thread.Store.project_id = None
               | Some (Some project) ->
                   thread.Store.project_id = Some project)
      in
      let sort_key = list_sort_key in
      let ascending =
        match str_field params "sortDirection" with
        | Some "asc" -> true
        | Some "desc" -> false
        | _ -> sort_key = "section_position"
      in
      let key_of (thread : Store.thread) =
        match sort_key with
        | "updated_at" -> thread.Store.updated_at
        | "recency_at" -> thread.Store.recency_at
        | _ -> thread.Store.created_at
      in
      let threads =
        List.stable_sort
          (fun a b ->
            (* sort key, then thread id tie-break in the same
               direction (thread_list_*_tie_breaks_by_uuid) *)
            let cmp = compare (key_of a) (key_of b) in
            let cmp =
              if cmp <> 0 then cmp
              else compare a.Store.id b.Store.id
            in
            if ascending then cmp else -cmp)
          threads
      in
      (* cursor anchor: RFC3339/legacy timestamp with an
         optional thread-id tie-breaker (rollout parse_cursor),
         or "{position_millis}|{thread_id}" on the
         section-position arm; exclusive in sort order.  Page
         size defaults to 25 and clamps to [1, 100]
         (THREAD_LIST_DEFAULT/MAX_LIMIT;
         thread_list_enforces_max_limit). *)
      let anchor =
        match cursor_anchor with
        | Ok (Some anchor) ->
            Some
              ( anchor.Thread_list_cursor_wiring.anchor_ms,
                anchor.Thread_list_cursor_wiring.anchor_id )
        | _ -> None
      in
      let threads =
        match anchor with
        | None -> threads
        | Some (anchor_ms, anchor_id) ->
            List.filter
              (fun thread ->
                let ms = key_of thread * 1000 in
                if ascending then
                  ms > anchor_ms
                  ||
                  match anchor_id with
                  | Some anchor_id ->
                      ms = anchor_ms
                      && thread.Store.id > anchor_id
                  | None -> false
                else
                  ms < anchor_ms
                  ||
                  match anchor_id with
                  | Some anchor_id ->
                      ms = anchor_ms
                      && thread.Store.id < anchor_id
                  | None -> false)
              threads
      in
      let limit =
        match int_field params "limit" with
        | Some n -> max 1 (min 100 n)
        | None -> 25
      in
      let threads, next =
        if List.length threads > limit then
          let rec take n = function
            | [] -> []
            | x :: xs ->
                if n <= 0 then [] else x :: take (n - 1) xs
          in
          let page_threads = take limit threads in
          let last = List.nth page_threads (limit - 1) in
          ( page_threads,
            Some
              (if sort_key = "section_position" then
                 Thread_list_cursor_wiring.encode_section_cursor
                   ~anchor_ms:(key_of last * 1000)
                   ~anchor_id:last.Store.id
               else
                 Thread_list_cursor_wiring.encode_cursor
                   ~anchor_ms:(key_of last * 1000)
                   ~anchor_id:(Some last.Store.id)) )
        else (threads, None)
      in
      (* backwardsCursor anchors the first row: RFC3339 millis
         of its recency timestamp offset by 1ms against the sort
         direction (thread_backwards_cursor_for_sort_key, desc
         default); readStates carries each row's receipt *)
      let backwards_cursor =
        match threads with
        | [] -> J.Null
        | first :: _ ->
            let ms = (first.Store.recency_at * 1000) - 1 in
            let epoch = ms / 1000 and millis = ms mod 1000 in
            let y, mo, d, hh, mm, ss = Store.civil_of_epoch epoch in
            J.String
              (Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ" y
                 mo d hh mm ss millis)
      in
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 (List.map
                    (Store.thread_json ~cli_version:ctx.cli_version
                       ~include_turns:false ~stored:true)
                    threads) );
             ( "readStates",
               J.Object
                 (List.map
                    (fun thread ->
                      (thread.Store.id, Store.read_state_json thread))
                    threads) );
             ("nextCursor", J.opt_string next);
             ("backwardsCursor", backwards_cursor);
           ])))
  | "thread/loaded/list" -> (
      (* thread_loaded_list (deepening73): sorted loaded ids,
         exclusive cursor pagination, nextCursor is the last
         returned id while more remain; cursor/limit decode
         (Option<String>/Option<u32>, limit clamped at
         least 1) and a non-UUID cursor rejects
         "invalid cursor: {cursor}" -- but an empty loaded
         set short-circuits before the cursor parse. *)
      match
        ( Content_wiring.optional_string params "cursor",
          Content_wiring.optional_u32 params "limit" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok cursor, Ok limit -> (
          let ids =
            Store.list_threads ctx.store ~archived:false
            |> List.filter (fun t -> t.Store.loaded)
            |> List.map (fun t -> t.Store.id)
            |> List.sort String.compare
          in
          match cursor with
          | Some cursor
            when ids <> []
                 && Option.is_none
                      (Catalog_list_wiring.normalize_thread_id
                         cursor) ->
              invalid id
                (Printf.sprintf "invalid cursor: %s" cursor)
          | _ ->
              let cursor =
                Option.map
                  (fun cursor ->
                    Option.value
                      (Catalog_list_wiring.normalize_thread_id
                         cursor)
                      ~default:cursor)
                  cursor
              in
              let limit =
                Option.map (fun value -> max 1 value) limit
              in
              let page, next =
                Codex_appserver_runtime_surface_decision_semantics
                .loaded_list_page ~ids ~cursor ~limit
              in
              ok id
                (J.Object
                   [
                     ( "data",
                       J.Array
                         (List.map (fun id -> J.String id) page) );
                     ("nextCursor", J.opt_string next);
                   ])))
  | "thread/read" ->
      with_thread_missing ctx id params
        (fun thread_id ->
          Printf.sprintf "thread not loaded: %s" thread_id)
        (fun thread ->
          let include_turns =
            bool_field params "includeTurns" = Some true
          in
          if include_turns && thread.Store.ephemeral then
            invalid id "ephemeral threads do not support includeTurns"
          else if
            include_turns
            && (thread.Store.list_turns_unsupported
               || (match thread.Store.rollout_path with
                  | Some path -> not (Sys.file_exists path)
                  | None -> true))
          then begin
            (* load_live_thread_view: includeTurns on a loaded
               paginated thread persist_thread()s first (the
               session_meta materializes), then the paginated
               full-turns load fails list_turns unsupported
               until a turn row exists; the persisted state
               flips later resume/turns-list to the same
               -32601 (oracle probe, entry 656) *)
            if
              thread.Store.loaded
              && thread.Store.history_mode = "paginated"
              && not thread.Store.list_turns_unsupported
            then begin
              ignore
                (Store.persist_thread ~codex_home:ctx.codex_home
                   ~cli_version:ctx.cli_version
                   ~originator:
                     (Option.value ctx.originator
                        ~default:"codex_cli_rs")
                   thread);
              thread.Store.list_turns_unsupported <- true
            end;
            if
              thread.Store.history_mode <> "paginated"
              && not thread.Store.list_turns_unsupported
            then
              (* legacy history load (thread_read_history_load_error):
                 unmaterialized is invalid-request wording, not the
                 paginated list_turns unsupported operation;
                 upstream thread_read_include_turns_rejects_
                 unmaterialized_loaded_thread + oracle probe *)
              invalid id
                (Printf.sprintf
                   "thread %s is not materialized yet; \
                    includeTurns is unavailable before first user \
                    message"
                   thread.Store.id)
            else
              [
                respond_error id
                  (R.method_not_found
                     "list_turns is not supported yet");
              ]
          end
          else
          (if include_turns && thread.Store.history_mode = "paginated"
           then
             ctx.notify "deprecationNotice"
               (J.Object
                  [
                    ( "summary",
                      J.String
                        "Full-history hydration is deprecated for \
                         paginated threads; omit `includeTurns` or \
                         set it to `false`, then page with \
                         `thread/turns/list` and `thread/items/list`." );
                    ("details", J.Null);
                  ])
           else [])
          @ ok id
              (J.Object
                 [
                   ( "thread",
                     Store.thread_json ~cli_version:ctx.cli_version
                       ~include_turns thread );
                   ("readState", Store.read_state_json thread);
                 ]))
  | "thread/readState/update" ->
      with_thread ctx id params (fun thread ->
          (* thread_read_state_update: a stale expectedRevision
             conflicts (-32600 "read state changed", data
             {reason: readStateConflict, readState: current})
             and changes neither marker nor revision *)
          match str_field params "expectedRevision" with
          | Some expected
            when expected <> thread.Store.read_revision ->
              [
                respond_error id
                  {
                    (R.invalid_request "read state changed") with
                    R.data =
                      Some
                        (J.Object
                           [
                             ( "reason",
                               J.String "readStateConflict" );
                             ( "readState",
                               Store.read_state_json thread );
                           ]);
                  };
              ]
          | _ ->
          let operation =
            match J.find "operation" params with
            | Some op -> J.string_field "type" op
            | None -> None
          in
          (match operation with
          | Some "read" -> thread.Store.read_first_unread <- None
          | Some "unread" ->
              thread.Store.read_first_unread <-
                Some (J.Object [ ("type", J.String "threadStart") ])
          | _ -> ());
          thread.Store.read_revision <- Store.uuid_v7 ();
          ok id
            (J.Object [ ("readState", Store.read_state_json thread) ])
          @ ctx.notify "thread/readState/changed"
              (J.Object
                 [
                   ("threadId", J.String thread.Store.id);
                   ("readState", Store.read_state_json thread);
                 ]))
  | "thread/turns/list" ->
      (* load_thread_turns_list_history: a missing thread is
         "thread not loaded"; a loaded unmaterialized thread
         fails history load with the not-materialized wording
         (invalid request, not the list_turns unsupported
         operation thread/read includeTurns surfaces) *)
      with_thread_missing ctx id params
        (fun thread_id ->
          Printf.sprintf "thread not loaded: %s" thread_id)
        (fun thread ->
          if thread.Store.ephemeral then
            invalid id
              "ephemeral threads do not support thread/turns/list"
          else if thread.Store.list_turns_unsupported then
            (* persisted by read includeTurns but no turn rows
               yet: the store list_turns operation itself is
               unsupported, not the not-materialized gate
               (entry 656) *)
            [
              respond_error id
                (R.method_not_found
                   "list_turns is not supported yet");
            ]
          else if
            match thread.Store.rollout_path with
            | Some path -> not (Sys.file_exists path)
            | None -> true
          then
            invalid id
              (Printf.sprintf
                 "thread %s is not materialized yet; \
                  thread/turns/list is unavailable before first \
                  user message"
                 thread.Store.id)
          else
          let view =
            match str_field params "itemsView" with
            | Some "full" -> Store.Full
            | Some "notLoaded" -> Store.Not_loaded
            | _ -> Store.Summary
          in
          match
            Store.turns_page thread
              ~cursor:(str_field params "cursor")
              ~limit:(int_field params "limit")
              ~sort_direction:(str_field params "sortDirection")
          with
          | Error message -> invalid id message
          | Ok (turns, next_cursor, backwards_cursor) ->
              ok id
                (J.Object
                   [
                     ( "data",
                       J.Array
                         (List.map (Store.turn_json ~view) turns) );
                     ("itemsRevision", J.Null);
                     ("nextCursor", J.opt_string next_cursor);
                     ( "backwardsCursor",
                       J.opt_string backwards_cursor );
                   ]))
  | "thread/items/list" -> (
      (* thread_items_list: anchor requires turnId (invalid
         params -32602 upstream), id parse, paginated-store
         validate (missing/ephemeral/legacy/unmaterialized ->
         -32601 unsupported, archived included), then the
         items page algebra in the store *)
      let cursor =
        match J.find "cursor" params with
        | Some (J.String opaque) -> Some (`Opaque opaque)
        | Some (J.Object _ as anchor)
          when J.string_field "type" anchor = Some "item" -> (
            match J.string_field "itemId" anchor with
            | Some item_id -> Some (`Anchor item_id)
            | None -> None)
        | _ -> None
      in
      let anchor_without_turn =
        match cursor with
        | Some (`Anchor _) -> (
            match str_field params "turnId" with
            | None | Some "" -> true
            | Some _ -> false)
        | _ -> false
      in
      if anchor_without_turn then
        [
          respond_error id
            (R.invalid_params
               "turnId is required when cursor is an item anchor");
        ]
      else
        match str_field params "threadId" with
        | None -> invalid id "missing field `threadId`"
        | Some thread_id -> (
            match thread_id_parse_error thread_id with
            | Some message -> invalid id message
            | None -> (
                match Store.find ctx.store thread_id with
                | Some thread
                  when (not thread.Store.ephemeral)
                       && thread.Store.history_mode = "paginated"
                       && (match thread.Store.rollout_path with
                          | Some path -> Sys.file_exists path
                          | None -> false) -> (
                    match
                      Store.items_page thread
                        ~turn_id:(str_field params "turnId") ~cursor
                        ~limit:(int_field params "limit")
                        ~sort_direction:
                          (str_field params "sortDirection")
                    with
                    | Error message -> invalid id message
                    | Ok (page, next_cursor, backwards_cursor) ->
                        ok id
                          (J.Object
                             [
                               ( "data",
                                 J.Array
                                   (List.map
                                      (fun ((turn : Store.turn), item) ->
                                        J.Object
                                          [
                                            ( "turnId",
                                              J.String
                                                turn.Store.id );
                                            ("item", item);
                                            ("startedAtMs", J.Null);
                                            ( "completedAtMs",
                                              J.Null );
                                          ])
                                      page) );
                               ( "nextCursor",
                                 J.opt_string next_cursor );
                               ( "backwardsCursor",
                                 J.opt_string backwards_cursor );
                             ]))
                | _ ->
                    [
                      respond_error id
                        (R.method_not_found
                           "thread/items/list is not supported \
                            yet");
                    ])))
  | "thread/items/read" -> (
      (* thread_items_read (deepening73): itemIds 1..=100
         checked before the ThreadId parse, required
         threadId/turnId/itemIds, deferImages bool-default,
         deferOutput object; {data: [ThreadItemEntry]} in
         canonical stored order, unknown thread rejects
         "no rollout found for thread id {id}". *)
      match
        ( Content_wiring.required_string params "threadId",
          Content_wiring.required_string params "turnId",
          Content_wiring.required_strings params "itemIds",
          Content_wiring.bool_default params "deferImages",
          Content_wiring.defer_output params )
      with
      | Error message, _, _, _, _ | _, Error message, _, _, _
      | _, _, Error message, _, _ | _, _, _, Error message, _
      | _, _, _, _, Error message ->
          invalid id message
      | Ok thread_id, Ok turn_id, Ok item_ids, Ok _defer_images,
        Ok _defer_output -> (
          match Content_wiring.item_ids_error item_ids with
          | Some message -> invalid id message
          | None -> (
              match thread_id_parse_error thread_id with
              | Some message -> invalid id message
              | None -> (
                  let normalized =
                    Option.value
                      (Catalog_list_wiring.normalize_thread_id
                         thread_id)
                      ~default:thread_id
                  in
                  match Store.find ctx.store normalized with
                  | None ->
                      invalid id
                        (Printf.sprintf
                           "no rollout found for thread id %s"
                           normalized)
                  | Some thread ->
                      let entries =
                        List.concat_map
                          (fun (turn : Store.turn) ->
                            if turn.Store.id <> turn_id then []
                            else
                              List.filter_map
                                (fun item ->
                                  match J.string_field "id" item with
                                  | Some item_id
                                    when List.mem item_id item_ids
                                    ->
                                      Some
                                        (J.Object
                                           [
                                             ( "turnId",
                                               J.String turn.Store.id );
                                             ("item", item);
                                             ( "startedAtMs",
                                               J.Null );
                                             ( "completedAtMs",
                                               J.Null );
                                           ])
                                  | _ -> None)
                                turn.Store.items)
                          thread.Store.turns
                      in
                      ok id
                        (J.Object
                           [ ("data", J.Array entries) ])))))
  | "thread/images/read" -> (
      (* thread_image_read (deepening73): required
         threadId/turnId/itemId/index (u32), optional
         sourceKey; {url} / {result} or
         "image is unavailable". *)
      match
        ( Content_wiring.required_string params "threadId",
          Content_wiring.required_string params "turnId",
          Content_wiring.required_string params "itemId",
          Content_wiring.required_u32 params "index",
          Content_wiring.optional_string params "sourceKey" )
      with
      | Error message, _, _, _, _ | _, Error message, _, _, _
      | _, _, Error message, _, _ | _, _, _, Error message, _
      | _, _, _, _, Error message ->
          invalid id message
      | Ok thread_id, Ok turn_id, Ok item_id, Ok index, Ok source_key
        -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              let normalized =
                Option.value
                  (Catalog_list_wiring.normalize_thread_id thread_id)
                  ~default:thread_id
              in
              match Store.find ctx.store normalized with
              | None ->
                  invalid id
                    (Printf.sprintf
                       "no rollout found for thread id %s" normalized)
              | Some thread -> (
                  let item =
                    List.find_map
                      (fun (turn : Store.turn) ->
                        if turn.Store.id <> turn_id then None
                        else
                          List.find_opt
                            (fun item ->
                              J.string_field "id" item
                              = Some item_id)
                            turn.Store.items)
                      thread.Store.turns
                  in
                  match
                    Option.bind item (fun item ->
                        Content_wiring.image_payload item ~index
                          ~source_key)
                  with
                  | Some (`Url url) ->
                      ok id (J.Object [ ("url", J.String url) ])
                  | Some (`Result result) ->
                      ok id
                        (J.Object [ ("result", J.String result) ])
                  | None -> invalid id "image is unavailable"))))
  | "thread/search" | "thread/search/stream" -> (
      (* thread_search_response_inner (deepening63+83): strict
         decode of every ThreadSearchParams field first, then
         trimmed non-empty searchTerm, streaming 65_536-byte
         cap (invalid_params), cursor anchor parse, page size
         clamp 1..=100 default 25, sortKey/sortDirection,
         sourceKinds filter (absent/empty = interactive
         sources), attached threads hidden unless
         includeAttachedThreads.  Partial delivery, ripgrep
         and account-scoped history stay behind the decision
         core. *)
      let streaming = wire = "thread/search/stream" in
      match Search_auth_wiring.search_of_params params with
      | Error message -> invalid id message
      | Ok search -> (
          match
            Live_runtime.search_term_error ~streaming
              search.Search_auth_wiring.search_term
          with
          | Some (-32602, message) -> invalid_params id message
          | Some (_, message) -> invalid id message
          | None -> (
              let anchor =
                match search.Search_auth_wiring.cursor with
                | None -> Ok None
                | Some token -> (
                    match Search_auth_wiring.parse_cursor token with
                    | Some anchor -> Ok (Some anchor)
                    | None ->
                        Error
                          (Search_auth_wiring.cursor_error token))
              in
              match anchor with
              | Error message ->
                  (* store InvalidRequest maps to invalid_params
                     only on the streaming delivery upstream *)
                  if streaming then invalid_params id message
                  else invalid id message
              | Ok anchor ->
                  let query =
                    String.lowercase_ascii
                      (String.trim
                         search.Search_auth_wiring.search_term)
                  in
                  let sort_ts (thread : Store.thread) =
                    match search.Search_auth_wiring.sort_key with
                    | "updated_at" -> thread.Store.updated_at
                    | "recency_at" -> thread.Store.recency_at
                    | _ -> thread.Store.created_at
                  in
                  let sorted : Store.thread list =
                    Store.list_threads ctx.store
                      ~archived:search.Search_auth_wiring.archived
                    |> List.filter (fun thread ->
                           (search
                              .Search_auth_wiring
                               .include_attached_threads
                           || thread.Store.parent_thread_id = None)
                           && Search_auth_wiring
                              .search_source_allowed
                                search.Search_auth_wiring
                                  .source_kinds
                                (Store.source_kind_of thread)
                           &&
                           let hay =
                             String.lowercase_ascii
                               (thread.Store.preview
                               ^ " "
                               ^ Option.value thread.Store.name
                                   ~default:"")
                           in
                           let rec contains i =
                             i + String.length query
                             <= String.length hay
                             && (String.sub hay i
                                   (String.length query)
                                 = query
                                || contains (i + 1))
                           in
                           contains 0)
                    |> List.filter (fun thread ->
                           match anchor with
                           | None -> true
                           | Some anchor ->
                               Search_auth_wiring.after_cursor
                                 ~direction:
                                   search.Search_auth_wiring
                                     .sort_direction
                                 anchor
                                 ( Int64.mul
                                     (Int64.of_int (sort_ts thread))
                                     1000L,
                                   thread.Store.id ))
                    |> List.sort
                         (fun (a : Store.thread) (b : Store.thread) ->
                           let by_ts =
                             compare (sort_ts a) (sort_ts b)
                           in
                           let by_row =
                             if by_ts <> 0 then by_ts
                             else
                               String.compare a.Store.id b.Store.id
                           in
                           if
                             search.Search_auth_wiring
                               .sort_direction
                             = "asc"
                           then by_row
                           else -by_row)
                  in
                  let limit =
                    Search_auth_wiring.search_page_size
                      search.Search_auth_wiring.limit
                  in
                  let rec take n = function
                    | [] -> []
                    | _ when n <= 0 -> []
                    | x :: xs -> x :: take (n - 1) xs
                  in
                  let matches = take limit sorted in
                  let rfc3339_ms ms =
                    let seconds = ms / 1000 in
                    let y, mo, d, hh, mm, ss =
                      Store.civil_of_epoch seconds
                    in
                    Printf.sprintf
                      "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ" y mo d hh
                      mm ss (ms mod 1000)
                  in
                  let next_cursor =
                    if List.length sorted > List.length matches then
                      match List.rev matches with
                      | last :: _ ->
                          J.String
                            (rfc3339_ms (sort_ts last * 1000)
                            ^ "|" ^ last.Store.id)
                      | [] -> J.Null
                    else J.Null
                  in
                  (* ThreadSearchResult { thread, snippet } rows *)
                  ok id
                    (J.Object
                       [
                         ( "data",
                           J.Array
                             (List.map
                                (fun thread ->
                                  J.Object
                                    [
                                      ( "thread",
                                        Store.thread_json
                                          ~cli_version:
                                            ctx.cli_version
                                          ~include_turns:false thread );
                                      ( "snippet",
                                        J.String thread.Store.preview );
                                    ])
                                matches) );
                         ("nextCursor", next_cursor);
                         ( "backwardsCursor",
                           match matches with
                           | [] -> J.Null
                           | first :: _ ->
                               let ms =
                                 (sort_ts first * 1000)
                                 + if
                                     search.Search_auth_wiring
                                       .sort_direction
                                     = "asc"
                                   then 1
                                   else -1
                               in
                               J.String (rfc3339_ms ms) );
                       ]))))
  | "thread/search/cancel" | "thread/search/stream/cancel" -> (
      (* ThreadSearchCancelParams (deepening73): requestId is
         a required RequestId (string or i64); cancelling an
         unknown search stays an empty success. *)
      match Content_wiring.search_cancel_request_id params with
      | Error message -> invalid id message
      | Ok () -> empty id)
  | "thread/searchOccurrences" -> (
      (* thread_search_occurrences (deepening73): required
         threadId/searchTerm, ThreadId parse, blank term
         rejects, limit Option<u32> clamped 1..=250 default
         50, unknown thread "no rollout found for thread
         id {id}"; visible-message occurrences in
         chronological order with UTF-16 match ranges. *)
      match
        ( Content_wiring.required_string params "threadId",
          Content_wiring.required_string params "searchTerm",
          Content_wiring.optional_string params "cursor",
          Content_wiring.optional_u32 params "limit" )
      with
      | Error message, _, _, _ | _, Error message, _, _
      | _, _, Error message, _ | _, _, _, Error message ->
          invalid id message
      | Ok thread_id, Ok search_term, Ok cursor, Ok limit -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match Content_wiring.occurrences_term_error search_term with
              | Some message -> invalid id message
              | None -> (
                  let normalized =
                    Option.value
                      (Catalog_list_wiring.normalize_thread_id
                         thread_id)
                      ~default:thread_id
                  in
                  match Store.find ctx.store normalized with
                  | None ->
                      invalid id
                        (Printf.sprintf
                           "no rollout found for thread id %s"
                           normalized)
                  | Some thread -> (
                      let rows =
                        List.concat_map
                          (fun (turn : Store.turn) ->
                            List.map
                              (fun item -> (turn.Store.id, item))
                              turn.Store.items)
                          thread.Store.turns
                      in
                      match
                        Content_wiring.occurrences_page rows
                          ~search_term ~cursor ~limit
                      with
                      | Error message -> invalid id message
                      | Ok (page, next_cursor) ->
                          let turn_cursor turn_id =
                            let indexed =
                              List.mapi
                                (fun index (turn : Store.turn) ->
                                  (index, turn))
                                thread.Store.turns
                            in
                            match
                              List.find_opt
                                (fun (_, (turn : Store.turn)) ->
                                  turn.Store.id = turn_id)
                                indexed
                            with
                            | Some (index, turn) ->
                                Store.history_cursor_json
                                  ~thread_id:thread.Store.id
                                  ~ordinal:
                                    (Store.turn_anchor_ordinal index
                                       turn)
                                  ~include_anchor:true
                                  ~scope:"turns"
                            | None -> turn_id
                          in
                          ok id
                            (J.Object
                               [
                                 ( "data",
                                   J.Array
                                     (List.map
                                        (fun occurrence ->
                                          J.Object
                                            [
                                              ( "turnId",
                                                J.String
                                                  occurrence
                                                    .Content_wiring
                                                     .turn_id );
                                              ( "itemId",
                                                J.String
                                                  occurrence
                                                    .Content_wiring
                                                     .item_id );
                                              ( "snippet",
                                                J.String
                                                  occurrence
                                                    .Content_wiring
                                                     .snippet );
                                              ( "snippetMatchRange",
                                                J.Object
                                                  [
                                                    ( "start",
                                                      J.int
                                                        occurrence
                                                          .Content_wiring
                                                           .match_start
                                                    );
                                                    ( "end",
                                                      J.int
                                                        occurrence
                                                          .Content_wiring
                                                           .match_end
                                                    );
                                                  ] );
                                              ( "turnCursor",
                                                J.String
                                                  (turn_cursor
                                                     occurrence
                                                       .Content_wiring
                                                        .turn_id) );
                                            ])
                                        page) );
                                 ( "nextCursor",
                                   J.opt_string next_cursor );
                               ]))))))
  | "thread/inject_items" -> (
      (* thread_inject_items (deepening73, round 8): required
         threadId/items array, load first, then every item
         decodes as a response item (collect) and remote
         image URLs reject across message and function/
         custom tool output arms; direct-input gate outside
         agent mail. *)
      match
        ( Content_wiring.required_string params "threadId",
          J.find "items" params )
      with
      | Error message, _ -> invalid id message
      | Ok _, None -> invalid id "missing field `items`"
      | Ok _, Some (J.Array items) ->
          with_thread ctx id params (fun thread ->
              match Remote_image_wiring.injected_items_error items with
              | Some message -> invalid id message
              | None ->
                  if direct_input_blocked thread then
                    invalid id
                      Native_wiring.direct_input_subagent_error
                  else begin
                    (match Store.active_turn thread with
                    | Some turn ->
                        turn.Store.items <-
                          turn.Store.items @ items
                    | None -> ());
                    empty id
                  end)
      | Ok _, Some _ ->
          invalid id
            (Content_wiring.type_error "items" "a sequence"))
  | "thread/compact/start" -> (
      (* thread_compact_start_inner: load_thread parses the id
         first (malformed -> invalid_request "invalid thread id:
         ...") before the store lookup ("thread not found: {id}").
         Compaction state machine (deep round): concurrent starts
         join the in-flight compaction; core summarization is the
         integrator hook, completion surfaces thread/compacted.
         Strict decode (deepening82): a wrong-typed threadId is
         not a missing one. *)
      match Turn_realtime_wiring.compact_of_params params with
      | Error message -> invalid id message
      | Ok () -> (
      match str_field params "threadId" with
      | Some thread_id -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None ->
              with_thread ctx id params (fun thread ->
                  (* thread_compact_start_inner (unit round 13):
                     direct-input gate after load, before the
                     provider check / Op::Compact submit *)
                  if direct_input_blocked thread then
                    invalid id
                      Native_wiring.direct_input_subagent_error
                  else
                  let module Sem = Permissions_history.Processors_semantics in
                  let state =
                    Option.value
                      (Hashtbl.find_opt ctx.compaction_states thread.Store.id)
                      ~default:Sem.Compaction_idle
                  in
                  let turn =
                    Store.start_turn ctx.store thread ~kind:"compact"
                      (J.Array [])
                  in
                  let state, _turn_id, _started =
                    Sem.compaction_start state ~turn_id:turn.Store.id
                  in
                  let state =
                    Sem.compaction_finish state ~success:true ~error:None
                  in
                  Hashtbl.replace ctx.compaction_states thread.Store.id state;
                  Store.finish_turn thread turn Store.Completed;
                  let method_, payload =
                    Sem.compacted_notification ~thread_id:thread.Store.id
                  in
                  ctx.notify method_ payload @ empty id))
      | None -> invalid id "missing field `threadId`"))
  | "thread/shellCommand" -> (
      (* thread_shell_command (deepening73, unit round
         33): decode the buffered raw params map or seq
         form (params_obj would collapse a seq to {}),
         Unicode trim + empty rejection before the
         timeout conversion, negative timeoutMs
         invalid_params (-32602), then load +
         direct-input gate; the trimmed command runs on
         the local host. *)
      match Shell_command_wiring.decode raw_params with
      | Error message -> invalid id message
      | Ok decoded -> (
          match Shell_command_wiring.admit decoded with
          | Error (-32602, message) -> invalid_params id message
          | Error (_, message) -> invalid id message
          | Ok command ->
              with_thread ctx id
                (J.Object
                   [ ("threadId", J.String decoded.thread_id) ])
                (fun thread ->
                  if direct_input_blocked thread then
                    invalid id
                      Native_wiring.direct_input_subagent_error
                  else begin
                    ignore
                      (run_capture [ "/bin/sh"; "-c"; command ]
                         ctx.cwd
                         (Command_process_wiring.merged_environment
                            []));
                    empty id
                  end)))
  | "thread/approveGuardianDeniedAction" -> (
      (* thread_approve_guardian_denied_action_inner: decode the
         GuardianAssessmentEvent first, then load the thread,
         then the direct-input gate (deepening66 wiring).
         Strict decode (deepening82): threadId and event are
         required fields before the event body decode. *)
      match Turn_realtime_wiring.approve_guardian_of_params params with
      | Error message -> invalid id message
      | Ok () -> (
      let event =
        Option.value (J.find "event" params) ~default:J.Null
      in
      match guardian_event_error event with
      | Some message ->
          invalid id ("invalid Guardian denial event: " ^ message)
      | None ->
          with_thread ctx id params (fun thread ->
              if direct_input_blocked thread then
                invalid id Native_wiring.direct_input_subagent_error
              else empty id)))
  | "thread/backgroundTerminals/list" -> (
      (* thread_background_terminals_list (deepening73):
         load_thread first (missing -> "thread not found:
         {id}"), then cursor i32 parse ("invalid cursor:
         {err}") and limit Option<u32> clamped at least 1
         over the paginated {data, nextCursor}. *)
      match
        ( Config_write_wiring.background_terminals_thread_of_params
            params,
          Content_wiring.optional_u32 params "limit",
          Content_wiring.optional_string params "cursor" )
      with
      | Error message, _, _ | _, Error message, _
      | _, _, Error message -> invalid id message
      | Ok _thread_id, Ok _limit, Ok _cursor ->
          with_thread ctx id params (fun _ ->
              match Content_wiring.background_cursor params with
              | Error message -> invalid id message
              | Ok _cursor ->
                  ok id
                    (J.Object
                       [
                         ("data", J.Array []);
                         ("nextCursor", J.Null);
                       ])))
  | "thread/backgroundTerminals/clean" -> (
      (* strict decode (deepening76): threadId required String
         before load; wrong type is not "missing field". *)
      match
        Review_feedback_wiring.background_clean_thread_of_params params
      with
      | Error message -> invalid id message
      | Ok _thread_id ->
          with_thread ctx id params (fun _ -> empty id))
  | "thread/backgroundTerminals/terminate" -> (
      (* thread_background_terminals_terminate_inner: processId
         parses as i32 before load_thread; response {terminated}.
         Strict decode (deepening82): threadId/processId are
         required strings before the i32 parse. *)
      match
        Turn_realtime_wiring.background_terminate_of_params params
      with
      | Error message -> invalid id message
      | Ok process_id -> (
      let parse_i32 text =
        let digits =
          if
            String.length text > 0
            && (text.[0] = '-' || text.[0] = '+')
          then String.sub text 1 (String.length text - 1)
          else text
        in
        if digits = "" then Error "cannot parse integer from empty string"
        else if
          not
            (String.for_all
               (fun c -> c >= '0' && c <= '9')
               digits)
        then Error "invalid digit found in string"
        else
          match Int64.of_string_opt text with
          | Some value
            when value >= -2147483648L && value <= 2147483647L ->
              Ok value
          | _ -> Error "number too large to fit in target type"
      in
      match parse_i32 process_id with
      | Error message ->
          invalid id
            (Printf.sprintf
               "invalid background terminal process id: %s" message)
      | Ok _ ->
          with_thread ctx id params (fun _ ->
              ok id (J.Object [ ("terminated", J.Bool false) ]))))
  | "thread/revert" -> (
      (* strict decode (deepening76): threadId + beforeTurnId
         required Strings decode before load and before the
         ephemeral/paginated guards. *)
      match Review_feedback_wiring.revert_before_turn_of_params params with
      | Error message -> invalid id message
      | Ok before_turn_id ->
      with_thread ctx id params (fun thread ->
          (* thread_revert_response: ephemeral + paginated guards,
             shutdown drain (status notLoaded), receipt retire
             when firstUnread lies in the reverted suffix, store
             truncation before beforeTurnId, reload (status idle);
             response carries itemsBackwardsCursor;
             direct-input gate after load, before the
             ephemeral/paginated guards (unit round 13) *)
          if direct_input_blocked thread then
            invalid id Native_wiring.direct_input_subagent_error
          else if thread.Store.ephemeral then
            invalid id
              "ephemeral threads do not support thread/revert"
          else if thread.Store.history_mode <> "paginated" then
            invalid id
              "thread/revert only supports paginated threads"
          else (
                let rec split acc = function
                  | [] -> None
                  | (turn : Store.turn) :: rest ->
                      if turn.Store.id = before_turn_id then
                        Some (List.rev acc, turn :: rest)
                      else split (turn :: acc) rest
                in
                match split [] thread.Store.turns with
                | None ->
                    (* reload still happens upstream: status
                       notLoaded then idle around the error *)
                    thread.Store.loaded <- false;
                    let not_loaded =
                      ctx.notify "thread/status/changed"
                        (J.Object
                           [
                             ("threadId", J.String thread.Store.id);
                             ( "status",
                               Store.thread_status_json thread );
                           ])
                    in
                    thread.Store.loaded <- true;
                    not_loaded
                    @ ctx.notify "thread/status/changed"
                        (J.Object
                           [
                             ("threadId", J.String thread.Store.id);
                             ( "status",
                               Store.thread_status_json thread );
                           ])
                    @ invalid id
                        (Printf.sprintf "turn not found: %s"
                           before_turn_id)
                | Some (kept, reverted) ->
                    thread.Store.loaded <- false;
                    let not_loaded =
                      ctx.notify "thread/status/changed"
                        (J.Object
                           [
                             ("threadId", J.String thread.Store.id);
                             ( "status",
                               Store.thread_status_json thread );
                           ])
                    in
                    thread.Store.turns <- kept;
                    thread.Store.persisted_turns <-
                      min thread.Store.persisted_turns
                        (List.length kept);
                    let receipt_retired =
                      match thread.Store.read_first_unread with
                      | Some unread -> (
                          match J.string_field "turnId" unread with
                          | Some unread_turn
                            when List.exists
                                   (fun (turn : Store.turn) ->
                                     turn.Store.id = unread_turn)
                                   reverted ->
                              thread.Store.read_first_unread <- None;
                              thread.Store.read_revision <-
                                Store.uuid_v7 ();
                              true
                          | _ -> false)
                      | None -> false
                    in
                    (* rollout-file truncation rides the rollout
                       core-lines cluster (entry 595) *)
                    thread.Store.loaded <- true;
                    not_loaded
                    @ (if receipt_retired then
                         ctx.notify "thread/readState/changed"
                           (J.Object
                              [
                                ( "threadId",
                                  J.String thread.Store.id );
                                ( "readState",
                                  Store.read_state_json thread );
                              ])
                       else [])
                    @ ctx.notify "thread/status/changed"
                        (J.Object
                           [
                             ("threadId", J.String thread.Store.id);
                             ( "status",
                               Store.thread_status_json thread );
                           ])
                    @ ok id
                        (J.Object
                           [
                             ("thread", thread_json ctx thread);
                             ("itemsBackwardsCursor", J.Null);
                           ]))))
  | "thread/timeline/list" -> (
      (* thread_timeline_list: id parse, paginated-store
         validate (missing/ephemeral/legacy/unmaterialized ->
         -32601 unsupported; archived -> invalid request),
         cursor key validation, newest-first entries in
         rollout-ordinal order (store timeline_page).
         Strict decode (deepening76): cursor/limit wrong types
         reject instead of paging from the start. *)
      match
        ( Review_feedback_wiring.required_string params "threadId",
          Review_feedback_wiring.timeline_page_of_params params )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok thread_id, Ok (cursor, limit) -> (
          match thread_id_parse_error thread_id with
          | Some message -> invalid id message
          | None -> (
              match Store.find ctx.store thread_id with
              | Some thread when thread.Store.archived ->
                  invalid id
                    (Printf.sprintf "thread %s is archived"
                       thread_id)
              | Some thread
                when (not thread.Store.ephemeral)
                     && thread.Store.history_mode = "paginated"
                     && (match thread.Store.rollout_path with
                        | Some path -> Sys.file_exists path
                        | None -> false) -> (
                  match
                    Store.timeline_page thread ~cursor ~limit
                  with
                  | Error message -> invalid id message
                  | Ok (entries, next_cursor) ->
                      ok id
                        (J.Object
                           [
                             ("data", J.Array entries);
                             ( "nextCursor",
                               J.opt_string next_cursor );
                             ( "activeRealtimeSessionAtPageStart",
                               J.Null );
                           ]))
              | _ ->
                  [
                    respond_error id
                      (R.method_not_found
                         "thread/timeline/list is not supported \
                          yet");
                  ])))
  | "rollout/compress" ->
      (* rollout_compress_tests.rs: no params, empty
         RolloutCompressResponse; the compression worker runs
         behind the trigger (plain .jsonl rolls to .jsonl.zst)
         even when compression was disabled at startup *)
      empty id
  (* --- projects / sections --- *)
  | "project/list" -> (
      (* project_list (deepening70): sortDirection requires
         sortKey, defaults position/asc and recencyAt/desc
         (empty projects last), limit clamp 1..=100 default
         25, bound cursor formats with -32602 on a malformed
         or sort-mismatched anchor, nextCursor minted only
         when a further row remains.  Strict decode
         (deepening86): wrong-typed sortKey/sortDirection/
         cursor and non-u32 limit reject instead of paging
         with defaults. *)
      match Project_section_wiring.project_list_of_params params with
      | Error message -> invalid id message
      | Ok decoded -> (
          let sort_key =
            match decoded.Project_section_wiring.list_sort_key with
            | None -> None
            | Some "recencyAt" -> Some Project_wiring.Recency_at
            | Some _ -> Some Project_wiring.Position
          in
          let sort_direction =
            match decoded.Project_section_wiring.list_sort_direction with
            | None -> None
            | Some "desc" -> Some Project_wiring.Desc
            | Some _ -> Some Project_wiring.Asc
          in
          match
            Project_wiring.resolve_sort ~sort_key ~sort_direction
          with
          | Error message -> invalid_params id message
          | Ok (sort_key, sort_direction) ->
              let rows =
                Hashtbl.fold
                  (fun _ (p : Store.project) acc ->
                    {
                      Project_wiring.row_id = p.Store.project_id;
                      row_position = p.Store.project_position;
                      row_recency_at_ms =
                        Option.map
                          (fun seconds -> seconds * 1000)
                          (project_recency_at ctx p);
                    }
                    :: acc)
                  ctx.store.Store.projects []
              in
              let limit =
                Project_wiring.clamp_limit
                  decoded.Project_section_wiring.list_limit
              in
              match
                Project_wiring.list_page ~sort_key ~sort_direction
                  ~cursor:decoded.Project_section_wiring.list_cursor
                  ~limit rows
              with
              | Error message -> invalid_params id message
              | Ok (page, next_cursor) ->
                  let data =
                    List.filter_map
                      (fun row ->
                        Option.map (project_json ctx)
                          (Hashtbl.find_opt ctx.store.Store.projects
                             row.Project_wiring.row_id))
                      page
                  in
                  ok id
                    (J.Object
                       [
                         ("data", J.Array data);
                         ("nextCursor", J.opt_string next_cursor);
                       ])))
  | "project/create" | "project/import" -> (
      let import = wire = "project/import" in
      (* strict decode (deepening86): required name/roots/
         idempotencyKey, roots entries, metadata values and
         import thread ids reject instead of being dropped
         before the create validation order runs *)
      match
        Project_section_wiring.project_create_of_params ~import params
      with
      | Error message -> invalid id message
      | Ok decoded -> (
          match
            Project_wiring.validate_create
              ~resolve:resolve_project_root
              ~name:decoded.Project_section_wiring.create_name
              ~roots:decoded.Project_section_wiring.create_roots
              ~thread_ids:
                decoded.Project_section_wiring.create_threads
              ~idempotency_key:
                decoded.Project_section_wiring.create_idempotency_key
          with
          | Error message -> invalid_params id message
          | Ok (name, roots, thread_ids, key) -> (
          let existing =
            Hashtbl.fold
              (fun _ (p : Store.project) acc ->
                if p.Store.idempotency_key = key then Some p else acc)
              ctx.store.Store.projects None
          in
          match existing with
          | Some project ->
              (* idempotency replay: same project, no
                 notification, import threads not rechecked *)
              ok id
                (J.Object [ ("project", project_json ctx project) ])
          | None
            when List.mem key ctx.store.Store.deleted_project_keys ->
              invalid_params id
                (Printf.sprintf
                   "idempotency key refers to deleted project: %s"
                   key)
          | None -> (
              match
                List.find_opt
                  (fun thread_id ->
                    not
                      (Hashtbl.mem ctx.store.Store.threads thread_id))
                  thread_ids
              with
              | Some thread_id ->
                  invalid_params id
                    (Printf.sprintf "thread not found: %s" thread_id)
              | None ->
                  let now = Store.now_seconds () in
                  let position =
                    Hashtbl.fold
                      (fun _ (p : Store.project) acc ->
                        max acc (p.Store.project_position + 1))
                      ctx.store.Store.projects 0
                  in
                  let project : Store.project =
                    {
                      project_id =
                        Store.fresh_id ctx.store "project";
                      project_name = name;
                      roots;
                      metadata =
                        decoded.Project_section_wiring.create_metadata;
                      idempotency_key = key;
                      project_position = position;
                      created_at = now;
                      updated_at = now;
                    }
                  in
                  Hashtbl.replace ctx.store.Store.projects
                    project.Store.project_id project;
                  List.iter
                    (fun thread_id ->
                      match
                        Hashtbl.find_opt ctx.store.Store.threads
                          thread_id
                      with
                      | Some thread ->
                          thread.Store.project_id <-
                            Some project.Store.project_id
                      | None -> ())
                    thread_ids;
                  ctx.notify "project/changed"
                    (J.Object
                       [
                         ( "projectId",
                           J.String project.Store.project_id );
                         ("changeType", J.String "created");
                       ])
                  @ List.concat_map
                      (fun thread_id ->
                        ctx.notify "thread/project/updated"
                          (J.Object
                             [
                               ("threadId", J.String thread_id);
                               ( "projectId",
                                 J.String project.Store.project_id );
                             ]))
                      thread_ids
                  @ ok id
                      (J.Object
                         [ ("project", project_json ctx project) ])))))
  | "project/read" | "project/update" | "project/move"
  | "project/delete" -> (
      (* project_update validates name/roots before the store
         lookup; the other arms look up first.  Strict decode
         (deepening86) runs before both: a wrong-typed
         name/roots/metadata no longer preserves with success
         and a wrong-typed beforeProjectId no longer appends. *)
      let decoded =
        match wire with
        | "project/update" -> (
            match
              Project_section_wiring.project_update_of_params params
            with
            | Error _ as error -> error
            | Ok update ->
                Ok
                  ( update.Project_section_wiring.update_project_id,
                    update.Project_section_wiring.update_name,
                    update.Project_section_wiring.update_roots,
                    update.Project_section_wiring.update_metadata,
                    None ))
        | "project/move" -> (
            match
              Project_section_wiring.project_move_of_params params
            with
            | Error _ as error -> error
            | Ok (project_id, before_project_id) ->
                Ok (project_id, None, None, None, before_project_id))
        | _ -> (
            match
              Project_section_wiring.project_id_of_params params
            with
            | Error _ as error -> error
            | Ok project_id -> Ok (project_id, None, None, None, None))
      in
      match decoded with
      | Error message -> invalid id message
      | Ok (pid, update_name, update_roots, update_metadata,
            before_project_id) -> (
          let update_validation =
            if wire = "project/update" then
              Project_wiring.validate_update
                ~resolve:resolve_project_root ~name:update_name
                ~roots:update_roots
            else Ok (None, None)
          in
          match update_validation with
          | Error message -> invalid_params id message
          | Ok (validated_name, validated_roots) -> (
              match Hashtbl.find_opt ctx.store.Store.projects pid with
              | None ->
                  invalid_params id
                    (Printf.sprintf "project not found: %s" pid)
              | Some project -> (
                  match wire with
                  | "project/delete" ->
                      let affected archived =
                        Hashtbl.fold
                          (fun _ (thread : Store.thread) acc ->
                            if
                              thread.Store.project_id = Some pid
                              && thread.Store.archived = archived
                            then thread.Store.id :: acc
                            else acc)
                          ctx.store.Store.threads []
                        |> List.sort String.compare
                      in
                      let affected_active = affected false in
                      Hashtbl.iter
                        (fun _ (thread : Store.thread) ->
                          if thread.Store.project_id = Some pid then
                            thread.Store.project_id <- None)
                        ctx.store.Store.threads;
                      Hashtbl.remove ctx.store.Store.projects pid;
                      ctx.store.Store.deleted_project_keys <-
                        project.Store.idempotency_key
                        :: ctx.store.Store.deleted_project_keys;
                      ctx.notify "project/changed"
                        (J.Object
                           [
                             ("projectId", J.String pid);
                             ("changeType", J.String "deleted");
                           ])
                      @ List.concat_map
                          (fun thread_id ->
                            ctx.notify "thread/project/updated"
                              (J.Object
                                 [
                                   ("threadId", J.String thread_id);
                                   ("projectId", J.Null);
                                 ]))
                          affected_active
                      @ empty id
                  | "project/update" ->
                      let changed = ref false in
                      (match validated_name with
                       | Some name
                         when name <> project.Store.project_name ->
                           project.Store.project_name <- name;
                           changed := true
                       | _ -> ());
                      (match validated_roots with
                       | Some roots when roots <> project.Store.roots ->
                           project.Store.roots <- roots;
                           changed := true
                       | _ -> ());
                      (match update_metadata with
                       | Some metadata ->
                           if metadata <> project.Store.metadata then
                             begin
                               project.Store.metadata <- metadata;
                               changed := true
                             end
                       | None -> ());
                      if !changed then
                        project.Store.updated_at <-
                          Store.now_seconds ();
                      (if !changed then
                         ctx.notify "project/changed"
                           (J.Object
                              [
                                ("projectId", J.String pid);
                                ("changeType", J.String "updated");
                              ])
                       else [])
                      @ ok id
                          (J.Object
                             [ ("project", project_json ctx project) ])
                  | "project/move" ->
                      let ordered =
                        Hashtbl.fold
                          (fun _ (p : Store.project) acc -> p :: acc)
                          ctx.store.Store.projects []
                        |> List.sort (fun a b ->
                               let by_position =
                                 compare a.Store.project_position
                                   b.Store.project_position
                               in
                               if by_position <> 0 then by_position
                               else
                                 String.compare a.Store.project_id
                                   b.Store.project_id)
                      in
                      let ids =
                        List.map
                          (fun (p : Store.project) ->
                            p.Store.project_id)
                          ordered
                      in
                      (match
                         Project_wiring.move_decision ~ids
                           ~project_id:pid
                           ~before_project_id
                       with
                      | Error message -> invalid_params id message
                      | Ok (outcome, next_ids) ->
                          List.iteri
                            (fun position project_id ->
                              match
                                Hashtbl.find_opt
                                  ctx.store.Store.projects project_id
                              with
                              | Some p ->
                                  p.Store.project_position <- position
                              | None -> ())
                            next_ids;
                          (match outcome with
                           | Project_wiring.Moved ->
                               project.Store.updated_at <-
                                 Store.now_seconds ();
                               ctx.notify "project/changed"
                                 (J.Object
                                    [
                                      ("projectId", J.String pid);
                                      ( "changeType",
                                        J.String "updated" );
                                    ])
                           | Project_wiring.Unchanged -> [])
                          @ empty id)
                  | _ ->
                      ok id
                        (J.Object
                           [ ("project", project_json ctx project) ])))))
  | "threadSection/list" ->
      (* id-ordered page (pinned seeded first), limit clamp
         1..=100 default 25, cursor keeps id > cursor,
         nextCursor minted only when a further row remains.
         Strict decode (deepening86): wrong-typed cursor and
         non-u32 limit reject instead of paging from the
         start with the default size. *)
      (match Project_section_wiring.section_list_of_params params with
       | Error message -> invalid id message
       | Ok (cursor, limit) ->
           let rows =
             Hashtbl.fold
               (fun _ (section : Store.section) acc ->
                 (section.Store.section_id, section) :: acc)
               ctx.store.Store.sections []
             |> List.sort (fun (a, _) (b, _) -> compare a b)
           in
           let limit = Section_wiring.clamp_limit limit in
           let page, next_cursor =
             Section_wiring.page_after_cursor ~limit ~cursor rows
           in
           ok id
             (J.Object
                [
                  ( "data",
                    J.Array
                      (List.map
                         (fun (_, section) -> section_json section)
                         page) );
                  ("nextCursor", J.opt_string next_cursor);
                ]))
  | "threadSection/create" -> (
      (* strict decode (deepening86): required name and a
         well-typed appearance reject instead of reading as
         "" / absent *)
      match Project_section_wiring.section_create_of_params params with
      | Error message -> invalid id message
      | Ok (name, appearance) -> (
      match
        Section_core.thread_section_create_validate ~name ~appearance
      with
      | Error error -> section_error id error
      | Ok trimmed_name ->
          let section : Store.section =
            {
              section_id = Store.fresh_id ctx.store "section";
              section_name = trimmed_name;
              section_appearance = appearance;
            }
          in
          Hashtbl.replace ctx.store.Store.sections
            section.Store.section_id section;
          ok id (J.Object [ ("section", section_json section) ])))
  | "threadSection/update" -> (
      (* strict decode (deepening86): required sectionId/name
         and the double-option appearance reject instead of
         reading as "" / preserve under a successful rename *)
      match Project_section_wiring.section_update_of_params params with
      | Error message -> invalid id message
      | Ok (section_id, name, decoded_update) -> (
      let update =
        match decoded_update with
        | Project_section_wiring.Preserve_appearance ->
            Section_wiring.Preserve_appearance
        | Project_section_wiring.Clear_appearance ->
            Section_wiring.Clear_appearance
        | Project_section_wiring.Set_appearance appearance ->
            Section_wiring.Set_appearance appearance
      in
      let appearance =
        match update with
        | Section_wiring.Preserve_appearance -> None
        | Section_wiring.Clear_appearance -> Some None
        | Section_wiring.Set_appearance appearance ->
            Some (Some appearance)
      in
      match
        Section_core.thread_section_update_validate ~name ~section_id
          ~appearance
      with
      | Error error -> section_error id error
      | Ok trimmed_name -> (
          match
            Hashtbl.find_opt ctx.store.Store.sections section_id
          with
          | None ->
              section_error id
                (Section_core.thread_section_not_found section_id)
          | Some section ->
              section.Store.section_name <- trimmed_name;
              section.Store.section_appearance <-
                Section_wiring.apply_appearance_update
                  section.Store.section_appearance update;
              sync_section_members ctx section;
              ok id (J.Object [ ("section", section_json section) ]))))
  | "threadSection/delete" -> (
      (* strict decode (deepening86): required sectionId *)
      match Project_section_wiring.section_delete_of_params params with
      | Error message -> invalid id message
      | Ok section_id -> (
      match
        Section_core.thread_section_delete_validate ~section_id
      with
      | Error error -> section_error id error
      | Ok () ->
          if not (Hashtbl.mem ctx.store.Store.sections section_id)
          then
            section_error id
              (Section_core.thread_section_not_found section_id)
          else begin
            Hashtbl.remove ctx.store.Store.sections section_id;
            (* deleting unassigns active and archived members *)
            Hashtbl.iter
              (fun _ (thread : Store.thread) ->
                if thread.Store.section_id = Some section_id then begin
                  thread.Store.section_id <- None;
                  thread.Store.section_name <- None;
                  thread.Store.section_appearance <- None
                end)
              ctx.store.Store.threads;
            empty id
          end))
  (* --- fs / command / process --- *)
  | "fs/readFile" | "fs/writeFile" | "fs/createDirectory"
  | "fs/createUniqueDirectory" | "fs/getMetadata" | "fs/readDirectory"
  | "fs/remove" | "fs/copy" | "fs/watch" | "fs/unwatch" ->
      fs_dispatch ctx id wire params
  | "command/exec" | "command/exec/write" | "command/exec/terminate"
  | "command/exec/resize" | "process/spawn" | "process/writeStdin"
  | "process/kill" | "process/resizePty" ->
      command_dispatch ctx id wire params
  (* --- catalog-ish lists (empty local catalogs, upstream shapes) --- *)
  | "skills/list" -> (
      (* skills_list_response (deepening72): cwds is
         Vec<PathBuf> (relative allowed, non-string entries
         reject instead of being dropped), forceReload is a
         plain bool; an empty cwds list defaults to the
         session cwd, one entry per requested cwd. *)
      match
        ( Catalog_list_wiring.path_list_default params "cwds",
          Catalog_list_wiring.bool_default params "forceReload" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok cwds, Ok _force_reload ->
          let cwds = if cwds = [] then [ ctx.cwd ] else cwds in
          let home_skills = Filename.concat ctx.codex_home "skills" in
          Codex_appserver_system_skills_installer
          .install_system_skills ~codex_home:ctx.codex_home;
          ok id
            (J.Object
               [
                 ( "data",
                   J.Array
                     (List.map
                        (fun cwd ->
                          let roots =
                            [
                              ( Filename.concat home_skills ".system",
                                "system" );
                              (home_skills, "user");
                              ( Filename.concat
                                  (Filename.concat cwd ".codex")
                                  "skills",
                                "repo" );
                            ]
                            @ List.map
                                (fun root -> (root, "user"))
                                ctx.extra_skill_roots
                          in
                          J.Object
                            [
                              ("cwd", J.String cwd);
                              ("skills", J.Array (scan_skills roots));
                              ("errors", J.Array []);
                            ])
                        cwds) );
               ]))
  | "skills/extraRoots/set" -> (
      (* extraRoots is Vec<AbsolutePathBuf> (deepening68+75):
         required, every entry a string, relative/tilde roots
         reject -32600 -- all before registration or the
         skills/changed broadcast. *)
      match Provider_wiring.extra_roots_of_params params with
      | Error message -> invalid id message
      | Ok roots -> (
          match Attachment_wiring.extra_roots_decision roots with
          | Error message -> invalid id message
          | Ok roots ->
              ctx.extra_skill_roots <- roots;
              (* upstream skills_extra_roots_set_response emits
                 skills/changed on every set (catalog_processor.rs) *)
              ctx.notify "skills/changed" (J.Object []) @ empty id))
  | "skills/config/write" -> skills_config_write ctx id params
  | "hooks/list" -> (
      (* hooks_list_response (deepening72): threadId and
         non-empty cwds together reject "specify either
         threadId or cwds"; a named thread is parsed and
         loaded (unknown rejects) and its cwd is the single
         entry, instead of fabricating a session-cwd entry.
         Live hook listing stays behind the entry shape. *)
      match
        ( Catalog_list_wiring.path_list_default params "cwds",
          Catalog_list_wiring.optional_string params "threadId" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok cwds, Ok thread_id -> (
          match
            Catalog_list_wiring.hooks_mode ~thread_id ~cwds
          with
          | Error message -> invalid id message
          | Ok () -> (
              let entry cwd =
                J.Object
                  [
                    ("cwd", J.String cwd);
                    ("hooks", J.Array []);
                    ("warnings", J.Array []);
                    ("errors", J.Array []);
                  ]
              in
              match thread_id with
              | Some thread_id -> (
                  match catalog_thread ctx thread_id with
                  | Error message -> invalid id message
                  | Ok thread ->
                      ok id
                        (J.Object
                           [
                             ( "data",
                               J.Array [ entry thread.Store.cwd ] );
                           ]))
              | None ->
                  let cwds =
                    if cwds = [] then [ ctx.cwd ] else cwds
                  in
                  ok id
                    (J.Object
                       [ ("data", J.Array (List.map entry cwds)) ]))))
  | "plugin/list" -> (
      (* plugin/list decode (deepening72): cwds are
         AbsolutePathBuf (relative/tilde rejects),
         marketplaceKinds the five-kind enum, forceRefetch
         a plain bool; the live marketplace catalog stays
         behind the empty response. *)
      match
        ( Catalog_list_wiring.optional_absolute_paths params "cwds",
          Catalog_list_wiring.optional_enum_list params
            "marketplaceKinds"
            Catalog_list_wiring.plugin_marketplace_kinds,
          Catalog_list_wiring.bool_default params "forceRefetch" )
      with
      | Error message, _, _ | _, Error message, _
      | _, _, Error message ->
          invalid id message
      | Ok _cwds, Ok _kinds, Ok _force_refetch ->
          ok id
            (J.Object
               [
                 ("marketplaces", J.Array []);
                 ("marketplaceLoadErrors", J.Array []);
                 ("featuredPluginIds", J.Array []);
               ]))
  | "plugin/search" -> (
      (* plugin_search_response (deepening72): searchTerm is
         required, scope the global/workspace/personal enum,
         cwds AbsolutePathBuf, limit Option<u32> clamped
         1..=1000 (default 16); all decode before the
         whitespace-term empty short-circuit.  Local/remote
         catalog search stays behind the empty page. *)
      match
        ( Catalog_list_wiring.required_string params "searchTerm",
          Catalog_list_wiring.optional_enum params "scope"
            Catalog_list_wiring.plugin_search_scopes,
          Catalog_list_wiring.optional_absolute_paths params "cwds",
          Catalog_list_wiring.optional_string params "cursor",
          Catalog_list_wiring.optional_u32 params "limit" )
      with
      | Error message, _, _, _, _ | _, Error message, _, _, _
      | _, _, Error message, _, _ | _, _, _, Error message, _
      | _, _, _, _, Error message ->
          invalid id message
      | Ok search_term, Ok _scope, Ok _cwds, Ok _cursor, Ok limit ->
          let _limit =
            Catalog_list_wiring.plugin_search_limit limit
          in
          let _term = Catalog_list_wiring.trim search_term in
          ok id
            (J.Object
               [ ("data", J.Array []); ("nextCursor", J.Null) ]))
  | "plugin/installed" -> (
      (* plugin/installed decode (deepening72): cwds are
         AbsolutePathBuf, installSuggestionPluginNames a
         string sequence; the live installed catalog stays
         behind the empty response. *)
      match
        ( Catalog_list_wiring.optional_absolute_paths params "cwds",
          Catalog_list_wiring.optional_strings params
            "installSuggestionPluginNames" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok _cwds, Ok _names ->
          ok id
            (J.Object
               [
                 ("marketplaces", J.Array []);
                 ("marketplaceLoadErrors", J.Array []);
               ]))
  | "app/list" -> (
      (* apps_list_inner (deepening72): decode first, then
         the named thread loads before the apps gate
         (unknown rejects even with the gate closed); cursor
         pagination runs in paginate_apps after the
         apps_enabled_for_auth gate, so with no ChatGPT
         backend auth the empty response short-circuits
         before cursor parsing. *)
      match
        ( Catalog_list_wiring.optional_string params "cursor",
          Catalog_list_wiring.optional_u32 params "limit",
          Catalog_list_wiring.optional_string params "threadId",
          Catalog_list_wiring.bool_default params "forceRefetch" )
      with
      | Error message, _, _, _ | _, Error message, _, _
      | _, _, Error message, _ | _, _, _, Error message ->
          invalid id message
      | Ok cursor, Ok limit, Ok thread_id, Ok _force_refetch -> (
          let thread_ok =
            match thread_id with
            | None -> Ok ()
            | Some thread_id -> (
                match catalog_thread ctx thread_id with
                | Ok _thread -> Ok ()
                | Error message -> Error message)
          in
          match thread_ok with
          | Error message -> invalid id message
          | Ok () ->
              let mode, _token = stored_auth ctx in
              let gate_open =
                match mode with
                | Some
                    ( Account_mcp_runtime.Chatgpt
                    | Account_mcp_runtime.Chatgpt_auth_tokens
                    | Account_mcp_runtime.Personal_access_token ) ->
                    true
                | _ -> false
              in
              if not gate_open then
                ok id
                  (J.Object
                     [
                       ("data", J.Array []); ("nextCursor", J.Null);
                     ])
              else
                match
                  Catalog_list_wiring.paginate ~noun:"apps"
                    ~total:0 ~cursor ~limit
                with
                | Error message -> invalid id message
                | Ok (_start, _end, next_cursor) ->
                    ok id
                      (J.Object
                         [
                           ("data", J.Array []);
                           ( "nextCursor",
                             match next_cursor with
                             | Some cursor -> J.String cursor
                             | None -> J.Null );
                         ])))
  | "app/installed" -> (
      (* apps_installed (deepening72): the named thread
         loads first (unknown rejects); the response shape
         is {apps: [...]}, not the app/list page shape.
         The committed connector snapshot stays behind the
         empty list. *)
      match
        ( Catalog_list_wiring.optional_string params "threadId",
          Catalog_list_wiring.bool_default params "forceRefresh" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok thread_id, Ok _force_refresh -> (
          let thread_ok =
            match thread_id with
            | None -> Ok ()
            | Some thread_id -> (
                match catalog_thread ctx thread_id with
                | Ok _thread -> Ok ()
                | Error message -> Error message)
          in
          match thread_ok with
          | Error message -> invalid id message
          | Ok () -> ok id (J.Object [ ("apps", J.Array []) ])))
  | "collaborationMode/list" ->
      ok id
        (J.Object
           [
             ( "data",
               J.Array
                 [
                   J.Object
                     [
                       ("name", J.String "Plan");
                       ("mode", J.String "plan");
                       ("model", J.Null);
                       ("reasoning_effort", J.String "medium");
                     ];
                   J.Object
                     [
                       ("name", J.String "Default");
                       ("mode", J.String "default");
                       ("model", J.Null);
                       ("reasoning_effort", J.Null);
                     ];
                 ] );
           ])
  | "permissionProfile/list" -> (
      (* permission_profile_list_response (deepening72):
         cursor/limit pagination over the profile catalog
         (limit defaults to the total, clamped at least 1;
         "invalid cursor: {cursor}" and "cursor {start}
         exceeds total permission profiles {total}" reject),
         limit Option<u32> and cwd Option<String> at decode.
         Config-layer profile resolution for cwd stays
         behind the built-in catalog. *)
      match
        ( Catalog_list_wiring.optional_string params "cursor",
          Catalog_list_wiring.optional_u32 params "limit",
          Catalog_list_wiring.optional_string params "cwd" )
      with
      | Error message, _, _ | _, Error message, _
      | _, _, Error message ->
          invalid id message
      | Ok cursor, Ok limit, Ok _cwd -> (
          let profiles =
            [ ":read-only"; ":workspace"; ":danger-full-access" ]
          in
          let total = List.length profiles in
          match
            Catalog_list_wiring.paginate
              ~noun:"permission profiles" ~total ~cursor ~limit
          with
          | Error message -> invalid id message
          | Ok (start, end_, next_cursor) ->
              let page =
                profiles
                |> List.filteri (fun i _ -> i >= start && i < end_)
              in
              ok id
                (J.Object
                   [
                     ( "data",
                       J.Array
                         (List.map
                            (fun profile_id ->
                              J.Object
                                [
                                  ("id", J.String profile_id);
                                  ("description", J.Null);
                                  ("allowed", J.Bool true);
                                ])
                            page) );
                     ( "nextCursor",
                       match next_cursor with
                       | Some cursor -> J.String cursor
                       | None -> J.Null );
                   ])))
  | "experimentalFeature/list" -> (
      (* catalog_processor experimental_feature_list_response over
         the FEATURES registry (codex_appserver_catalog_registry):
         names filter, cursor/limit pagination algebra verbatim
         ("invalid cursor: {cursor}", "cursor {start} exceeds
         total feature flags {total}"), compact states tuples for
         display-less features.  threadId resolves that thread
         (unknown rejects thread-not-found) and its trusted
         project config; enabled = managed feature requirement,
         else explicit project/user config, else runtime
         enablement, else spec default (capability/feature/policy
         deepening). *)
      (* strict decode (deepening75): wrong-typed threadId,
         cursor, limit, names or compact reject instead of
         being ignored. *)
      match
        ( Provider_wiring.optional_string params "threadId",
          Provider_wiring.optional_string params "cursor",
          Provider_wiring.optional_u32 params "limit",
          Provider_wiring.optional_string_list params "names",
          Provider_wiring.optional_bool params "compact" )
      with
      | Error message, _, _, _, _
      | _, Error message, _, _, _
      | _, _, Error message, _, _
      | _, _, _, Error message, _
      | _, _, _, _, Error message ->
          invalid id message
      | Ok thread_id_opt, Ok cursor_opt, Ok limit_opt, Ok names_opt,
        Ok compact_opt -> (
      match
        match thread_id_opt with
        | None -> Ok None
        | Some thread_id -> (
            match Store.find ctx.store thread_id with
            | Some thread -> Ok (Some thread)
            | None ->
                Error
                  (Capability_policy.feature_list_thread_error
                     thread_id))
      with
      | Error message -> invalid id message
      | Ok thread ->
          let config_features =
            explicit_feature_fields (user_config_json ctx)
          in
          let project_features =
            match thread with
            | Some thread -> project_feature_fields ctx thread
            | None -> []
          in
          let requirement_features = requirement_feature_fields ctx in
          let enabled_of (spec : Catalog.feature_spec) =
            Capability_policy.effective_feature_enabled
              ~requirement:
                (explicit_feature_value requirement_features
                   spec.Catalog.key)
              ~explicit_config:
                (match
                   explicit_feature_value project_features
                     spec.Catalog.key
                 with
                | Some _ as value -> value
                | None ->
                    explicit_feature_value config_features
                      spec.Catalog.key)
              ~runtime_enablement:
                (Hashtbl.find_opt ctx.experimental spec.Catalog.key)
              ~default_enabled:spec.Catalog.default_enabled
          in
          let names = names_opt in
          let data =
            List.filter
              (fun (spec : Catalog.feature_spec) ->
                match names with
                | None -> true
                | Some names -> List.mem spec.Catalog.key names)
              Catalog.features
          in
          let total = List.length data in
          (* cursor.parse::<usize>() (unit round 15): hex/
             underscore/"-0" cursors reject instead of paging,
             in-usize over-range cursors keep exceeds wording *)
          match
            List_cursor_wiring.paginate ~noun:"feature flags"
              ~total ~cursor:cursor_opt ~limit:limit_opt
          with
          | Error message -> invalid id message
          | Ok (start, end_, next_cursor_text) ->
              let page =
                data
                |> List.filteri (fun i _ ->
                       i >= start && i < end_)
              in
              let next_cursor =
                match next_cursor_text with
                | Some cursor -> J.String cursor
                | None -> J.Null
              in
              if compact_opt = Some true then
                let states =
                  List.map
                    (fun (spec : Catalog.feature_spec) ->
                      match spec.Catalog.stage with
                      | Catalog.Beta _ ->
                          Catalog.feature_json
                            ~enabled:(enabled_of spec) spec
                      | _ ->
                          J.Array
                            [
                              J.String spec.Catalog.key;
                              J.String
                                (Catalog.stage_wire spec.Catalog.stage);
                              J.Bool (enabled_of spec);
                              J.Bool spec.Catalog.default_enabled;
                            ])
                    page
                in
                ok id
                  (J.Object
                     [
                       ("data", J.Array []);
                       ("states", J.Array states);
                       ("nextCursor", next_cursor);
                     ])
              else
                ok id
                  (J.Object
                     [
                       ( "data",
                         J.Array
                           (List.map
                              (fun spec ->
                                Catalog.feature_json
                                  ~enabled:(enabled_of spec) spec)
                              page) );
                       ("nextCursor", next_cursor);
                     ])))
  | "experimentalFeature/enablement/set" -> (
      (* config_processor set_experimental_feature_enablement:
         keep only canonical supported keys, validate the
         non-project config before storing (a malformed
         config.toml rejects -32603 and stores nothing, so the
         write can be retried), merge named features into the
         runtime map, and return the filtered enablement. *)
      (* strict decode (deepening75): enablement is required
         and every value a bool; malformed entries reject
         instead of being dropped from the applied set. *)
      match Provider_wiring.enablement_of_params params with
      | Error message -> invalid id message
      | Ok requested -> (
      let kept, _invalid =
        Capability_policy.filter_enablement
          ~canonical_known:(fun key ->
            List.exists
              (fun (spec : Catalog.feature_spec) ->
                spec.Catalog.key = key)
              Catalog.features)
          requested
      in
      let config_valid =
        match
          Account_access.read_file_opt
            (Filename.concat ctx.codex_home "config.toml")
        with
        | None -> true
        | Some text -> (
            match Config_origins.parse_toml text with
            | Ok _ -> true
            | Error _ -> false)
      in
      match
        Capability_policy.enablement_set_outcome ~kept ~config_valid
      with
      | `Rejected_internal_error ->
          [
            respond_error id
              (R.internal_error
                 "failed to reload config: invalid config.toml");
          ]
      | `No_op | `Applied ->
          List.iter
            (fun (key, value) ->
              Hashtbl.replace ctx.experimental key value)
            kept;
          ok id
            (J.Object
               [
                 ( "enablement",
                   J.Object
                     (List.map
                        (fun (key, value) -> (key, J.Bool value))
                        kept) );
               ])))
  | "modelProvider/list" -> (
      (* model_provider_list (deepening75): configured ids
         (OSS built-ins excluded) plus openai, requirements
         filter, sorted; default is pin > config > session;
         a malformed config.toml rejects instead of listing
         an empty catalog. *)
      let config_text =
        Account_access.read_file_opt
          (Filename.concat ctx.codex_home "config.toml")
      in
      let config_valid =
        match config_text with
        | None -> true
        | Some text -> (
            match Config_origins.parse_toml text with
            | Ok _ -> true
            | Error _ -> false)
      in
      if not config_valid then
        [
          respond_error id
            (R.internal_error
               "failed to read providers: invalid config.toml");
        ]
      else
        let requirements = requirements_json ctx in
        let allowed =
          match J.find "allowed_model_providers" requirements with
          | Some (J.Array items) ->
              Some
                (List.filter_map
                   (function J.String s -> Some s | _ -> None)
                   items)
          | _ -> None
        in
        let pinned = J.string_field "model_provider" requirements in
        let ids =
          Provider_wiring.provider_list_ids
            ~configured_ids:(List.map fst (configured_providers ctx))
            ~allowed
        in
        ok id
          (J.Object
             [
               ( "data",
                 J.Array (List.map (provider_summary_json ctx) ids) );
               ( "defaultProviderId",
                 J.String
                   (Provider_wiring.default_provider_id ~pinned
                      ~configured_default:
                        (J.string_field "model_provider"
                           (user_config_json ctx))
                      ~session_default:ctx.default_model_provider) );
               ( "canChangeDefault",
                 J.Bool (Provider_wiring.can_change_default ~pinned) );
             ]))
  | "modelProvider/capabilities/read" -> (
      (* model_provider_capabilities_read (deepening75):
         capabilities of the effective provider (bedrock/gcp
         disable image generation; web search mantle-only),
         malformed config rejects instead of true/true. *)
      let config_text =
        Account_access.read_file_opt
          (Filename.concat ctx.codex_home "config.toml")
      in
      let config_valid =
        match config_text with
        | None -> true
        | Some text -> (
            match Config_origins.parse_toml text with
            | Ok _ -> true
            | Error _ -> false)
      in
      if not config_valid then
        [
          respond_error id
            (R.internal_error
               "failed to reload config: invalid config.toml");
        ]
      else
        let provider_id =
          Provider_wiring.default_provider_id
            ~pinned:
              (J.string_field "model_provider" (requirements_json ctx))
            ~configured_default:
              (J.string_field "model_provider" (user_config_json ctx))
            ~session_default:ctx.default_model_provider
        in
        let image_generation, web_search =
          Provider_wiring.provider_capabilities provider_id
        in
        ok id
          (J.Object
             [
               ("imageGeneration", J.Bool image_generation);
               ("webSearch", J.Bool web_search);
             ]))
  | "modelProvider/config/write" ->
      model_provider_config_write ctx id params
  | "modelProvider/default/set" ->
      model_provider_default_set ctx id params
  (* --- config writes (config_manager_service apply_edits:
     persist to the user config.toml, version is the TOML
     fingerprint; errors carry data.config_write_error_code,
     config_processor::config_write_error) --- *)
  | "config/value/write" | "config/batchWrite" -> (
      (* config_processor write_value/batch_write (deepening74):
         every edit decodes required keyPath/value/mergeStrategy
         (replace|upsert) -- a malformed edit rejects instead of
         being silently dropped -- and the runtime override is
         recorded only after apply_edits succeeds, so a rejected
         write (version conflict, readonly layer, typed
         validation) mutates neither the file nor live config. *)
      let module Origins = Codex_appserver_config_origins in
      let decode_edit edit =
        match Search_git_wiring.config_edit_of_json edit with
        | Error _ as error -> error
        | Ok (key_path, value, merge_strategy) ->
            Ok { Origins.key_path; value; merge_strategy }
      in
      let edits_result =
        if wire = "config/value/write" then
          match decode_edit params with
          | Ok edit -> Ok [ edit ]
          | Error _ as error -> error
        else
          match J.find "edits" params with
          | None -> Error "missing field `edits`"
          | Some (J.Array edits) ->
              let rec go acc = function
                | [] -> Ok (List.rev acc)
                | edit :: rest -> (
                    match decode_edit edit with
                    | Ok edit -> go (edit :: acc) rest
                    | Error _ as error -> error)
              in
              go [] edits
          | Some _ ->
              Error
                (Search_git_wiring.type_error "edits" "a sequence")
      in
      match
        ( edits_result,
          Search_git_wiring.optional_string params "filePath",
          Search_git_wiring.optional_string params "expectedVersion",
          if wire = "config/batchWrite" then
            Config_write_wiring.reload_user_config_of_params params
          else Ok false )
      with
      | Error message, _, _, _ | _, Error message, _, _
      | _, _, Error message, _ | _, _, _, Error message ->
          invalid id message
      | Ok edits, Ok file_path, Ok expected_version, Ok _reload -> (
          match
            Origins.apply_edits ~codex_home:ctx.codex_home ~file_path
              ~expected_version edits
          with
          | Ok response ->
              List.iter
                (fun edit ->
                  Hashtbl.replace ctx.config_overrides
                    edit.Origins.key_path edit.Origins.value)
                edits;
              ok id response
          | Error err ->
              [
                respond_error id
                  {
                    (R.invalid_request err.Origins.message) with
                    R.data =
                      Some
                        (J.Object
                           [
                             ( "config_write_error_code",
                               J.String err.Origins.code );
                           ]);
                  };
              ]))
  | "configRequirements/read" -> (
      (* config_processor.rs config_requirements_read: requirements
         are re-read fresh (an invalid allowed_login_methods entry
         errors naming the key), while allowedLoginMethods comes
         from the running auth-policy snapshot; no requirements
         plus the default [api; chatgpt] collapses to null. *)
      let requirements_text =
        Account_access.read_file_opt
          (Filename.concat ctx.codex_home "requirements.toml")
      in
      let fresh_managed =
        Option.bind requirements_text (fun text ->
            Account_access.toml_string_array_value text
              "allowed_login_methods")
      in
      let parsed_requirements =
        match requirements_text with
        | None -> J.Object []
        | Some text -> (
            match Config_origins.parse_toml text with
            | Ok value -> value
            | Error _ -> J.Object [])
      in
      match
        ( Account_access.validate_managed_login_methods fresh_managed,
          req_validate parsed_requirements )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok (), Ok () ->
          let allowed =
            Account_access.effective_login_methods ctx.login_policy
          in
          let has_requirements = req_meaningful parsed_requirements in
          let requirements =
            if
              Account_access.requirements_present ~has_requirements
                ~allowed_login_methods:allowed
            then
              J.Object
                ([
                   ( "allowedLoginMethods",
                     J.Array (List.map (fun m -> J.String m) allowed) );
                   ( "chatgptBaseUrl",
                     req_opt parsed_requirements "chatgpt_base_url" );
                   ("application", req_application_wire parsed_requirements);
                   ("browserUse", req_browser_use_wire parsed_requirements);
                   ( "inAppBrowser",
                     req_in_app_browser_wire parsed_requirements );
                   ("network", req_agent_network_wire parsed_requirements);
                   ("autoReview", req_auto_review_wire parsed_requirements);
                 ]
                @ (match
                     Option.bind requirements_text (fun text ->
                         Account_access.toml_bool_value text
                           "allow_remote_control")
                   with
                  | Some allow ->
                      [ ("allowRemoteControl", J.Bool allow) ]
                  | None -> [])
                @
                let feature_requirements =
                  List.filter_map
                    (fun (key, value) ->
                      match value with
                      | J.Bool b -> Some (key, J.Bool b)
                      | _ -> None)
                    (requirement_feature_fields ctx)
                in
                if feature_requirements = [] then []
                else
                  [
                    ( "featureRequirements",
                      J.Object
                        (List.sort
                           (fun (a, _) (b, _) -> String.compare a b)
                           feature_requirements) );
                  ])
            else J.Null
          in
          ok id
            (J.Object
               [
                 ("supportsIndependentSpeedModes", J.Bool true);
                 ("requirements", requirements);
               ]))
  | "config/mcpServer/reload" -> (
      (* mcp_processor.rs reload: strict refresh loads the host
         config first (mcp_refresh.rs); a malformed config.toml
         reports an internal error and the running clients are
         not dropped.  On success, drop live clients and
         reconnect enabled servers from the registry populated
         at entry (registry contents are refreshed via
         Codex_server.set_mcp_servers). *)
      let config_valid =
        match
          Account_access.read_file_opt
            (Filename.concat ctx.codex_home "config.toml")
        with
        | None -> true
        | Some text -> (
            match Config_origins.parse_toml text with
            | Ok _ -> true
            | Error _ -> false)
      in
      if not config_valid then
        [
          respond_error id
            (R.internal_error
               "failed to refresh MCP servers: invalid config.toml");
        ]
      else (
        Mcp_client.close_all ctx.mcp_registry;
        ignore (Mcp_client.connect_all ctx.mcp_registry);
        empty id))
  (* --- MCP methods (mcp_processor.rs) --- *)
  | "mcpServerStatus/list" -> (
      (* mcp_processor.rs list_mcp_server_status (deepening74):
         threadId loads first (ThreadId parse, thread-not-found),
         environmentId requires serverName and threadId, then
         status_page over sorted deduped keys: cursor usize
         parse, over-total rejection, limit clamped at least 1.
         connectorId filters tools; only the requested page is
         discovered. *)
      let optional name = Search_git_wiring.optional_string params name in
      match
        ( optional "threadId", optional "serverName",
          optional "environmentId", optional "connectorId",
          optional "cursor" )
      with
      | Error message, _, _, _, _
      | _, Error message, _, _, _
      | _, _, Error message, _, _
      | _, _, _, Error message, _
      | _, _, _, _, Error message ->
          invalid id message
      | Ok thread_id, Ok server_name, Ok environment_id, Ok connector_id,
        Ok cursor -> (
          let limit_error =
            match J.find "limit" params with
            | None | Some J.Null -> None
            | Some (J.Number token) -> (
                match int_of_string_opt token with
                | Some limit when limit >= 0 -> None
                | _ ->
                    Some
                      "invalid type for `limit`: expected an unsigned \
                       integer")
            | Some _ ->
                Some
                  "invalid type for `limit`: expected an unsigned \
                   integer"
          in
          match limit_error with
          | Some message -> invalid id message
          | None -> (
              match
                match thread_id with
                | None -> Ok ()
                | Some thread_id -> (
                    match catalog_thread ctx thread_id with
                    | Ok _ -> Ok ()
                    | Error message -> Error message)
              with
              | Error message -> invalid id message
              | Ok () -> (
                  match
                    Search_git_wiring.environment_id_gate_error
                      ~environment_id ~server_name ~thread_id
                  with
                  | Some message -> invalid id message
                  | None ->
                      let selected =
                        List.filter
                          (fun (name, (config : Mcp.mcp_server_config)) ->
                            (server_name = None
                            || server_name = Some name)
                            && (environment_id = None
                               || environment_id
                                  = Some config.Mcp.environment_id))
                          ctx.mcp_registry.Mcp_client.configs
                        |> List.sort
                             (fun
                               (a, (ca : Mcp.mcp_server_config))
                               (b, (cb : Mcp.mcp_server_config))
                             ->
                               match String.compare a b with
                               | 0 ->
                                   String.compare ca.Mcp.environment_id
                                     cb.Mcp.environment_id
                               | order -> order)
                      in
                      let selected =
                        List.fold_left
                          (fun acc entry ->
                            if List.mem entry acc then acc
                            else acc @ [ entry ])
                          [] selected
                      in
                      match
                        Search_git_wiring.status_page
                          ~total:(List.length selected) ~cursor
                          ~limit:(int_field params "limit")
                      with
                      | Error message -> invalid id message
                      | Ok (start, end_exclusive, next_cursor) ->
                          let page =
                            List.filteri
                              (fun index _ ->
                                index >= start && index < end_exclusive)
                              selected
                          in
                          let data =
                            List.map
                              (Mcp_client.status_json ?connector_id
                                 ctx.mcp_registry)
                              page
                          in
                          ok id
                            (J.Object
                               [
                                 ("data", J.Array data);
                                 ( "nextCursor",
                                   match next_cursor with
                                   | Some cursor -> J.String cursor
                                   | None -> J.Null );
                               ])))))
  | "mcpServer/resource/read" -> (
      (* mcp_processor.rs read_mcp_resource (deepening78):
         strict decode first, then the originCallId/
         environmentId gate, reserved _meta keys (-32600
         naming the key), target validation, and only then
         the thread load; unknown server after that. *)
      match Queue_goal_wiring.resource_read_of_params params with
      | Error message -> invalid id message
      | Ok read -> (
          let meta_error =
            match J.find "_meta" params with
            | None | Some J.Null -> None
            | Some (J.Object fields) ->
                let codex_apps_has_resource_uri =
                  match List.assoc_opt "_codex_apps" fields with
                  | Some value ->
                      Option.is_some (J.find "resource_uri" value)
                  | None -> false
                in
                Option.map Account_mcp_runtime.reserved_meta_error
                  (Account_mcp_runtime.reserved_meta_key
                     ~server:read.Queue_goal_wiring.resource_server
                     ~keys:(List.map fst fields)
                     ~codex_apps_has_resource_uri)
            | Some _ -> Some Account_mcp_runtime.meta_must_be_map_error
          in
          match
            Queue_goal_wiring.validate_resource_origin_environment
              read
          with
          | Error message -> invalid id message
          | Ok () -> (
              match meta_error with
              | Some message -> invalid id message
              | None -> (
                  match
                    Queue_goal_wiring.validate_resource_target read
                  with
                  | Error message -> invalid id message
                  | Ok () -> (
                      let thread_gate =
                        match
                          read.Queue_goal_wiring.resource_thread_id
                        with
                        | None -> Ok ()
                        | Some thread_id -> (
                            match Store.find ctx.store thread_id with
                            | Some _ -> Ok ()
                            | None ->
                                Error
                                  (Printf.sprintf
                                     "thread not found: %s" thread_id))
                      in
                      match thread_gate with
                      | Error message -> invalid id message
                      | Ok () -> (
                          match
                            Hashtbl.find_opt
                              ctx.mcp_registry.Mcp_client.clients
                              read.Queue_goal_wiring.resource_server
                          with
                          | Some client -> (
                              match
                                Mcp_client.read_resource client
                                  ~uri:
                                    read.Queue_goal_wiring
                                    .resource_uri
                              with
                              | Ok result -> ok id result
                              | Error e ->
                                  invalid id
                                    (Mcp_client.error_string e))
                          | None ->
                              [ respond_error id
                                  (R.internal_error
                                     (Printf.sprintf
                                        "unknown MCP server '%s'"
                                        read.Queue_goal_wiring
                                        .resource_server)) ]))))))
  | "mcpServer/tool/call" -> (
      (* strict decode (unit-test transcription):
         McpServerToolCallParams required strings and the
         Option<String> environmentId scope reject malformed
         values instead of dropping them into legacy name-only
         selection; load_thread parses the ThreadId before
         the lookup, unknown well-formed id is thread-not-found
         before any server lookup. *)
      match Unit_mcp_wiring.tool_call_of_raw raw_params with
      | Error message -> invalid id message
      | Ok p -> (
          match thread_id_parse_error p.Unit_mcp_wiring.thread_id with
          | Some message -> invalid id message
          | None -> (
          match Store.find ctx.store p.Unit_mcp_wiring.thread_id with
          | None ->
              invalid id
                (Printf.sprintf "thread not found: %s"
                   (normalized_thread_id p.Unit_mcp_wiring.thread_id))
          | Some thread when direct_input_blocked thread ->
              (* call_mcp_server_tool (unit round 13):
                 direct-input gate after load, before the
                 server lookup / tool execution *)
              invalid id Native_wiring.direct_input_subagent_error
          | Some _ -> (
          match
            Hashtbl.find_opt ctx.mcp_registry.Mcp_client.clients p.Unit_mcp_wiring.server
          with
          | Some client -> (
              (* tool approval gate (binding.rs): prompt modes surface
                 mcpServer/elicitation/request unless auto-approved *)
              let config =
                List.assoc_opt p.Unit_mcp_wiring.server
                  ctx.mcp_registry.Mcp_client.configs
              in
              let mode =
                match config with
                | Some config -> Mcp.tool_approval_mode config p.Unit_mcp_wiring.tool
                | None -> Mcp.Auto
              in
              let tool =
                match
                  Hashtbl.find_opt ctx.mcp_registry.Mcp_client.tools_cache
                    p.Unit_mcp_wiring.server
                with
                | Some tools ->
                    List.find_opt
                      (fun (t : Mcp.mcp_tool) -> t.Mcp.name = p.Unit_mcp_wiring.tool)
                      tools
                | None -> None
              in
              let needs =
                match tool with
                | Some tool -> Mcp_client.needs_approval mode tool
                | None -> mode = Mcp.Prompt
              in
              if needs then
                invalid id
                  "mcp tool call requires approval (elicitation pending)"
              else
                match
                  Mcp_client.call_tool client ~name:p.Unit_mcp_wiring.tool
                    ~arguments:p.Unit_mcp_wiring.arguments ~meta:p.Unit_mcp_wiring.meta
                with
                | Ok result ->
                    ok id
                      (J.Object
                         [
                           ("content", J.Array result.Mcp.content);
                           ( "structuredContent",
                             Option.value result.Mcp.structured_content
                               ~default:J.Null );
                           ("isError", J.opt_bool result.Mcp.is_error);
                           ( "_meta",
                             Option.value result.Mcp.meta ~default:J.Null );
                         ])
                | Error e -> invalid id (Mcp_client.error_string e))
          | None ->
              invalid id
                (Printf.sprintf "mcp server `%s` is not connected" p.Unit_mcp_wiring.server)))))
  | "mcpServer/event/stream/start" -> (
      (* mcp_event_stream.rs start (deepening78): strict
         decode (name/arguments required), hosted-apps gate,
         thread-id parse, duplicate, limit, then the
         load/subscription check. *)
      let module Sem = Permissions_history.Processors_semantics in
      match Queue_goal_wiring.event_stream_start_of_params params with
      | Error message -> invalid id message
      | Ok input ->
          if
            input.Queue_goal_wiring.stream_server
            <> Sem.codex_apps_server_name
          then invalid id Sem.event_stream_hosted_only_error
          else
            match
              thread_id_parse_error
                input.Queue_goal_wiring.stream_thread_id
            with
            | Some message -> invalid id message
            | None ->
                let subscription_id =
                  input.Queue_goal_wiring.stream_subscription_id
                in
                if Hashtbl.mem ctx.event_streams subscription_id then
                  invalid id
                    (Sem.event_stream_duplicate_error subscription_id)
                else if
                  Hashtbl.length ctx.event_streams
                  >= Sem.max_event_streams_per_connection
                then
                  [ respond_error id
                      (R.make_error R.overloaded_error_code
                         Sem.event_stream_limit_error) ]
                else if
                  Store.find ctx.store
                    input.Queue_goal_wiring.stream_thread_id
                  = None
                then
                  invalid id
                    (Sem.event_stream_not_subscribed_error
                       input.Queue_goal_wiring.stream_thread_id)
                else begin
                  Hashtbl.replace ctx.event_streams subscription_id
                    input.Queue_goal_wiring.stream_thread_id;
                  empty id
                end)
  | "mcpServer/event/stream/stop" -> (
      (* mcp_event_stream.rs stop (deepening74): subscriptionId
         is required; stopping an unknown id stays a no-op. *)
      match Search_git_wiring.required_string params "subscriptionId" with
      | Error message -> invalid id message
      | Ok subscription_id ->
          Hashtbl.remove ctx.event_streams subscription_id;
          empty id)
  (* --- environment / diagnostics / misc local --- *)
  | "environment/add" -> (
      (* environment_add (deepening71): environmentId and
         execServerUrl decode first; id validation, URL
         normalization and the trusted-header transport gate
         run before registration, so a rejected add registers
         nothing and never clobbers an existing entry.  The
         connection attempt runs behind the empty response
         bounded by connectTimeoutMs. *)
      let optional_string name =
        match J.find name params with
        | None | Some J.Null -> Ok None
        | Some (J.String value) -> Ok (Some value)
        | Some _ ->
            Error
              (Printf.sprintf
                 "invalid type for `%s`: expected a string" name)
      in
      let skills_error =
        match J.find "skills" params with
        | None | Some J.Null -> None
        | Some (J.Object _ as skills) -> (
            match J.find "required" skills with
            | None | Some J.Null -> None
            | Some (J.Array items)
              when List.for_all
                     (function J.String _ -> true | _ -> false)
                     items ->
                None
            | Some _ ->
                Some
                  "invalid type for `skills.required`: expected                    a sequence of strings")
        | Some _ ->
            Some "invalid type for `skills`: expected an object"
      in
      (* strict decode (deepening83): wrong-typed required
         strings are not missing fields. *)
      match
        ( Search_auth_wiring.required_string params "environmentId",
          Search_auth_wiring.required_string params "execServerUrl" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok environment_id, Ok exec_server_url -> (
          match
            ( optional_string "authBearerToken",
              optional_string "websocketRequestId" )
          with
          | Error message, _ | _, Error message ->
              invalid id message
          | Ok auth_bearer_token, Ok websocket_request_id -> (
              let timeout_token =
                match J.find "connectTimeoutMs" params with
                | None | Some J.Null -> Ok None
                | Some (J.Number token) -> Ok (Some token)
                | Some _ ->
                    Error
                      "invalid type for `connectTimeoutMs`:                        expected an unsigned integer"
              in
              match timeout_token with
              | Error message -> invalid id message
              | Ok timeout_token -> (
                  match
                    Env_wiring.validate_connect_timeout_ms
                      timeout_token
                  with
                  | Error message -> invalid id message
                  | Ok _ -> (
                      match skills_error with
                      | Some message -> invalid id message
                      | None -> (
                          match
                            Env_wiring.validate_add ~environment_id
                              ~exec_server_url ~auth_bearer_token
                              ~websocket_request_id
                          with
                          | Error message -> invalid id message
                          | Ok (url, _headers) ->
                              Hashtbl.replace ctx.environments
                                environment_id url;
                              empty id))))))
  | "environment/info" -> (
      (* environment_processor (deepening71): environmentId
         is required; unknown ids reject invalid_request
         "unknown environment id `...`"; known ids probe the
         executor even when metadata is cached (live probe
         behind this decision; a remote cwd is executor-
         reported, so locally it answers null instead of a
         fabricated path). *)
      match
        Search_auth_wiring.required_string params "environmentId"
      with
      | Error message -> invalid id message
      | Ok env_id
        when env_id <> "local"
             && not (Hashtbl.mem ctx.environments env_id) ->
          invalid id (Env_wiring.unknown_environment_error env_id)
      | Ok env_id ->
          ok id
            (J.Object
               [
                 ( "shell",
                   J.Object
                     [
                       ("name", J.String "bash");
                       ("path", J.String "/bin/bash");
                     ] );
                 ( "cwd",
                   if env_id = "local" then
                     J.String
                       (if
                          String.length ctx.cwd > 0
                          && ctx.cwd.[0] = '/'
                        then "file://" ^ ctx.cwd
                        else ctx.cwd)
                   else J.Null );
               ]))
  | "environment/status" -> (
      (* status never recovers and never errors on an unknown
         id (deepening71): environmentId is still required;
         unknown ids answer {status: unknown, error}, a
         registered remote that has not answered is pending,
         local is ready, error omitted unless unknown. *)
      match
        Search_auth_wiring.required_string params "environmentId"
      with
      | Error message -> invalid id message
      | Ok env_id ->
          let status, error =
            Env_wiring.status_of
              ~known:(Hashtbl.mem ctx.environments env_id)
              ~environment_id:env_id
          in
          ok id
            (J.Object
               (("status", J.String (Env_wiring.status_wire status))
               ::
               match error with
               | Some message -> [ ("error", J.String message) ]
               | None -> [])))
  | "server/diagnostics" ->
      (* ServerDiagnosticsResponse (protocol/v2/diagnostics.rs):
         process id + resident bytes (VmRSS), physical footprint
         null off-macOS; in-flight gauge counts this request. *)
      let resident =
        try
          let ic = open_in "/proc/self/status" in
          let rec loop () =
            match input_line ic with
            | line ->
                if String.length line > 6 && String.sub line 0 6 = "VmRSS:"
                then begin
                  close_in ic;
                  Scanf.sscanf line "VmRSS: %d kB" (fun kb -> kb * 1024)
                end
                else loop ()
            | exception End_of_file ->
                close_in ic;
                0
          in
          loop ()
        with _ -> 0
      in
      ok id
        (J.Object
           [
             ( "process",
               J.Object
                 [
                   ("id", J.int (Unix.getpid ()));
                   ("residentMemoryBytes", J.int resident);
                   ("physicalFootprintBytes", J.Null);
                 ] );
             ( "gauges",
               J.Array
                 [
                   J.Object
                     [
                       ("name", J.String "app.requests.in_flight");
                       ("value", J.int 1);
                     ];
                   J.Object
                     [
                       ("name", J.String "app.requests.queued");
                       ("value", J.int 0);
                     ];
                   J.Object
                     [
                       ("name", J.String "core.threads.live");
                       ( "value",
                         J.int
                           (Store.list_threads ctx.store
                              ~archived:false
                           |> List.filter (fun t ->
                                  t.Store.loaded)
                           |> List.length) );
                     ];
                 ] );
           ])
  | "account/read" -> (
      (* strict decode (deepening83): refreshToken is a
         defaulted bool; null/wrong type rejects instead of
         silently skipping the requested refresh.  The live
         refresh stays behind the auth backend. *)
      match Search_auth_wiring.account_read_of_params params with
      | Error message -> invalid id message
      | Ok _refresh_token -> (
          (* requires_openai_auth comes from the active provider:
             built-in openai true, custom providers default false
             (model-provider-info).  The stored credential decides
             the account (deepening62): apiKey login reports the
             apiKey account, chatgpt/PAT reports a chatgpt account
             with null email until whoami/claims are fetched. *)
          let mode, _token = stored_auth ctx in
          let account =
            match mode with
            | Some Account_mcp_runtime.Api_key ->
                J.Object [ ("type", J.String "apiKey") ]
            | Some
                ( Account_mcp_runtime.Chatgpt
                | Account_mcp_runtime.Personal_access_token ) ->
                J.Object
                  [
                    ("type", J.String "chatgpt");
                    ("email", J.Null);
                    ("planType", J.String "free");
                    ("workspaceName", J.Null);
                  ]
            | _ -> J.Null
          in
          ok id
            (J.Object
               [
                 ("account", account);
                 ("userId", J.Null);
                 ( "requiresOpenaiAuth",
                   J.Bool (ctx.default_model_provider = "openai") );
                 ("workspaceRouting", J.Null);
               ])
      ))
  | "account/logout" -> account_logout ctx id
  | "getAuthStatus" -> (
      (* strict decode (deepening83): includeToken and
         refreshToken are Option<bool>; a wrong-typed
         includeToken no longer reads as false and
         refreshToken is no longer dropped.  The live
         refresh stays behind the auth backend. *)
      match Search_auth_wiring.auth_status_of_params params with
      | Error message -> invalid id message
      | Ok (include_token, _refresh_token) -> (
          (* account_processor.rs get_auth_status_response
             (deepening62): stored mode/token, includeToken gate,
             host-owned modes never export. *)
          let mode, token = stored_auth ctx in
          let status =
            Account_mcp_runtime.auth_status
              ~requires_openai_auth:(ctx.default_model_provider = "openai")
              ~mode ~token
              ~include_token:(include_token)
              ~permanent_refresh_failure:false
          in
          ok id
            (J.Object
               [
                 ("authMethod", J.opt_string status.method_wire);
                 ("authToken", J.opt_string status.token);
                 ("requiresOpenaiAuth", J.Bool status.requires_openai_auth);
               ])
      ))
  | "getConversationSummary" -> (
      (* GetConversationSummaryParams (protocol v1,
         deepening63): untagged conversationId | rolloutPath;
         a relative rollout path resolves from codex home.
         ConversationSummary timestamps are RFC3339 strings
         and path is the rollout path (empty for pathless
         store threads). *)
      let rfc3339 epoch =
        let y, mo, d, hh, mm, ss = Store.civil_of_epoch epoch in
        Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.000Z" y mo d hh
          mm ss
      in
      let summary_json thread path =
        ok id
          (J.Object
             [
               ( "summary",
                 J.Object
                   [
                     ("conversationId", J.String thread.Store.id);
                     ("path", J.String path);
                     ("preview", J.String thread.Store.preview);
                     ( "timestamp",
                       J.String (rfc3339 thread.Store.created_at) );
                     ( "updatedAt",
                       J.String (rfc3339 thread.Store.updated_at) );
                     ( "modelProvider",
                       J.String thread.Store.model_provider );
                     ("cwd", J.String thread.Store.cwd);
                     ("cliVersion", J.String ctx.cli_version);
                     ( "source",
                       match thread.Store.source with
                       | J.String source -> J.String source
                       | _ -> J.String "vscode" );
                     ("gitInfo", thread.Store.git_info);
                   ] );
             ])
      in
      (* strict untagged decode (deepening83): RolloutPath
         variant first, conversationId must be a ThreadId;
         wrong-typed fields match no variant instead of
         reading as missing. *)
      match Search_auth_wiring.conversation_summary_of_params params with
      | Error message -> invalid id message
      | Ok (Search_auth_wiring.Conversation_id conversation_id) -> (
          match Store.find ctx.store conversation_id with
          | Some thread ->
              summary_json thread
                (Option.value thread.Store.rollout_path ~default:"")
          | None -> invalid id "thread not found")
      | Ok (Search_auth_wiring.Rollout_path rollout_path) ->
          let resolved =
            Live_runtime.resolve_rollout_path ~codex_home:ctx.codex_home
              ~rollout_path
          in
          let contains hay needle =
            let rec go i =
              i + String.length needle <= String.length hay
              && (String.sub hay i (String.length needle) = needle
                 || go (i + 1))
            in
            needle <> "" && go 0
          in
          let candidates =
            Store.list_threads ctx.store ~archived:false
            @ Store.list_threads ctx.store ~archived:true
          in
          (match
             List.find_opt
               (fun thread ->
                 thread.Store.rollout_path = Some resolved
                 || contains resolved thread.Store.id)
               candidates
           with
          | Some thread -> summary_json thread resolved
          | None -> invalid id "thread not found"))
  | "gitDiffToRemote" -> (
      (* git_processor.rs + git-utils git_diff_to_remote
         (deepening74): cwd is required; the closest sha on a
         remote (current/default/containing branch ancestry,
         origin first) and the diff against it incl. untracked
         files; any failure rejects instead of answering an
         empty sha/diff.  Git timeouts and fsmonitor handling
         stay behind this decision. *)
      match Search_git_wiring.required_string params "cwd" with
      | Error message -> invalid id message
      | Ok cwd ->
          let git args =
            match
              run_capture ("git" :: "-C" :: cwd :: args) ctx.cwd
                (Command_process_wiring.merged_environment [])
            with
            | Ok result -> result
            | Error message -> (1, "", message)
          in
          let lines text =
            String.split_on_char '\n' text
            |> List.map String.trim
            |> List.filter (fun line -> line <> "")
          in
          let repo_root =
            let rec ascend dir =
              let dot_git = Filename.concat dir ".git" in
              if
                Sys.file_exists dot_git
                && ((not (Sys.is_directory dot_git))
                   || Sys.file_exists (Filename.concat dot_git "HEAD"))
              then Some dir
              else
                let parent = Filename.dirname dir in
                if parent = dir then None else ascend parent
            in
            let base =
              if Sys.file_exists cwd && Sys.is_directory cwd then cwd
              else Filename.dirname cwd
            in
            ascend base
          in
          let remotes =
            match git [ "remote" ] with
            | 0, out, _ ->
                let remotes = lines out in
                Some
                  (if List.mem "origin" remotes then
                     "origin"
                     :: List.filter (fun r -> r <> "origin") remotes
                   else remotes)
            | _ -> None
          in
          let default_branch remotes =
            let rec from_remote = function
              | [] -> None
              | remote :: rest -> (
                  let symbolic =
                    match
                      git
                        [
                          "symbolic-ref"; "--quiet";
                          "refs/remotes/" ^ remote ^ "/HEAD";
                        ]
                    with
                    | 0, out, _ -> (
                        let sym = String.trim out in
                        let prefix = "refs/remotes/" ^ remote ^ "/" in
                        if
                          String.length sym > String.length prefix
                          && String.sub sym 0 (String.length prefix)
                             = prefix
                        then
                          Some
                            (String.sub sym (String.length prefix)
                               (String.length sym - String.length prefix))
                        else None)
                    | _ -> None
                  in
                  match symbolic with
                  | Some _ as branch -> branch
                  | None -> (
                      let shown =
                        match git [ "remote"; "show"; remote ] with
                        | 0, out, _ ->
                            List.find_map
                              (fun line ->
                                let line = String.trim line in
                                let prefix = "HEAD branch:" in
                                if
                                  String.length line
                                  > String.length prefix
                                  && String.sub line 0
                                       (String.length prefix)
                                     = prefix
                                then
                                  let name =
                                    String.trim
                                      (String.sub line
                                         (String.length prefix)
                                         (String.length line
                                          - String.length prefix))
                                  in
                                  if name = "" then None else Some name
                                else None)
                              (String.split_on_char '\n' out)
                        | _ -> None
                      in
                      match shown with
                      | Some _ as branch -> branch
                      | None -> from_remote rest))
            in
            match from_remote remotes with
            | Some _ as branch -> branch
            | None ->
                List.find_opt
                  (fun candidate ->
                    match
                      git
                        [
                          "rev-parse"; "--verify"; "--quiet";
                          "refs/heads/" ^ candidate;
                        ]
                    with
                    | 0, _, _ -> true
                    | _ -> false)
                  [ "main"; "master" ]
          in
          let ancestry remotes =
            let current =
              match git [ "rev-parse"; "--abbrev-ref"; "HEAD" ] with
              | 0, out, _ ->
                  let branch = String.trim out in
                  if branch = "" || branch = "HEAD" then None
                  else Some branch
              | _ -> None
            in
            let seed =
              (match current with Some b -> [ b ] | None -> [])
              @
              match default_branch remotes with
              | Some b -> [ b ]
              | None -> []
            in
            let containing =
              List.concat_map
                (fun remote ->
                  match
                    git
                      [
                        "for-each-ref"; "--format=%(refname:short)";
                        "--contains=HEAD"; "refs/remotes/" ^ remote;
                      ]
                  with
                  | 0, out, _ ->
                      List.filter_map
                        (fun short ->
                          let prefix = remote ^ "/" in
                          if
                            String.length short > String.length prefix
                            && String.sub short 0 (String.length prefix)
                               = prefix
                          then
                            Some
                              (String.sub short (String.length prefix)
                                 (String.length short
                                  - String.length prefix))
                          else None)
                        (lines out)
                  | _ -> [])
                remotes
            in
            List.fold_left
              (fun acc branch ->
                if List.mem branch acc then acc else acc @ [ branch ])
              [] (seed @ containing)
          in
          let branch_remote_and_distance remotes branch =
            let rec find_remote = function
              | [] -> None
              | remote :: rest -> (
                  let remote_ref =
                    "refs/remotes/" ^ remote ^ "/" ^ branch
                  in
                  match
                    git [ "rev-parse"; "--verify"; "--quiet"; remote_ref ]
                  with
                  | 0, out, _ -> Some (String.trim out, remote_ref)
                  | _ -> find_remote rest)
            in
            let remote = find_remote remotes in
            let count ref_ =
              match git [ "rev-list"; "--count"; ref_ ^ "..HEAD" ] with
              | 0, out, _ -> int_of_string_opt (String.trim out)
              | _ -> None
            in
            let distance =
              match count branch with
              | Some _ as distance -> distance
              | None -> (
                  match remote with
                  | Some (_, remote_ref) -> count remote_ref
                  | None -> None)
            in
            match distance with
            | None -> None
            | Some distance ->
                Some
                  ( (match remote with
                    | Some (sha, _) -> Some sha
                    | None -> None),
                    distance )
          in
          let closest_sha remotes branches =
            let rec go best = function
              | [] -> Option.map fst best
              | branch :: rest -> (
                  match branch_remote_and_distance remotes branch with
                  | Some (Some sha, 0) -> Some sha
                  | Some (Some sha, distance) ->
                      let best =
                        match best with
                        | None -> Some (sha, distance)
                        | Some (_, best_distance)
                          when distance < best_distance ->
                            Some (sha, distance)
                        | Some _ as best -> best
                      in
                      go best rest
                  | _ -> go best rest)
            in
            go None branches
          in
          let diff_against sha =
            match
              git [ "diff"; "--no-textconv"; "--no-ext-diff"; sha ]
            with
            | code, out, _ when code = 0 || code = 1 ->
                let untracked =
                  match
                    git
                      [ "ls-files"; "--others"; "--exclude-standard" ]
                  with
                  | 0, out, _ -> lines out
                  | _ -> []
                in
                let extra =
                  List.concat_map
                    (fun file ->
                      match
                        git
                          [
                            "diff"; "--no-textconv"; "--no-ext-diff";
                            "--binary"; "--no-index"; "--"; "/dev/null";
                            file;
                          ]
                      with
                      | code, out, _ when code = 0 || code = 1 -> [ out ]
                      | _ -> [])
                    untracked
                in
                Some (out ^ String.concat "" extra)
            | _ -> None
          in
          (match (repo_root, remotes) with
          | Some _, Some remotes -> (
              match closest_sha remotes (ancestry remotes) with
              | Some sha -> (
                  match diff_against sha with
                  | Some diff ->
                      ok id
                        (J.Object
                           [
                             ("sha", J.String sha);
                             ("diff", J.String diff);
                           ])
                  | None ->
                      invalid id (Search_git_wiring.git_diff_error cwd))
              | None -> invalid id (Search_git_wiring.git_diff_error cwd))
          | _ -> invalid id (Search_git_wiring.git_diff_error cwd)))
  | "fuzzyFileSearch" -> (
      (* search.rs fuzzy_file_search (deepening74): query and
         roots are required, non-string roots reject instead of
         being dropped, and an empty query answers no files
         instead of matching everything. *)
      match
        ( Search_git_wiring.required_string params "query",
          Search_git_wiring.required_string_list params "roots",
          Search_git_wiring.optional_string params "cancellationToken" )
      with
      | Error message, _, _ | _, Error message, _ | _, _, Error message ->
          invalid id message
      | Ok query, Ok roots, Ok _ ->
          let files = if query = "" then [] else fuzzy_search roots query in
          ok id (J.Object [ ("files", J.Array files) ]))
  | "fuzzyFileSearch/sessionStart" -> (
      (* search.rs session_start (deepening74): sessionId and
         roots required, empty sessionId rejects and registers
         nothing. *)
      match
        ( Search_git_wiring.required_string params "sessionId",
          Search_git_wiring.required_string_list params "roots" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok session_id, Ok roots -> (
          match Search_git_wiring.fuzzy_session_start_error session_id with
          | Some message -> invalid id message
          | None ->
              Hashtbl.replace ctx.fuzzy_sessions session_id roots;
              empty id))
  | "fuzzyFileSearch/sessionUpdate" -> (
      (* search.rs session_update (deepening74): an unknown
         session rejects and notifies nothing; a known session
         reports sessionUpdated (empty query, no files) then
         sessionCompleted. *)
      match
        ( Search_git_wiring.required_string params "sessionId",
          Search_git_wiring.required_string params "query" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok session_id, Ok query -> (
          match Hashtbl.find_opt ctx.fuzzy_sessions session_id with
          | None ->
              invalid id
                (Search_git_wiring.fuzzy_session_not_found_error
                   session_id)
          | Some roots ->
              let files =
                if query = "" then [] else fuzzy_search roots query
              in
              ctx.notify "fuzzyFileSearch/sessionUpdated"
                (J.Object
                   [
                     ("sessionId", J.String session_id);
                     ("query", J.String query);
                     ("files", J.Array files);
                   ])
              @ ctx.notify "fuzzyFileSearch/sessionCompleted"
                  (J.Object [ ("sessionId", J.String session_id) ])
              @ empty id))
  | "fuzzyFileSearch/sessionStop" -> (
      (* search.rs session_stop (deepening74): sessionId
         required; unknown ids stay a no-op upstream. *)
      match Search_git_wiring.required_string params "sessionId" with
      | Error message -> invalid id message
      | Ok session_id ->
          Hashtbl.remove ctx.fuzzy_sessions session_id;
          empty id)
  | "remoteControl/status/read" ->
      if
        Account_marketplace.remote_control_disabled_by_requirements
          ctx.codex_home
      then
        invalid id
          Codex_appserver_daemon_recovery_remote_workspace_semantics
          .disabled_by_requirements_message
      else
        ok id
          (Account_marketplace.remote_control_disabled_status_json
             ctx.codex_home)
  | "mock/experimentalMethod" -> empty id
  | "review/start" -> (
      (* Review surface (deep round): target validation verbatim,
         delivery inline|detached (detached still runs on the
         supplied thread upstream; a separate thread is started
         by the client first), review turn via core hook. *)
      (* strict decode (deepening76): threadId/target/delivery
         decode before load; delivery only `inline` (unknown
         variants reject instead of starting a review turn).
         Unit round 11: target shape also decodes before the
         load, then upstream guard order inside the arm is
         load, direct-input gate, provider check (blocked
         supply), trim/empty target validation, turn start;
         an empty-after-trim branch/sha/instructions never
         starts a review turn and padding is normalized off
         the stored target. *)
      match Review_feedback_wiring.review_decode_of_params params with
      | Error message -> invalid id message
      | Ok target_json -> (
          match Review_target_wiring.shape_of_json target_json with
          | Error message -> invalid id message
          | Ok target ->
      with_thread ctx id params (fun thread ->
          if direct_input_blocked thread then
            invalid id Review_target_wiring.direct_input_error
          else
          match Review_target_wiring.resolve target with
          | Error message -> invalid id message
          | Ok normalized_target ->
              let turn =
                Store.start_turn ctx.store thread ~kind:"review"
                  normalized_target
              in
              ok id
                (J.Object
                   [
                     ( "turn",
                       Store.turn_json ~view:Store.Not_loaded
                         ~started_at_override:None turn );
                     ("reviewThreadId", J.String thread.Store.id);
                   ])
              @ ctx.notify "thread/status/changed"
                  (J.Object
                     [
                       ("threadId", J.String thread.Store.id);
                       ("status", Store.thread_status_json thread);
                     ])
              @ ctx.notify "turn/started"
                  (J.Object
                     [
                       ("threadId", J.String thread.Store.id);
                       ( "turn",
                         Store.turn_json ~view:Store.Not_loaded turn );
                     ]))))
  | "thread/realtime/listVoices" ->
      (* turn_processor.rs thread_realtime_list_voices:
         RealtimeVoicesList::builtin() verbatim (protocol.rs;
         RealtimeVoice serde snake_case). *)
      let voices names =
        J.Array (List.map (fun name -> J.String name) names)
      in
      ok id
        (J.Object
           [
             ( "voices",
               J.Object
                 [
                   ( "v1",
                     voices
                       [
                         "juniper"; "maple"; "spruce"; "ember"; "vale";
                         "breeze"; "arbor"; "sol"; "cove";
                       ] );
                   ( "v2",
                     voices
                       [
                         "alloy"; "ash"; "ballad"; "coral"; "echo";
                         "sage"; "shimmer"; "verse"; "marin"; "cedar";
                       ] );
                   ( "v3",
                     voices
                       [
                         "juniper"; "maple"; "spruce"; "ember"; "vale";
                         "breeze"; "arbor"; "sol"; "cove"; "marin";
                         "aube"; "bubbie"; "haetsal"; "hanul"; "himari";
                         "leher"; "miko"; "neer"; "porto"; "rindo";
                         "rio"; "rivage"; "selva"; "sonna"; "tinta";
                         "viola";
                       ] );
                   ("defaultV1", J.String "cove");
                   ("defaultV2", J.String "marin");
                 ] );
           ])
  | "windowsSandbox/readiness" ->
      (* windows_sandbox_processor.rs
         determine_windows_sandbox_readiness: non-Windows is
         always NotConfigured ("notConfigured", camelCase enum).
         Linux-first build, so this is the exact upstream
         behaviour on this platform; setupStart stays stubbed. *)
      ok id (J.Object [ ("status", J.String "notConfigured") ])
  | "feedback/save" -> (
      (* feedback_processor.rs feedback_save + feedback_response
         save path (codex_feedback_archive): savePath absolute
         check + normalization, thread-id parse, report.json
         event, logs/extraLogFiles attachments, atomic
         no-clobber ZIP with manifest; collection of rollout /
         thread-index / doctor attachments is the feedback
         backend behind this arm.  Strict decode
         (deepening76): flattened FeedbackParams + savePath
         reject malformed entries instead of dropping them
         from the archive. *)
      match
        ( Review_feedback_wiring.feedback_of_params params,
          Review_feedback_wiring.required_string params "savePath" )
      with
      | Error message, _ | _, Error message -> invalid id message
      | Ok feedback, Ok save_path -> (
          match Archive.validate_save_path save_path with
          | Error error -> [ respond_error id error ]
          | Ok saved_path -> (
              match
                Archive.validate_thread_id feedback.thread_id
              with
              | Error error -> [ respond_error id error ]
              | Ok () ->
                  let classification = feedback.classification in
                  let reason = feedback.reason in
                  let thread_id =
                    match feedback.thread_id with
                    | Some thread_id -> thread_id
                    | None ->
                        (* snapshot thread_id fallback upstream:
                           "no-active-thread-{new ThreadId}" *)
                        "no-active-thread-" ^ Store.fresh_id ctx.store "fb"
                  in
                  let include_logs = feedback.include_logs in
                  let client_tags = feedback.tags in
                  let tags =
                    Archive.upload_tags ~thread_id ~classification
                      ~cli_version:ctx.cli_version ~session_source:None
                      ~reason ~client_tags ~snapshot_tags:[]
                  in
                  let event_json =
                    Archive.feedback_event_json
                      ~event_id:(Store.fresh_id ctx.store "fb")
                      ~thread_id ~classification ~reason ~tags
                  in
                  let extra_attachment_paths =
                    List.map
                      (fun path ->
                        { Archive.path; filename_override = None })
                      feedback.extra_log_files
                  in
                  let extra_attachments =
                    if include_logs then
                      Archive.daemon_log_attachments
                        ~codex_home:ctx.codex_home
                    else []
                  in
                  (match
                     Archive.save_feedback ~path:saved_path ~event_json
                       ~include_logs
                       ~logs_attachment:
                         (Archive.log_attachment ~logs_override:None
                            ~snapshot_bytes:"")
                       ~diagnostics_text:None ~extra_attachments
                       ~extra_attachment_paths
                       ~rollouts:Archive.empty_rollouts
                   with
                  | Ok _plan ->
                      ok id
                        (Archive.save_response_json ~saved_path ~thread_id
                           ~prompt_hash:None)
                  | Error err ->
                      [ respond_error id (Archive.save_error err) ]))))
  | wire when Account_marketplace.handles wire -> (
      let env : Account_marketplace.env =
        {
          codex_home = ctx.codex_home;
          cwd = ctx.cwd;
          cli_version = ctx.cli_version;
          thread_exists =
            (fun thread_id -> Option.is_some (Store.find ctx.store thread_id));
          thread_direct_input_blocked =
            (fun thread_id ->
              match Store.find ctx.store thread_id with
              | Some thread -> direct_input_blocked thread
              | None -> false);
          feature_enabled = feature_enabled ctx;
          mcp_servers =
            List.map
              (fun (name, (config : Mcp.mcp_server_config)) ->
                ( name,
                  (match config.transport with
                   | Mcp.Streamable_http _ -> true
                   | Mcp.Stdio _ -> false),
                  config.enabled ))
              ctx.mcp_registry.Mcp_client.configs;
        }
      in
      match Account_marketplace.dispatch env ctx.backend_state wire params with
      | Some (Ok result, notifications) ->
          List.concat_map
            (fun (method_, payload) -> ctx.notify method_ payload)
            notifications
          @ ok id result
      | Some (Error error, notifications) ->
          List.concat_map
            (fun (method_, payload) -> ctx.notify method_ payload)
            notifications
          @ [ respond_error id error ]
      | None -> stub id wire)
  | _ -> stub id wire)

(* Implemented = has a real arm above (not the stub fallback).
   Kept in sync by selftest: every client wire is either here,
   in codex_server core arms, or has a stub_reason. *)
let implemented_wires =
  [
    "thread/fork"; "thread/archive"; "thread/unarchive"; "thread/delete";
    "thread/unsubscribe"; "thread/increment_elicitation";
    "thread/decrement_elicitation"; "thread/name/set"; "thread/goal/set";
    "thread/goal/get"; "thread/goal/clear"; "thread/queue/add";
    "thread/queue/list"; "thread/queue/update"; "thread/queue/delete";
    "thread/queue/reorder"; "thread/queue/start";
    "thread/metadata/update"; "thread/metadata/list";
    "thread/attachment/add"; "thread/attachment/list";
    "thread/attachmentOwner/list"; "thread/attachment/remove";
    "thread/section/move"; "thread/settings/update";
    "turn/settings/update"; "thread/memoryMode/set";
    "thread/memory/read"; "memory/status"; "memory/reset";
    "thread/environment/attach"; "thread/list"; "thread/loaded/list";
    "thread/read"; "thread/readState/update"; "thread/turns/list";
    "thread/items/list"; "thread/items/read"; "thread/images/read";
    "thread/search"; "thread/search/stream"; "thread/search/cancel";
    "thread/search/stream/cancel"; "thread/searchOccurrences";
    "thread/inject_items"; "thread/compact/start";
    "thread/shellCommand"; "thread/approveGuardianDeniedAction";
    "thread/backgroundTerminals/list";
    "thread/backgroundTerminals/clean";
    "thread/backgroundTerminals/terminate"; "thread/revert";
    "thread/timeline/list"; "rollout/compress"; "project/list";
    "project/read"; "project/create"; "project/import"; "project/update";
    "project/move"; "project/delete"; "threadSection/list";
    "threadSection/create"; "threadSection/update";
    "threadSection/delete"; "fs/readFile"; "fs/writeFile";
    "fs/createDirectory"; "fs/createUniqueDirectory"; "fs/getMetadata";
    "fs/readDirectory"; "fs/remove"; "fs/copy"; "fs/watch"; "fs/unwatch";
    "command/exec"; "command/exec/write"; "command/exec/terminate";
    "command/exec/resize"; "process/spawn"; "process/writeStdin";
    "process/kill"; "process/resizePty"; "skills/list";
    "skills/extraRoots/set"; "skills/config/write"; "hooks/list";
    "plugin/list"; "plugin/search"; "plugin/installed"; "app/list";
    "app/installed"; "collaborationMode/list"; "permissionProfile/list";
    "experimentalFeature/list"; "experimentalFeature/enablement/set";
    "modelProvider/list"; "modelProvider/capabilities/read";
    "modelProvider/config/write"; "modelProvider/default/set";
    "config/value/write"; "config/batchWrite"; "configRequirements/read";
    "config/mcpServer/reload"; "mcpServerStatus/list";
    "mcpServer/resource/read"; "mcpServer/tool/call";
    "mcpServer/event/stream/start"; "mcpServer/event/stream/stop";
    "environment/add"; "environment/info"; "environment/status";
    "server/diagnostics"; "account/read"; "account/logout";
    "getAuthStatus"; "getConversationSummary"; "gitDiffToRemote";
    "fuzzyFileSearch"; "fuzzyFileSearch/sessionStart";
    "fuzzyFileSearch/sessionUpdate"; "fuzzyFileSearch/sessionStop";
    "remoteControl/status/read"; "mock/experimentalMethod";
    "review/start"; "thread/realtime/listVoices";
    "windowsSandbox/readiness"; "feedback/save";
    "userVerification/status"; "userVerification/enroll"; "userVerification/delete"; "userVerification/verify"; "userVerification/cancel"; "marketplace/add"; "marketplace/remove"; "marketplace/upgrade"; "plugin/reconcile"; "plugin/read"; "plugin/skill/read"; "plugin/share/save"; "plugin/share/updateTargets"; "plugin/share/list"; "plugin/share/checkout"; "plugin/share/delete"; "app/read"; "plugin/install"; "plugin/uninstall"; "thread/realtime/start"; "thread/realtime/appendAudio"; "thread/realtime/appendText"; "thread/realtime/appendSpeech"; "thread/realtime/stop"; "thread/realtime/list"; "account/gatewayOAuth/read"; "account/gatewayOAuth/login"; "account/gatewayOAuth/cancel"; "remoteControl/enable"; "remoteControl/disable"; "remoteControl/pairing/start"; "remoteControl/pairing/status"; "remoteControl/client/list"; "remoteControl/client/revoke"; "mcpServer/oauth/login"; "windowsSandbox/setupStart"; "account/bedrock/discover"; "account/bedrock/setup"; "account/gcp/setup"; "account/bedrock/checkGovCloudRequirements"; "account/login/cancel"; "accountSession/add"; "accountSession/list"; "accountSession/switch"; "account/securitySetup/read"; "account/rateLimits/read"; "account/rateLimitResetCredit/consume"; "account/usage/read"; "account/voiceSettings/read"; "account/voiceSettings/write"; "account/workspaceMessages/read"; "account/organizationMessages/dismiss"; "account/sendAddCreditsNudgeEmail"; "externalAgentConfig/detect"; "externalAgentConfig/import"; "externalAgentConfig/import/recordHistory"; "externalAgentConfig/import/readHistories"; "thread/sample"; "thread/sample/cancel"; "thread/prediction/request"; "thread/guardianReview"; "thread/prepareApprovedPlan"; "account/login/start";
    "feedback/upload";
  ]
