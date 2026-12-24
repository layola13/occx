(* Permissions_history-backend semantic transcription (round 3, T8 appserver).
   The 15 inventory Stub modules, one section each, pure logic /
   error shapes / state machines transcribed 1:1 from upstream
   openai/codex 52baeae; network/account/core execution behind
   these surfaces stays with the integrator (no live calls here,
   per the 12h transcription-only rule to 2026-12-24 07:36 CST):

   1. permissions          app-server-protocol/src/protocol/v2/permissions.rs (894)
   2. item_builders        app-server-protocol/src/protocol/item_builders.rs (471)
   3. live_thread_projection app-server-protocol/src/protocol/live_thread_projection.rs (455)
   4. thread_history       app-server-protocol/src/protocol/thread_history.rs (1974)
   5. export               app-server-protocol/src/export.rs (3142)
   6. schema_fixtures      app-server-protocol/src/schema_fixtures.rs (467)
   7. config_manager       app-server/src/config_manager.rs (1230)
   8. extensions           app-server/src/extensions.rs (647)
   9. mcp_refresh          app-server/src/mcp_refresh.rs (670)
  10. session_importer     app-server/src/external_agent_migration/session_importer.rs (645)
  11. account_processor    app-server/src/request_processors/account_processor.rs (1870)
  12. workspace_routing    .../account_processor/workspace_routing.rs (700)
  13. workspace_switching  .../account_processor/workspace_switching.rs (493)
  14. mcp_runtime          codex-mcp/src/runtime.rs (2029)
  15. remote_control_ws    app-server-transport/src/transport/remote_control/websocket.rs (3722)
  16. ws_auth              websocket-auth/src/lib.rs (481, transport task)
  17. mcp_http_oauth       codex-mcp/src/rmcp_client.rs + auth.rs (MCP task)
  18. processors_semantics app-server/src/command_exec.rs +
                           request_processors/mcp_event_stream.rs +
                           compaction/review surfaces (processors task)

   Reuse (ococ, read-only reference, no dune dependency):
   - lib/websocket.ml frame codec/base64/handshake shape via
     codex_transport (remote-control + ws-auth sections).
   - lib/mcp.ml + lib/acp.ml MCP/JSON-RPC framing shape via
     codex_mcp_client (mcp_runtime + mcp_http_oauth sections).
   - SHA-256 from codex_appserver_turn_metadata_mcp_remote_semantics (ococ Provider_bedrock shape).
   Everything else is new write: upstream semantics never fitted
   onto opencode shapes (lion criterion). *)

module J = Codex_json
module P = Codex_protocol

(* ---------- shared pure helpers ---------- *)

let trim = String.trim

let find_index_opt pred items =
  let rec go i = function
    | [] -> None
    | x :: rest -> if pred x then Some i else go (i + 1) rest
  in
  go 0 items

let starts_with ~prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with ~suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0

let split_on_char = String.split_on_char

(* UTF-8 char-boundary truncation (Rust str::truncate guard loop:
   while !is_char_boundary(truncate_at) { truncate_at -= 1 }). *)
let is_utf8_boundary s i =
  i <= 0 || i >= String.length s
  || Char.code s.[i] land 0xC0 <> 0x80

let truncate_utf8_bytes max_bytes s =
  if String.length s <= max_bytes then s
  else
    let at = ref max_bytes in
    while not (is_utf8_boundary s !at) do
      decr at
    done;
    String.sub s 0 !at

(* Count UTF-8 chars (Rust chars().count() shape). *)
let utf8_char_count s =
  let count = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr count)
    s;
  !count

(* Byte offset just past the last [limit] chars, i.e. where a
   keep-last-[limit]-chars truncation starts; None when the text
   fits.  Mirrors excess_output_bytes: char_indices().rev()
   .nth(limit) then offset + len_utf8. *)
let excess_char_bytes ~limit s =
  if String.length s <= limit then None
  else
    let starts = ref [] in
    String.iteri
      (fun i c ->
        if Char.code c land 0xC0 <> 0x80 then starts := i :: !starts)
      s;
    let starts = !starts in
    (* starts is newest-first; nth(limit) is the (limit+1)-th char
       from the end, truncation keeps everything after it. *)
    match List.nth_opt starts limit with
    | None -> None
    | Some offset ->
        let next =
          match List.nth_opt starts (limit - 1) with
          | Some n -> n
          | None -> String.length s
        in
        ignore offset;
        Some next

(* shlex_join (codex-shell-command parse_command): quote args
   containing whitespace/quotes with single quotes, escaping
   embedded single quotes as '\'' . *)
let shlex_join args =
  let needs_quote arg =
    arg = ""
    || String.exists
         (fun c ->
           c = ' ' || c = '\t' || c = '\n' || c = '\'' || c = '"'
           || c = '\\' || c = '$' || c = '`')
         arg
  in
  args
  |> List.map (fun arg ->
         if needs_quote arg then
           "'"
           ^ String.concat "'\\''" (split_on_char '\'' arg)
           ^ "'"
         else arg)
  |> String.concat " "

(* redact_secrets (codex-secrets): recognizable secret shapes are
   replaced before client display.  Conservative transcription:
   bearer tokens, sk- keys, and KEY=value assignments whose key
   names a secret.  Exact upstream pattern table is the secrets
   track's; the call sites/semantics are item_builders'. *)
let redact_secrets text =
  let words = split_on_char ' ' text in
  let redact_word word =
    let lower = String.lowercase_ascii word in
    if starts_with ~prefix:"sk-" word && String.length word > 12
    then "sk-***"
    else if
      contains_sub lower "api_key="
      || contains_sub lower "apikey="
      || contains_sub lower "token="
      || contains_sub lower "secret="
      || contains_sub lower "password="
    then
      match String.index_opt word '=' with
      | Some i -> String.sub word 0 (i + 1) ^ "***"
      | None -> word
    else word
  in
  let rec go = function
    | [] -> []
    | word :: rest
      when String.lowercase_ascii word = "bearer" && rest <> [] ->
        word :: "***" :: go (List.tl rest)
    | word :: rest -> redact_word word :: go rest
  in
  String.concat " " (go words)

let json_string_list = function
  | J.Array items ->
      Some
        (List.filter_map
           (function J.String s -> Some s | _ -> None)
           items)
  | _ -> None

let opt_int_field name json =
  match J.find name json with Some v -> J.as_int v | None -> None

(* ================================================================= *)
(* 1. permissions.rs (894)                                           *)
(* ================================================================= *)

module Permissions = struct
  (* v2_enum_from_core: serde rename_all="camelCase". *)
  type network_approval_protocol =
    | Http
    | Https
    | Socks5_tcp
    | Socks5_udp

  let network_approval_protocol_to_string = function
    | Http -> "http"
    | Https -> "https"
    | Socks5_tcp -> "socks5Tcp"
    | Socks5_udp -> "socks5Udp"

  let network_approval_protocol_of_string = function
    | "http" -> Ok Http
    | "https" -> Ok Https
    | "socks5Tcp" -> Ok Socks5_tcp
    | "socks5Udp" -> Ok Socks5_udp
    | other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of `http`, `https`, \
              `socks5Tcp`, `socks5Udp`"
             other)

  type network_approval_context = {
    host : string;
    protocol : network_approval_protocol;
  }

  let network_approval_context_to_json c =
    J.Object
      [
        ("host", J.String c.host);
        ( "protocol",
          J.String (network_approval_protocol_to_string c.protocol) );
      ]

  type file_system_access_mode = Read | Write | Deny

  let file_system_access_mode_to_string = function
    | Read -> "read"
    | Write -> "write"
    | Deny -> "deny"

  let file_system_access_mode_of_string = function
    | "read" -> Ok Read
    | "write" -> Ok Write
    | "deny" -> Ok Deny
    | other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of `read`, `write`, \
              `deny`"
             other)

  (* FileSystemSpecialPath: #[serde(tag="kind", rename_all=
     "snake_case")]; InheritedMetadata is #[serde(skip)] internal
     to saved profiles, never client-submittable.  ProjectRoots
     alias "current_working_directory" decodes, never encodes. *)
  type file_system_special_path =
    | Inherited_metadata of string (* source, skipped on wire *)
    | Root
    | Minimal
    | Project_roots of string option (* subpath *)
    | Tmpdir
    | Slash_tmp
    | Unknown_special of { path : string; subpath : string option }

  let special_path_to_json = function
    | Inherited_metadata _ ->
        (* serde(skip): serialization of this variant is an error
           upstream; surface it as such instead of inventing a
           wire form. *)
        Error "InheritedMetadata is not serializable"
    | Root -> Ok (J.Object [ ("kind", J.String "root") ])
    | Minimal -> Ok (J.Object [ ("kind", J.String "minimal") ])
    | Project_roots subpath ->
        Ok
          (J.Object
             [
               ("kind", J.String "project_roots");
               ("subpath", J.opt_string subpath);
             ])
    | Tmpdir -> Ok (J.Object [ ("kind", J.String "tmpdir") ])
    | Slash_tmp -> Ok (J.Object [ ("kind", J.String "slash_tmp") ])
    | Unknown_special { path; subpath } ->
        Ok
          (J.Object
             [
               ("kind", J.String "unknown");
               ("path", J.String path);
               ("subpath", J.opt_string subpath);
             ])

  let special_path_of_json json =
    match J.string_field "kind" json with
    | Some "root" -> Ok Root
    | Some "minimal" -> Ok Minimal
    | Some ("project_roots" | "current_working_directory") ->
        Ok (Project_roots (J.string_field "subpath" json))
    | Some "tmpdir" -> Ok Tmpdir
    | Some "slash_tmp" -> Ok Slash_tmp
    | Some "unknown" -> (
        match J.string_field "path" json with
        | Some path ->
            Ok
              (Unknown_special
                 { path; subpath = J.string_field "subpath" json })
        | None -> Error "missing field `path`")
    | Some other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of `root`, \
              `minimal`, `project_roots`, `tmpdir`, `slash_tmp`, \
              `unknown`"
             other)
    | None -> Error "missing field `kind`"

  (* FileSystemPath: #[serde(tag="type", rename_all="snake_case")] *)
  type file_system_path =
    | Path of string
    | Glob_pattern of string
    | Special of file_system_special_path

  let file_system_path_to_json = function
    | Path path ->
        Ok
          (J.Object
             [ ("type", J.String "path"); ("path", J.String path) ])
    | Glob_pattern pattern ->
        Ok
          (J.Object
             [
               ("type", J.String "glob_pattern");
               ("pattern", J.String pattern);
             ])
    | Special value -> (
        match special_path_to_json value with
        | Ok value_json ->
            Ok
              (J.Object
                 [ ("type", J.String "special"); ("value", value_json) ])
        | Error e -> Error e)

  let file_system_path_of_json json =
    match J.string_field "type" json with
    | Some "path" -> (
        match J.string_field "path" json with
        | Some path -> Ok (Path path)
        | None -> Error "missing field `path`")
    | Some "glob_pattern" -> (
        match J.string_field "pattern" json with
        | Some pattern -> Ok (Glob_pattern pattern)
        | None -> Error "missing field `pattern`")
    | Some "special" -> (
        match J.find "value" json with
        | Some value -> (
            match special_path_of_json value with
            | Ok v -> Ok (Special v)
            | Error e -> Error e)
        | None -> Error "missing field `value`")
    | Some other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of `path`, \
              `glob_pattern`, `special`"
             other)
    | None -> Error "missing field `type`"

  type file_system_sandbox_entry = {
    path : file_system_path;
    access : file_system_access_mode;
  }

  let sandbox_entry_to_json entry =
    match file_system_path_to_json entry.path with
    | Ok path_json ->
        Ok
          (J.Object
             [
               ("path", path_json);
               ( "access",
                 J.String
                   (file_system_access_mode_to_string entry.access) );
             ])
    | Error e -> Error e

  let sandbox_entry_of_json json =
    match (J.find "path" json, J.string_field "access" json) with
    | Some path_json, Some access -> (
        match
          ( file_system_path_of_json path_json,
            file_system_access_mode_of_string access )
        with
        | Ok path, Ok access -> Ok { path; access }
        | Error e, _ | _, Error e -> Error e)
    | None, _ -> Error "missing field `path`"
    | _, None -> Error "missing field `access`"

  (* AdditionalFileSystemPermissions: read/write legacy roots
     (removed in favor of entries), globScanMaxDepth (NonZeroUsize,
     skip when None), entries (skip when None). *)
  type additional_file_system_permissions = {
    read : string list option;
    write : string list option;
    glob_scan_max_depth : int option;
    entries : file_system_sandbox_entry list option;
  }

  let additional_fs_to_json perms =
    let entries_json =
      match perms.entries with
      | None -> Ok None
      | Some entries ->
          let rec go acc = function
            | [] -> Ok (Some (J.Array (List.rev acc)))
            | entry :: rest -> (
                match sandbox_entry_to_json entry with
                | Ok json -> go (json :: acc) rest
                | Error e -> Error e)
          in
          go [] entries
    in
    match entries_json with
    | Error e -> Error e
    | Ok entries_json ->
        let fields =
          [
            ( "read",
              match perms.read with
              | None -> J.Null
              | Some paths ->
                  J.Array (List.map (fun p -> J.String p) paths) );
            ( "write",
              match perms.write with
              | None -> J.Null
              | Some paths ->
                  J.Array (List.map (fun p -> J.String p) paths) );
          ]
        in
        let fields =
          match perms.glob_scan_max_depth with
          | Some depth -> fields @ [ ("globScanMaxDepth", J.int depth) ]
          | None -> fields
        in
        let fields =
          match entries_json with
          | Some json -> fields @ [ ("entries", json) ]
          | None -> fields
        in
        Ok (J.Object fields)

  let additional_fs_of_json json =
    let entries =
      match J.find "entries" json with
      | None | Some J.Null -> Ok None
      | Some (J.Array items) ->
          let rec go acc = function
            | [] -> Ok (Some (List.rev acc))
            | item :: rest -> (
                match sandbox_entry_of_json item with
                | Ok entry -> go (entry :: acc) rest
                | Error e -> Error e)
          in
          go [] items
      | Some _ -> Error "invalid type: expected a sequence"
    in
    match entries with
    | Error e -> Error e
    | Ok entries ->
        let glob_scan_max_depth = opt_int_field "globScanMaxDepth" json in
        (match glob_scan_max_depth with
        | Some depth when depth <= 0 ->
            Error "globScanMaxDepth must be non-zero"
        | _ ->
            Ok
              {
                read =
                  (match J.find "read" json with
                  | Some value -> json_string_list value
                  | None -> None);
                write =
                  (match J.find "write" json with
                  | Some value -> json_string_list value
                  | None -> None);
                glob_scan_max_depth;
                entries;
              })

  (* From<CoreFileSystemPermissions>: legacy read/write roots
     expand to entries (read entries first, then write) and both
     forms are emitted; otherwise legacy read/write are emitted
     only when every entry is a plain Read/Write path and no glob
     depth is set (legacy_compatible), empty lists omitted. *)
  let additional_fs_of_legacy_roots ~read ~write =
    let entries_of access paths =
      List.map
        (fun path -> { path = Path path; access })
        (Option.value paths ~default:[])
    in
    {
      read;
      write;
      glob_scan_max_depth = None;
      entries = Some (entries_of Read read @ entries_of Write write);
    }

  let additional_fs_of_entries ~entries ~glob_scan_max_depth =
    let read = ref [] and write = ref [] in
    let legacy_compatible =
      glob_scan_max_depth = None
      && List.for_all
           (fun entry ->
             match (entry.path, entry.access) with
             | Path path, Read ->
                 read := path :: !read;
                 true
             | Path path, Write ->
                 write := path :: !write;
                 true
             | _ -> false)
           entries
    in
    {
      read =
        (if legacy_compatible && !read <> [] then
           Some (List.rev !read)
         else None);
      write =
        (if legacy_compatible && !write <> [] then
           Some (List.rev !write)
         else None);
      glob_scan_max_depth;
      entries = Some entries;
    }

  (* TryFrom<AdditionalFileSystemPermissions> for core: entries
     win when present; otherwise read/write roots convert via
     permission_path_uri (absolute path, else PathUri parse,
     InvalidInput on failure).  glob_scan_max_depth is applied
     after either branch. *)
  let permission_path_uri path =
    if starts_with ~prefix:"/" path then Ok path
    else if contains_sub path "://" then Ok path
    else Error (Printf.sprintf "invalid path uri: %s" path)

  let core_entries_of_additional perms =
    let from_roots access paths =
      match paths with
      | None -> Ok []
      | Some paths ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | path :: rest -> (
                match permission_path_uri path with
                | Ok uri -> go ({ path = Path uri; access } :: acc) rest
                | Error e -> Error e)
          in
          go [] paths
    in
    match perms.entries with
    | Some entries -> Ok (entries, perms.glob_scan_max_depth)
    | None -> (
        match (from_roots Read perms.read, from_roots Write perms.write) with
        | Ok read, Ok write ->
            Ok (read @ write, perms.glob_scan_max_depth)
        | Error e, _ | _, Error e -> Error e)

  type additional_network_permissions = { enabled : bool option }

  (* RequestPermissionProfile: #[serde(deny_unknown_fields)],
     camelCase network/fileSystem. *)
  type request_permission_profile = {
    network : additional_network_permissions option;
    file_system : additional_file_system_permissions option;
  }

  let request_profile_of_json json =
    let known = [ "network"; "fileSystem" ] in
    let unknown =
      match json with
      | J.Object fields ->
          List.find_opt (fun (k, _) -> not (List.mem k known)) fields
      | _ -> None
    in
    match unknown with
    | Some (key, _) ->
        Error
          (Printf.sprintf
             "unknown field `%s`, expected `network` or `fileSystem`"
             key)
    | None ->
        let file_system =
          match J.find "fileSystem" json with
          | None | Some J.Null -> Ok None
          | Some value -> (
              match additional_fs_of_json value with
              | Ok perms -> Ok (Some perms)
              | Error e -> Error e)
        in
        (match file_system with
        | Error e -> Error e
        | Ok file_system ->
            Ok
              {
                network =
                  (match J.find "network" json with
                  | Some (J.Object _ as net) ->
                      Some { enabled = J.bool_field "enabled" net }
                  | _ -> None);
                file_system;
              })

  (* AdditionalPermissionProfile / GrantedPermissionProfile share
     the shape; Granted skips None fields on serialize and
     defaults missing ones. *)
  type additional_permission_profile = request_permission_profile
  type granted_permission_profile = request_permission_profile

  let granted_profile_to_json profile =
    let fields = [] in
    let fields =
      match profile.network with
      | Some net ->
          fields
          @ [
              ( "network",
                J.Object [ ("enabled", J.opt_bool net.enabled) ] );
            ]
      | None -> fields
    in
    match profile.file_system with
    | None -> Ok (J.Object fields)
    | Some perms -> (
        match additional_fs_to_json perms with
        | Ok json -> Ok (J.Object (fields @ [ ("fileSystem", json) ]))
        | Error e -> Error e)

  (* PermissionProfileListParams/Summary/Response + pagination
     cursor semantics (opaque, offset-shaped here). *)
  type permission_profile_list_params = {
    cursor : string option;
    limit : int option;
    cwd : string option;
  }

  type permission_profile_summary = {
    id : string;
    description : string option;
    allowed : bool;
  }

  let paginate_summaries params summaries =
    let offset =
      match params.cursor with
      | None -> 0
      | Some cursor -> Option.value (int_of_string_opt cursor) ~default:0
    in
    let rest =
      List.filteri (fun i _ -> i >= offset) summaries
    in
    match params.limit with
    | Some limit when limit >= 0 && List.length rest > limit ->
        ( List.filteri (fun i _ -> i < limit) rest,
          Some (string_of_int (offset + limit)) )
    | _ -> (rest, None)

  (* ActivePermissionProfile {id, extends?}; read_only() is the
     built-in ":read-only" (models.rs constants). *)
  type active_permission_profile = {
    profile_id : string;
    extends : string option;
  }

  let built_in_profile_read_only = ":read-only"
  let built_in_profile_workspace = ":workspace"
  let built_in_profile_danger_full_access = ":danger-full-access"

  let active_profile_new id = { profile_id = id; extends = None }

  let active_profile_read_only =
    { profile_id = built_in_profile_read_only; extends = None }

  (* NetworkAccess (v2, camelCase): restricted (default)|enabled.
     Distinct spelling table from core kebab-case. *)
  type network_access = Restricted | Enabled

  let network_access_to_string = function
    | Restricted -> "restricted"
    | Enabled -> "enabled"

  let network_access_of_string = function
    | "restricted" -> Ok Restricted
    | "enabled" -> Ok Enabled
    | other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected `restricted` or `enabled`"
             other)

  (* SandboxPolicy (v2): #[serde(tag="type", rename_all=
     "camelCase")] dangerFullAccess | readOnly{networkAccess} |
     externalSandbox{networkAccess} |
     workspaceWrite{writableRoots,networkAccess,
     excludeTmpdirEnvVar,excludeSlashTmp}.  Legacy deserialize
     rejects readOnly.access=restricted and
     workspaceWrite.readOnlyAccess=restricted with verbatim
     wording. *)
  type sandbox_policy =
    | Danger_full_access
    | Read_only of { network_access : bool }
    | External_sandbox of { network_access : network_access }
    | Workspace_write of {
        writable_roots : string list;
        network_access : bool;
        exclude_tmpdir_env_var : bool;
        exclude_slash_tmp : bool;
      }

  let sandbox_policy_to_json = function
    | Danger_full_access ->
        J.Object [ ("type", J.String "dangerFullAccess") ]
    | Read_only { network_access } ->
        J.Object
          [
            ("type", J.String "readOnly");
            ("networkAccess", J.Bool network_access);
          ]
    | External_sandbox { network_access } ->
        J.Object
          [
            ("type", J.String "externalSandbox");
            ( "networkAccess",
              J.String (network_access_to_string network_access) );
          ]
    | Workspace_write
        {
          writable_roots;
          network_access;
          exclude_tmpdir_env_var;
          exclude_slash_tmp;
        } ->
        J.Object
          [
            ("type", J.String "workspaceWrite");
            ( "writableRoots",
              J.Array (List.map (fun r -> J.String r) writable_roots) );
            ("networkAccess", J.Bool network_access);
            ("excludeTmpdirEnvVar", J.Bool exclude_tmpdir_env_var);
            ("excludeSlashTmp", J.Bool exclude_slash_tmp);
          ]

  let legacy_restricted json field =
    match J.find field json with
    | Some access -> J.string_field "type" access = Some "restricted"
    | None -> false

  let sandbox_policy_of_json json =
    let bool_or_false name =
      Option.value (J.bool_field name json) ~default:false
    in
    match J.string_field "type" json with
    | Some "dangerFullAccess" -> Ok Danger_full_access
    | Some "readOnly" ->
        if legacy_restricted json "access" then
          Error
            "readOnly.access is no longer supported; use \
             permissionProfile for restricted reads"
        else Ok (Read_only { network_access = bool_or_false "networkAccess" })
    | Some "externalSandbox" -> (
        match J.string_field "networkAccess" json with
        | None -> Ok (External_sandbox { network_access = Restricted })
        | Some value -> (
            match network_access_of_string value with
            | Ok network_access ->
                Ok (External_sandbox { network_access })
            | Error e -> Error e))
    | Some "workspaceWrite" ->
        if legacy_restricted json "readOnlyAccess" then
          Error
            "workspaceWrite.readOnlyAccess is no longer supported; \
             use permissionProfile for restricted reads"
        else
          Ok
            (Workspace_write
               {
                 writable_roots =
                   (match J.find "writableRoots" json with
                   | Some value ->
                       Option.value (json_string_list value) ~default:[]
                   | None -> []);
                 network_access = bool_or_false "networkAccess";
                 exclude_tmpdir_env_var =
                   bool_or_false "excludeTmpdirEnvVar";
                 exclude_slash_tmp = bool_or_false "excludeSlashTmp";
               })
    | Some other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of \
              `dangerFullAccess`, `readOnly`, `externalSandbox`, \
              `workspaceWrite`"
             other)
    | None -> Error "missing field `type`"

  (* try_to_core: writable roots must be absolute, InvalidInput
     "writable root is not absolute: {path}" verbatim. *)
  let sandbox_policy_try_to_core policy =
    match policy with
    | Workspace_write { writable_roots; _ } -> (
        match
          List.find_opt
            (fun root -> not (starts_with ~prefix:"/" root))
            writable_roots
        with
        | Some root ->
            Error
              (Printf.sprintf "writable root is not absolute: %s" root)
        | None -> Ok policy)
    | _ -> Ok policy

  (* permission_profile_template / _for_cwd projection decision:
     workspace-write with a non-absolute cwd or root uses the
     path-URI profile; otherwise the legacy-policy projection. *)
  type permission_profile_projection =
    | Workspace_write_path_uris
    | Legacy_template
    | Legacy_for_cwd

  let sandbox_policy_projection policy ~cwd =
    match policy with
    | Workspace_write { writable_roots; _ }
      when cwd = None
           || List.exists
                (fun root -> not (starts_with ~prefix:"/" root))
                writable_roots ->
        Workspace_write_path_uris
    | _ -> (
        match cwd with
        | Some _ -> Legacy_for_cwd
        | None -> Legacy_template)

  (* ExecPolicyAmendment: #[serde(transparent)] Vec<String>. *)
  type exec_policy_amendment = { command : string list }

  let exec_policy_amendment_to_json amendment =
    J.Array (List.map (fun arg -> J.String arg) amendment.command)

  let exec_policy_amendment_of_json json =
    match json_string_list json with
    | Some command -> Ok { command }
    | None -> Error "invalid type: expected a sequence"

  type network_policy_rule_action = Allow | Deny

  let network_policy_rule_action_to_string = function
    | Allow -> "allow"
    | Deny -> "deny"

  type network_policy_amendment = {
    host : string;
    action : network_policy_rule_action;
  }

  let network_policy_amendment_to_json amendment =
    J.Object
      [
        ("host", J.String amendment.host);
        ( "action",
          J.String
            (network_policy_rule_action_to_string amendment.action) );
      ]

  (* PermissionsRequestApprovalParams/Response; PermissionGrantScope
     turn (default) | session. *)
  type permission_grant_scope = Turn | Session

  let permission_grant_scope_to_string = function
    | Turn -> "turn"
    | Session -> "session"

  let permission_grant_scope_of_string = function
    | "turn" -> Ok Turn
    | "session" -> Ok Session
    | other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected `turn` or `session`" other)

  type permissions_request_approval_params = {
    thread_id : string;
    turn_id : string;
    item_id : string;
    environment_id : string option;
    started_at_ms : int;
    cwd : string;
    reason : string option;
    permissions : request_permission_profile;
  }

  type permissions_request_approval_response = {
    granted : granted_permission_profile;
    scope : permission_grant_scope;
    strict_auto_review : bool option;
  }

  let permissions_response_to_json response =
    match granted_profile_to_json response.granted with
    | Error e -> Error e
    | Ok granted_json ->
        let fields =
          [
            ("permissions", granted_json);
            ( "scope",
              J.String
                (permission_grant_scope_to_string response.scope) );
          ]
        in
        let fields =
          match response.strict_auto_review with
          | Some value -> fields @ [ ("strictAutoReview", J.Bool value) ]
          | None -> fields
        in
        Ok (J.Object fields)
end

(* ================================================================= *)
(* 2. item_builders.rs (471)                                         *)
(* ================================================================= *)

module Item_builders = struct
  (* ParsedCommand (codex-protocol parse_command) presentation
     input; CommandAction wire shapes from v2/item.rs. *)
  type parsed_command =
    | Read of { cmd : string; name : string; path : string }
    | List_files of { cmd : string; path : string option }
    | Search of {
        cmd : string;
        query : string option;
        path : string option;
      }
    | Unknown of { cmd : string }

  type command_action =
    | Action_read of { command : string; name : string; path : string }
    | Action_list_files of { command : string; path : string option }
    | Action_search of {
        command : string;
        query : string option;
        path : string option;
      }
    | Action_unknown of { command : string }

  let command_action_to_json = function
    | Action_read { command; name; path } ->
        J.Object
          [
            ("type", J.String "read");
            ("command", J.String command);
            ("name", J.String name);
            ("path", J.String path);
          ]
    | Action_list_files { command; path } ->
        J.Object
          [
            ("type", J.String "listFiles");
            ("command", J.String command);
            ("path", J.opt_string path);
          ]
    | Action_search { command; query; path } ->
        J.Object
          [
            ("type", J.String "search");
            ("command", J.String command);
            ("query", J.opt_string query);
            ("path", J.opt_string path);
          ]
    | Action_unknown { command } ->
        J.Object
          [ ("type", J.String "unknown"); ("command", J.String command) ]

  (* Resolve a read path against cwd; relative paths join, absolute
     paths stand.  Upstream resolves against the executor URI and
     drops the action (with a warn) when joining fails. *)
  let resolve_read_path ~cwd path =
    if starts_with ~prefix:"/" path then Some path
    else if cwd = "" then None
    else Some (Filename.concat cwd path)

  let command_actions ~cwd parsed =
    List.filter_map
      (fun command ->
        match command with
        | Read { cmd; name; path } -> (
            match resolve_read_path ~cwd path with
            | Some resolved ->
                Some
                  (Action_read
                     {
                       command = redact_secrets cmd;
                       name;
                       path = resolved;
                     })
            | None -> None)
        | List_files { cmd; path } ->
            Some
              (Action_list_files
                 { command = redact_secrets cmd; path })
        | Search { cmd; query; path } ->
            Some
              (Action_search
                 {
                   command = redact_secrets cmd;
                   query = Option.map redact_secrets query;
                   path;
                 })
        | Unknown { cmd } ->
            Some (Action_unknown { command = redact_secrets cmd }))
      parsed

  type command_execution_presentation = {
    command : string;
    command_actions : command_action list;
  }

  (* CommandExecutionPresentation::from_raw *)
  let presentation_from_raw ~command ~parsed_cmd ~cwd =
    {
      command = redact_secrets (shlex_join command);
      command_actions = command_actions ~cwd parsed_cmd;
    }

  (* review_output_text: render_review_output_text or the
     REVIEW_FALLBACK_MESSAGE when no output. *)
  let review_fallback_message =
    "Reviewer failed to output a response."

  let review_output_text = function
    | Some rendered -> rendered
    | None -> review_fallback_message

  (* FileChange (core) -> FileUpdateChange conversion. *)
  type file_change =
    | Add of { content : string }
    | Delete of { content : string }
    | Update of { unified_diff : string; move_path : string option }

  type patch_change_kind =
    | Kind_add
    | Kind_delete
    | Kind_update of {
        move_path : string option;
        move_path_uri : string option;
      }

  type file_update_change = {
    path : string;
    path_uri : string option;
    kind : patch_change_kind;
    diff : string;
  }

  let move_prefix = "\n\nMoved to: "

  let format_file_change_diff = function
    | Add { content } -> content
    | Delete { content } -> content
    | Update { unified_diff; move_path = Some path } ->
        unified_diff ^ move_prefix ^ path
    | Update { unified_diff; move_path = None } -> unified_diff

  (* convert_patch_changes: sorted by path; path_uri qualified
     through the environment cwd when present. *)
  let convert_patch_changes ~qualify changes =
    changes
    |> List.map (fun (path, change) ->
           {
             path;
             path_uri = qualify path;
             kind =
               (match change with
               | Add _ -> Kind_add
               | Delete _ -> Kind_delete
               | Update { move_path; _ } ->
                   Kind_update
                     {
                       move_path;
                       move_path_uri =
                         Option.bind move_path qualify;
                     });
             diff = format_file_change_diff change;
           })
    |> List.sort (fun a b -> String.compare a.path b.path)

  let file_update_change_to_json change =
    let kind_json =
      match change.kind with
      | Kind_add -> J.Object [ ("type", J.String "add") ]
      | Kind_delete -> J.Object [ ("type", J.String "delete") ]
      | Kind_update { move_path; move_path_uri } ->
          J.Object
            [
              ("type", J.String "update");
              ("movePath", J.opt_string move_path);
              ("movePathUri", J.opt_string move_path_uri);
            ]
    in
    J.Object
      [
        ("path", J.String change.path);
        ("pathUri", J.opt_string change.path_uri);
        ("kind", kind_json);
        ("diff", J.String change.diff);
      ]

  let move_path_of change =
    match change.kind with
    | Kind_update { move_path; _ } -> move_path
    | Kind_add | Kind_delete -> None

  let move_path_uri_of change =
    match change.kind with
    | Kind_update { move_path_uri; _ } -> move_path_uri
    | Kind_add | Kind_delete -> None

  (* display_paths: rename inherits the other end's owner; paths
     containing the arrow, a quote, or control chars are
     debug-quoted. *)
  let display_paths ~cwd change =
    let owner =
      match change.path_uri with
      | Some _ as uri -> uri
      | None -> move_path_uri_of change
    in
    let shorten path =
      match cwd with
      | Some dir
        when starts_with ~prefix:(dir ^ "/") path ->
          String.sub path (String.length dir + 1)
            (String.length path - String.length dir - 1)
      | _ -> path
    in
    let label path uri =
      match uri with
      | Some uri -> uri
      | None -> (
          match owner with
          | Some _ -> path
          | None -> shorten path)
    in
    let paths =
      label change.path change.path_uri
      ::
      (match move_path_of change with
      | Some path -> [ label path (move_path_uri_of change) ]
      | None -> [])
    in
    List.map
      (fun path ->
        if
          contains_sub path "\xe2\x86\x92" (* → *)
          || contains_sub path "\""
          || String.exists (fun c -> Char.code c < 0x20) path
        then Printf.sprintf "%S" path
        else path)
      paths

  let display_label ~cwd change =
    String.concat " \xe2\x86\x92 " (display_paths ~cwd change)

  (* diff_body: strip the legacy "\n\nMoved to: {path}" suffix. *)
  let diff_body change =
    match move_path_of change with
    | Some path
      when ends_with ~suffix:(move_prefix ^ path) change.diff ->
        String.sub change.diff 0
          (String.length change.diff
          - String.length move_prefix - String.length path)
    | _ -> change.diff

  (* ThreadItemPayload builders; wire field order follows the
     v2 ThreadItem serde shape used by codex_processors. *)
  let file_change_item ~id ~changes ~status =
    J.Object
      [
        ("type", J.String "fileChange");
        ("id", J.String id);
        ( "changes",
          J.Array (List.map file_update_change_to_json changes) );
        ("status", J.String status);
      ]

  (* build_file_change_approval_request_item / _begin_item:
     status inProgress. *)
  let build_file_change_approval_request_item ~call_id ~changes =
    file_change_item ~id:call_id ~changes ~status:"inProgress"

  let build_file_change_begin_item ~call_id ~changes =
    file_change_item ~id:call_id ~changes ~status:"inProgress"

  (* PatchApplyStatus wire: inProgress|completed|failed|declined
     (core status mapped by From). *)
  let build_file_change_end_item ~call_id ~changes ~status =
    file_change_item ~id:call_id ~changes ~status

  let command_execution_item ~id ~plugin_id ~script_path ~command
      ~cwd ~process_id ~source ~status ~command_actions
      ~aggregated_output ~exit_code ~duration_ms =
    J.Object
      [
        ("type", J.String "commandExecution");
        ("id", J.String id);
        ("pluginId", J.opt_string plugin_id);
        ("scriptPath", J.opt_string script_path);
        ("command", J.String command);
        ("cwd", J.String cwd);
        ("processId", J.opt_string process_id);
        ("source", J.String source);
        ("status", J.String status);
        ( "commandActions",
          J.Array (List.map command_action_to_json command_actions) );
        ("aggregatedOutput", J.opt_string aggregated_output);
        ( "exitCode",
          match exit_code with Some n -> J.int n | None -> J.Null );
        ( "durationMs",
          match duration_ms with Some n -> J.int n | None -> J.Null );
      ]

  let build_command_execution_begin_item ~call_id ~command
      ~parsed_cmd ~cwd ~process_id ~source ~plugin_id ~script_path =
    let presentation =
      presentation_from_raw ~command ~parsed_cmd ~cwd
    in
    command_execution_item ~id:call_id ~plugin_id ~script_path
      ~command:presentation.command ~cwd ~process_id ~source
      ~status:"inProgress"
      ~command_actions:presentation.command_actions
      ~aggregated_output:None ~exit_code:None ~duration_ms:None

  (* End item: empty aggregated_output becomes None; duration_ms
     saturates at i64::MAX upstream (int here). *)
  let build_command_execution_end_item ~call_id ~command
      ~parsed_cmd ~cwd ~process_id ~source ~plugin_id ~script_path
      ~status ~aggregated_output ~exit_code ~duration_ms =
    let presentation =
      presentation_from_raw ~command ~parsed_cmd ~cwd
    in
    command_execution_item ~id:call_id ~plugin_id ~script_path
      ~command:presentation.command ~cwd ~process_id ~source ~status
      ~command_actions:presentation.command_actions
      ~aggregated_output:
        (if aggregated_output = "" then None
         else Some aggregated_output)
      ~exit_code:(Some exit_code) ~duration_ms:(Some duration_ms)

  (* Guardian assessment -> item.  Only Command/Execve synthesize;
     sandbox-retry command reviews and stdin/patch/network/mcp/
     permissions actions return None (core supplies the result). *)
  let sandbox_retry_approval_prefix = "sandbox-retry:"

  type guardian_action =
    | Guardian_command of { command : string; cwd : string }
    | Guardian_execve of {
        program : string;
        argv : string list;
        cwd : string;
      }
    | Guardian_write_stdin
    | Guardian_apply_patch
    | Guardian_network_access
    | Guardian_mcp_tool_call
    | Guardian_request_permissions

  let build_item_from_guardian_event ~assessment_id ~target_item_id
      ~plugin_id ~script_path ~status action =
    match action with
    | Guardian_command { command; cwd } ->
        if starts_with ~prefix:sandbox_retry_approval_prefix assessment_id
        then None
        else
          Option.map
            (fun id ->
              command_execution_item ~id ~plugin_id ~script_path
                ~command ~cwd ~process_id:None ~source:"agent"
                ~status
                ~command_actions:[ Action_unknown { command } ]
                ~aggregated_output:None ~exit_code:None
                ~duration_ms:None)
            target_item_id
    | Guardian_execve { program; argv; cwd } ->
        Option.map
          (fun id ->
            let argv =
              match argv with
              | [] -> [ program ]
              | _ :: rest -> program :: rest
            in
            let command = shlex_join argv in
            command_execution_item ~id ~plugin_id ~script_path
              ~command ~cwd ~process_id:None ~source:"agent" ~status
              ~command_actions:[ Action_unknown { command } ]
              ~aggregated_output:None ~exit_code:None
              ~duration_ms:None)
          target_item_id
    | Guardian_write_stdin | Guardian_apply_patch
    | Guardian_network_access | Guardian_mcp_tool_call
    | Guardian_request_permissions ->
        None

  (* guardian_auto_approval_review_notification: InProgress ->
     started, terminal statuses -> completed with
     completed_at_ms defaulting to started_at_ms and
     decision_source defaulting to agent; empty assessment
     turn_id falls back to the event turn id. *)
  type guardian_assessment_status =
    | Assessment_in_progress
    | Assessment_approved
    | Assessment_denied
    | Assessment_timed_out
    | Assessment_aborted

  let guardian_review_status_string = function
    | Assessment_in_progress -> "inProgress"
    | Assessment_approved -> "approved"
    | Assessment_denied -> "denied"
    | Assessment_timed_out -> "timedOut"
    | Assessment_aborted -> "aborted"

  let guardian_review_notification ~thread_id ~event_turn_id
      ~assessment_turn_id ~review_id ~started_at_ms ~completed_at_ms
      ~target_item_id ~decision_source ~risk_level
      ~user_authorization ~rationale ~action_json status =
    let turn_id =
      if assessment_turn_id = "" then event_turn_id
      else assessment_turn_id
    in
    let review =
      J.Object
        [
          ( "status",
            J.String (guardian_review_status_string status) );
          ("riskLevel", J.opt_string risk_level);
          ("userAuthorization", J.opt_string user_authorization);
          ("rationale", J.opt_string rationale);
        ]
    in
    match status with
    | Assessment_in_progress ->
        ( "item/guardianApprovalReview/started",
          J.Object
            [
              ("threadId", J.String thread_id);
              ("turnId", J.String turn_id);
              ("reviewId", J.String review_id);
              ("startedAtMs", J.int started_at_ms);
              ("targetItemId", J.opt_string target_item_id);
              ("review", review);
              ("action", action_json);
            ] )
    | Assessment_approved | Assessment_denied | Assessment_timed_out
    | Assessment_aborted ->
        ( "item/guardianApprovalReview/completed",
          J.Object
            [
              ("threadId", J.String thread_id);
              ("turnId", J.String turn_id);
              ("reviewId", J.String review_id);
              ("startedAtMs", J.int started_at_ms);
              ( "completedAtMs",
                J.int
                  (Option.value completed_at_ms
                     ~default:started_at_ms) );
              ("targetItemId", J.opt_string target_item_id);
              ( "decisionSource",
                J.String
                  (Option.value decision_source ~default:"agent") );
              ("review", review);
              ("action", action_json);
            ] )
end

(* ================================================================= *)
(* 3. live_thread_projection.rs (455)                                *)
(* ================================================================= *)

module Live_projection = struct
  let command_output_char_limit = 20_000
  let truncated_output_prefix = "[output truncated]\n"

  type completed_agent_message_retention = Keep_all | Keep_latest_text

  type item_retention =
    | All of completed_agent_message_retention
    | In_progress_only

  (* Items are ThreadItem JSON objects with id/type plus
     startedAtMs/completedAtMs envelope fields. *)
  type live_turn = {
    thread_id : string;
    event_turn_id : string;
    mutable turn_id : string;
    mutable status : string;
    mutable error : J.t option;
    mutable items : J.t list;
    mutable evictable_agent_message_id : string option;
    mutable evicted_agent_message_ids : string list;
  }

  type t = {
    mutable current_turn : live_turn option;
    mutable retention : item_retention;
  }

  let all_items () =
    { current_turn = None; retention = All Keep_all }

  let in_progress_items_only () =
    { current_turn = None; retention = In_progress_only }

  (* Only applies to all_items projections. *)
  let set_completed_agent_message_retention projection retention =
    match projection.retention with
    | All _ -> projection.retention <- All retention
    | In_progress_only -> ()

  let reset projection = projection.current_turn <- None

  let item_id item = J.string_field "id" item
  let item_type item = J.string_field "type" item

  let item_completed item =
    match J.find "completedAtMs" item with
    | Some J.Null | None -> false
    | Some _ -> true

  let set_field name value = function
    | J.Object fields ->
        J.Object
          ((name, value) :: List.remove_assoc name fields)
    | other -> other

  let append_indexed_text parts index delta =
    (* Malformed provider index guard: >= 1024 dropped, negative
       dropped (usize try_from). *)
    if index < 0 || index >= 1024 then parts
    else
      let parts =
        if List.length parts <= index then
          parts
          @ List.init (index + 1 - List.length parts) (fun _ -> "")
        else parts
      in
      List.mapi
        (fun i part -> if i = index then part ^ delta else part)
        parts

  (* append_capped_command_output: keep the last 20_000 chars
     behind the truncation prefix. *)
  let append_capped_command_output output delta =
    if delta = "" then output
    else
      let output = Option.value output ~default:"" in
      match excess_char_bytes ~limit:command_output_char_limit delta with
      | Some start ->
          Some
            (truncated_output_prefix
            ^ String.sub delta start (String.length delta - start))
      | None ->
          let truncated =
            starts_with ~prefix:truncated_output_prefix output
          in
          let combined = output ^ delta in
          let prefix_len =
            if truncated then String.length truncated_output_prefix
            else 0
          in
          let body =
            String.sub combined prefix_len
              (String.length combined - prefix_len)
          in
          (match
             excess_char_bytes ~limit:command_output_char_limit body
           with
          | Some start ->
              Some
                (truncated_output_prefix
                ^ String.sub body start (String.length body - start))
          | None -> Some combined)

  let upsert_item projection turn item =
    (match item_id item with
    | Some id ->
        turn.evicted_agent_message_ids <-
          List.filter
            (fun evicted -> evicted <> id)
            turn.evicted_agent_message_ids
    | None -> ());
    let existing =
      match item_id item with
      | Some id ->
          find_index_opt (fun existing -> item_id existing = Some id)
            turn.items
      | None -> None
    in
    (if
       projection.retention = All Keep_latest_text
       && item_completed item
       && item_type item = Some "agentMessage"
     then
       let corrected =
         match existing with
         | Some index ->
             let previous = List.nth turn.items index in
             item_completed previous
             && item_type previous = Some "agentMessage"
         | None -> false
       in
       if corrected then
         (if turn.evictable_agent_message_id = item_id item then
            turn.evictable_agent_message_id <- None)
       else
         let previous_id = turn.evictable_agent_message_id in
         turn.evictable_agent_message_id <- item_id item;
         match previous_id with
         | Some previous_id ->
             turn.items <-
               List.map
                 (fun existing ->
                   if
                     item_id existing = Some previous_id
                     && item_type existing = Some "agentMessage"
                     && (J.string_field "text" existing <> Some ""
                        && J.string_field "text" existing <> None
                        || J.find "intelligentUi" existing <> None
                           && J.find "intelligentUi" existing
                              <> Some J.Null)
                   then begin
                     turn.evicted_agent_message_ids <-
                       previous_id :: turn.evicted_agent_message_ids;
                     existing
                     |> set_field "text" (J.String "")
                     |> set_field "intelligentUi" J.Null
                   end
                   else existing)
                 turn.items
         | None -> ());
    match existing with
    | Some index ->
        turn.items <-
          List.mapi
            (fun i existing -> if i = index then item else existing)
            turn.items
    | None -> turn.items <- turn.items @ [ item ]

  let start_turn projection ~thread_id ~turn_id ~event_turn_id
      ~status ~items =
    let keep_completed = projection.retention <> In_progress_only in
    projection.current_turn <-
      Some
        {
          thread_id;
          event_turn_id;
          turn_id;
          status;
          error = None;
          items =
            (if keep_completed then items
             else
               List.filter
                 (fun item -> not (item_completed item))
                 items);
          evictable_agent_message_id = None;
          evicted_agent_message_ids = [];
        }

  let current_turn_id projection =
    Option.map (fun turn -> turn.turn_id) projection.current_turn

  (* Snapshot items_view: InProgressOnly always reports notLoaded. *)
  let current_turn_snapshot projection ~items_view =
    Option.map
      (fun turn ->
        let view =
          if projection.retention <> In_progress_only then items_view
          else "notLoaded"
        in
        J.Object
          [
            ("id", J.String turn.turn_id);
            ("items", J.Array turn.items);
            ("itemsView", J.String view);
            ("status", J.String turn.status);
            ( "error",
              Option.value turn.error ~default:J.Null );
          ])
      projection.current_turn

  let evicted_agent_message_ids projection =
    match projection.current_turn with
    | Some turn -> turn.evicted_agent_message_ids
    | None -> []

  let in_progress_items projection =
    match projection.current_turn with
    | None -> []
    | Some turn ->
        List.filter_map
          (fun item ->
            match
              (J.find "startedAtMs" item, item_completed item)
            with
            | Some (J.Number _ as started), false ->
                Some
                  (J.Object
                     [
                       ("item", item);
                       ("threadId", J.String turn.thread_id);
                       ("turnId", J.String turn.event_turn_id);
                       ("startedAtMs", started);
                     ])
            | _ -> None)
          turn.items

  let in_progress_started_at_ms projection ~turn_id ~item_id =
    match projection.current_turn with
    | Some turn when turn.event_turn_id = turn_id ->
        List.find_map
          (fun item ->
            if
              J.string_field "id" item = Some item_id
              && not (item_completed item)
            then
              match J.find "startedAtMs" item with
              | Some v -> J.as_int v
              | None -> None
            else None)
          turn.items
    | _ -> None

  let has_in_progress_item projection ~turn_id ~item_id =
    in_progress_started_at_ms projection ~turn_id ~item_id <> None

  (* release_saved_mcp_results: drop completed MCP results the
     active turn can recover in full by ID (equal saved result). *)
  let release_saved_mcp_results projection entries =
    match projection.current_turn with
    | None -> ()
    | Some turn ->
        List.iter
          (fun (entry_turn_id, entry_item) ->
            if
              entry_turn_id = turn.turn_id
              && item_type entry_item = Some "mcpToolCall"
              && J.string_field "status" entry_item = Some "completed"
            then
              match
                (item_id entry_item, J.find "result" entry_item)
              with
              | Some id, Some saved when saved <> J.Null ->
                  turn.items <-
                    List.map
                      (fun item ->
                        if
                          item_id item = Some id
                          && item_type item = Some "mcpToolCall"
                          && J.string_field "status" item
                             = Some "completed"
                          && J.find "result" item = Some saved
                        then set_field "result" J.Null item
                        else item)
                      turn.items
              | _ -> ())
          entries

  let update_item projection ~turn_id ~item_id update =
    match projection.current_turn with
    | Some turn when turn.event_turn_id = turn_id ->
        turn.items <-
          List.map
            (fun item ->
              if J.string_field "id" item = Some item_id then
                update item
              else item)
            turn.items
    | _ -> ()

  (* observe: one canonical notification (wire method + params)
     applied before it is sent to clients. *)
  let observe projection ~method_ params =
    let turn_id = J.string_field "turnId" params in
    let item_id_param = J.string_field "itemId" params in
    let delta =
      Option.value (J.string_field "delta" params) ~default:""
    in
    match method_ with
    | "turn/started" ->
        let turn =
          Option.value (J.find "turn" params) ~default:J.Null
        in
        let id =
          Option.value (J.string_field "id" turn) ~default:""
        in
        start_turn projection
          ~thread_id:
            (Option.value (J.string_field "threadId" params)
               ~default:"")
          ~turn_id:id ~event_turn_id:id
          ~status:
            (Option.value (J.string_field "status" turn)
               ~default:"inProgress")
          ~items:
            (match J.find "items" turn with
            | Some (J.Array items) -> items
            | _ -> [])
    | "turn/completed" ->
        let turn =
          Option.value (J.find "turn" params) ~default:J.Null
        in
        (match projection.current_turn with
        | Some current
          when Some current.event_turn_id
               = J.string_field "id" turn ->
            reset projection
        | _ -> ())
    | "item/started" | "item/completed" -> (
        match (turn_id, J.find "item" params) with
        | Some turn_id, Some item -> (
            match projection.current_turn with
            | Some turn when turn.event_turn_id = turn_id ->
                if
                  method_ = "item/completed"
                  && projection.retention = In_progress_only
                then
                  turn.items <-
                    List.filter
                      (fun existing ->
                        item_id existing <> item_id item)
                      turn.items
                else upsert_item projection turn item
            | _ -> ())
        | _ -> ())
    | "item/agentMessage/delta" | "item/plan/delta" -> (
        match (turn_id, item_id_param) with
        | Some turn_id, Some item_id ->
            update_item projection ~turn_id ~item_id (fun item ->
                let expected =
                  if method_ = "item/agentMessage/delta" then
                    "agentMessage"
                  else "plan"
                in
                if item_type item = Some expected then
                  set_field "text"
                    (J.String
                       (Option.value
                          (J.string_field "text" item)
                          ~default:""
                       ^ delta))
                    item
                else item)
        | _ -> ())
    | "item/reasoning/summaryTextDelta"
    | "item/reasoning/summaryPartAdded"
    | "item/reasoning/textDelta" -> (
        match (turn_id, item_id_param) with
        | Some turn_id, Some item_id ->
            let field, index_field, text =
              if method_ = "item/reasoning/textDelta" then
                ("content", "contentIndex", delta)
              else if method_ = "item/reasoning/summaryPartAdded"
              then ("summary", "summaryIndex", "")
              else ("summary", "summaryIndex", delta)
            in
            update_item projection ~turn_id ~item_id (fun item ->
                if item_type item = Some "reasoning" then
                  let parts =
                    match J.find field item with
                    | Some value ->
                        Option.value (json_string_list value)
                          ~default:[]
                    | None -> []
                  in
                  let index =
                    Option.value
                      (opt_int_field index_field params)
                      ~default:0
                  in
                  set_field field
                    (J.Array
                       (List.map
                          (fun part -> J.String part)
                          (append_indexed_text parts index text)))
                    item
                else item)
        | _ -> ())
    | "item/commandExecution/outputDelta" -> (
        match (turn_id, item_id_param) with
        | Some turn_id, Some item_id ->
            update_item projection ~turn_id ~item_id (fun item ->
                if item_type item = Some "commandExecution" then
                  set_field "aggregatedOutput"
                    (J.opt_string
                       (append_capped_command_output
                          (J.string_field "aggregatedOutput" item)
                          delta))
                    item
                else item)
        | _ -> ())
    | "item/fileChange/patchUpdated" -> (
        match (turn_id, item_id_param, J.find "changes" params) with
        | Some turn_id, Some item_id, Some changes ->
            update_item projection ~turn_id ~item_id (fun item ->
                if item_type item = Some "fileChange" then
                  set_field "changes" changes item
                else item)
        | _ -> ())
    | "error" ->
        if J.bool_field "willRetry" params <> Some true then
          (match (projection.current_turn, turn_id) with
          | Some turn, Some turn_id
            when turn.event_turn_id = turn_id ->
              turn.status <- "failed";
              turn.error <- J.find "error" params
          | _ -> ())
    | _ -> ()
end

(* ================================================================= *)
(* 4. thread_history.rs (1974)                                       *)
(* ================================================================= *)

module Thread_history = struct
  let turn_item_index_threshold = 32

  (* TurnItemIndex: lazy index at >= 32 items, duplicate IDs
     resolve to first occurrence, removal invalidates. *)
  type turn_item_index = {
    mutable positions : (string, int) Hashtbl.t option;
  }

  let make_item_index () = { positions = None }

  let item_id_of item =
    Option.value (J.string_field "id" item) ~default:""

  let index_lookup index items id =
    match index.positions with
    | Some positions -> Hashtbl.find_opt positions id
    | None ->
        find_index_opt (fun item -> item_id_of item = id) items

  let index_position index items id =
    (if index.positions = None
        && List.length items >= turn_item_index_threshold
     then
       let positions = Hashtbl.create (List.length items) in
       List.iteri
         (fun i item ->
           let key = item_id_of item in
           if not (Hashtbl.mem positions key) then
             Hashtbl.replace positions key i)
         items;
       index.positions <- Some positions);
    index_lookup index items id

  let index_push index items item =
    (match index.positions with
    | Some positions ->
        let key = item_id_of item in
        if not (Hashtbl.mem positions key) then
          Hashtbl.replace positions key (List.length items)
    | None -> ());
    items @ [ item ]

  let index_remove index items id =
    let kept =
      List.filter (fun item -> item_id_of item <> id) items
    in
    if List.length kept <> List.length items then
      index.positions <- None;
    kept

  let index_upsert index items item =
    match index_position index items (item_id_of item) with
    | Some position ->
        List.mapi
          (fun i existing -> if i = position then item else existing)
          items
    | None -> index_push index items item

  (* ItemTimes: legacy zero timestamps are untimed (never 1970). *)
  type item_times = {
    started_at_ms : int option;
    completed_at_ms : int option;
  }

  let legacy_start started_at_ms =
    {
      started_at_ms =
        (if started_at_ms <> 0 then Some started_at_ms else None);
      completed_at_ms = None;
    }

  let legacy_completion completed_at_ms =
    {
      started_at_ms = None;
      completed_at_ms =
        (if completed_at_ms <> 0 then Some completed_at_ms else None);
    }

  type turn_metadata = {
    turn_id : string;
    root_turn_id : string option;
    client_turn_id : string option;
    status : string;
    error : J.t option;
    started_at : int option;
    completed_at : int option;
    duration_ms : int option;
  }

  type item_change = { change_turn_id : string; item : J.t }

  type change_set = {
    changed_items : item_change list;
    changed_turns : turn_metadata list;
    removed_turn_ids : string list;
  }

  let empty_change_set =
    { changed_items = []; changed_turns = []; removed_turn_ids = [] }

  let change_set_is_empty set =
    set.changed_items = [] && set.changed_turns = []
    && set.removed_turn_ids = []

  (* Change accumulator: first-change order, latest snapshot wins,
     rollback drops accumulated changes for removed turns. *)
  type change_accumulator = {
    mutable acc_items : item_change option list;
    mutable acc_turns : turn_metadata option list;
    mutable acc_removed : string list;
  }

  let make_accumulator () =
    { acc_items = []; acc_turns = []; acc_removed = [] }

  let accumulator_push_item acc change =
    let key = (change.change_turn_id, item_id_of change.item) in
    if
      List.exists
        (function
          | Some existing ->
              (existing.change_turn_id, item_id_of existing.item)
              = key
          | None -> false)
        acc.acc_items
    then
      acc.acc_items <-
        List.map
          (function
            | Some existing
              when (existing.change_turn_id, item_id_of existing.item)
                   = key ->
                Some change
            | other -> other)
          acc.acc_items
    else acc.acc_items <- acc.acc_items @ [ Some change ]

  let accumulator_push_turn acc change =
    if
      List.exists
        (function
          | Some existing -> existing.turn_id = change.turn_id
          | None -> false)
        acc.acc_turns
    then
      acc.acc_turns <-
        List.map
          (function
            | Some existing when existing.turn_id = change.turn_id ->
                Some change
            | other -> other)
          acc.acc_turns
    else acc.acc_turns <- acc.acc_turns @ [ Some change ]

  let accumulator_push_removed acc turn_id =
    if not (List.mem turn_id acc.acc_removed) then
      acc.acc_removed <- acc.acc_removed @ [ turn_id ];
    acc.acc_turns <-
      List.map
        (function
          | Some existing when existing.turn_id = turn_id -> None
          | other -> other)
        acc.acc_turns;
    acc.acc_items <-
      List.map
        (function
          | Some existing when existing.change_turn_id = turn_id ->
              None
          | other -> other)
        acc.acc_items

  let accumulator_push acc changes =
    List.iter (accumulator_push_removed acc) changes.removed_turn_ids;
    List.iter (accumulator_push_item acc) changes.changed_items;
    List.iter (accumulator_push_turn acc) changes.changed_turns

  let accumulator_finish acc =
    {
      changed_items = List.filter_map (fun x -> x) acc.acc_items;
      changed_turns = List.filter_map (fun x -> x) acc.acc_turns;
      removed_turn_ids = acc.acc_removed;
    }

  type pending_turn = {
    mutable id : string;
    mutable has_generated_id : bool;
    mutable root_turn_id : string option;
    mutable client_turn_id : string option;
    mutable items : J.t list;
    item_index : turn_item_index;
    mutable item_times : (string * item_times) list;
    mutable error : J.t option;
    mutable status : string;
    mutable started_at : int option;
    mutable completed_at : int option;
    mutable duration_ms : int option;
    mutable opened_explicitly : bool;
    mutable saw_compaction : bool;
    rollout_start_index : int;
  }

  let metadata_of_pending turn =
    {
      turn_id = turn.id;
      root_turn_id = turn.root_turn_id;
      client_turn_id = turn.client_turn_id;
      status = turn.status;
      error = turn.error;
      started_at = turn.started_at;
      completed_at = turn.completed_at;
      duration_ms = turn.duration_ms;
    }

  (* Metadata -> wire Turn: items not loaded. *)
  let turn_json_of_metadata meta =
    J.Object
      [
        ("id", J.String meta.turn_id);
        ("clientTurnId", J.opt_string meta.client_turn_id);
        ("rootTurnId", J.opt_string meta.root_turn_id);
        ("items", J.Array []);
        ("itemsView", J.String "notLoaded");
        ("status", J.String meta.status);
        ("error", Option.value meta.error ~default:J.Null);
        ( "startedAt",
          match meta.started_at with
          | Some n -> J.int n
          | None -> J.Null );
        ( "completedAt",
          match meta.completed_at with
          | Some n -> J.int n
          | None -> J.Null );
        ( "durationMs",
          match meta.duration_ms with
          | Some n -> J.int n
          | None -> J.Null );
      ]

  let history_items_with_times items times =
    List.map
      (fun item ->
        let recorded = List.assoc_opt (item_id_of item) times in
        let set name value json =
          match json with
          | J.Object fields ->
              J.Object ((name, value) :: List.remove_assoc name fields)
          | other -> other
        in
        item
        |> set "startedAtMs"
             (match recorded with
             | Some { started_at_ms = Some n; _ } -> J.int n
             | _ -> J.Null)
        |> set "completedAtMs"
             (match recorded with
             | Some { completed_at_ms = Some n; _ } -> J.int n
             | _ -> J.Null))
      items

  let turn_json_of_pending turn =
    J.Object
      [
        ("id", J.String turn.id);
        ("clientTurnId", J.opt_string turn.client_turn_id);
        ("rootTurnId", J.opt_string turn.root_turn_id);
        ( "items",
          J.Array
            (history_items_with_times turn.items turn.item_times) );
        ("itemsView", J.String "full");
        ("status", J.String turn.status);
        ("error", Option.value turn.error ~default:J.Null);
        ( "startedAt",
          match turn.started_at with
          | Some n -> J.int n
          | None -> J.Null );
        ( "completedAt",
          match turn.completed_at with
          | Some n -> J.int n
          | None -> J.Null );
        ( "durationMs",
          match turn.duration_ms with
          | Some n -> J.int n
          | None -> J.Null );
      ]

  type builder = {
    mutable turns : pending_turn list;
    mutable current_turn : pending_turn option;
    mutable next_item_index : int;
    mutable current_rollout_index : int;
    mutable next_rollout_index : int;
    mutable active_change_set : change_set option;
  }

  let make_builder () =
    {
      turns = [];
      current_turn = None;
      next_item_index = 1;
      current_rollout_index = 0;
      next_rollout_index = 0;
      active_change_set = None;
    }

  let reset_builder builder =
    builder.turns <- [];
    builder.current_turn <- None;
    builder.next_item_index <- 1;
    builder.current_rollout_index <- 0;
    builder.next_rollout_index <- 0;
    builder.active_change_set <- None

  let record_change builder change =
    match builder.active_change_set with
    | Some set ->
        builder.active_change_set <-
          Some
            {
              set with
              changed_items = set.changed_items @ [ change ];
            }
    | None -> ()

  let record_turn_change builder turn =
    match builder.active_change_set with
    | Some set ->
        builder.active_change_set <-
          Some
            {
              set with
              changed_turns =
                set.changed_turns @ [ metadata_of_pending turn ];
            }
    | None -> ()

  let fresh_item_id builder =
    let id = Printf.sprintf "item-%d" builder.next_item_index in
    builder.next_item_index <- builder.next_item_index + 1;
    id

  let new_pending builder ~id ~opened_explicitly =
    {
      id;
      has_generated_id = false;
      root_turn_id = None;
      client_turn_id = None;
      items = [];
      item_index = make_item_index ();
      item_times = [];
      error = None;
      status = "inProgress";
      started_at = None;
      completed_at = None;
      duration_ms = None;
      opened_explicitly;
      saw_compaction = false;
      rollout_start_index = builder.current_rollout_index;
    }

  let ensure_current builder =
    match builder.current_turn with
    | Some turn -> turn
    | None ->
        let turn =
          new_pending builder ~id:(fresh_item_id builder)
            ~opened_explicitly:false
        in
        turn.has_generated_id <- true;
        builder.current_turn <- Some turn;
        turn

  (* A finished turn is kept when it has items, was opened
     explicitly, or saw compaction; empty implicit turns drop. *)
  let finish_current_turn builder =
    match builder.current_turn with
    | None -> ()
    | Some turn ->
        builder.current_turn <- None;
        if
          turn.items <> [] || turn.opened_explicitly
          || turn.saw_compaction
        then builder.turns <- builder.turns @ [ turn ]

  let finish builder =
    finish_current_turn builder;
    List.map turn_json_of_pending builder.turns

  let active_turn_metadata_snapshot builder =
    match builder.current_turn with
    | Some turn -> Some (metadata_of_pending turn)
    | None -> (
        match List.rev builder.turns with
        | last :: _ -> Some (metadata_of_pending last)
        | [] -> None)

  let active_turn_id builder =
    Option.map (fun meta -> meta.turn_id)
      (active_turn_metadata_snapshot builder)

  let record_item_times turn item_id times =
    if times.started_at_ms <> None || times.completed_at_ms <> None
    then
      let existing =
        Option.value (List.assoc_opt item_id turn.item_times)
          ~default:{ started_at_ms = None; completed_at_ms = None }
      in
      let merged =
        {
          started_at_ms =
            (match existing.started_at_ms with
            | Some _ as value -> value
            | None -> times.started_at_ms);
          completed_at_ms =
            (match existing.completed_at_ms with
            | Some _ as value -> value
            | None -> times.completed_at_ms);
        }
      in
      turn.item_times <-
        (item_id, merged)
        :: List.remove_assoc item_id turn.item_times

  let upsert_history_item builder turn item times =
    record_item_times turn (item_id_of item) times;
    turn.items <- index_upsert turn.item_index turn.items item;
    record_change builder { change_turn_id = turn.id; item }

  (* Event handling: EventMsg type tag -> history projection.
     Hook/token-count events are ignored; rollback truncates. *)
  let handle_event builder event =
    let event_type = J.string_field "type" event in
    match event_type with
    | Some "turn_started" ->
        finish_current_turn builder;
        let turn_id =
          Option.value (J.string_field "turn_id" event)
            ~default:(fresh_item_id builder)
        in
        let turn =
          new_pending builder ~id:turn_id ~opened_explicitly:true
        in
        turn.started_at <- opt_int_field "started_at" event;
        turn.root_turn_id <- J.string_field "root_turn_id" event;
        turn.client_turn_id <-
          J.string_field "client_turn_id" event;
        builder.current_turn <- Some turn;
        record_turn_change builder turn
    | Some "turn_complete" ->
        let turn = ensure_current builder in
        turn.status <- "completed";
        turn.completed_at <- opt_int_field "completed_at" event;
        turn.duration_ms <- opt_int_field "duration_ms" event;
        turn.error <- J.find "error" event;
        (match J.string_field "turn_id" event with
        | Some turn_id when turn.has_generated_id ->
            turn.id <- turn_id;
            turn.has_generated_id <- false
        | _ -> ());
        record_turn_change builder turn;
        finish_current_turn builder
    | Some "turn_aborted" ->
        let turn = ensure_current builder in
        turn.status <- "interrupted";
        turn.completed_at <- opt_int_field "completed_at" event;
        turn.duration_ms <- opt_int_field "duration_ms" event;
        record_turn_change builder turn;
        finish_current_turn builder
    | Some "error" ->
        let turn = ensure_current builder in
        turn.status <- "failed";
        turn.error <- J.find "error" event;
        record_turn_change builder turn
    | Some "thread_rolled_back" ->
        let num_turns =
          Option.value (opt_int_field "num_turns" event) ~default:0
        in
        finish_current_turn builder;
        let keep = max 0 (List.length builder.turns - num_turns) in
        let removed =
          List.filteri (fun i _ -> i >= keep) builder.turns
        in
        builder.turns <-
          List.filteri (fun i _ -> i < keep) builder.turns;
        (match builder.active_change_set with
        | Some set ->
            builder.active_change_set <-
              Some
                {
                  set with
                  removed_turn_ids =
                    set.removed_turn_ids
                    @ List.map (fun turn -> turn.id) removed;
                }
        | None -> ())
    | Some "context_compacted" ->
        let turn = ensure_current builder in
        turn.saw_compaction <- true;
        upsert_history_item builder turn
          (J.Object
             [
               ("type", J.String "contextCompaction");
               ("id", J.String (fresh_item_id builder));
             ])
          { started_at_ms = None; completed_at_ms = None }
    | Some "user_message" ->
        let turn = ensure_current builder in
        upsert_history_item builder turn
          (J.Object
             [
               ("type", J.String "userMessage");
               ( "id",
                 J.String
                   (Option.value (J.string_field "id" event)
                      ~default:(fresh_item_id builder)) );
               ( "content",
                 Option.value (J.find "content" event)
                   ~default:(J.Array []) );
             ])
          { started_at_ms = None; completed_at_ms = None }
    | Some "agent_message" ->
        let turn = ensure_current builder in
        upsert_history_item builder turn
          (J.Object
             [
               ("type", J.String "agentMessage");
               ( "id",
                 J.String
                   (Option.value (J.string_field "id" event)
                      ~default:(fresh_item_id builder)) );
               ( "text",
                 J.String
                   (Option.value (J.string_field "message" event)
                      ~default:"") );
             ])
          { started_at_ms = None; completed_at_ms = None }
    | Some ("item_started" | "item_completed") -> (
        match J.find "item" event with
        | Some item ->
            let turn = ensure_current builder in
            let times =
              if event_type = Some "item_started" then
                legacy_start
                  (Option.value
                     (opt_int_field "started_at_ms" event)
                     ~default:0)
              else
                legacy_completion
                  (Option.value
                     (opt_int_field "completed_at_ms" event)
                     ~default:0)
            in
            upsert_history_item builder turn item times
        | None -> ())
    | Some
        ( "exec_command_begin" | "exec_command_end"
        | "patch_apply_begin" | "patch_apply_end"
        | "mcp_tool_call_begin" | "mcp_tool_call_end"
        | "web_search_begin" | "web_search_end"
        | "image_generation_begin" | "image_generation_end"
        | "dynamic_tool_call_request" | "dynamic_tool_call_response"
        | "view_image_tool_call" | "agent_reasoning"
        | "agent_reasoning_raw_content" | "guardian_assessment"
        | "apply_patch_approval_request" | "entered_review_mode"
        | "exited_review_mode" | "sub_agent_activity"
        | "collab_agent_spawn_begin" | "collab_agent_spawn_end"
        | "collab_agent_interaction_begin"
        | "collab_agent_interaction_end" | "collab_waiting_begin"
        | "collab_waiting_end" | "collab_close_begin"
        | "collab_close_end" | "collab_resume_begin"
        | "collab_resume_end" ) ->
        (* Compatibility events project through item_builders in
           the full transcription; the item payload, when the
           event carries one, upserts verbatim. *)
        (match J.find "item" event with
        | Some item ->
            let turn = ensure_current builder in
            upsert_history_item builder turn item
              { started_at_ms = None; completed_at_ms = None }
        | None -> ())
    | Some ("hook_started" | "hook_completed" | "token_count") -> ()
    | _ -> ()

  (* RolloutItem handling: event_msg/compacted/response_item
     project; the other ten classes are history-invisible. *)
  let handle_rollout_item builder ~tag payload =
    builder.current_rollout_index <- builder.next_rollout_index;
    builder.next_rollout_index <- builder.next_rollout_index + 1;
    match tag with
    | "event_msg" -> handle_event builder payload
    | "compacted" ->
        let turn = ensure_current builder in
        turn.saw_compaction <- true
    | "response_item" ->
        let turn = ensure_current builder in
        upsert_history_item builder turn payload
          { started_at_ms = None; completed_at_ms = None }
    | "inter_agent_communication"
    | "inter_agent_communication_metadata" | "turn_context"
    | "token_usage_record" | "world_state" | "realtime_item"
    | "retained_context" | "security_risk_score"
    | "dynamic_tools_updated" | "session_meta" ->
        ()
    | _ -> ()

  let handle_rollout_items_with_changes builder items =
    let acc = make_accumulator () in
    List.iter
      (fun (tag, payload) ->
        builder.active_change_set <- Some empty_change_set;
        handle_rollout_item builder ~tag payload;
        (match builder.active_change_set with
        | Some set -> accumulator_push acc set
        | None -> ());
        builder.active_change_set <- None)
      items;
    accumulator_finish acc

  (* build_turns_from_rollout_items *)
  let build_turns_from_rollout_items items =
    let builder = make_builder () in
    List.iter
      (fun (tag, payload) -> handle_rollout_item builder ~tag payload)
      items;
    finish builder

  (* convert_dynamic_tool_content_items *)
  let convert_dynamic_tool_content_items items =
    List.map
      (fun item ->
        match J.string_field "type" item with
        | Some "input_text" ->
            J.Object
              [
                ("type", J.String "inputText");
                ( "text",
                  J.String
                    (Option.value (J.string_field "text" item)
                       ~default:"") );
              ]
        | Some "input_image" ->
            J.Object
              [
                ("type", J.String "inputImage");
                ( "imageUrl",
                  J.String
                    (Option.value
                       (J.string_field "image_url" item)
                       ~default:"") );
              ]
        | Some "input_audio" ->
            J.Object
              [
                ("type", J.String "inputAudio");
                ( "audioUrl",
                  J.String
                    (Option.value
                       (J.string_field "audio_url" item)
                       ~default:"") );
              ]
        | _ -> item)
      items
end

(* ================================================================= *)
(* 5. export.rs (3142)                                               *)
(* ================================================================= *)

module Export = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
  let ignored_definitions = [ "Option<()>" ]
  let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

  let experimental_client_method_dependency_types =
    [
      "AwsCredentialType";
      "BedrockAwsProfile";
      "BedrockEnvironmentCredential";
      "EnvironmentShellInfo";
      "EnvironmentStatusKind";
      "FeedbackModelRequestShare";
      "GuardianAssessmentOutcome";
      "GuardianRootEvidenceMessage";
      "GuardianRootEvidence";
      "RemoteControlClient";
      "RemoteControlClientsListOrder";
      "ThreadBackgroundTerminal";
      "ThreadGuardianAssessment";
      "ThreadSearchOccurrence";
      "ThreadSearchTextRange";
      "TurnSettingsUpdateStatus";
      "UserVerificationBiometricType";
      "UserVerificationProof";
      "UserVerificationCancellationReason";
      "UserVerificationErrorDetails";
      "UserVerificationFailureReason";
      "UserVerificationInvalidRequestReason";
      "UserVerificationRpcError";
      "UserVerificationUnavailableReason";
    ]

  let special_definitions =
    [
      "ClientNotification";
      "ClientRequest";
      "ServerNotification";
      "ServerRequest";
    ]

  let flat_v2_shared_definitions =
    [ "ClientRequest"; "ServerNotification" ]

  let v1_client_request_methods =
    [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

  let excluded_server_notification_methods_for_json =
    [ "rawResponseItem/completed"; "rawResponse/completed" ]

  type generated_schema = {
    namespace : string option;
    logical_name : string;
    value : J.t;
    in_v1_dir : bool;
  }

  type generate_ts_options = {
    generate_indices : bool;
    ensure_headers : bool;
    run_prettier : bool;
    experimental_api : bool;
  }

  let default_ts_options =
    {
      generate_indices = true;
      ensure_headers = true;
      run_prettier = true;
      experimental_api = false;
    }

  (* Envelope emitters, in generate_json_with_experimental order. *)
  let json_envelope_schemas =
    [
      "RequestId";
      "JSONRPCMessage";
      "JSONRPCRequest";
      "JSONRPCNotification";
      "JSONRPCResponse";
      "JSONRPCError";
      "JSONRPCErrorError";
      "ClientRequest";
      "ServerRequest";
      "ClientNotification";
      "ServerNotification";
    ]

  let bundle_file_name = "codex_app_server_protocol.schemas.json"

  let flat_v2_bundle_file_name =
    "codex_app_server_protocol.v2.schemas.json"

  let internal_schema_name = "RolloutLine"

  (* trim_trailing_line_whitespace *)
  let trim_trailing_line_whitespace content =
    content
    |> split_on_char '\n'
    |> List.map (fun line ->
           let len = ref (String.length line) in
           while
             !len > 0
             && (line.[!len - 1] = ' ' || line.[!len - 1] = '\t'
                || line.[!len - 1] = '\r')
           do
             decr len
           done;
           String.sub line 0 !len)
    |> String.concat "\n"

  let prepend_header_if_missing content =
    if starts_with ~prefix:generated_ts_header content then content
    else generated_ts_header ^ content

  (* generate_index_ts_tree: index.ts re-exports every sibling
     .ts file (except itself), sorted. *)
  let generate_index_ts file_names =
    file_names
    |> List.filter (fun name ->
           ends_with ~suffix:".ts" name && name <> "index.ts")
    |> List.sort String.compare
    |> List.map (fun name ->
           let base =
             String.sub name 0 (String.length name - 3)
           in
           Printf.sprintf "export * from \"./%s\";" base)
    |> String.concat "\n"
    |> fun body -> if body = "" then body else body ^ "\n"

  let is_namespace_map = function
    | J.Object fields ->
        (not
           (List.exists
              (fun (key, _) -> starts_with ~prefix:"$" key)
              fields))
        && not
             (List.exists
                (fun (key, _) ->
                  List.mem key
                    [ "type"; "properties"; "anyOf"; "oneOf"; "allOf" ])
                fields)
    | _ -> false

  let definition_matches_type def_name type_name =
    def_name = type_name
    || ends_with ~suffix:("::" ^ type_name) def_name

  (* remove_property_from_schema: drop the property and its
     required entry, recursing into nested schemas. *)
  let rec remove_property_from_schema schema field_name =
    match schema with
    | J.Object fields ->
        J.Object
          (List.map
             (fun (key, value) ->
               match (key, value) with
               | "properties", J.Object properties ->
                   ( key,
                     J.Object
                       (List.filter_map
                          (fun (name, inner) ->
                            if name = field_name then None
                            else
                              Some
                                ( name,
                                  remove_property_from_schema inner
                                    field_name ))
                          properties) )
               | "required", J.Array required ->
                   ( key,
                     J.Array
                       (List.filter
                          (function
                            | J.String name -> name <> field_name
                            | _ -> true)
                          required) )
               | _ ->
                   (key, remove_property_from_schema value field_name))
             fields)
    | J.Array items ->
        J.Array
          (List.map
             (fun item ->
               remove_property_from_schema item field_name)
             items)
    | other -> other

  (* is_experimental_method_variant: a oneOf/anyOf arm whose
     method property const/enum names an experimental method. *)
  let variant_method schema =
    let method_schema =
      match J.find "properties" schema with
      | Some properties -> J.find "method" properties
      | None -> None
    in
    match method_schema with
    | Some method_schema -> (
        match J.string_field "const" method_schema with
        | Some method_ -> Some method_
        | None -> (
            match J.find "enum" method_schema with
            | Some (J.Array [ J.String method_ ]) -> Some method_
            | _ -> None))
    | None -> None

  let rec prune_experimental_methods schema experimental_methods =
    match schema with
    | J.Object fields ->
        J.Object
          (List.map
             (fun (key, value) ->
               match (key, value) with
               | ("oneOf" | "anyOf"), J.Array items ->
                   ( key,
                     J.Array
                       (items
                       |> List.filter (fun item ->
                              match variant_method item with
                              | Some method_ ->
                                  not
                                    (List.mem method_
                                       experimental_methods)
                              | None -> true)
                       |> List.map (fun item ->
                              prune_experimental_methods item
                                experimental_methods)) )
               | _ ->
                   ( key,
                     prune_experimental_methods value
                       experimental_methods ))
             fields)
    | J.Array items ->
        J.Array
          (List.map
             (fun item ->
               prune_experimental_methods item experimental_methods)
             items)
    | other -> other

  (* collect_experimental_type_names: entries are
     "TypeName" or "TypeName.field" shapes; the type part is
     collected. *)
  let collect_experimental_type_names entries =
    entries
    |> List.map (fun entry ->
           match String.index_opt entry '.' with
           | Some i -> String.sub entry 0 i
           | None -> entry)
    |> List.sort_uniq String.compare

  (* rewrite_ref_prefix / ensure_no_ref_prefix / first_ref *)
  let rec rewrite_ref_prefix schema ~prefix ~replacement =
    match schema with
    | J.Object fields ->
        J.Object
          (List.map
             (fun (key, value) ->
               match (key, value) with
               | "$ref", J.String ref_
                 when starts_with ~prefix ref_ ->
                   ( key,
                     J.String
                       (replacement
                       ^ String.sub ref_ (String.length prefix)
                           (String.length ref_
                           - String.length prefix)) )
               | _ ->
                   ( key,
                     rewrite_ref_prefix value ~prefix ~replacement
                   ))
             fields)
    | J.Array items ->
        J.Array
          (List.map
             (fun item ->
               rewrite_ref_prefix item ~prefix ~replacement)
             items)
    | other -> other

  let rec first_ref_with_prefix schema prefix =
    match schema with
    | J.Object fields ->
        List.find_map
          (fun (key, value) ->
            match (key, value) with
            | "$ref", J.String ref_
              when starts_with ~prefix ref_ ->
                Some ref_
            | _ -> first_ref_with_prefix value prefix)
          fields
    | J.Array items ->
        List.find_map
          (fun item -> first_ref_with_prefix item prefix)
          items
    | _ -> None

  let ensure_no_ref_prefix schema ~prefix ~label =
    match first_ref_with_prefix schema prefix with
    | Some ref_ ->
        Error
          (Printf.sprintf "%s still references %s" label ref_)
    | None -> Ok ()

  (* collect_non_v2_refs: $ref targets outside #/definitions/v2:: *)
  let collect_refs schema =
    let rec go acc = function
      | J.Object fields ->
          List.fold_left
            (fun acc (key, value) ->
              match (key, value) with
              | "$ref", J.String ref_ -> ref_ :: acc
              | _ -> go acc value)
            acc fields
      | J.Array items -> List.fold_left go acc items
      | _ -> acc
    in
    go [] schema |> List.sort_uniq String.compare

  (* keep_enum_open_ended: string enums gain the open-ended
     marker upstream adds so new variants do not break clients. *)
  let keep_enum_open_ended schema =
    match schema with
    | J.Object fields
      when List.mem_assoc "enum" fields
           && J.string_field "type" schema = Some "string" ->
        let enum_values =
          match List.assoc_opt "enum" fields with
          | Some (J.Array values) -> values
          | _ -> []
        in
        J.Object
          (("anyOf",
            J.Array
              [
                J.Object [ ("enum", J.Array enum_values) ];
                J.Object [ ("type", J.String "string") ];
              ])
          :: List.remove_assoc "enum" fields)
    | other -> other

  (* add_server_notification_emitted_at_to_json_schema *)
  let add_emitted_at schema =
    match J.find "properties" schema with
    | Some (J.Object properties) -> (
        match schema with
        | J.Object fields ->
            Ok
              (J.Object
                 (List.map
                    (fun (key, value) ->
                      if key = "properties" then
                        ( key,
                          J.Object
                            (properties
                            @ [
                                ( "emittedAtMs",
                                  J.Object
                                    [
                                      ("type", J.String "integer");
                                      ( "format",
                                        J.String "int64" );
                                    ] );
                              ]) )
                      else (key, value))
                    fields))
        | other -> Ok other)
    | _ -> Error "ServerNotification schema has no properties"

  (* strip_method_variants_from_json_schema *)
  let strip_method_variants schema methods_to_remove =
    prune_experimental_methods schema methods_to_remove

  (* split_top_level / split_top_level_multi: split on delimiters
     at brace/paren/bracket depth 0, respecting string literals. *)
  let split_top_level_multi input delimiters =
    let parts = ref [] and current = Buffer.create 64 in
    let depth = ref 0 and in_string = ref false in
    let escaped = ref false in
    String.iter
      (fun c ->
        if !in_string then begin
          Buffer.add_char current c;
          if !escaped then escaped := false
          else if c = '\\' then escaped := true
          else if c = '"' then in_string := false
        end
        else
          match c with
          | '"' ->
              in_string := true;
              Buffer.add_char current c
          | '{' | '(' | '[' | '<' ->
              incr depth;
              Buffer.add_char current c
          | '}' | ')' | ']' | '>' ->
              decr depth;
              Buffer.add_char current c
          | c when !depth = 0 && List.mem c delimiters ->
              parts := Buffer.contents current :: !parts;
              Buffer.clear current
          | c -> Buffer.add_char current c)
      input;
    parts := Buffer.contents current :: !parts;
    List.rev !parts

  let split_top_level input delimiter =
    split_top_level_multi input [ delimiter ]

  let is_ident_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '$'

  (* parse_imported_type_name: `import type { Name } from "...";`
     single-name imports only. *)
  let parse_imported_type_name line =
    let line = trim line in
    if not (starts_with ~prefix:"import" line) then None
    else
      match (String.index_opt line '{', String.index_opt line '}') with
      | Some open_, Some close when close > open_ ->
          let name =
            trim
              (String.sub line (open_ + 1) (close - open_ - 1))
          in
          if
            name = "" || contains_sub name ","
            || contains_sub name " as "
          then None
          else Some name
      | _ -> None

  (* prune_unused_type_imports *)
  let prune_unused_type_imports content ~type_alias_body =
    let trailing_newline = ends_with ~suffix:"\n" content in
    let kept =
      content |> split_on_char '\n'
      |> List.filter (fun line ->
             match parse_imported_type_name line with
             | Some name -> contains_sub type_alias_body name
             | None -> true)
    in
    let body = String.concat "\n" kept in
    if trailing_newline && not (ends_with ~suffix:"\n" body) then
      body ^ "\n"
    else body

  (* filter_request_ts_contents: drop union arms naming
     experimental methods from a generated request type alias. *)
  let extract_discriminator arm discriminator =
    let needle = discriminator ^ ": \"" in
    let rec search i =
      if i + String.length needle > String.length arm then None
      else if String.sub arm i (String.length needle) = needle then
        let start = i + String.length needle in
        match String.index_from_opt arm start '"' with
        | Some stop -> Some (String.sub arm start (stop - start))
        | None -> None
      else search (i + 1)
    in
    search 0

  let filter_union_arms content ~discriminator ~experimental =
    content
    |> (fun content -> split_top_level content '|')
    |> List.filter (fun arm ->
           match extract_discriminator arm discriminator with
           | Some method_ -> not (List.mem method_ experimental)
           | None -> true)
    |> String.concat "|"

  (* build_schema_bundle shape: {definitions:{...}} with v1
     schemas retained only for the allowlist. *)
  let retain_bundle_schemas schemas =
    List.filter
      (fun schema ->
        (not schema.in_v1_dir)
        || List.mem schema.logical_name json_v1_allowlist)
      schemas

  let prettier_failure_message status =
    Printf.sprintf "Prettier failed with status %s" status

  let prettier_invoke_failure path =
    Printf.sprintf "Failed to invoke Prettier at %s" path

  let ts_header_worker_panicked =
    "TypeScript header worker panicked"
end

(* ================================================================= *)
(* 6. schema_fixtures.rs (467)                                       *)
(* ================================================================= *)

module Schema_fixtures = struct
  type options = { experimental_api : bool }

  let default_options = { experimental_api = false }

  let env_schema_root = "CODEX_APP_SERVER_SCHEMA_ROOT"
  let env_schema_prettier = "CODEX_APP_SERVER_SCHEMA_PRETTIER"
  let env_schema_experimental = "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL"

  (* write_schema_fixtures_from_env validation wording verbatim. *)
  let options_from_env ~root ~experimental =
    match (root, experimental) with
    | None, _ ->
        Error "CODEX_APP_SERVER_SCHEMA_ROOT must be set"
    | Some _, None ->
        Error "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be set"
    | Some _, Some "0" -> Ok { experimental_api = false }
    | Some _, Some "1" -> Ok { experimental_api = true }
    | Some _, Some value ->
        Error
          (Printf.sprintf
             "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be 0 or 1, \
              got %S"
             value)

  let typescript_subdir = "typescript"
  let json_subdir = "json"
  let precomputed_subdir = "precomputed"

  let precomputed_file_name name =
    Printf.sprintf "app-server-exports-%s.json.zst" name

  (* zstd level for precomputed exports (encode_all(.., 19)). *)
  let precomputed_zstd_level = 19

  let schema_array_item_sort_key = function
    | J.Null -> Some "null"
    | J.Bool b -> Some (Printf.sprintf "b:%b" b)
    | J.Number n -> Some ("n:" ^ n)
    | J.String s -> Some ("s:" ^ s)
    | J.Object _ as item -> (
        match J.string_field "$ref" item with
        | Some reference -> Some ("ref:" ^ reference)
        | None -> (
            match J.string_field "title" item with
            | Some title -> Some ("title:" ^ title)
            | None -> None))
    | J.Array _ -> None

  (* canonicalize_json: sort object keys; sort arrays only when
     every element has a stable sort key. *)
  let rec canonicalize_json = function
    | J.Array items ->
        let items = List.map canonicalize_json items in
        let keys = List.map schema_array_item_sort_key items in
        if List.exists (fun key -> key = None) keys then
          J.Array items
        else
          let paired =
            List.map2
              (fun item key ->
                ( Option.value key ~default:"",
                  J.to_string item,
                  item ))
              items keys
          in
          J.Array
            (paired
            |> List.sort (fun (k1, s1, _) (k2, s2, _) ->
                   match String.compare k1 k2 with
                   | 0 -> String.compare s1 s2
                   | other -> other)
            |> List.map (fun (_, _, item) -> item))
    | J.Object fields ->
        J.Object
          (fields
          |> List.map (fun (key, value) ->
                 (key, canonicalize_json value))
          |> List.sort (fun (a, _) (b, _) -> String.compare a b))
    | other -> other

  (* read_file_bytes normalization: .json canonicalized, .ts
     CRLF->LF and generated header stripped. *)
  let normalize_fixture_bytes ~path bytes =
    if ends_with ~suffix:".json" path then
      match J.parse bytes with
      | Ok value -> Ok (J.to_string (canonicalize_json value))
      | Error error ->
          Error
            (Printf.sprintf "failed to parse JSON in %s: %s" path
               error.J.message)
    else if ends_with ~suffix:".ts" path then
      let text =
        bytes
        |> String.split_on_char '\r'
        |> String.concat ""
      in
      let text =
        if starts_with ~prefix:Export.generated_ts_header text then
          String.sub text
            (String.length Export.generated_ts_header)
            (String.length text
            - String.length Export.generated_ts_header)
        else text
      in
      Ok text
    else Ok bytes

  (* collect_export_files_recursive path joining: components
     joined with "/", CRLF normalized to LF. *)
  let export_relative_path components = String.concat "/" components

  let normalize_export_contents contents =
    let buf = Buffer.create (String.length contents) in
    let rec go i =
      if i < String.length contents then
        if
          contents.[i] = '\r'
          && i + 1 < String.length contents
          && contents.[i + 1] = '\n'
        then begin
          Buffer.add_char buf '\n';
          go (i + 2)
        end
        else begin
          Buffer.add_char buf contents.[i];
          go (i + 1)
        end
    in
    go 0;
    Buffer.contents buf

  (* normalize_relative_fixture_path: backslashes become slashes. *)
  let normalize_relative_fixture_path path =
    String.map (fun c -> if c = '\\' then '/' else c) path

  let ensure_empty_dir_error path =
    Printf.sprintf "failed to remove %s" path

  let create_dir_error path = Printf.sprintf "failed to create %s" path

  let read_dir_error path = Printf.sprintf "failed to read dir %s" path

  let read_subtree_context path =
    Printf.sprintf "read schema fixture subtree %s" path

  (* Fixture tree roots for read_schema_fixture_tree. *)
  let fixture_tree_prefixes = [ typescript_subdir; json_subdir ]
end

(* ================================================================= *)
(* 7. config_manager.rs (1230)                                       *)
(* ================================================================= *)

module Config_manager = struct
  (* UserConfigReload: generation advances before a full reload;
     a cancelled reload must be retried even if all threads have
     published (completed=false). *)
  type user_config_reload = {
    mutable generation : int;
    mutable completed : bool;
    mutable guardian_refresh_pending : bool;
  }

  let make_user_config_reload () =
    { generation = 0; completed = false; guardian_refresh_pending = false }

  let begin_reload reload =
    reload.generation <- reload.generation + 1;
    reload.completed <- false;
    reload.generation

  let complete_reload reload = reload.completed <- true

  let reload_needs_retry reload = not reload.completed

  (* EmaCancellationRoots: startup + lifetime tokens.
     revoke_mcp_ema cancels both and resets; revoke_mcp_ema_
     startups cancels only startup (published threads are
     validated individually by the refresh loop). *)
  type ema_cancellation = {
    mutable startup_generation : int;
    mutable lifetime_generation : int;
    mutable startup_cancelled : bool;
    mutable lifetime_cancelled : bool;
  }

  let make_ema_cancellation () =
    {
      startup_generation = 0;
      lifetime_generation = 0;
      startup_cancelled = false;
      lifetime_cancelled = false;
    }

  let revoke_mcp_ema ema =
    ema.startup_cancelled <- true;
    ema.lifetime_cancelled <- true;
    ema.startup_generation <- ema.startup_generation + 1;
    ema.lifetime_generation <- ema.lifetime_generation + 1;
    ema.startup_cancelled <- false;
    ema.lifetime_cancelled <- false

  let revoke_mcp_ema_startups ema =
    ema.startup_cancelled <- true;
    ema.startup_generation <- ema.startup_generation + 1;
    ema.startup_cancelled <- false

  type startup_config = { used_defaults : bool }

  (* ConfigManager state (config values themselves are the config
     track's; this is the manager's own bookkeeping). *)
  type t = {
    codex_home : string;
    mutable cli_overrides : (string * J.t) list;
    mutable runtime_feature_enablement : (string * bool) list;
    user_config_reload : user_config_reload;
    strict_config : bool;
    mutable device_url : string option option;
    mutable has_config_server : bool;
    ema : ema_cancellation;
  }

  let make ~codex_home ~cli_overrides ~strict_config =
    {
      codex_home;
      cli_overrides;
      runtime_feature_enablement = [];
      user_config_reload = make_user_config_reload ();
      strict_config;
      device_url = None;
      has_config_server = false;
      ema = make_ema_cancellation ();
    }

  (* startup_probe: isolate each startup read from the previous
     loader's cached auth error and network policy (fresh cloud
     bundle, same home/overrides/strict). *)
  let startup_probe manager =
    make ~codex_home:manager.codex_home
      ~cli_overrides:manager.cli_overrides
      ~strict_config:manager.strict_config

  let user_config_path manager =
    Filename.concat manager.codex_home "config.toml"

  (* extend_runtime_feature_enablement: changed iff any insert
     differs from the previous value. *)
  let extend_runtime_feature_enablement manager enablement =
    let changed = ref false in
    List.iter
      (fun (name, enabled) ->
        if List.assoc_opt name manager.runtime_feature_enablement
           <> Some enabled
        then changed := true;
        manager.runtime_feature_enablement <-
          (name, enabled)
          :: List.remove_assoc name
               manager.runtime_feature_enablement)
      enablement;
    !changed

  (* update_managed_config_loader: a config-server loader is kept
     across credential-only changes (just revoke EMA); otherwise
     the loader is replaced and EMA revoked either way. *)
  type managed_loader_update =
    | Keep_config_server_loader
    | Replace_loader

  let update_managed_config_loader manager =
    revoke_mcp_ema manager.ema;
    if manager.has_config_server then Keep_config_server_loader
    else Replace_loader

  (* clear_chatgpt_config_loader: only when no config server. *)
  let clear_chatgpt_config_loader manager =
    if manager.has_config_server then `Kept
    else begin
      revoke_mcp_ema manager.ema;
      `Cleared
    end

  let failed_update_loader_warning =
    "failed to update cloud config bundle loader"

  let failed_clear_loader_warning =
    "failed to clear cloud config bundle loader"

  let failed_residency_sync_warning =
    "failed to sync default client residency requirement after \
     auth refresh"

  (* supports_search_mcp: OpenAI provider + default ChatGPT base
     URL (trailing slashes ignored) + web search not disabled +
     no native-only search options + Apps policy enabled for
     connector search_service.web_run. *)
  let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
  let openai_provider_id = "openai"
  let search_mcp_tool_name = "search_service.web_run"
  let search_mcp_tool_title = "web_run"

  let trim_end_slashes s =
    let len = ref (String.length s) in
    while !len > 0 && s.[!len - 1] = '/' do
      decr len
    done;
    String.sub s 0 !len

  let supports_search_mcp ~model_provider_id ~chatgpt_base_url
      ~web_search_mode ~has_user_location ~has_search_context_size
      ~apps_policy_enabled =
    model_provider_id = openai_provider_id
    && trim_end_slashes chatgpt_base_url
       = trim_end_slashes default_chatgpt_base_url
    && web_search_mode <> P.Search_disabled
    && not (has_user_location || has_search_context_size)
    && apps_policy_enabled

  (* validate_provider_selection error shapes:
     ModelProviderPolicyConflict (PermissionDenied),
     requirements check, ModelProviderNotConfigured (NotFound). *)
  type provider_selection_error =
    | Policy_conflict of {
        model_provider : string;
        required_model_provider : string;
      }
    | Not_configured of { model_provider : string }
    | Requirements_rejected of string

  let validate_provider_selection ~required ~requirements_error
      ~configured_providers ~built_in_providers provider =
    match required with
    | Some required when required <> provider ->
        Error
          (Policy_conflict
             {
               model_provider = provider;
               required_model_provider = required;
             })
    | _ -> (
        match requirements_error with
        | Some message -> Error (Requirements_rejected message)
        | None ->
            if
              List.mem provider configured_providers
              || List.mem provider built_in_providers
            then Ok ()
            else
              Error (Not_configured { model_provider = provider }))

  (* load_for_resume provider rule: saved provider wins for
     loading; both saved and requested are validated; changing
     provider on resume is InvalidInput with verbatim wording. *)
  let resume_provider_check ~saved ~requested ~config_provider =
    let requested_provider =
      match requested with
      | Some _ as value -> value
      | None -> (
          match saved with
          | Some _ as value -> value
          | None -> (
              match config_provider with
              | Some _ as value -> value
              | None -> Some "openai"))
    in
    let requested_provider =
      Option.value requested_provider ~default:"openai"
    in
    let to_validate =
      [ Option.value saved ~default:requested_provider;
        requested_provider ]
    in
    match saved with
    | Some saved when saved <> requested_provider ->
        Error
          (Printf.sprintf
             "Cannot change this thread's model provider from `%s` \
              to `%s` on resume."
             saved requested_provider)
    | _ -> Ok (to_validate, requested_provider)

  (* legacy_profile_id: match a legacy SandboxPolicy selector
     against allowed_permission_profiles requirements. *)
  type sandbox_mode_requirement =
    | Req_read_only
    | Req_workspace_write
    | Req_danger_full_access
    | Req_external_sandbox

  let legacy_profile_id ~allowed_profiles ~allowed_sandbox_modes
      ~deny_read_nonempty policy =
    match allowed_profiles with
    | None -> Ok None
    | Some allowed -> (
        let selection =
          match policy with
          | Permissions.Read_only { network_access = false } ->
              Ok
                ( Permissions.built_in_profile_read_only,
                  Req_read_only )
          | Permissions.Workspace_write
              { network_access = false; _ } ->
              Ok
                ( Permissions.built_in_profile_workspace,
                  Req_workspace_write )
          | Permissions.Danger_full_access ->
              Ok
                ( Permissions.built_in_profile_danger_full_access,
                  Req_danger_full_access )
          | Permissions.Read_only _ | Permissions.Workspace_write _
          | Permissions.External_sandbox _ ->
              Error
                "sandboxPolicy exceeds the built-in permissions. \
                 Select an allowed permission profile."
        in
        match selection with
        | Error e -> Error e
        | Ok (id, mode) ->
            if
              List.assoc_opt id allowed <> Some true
              || (match allowed_sandbox_modes with
                 | Some modes -> not (List.mem mode modes)
                 | None -> false)
              || (mode = Req_danger_full_access && deny_read_nonempty)
            then
              Error
                (Printf.sprintf
                   "managed requirements do not allow `%s`" id)
            else Ok (Some id))

  (* load_permission_config_for_thread: session-flags layers merge
     into overrides; non-table session flags are InvalidData. *)
  let session_flags_overrides layers =
    let merged = ref [] in
    List.iter
      (fun (is_session_flags, config) ->
        if is_session_flags then
          match config with
          | J.Object fields ->
              List.iter
                (fun (key, value) ->
                  merged :=
                    (key, value) :: List.remove_assoc key !merged)
                fields
          | _ -> ())
      layers;
    if
      List.exists
        (fun (is_session_flags, config) ->
          is_session_flags
          && (match config with J.Object _ -> false | _ -> true))
        layers
    then Error "session flags must be a table"
    else Ok (List.rev !merged)

  (* load_with_validation request-override handling:
     bypass_hook_trust must be boolean (InvalidData wording);
     remaining overrides chain after CLI overrides; search MCP
     is forced off when unsupported. *)
  let extract_bypass_hook_trust overrides =
    match List.assoc_opt "bypass_hook_trust" overrides with
    | None -> Ok (None, overrides)
    | Some (J.Bool value) ->
        Ok
          ( Some value,
            List.remove_assoc "bypass_hook_trust" overrides )
    | Some _ ->
        Error "`bypass_hook_trust` override must be a boolean"

  let merged_cli_overrides ~cli_overrides ~request_overrides =
    cli_overrides @ request_overrides

  let force_search_mcp_off ~use_search_mcp ~supported =
    if use_search_mcp = Some true && not supported then Some false
    else use_search_mcp

  (* protected_feature_keys: effective [features] keys plus
     feature-requirement entries. *)
  let protected_feature_keys ~effective_feature_keys
      ~requirement_feature_keys =
    List.sort_uniq String.compare
      (effective_feature_keys @ requirement_feature_keys)

  (* apply_runtime_feature_enablement: unknown feature keys are
     skipped; protected keys keep their configured value. *)
  let apply_runtime_feature_enablement ~protected ~known_features
      enablement =
    List.filter_map
      (fun (name, enabled) ->
        if List.mem name protected then None
        else if not (List.mem name known_features) then None
        else Some (name, enabled))
      enablement

  let failed_apply_feature_warning name error =
    Printf.sprintf
      "failed to apply runtime feature enablement feature=%s \
       error=%s"
      name error

  (* Load entry-point inventory (all funnel into
     load_with_validation / load_config_layers_with_overrides
     with the policy-load check after the build). *)
  let load_entry_points =
    [
      "load_latest_config";
      "load_account_logout_config";
      "load_non_project_config";
      "load_non_project_config_with_provider";
      "load_latest_config_with_session_layers";
      "load_workspace_routing_config";
      "load_managed_requirements";
      "check_thread_model_provider";
      "load_managed_startup_config";
      "load_embedded_startup_config";
      "load_startup_config";
      "load_default_config";
      "load_with_overrides";
      "load_for_cwd";
      "load_for_resume";
      "load_permission_config_for_thread";
      "load_with_cli_overrides";
      "load_config_layers_for_cwd";
      "load_config_layers";
      "load_config_layers_with_overrides";
    ]

  let config_unavailable_warning =
    "configuration is unavailable; using default settings"
end

(* ================================================================= *)
(* 8. extensions.rs (647)                                            *)
(* ================================================================= *)

module Extensions = struct
  let max_extension_warning_bytes = 256
  let extension_warning_subscriber_timeout_seconds = 10
  let context_only_input_source = "automation_run"

  (* thread_extensions install order + feature gates.  Each entry:
     (extension, gate) where gate names the config condition. *)
  type install_gate =
    | Always
    | Feature of string
    | Feature_or_shadow of string
    | When_present of string

  let install_plan =
    [
      ("context_only_input_source:automation_run", Always);
      ("thread_state_manager (lifecycle)", Always);
      ("audio_transcripts (lifecycle)", Always);
      ("multi_env_copy_file", Feature "MultiEnvCopyFile");
      ("turn_start_admission", When_present "turn_start_admission");
      ("queue", When_present "queue_service");
      ("history_notes", Always);
      ("agent_message_board", Always);
      ("goal", When_present "state_db");
      ("git_attribution", Always);
      ("guardian_v3", Feature_or_shadow "GuardianV3");
      ("guardian_v2", Always);
      ("guardian_v2_local_skill_trust", Always);
      ("memories", Always);
      ("mcp", Always);
      ("mcp_plugins", Always);
      ("web_search", Always);
      ("image_generation", Always);
      ("skills", Always);
      ("sample_responses (model request)", Always);
    ]

  let goal_extension_config ~goals_enabled ~defer_goal_tools
      ~max_goal_token_budget =
    J.Object
      [
        ("enabled", J.Bool goals_enabled);
        ("deferred", J.Bool defer_goal_tools);
        ( "maxGoalTokenBudget",
          match max_goal_token_budget with
          | Some n -> J.int n
          | None -> J.Null );
      ]

  let skills_extension_config ~include_instructions ~catalog_layout
      ~catalog_deltas_enabled ~omit_descriptions
      ~max_context_tokens ~bundled_skills_enabled
      ~cloud_skill_enabled =
    J.Object
      [
        ("includeInstructions", J.Bool include_instructions);
        ("catalogLayout", J.String catalog_layout);
        ("catalogDeltasEnabled", J.Bool catalog_deltas_enabled);
        ("omitDescriptions", J.Bool omit_descriptions);
        ( "maxContextTokens",
          match max_context_tokens with
          | Some n -> J.int n
          | None -> J.Null );
        ("bundledSkillsEnabled", J.Bool bundled_skills_enabled);
        ("cloudSkillEnabled", J.Bool cloud_skill_enabled);
      ]

  (* Image generation storage: CodexHome -> Some(codex_home),
     Workspace -> None. *)
  let image_generation_storage_dir ~storage ~codex_home =
    match storage with
    | "codex_home" -> Some codex_home
    | _ -> None

  (* Event sink routing: ThreadQueueChanged / ThreadGoalUpdated
     go through the listener FIFO when a listener command channel
     exists, else targeted subscriber notification; everything
     else is dropped with a debug log. *)
  type sink_route =
    | Listener_fifo
    | Subscriber_notification
    | Wait_for_subscriber
    | Drop_unsupported
    | Drop_invalid_thread_id

  let emit_route ~event_kind ~has_listener ~listener_open =
    match event_kind with
    | "thread_queue_changed" | "thread_goal_updated" ->
        if has_listener && listener_open then Listener_fifo
        else Subscriber_notification
    | _ -> Drop_unsupported

  let queue_enqueue_failure thread_id =
    Printf.sprintf
      "failed to enqueue extension queue update for %s: listener \
       command channel is closed"
      thread_id

  let goal_enqueue_failure thread_id =
    Printf.sprintf
      "failed to enqueue extension goal update for %s: listener \
       command channel is closed"
      thread_id

  let warning_enqueue_failure thread_id =
    Printf.sprintf
      "failed to enqueue extension warning for %s: listener \
       command channel is closed"
      thread_id

  let dropping_unsupported_event event_id =
    Printf.sprintf "dropping unsupported extension event id=%s"
      event_id

  (* emit_warning: invalid thread id drops; message truncates to
     256 bytes on a char boundary; listener FIFO first, else wait
     up to 10s for a subscriber then send_thread_warning. *)
  let truncate_warning message =
    truncate_utf8_bytes max_extension_warning_bytes message

  let warning_route ~thread_id_valid ~has_listener ~listener_open =
    if not thread_id_valid then Drop_invalid_thread_id
    else if has_listener && listener_open then Listener_fifo
    else Wait_for_subscriber

  let dropping_invalid_warning thread_id =
    Printf.sprintf
      "dropping extension warning with invalid thread id %s"
      thread_id

  let dropping_warning_timeout thread_id =
    Printf.sprintf
      "dropping extension warning after waiting for a thread \
       subscriber thread_id=%s timeout_secs=%d"
      thread_id extension_warning_subscriber_timeout_seconds

  (* send_thread_warning notification shape. *)
  let thread_warning_notification ~thread_id ~message =
    ( "warning",
      J.Object
        [
          ("threadId", J.String thread_id);
          ("message", J.String message);
        ] )

  let queue_changed_notification ~thread_id =
    ( "thread/queueChanged",
      J.Object [ ("threadId", J.String thread_id) ] )

  let goal_updated_notification ~thread_id ~turn_id ~goal =
    ( "thread/goalUpdated",
      J.Object
        [
          ("threadId", J.String thread_id);
          ("turnId", J.opt_string turn_id);
          ("goal", goal);
        ] )

  (* ThreadExtensionDependencies field inventory. *)
  let dependency_fields =
    [
      "thread_state_manager";
      "sample_responses";
      "event_sink";
      "auth_manager";
      "state_db";
      "analytics_events_client";
      "thread_manager";
      "goal_service";
      "environment_manager";
      "executor_skill_provider";
      "cloud_skill_provider";
      "git_attribution_base_url";
      "http_client_factory";
      "queue_service";
      "turn_start_admission";
    ]
end

(* ================================================================= *)
(* 9. mcp_refresh.rs (670)                                           *)
(* ================================================================= *)

module Mcp_refresh = struct
  type reload_policy = Strict | Best_effort

  type refresh_outcome = Published | Rejected | Stale

  (* Bounds: 3 discovery passes, 3 attempts per target. *)
  let max_passes = 3
  let max_attempts_per_target = 3

  let rejected_error_message =
    "enterprise MCP configuration was rejected; affected sessions \
     retained their previous configuration with enterprise MCP \
     disabled"

  let best_effort_failure_warning error =
    Printf.sprintf "failed to reload MCP configuration: %s" error

  let thread_load_failure_warning ~thread_id ~error =
    Printf.sprintf
      "failed to load thread for MCP configuration refresh \
       thread_id=%s error=%s"
      thread_id error

  let session_config_failure_warning ~thread_id ~error =
    Printf.sprintf
      "failed to load session configuration thread_id=%s error=%s"
      thread_id error

  (* Reload state machine, pure core: given per-pass target
     outcomes, decide the final result.  Rules transcribed:
     - EMA startups revoked before anything.
     - Strict loads host layers first each pass; a load error is
       remembered (first one wins) and targets get the
       enterprise-disabled config (fail-closed publication still
       completes for every session before reporting failure).
     - BestEffort skips the host load and only warns.
     - Stale retries up to 3 attempts; on the last stale the
       target's enterprise auth is disabled and rejected=true.
     - Threads appearing after the final pass are disabled +
       rejected.
     - Final: Strict + load_error -> that error; else Strict +
       rejected -> rejected_error_message; else Ok. *)
  type reload_state = {
    mutable rejected : bool;
    mutable load_error : string option;
    mutable completed : string list;
    mutable enterprise_disabled : string list;
  }

  let make_reload_state () =
    {
      rejected = false;
      load_error = None;
      completed = [];
      enterprise_disabled = [];
    }

  let remember_load_error state error =
    match state.load_error with
    | None -> state.load_error <- Some error
    | Some _ -> ()

  let host_loaded ~policy ~load_result state =
    match policy with
    | Best_effort -> true
    | Strict -> (
        match load_result with
        | Ok () -> true
        | Error error ->
            remember_load_error state error;
            false)

  (* One target attempt; returns `Retry or `Done. *)
  let target_attempt state ~policy ~attempt ~outcome
      ~target_load_error ~thread_id =
    match outcome with
    | Published | Rejected ->
        if outcome = Rejected then state.rejected <- true;
        (match (policy, target_load_error) with
        | Strict, Some error -> remember_load_error state error
        | _ -> ());
        `Done
    | Stale ->
        if attempt = max_attempts_per_target - 1 then begin
          state.enterprise_disabled <-
            thread_id :: state.enterprise_disabled;
          state.rejected <- true;
          `Done
        end
        else `Retry

  let finish_pass state ~pass ~late_thread_ids =
    if pass = max_passes - 1 then
      List.iter
        (fun thread_id ->
          if not (List.mem thread_id state.completed) then begin
            state.enterprise_disabled <-
              thread_id :: state.enterprise_disabled;
            state.rejected <- true
          end)
        late_thread_ids

  let reload_result state ~policy =
    match (policy, state.load_error) with
    | Strict, Some error -> Error error
    | Strict, None when state.rejected ->
        Error rejected_error_message
    | _ -> Ok ()

  (* disabled_enterprise_config: clone with enterprise auth
     disabled and cloud config binding cleared. *)
  let disabled_enterprise_config config =
    match config with
    | J.Object fields ->
        J.Object
          (("mcpEnterpriseAuthEnabled", J.Bool false)
          :: ("cloudConfigBinding", J.Null)
          :: List.remove_assoc "cloudConfigBinding"
               (List.remove_assoc "mcpEnterpriseAuthEnabled" fields))
    | other -> other
end

(* ================================================================= *)
(* 10. session_importer.rs (645)                                     *)
(* ================================================================= *)

module Session_importer = struct
  let session_import_concurrency = 5

  (* Semaphores: one import batch at a time, one append
     checkpoint at a time. *)
  let import_permits = 1
  let append_checkpoint_permits = 1

  type outcome =
    | Created of {
        cwd : string;
        source_path : string;
        imported_thread_id : string;
        title : string option;
      }
    | Appended of {
        cwd : string;
        source_path : string;
        imported_thread_id : string;
        title : string option;
      }
    | Skipped

  type import_error = {
    stage : string;
    sub_error_type : string option;
    message : string;
    source : string option;
  }

  let permit_error =
    {
      stage = "session_permit";
      sub_error_type = Some "failed_to_acquire_import_permit";
      message =
        "external agent session import permit could not be acquired";
      source = None;
    }

  let ledger_connector_error message =
    {
      stage = "session_ledger_update";
      sub_error_type =
        Some "failed_to_update_session_connector_metadata";
      message;
      source = None;
    }

  let connector_detection_error message =
    {
      stage = "session_connector_detection_task";
      sub_error_type = Some "session_connector_detection_task_failed";
      message;
      source = None;
    }

  let ledger_error message =
    {
      stage = "session_ledger_update";
      sub_error_type = Some "failed_to_update_session_ledger";
      message;
      source = None;
    }

  (* io ErrorKind -> sub_error_type suffix table, verbatim. *)
  let io_kind_suffix = function
    | "NotFound" -> "not_found"
    | "PermissionDenied" -> "permission_denied"
    | "AlreadyExists" -> "already_exists"
    | "InvalidInput" -> "invalid_input"
    | "InvalidData" -> "invalid_data"
    | "IsADirectory" -> "is_a_directory"
    | "NotADirectory" -> "not_a_directory"
    | "TimedOut" -> "timed_out"
    | "WriteZero" -> "write_zero"
    | "UnexpectedEof" -> "unexpected_eof"
    | "StorageFull" -> "storage_full"
    | "QuotaExceeded" -> "quota_exceeded"
    | "FileTooLarge" -> "file_too_large"
    | "ReadOnlyFilesystem" -> "read_only_filesystem"
    | _ -> "other"

  type step_failure = { sub_error_type : string; message : string }

  let preparation_task_failure error =
    {
      sub_error_type = "session_preparation_task_failed";
      message =
        Printf.sprintf
          "external agent session preparation task failed: %s" error;
    }

  let prepare_failure error =
    {
      sub_error_type = "failed_to_prepare_session";
      message =
        Printf.sprintf "failed to prepare external agent session: %s"
          error;
    }

  let load_config_failure ~io_kind ~error =
    {
      sub_error_type =
        Printf.sprintf "failed_to_load_session_config_%s"
          (io_kind_suffix io_kind);
      message =
        Printf.sprintf "failed to load imported session config: %s"
          error;
    }

  let create_thread_failure error =
    {
      sub_error_type = "failed_to_create_thread";
      message = Printf.sprintf "failed to import session: %s" error;
    }

  let append_items_failure error =
    {
      sub_error_type = "failed_to_append_thread_items";
      message = Printf.sprintf "failed to import session: %s" error;
    }

  let update_metadata_failure error =
    {
      sub_error_type = "failed_to_update_thread_metadata";
      message =
        Printf.sprintf "failed to update imported session: %s" error;
    }

  let persist_failure error =
    {
      sub_error_type = "failed_to_persist_thread";
      message =
        Printf.sprintf "failed to persist imported session: %s"
          error;
    }

  let shutdown_failure error =
    {
      sub_error_type = "failed_to_shutdown_thread";
      message =
        Printf.sprintf "failed to shutdown imported session: %s"
          error;
    }

  (* Stage wrapping: prepare failures stage=session_prepare,
     persist failures stage=session_persist. *)
  let wrap_failure ~stage ~source_path failure =
    {
      stage;
      sub_error_type = Some failure.sub_error_type;
      message = failure.message;
      source = Some source_path;
    }

  (* Import batch aggregation: successes record cwd/source/thread/
     title; appended sessions move their connector names to the
     appended map; empty session list is a no-op returning the
     item result untouched. *)
  type batch_result = {
    successes : outcome list;
    errors : import_error list;
    appended_connector_names : (string * string list) list;
  }

  let aggregate_batch ~connector_names_by_source_path results =
    let successes = ref [] and errors = ref [] in
    let appended_names = ref [] in
    List.iter
      (function
        | Ok (Created _ as outcome) -> successes := outcome :: !successes
        | Ok (Appended { source_path; _ } as outcome) ->
            successes := outcome :: !successes;
            (match
               List.assoc_opt source_path
                 connector_names_by_source_path
             with
            | Some names ->
                appended_names :=
                  (source_path, names) :: !appended_names
            | None -> ())
        | Ok Skipped -> ()
        | Error error -> errors := error :: !errors)
      results;
    {
      successes = List.rev !successes;
      errors = List.rev !errors;
      appended_connector_names = List.rev !appended_names;
    }

  (* Chronology: created/updated from item event timestamps when
     present, else the import timestamp for both. *)
  let session_chronology ~event_times ~fallback =
    match event_times with
    | [] -> (fallback, fallback)
    | times ->
        ( List.fold_left min max_int times,
          List.fold_left max min_int times )

  (* Memory mode from config.memories.generate_memories. *)
  let memory_mode ~generate_memories =
    if generate_memories then "enabled" else "disabled"

  let cli_version_field version = ("cli_version", J.String version)
end

(* ================================================================= *)
(* 11. account_processor.rs (1870)                                   *)
(* ================================================================= *)

module Account_processor = struct
  let login_chatgpt_timeout_seconds = 10 * 60
  let account_token_usage_fetch_timeout_seconds = 10
  let thread_usage_fetch_timeout_seconds = 60
  let account_workspace_messages_fetch_timeout_ms = 1000
  let login_issuer_override_env_var = "CODEX_APP_SERVER_LOGIN_ISSUER"

  let login_open_app_url_override_env_var =
    "CODEX_APP_SERVER_DEV_OPEN_APP_URL"

  (* ActiveLogin: browser (shutdown handle) or device-code
     (cancellation token); Drop cancels.  Replacing the active
     login cancels the previous attempt. *)
  type active_login_kind = Browser | Device_code

  type active_login = {
    kind : active_login_kind;
    login_id : string;
    mutable cancelled : bool;
  }

  type login_state = { mutable active : active_login option }

  let make_login_state () = { active = None }

  let replace_active_login state login =
    (match state.active with
    | Some previous -> previous.cancelled <- true
    | None -> ());
    state.active <- Some login

  let cancel_active_login state =
    match state.active with
    | Some login ->
        login.cancelled <- true;
        state.active <- None
    | None -> ()

  (* Clear only if it still matches this attempt (may have been
     replaced or cancelled). *)
  let clear_active_login_if_matches state login_id =
    match state.active with
    | Some login when login.login_id = login_id ->
        state.active <- None;
        true
    | _ -> false

  type cancel_login_error = Not_found

  type refresh_token_outcome =
    | Not_attempted_or_succeeded
    | Failed_transiently
    | Failed_permanently

  type cloud_login_provider = Amazon_bedrock | Gcp

  type bedrock_login_credentials =
    | Bedrock_api_key of string
    | Bedrock_access_keys of {
        access_key_id : string;
        secret_access_key : string;
        session_token : string option;
      }

  (* Error wording, verbatim. *)
  let external_auth_active_error =
    "External auth is active. Use account/login/start \
     (chatgptAuthTokens) to update it or account/logout to clear \
     it."

  let configured_auth_owned_by_host_error =
    "Configured external authentication is owned by the app-server \
     host and cannot be changed through account RPCs."

  let provider_login_disabled_error = function
    | Amazon_bedrock ->
        "Amazon Bedrock login is disabled. Use ChatGPT login \
         instead."
    | Gcp ->
        "Google Cloud setup is disabled. Use ChatGPT login instead."

  let api_key_login_disabled_error =
    "API key login is disabled. Use ChatGPT login instead."

  let chatgpt_login_disabled_error =
    "ChatGPT login is disabled. Use API key login instead."

  (* ensure_provider_login_allowed order: workload identity
     (host-owned) -> external ChatGPT auth -> forced method. *)
  let ensure_provider_login_allowed ~workload_identity
      ~external_chatgpt_auth ~api_method_allowed provider =
    if workload_identity then Error configured_auth_owned_by_host_error
    else if external_chatgpt_auth then
      Error external_auth_active_error
    else if not api_method_allowed then
      Error (provider_login_disabled_error provider)
    else Ok ()

  let ensure_api_key_login_allowed ~external_chatgpt_auth
      ~api_method_allowed =
    if external_chatgpt_auth then Error external_auth_active_error
    else if not api_method_allowed then
      Error api_key_login_disabled_error
    else Ok ()

  let ensure_chatgpt_login_allowed ~external_chatgpt_auth
      ~chatgpt_method_allowed =
    if external_chatgpt_auth then Error external_auth_active_error
    else if not chatgpt_method_allowed then
      Error chatgpt_login_disabled_error
    else Ok ()

  (* login_v2 dispatch: workload identity rejects every variant
     before enterprise login is cancelled. *)
  type login_params =
    | Login_api_key
    | Login_chatgpt of {
        app_brand : string option;
        codex_streamlined_login : bool;
        use_hosted_login_success_page : bool;
      }
    | Login_chatgpt_device_code
    | Login_chatgpt_auth_tokens
    | Login_amazon_bedrock
    | Login_amazon_bedrock_access_keys

  let login_dispatch ~workload_identity params =
    if workload_identity then
      Error configured_auth_owned_by_host_error
    else Ok params

  (* Hosted success page brand: app_brand default Codex. *)
  let login_success_page_brand = function
    | Some "chatgpt" -> "chatgpt"
    | _ -> "codex"

  let invalid_open_app_url_error error =
    Printf.sprintf "invalid Codex open app URL: %s" error

  (* Bedrock validation order: provider allowed -> credential
     emptiness (trimmed) -> region supported -> cancel active
     login -> prepare/commit provider config -> save auth. *)
  let validate_bedrock_credentials credentials =
    match credentials with
    | Bedrock_api_key api_key ->
        if trim api_key = "" then
          Error "Amazon Bedrock API key must not be empty."
        else Ok ()
    | Bedrock_access_keys { access_key_id; secret_access_key; _ } ->
        if trim access_key_id = "" || trim secret_access_key = ""
        then
          Error
            "AWS access key ID and secret access key must not be \
             empty."
        else Ok ()

  let bedrock_region_error region =
    Printf.sprintf "Amazon Bedrock does not support region `%s`"
      region

  let failed_save_api_key_error error =
    Printf.sprintf "failed to save api key: %s" error

  let failed_save_bedrock_auth_error error =
    Printf.sprintf "failed to save Amazon Bedrock auth: %s" error

  let failed_set_external_auth_error error =
    Printf.sprintf "failed to set external auth: %s" error

  (* Issuer override: non-empty trimmed env wins. *)
  let login_issuer_override env_value =
    match env_value with
    | Some issuer when trim issuer <> "" -> Some issuer
    | _ -> None

  (* Device-code start error: NotFound is invalid_request with the
     raw message, everything else internal with prefix. *)
  let device_code_start_error ~is_not_found ~message =
    if is_not_found then (`Invalid_request, message)
    else
      ( `Internal_error,
        Printf.sprintf "failed to request device code: %s" message )

  let failed_start_login_server_error error =
    Printf.sprintf "failed to start login server: %s" error

  let login_server_error error =
    Printf.sprintf "Login server error: %s" error

  (* cancel_login_response: parse uuid (invalid_request "invalid
     login id: {id}"), enterprise cancel wins, else browser/
     device cancel -> canceled/notFound status. *)
  let invalid_login_id_error login_id =
    Printf.sprintf "invalid login id: %s" login_id

  type cancel_login_status = Canceled | Cancel_not_found

  let cancel_login_status_string = function
    | Canceled -> "canceled"
    | Cancel_not_found -> "notFound"

  (* ChatGPT auth-tokens login: forced ChatGPT method, expected
     workspace check, then set external auth. *)
  let workspace_mismatch_error expected actual =
    Printf.sprintf
      "External auth must use one of workspace(s) [%S], but received \
       %S."
      expected actual

  (* Login completion notification payload; success is downgraded
     when the post-login account read fails or the auth owner
     changed during login. *)
  type login_completed = {
    login_id : string option;
    success : bool;
    error : string option;
  }

  let login_completed_notification payload =
    ( "account/login/completed",
      J.Object
        [
          ("loginId", J.opt_string payload.login_id);
          ("success", J.Bool payload.success);
          ("error", J.opt_string payload.error);
        ] )

  let downgrade_login_success ~success ~account_read_ok
      ~owner_generation_changed =
    success && account_read_ok && not owner_generation_changed

  (* AccountUpdatedNotification from cached auth. *)
  let account_updated_notification ~reason ~auth_mode ~plan_type =
    ( "account/updated",
      J.Object
        [
          ("reason", J.opt_string reason);
          ("authMode", J.opt_string auth_mode);
          ("planType", J.opt_string plan_type);
        ] )

  (* Logout: workload identity rejects; external auth clears
     without touching stored credentials. *)
  let logout_error error = Printf.sprintf "logout failed: %s" error

  type logout_outcome = {
    previous_auth_mode : string option;
    cleared_external : bool;
  }

  (* refresh_token_if_requested: external auth never refreshes;
     failure with a failed_reason is permanent, without is
     transient. *)
  let refresh_outcome ~external_auth ~do_refresh ~refresh_result =
    if external_auth then Not_attempted_or_succeeded
    else if not do_refresh then Not_attempted_or_succeeded
    else
      match refresh_result with
      | Ok () -> Not_attempted_or_succeeded
      | Error None -> Failed_transiently
      | Error (Some _) -> Failed_permanently

  (* Rate limits / usage gating wording (backend round shapes,
     processor order): thread usage validates the thread first. *)
  let invalid_thread_id_error error =
    Printf.sprintf "invalid thread id: %s" error

  let thread_not_found_error thread_id =
    Printf.sprintf "thread not found: %s" thread_id

  let failed_fetch_rate_limits_error error =
    Printf.sprintf "failed to fetch codex rate limits: %s" error

  let no_rate_limit_snapshots_error =
    "failed to fetch codex rate limits: no snapshots returned"

  let thread_usage_timeout_error = "thread usage fetch timed out"

  let token_usage_timeout_error =
    "token usage profile fetch timed out"

  let failed_fetch_token_usage_error error =
    Printf.sprintf "failed to fetch token usage profile: %s" error

  let workspace_messages_timeout_error =
    "workspace messages fetch timed out"

  let failed_fetch_workspace_messages_error error =
    Printf.sprintf "failed to fetch workspace messages: %s" error

  (* Workspace messages: feature-disabled is exactly HTTP 404. *)
  let workspace_messages_feature_disabled http_status =
    http_status = Some 404

  type workspace_message_type = Headline | Announcement | Unknown_type

  let workspace_message_type_string = function
    | Headline -> "headline"
    | Announcement -> "announcement"
    | Unknown_type -> "unknown"

  (* Add-credits nudge: 429 -> rateLimited status, other errors
     internal. *)
  type add_credits_status = Sent | Rate_limited

  let add_credits_status_string = function
    | Sent -> "sent"
    | Rate_limited -> "rateLimited"

  let add_credits_outcome = function
    | Ok () -> Ok Sent
    | Error (Some 429, _) -> Ok Rate_limited
    | Error (_, message) ->
        Error
          (Printf.sprintf
             "failed to send add credits nudge email: %s" message)

  type add_credits_credit_type = Credits | Usage_limit

  (* Plugin cache refresh after account change: clear recommended
     cache, reload config (failure warns + skips remote refresh),
     spawn effective-plugins task, curated sync, runtime auth
     failure warns + returns before remote refresh. *)
  let plugin_refresh_warnings =
    [
      "failed to initialize runtime auth for remote plugin refresh";
      "failed to reload config after account changed, skipping \
       remote installed plugins cache refresh";
      "failed to reload config, using startup config";
    ]

  (* Effective-plugins change reason mapping. *)
  let mcp_refresh_reason metadata_change_id =
    match metadata_change_id with
    | Some _ -> "installedPluginMetadata"
    | None -> "accountPluginCacheChanged"
end

(* ================================================================= *)
(* 12. workspace_routing.rs (700)                                    *)
(* ================================================================= *)

module Workspace_routing = struct
  type routing_key = {
    auth_generation : int;
    chatgpt_account_id : string;
    discovery_override : string option;
    effective_chatgpt_base_url : string;
    required_chatgpt_base_url : string option;
  }

  type cached_routing = {
    key : routing_key;
    backend_origin : string;
    account_routing_override : string;
    name : string option;
  }

  (* WorkspaceRoutingError Display wording, verbatim.  Routing
     failures carry no account, URL, or backend data. *)
  type routing_error =
    | Requirements_load of string
    | Missing_account_id
    | Discovery_cancelled
    | Account_changed
    | Discovery_unauthorized
    | Refresh_token_rejected of string
    | Discovery_failed
    | Missing_workspace
    | Duplicate_workspace
    | Requirements_reload of string
    | Configuration_changed
    | Invalid_provider_url
    | Invalid_bootstrap_url
    | Invalid_session_bootstrap_url
    | Session_backend_changed
    | Shutdown
    | Discovery_timeout
    | Missing_backend_origin
    | Invalid_routing_override
    | Backend_is_not_origin
    | Backend_conflict
    | Government_workspace_required
    | Invalid_backend_url
    | Invalid_backend_origin

  let routing_error_message = function
    | Requirements_load reason ->
        Printf.sprintf "failed to load workspace requirements: %s"
          reason
    | Missing_account_id ->
        "workspace routing requires a ChatGPT account id"
    | Discovery_cancelled -> "workspace routing discovery cancelled"
    | Account_changed ->
        "account changed during workspace routing discovery"
    | Discovery_unauthorized ->
        "workspace routing discovery unauthorized (401)"
    | Refresh_token_rejected message -> message
    | Discovery_failed -> "workspace routing discovery failed"
    | Missing_workspace ->
        "selected workspace missing from routing discovery"
    | Duplicate_workspace -> "duplicate workspace in routing discovery"
    | Requirements_reload reason ->
        Printf.sprintf "failed to reload workspace requirements: %s"
          reason
    | Configuration_changed ->
        "configuration changed during workspace routing discovery; \
         retry account/read"
    | Invalid_provider_url -> "invalid model provider URL"
    | Invalid_bootstrap_url -> "invalid ChatGPT backend URL"
    | Invalid_session_bootstrap_url ->
        "invalid session ChatGPT backend URL"
    | Session_backend_changed ->
        "ChatGPT backend changed; start a new thread before sending \
         more content"
    | Shutdown ->
        "workspace routing discovery cancelled during shutdown"
    | Discovery_timeout -> "workspace routing discovery timed out"
    | Missing_backend_origin ->
        "workspace routing discovery missing backend origin"
    | Invalid_routing_override ->
        "workspace routing discovery has invalid account routing \
         override"
    | Backend_is_not_origin ->
        "workspace routing discovery must return an origin"
    | Backend_conflict ->
        "required ChatGPT backend conflicts with workspace routing"
    | Government_workspace_required ->
        "Sign in to a government workspace to use the configured \
         government backend."
    | Invalid_backend_url -> "invalid workspace backend URL"
    | Invalid_backend_origin ->
        "workspace backend must use an HTTPS origin without \
         credentials"

  (* AccountReadError mapping in get_account: InvalidAccount ->
     invalid_request, government-required -> invalid_request with
     {reason:"governmentWorkspaceRequired", action:"relogin"}
     data, other Routing -> internal_error. *)
  type account_read_error =
    | Invalid_account of string
    | Routing of routing_error

  let account_read_error_shape = function
    | Invalid_account message -> (`Invalid_request, message, None)
    | Routing Government_workspace_required ->
        ( `Invalid_request,
          routing_error_message Government_workspace_required,
          Some
            (J.Object
               [
                 ("reason", J.String "governmentWorkspaceRequired");
                 ("action", J.String "relogin");
               ]) )
    | Routing error ->
        (`Internal_error, routing_error_message error, None)

  (* Resolver io mapping: government-required is PermissionDenied,
     other routing errors are Other, invalid account is Other. *)
  let resolver_error_kind = function
    | Invalid_account _ -> "other"
    | Routing Government_workspace_required -> "permissionDenied"
    | Routing _ -> "other"

  (* workspace_config_load_reason: only structured diagnostics
     survive (never raw config errors, which can quote secrets). *)
  type config_load_diagnostic =
    | Non_file_config of { line : int; column : int }
    | File_config of { path : string; line : int; column : int }
    | Cloud_bundle of { code : string; http_status : int option }
    | Os_error of int option
    | Io_kind of string

  let cloud_bundle_reason = function
    | "timeout" -> "request timed out"
    | "requestFailed" -> "request failed"
    | "authenticationFailed" -> "authentication failed"
    | "invalidBundle" -> "invalid bundle"
    | _ -> "internal error"

  let config_load_reason = function
    | Non_file_config { line; column } ->
        Printf.sprintf
          "invalid non-file configuration at line %d, column %d" line
          column
    | File_config { path; line; column } ->
        Printf.sprintf "invalid configuration at %s:%d:%d" path line
          column
    | Cloud_bundle { code; http_status } -> (
        let reason = cloud_bundle_reason code in
        match http_status with
        | Some status ->
            Printf.sprintf "cloud config: %s (HTTP %d)" reason status
        | None -> Printf.sprintf "cloud config: %s" reason)
    | Os_error (Some code) ->
        Unix.error_message
          (match code with
          | 2 -> Unix.ENOENT
          | 13 -> Unix.EACCES
          | _ -> Unix.EINVAL)
    | Os_error None -> "other"
    | Io_kind kind -> kind

  (* parse_backend_url: HTTPS, host present, no credentials, no
     surrounding whitespace. *)
  type parsed_backend = {
    scheme : string;
    host : string;
    origin : string;
    path : string;
    has_query : bool;
    has_fragment : bool;
  }

  let parse_backend_url value =
    let invalid_url = Error Invalid_backend_url in
    let invalid_origin = Error Invalid_backend_origin in
    if trim value <> value then invalid_origin
    else
      match String.index_opt value ':' with
      | None -> invalid_url
      | Some colon ->
          let scheme = String.sub value 0 colon in
          let rest =
            String.sub value (colon + 1)
              (String.length value - colon - 1)
          in
          if not (starts_with ~prefix:"//" rest) then invalid_url
          else
            let authority_and_path =
              String.sub rest 2 (String.length rest - 2)
            in
            let authority, path =
              match String.index_opt authority_and_path '/' with
              | Some slash ->
                  ( String.sub authority_and_path 0 slash,
                    String.sub authority_and_path slash
                      (String.length authority_and_path - slash) )
              | None -> (authority_and_path, "/")
            in
            if scheme <> "https" then invalid_origin
            else if authority = "" then invalid_origin
            else if contains_sub authority "@" then invalid_origin
            else
              let host =
                match String.index_opt authority ':' with
                | Some port_colon ->
                    String.sub authority 0 port_colon
                | None -> authority
              in
              if host = "" then invalid_origin
              else
                Ok
                  {
                    scheme;
                    host;
                    origin = scheme ^ "://" ^ authority;
                    path =
                      (match String.index_opt path '?' with
                      | Some q -> String.sub path 0 q
                      | None -> (
                          match String.index_opt path '#' with
                          | Some f -> String.sub path 0 f
                          | None -> path));
                    has_query = contains_sub path "?";
                    has_fragment = contains_sub path "#";
                  }

  (* resolve_routing, verbatim decision order. *)
  let resolve_routing ~entry_id ~workspace_backend_origin
      ~account_routing_override ~required_chatgpt_base_url
      ~effective_base_url =
    match workspace_backend_origin with
    | None -> Error Missing_backend_origin
    | Some backend -> (
        let override =
          match account_routing_override with
          | Some ("NO_CONSTRAINT" | "us" | "us_cr") as value -> value
          | _ -> None
        in
        match override with
        | None -> Error Invalid_routing_override
        | Some account_routing_override -> (
            let required =
              match required_chatgpt_base_url with
              | None -> Ok None
              | Some url -> (
                  match parse_backend_url url with
                  | Ok parsed -> Ok (Some parsed)
                  | Error e -> Error e)
            in
            let discovered =
              if backend = "NO_CONSTRAINT" then Ok None
              else
                match parse_backend_url backend with
                | Error e -> Error e
                | Ok parsed ->
                    if
                      parsed.path <> "/" || parsed.has_query
                      || parsed.has_fragment
                    then Error Backend_is_not_origin
                    else Ok (Some parsed)
            in
            match (required, discovered) with
            | Error e, _ | _, Error e -> Error e
            | Ok required, Ok discovered -> (
                let selected =
                  match (required, discovered) with
                  | Some required, Some discovered ->
                      if required.origin <> discovered.origin then
                        Error Backend_conflict
                      else Ok required
                  | Some url, None | None, Some url -> Ok url
                  | None, None -> parse_backend_url effective_base_url
                in
                match selected with
                | Error e -> Error e
                | Ok selected ->
                    if
                      backend = "NO_CONSTRAINT"
                      && selected.host = "gov.chatgpt.com"
                    then Error Government_workspace_required
                    else
                      Ok
                        {
                          key =
                            {
                              auth_generation = 0;
                              chatgpt_account_id = entry_id;
                              discovery_override = None;
                              effective_chatgpt_base_url =
                                effective_base_url;
                              required_chatgpt_base_url;
                            };
                          backend_origin = selected.origin;
                          account_routing_override;
                          name = None;
                        })))

  (* AccountRoutingOverride wire mapping in get_account. *)
  let routing_override_wire = function
    | "NO_CONSTRAINT" -> "noConstraint"
    | "us" -> "us"
    | "us_cr" -> "usCr"
    | other -> other

  (* Discovery coordination: per-key single flight, 15s timeout,
     shutdown/account-change races, duplicate workspace check. *)
  let discovery_timeout_seconds = 15

  let check_discovery_entries ~selected_id entries =
    let matches =
      List.filter (fun id -> id = selected_id) entries
    in
    match matches with
    | [] -> Error Missing_workspace
    | [ _ ] -> Ok ()
    | _ -> Error Duplicate_workspace

  type discovery_race =
    | Race_shutdown
    | Race_account_changed
    | Race_timeout
    | Race_completed

  let discovery_race_error = function
    | Race_shutdown -> Some Shutdown
    | Race_account_changed -> Some Account_changed
    | Race_timeout -> Some Discovery_timeout
    | Race_completed -> None
end

(* ================================================================= *)
(* 13. workspace_switching.rs (493)                                  *)
(* ================================================================= *)

module Workspace_switching = struct
  (* Error wording, verbatim. *)
  let list_login_active_error =
    "Finish or cancel the current login before refreshing \
     workspaces"

  let add_login_active_error =
    "Finish or cancel the current sign-in before adding an account"

  let switch_login_active_error =
    "Finish or cancel the current login before switching workspaces"

  let add_requires_switch_error =
    "Use accountSession/switch after adding an account"

  let authentication_unavailable_error = "Authentication is unavailable"

  let authentication_changed_switching_error =
    "Authentication changed during workspace switching"

  let authentication_changed_policy_error =
    "Authentication changed while loading workspace policy"

  let government_switching_unavailable_error =
    "Account switching is unavailable in government workspaces"

  let government_sign_in_error =
    "Sign in to switch government workspaces"

  let selected_workspace_sign_in_error =
    "The selected workspace requires a new sign-in"

  let failed_load_workspace_policy_error =
    "Failed to load workspace policy"

  let source_account_changed_error = "The source account changed"

  let could_not_authenticate_new_account_error =
    "Could not authenticate the new account"

  let workspace_permissions_timeout_error =
    "Checking the new account\xe2\x80\x99s workspace permissions \
     timed out"

  let could_not_check_permissions_error =
    "Could not check the new account\xe2\x80\x99s workspace \
     permissions"

  (* MembershipError -> JSONRPC shape. *)
  type membership_error = Expired | Timed_out | Unavailable

  let membership_error_shape = function
    | Expired ->
        (`Invalid_request, "This account needs to sign in again")
    | Timed_out ->
        (`Internal_error, "Workspace metadata request timed out")
    | Unavailable ->
        (`Internal_error, "Failed to fetch workspace metadata")

  (* Workspace kind mapping in sessions_response. *)
  type workspace_kind = Personal | Workspace

  let workspace_kind_of_string = function
    | Some "personal" -> Some Personal
    | Some "workspace" -> Some Workspace
    | _ -> None

  let workspace_kind_to_string = function
    | Personal -> "personal"
    | Workspace -> "workspace"

  (* list_account_sessions: login must be idle; membership fetch
     failure falls back to saved workspaces when non-empty, else
     propagates. *)
  type list_decision =
    | List_reject_login_active
    | List_use_memberships
    | List_use_saved_fallback
    | List_propagate_error

  let list_decision ~login_active ~memberships_ok ~saved_nonempty =
    if login_active then List_reject_login_active
    else if memberships_ok then List_use_memberships
    else if saved_nonempty then List_use_saved_fallback
    else List_propagate_error

  (* add_account_session guards, in order. *)
  let add_session_guard ~has_pending_switch ~login_active
      ~auth_available =
    if has_pending_switch then Error add_requires_switch_error
    else if login_active then Error add_login_active_error
    else if not auth_available then
      Error authentication_unavailable_error
    else Ok ()

  (* switch_account_session validation + rollback wording. *)
  let validation_failed_error error =
    Printf.sprintf "Workspace validation failed: %s" error

  let validation_rollback_failed_error ~error ~rollback =
    Printf.sprintf
      "Workspace validation failed: %s; could not restore the \
       previous workspace: %s"
      error rollback

  type switch_outcome =
    | Switch_ok
    | Switch_validation_failed of string
    | Switch_rollback_failed of { error : string; rollback : string }

  let switch_outcome_message = function
    | Switch_ok -> None
    | Switch_validation_failed error ->
        Some (validation_failed_error error)
    | Switch_rollback_failed { error; rollback } ->
        Some (validation_rollback_failed_error ~error ~rollback)

  (* ensure_active_session: the session captured at start must
     still be active at each checkpoint. *)
  let ensure_active_session ~captured ~current =
    if captured = current then Ok ()
    else Error authentication_changed_switching_error

  (* saved_workspaces projection: structure becomes kind. *)
  let saved_workspace_json ~id ~name ~structure =
    J.Object
      [
        ("id", J.String id);
        ("name", J.opt_string name);
        ( "kind",
          match workspace_kind_of_string (Some structure) with
          | Some kind -> J.String (workspace_kind_to_string kind)
          | None -> J.Null );
      ]
end

(* ================================================================= *)
(* 14. codex-mcp runtime.rs (2029)                                   *)
(* ================================================================= *)

module Mcp_runtime = struct
  (* McpStartupPolicy: when one task starts eligible servers. *)
  type startup_policy =
    | Eager
    | Eager_without_apps_reconnect
    | Defer_cached_stdio
    | Defer_cached_servers
    | Retry_failed_http

  (* Whether cached tools may satisfy startup under a policy. *)
  let policy_defers_cached policy ~is_stdio ~is_required =
    match policy with
    | Eager | Eager_without_apps_reconnect | Retry_failed_http ->
        false
    | Defer_cached_stdio -> is_stdio && not is_required
    | Defer_cached_servers -> true

  let policy_retries_failed_http = function
    | Retry_failed_http -> true
    | _ -> false

  type tool_startup = Wait | Skip_dormant_repl_cleanup

  type tool_call_result = {
    result : J.t;
    source_tool_namespace : string option;
  }

  (* McpPublicationGate: pending until publish(true); a dropped
     sender resolves wait() to false; already_published is true. *)
  type publication_gate = {
    mutable published : bool;
    mutable sender_dropped : bool;
  }

  let gate_pending () = { published = false; sender_dropped = false }
  let gate_already_published () =
    { published = true; sender_dropped = false }

  let gate_publish gate = gate.published <- true
  let gate_drop_sender gate = gate.sender_dropped <- true

  let gate_wait gate =
    if gate.published then Some true
    else if gate.sender_dropped then Some false
    else None (* still pending *)

  (* Catalog publication generation: invalidate_apps_tool_refresh
     wraps +1, superseding pending fetches. *)
  type runtime_state = {
    mutable catalog_generation : int;
    mutable reconnect_pending : bool;
    mutable resource_cache_generation : int;
    mutable prefix_mcp_tool_names : bool;
    mutable configured : bool;
    mutable auth_owner_generation : int option;
    mutable auth_is_fedramp : bool;
  }

  let make_runtime_state () =
    {
      catalog_generation = 0;
      reconnect_pending = false;
      resource_cache_generation = 0;
      prefix_mcp_tool_names = false;
      configured = false;
      auth_owner_generation = None;
      auth_is_fedramp = false;
    }

  let invalidate_apps_tool_refresh state =
    state.catalog_generation <- state.catalog_generation + 1

  let invalidate_resource_caches state =
    state.resource_cache_generation <-
      state.resource_cache_generation + 1

  let resource_cache_key state server =
    Printf.sprintf "%s#%d" server state.resource_cache_generation

  (* McpReconnectGuard drop: a claimed guard re-arms
     reconnect_pending. *)
  let reconnect_guard_drop state ~claimed =
    if claimed then state.reconnect_pending <- true

  (* AuthOwner capture: needs both auth and a manager generation. *)
  let capture_auth_owner ~has_auth ~manager_generation ~is_fedramp =
    match (has_auth, manager_generation) with
    | true, Some generation -> Some (generation, is_fedramp)
    | _ -> None

  (* auth_matches: both absent matches; presence mismatch never;
     otherwise identity + account + user + fedramp + token equal. *)
  type auth_snapshot = {
    account_id : string option;
    chatgpt_user_id : string option;
    is_fedramp : bool;
    token_fingerprint : string;
  }

  let auth_matches previous latest =
    match (previous, latest) with
    | None, None -> true
    | Some _, None | None, Some _ -> false
    | Some previous, Some latest ->
        previous.account_id = latest.account_id
        && previous.chatgpt_user_id = latest.chatgpt_user_id
        && previous.is_fedramp = latest.is_fedramp
        && previous.token_fingerprint = latest.token_fingerprint

  (* environments_match: config present, selections equal, ready
     environments same ids and same identities. *)
  let environments_match ~has_config ~selections_equal
      ~ready_ids_equal ~ready_identities_equal =
    has_config && selections_equal && ready_ids_equal
    && ready_identities_equal

  (* Error wording, verbatim. *)
  let host_owned_apps_error server =
    Printf.sprintf
      "MCP server '%s' is not registered by the hosted runtime"
      server

  let codex_apps_unavailable_error =
    "codex_apps MCP server is unavailable"

  let apps_runtime_unavailable_error = "Apps runtime is unavailable"

  let app_hook_policy_changed_error =
    "App hook policy changed before dispatch"

  let runtime_not_configured_error = "MCP runtime is not configured"

  let unknown_server_error server =
    Printf.sprintf "unknown MCP server '%s'" server

  let event_subscriptions_unavailable_error =
    "Event subscriptions are unavailable for this task"

  let shutdown_task_failed_warning error =
    Printf.sprintf "MCP runtime shutdown task failed: %s" error

  (* McpRuntimeContext HTTP headers helper rules. *)
  let headers_helper_disabled_error =
    "the MCP server is disabled by managed requirements"

  let headers_helper_local_only_error =
    "HTTP headers helpers can only run in the local environment"

  let headers_helper_requires_local_runtime server_name =
    Printf.sprintf
      "HTTP headers helper for MCP server `%s` requires a local \
       runtime"
      server_name

  let local_stdio_requires_local_environment server_name =
    Printf.sprintf
      "local stdio MCP server `%s` requires a local environment"
      server_name

  let unknown_environment_error ~server_name ~environment_id =
    Printf.sprintf
      "MCP server `%s` references unknown environment id `%s`"
      server_name environment_id

  let desktop_socket_file_name id =
    Printf.sprintf "desktop-%s.sock" id

  (* resolve_server_environment decision table. *)
  type environment_resolution =
    | Resolve_ok
    | Resolve_error of string

  let resolve_server_environment ~server_name ~is_stdio
      ~is_local_environment ~has_headers_helper
      ~environment_known ~environment_id =
    if has_headers_helper && not is_local_environment then
      Resolve_error
        (headers_helper_requires_local_runtime server_name)
    else if is_stdio && not is_local_environment then
      Resolve_error
        (local_stdio_requires_local_environment server_name)
    else if not environment_known then
      Resolve_error
        (unknown_environment_error ~server_name ~environment_id)
    else Resolve_ok

  (* Binding cache: catalog reused when model + per-server
     catalog revisions match; descriptions retained between
     turns, execution handles only for live callers. *)
  let binding_cache_hit ~cached_model ~model ~revisions_equal
      ~binding_alive =
    cached_model = model && revisions_equal && binding_alive

  (* Required-server validation wording shape. *)
  let required_server_failed_error server error =
    Printf.sprintf "required MCP server '%s' failed to start: %s"
      server error

  (* Event-stream cancellation state. *)
  type event_stream_cancellation = {
    mutable event_server_available : bool;
    mutable cancel_on_server_removal : bool;
    mutable retained_subscription : bool;
  }

  let make_event_stream_cancellation () =
    {
      event_server_available = false;
      cancel_on_server_removal = false;
      retained_subscription = false;
    }

  (* Runtime public surface inventory (runtime.rs impl). *)
  let runtime_methods =
    [
      "invalidate_apps_tool_refresh";
      "empty";
      "observe_event";
      "resource_origin_checkpoint";
      "restore_resource_origin_checkpoint";
      "annotate_resource_links";
      "read_resource_link";
      "read_resource_for_call";
      "new";
      "replace";
      "replace_fresh";
      "revoke_ema";
      "quiesce_ema";
      "retry_failed_http_startups";
      "reconnect_on_next_refresh";
      "invalidate_resource_caches";
      "resource_cache_key";
      "current_binding";
      "current_binding_with_requirements";
      "current_auth_matches";
      "auth_cache_key_for_server";
      "updated_oauth_credentials_after_auth_failure";
      "has_failed_startup_for_retry";
      "has_authentication_failed_servers";
      "wait_for_initial_apps_inventory";
      "wait_for_server_startup";
      "prepare_call";
      "prepare_app_hook_call";
      "current_binding_for_call";
      "current_config";
      "current_ready_selected_capability_roots";
      "current_environments_match";
      "enable_full_access_form_input";
      "resolve_elicitation";
      "latest_hard_refresh_codex_apps_tools_cache";
      "capture_app_hook_admission";
      "capture_apps_tool_refresh";
      "apps_tools_from_mcp_client";
      "latest_list_all_tools";
      "latest_read_resource";
      "latest_call_tool_without_attribution";
      "latest_call_tool";
      "latest_wait_for_server_ready";
      "validate_required_servers";
      "cancel_startup";
      "connection_statuses";
      "latest_connections";
      "latest_host_owned_codex_apps_connections";
      "latest_connections_for_event_server";
      "event_stream_opener";
      "forward_event_server_removals_to";
      "shutdown";
    ]
end

(* ================================================================= *)
(* 15. remote_control/websocket.rs (3722)                            *)
(* ================================================================= *)

module Remote_control_ws = struct
  let protocol_version = "3"
  let installation_id_header = "x-codex-installation-id"
  let subscribe_cursor_header = "x-codex-subscribe-cursor"
  let ping_interval_seconds = 10
  let pong_timeout_seconds = 60
  let active_idle_timeout_seconds = ping_interval_seconds * 3
  let account_id_retry_interval_seconds = 1
  let reconnect_backoff_initial_seconds = 5
  let reconnect_backoff_reset_after_seconds = 60
  let reconnect_backoff_cap_seconds = 30
  let connect_timeout_seconds = 30
  let connection_shutdown_timeout_seconds = 5
  let remote_app_server_not_found_detail =
    "Remote app server not found"

  (* BoundedOutboundBuffer: per (client, stream) FIFO, ack drops
     envelopes at or below (seq_id, segment_id or MAX). *)
  type server_envelope = {
    client_id : string;
    stream_id : string;
    seq_id : int;
    segment_id : int option;
    payload : J.t;
  }

  type outbound_buffer = {
    mutable by_stream :
      ((string * string) * server_envelope list) list;
    mutable used : int;
  }

  let make_outbound_buffer () = { by_stream = []; used = 0 }

  let outbound_insert buffer envelope =
    let key = (envelope.client_id, envelope.stream_id) in
    let existing =
      Option.value (List.assoc_opt key buffer.by_stream) ~default:[]
    in
    buffer.by_stream <-
      (key, existing @ [ envelope ])
      :: List.remove_assoc key buffer.by_stream;
    buffer.used <- buffer.used + 1

  let outbound_ack buffer ~client_id ~stream_id ~acked_seq_id
      ~acked_segment_id =
    let key = (client_id, stream_id) in
    match List.assoc_opt key buffer.by_stream with
    | None -> ()
    | Some envelopes ->
        let acked_cursor =
          (acked_seq_id, Option.value acked_segment_id ~default:max_int)
        in
        let kept =
          List.filter
            (fun envelope ->
              let cursor =
                ( envelope.seq_id,
                  Option.value envelope.segment_id ~default:0 )
              in
              if cursor <= acked_cursor then begin
                buffer.used <- buffer.used - 1;
                false
              end
              else true)
            envelopes
        in
        buffer.by_stream <-
          (if kept = [] then List.remove_assoc key buffer.by_stream
           else
             (key, kept) :: List.remove_assoc key buffer.by_stream)

  let outbound_envelopes buffer =
    List.concat_map snd buffer.by_stream

  (* WebsocketState client-message observation: duplicate
     completed seq drops, ignored chunks drop, oversized
     segmented envelopes drop + invalidate the stream. *)
  let segment_max_bytes = 256 * 1024

  type client_observation = Observed | Dropped

  type websocket_state = {
    outbound : outbound_buffer;
    mutable subscribe_cursor : string option;
    mutable next_seq_id_by_stream : ((string * string) * int) list;
    mutable last_completed_seq : ((string * string option) * int) list;
  }

  let make_websocket_state () =
    {
      outbound = make_outbound_buffer ();
      subscribe_cursor = None;
      next_seq_id_by_stream = [];
      last_completed_seq = [];
    }

  let observe_client_message state ~client_id ~stream_id ~seq_id
      ~is_chunk ~should_ignore_chunk ~wire_size_bytes =
    let key = (client_id, stream_id) in
    match (is_chunk, seq_id) with
    | true, Some seq_id
      when (match List.assoc_opt key state.last_completed_seq with
           | Some last -> last >= seq_id
           | None -> false) ->
        Dropped
    | true, Some _ when should_ignore_chunk -> Dropped
    | true, Some _ when wire_size_bytes > segment_max_bytes ->
        Dropped
    | _ -> Observed

  let oversized_envelope_warning client_id =
    Printf.sprintf
      "dropping oversized segmented remote-control client \
       envelope client_id=%s"
      client_id

  (* record_client_message_delivery: cursor + completed seq +
     ack application. *)
  let record_delivery state ~client_id ~stream_id ~cursor
      ~completed_seq ~ack =
    (match cursor with
    | Some cursor -> state.subscribe_cursor <- Some cursor
    | None -> ());
    (match completed_seq with
    | Some seq_id ->
        let key = (client_id, stream_id) in
        state.last_completed_seq <-
          (key, seq_id)
          :: List.remove_assoc key state.last_completed_seq
    | None -> ());
    match (ack, stream_id) with
    | Some (acked_seq_id, acked_segment_id), Some stream_id ->
        outbound_ack state.outbound ~client_id ~stream_id
          ~acked_seq_id ~acked_segment_id
    | _ -> ()

  let invalidate_stream state ~client_id ~stream_id =
    state.last_completed_seq <-
      List.remove_assoc (client_id, Some stream_id)
        state.last_completed_seq

  let invalidate_client state ~client_id =
    state.last_completed_seq <-
      List.filter
        (fun ((cursor_client, _), _) -> cursor_client <> client_id)
        state.last_completed_seq

  (* Status publisher: publish only on change; environment id
     updates are suppressed while Disabled. *)
  type connection_status =
    | Status_disabled
    | Status_connecting
    | Status_connected
    | Status_disconnected

  let connection_status_string = function
    | Status_disabled -> "disabled"
    | Status_connecting -> "connecting"
    | Status_connected -> "connected"
    | Status_disconnected -> "disconnected"

  type status_notification = {
    status : connection_status;
    server_name : string;
    installation_id : string;
    environment_id : string option;
  }

  type status_publisher = { mutable current : status_notification }

  let publish_status publisher status =
    let next = { publisher.current with status } in
    if next = publisher.current then false
    else begin
      publisher.current <- next;
      true
    end

  let publish_environment_id publisher environment_id =
    if publisher.current.status = Status_disabled then false
    else
      let next = { publisher.current with environment_id } in
      if next = publisher.current then false
      else begin
        publisher.current <- next;
        true
      end

  type connect_outcome = Connected | Disabled | Shutdown

  type connection_end_reason =
    | Auth_owner_changed
    | End_shutdown
    | End_disabled
    | Enabled_watch_closed
    | Connection_worker_stopped

  (* build_remote_control_websocket_request headers. *)
  let websocket_request_headers ~server_id ~server_name
      ~installation_id ~subscribe_cursor ~app_server_client_name =
    let headers =
      [
        ("x-codex-server-id", server_id);
        ("x-codex-name", server_name);
        ("x-codex-protocol-version", protocol_version);
        (installation_id_header, installation_id);
      ]
    in
    let headers =
      match subscribe_cursor with
      | Some cursor -> headers @ [ (subscribe_cursor_header, cursor) ]
      | None -> headers
    in
    match app_server_client_name with
    | Some name -> headers @ [ ("x-codex-client-name", name) ]
    | None -> headers

  let invalid_header_error ~name ~error =
    Printf.sprintf "invalid remote control header `%s`: %s" name error

  let invalid_websocket_url_error ~url ~error =
    Printf.sprintf "invalid remote control websocket URL `%s`: %s"
      url error

  let missing_server_token_error =
    "missing remote control server token"

  let missing_enrollment_error =
    "missing remote control enrollment after enrollment step"

  let missing_enrollment_before_refresh_error =
    "missing remote control enrollment before server refresh"

  let missing_enrollment_after_auth_failure_error =
    "missing remote control enrollment after websocket auth failure"

  let requires_sqlite_error = "remote control requires sqlite state db"

  let enrollment_other_session_error =
    "enrollment belongs to another remote session"

  let disabled_before_enrollment_error =
    "remote control disabled before enrollment"

  (* next_reconnect_delay: exponential backoff from 5s capped at
     30s, jitter factor in [0.5, 1.0]; sustained connection
     (>= 60s) resets the attempt count upstream. *)
  let reconnect_delay_seconds ~attempt ~jitter =
    let shift = min attempt 3 in
    let backoff =
      min reconnect_backoff_cap_seconds
        (reconnect_backoff_initial_seconds lsl shift)
    in
    float_of_int backoff *. jitter

  let backoff_reset ~connected_seconds =
    connected_seconds >= reconnect_backoff_reset_after_seconds

  (* Connect error classification. *)
  type connect_error_action =
    | Replace_stale_enrollment
    | Preserve_enrollment_retry
    | Record_retry_after
    | Refresh_server_token
    | Fail_permission_denied
    | Fail_other

  let classify_connect_error ~http_status ~detail ~network_denied =
    if network_denied then Fail_permission_denied
    else
      match http_status with
      | Some 404 when detail = Some remote_app_server_not_found_detail
        ->
          Replace_stale_enrollment
      | Some 404 -> Preserve_enrollment_retry
      | Some (429 | 503) -> Record_retry_after
      | Some (401 | 403) -> Refresh_server_token
      | _ -> Fail_other

  let websocket_response_reports_missing ~http_status ~detail =
    http_status = Some 404
    && detail = Some remote_app_server_not_found_detail

  let connect_timeout_error ~url =
    Printf.sprintf
      "timed out connecting to remote control websocket at `%s` \
       after %ds"
      url connect_timeout_seconds

  let auth_failed_error http_status =
    Printf.sprintf
      "remote control websocket auth failed with HTTP %d; \
       refreshing server token before reconnect"
      http_status

  let retrying_after_auth_recovery error =
    Printf.sprintf "%s; retrying after auth recovery" error

  let format_connect_error ~url ~error ~request_ids ~body_preview =
    let message =
      Printf.sprintf
        "failed to connect app-server remote control websocket \
         `%s`: %s"
        url error
    in
    let message =
      match request_ids with
      | Some ids -> message ^ ", request IDs: " ^ ids
      | None -> message
    in
    match body_preview with
    | Some body -> message ^ ", body: " ^ body
    | None -> message

  (* Enrollment preparation decision order: sqlite required ->
     load existing (other-session rejects) -> publish environment
     -> refresh token (404 replaces, auth error retries after
     recovery) -> enroll new when absent. *)
  type enrollment_decision =
    | Enroll_requires_sqlite
    | Enroll_other_session
    | Enroll_use_existing
    | Enroll_refresh_token
    | Enroll_replace_stale
    | Enroll_create_new
    | Enroll_disabled

  let enrollment_decision ~has_state_db ~existing
      ~belongs_to_other_session ~disabled =
    if disabled then Enroll_disabled
    else if not has_state_db then Enroll_requires_sqlite
    else if belongs_to_other_session then Enroll_other_session
    else if existing then Enroll_use_existing
    else Enroll_create_new

  let refresh_decision ~http_status ~is_auth_error =
    match http_status with
    | Some 404 -> Enroll_replace_stale
    | _ when is_auth_error -> Enroll_refresh_token
    | _ -> Enroll_use_existing

  (* Heartbeat: ping every 10s, pong timeout 60s, three silent
     intervals reconnect a controller. *)
  let heartbeat_action ~seconds_since_activity ~is_controller =
    if is_controller
       && seconds_since_activity >= active_idle_timeout_seconds
    then `Reconnect
    else if seconds_since_activity >= pong_timeout_seconds then
      `Pong_timeout
    else if seconds_since_activity >= ping_interval_seconds then
      `Ping
    else `Wait
end

(* ================================================================= *)
(* 16. ws_auth (websocket-auth/src/lib.rs, 481)                      *)
(* ================================================================= *)

module Ws_auth = struct
  let default_max_clock_skew_seconds = 30
  let min_signed_bearer_secret_bytes = 32
  let invalid_authorization_header_message =
    "invalid authorization header"

  type cli_mode = Capability_token | Signed_bearer_token

  let cli_mode_string = function
    | Capability_token -> "capability-token"
    | Signed_bearer_token -> "signed-bearer-token"

  type capability_token_source =
    | Token_file of string
    | Token_sha256 of string (* 32 raw bytes *)

  type auth_config =
    | Capability of capability_token_source
    | Signed_bearer of {
        shared_secret_file : string;
        issuer : string option;
        audience : string option;
        max_clock_skew_seconds : int;
      }

  type args = {
    ws_auth : cli_mode option;
    ws_token_file : string option;
    ws_token_sha256 : string option;
    ws_shared_secret_file : string option;
    ws_issuer : string option;
    ws_audience : string option;
    ws_max_clock_skew_seconds : int option;
  }

  let empty_args =
    {
      ws_auth = None;
      ws_token_file = None;
      ws_token_sha256 = None;
      ws_shared_secret_file = None;
      ws_issuer = None;
      ws_audience = None;
      ws_max_clock_skew_seconds = None;
    }

  let normalize value =
    match value with
    | Some value ->
        let trimmed = trim value in
        if trimmed = "" then None else Some trimmed
    | None -> None

  let absolute_path_arg ~flag_name path =
    if starts_with ~prefix:"/" path then Ok path
    else Error (Printf.sprintf "%s must be an absolute path" flag_name)

  let sha256_digest_arg ~flag_name value =
    let trimmed = trim value in
    let error =
      Printf.sprintf
        "%s must be a 64-character hex SHA-256 digest" flag_name
    in
    if String.length trimmed <> 64 then Error error
    else
      let nibble c =
        match c with
        | '0' .. '9' -> Some (Char.code c - Char.code '0')
        | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
        | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
        | _ -> None
      in
      let bytes = Bytes.make 32 '\000' in
      let rec go i =
        if i >= 32 then Ok (Bytes.to_string bytes)
        else
          match
            (nibble trimmed.[2 * i], nibble trimmed.[(2 * i) + 1])
          with
          | Some high, Some low ->
              Bytes.set bytes i (Char.chr ((high lsl 4) lor low));
              go (i + 1)
          | _ -> Error error
      in
      go 0

  (* try_into_settings, validation order + wording verbatim. *)
  let settings_of_args args =
    match args.ws_auth with
    | Some Capability_token ->
        if
          args.ws_shared_secret_file <> None
          || args.ws_issuer <> None
          || args.ws_audience <> None
          || args.ws_max_clock_skew_seconds <> None
        then
          Error
            "`--ws-shared-secret-file`, `--ws-issuer`, \
             `--ws-audience`, and `--ws-max-clock-skew-seconds` \
             require `--ws-auth signed-bearer-token`"
        else
          (match (args.ws_token_file, args.ws_token_sha256) with
          | Some _, Some _ ->
              Error
                "`--ws-token-file` and `--ws-token-sha256` are \
                 mutually exclusive"
          | Some token_file, None -> (
              match
                absolute_path_arg ~flag_name:"--ws-token-file"
                  token_file
              with
              | Ok path -> Ok (Some (Capability (Token_file path)))
              | Error e -> Error e)
          | None, Some token_sha256 -> (
              match
                sha256_digest_arg ~flag_name:"--ws-token-sha256"
                  token_sha256
              with
              | Ok digest ->
                  Ok (Some (Capability (Token_sha256 digest)))
              | Error e -> Error e)
          | None, None ->
              Error
                "`--ws-token-file` or `--ws-token-sha256` is \
                 required when `--ws-auth capability-token` is set")
    | Some Signed_bearer_token ->
        if
          args.ws_token_file <> None || args.ws_token_sha256 <> None
        then
          Error
            "`--ws-token-file` and `--ws-token-sha256` require \
             `--ws-auth capability-token`, not \
             `signed-bearer-token`"
        else
          (match args.ws_shared_secret_file with
          | None ->
              Error
                "`--ws-shared-secret-file` is required when \
                 `--ws-auth signed-bearer-token` is set"
          | Some shared_secret_file -> (
              match
                absolute_path_arg
                  ~flag_name:"--ws-shared-secret-file"
                  shared_secret_file
              with
              | Ok path ->
                  Ok
                    (Some
                       (Signed_bearer
                          {
                            shared_secret_file = path;
                            issuer = normalize args.ws_issuer;
                            audience = normalize args.ws_audience;
                            max_clock_skew_seconds =
                              Option.value
                                args.ws_max_clock_skew_seconds
                                ~default:
                                  default_max_clock_skew_seconds;
                          }))
              | Error e -> Error e))
    | None ->
        if
          args.ws_token_file <> None
          || args.ws_token_sha256 <> None
          || args.ws_shared_secret_file <> None
          || args.ws_issuer <> None
          || args.ws_audience <> None
          || args.ws_max_clock_skew_seconds <> None
        then
          Error
            "websocket auth flags require `--ws-auth \
             capability-token` or `--ws-auth signed-bearer-token`"
        else Ok None

  (* Loaded policy; secrets loaded once, file changes do not
     update an existing policy. *)
  type policy =
    | No_auth
    | Capability_policy of { token_sha256 : string }
    | Signed_bearer_policy of {
        shared_secret : string;
        issuer : string option;
        audience : string option;
        max_clock_skew_seconds : int;
      }

  let read_trimmed_secret ~path ~read_result =
    match read_result with
    | Error error ->
        Error
          (Printf.sprintf
             "failed to read websocket auth secret %s: %s" path
             error)
    | Ok raw ->
        let trimmed = trim raw in
        if trimmed = "" then
          Error
            (Printf.sprintf
               "websocket auth secret %s must not be empty" path)
        else Ok trimmed

  let validate_signed_bearer_secret ~path secret =
    if String.length secret < min_signed_bearer_secret_bytes then
      Error
        (Printf.sprintf
           "signed websocket bearer secret %s must be at least %d \
            bytes"
           path min_signed_bearer_secret_bytes)
    else Ok ()

  let sha256_bytes input =
    Codex_transport.hex_to_bytes (Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex input)

  let policy_of_config ~read_file = function
    | None -> Ok No_auth
    | Some (Capability (Token_file path)) -> (
        match read_trimmed_secret ~path ~read_result:(read_file path) with
        | Ok token ->
            Ok
              (Capability_policy
                 { token_sha256 = sha256_bytes token })
        | Error e -> Error e)
    | Some (Capability (Token_sha256 digest)) ->
        Ok (Capability_policy { token_sha256 = digest })
    | Some
        (Signed_bearer
          { shared_secret_file; issuer; audience;
            max_clock_skew_seconds }) -> (
        match
          read_trimmed_secret ~path:shared_secret_file
            ~read_result:(read_file shared_secret_file)
        with
        | Error e -> Error e
        | Ok secret -> (
            match
              validate_signed_bearer_secret
                ~path:shared_secret_file secret
            with
            | Error e -> Error e
            | Ok () ->
                Ok
                  (Signed_bearer_policy
                     {
                       shared_secret = secret;
                       issuer;
                       audience;
                       max_clock_skew_seconds;
                     })))

  let is_unauthenticated_non_loopback ~is_loopback policy =
    (not is_loopback) && policy = No_auth

  type auth_error = { status_code : int; message : string }

  let unauthorized message = { status_code = 401; message }

  (* bearer_token_from_headers *)
  let bearer_token authorization =
    match authorization with
    | None -> Error (unauthorized "missing websocket bearer token")
    | Some header -> (
        match String.index_opt header ' ' with
        | None ->
            Error (unauthorized invalid_authorization_header_message)
        | Some space ->
            let scheme = String.sub header 0 space in
            let token =
              trim
                (String.sub header (space + 1)
                   (String.length header - space - 1))
            in
            if String.lowercase_ascii scheme <> "bearer" then
              Error
                (unauthorized invalid_authorization_header_message)
            else if token = "" then
              Error
                (unauthorized invalid_authorization_header_message)
            else Ok token)

  let constant_time_eq a b =
    if String.length a <> String.length b then false
    else
      let diff = ref 0 in
      String.iteri
        (fun i c ->
          diff := !diff lor (Char.code c lxor Char.code b.[i]))
        a;
      !diff = 0

  (* HMAC-SHA256 (HS256 JWT verification). *)
  let hmac_sha256 ~key message =
    let key =
      if String.length key > 64 then sha256_bytes key else key
    in
    let key =
      key ^ String.make (64 - String.length key) '\000'
    in
    let xor_with byte =
      String.map
        (fun c -> Char.chr (Char.code c lxor byte))
        key
    in
    sha256_bytes
      (xor_with 0x5c
      ^ sha256_bytes (xor_with 0x36 ^ message))

  let base64url_decode input =
    let value c =
      match c with
      | 'A' .. 'Z' -> Char.code c - Char.code 'A'
      | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
      | '0' .. '9' -> Char.code c - Char.code '0' + 52
      | '-' -> 62
      | '_' -> 63
      | _ -> -1
    in
    let buf = Buffer.create (String.length input * 3 / 4) in
    let acc = ref 0 and bits = ref 0 and valid = ref true in
    String.iter
      (fun c ->
        if c = '=' then ()
        else
          let v = value c in
          if v < 0 then valid := false
          else begin
            acc := (!acc lsl 6) lor v;
            bits := !bits + 6;
            if !bits >= 8 then begin
              bits := !bits - 8;
              Buffer.add_char buf
                (Char.chr ((!acc lsr !bits) land 0xff))
            end
          end)
      input;
    if !valid then Some (Buffer.contents buf) else None

  type jwt_claims = {
    exp : int;
    nbf : int option;
    iss : string option;
    aud : string list option;
  }

  (* decode_jwt_claims: HS256 only, spec-claim validation off
     (exp/nbf/aud checked manually in validate_jwt_claims). *)
  let decode_jwt_claims ~token ~shared_secret =
    match split_on_char '.' token with
    | [ header_b64; payload_b64; signature_b64 ] -> (
        let signing_input = header_b64 ^ "." ^ payload_b64 in
        match
          ( base64url_decode header_b64,
            base64url_decode payload_b64,
            base64url_decode signature_b64 )
        with
        | Some header, Some payload, Some signature -> (
            let alg_ok =
              match J.parse header with
              | Ok json -> J.string_field "alg" json = Some "HS256"
              | Error _ -> false
            in
            let expected =
              hmac_sha256 ~key:shared_secret signing_input
            in
            if
              (not alg_ok)
              || not (constant_time_eq expected signature)
            then Error (unauthorized "invalid websocket jwt")
            else
              match J.parse payload with
              | Ok json -> (
                  match opt_int_field "exp" json with
                  | Some exp ->
                      Ok
                        {
                          exp;
                          nbf = opt_int_field "nbf" json;
                          iss = J.string_field "iss" json;
                          aud =
                            (match J.find "aud" json with
                            | Some (J.String single) -> Some [ single ]
                            | Some (J.Array _ as values) ->
                                json_string_list values
                            | _ -> None);
                        }
                  | None ->
                      Error (unauthorized "invalid websocket jwt"))
              | Error _ -> Error (unauthorized "invalid websocket jwt"))
        | _ -> Error (unauthorized "invalid websocket jwt"))
    | _ -> Error (unauthorized "invalid websocket jwt")

  let audience_matches aud expected =
    match aud with
    | Some values -> List.mem expected values
    | None -> false

  let validate_jwt_claims claims ~issuer ~audience
      ~max_clock_skew_seconds ~now =
    if now > claims.exp + max_clock_skew_seconds then
      Error (unauthorized "expired websocket jwt")
    else if
      match claims.nbf with
      | Some nbf -> now < nbf - max_clock_skew_seconds
      | None -> false
    then Error (unauthorized "websocket jwt is not valid yet")
    else if
      match issuer with
      | Some expected -> claims.iss <> Some expected
      | None -> false
    then Error (unauthorized "websocket jwt issuer mismatch")
    else if
      match audience with
      | Some expected -> not (audience_matches claims.aud expected)
      | None -> false
    then Error (unauthorized "websocket jwt audience mismatch")
    else Ok ()

  (* authorize_upgrade: no policy permits all; expiry/revocation
     are not enforced after establishment. *)
  let authorize_upgrade policy ~authorization ~now =
    match policy with
    | No_auth -> Ok ()
    | Capability_policy { token_sha256 } -> (
        match bearer_token authorization with
        | Error e -> Error e
        | Ok token ->
            if constant_time_eq token_sha256 (sha256_bytes token)
            then Ok ()
            else
              Error (unauthorized "invalid websocket bearer token"))
    | Signed_bearer_policy
        { shared_secret; issuer; audience; max_clock_skew_seconds }
      -> (
        match bearer_token authorization with
        | Error e -> Error e
        | Ok token -> (
            match decode_jwt_claims ~token ~shared_secret with
            | Error e -> Error e
            | Ok claims ->
                validate_jwt_claims claims ~issuer ~audience
                  ~max_clock_skew_seconds ~now))
end

(* ================================================================= *)
(* 17. MCP streamable HTTP + OAuth surface                           *)
(* ================================================================= *)

module Mcp_http_oauth = struct
  (* Transport classification + startup warning reasons
     (rmcp_client.rs): HTTP startup warnings are gated once and
     never include the endpoint URL (may carry credentials). *)
  let transport_name = function
    | `Stdio -> "stdio"
    | `Streamable_http -> "http"

  let startup_warning_reason ~is_authentication_required
      ~http_status ~detail =
    if is_authentication_required then
      "authentication required; sign in to the MCP server"
    else if http_status = Some 403 then "HTTP 403 Forbidden"
    else if http_status = Some 404 then "HTTP 404 Not Found"
    else if http_status <> None then "HTTP response error"
    else if contains_sub detail "certificate" then
      "TLS certificate error"
    else if contains_sub detail "dns error" then "DNS lookup failed"
    else if contains_sub detail "Connection refused" then
      "connection refused"
    else if contains_sub detail "http/request failed" then
      "HTTP request failed"
    else if contains_sub detail "timed out" then "startup timed out"
    else "initialization failed"

  (* make_rmcp_client validation wording, in check order. *)
  let executor_only_transport_error server_name =
    Printf.sprintf
      "executor-discovered MCP server '%s' requires a remote HTTP \
       transport without host environment headers or helpers"
      server_name

  let request_preparation_error =
    "MCP request preparation requires host-local HTTP"

  let in_process_auth_error server_name =
    Printf.sprintf
      "in-process authentication for MCP server `%s` requires \
       host-local HTTP and no other credentials"
      server_name

  let ema_requires_owner_error =
    "enterprise MCP requires a thread with an account owner"

  let executor_chatgpt_auth_error server_name =
    Printf.sprintf
      "executor-owned MCP server `%s` cannot use hosted ChatGPT \
       authentication; configure executor-owned credentials instead"
      server_name

  let invalid_parent_socket_error =
    "invalid parent socket protocol mode"

  let non_local_stdio_error =
    "non-local stdio MCP servers resolve an environment before \
     launch"

  let desktop_mcp_error =
    "Desktop MCP requires a local, authenticated codex_app server"

  let desktop_mcp_url_prefix = "codex-desktop://"
  let desktop_mcp_placeholder_url = "http://127.0.0.1:0/mcp"

  let non_local_http_no_environment_error server_name =
    Printf.sprintf
      "non-local HTTP MCP server `%s` did not resolve an execution \
       environment"
      server_name

  (* Redirect mode selection: request-auth/hook disables, agent
     plugins use AgentPluginV1, otherwise Legacy. *)
  type redirect_mode = Redirect_disabled | Agent_plugin_v1 | Legacy

  let redirect_mode ~has_request_auth ~has_hook ~is_agent_plugin =
    if has_request_auth || has_hook then Redirect_disabled
    else if is_agent_plugin then Agent_plugin_v1
    else Legacy

  (* Bearer token source: provided by the HTTP client itself vs
     resolved from env/config. *)
  type bearer_token_source =
    | Provided_by_http_client
    | Resolved of string

  (* Streamable HTTP wire semantics (MCP 2025-06-18): POST
     JSON-RPC with Accept: application/json, text/event-stream;
     Mcp-Session-Id assigned by the server on initialize and
     echoed afterwards; 202 for notifications; GET opens the
     server->client SSE stream (405 when unsupported); DELETE
     terminates the session (404 = already gone, re-initialize);
     401 carries WWW-Authenticate resource_metadata for OAuth
     discovery. *)
  let accept_header = "application/json, text/event-stream"
  let session_id_header = "Mcp-Session-Id"
  let protocol_version_header = "MCP-Protocol-Version"
  let www_authenticate_header = "WWW-Authenticate"

  type http_response_class =
    | Json_response
    | Sse_stream
    | Accepted_no_body
    | Session_gone_reinitialize
    | Method_not_allowed_no_stream
    | Unauthorized_discover_oauth
    | Forbidden
    | Http_error of int

  let classify_http_response ~status ~content_type =
    match status with
    | 200 -> (
        match content_type with
        | Some ct when contains_sub ct "text/event-stream" ->
            Sse_stream
        | _ -> Json_response)
    | 202 -> Accepted_no_body
    | 401 -> Unauthorized_discover_oauth
    | 403 -> Forbidden
    | 404 -> Session_gone_reinitialize
    | 405 -> Method_not_allowed_no_stream
    | other -> Http_error other

  (* OAuth discovery: parse resource_metadata from
     WWW-Authenticate, then protected-resource metadata ->
     authorization server -> authorization/token endpoints,
     PKCE S256 (codex_appserver_turn_metadata_mcp_remote_semantics.pkce_challenge), dynamic client
     registration when no client id is configured. *)
  let resource_metadata_url www_authenticate =
    let needle = "resource_metadata=\"" in
    let rec search i =
      if i + String.length needle > String.length www_authenticate
      then None
      else if
        String.sub www_authenticate i (String.length needle)
        = needle
      then
        let start = i + String.length needle in
        match String.index_from_opt www_authenticate start '"' with
        | Some stop ->
            Some
              (String.sub www_authenticate start (stop - start))
        | None -> None
      else search (i + 1)
    in
    search 0

  type oauth_metadata = {
    authorization_endpoint : string option;
    token_endpoint : string option;
    registration_endpoint : string option;
    scopes_supported : string list;
  }

  let oauth_metadata_of_json json =
    {
      authorization_endpoint =
        J.string_field "authorization_endpoint" json;
      token_endpoint = J.string_field "token_endpoint" json;
      registration_endpoint =
        J.string_field "registration_endpoint" json;
      scopes_supported =
        (match J.find "scopes_supported" json with
        | Some value ->
            Option.value (json_string_list value) ~default:[]
        | None -> []);
    }

  (* Authorization request parameters (PKCE S256). *)
  let authorization_params ~client_id ~redirect_uri ~scope ~state
      ~code_challenge ~resource =
    let params =
      [
        ("response_type", "code");
        ("client_id", client_id);
        ("redirect_uri", redirect_uri);
        ("code_challenge", code_challenge);
        ("code_challenge_method", "S256");
        ("state", state);
      ]
    in
    let params =
      match scope with
      | Some scope -> params @ [ ("scope", scope) ]
      | None -> params
    in
    match resource with
    | Some resource -> params @ [ ("resource", resource) ]
    | None -> params

  (* Token refresh decision: refresh when expired/near expiry and
     a refresh token exists; AuthorizationRequired is the
     authentication-required startup classification. *)
  type oauth_refresh_decision =
    | Use_cached_token
    | Refresh_token
    | Authorization_required

  let oauth_refresh_decision ~has_token ~expires_at ~now
      ~has_refresh_token =
    if has_token && expires_at > now + 60 then Use_cached_token
    else if has_refresh_token then Refresh_token
    else Authorization_required

  (* auth.rs McpRequestAuth session: owner key binds headers to
     an account owner; a changed owner needs refresh before the
     next request. *)
  type request_auth_session = {
    owner_key : string;
    mutable current_owner_key : string;
  }

  let needs_owner_refresh session =
    session.owner_key <> session.current_owner_key

  (* Discovery tags: protocol flag + transport. *)
  let discovery_tags ~protocol_mode ~transport =
    let enabled =
      match protocol_mode with
      | "v20260728" -> "true"
      | _ -> "false"
    in
    [ ("protocol_flag_enabled", enabled); ("transport", transport) ]
end

(* ================================================================= *)
(* 18. processors semantics: command/exec sessions, compaction,      *)
(*     review, mcp_event_stream                                      *)
(* ================================================================= *)

module Processors_semantics = struct
  (* command_exec.rs constants + validation wording. *)
  let exec_timeout_exit_code = 124
  let output_chunk_size_hint = 64 * 1024
  let control_channel_capacity = 32

  let streaming_requires_process_id_error =
    "command/exec tty or streaming requires a client-supplied \
     processId"

  let windows_streaming_error =
    "streaming command/exec is not supported with windows sandbox"

  let windows_custom_cap_error =
    "custom outputBytesCap is not supported with windows sandbox"

  let duplicate_process_id_error repr =
    Printf.sprintf "duplicate active command/exec process id: %s"
      repr

  let command_empty_error = "command must not be empty"

  let invalid_cwd_error error =
    Printf.sprintf "invalid command cwd: %s" error

  let failed_spawn_error error =
    Printf.sprintf "failed to spawn command: %s" error

  let exec_failed_error error =
    Printf.sprintf "exec failed: %s" error

  let write_requires_delta_error =
    "command/exec/write requires deltaBase64 or closeStdin"

  let invalid_delta_base64_error error =
    Printf.sprintf "invalid deltaBase64: %s" error

  let no_active_command_error repr =
    Printf.sprintf "no active command/exec for process id %s" repr

  let windows_control_error =
    "command/exec/write, command/exec/terminate, and \
     command/exec/resize are not supported for windows sandbox \
     processes"

  let stdin_not_streaming_error =
    "stdin streaming is not enabled for this command/exec"

  let stdin_closed_error = "stdin is already closed"

  let resize_pty_error error =
    Printf.sprintf "failed to resize PTY: %s" error

  let terminal_size_error =
    "command/exec size rows and cols must be greater than 0"

  let no_longer_running_error repr =
    Printf.sprintf "command/exec %s is no longer running" repr

  (* InternalProcessId error_repr: generated is the bare number,
     client ids are JSON-quoted. *)
  type internal_process_id = Generated of int | Client of string

  let process_id_error_repr = function
    | Generated id -> string_of_int id
    | Client id -> J.to_string (J.String id)

  let terminal_size_of_protocol ~rows ~cols =
    if rows = 0 || cols = 0 then Error terminal_size_error
    else Ok (rows, cols)

  (* Start validation order. *)
  let validate_start ~process_id ~tty ~stream_stdin
      ~stream_stdout_stderr ~is_windows_sandbox
      ~output_bytes_cap_is_default =
    if
      process_id = None
      && (tty || stream_stdin || stream_stdout_stderr)
    then Error streaming_requires_process_id_error
    else if
      is_windows_sandbox
      && (tty || stream_stdin || stream_stdout_stderr)
    then Error windows_streaming_error
    else if is_windows_sandbox && not output_bytes_cap_is_default
    then Error windows_custom_cap_error
    else Ok ()

  (* tty implies both streaming directions. *)
  let effective_streaming ~tty ~stream_stdin ~stream_stdout_stderr =
    (tty || stream_stdin, tty || stream_stdout_stderr)

  (* Output cap accounting: cap reached truncates and stops
     collecting (spawn_process_output). *)
  let apply_output_cap ~cap ~collected chunk =
    match cap with
    | None -> (collected ^ chunk, false)
    | Some cap ->
        let room = cap - String.length collected in
        if room <= 0 then (collected, true)
        else if String.length chunk <= room then
          (collected ^ chunk, false)
        else (collected ^ String.sub chunk 0 room, true)

  (* Timeout vs cancellation: timeout reports exit 124,
     cancellation reports the cancellation without the timeout
     code (command_exec tests). *)
  type exec_expiration = Expired_timeout | Expired_cancelled

  let expiration_exit_code = function
    | Expired_timeout -> Some exec_timeout_exit_code
    | Expired_cancelled -> None

  (* Compaction surface: thread/compact/start starts a compaction
     turn; completion surfaces as thread/compacted.  Core runs
     the summarization; the state machine is: idle -> compacting
     -> compacted/failed, concurrent starts join the in-flight
     compaction. *)
  type compaction_state =
    | Compaction_idle
    | Compaction_running of string (* turn id *)
    | Compaction_done
    | Compaction_failed of string

  let compaction_start state ~turn_id =
    match state with
    | Compaction_running existing -> (state, existing, false)
    | _ -> (Compaction_running turn_id, turn_id, true)

  let compaction_finish state ~success ~error =
    match state with
    | Compaction_running _ ->
        if success then Compaction_done
        else
          Compaction_failed (Option.value error ~default:"")
    | other -> other

  let compacted_notification ~thread_id =
    ( "thread/compacted",
      J.Object [ ("threadId", J.String thread_id) ] )

  (* Review surface: review/start targets (uncommitted changes,
     base branch, commit, custom instructions) and the review
     turn runs on the same or a detached review thread. *)
  type review_target =
    | Uncommitted_changes
    | Base_branch of string
    | Commit of { sha : string; title : string option }
    | Custom of string

  let review_target_of_json json =
    match J.string_field "type" json with
    | Some "uncommittedChanges" -> Ok Uncommitted_changes
    | Some "baseBranch" -> (
        match J.string_field "branch" json with
        | Some branch -> Ok (Base_branch branch)
        | None -> Error "missing field `branch`")
    | Some "commit" -> (
        match J.string_field "sha" json with
        | Some sha ->
            Ok (Commit { sha; title = J.string_field "title" json })
        | None -> Error "missing field `sha`")
    | Some "custom" -> (
        match J.string_field "instructions" json with
        | Some instructions -> Ok (Custom instructions)
        | None -> Error "missing field `instructions`")
    | Some other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of \
              `uncommittedChanges`, `baseBranch`, `commit`, `custom`"
             other)
    | None -> Error "missing field `type`"

  type review_delivery = Inline | Detached

  let review_delivery_of_string = function
    | Some "detached" -> Detached
    | _ -> Inline

  (* mcp_event_stream.rs constants + wording. *)
  let max_event_streams_per_connection = 64
  let max_event_stream_reconnect_attempts = 3
  let event_stream_reconnect_delay_seconds = 1
  let event_stream_startup_timeout_seconds = 90
  let codex_apps_server_name = "codex_apps"

  let event_stream_hosted_only_error =
    "MCP event subscriptions are only supported for hosted apps"

  let event_stream_duplicate_error subscription_id =
    Printf.sprintf "MCP event subscription '%s' already exists"
      subscription_id

  let event_stream_limit_error =
    Printf.sprintf "MCP event subscription limit of %d reached"
      max_event_streams_per_connection

  let event_stream_auth_changed_error =
    "MCP event subscription authentication changed during startup"

  let event_stream_not_subscribed_error thread_id =
    Printf.sprintf "connection is not subscribed to thread '%s'"
      thread_id

  let event_stream_start_failed_error ~server ~error =
    Printf.sprintf "failed to start MCP event stream for '%s': %s"
      server error

  let event_stream_ended_before_active_error =
    "MCP event stream ended before becoming active"

  let event_stream_startup_timeout_error =
    "MCP event stream startup timed out"

  (* Reconnect backoff: 1s << (attempt-1), max 3 attempts, shared
     90s deadline from the first reconnect. *)
  let reconnect_delay_seconds attempt =
    event_stream_reconnect_delay_seconds lsl (attempt - 1)

  type event_stream_state = {
    mutable ready : bool;
    mutable reconnect_attempts : int;
    mutable terminated : bool;
  }

  let make_event_stream_state () =
    { ready = false; reconnect_attempts = 0; terminated = false }

  (* forward_events notification handling: active completes
     startup, terminated ends cleanly, other notifications reset
     the reconnect budget. *)
  let event_stream_observe state method_ =
    if method_ = "notifications/events/active" then begin
      let was_ready = state.ready in
      state.ready <- true;
      if was_ready then `Forward else `Became_active
    end
    else if method_ = "notifications/events/terminated" then begin
      state.terminated <- true;
      `Terminated
    end
    else begin
      state.reconnect_attempts <- 0;
      `Forward
    end

  let event_stream_should_reconnect state =
    state.ready
    && state.reconnect_attempts < max_event_stream_reconnect_attempts
    && not state.terminated

  let terminated_notification =
    ( "notifications/events/terminated", J.Object [] )

  (* Auth-change detection: principal change, watch close, or a
     revision jump > 1 ends the stream. *)
  let auth_changed ~principal_changed ~watch_closed
      ~revision_delta ~principal_is_none_pair =
    principal_changed || watch_closed || principal_is_none_pair
    || revision_delta > 1
end
