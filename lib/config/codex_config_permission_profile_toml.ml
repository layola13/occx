(* Typed permission-profile TOML (config/src/permissions_toml.rs,
   round 64).

   The profile tables previously had only field-name lists, the
   loader shape-check table in codex_config_toml_types, and a
   lenient extractor in codex_config_permissions that rejected
   unknown profile keys (serde ignores them: PermissionProfileToml
   and NetworkToml carry only #[schemars(deny_unknown_fields)],
   not the serde attribute) while silently dropping ill-typed
   known fields (description = 1 decoded to None, a non-bool
   workspace root vanished, malformed credential rules were
   filtered out) -- fail-open on a security surface.

   Serde shape transcribed here:
   - PermissionsToml / WorkspaceRootsToml /
     NetworkDomainPermissionsToml /
     NetworkUnixSocketPermissionsToml are flatten BTreeMaps:
     entries decode in document order (every sighting of a
     duplicated key decodes, so an ill-typed first sighting
     errors), the map keeps the last value, and iteration is
     sorted by key.
   - FilesystemPermissionsToml has one direct field
     (glob_scan_max_depth, decoded before the buffered flatten
     entries, as serde's flatten buffering does) plus a flatten
     BTreeMap of FilesystemPermissionToml; a path literally
     named glob_scan_max_depth is shadowed by the direct field.
     is_empty looks only at the entries.
   - FilesystemPermissionToml is untagged Access/Scoped:
     FileSystemAccessMode accepts read/write/deny plus the
     legacy none alias for Deny (canonical encode is deny);
     anything else, including a scoped table with one bad
     value, is the untagged-enum wording.  An empty table is
     Scoped with no entries.
   - CredentialPermissionsToml ignores unknown keys;
     CredentialFileRule is deny_unknown_fields with required
     path and url_prefixes (extract is Option).
   - NetworkToml ignores unknown keys; mode is the derive
     NetworkMode enum (limited/full).  The domain/socket enums
     are derive enums too, so a non-string is the
     "expected enum <Name>" wording, not the unit-variant one.
   - NetworkMitmToml has a custom Deserialize: the unchecked
     deny_unknown_fields shape (version/hooks/actions, hooks
     and actions IndexMaps keeping first-sighting position
     with last-sighting value) decodes first, then
     validate_action_definitions runs (version, then actions
     in map order, then hooks in map order).
   - NetworkMitmHookToml is deny_unknown_fields with required
     host/methods/path_prefixes/action and defaulted
     schemes/ports/query/headers; ports are u16, query/headers
     BTreeMaps of string lists, body is the transparent
     MitmHookBodyConfig JSON value kept raw.
   - NetworkMitmActionToml and NetworkMitmInjectedHeaderToml
     are #[serde(default, deny_unknown_fields)]: every field
     defaults, so a header without name decodes with name = "".
   - BodySecretSubstitutionConfig / AwsSigV4Config /
     BodySecretReplacement are deny_unknown_fields (network-
     proxy crate); port defaults to 443 and max_body_bytes to
     8 MiB.  ProxySecretSource is externally tagged
     {env_var = ..} / {file = ..}.
   - Serialize: None fields are omitted, declaration order,
     flatten maps inline in sorted order, hook/action defaults
     materialized, access none re-encodes as deny.
   - apply_to_network_proxy_config / to_runtime_hooks /
     overlay_network_domain_permissions are the runtime
     projections; the proxy config record carries only the
     fields apply touches plus the upstream defaults.

   Reuse note: ococ lib/permission.ml is opencode ruleset
   semantics; it has no permission-profile TOML surface
   (registration only, no linking). *)

module T = Codex_toml
module Merge = Codex_config_merge

let ( let* ) = Result.bind

(* ---------- scalar decoders (serde wording) ---------- *)

let invalid value expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected value)
       expected)

let decode_string = function
  | T.String s -> Ok s
  | T.Datetime (s, _) -> Ok s
  | v -> invalid v "a string"

let decode_bool = function
  | T.Boolean b -> Ok b
  | v -> invalid v "a boolean"

let decode_string_list = function
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest ->
            let* s = decode_string x in
            go (s :: acc) rest
      in
      go [] xs
  | v -> invalid v "a sequence"

let decode_unsigned expected max_value = function
  | T.Integer i ->
      if i < 0L || (match max_value with Some m -> i > m | None -> false)
      then
        Error
          (Printf.sprintf "invalid value: integer `%Ld`, expected %s" i
             expected)
      else Ok (Int64.to_int i)
  | v -> invalid v expected

let decode_u8 = decode_unsigned "u8" (Some 255L)
let decode_u16 = decode_unsigned "u16" (Some 65535L)
let decode_usize = decode_unsigned "usize" None

let decode_u16_list = function
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest ->
            let* n = decode_u16 x in
            go (n :: acc) rest
      in
      go [] xs
  | v -> invalid v "a sequence"

(* Derive enum: unknown variant lists the canonical spellings
   (aliases accepted by [of_string] are not listed); a
   non-string is the enum-name wording.  Round 77: a TOML
   datetime deserializes as its string spelling, so it is an
   unknown variant, not an invalid type. *)
let decode_enum enum_name variants of_string = function
  | T.String s | T.Datetime (s, _) -> (
      match of_string s with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf "unknown variant `%s`, expected %s" s
               (match variants with
               | [ one ] -> Printf.sprintf "`%s`" one
               | [ first; second ] ->
                   Printf.sprintf "`%s` or `%s`" first second
               | many ->
                   "one of "
                   ^ String.concat ", "
                       (List.map (Printf.sprintf "`%s`") many))))
  | v -> invalid v ("enum " ^ enum_name)

let opt decode value =
  let* v = decode value in
  Ok (Some v)

(* Document-order struct decode.  Unknown keys are ignored
   unless [deny_unknown]; a repeated known key is the
   duplicate-field error before its second value decodes; an
   ill-typed first sighting errors first; missing required
   fields are reported after all present fields, in
   declaration order. *)
let decode_struct name ~deny_unknown ~required fields init = function
  | T.Table entries ->
      let field_names = List.map fst fields in
      let rec go seen acc = function
        | [] -> (
            match
              List.find_opt (fun r -> not (List.mem r seen)) required
            with
            | Some r -> Error (Printf.sprintf "missing field `%s`" r)
            | None -> Ok acc)
        | (key, value) :: rest -> (
            match List.assoc_opt key fields with
            | None ->
                if deny_unknown then
                  Error
                    (Printf.sprintf "unknown field `%s`, expected %s" key
                       (match field_names with
                       | [] -> "there are no fields"
                       | [ one ] -> Printf.sprintf "`%s`" one
                       | [ first; second ] ->
                           Printf.sprintf "`%s` or `%s`" first second
                       | many ->
                           "one of "
                           ^ String.concat ", "
                               (List.map (Printf.sprintf "`%s`") many)))
                else go seen acc rest
            | Some decode ->
                if List.mem key seen then
                  Error (Printf.sprintf "duplicate field `%s`" key)
                else
                  let* acc = decode acc value in
                  go (key :: seen) acc rest)
      in
      go [] init entries
  | v -> invalid v ("struct " ^ name)

let field decode set = fun acc v ->
  let* decoded = decode v in
  Ok (set acc decoded)

let opt_field decode set = field (opt decode) set

(* Flatten BTreeMap: decode every sighting in document order,
   last value wins, sorted by key. *)
let decode_btree_map decode_value = function
  | T.Table entries ->
      let rec go acc = function
        | [] ->
            Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) acc)
        | (key, value) :: rest ->
            let* decoded = decode_value value in
            go ((key, decoded) :: List.filter (fun (k, _) -> k <> key) acc)
              rest
      in
      go [] entries
  | v -> invalid v "a map"

(* IndexMap: decode every sighting, last value wins but keeps
   the first sighting's position. *)
let decode_index_map decode_value = function
  | T.Table entries ->
      let rec go acc = function
        | [] -> Ok acc
        | (key, value) :: rest ->
            let* decoded = decode_value value in
            let acc =
              if List.mem_assoc key acc then
                List.map
                  (fun (k, v) -> if k = key then (k, decoded) else (k, v))
                  acc
              else acc @ [ (key, decoded) ]
            in
            go acc rest
      in
      go [] entries
  | v -> invalid v "a map"

(* ---------- enums ---------- *)

type access_mode = Read | Write | Deny

let access_mode_of_string = function
  | "read" -> Some Read
  | "write" -> Some Write
  | "deny" | "none" -> Some Deny
  | _ -> None

let access_mode_to_string = function
  | Read -> "read"
  | Write -> "write"
  | Deny -> "deny"

let access_mode_debug = function
  | Read -> "Read"
  | Write -> "Write"
  | Deny -> "Deny"

let decode_access_mode =
  decode_enum "FileSystemAccessMode" [ "read"; "write"; "deny" ]
    access_mode_of_string

type domain_permission = Domain_allow | Domain_deny

let domain_permission_of_string = function
  | "allow" -> Some Domain_allow
  | "deny" -> Some Domain_deny
  | _ -> None

let domain_permission_to_string = function
  | Domain_allow -> "allow"
  | Domain_deny -> "deny"

let domain_permission_debug = function
  | Domain_allow -> "Allow"
  | Domain_deny -> "Deny"

let decode_domain_permission =
  decode_enum "NetworkDomainPermissionToml" [ "allow"; "deny" ]
    domain_permission_of_string

type socket_permission = Socket_allow | Socket_deny

let socket_permission_of_string = function
  | "allow" -> Some Socket_allow
  | "deny" -> Some Socket_deny
  | _ -> None

let socket_permission_to_string = function
  | Socket_allow -> "allow"
  | Socket_deny -> "deny"

let socket_permission_debug = function
  | Socket_allow -> "Allow"
  | Socket_deny -> "Deny"

let decode_socket_permission =
  decode_enum "NetworkUnixSocketPermissionToml" [ "allow"; "deny" ]
    socket_permission_of_string

type network_mode = Limited | Full

let network_mode_of_string = function
  | "limited" -> Some Limited
  | "full" -> Some Full
  | _ -> None

let network_mode_to_string = function
  | Limited -> "limited"
  | Full -> "full"

let network_mode_debug = function Limited -> "Limited" | Full -> "Full"

let decode_network_mode =
  decode_enum "NetworkMode" [ "limited"; "full" ] network_mode_of_string

(* ---------- credentials ---------- *)

type credential_file_rule = {
  rule_path : string;
  rule_extract : string option;
  rule_url_prefixes : string list;
}

let decode_credential_file_rule value =
  decode_struct "CredentialFileRule" ~deny_unknown:true
    ~required:[ "path"; "url_prefixes" ]
    [
      ( "path",
        field decode_string (fun a v -> { a with rule_path = v }) );
      ( "extract",
        opt_field decode_string (fun a v -> { a with rule_extract = v }) );
      ( "url_prefixes",
        field decode_string_list (fun a v ->
            { a with rule_url_prefixes = v }) );
    ]
    { rule_path = ""; rule_extract = None; rule_url_prefixes = [] }
    value

type credential_permissions = {
  mask_files : bool option;
  credential_files : credential_file_rule list option;
}

let default_credential_permissions =
  { mask_files = None; credential_files = None }

let decode_credential_permissions value =
  decode_struct "CredentialPermissionsToml" ~deny_unknown:false
    ~required:[]
    [
      ("mask_files", opt_field decode_bool (fun a v -> { a with mask_files = v }));
      ( "files",
        opt_field
          (function
            | T.Array xs ->
                let rec go acc = function
                  | [] -> Ok (List.rev acc)
                  | x :: rest ->
                      let* rule = decode_credential_file_rule x in
                      go (rule :: acc) rest
                in
                go [] xs
            | v -> invalid v "a sequence")
          (fun a v -> { a with credential_files = v }) );
    ]
    default_credential_permissions value

(* constrain_with: explicit mask_files=false is sticky; file
   rules append. *)
let constrain_credentials self other =
  {
    mask_files =
      (if self.mask_files = Some false then self.mask_files
       else
         match other.mask_files with
         | Some _ as m -> m
         | None -> self.mask_files);
    credential_files =
      (match other.credential_files with
      | Some files ->
          Some (Option.value self.credential_files ~default:[] @ files)
      | None -> self.credential_files);
  }

(* ---------- workspace roots / filesystem ---------- *)

type workspace_roots = (string * bool) list

let decode_workspace_roots = decode_btree_map decode_bool

let enabled_roots roots =
  List.filter_map (fun (path, enabled) -> if enabled then Some path else None)
    roots

type filesystem_permission =
  | Access of access_mode
  | Scoped of (string * access_mode) list

let decode_filesystem_permission = function
  | T.String s -> (
      match access_mode_of_string s with
      | Some mode -> Ok (Access mode)
      | None ->
          Error
            "data did not match any variant of untagged enum \
             FilesystemPermissionToml")
  | T.Table _ as table -> (
      match
        decode_btree_map
          (function
            | T.String s -> (
                match access_mode_of_string s with
                | Some mode -> Ok mode
                | None -> Error "scoped")
            | _ -> Error "scoped")
          table
      with
      | Ok entries -> Ok (Scoped entries)
      | Error _ ->
          Error
            "data did not match any variant of untagged enum \
             FilesystemPermissionToml")
  | _ ->
      Error
        "data did not match any variant of untagged enum \
         FilesystemPermissionToml"

type filesystem_permissions = {
  glob_scan_max_depth : int option;
  filesystem_entries : (string * filesystem_permission) list;
}

let default_filesystem_permissions =
  { glob_scan_max_depth = None; filesystem_entries = [] }

let decode_filesystem_permissions = function
  | T.Table entries ->
      (* flatten buffering: the direct field decodes before the
         buffered permission entries *)
      let* glob_scan_max_depth =
        let rec go seen acc = function
          | [] -> Ok acc
          | (key, value) :: rest ->
              if key <> "glob_scan_max_depth" then go seen acc rest
              else if seen then
                Error "duplicate field `glob_scan_max_depth`"
              else
                let* decoded = opt decode_usize value in
                go true decoded rest
        in
        go false None entries
      in
      let* filesystem_entries =
        decode_btree_map decode_filesystem_permission
          (T.Table
             (List.filter (fun (k, _) -> k <> "glob_scan_max_depth") entries))
      in
      Ok { glob_scan_max_depth; filesystem_entries }
  | v -> invalid v "struct FilesystemPermissionsToml"

let filesystem_is_empty fs = fs.filesystem_entries = []

(* ---------- network domain / socket maps ---------- *)

type domain_permissions = (string * domain_permission) list
type socket_permissions = (string * socket_permission) list

let decode_domain_permissions = decode_btree_map decode_domain_permission
let decode_socket_permissions = decode_btree_map decode_socket_permission

let allowed_domains entries =
  let allowed =
    List.filter_map
      (fun (pattern, permission) ->
        if permission = Domain_allow then Some pattern else None)
      entries
  in
  if allowed = [] then None else Some allowed

let denied_domains entries =
  let denied =
    List.filter_map
      (fun (pattern, permission) ->
        if permission = Domain_deny then Some pattern else None)
      entries
  in
  if denied = [] then None else Some denied

let allow_unix_sockets entries =
  List.filter_map
    (fun (path, permission) ->
      if permission = Socket_allow then Some path else None)
    entries

(* ---------- MITM ---------- *)

type proxy_secret_source = Env_var of string | Secret_file of string

let decode_proxy_secret_source = function
  | T.Table [ (("env_var" | "file") as key, payload) ] ->
      let* value = decode_string payload in
      Ok (if key = "env_var" then Env_var value else Secret_file value)
  | T.Table [ (key, _) ] ->
      Error
        (Printf.sprintf "unknown variant `%s`, expected `env_var` or `file`"
           key)
  | T.Table _ -> Error "expected map with a single key"
  | v -> invalid v "enum ProxySecretSource"

type body_secret_replacement = {
  replacement_placeholder : string;
  replacement_secret : proxy_secret_source;
}

let decode_body_secret_replacement value =
  decode_struct "BodySecretReplacement" ~deny_unknown:true
    ~required:[ "placeholder"; "secret" ]
    [
      ( "placeholder",
        field decode_string (fun a v ->
            { a with replacement_placeholder = v }) );
      ( "secret",
        field decode_proxy_secret_source (fun a v ->
            { a with replacement_secret = v }) );
    ]
    { replacement_placeholder = ""; replacement_secret = Env_var "" }
    value

type body_secret_substitution = {
  replacements : body_secret_replacement list;
  substitution_port : int;
  substitution_max_body_bytes : int;
}

let decode_body_secret_substitution value =
  decode_struct "BodySecretSubstitutionConfig" ~deny_unknown:true
    ~required:[ "replacements" ]
    [
      ( "replacements",
        field
          (function
            | T.Array xs ->
                let rec go acc = function
                  | [] -> Ok (List.rev acc)
                  | x :: rest ->
                      let* r = decode_body_secret_replacement x in
                      go (r :: acc) rest
                in
                go [] xs
            | v -> invalid v "a sequence")
          (fun a v -> { a with replacements = v }) );
      ( "port",
        field decode_u16 (fun a v -> { a with substitution_port = v }) );
      ( "max_body_bytes",
        field decode_usize (fun a v ->
            { a with substitution_max_body_bytes = v }) );
    ]
    {
      replacements = [];
      substitution_port = 443;
      substitution_max_body_bytes = 8 * 1024 * 1024;
    }
    value

type aws_sigv4 = {
  placeholder_access_key_id : string;
  aws_region : string;
  aws_service : string;
  aws_access_key_id : proxy_secret_source;
  aws_secret_access_key : proxy_secret_source;
  aws_session_token : proxy_secret_source option;
  aws_port : int;
  aws_max_body_bytes : int;
}

let decode_aws_sigv4 value =
  decode_struct "AwsSigV4Config" ~deny_unknown:true
    ~required:
      [
        "placeholder_access_key_id";
        "region";
        "service";
        "access_key_id";
        "secret_access_key";
      ]
    [
      ( "placeholder_access_key_id",
        field decode_string (fun a v ->
            { a with placeholder_access_key_id = v }) );
      ("region", field decode_string (fun a v -> { a with aws_region = v }));
      ( "service",
        field decode_string (fun a v -> { a with aws_service = v }) );
      ( "access_key_id",
        field decode_proxy_secret_source (fun a v ->
            { a with aws_access_key_id = v }) );
      ( "secret_access_key",
        field decode_proxy_secret_source (fun a v ->
            { a with aws_secret_access_key = v }) );
      ( "session_token",
        opt_field decode_proxy_secret_source (fun a v ->
            { a with aws_session_token = v }) );
      ("port", field decode_u16 (fun a v -> { a with aws_port = v }));
      ( "max_body_bytes",
        field decode_usize (fun a v -> { a with aws_max_body_bytes = v }) );
    ]
    {
      placeholder_access_key_id = "";
      aws_region = "";
      aws_service = "";
      aws_access_key_id = Env_var "";
      aws_secret_access_key = Env_var "";
      aws_session_token = None;
      aws_port = 443;
      aws_max_body_bytes = 8 * 1024 * 1024;
    }
    value

type injected_header = {
  header_placeholder : string option;
  header_name : string;
  header_secret_env_var : string option;
  header_secret_file : string option;
  header_prefix : string option;
}

let default_injected_header =
  {
    header_placeholder = None;
    header_name = "";
    header_secret_env_var = None;
    header_secret_file = None;
    header_prefix = None;
  }

let decode_injected_header value =
  decode_struct "NetworkMitmInjectedHeaderToml" ~deny_unknown:true
    ~required:[]
    [
      ( "placeholder",
        opt_field decode_string (fun a v -> { a with header_placeholder = v })
      );
      ("name", field decode_string (fun a v -> { a with header_name = v }));
      ( "secret_env_var",
        opt_field decode_string (fun a v ->
            { a with header_secret_env_var = v }) );
      ( "secret_file",
        opt_field decode_string (fun a v -> { a with header_secret_file = v })
      );
      ( "prefix",
        opt_field decode_string (fun a v -> { a with header_prefix = v }) );
    ]
    default_injected_header value

type mitm_action = {
  action_body_secret_substitution : body_secret_substitution option;
  action_aws_sigv4 : aws_sigv4 option;
  strip_request_headers : string list;
  inject_request_headers : injected_header list;
}

let default_mitm_action =
  {
    action_body_secret_substitution = None;
    action_aws_sigv4 = None;
    strip_request_headers = [];
    inject_request_headers = [];
  }

let decode_mitm_action value =
  decode_struct "NetworkMitmActionToml" ~deny_unknown:true ~required:[]
    [
      ( "body_secret_substitution",
        opt_field decode_body_secret_substitution (fun a v ->
            { a with action_body_secret_substitution = v }) );
      ( "aws_sigv4",
        opt_field decode_aws_sigv4 (fun a v -> { a with action_aws_sigv4 = v })
      );
      ( "strip_request_headers",
        field decode_string_list (fun a v ->
            { a with strip_request_headers = v }) );
      ( "inject_request_headers",
        field
          (function
            | T.Array xs ->
                let rec go acc = function
                  | [] -> Ok (List.rev acc)
                  | x :: rest ->
                      let* h = decode_injected_header x in
                      go (h :: acc) rest
                in
                go [] xs
            | v -> invalid v "a sequence")
          (fun a v -> { a with inject_request_headers = v }) );
    ]
    default_mitm_action value

let mitm_action_is_empty action =
  action.action_body_secret_substitution = None
  && action.action_aws_sigv4 = None
  && action.strip_request_headers = []
  && action.inject_request_headers = []

type mitm_hook = {
  hook_schemes : string list;
  hook_ports : int list;
  hook_host : string;
  hook_methods : string list;
  hook_path_prefixes : string list;
  hook_query : (string * string list) list;
  hook_headers : (string * string list) list;
  hook_body : T.value option;
  hook_action : string list;
}

let default_mitm_hook =
  {
    hook_schemes = [];
    hook_ports = [];
    hook_host = "";
    hook_methods = [];
    hook_path_prefixes = [];
    hook_query = [];
    hook_headers = [];
    hook_body = None;
    hook_action = [];
  }

let decode_mitm_hook value =
  decode_struct "NetworkMitmHookToml" ~deny_unknown:true
    ~required:[ "host"; "methods"; "path_prefixes"; "action" ]
    [
      ( "schemes",
        field decode_string_list (fun a v -> { a with hook_schemes = v }) );
      ("ports", field decode_u16_list (fun a v -> { a with hook_ports = v }));
      ("host", field decode_string (fun a v -> { a with hook_host = v }));
      ( "methods",
        field decode_string_list (fun a v -> { a with hook_methods = v }) );
      ( "path_prefixes",
        field decode_string_list (fun a v -> { a with hook_path_prefixes = v })
      );
      ( "query",
        field (decode_btree_map decode_string_list) (fun a v ->
            { a with hook_query = v }) );
      ( "headers",
        field (decode_btree_map decode_string_list) (fun a v ->
            { a with hook_headers = v }) );
      ("body", opt_field (fun v -> Ok v) (fun a v -> { a with hook_body = v }));
      ( "action",
        field decode_string_list (fun a v -> { a with hook_action = v }) );
    ]
    default_mitm_hook value

type mitm = {
  mitm_version : int option;
  mitm_hooks : (string * mitm_hook) list option;
  mitm_actions : (string * mitm_action) list option;
}

let default_mitm = { mitm_version = None; mitm_hooks = None; mitm_actions = None }

(* validate_action_definitions (permissions_toml.rs), upstream
   order: version, actions in map order, hooks in map order. *)
let validate_mitm mitm =
  match mitm.mitm_version with
  | Some version when version <> 2 ->
      Error (Printf.sprintf "unsupported network.mitm.version %d" version)
  | _ -> (
      let action_error =
        match mitm.mitm_actions with
        | None -> None
        | Some actions ->
            List.find_map
              (fun (name, action) ->
                let uses_placeholder =
                  List.exists
                    (fun header -> header.header_placeholder <> None)
                    action.inject_request_headers
                in
                if
                  mitm.mitm_version = None
                  && (uses_placeholder || action.action_aws_sigv4 <> None
                     || action.action_body_secret_substitution <> None)
                then
                  Some "scoped MITM actions require network.mitm.version = 2"
                else if mitm_action_is_empty action then
                  Some
                    (Printf.sprintf
                       "network.mitm.actions.%s must define at least one \
                        operation"
                       name)
                else None)
              actions
      in
      match action_error with
      | Some message -> Error message
      | None -> (
          match mitm.mitm_hooks with
          | None -> Ok ()
          | Some hooks ->
              let lookup name =
                match mitm.mitm_actions with
                | Some actions -> List.assoc_opt name actions
                | None -> None
              in
              let hook_error =
                List.find_map
                  (fun (name, hook) ->
                    let count_with select =
                      List.length
                        (List.filter
                           (fun action_name ->
                             match lookup action_name with
                             | Some action -> select action
                             | None -> false)
                           hook.hook_action)
                    in
                    if
                      count_with (fun a -> a.action_aws_sigv4 <> None) > 1
                    then
                      Some
                        (Printf.sprintf
                           "network.mitm.hooks.%s must select at most one \
                            AWS signing action"
                           name)
                    else if
                      count_with
                        (fun a ->
                          a.action_body_secret_substitution <> None)
                      > 1
                    then
                      Some
                        (Printf.sprintf
                           "network.mitm.hooks.%s must select at most one \
                            body substitution action"
                           name)
                    else if
                      mitm.mitm_version = None
                      && (hook.hook_schemes <> [] || hook.hook_ports <> [])
                    then
                      Some "scoped MITM hooks require network.mitm.version = 2"
                    else if hook.hook_action = [] then
                      Some
                        (Printf.sprintf
                           "network.mitm.hooks.%s.action must not be empty"
                           name)
                    else None)
                  hooks
              in
              match hook_error with
              | Some message -> Error message
              | None -> Ok ()))

let decode_mitm value =
  let* mitm =
    decode_struct "NetworkMitmToml" ~deny_unknown:true ~required:[]
      [
        ( "version",
          opt_field decode_u8 (fun a v -> { a with mitm_version = v }) );
        ( "hooks",
          opt_field (decode_index_map decode_mitm_hook) (fun a v ->
              { a with mitm_hooks = v }) );
        ( "actions",
          opt_field (decode_index_map decode_mitm_action) (fun a v ->
              { a with mitm_actions = v }) );
      ]
      default_mitm value
  in
  let* () = validate_mitm mitm in
  Ok mitm

(* ---------- network / profile / permissions ---------- *)

type network = {
  network_enabled : bool option;
  proxy_url : string option;
  enable_socks5 : bool option;
  transparent_tcp : bool option;
  socks_url : string option;
  enable_socks5_udp : bool option;
  allow_upstream_proxy : bool option;
  dangerously_allow_non_loopback_proxy : bool option;
  dangerously_allow_all_unix_sockets : bool option;
  network_mode : network_mode option;
  network_domains : domain_permissions option;
  network_unix_sockets : socket_permissions option;
  allow_local_binding : bool option;
  network_mitm : mitm option;
}

let default_network =
  {
    network_enabled = None;
    proxy_url = None;
    enable_socks5 = None;
    transparent_tcp = None;
    socks_url = None;
    enable_socks5_udp = None;
    allow_upstream_proxy = None;
    dangerously_allow_non_loopback_proxy = None;
    dangerously_allow_all_unix_sockets = None;
    network_mode = None;
    network_domains = None;
    network_unix_sockets = None;
    allow_local_binding = None;
    network_mitm = None;
  }

let decode_network value =
  decode_struct "NetworkToml" ~deny_unknown:false ~required:[]
    [
      ( "enabled",
        opt_field decode_bool (fun a v -> { a with network_enabled = v }) );
      ("proxy_url", opt_field decode_string (fun a v -> { a with proxy_url = v }));
      ( "enable_socks5",
        opt_field decode_bool (fun a v -> { a with enable_socks5 = v }) );
      ( "transparent_tcp",
        opt_field decode_bool (fun a v -> { a with transparent_tcp = v }) );
      ("socks_url", opt_field decode_string (fun a v -> { a with socks_url = v }));
      ( "enable_socks5_udp",
        opt_field decode_bool (fun a v -> { a with enable_socks5_udp = v }) );
      ( "allow_upstream_proxy",
        opt_field decode_bool (fun a v -> { a with allow_upstream_proxy = v })
      );
      ( "dangerously_allow_non_loopback_proxy",
        opt_field decode_bool (fun a v ->
            { a with dangerously_allow_non_loopback_proxy = v }) );
      ( "dangerously_allow_all_unix_sockets",
        opt_field decode_bool (fun a v ->
            { a with dangerously_allow_all_unix_sockets = v }) );
      ( "mode",
        opt_field decode_network_mode (fun a v -> { a with network_mode = v })
      );
      ( "domains",
        opt_field decode_domain_permissions (fun a v ->
            { a with network_domains = v }) );
      ( "unix_sockets",
        opt_field decode_socket_permissions (fun a v ->
            { a with network_unix_sockets = v }) );
      ( "allow_local_binding",
        opt_field decode_bool (fun a v -> { a with allow_local_binding = v }) );
      ( "mitm",
        opt_field decode_mitm (fun a v -> { a with network_mitm = v }) );
    ]
    default_network value

type profile = {
  description : string option;
  extends : string option;
  profile_workspace_roots : workspace_roots option;
  profile_filesystem : filesystem_permissions option;
  profile_network : network option;
  profile_credentials : credential_permissions option;
}

let default_profile =
  {
    description = None;
    extends = None;
    profile_workspace_roots = None;
    profile_filesystem = None;
    profile_network = None;
    profile_credentials = None;
  }

let decode_profile value =
  decode_struct "PermissionProfileToml" ~deny_unknown:false ~required:[]
    [
      ( "description",
        opt_field decode_string (fun a v -> { a with description = v }) );
      ("extends", opt_field decode_string (fun a v -> { a with extends = v }));
      ( "workspace_roots",
        opt_field decode_workspace_roots (fun a v ->
            { a with profile_workspace_roots = v }) );
      ( "filesystem",
        opt_field decode_filesystem_permissions (fun a v ->
            { a with profile_filesystem = v }) );
      ( "network",
        opt_field decode_network (fun a v -> { a with profile_network = v }) );
      ( "credentials",
        opt_field decode_credential_permissions (fun a v ->
            { a with profile_credentials = v }) );
    ]
    default_profile value

let profile_is_credentials_only profile =
  match profile.profile_credentials with
  | Some credentials ->
      credentials <> default_credential_permissions
      && profile.description = None && profile.extends = None
      && profile.profile_workspace_roots = None
      && profile.profile_filesystem = None
      && profile.profile_network = None
  | None -> false

type permissions = (string * profile) list

let decode_permissions = decode_btree_map decode_profile

let permissions_is_empty entries = entries = []

(* ---------- runtime projection ---------- *)

type runtime_injected_header = injected_header

type runtime_actions = {
  runtime_body_secret_substitution : body_secret_substitution option;
  runtime_aws_sigv4 : aws_sigv4 option;
  runtime_strip_request_headers : string list;
  runtime_inject_request_headers : runtime_injected_header list;
}

let default_runtime_actions =
  {
    runtime_body_secret_substitution = None;
    runtime_aws_sigv4 = None;
    runtime_strip_request_headers = [];
    runtime_inject_request_headers = [];
  }

type runtime_hook = {
  runtime_host : string;
  runtime_schemes : string list;
  runtime_ports : int list;
  runtime_methods : string list;
  runtime_path_prefixes : string list;
  runtime_query : (string * string list) list;
  runtime_headers : (string * string list) list;
  runtime_body : T.value option;
  runtime_actions : runtime_actions;
}

(* selected_actions: unknown action names are skipped; body
   substitution and signing keep the last selected definition;
   strip/inject lists extend in selection order. *)
let hook_to_runtime actions_by_name hook =
  let actions =
    match actions_by_name with
    | None -> default_runtime_actions
    | Some actions_by_name ->
        List.fold_left
          (fun selected name ->
            match List.assoc_opt name actions_by_name with
            | None -> selected
            | Some action ->
                {
                  runtime_body_secret_substitution =
                    (match action.action_body_secret_substitution with
                    | Some _ as body -> body
                    | None -> selected.runtime_body_secret_substitution);
                  runtime_aws_sigv4 =
                    (match action.action_aws_sigv4 with
                    | Some _ as aws -> aws
                    | None -> selected.runtime_aws_sigv4);
                  runtime_strip_request_headers =
                    selected.runtime_strip_request_headers
                    @ action.strip_request_headers;
                  runtime_inject_request_headers =
                    selected.runtime_inject_request_headers
                    @ action.inject_request_headers;
                })
          default_runtime_actions hook.hook_action
  in
  {
    runtime_host = hook.hook_host;
    runtime_schemes = hook.hook_schemes;
    runtime_ports = hook.hook_ports;
    runtime_methods = hook.hook_methods;
    runtime_path_prefixes = hook.hook_path_prefixes;
    runtime_query = hook.hook_query;
    runtime_headers = hook.hook_headers;
    runtime_body = hook.hook_body;
    runtime_actions = actions;
  }

let mitm_to_runtime_hooks mitm actions_by_name =
  match mitm.mitm_hooks with
  | None -> []
  | Some hooks -> List.map (fun (_, hook) -> hook_to_runtime actions_by_name hook) hooks

(* NetworkProxyConfig projection: only the fields
   apply_to_network_proxy_config touches, with upstream
   defaults (network-proxy/src/config.rs).  Domain entries are
   the proxy's ordered entry list, not a map. *)
type proxy_config = {
  proxy_enabled : bool;
  proxy_proxy_url : string;
  proxy_enable_socks5 : bool;
  proxy_transparent_tcp : bool;
  proxy_socks_url : string;
  proxy_enable_socks5_udp : bool;
  proxy_allow_upstream_proxy : bool;
  proxy_dangerously_allow_non_loopback_proxy : bool;
  proxy_dangerously_allow_all_unix_sockets : bool option;
  proxy_mode : network_mode;
  proxy_domains : (string * domain_permission) list option;
  proxy_unix_sockets : socket_permissions option;
  proxy_allow_local_binding : bool option;
  proxy_mitm : bool;
  proxy_mitm_hooks : runtime_hook list;
}

let default_proxy_config =
  {
    proxy_enabled = false;
    proxy_proxy_url = "http://127.0.0.1:3128";
    proxy_enable_socks5 = true;
    proxy_transparent_tcp = false;
    proxy_socks_url = "http://127.0.0.1:8081";
    proxy_enable_socks5_udp = true;
    proxy_allow_upstream_proxy = true;
    proxy_dangerously_allow_non_loopback_proxy = false;
    proxy_dangerously_allow_all_unix_sockets = None;
    proxy_mode = Full;
    proxy_domains = None;
    proxy_unix_sockets = None;
    proxy_allow_local_binding = None;
    proxy_mitm = false;
    proxy_mitm_hooks = [];
  }

(* upsert_domain_permission: retain drops every existing entry
   whose normalized pattern matches, then the new entry (with
   its original spelling) appends. *)
let upsert_domain_permission config pattern permission =
  let entries = Option.value config.proxy_domains ~default:[] in
  let normalized = Merge.normalize_host pattern in
  let entries =
    List.filter
      (fun (existing, _) -> Merge.normalize_host existing <> normalized)
      entries
    @ [ (pattern, permission) ]
  in
  { config with proxy_domains = if entries = [] then None else Some entries }

let overlay_domain_permissions config domains =
  List.fold_left
    (fun config (pattern, permission) ->
      upsert_domain_permission config pattern permission)
    config domains

let apply_to_proxy_config network config =
  let config =
    match network.network_enabled with
    | Some enabled -> { config with proxy_enabled = enabled }
    | None -> config
  in
  let config =
    match network.proxy_url with
    | Some url -> { config with proxy_proxy_url = url }
    | None -> config
  in
  let config =
    match network.transparent_tcp with
    | Some v -> { config with proxy_transparent_tcp = v }
    | None -> config
  in
  let config =
    match network.enable_socks5 with
    | Some v -> { config with proxy_enable_socks5 = v }
    | None -> config
  in
  let config =
    match network.socks_url with
    | Some url -> { config with proxy_socks_url = url }
    | None -> config
  in
  let config =
    match network.enable_socks5_udp with
    | Some v -> { config with proxy_enable_socks5_udp = v }
    | None -> config
  in
  let config =
    match network.allow_upstream_proxy with
    | Some v -> { config with proxy_allow_upstream_proxy = v }
    | None -> config
  in
  let config =
    match network.dangerously_allow_non_loopback_proxy with
    | Some v ->
        { config with proxy_dangerously_allow_non_loopback_proxy = v }
    | None -> config
  in
  let config =
    match network.dangerously_allow_all_unix_sockets with
    | Some v ->
        { config with proxy_dangerously_allow_all_unix_sockets = Some v }
    | None -> config
  in
  let config =
    match network.network_mode with
    | Some mode -> { config with proxy_mode = mode }
    | None -> config
  in
  let config =
    match network.network_domains with
    | Some domains -> overlay_domain_permissions config domains
    | None -> config
  in
  let config =
    match network.network_unix_sockets with
    | Some sockets ->
        let existing = Option.value config.proxy_unix_sockets ~default:[] in
        let merged =
          List.fold_left
            (fun acc (path, permission) ->
              (path, permission)
              :: List.filter (fun (k, _) -> k <> path) acc)
            existing sockets
        in
        {
          config with
          proxy_unix_sockets =
            Some
              (List.sort (fun (a, _) (b, _) -> String.compare a b) merged);
        }
    | None -> config
  in
  let config =
    match network.allow_local_binding with
    | Some v -> { config with proxy_allow_local_binding = Some v }
    | None -> config
  in
  let config =
    match network.network_mitm with
    | Some mitm ->
        {
          config with
          proxy_mitm_hooks = mitm_to_runtime_hooks mitm mitm.mitm_actions;
        }
    | None -> config
  in
  {
    config with
    proxy_mitm = config.proxy_mode = Limited || config.proxy_mitm_hooks <> [];
  }

let network_to_proxy_config network =
  apply_to_proxy_config network default_proxy_config

(* ---------- encode (Serialize) ---------- *)

let encode_opt key encode = function
  | None -> []
  | Some value -> [ (key, encode value) ]

let encode_string s = T.String s
let encode_bool b = T.Boolean b
let encode_int n = T.Integer (Int64.of_int n)

let encode_string_list xs = T.Array (List.map encode_string xs)
let encode_int_list xs = T.Array (List.map encode_int xs)

let credential_file_rule_to_value rule =
  T.Table
    ([ ("path", encode_string rule.rule_path) ]
    @ encode_opt "extract" encode_string rule.rule_extract
    @ [ ("url_prefixes", encode_string_list rule.rule_url_prefixes) ])

let credential_permissions_to_value credentials =
  T.Table
    (encode_opt "mask_files" encode_bool credentials.mask_files
    @ encode_opt "files"
        (fun rules -> T.Array (List.map credential_file_rule_to_value rules))
        credentials.credential_files)

let workspace_roots_to_value roots =
  T.Table (List.map (fun (path, enabled) -> (path, encode_bool enabled)) roots)

let filesystem_permission_to_value = function
  | Access mode -> encode_string (access_mode_to_string mode)
  | Scoped entries ->
      T.Table
        (List.map
           (fun (path, mode) -> (path, encode_string (access_mode_to_string mode)))
           entries)

let filesystem_permissions_to_value fs =
  T.Table
    (encode_opt "glob_scan_max_depth" encode_int fs.glob_scan_max_depth
    @ List.map
        (fun (path, permission) ->
          (path, filesystem_permission_to_value permission))
        fs.filesystem_entries)

let domain_permissions_to_value entries =
  T.Table
    (List.map
       (fun (pattern, permission) ->
         (pattern, encode_string (domain_permission_to_string permission)))
       entries)

let socket_permissions_to_value entries =
  T.Table
    (List.map
       (fun (path, permission) ->
         (path, encode_string (socket_permission_to_string permission)))
       entries)

let proxy_secret_source_to_value = function
  | Env_var value -> T.Table [ ("env_var", encode_string value) ]
  | Secret_file value -> T.Table [ ("file", encode_string value) ]

let body_secret_replacement_to_value replacement =
  T.Table
    [
      ("placeholder", encode_string replacement.replacement_placeholder);
      ("secret", proxy_secret_source_to_value replacement.replacement_secret);
    ]

let body_secret_substitution_to_value substitution =
  T.Table
    [
      ( "replacements",
        T.Array (List.map body_secret_replacement_to_value substitution.replacements)
      );
      ("port", encode_int substitution.substitution_port);
      ("max_body_bytes", encode_int substitution.substitution_max_body_bytes);
    ]

let aws_sigv4_to_value aws =
  T.Table
    ([
       ("placeholder_access_key_id", encode_string aws.placeholder_access_key_id);
       ("region", encode_string aws.aws_region);
       ("service", encode_string aws.aws_service);
       ("access_key_id", proxy_secret_source_to_value aws.aws_access_key_id);
       ( "secret_access_key",
         proxy_secret_source_to_value aws.aws_secret_access_key );
     ]
    @ encode_opt "session_token" proxy_secret_source_to_value
        aws.aws_session_token
    @ [
        ("port", encode_int aws.aws_port);
        ("max_body_bytes", encode_int aws.aws_max_body_bytes);
      ])

let injected_header_to_value header =
  T.Table
    (encode_opt "placeholder" encode_string header.header_placeholder
    @ [ ("name", encode_string header.header_name) ]
    @ encode_opt "secret_env_var" encode_string header.header_secret_env_var
    @ encode_opt "secret_file" encode_string header.header_secret_file
    @ encode_opt "prefix" encode_string header.header_prefix)

let mitm_action_to_value action =
  T.Table
    (encode_opt "body_secret_substitution" body_secret_substitution_to_value
       action.action_body_secret_substitution
    @ encode_opt "aws_sigv4" aws_sigv4_to_value action.action_aws_sigv4
    @ [
        ("strip_request_headers", encode_string_list action.strip_request_headers);
        ( "inject_request_headers",
          T.Array (List.map injected_header_to_value action.inject_request_headers)
        );
      ])

let string_list_map_to_value entries =
  T.Table
    (List.map (fun (key, values) -> (key, encode_string_list values)) entries)

let mitm_hook_to_value hook =
  T.Table
    ([
       ("schemes", encode_string_list hook.hook_schemes);
       ("ports", encode_int_list hook.hook_ports);
       ("host", encode_string hook.hook_host);
       ("methods", encode_string_list hook.hook_methods);
       ("path_prefixes", encode_string_list hook.hook_path_prefixes);
       ("query", string_list_map_to_value hook.hook_query);
       ("headers", string_list_map_to_value hook.hook_headers);
     ]
    @ encode_opt "body" (fun body -> body) hook.hook_body
    @ [ ("action", encode_string_list hook.hook_action) ])

let mitm_to_value mitm =
  T.Table
    (encode_opt "version" encode_int mitm.mitm_version
    @ encode_opt "hooks"
        (fun hooks ->
          T.Table
            (List.map (fun (name, hook) -> (name, mitm_hook_to_value hook)) hooks))
        mitm.mitm_hooks
    @ encode_opt "actions"
        (fun actions ->
          T.Table
            (List.map
               (fun (name, action) -> (name, mitm_action_to_value action))
               actions))
        mitm.mitm_actions)

let network_to_value network =
  T.Table
    (encode_opt "enabled" encode_bool network.network_enabled
    @ encode_opt "proxy_url" encode_string network.proxy_url
    @ encode_opt "enable_socks5" encode_bool network.enable_socks5
    @ encode_opt "transparent_tcp" encode_bool network.transparent_tcp
    @ encode_opt "socks_url" encode_string network.socks_url
    @ encode_opt "enable_socks5_udp" encode_bool network.enable_socks5_udp
    @ encode_opt "allow_upstream_proxy" encode_bool network.allow_upstream_proxy
    @ encode_opt "dangerously_allow_non_loopback_proxy" encode_bool
        network.dangerously_allow_non_loopback_proxy
    @ encode_opt "dangerously_allow_all_unix_sockets" encode_bool
        network.dangerously_allow_all_unix_sockets
    @ encode_opt "mode"
        (fun mode -> encode_string (network_mode_to_string mode))
        network.network_mode
    @ encode_opt "domains" domain_permissions_to_value network.network_domains
    @ encode_opt "unix_sockets" socket_permissions_to_value
        network.network_unix_sockets
    @ encode_opt "allow_local_binding" encode_bool network.allow_local_binding
    @ encode_opt "mitm" mitm_to_value network.network_mitm)

let profile_to_value profile =
  T.Table
    (encode_opt "description" encode_string profile.description
    @ encode_opt "extends" encode_string profile.extends
    @ encode_opt "workspace_roots" workspace_roots_to_value
        profile.profile_workspace_roots
    @ encode_opt "filesystem" filesystem_permissions_to_value
        profile.profile_filesystem
    @ encode_opt "network" network_to_value profile.profile_network
    @ encode_opt "credentials" credential_permissions_to_value
        profile.profile_credentials)

let permissions_to_value entries =
  T.Table
    (List.map (fun (name, profile) -> (name, profile_to_value profile)) entries)

(* ---------- Debug (derived) ---------- *)

let debug_opt debug = function
  | None -> "None"
  | Some value -> "Some(" ^ debug value ^ ")"

let debug_string = T.rust_debug_string
let debug_bool = string_of_bool
let debug_int = string_of_int

let debug_list debug xs =
  "[" ^ String.concat ", " (List.map debug xs) ^ "]"

let debug_map debug_value entries =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (key, value) -> debug_string key ^ ": " ^ debug_value value)
         entries)
  ^ "}"

let credential_file_rule_debug rule =
  Printf.sprintf
    "CredentialFileRule { path: %s, extract: %s, url_prefixes: %s }"
    (debug_string rule.rule_path)
    (debug_opt debug_string rule.rule_extract)
    (debug_list debug_string rule.rule_url_prefixes)

let credential_permissions_debug credentials =
  Printf.sprintf "CredentialPermissionsToml { mask_files: %s, files: %s }"
    (debug_opt debug_bool credentials.mask_files)
    (debug_opt (debug_list credential_file_rule_debug)
       credentials.credential_files)

let workspace_roots_debug roots =
  "WorkspaceRootsToml { entries: " ^ debug_map debug_bool roots ^ " }"

let filesystem_permission_debug = function
  | Access mode -> "Access(" ^ access_mode_debug mode ^ ")"
  | Scoped entries -> "Scoped(" ^ debug_map access_mode_debug entries ^ ")"

let filesystem_permissions_debug fs =
  Printf.sprintf
    "FilesystemPermissionsToml { glob_scan_max_depth: %s, entries: %s }"
    (debug_opt debug_int fs.glob_scan_max_depth)
    (debug_map filesystem_permission_debug fs.filesystem_entries)

let domain_permissions_debug entries =
  "NetworkDomainPermissionsToml { entries: "
  ^ debug_map domain_permission_debug entries
  ^ " }"

let socket_permissions_debug entries =
  "NetworkUnixSocketPermissionsToml { entries: "
  ^ debug_map socket_permission_debug entries
  ^ " }"

let proxy_secret_source_debug = function
  | Env_var value -> "EnvVar(" ^ debug_string value ^ ")"
  | Secret_file value -> "File(" ^ debug_string value ^ ")"

let body_secret_replacement_debug replacement =
  Printf.sprintf "BodySecretReplacement { placeholder: %s, secret: %s }"
    (debug_string replacement.replacement_placeholder)
    (proxy_secret_source_debug replacement.replacement_secret)

let body_secret_substitution_debug substitution =
  Printf.sprintf
    "BodySecretSubstitutionConfig { replacements: %s, port: %s, \
     max_body_bytes: %s }"
    (debug_list body_secret_replacement_debug substitution.replacements)
    (debug_int substitution.substitution_port)
    (debug_int substitution.substitution_max_body_bytes)

let aws_sigv4_debug aws =
  Printf.sprintf
    "AwsSigV4Config { placeholder_access_key_id: %s, region: %s, service: \
     %s, access_key_id: %s, secret_access_key: %s, session_token: %s, \
     port: %s, max_body_bytes: %s }"
    (debug_string aws.placeholder_access_key_id)
    (debug_string aws.aws_region) (debug_string aws.aws_service)
    (proxy_secret_source_debug aws.aws_access_key_id)
    (proxy_secret_source_debug aws.aws_secret_access_key)
    (debug_opt proxy_secret_source_debug aws.aws_session_token)
    (debug_int aws.aws_port) (debug_int aws.aws_max_body_bytes)

let injected_header_debug header =
  Printf.sprintf
    "NetworkMitmInjectedHeaderToml { placeholder: %s, name: %s, \
     secret_env_var: %s, secret_file: %s, prefix: %s }"
    (debug_opt debug_string header.header_placeholder)
    (debug_string header.header_name)
    (debug_opt debug_string header.header_secret_env_var)
    (debug_opt debug_string header.header_secret_file)
    (debug_opt debug_string header.header_prefix)

let mitm_action_debug action =
  Printf.sprintf
    "NetworkMitmActionToml { body_secret_substitution: %s, aws_sigv4: %s, \
     strip_request_headers: %s, inject_request_headers: %s }"
    (debug_opt body_secret_substitution_debug
       action.action_body_secret_substitution)
    (debug_opt aws_sigv4_debug action.action_aws_sigv4)
    (debug_list debug_string action.strip_request_headers)
    (debug_list injected_header_debug action.inject_request_headers)

(* serde_json::Value Debug for the transparent body config *)
let rec json_value_debug = function
  | T.String s -> "String(" ^ debug_string s ^ ")"
  | T.Datetime (s, _) -> "String(" ^ debug_string s ^ ")"
  | T.Integer i -> Printf.sprintf "Number(%Ld)" i
  | T.Float f -> Printf.sprintf "Number(%s)" (string_of_float f)
  | T.Boolean b -> "Bool(" ^ debug_bool b ^ ")"
  | T.Array xs -> "Array(" ^ debug_list json_value_debug xs ^ ")"
  | T.Table entries -> "Object(" ^ debug_map json_value_debug entries ^ ")"

let mitm_hook_debug hook =
  Printf.sprintf
    "NetworkMitmHookToml { schemes: %s, ports: %s, host: %s, methods: %s, \
     path_prefixes: %s, query: %s, headers: %s, body: %s, action: %s }"
    (debug_list debug_string hook.hook_schemes)
    (debug_list debug_int hook.hook_ports)
    (debug_string hook.hook_host)
    (debug_list debug_string hook.hook_methods)
    (debug_list debug_string hook.hook_path_prefixes)
    (debug_map (debug_list debug_string) hook.hook_query)
    (debug_map (debug_list debug_string) hook.hook_headers)
    (debug_opt
       (fun body -> "MitmHookBodyConfig(" ^ json_value_debug body ^ ")")
       hook.hook_body)
    (debug_list debug_string hook.hook_action)

let mitm_debug mitm =
  Printf.sprintf "NetworkMitmToml { version: %s, hooks: %s, actions: %s }"
    (debug_opt debug_int mitm.mitm_version)
    (debug_opt (debug_map mitm_hook_debug) mitm.mitm_hooks)
    (debug_opt (debug_map mitm_action_debug) mitm.mitm_actions)

let network_debug network =
  Printf.sprintf
    "NetworkToml { enabled: %s, proxy_url: %s, enable_socks5: %s, \
     transparent_tcp: %s, socks_url: %s, enable_socks5_udp: %s, \
     allow_upstream_proxy: %s, dangerously_allow_non_loopback_proxy: %s, \
     dangerously_allow_all_unix_sockets: %s, mode: %s, domains: %s, \
     unix_sockets: %s, allow_local_binding: %s, mitm: %s }"
    (debug_opt debug_bool network.network_enabled)
    (debug_opt debug_string network.proxy_url)
    (debug_opt debug_bool network.enable_socks5)
    (debug_opt debug_bool network.transparent_tcp)
    (debug_opt debug_string network.socks_url)
    (debug_opt debug_bool network.enable_socks5_udp)
    (debug_opt debug_bool network.allow_upstream_proxy)
    (debug_opt debug_bool network.dangerously_allow_non_loopback_proxy)
    (debug_opt debug_bool network.dangerously_allow_all_unix_sockets)
    (debug_opt network_mode_debug network.network_mode)
    (debug_opt domain_permissions_debug network.network_domains)
    (debug_opt socket_permissions_debug network.network_unix_sockets)
    (debug_opt debug_bool network.allow_local_binding)
    (debug_opt mitm_debug network.network_mitm)

let profile_debug profile =
  Printf.sprintf
    "PermissionProfileToml { description: %s, extends: %s, \
     workspace_roots: %s, filesystem: %s, network: %s, credentials: %s }"
    (debug_opt debug_string profile.description)
    (debug_opt debug_string profile.extends)
    (debug_opt workspace_roots_debug profile.profile_workspace_roots)
    (debug_opt filesystem_permissions_debug profile.profile_filesystem)
    (debug_opt network_debug profile.profile_network)
    (debug_opt credential_permissions_debug profile.profile_credentials)

let permissions_debug entries =
  "PermissionsToml { entries: " ^ debug_map profile_debug entries ^ " }"
