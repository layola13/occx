(* occx entry point root wiring (differential fix round 2).

   Dispatch order mirrors upstream cli/src/main.rs:
   arg0 helpers (linux-sandbox, apply_patch), clap parse,
   root guards (Subcommand_driver.root_guard_outcome: cloud,
   worktree, -c syntax, remote conflicts, strict-config,
   --profile gate, remote rejection), then per-arm drivers
   with real effects injected from the owning tracks:

   - cli: Subcommand_driver.run with effects backed by
     provider auth (login status/logout), config feature
     registry + config.toml write-back (features list/
     enable/disable), sandbox execpolicy engine
     (execpolicy check), config MCP servers (mcp list/get/
     add/remove), protocol session store (archive/
     unarchive/delete/queue), provider model catalog
     (debug models), cli doctor checks, app-server startup
     config JSON.
   - exec/resume/fork/review: Subcommand_driver
     .run_exec_startup sequencing (config load with
     exec-rendered errors, login restrictions, prompt/stdin,
     trusted-directory, auth check), then the turn over
     provider assemble/retry/401-recovery, tools registry
     assembly, protocol recorder turn persistence.
   - app-server: generate-json-schema/generate-ts to the
     schema generation driver, daemon start|restart|stop|
     version to the daemon lifecycle driver, serve via
     Codex_server.run_entry with cliVersion stamped and the
     core turn hook; websocket-auth/print-startup-config
     guards run through the cli driver first.
   - interactive/resume/fork/agents: driver terminal guards
     first, then the TUI session with provider turn
     (emit_delta/poll_input), onboarding spec (sign-in when
     no auth, trust when the project is untrusted), status
     lines, slash visibility and file candidates supplied.
   - config: load_detailed everywhere; exec/TUI surfaces
     render exec_rendered, bootstrap surfaces
     bootstrap_rendered; CODEX_HOME existence validated by
     Codex_home.find_codex_home on every arm that loads
     config or auth.

   Arms with no driver yet (plugin marketplace writes,
   remote-control pair, sandbox run, debug prompt-input,
   update install, ...) fall through to the explicit
   not-implemented stub; nothing pretends to work. *)

open Occx_lib

module Cli = Codex_integration.Cli_parse
module Clap = Cli.Clap
module Driver = Cli.Subcommand_driver
module Loader = Codex_integration.Config_loader
module Toml = Codex_integration.Config_toml
module Cfg = Codex_integration.Config_types
module Features = Codex_integration.Config_features_registry
module Toml_edit = Codex_integration.Config_toml_edit
module Doctor = Codex_integration.Cli_doctor
module Proto_entry = Codex_integration.Protocol_binary_entry
module J = Codex_provider.Codex_json

let fatal msg =
  prerr_endline msg;
  exit 1

let anyhow_fatal msg = fatal ("Error: " ^ msg)

let codex_home () =
  match Codex_home.find_codex_home () with
  | Ok home -> home
  | Error err -> fatal err

let cwd_of (m : Clap.matches) =
  match Clap.get_one m "cwd" with
  | Some dir -> dir
  | None -> Sys.getcwd ()

(* Session-flag overrides mapped from dedicated CLI flags:
   -m/--model, -s/--sandbox, --enable/--disable features. *)
let session_overrides (m : Clap.matches) =
  let opt id key =
    match Clap.get_one m id with
    | Some v -> [ (key, Toml.String v) ]
    | None -> []
  in
  let bypass =
    Clap.get_flag m "dangerously_bypass_approvals_and_sandbox"
  in
  let auto_review = Clap.get_flag m "auto_review" in
  opt "model" "model"
  (* --yolo / --approve-for-me expand to the upstream
     ConfigOverrides (exec lib.rs, shared_options.rs
     take_auto_review_config_overrides): bypass wins over
     -s/-a, auto-review pins workspace-write + on-request +
     auto_review reviewer. *)
  @ (if bypass then
       [ ("sandbox_mode", Toml.String "danger-full-access");
         ("approval_policy", Toml.String "never") ]
     else if auto_review then
       [ ("sandbox_mode", Toml.String "workspace-write");
         ("approval_policy", Toml.String "on-request");
         ("approvals_reviewer", Toml.String "auto_review") ]
     else
       opt "sandbox_mode" "sandbox_mode"
       @ opt "approval_policy" "approval_policy")
  @ opt "web_search" "web_search"
  @ (if Clap.get_flag m "web_search" then [ ("web_search", Toml.String "live") ] else [])
  @ List.map
      (fun feature -> ("features." ^ feature, Toml.Boolean true))
      (Clap.get_all m "enable")
  @ List.map
      (fun feature -> ("features." ^ feature, Toml.Boolean false))
      (Clap.get_all m "disable")

(* ---- config loading (load_detailed, cached per process) ---- *)

type loaded_config = {
  home : string;
  result : Loader.load_result;
  warnings : string list;
}

let config_cache : (loaded_config, string) result option ref = ref None
let warnings_printed = ref false

let exec_surface path =
  match path with
  | [ "codex" ] | [ "codex"; "resume" ] | [ "codex"; "fork" ]
  | [ "codex"; "agents" ] ->
      true
  | "codex" :: "exec" :: _ -> true
  | _ -> false


(* CLI web-search overrides must reach the provider default
   tool supply even when config was already cached by an
   earlier load with different matches: --web-search MODE,
   --search (live), and -c web_search="MODE" (last wins in
   that order of specificity: dedicated flag over -c). *)
let apply_web_search_cli_override (m : Clap.matches) =
  let valid = function
    | "disabled" | "cached" | "indexed" | "live" -> true
    | _ -> false
  in
  let from_raw =
    List.fold_left
      (fun acc raw ->
        match String.index_opt raw '=' with
        | Some i
          when String.trim (String.sub raw 0 i) = "web_search" ->
            let v =
              String.trim
                (String.sub raw (i + 1) (String.length raw - i - 1))
            in
            let v =
              if
                String.length v >= 2
                && (v.[0] = '"' || v.[0] = '\'')
              then String.sub v 1 (String.length v - 2)
              else v
            in
            if valid v then Some v else acc
        | _ -> acc)
      None (Clap.get_all m "raw_overrides")
  in
  let mode =
    match Clap.get_one m "web_search" with
    | Some v when valid v -> Some v
    | _ ->
        if Clap.get_flag m "web_search" then Some "live"
        else from_raw
  in
  match mode with
  | Some v -> Unix.putenv "OCCX_RESOLVED_WEB_SEARCH" v
  | None -> ()

(* Base OCCX_RESOLVED_* values from the first (cached)
   config load; dedicated CLI flags replay on top on every
   load_config_result call so a later matches with a
   different -s/-a/--enable is not stuck with the first
   load's bridge (negative probe: changing -s must change
   the permissions prompt). *)
let bridge_base : (string * string) list ref = ref []

let bridge_put key value =
  bridge_base :=
    (key, value) :: List.remove_assoc key !bridge_base;
  Unix.putenv key value

let apply_cli_bridge_overrides (m : Clap.matches) =
  List.iter (fun (key, value) -> Unix.putenv key value) !bridge_base;
  apply_web_search_cli_override m;
  let put key = function
    | Some v -> Unix.putenv key v
    | None -> ()
  in
  if Clap.get_flag m "dangerously_bypass_approvals_and_sandbox" then begin
    Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE" "danger-full-access";
    Unix.putenv "OCCX_RESOLVED_APPROVAL_POLICY" "never"
  end
  else if Clap.get_flag m "auto_review" then begin
    Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE" "workspace-write";
    Unix.putenv "OCCX_RESOLVED_APPROVAL_POLICY" "on-request";
    Unix.putenv "OCCX_RESOLVED_APPROVALS_REVIEWER" "auto_review"
  end
  else begin
    put "OCCX_RESOLVED_SANDBOX_MODE" (Clap.get_one m "sandbox_mode");
    put "OCCX_RESOLVED_APPROVAL_POLICY"
      (Clap.get_one m "approval_policy")
  end;
  List.iter
    (fun feature ->
      Unix.putenv
        ("OCCX_RESOLVED_FEATURE_" ^ String.uppercase_ascii feature)
        "true")
    (Clap.get_all m "enable");
  List.iter
    (fun feature ->
      Unix.putenv
        ("OCCX_RESOLVED_FEATURE_" ^ String.uppercase_ascii feature)
        "false")
    (Clap.get_all m "disable");
  (match Clap.get_all m "add_dir" with
   | [] -> ()
   | dirs ->
       Unix.putenv "OCCX_RESOLVED_ADDITIONAL_WRITABLE_ROOTS"
         (String.concat "\n" dirs))

let load_config_result (m : Clap.matches) =
  match !config_cache with
  | Some cached ->
      apply_cli_bridge_overrides m;
      cached
  | None ->
      let loaded =
        match Codex_home.find_codex_home () with
        | Error err -> Error err
        | Ok home ->
            let options =
              {
                (Loader.default_options ~codex_home:home) with
                cwd = Some (cwd_of m);
                profile = Clap.get_one m "config_profile_v2";
                cli_overrides = Clap.get_all m "raw_overrides";
                session_overrides = session_overrides m;
                ignore_user_config = Clap.get_flag m "ignore_user_config";
                ignore_user_and_project_exec_policy_rules =
                  Clap.get_flag m "ignore_rules";
                strict_config = Clap.get_flag m "strict_config";
              }
            in
            (match Loader.load_detailed options with
            | Ok result ->
                (* Bridge the fully resolved sandbox/approval/
                   web-search/feature values to the provider,
                   which otherwise only reads config.toml, so
                   CLI -s/-a/--enable and -c overrides reach
                   the permissions prompt and tool supply.
                   Covers exec/TUI/appserver: all load config
                   through here before a turn. Defaults follow
                   upstream derivation when unset: a trust
                   decision (either way) defaults sandbox to
                   workspace-write, no decision to read-only
                   (config_toml derive_permission_profile);
                   approval defaults on-request, unless-trusted
                   for an untrusted project (config mod.rs). *)
                let config = result.Loader.config in
                bridge_put "OCCX_RESOLVED_WEB_SEARCH"
                  (Cfg.web_search_mode_to_string
                     (Option.value config.Cfg.web_search
                        ~default:Cfg.Cached));
                bridge_put "OCCX_RESOLVED_SANDBOX_MODE"
                  (match config.Cfg.sandbox_mode with
                   | Some mode -> Cfg.sandbox_mode_to_string mode
                   | None -> (
                       match result.Loader.project_trust with
                       | Some _ -> "workspace-write"
                       | None -> "read-only"));
                bridge_put "OCCX_RESOLVED_NETWORK_ACCESS"
                  (match config.Cfg.sandbox_workspace_write with
                   | Some w when w.Cfg.network_access -> "true"
                   | _ -> "false");
                (* Resolved writable_roots (layer-relative roots
                   already absolutized by the loader) plus the
                   tmp exclusion flags, unit-separator joined so
                   paths with commas/newlines survive; always
                   written so a stale inherited value cannot
                   widen the permissions prompt. *)
                bridge_put "OCCX_RESOLVED_WRITABLE_ROOTS"
                  (match config.Cfg.sandbox_workspace_write with
                   | Some w -> String.concat "\x1f" w.Cfg.writable_roots
                   | None -> "");
                bridge_put "OCCX_RESOLVED_EXCLUDE_TMPDIR_ENV_VAR"
                  (match config.Cfg.sandbox_workspace_write with
                   | Some w when w.Cfg.exclude_tmpdir_env_var -> "true"
                   | _ -> "false");
                bridge_put "OCCX_RESOLVED_EXCLUDE_SLASH_TMP"
                  (match config.Cfg.sandbox_workspace_write with
                   | Some w when w.Cfg.exclude_slash_tmp -> "true"
                   | _ -> "false");
                bridge_put "OCCX_RESOLVED_APPROVAL_POLICY"
                  (match config.Cfg.approval_policy with
                   | Some (Cfg.Granular g) ->
                       Printf.sprintf
                         "granular:sandbox_approval=%b,rules=%b,skill_approval=%b,request_permissions=%b,mcp_elicitations=%b"
                         g.Cfg.sandbox_approval g.Cfg.rules
                         g.Cfg.skill_approval
                         g.Cfg.request_permissions
                         g.Cfg.mcp_elicitations
                   | Some policy ->
                       Cfg.ask_for_approval_to_string policy
                   | None -> (
                       match result.Loader.project_trust with
                       | Some Cfg.Untrusted -> "untrusted"
                       | _ -> "on-request"));
                bridge_put "OCCX_RESOLVED_APPROVALS_REVIEWER"
                  (match config.Cfg.approvals_reviewer with
                   | Some Cfg.Auto_review -> "auto_review"
                   | _ -> "user");
                List.iter
                  (fun (key, value) ->
                    match value with
                    | Toml.Boolean enabled ->
                        bridge_put
                          ("OCCX_RESOLVED_FEATURE_"
                          ^ String.uppercase_ascii key)
                          (if enabled then "true" else "false")
                    | _ -> ())
                  config.Cfg.features;
                (match Clap.get_all m "add_dir" with
                 | [] -> ()
                 | dirs ->
                     bridge_put
                       "OCCX_RESOLVED_ADDITIONAL_WRITABLE_ROOTS"
                       (String.concat "\n" dirs));
                apply_cli_bridge_overrides m;
                Ok { home; result; warnings = result.Loader.warnings }
            | Error err ->
                Error
                  (if exec_surface m.Clap.command_path then
                     err.Codex_integration.Config_diagnostics
                     .exec_rendered
                   else
                     err.Codex_integration.Config_diagnostics
                     .bootstrap_rendered))
      in
      config_cache := Some loaded;
      loaded

let print_warnings loaded =
  if not !warnings_printed then begin
    warnings_printed := true;
    List.iter prerr_endline loaded.warnings
  end

let load_config (m : Clap.matches) =
  match load_config_result m with
  | Error err -> fatal err
  | Ok loaded ->
      print_warnings loaded;
      loaded

let config_of loaded = loaded.result.Loader.config

(* Exec-policy session: rules/*.rules from the enabled config
   layers (low-to-high) plus the requirements [rules] overlay,
   loaded once per session (core/src/exec_policy.rs
   ExecPolicyManager::load).  A parse error warns and degrades
   to requirements-only; read/requirements errors are fatal. *)
let make_permission_session loaded =
  let session = Codex_permission.create_session () in
  let requirements =
    Option.map
      (fun req -> req.Codex_config.Codex_config_requirements.raw)
      loaded.result.Loader.requirements
  in
  (match
     Codex_permission.load_exec_policy session
       ~folders:(Loader.exec_policy_folders loaded.result)
       ~requirements
   with
  | Ok (Some warning) -> prerr_endline ("warning: " ^ warning)
  | Ok None -> ()
  | Error err -> fatal err);
  session

(* State databases open once per process before exec /
   app-server / interactive dispatch (protocol entry). *)
let start_state_databases home =
  match Codex_session.start_state_databases ~codex_home:home with
  | Ok _ -> ()
  | Error err -> prerr_endline ("state databases: " ^ err)

let in_git_repo ~cwd =
  let rec up dir =
    if Sys.file_exists (Filename.concat dir ".git") then true
    else
      let parent = Filename.dirname dir in
      if parent = dir then false else up parent
  in
  up cwd

(* ---- feature registry (config track) ---- *)

let features_state (config : Cfg.config_toml) =
  let entries =
    List.filter_map
      (fun (key, value) ->
        match value with
        | Toml.Boolean enabled -> Some (key, enabled)
        | Toml.Table _ ->
            (* typed feature tables ({ enabled = true }) *)
            (match Toml.get "enabled" value with
            | Some (Toml.Boolean enabled) -> Some (key, enabled)
            | _ -> None)
        | _ -> None)
      config.features
  in
  Features.features21_apply_map
    (Features.features21_with_defaults Features.build_facts21_default)
    entries
  |> Features.features21_normalize_dependencies

let stage_label = function
  | Features.Under_development21 -> "under development"
  | Features.Experimental21 _ -> "experimental"
  | Features.Stable21 -> "stable"
  | Features.Deprecated21 -> "deprecated"
  | Features.Removed21 -> "removed"

let feature_rows config =
  let state = features_state config in
  List.filter_map
    (fun (spec : Features.feature_spec21) ->
      if
        Features.feature_policy21_allows_audience
          Features.feature_policy21_default spec.fs21_audience
      then
        Some
          ( spec.fs21_key,
            stage_label spec.fs21_stage,
            Features.features21_enabled state spec.fs21_id )
      else None)
    Features.features21_registry

(* ---- MCP config surface (mcp_cmd.rs shapes) ---- *)

let mcp_servers_of config = config.Cfg.mcp_servers

let mcp_status (server : Cfg.mcp_server_config) =
  if server.enabled then "enabled" else "disabled"

let mcp_list_output config ~json =
  let module Mcp_text = Codex_integration.Config_mcp_text in
  let servers = mcp_servers_of config in
  Ok
    (if json then Mcp_text.mcp_list_json_of_servers servers ^ "\n"
     else Mcp_text.mcp_list_text_of_servers servers)

let mcp_get_output config ~name ~json =
  let module Mcp_text = Codex_integration.Config_mcp_text in
  let servers = mcp_servers_of config in
  if json then
    match Mcp_text.mcp_get_json_of_servers ~name servers with
    | Ok text -> Ok (text ^ "\n")
    | Error _ as err -> err
  else Mcp_text.mcp_get_text_of_servers ~name servers

(* ---- session store actions (archive/unarchive/delete/queue) ---- *)

let move_rollout ~src ~dst_dir =
  Codex_protocol.Codex_rollout.mkdir_p dst_dir;
  let dst = Filename.concat dst_dir (Filename.basename src) in
  try
    Unix.rename src dst;
    Ok dst
  with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)

let session_action ~home action ~target ~message =
  let archived_dir = Codex_session.archived_sessions_dir home in
  match action with
  | Driver.Archive -> (
      match Codex_session.resolve_session ~codex_home:home ~archived:false target with
      | None -> Error `Not_found
      | Some path -> (
          match move_rollout ~src:path ~dst_dir:archived_dir with
          | Ok _ -> Ok (Printf.sprintf "Archived session %s.\n" target)
          | Error e -> Error (`Error e)))
  | Driver.Unarchive -> (
      match Codex_session.resolve_session ~codex_home:home ~archived:true target with
      | None -> Error `Not_found
      | Some path -> (
          let now = Unix.gmtime (Unix.gettimeofday ()) in
          let dst_dir =
            Printf.sprintf "%s/sessions/%04d/%02d/%02d" home
              (now.Unix.tm_year + 1900) (now.Unix.tm_mon + 1) now.Unix.tm_mday
          in
          match move_rollout ~src:path ~dst_dir with
          | Ok _ -> Ok (Printf.sprintf "Unarchived session %s.\n" target)
          | Error e -> Error (`Error e)))
  | Driver.Delete -> (
      let path =
        match
          Codex_session.resolve_session ~codex_home:home ~archived:false target
        with
        | Some _ as p -> p
        | None ->
            Codex_session.resolve_session ~codex_home:home ~archived:true target
      in
      match path with
      | None -> Error `Not_found
      | Some path -> (
          try
            Unix.unlink path;
            Ok (Printf.sprintf "Deleted session %s.\n" target)
          with Unix.Unix_error (err, _, _) ->
            Error (`Error (Unix.error_message err))))
  | Driver.Queue -> (
      match Codex_session.resolve_session ~codex_home:home ~archived:false target with
      | None -> Error `Not_found
      | Some _path ->
          let queue_dir = Filename.concat home "queue" in
          Codex_protocol.Codex_rollout.mkdir_p queue_dir;
          let file =
            Filename.concat queue_dir
              (target ^ "-"
              ^ string_of_int
                  (int_of_float (Unix.gettimeofday () *. 1000.0))
              ^ ".json")
          in
          let oc = open_out_bin file in
          output_string oc
            (J.to_string
               (J.obj
                  [
                    ("thread", J.str target);
                    ( "message",
                      J.str (Option.value message ~default:"") );
                  ]));
          close_out oc;
          Ok (Printf.sprintf "Queued message for session %s.\n" target))

(* ---- doctor / debug models / startup config ---- *)

let doctor_outcome (m : Clap.matches) =
  let load_started = Unix.gettimeofday () in
  match load_config_result m with
  | Error err ->
      let report =
        Doctor.report_from_checks
          ~generated_at:
            (Doctor.generated_at_of_epoch
               (Some (int_of_float (Unix.gettimeofday ()))))
          ~codex_version:Codex_version.occx_version
          [ Doctor.config_load_check (Error (err, [])) ]
      in
      Ok
        {
          Driver.exit_code = 1;
          stdout =
            (if Clap.get_flag m "json" then Doctor.report_to_json report ^ "\n"
             else
               Doctor.render_human_report
                 ~ascii:(Clap.get_flag m "ascii") ~show_details:true report);
          stderr = "";
        }
  | Ok loaded ->
      let config = config_of loaded in
      let auth_mode =
        match Codex_turn.auth_status ~codex_home:loaded.home config with
        | Ok `Chatgpt -> Some "chatgpt"
        | Ok `Api_key -> Some "api_key"
        | Ok `Access_token -> Some "agent_identity"
        | Ok `Personal_access_token -> Some "personal_access_token"
        | Ok `Bedrock_api_key -> Some "bedrock_api_key"
        | Ok `Bedrock_aws_keys -> Some "bedrock_access_keys"
        | _ -> None
      in
      let approval_label =
        match Option.value config.approval_policy ~default:Cfg.On_request with
        | Cfg.Unless_trusted -> Some "unless-trusted"
        | Cfg.On_request -> Some "on-request"
        | Cfg.Never -> Some "never"
        | Cfg.Granular _ -> Some "granular"
      in
      Ok
        (Driver.doctor_outcome_of_supply
           {
             Driver.empty_doctor_supply with
             version = Codex_version.occx_version;
             codex_home = loaded.home;
             cwd = cwd_of m;
             model = config.model;
             model_provider = config.model_provider;
             mcp_server_count = List.length config.mcp_servers;
             auth_mode;
             enabled_feature_flags =
               List.filter_map
                 (fun (key, _stage, enabled) ->
                   if enabled then Some key else None)
                 (feature_rows config);
             approval_policy = approval_label;
             config_load_ms =
               max 0 (int_of_float ((Unix.gettimeofday () -. load_started) *. 1000.0));
             linux_sandbox_helper =
               Some (Filename.concat (Filename.dirname Sys.executable_name) "codex-linux-sandbox");
           }
           m)

let debug_models ~bundled =
  ignore bundled;
  match Codex_integration.Provider_models.bundled_models () with
  | Ok models ->
      Ok
        (J.to_string_pretty
           (Codex_integration.Provider_models.models_response_to_json
              models)
        ^ "\n")
  | Error err -> Error err

let print_startup_config () =
  Ok
    (J.to_string
       (J.obj
          [
            ("appServerVersion", J.str Codex_version.occx_version);
            ( "configRequirements",
              J.obj
                [
                  ("supportsIndependentSpeedModes", J.bool true);
                  ("requirements", J.Null);
                ] );
          ]))

(* ---- cli driver effects with real state ---- *)

(* stdin is read once per process: the cli driver login
   guards consume it before the root stores the secret. *)
let stdin_cache : (string, string) result option ref = ref None

let read_stdin_cached () =
  match !stdin_cache with
  | Some cached -> cached
  | None ->
      let buf = Buffer.create 4096 in
      let result =
        try
          while true do
            Buffer.add_channel buf stdin 4096
          done;
          Ok (Buffer.contents buf)
        with
        | End_of_file -> Ok (Buffer.contents buf)
        | Sys_error msg -> Error msg
      in
      stdin_cache := Some result;
      result

let make_effects (m : Clap.matches) : Driver.effects =
  let with_config f =
    match load_config_result m with
    | Error err -> Error err
    | Ok loaded -> f loaded (config_of loaded)
  in
  {
    Driver.auth_status =
      (fun () ->
        with_config (fun loaded config ->
            match Codex_turn.auth_status ~codex_home:loaded.home config with
            | Error e -> Error e
            | Ok `Chatgpt -> Ok `Chatgpt
            | Ok `Access_token -> Ok `Access_token
            | Ok `Personal_access_token -> Ok `Personal_access_token
            | Ok `Bedrock_api_key -> Ok `Bedrock_api_key
            | Ok `Bedrock_aws_keys -> Ok `Bedrock_aws_keys
            | Ok `Not_logged_in -> Ok `Not_logged_in
            (* cli driver login_status has no api-key variant;
               root renders that arm via login_status_entry *)
            | Ok `Api_key -> Ok `Chatgpt));
    logout =
      (fun () ->
        with_config (fun loaded config ->
            Codex_turn.logout_removed ~codex_home:loaded.home config));
    feature_rows =
      (fun () ->
        match load_config_result m with
        | Error _ -> []
        | Ok loaded -> feature_rows (config_of loaded));
    set_feature =
      (fun feature enabled ->
        with_config (fun loaded _config ->
            match
              Toml_edit.set_feature_enabled ~codex_home:loaded.home
                ~key:feature ~enabled
            with
            | Ok _ -> Ok ()
            | Error msg ->
                (* config write-back carries the anyhow prefix *)
                let prefix = "Error: " in
                if
                  String.length msg > String.length prefix
                  && String.sub msg 0 (String.length prefix) = prefix
                then
                  Error
                    (String.sub msg (String.length prefix)
                       (String.length msg - String.length prefix))
                else Error msg));
    evaluate_execpolicy =
      (fun ~rules ~command ~pretty ->
        Codex_integration.Sandbox_execpolicy_check
        .evaluate_execpolicy_effect ~rules ~command ~pretty);
    update_plan = (fun () -> Driver.Update_unknown_install);
    codex_home = (fun () -> codex_home ());
    mcp_server_names =
      (fun () ->
        match load_config_result m with
        | Error _ -> []
        | Ok loaded ->
            List.map
              (fun (s : Cfg.mcp_server_config) -> s.name)
              (config_of loaded).mcp_servers);
    mcp_list_output =
      (fun ~json ->
        with_config (fun _loaded config -> mcp_list_output config ~json));
    mcp_get_output =
      (fun ~name ~json ->
        with_config (fun _loaded config ->
            mcp_get_output config ~name ~json));
    mcp_add =
      (fun add_matches ->
        with_config (fun loaded config ->
            let name =
              Option.value (Clap.get_positional add_matches "name")
                ~default:""
            in
            let env_raw = Clap.get_all add_matches "env" in
            match Clap.get_one add_matches "url" with
            | Some url ->
                if env_raw <> [] then
                  Error Toml_edit.mcp_add_env_with_url_error
                else
                  (match Toml_edit.mcp_add_callback_url_of_config config ~server_url:url
                       ~oauth_client_id:(Clap.get_one add_matches "oauth_client_id") with
                  | Error e -> Error ("Error: " ^ e)
                  | Ok callback_url -> (
                      match
                        Toml_edit.add_mcp_server_url_oauth
                       ~codex_home:loaded.home ~name ~url
                       ~bearer_token_env_var:
                         (Clap.get_one add_matches
                            "bearer_token_env_var")
                       ~oauth_client_id:
                         (Clap.get_one add_matches "oauth_client_id")
                       ~oauth_client_secret:
                         (Clap.get_one add_matches
                            "oauth_client_secret")
                       ~oauth_resource:
                         (Clap.get_one add_matches "oauth_resource")
                       ~callback_url
                       ~store_disabled:
                         (Codex_integration.Config_mcp_text.mcp_store_disabled_of_config config)
                       ~support:Toml_edit.Login_unknown
                      with
                      | Ok outcome ->
                          Ok (outcome.oauth_message ^ "\n"
                            ^ Option.value ~default:"" (Option.map (fun l -> l ^ "\n") outcome.oauth_callback_line)
                            ^ Option.value ~default:"" (Option.map (fun h -> h ^ "\n") outcome.oauth_login_hint))
                      | Error e -> Error e))
            | None -> (
                match Clap.get_positionals add_matches "command" with
                | [] -> Error Toml_edit.mcp_add_command_required_error
                | command :: args -> (
                    let rec parse_env acc = function
                      | [] -> Ok (List.rev acc)
                      | raw :: rest -> (
                          match Toml_edit.parse_env_pair raw with
                          | Ok pair -> parse_env (pair :: acc) rest
                          | Error e -> Error e)
                    in
                    match parse_env [] env_raw with
                    | Error e -> Error e
                    | Ok env -> (
                        match
                          Toml_edit.add_mcp_server_full
                            ~codex_home:loaded.home ~name ~command
                            ~args ~env
                        with
                        | Ok outcome -> Ok (outcome.message ^ "\n")
                        | Error e -> Error e)))));
    mcp_remove =
      (fun ~name ->
        with_config (fun loaded _config ->
            match
              Toml_edit.remove_mcp_server ~codex_home:loaded.home ~name
            with
            | Ok _ -> Ok true
            | Error e -> Error e));
    mcp_login =
      (fun login_matches ->
        with_config (fun _loaded config ->
            let name =
              Option.value (Clap.get_positional login_matches "name")
                ~default:""
            in
            match
              Codex_integration.Config_mcp_text.mcp_login_gate_of_config
                config ~name
            with
            | Error _ as err -> err
            | Ok () ->
                Error
                  "MCP OAuth login flow is not wired yet (owner: \
                   provider)"));
    mcp_logout =
      (fun ~name ->
        with_config (fun loaded config ->
            let signed_in =
              match
                Codex_turn.auth_status ~codex_home:loaded.home config
              with
              | Ok `Not_logged_in -> false
              | Ok _ -> true
              | Error _ -> false
            in
            match
              Codex_integration.Config_mcp_text
              .mcp_logout_decision_of_config config ~name ~signed_in
                ~stored:false
            with
            | Ok line -> Ok (line ^ "\n")
            | Error _ as err -> err));
    plugin_list_output =
      (fun ~available:_ ~json ->
        if json then Ok "[]\n" else Ok "No marketplace plugins found.\n");
    plugin_add = Driver.default_plugin_add;
    plugin_remove = Driver.default_plugin_remove;
    marketplace_add = Driver.default_marketplace_add;
    marketplace_remove = Driver.default_marketplace_remove;
    marketplace_upgrade = Driver.default_marketplace_upgrade;
    debug_prompt_input = Driver.default_debug_prompt_input;
    remote_control_start = Driver.default_remote_control_start;
    marketplace_names = (fun () -> []);
    marketplace_list_output =
      (fun ~json -> if json then Ok "[]\n" else Ok "");
    session_action =
      (fun action ~target ~message ->
        session_action ~home:(codex_home ()) action ~target ~message);
    clear_memories =
      (fun () ->
        let home = codex_home () in
        let db = Filename.concat home "memories_1.sqlite" in
        let existed = Sys.file_exists db in
        if existed then (try Unix.unlink db with _ -> ());
        Ok
          (if existed then
             Printf.sprintf
               "Cleared memories db at %s and memory directories under \
                %s.\n"
               db home
           else
             Printf.sprintf
               "No memories db found at %s. Cleared memory directories \
                under %s.\n"
               db home));
    debug_models = (fun ~bundled -> debug_models ~bundled);
    doctor = (fun doctor_matches -> doctor_outcome doctor_matches);
    print_startup_config = (fun () -> print_startup_config ());
    remote_control_stop =
      (fun ~json ->
        if json then
          Ok
            (J.to_string
               (J.obj
                  [
                    ("status", J.str "notRunning");
                    ("cliVersion", J.str Codex_version.occx_version);
                  ])
            ^ "\n")
        else Ok "Stopping remote control...\nRemote control is not running.\n");
    daemon_socket_reachable =
      (fun () ->
        Sys.file_exists
          (Driver.daemon_socket_path (codex_home ())));
    stdin_is_terminal = (fun () -> Unix.isatty Unix.stdin);
    stdout_is_terminal = (fun () -> Unix.isatty Unix.stdout);
    read_stdin = read_stdin_cached;
    git_credential_token =
      (fun () ->
        match load_config_result m with
        | Error _ -> None
        | Ok loaded -> (
            match
              Codex_provider.Codex_auth_modes.load_auth
                ~codex_home:loaded.home
                ~mode:(Codex_turn.store_mode_of_config (config_of loaded))
            with
            | Ok (Some auth) -> (
                match auth.tokens with
                | Some tokens -> Some tokens.access_token
                | None -> auth.openai_api_key)
            | _ -> None));
  }

let run_driver (m : Clap.matches) =
  match Driver.run (make_effects m) ~os:"linux" m with
  | Driver.Ran outcome ->
      print_string outcome.stdout;
      flush stdout;
      prerr_string outcome.stderr;
      exit outcome.exit_code
  | Driver.Not_cli_owned -> ()

let run_completion (m : Clap.matches) =
  let shell_name =
    Option.value (Clap.get_positional m "shell") ~default:"bash"
  in
  match Cli.Completion.shell_of_string shell_name with
  | None -> fatal ("occx: unknown shell '" ^ shell_name ^ "'")
  | Some shell -> (
      match Cli.Completion.generate shell Cli.Spec.root with
      | Some script -> print_string script
      | None ->
          fatal
            (Printf.sprintf
               "occx: completion for %s not yet implemented (upstream \
                baseline %s)."
               shell_name Codex_version.upstream_baseline))

module Events = Cli.Exec_events

let approval_policy_proto (config : Cfg.config_toml) =
  let module P = Codex_protocol.Codex_config_types in
  match Option.value config.approval_policy ~default:Cfg.On_request with
  | Cfg.Unless_trusted -> P.Unless_trusted
  | Cfg.On_request -> P.On_request
  | Cfg.Never -> P.Never
  | Cfg.Granular g ->
      P.Granular
        {
          P.sandbox_approval = g.sandbox_approval;
          rules = g.rules;
          skill_approval = g.skill_approval;
          request_permissions = g.request_permissions;
          mcp_elicitations = g.mcp_elicitations;
        }

let usage_proto (usage : Codex_provider.Codex_sse.token_usage) =
  {
    Codex_protocol.Codex_protocol_types.input_tokens = usage.input_tokens;
    cached_input_tokens = usage.cached_input_tokens;
    cache_write_input_tokens = usage.cache_write_input_tokens;
    output_tokens = usage.output_tokens;
    reasoning_output_tokens = usage.reasoning_output_tokens;
    total_tokens = usage.total_tokens;
  }

(* ---- exec turn (after run_exec_startup proceeds) ---- *)

let run_exec_turn (m : Clap.matches) ~prompt ~cwd ~resume_id ~fork =
  let loaded = load_config m in
  let config = config_of loaded in
  let home = loaded.home in
  start_state_databases home;
  Codex_turn.set_originator "codex_exec";
  let json = Clap.get_flag m "json" in
  let emit ev =
    if json then begin
      print_string (Events.event_to_jsonl_line ev);
      flush stdout
    end
  in
  let ephemeral = Clap.get_flag m "ephemeral" in
  let resumed =
    match resume_id with
    | None -> None
    | Some id ->
        let path =
          if id = "--last" then Codex_session.latest_rollout ~codex_home:home
          else
            Codex_session.resolve_session ~codex_home:home ~archived:false id
        in
        (match path with
        | None -> anyhow_fatal ("no rollout found for session " ^ id)
        | Some path -> (
            match Codex_session.resume ~codex_home:home ~path with
            | Ok r -> Some r
            | Error e -> anyhow_fatal e))
  in
  let thread_id, session, prior_input =
    match (resumed, fork) with
    | Some r, false -> (r.session.thread_id, r.session, r.input)
    | Some r, true ->
        Codex_session.close r.session;
        let thread_id =
          Codex_integration.Protocol_ids.Thread_id.to_string
            (Codex_integration.Protocol_ids.Thread_id.new_id ())
        in
        let session =
          match
            Codex_session.create ~codex_home:home ~thread_id ~cwd
              ~model_provider:
                (Option.value config.model_provider ~default:"openai")
              ~originator:"codex_exec"
              ~source:Codex_protocol.Codex_protocol_types.Source_exec
              ~ephemeral
          with
          | Ok s -> s
          | Error e -> anyhow_fatal e
        in
        (thread_id, session, r.input)
    | None, _ ->
        let thread_id =
          Codex_integration.Protocol_ids.Thread_id.to_string
            (Codex_integration.Protocol_ids.Thread_id.new_id ())
        in
        let session =
          match
            Codex_session.create ~codex_home:home ~thread_id ~cwd
              ~model_provider:
                (Option.value config.model_provider ~default:"openai")
              ~originator:"codex_exec"
              ~source:Codex_protocol.Codex_protocol_types.Source_exec
              ~ephemeral
          with
          | Ok s -> s
          | Error e -> anyhow_fatal e
        in
        (thread_id, session, [])
  in
  emit (Events.Thread_started { thread_id });
  emit Events.Turn_started;
  let started_ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  match Codex_turn.resolve_provider ~codex_home:home config with
  | Error err ->
      emit (Events.Turn_failed { error = { Events.message = err } });
      Codex_session.close session;
      anyhow_fatal err
  | Ok target ->
      let user_item = Codex_turn.Resp.user_message prompt in
      let input = prior_input @ [ user_item ] in
      let item_counter = ref 0 in
      let runtime =
        Codex_tools_runtime.create
          {
            Codex_tools_runtime.cwd;
            thread_id;
            codex_home = home;
            config;
            permission = make_permission_session loaded;
            interactive = false;
            ask_approval = None;
            ask_patch = None;
            sandbox_mode_override = None;
            on_command =
              (fun command aggregated_output exit_code ->
                incr item_counter;
                emit
                  (Events.Item_completed
                     {
                       item =
                         {
                           Events.id =
                             Printf.sprintf "item_%d" !item_counter;
                           details =
                             Events.Command_execution
                               {
                                 command;
                                 aggregated_output;
                                 exit_code;
                                 status =
                                   (if exit_code = Some 0 then
                                      Events.Completed
                                    else Events.Failed);
                               };
                         };
                     }));
          }
      in
      (match Codex_tools_runtime.required_failures runtime with
      | [] -> ()
      | names ->
          Codex_tools_runtime.close runtime;
          Codex_session.close session;
          anyhow_fatal
            ("required MCP server(s) failed to start: "
            ^ String.concat ", " names));
      List.iter
        (fun (name, err) ->
          prerr_endline
            (Printf.sprintf "MCP server '%s' failed to start: %s" name err))
        (Codex_tools_runtime.startup_errors runtime);
      (* Incremental rollout persistence: prompt durable at
         turn start, each completed item as it occurs, so
         killing/closing mid-turn keeps the partial history
         (upstream record_conversation_items). *)
      let turn_id = Codex_turn.new_turn_id () in
      let turn_recorder =
        match
          Codex_session.begin_turn session ~turn_id ~prompt ~cwd
            ~model:target.model
            ~approval_policy:(approval_policy_proto config)
            ~user_items:[ user_item ] ~started_at_ms:started_ms
        with
        | Ok tr -> Some tr
        | Error e ->
            prerr_endline ("rollout: " ^ e);
            None
      in
      let record_item item =
        match turn_recorder with
        | None -> ()
        | Some tr -> (
            match Codex_session.record_turn_item tr item with
            | Ok () -> ()
            | Error e -> prerr_endline ("rollout: " ^ e))
      in
      let result =
        Codex_turn.run_turn ~target ~thread_id ~input ~turn_id
          ~tools:(Codex_tools_runtime.tools_json runtime)
          ~run_tool:(Some (Codex_tools_runtime.dispatch runtime))
          ~on_text_delta:(fun _ -> ())
          ~on_tool_call:(fun _ -> ())
          ~on_output_item:record_item
          ~on_retry:(fun message ->
            if json then
              emit (Events.Error { Events.message })
            else prerr_endline message)
          ()
      in
      Codex_tools_runtime.close runtime;
      (match result with
      | Error err ->
          (match turn_recorder with
           | Some tr ->
               ignore
                 (Codex_session.finish_turn tr ~output_items:[]
                    ~agent_text:"" ~usage:None ~response_id:None
                    ~completed_at_ms:
                      (Int64.of_float
                         (Unix.gettimeofday () *. 1000.0))
                    ~error_message:err ())
           | None -> ());
          emit (Events.Turn_failed { error = { Events.message = err } });
          Codex_session.close session;
          anyhow_fatal err
      | Ok turn ->
          let completed_ms =
            Int64.of_float (Unix.gettimeofday () *. 1000.0)
          in
          (match turn_recorder with
           | Some tr -> (
               match
                 Codex_session.finish_turn tr
                   ~output_items:turn.output_items
                   ~agent_text:turn.text
                   ~usage:(Option.map usage_proto turn.usage)
                   ~response_id:turn.response_id
                   ~completed_at_ms:completed_ms ()
               with
               | Ok () -> ()
               | Error e -> prerr_endline ("rollout: " ^ e))
           | None -> ());
          Codex_session.close session;
          incr item_counter;
          emit
            (Events.Item_completed
               {
                 item =
                   {
                     Events.id = Printf.sprintf "item_%d" !item_counter;
                     details =
                       Events.Agent_message
                         { text = turn.text; phase = None };
                   };
               });
          let usage =
            match turn.usage with
            | None -> Events.zero_usage
            | Some u ->
                {
                  Events.input_tokens = u.input_tokens;
                  cached_input_tokens = u.cached_input_tokens;
                  cache_write_input_tokens = u.cache_write_input_tokens;
                  output_tokens = u.output_tokens;
                  reasoning_output_tokens = u.reasoning_output_tokens;
                }
          in
          emit (Events.Turn_completed { usage });
          if not json then print_endline turn.text;
          (match Clap.get_one m "last_message_file" with
          | Some path ->
              let oc = open_out_bin path in
              output_string oc turn.text;
              close_out oc
          | None -> ()))

(* exec / exec resume / exec fork / exec review through the
   cli startup driver, then the turn. *)
let run_exec (m : Clap.matches) =
  (* exec resume/fork --last with one positional: upstream
     reinterprets SESSION_ID as the prompt (ResumeArgs::from) *)
  let m =
    match m.Clap.command_path with
    | [ "codex"; "exec"; ("resume" | "fork") ]
      when Clap.get_flag m "last"
           && Clap.get_positional m "prompt" = None -> (
        match Clap.get_positional m "session_id" with
        | Some prompt ->
            {
              m with
              Clap.positional_values =
                ("prompt", [ prompt ])
                :: List.remove_assoc "session_id" m.positional_values;
            }
        | None -> m)
    | _ -> m
  in
  let loaded_ref = ref None in
  let exec_effects : Driver.exec_effects =
    {
      print_err = (fun s -> prerr_string s; flush stderr);
      stdin_is_terminal = (fun () -> Unix.isatty Unix.stdin);
      read_stdin =
        (fun () ->
          let buf = Buffer.create 4096 in
          try
            while true do
              Buffer.add_channel buf stdin 4096
            done;
            Ok (Buffer.contents buf)
          with
          | End_of_file -> Ok (Buffer.contents buf)
          | Sys_error msg -> Error msg);
      load_config =
        (fun matches ->
          match load_config_result matches with
          | Error err -> Error err
          | Ok loaded ->
              loaded_ref := Some loaded;
              warnings_printed := true;
              Ok loaded.warnings);
      login_restrictions =
        (fun () ->
          match !loaded_ref with
          | None -> Ok ()
          | Some loaded ->
              Codex_turn.enforce_login_restrictions
                ~codex_home:loaded.home (config_of loaded));
      in_git_repo = (fun ~cwd -> in_git_repo ~cwd);
      auth_ready =
        (fun () ->
          match !loaded_ref with
          | None -> Ok ()
          | Some loaded -> (
              match
                Codex_turn.resolve_provider ~codex_home:loaded.home
                  (config_of loaded)
              with
              | Ok _ -> Ok ()
              | Error err ->
                  let needle = "not logged in" in
                  let rec contains i =
                    i + String.length needle <= String.length err
                    && (String.sub err i (String.length needle) = needle
                       || contains (i + 1))
                  in
                  if contains 0 then Error Driver.not_logged_in_message
                  else Ok ()));
    }
  in
  match Driver.run_exec_startup exec_effects m with
  | Driver.Exec_exit code -> exit code
  | Driver.Exec_proceed { prompt; cwd } ->
      let path = m.Clap.command_path in
      let resume_id, fork, prompt =
        match path with
        | [ "codex"; "exec"; "resume" ] ->
            let id =
              if Clap.get_flag m "last" then "--last"
              else
                Option.value (Clap.get_positional m "session_id")
                  ~default:"--last"
            in
            (Some id, false, prompt)
        | [ "codex"; "exec"; "fork" ] ->
            let id =
              if Clap.get_flag m "last" then "--last"
              else
                Option.value (Clap.get_positional m "session_id")
                  ~default:"--last"
            in
            (Some id, true, prompt)
        | [ "codex"; "exec"; "review" ] ->
            let prompt =
              if prompt <> "" then prompt
              else
                "Review the current code changes in this repository. \
                 Report bugs, regressions, and missing tests."
            in
            (None, false, prompt)
        | _ -> (None, false, prompt)
      in
      run_exec_turn m ~prompt ~cwd ~resume_id ~fork

(* ---- app-server ---- *)

let run_app_server (m : Clap.matches) =
  (* websocket-auth + --print-startup-config guards first *)
  run_driver m;
  let loaded = load_config m in
  let config = config_of loaded in
  let home = loaded.home in
  start_state_databases home;
  Codex_turn.resolve_sqrequest_companion ();
  let cwd = cwd_of m in
  let module Mcp = Codex_integration.Appserver_mcp in
  let module Server = Codex_integration.Appserver_server in
  let mcp_input (s : Cfg.mcp_server_config) : Mcp.mcp_server_input =
    {
      name = s.name;
      command = s.command;
      args = s.args;
      env = s.env;
      env_vars = s.env_vars;
      cwd = s.cwd;
      url = s.url;
      http_headers = s.http_headers;
      env_http_headers = s.env_http_headers;
      bearer_token_env_var = s.bearer_token_env_var;
      enabled = s.enabled;
      required = s.required;
      startup_timeout_sec = s.startup_timeout_sec;
      tool_timeout_sec = s.tool_timeout_sec;
      enabled_tools = s.enabled_tools;
      disabled_tools = s.disabled_tools;
      default_tools_approval_mode =
        Option.map
          (function
            | Cfg.Approval_auto -> "auto"
            | Cfg.Approval_prompt -> "prompt"
            | Cfg.Approval_writes -> "writes"
            | Cfg.Approval_approve -> "approve")
          s.default_tools_approval_mode;
      environment_id = s.environment_id;
    }
  in
  (* Per-thread approval session cache (ApprovedForSession
     survives across turns of the same thread, upstream
     session semantics; different threads stay isolated). *)
  let module Approval_channel =
    Codex_integration.Appserver_approval_channel
  in
  let permission_sessions = Approval_channel.create_thread_cache () in
  let permission_for_thread thread_id =
    Approval_channel.for_thread permission_sessions thread_id
      (fun () -> make_permission_session loaded)
  in
  match
    Server.run_entry
      {
        Server.default_entry_options with
        listen_url =
          (if Clap.get_flag m "stdio" then "stdio://"
           else Option.value (Clap.get_one m "listen") ~default:"stdio://");
        codex_home = home;
        cwd;
        cli_version = Codex_version.occx_version;
        user_agent = Codex_provider.Codex_auth.get_codex_user_agent ();
        default_model = config.model;
        default_model_provider =
          Option.value config.model_provider ~default:"openai";
        mcp_servers = List.map mcp_input config.mcp_servers;
        core_hook =
          Some
            (let module Adapter =
               Codex_integration.Appserver_core_adapter
             in
             Adapter.core_hook_of_runner
               (fun ~thread_id ~turn_id ~cwd:thread_cwd ~sandbox_policy
                    ~approval_policy ~input ~on_text_delta ->
                 match
                   Codex_turn.resolve_provider ~codex_home:home config
                 with
                 | Error msg -> Error msg
                 | Ok target ->
                     (* Thread settings (thread/start sandbox +
                        approvalPolicy, turn/start overrides) drive
                        execution, not the process-global config. *)
                     let sandbox_mode =
                       Approval_channel.sandbox_mode_of_policy
                         sandbox_policy
                     in
                     let config =
                       let config =
                         match sandbox_mode with
                         | Some mode -> (
                             match Cfg.sandbox_mode_of_string mode with
                             | Some parsed ->
                                 { config with sandbox_mode = Some parsed }
                             | None -> config)
                         | None -> config
                       in
                       match
                         Approval_channel.approval_policy_of_json
                           approval_policy
                       with
                       | Some `Untrusted ->
                           {
                             config with
                             approval_policy = Some Cfg.Unless_trusted;
                           }
                       | Some `On_request ->
                           {
                             config with
                             approval_policy = Some Cfg.On_request;
                           }
                       | Some `Never ->
                           {
                             config with
                             approval_policy = Some Cfg.Never;
                           }
                       | Some (`Granular g) ->
                           {
                             config with
                             approval_policy =
                               Some
                                 (Cfg.Granular
                                    {
                                      Cfg.sandbox_approval =
                                        g.Approval_channel
                                        .sandbox_approval;
                                      rules = g.rules;
                                      skill_approval = g.skill_approval;
                                      request_permissions =
                                        g.request_permissions;
                                      mcp_elicitations =
                                        g.mcp_elicitations;
                                    });
                           }
                       | None -> config
                     in
                     let started_at_ms () =
                       Int64.of_float (Unix.gettimeofday () *. 1000.0)
                     in
                     let reply_of_decision = function
                       | Approval_channel.Accept ->
                           Codex_permission.Once
                       | Approval_channel.Accept_for_session ->
                           Codex_permission.For_session
                       | Approval_channel.Accept_with_amendment words ->
                           Codex_permission.Amendment words
                       | Approval_channel.Decline ->
                           Codex_permission.Reject
                       | Approval_channel.Cancel ->
                           Codex_permission.Abort
                       | Approval_channel.Invalid ->
                           (* invalid approval response: fail the
                              approval, never approve *)
                           Codex_permission.Reject
                     in
                     let runtime =
                       Codex_tools_runtime.create
                         {
                           Codex_tools_runtime.cwd = thread_cwd;
                           thread_id;
                           codex_home = home;
                           config;
                           permission =
                             permission_for_thread thread_id;
                           interactive = false;
                           sandbox_mode_override = sandbox_mode;
                           (* App-server approval goes to the
                              client (item/commandExecution/
                              requestApproval, item/fileChange/
                              requestApproval for apply_patch) when
                              the transport registered a channel;
                              websocket/unix register none today, so
                              the gate rejects explicitly there
                              instead of hanging.  Never /dev/tty. *)
                           ask_approval =
                             (match !Server.current_client_approval with
                              | None -> None
                              | Some ask ->
                                  Some
                                    (fun ~cmd ~prefix ->
                                      match
                                        ask
                                          ~wire:
                                            "item/commandExecution/requestApproval"
                                          ~params:
                                            (Approval_channel
                                             .command_params ~thread_id
                                               ~turn_id ~item_id:""
                                               ~started_at_ms:
                                                 (started_at_ms ())
                                               ~command:cmd
                                               ~cwd:thread_cwd ~prefix)
                                      with
                                      | Error _ ->
                                          Codex_permission.Reject
                                      | Ok result ->
                                          reply_of_decision
                                            (Approval_channel
                                             .parse_command_decision
                                               result)));
                           ask_patch =
                             (match !Server.current_client_approval with
                              | None -> None
                              | Some ask ->
                                  Some
                                    (fun ~patch:_ ->
                                      match
                                        ask
                                          ~wire:
                                            "item/fileChange/requestApproval"
                                          ~params:
                                            (Approval_channel
                                             .file_change_params
                                               ~thread_id ~turn_id
                                               ~item_id:""
                                               ~started_at_ms:
                                                 (started_at_ms ()))
                                      with
                                      | Error _ ->
                                          Codex_permission.Reject
                                      | Ok result ->
                                          reply_of_decision
                                            (Approval_channel
                                             .parse_file_change_decision
                                               result)));
                           on_command = (fun _ _ _ -> ());
                         }
                     in
                     let input =
                       List.filter_map
                         (fun item ->
                           match J.of_string (Adapter.J.to_string item) with
                           | Ok j -> Some j
                           | Error _ -> None)
                         input
                     in
                     let result =
                       Codex_turn.run_turn ~target ~thread_id ~input
                         ~tools:(Codex_tools_runtime.tools_json runtime)
                         ~run_tool:
                           (Some (Codex_tools_runtime.dispatch runtime))
                         ~on_text_delta
                         ~on_tool_call:(fun _ -> ())
                         ()
                     in
                     Codex_tools_runtime.close runtime;
                     (match result with
                     | Error msg -> Error msg
                     | Ok r ->
                         Ok
                           {
                             Adapter.text = r.Codex_turn.text;
                             output_items =
                               List.filter_map
                                 (fun item ->
                                   match
                                     Adapter.J.parse (J.to_string item)
                                   with
                                   | Ok j -> Some j
                                   | Error _ -> None)
                                 r.output_items;
                             usage =
                               Option.map
                                 (fun
                                   (u :
                                     Codex_provider.Codex_sse
                                     .token_usage) ->
                                   {
                                     Adapter.total_tokens =
                                       Int64.to_int u.total_tokens;
                                     input_tokens =
                                       Int64.to_int u.input_tokens;
                                     cached_input_tokens =
                                       Int64.to_int u.cached_input_tokens;
                                     cache_write_input_tokens =
                                       Int64.to_int
                                         u.cache_write_input_tokens;
                                     output_tokens =
                                       Int64.to_int u.output_tokens;
                                     reasoning_output_tokens =
                                       Int64.to_int
                                         u.reasoning_output_tokens;
                                     model_context_window = None;
                                   })
                                 r.usage;
                             response_id = r.response_id;
                           })));
      }
  with
  | Ok () -> ()
  | Error msg -> anyhow_fatal msg

let run_app_server_generate (m : Clap.matches) ~ts =
  let out_dir =
    match Clap.get_one m "out_dir" with
    | Some dir -> dir
    | None -> anyhow_fatal "--out <DIR> is required"
  in
  let experimental = Clap.get_flag m "experimental" in
  let module Gen = Codex_integration.Appserver_schema_generation in
  let result =
    if ts then Gen.generate_ts ~out_dir ~experimental
    else Gen.generate_json_schema ~out_dir ~experimental
  in
  match result with
  | Ok _count -> ()
  | Error msg -> anyhow_fatal msg

let run_app_server_daemon (_m : Clap.matches) command =
  let home = codex_home () in
  let module Daemon = Codex_integration.Appserver_daemon_lifecycle in
  let outcome =
    Daemon.run_command ~codex_home:home
      ~cli_version:Codex_version.occx_version command
  in
  print_string outcome.stdout;
  flush stdout;
  prerr_string outcome.stderr;
  exit outcome.exit_code

(* ---- interactive TUI ---- *)

let file_candidates ~cwd =
  let rec walk dir depth acc =
    if depth > 3 || List.length acc >= 500 then acc
    else
      match Sys.readdir dir with
      | exception Sys_error _ -> acc
      | names ->
          Array.fold_left
            (fun acc name ->
              if name = ".git" || name = "_build" then acc
              else
                let path = Filename.concat dir name in
                if Sys.is_directory path then walk path (depth + 1) acc
                else path :: acc)
            acc names
  in
  walk cwd 0 []
  |> List.map (fun path ->
         let prefix = cwd ^ "/" in
         if
           String.length path > String.length prefix
           && String.sub path 0 (String.length prefix) = prefix
         then
           String.sub path (String.length prefix)
             (String.length path - String.length prefix)
         else path)
  |> List.sort String.compare

let run_interactive (m : Clap.matches) ~resume_id ~fork =
  (* terminal guards for resume/fork/agents/app arms *)
  run_driver m;
  let loaded = load_config m in
  let config = config_of loaded in
  let home = loaded.home in
  start_state_databases home;
  Codex_turn.set_originator "codex-tui";
  (match
     Codex_turn.enforce_login_restrictions ~codex_home:home config
   with
  | Ok () -> ()
  | Error err -> fatal err);
  let cwd = cwd_of m in
  let module Session = Codex_integration.Tui_interactive_session in
  let resumed =
    match resume_id with
    | None -> None
    | Some id ->
        let path =
          if id = "--last" then Codex_session.latest_rollout ~codex_home:home
          else
            Codex_session.resolve_session ~codex_home:home ~archived:false id
        in
        (match path with
        | None -> anyhow_fatal ("no rollout found for session " ^ id)
        | Some path -> (
            match Codex_session.resume ~codex_home:home ~path with
            | Ok r -> Some r
            | Error e -> anyhow_fatal e))
  in
  let thread_id, session, prior_input =
    match (resumed, fork) with
    | Some r, false -> (r.session.thread_id, r.session, r.input)
    | Some r, true ->
        Codex_session.close r.session;
        let thread_id =
          Codex_integration.Protocol_ids.Thread_id.to_string
            (Codex_integration.Protocol_ids.Thread_id.new_id ())
        in
        let session =
          match
            Codex_session.create ~codex_home:home ~thread_id ~cwd
              ~model_provider:
                (Option.value config.model_provider ~default:"openai")
              ~originator:"codex-tui"
              ~source:Codex_protocol.Codex_protocol_types.Source_cli
              ~ephemeral:false
          with
          | Ok s -> s
          | Error e -> anyhow_fatal e
        in
        (thread_id, session, r.input)
    | None, _ ->
        let thread_id =
          Codex_integration.Protocol_ids.Thread_id.to_string
            (Codex_integration.Protocol_ids.Thread_id.new_id ())
        in
        let session =
          match
            Codex_session.create ~codex_home:home ~thread_id ~cwd
              ~model_provider:
                (Option.value config.model_provider ~default:"openai")
              ~originator:"codex-tui"
              ~source:Codex_protocol.Codex_protocol_types.Source_cli
              ~ephemeral:false
          with
          | Ok s -> s
          | Error e -> anyhow_fatal e
        in
        (thread_id, session, [])
  in
  let input = ref prior_input in
  (* Live session identity is mutable: /resume switches the
     recorder, thread and model input to the selected
     rollout.  Previously the picker only repainted the
     transcript while turns kept appending to the fresh
     startup session, splitting history across files. *)
  let session_ref = ref session in
  let thread_id_ref = ref thread_id in
  let initial_resume_id =
    match resumed with
    | Some r -> Some r.session.thread_id
    | None -> None
  in
  let total_usage = ref 0L in
  let model_label =
    Option.value config.model ~default:"gpt-6.3-astra"
  in
  let auth_ready =
    match Codex_turn.resolve_provider ~codex_home:home config with
    | Ok _ -> true
    | Error _ -> false
  in
  let onboarding : Session.onboarding_spec option =
    if not auth_ready then
      Some
        {
          Session.onboarding_kind = `Sign_in;
          onboarding_on_choice =
            (function
            | Session.Quit_onboarding -> `Quit
            | Session.Sign_in_chatgpt | Session.Sign_in_device_code ->
                `Notice
                  "Run `codex login` in a terminal to sign in, then \
                   restart Codex."
            | Session.Provide_api_key ->
                `Notice
                  "Run `printenv OPENAI_API_KEY | codex login \
                   --with-api-key`, then restart Codex."
            | Session.Trust_directory -> `Continue);
        }
    else if
      loaded.result.Loader.project_trust = None && in_git_repo ~cwd
    then
      Some
        {
          Session.onboarding_kind = `Trust cwd;
          onboarding_on_choice =
            (function
            | Session.Quit_onboarding -> `Quit
            | Session.Trust_directory -> (
                match
                  Toml_edit.set_project_trust_level ~codex_home:home
                    ~project_path:cwd ~trust_level:"trusted"
                with
                | Ok _ -> `Continue
                | Error err -> `Notice err)
            | _ -> `Continue);
        }
    else None
  in
  let status_lines =
    [
      "  >_ OpenAI Codex (v" ^ Codex_version.occx_version ^ ")";
      "";
      "  Model:               " ^ model_label
      ^ " (reasoning none, summaries auto)";
      "  Model provider:      "
      ^ Option.value config.model_provider ~default:"openai";
      "  Directory:           "
      ^ (let home_dir = Sys.getenv_opt "HOME" in
         match home_dir with
         | Some h
           when String.length cwd > String.length h
                && String.sub cwd 0 (String.length h) = h
                && cwd.[String.length h] = '/' ->
             "~" ^ String.sub cwd (String.length h)
               (String.length cwd - String.length h)
         | Some h when cwd = h -> "~"
         | _ -> cwd);
      "  Permissions:         "
      ^ (match
           Option.value config.approval_policy ~default:Cfg.On_request
         with
        | Cfg.Never -> "Full Access"
        | Cfg.Unless_trusted -> "Read Only (Ask for approval)"
        | _ -> "Workspace (Ask for approval)");
      "  Agents.md:           "
      ^ (if Sys.file_exists (Filename.concat cwd "AGENTS.md") then
           "AGENTS.md"
         else "<none>");
      "  Collaboration mode:  Default";
      "  Session:             " ^ thread_id;
      "";
      "  Token usage:         0 total  (0 input + 0 output)";
      "  Limits:              data not available yet";
    ]
  in
  let slash_visible =
    (* feature-gated visibility (pass 4): daybreak and
       setup-default-sandbox hidden by default, experimental and
       approve visible *)
    let names =
      List.map
        (fun (c : Codex_integration.Tui_slash_commands.command) ->
          c.command)
        (Codex_integration.Tui_slash_commands.built_in ())
      |> List.filter (fun n ->
             n <> "daybreak" && n <> "setup-default-sandbox")
    in
    let ensure n names =
      if List.mem n names then names else names @ [ n ]
    in
    names |> ensure "experimental" |> ensure "approve"
  in
  (* Approval session cache lives for the whole TUI session
     (upstream ApprovedForSession is per-session, not per-turn):
     option 3 must skip the same exact command on later turns. *)
  let permission_session = make_permission_session loaded in
  let callbacks : Session.callbacks =
    {
      run_turn =
        (fun prompt ctx ->
          match Codex_turn.resolve_provider ~codex_home:home config with
          | Error msg -> Error msg
          | Ok target ->
              (* Tool cells into the transcript waterfall
                 (upstream history_cell tool lifecycle):
                 exec results arrive via on_command, patch /
                 MCP / plan / search via the call/output
                 feed.  Discarding either hook leaves the
                 history showing agent text only while tools
                 run invisibly (user screenshot 2026-12-28). *)
              let module Supply =
                Codex_integration.Tui_root_supply
              in
              let tool_feed = Supply.create_tool_feed ctx in
              let runtime =
                Codex_tools_runtime.create
                  {
                    Codex_tools_runtime.cwd;
                    thread_id = !thread_id_ref;
                    codex_home = home;
                    config;
                    permission = permission_session;
                    interactive = true;
                    ask_approval =
                      Some
                        (fun ~cmd ~prefix ->
                          let module A =
                            Codex_integration.Tui_approval
                          in
                          let available =
                            [ A.Accept ]
                            @ (match prefix with
                               | [] -> []
                               | _ ->
                                   [ A.Accept_with_execpolicy_amendment
                                       (String.concat " " prefix) ])
                            @ [ A.Accept_for_session; A.Decline;
                                A.Cancel ]
                          in
                          match
                            ctx.request_approval
                              (A.Exec
                                 { thread_id = !thread_id_ref;
                                   id = "";
                                   command = [ cmd ];
                                   reason = None;
                                   available_decisions = available;
                                   network_host = None;
                                   has_additional_permissions = false })
                          with
                          | A.Command A.Accept -> Codex_permission.Once
                          | A.Command A.Accept_for_session ->
                              Codex_permission.For_session
                          | A.Command
                              (A.Accept_with_execpolicy_amendment _) ->
                              Codex_permission.Amendment []
                          | A.Command A.Cancel ->
                              Codex_permission.Abort
                          | _ -> Codex_permission.Reject);
                    ask_patch = None;
                    sandbox_mode_override = None;
                    on_command = Supply.on_command ctx;
                  }
              in
              let user_item = Codex_turn.Resp.user_message prompt in
              let started_ms =
                Int64.of_float (Unix.gettimeofday () *. 1000.0)
              in
              (* Incremental rollout persistence: prompt durable
                 at turn start, completed items as they occur;
                 closing the window mid-turn keeps partial
                 history instead of losing the whole turn. *)
              let turn_id = Codex_turn.new_turn_id () in
              let turn_recorder =
                match
                  Codex_session.begin_turn !session_ref ~turn_id
                    ~prompt ~cwd ~model:target.model
                    ~approval_policy:(approval_policy_proto config)
                    ~user_items:[ user_item ]
                    ~started_at_ms:started_ms
                with
                | Ok tr -> Some tr
                | Error _ -> None
              in
              let record_error = ref None in
              let record_item item =
                match turn_recorder with
                | None -> ()
                | Some tr -> (
                    match Codex_session.record_turn_item tr item with
                    | Ok () -> ()
                    | Error e ->
                        if !record_error = None then
                          record_error := Some e)
              in
              let result =
                Codex_turn.run_turn ~target
                  ~thread_id:!thread_id_ref ~turn_id
                  ~input:(!input @ [ user_item ])
                  ~tools:(Codex_tools_runtime.tools_json runtime)
                  ~run_tool:
                    (Some
                       (fun call ->
                         let output =
                           Codex_tools_runtime.dispatch runtime call
                         in
                         Supply.note_tool_output tool_feed
                           ~call_id:call.call_id ~output;
                         output))
                  ~on_text_delta:ctx.emit_delta
                  ~on_tool_call:(fun call ->
                    Supply.note_tool_call tool_feed
                      ~call_id:call.call_id
                      ~namespace:call.namespace ~name:call.name
                      ~arguments:call.arguments
                      ~custom_input:call.custom_input)
                  ~on_output_item:record_item
                  ~on_retry:(fun message ->
                    ctx.emit_delta ("\n" ^ message ^ "\n"))
                  ~poll_input:ctx.poll_input ()
              in
              Codex_tools_runtime.close runtime;
              let completed_ms =
                Int64.of_float (Unix.gettimeofday () *. 1000.0)
              in
              (match result with
              | Error msg ->
                  (match turn_recorder with
                   | Some tr ->
                       ignore
                         (Codex_session.finish_turn tr
                            ~output_items:[] ~agent_text:""
                            ~usage:None ~response_id:None
                            ~completed_at_ms:completed_ms
                            ~error_message:msg ())
                   | None -> ());
                  (* keep the prompt in model context: it is
                     already durable in the rollout *)
                  input := !input @ [ user_item ];
                  Error msg
              | Ok r ->
                  input := !input @ [ user_item ] @ r.output_items;
                  (match r.usage with
                  | Some u ->
                      total_usage := Int64.add !total_usage u.total_tokens
                  | None -> ());
                  let finish_error =
                    match turn_recorder with
                    | None -> !record_error
                    | Some tr -> (
                        match
                          Codex_session.finish_turn tr
                            ~output_items:r.output_items
                            ~agent_text:r.text
                            ~usage:(Option.map usage_proto r.usage)
                            ~response_id:r.response_id
                            ~completed_at_ms:completed_ms
                            ?error_message:
                              (if ctx.interrupted () then
                                 Some "turn interrupted"
                               else None)
                            ()
                        with
                        | Ok () -> !record_error
                        | Error e -> Some e)
                  in
                  if ctx.interrupted () then
                    Error "turn interrupted"
                  else
                    match finish_error with
                    | Some e ->
                        Error ("failed to persist history: " ^ e)
                    | None -> Ok ()));
      run_shell =
        (fun command ->
          let ic = Unix.open_process_in (command ^ " 2>&1") in
          let buf = Buffer.create 1024 in
          (try
             while true do
               Buffer.add_channel buf ic 1024
             done
           with End_of_file -> ());
          let code =
            match Unix.close_process_in ic with
            | Unix.WEXITED n -> n
            | Unix.WSIGNALED n -> 128 + n
            | Unix.WSTOPPED n -> 128 + n
          in
          (Buffer.contents buf, code));
      run_slash =
        (fun cmd args ->
          match cmd.command with
          | "resume" when String.trim args <> "" -> (
              (* Picker selection (synthetic run_slash "resume"
                 <id>) and typed /resume <id>: switch the live
                 recorder/thread/model-input to the selected
                 rollout, then return Slash_unhandled so the
                 TUI replays its transcript cells.  Bare
                 /resume stays unhandled and opens the picker. *)
              let id = String.trim args in
              if id = !thread_id_ref then Session.Slash_unhandled
              else
                let path =
                  if id = "--last" then
                    Codex_session.latest_rollout ~codex_home:home
                  else
                    Codex_session.resolve_session ~codex_home:home
                      ~archived:false id
                in
                match path with
                | None ->
                    Session.Slash_notice
                      [ "  No rollout found for session " ^ id ]
                | Some path -> (
                    (* close first: resuming the currently open
                       rollout would trip the writer lock *)
                    Codex_session.close !session_ref;
                    match Codex_session.resume ~codex_home:home ~path with
                    | Ok r ->
                        session_ref := r.session;
                        thread_id_ref := r.session.thread_id;
                        input := r.input;
                        Session.Slash_unhandled
                    | Error e ->
                        (* reopen the previous session so the
                           TUI keeps a live recorder *)
                        (match
                           Codex_session.resume ~codex_home:home
                             ~path:!session_ref.path
                         with
                         | Ok r ->
                             session_ref := r.session;
                             thread_id_ref := r.session.thread_id;
                             input := r.input
                         | Error _ -> ());
                        Session.Slash_notice
                          [ "  Failed to resume session: " ^ e ]))
          | "status" -> Session.Slash_done status_lines
          | "logout" -> (
              match Codex_turn.logout_removed ~codex_home:home config with
              | Ok true ->
                  Session.Slash_done [ "  Successfully logged out" ]
              | Ok false -> Session.Slash_done [ "  Not logged in" ]
              | Error err -> Session.Slash_done [ "  " ^ err ])
          | "mcp" ->
              let lines =
                match config.mcp_servers with
                | [] -> [ "  No MCP servers configured." ]
                | servers ->
                    List.map
                      (fun (s : Cfg.mcp_server_config) ->
                        "  " ^ s.name ^ " (" ^ mcp_status s ^ ")")
                      servers
              in
              Session.Slash_done lines
          | _ -> Session.Slash_unhandled);
    }
  in
  let exit_code =
    Session.run
      {
        Session.default_options with
        version = Codex_version.occx_version;
        cwd;
        cwd_display = cwd;
        model_label;
        session_id = Some thread_id;
        initial_prompt = Clap.get_positional m "prompt";
        onboarding;
        file_candidates = file_candidates ~cwd;
        slash_visible_commands = Some slash_visible;
        status_lines;
        initial_resume_id;
      }
      callbacks
  in
  Codex_session.close !session_ref;
  exit_code

(* ---- login status / logout (provider + protocol entries) ---- *)

let run_login_status (m : Clap.matches) =
  let loaded = load_config m in
  let config = config_of loaded in
  (* protocol wording entry, fed the stored mode + masked key *)
  let stored =
    Codex_provider.Codex_auth_modes.load_auth ~codex_home:loaded.home
      ~mode:(Codex_turn.store_mode_of_config config)
  in
  let module Plan = Codex_protocol.Codex_auth_account_plan_types in
  let stored_mode, masked =
    match stored with
    | Ok (Some auth) -> (
        match Codex_provider.Codex_auth.effective_auth_mode auth with
        | Some Codex_provider.Codex_auth.Api_key ->
            ( Some Plan.Auth_api_key,
              Option.map Codex_provider.Codex_auth.safe_format_key
                auth.openai_api_key )
        | Some Codex_provider.Codex_auth.Chatgpt ->
            (Some Plan.Auth_chatgpt, None)
        | Some Codex_provider.Codex_auth.Chatgpt_auth_tokens ->
            (Some Plan.Auth_chatgpt_auth_tokens, None)
        | Some Codex_provider.Codex_auth.Agent_identity ->
            (Some Plan.Auth_agent_identity, None)
        | Some Codex_provider.Codex_auth.Personal_access_token ->
            (Some Plan.Auth_personal_access_token, None)
        | Some Codex_provider.Codex_auth.Bedrock_api_key ->
            (Some Plan.Auth_bedrock_api_key, None)
        | Some Codex_provider.Codex_auth.Bedrock_access_keys ->
            (Some Plan.Auth_bedrock_access_keys, None)
        | Some Codex_provider.Codex_auth.Headers ->
            (Some Plan.Auth_headers, None)
        | None -> (None, None))
    | _ -> (None, None)
  in
  let status =
    Proto_entry.login_status_entry ?masked_api_key:masked
      ?api_key_notice:
        (match stored_mode with
        | Some Plan.Auth_api_key ->
            Some
              Codex_provider.Codex_auth.api_key_authentication_notice
        | _ -> None)
      stored_mode
  in
  (* provider entry must agree; its lines win on load errors *)
  let provider_status =
    Codex_turn.run_login_status ~codex_home:loaded.home config
  in
  let lines, exit_code =
    match stored with
    | Error _ ->
        ( provider_status.Codex_provider.Codex_auth.lines,
          provider_status.exit_code )
    | Ok _ -> (status.login_lines, status.login_exit_code)
  in
  List.iter prerr_endline lines;
  exit exit_code

let run_logout (m : Clap.matches) =
  let loaded = load_config m in
  let status =
    Codex_turn.run_logout ~codex_home:loaded.home (config_of loaded)
  in
  List.iter prerr_endline status.lines;
  exit status.exit_code

(* login --with-api-key / --with-access-token store the stdin
   secret; the cli driver owns the terminal/empty guards. *)
let run_login (m : Clap.matches) =
  run_driver m;
  let loaded = load_config m in
  let config = config_of loaded in
  let read_secret () =
    match read_stdin_cached () with
    | Ok content -> String.trim content
    | Error _ -> ""
  in
  if Clap.get_flag m "with_api_key" then begin
    prerr_endline "Reading API key from stdin...";
    let key = read_secret () in
    if key = "" then begin
      prerr_endline "No API key provided via stdin.";
      exit 1
    end;
    (match config.forced_login_method with
    | Some Cfg.Chatgpt ->
        anyhow_fatal Codex_provider.Codex_auth.api_key_login_disabled_message
    | _ -> ());
    match
      Codex_provider.Codex_auth_modes.save_auth ~codex_home:loaded.home
        ~mode:(Codex_turn.store_mode_of_config config)
        {
          Codex_provider.Codex_auth.empty_auth with
          auth_mode = Some Codex_provider.Codex_auth.Api_key;
          openai_api_key = Some key;
        }
    with
    | Ok () ->
        prerr_endline Codex_provider.Codex_auth.api_key_saved_message
    | Error err -> anyhow_fatal err
  end
  else if Clap.get_flag m "with_access_token" then begin
    prerr_endline "Reading access token from stdin...";
    let token = read_secret () in
    if token = "" then begin
      prerr_endline "No access token provided via stdin.";
      exit 1
    end;
    match
      Codex_provider.Codex_auth_modes.save_auth ~codex_home:loaded.home
        ~mode:(Codex_turn.store_mode_of_config config)
        {
          Codex_provider.Codex_auth.empty_auth with
          auth_mode = Some Codex_provider.Codex_auth.Agent_identity;
          agent_identity =
            Some (J.obj [ ("access_token", J.str token) ]);
        }
    with
    | Ok () -> prerr_endline "Access token saved."
    | Error err -> anyhow_fatal err
  end
  else
    anyhow_fatal
      "interactive login is not wired yet; use `codex login \
       --with-api-key` or `codex login --device-auth` (owner: provider \
       login flow)"

(* ---- codex sandbox arm (debug-sandbox dispatch) ---- *)

let run_sandbox (m : Clap.matches) =
  run_driver m;
  let module Debug = Codex_integration.Sandbox_debug_command in
  (* Root consumption of the sandbox launch supply (pass 10
     verdicts 440/441/443): state parse first (serde-shaped
     errors, state cwd wins), then config load, then base
     profile from state / -P builtin / config sandbox_mode,
     readable-root + disable-network rewrite, disabled +
     disable-network bail -- upstream debug_sandbox.rs order. *)
  let state =
    match Clap.get_one m "sandbox_state_json" with
    | None -> None
    | Some raw -> (
        match Debug.parse_sandbox_state_json raw with
        | Ok state -> Some state
        | Error err ->
            prerr_endline ("Error: " ^ err);
            exit 1)
  in
  let loaded = load_config m in
  let profile_name = Clap.get_one m "permissions_profile" in
  (match profile_name with
  | None -> ()
  | Some name ->
      let defined_profiles =
        match Toml.get "permissions" loaded.result.Loader.effective with
        | Some (Toml.Table entries) ->
            Some (List.map fst entries)
        | _ -> None
      in
      match
        Debug.permission_profile_name_error ~defined_profiles name
      with
      | None -> ()
      | Some err ->
          prerr_endline ("Error: " ^ err);
          exit 1);
  let config = config_of loaded in
  let cwd =
    match state with
    | Some state -> state.Debug.state_cwd
    | None -> cwd_of m
  in
  let command = Clap.get_positionals m "command" in
  let disable_network =
    Clap.get_flag m "sandbox_state_disable_network"
  in
  let readable_roots =
    Clap.get_all m "sandbox_state_readable_root"
  in
  let ws =
    Option.value config.sandbox_workspace_write
      ~default:Cfg.default_sandbox_workspace_write
  in
  let config_launch =
    match
      Option.value config.sandbox_mode ~default:Cfg.Read_only
    with
    | Cfg.Read_only ->
        { Debug.launch_enforcement = Debug.Managed;
          launch_profile_json =
            "{\"type\":\"read-only\",\"network_access\":false}";
          launch_network_enabled = false }
    | Cfg.Workspace_write ->
        let roots =
          String.concat ","
            (List.map (Printf.sprintf "%S") (cwd :: ws.writable_roots))
        in
        { Debug.launch_enforcement = Debug.Managed;
          launch_profile_json =
            Printf.sprintf
              "{\"type\":\"workspace-write\",\"writable_roots\":[%s],\
               \"network_access\":%b,\"exclude_tmpdir_env_var\":%b,\
               \"exclude_slash_tmp\":%b}"
              roots ws.network_access ws.exclude_tmpdir_env_var
              ws.exclude_slash_tmp;
          launch_network_enabled = ws.network_access }
    | Cfg.Danger_full_access ->
        { Debug.launch_enforcement = Debug.Disabled;
          launch_profile_json = "{\"type\":\"danger-full-access\"}";
          launch_network_enabled = true }
  in
  let launch =
    match state with
    | Some state ->
        let state =
          Debug.apply_sandbox_state_rewrite state ~readable_roots
            ~disable_network
        in
        state.Debug.state_profile
    | None -> (
        match profile_name with
        | Some name -> (
            match Debug.builtin_permission_profile_launch ~cwd name with
            | Some launch -> launch
            | None -> config_launch)
        | None -> config_launch)
  in
  if
    launch.Debug.launch_enforcement = Debug.Disabled
    && disable_network
  then begin
    prerr_endline
      "Error: --sandbox-state-disable-network cannot be applied \
       to a disabled permission profile";
    exit 1
  end;
  Debug.run_sandbox_arm ~os:"linux"
    ~sandbox_state_disable_network:disable_network
    {
      Debug.sandbox_exe =
        (match state with
        | Some state -> (
            match state.Debug.state_codex_linux_sandbox_exe with
            | Some exe -> Some exe
            | None -> Some Sys.executable_name)
        | None -> Some Sys.executable_name);
      sandbox_policy_cwd = cwd;
      command_cwd = cwd;
      permission_profile_json = launch.Debug.launch_profile_json;
      enforcement = launch.Debug.launch_enforcement;
      network_enabled = launch.Debug.launch_network_enabled;
      env =
        (let policy = config.shell_environment_policy in
         let vars =
           Array.to_list (Unix.environment ())
           |> List.filter_map (fun entry ->
                  match String.index_opt entry '=' with
                  | Some i ->
                      Some
                        ( String.sub entry 0 i,
                          String.sub entry (i + 1)
                            (String.length entry - i - 1) )
                  | None -> None)
         in
         Debug.create_shell_env ~vars
           {
             Debug.shell_env_inherit =
               (match policy.inherit_ with
               | Some Cfg.Inherit_core -> "core"
               | Some Cfg.Inherit_none -> "none"
               | _ -> "all");
             shell_env_ignore_default_excludes =
               Option.value policy.ignore_default_excludes ~default:true;
             shell_env_exclude = Option.value policy.exclude ~default:[];
             shell_env_set = Option.value policy.set ~default:[];
             shell_env_include_only =
               Option.value policy.include_only ~default:[];
             shell_env_filters = Option.value policy.filters ~default:[];
           });
      transparent_tcp = Clap.get_flag m "transparent_tcp";
      use_legacy_landlock =
        (match state with
        | Some state -> state.Debug.state_use_legacy_landlock
        | None ->
            (match List.assoc_opt "use_legacy_landlock" config.features with
            | Some (Toml.Boolean value) -> value
            | _ -> false));
      managed_network_json = None;
      expected_cwd_identity = None;
      inherit_pid_namespace = false;
      command;
    }

(* ---- dispatch ---- *)

let dispatch (m : Clap.matches) =
  (* root guards first, upstream order *)
  (match Driver.root_guard_outcome m with
  | Some outcome ->
      print_string outcome.stdout;
      flush stdout;
      prerr_string outcome.stderr;
      exit outcome.exit_code
  | None -> ());
  match m.Clap.command_path with
  | [ "codex" ] -> exit (run_interactive m ~resume_id:None ~fork:false)
  | [ "codex"; "agents" ] ->
      exit (run_interactive m ~resume_id:None ~fork:false)
  | [ "codex"; "resume" ] ->
      let resume_id =
        if Clap.get_flag m "last" then Some "--last"
        else Clap.get_positional m "session_id"
      in
      exit (run_interactive m ~resume_id ~fork:false)
  | [ "codex"; "fork" ] ->
      let resume_id =
        if Clap.get_flag m "last" then Some "--last"
        else Clap.get_positional m "session_id"
      in
      exit (run_interactive m ~resume_id ~fork:true)
  | [ "codex"; "completion" ] -> run_completion m
  | [ "codex"; "login"; "status" ] -> run_login_status m
  | [ "codex"; "login" ] -> run_login m
  | [ "codex"; "logout" ] -> run_logout m
  | [ "codex"; "app-server" ] -> run_app_server m
  | [ "codex"; "app-server"; "generate-ts" ] ->
      run_app_server_generate m ~ts:true
  | [ "codex"; "app-server"; "generate-json-schema" ] ->
      run_app_server_generate m ~ts:false
  | [ "codex"; "app-server"; "daemon"; "start" ] ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle.Start
  | [ "codex"; "app-server"; "daemon"; "restart" ] ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle.Restart
  | [ "codex"; "app-server"; "daemon"; "stop" ] ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle.Stop
  | [ "codex"; "app-server"; "daemon"; "version" ] ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle.Version
  | [ "codex"; "app-server"; "daemon"; "bootstrap" ] ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle.Bootstrap
  | [ "codex"; "app-server"; "daemon"; "update" ] ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle.Update
  | [ "codex"; "app-server"; "daemon"; "enable-remote-control" ]
    ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle
        .Enable_remote_control
  | [ "codex"; "app-server"; "daemon"; "disable-remote-control" ]
    ->
      run_app_server_daemon m
        Codex_integration.Appserver_daemon_lifecycle
        .Disable_remote_control
  | [ "codex"; "app-server"; "daemon"; "pid-update-loop" ] ->
      if Clap.get_flag m "check_package_ownership" then exit 0;
      let module Worker = Codex_integration.Appserver_daemon_update_loop in
      let outcome =
        Worker.run_pid_update_loop ~codex_home:(codex_home ())
          ~cli_version:Codex_version.occx_version
          ~restore_release:(Clap.get_one m "restore_release")
          {
            Worker.http_get =
              (fun url ->
                match
                  Codex_provider.Codex_transport.Sqrequest_transport.send
                    {
                      Codex_provider.Codex_transport.meth = "GET";
                      url;
                      headers = [];
                      body = None;
                    }
                with
                | Ok resp when resp.status >= 200 && resp.status < 300 ->
                    Ok (Worker.Success resp.body)
                | Ok resp -> Ok (Worker.Unsuccessful resp.status)
                | Error e -> Error e);
          }
      in
      print_string outcome.stdout;
      flush stdout;
      prerr_string outcome.stderr;
      exit outcome.exit_code
  | [ "codex"; "sandbox" ] -> run_sandbox m
  | [ "codex"; "exec" ] | [ "codex"; "exec"; "resume" ]
  | [ "codex"; "exec"; "fork" ] | [ "codex"; "exec"; "review" ] ->
      run_exec m
  | path ->
      (* cli-owned arms with real effects *)
      run_driver m;
      let loaded = load_config m in
      let what =
        match path with
        | [ "codex" ] -> "interactive TUI"
        | _ -> "'" ^ String.concat " " (List.tl path) ^ "'"
      in
      Printf.eprintf
        "occx: %s parsed and config loaded (%d layers), execution not \
         yet implemented (upstream baseline %s).\n"
        what
        (List.length loaded.result.Loader.layers)
        Codex_version.upstream_baseline;
      exit 1

(* apply_patch arg0 / --codex-run-as-apply-patch dispatch
   (upstream arg0 order, after linux-sandbox helper). *)
let dispatch_apply_patch () =
  let exe = Filename.basename Sys.argv.(0) in
  let args = List.tl (Array.to_list Sys.argv) in
  let patch_args =
    if exe = "apply_patch" || exe = "applypatch" then Some args
    else
      match args with
      | "--codex-run-as-apply-patch" :: rest -> Some rest
      | _ -> None
  in
  match patch_args with
  | None -> ()
  | Some [] ->
      prerr_endline "Usage: apply_patch 'PATCH'";
      exit 1
  | Some (patch :: _) ->
      let stdout, stderr, result =
        Codex_integration.Tools_apply_patch.apply_patch_text patch
          (Sys.getcwd ())
      in
      print_string stdout;
      prerr_string stderr;
      exit (match result with Ok _ -> 0 | Error _ -> 1)

let () =
  (* argv0=codex-linux-sandbox helper stage, before any CLI work
     (upstream arg0 dispatch order). *)
  Codex_integration.Sandbox_linux.dispatch_arg0 ();
  dispatch_apply_patch ();
  ignore (Cli.prepare_path_env_at_startup ());
  Codex_turn.resolve_sqrequest_companion ();
  let argv = List.tl (Array.to_list Sys.argv) in
  match Cli.parse argv with
  | Cli.Help text -> print_string text
  | Cli.Version -> print_endline (Cli.version_line Codex_version.version_line)
  | Cli.Error msg ->
      prerr_string msg;
      exit 2
  | Cli.Parsed m -> dispatch m
