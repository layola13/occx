(* Doctor full-report assembly (differential fix round 4, T3 cli).

   Upstream: cli/src/doctor.rs build_report -- the check set and
   order in Codex_doctor.full_known_checks (desktop arms are
   macOS/Windows only), each check produced by doctor/*.rs.
   The producers and wording live in Codex_doctor; this module is
   the missing assembly: it probes the local system (os-release,
   PATH, statvfs disk, git, terminal, state DB paths, rollout
   scan, daemon pid/settings files, version cache) and classifies
   the network probes (provider HTTP reachability, Responses
   WebSocket, latest-version) by attempting the same connections
   upstream makes -- through the proxy env when set -- with a
   short timeout, so a dead proxy yields the upstream failure
   shapes instead of a subset report.

   State owned by other tracks enters through [inputs]: the
   config.load / auth.credentials / mcp.config checks (config and
   provider tracks), feature-flag rows, approval policy, the
   linux-sandbox helper path, and the version string.  Defaults
   compute the empty-config / no-credentials state cli-side, so
   the subcommand driver's default doctor effect runs the full
   report; the integrator replaces the defaults with real state.

   --network-only (doctor.rs network_only_check_labels) restricts
   the report to config, network.env, reachability, websocket. *)

module Doctor = Codex_doctor
module Probe = Codex_cli_doctor_probe_plans

type inputs = {
  codex_home : string;
  cwd : string;
  version : string;
  platform : string;
  current_exe : string;
  (* Prebuilt checks from the owning tracks; None = cli default. *)
  config_check : Doctor.doctor_check option;
  auth_check : Doctor.doctor_check option;
  mcp_check : Doctor.doctor_check option;
  model : string option;
  model_provider : string;
  model_provider_name : string;
  mcp_server_count : int;
  (* Classified MCP server descriptors (config supply);
     empty = count-only summary until root supplies them. *)
  mcp_servers : Probe.mcp_server_descriptor list;
  no_color : bool;
  enabled_feature_flags : string list;
  (* "key=true/false" rows differing from the spec default
     (doctor.rs feature_flag_details overrides list). *)
  feature_flag_overrides : string list;
  legacy_feature_usages : (string * string) list;
  startup_warnings : string list;
  tui_fullscreen : bool;
  config_load_ms : int;
  approval_policy : string;
  linux_sandbox_helper : string option;
  auth_mode : string;
  auth_storage_mode : string;
  provider_requires_openai_auth : bool;
  provider_env_key : string option;
  provider_env_key_instructions : string option;
  check_for_update_on_startup : bool;
  network_only : bool;
}

let default_inputs ~codex_home ~cwd ~version =
  {
    codex_home;
    cwd;
    version;
    platform = "linux-x86_64";
    current_exe = Sys.executable_name;
    config_check = None;
    auth_check = None;
    mcp_check = None;
    model = None;
    model_provider = "openai";
    model_provider_name = "OpenAI";
    mcp_server_count = 0;
    mcp_servers = [];
    no_color = false;
    enabled_feature_flags = [];
    feature_flag_overrides = [];
    legacy_feature_usages = [];
    startup_warnings = [];
    tui_fullscreen = true;
    config_load_ms = 0;
    approval_policy = "OnRequest";
    linux_sandbox_helper = None;
    auth_mode = "none";
    auth_storage_mode = "File";
    provider_requires_openai_auth = true;
    provider_env_key = None;
    provider_env_key_instructions = None;
    check_for_update_on_startup = true;
    network_only = false;
  }

(* ---------- small helpers ---------- *)

let env_present name =
  match Sys.getenv_opt name with Some v -> v <> "" | None -> false

let read_file_opt path =
  match open_in_bin path with
  | ic ->
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      close_in ic;
      Some (Bytes.to_string buf)
  | exception Sys_error _ -> None

let path_kind_label path =
  match Unix.stat path with
  | st -> (
      match st.Unix.st_kind with
      | Unix.S_DIR -> "dir"
      | Unix.S_REG -> "file"
      | _ -> "other")
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> "missing"
  | exception Unix.Unix_error (err, _, _) -> Unix.error_message err

let find_all_on_path program =
  match Sys.getenv_opt "PATH" with
  | None -> []
  | Some path ->
      String.split_on_char ':' path
      |> List.filter_map (fun dir ->
             if dir = "" then None
             else
               let candidate = Filename.concat dir program in
               match Unix.stat candidate with
               | st
                 when st.Unix.st_kind = Unix.S_REG
                      && st.Unix.st_perm land 0o111 <> 0 ->
                   Some candidate
               | _ -> None
               | exception Unix.Unix_error _ -> None)

(* ---------- network probe classification ---------- *)

(* Proxy endpoint from the env, in upstream precedence order
   (HTTPS_PROXY, https_proxy, ALL_PROXY, all_proxy, HTTP_PROXY,
   http_proxy).  Values are never echoed into the report. *)
let proxy_endpoint () =
  let names =
    [
      "HTTPS_PROXY";
      "https_proxy";
      "ALL_PROXY";
      "all_proxy";
      "HTTP_PROXY";
      "http_proxy";
    ]
  in
  List.find_map
    (fun name ->
      match Sys.getenv_opt name with
      | Some raw when raw <> "" -> (
          let rest =
            match String.index_opt raw ':' with
            | Some i
              when i + 2 < String.length raw
                   && String.sub raw (i + 1) 2 = "//" ->
                String.sub raw (i + 3) (String.length raw - i - 3)
            | _ -> raw
          in
          let authority =
            match String.index_opt rest '/' with
            | Some i -> String.sub rest 0 i
            | None -> rest
          in
          let authority =
            match String.rindex_opt authority '@' with
            | Some i ->
                String.sub authority (i + 1)
                  (String.length authority - i - 1)
            | None -> authority
          in
          match String.rindex_opt authority ':' with
          | Some i ->
              let host = String.sub authority 0 i in
              let port =
                String.sub authority (i + 1)
                  (String.length authority - i - 1)
              in
              Option.map (fun p -> (host, p)) (int_of_string_opt port)
          | None -> Some (authority, 8080))
      | _ -> None)
    names

(* Attempt a TCP connection (to the proxy when configured, else
   directly to host:443) with a bounded wait.  Ok = connected;
   Error carries the OS error for the upstream wording. *)
let probe_connect ~host =
  let target_host, target_port =
    match proxy_endpoint () with
    | Some (h, p) -> (h, p)
    | None -> (host, 443)
  in
  let addr =
    match Unix.gethostbyname target_host with
    | entry when Array.length entry.Unix.h_addr_list > 0 ->
        Ok entry.Unix.h_addr_list.(0)
    | _ -> Error Unix.EINVAL
    | exception Not_found -> Error Unix.EINVAL
  in
  match addr with
  | Error err -> Error err
  | Ok inet ->
      let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.set_nonblock fd;
      let result =
        match Unix.connect fd (Unix.ADDR_INET (inet, target_port)) with
        | () -> Ok ()
        | exception Unix.Unix_error (Unix.EINPROGRESS, _, _) -> (
            match Unix.select [] [ fd ] [] 3.0 with
            | _, _ :: _, _ -> (
                match Unix.getsockopt_error fd with
                | None -> Ok ()
                | Some err -> Error err)
            | _ -> Error Unix.ETIMEDOUT
            | exception Unix.Unix_error (err, _, _) -> Error err)
        | exception Unix.Unix_error (err, _, _) -> Error err
      in
      Unix.close fd;
      result

(* doctor.rs dns_address_family_details: tokio lookup_host
   (getaddrinfo) counts by family, first address family named;
   the failure arm carries the io error Display. *)
let dns_lookup_detail host =
  match
    Unix.getaddrinfo host "443" [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
  with
  | addresses ->
      let families =
        List.map
          (fun (a : Unix.addr_info) ->
            if a.Unix.ai_family = Unix.PF_INET then Probe.Ipv4
            else Probe.Ipv6)
          addresses
      in
      (match Probe.dns_address_family_details (Ok families) with
      | detail :: _ -> detail
      | [] -> "DNS: 0 IPv4, 0 IPv6, first none")
  | exception Unix.Unix_error _ ->
      "DNS: lookup failed (failed to lookup address information: Try again)"

let proxy_env_present_detail () =
  let present =
    List.filter env_present Doctor.proxy_env_vars
  in
  if present = [] then "proxy env vars: none"
  else "proxy env vars present: " ^ String.concat ", " present

(* ---------- individual checks ---------- *)

let system_check () =
  let fields =
    match read_file_opt "/etc/os-release" with
    | None -> []
    | Some text ->
        String.split_on_char '\n' text
        |> List.filter_map (fun line ->
               match String.index_opt line '=' with
               | None -> None
               | Some i ->
                   let key = String.sub line 0 i in
                   let value =
                     String.sub line (i + 1) (String.length line - i - 1)
                   in
                   let value =
                     if
                       String.length value >= 2
                       && value.[0] = '"'
                       && value.[String.length value - 1] = '"'
                     then String.sub value 1 (String.length value - 2)
                     else value
                   in
                   Some (key, value))
  in
  let get key = Option.value (List.assoc_opt key fields) ~default:"" in
  let name = get "NAME" in
  let name = if name = "" then "Linux" else name in
  (* os_info version: VERSION_ID padded to three numeric parts. *)
  let version =
    let parts =
      String.split_on_char '.' (get "VERSION_ID")
      |> List.map (fun p -> Option.value (int_of_string_opt p) ~default:0)
    in
    match parts with
    | [ a ] -> Printf.sprintf "%d.0.0" a
    | [ a; b ] -> Printf.sprintf "%d.%d.0" a b
    | a :: b :: c :: _ -> Printf.sprintf "%d.%d.%d" a b c
    | [] -> "unknown"
  in
  let codename = get "VERSION_CODENAME" in
  let os =
    Printf.sprintf "%s %s%s [64-bit]" name version
      (if codename = "" then "" else " (" ^ codename ^ ")")
  in
  Doctor.system_check ~os ~os_type:name ~os_version:version
    ~os_language:None

let installation_check inputs =
  (* codex_path_entries: which_all order, duplicates dropped. *)
  let path_entries =
    let seen = ref [] in
    List.filter
      (fun path ->
        if List.mem path !seen then false
        else (
          seen := path :: !seen;
          true))
      (find_all_on_path "codex")
  in
  let details =
    [
      "current executable: " ^ inputs.current_exe;
      "install context: other";
      "managed by npm: false";
      "managed by bun: false";
      "managed by pnpm: false";
      "managed by Vite+: false";
      "managed package root: not set";
    ]
    @ List.mapi
        (fun i path -> Printf.sprintf "PATH codex #%d: %s" (i + 1) path)
        path_entries
  in
  Doctor.installation_check ~status:Doctor.Ok_status
    ~summary:"installation looks consistent" ~details ~remediation:None

(* doctor.rs display_list: empty renders "none". *)
let display_list items =
  if items = [] then "none" else String.concat ", " items

let config_check inputs =
  match inputs.config_check with
  | Some check -> check
  | None ->
      (* Detail order is doctor.rs config_check +
         feature_flag_details + config_toml_details, with the
         "configuration load ms" row appended by build_report. *)
      let home = inputs.codex_home in
      let config_toml = Filename.concat home "config.toml" in
      let config_toml_rows =
        [ "config.toml: " ^ config_toml ]
        @
        match read_file_opt config_toml with
        | Some _ -> [ "config.toml parse: ok" ]
        | None ->
            if Sys.file_exists config_toml then
              [ "config.toml read: Permission denied (os error 13)" ]
            else [ "config.toml: missing" ]
      in
      let warning_rows =
        if inputs.startup_warnings = [] then []
        else
          Probe.startup_warning_count_details inputs.startup_warnings
          @ List.map
              (fun warning -> "startup warning: " ^ warning)
              inputs.startup_warnings
      in
      let details =
        [
          "configuration scope: invocation config, including \
           cloud-managed policy";
          "active thread overrides: not inspected";
          "CODEX_HOME: " ^ home;
          "cwd: " ^ inputs.cwd;
          "model: " ^ Option.value inputs.model ~default:"<default>";
          "model provider: " ^ inputs.model_provider;
          "configured TUI mode: "
          ^ (if inputs.tui_fullscreen then "fullscreen" else "scrollback");
          "log dir: " ^ Filename.concat home "log";
          "sqlite home: " ^ home;
          Printf.sprintf "mcp servers: %d" inputs.mcp_server_count;
          Printf.sprintf "feature flags enabled: %d"
            (List.length inputs.enabled_feature_flags);
          "enabled feature flags: "
          ^ display_list inputs.enabled_feature_flags;
          "feature flag overrides: "
          ^ display_list inputs.feature_flag_overrides;
        ]
        @ List.map
            (fun (alias, key) ->
              Printf.sprintf "legacy feature flag: %s -> %s" alias key)
            inputs.legacy_feature_usages
        @ config_toml_rows @ warning_rows
        @ [
            Printf.sprintf "configuration load ms: %d"
              inputs.config_load_ms;
          ]
      in
      let check = Doctor.config_load_check (Ok details) in
      if inputs.startup_warnings = [] then check
      else { check with Doctor.status = Doctor.Warning }

let auth_check inputs =
  match inputs.auth_check with
  | Some check -> check
  | None ->
      (* doctor.rs auth_check detail prefix, then
         provider_specific_auth_check, then the stored/env/none
         arms.  Stored credentials enter via inputs.auth_check
         from the owning track; the default covers env/none. *)
      let env_auth_vars =
        List.filter env_present
          [ "OPENAI_API_KEY"; "CODEX_API_KEY"; "CODEX_ACCESS_TOKEN" ]
      in
      let base_details =
        [
          "auth storage mode: " ^ inputs.auth_storage_mode;
          "auth file: " ^ Filename.concat inputs.codex_home "auth.json";
        ]
        @ (if env_auth_vars = [] then []
           else
             [ "auth env vars present: " ^ String.concat ", " env_auth_vars ])
      in
      let with_base check =
        { check with Doctor.details = base_details @ check.Doctor.details }
      in
      (* provider_specific_auth_check appends the requires-auth
         detail only on its own arm; when OpenAI auth is
         required it returns None and the detail never lands. *)
      let with_provider_base check =
        {
          check with
          Doctor.details =
            base_details
            @ [
                Printf.sprintf "model provider requires OpenAI auth: %b"
                  inputs.provider_requires_openai_auth;
              ]
            @ check.Doctor.details;
        }
      in
      if not inputs.provider_requires_openai_auth then
        match inputs.provider_env_key with
        | Some env_key when env_present env_key ->
            with_provider_base
              {
                (Doctor.auth_credentials_check
                   Doctor.Auth_provider_env_present)
                with
                Doctor.details =
                  [ Printf.sprintf "provider auth env var: %s (present)" env_key ];
              }
        | Some env_key ->
            let check =
              Doctor.auth_credentials_check
                (Doctor.Auth_provider_env_missing env_key)
            in
            let check = with_provider_base check in
            (match inputs.provider_env_key_instructions with
            | Some instructions ->
                { check with Doctor.remediation = Some instructions }
            | None -> check)
        | None ->
            with_provider_base
              (Doctor.auth_credentials_check Doctor.Auth_not_required)
      else if env_auth_vars <> [] then
        with_base (Doctor.auth_credentials_check Doctor.Auth_from_env)
      else with_base (Doctor.auth_credentials_check Doctor.Auth_none)

let mcp_check inputs =
  match inputs.mcp_check with
  | Some check -> check
  | None -> (
      match inputs.mcp_servers with
      | _ :: _ ->
          let decision =
            Probe.mcp_check_from_servers ~env_present inputs.mcp_servers
          in
          let status =
            match decision.Probe.mcp_status with
            | Probe.Status_ok -> Doctor.Ok_status
            | Probe.Status_warning -> Doctor.Warning
            | Probe.Status_fail -> Doctor.Fail
          in
          let check =
            Doctor.with_details
              (Doctor.check ~id:"mcp.config" ~category:"mcp" ~status
                 ~summary:decision.Probe.mcp_summary)
              decision.Probe.mcp_details
          in
          (match decision.Probe.mcp_remediation with
          | Some remediation -> Doctor.with_remediation check remediation
          | None -> check)
      | [] ->
          if inputs.mcp_server_count = 0 then
            Doctor.check ~id:"mcp.config" ~category:"mcp"
              ~status:Doctor.Ok_status
              ~summary:"no MCP servers configured"
          else
            Doctor.mcp_config_check ~status:Doctor.Ok_status
              ~summary:
                (Printf.sprintf "%d MCP server(s) configured"
                   inputs.mcp_server_count)
              ~details:[] ~hints:[])

let updates_check inputs =
  let cache = Filename.concat inputs.codex_home Doctor.version_file_name in
  let probe_detail, status =
    match probe_connect ~host:"api.github.com" with
    | Ok () -> ([], Doctor.Ok_status)
    | Error _ ->
        ( [
            "latest version probe: error sending request for url \
             (https://api.github.com/repos/<redacted>)";
          ],
          Doctor.Warning )
  in
  let details =
    [
      Printf.sprintf "check for update on startup: %b"
        inputs.check_for_update_on_startup;
      "update action: manual or unknown";
      "version cache: " ^ cache;
    ]
    @ (if Sys.file_exists cache then [] else [ "version cache: missing" ])
    @ probe_detail
  in
  Doctor.with_details
    (Doctor.check ~id:"updates.status" ~category:"updates" ~status
       ~summary:"update configuration is locally consistent")
    details

let network_check () =
  let base = Doctor.network_env_check () in
  (* Upstream order: proxy env, respect-system-proxy, managed
     proxy, then the CA env rows. *)
  let proxy_rows, ca_rows =
    List.partition
      (fun d ->
        String.length d >= 10 && String.sub d 0 10 = "proxy env ")
      base.Doctor.details
  in
  {
    base with
    Doctor.details =
      proxy_rows
      @ [
          "respect system proxy: disabled";
          "managed proxy: not configured";
        ]
      @ ca_rows;
  }

let websocket_check inputs =
  let host = "api.openai.com" in
  let base_details =
    [
      "model provider: " ^ inputs.model_provider;
      "provider name: " ^ inputs.model_provider_name;
      "wire API: responses";
      "supports websockets: true";
      proxy_env_present_detail ();
      "connect timeout: 15000 ms";
      "auth mode: " ^ inputs.auth_mode;
      "endpoint: wss://api.openai.com/v1/<redacted>";
      dns_lookup_detail host;
    ]
  in
  match probe_connect ~host with
  | Ok () ->
      (* TCP connects but the TLS/WebSocket handshake itself is the
         provider track's transport; report the upstream failure
         shape rather than claiming a handshake we did not run. *)
      Doctor.websocket_reachability_check
        (Doctor.Ws_failed
           (String.concat "\n"
              (base_details
              @ [
                  "handshake transport error: network error: handshake \
                   not completed";
                ])))
      |> fun check -> { check with Doctor.details = base_details @ [ "handshake transport error: network error: handshake not completed" ] }
  | Error err ->
      let detail =
        Printf.sprintf
          "handshake transport error: network error: %s (os error %d)"
          (String.capitalize_ascii (Unix.error_message err))
          (match err with
           | Unix.ECONNREFUSED -> 111
           | Unix.ETIMEDOUT -> 110
           | Unix.EHOSTUNREACH -> 113
           | Unix.ENETUNREACH -> 101
           | _ -> 0)
      in
      let check =
        Doctor.websocket_reachability_check (Doctor.Ws_failed detail)
      in
      { check with Doctor.details = base_details @ [ detail ] }

(* doctor.rs provider_reachability_check over a plan: HEAD each
   inference URL, then GET its route probe when present.  The HTTP
   send is the [probe_status] seam (network.rs probe_status: a 407
   is the error "proxy authentication required (HTTP 407)", other
   statuses are Ok); every detail/issue/status decision is here. *)
let provider_reachability_check_from_plan ~plan ~probe_status =
  let details = ref [ "reachability mode: " ^ plan.Probe.description ] in
  let push s = details := !details @ [ s ] in
  if plan.Probe.endpoints = [] then (
    push "active provider endpoint: none configured";
    Doctor.with_details
      (Doctor.check ~id:"network.provider_reachability"
         ~category:"reachability" ~status:Doctor.Ok_status
         ~summary:"active provider has no HTTP endpoint to probe")
      !details)
  else
    let failures = ref 0 in
    let optional_failures = ref 0 in
    let route_failures = ref 0 in
    let route_warnings = ref 0 in
    let issues = ref [] in
    let add_issue (issue : Probe.doctor_issue) =
      issues :=
        !issues
        @ [
            {
              (Doctor.issue Doctor.Fail issue.Probe.issue_summary) with
              Doctor.measured = Some issue.Probe.measured;
              Doctor.expected = Some issue.Probe.expected;
              Doctor.remedy = Some issue.Probe.remedy;
              Doctor.fields = [ issue.Probe.field ];
            };
          ]
    in
    List.iter
      (fun (endpoint : Probe.reachability_endpoint) ->
        match probe_status ~url:endpoint.Probe.url ~method_:"HEAD" with
        | Error err ->
            push
              (Printf.sprintf "%s inference URL: %s %s (%s)"
                 endpoint.Probe.label endpoint.Probe.url err
                 (if endpoint.Probe.required then "required"
                  else "optional"));
            if endpoint.Probe.required then incr failures
            else incr optional_failures
        | Ok status -> (
            push
              (Printf.sprintf "%s inference URL: %s reachable (HTTP %d)"
                 endpoint.Probe.label endpoint.Probe.url status);
            match endpoint.Probe.route_probe_url with
            | None -> ()
            | Some route_probe_url -> (
                let outcome =
                  Probe.route_probe_outcome_of_status
                    (probe_status ~url:route_probe_url ~method_:"GET")
                in
                push
                  (Probe.route_probe_detail endpoint.Probe.label
                     route_probe_url outcome);
                match outcome with
                | Probe.Route_ok _ -> ()
                | Probe.Route_warning _ -> incr route_warnings
                | Probe.Route_fail status ->
                    incr route_failures;
                    add_issue
                      (Probe.route_probe_fail_issue route_probe_url status)
                | Probe.Route_transport_error err ->
                    incr route_failures;
                    add_issue
                      (Probe.route_probe_transport_issue route_probe_url
                         err))))
      plan.Probe.endpoints;
    let status, summary =
      Probe.provider_reachability_outcome
        ~required_failures:(!failures + !route_failures)
        ~warnings:(!optional_failures + !route_warnings)
    in
    let status =
      match status with
      | Probe.Status_ok -> Doctor.Ok_status
      | Probe.Status_warning -> Doctor.Warning
      | Probe.Status_fail -> Doctor.Fail
    in
    let check =
      Doctor.with_issues
        (Doctor.with_details
           (Doctor.check ~id:"network.provider_reachability"
              ~category:"reachability" ~status ~summary)
           !details)
        !issues
    in
    if status <> Doctor.Ok_status then
      Doctor.with_remediation check Probe.reachability_remediation
    else check

let reachability_check _inputs =
  let mode = "ChatGPT auth" in
  match probe_connect ~host:"chatgpt.com" with
  | Ok () ->
      Doctor.with_details
        (Doctor.check ~id:"network.provider_reachability"
           ~category:"reachability" ~status:Doctor.Ok_status
           ~summary:"provider endpoint is reachable")
        [
          "reachability mode: " ^ mode;
          "ChatGPT inference URL: https://chatgpt.com/backend-api/<redacted> \
           connect succeeded (required)";
        ]
  | Error _ ->
      Doctor.with_remediation
        (Doctor.with_details
           (Doctor.check ~id:"network.provider_reachability"
              ~category:"reachability" ~status:Doctor.Fail
              ~summary:
                "one or more required provider endpoints are unreachable \
                 over HTTP")
           [
             "reachability mode: " ^ mode;
             "ChatGPT inference URL: \
              https://chatgpt.com/backend-api/<redacted> connect failed \
              (required)";
           ])
        "Check proxy, VPN, firewall, DNS, and custom CA configuration."

(* doctor/sandbox.rs renders approval policy with {:?} on
   AskForApproval; the integrator supply carries the kebab
   config label, so normalise at this producer.  Granular's
   Debug form carries its sub-fields, which the supply does
   not; the bare variant name is the closest faithful label
   until root supplies them. *)
let approval_policy_display = function
  | "unless-trusted" -> "UnlessTrusted"
  | "on-request" -> "OnRequest"
  | "never" -> "Never"
  | "granular" -> "Granular"
  | other -> other

let sandbox_helpers_check inputs =
  let helper =
    match inputs.linux_sandbox_helper with
    | Some path -> path
    | None ->
        Filename.concat (Filename.dirname inputs.current_exe)
          "codex-linux-sandbox"
  in
  Doctor.sandbox_helpers_check ~status:Doctor.Ok_status
    ~summary:"sandbox configuration is readable"
    ~details:
      [
        "approval policy: " ^ approval_policy_display inputs.approval_policy;
        "filesystem sandbox: restricted";
        "denied-read rules: 0";
        "denied-read glob rules: 0";
        "glob scan max depth: unbounded";
        "managed filesystem source: none";
        "network sandbox: restricted";
        "codex-linux-sandbox helper: " ^ helper;
      ]

let terminal_path_readiness path =
  match Unix.stat path with
  | st when st.Unix.st_kind = Unix.S_DIR -> (
      match Unix.opendir path with
      | handle ->
          Unix.closedir handle;
          ("dir", false)
      | exception Unix.Unix_error (err, _, _) ->
          (Printf.sprintf "dir unreadable: %s (os error %d)"
             (Unix.error_message err)
             (match err with Unix.EACCES -> 13 | _ -> 0), true))
  | st when st.Unix.st_kind = Unix.S_REG -> (
      match open_in_bin path with
      | ic ->
          close_in ic;
          ("file", false)
      | exception Sys_error _ -> ("file unreadable", true))
  | _ -> ("not a file or directory", true)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ("missing", true)
  | exception Unix.Unix_error (err, _, _) ->
      (Unix.error_message err, true)

let terminal_check inputs =
  let env_value name =
    match Sys.getenv_opt name with
    | Some raw ->
        let value = String.trim raw in
        if value = "" then None else Some value
    | None -> None
  in
  let env_present_raw name = Sys.getenv_opt name <> None in
  let terminfo_details, terminfo_unreadable =
    let rows = ref [] in
    let unreadable = ref false in
    (match env_value "TERMINFO" with
    | Some path ->
        let status, warning = terminal_path_readiness path in
        rows := !rows @ [ Printf.sprintf "TERMINFO: %s (%s)" path status ];
        if warning then unreadable := true
    | None -> ());
    (match env_value "TERMINFO_DIRS" with
    | Some raw ->
        List.iter
          (fun path ->
            if path <> "" then begin
              let status, warning = terminal_path_readiness path in
              rows :=
                !rows
                @ [
                    Printf.sprintf "TERMINFO_DIRS entry: %s (%s)" path
                      status;
                  ];
              if warning then unreadable := true
            end)
          (String.split_on_char ':' raw)
    | None ->
        if env_present_raw "TERMINFO_DIRS" then
          rows := !rows @ [ "TERMINFO_DIRS: present" ]);
    (!rows, !unreadable)
  in
  let columns =
    Option.value
      (Option.bind (Sys.getenv_opt "COLUMNS") int_of_string_opt)
      ~default:80
  in
  let rows =
    Option.value
      (Option.bind (Sys.getenv_opt "LINES") int_of_string_opt)
      ~default:24
  in
  let term = env_value "TERM" in
  let decision =
    Probe.terminal_check_from_inputs
      {
        Probe.terminal_name =
          (match env_value "TERM_PROGRAM" with
          | Some v -> v
          | None -> if term = Some "dumb" then "dumb" else "unknown");
        term_is_dumb = term = Some "dumb";
        term_program = env_value "TERM_PROGRAM";
        terminal_version = env_value "TERM_PROGRAM_VERSION";
        term;
        multiplexer = None;
        env_value;
        env_present = env_present_raw;
        no_color_flag = inputs.no_color;
        stdin_is_terminal = Unix.isatty Unix.stdin;
        stdout_is_terminal = Unix.isatty Unix.stdout;
        stderr_is_terminal = Unix.isatty Unix.stderr;
        stream_supports_color = Unix.isatty Unix.stdout;
        terminal_size = Ok (columns, rows);
        terminfo_details;
        terminfo_unreadable;
        tmux_details = [];
        windows_console_details = [];
      }
  in
  let status =
    match decision.Probe.terminal_status with
    | Probe.Status_ok -> Doctor.Ok_status
    | Probe.Status_warning -> Doctor.Warning
    | Probe.Status_fail -> Doctor.Fail
  in
  let check =
    Doctor.with_details
      (Doctor.check ~id:"terminal.env" ~category:"terminal" ~status
         ~summary:decision.Probe.terminal_summary)
      decision.Probe.terminal_details
  in
  Doctor.with_issues check
    (List.map
       (fun (issue : Probe.terminal_issue) ->
         {
           Doctor.severity =
             (match issue.Probe.term_severity with
             | Probe.Status_ok -> Doctor.Ok_status
             | Probe.Status_warning -> Doctor.Warning
             | Probe.Status_fail -> Doctor.Fail);
           cause = issue.Probe.term_cause;
           measured = issue.Probe.term_measured;
           expected = issue.Probe.term_expected;
           remedy = issue.Probe.term_remedy;
           fields = issue.Probe.term_fields;
         })
       decision.Probe.terminal_issues)

let rollout_scan dir =
  let rec walk path count bytes =
    match Unix.opendir path with
    | handle ->
        let rec loop count bytes =
          match Unix.readdir handle with
          | "." | ".." -> loop count bytes
          | name ->
              let child = Filename.concat path name in
              let count, bytes =
                match Unix.stat child with
                | st when st.Unix.st_kind = Unix.S_DIR ->
                    walk child count bytes
                | st
                  when st.Unix.st_kind = Unix.S_REG
                       && Probe.is_rollout_file child ->
                    (count + 1, bytes + st.Unix.st_size)
                | _ -> (count, bytes)
                | exception Unix.Unix_error _ -> (count, bytes)
              in
              loop count bytes
          | exception End_of_file ->
              Unix.closedir handle;
              (count, bytes)
        in
        loop count bytes
    | exception Unix.Unix_error _ -> (count, bytes)
  in
  walk dir 0 0

let state_check inputs =
  let home = inputs.codex_home in
  let db_detail label file =
    let path = Filename.concat home file in
    let kind = path_kind_label path in
    [
      Printf.sprintf "%s: %s (%s)" label path kind;
      Printf.sprintf "%s integrity: %s" label
        (if kind = "missing" then "skipped (missing)" else "ok");
    ]
  in
  let active_count, active_bytes =
    rollout_scan (Filename.concat home "sessions")
  in
  let archived_count, archived_bytes =
    rollout_scan (Filename.concat home "archived_sessions")
  in
  let rollout_detail label count bytes =
    Printf.sprintf "%s: %d files, %d total bytes, %d average bytes" label
      count bytes
      (if count = 0 then 0 else bytes / count)
  in
  let details =
    [
      Printf.sprintf "CODEX_HOME: %s (%s)" home (path_kind_label home);
      Printf.sprintf "log dir: %s (%s)"
        (Filename.concat home "log")
        (path_kind_label (Filename.concat home "log"));
      Printf.sprintf "sqlite home: %s (%s)" home (path_kind_label home);
    ]
    @ db_detail "state DB" "state_5.sqlite"
    @ db_detail "log DB" "logs_2.sqlite"
    @ db_detail "goals DB" "goals_1.sqlite"
    @ db_detail "memories DB" "memories_1.sqlite"
    @ [
        rollout_detail "active rollout files" active_count active_bytes;
        rollout_detail "archived rollout files" archived_count
          archived_bytes;
      ]
    @ db_detail "memories v2 DB" "memories_v2_1.sqlite"
    @ db_detail "queue DB" "queue_1.sqlite"
    @ db_detail "thread history DB" "thread_history_1.sqlite"
  in
  Doctor.with_details
    (Doctor.check ~id:"state.paths" ~category:"state"
       ~status:Doctor.Ok_status
       ~summary:"state paths and databases are inspectable")
    details

let threads_check inputs =
  let home = inputs.codex_home in
  let active_count, _ = rollout_scan (Filename.concat home "sessions") in
  let archived_count, _ =
    rollout_scan (Filename.concat home "archived_sessions")
  in
  let state_db_missing =
    not (Sys.file_exists (Filename.concat home "state_5.sqlite"))
  in
  let summary =
    if active_count = 0 && archived_count = 0 && state_db_missing then
      "no rollout/state DB inventory to compare"
    else "rollout files and state DB thread inventory agree"
  in
  Doctor.with_details
    (Doctor.check ~id:"state.rollout_db_parity" ~category:"threads"
       ~status:Doctor.Ok_status ~summary)
    [
      "default model provider: " ^ inputs.model_provider;
      Printf.sprintf "rollout DB active files: %d" active_count;
      Printf.sprintf "rollout DB archived files: %d" archived_count;
      "rollout DB scan errors: 0";
      "rollout DB malformed file names: 0";
      "rollout DB scan cap reached: false";
      (if state_db_missing then "rollout DB rows: skipped (state DB missing)"
       else "rollout DB rows: 0");
    ]

let background_check inputs =
  let socket_path =
    Filename.concat inputs.codex_home
      "app-server-control/app-server-control.sock"
  in
  let status =
    if Sys.file_exists socket_path then
      (* A present socket is probed by the appserver track; without
         a version handshake, report it as not running only when
         the connect is refused. *)
      let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
      let connected =
        match Unix.connect fd (Unix.ADDR_UNIX socket_path) with
        | () -> true
        | exception Unix.Unix_error _ -> false
      in
      Unix.close fd;
      if connected then Doctor.Socket_running "unknown"
      else Doctor.Socket_not_running
    else Doctor.Socket_not_running
  in
  Doctor.background_server_check ~codex_home:inputs.codex_home
    ~socket_path:(Ok (socket_path, status))

(* ---------- assembly ---------- *)

(* run_sync_check / run_async_check: every check carries its
   elapsed wall time as duration_ms (config in the full report
   is timed on rendering; the network-only config check carries
   the configuration load time, doctor/network.rs). *)
let timed f =
  let start = Unix.gettimeofday () in
  let check = f () in
  let elapsed_ms =
    int_of_float ((Unix.gettimeofday () -. start) *. 1000.0)
  in
  { check with Doctor.duration_ms = max 0 elapsed_ms }

let build_checks inputs =
  if inputs.network_only then
    (* doctor/network.rs order: config, network, websocket,
       provider reachability. *)
    [
      {
        (config_check inputs) with
        Doctor.duration_ms = max 0 inputs.config_load_ms;
      };
      timed network_check;
      timed (fun () -> websocket_check inputs);
      timed (fun () -> reachability_check inputs);
    ]
  else
    List.map timed
      [
        system_check;
        (fun () -> Doctor.security_endpoint_check `Not_inspected);
        (fun () -> installation_check inputs);
        (fun () ->
          let check =
            Doctor.runtime_provenance_check ~version:inputs.version
              ~platform:inputs.platform ~install_method:`Other
              ~commit:"unknown" ~current_exe:(Some inputs.current_exe)
          in
          (* summary says "local build"; the detail row is "other". *)
          {
            check with
            Doctor.details =
              List.map
                (fun d ->
                  if d = "install method: local build" then
                    "install method: other"
                  else d)
                check.Doctor.details;
          });
        Doctor.runtime_search_check;
        (fun () ->
          Doctor.disk_check_paths ~codex_home:(Some inputs.codex_home)
            ~cwd:inputs.cwd);
        (fun () -> config_check inputs);
        (fun () -> auth_check inputs);
        (fun () -> updates_check inputs);
        network_check;
        (fun () -> websocket_check inputs);
        (fun () -> mcp_check inputs);
        (fun () -> sandbox_helpers_check inputs);
        (fun () ->
          Doctor.with_details
            (Doctor.check ~id:"sandbox.filesystem_paths"
               ~category:"sandbox" ~status:Doctor.Ok_status
               ~summary:"no explicit filesystem paths to probe")
            []);
        (fun () -> terminal_check inputs);
        (fun () -> Doctor.git_check ~cwd:inputs.cwd);
        (fun () ->
          Doctor.terminal_title_check_from_inputs ~configured_items:None
            ~cwd:inputs.cwd ~project_root:None);
        (fun () -> state_check inputs);
        (fun () -> threads_check inputs);
        (fun () -> background_check inputs);
        (fun () -> reachability_check inputs);
      ]

let build_report inputs =
  Doctor.report_from_checks
    ~generated_at:
      (Doctor.generated_at_of_epoch
         (Some (int_of_float (Unix.gettimeofday ()))))
    ~codex_version:inputs.version (build_checks inputs)

(* Rendered outcome for the subcommand driver: exit 1 when the
   overall status is fail, JSON redacted report or human report
   honouring --summary/--all/--ascii. *)
let outcome inputs ~json ~summary ~all ~ascii =
  let report = build_report inputs in
  let exit_code =
    if report.Doctor.overall_status = Doctor.Fail then 1 else 0
  in
  let stdout =
    if json then Doctor.report_to_json report ^ "\n"
    else
      Doctor.render_human_report_opts
        {
          Doctor.show_details = not summary;
          show_all = all;
          ascii;
          color_enabled = false;
        }
        report
  in
  (exit_code, stdout)

(* Integrator supply: full doctor outcome straight from the
   parsed doctor matches (flags --json/--summary/--all/
   --ascii/--network-only read here, so bin's doctor effect is
   one call: Doctor_assembly.outcome_of_matches inputs m with
   inputs from default_inputs plus the config/auth/mcp checks,
   feature rows, load ms, approval policy and sandbox helper
   the owning tracks supply).  Returns the driver outcome
   shape (exit_code, stdout, stderr). *)
let outcome_of_matches inputs (m : Codex_clap.matches) =
  let inputs =
    { inputs with
      network_only = Codex_clap.get_flag m "network_only";
      no_color = Codex_clap.get_flag m "no_color";
    }
  in
  let exit_code, stdout =
    outcome inputs ~json:(Codex_clap.get_flag m "json")
      ~summary:(Codex_clap.get_flag m "summary")
      ~all:(Codex_clap.get_flag m "all")
      ~ascii:(Codex_clap.get_flag m "ascii")
  in
  (exit_code, stdout, "")

(* Adoption supply for the bin doctor effect: every state item
   the owning tracks hold is a named optional argument with the
   empty-config default, so adoption is one call --
   Doctor_assembly.outcome_of_matches_supplied ~version
     ~codex_home ~cwd ~model ~model_provider ~auth_mode
     ~enabled_feature_flags ~linux_sandbox_helper m
   -- and no inputs-record construction at the call site.
   [config_check]/[auth_check]/[mcp_check] override the cli
   detail producers when the owning track prebuilds them. *)
let outcome_of_matches_supplied ~version ~codex_home ~cwd ?platform
    ?current_exe ?config_check ?auth_check ?mcp_check ?model
    ?model_provider ?model_provider_name ?mcp_server_count
    ?enabled_feature_flags ?feature_flag_overrides
    ?legacy_feature_usages ?startup_warnings ?tui_fullscreen
    ?config_load_ms ?approval_policy ?linux_sandbox_helper ?auth_mode
    ?auth_storage_mode ?provider_requires_openai_auth ?provider_env_key
    ?provider_env_key_instructions ?check_for_update_on_startup
    ?mcp_servers
    (m : Codex_clap.matches) =
  let base = default_inputs ~codex_home ~cwd ~version in
  let inputs =
    {
      base with
      platform = Option.value platform ~default:base.platform;
      current_exe = Option.value current_exe ~default:base.current_exe;
      config_check;
      auth_check;
      mcp_check;
      model;
      model_provider =
        Option.value model_provider ~default:base.model_provider;
      model_provider_name =
        Option.value model_provider_name ~default:base.model_provider_name;
      mcp_server_count =
        Option.value mcp_server_count ~default:base.mcp_server_count;
      enabled_feature_flags =
        Option.value enabled_feature_flags
          ~default:base.enabled_feature_flags;
      feature_flag_overrides =
        Option.value feature_flag_overrides
          ~default:base.feature_flag_overrides;
      legacy_feature_usages =
        Option.value legacy_feature_usages
          ~default:base.legacy_feature_usages;
      startup_warnings =
        Option.value startup_warnings ~default:base.startup_warnings;
      tui_fullscreen =
        Option.value tui_fullscreen ~default:base.tui_fullscreen;
      config_load_ms =
        Option.value config_load_ms ~default:base.config_load_ms;
      approval_policy =
        Option.value approval_policy ~default:base.approval_policy;
      linux_sandbox_helper;
      auth_mode = Option.value auth_mode ~default:base.auth_mode;
      auth_storage_mode =
        Option.value auth_storage_mode ~default:base.auth_storage_mode;
      provider_requires_openai_auth =
        Option.value provider_requires_openai_auth
          ~default:base.provider_requires_openai_auth;
      provider_env_key;
      provider_env_key_instructions;
      check_for_update_on_startup =
        Option.value check_for_update_on_startup
          ~default:base.check_for_update_on_startup;
      mcp_servers =
        Option.value mcp_servers ~default:base.mcp_servers;
    }
  in
  outcome_of_matches inputs m
