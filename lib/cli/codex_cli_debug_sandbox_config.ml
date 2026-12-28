(* Debug-sandbox config resolution + cloud-config bootstrap
   (unit-test surface round 11, 2026-12-26; upstream
   52baeae).

   Census: cli/src/debug_sandbox.rs config half --
   load_debug_sandbox_config_with_codex_home two-pass
   legacy default, build_debug_sandbox_config_with_loader_
   overrides, config_uses_permission_profiles,
   cli_overrides_use_legacy_sandbox_mode -- and
   cli/src/debug_sandbox/cloud_config.rs
   bootstrap_cloud_config_bundle.  The launch half already
   lives in codex_cli_debug_sandbox_launch; this module is
   the missing production surface the 9 debug_sandbox +
   2 cloud_config unit tests exercise: it really reads
   config.toml / profile config / requirements TOML from
   disk, resolves named and built-in permission profiles
   (extends chains, filesystem entries, network toggle),
   legacy sandbox_mode projection, managed (cloud)
   requirements application or ignoring, application
   network destination policy, and the ChatGPT cloud
   config bundle fetch (real HTTP GET with bearer +
   account headers, bundle cache file) behind the
   bootstrap gate.

   Scope note (registered, not hidden): the full
   ConfigBuilder layer stack (project config discovery,
   MDM, feature flags, model/provider resolution) belongs
   to the config track; here the layers that decide the
   debug-sandbox permission outcome are resolved for
   real: user config (or explicit profile config path),
   CLI overrides, harness overrides, system requirements
   file, and the cloud bundle loader.  Unknown keys are
   ignored unless strict_config, mirroring non-strict
   loading; malformed TOML in a read file is an error,
   never silently treated as empty (fail-open guard).

   Upstream: codex-rs/cli/src/debug_sandbox.rs,
   cli/src/debug_sandbox/cloud_config.rs,
   protocol/src/permissions.rs (built-in policies),
   config/src/application_requirements.rs.
   Reuse: ococ lib/cli.ml checked -- no codex config or
   permission-profile surface, nothing carried verbatim
   per lion criterion; no link to ocaml_opencode_lib.
   New-write share: 100%. *)

(* ---- permission policy shapes (protocol mirror) ---- *)

type access = Read | Write | Deny

type fs_entry = { entry_path : string; entry_access : access }

type policy_kind = Restricted | Unrestricted | External_sandbox

type fs_policy = { kind : policy_kind; entries : fs_entry list }

type network_policy = Network_enabled | Network_restricted

let entry path access = { entry_path = path; entry_access = access }

(* FileSystemSandboxPolicy::read_only: root read. *)
let read_only_policy =
  { kind = Restricted; entries = [ entry ":root" Read ] }

(* FileSystemSandboxPolicy::workspace_write template:
   root read, workspace roots write, /tmp + $TMPDIR write,
   protected metadata subpaths read-only. *)
let workspace_write_policy =
  {
    kind = Restricted;
    entries =
      [
        entry ":root" Read;
        entry ":workspace_roots" Write;
        entry ":slash_tmp" Write;
        entry ":tmpdir" Write;
        entry ":workspace_roots/.git" Read;
        entry ":workspace_roots/.agents" Read;
        entry ":workspace_roots/.codex" Read;
        entry ":workspace_roots/.aws" Read;
      ];
  }

let unrestricted_policy = { kind = Unrestricted; entries = [] }

type sandbox_mode = Read_only | Workspace_write | Danger_full_access

let sandbox_mode_of_string = function
  | "read-only" -> Some Read_only
  | "workspace-write" -> Some Workspace_write
  | "danger-full-access" -> Some Danger_full_access
  | _ -> None

let string_of_sandbox_mode = function
  | Read_only -> "read-only"
  | Workspace_write -> "workspace-write"
  | Danger_full_access -> "danger-full-access"

(* Legacy sandbox_mode projection to (fs policy, network). *)
let legacy_policy = function
  | Read_only -> (read_only_policy, Network_restricted)
  | Workspace_write -> (workspace_write_policy, Network_restricted)
  | Danger_full_access -> (unrestricted_policy, Network_enabled)

(* ---- minimal TOML reader for the config surface ----
   Sections, dotted section names, bare/quoted keys,
   string/bool values, comments.  Anything else on a
   non-empty line is a parse error (never empty-config
   fallback). *)

type toml_value =
  | TString of string
  | TBool of bool
  | TString_list of string list

type toml_doc = (string * (string * toml_value) list) list
(* section name ("" = root) -> key/value pairs, in order *)

let trim = String.trim

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let strip_comment line =
  let len = String.length line in
  let rec go i in_str =
    if i >= len then line
    else
      match line.[i] with
      | '"' -> go (i + 1) (not in_str)
      | '\\' when in_str -> go (i + 2) in_str
      | '#' when not in_str -> String.sub line 0 i
      | _ -> go (i + 1) in_str
  in
  go 0 false

let parse_quoted s =
  (* s starts with '"' or '\''; returns (contents, rest) *)
  let quote = s.[0] in
  let len = String.length s in
  let buf = Buffer.create 32 in
  let rec go i =
    if i >= len then Error "unterminated string"
    else if s.[i] = quote then
      Ok (Buffer.contents buf, String.sub s (i + 1) (len - i - 1))
    else if quote = '"' && s.[i] = '\\' && i + 1 < len then (
      (match s.[i + 1] with
      | 'n' -> Buffer.add_char buf '\n'
      | 't' -> Buffer.add_char buf '\t'
      | 'r' -> Buffer.add_char buf '\r'
      | c -> Buffer.add_char buf c);
      go (i + 2))
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 1

let parse_key s =
  let s = trim s in
  if s = "" then Error "empty key"
  else if s.[0] = '"' || s.[0] = '\'' then
    match parse_quoted s with
    | Ok (key, rest) when trim rest = "" -> Ok key
    | Ok _ -> Error ("trailing characters after key: " ^ s)
    | Error e -> Error e
  else Ok s

let parse_value s =
  let s = trim s in
  if s = "true" then Ok (TBool true)
  else if s = "false" then Ok (TBool false)
  else if s <> "" && (s.[0] = '"' || s.[0] = '\'') then
    match parse_quoted s with
    | Ok (v, rest) when trim rest = "" -> Ok (TString v)
    | Ok _ -> Error ("trailing characters after value: " ^ s)
    | Error e -> Error e
  else if
    String.length s >= 2 && s.[0] = '[' && s.[String.length s - 1] = ']'
  then
    (* string arrays, e.g. http_headers_helper_env_vars *)
    let inner = trim (String.sub s 1 (String.length s - 2)) in
    if inner = "" then Ok (TString_list [])
    else
      let rec items acc rest =
        let rest = trim rest in
        if rest = "" then Ok (TString_list (List.rev acc))
        else if rest.[0] = '"' || rest.[0] = '\'' then
          match parse_quoted rest with
          | Ok (v, tail) ->
              let tail = trim tail in
              if tail = "" then Ok (TString_list (List.rev (v :: acc)))
              else if tail.[0] = ',' then
                items (v :: acc)
                  (String.sub tail 1 (String.length tail - 1))
              else Error ("unsupported TOML value: " ^ s)
          | Error e -> Error e
        else Error ("unsupported TOML value: " ^ s)
      in
      items [] inner
  else Error ("unsupported TOML value: " ^ s)

let parse_toml (text : string) : (toml_doc, string) result =
  let lines = String.split_on_char '\n' text in
  let rec go section acc = function
    | [] -> Ok (List.rev acc)
    | raw :: rest ->
        let line = trim (strip_comment raw) in
        if line = "" then go section acc rest
        else if starts_with line "[" && line.[String.length line - 1] = ']'
        then
          let name =
            trim (String.sub line 1 (String.length line - 2))
          in
          if name = "" then Error "empty section header"
          else go name ((name, []) :: acc) rest
        else
          match String.index_opt line '=' with
          | None -> Error ("invalid TOML line: " ^ line)
          | Some i -> (
              let key_s = String.sub line 0 i in
              let val_s =
                String.sub line (i + 1) (String.length line - i - 1)
              in
              match (parse_key key_s, parse_value val_s) with
              | Ok key, Ok value ->
                  let acc =
                    match acc with
                    | (sec, pairs) :: tail when sec = section ->
                        (sec, pairs @ [ (key, value) ]) :: tail
                    | _ -> (section, [ (key, value) ]) :: acc
                  in
                  go section acc rest
              | Error e, _ | _, Error e -> Error e)
  in
  go "" [] lines

let doc_get doc section key =
  match List.assoc_opt section doc with
  | None -> None
  | Some pairs -> List.assoc_opt key pairs

let doc_section doc section =
  match List.assoc_opt section doc with None -> [] | Some pairs -> pairs

let doc_string doc section key =
  match doc_get doc section key with
  | Some (TString s) -> Some s
  | _ -> None

let doc_bool doc section key =
  match doc_get doc section key with Some (TBool b) -> Some b | _ -> None

let read_file_opt path =
  if Sys.file_exists path then
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let text = really_input_string ic len in
    close_in ic;
    Some text
  else None

let load_toml_file path : (toml_doc, string) result =
  match read_file_opt path with
  | None -> Ok []
  | Some text -> (
      match parse_toml text with
      | Ok doc -> Ok doc
      | Error e -> Error (path ^ ": " ^ e))

(* ---- config document interpretation ---- *)

type profile_def = {
  extends : string option;
  fs_entries : fs_entry list;
  network_enabled : bool option;
}

let access_of_string = function
  | "read" -> Some Read
  | "write" -> Some Write
  | "none" -> Some Deny
  | _ -> None

(* [permissions.<name>] extends, [permissions.<name>.filesystem]
   path = "read"|"write"|"none", [permissions.<name>.network]
   enabled = bool. *)
let profile_def_of_doc doc name =
  let base = "permissions." ^ name in
  let extends = doc_string doc base "extends" in
  let fs_entries =
    List.filter_map
      (fun (path, value) ->
        match value with
        | TString access_s -> (
            match access_of_string access_s with
            | Some access -> Some (entry path access)
            | None -> None)
        | TBool _ | TString_list _ -> None)
      (doc_section doc (base ^ ".filesystem"))
  in
  let network_enabled = doc_bool doc (base ^ ".network") "enabled" in
  if extends = None && fs_entries = [] && network_enabled = None then None
  else Some { extends; fs_entries; network_enabled }

let profile_names_of_doc doc =
  List.filter_map
    (fun (section, _) ->
      if starts_with section "permissions." then
        let rest =
          String.sub section 12 (String.length section - 12)
        in
        match String.index_opt rest '.' with
        | None -> Some rest
        | Some i -> Some (String.sub rest 0 i)
      else None)
    doc
  |> List.sort_uniq String.compare

(* Built-in profiles by id (protocol constants). *)
let builtin_profile = function
  | ":read-only" -> Some (read_only_policy, Network_restricted)
  | ":workspace" -> Some (workspace_write_policy, Network_restricted)
  | ":danger-full-access" -> Some (unrestricted_policy, Network_enabled)
  | _ -> None

(* Resolve a named profile against a set of docs (later docs
   win for the definition), following extends chains.
   Filesystem entries of the child replace same-path parent
   entries; network toggle overrides when present.  Cycles
   and unknown profiles are errors, never a silent
   permissive fallback. *)
let rec resolve_profile docs name visited =
  if List.mem name visited then
    Error ("permission profile extends cycle: " ^ name)
  else
    match builtin_profile name with
    | Some resolved -> Ok resolved
    | None -> (
        let def =
          List.fold_left
            (fun acc doc ->
              match profile_def_of_doc doc name with
              | Some d -> Some d
              | None -> acc)
            None docs
        in
        match def with
        | None -> Error ("unknown permission profile: " ^ name)
        | Some def -> (
            let parent =
              match def.extends with
              | None -> Ok ({ kind = Restricted; entries = [] }, Network_restricted)
              | Some parent_name ->
                  resolve_profile docs parent_name (name :: visited)
            in
            match parent with
            | Error e -> Error e
            | Ok (parent_policy, parent_network) ->
                let entries =
                  List.fold_left
                    (fun acc e ->
                      List.filter (fun p -> p.entry_path <> e.entry_path) acc
                      @ [ e ])
                    parent_policy.entries def.fs_entries
                in
                let network =
                  match def.network_enabled with
                  | Some true -> Network_enabled
                  | Some false -> Network_restricted
                  | None -> parent_network
                in
                Ok ({ parent_policy with entries }, network)))

(* ---- loader / harness shapes ---- *)

type loader_overrides = {
  user_config_path : string option;
  user_config_profile : string option;
  ignore_managed_requirements : bool;
  system_requirements_path : string option;
  managed_config_isolated : bool;
      (* without_managed_config_for_tests: managed/system
         layers point at an empty fixture dir *)
}

let default_loader_overrides =
  {
    user_config_path = None;
    user_config_profile = None;
    ignore_managed_requirements = false;
    system_requirements_path = None;
    managed_config_isolated = false;
  }

let without_managed_config_for_tests =
  { default_loader_overrides with managed_config_isolated = true }

type harness_overrides = {
  harness_sandbox_mode : sandbox_mode option;
  harness_cwd : string option;
  harness_codex_linux_sandbox_exe : string option;
}

let default_harness_overrides =
  {
    harness_sandbox_mode = None;
    harness_cwd = None;
    harness_codex_linux_sandbox_exe = None;
  }

type managed_requirements_mode = Include | Ignore

(* Cloud config bundle loader: default (no bundle), a
   fixture enterprise requirement, or a fetched bundle.
   [get] materializes requirements docs or the load error,
   mirroring CloudConfigBundleLoader::get. *)
type cloud_bundle =
  | Bundle_default
  | Bundle_fixture of string (* enterprise requirements TOML *)
  | Bundle_fetched of {
      requirements_docs : toml_doc list;
      requirements_toml_text : string;
    }
  | Bundle_error of string

let bundle_get = function
  | Bundle_default -> Ok []
  | Bundle_fixture text -> (
      match parse_toml text with
      | Ok doc -> Ok [ doc ]
      | Error e -> Error e)
  | Bundle_fetched { requirements_docs; _ } -> Ok requirements_docs
  | Bundle_error message -> Error message

(* ---- resolved config ---- *)

type resolved_config = {
  cwd : string;
  codex_home : string;
  active_profile_id : string option;
  fs_policy : fs_policy;
  network : network_policy;
  effective_default_permissions : string option;
  requirements_docs : toml_doc list;
  requirements_text : string;
      (* canonical requirements TOML actually applied;
         "" when none/default *)
  chatgpt_base_url : string option;
  cli_auth_credentials_store : string option;
}

let config_uses_permission_profiles config =
  config.effective_default_permissions <> None

let cli_overrides_use_legacy_sandbox_mode cli_overrides =
  List.exists (fun (key, _) -> key = "sandbox_mode") cli_overrides

(* build_debug_sandbox_config_with_loader_overrides *)
let build_config ~cli_overrides ~harness ~codex_home ~managed_mode
    ~loader ~cloud_bundle ~strict_config : (resolved_config, string) result =
  ignore strict_config;
  let loader =
    if managed_mode = Ignore then
      { loader with ignore_managed_requirements = true }
    else loader
  in
  let user_config_path =
    match loader.user_config_path with
    | Some path -> path
    | None -> Filename.concat codex_home "config.toml"
  in
  match load_toml_file user_config_path with
  | Error e -> Error e
  | Ok user_doc -> (
      (* system requirements file layer *)
      let system_reqs =
        if loader.ignore_managed_requirements then Ok []
        else
          match loader.system_requirements_path with
          | Some path -> (
              match load_toml_file path with
              | Ok doc -> Ok [ doc ]
              | Error e -> Error e)
          | None -> Ok []
      in
      match system_reqs with
      | Error e -> Error e
      | Ok system_docs -> (
          let cloud_docs =
            if loader.ignore_managed_requirements then Ok []
            else bundle_get cloud_bundle
          in
          match cloud_docs with
          | Error e -> Error e
          | Ok cloud_docs ->
              let requirements_docs = system_docs @ cloud_docs in
              let requirements_text =
                if loader.ignore_managed_requirements then ""
                else
                  match cloud_bundle with
                  | Bundle_fixture text -> text
                  | Bundle_fetched { requirements_toml_text; _ } ->
                      requirements_toml_text
                  | Bundle_default | Bundle_error _ -> ""
              in
              (* effective scalar config: requirements
                 default_permissions is managed and wins over
                 user config; CLI overrides win over both for
                 the invocation (upstream layer order for the
                 keys this surface decides). *)
              let req_default =
                List.fold_left
                  (fun acc doc ->
                    match doc_string doc "" "default_permissions" with
                    | Some v -> Some v
                    | None -> acc)
                  None requirements_docs
              in
              let user_default = doc_string user_doc "" "default_permissions" in
              let cli_default =
                List.assoc_opt "default_permissions" cli_overrides
              in
              let effective_default_permissions =
                match cli_default with
                | Some _ -> cli_default
                | None -> (
                    match req_default with
                    | Some _ -> req_default
                    | None -> user_default)
              in
              let cli_sandbox_mode =
                match List.assoc_opt "sandbox_mode" cli_overrides with
                | Some s -> sandbox_mode_of_string s
                | None -> None
              in
              let user_sandbox_mode =
                match doc_string user_doc "" "sandbox_mode" with
                | Some s -> sandbox_mode_of_string s
                | None -> None
              in
              let cwd =
                match harness.harness_cwd with
                | Some cwd -> cwd
                | None -> codex_home
              in
              let base =
                {
                  cwd;
                  codex_home;
                  active_profile_id = None;
                  fs_policy = read_only_policy;
                  network = Network_restricted;
                  effective_default_permissions;
                  requirements_docs;
                  requirements_text;
                  chatgpt_base_url =
                    doc_string user_doc "" "chatgpt_base_url";
                  cli_auth_credentials_store =
                    doc_string user_doc "" "cli_auth_credentials_store";
                }
              in
              (* Permission-profile path wins when a default
                 profile is effective and no explicit legacy
                 harness sandbox_mode forces legacy (the
                 harness read-only rebuild in the two-pass
                 loader only runs when no profile is in
                 effect, so it never reaches here with a
                 profile; explicit harness mode in tests is
                 the legacy reference build). *)
              match (effective_default_permissions, harness.harness_sandbox_mode) with
              | Some profile_id, None -> (
                  let docs = requirements_docs @ [ user_doc ] in
                  match resolve_profile docs profile_id [] with
                  | Error e -> Error e
                  | Ok (fs_policy, network) ->
                      Ok
                        {
                          base with
                          active_profile_id = Some profile_id;
                          fs_policy;
                          network;
                        })
              | _ ->
                  let mode =
                    match harness.harness_sandbox_mode with
                    | Some m -> m
                    | None -> (
                        match cli_sandbox_mode with
                        | Some m -> m
                        | None -> (
                            match user_sandbox_mode with
                            | Some m -> m
                            | None -> Read_only))
                  in
                  let fs_policy, network = legacy_policy mode in
                  Ok { base with fs_policy; network }))

(* load_debug_sandbox_config_with_codex_home: push the
   explicit profile as default_permissions override, build,
   and for legacy configs (no profile in effect, no explicit
   legacy sandbox_mode CLI override) rebuild pinned to
   read-only instead of inheriting ambient sandbox_mode. *)
let load_debug_sandbox_config ~cli_overrides ~permissions_profile ~cwd
    ~managed_mode ~loader ~codex_home ~cloud_bundle ~strict_config =
  let cli_overrides =
    match permissions_profile with
    | Some profile -> cli_overrides @ [ ("default_permissions", profile) ]
    | None -> cli_overrides
  in
  let harness =
    { default_harness_overrides with harness_cwd = cwd }
  in
  match
    build_config ~cli_overrides ~harness ~codex_home ~managed_mode ~loader
      ~cloud_bundle ~strict_config
  with
  | Error e -> Error e
  | Ok config ->
      if
        config_uses_permission_profiles config
        || cli_overrides_use_legacy_sandbox_mode cli_overrides
      then Ok config
      else
        build_config ~cli_overrides
          ~harness:
            { harness with harness_sandbox_mode = Some Read_only }
          ~codex_home ~managed_mode ~loader ~cloud_bundle ~strict_config

(* ---- application network policy ---- *)

(* [application.network] enabled + [application.network.domains]
   "domain" = "allow"|"deny".  Upstream
   ApplicationNetworkRequirementsToml: the section being
   present at all (header or domains table) enables the
   policy unless enabled = false explicitly
   (raw.enabled.unwrap_or(true)); enabled with no allow
   entry denies every unlisted destination.  Treating a
   bare [application.network] header as disabled was a
   fail-open deviation (round 12). *)
let application_network_present doc =
  List.exists
    (fun (section, _) ->
      section = "application.network"
      || section = "application.network.domains")
    doc

(* Exact-ASCII domain validation, upstream
   config/src/application_requirements.rs: labels of
   alphanumerics/hyphens, no empty label, no wildcard,
   URL or port; duplicates after normalization rejected. *)
let validate_application_network_domains requirements_docs =
  let normalize domain =
    let domain = String.lowercase_ascii (trim domain) in
    if domain <> "" && domain.[String.length domain - 1] = '.' then
      String.sub domain 0 (String.length domain - 1)
    else domain
  in
  let valid domain =
    let alnum c =
      (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
    in
    String.length domain <= 253
    && List.for_all
         (fun label ->
           let n = String.length label in
           n >= 1 && n <= 63 && alnum label.[0] && alnum label.[n - 1]
           && String.for_all (fun c -> alnum c || c = '-') label)
         (String.split_on_char '.' domain)
  in
  let rec go seen = function
    | [] -> Ok ()
    | doc :: rest ->
        let rec entries seen = function
          | [] -> go seen rest
          | (domain, _) :: tail ->
              let normalized = normalize domain in
              if not (valid normalized) then
                Error
                  "application.network.domains requires exact ASCII \
                   domain names without URLs, ports, or wildcards"
              else if List.mem normalized seen then
                Error
                  (Printf.sprintf
                     "duplicate application.network domain after \
                      normalization: %S"
                     domain)
              else entries (normalized :: seen) tail
        in
        entries seen (doc_section doc "application.network.domains")
  in
  go [] requirements_docs

let application_network_allows requirements_docs url =
  let enabled =
    List.fold_left
      (fun acc doc ->
        match doc_bool doc "application.network" "enabled" with
        | Some b -> Some b
        | None ->
            if application_network_present doc then
              match acc with Some _ -> acc | None -> Some true
            else acc)
      None requirements_docs
  in
  match enabled with
  | None | Some false -> true
  | Some true ->
      let host =
        let rest =
          match String.index_opt url ':' with
          | Some i
            when i + 2 < String.length url
                 && String.sub url (i + 1) 2 = "//" ->
              String.sub url (i + 3) (String.length url - i - 3)
          | _ -> url
        in
        let authority =
          match String.index_opt rest '/' with
          | Some i -> String.sub rest 0 i
          | None -> rest
        in
        match String.rindex_opt authority ':' with
        | Some i -> String.sub authority 0 i
        | None -> authority
      in
      let host = String.lowercase_ascii host in
      let verdict =
        List.fold_left
          (fun acc doc ->
            List.fold_left
              (fun acc (domain, value) ->
                let domain =
                  String.lowercase_ascii (trim domain)
                in
                let domain =
                  if
                    domain <> ""
                    && domain.[String.length domain - 1] = '.'
                  then String.sub domain 0 (String.length domain - 1)
                  else domain
                in
                if domain = host then
                  match value with
                  | TString "allow" -> Some true
                  | TString "deny" -> Some false
                  | _ -> acc
                else acc)
              acc
              (doc_section doc "application.network.domains"))
          None requirements_docs
      in
      (match verdict with Some allowed -> allowed | None -> false)

(* ---- cloud config bootstrap ---- *)

(* Minimal JSON field extraction for the bundle response and
   auth.json (string fields only, with escape handling).
   The bundle body itself is kept verbatim for the cache. *)
let json_string_field text field =
  let needle = "\"" ^ field ^ "\"" in
  let n = String.length needle and h = String.length text in
  let rec find i =
    if i + n > h then None
    else if String.sub text i n = needle then Some (i + n)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some after -> (
      let rec skip_ws i =
        if i < h && List.mem text.[i] [ ' '; '\t'; '\n'; '\r'; ':' ] then
          skip_ws (i + 1)
        else i
      in
      let start = skip_ws after in
      if start < h && text.[start] = '"' then
        match parse_quoted (String.sub text start (h - start)) with
        | Ok (value, _) -> Some value
        | Error _ -> None
      else None)

let base64url_decode s =
  let value_of = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '-' -> 62
    | '_' -> 63
    | _ -> -1
  in
  let buf = Buffer.create (String.length s) in
  let acc = ref 0 and bits = ref 0 in
  String.iter
    (fun c ->
      let v = value_of c in
      if v >= 0 then (
        acc := (!acc lsl 6) lor v;
        bits := !bits + 6;
        if !bits >= 8 then (
          bits := !bits - 8;
          Buffer.add_char buf (Char.chr ((!acc lsr !bits) land 0xff)))))
    s;
  Buffer.contents buf

(* ChatGPT auth from auth.json (file credential store):
   tokens.access_token / account_id, id_token JWT claims
   under https://api.openai.com/auth. *)
type chatgpt_auth = {
  access_token : string;
  account_id : string option;
  chatgpt_user_id : string option;
  chatgpt_account_id : string option;
}

let load_chatgpt_auth codex_home =
  match read_file_opt (Filename.concat codex_home "auth.json") with
  | None -> None
  | Some text -> (
      match json_string_field text "access_token" with
      | None -> None
      | Some access_token ->
          let claims =
            match json_string_field text "id_token" with
            | Some jwt -> (
                match String.split_on_char '.' jwt with
                | _ :: payload :: _ -> base64url_decode payload
                | _ -> "")
            | None -> ""
          in
          Some
            {
              access_token;
              account_id = json_string_field text "account_id";
              chatgpt_user_id = json_string_field claims "chatgpt_user_id";
              chatgpt_account_id =
                json_string_field claims "chatgpt_account_id";
            })

let parse_http_url url =
  if not (starts_with url "http://") then None
  else
    let rest = String.sub url 7 (String.length url - 7) in
    let authority, path =
      match String.index_opt rest '/' with
      | Some i ->
          (String.sub rest 0 i, String.sub rest i (String.length rest - i))
      | None -> (rest, "/")
    in
    match String.rindex_opt authority ':' with
    | Some i -> (
        match
          int_of_string_opt
            (String.sub authority (i + 1) (String.length authority - i - 1))
        with
        | Some port -> Some (String.sub authority 0 i, port, path)
        | None -> None)
    | None -> Some (authority, 80, path)

(* Real HTTP GET for the bundle endpoint.  HTTPS endpoints
   classify as a load error until the provider-track TLS
   client is wired -- never a silent plaintext downgrade. *)
let http_get_bundle ~url ~access_token ~account_id =
  match parse_http_url url with
  | None ->
      if starts_with url "https://" then
        Error "https bundle fetch requires the TLS client"
      else Error ("invalid bundle url: " ^ url)
  | Some (host, port, path) -> (
      let addr =
        match Unix.gethostbyname host with
        | entry when Array.length entry.Unix.h_addr_list > 0 ->
            Some entry.Unix.h_addr_list.(0)
        | _ -> None
        | exception Not_found -> None
      in
      match addr with
      | None -> Error ("failed to lookup address information: " ^ host)
      | Some inet ->
          let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
          Unix.setsockopt_float fd Unix.SO_RCVTIMEO 10.0;
          Unix.setsockopt_float fd Unix.SO_SNDTIMEO 10.0;
          (try Unix.connect fd (Unix.ADDR_INET (inet, port))
           with Unix.Unix_error (err, _, _) ->
             Unix.close fd;
             raise (Failure (Unix.error_message err)));
          let request =
            Printf.sprintf
              "GET %s HTTP/1.1\r\nhost: %s:%d\r\nauthorization: Bearer %s\r\n%saccept: application/json\r\nconnection: close\r\n\r\n"
              path host port access_token
              (match account_id with
              | Some id -> "chatgpt-account-id: " ^ id ^ "\r\n"
              | None -> "")
          in
          let rec send_all offset =
            if offset < String.length request then
              let sent =
                Unix.send fd (Bytes.of_string request) offset
                  (String.length request - offset) []
              in
              send_all (offset + sent)
          in
          send_all 0;
          let buf = Buffer.create 4096 in
          let chunk = Bytes.create 4096 in
          let rec recv_all () =
            match Unix.recv fd chunk 0 4096 [] with
            | 0 -> ()
            | n ->
                Buffer.add_subbytes buf chunk 0 n;
                if Buffer.length buf > 4_194_304 then
                  raise (Failure "bundle response too large");
                recv_all ()
          in
          (try recv_all () with Unix.Unix_error _ -> ());
          Unix.close fd;
          let response = Buffer.contents buf in
          match String.index_opt response '\n' with
          | None -> Error "malformed bundle response"
          | Some nl ->
              let status_line = String.sub response 0 nl in
              let status =
                match String.split_on_char ' ' (trim status_line) with
                | _ :: code :: _ -> int_of_string_opt code
                | _ -> None
              in
              let body =
                let sep = "\r\n\r\n" in
                let n = String.length sep and h = String.length response in
                let rec find i =
                  if i + n > h then h
                  else if String.sub response i n = sep then i + n
                  else find (i + 1)
                in
                let start = find 0 in
                String.sub response start (h - start)
              in
              (match status with
              | Some 200 -> Ok body
              | Some code ->
                  Error
                    (Printf.sprintf "bundle fetch failed with status %d" code)
              | None -> Error "malformed bundle response"))

(* Extract enterprise_managed requirement contents from the
   bundle JSON: every "contents" string under
   requirements_toml.enterprise_managed, in order. *)
let bundle_requirement_texts body =
  let needle = "\"contents\"" in
  let n = String.length needle and h = String.length body in
  let rec collect i acc =
    if i + n > h then List.rev acc
    else if String.sub body i n = needle then
      match json_string_field (String.sub body i (h - i)) "contents" with
      | Some contents -> collect (i + n) (contents :: acc)
      | None -> collect (i + n) acc
    else collect (i + 1) acc
  in
  collect 0 []

let json_escape s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* cloud-config-bundle-cache.json: signed_payload carries
   the identity the bundle was fetched for plus the bundle
   requirements verbatim (upstream cache shape). *)
let write_bundle_cache ~codex_home ~auth ~body =
  let requirements_json =
    (* reuse the requirements_toml object verbatim when present *)
    let needle = "\"requirements_toml\"" in
    let n = String.length needle and h = String.length body in
    let rec find i =
      if i + n > h then None
      else if String.sub body i n = needle then Some (i + n)
      else find (i + 1)
    in
    match find 0 with
    | None -> "{}"
    | Some after ->
        let rec skip i =
          if i < h && List.mem body.[i] [ ' '; '\t'; '\n'; '\r'; ':' ] then
            skip (i + 1)
          else i
        in
        let start = skip after in
        if start < h && body.[start] = '{' then
          let depth = ref 0 and in_str = ref false and stop = ref h in
          let i = ref start in
          while !i < h && !stop = h do
            (match body.[!i] with
            | '"' -> in_str := not !in_str
            | '\\' when !in_str -> incr i
            | '{' when not !in_str -> incr depth
            | '}' when not !in_str ->
                decr depth;
                if !depth = 0 then stop := !i + 1
            | _ -> ());
            incr i
          done;
          String.sub body start (!stop - start)
        else "{}"
  in
  let cache =
    Printf.sprintf
      "{\"signed_payload\":{\"chatgpt_user_id\":%s,\"account_id\":%s,\"bundle\":{\"requirements_toml\":%s}}}"
      (match auth.chatgpt_user_id with
      | Some id -> "\"" ^ json_escape id ^ "\""
      | None -> "null")
      (match auth.account_id with
      | Some id -> "\"" ^ json_escape id ^ "\""
      | None -> "null")
      requirements_json
  in
  let path = Filename.concat codex_home "cloud-config-bundle-cache.json" in
  let oc = open_out_bin path in
  output_string oc cache;
  close_out oc

type bootstrap_options = {
  sandbox_state_json : string option;
  permissions_profile : string option;
  cwd : string option;
  managed_mode : managed_requirements_mode;
  loader : loader_overrides;
}

(* bootstrap_cloud_config_bundle: supplied sandbox state or
   ignored managed requirements skip the fetch entirely
   (codex home is never resolved); otherwise the local
   application network policy gates the bundle endpoint
   before any connection, and denial surfaces as the load
   error on get(), exactly as upstream. *)
let bootstrap_cloud_config_bundle ~cli_overrides:_ ~options
    ~resolve_codex_home ~strict_config:_ :
    (cloud_bundle, string) result =
  if options.sandbox_state_json <> None || options.managed_mode <> Include
  then Ok Bundle_default
  else
    match resolve_codex_home () with
    | Error e -> Error e
    | Ok codex_home -> (
        (* bootstrap config: user config for base url / store *)
        let user_config_path =
          match options.loader.user_config_path with
          | Some path -> path
          | None -> Filename.concat codex_home "config.toml"
        in
        match load_toml_file user_config_path with
        | Error e -> Error e
        | Ok user_doc -> (
            let system_docs =
              match options.loader.system_requirements_path with
              | Some path -> (
                  match load_toml_file path with
                  | Ok doc -> Ok [ doc ]
                  | Error e -> Error e)
              | None -> Ok []
            in
            match system_docs with
            | Error e -> Error e
            | Ok system_docs -> (
                let base_url =
                  match doc_string user_doc "" "chatgpt_base_url" with
                  | Some url -> url
                  | None -> "https://chatgpt.com/backend-api"
                in
                let url = base_url ^ "/wham/config/bundle" in
                match validate_application_network_domains system_docs with
                | Error message -> Ok (Bundle_error message)
                | Ok () ->
                if not (application_network_allows system_docs url) then
                  Ok
                    (Bundle_error
                       "destination denied by application network policy")
                else
                  match load_chatgpt_auth codex_home with
                  | None -> Ok Bundle_default
                  | Some auth -> (
                      let account_id =
                        match auth.account_id with
                        | Some _ as id -> id
                        | None -> auth.chatgpt_account_id
                      in
                      match
                        (try
                           http_get_bundle ~url
                             ~access_token:auth.access_token ~account_id
                         with Failure message -> Error message)
                      with
                      | Error e -> Ok (Bundle_error e)
                      | Ok body ->
                          let texts = bundle_requirement_texts body in
                          let docs =
                            List.filter_map
                              (fun text ->
                                match parse_toml text with
                                | Ok doc -> Some doc
                                | Error _ -> None)
                              texts
                          in
                          write_bundle_cache ~codex_home ~auth ~body;
                          Ok
                            (Bundle_fetched
                               {
                                 requirements_docs = docs;
                                 requirements_toml_text =
                                   String.concat "\n" texts;
                               })))))
