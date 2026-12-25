(* Named permission profiles TOML + legacy selection (OCCX-023/046).

   Upstream correspondence (baseline 52baeae):
   - PermissionsToml / PermissionProfileToml / CredentialPermissionsToml
     / CredentialFileRule / WorkspaceRootsToml /
     FilesystemPermissionsToml / FilesystemPermissionToml /
     NetworkToml / NetworkDomainPermissionsToml /
     NetworkUnixSocketPermissionsToml / NetworkMitm* tables,
     resolve_profile + profile_ancestry (extends chain, cycle and
     undefined/built-in-parent errors verbatim), merge_permission_profiles
     (TOML merge, description/extends cleared from parent):
     config/src/permissions_toml.rs
   - PermissionConfig / resolve_permission_config selector precedence /
     translate_legacy_permissions: config/src/permission_config.rs
   - FileSystemAccessMode spellings: protocol/src/permissions.rs
   - NetworkMode: network-proxy/src/config.rs (limited/full)

   Reuse note: ococ lib/permission.ml ruleset is opencode semantics
   (lion criterion); profile evaluation into sandbox policy belongs to
   the sandbox track -- this module is the config-side transcription. *)

module T = Codex_toml
module Ty = Codex_config_toml_types

type filesystem_access_mode = Read | Write | Deny
(* FileSystemAccessMode serde spellings *)

let filesystem_access_mode_of_string = function
  | "read" -> Some Read
  | "write" -> Some Write
  | "deny" -> Some Deny
  | _ -> None

type network_domain_permission = Allow | Deny
type network_unix_socket_permission = Allow_socket | Deny_socket
type network_mode = Limited | Full (* default Full *)

type credential_file_rule = {
  path : string;
  extract : string option;
  url_prefixes : string list;
}

type credential_permissions = {
  mask_files : bool option;
  files : credential_file_rule list option;
}

type permission_profile_toml = {
  description : string option;
  extends : string option;
  workspace_roots : (string * bool) list option;
  filesystem : T.value option; (* FilesystemPermissionsToml raw *)
  network : T.value option; (* NetworkToml raw *)
  credentials : credential_permissions option;
  raw : T.value;
}

let profile_field_names =
  [
    "description";
    "extends";
    "workspace_roots";
    "filesystem";
    "network";
    "credentials";
  ]

let network_toml_field_names =
  [
    "enabled";
    "proxy_url";
    "enable_socks5";
    "transparent_tcp";
    "socks_url";
    "enable_socks5_udp";
    "allow_upstream_proxy";
    "dangerously_allow_non_loopback_proxy";
    "dangerously_allow_all_unix_sockets";
    "mode";
    "domains";
    "unix_sockets";
    "allow_local_binding";
    "mitm";
  ]

let decode_profile raw =
  match raw with
  | T.Table entries ->
      let unknown =
        List.find_opt
          (fun (k, _) -> not (List.mem k profile_field_names))
          entries
      in
      (match unknown with
      | Some (k, _) ->
          Error
            (Printf.sprintf
               "unknown field `%s`, expected one of `description`, \
                `extends`, `workspace_roots`, `filesystem`, `network`, \
                `credentials`"
               k)
      | None ->
          let string_opt k =
            match T.get k raw with
            | Some (T.String s) -> Some s
            | _ -> None
          in
          let workspace_roots =
            match T.get "workspace_roots" raw with
            | Some (T.Table fields) ->
                Some
                  (List.filter_map
                     (fun (k, v) ->
                       match v with
                       | T.Boolean b -> Some (k, b)
                       | _ -> None)
                     fields)
            | _ -> None
          in
          let credentials =
            match T.get "credentials" raw with
            | Some (T.Table _ as t) ->
                let mask_files =
                  match T.get "mask_files" t with
                  | Some (T.Boolean b) -> Some b
                  | _ -> None
                in
                let files =
                  match T.get "files" t with
                  | Some (T.Array xs) ->
                      Some
                        (List.filter_map
                           (fun entry ->
                             match T.get "path" entry with
                             | Some (T.String path) ->
                                 Some
                                   {
                                     path;
                                     extract =
                                       (match T.get "extract" entry with
                                       | Some (T.String s) -> Some s
                                       | _ -> None);
                                     url_prefixes =
                                       (match T.get "url_prefixes" entry with
                                       | Some (T.Array ps) ->
                                           List.filter_map
                                             (function
                                               | T.String s -> Some s
                                               | _ -> None)
                                             ps
                                       | _ -> []);
                                   }
                             | _ -> None)
                           xs)
                  | _ -> None
                in
                Some { mask_files; files }
            | _ -> None
          in
          Ok
            {
              description = string_opt "description";
              extends = string_opt "extends";
              workspace_roots;
              filesystem = T.get "filesystem" raw;
              network = T.get "network" raw;
              credentials;
              raw;
            })
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         PermissionProfileToml" (T.unexpected v))

let is_credentials_only p =
  p.credentials <> None
  && p.description = None && p.extends = None && p.workspace_roots = None
  && p.filesystem = None && p.network = None
  &&
  match p.credentials with
  | Some { mask_files = None; files = None } -> false
  | Some _ -> true
  | None -> false

(* constrain_with: explicit mask_files=false is sticky; file rules append *)
let constrain_credentials self other =
  {
    mask_files =
      (if self.mask_files = Some false then self.mask_files
       else
         match other.mask_files with
         | Some _ as m -> m
         | None -> self.mask_files);
    files =
      (match other.files with
      | Some files -> Some (Option.value self.files ~default:[] @ files)
      | None -> self.files);
  }

type permission_profile_resolution_error =
  | Undefined_profile of { profile_name : string }
  | Undefined_parent of {
      profile_name : string;
      parent_profile_name : string;
    }
  | Unsupported_built_in_parent of {
      profile_name : string;
      parent_profile_name : string;
    }
  | Cycle of { cycle : string list }

let resolution_error_to_string = function
  | Undefined_profile { profile_name } ->
      Printf.sprintf "default_permissions refers to undefined profile `%s`"
        profile_name
  | Undefined_parent { profile_name; parent_profile_name } ->
      Printf.sprintf
        "permissions profile `%s` extends undefined profile `%s`"
        profile_name parent_profile_name
  | Unsupported_built_in_parent { profile_name; parent_profile_name } ->
      Printf.sprintf
        "permissions profile `%s` cannot extend unsupported built-in \
         profile `%s`"
        profile_name parent_profile_name
  | Cycle { cycle } ->
      Printf.sprintf "permissions profile inheritance cycle detected: %s"
        (String.concat " -> " cycle)

(* profile_ancestry: names from profile up to root, cycle detection *)
let profile_ancestry profile_name parent_of =
  let rec go names next =
    match next with
    | None -> Ok names
    | Some name -> (
        let rec find_index i = function
          | [] -> None
          | x :: xs -> if x = name then Some i else find_index (i + 1) xs
        in
        match find_index 0 names with
        | Some start ->
            let rec drop n = function
              | [] -> []
              | _ :: xs as l -> if n = 0 then l else drop (n - 1) xs
            in
            Error (Cycle { cycle = drop start names @ [ name ] })
        | None -> (
            let child =
              match List.rev names with last :: _ -> Some last | [] -> None
            in
            match parent_of name child with
            | Ok parent -> go (names @ [ name ]) parent
            | Error e -> Error e))
  in
  go [] profile_name

(* resolve_profile: merge root..child via TOML merge; parent
   description/extends cleared before each merge *)
let resolve_profile entries profile_name parent_profile =
  let profiles = ref [] in
  let ancestry =
    profile_ancestry (Some profile_name) (fun name child ->
        let found =
          match List.assoc_opt name entries with
          | Some raw -> Some raw
          | None -> parent_profile name
        in
        match found with
        | None ->
            Error
              (match child with
              | None -> Undefined_profile { profile_name = name }
              | Some child
                when String.length name > 0 && name.[0] = ':' ->
                  Unsupported_built_in_parent
                    { profile_name = child; parent_profile_name = name }
              | Some child ->
                  Undefined_parent
                    { profile_name = child; parent_profile_name = name })
        | Some raw -> (
            match decode_profile raw with
            | Error e -> Error (Undefined_profile { profile_name = e })
            | Ok profile ->
                profiles := profile :: !profiles;
                Ok profile.extends))
  in
  match ancestry with
  | Error e -> Error e
  | Ok _ -> (
      match !profiles with
      | [] -> Error (Undefined_profile { profile_name })
      | root :: rest ->
          (* profiles is root-first already (pushed child..root, consed) *)
          (* merge_permission_profiles (permissions_toml.rs): the
             parent's description/extends are cleared before each
             merge, so the result keeps the selected profile's
             declaration metadata (description and extends); when
             both sides declare network domains, domain keys are
             normalize_host-ed first so a child entry overrides a
             differently-spelled parent entry for the same host. *)
          let normalize_domains raw =
            match T.get_path [ "network"; "domains" ] raw with
            | Some (T.Table domains) ->
                let normalized =
                  List.fold_left
                    (fun acc (pattern, permission) ->
                      let pattern =
                        Codex_config_merge.normalize_host pattern
                      in
                      if List.mem_assoc pattern acc then
                        List.map
                          (fun (k, v) ->
                            if k = pattern then (k, permission)
                            else (k, v))
                          acc
                      else acc @ [ (pattern, permission) ])
                    [] domains
                in
                (match raw with
                | T.Table fields ->
                    T.Table
                      (List.map
                         (fun (k, v) ->
                           if k <> "network" then (k, v)
                           else
                             match v with
                             | T.Table network ->
                                 ( k,
                                   T.Table
                                     (List.map
                                        (fun (nk, nv) ->
                                          if nk = "domains" then
                                            (nk, T.Table normalized)
                                          else (nk, nv))
                                        network) )
                             | other -> (k, other))
                         fields)
                | other -> other)
            | _ -> raw
          in
          let has_domains raw =
            match T.get_path [ "network"; "domains" ] raw with
            | Some (T.Table _) -> true
            | _ -> false
          in
          let merged_raw =
            List.fold_left
              (fun acc profile ->
                let parent_raw =
                  match acc with
                  | T.Table fields ->
                      T.Table
                        (List.filter
                           (fun (k, _) ->
                             k <> "description" && k <> "extends")
                           fields)
                  | other -> other
                in
                let parent_raw, child_raw =
                  if has_domains parent_raw && has_domains profile.raw
                  then
                    (normalize_domains parent_raw, normalize_domains profile.raw)
                  else (parent_raw, profile.raw)
                in
                Codex_config_merge.merge_toml_values parent_raw child_raw)
              root.raw rest
          in
          (match decode_profile merged_raw with
          | Ok p -> Ok p
          | Error e -> Error (Undefined_profile { profile_name = e })))

(* network domain helpers *)
let allowed_domains network_raw =
  match T.get_path [ "domains" ] network_raw with
  | Some (T.Table entries) ->
      let allowed =
        List.filter_map
          (fun (pattern, v) ->
            if v = T.String "allow" then Some pattern else None)
          entries
      in
      if allowed = [] then None else Some allowed
  | _ -> None

let denied_domains network_raw =
  match T.get_path [ "domains" ] network_raw with
  | Some (T.Table entries) ->
      let denied =
        List.filter_map
          (fun (pattern, v) ->
            if v = T.String "deny" then Some pattern else None)
          entries
      in
      if denied = [] then None else Some denied
  | _ -> None

let allow_unix_sockets network_raw =
  match T.get_path [ "unix_sockets" ] network_raw with
  | Some (T.Table entries) ->
      List.filter_map
        (fun (path, v) -> if v = T.String "allow" then Some path else None)
        entries
  | _ -> []

(* ---------- permission_config.rs ---------- *)

type permission_config =
  | Legacy of {
      mode : Ty.sandbox_mode;
      workspace_write : Ty.sandbox_workspace_write option;
    }
  | Named of { id : string }

(* Selector precedence: CLI override > session-flags default_permissions
   > last layer (low-to-high) that set either selector > named > legacy *)
let resolve_permission_config ~layers ~sandbox_mode ~default_permissions
    ~workspace_write ~sandbox_mode_override =
  let legacy mode = Legacy { mode; workspace_write } in
  match sandbox_mode_override with
  | Some mode -> Some (legacy mode)
  | None ->
      let named =
        Option.map (fun id -> Named { id }) default_permissions
      in
      let session_named =
        List.exists
          (fun (is_session, _sandbox, named_id) ->
            is_session && named_id <> None)
          layers
      in
      if session_named then named
      else
        let selection =
          List.fold_left
            (fun selection (_is_session, layer_sandbox, layer_named) ->
              let selection =
                if layer_sandbox <> None then
                  Option.map legacy sandbox_mode
                else selection
              in
              if layer_named <> None then named else selection)
            None layers
        in
        (match selection with
        | Some _ as s -> s
        | None -> (
            match named with
            | Some _ as n -> n
            | None -> Option.map legacy sandbox_mode))

type translated_legacy =
  | Profile_read_only
  | Profile_workspace_write of {
      writable_roots : string list;
      network_enabled : bool;
      exclude_tmpdir_env_var : bool;
      exclude_slash_tmp : bool;
    }
  | Profile_disabled

let translate_legacy_permissions mode workspace_write ~platform
    ~windows_sandbox_disabled =
  let effective =
    Ty.effective_sandbox_mode ~platform ~windows_sandbox_disabled mode
  in
  match effective with
  | Ty.Read_only -> Profile_read_only
  | Ty.Danger_full_access -> Profile_disabled
  | Ty.Workspace_write -> (
      match workspace_write with
      | Some (settings : Ty.sandbox_workspace_write) ->
          Profile_workspace_write
            {
              writable_roots = settings.writable_roots;
              network_enabled = settings.network_access;
              exclude_tmpdir_env_var = settings.exclude_tmpdir_env_var;
              exclude_slash_tmp = settings.exclude_slash_tmp;
            }
      | None ->
          Profile_workspace_write
            {
              writable_roots = [];
              network_enabled = false;
              exclude_tmpdir_env_var = false;
              exclude_slash_tmp = false;
            })
