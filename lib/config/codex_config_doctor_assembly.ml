(* Doctor config/mcp check assembly supply (fix round 14,
   cfg-181/cfg-286).

   Upstream: cli/src/doctor.rs config_check / feature_flag_
   details / config_toml_details / push_startup_warning_counts
   / config_load_failure / mcp_check_from_servers.  The doctor
   report rendering and the system/network probes stay with
   the cli track (Codex_cli_doctor_assembly inputs); this
   module computes the config-owned check parts from the
   decoded config so root/cli assembly stops re-deriving
   them: feature-flag rows from the registry state, the
   config.load detail list in source order, and the mcp.config
   decision (invalid / missing-env / reachability buckets,
   required-server failure, summary + remediation wording).

   Effects enter as callbacks: [env_present], [cwd_exists],
   [command_resolves] (Err carries the resolver wording, e.g.
   "not found on PATH"), [http_probe] (Err carries the probe
   wording, e.g. "HEAD connect failed; GET connect failed").
   Oracle note: the 0.164.0-alpha.9 remediation merges hints
   ("Set the missing MCP env vars or disable the affected
   server."); source joins hints + "Alternatively, disable
   the affected server." -- source wording kept, drift
   registered cfg-287. *)

module Cfg = Codex_config_toml_types
module Toml = Codex_toml
module Features = Codex_config_features_registry
module Mcp_text = Codex_config_mcp_text_rendering

type doctor_status = Doctor_ok | Doctor_warning | Doctor_fail

type doctor_check_parts = {
  check_id : string;
  check_category : string;
  check_status : doctor_status;
  check_summary : string;
  check_details : string list;
  check_remediation : string option;
}

let display_list = function
  | [] -> "none"
  | items -> String.concat ", " items

(* ---------- feature flag rows ---------- *)

let features_state_of_config (config : Cfg.config_toml) =
  let entries =
    List.filter_map
      (fun (key, value) ->
        match value with
        | Toml.Boolean enabled -> Some (key, enabled)
        | Toml.Table _ -> (
            match Toml.get "enabled" value with
            | Some (Toml.Boolean enabled) -> Some (key, enabled)
            | _ -> None)
        | _ -> None)
      config.Cfg.features
  in
  Features.features21_apply_map
    (Features.features21_with_defaults
       Features.build_facts21_default)
    entries
  |> Features.features21_normalize_dependencies

type feature_flag_rows = {
  enabled_feature_flags : string list;
  feature_flag_overrides : string list;
  legacy_feature_usages : (string * string) list;
}

let feature_flag_rows_of_config config =
  let state = features_state_of_config config in
  let facts = Features.build_facts21_default in
  {
    enabled_feature_flags =
      List.filter_map
        (fun (spec : Features.feature_spec21) ->
          if Features.features21_enabled state spec.fs21_id then
            Some spec.fs21_key
          else None)
        Features.features21_registry;
    feature_flag_overrides =
      List.filter_map
        (fun (spec : Features.feature_spec21) ->
          let enabled =
            Features.features21_enabled state spec.fs21_id
          in
          if
            enabled
            <> Features.feature21_default_enabled facts spec.fs21_id
          then
            Some
              (Printf.sprintf "%s=%s" spec.fs21_key
                 (string_of_bool enabled))
          else None)
        Features.features21_registry;
    legacy_feature_usages =
      List.map
        (fun (usage : Features.legacy_usage21) ->
          ( usage.lu21_alias,
            Features.feature21_key usage.lu21_feature ))
        state.f21_legacy_usages;
  }

(* ---------- config.load check ---------- *)

type config_toml_state =
  | Config_toml_missing
  | Config_toml_parse_ok
  | Config_toml_parse_error of string
  | Config_toml_read_error of string

let startup_warning_count_details warnings =
  let count needle =
    List.length
      (List.filter
         (fun warning ->
           let haystack = String.lowercase_ascii warning in
           let rec contains i =
             i + String.length needle <= String.length haystack
             && (String.sub haystack i (String.length needle)
                 = needle
                || contains (i + 1))
           in
           contains 0)
         warnings)
  in
  Printf.sprintf "startup warnings: %d" (List.length warnings)
  :: List.map
       (fun (label, needle) ->
         Printf.sprintf "%s: %d" label (count needle))
       [
         ("startup warning skills", "skill");
         ("startup warning hooks", "hook");
         ("startup warning plugins", "plugin");
         ("startup warning MCP", "mcp");
         ("startup warning deprecated", "deprecated");
       ]

let tui_fullscreen_of_config (config : Cfg.config_toml) =
  match Toml.get "tui" config.Cfg.raw with
  | Some (Toml.Table tui) -> (
      match List.assoc_opt "fullscreen_transcript" tui with
      | Some (Toml.Boolean value) -> value
      | _ -> true)
  | _ -> true

(* Detail order is doctor.rs config_check + feature_flag_
   details + config_toml_details, with the load-ms detail
   appended by the caller arm (run_sync_check detail) and
   startup-warning details after it when present.  [log_dir]
   / [sqlite_home] default to CODEX_HOME/log and CODEX_HOME;
   root passes requirement/env-resolved values when set. *)
let config_check_parts ~codex_home ~cwd ~config ~startup_warnings
    ~config_toml_state ~load_ms =
  let rows = feature_flag_rows_of_config config in
  let details =
    [
      "configuration scope: invocation config, including \
       cloud-managed policy";
      "active thread overrides: not inspected";
      "CODEX_HOME: " ^ codex_home;
      "cwd: " ^ cwd;
      "model: "
      ^ Option.value config.Cfg.model ~default:"<default>";
      "model provider: "
      ^ Option.value config.Cfg.model_provider ~default:"openai";
      "configured TUI mode: "
      ^ if tui_fullscreen_of_config config then "fullscreen"
        else "scrollback";
      "log dir: "
      ^ Option.value config.Cfg.log_dir
          ~default:(Filename.concat codex_home "log");
      "sqlite home: "
      ^ Option.value config.Cfg.sqlite_home ~default:codex_home;
      Printf.sprintf "mcp servers: %d"
        (List.length config.Cfg.mcp_servers);
      Printf.sprintf "feature flags enabled: %d"
        (List.length rows.enabled_feature_flags);
      "enabled feature flags: "
      ^ display_list rows.enabled_feature_flags;
      "feature flag overrides: "
      ^ display_list rows.feature_flag_overrides;
    ]
    @ List.map
        (fun (alias, canonical) ->
          Printf.sprintf "legacy feature flag: %s -> %s" alias
            canonical)
        rows.legacy_feature_usages
    @ [
        "config.toml: "
        ^ Filename.concat codex_home "config.toml";
      ]
    @ (match config_toml_state with
      | Config_toml_missing -> [ "config.toml: missing" ]
      | Config_toml_parse_ok -> [ "config.toml parse: ok" ]
      | Config_toml_parse_error message ->
          [ "config.toml parse: " ^ message ]
      | Config_toml_read_error message ->
          [ "config.toml read: " ^ message ])
    @ [ Printf.sprintf "configuration load ms: %d" load_ms ]
  in
  let details, status =
    if startup_warnings = [] then (details, Doctor_ok)
    else
      ( details
        @ startup_warning_count_details startup_warnings
        @ List.map
            (fun warning -> "startup warning: " ^ warning)
            startup_warnings,
        Doctor_warning )
  in
  {
    check_id = "config.load";
    check_category = "config";
    check_status = status;
    check_summary = "config loaded";
    check_details = details;
    check_remediation = None;
  }

(* config_load_failure: only typed metadata is reported
   (error values can echo config). *)
type config_load_failure =
  | Load_failure_typed of {
      path : string;
      line : int;
      column : int;
    }
  | Load_failure_io_kind of string
  | Load_failure_other

let config_load_failure_parts failure =
  let details =
    match failure with
    | Load_failure_typed { path; line; column } ->
        [
          "error: invalid configuration";
          "file: " ^ path;
          Printf.sprintf "line: %d" line;
          Printf.sprintf "column: %d" column;
        ]
    | Load_failure_io_kind kind -> [ "error: " ^ kind ]
    | Load_failure_other -> [ "error: configuration load failed" ]
  in
  {
    check_id = "config.load";
    check_category = "config";
    check_status = Doctor_fail;
    check_summary = "config could not be loaded";
    check_details = details;
    check_remediation =
      Some
        "Fix the reported config error, then rerun codex doctor.";
  }

(* ---------- mcp.config check ---------- *)

let env_var_source_of (server : Cfg.mcp_server_config) name =
  match Toml.get "env_vars" server.Cfg.raw with
  | Some (Toml.Array items) ->
      List.find_map
        (function
          | Toml.Table entry -> (
              match
                ( List.assoc_opt "name" entry,
                  List.assoc_opt "source" entry )
              with
              | Some (Toml.String n), Some (Toml.String source)
                when n = name ->
                  Some source
              | _ -> None)
          | _ -> None)
        items
  | _ -> None

let mcp_check_parts ~config ~env_present ~cwd_exists
    ~command_resolves ~http_probe =
  let servers =
    List.sort
      (fun (a : Cfg.mcp_server_config) b ->
        String.compare a.name b.name)
      config.Cfg.mcp_servers
  in
  if servers = [] then
    {
      check_id = "mcp.config";
      check_category = "mcp";
      check_status = Doctor_ok;
      check_summary = "no MCP servers configured";
      check_details = [];
      check_remediation = None;
    }
  else
    let ema_idp_present =
      Mcp_text.ema_idp_present_of_config config
    in
    let disabled = ref 0 in
    let stdio_count = ref 0 in
    let http_count = ref 0 in
    let invalid_config = ref [] in
    let missing_env = ref [] in
    let unreachable_required = ref [] in
    let unreachable_optional = ref [] in
    let push bucket detail = bucket := !bucket @ [ detail ] in
    List.iter
      (fun (server : Cfg.mcp_server_config) ->
        let name = server.name in
        let disabled_server =
          not
            (Mcp_text.effective_enabled ~ema_idp_present server)
        in
        if disabled_server then incr disabled;
        match server.url with
        | None ->
            incr stdio_count;
            if not disabled_server then begin
              let command =
                Option.value server.command ~default:""
              in
              let command_is_empty = String.trim command = "" in
              if command_is_empty then
                push invalid_config
                  (name ^ ": stdio command is empty");
              let local =
                server.environment_id
                = Cfg.default_mcp_server_environment_id
              in
              if local then begin
                (match server.cwd with
                | Some cwd when not (cwd_exists cwd) ->
                    push invalid_config
                      (Printf.sprintf
                         "%s: cwd does not exist (%s)" name cwd)
                | _ -> ());
                if not command_is_empty then
                  match
                    command_resolves ~command ~cwd:server.cwd
                      ~env:server.env
                  with
                  | Ok () -> ()
                  | Error err ->
                      push invalid_config
                        (Printf.sprintf
                           "%s: stdio command %s is not \
                            resolvable (%s)"
                           name (Toml.rust_debug_string command) err)
              end
              else begin
                match server.cwd with
                | Some cwd
                  when not (Filename.is_relative cwd = false) ->
                    push invalid_config
                      (Printf.sprintf
                         "%s: remote stdio cwd is not absolute \
                          (%s)"
                         name cwd)
                | None ->
                    push invalid_config
                      (name
                     ^ ": remote stdio requires an explicit cwd")
                | Some _ -> ()
              end;
              List.iter
                (fun (key, _) ->
                  if String.trim key = "" then
                    push invalid_config
                      (Printf.sprintf "%s: empty env key %s" name
                         key))
                server.env;
              List.iter
                (fun env_var ->
                  if env_var_source_of server env_var = Some "remote"
                  then begin
                    if local then
                      push invalid_config
                        (Printf.sprintf
                           "%s: env_vars entry `%s` uses source \
                            `remote`, which requires remote MCP \
                            stdio"
                           name env_var)
                  end
                  else if not (env_present env_var) then
                    push missing_env
                      (Printf.sprintf
                         "%s: env var %s is not set" name env_var))
                server.env_vars
            end
        | Some url ->
            incr http_count;
            if not disabled_server then begin
              (match server.bearer_token_env_var with
              | Some env_var when not (env_present env_var) ->
                  push missing_env
                    (Printf.sprintf
                       "%s: bearer token env var %s is not set"
                       name env_var)
              | _ -> ());
              List.iter
                (fun (_, env_var) ->
                  if not (env_present env_var) then
                    push missing_env
                      (Printf.sprintf
                         "%s: header env var %s is not set" name
                         env_var))
                server.env_http_headers;
              match http_probe url with
              | Ok () -> ()
              | Error err ->
                  let detail =
                    Printf.sprintf "%s: %s (%s)" name url err
                  in
                  if server.required then
                    push unreachable_required detail
                  else push unreachable_optional detail
            end)
      servers;
    let details =
      [
        Printf.sprintf "configured servers: %d"
          (List.length servers);
        Printf.sprintf "disabled servers: %d" !disabled;
      ]
      (* BTreeMap transport order: stdio < streamable_http *)
      @ (if !stdio_count > 0 then
           [ Printf.sprintf "stdio servers: %d" !stdio_count ]
         else [])
      @ (if !http_count > 0 then
           [
             Printf.sprintf "streamable_http servers: %d"
               !http_count;
           ]
         else [])
      @ !invalid_config @ !missing_env
      @ List.map
          (fun detail -> "required reachability failed: " ^ detail)
          !unreachable_required
      @ List.map
          (fun detail -> "optional reachability failed: " ^ detail)
          !unreachable_optional
    in
    let hints =
      (if !invalid_config <> [] then
         [ "Correct the listed MCP server configuration errors." ]
       else [])
      @ (if !missing_env <> [] then
           [ "Set the missing MCP env vars." ]
         else [])
      @
      if !unreachable_required <> [] || !unreachable_optional <> []
      then
        [
          "Check that the MCP server is running and its URL is \
           reachable.";
        ]
      else []
    in
    let required_missing =
      List.exists
        (fun (server : Cfg.mcp_server_config) ->
          server.required
          && List.exists
               (fun detail ->
                 let prefix = server.name ^ ":" in
                 String.length detail >= String.length prefix
                 && String.sub detail 0 (String.length prefix)
                    = prefix)
               (!invalid_config @ !missing_env))
        servers
    in
    let status =
      if required_missing || !unreachable_required <> [] then
        Doctor_fail
      else if hints <> [] then Doctor_warning
      else Doctor_ok
    in
    let summary =
      match status with
      | Doctor_ok -> "MCP configuration is locally consistent"
      | Doctor_warning -> "MCP configuration has optional issues"
      | Doctor_fail ->
          "MCP configuration has failing required inputs or \
           reachability"
    in
    {
      check_id = "mcp.config";
      check_category = "mcp";
      check_status = status;
      check_summary = summary;
      check_details = details;
      check_remediation =
        (if status = Doctor_ok then None
         else
           Some
             (String.concat " "
                (hints
                @ [ "Alternatively, disable the affected server." ])));
    }
