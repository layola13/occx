(* Utils misc + adjacent small-crate bodies, round
   18 (tools side).  Semantic transcription of
   upstream codex-rs utils/approval-presets,
   utils/json-to-toml, utils/oss, utils/process,
   utils/cargo-bin, utils/git-discovery,
   utils/json-equality, utils/sandbox-summary,
   async-utils, tool-call-id, environment-id,
   network-policy-types and process-hardening.
   Effects (spawn, env read, HTTP readiness, git
   probe threads) are injected; decision order,
   caps and error wording are carried verbatim.
   Credential-adjacent values are presence/shape
   only -- no values are stored or rendered.

   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_json + Codex_utils_path_body reused
   unchanged; ococ permission/agent shapes were
   semantic reference only. *)

module Json = Codex_json
module Path_body = Codex_utils_path_body

let starts_with = Path_body.starts_with
let debug_quote = Path_body.debug_quote

(* ---------- utils/approval-presets ---------- *)

type ask_for_approval = On_request | Never | Unless_trusted
  | Granular

let ask_for_approval_name = function
  | On_request -> "on-request"
  | Never -> "never"
  | Unless_trusted -> "untrusted"
  | Granular -> "granular"

let built_in_profile_read_only = ":read-only"
let built_in_profile_workspace = ":workspace"
let built_in_profile_danger_full_access = ":danger-full-access"

type permission_profile_kind =
  | Profile_read_only
  | Profile_workspace_write
  | Profile_disabled
  | Profile_external
  | Profile_managed

type approval_preset = {
  preset_id : string;
  label : string;
  description : string;
  approval : ask_for_approval;
  active_profile_id : string;
  permission_profile : permission_profile_kind;
}

let builtin_approval_presets =
  [
    {
      preset_id = "read-only";
      label = "Read Only";
      description =
        "Codex can read files in the current workspace. Approval \
         is required to edit files or access the internet.";
      approval = On_request;
      active_profile_id = built_in_profile_read_only;
      permission_profile = Profile_read_only;
    };
    {
      preset_id = "auto";
      label = "Default";
      description =
        "Codex can read and edit files in the current workspace, \
         and run commands. Approval is required to access the \
         internet or edit other files. (Identical to Agent mode)";
      approval = On_request;
      active_profile_id = built_in_profile_workspace;
      permission_profile = Profile_workspace_write;
    };
    {
      preset_id = "full-access";
      label = "Full Access";
      description =
        "Codex can edit files outside this workspace and access \
         the internet without asking for approval. Exercise \
         caution when using.";
      approval = Never;
      active_profile_id = built_in_profile_danger_full_access;
      permission_profile = Profile_disabled;
    };
  ]

(* extends present -> None even for a built-in id. *)
let builtin_permission_profile_for_active ~id ~extends =
  if extends <> None then None
  else if id = built_in_profile_read_only then
    Some Profile_read_only
  else if id = built_in_profile_workspace then
    Some Profile_workspace_write
  else if id = built_in_profile_danger_full_access then
    Some Profile_disabled
  else None

(* ---------- utils/json-to-toml ---------- *)

type toml_value =
  | Toml_string of string
  | Toml_boolean of bool
  | Toml_integer of int64
  | Toml_float of float
  | Toml_array of toml_value list
  | Toml_table of (string * toml_value) list
  | Toml_datetime of string

(* Null -> empty string (TOML has no null); numbers
   prefer i64, then f64, else string rendering
   (u64 above i64::MAX that is not f64-exact still
   goes through as_f64 upstream -- the string arm
   is for arbitrary-precision literals only). *)
let rec json_to_toml (v : Json.t) : toml_value =
  match v with
  | Json.Null -> Toml_string ""
  | Json.Bool b -> Toml_boolean b
  | Json.Int i -> Toml_integer (Int64.of_int i)
  | Json.Float f -> Toml_float f
  | Json.Raw_number text ->
      Toml_float (Option.value (float_of_string_opt text) ~default:0.0)
  | Json.String s -> Toml_string s
  | Json.Array items -> Toml_array (List.map json_to_toml items)
  | Json.Object fields ->
      Toml_table
        (List.map (fun (k, v) -> (k, json_to_toml v)) fields)

let toml_value_kind = function
  | Toml_string _ -> "string"
  | Toml_boolean _ -> "boolean"
  | Toml_integer _ -> "integer"
  | Toml_float _ -> "float"
  | Toml_array _ -> "array"
  | Toml_table _ -> "table"
  | Toml_datetime _ -> "datetime"

(* ---------- utils/oss ---------- *)

let lmstudio_oss_provider_id = "lmstudio"
let ollama_oss_provider_id = "ollama"

(* Default model names live in the lmstudio/ollama
   crates (provider line); injected here. *)
let get_default_model_for_oss_provider ~lmstudio_default
    ~ollama_default provider_id =
  if provider_id = lmstudio_oss_provider_id then
    Some lmstudio_default
  else if provider_id = ollama_oss_provider_id then
    Some ollama_default
  else None

type oss_ready_step =
  | Oss_resolve_base_url
  | Oss_lmstudio_ensure of string option (* model *)
  | Oss_ollama_connect
  | Oss_ollama_ensure_responses_supported
  | Oss_ollama_ensure of string option
  | Oss_noop_unknown_provider

(* Error wrapping asymmetry: LM Studio base_url
   errors pass through setup_error (kind becomes
   Other, "OSS setup failed: ..."), Ollama
   connect-path base_url errors are returned raw
   before the final setup_error map applies to the
   ensure chain.  Unknown provider: Ok, provider
   never consulted. *)
let ensure_oss_provider_ready_plan ~provider_id ~provider_present
    ~base_url_present ~model =
  let base_url_error =
    if not provider_present then
      Some
        ( Path_body.Not_found,
          Printf.sprintf "Built-in provider %s not found"
            provider_id )
    else if not base_url_present then
      Some
        ( Path_body.Invalid_data,
          "oss provider must have a base_url" )
    else None
  in
  if provider_id = lmstudio_oss_provider_id then
    match base_url_error with
    | Some (_, msg) ->
        Error (Path_body.Other_kind, "OSS setup failed: " ^ msg)
    | None -> Ok [ Oss_resolve_base_url; Oss_lmstudio_ensure model ]
  else if provider_id = ollama_oss_provider_id then
    match base_url_error with
    | Some e -> Error e
    | None ->
        Ok
          [
            Oss_resolve_base_url;
            Oss_ollama_connect;
            Oss_ollama_ensure_responses_supported;
            Oss_ollama_ensure model;
          ]
  else Ok [ Oss_noop_unknown_provider ]

let oss_setup_error_wrap (kind, msg) =
  ignore kind;
  (Path_body.Other_kind, "OSS setup failed: " ^ msg)

(* ---------- utils/process ---------- *)

let create_no_window_flag = 0x0800_0000
let detached_process_flag = 0x0000_0008

(* background_command: CREATE_NO_WINDOW on Windows,
   plain Command elsewhere; callers keep env/stdio/
   lifetime; later creation_flags must retain the
   bit. *)
let background_command_plan ~windows program =
  ( program,
    if windows then [ create_no_window_flag ] else [] )

let background_command_retains_no_window flags =
  List.exists (fun f -> f land create_no_window_flag <> 0) flags

(* ---------- async-utils ---------- *)

let thread_stack_size_bytes = 16 * 1024 * 1024
let backoff_initial_delay_ms = 200
let backoff_factor = 2.0

(* backoff: attempts 0 and 1 both use the initial
   delay; jitter uniform in [0.9, 1.1); truncation
   to u64 ms at both steps.  Jitter injected. *)
let backoff_ms ~attempt ~jitter =
  let exp =
    backoff_factor
    ** float_of_int (max 0 (attempt - 1))
  in
  let base =
    int_of_float (float_of_int backoff_initial_delay_ms *. exp)
  in
  int_of_float (float_of_int base *. jitter)

let backoff_jitter_range = (0.9, 1.1)

(* pending_completion: receiver kept only while
   has_changed is Ok (sender alive); a dropped
   sender reads as changed/closed and is filtered. *)
let pending_completion ~has_changed_ok ~present =
  if present && has_changed_ok then Some () else None

type cancel_outcome = Completed | Cancelled

(* or_cancel select order: cancellation arm is
   listed first but tokio select is unbiased, so an
   already-cancelled token wins over a pending
   future and a ready future may win over a
   simultaneous cancel -- modelled as inputs. *)
let or_cancel_decision ~token_cancelled ~future_ready =
  if future_ready && not token_cancelled then Completed
  else if token_cancelled && not future_ready then Cancelled
  else if future_ready then Completed
  else Cancelled

(* ---------- tool-call-id / environment-id ---------- *)

type tool_call_id = string

let tool_call_id_of_string s : tool_call_id = s
let tool_call_id_as_str (id : tool_call_id) = id
let tool_call_id_compare = String.compare

(* serde transparent: wire form is the bare string. *)
let tool_call_id_to_json id = Json.String id

let tool_call_id_of_json = function
  | Json.String s -> Some s
  | _ -> None

type environment_id_pair = {
  registered : string;
  model_digits : string;
}

let environment_id_pair_prefix = "environment"

(* ---------- network-policy-types ---------- *)

type network_domain_permission = Perm_none | Perm_allow | Perm_deny

let network_domain_permission_rank = function
  | Perm_none -> 0
  | Perm_allow -> 1
  | Perm_deny -> 2

let network_domain_permission_name = function
  | Perm_none -> "none"
  | Perm_allow -> "allow"
  | Perm_deny -> "deny"

let network_domain_permission_of_name = function
  | "none" -> Some Perm_none
  | "allow" -> Some Perm_allow
  | "deny" -> Some Perm_deny
  | _ -> None

(* effective_entries: duplicate patterns resolve by
   precedence None < Allow < Deny, first-seen order
   preserved.  Serialization is a BTreeMap (sorted
   keys) of the effective entries; deserialization
   reads a BTreeMap, so wire order is sorted. *)
let effective_domain_entries entries =
  let order = ref [] in
  let table = ref [] in
  List.iter
    (fun (pattern, permission) ->
      if not (List.mem_assoc pattern !table) then (
        order := pattern :: !order;
        table := (pattern, permission) :: !table)
      else
        let current = List.assoc pattern !table in
        if
          network_domain_permission_rank permission
          > network_domain_permission_rank current
        then
          table :=
            (pattern, permission)
            :: List.remove_assoc pattern !table)
    entries;
  List.rev !order
  |> List.map (fun p -> (p, List.assoc p !table))

let serialize_domain_permissions entries =
  effective_domain_entries entries
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  |> List.map (fun (p, perm) ->
         (p, Json.String (network_domain_permission_name perm)))
  |> fun fields -> Json.Object fields

type network_unix_socket_permission = Sock_allow | Sock_deny

let network_unix_socket_permission_name = function
  | Sock_allow -> "allow"
  | Sock_deny -> "deny"

(* Allow socket keys must be NUL-free and absolute
   per executor OS; Deny keys retained unvalidated. *)
let validate_unix_socket_entry ~windows (path, permission) =
  match permission with
  | Sock_deny -> Ok ()
  | Sock_allow ->
      if String.contains path '\x00' then
        Error "unix socket allow path contains NUL"
      else if
        windows
        && not (Path_body.is_windows_drive_absolute_path path)
        && not (starts_with path "\\\\")
      then Error "unix socket allow path is not absolute"
      else if (not windows) && not (starts_with path "/") then
        Error "unix socket allow path is not absolute"
      else Ok ()

type environment_network_policy = {
  requires_proxy : bool;
  transparent_tcp : bool;
  domains : (string * network_domain_permission) list option;
  review_domains : string list;
  unix_sockets :
    (string * network_unix_socket_permission) list option;
  allow_upstream_proxy : bool;
  dangerously_allow_all_unix_sockets : bool;
  allow_local_binding : bool option;
  managed_allowed_domains_only : bool;
}

(* camelCase wire; requiresProxy/transparentTcp
   skipped when false, reviewDomains skipped when
   empty; domains/unixSockets/allowLocalBinding are
   plain Option fields (null when absent). *)
let environment_network_policy_to_json p =
  let fields = ref [] in
  let push k v = fields := (k, v) :: !fields in
  if p.managed_allowed_domains_only || true then
    push "managedAllowedDomainsOnly"
      (Json.Bool p.managed_allowed_domains_only);
  push "allowLocalBinding"
    (match p.allow_local_binding with
     | Some b -> Json.Bool b
     | None -> Json.Null);
  push "dangerouslyAllowAllUnixSockets"
    (Json.Bool p.dangerously_allow_all_unix_sockets);
  push "allowUpstreamProxy" (Json.Bool p.allow_upstream_proxy);
  push "unixSockets"
    (match p.unix_sockets with
     | None -> Json.Null
     | Some entries ->
         Json.Object
           (List.sort
              (fun (a, _) (b, _) -> String.compare a b)
              entries
           |> List.map (fun (k, v) ->
                  ( k,
                    Json.String
                      (network_unix_socket_permission_name v) ))));
  if p.review_domains <> [] then
    push "reviewDomains"
      (Json.Array (List.map (fun d -> Json.String d) p.review_domains));
  push "domains"
    (match p.domains with
     | None -> Json.Null
     | Some entries -> serialize_domain_permissions entries);
  if p.transparent_tcp then
    push "transparentTcp" (Json.Bool true);
  if p.requires_proxy then push "requiresProxy" (Json.Bool true);
  Json.Object !fields

type network_policy_decision = Decision_deny | Decision_ask

let network_policy_decision_name = function
  | Decision_deny -> "deny"
  | Decision_ask -> "ask"

type network_decision_source =
  | Baseline_policy
  | Mode_guard
  | Proxy_state
  | Decider

let network_decision_source_name = function
  | Baseline_policy -> "baseline_policy"
  | Mode_guard -> "mode_guard"
  | Proxy_state -> "proxy_state"
  | Decider -> "decider"

type credential_auth_method =
  | Auth_bearer
  | Auth_token
  | Auth_basic
  | Auth_header

let credential_auth_method_name = function
  | Auth_bearer -> "bearer"
  | Auth_token -> "token"
  | Auth_basic -> "basic"
  | Auth_header -> "header"

(* CredentialProviderConfig shape only: env var
   names, patterns, url prefixes; values never
   appear.  deny_unknown_fields, defaults empty. *)
type credential_provider_config = {
  env_names : string list;
  patterns : string list;
  url_prefixes : string list;
  url_prefix_from_env : string option;
  auth : credential_auth_method list;
  header_name : string option;
  prefix : string option;
}

let credential_provider_config_fields =
  [
    "env"; "patterns"; "url_prefixes"; "url_prefix_from_env";
    "auth"; "header"; "prefix";
  ]

let credential_provider_config_validate_keys keys =
  match
    List.find_opt
      (fun k -> not (List.mem k credential_provider_config_fields))
      keys
  with
  | Some k -> Error (Printf.sprintf "unknown field `%s`" k)
  | None -> Ok ()

(* Bare loopback hosts imply HTTP, other bare hosts
   imply HTTPS for url_prefixes. *)
let credential_url_prefix_scheme prefix =
  if starts_with prefix "https://" then "https"
  else if starts_with prefix "http://" then "http"
  else if
    starts_with prefix "localhost"
    || starts_with prefix "127."
    || starts_with prefix "[::1]"
  then "http"
  else "https"

(* ---------- process-hardening ---------- *)

let prctl_failed_exit_code = 5
let ptrace_deny_attach_failed_exit_code = 6
let set_rlimit_core_failed_exit_code = 7

type hardening_step =
  | Remove_env_prefix of string
  | Prctl_dumpable_off
  | Ptrace_deny_attach
  | Set_core_limit_zero
  | Disable_process_dumping

(* pre_main_hardening order per platform; env scrub
   prefixes are DYLD_ (macOS) / LD_ (linux/bsd). *)
let pre_main_hardening_plan platform =
  match platform with
  | "linux" ->
      [
        Remove_env_prefix "LD_";
        Prctl_dumpable_off;
        Set_core_limit_zero;
      ]
  | "macos" ->
      [
        Remove_env_prefix "DYLD_";
        Ptrace_deny_attach;
        Set_core_limit_zero;
      ]
  | "bsd" ->
      [ Remove_env_prefix "LD_"; Disable_process_dumping;
        Set_core_limit_zero ]
  | "windows" -> [ Set_core_limit_zero ]
  | _ -> []

let env_keys_with_prefix keys prefix =
  List.filter (fun k -> starts_with k prefix) keys

let hardening_failure_exit_code = function
  | Prctl_dumpable_off -> Some prctl_failed_exit_code
  | Ptrace_deny_attach -> Some ptrace_deny_attach_failed_exit_code
  | Set_core_limit_zero -> Some set_rlimit_core_failed_exit_code
  | Remove_env_prefix _ | Disable_process_dumping -> None

(* ---------- utils/cargo-bin ---------- *)

let runfiles_manifest_only_env = "RUNFILES_MANIFEST_ONLY"

type cargo_bin_error =
  | Current_exe of string
  | Current_dir of string
  | Resolved_path_does_not_exist of string * string
  | Cargo_bin_not_found of string * string list * string

let cargo_bin_error_message = function
  | Current_exe _ -> "failed to read current exe"
  | Current_dir _ -> "failed to read current directory"
  | Resolved_path_does_not_exist (key, path) ->
      Printf.sprintf
        "CARGO_BIN_EXE env var %s resolved to %s, but it does not exist"
        key (debug_quote path)
  | Cargo_bin_not_found (name, keys, fallback) ->
      Printf.sprintf
        "could not locate binary %s; tried env vars [%s]; %s"
        (debug_quote name)
        (String.concat ", " (List.map debug_quote keys))
        fallback

let cargo_bin_env_keys name =
  let first = "CARGO_BIN_EXE_" ^ name in
  let underscore =
    String.map (fun c -> if c = '-' then '_' else c) name
  in
  if underscore <> name then
    [ first; "CARGO_BIN_EXE_" ^ underscore ]
  else [ first ]

let runfiles_available ~env_present = env_present

(* resolve_bin_from_env: runfiles mode resolves via
   rlocation and absolutizes against cwd; plain mode
   accepts only absolute existing paths. *)
let resolve_bin_from_env_decision ~runfiles ~rlocation ~cwd
    ~exists key value =
  if runfiles then
    match rlocation value with
    | Some resolved ->
        let resolved =
          if Path_body.is_absolute_lexical resolved then resolved
          else Path_body.absolutize_from resolved cwd
        in
        if exists resolved then Ok resolved
        else Error (Resolved_path_does_not_exist (key, value))
    | None -> Error (Resolved_path_does_not_exist (key, value))
  else if Path_body.is_absolute_lexical value && exists value then
    Ok value
  else Error (Resolved_path_does_not_exist (key, value))

let cargo_bin_fallback_decision ~program ~cwd ~exists name keys =
  match program with
  | None ->
      Error
        (Cargo_bin_not_found
           ( name,
             keys,
             "assert_cmd fallback failed: binary not found" ))
  | Some prog ->
      let path =
        if Path_body.is_absolute_lexical prog then prog
        else Path_body.absolutize_from prog cwd
      in
      if exists path then Ok path
      else
        Error
          (Resolved_path_does_not_exist
             ("assert_cmd::Command::cargo_bin", path))

let resolve_bazel_runfile_plan ~bazel_package resource =
  match bazel_package with
  | None ->
      Error
        ( Path_body.Not_found,
          "BAZEL_PACKAGE was not set at compile time" )
  | Some pkg -> Ok ("_main/" ^ pkg ^ "/" ^ resource)

let find_resource_plan ~bazel_build ~runfiles ~manifest_dir
    ~bazel_package resource =
  if bazel_build || runfiles then
    resolve_bazel_runfile_plan ~bazel_package resource
  else Ok (manifest_dir ^ "/" ^ resource)

let normalize_runfile_path path =
  Path_body.absolutize_from path "/"

(* copy_executable / write_executable (unix) plans. *)
let write_executable_mode = 0o755

(* executable.rs (fix round 10 correction): Linux copies
   in a /bin/cp child, then re-applies the SOURCE
   permissions (fs::copy semantics against umask) -- not
   a fixed 0o755. *)
let copy_executable_steps =
  [
    "linux: /bin/cp -- source destination in a child process";
    "re-apply source permissions to destination";
    "non-linux: fs::copy";
  ]

(* ---------- utils/git-discovery ---------- *)

let max_concurrent_root_probes = 8
let git_root_thread_name = "codex-git-root"

type git_discovery_state = {
  capacity : int;
  in_flight : string list; (* cwd keys, insertion order *)
}

let git_discovery_default =
  { capacity = max_concurrent_root_probes; in_flight = [] }

type git_discover_action =
  | Join_existing_probe
  | Start_probe
  | Wait_for_capacity

(* discover loop: existing probe joins, capacity
   starts a new probe (insert before spawn, notify
   waiters after registering), otherwise wait on
   capacity_changed and retry from the top.  The
   notified future is created before locking so a
   completion cannot be missed. *)
let git_discover_decision state cwd =
  if List.mem cwd state.in_flight then Join_existing_probe
  else if List.length state.in_flight < state.capacity then
    Start_probe
  else Wait_for_capacity

let git_discovery_register state cwd =
  { state with in_flight = state.in_flight @ [ cwd ] }

(* ProbeGuard drop: remove entry, notify waiters.
   Worker spawn failure only warns; waiters then
   resolve to the default (None) once the sender
   drops. *)
let git_discovery_release state cwd =
  {
    state with
    in_flight = List.filter (fun c -> c <> cwd) state.in_flight;
  }

let git_probe_spawn_failure_warning error =
  Printf.sprintf "failed to start optional Git root probe: %s"
    error

(* ---------- utils/json-equality ---------- *)

let json_equality_max_depth = 64

(* equivalent: byte-equal fast path, else structural
   compare -- object key order irrelevant, duplicate
   keys collapse, numbers compare by decimal value
   (1 == 1.0 == 1e2), strings compare decoded,
   depth beyond 64 falls back to span bytes. *)
let decimal_parts number =
  let n = String.length number in
  let i = ref 0 in
  let negative =
    if !i < n && number.[!i] = '-' then (
      incr i;
      true)
    else false
  in
  let int_start = !i in
  while !i < n && Path_body.is_ascii_digit number.[!i] do
    incr i
  done;
  let int_part = String.sub number int_start (!i - int_start) in
  let frac_part =
    if !i < n && number.[!i] = '.' then (
      incr i;
      let s = !i in
      while !i < n && Path_body.is_ascii_digit number.[!i] do
        incr i
      done;
      String.sub number s (!i - s))
    else ""
  in
  let exp_part =
    if !i < n && (number.[!i] = 'e' || number.[!i] = 'E') then (
      incr i;
      let sign =
        if !i < n && number.[!i] = '-' then (
          incr i;
          -1)
        else (
          if !i < n && number.[!i] = '+' then incr i;
          1)
      in
      let s = !i in
      while !i < n && Path_body.is_ascii_digit number.[!i] do
        incr i
      done;
      let digits = String.sub number s (!i - s) in
      if digits = "" then 0 else sign * int_of_string digits)
    else 0
  in
  if int_part = "" && frac_part = "" then None
  else
    let digits = int_part ^ frac_part in
    let exponent = exp_part - String.length frac_part in
    (* strip leading zeros, then trailing zeros
       folding them into the exponent *)
    let digits =
      let j = ref 0 in
      while
        !j < String.length digits && digits.[!j] = '0'
      do
        incr j
      done;
      String.sub digits !j (String.length digits - !j)
    in
    if digits = "" then Some (false, "0", 0)
    else
      let rec strip d e =
        if d <> "" && d.[String.length d - 1] = '0' then
          strip (String.sub d 0 (String.length d - 1)) (e + 1)
        else (d, e)
      in
      let digits, exponent = strip digits exponent in
      Some (negative, digits, exponent)

let json_numbers_equivalent a b =
  match (decimal_parts a, decimal_parts b) with
  | Some x, Some y -> x = y
  | _ -> a = b

let rec json_value_equivalent ~depth (a : Json.t) (b : Json.t) =
  if depth <= 0 then Json.to_string a = Json.to_string b
  else
    match (a, b) with
    | Json.Null, Json.Null -> true
    | Json.Bool x, Json.Bool y -> x = y
    | Json.String x, Json.String y -> x = y
    | (Json.Int _ | Json.Float _ | Json.Raw_number _),
      (Json.Int _ | Json.Float _ | Json.Raw_number _) ->
        Json.number_equal a b
    | Json.Array xs, Json.Array ys ->
        List.length xs = List.length ys
        && List.for_all2
             (json_value_equivalent ~depth:(depth - 1))
             xs ys
    | Json.Object xs, Json.Object ys ->
        let dedupe fields =
          List.fold_left
            (fun acc (k, v) ->
              (k, v) :: List.remove_assoc k acc)
            [] fields
        in
        let xs = dedupe xs and ys = dedupe ys in
        List.length xs = List.length ys
        && List.for_all
             (fun (k, v) ->
               match List.assoc_opt k ys with
               | Some v' ->
                   json_value_equivalent ~depth:(depth - 1) v v'
               | None -> false)
             xs
    | _ -> false

let json_equivalent left right =
  if left = right then true
  else
    match (Json.of_string left, Json.of_string right) with
    | Ok a, Ok b ->
        json_value_equivalent ~depth:json_equality_max_depth a b
    | _ -> false

(* brackets scanner: brackets outside strings only,
   backslash escapes the next byte inside strings. *)
let json_brackets text =
  let acc = ref [] in
  let i = ref 0 in
  let n = String.length text in
  while !i < n do
    match text.[!i] with
    | '[' | '{' | ']' | '}' ->
        acc := (!i, text.[!i]) :: !acc;
        incr i
    | '"' ->
        incr i;
        while !i < n && text.[!i] <> '"' do
          if text.[!i] = '\\' then i := !i + 2 else incr i
        done;
        incr i
    | _ -> incr i
  done;
  List.rev !acc

(* ---------- utils/sandbox-summary ---------- *)

type fs_entry_path =
  | Entry_path of string (* PathUri string *)
  | Entry_special of string (* special kind name *)
  | Entry_glob of string

type fs_entry = { path : fs_entry_path; can_write : bool }

type summary_detail = Category_only | Include_writable_roots

(* summarize_with_detail decision table.  Disabled
   returns immediately (no network suffix);
   full-disk-write managed collapses to
   danger-full-access / external-sandbox by network;
   External keeps its label and may gain the suffix. *)
let summarize_permission_profile_decision ~profile ~network
    ~full_disk_write ~entries ~cwd ~cwd_opaque ~cwd_posix
    ~can_write_cwd ~workspace_roots ~can_write_root ~detail =
  let suffix s =
    if network then s ^ " (network access enabled)" else s
  in
  match profile with
  | Profile_disabled -> "danger-full-access"
  | Profile_external -> suffix "external-sandbox"
  | _ ->
      if full_disk_write then
        if network then "danger-full-access"
        else "external-sandbox"
      else
        let workspace_writable = ref false in
        let other_writes = ref false in
        let tmpdir_writable = ref false in
        let slash_tmp_writable = ref false in
        List.iter
          (fun entry ->
            if entry.can_write then
              match entry.path with
              | Entry_path p ->
                  if p = cwd then workspace_writable := true
                  else other_writes := true
              | Entry_glob _ -> ()
              | Entry_special kind -> (
                  match kind with
                  | "project_roots" -> workspace_writable := true
                  | "project_roots_subpath" ->
                      other_writes := true
                  | "root" -> other_writes := true
                  | "tmpdir" -> tmpdir_writable := true
                  | "slash_tmp" -> slash_tmp_writable := true
                  | _ -> ()))
          entries;
        let summary =
          if
            !workspace_writable && (cwd_opaque || can_write_cwd)
          then
            match detail with
            | Category_only -> "workspace-write"
            | Include_writable_roots ->
                let writable = ref [ "workdir" ] in
                if !slash_tmp_writable then
                  writable := !writable @ [ "/tmp" ];
                if !tmpdir_writable then
                  writable := !writable @ [ "$TMPDIR" ];
                let roots =
                  workspace_roots
                  |> List.filter (fun r -> r <> cwd)
                  |> List.filter can_write_root
                in
                writable := !writable @ roots;
                Printf.sprintf "workspace-write [%s]"
                  (String.concat ", " !writable)
          else if
            !workspace_writable || !other_writes
            || !tmpdir_writable
            || (cwd_posix && !slash_tmp_writable)
          then "custom permissions"
          else "read-only"
        in
        suffix summary

let differential_surfaces =
  [
    "approval presets table";
    "json-to-toml conversion";
    "oss provider readiness errors";
    "background command console flag";
    "async backoff jitter bounds";
    "network domain effective entries";
    "environment network policy wire shape";
    "cargo-bin env resolution";
    "git root discovery capacity";
    "json-equality structural compare";
    "sandbox summary labels";
    "process hardening plan";
  ]
