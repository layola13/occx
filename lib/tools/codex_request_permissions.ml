(* request_permissions full semantics (tools side of the
   cross-line session wiring).
   Upstream: protocol/src/request_permissions.rs (wire types),
   protocol/src/models.rs (AdditionalPermissionProfile /
   FileSystemPermissions / NetworkPermissions),
   protocol/src/permissions.rs (FileSystemPath / access modes /
   special paths), core/src/tools/handlers/request_permissions.rs
   (PreparedPermissionRequest::parse, handler, hook-input rewrite,
   environments_for_input, resolve_permission_path_strings),
   sandboxing/src/policy_transforms.rs (normalize / merge /
   intersect additional permissions, transcribed here at the
   profile level because the tools library must not depend on
   the sandbox line; the sandbox line owns the policy objects),
   core/src/session/mod.rs request_permissions_for_environment /
   answer_permissions / normalize_request_permissions_response /
   record_granted_request_permissions_for_turn, and
   core/src/session/prompts.rs (PendingRequestPermissions,
   bind-once reply handle, take filters cancelled requests).
   Spec construction stays in codex_exec.ml
   (create_request_permissions_tool); argument reshaping there is
   superseded by the typed preparation here.
   ococ reuse: the approval gate is the stage-1 hybrid of
   CONTRACT.md section 9 — ococ lib/permission.ml reply type
   (Once | Always | Reject, last-match Allow/Deny/Ask ruleset)
   is the interaction engine; [hybrid_reply_to_decision] is the
   mapping onto codex ReviewDecision wording. The synchronous
   pipe-as-oneshot waiter is the same plumbing as
   codex_request_user_input.ml. Everything else is
   re-transcribed: ococ permission names/semantics do not leak
   into the wire shapes. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry
module Exec = Codex_exec

(* ---- protocol wire types ---- *)

type grant_scope = Turn | Session

let grant_scope_to_string = function Turn -> "turn" | Session -> "session"

let grant_scope_of_string = function
  | "turn" -> Some Turn
  | "session" -> Some Session
  | _ -> None

type access_mode = Read | Write | Deny

(* FileSystemAccessMode: "none" is a legacy input alias for Deny *)
let access_mode_of_string = function
  | "read" -> Some Read
  | "write" -> Some Write
  | "deny" | "none" -> Some Deny
  | _ -> None

let access_mode_to_string = function
  | Read -> "read"
  | Write -> "write"
  | Deny -> "deny"

let access_can_read = function Deny -> false | Read | Write -> true
let access_can_write = function Write -> true | Read | Deny -> false

(* FileSystemSpecialPath, serde tag "kind", snake_case *)
type special_path =
  | Inherited_metadata of { source : string }
  | Root
  | Minimal
  | Project_roots of { subpath : string option }
  | Tmpdir
  | Slash_tmp
  | Unknown_special of { path : string; subpath : string option }

(* FileSystemPath, serde tag "type", snake_case *)
type fs_path =
  | Path of string
  | Glob_pattern of string
  | Special of special_path

type fs_entry = {
  path : fs_path;
  access : access_mode;
  missing_path_behavior : string option; (* only "skip" upstream *)
}

type file_system_permissions = {
  entries : fs_entry list;
  glob_scan_max_depth : int option; (* NonZeroUsize *)
}

type network_permissions = { enabled : bool option }

(* RequestPermissionProfile / AdditionalPermissionProfile: the
   two are field-identical upstream and convert freely. *)
type profile = {
  network : network_permissions option;
  file_system : file_system_permissions option;
}

let empty_profile = { network = None; file_system = None }

let profile_is_empty profile =
  profile.network = None && profile.file_system = None

let network_is_empty network = network.enabled = None
let file_system_is_empty fs = fs.entries = []

type args = {
  environment_id : string option;
  reason : string option;
  permissions : profile;
}

type response = {
  permissions : profile;
  scope : grant_scope;
  strict_auto_review : bool;
}

let empty_response =
  { permissions = empty_profile; scope = Turn; strict_auto_review = false }

(* RequestPermissionsEvent: reply_id is serde-skip (local
   correlation only, a serialized event cannot address a
   waiter); environmentId is the serialized spelling. *)
type event = {
  reply_id : string option;
  call_id : string;
  turn_id : string;
  environment_id : string option;
  started_at_ms : int;
  reason : string option;
  permissions : profile;
  cwd : string option;
}

(* ---- JSON codecs (serde field order / skip rules) ---- *)

let special_path_to_json = function
  | Inherited_metadata { source } ->
      Json.Object
        [ ("kind", Json.String "inherited_metadata"); ("source", Json.String source) ]
  | Root -> Json.Object [ ("kind", Json.String "root") ]
  | Minimal -> Json.Object [ ("kind", Json.String "minimal") ]
  | Project_roots { subpath } ->
      Json.Object
        (( "kind", Json.String "project_roots" )
        :: (match subpath with
            | None -> []
            | Some subpath -> [ ("subpath", Json.String subpath) ]))
  | Tmpdir -> Json.Object [ ("kind", Json.String "tmpdir") ]
  | Slash_tmp -> Json.Object [ ("kind", Json.String "slash_tmp") ]
  | Unknown_special { path; subpath } ->
      Json.Object
        (( "kind", Json.String "unknown" )
        :: ("path", Json.String path)
        :: (match subpath with
            | None -> []
            | Some subpath -> [ ("subpath", Json.String subpath) ]))

let fs_path_to_json = function
  | Path path ->
      Json.Object [ ("type", Json.String "path"); ("path", Json.String path) ]
  | Glob_pattern pattern ->
      Json.Object
        [ ("type", Json.String "glob_pattern"); ("pattern", Json.String pattern) ]
  | Special value ->
      Json.Object
        [ ("type", Json.String "special"); ("value", special_path_to_json value) ]

let fs_entry_to_json entry =
  Json.Object
    (( "path", fs_path_to_json entry.path )
    :: ("access", Json.String (access_mode_to_string entry.access))
    :: (match entry.missing_path_behavior with
        | None -> []
        | Some behavior -> [ ("missing_path_behavior", Json.String behavior) ]))

let profile_to_json profile =
  Json.Object
    [
      ( "network",
        match profile.network with
        | None -> Json.Null
        | Some network ->
            Json.Object
              [
                ( "enabled",
                  match network.enabled with
                  | None -> Json.Null
                  | Some enabled -> Json.Bool enabled );
              ] );
      ( "file_system",
        match profile.file_system with
        | None -> Json.Null
        | Some fs ->
            Json.Object
              [
                ("entries", Json.Array (List.map fs_entry_to_json fs.entries));
                ( "glob_scan_max_depth",
                  match fs.glob_scan_max_depth with
                  | None -> Json.Null
                  | Some depth -> Json.Int depth );
              ] );
    ]

let response_to_json (response : response) =
  Json.Object
    (( "permissions", profile_to_json response.permissions )
    :: ("scope", Json.String (grant_scope_to_string response.scope))
    :: (if response.strict_auto_review then
          [ ("strict_auto_review", Json.Bool true) ]
        else []))

let event_to_json event =
  Json.Object
    (( "call_id", Json.String event.call_id )
    :: ("turn_id", Json.String event.turn_id)
    :: (match event.environment_id with
        | None -> []
        | Some id -> [ ("environmentId", Json.String id) ])
    @ ("started_at_ms", Json.Int event.started_at_ms)
    :: (match event.reason with
        | None -> []
        | Some reason -> [ ("reason", Json.String reason) ])
    @ ("permissions", profile_to_json event.permissions)
    :: (match event.cwd with
        | None -> []
        | Some cwd -> [ ("cwd", Json.String cwd) ]))

let parse_error err = "failed to parse function arguments: " ^ err

let special_path_of_json json =
  match Json.member "kind" json with
  | Some (Json.String "inherited_metadata") -> (
      match Json.member "source" json with
      | Some (Json.String source) -> Ok (Inherited_metadata { source })
      | _ -> Error "missing field `source`")
  | Some (Json.String "root") -> Ok Root
  | Some (Json.String "minimal") -> Ok Minimal
  | Some (Json.String "project_roots" | Json.String "current_working_directory") ->
      let subpath =
        match Json.member "subpath" json with
        | Some (Json.String subpath) -> Some subpath
        | _ -> None
      in
      Ok (Project_roots { subpath })
  | Some (Json.String "tmpdir") -> Ok Tmpdir
  | Some (Json.String "slash_tmp") -> Ok Slash_tmp
  | Some (Json.String "unknown") -> (
      match Json.member "path" json with
      | Some (Json.String path) ->
          let subpath =
            match Json.member "subpath" json with
            | Some (Json.String subpath) -> Some subpath
            | _ -> None
          in
          Ok (Unknown_special { path; subpath })
      | _ -> Error "missing field `path`")
  | Some (Json.String other) ->
      (* forward compatibility: unknown tokens stay representable *)
      let subpath =
        match Json.member "subpath" json with
        | Some (Json.String subpath) -> Some subpath
        | _ -> None
      in
      Ok (Unknown_special { path = other; subpath })
  | _ -> Error "missing field `kind`"

let fs_path_of_json json =
  match Json.member "type" json with
  | Some (Json.String "path") -> (
      match Json.member "path" json with
      | Some (Json.String path) -> Ok (Path path)
      | _ -> Error "missing field `path`")
  | Some (Json.String "glob_pattern") -> (
      match Json.member "pattern" json with
      | Some (Json.String pattern) -> Ok (Glob_pattern pattern)
      | _ -> Error "missing field `pattern`")
  | Some (Json.String "special") -> (
      match Json.member "value" json with
      | Some value -> (
          match special_path_of_json value with
          | Ok special -> Ok (Special special)
          | Error _ as e -> e)
      | None -> Error "missing field `value`")
  | Some (Json.String other) ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `path`, `glob_pattern`, \
            `special`"
           other)
  | _ -> Error "missing field `type`"

let fs_entry_of_json json =
  match Json.member "path" json with
  | None -> Error "missing field `path`"
  | Some path_json -> (
      match fs_path_of_json path_json with
      | Error _ as e -> e
      | Ok path -> (
          match Json.member "access" json with
          | Some (Json.String access) -> (
              match access_mode_of_string access with
              | None ->
                  Error
                    (Printf.sprintf
                       "unknown variant `%s`, expected one of `read`, \
                        `write`, `deny`"
                       access)
              | Some access ->
                  let missing_path_behavior =
                    match Json.member "missing_path_behavior" json with
                    | Some (Json.String behavior) -> Some behavior
                    | _ -> None
                  in
                  Ok { path; access; missing_path_behavior })
          | _ -> Error "missing field `access`"))

(* deny_unknown_fields on RequestPermissionProfile *)
let profile_of_json json =
  match json with
  | Json.Object fields -> (
      match
        List.find_opt
          (fun (name, _) -> name <> "network" && name <> "file_system")
          fields
      with
      | Some (name, _) -> Error (Printf.sprintf "unknown field `%s`" name)
      | None ->
          let network =
            match Json.member "network" json with
            | None | Some Json.Null -> Ok None
            | Some (Json.Object _ as value) ->
                let enabled =
                  match Json.member "enabled" value with
                  | Some (Json.Bool enabled) -> Some enabled
                  | _ -> None
                in
                Ok (Some { enabled })
            | Some _ -> Error "invalid type for field `network`"
          in
          let file_system =
            match Json.member "file_system" json with
            | None | Some Json.Null -> Ok None
            | Some (Json.Object _ as value) -> (
                let entries =
                  match Json.member "entries" value with
                  | None | Some Json.Null -> Ok []
                  | Some (Json.Array items) ->
                      let rec go acc = function
                        | [] -> Ok (List.rev acc)
                        | item :: rest -> (
                            match fs_entry_of_json item with
                            | Ok entry -> go (entry :: acc) rest
                            | Error _ as e -> e)
                      in
                      go [] items
                  | Some _ -> Error "invalid type for field `entries`"
                in
                match entries with
                | Error _ as e -> e
                | Ok entries ->
                    let glob_scan_max_depth =
                      match Json.member "glob_scan_max_depth" value with
                      | Some (Json.Int depth) when depth > 0 -> Some depth
                      | _ -> None
                    in
                    Ok (Some { entries; glob_scan_max_depth }))
            | Some _ -> Error "invalid type for field `file_system`"
          in
          (match (network, file_system) with
           | Ok network, Ok file_system -> Ok { network; file_system }
           | Error e, _ | _, Error e -> Error e))
  | _ -> Error "invalid type for permission profile"

let response_of_json json =
  match Json.member "permissions" json with
  | None -> Error "missing field `permissions`"
  | Some permissions_json -> (
      match profile_of_json permissions_json with
      | Error _ as e -> e
      | Ok permissions ->
          let scope =
            match Json.member "scope" json with
            | Some (Json.String scope) -> (
                match grant_scope_of_string scope with
                | Some scope -> Ok scope
                | None ->
                    Error
                      (Printf.sprintf
                         "unknown variant `%s`, expected one of `turn`, \
                          `session`"
                         scope))
            | _ -> Ok Turn
          in
          (match scope with
           | Error _ as e -> e
           | Ok scope ->
               let strict_auto_review =
                 match Json.member "strict_auto_review" json with
                 | Some (Json.Bool value) -> value
                 | _ -> false
               in
               Ok { permissions; scope; strict_auto_review }))

(* ---- policy transforms (sandboxing/src/policy_transforms.rs) ---- *)

type policy_context = {
  cwd : string;
  user_home_dir : string option;
  workspace_roots : string list;
  temporary_directories : string list option;
}

let normalize_additional_permissions profile =
  let network =
    match profile.network with
    | Some network when not (network_is_empty network) -> Some network
    | _ -> None
  in
  match profile.file_system with
  | None -> Ok { network; file_system = None }
  | Some fs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | entry :: rest ->
            if
              (match entry.path with Glob_pattern _ -> true | _ -> false)
              && entry.access <> Deny
            then
              Error
                "glob file system permissions only support deny-read entries"
            else if List.mem entry acc then go acc rest
            else go (entry :: acc) rest
      in
      (match go [] fs.entries with
       | Error _ as e -> e
       | Ok entries ->
           let fs = { fs with entries } in
           Ok
             {
               network;
               file_system =
                 (if file_system_is_empty fs then None else Some fs);
             })

(* Path convention inference, POSIX subset: an absolute POSIX
   path has a convention; a Windows drive/UNC spelling does not
   match a POSIX cwd and vice versa. *)
let infer_path_convention path =
  if String.length path >= 1 && path.[0] = '/' then Some `Posix
  else if
    String.length path >= 3
    && path.[1] = ':'
    && (path.[2] = '\\' || path.[2] = '/')
  then Some `Windows
  else if String.length path >= 2 && path.[0] = '\\' && path.[1] = '\\' then
    Some `Windows
  else None

let normalize_additional_permissions_with_context profile context =
  match normalize_additional_permissions profile with
  | Error _ as e -> e
  | Ok normalized -> (
      match normalized.file_system with
      | None -> Ok normalized
      | Some fs ->
          let cwd_convention = infer_path_convention context.cwd in
          let rec check = function
            | [] -> Ok normalized
            | entry :: rest -> (
                match entry.path with
                | Path path ->
                    if infer_path_convention path <> cwd_convention then
                      Error
                        (Printf.sprintf
                           "permission path `%s` does not match executor \
                            cwd `%s`"
                           path context.cwd)
                    else check rest
                | Glob_pattern _ | Special _ -> check rest)
          in
          check fs.entries)

let effective_glob_scan_depth entries depth =
  if
    List.exists
      (fun entry ->
        entry.access = Deny
        && match entry.path with Glob_pattern _ -> true | _ -> false)
      entries
  then Some (match depth with Some depth -> `Bounded depth | None -> `Unbounded)
  else None

let merge_glob_scan_max_depth left_entries left_depth right_entries right_depth =
  match
    ( effective_glob_scan_depth left_entries left_depth,
      effective_glob_scan_depth right_entries right_depth )
  with
  | Some `Unbounded, _ | _, Some `Unbounded -> None
  | Some (`Bounded left), Some (`Bounded right) -> Some (max left right)
  | Some (`Bounded depth), None | None, Some (`Bounded depth) -> Some depth
  | None, None -> None

let merge_permission_entries base permissions =
  List.fold_left
    (fun acc entry -> if List.mem entry acc then acc else acc @ [ entry ])
    [] (base @ permissions)

let merge_permission_profiles base permissions =
  match permissions with
  | None -> base
  | Some permissions -> (
      match base with
      | None ->
          if profile_is_empty permissions then None else Some permissions
      | Some base ->
          let network =
            match (base.network, permissions.network) with
            | Some { enabled = Some true }, _
            | _, Some { enabled = Some true } ->
                Some { enabled = Some true }
            | _ -> None
          in
          let file_system =
            match (base.file_system, permissions.file_system) with
            | Some base_fs, Some permissions_fs ->
                let fs =
                  {
                    entries =
                      merge_permission_entries base_fs.entries
                        permissions_fs.entries;
                    glob_scan_max_depth =
                      merge_glob_scan_max_depth base_fs.entries
                        base_fs.glob_scan_max_depth permissions_fs.entries
                        permissions_fs.glob_scan_max_depth;
                  }
                in
                if file_system_is_empty fs then None else Some fs
            | Some base_fs, None -> Some base_fs
            | None, Some permissions_fs -> Some permissions_fs
            | None, None -> None
          in
          let merged = { network; file_system } in
          if profile_is_empty merged then None else Some merged)

(* Lexical POSIX path helpers for materialize/intersect. *)
let normalize_posix path =
  let absolute = String.length path > 0 && path.[0] = '/' in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (match acc with _ :: rest -> rest | [] -> acc)
        | part -> part :: acc)
      [] (String.split_on_char '/' path)
  in
  let joined = String.concat "/" (List.rev parts) in
  if absolute then "/" ^ joined else if joined = "" then "." else joined

let join_posix root suffix =
  if String.length suffix > 0 && suffix.[0] = '/' then normalize_posix suffix
  else normalize_posix (root ^ "/" ^ suffix)

let path_is_within ~root path =
  let root = normalize_posix root and path = normalize_posix path in
  root = "/" || path = root
  || (String.length path > String.length root
      && String.sub path 0 (String.length root + 1) = root ^ "/")

let paths_overlap left right =
  path_is_within ~root:left right || path_is_within ~root:right left

let resolve_permission_path context = function
  | Path path -> Some path
  | Glob_pattern _ -> None
  | Special Root ->
      if infer_path_convention context.cwd = Some `Posix then Some "/"
      else None
  | Special (Project_roots { subpath }) -> (
      match context.workspace_roots with
      | [] -> None
      | root :: _ -> (
          match subpath with
          | None -> Some root
          | Some subpath -> Some (join_posix root subpath)))
  | Special Tmpdir -> (
      match context.temporary_directories with
      | Some (dir :: _) -> Some dir
      | _ -> None)
  | Special Slash_tmp ->
      if infer_path_convention context.cwd = Some `Posix then Some "/tmp"
      else None
  | Special (Minimal | Inherited_metadata _ | Unknown_special _) -> None

let materialize_cwd_dependent_entry context entry =
  match entry.path with
  | Glob_pattern pattern ->
      let home_relative =
        if pattern = "~" then Some ""
        else if String.length pattern >= 2 && String.sub pattern 0 2 = "~/" then
          Some (String.sub pattern 2 (String.length pattern - 2))
        else None
      in
      (match home_relative with
       | Some suffix -> (
           match context.user_home_dir with
           | None -> None
           | Some home ->
               let suffix =
                 let rec strip s =
                   if String.length s > 0 && s.[0] = '/' then
                     strip (String.sub s 1 (String.length s - 1))
                   else s
                 in
                 strip suffix
               in
               Some
                 { entry with path = Glob_pattern (join_posix home suffix) })
       | None ->
           Some
             { entry with path = Glob_pattern (join_posix context.cwd pattern) })
  | Path _ | Special _ -> Some entry

let materialize_context_dependent_entries context entries =
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | entry :: rest -> (
        match entry.path with
        | Special (Project_roots _) ->
            let resolved =
              List.filter_map
                (fun root ->
                  let root_context =
                    { context with workspace_roots = [ root ] }
                  in
                  match resolve_permission_path root_context entry.path with
                  | None -> None
                  | Some path -> Some { entry with path = Path path })
                context.workspace_roots
            in
            if entry.access = Deny && resolved = [] then None
            else go (List.rev resolved @ acc) rest
        | Special Tmpdir -> (
            match context.temporary_directories with
            | None ->
                if entry.access = Deny then None else go (entry :: acc) rest
            | Some dirs ->
                let resolved =
                  List.map (fun dir -> { entry with path = Path dir }) dirs
                in
                go (List.rev resolved @ acc) rest)
        | Special Root -> (
            match resolve_permission_path context entry.path with
            | None -> None
            | Some _ -> go (entry :: acc) rest)
        | _ -> (
            match materialize_cwd_dependent_entry context entry with
            | None ->
                if entry.access = Deny then None else go acc rest
            | Some entry -> go (entry :: acc) rest))
  in
  go [] entries

let materialize_additional_permissions_with_context profile context =
  match profile.file_system with
  | None -> normalize_additional_permissions_with_context profile context
  | Some fs -> (
      match materialize_context_dependent_entries context fs.entries with
      | None ->
          Error
            (Printf.sprintf "unable to resolve permission path in `%s`"
               context.cwd)
      | Some entries ->
          normalize_additional_permissions_with_context
            { profile with file_system = Some { fs with entries } }
            context)

(* preapproved_permission_profile (handlers/mod.rs): an
   effective profile is preapproved only when materializing
   both sides succeeds and yields exactly the granted
   profile (network equal, same entries as a set, same glob
   depth) — reordering an accumulated grant replays, but any
   fresh entry beneath a deny, a network change, or a
   materialization failure on either side fails closed.
   Tmpdir entries without temporary directories and
   project-roots entries without workspace roots never
   preapprove.  Returns the granted profile verbatim. *)
let preapproved_permission_profile effective granted context =
  let unresolvable_special =
    match effective.file_system with
    | None -> false
    | Some fs ->
        List.exists
          (fun entry ->
            match entry.path with
            | Special Tmpdir ->
                (match context.temporary_directories with
                 | None | Some [] -> true
                 | Some _ -> false)
            | Special (Project_roots _) -> context.workspace_roots = []
            | _ -> false)
          fs.entries
  in
  if unresolvable_special then None
  else
    match
      ( materialize_additional_permissions_with_context effective context,
        materialize_additional_permissions_with_context granted context )
    with
    | Error _, _ | _, Error _ -> None
    | Ok effective, Ok granted_materialized ->
        if effective.network <> granted_materialized.network then None
        else
          let unchanged =
            match (effective.file_system, granted_materialized.file_system)
            with
            | Some effective_fs, Some granted_fs ->
                effective_fs.glob_scan_max_depth
                = granted_fs.glob_scan_max_depth
                && List.length effective_fs.entries
                   = List.length granted_fs.entries
                && List.for_all
                     (fun entry -> List.mem entry granted_fs.entries)
                     effective_fs.entries
            | None, None -> true
            | Some _, None | None, Some _ -> false
          in
          if unchanged then Some granted else None

let access_covers requested granted =
  match granted with
  | Read -> access_can_read requested
  | Write -> access_can_write requested
  | Deny -> false

(* FileSystemSandboxPolicy::resolve_access over the requested
   entries: the most specific matching entry wins; ties keep
   the strongest restriction (deny > write > read is not the
   rule upstream — longest prefix, then deny). This is the
   tools-side approximation of the sandbox policy object; the
   sandbox line owns the exact resolver. *)
let resolve_access entries context path =
  let candidates =
    List.filter_map
      (fun entry ->
        match resolve_permission_path context entry.path with
        | Some root when path_is_within ~root path ->
            Some (String.length (normalize_posix root), entry.access)
        | _ -> None)
      entries
  in
  match candidates with
  | [] -> Deny
  | _ ->
      let best =
        List.fold_left
          (fun (best_len, best_access) (len, access) ->
            if len > best_len || (len = best_len && access = Deny) then
              (len, access)
            else (best_len, best_access))
          (-1, Deny) candidates
      in
      snd best

let is_root_entry entry =
  match entry.path with Special Root -> true | _ -> false

let glob_static_prefix_path context pattern =
  let rec find_wildcard i =
    if i >= String.length pattern then None
    else if List.mem pattern.[i] [ '*'; '?'; '['; ']' ] then Some i
    else find_wildcard (i + 1)
  in
  match find_wildcard 0 with
  | Some 0 -> None
  | Some index ->
      let prefix = String.sub pattern 0 index in
      let wildcard_in_segment =
        not (String.length prefix > 0 && prefix.[String.length prefix - 1] = '/')
      in
      let joined = join_posix context.cwd prefix in
      if wildcard_in_segment then
        match String.rindex_opt joined '/' with
        | Some 0 -> Some "/"
        | Some i -> Some (String.sub joined 0 i)
        | None -> None
      else Some joined
  | None -> Some (join_posix context.cwd pattern)

let deny_entry_constrains_accepted_grant context deny_entry accepted =
  List.exists
    (fun entry ->
      access_can_read entry.access
      &&
      if is_root_entry entry then true
      else
        match resolve_permission_path context entry.path with
        | None -> true
        | Some grant_path -> (
            match deny_entry.path with
            | Glob_pattern pattern -> (
                match glob_static_prefix_path context pattern with
                | None -> true
                | Some prefix -> paths_overlap prefix grant_path)
            | Path _ | Special _ -> (
                match resolve_permission_path context deny_entry.path with
                | None -> true
                | Some deny_path -> paths_overlap deny_path grant_path)))
    accepted

let retain_constraining_deny_entries context source accepted output =
  let retained =
    List.filter
      (fun entry ->
        entry.access = Deny
        && deny_entry_constrains_accepted_grant context entry accepted)
      source
  in
  let output =
    List.fold_left
      (fun acc entry -> if List.mem entry acc then acc else acc @ [ entry ])
      output retained
  in
  (retained, output)

let granted_entry_within_request context requested_fs requested_entries entry =
  if not (access_can_read entry.access) then false
  else if
    (match entry.path with
     | Special Slash_tmp ->
         infer_path_convention context.cwd <> Some `Posix
     | _ -> false)
  then false
  else
    match resolve_permission_path context entry.path with
    | Some path ->
        if infer_path_convention path <> infer_path_convention context.cwd
        then false
        else
          (* requested read-deny entries veto the grant *)
          let read_denied =
            List.exists
              (fun requested ->
                requested.access = Deny
                &&
                match requested.path with
                | Glob_pattern _ -> false
                | _ -> (
                    match resolve_permission_path context requested.path with
                    | Some root -> path_is_within ~root path
                    | None -> false))
              requested_entries
          in
          (not read_denied)
          && access_covers
               (resolve_access requested_entries context path)
               entry.access
    | None ->
        List.exists
          (fun requested ->
            access_covers requested.access entry.access
            && requested.path = entry.path)
          requested_fs.entries

let intersect_permission_profiles_with_context ~requested ~granted context =
  let file_system =
    match requested.file_system with
    | None -> None
    | Some requested_fs -> (
        let granted_fs =
          match granted.file_system with
          | Some fs -> fs
          | None -> { entries = []; glob_scan_max_depth = None }
        in
        match
          ( materialize_context_dependent_entries context requested_fs.entries,
            materialize_context_dependent_entries context granted_fs.entries )
        with
        | Some requested_entries, Some granted_entries ->
            let accepted =
              List.fold_left
                (fun acc entry ->
                  if
                    granted_entry_within_request context requested_fs
                      requested_entries entry
                    && not (List.mem entry acc)
                  then acc @ [ entry ]
                  else acc)
                [] granted_entries
            in
            let requested_retained, entries =
              retain_constraining_deny_entries context requested_entries
                accepted accepted
            in
            let granted_retained, entries =
              retain_constraining_deny_entries context granted_entries accepted
                entries
            in
            let fs =
              {
                entries;
                glob_scan_max_depth =
                  merge_glob_scan_max_depth requested_retained
                    requested_fs.glob_scan_max_depth granted_retained
                    granted_fs.glob_scan_max_depth;
              }
            in
            if file_system_is_empty fs then None else Some fs
        | _ -> None)
  in
  let network =
    match (requested.network, granted.network) with
    | Some { enabled = Some true }, Some { enabled = Some true } ->
        Some { enabled = Some true }
    | _ -> None
  in
  { network; file_system }

(* ---- handler preparation (handlers/request_permissions.rs) ---- *)

let unsupported_payload_message =
  "request_permissions handler received unsupported payload"

let cancelled_message =
  "request_permissions was cancelled before receiving a response"

let empty_message = "request_permissions requires at least one permission"

(* resolve_permission_path_string: literal paths resolve
   against the selected environment cwd (and ~ against the
   user home); symbolic entries stay symbolic. *)
let resolve_permission_path_string context value =
  match value with
  | Json.String path ->
      if infer_path_convention context.cwd = None then
        Error
          (Printf.sprintf
             "request_permissions cwd `%s` has no path convention" context.cwd)
      else
        let resolved =
          if path = "~" || (String.length path >= 2 && String.sub path 0 2 = "~/")
          then
            match context.user_home_dir with
            | Some home ->
                Ok
                  (join_posix home
                     (if path = "~" then ""
                      else String.sub path 2 (String.length path - 2)))
            | None -> Error "permission path cannot be represented losslessly"
          else if String.length path > 0 && path.[0] = '/' then
            Ok (normalize_posix path)
          else Ok (join_posix context.cwd path)
        in
        (match resolved with
         | Ok resolved -> Ok (Json.String resolved)
         | Error _ as e -> e)
  | other -> Ok other

(* resolve_permission_path_strings: legacy read/write arrays
   fold into entries (appended after existing entries), null
   legacy fields drop, non-array legacy fields stay for serde
   to reject, and literal entry paths resolve in place. *)
let resolve_permission_path_strings context arguments =
  match Json.member "permissions" arguments with
  | Some permissions -> (
      match Json.member "file_system" permissions with
      | Some (Json.Object fs_fields) ->
          let legacy = ref [] in
          let kept = ref [] in
          let error = ref None in
          List.iter
            (fun (name, value) ->
              if !error = None then
                if (name = "read" || name = "write") && value <> Json.Null then
                  match value with
                  | Json.Array paths ->
                      List.iter
                        (fun path ->
                          if !error = None then
                            match resolve_permission_path_string context path with
                            | Error e -> error := Some e
                            | Ok path ->
                                legacy :=
                                  Json.Object
                                    [
                                      ( "path",
                                        Json.Object
                                          [
                                            ("type", Json.String "path");
                                            ("path", path);
                                          ] );
                                      ("access", Json.String name);
                                    ]
                                  :: !legacy)
                        paths
                  | _ -> kept := (name, value) :: !kept
                else if name = "read" || name = "write" then ()
                else kept := (name, value) :: !kept)
            fs_fields;
          (match !error with
           | Some e -> Error e
           | None ->
               let kept = List.rev !kept in
               let entries_result =
                 if !legacy = [] then
                   Ok (List.assoc_opt "entries" kept)
                 else
                   match List.assoc_opt "entries" kept with
                   | Some (Json.Array existing) ->
                       Ok (Some (Json.Array (existing @ List.rev !legacy)))
                   | Some _ ->
                       Error
                         "request_permissions file_system.entries must be an \
                          array"
                   | None -> Ok (Some (Json.Array (List.rev !legacy)))
               in
               (match entries_result with
                | Error _ as e -> e
                | Ok entries ->
                    (* resolve literal entry paths *)
                    let entries =
                      match entries with
                      | Some (Json.Array items) ->
                          let resolved = ref [] in
                          let entry_error = ref None in
                          List.iter
                            (fun item ->
                              if !entry_error = None then
                                let item =
                                  match Json.member "path" item with
                                  | Some path_json
                                    when Json.member "type" path_json
                                         = Some (Json.String "path") -> (
                                      match Json.member "path" path_json with
                                      | Some literal -> (
                                          match
                                            resolve_permission_path_string
                                              context literal
                                          with
                                          | Error e ->
                                              entry_error := Some e;
                                              item
                                          | Ok resolved ->
                                              (match item with
                                               | Json.Object fields ->
                                                   Json.Object
                                                     (List.map
                                                        (fun (n, v) ->
                                                          if n = "path" then
                                                            ( n,
                                                              Json.Object
                                                                [
                                                                  ( "type",
                                                                    Json.String
                                                                      "path" );
                                                                  ( "path",
                                                                    resolved );
                                                                ] )
                                                          else (n, v))
                                                        fields)
                                               | other -> other))
                                      | None -> item)
                                  | _ -> item
                                in
                                resolved := item :: !resolved)
                            items;
                          (match !entry_error with
                           | Some e -> Error e
                           | None -> Ok (Some (Json.Array (List.rev !resolved))))
                      | other -> Ok other
                    in
                    (match entries with
                     | Error _ as e -> e
                     | Ok entries ->
                         let fs_fields =
                           List.filter (fun (n, _) -> n <> "entries") kept
                           @ (match entries with
                              | None -> []
                              | Some entries -> [ ("entries", entries) ])
                         in
                         (match (arguments, permissions) with
                          | Json.Object arg_fields, Json.Object perm_fields ->
                              let permissions =
                                Json.Object
                                  (List.map
                                     (fun (n, v) ->
                                       if n = "file_system" then
                                         (n, Json.Object fs_fields)
                                       else (n, v))
                                     perm_fields)
                              in
                              Ok
                                (Json.Object
                                   (List.map
                                      (fun (n, v) ->
                                        if n = "permissions" then
                                          (n, permissions)
                                        else (n, v))
                                      arg_fields))
                          | _ -> Ok arguments))))
      | _ -> Ok arguments)
  | None -> Ok arguments

type prepared_request = {
  environment_id : string;
  reason : string option;
  permissions : profile;
}

(* PreparedPermissionRequest::parse: the caller selects the
   executor from the tool arguments before resolving paths. *)
let prepare_request ~environment_id ~context arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_error err)
  | Ok json -> (
      match resolve_permission_path_strings context json with
      | Error message -> Error message
      | Ok json -> (
          let environment_arg =
            match
              (Json.member "environment_id" json, Json.member "environmentId" json)
            with
            | Some _, Some _ -> Error "duplicate field `environment_id`"
            | Some v, None | None, Some v -> Ok (Json.to_string_opt v)
            | None, None -> Ok None
          in
          match environment_arg with
          | Error e -> Error (parse_error e)
          | Ok _ -> (
              match Json.member "permissions" json with
              | None -> Error (parse_error "missing field `permissions`")
              | Some permissions_json -> (
                  match profile_of_json permissions_json with
                  | Error e -> Error (parse_error e)
                  | Ok permissions -> (
                      match
                        normalize_additional_permissions_with_context
                          permissions context
                      with
                      | Error message -> Error message
                      | Ok permissions ->
                          if profile_is_empty permissions then
                            Error empty_message
                          else
                            Ok
                              {
                                environment_id;
                                reason =
                                  (match Json.member "reason" json with
                                   | Some v -> Json.to_string_opt v
                                   | None -> None);
                                permissions;
                              })))))

(* ApprovalAction::RequestPermissions *)
type approval_action = {
  id : string;
  environment_id : string;
  turn_id : string;
  reason : string option;
  permissions : profile;
}

let approval_action_of_prepared (prepared : prepared_request) ~call_id ~turn_id =
  {
    id = call_id;
    environment_id = prepared.environment_id;
    turn_id;
    reason = prepared.reason;
    permissions = prepared.permissions;
  }

(* with_updated_hook_input: environmentId folds into
   environment_id; both spellings is a duplicate-field error. *)
let with_updated_hook_input invocation environments updated_input =
  let updated_input =
    match updated_input with
    | Json.Object fields -> (
        match List.assoc_opt "environmentId" fields with
        | None -> Ok updated_input
        | Some alias ->
            if List.mem_assoc "environment_id" fields then
              Error
                (Registry.Respond_to_model "duplicate field `environment_id`")
            else
              Ok
                (Json.Object
                   (List.filter (fun (n, _) -> n <> "environmentId") fields
                   @ [ ("environment_id", alias) ])))
    | other -> Ok other
  in
  match updated_input with
  | Error _ as e -> e
  | Ok updated_input ->
      Registry.with_updated_function_input invocation environments updated_input

(* environments_for_input: function_tool_environment over the
   environment_id/environmentId selector. *)
let environments_for_input arguments =
  match Json.of_string arguments with
  | Error err -> Error (Registry.Respond_to_model (parse_error err))
  | Ok json -> (
      match
        (Json.member "environment_id" json, Json.member "environmentId" json)
      with
      | Some (Json.String id), _ | _, Some (Json.String id) ->
          Ok (Registry.Environments_arguments [ ("environment_id", id) ])
      | _ -> Ok Registry.Environments_all)

(* ---- session round-trip (tools side) ---- *)

type approval_policy =
  | Unless_trusted
  | On_request
  | Granular of { allows_request_permissions : bool }
  | Never

(* ReviewDecision (protocol): the eight states that reach the
   permission mapping, with amendment payloads collapsed to
   their allow/deny-relevant shape. *)
type review_decision =
  | Approved
  | Approved_for_session
  | Approved_execpolicy_amendment
  | Approved_mcp_policy_amendment
  | Network_policy_amendment_allow
  | Network_policy_amendment_deny
  | Denied of string option
  | Abort
  | Timed_out

(* Stage-1 hybrid gate (CONTRACT.md section 9): ococ
   lib/permission.ml reply Once/Always/Reject maps onto codex
   decisions; Always is approve-for-session (and amends the
   prefix rule session-side), Reject denies with the opencode
   feedback wording supplied by the caller. *)
type hybrid_reply = Once | Always | Reject

let hybrid_reply_to_decision ?(reject_feedback = "") = function
  | Once -> Approved
  | Always -> Approved_for_session
  | Reject -> Denied (Some reject_feedback)

let decision_to_grant requested = function
  | Approved | Approved_execpolicy_amendment | Network_policy_amendment_allow
    ->
      (requested, Turn)
  | Approved_for_session -> (requested, Session)
  | Approved_mcp_policy_amendment | Network_policy_amendment_deny | Abort
  | Denied _ | Timed_out ->
      (empty_profile, Turn)

let normalize_response ~requested ~context (response : response) =
  if response.strict_auto_review && response.scope = Session then
    empty_response
  else if profile_is_empty response.permissions then response
  else
    {
      response with
      permissions =
        intersect_permission_profiles_with_context ~requested
          ~granted:response.permissions context;
    }

type pending_entry = {
  mutable callback_bound : bool;
  mutable cancelled : bool;
  requested_permissions : profile;
  environment_id : string;
  turn_id : string;
  context : policy_context;
  wake_write : Unix.file_descr;
  mutable settled : response option option;
}

type channel = {
  entries : (string, pending_entry) Hashtbl.t;
  mutable active_turn : bool;
  (* host injection points *)
  emit : event -> unit;
  guardian_review : approval_action -> review_decision option;
  record_turn_grant :
    environment_id:string ->
    turn_id:string ->
    profile ->
    strict_auto_review:bool ->
    unit;
  record_session_grant : environment_id:string -> profile -> unit;
  mark_mcp_runtime_dirty : unit -> unit;
  begin_elicitation : unit -> (unit -> unit);
  begin_user_wait : string option -> (unit -> unit);
  now_ms : unit -> int;
}

let create_channel ~emit ?(guardian_review = fun _ -> None)
    ?(record_turn_grant = fun ~environment_id:_ ~turn_id:_ _ ~strict_auto_review:_ -> ())
    ?(record_session_grant = fun ~environment_id:_ _ -> ())
    ?(mark_mcp_runtime_dirty = fun () -> ())
    ?(begin_elicitation = fun () -> fun () -> ())
    ?(begin_user_wait = fun _ -> fun () -> ())
    ?(now_ms = fun () -> int_of_float (Unix.gettimeofday () *. 1000.0)) () =
  {
    entries = Hashtbl.create 8;
    active_turn = true;
    emit;
    guardian_review;
    record_turn_grant;
    record_session_grant;
    mark_mcp_runtime_dirty;
    begin_elicitation;
    begin_user_wait;
    now_ms;
  }

let set_active_turn channel active = channel.active_turn <- active
let pending_count channel = Hashtbl.length channel.entries

let new_reply_id = Codex_request_user_input.new_reply_id

let wake entry =
  try ignore (Unix.write entry.wake_write (Bytes.of_string "x") 0 1)
  with _ -> ()

(* Prompts::take_permissions: a cancelled request is filtered
   out even if the tool has not polled cancellation yet. *)
let take_entry channel id =
  match Hashtbl.find_opt channel.entries id with
  | None -> None
  | Some entry ->
      Hashtbl.remove channel.entries id;
      if entry.cancelled then None else Some entry

let bind channel id =
  match Hashtbl.find_opt channel.entries id with
  | Some entry when not entry.callback_bound ->
      entry.callback_bound <- true;
      Some ()
  | _ -> None

type reply_handle = { channel : channel; id : string; mutable used : bool }

let permissions_reply channel (request : event) =
  match request.reply_id with
  | None -> None
  | Some id ->
      if not channel.active_turn then None
      else
        match bind channel id with
        | None -> None
        | Some () -> Some { channel; id; used = false }

(* record_granted_request_permissions_for_turn *)
let record_granted channel (response : response) ~environment_id ~turn_id =
  if not (profile_is_empty response.permissions) then
    match response.scope with
    | Turn ->
        channel.record_turn_grant ~environment_id ~turn_id
          response.permissions
          ~strict_auto_review:response.strict_auto_review
    | Session ->
        channel.record_session_grant ~environment_id response.permissions;
        channel.mark_mcp_runtime_dirty ()

(* answer_permissions: unknown/stale/cancelled id is a no-op;
   the answer is intersected with the request and recorded
   before the waiter wakes. *)
let answer_permissions channel id response =
  match take_entry channel id with
  | None -> ()
  | Some entry ->
      let response =
        normalize_response ~requested:entry.requested_permissions
          ~context:entry.context response
      in
      record_granted channel response ~environment_id:entry.environment_id
        ~turn_id:entry.turn_id;
      entry.settled <- Some (Some response);
      wake entry

let abandon_entry channel id =
  match Hashtbl.find_opt channel.entries id with
  | None -> ()
  | Some entry ->
      Hashtbl.remove channel.entries id;
      entry.settled <- Some None;
      wake entry

let cancel_entry channel id =
  match Hashtbl.find_opt channel.entries id with
  | None -> ()
  | Some entry ->
      entry.cancelled <- true;
      abandon_entry channel id

let reply_send handle response =
  if not handle.used then begin
    handle.used <- true;
    answer_permissions handle.channel handle.id response
  end

let reply_abandon handle =
  if not handle.used then begin
    handle.used <- true;
    abandon_entry handle.channel handle.id
  end

let clear channel =
  let entries =
    Hashtbl.fold (fun _ entry acc -> entry :: acc) channel.entries []
  in
  Hashtbl.clear channel.entries;
  List.iter
    (fun entry ->
      if entry.settled = None then entry.settled <- Some None;
      wake entry)
    entries

(* request_permissions_for_environment: unknown environment,
   Never, and granular-without-request-permissions all return
   the empty turn-scoped response without prompting; guardian
   review runs before the user prompt; cancellation yields
   None. [environment] is the selected turn environment as
   resolved by the session line. *)
let request_permissions_for_environment channel ~approval_policy ~environment
    ~call_id ~turn_id (request : prepared_request) =
  match environment with
  | None -> Some empty_response
  | Some (environment_id, context, cwd) -> (
      match approval_policy with
      | Never -> Some empty_response
      | Granular { allows_request_permissions = false } -> Some empty_response
      | On_request | Unless_trusted | Granular _ -> (
          let action = approval_action_of_prepared request ~call_id ~turn_id in
          match channel.guardian_review action with
          | Some decision ->
              let permissions, scope =
                decision_to_grant request.permissions decision
              in
              let response =
                normalize_response ~requested:request.permissions ~context
                  { permissions; scope; strict_auto_review = false }
              in
              record_granted channel response ~environment_id ~turn_id;
              Some response
          | None ->
              if not channel.active_turn then None
              else begin
                let elicitation_guard = channel.begin_elicitation () in
                let wake_read, wake_write = Unix.pipe () in
                Unix.set_close_on_exec wake_read;
                Unix.set_close_on_exec wake_write;
                let entry =
                  {
                    callback_bound = false;
                    cancelled = false;
                    requested_permissions = request.permissions;
                    environment_id;
                    turn_id;
                    context;
                    wake_write;
                    settled = None;
                  }
                in
                let id = new_reply_id () in
                Hashtbl.replace channel.entries id entry;
                let user_wait_guard = channel.begin_user_wait (Some call_id) in
                channel.emit
                  {
                    reply_id = Some id;
                    call_id;
                    turn_id;
                    environment_id = Some environment_id;
                    started_at_ms = channel.now_ms ();
                    reason = request.reason;
                    permissions = request.permissions;
                    cwd = Some cwd;
                  };
                let rec wait () =
                  match entry.settled with
                  | Some settled -> settled
                  | None ->
                      let buf = Bytes.create 1 in
                      (match Unix.read wake_read buf 0 1 with
                       | _ -> ()
                       | exception Unix.Unix_error (Unix.EINTR, _, _) -> ());
                      wait ()
                in
                let settled = wait () in
                user_wait_guard ();
                elicitation_guard ();
                (try Unix.close wake_read with _ -> ());
                (try Unix.close wake_write with _ -> ());
                settled
              end))

(* ---- handler ---- *)

type handler = { per_environment_context : bool; channel : channel }

let handler_tool_name =
  Spec.namespaced Exec.permissions_namespace Exec.request_permissions_tool_name

let handler_spec handler =
  Exec.create_request_permissions_tool handler.per_environment_context

(* selected_executor is session-side; [select_environment]
   maps the parsed selector to (environment_id, context, cwd)
   or the upstream error. *)
let handle_call handler ~approval_policy ~select_environment ~call_id ~turn_id
    payload =
  match payload with
  | Registry.Function_payload { arguments } -> (
      match select_environment arguments with
      | Error message -> Error (Registry.Respond_to_model message)
      | Ok (environment_id, context, cwd) -> (
          match prepare_request ~environment_id ~context arguments with
          | Error message -> Error (Registry.Respond_to_model message)
          | Ok request -> (
              match
                request_permissions_for_environment handler.channel
                  ~approval_policy
                  ~environment:(Some (environment_id, context, cwd))
                  ~call_id ~turn_id request
              with
              | None -> Error (Registry.Respond_to_model cancelled_message)
              | Some response ->
                  Ok
                    {
                      Registry.text = Json.to_string (response_to_json response);
                      success = Some true;
                      content_items = None;
                    })))
  | _ -> Error (Registry.Respond_to_model unsupported_payload_message)

let registry_handler handler ~approval_policy ~select_environment ~call_id
    ~turn_id : Registry.handler =
  {
    Registry.tool_name = handler_tool_name;
    spec = handler_spec handler;
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match
          handle_call handler ~approval_policy ~select_environment ~call_id
            ~turn_id payload
        with
        | Ok output -> Ok output
        | Error err -> Error (Registry.function_call_error_to_string err));
  }
