(* Completeness round 29 (2026-12-25), protocol line: private-fn
   layer, protocol (65) + history (15) crates.  See
   Codex_private_fn_census for the census.  Every absent private
   fn occurrence has an exact-name home here, grouped in a
   submodule per upstream owner type where the name repeats
   (from_str / deref / as_ref / partial_cmp / make_vars /
   schema_id).  Bodies delegate to the earlier production bodies
   where those already carry the semantics under prefixed names;
   otherwise they are the upstream body over the occx JSON /
   record shapes.  Modelled deltas: &mut returns are ref cells,
   trait Deref/AsRef are the identity projection to the inner
   string/record, async is its synchronous body.  ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Cfg = Codex_config_types
module Models = Codex_models
module Proto = Codex_protocol_types
module Aux = Codex_protocol_auxiliary_types
module Priv = Codex_private_decl_protocol_history_surface
module Hist = Codex_history
module Errs = Codex_protocol_error_state_decisions

let is_error = function Error _ -> true | Ok _ -> false
let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix) = suffix

(* ---- agent_path.rs: AgentPath FromStr/AsRef/Deref +
   validate_absolute_path / validate_relative_reference ---- *)
module Agent_path = struct
  type t = string
  let morpheus = "/morpheus"
  let validate_absolute_path path =
    if path = morpheus then Ok ()
    else if not (starts_with path "/") then
      Error "absolute agent paths must start with `/root` or be `/morpheus`"
    else
      let stripped = String.sub path 1 (String.length path - 1) in
      match String.split_on_char '/' stripped with
      | [] -> Error "absolute agent path must not be empty"
      | root :: segments ->
          if root <> Priv.root_segment then
            Error
              "absolute agent paths must start with `/root` or be `/morpheus`"
          else if ends_with stripped "/" then
            Error "absolute agent path must not end with `/`"
          else
            List.fold_left
              (fun acc seg ->
                match acc with
                | Error _ -> acc
                | Ok () -> Priv.validate_agent_name seg)
              (Ok ()) segments
  let validate_relative_reference reference =
    if ends_with reference "/" then
      Error "relative agent path must not end with `/`"
    else
      List.fold_left
        (fun acc seg ->
          match acc with
          | Error _ -> acc
          | Ok () -> Priv.validate_agent_name seg)
        (Ok ()) (String.split_on_char '/' reference)
  (* TryFrom<&str>: absolute when it starts with '/', else a
     relative reference; the stored spelling is the input. *)
  let from_str s =
    match
      if starts_with s "/" then validate_absolute_path s
      else validate_relative_reference s
    with
    | Ok () -> Ok s
    | Error e -> Error e
  let as_ref (self : t) = self
  let deref (self : t) = self
end

let validate_absolute_path = Agent_path.validate_absolute_path
let validate_relative_reference = Agent_path.validate_relative_reference

(* ---- config_types.rs: ProfileV2Name FromStr/Deref,
   string_enum_schema_with_description, provider-auth cwd,
   CollaborationMode::settings_ref ---- *)
module Profile_v2_name = struct
  let from_str = Cfg.profile_v2_name_of_string
  let deref (name : Cfg.profile_v2_name) = Cfg.profile_v2_name_as_str name
end

let string_enum_schema_with_description values description =
  J.obj
    [ ("type", J.some (J.String "string"));
      ("description", J.some (J.String description));
      ("enum",
       J.some (J.Array (List.map (fun v -> J.String v) values))) ]

(* AbsolutePathBuf::deserialize(".") resolves against the process
   cwd; current_dir is the fallback, panic wording upstream. *)
let default_provider_auth_cwd () =
  match Sys.getcwd () with
  | cwd -> cwd
  | exception Sys_error err ->
      failwith ("provider auth cwd must resolve: " ^ err)

let is_default_provider_auth_cwd path = path = default_provider_auth_cwd ()

module Collaboration_mode = struct
  let settings_ref (mode : Cfg.collaboration_mode) = mode.Cfg.settings
end

(* ---- error.rs: UnexpectedResponseError::display_body ---- *)
module Unexpected_response_error = struct
  let display_body = Errs.unexpected_response_display_body
end

(* ---- exec_output.rs: decode_bytes / is_windows_1252_punct.
   Encoding is the caller's decode outcome: (decoded, had_errors);
   on errors upstream falls back to UTF-8 lossy of the raw bytes. *)
let windows_1252_punct_bytes =
  [ 0x91; 0x92; 0x93; 0x94; 0x95; 0x96; 0x97; 0x99 ]

let is_windows_1252_punct byte = List.mem byte windows_1252_punct_bytes

let decode_bytes bytes (decoded, had_errors) =
  if had_errors then J.utf8_lossy bytes else decoded

(* ---- hooks.rs: deserialize_mcp_tool_input (TOML-representable
   map: no nulls anywhere, u64 must fit i64) ---- *)
let deserialize_mcp_tool_input json =
  let rec representable = function
    | J.Null -> false
    | J.Number n ->
        (* !is_u64 || as_i64.is_some: floats/negatives/i64-range
           integers pass, u64 above i64::MAX fails *)
        (match J.json_number_of_string n with
         | Ok num ->
             (not (J.json_number_is_u64 num))
             || J.json_number_as_i64 num <> None
         | Error _ -> false)
    | J.Array items -> List.for_all representable items
    | J.Object fields -> List.for_all (fun (_, v) -> representable v) fields
    | J.Bool _ | J.String _ -> true
  in
  match json with
  | J.Object fields ->
      if List.for_all (fun (_, v) -> representable v) fields then Ok fields
      else Error "MCP hook input must be representable as TOML"
  | _ -> Error "invalid type: expected a map"

(* ---- legacy_events.rs: CollabAgentToolCallItem::
   receiver_agent_identity ---- *)
module Collab_agent_tool_call_item = struct
  type receiver_agent = {
    receiver_thread_id : string;
    receiver_agent_nickname : string option;
    receiver_agent_role : string option;
  }
  let receiver_agent_identity receivers thread_id =
    match
      List.find_opt (fun a -> a.receiver_thread_id = thread_id) receivers
    with
    | None -> (None, None)
    | Some agent ->
        (agent.receiver_agent_nickname, agent.receiver_agent_role)
end

(* ---- models.rs: FileSystemPermissions::from_paths,
   ManagedFileSystemPermissions::from_sandbox_policy,
   PermissionProfile::materialize_project_roots_with,
   ResponseItem::internal_chat_message_metadata_passthrough_mut ---- *)
module File_system_permissions = struct
  let from_paths read write =
    let entries =
      (match read with
       | None -> []
       | Some paths ->
           List.map
             (fun p -> Models.fs_entry p Models.Access_read)
             paths)
      @ (match write with
         | None -> []
         | Some paths ->
             List.map
               (fun p -> Models.fs_entry p Models.Access_write)
               paths)
    in
    { Models.fsp_entries = entries; Models.fsp_glob_scan_max_depth = None }
end

module Managed_file_system_permissions = struct
  let from_sandbox_policy = Models.managed_fs_from_sandbox_policy
end

module Permission_profile = struct
  let materialize_project_roots_with profile materialize =
    match profile with
    | Models.Permission_managed { file_system; network } ->
        let file_system =
          materialize (Models.managed_fs_to_sandbox_policy file_system)
        in
        Models.Permission_managed
          { file_system =
              Managed_file_system_permissions.from_sandbox_policy
                file_system;
            network }
    | Models.Permission_disabled -> Models.Permission_disabled
    | Models.Permission_external { network } ->
        Models.Permission_external { network }
end

(* ResponseItem variants carrying the passthrough field; the
   other four (configuration_update, compaction_trigger,
   additional_tools, other) return None.  The item is its wire
   JSON; the returned cell writes back into the object. *)
let passthrough_item_types =
  [ "message"; "agent_message"; "reasoning"; "local_shell_call";
    "function_call"; "tool_search_call"; "function_call_output";
    "custom_tool_call"; "custom_tool_call_output";
    "tool_search_output"; "web_search_call"; "image_generation_call";
    "compaction"; "context_compaction" ]

module Response_item = struct
  let internal_chat_message_metadata_passthrough_mut item =
    match J.opt_string item "type" with
    | Some ty when List.mem ty passthrough_item_types ->
        let cell =
          ref
            (match J.find "internal_chat_message_metadata_passthrough" item with
             | Some J.Null | None -> None
             | Some v -> Some v)
        in
        Some cell
    | _ -> None
end

(* ---- num_format.rs: make_local_formatter / make_en_us_formatter.
   A formatter is its locale tag; grouping itself is
   Codex_protocol_auxiliary_types.format_with_separators. *)
type decimal_formatter = { formatter_locale : string }

let make_local_formatter () =
  let locale =
    match Sys.getenv_opt "LC_ALL" with
    | Some l when l <> "" -> Some l
    | _ -> Sys.getenv_opt "LANG"
  in
  match locale with
  | None -> None
  | Some raw ->
      let tag =
        match String.index_opt raw '.' with
        | Some i -> String.sub raw 0 i
        | None -> raw
      in
      let tag = String.map (fun c -> if c = '_' then '-' else c) tag in
      if tag = "" || tag = "C" || tag = "POSIX" then None
      else Some { formatter_locale = tag }

let make_en_us_formatter () = { formatter_locale = "en-US" }

(* ---- openai_models.rs: ReasoningEffort FromStr,
   deserialize_optional_model_selector, default_true / is_true,
   CatalogModel Deref/DerefMut,
   deserialize_optional_rfc3339_timestamp ---- *)
module Reasoning_effort = struct
  let from_str = Cfg.reasoning_effort_of_string
end

(* Option<String> then from_value(String): a non-string or a
   selector that fails to parse both become None, never an error. *)
let deserialize_optional_model_selector parse json =
  match json with
  | J.String value -> parse value
  | _ -> None

let default_true () = true
let is_true value = value

module Catalog_model = struct
  type 'model t = { catalog_model : 'model ref }
  let deref self = !(self.catalog_model)
  (* Arc::make_mut: the cell is the unique owner in occx *)
  let deref_mut self = self.catalog_model
end

(* Option<Value> -> as_str -> RFC3339 parse -> Utc; every failure
   arm is None.  Returns epoch seconds. *)
let deserialize_optional_rfc3339_timestamp json =
  match json with
  | J.String value -> (
      (* YYYY-MM-DDTHH:MM:SS[.frac](Z|+HH:MM|-HH:MM) *)
      let n = String.length value in
      let digits i len =
        if i + len > n then None
        else
          let s = String.sub value i len in
          if String.for_all (fun c -> c >= '0' && c <= '9') s then
            int_of_string_opt s
          else None
      in
      match
        ( digits 0 4, digits 5 2, digits 8 2, digits 11 2, digits 14 2,
          digits 17 2 )
      with
      | Some year, Some month, Some day, Some hour, Some minute,
        Some second
        when n >= 20 && value.[4] = '-' && value.[7] = '-'
             && (value.[10] = 'T' || value.[10] = 't' || value.[10] = ' ')
             && value.[13] = ':' && value.[16] = ':' ->
          let offset =
            let rest = String.sub value 19 (n - 19) in
            let rest =
              if starts_with rest "." then
                match
                  String.index_opt rest 'Z', String.index_opt rest '+',
                  String.index_opt rest '-'
                with
                | Some i, _, _ -> String.sub rest i (String.length rest - i)
                | _, Some i, _ -> String.sub rest i (String.length rest - i)
                | _, _, Some i -> String.sub rest i (String.length rest - i)
                | _ -> rest
              else rest
            in
            if rest = "Z" || rest = "z" then Some 0
            else if
              String.length rest = 6
              && (rest.[0] = '+' || rest.[0] = '-')
              && rest.[3] = ':'
            then
              match
                ( int_of_string_opt (String.sub rest 1 2),
                  int_of_string_opt (String.sub rest 4 2) )
              with
              | Some h, Some m ->
                  Some
                    ((if rest.[0] = '-' then -1 else 1)
                     * ((h * 3600) + (m * 60)))
              | _ -> None
            else None
          in
          (match offset with
           | None -> None
           | Some offset ->
               (* days from civil (Howard Hinnant) *)
               let y = if month <= 2 then year - 1 else year in
               let era = (if y >= 0 then y else y - 399) / 400 in
               let yoe = y - (era * 400) in
               let mp = (month + 9) mod 12 in
               let doy = ((153 * mp) + 2) / 5 + day - 1 in
               let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
               let days = (era * 146097) + doe - 719468 in
               if
                 month < 1 || month > 12 || day < 1 || day > 31
                 || hour > 23 || minute > 59 || second > 60
               then None
               else
                 Some
                   (Int64.of_int
                      ((days * 86400) + (hour * 3600) + (minute * 60)
                       + second - offset)))
      | _ -> None)
  | _ -> None

(* ---- permission_profile_intersection.rs: bind_slash_tmp /
   is_metadata_name / normalize_policy / slash_tmp_root ---- *)
let is_metadata_name path =
  Aux.is_protected_metadata_name (Filename.basename path)

let bind_slash_tmp policy symbolic literal =
  { policy with
    Models.fs_entries =
      List.map
        (fun (e : Models.file_system_sandbox_entry) ->
          if e.entry_path = symbolic then { e with entry_path = literal }
          else e)
        policy.Models.fs_entries }

let physical_path path =
  let rec ancestors p =
    let parent = Filename.dirname p in
    if parent = p then [ p ] else p :: ancestors parent
  in
  let rec go = function
    | [] -> Error path
    | ancestor :: rest -> (
        match Unix.realpath ancestor with
        | physical ->
            if ancestor = path then Ok physical
            else
              let suffix =
                String.sub path (String.length ancestor)
                  (String.length path - String.length ancestor)
              in
              Ok (physical ^ suffix)
        | exception Unix.Unix_error _ -> go rest)
  in
  go (ancestors path)

let slash_tmp_root () =
  match physical_path "/tmp" with
  | Ok p -> Ok p
  | Error p -> Error (Aux.Intersection_unsupported_path p)

(* normalize_policy over a policy ref: platform defaults and
   non-deny globs rejected with upstream wording, path entries
   canonicalized (metadata symlinks keep their literal name under
   the physical parent on Linux/macOS), symlinked non-write
   restrictions rejected, :slash_tmp non-write bound to the
   physical /tmp on unix. *)
let normalize_policy policy_ref =
  let policy = !policy_ref in
  let ctx =
    { Aux.ctx_cwd = Sys.getcwd (); Aux.ctx_workspace_roots = [];
      Aux.ctx_user_home_dir = Sys.getenv_opt "HOME";
      Aux.ctx_temporary_directories = None }
  in
  if Aux.include_platform_defaults ctx policy then
    Error Aux.Intersection_platform_defaults
  else
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | (e : Models.file_system_sandbox_entry) :: rest -> (
          match e.entry_path with
          | Models.Fs_glob_pattern pattern
            when e.entry_access <> Models.Access_deny
                 || Models.fs_entry_skips_missing e ->
              Error
                (Aux.Intersection_unsupported_path
                   ("glob permissions: " ^ pattern))
          | Models.Fs_glob_pattern _ -> go (e :: acc) rest
          | Models.Fs_special Models.Special_root
          | Models.Fs_special Models.Special_tmpdir ->
              go (e :: acc) rest
          | Models.Fs_special Models.Special_slash_tmp ->
              if Models.access_can_write e.entry_access then
                go (e :: acc) rest
              else (
                match slash_tmp_root () with
                | Ok root ->
                    go
                      ({ e with entry_path = Models.Fs_path root } :: acc)
                      rest
                | Error err -> Error err)
          | Models.Fs_special Models.Special_minimal ->
              Error Aux.Intersection_platform_defaults
          | Models.Fs_special sp ->
              Error
                (Aux.Intersection_unsupported_path
                   (J.to_string (Models.special_path_to_json sp)))
          | Models.Fs_path path ->
              if not (starts_with path "/") then
                Error
                  (Aux.Intersection_unsupported_path
                     ("path is not absolute: " ^ path))
              else
                let is_symlink =
                  match Unix.lstat path with
                  | st -> st.Unix.st_kind = Unix.S_LNK
                  | exception Unix.Unix_error _ -> false
                in
                if
                  e.entry_access = Models.Access_read
                  && Priv.metadata_links && is_metadata_name path
                  && is_symlink
                then
                  match Unix.realpath (Filename.dirname path) with
                  | physical_parent ->
                      go
                        ({ e with
                           entry_path =
                             Models.Fs_path
                               (physical_parent ^ "/"
                                ^ Filename.basename path) }
                         :: acc)
                        rest
                  | exception Unix.Unix_error _ -> go (e :: acc) rest
                else
                  let physical =
                    if
                      Models.access_can_write e.entry_access
                      || (e.entry_access = Models.Access_read
                          && not (Models.fs_entry_skips_missing e)
                          && Sys.file_exists path)
                    then
                      match Unix.realpath path with
                      | p -> Ok p
                      | exception Unix.Unix_error (err, _, _) ->
                          Error
                            (Aux.Intersection_unsupported_path
                               (path ^ ": " ^ Unix.error_message err))
                    else
                      match physical_path path with
                      | Ok p -> Ok p
                      | Error p ->
                          Error (Aux.Intersection_unsupported_path p)
                  in
                  (match physical with
                   | Error err -> Error err
                   | Ok physical ->
                       if
                         (not (Models.access_can_write e.entry_access))
                         && physical <> path && is_symlink
                       then
                         Error
                           (Aux.Intersection_unsupported_path
                              ("symlinked restriction: " ^ path))
                       else
                         go
                           ({ e with entry_path = Models.Fs_path physical }
                            :: acc)
                           rest))
    in
    match go [] policy.Models.fs_entries with
    | Ok entries ->
        policy_ref := { policy with Models.fs_entries = entries };
        Ok ()
    | Error e -> Error e

(* ---- permissions.rs: get_writable_roots_with_cwd_impl /
   unreadable_roots / resolve_file_system_path /
   with_local_policy_context / local_temporary_directories /
   has_explicit_resolved_path_entry /
   protected_metadata_names_for_writable_root ---- *)
let policy_ctx cwd =
  { Aux.ctx_cwd = cwd; Aux.ctx_workspace_roots = [ cwd ];
    Aux.ctx_user_home_dir = Sys.getenv_opt "HOME";
    Aux.ctx_temporary_directories = None }

module File_system_sandbox_policy = struct
  (* projection is the compatibility arm in occx; full-disk-write
     and no-writable-entry both yield no roots *)
  let get_writable_roots_with_cwd_impl policy cwd _projection =
    let ctx = policy_ctx cwd in
    if Aux.has_full_disk_write_access ctx policy then []
    else if
      not
        (List.exists
           (fun (e : Models.file_system_sandbox_entry) ->
             Models.access_can_write e.entry_access)
           policy.Models.fs_entries)
    then []
    else Aux.get_writable_roots ctx policy

  (* entries are (path, access); matching is the caller's
     can-read probe for a denied path (None = no matcher);
     linux_mounts keeps both the configured name and its target *)
  let unreadable_roots cwd entries matching projection =
    let root = if starts_with cwd "/" then Some "/" else None in
    let denied =
      List.filter_map
        (fun (path, access) ->
          if access <> Models.Access_deny then None
          else if
            match matching with
            | Some can_read -> can_read path
            | None -> false
          then None
          else if root = Some path then None
          else Some path)
        entries
    in
    let deduped = List.sort_uniq String.compare denied in
    if projection <> "linux_mounts" then deduped
    else
      deduped
      @ List.filter
          (fun p -> Filename.dirname p <> p && not (List.mem p deduped))
          denied
end

let resolve_file_system_path path cwd =
  match path with
  | Models.Fs_path p -> if starts_with p "/" then Some p else None
  | Models.Fs_glob_pattern _ -> None
  | Models.Fs_special sp ->
      let ctx = policy_ctx (Option.value cwd ~default:"/") in
      (match Aux.resolve_special_path ctx sp with
       | [ single ] -> Some single
       | _ -> None)

let with_local_policy_context path cwd evaluate =
  if not (starts_with cwd "/") then None
  else
    let resolved =
      if starts_with path "/" then path else cwd ^ "/" ^ path
    in
    Some (evaluate resolved (policy_ctx cwd))

let local_temporary_directories () =
  match Sys.getenv_opt "TMPDIR" with
  | Some dir when dir <> "" && starts_with dir "/" -> [ dir ]
  | _ -> []

let has_explicit_resolved_path_entry entries path =
  List.exists (fun (p, _) -> p = path) entries

let protected_metadata_names_for_writable_root can_write root
    raw_writable_roots =
  List.filter
    (fun name ->
      let paths =
        (root ^ "/" ^ name)
        :: List.map (fun r -> r ^ "/" ^ name) raw_writable_roots
      in
      List.for_all (fun p -> not (can_write p)) paths)
    Aux.protected_metadata_path_names_full

(* ---- protocol.rs: ThreadHistoryMode / SandboxPolicy /
   FileSystemSandboxPolicy / NetworkSandboxPolicy /
   RateLimitReachedType / ThreadSource FromStr,
   WritableRoot::path_contains_protected_metadata_name,
   default_item_completed_at_ms ---- *)
module Thread_history_mode = struct
  let from_str = Proto.thread_history_mode_of_string
end

module Writable_root = struct
  let path_contains_protected_metadata_name root protected_names path =
    let prefix = if root = "/" then "/" else root ^ "/" in
    if not (starts_with path prefix) then false
    else
      let relative =
        String.sub path (String.length prefix)
          (String.length path - String.length prefix)
      in
      match String.split_on_char '/' relative with
      | first :: _ -> List.mem first protected_names
      | [] -> false
end

module Sandbox_policy = struct
  (* serde_json::from_str *)
  let from_str s =
    match J.of_string_result s with
    | Ok json -> Cfg.sandbox_policy_of_json json
    | Error e -> Error e
end

module File_system_sandbox_policy_from_str = struct
  (* RawFileSystemSandboxPolicy then TryInto *)
  let from_str s =
    match J.of_string_result s with
    | Ok json -> Models.fs_policy_of_json json
    | Error e -> Error e
end

module Network_sandbox_policy = struct
  (* serde_json::from_str: a JSON string, kebab-case *)
  let from_str s =
    match J.of_string_result s with
    | Ok (J.String v) -> Models.network_sandbox_policy_of_string v
    | Ok _ -> Error "invalid type: expected a string"
    | Error e -> Error e
end

let default_item_completed_at_ms () = 0L

module Rate_limit_reached_type = struct
  let from_str = Proto.rate_limit_reached_type_of_string
end

module Thread_source = struct
  let from_str value = Ok (Proto.thread_source_of_string value)
end

(* ---- response_item_id.rs / sanitized_git_url.rs /
   tool_name.rs: PartialOrd / Deref / AsRef ---- *)
module Response_item_id = struct
  type t = string
  (* Ord is by ordinal then spelling in occx's id ordering *)
  let cmp a b =
    match Hist.item_ordinal_of_id a, Hist.item_ordinal_of_id b with
    | Some x, Some y when x <> y -> Int64.compare x y
    | _ -> String.compare a b
  let partial_cmp a b = Some (cmp a b)
  let deref (self : t) = self
  let as_ref (self : t) = self
end

(* ---- review_format.rs: format_location ---- *)
let format_location absolute_file_path line_start line_end =
  Printf.sprintf "%s:%d-%d" absolute_file_path line_start line_end

module Sanitized_git_url = struct
  type t = string
  let as_ref (self : t) = self
  let deref (self : t) = self
end

(* ---- shell_environment.rs: make_vars (both cfg arms) ---- *)
module Shell_environment = struct
  let make_vars pairs = List.map (fun (k, v) -> (k, v)) pairs
end

module Shell_environment_windows = struct
  let make_vars pairs = List.map (fun (k, v) -> (k, v)) pairs
end

module Tool_name = struct
  (* Ord: namespace then name *)
  let cmp (a : Aux.tool_name) (b : Aux.tool_name) =
    match String.compare a.namespace b.namespace with
    | 0 -> String.compare a.name b.name
    | n -> n
  let partial_cmp a b = Some (cmp a b)
end

(* ---- items/display.rs: AgentMessageDisplayVersion
   JsonSchema::is_referenceable ---- *)
module Agent_message_display_version = struct
  let is_referenceable () = false
end

(* ---- models/executed_tool_calls.rs: ToolResultMetadata
   set_result_id / clear_value / retain_resource_access /
   omit_if_smaller; ResponseItem ensure_tool_call_metadata /
   bound_executed_tool_calls_with_budget ---- *)
module Tool_result_metadata = struct
  type observation =
    | Plain of J.t option
    | Bound of { bound_id : string; bound_value : J.t option }
  type t = observation ref
  let create value = ref (Plain value)
  let result_id self =
    match !self with Plain _ -> None | Bound b -> Some b.bound_id
  let value self =
    match !self with Plain v -> v | Bound b -> b.bound_value
  let set_result_id self id =
    match !self, id with
    | Plain v, Some id -> self := Bound { bound_id = id; bound_value = v }
    | Bound b, Some id -> self := Bound { b with bound_id = id }
    | Bound b, None -> self := Plain b.bound_value
    | Plain _, None -> ()
  let with_result_id self id =
    set_result_id self id;
    self
  let clear_value self =
    let id = result_id self in
    self := Plain None;
    ignore (with_result_id self id)
  let retain_resource_access self =
    match value self with
    | Some (J.Object fields)
      when List.mem_assoc "openai/resource_access" fields ->
        let kept =
          List.filter (fun (k, _) -> k = "openai/resource_access") fields
        in
        (match !self with
         | Plain _ -> self := Plain (Some (J.Object kept))
         | Bound b ->
             self := Bound { b with bound_value = Some (J.Object kept) });
        true
    | _ -> false
  let is_omitted_due_to_size_limit self =
    match value self with
    | Some (J.String v) ->
        v = "omitted_due_to_size_limit"
        || (starts_with v "omitted_due_to_size_limit (overage_bytes="
            && ends_with v ")"
            &&
            let inner =
              String.sub v 41 (String.length v - 42)
            in
            inner <> ""
            && String.for_all (fun c -> c >= '0' && c <= '9') inner)
    | _ -> false
  let omit_if_smaller self original_bytes overage_bytes =
    if value self = None || is_omitted_due_to_size_limit self then
      original_bytes
    else
      let marker =
        Printf.sprintf "omitted_due_to_size_limit (overage_bytes=%d)"
          overage_bytes
      in
      let omitted_bytes = String.length (J.to_string (J.String marker)) in
      if omitted_bytes < original_bytes then begin
        let id = result_id self in
        self := Plain (Some (J.String marker));
        ignore (with_result_id self id);
        omitted_bytes
      end
      else original_bytes
end

module Response_item_metadata = struct
  let ensure_tool_call_metadata item =
    match Response_item.internal_chat_message_metadata_passthrough_mut item with
    | None -> None
    | Some cell ->
        (match !cell with
         | None -> cell := Some (J.Object [])
         | Some _ -> ());
        Some cell

  (* bound to one call, truncation marker, name floor-truncation,
     clear when still over budget: the decision core over the
     executed_tool_calls array of the passthrough object *)
  let bound_executed_tool_calls_with_budget item max_metadata_bytes =
    match ensure_tool_call_metadata item with
    | None -> ()
    | Some cell -> (
        match !cell with
        | Some (J.Object fields) -> (
            match List.assoc_opt "executed_tool_calls" fields with
            | Some (J.Array (first :: rest)) ->
                let represented =
                  List.fold_left
                    (fun acc call ->
                      let omitted =
                        match J.find "truncation" call with
                        | Some trunc ->
                            Option.value
                              (Option.map Int64.to_int
                                 (J.opt_int64 trunc "omitted_calls"))
                              ~default:0
                        | None -> 0
                      in
                      acc + 1 + omitted)
                    0 (first :: rest)
                in
                let field_bytes =
                  String.length "\"executed_tool_calls\":"
                in
                let max_call_bytes =
                  max 0 (max_metadata_bytes - field_bytes)
                in
                let truncated =
                  J.Object
                    [ ("name",
                       J.String
                         (Option.value (J.opt_string first "name")
                            ~default:""));
                      ("truncation",
                       J.Object
                         [ ("original_bytes",
                            J.int
                              (String.length (J.to_string first)));
                           ("max_bytes", J.int max_call_bytes);
                           ("omitted_calls",
                            if represented > 1 then
                              J.int (represented - 1)
                            else J.Null) ]) ]
                in
                let calls = J.Array [ truncated ] in
                if String.length (J.to_string calls) > max_call_bytes
                then
                  cell :=
                    Some
                      (J.Object
                         (List.filter
                            (fun (k, _) -> k <> "executed_tool_calls")
                            fields))
                else
                  cell :=
                    Some
                      (J.Object
                         (List.map
                            (fun (k, v) ->
                              if k = "executed_tool_calls" then
                                (k, calls)
                              else (k, v))
                            fields))
            | _ ->
                cell :=
                  Some
                    (J.Object
                       (List.filter
                          (fun (k, _) -> k <> "executed_tool_calls")
                          fields)))
        | _ -> ())
end

(* ---- permissions/local_aliases.rs:
   LocalFileSystemPolicyMatcher::with_path (macOS alias
   normalization is the identity off macOS) ---- *)
module Local_file_system_policy_matcher = struct
  let with_path path evaluate = Ok (evaluate path)
end

(* ---- history/lib.rs: ResponseItemEnvelope Deref/DerefMut,
   RolloutItem / CompactedItem JsonSchema::schema_id,
   session_cwd_from_items ---- *)
module Response_item_envelope = struct
  type 'item t = { envelope_item : 'item ref }
  let deref self = !(self.envelope_item)
  let deref_mut self = self.envelope_item
end

module Rollout_item = struct
  let schema_id () = "codex_history::RolloutItem"
end

module Compacted_item = struct
  let schema_id () = "codex_history::CompactedItem"
end

(* items are rollout wire JSON: first session_meta payload cwd *)
let session_cwd_from_items items =
  List.find_map
    (fun item ->
      if J.opt_string item "type" = Some "session_meta" then
        match J.find "payload" item with
        | Some payload -> J.opt_string payload "cwd"
        | None -> J.opt_string item "cwd"
      else None)
    items

(* ---- history/model_id_ordinals.rs: envelope_ordinal ---- *)
let envelope_ordinal item_id retained_revision =
  let a = Option.bind item_id Hist.item_ordinal_of_id in
  let b = Option.bind retained_revision Hist.item_ordinal_of_id in
  match a, b with
  | Some x, Some y -> Some (max x y)
  | Some x, None -> Some x
  | None, other -> other

(* ---- history/retained_context.rs: AcceptedFileAudio::
   fits_record_budget, RetainedContext bound_user_family /
   bound_sender_deliveries / record_order ---- *)
module Accepted_file_audio = struct
  let fits_record_budget json =
    String.length (J.to_string json) <= Hist.max_record_bytes
end

module Retained_context = struct
  (* families are (items, incomplete) over wire JSON records;
     bound_family_with_limit is the production body *)
  let bound_user_family retains_original items incomplete =
    let max_records =
      if retains_original then max_int else Hist.max_family_records
    in
    Hist.bound_family_with_limit (fun j -> j) items incomplete
      ~max_records ~max_bytes:Hist.max_family_bytes
  let bound_sender_deliveries items =
    let items, _incomplete =
      Hist.bound_family_with_limit (fun j -> j) items false
        ~max_records:Hist.max_family_records
        ~max_bytes:(Hist.max_family_bytes * Hist.max_family_records)
    in
    items
  let record_order next_order acceptance_order =
    let order = Option.value acceptance_order ~default:!next_order in
    next_order := max !next_order (Int64.succ order);
    order
end

(* ---- history/rollout_payload.rs: RolloutEventVisitor
   expecting / visit_map, RolloutEventMap next_key_seed /
   next_value_seed / size_hint ---- *)
module Rollout_event_visitor = struct
  let expecting () = "a rollout event payload"
  (* map is the event object; rejected_audio_file_ids is captured
     from the error field only for turn_complete events *)
  let visit_map fields =
    let event = J.Object fields in
    let rejected =
      if J.opt_string event "type" = Some "turn_complete" then
        match J.find "error" event with
        | Some error -> (
            match J.find "rejected_audio_file_ids" error with
            | Some (J.Array ids) ->
                List.filter_map J.as_string ids
            | _ -> [])
        | None -> []
      else []
    in
    (event, rejected)
end

module Rollout_event_map = struct
  type t = {
    mutable map_fields : (string * J.t) list;
    mutable map_error_field : bool;
    mutable map_rejected_audio_file_ids : J.t option;
  }
  let create fields =
    { map_fields = fields; map_error_field = false;
      map_rejected_audio_file_ids = None }
  let next_key_seed self =
    match self.map_fields with
    | [] -> None
    | (key, _) :: _ ->
        self.map_error_field <- key = "error";
        Some key
  let next_value_seed self =
    match self.map_fields with
    | [] -> None
    | (_, value) :: rest ->
        self.map_fields <- rest;
        if self.map_error_field then
          self.map_rejected_audio_file_ids <-
            J.find "rejected_audio_file_ids" value;
        Some value
  let size_hint self = Some (List.length self.map_fields)
end

let checks =
  [ ( "agent_path_from_str_as_ref_deref_validate",
      Agent_path.from_str "/root/worker_1" = Ok "/root/worker_1"
      && Agent_path.from_str "/morpheus" = Ok "/morpheus"
      && is_error (Agent_path.from_str "/root/Worker")
      && is_error (Agent_path.from_str "/other")
      && Agent_path.as_ref "/root/a" = "/root/a"
      && Agent_path.deref "/root/a" = "/root/a"
      && validate_absolute_path "/root/a/b" = Ok ()
      && is_error (validate_absolute_path "/root/")
      && validate_relative_reference "a/b" = Ok ()
      && is_error (validate_relative_reference "a/") );
    ( "profile_v2_name_from_str_deref",
      Profile_v2_name.from_str "work-1" = Ok "work-1"
      && is_error (Profile_v2_name.from_str "a/b")
      && is_error (Profile_v2_name.from_str "")
      && Profile_v2_name.deref "work" = "work" );
    ( "string_enum_schema_and_provider_auth_cwd",
      J.to_string
        (string_enum_schema_with_description [ "a"; "b" ] "desc")
      = {|{"type":"string","description":"desc","enum":["a","b"]}|}
      && is_default_provider_auth_cwd (default_provider_auth_cwd ())
      && not (is_default_provider_auth_cwd "/nonexistent-xyz-r29") );
    ( "collaboration_settings_ref_and_display_body",
      (let mode =
         { Cfg.mode = Cfg.Mode_default;
           Cfg.settings =
             { Cfg.model = "m"; Cfg.reasoning_effort = None;
               Cfg.developer_instructions = None } }
       in
       (Collaboration_mode.settings_ref mode).Cfg.model = "m")
      && Unexpected_response_error.display_body
           { Errs.ure_status = 500; Errs.ure_body = "  boom  ";
             Errs.ure_user_message = None; Errs.ure_url = None;
             Errs.ure_cf_ray = None; Errs.ure_request_id = None;
             Errs.ure_identity_authorization_error = None;
             Errs.ure_identity_error_code = None }
         = "boom" );
    ( "decode_bytes_and_windows_1252_punct",
      decode_bytes "raw" ("decoded", false) = "decoded"
      && decode_bytes "\xFF" ("decoded", true)
         = J.utf8_lossy "\xFF"
      && is_windows_1252_punct 0x93 && not (is_windows_1252_punct 0x80) );
    ( "deserialize_mcp_tool_input_toml_representable",
      deserialize_mcp_tool_input (J.Object [ ("a", J.int 1) ])
      = Ok [ ("a", J.int 1) ]
      && is_error
           (deserialize_mcp_tool_input (J.Object [ ("a", J.Null) ]))
      && is_error
           (deserialize_mcp_tool_input
              (J.Object [ ("a", J.Number "18446744073709551615") ]))
      && not
           (is_error
              (deserialize_mcp_tool_input
                 (J.Object [ ("a", J.Number "-5") ]))) );
    ( "receiver_agent_identity",
      Collab_agent_tool_call_item.receiver_agent_identity
        [ { Collab_agent_tool_call_item.receiver_thread_id = "t1";
            receiver_agent_nickname = Some "nick";
            receiver_agent_role = None } ]
        "t1"
      = (Some "nick", None)
      && Collab_agent_tool_call_item.receiver_agent_identity [] "t1"
         = (None, None) );
    ( "from_paths_and_from_sandbox_policy",
      (let p =
         File_system_permissions.from_paths
           (Some [ Models.Fs_path "/r" ])
           (Some [ Models.Fs_path "/w" ])
       in
       List.length p.Models.fsp_entries = 2
       && p.Models.fsp_glob_scan_max_depth = None)
      && Managed_file_system_permissions.from_sandbox_policy
           Models.fs_policy_unrestricted
         = Models.Managed_unrestricted
      && (match
            Managed_file_system_permissions.from_sandbox_policy
              { Models.fs_kind = Models.Fs_kind_restricted;
                glob_scan_max_depth = Some 0; fs_entries = [] }
          with
          | Models.Managed_restricted { glob_scan_max_depth = None; _ } ->
              true
          | _ -> false) );
    ( "materialize_project_roots_with",
      Permission_profile.materialize_project_roots_with
        Models.Permission_disabled (fun p -> p)
      = Models.Permission_disabled
      && (match
            Permission_profile.materialize_project_roots_with
              (Models.Permission_managed
                 { file_system = Models.Managed_unrestricted;
                   network = Models.Network_restricted })
              (fun _ -> Models.fs_policy_read_only ())
          with
          | Models.Permission_managed
              { file_system = Models.Managed_restricted _; _ } -> true
          | _ -> false) );
    ( "passthrough_mut_and_ensure_and_bound",
      (match
         Response_item.internal_chat_message_metadata_passthrough_mut
           (J.Object [ ("type", J.String "message") ])
       with
       | Some cell -> !cell = None
       | None -> false)
      && Response_item.internal_chat_message_metadata_passthrough_mut
           (J.Object [ ("type", J.String "compaction_trigger") ])
         = None
      && (match
            Response_item_metadata.ensure_tool_call_metadata
              (J.Object [ ("type", J.String "function_call") ])
          with
          | Some cell -> !cell = Some (J.Object [])
          | None -> false) );
    ( "num_format_formatters",
      (make_en_us_formatter ()).formatter_locale = "en-US"
      && (match make_local_formatter () with
          | None -> true
          | Some f -> f.formatter_locale <> "") );
    ( "reasoning_effort_and_optional_selectors",
      Reasoning_effort.from_str "xhigh" = Ok Cfg.Effort_xhigh
      && Reasoning_effort.from_str "custom-1"
         = Ok (Cfg.Effort_custom "custom-1")
      && is_error (Reasoning_effort.from_str "")
      && deserialize_optional_model_selector
           (fun s -> if s = "ok" then Some s else None)
           (J.String "ok")
         = Some "ok"
      && deserialize_optional_model_selector (fun _ -> Some "x") J.Null
         = None
      && default_true () && is_true true && not (is_true false) );
    ( "catalog_model_deref_mut",
      (let m = { Catalog_model.catalog_model = ref "gpt" } in
       Catalog_model.deref m = "gpt"
       && (Catalog_model.deref_mut m := "gpt2";
           Catalog_model.deref m = "gpt2")) );
    ( "deserialize_optional_rfc3339_timestamp",
      deserialize_optional_rfc3339_timestamp
        (J.String "1970-01-01T00:00:00Z")
      = Some 0L
      && deserialize_optional_rfc3339_timestamp
           (J.String "1970-01-01T01:00:00+01:00")
         = Some 0L
      && deserialize_optional_rfc3339_timestamp (J.String "nope") = None
      && deserialize_optional_rfc3339_timestamp J.Null = None );
    ( "bind_slash_tmp_is_metadata_name_slash_tmp_root",
      is_metadata_name "/work/.git" && not (is_metadata_name "/work/src")
      && (let policy =
            Models.fs_policy_restricted
              [ Models.fs_entry
                  (Models.Fs_special Models.Special_slash_tmp)
                  Models.Access_write ]
          in
          let bound =
            bind_slash_tmp policy
              (Models.Fs_special Models.Special_slash_tmp)
              (Models.Fs_path "/tmp")
          in
          (List.hd bound.Models.fs_entries).entry_path
          = Models.Fs_path "/tmp")
      && (match slash_tmp_root () with
          | Ok p -> starts_with p "/"
          | Error _ -> false) );
    ( "normalize_policy_glob_and_minimal_rejected",
      (let policy =
         ref
           (Models.fs_policy_restricted
              [ Models.fs_entry (Models.Fs_glob_pattern "/w/**")
                  Models.Access_read ])
       in
       is_error (normalize_policy policy))
      && (let policy =
            ref
              (Models.fs_policy_restricted
                 [ Models.fs_entry
                     (Models.Fs_special Models.Special_minimal)
                     Models.Access_read ])
          in
          normalize_policy policy = Error Aux.Intersection_platform_defaults)
      && (let policy =
            ref
              (Models.fs_policy_restricted
                 [ Models.fs_entry (Models.Fs_path "/tmp")
                     Models.Access_write ])
          in
          normalize_policy policy = Ok ()) );
    ( "permissions_private_helpers",
      local_temporary_directories ()
      = (match Sys.getenv_opt "TMPDIR" with
         | Some d when d <> "" && starts_with d "/" -> [ d ]
         | _ -> [])
      && has_explicit_resolved_path_entry
           [ ("/a", Models.Access_read) ] "/a"
      && protected_metadata_names_for_writable_root
           (fun _ -> false) "/w" []
         = Aux.protected_metadata_path_names_full
      && protected_metadata_names_for_writable_root
           (fun p -> p = "/w/.git") "/w" []
         = [ ".agents"; ".codex"; ".aws" ]
      && resolve_file_system_path (Models.Fs_glob_pattern "/x/**") None
         = None
      && resolve_file_system_path (Models.Fs_path "/abs") None
         = Some "/abs"
      && with_local_policy_context "rel" "/cwd" (fun p _ -> p)
         = Some "/cwd/rel"
      && with_local_policy_context "rel" "relative" (fun p _ -> p)
         = None );
    ( "writable_and_unreadable_roots_impl",
      File_system_sandbox_policy.get_writable_roots_with_cwd_impl
        Models.fs_policy_unrestricted "/cwd" "native"
      = []
      && File_system_sandbox_policy.unreadable_roots "/cwd"
           [ ("/cwd/secret", Models.Access_deny);
             ("/", Models.Access_deny);
             ("/cwd/open", Models.Access_read) ]
           None "native"
         = [ "/cwd/secret" ]
      && File_system_sandbox_policy.unreadable_roots "/cwd"
           [ ("/cwd/secret", Models.Access_deny) ]
           (Some (fun _ -> true)) "native"
         = [] );
    ( "protocol_from_str_family",
      Thread_history_mode.from_str "paginated"
      = Ok Proto.History_paginated
      && is_error (Thread_history_mode.from_str "other")
      && Rate_limit_reached_type.from_str "rate_limit_reached"
         = Ok Proto.Rate_limit_reached
      && is_error (Rate_limit_reached_type.from_str "nope")
      && Thread_source.from_str "custom"
         = Ok (Proto.Thread_feature "custom")
      && Network_sandbox_policy.from_str "\"enabled\""
         = Ok Models.Network_enabled
      && is_error (Network_sandbox_policy.from_str "\"bogus\"")
      && default_item_completed_at_ms () = 0L
      && not (is_error (Sandbox_policy.from_str {|{"type":"read-only"}|}))
      && not
           (is_error
              (File_system_sandbox_policy_from_str.from_str
                 {|{"kind":"unrestricted"}|}))) ;
    ( "writable_root_protected_metadata_name",
      Writable_root.path_contains_protected_metadata_name "/w"
        [ ".git" ] "/w/.git/config"
      && not
           (Writable_root.path_contains_protected_metadata_name "/w"
              [ ".git" ] "/w/src/.git")
      && not
           (Writable_root.path_contains_protected_metadata_name "/w"
              [ ".git" ] "/other/.git/config") );
    ( "id_url_toolname_partial_cmp_deref_as_ref",
      Response_item_id.partial_cmp "msg_2" "msg_10" = Some (-1)
      && Response_item_id.deref "msg_1" = "msg_1"
      && Response_item_id.as_ref "msg_1" = "msg_1"
      && Sanitized_git_url.as_ref "https://x" = "https://x"
      && Sanitized_git_url.deref "https://x" = "https://x"
      && Tool_name.partial_cmp
           { Aux.namespace = "a"; name = "z" }
           { Aux.namespace = "b"; name = "a" }
         = Some (-1)
      && format_location "/w/f.rs" 3 5 = "/w/f.rs:3-5"
      && Shell_environment.make_vars [ ("A", "1") ] = [ ("A", "1") ]
      && Shell_environment_windows.make_vars [] = []
      && not (Agent_message_display_version.is_referenceable ()) );
    ( "tool_result_metadata_private_ops",
      (let m =
         Tool_result_metadata.create
           (Some
              (J.Object
                 [ ("openai/resource_access", J.int 1);
                   ("other", J.int 2) ]))
       in
       Tool_result_metadata.set_result_id m (Some "uuid-1");
       Tool_result_metadata.result_id m = Some "uuid-1"
       && Tool_result_metadata.retain_resource_access m
       && Tool_result_metadata.value m
          = Some (J.Object [ ("openai/resource_access", J.int 1) ])
       && Tool_result_metadata.omit_if_smaller m 1000 5 < 1000
       && Tool_result_metadata.result_id m = Some "uuid-1"
       && (Tool_result_metadata.clear_value m;
           Tool_result_metadata.value m = None
           && Tool_result_metadata.result_id m = Some "uuid-1")
       && (Tool_result_metadata.set_result_id m None;
           Tool_result_metadata.result_id m = None)) );
    ( "local_alias_with_path",
      Local_file_system_policy_matcher.with_path "/p" (fun p -> p)
      = Ok "/p" );
    ( "history_envelope_schema_session_cwd_ordinal",
      (let e = { Response_item_envelope.envelope_item = ref 1 } in
       Response_item_envelope.deref e = 1
       && (Response_item_envelope.deref_mut e := 2;
           Response_item_envelope.deref e = 2))
      && Rollout_item.schema_id () = "codex_history::RolloutItem"
      && Compacted_item.schema_id () = "codex_history::CompactedItem"
      && session_cwd_from_items
           [ J.Object [ ("type", J.String "event_msg") ];
             J.Object
               [ ("type", J.String "session_meta");
                 ("payload",
                  J.Object [ ("cwd", J.String "/work") ]) ] ]
         = Some "/work"
      && envelope_ordinal (Some "msg_3") (Some "msg_7") = Some 7L
      && envelope_ordinal None None = None );
    ( "retained_context_private_ops",
      Accepted_file_audio.fits_record_budget (J.String "small")
      && (let next = ref 5L in
          Retained_context.record_order next None = 5L
          && !next = 6L
          && Retained_context.record_order next (Some 3L) = 3L
          && !next = 6L)
      && (let items, incomplete =
            Retained_context.bound_user_family false [] false
          in
          items = [] && not incomplete)
      && Retained_context.bound_sender_deliveries [] = [] );
    ( "rollout_payload_visitor_map",
      Rollout_event_visitor.expecting () = "a rollout event payload"
      && (let event, rejected =
            Rollout_event_visitor.visit_map
              [ ("type", J.String "turn_complete");
                ("error",
                 J.Object
                   [ ("rejected_audio_file_ids",
                      J.Array [ J.String "f1" ]) ]) ]
          in
          J.opt_string event "type" = Some "turn_complete"
          && rejected = [ "f1" ])
      && (let map =
            Rollout_event_map.create
              [ ("error", J.Object [ ("rejected_audio_file_ids",
                                       J.Array []) ]);
                ("type", J.String "turn_complete") ]
          in
          Rollout_event_map.size_hint map = Some 2
          && Rollout_event_map.next_key_seed map = Some "error"
          && Rollout_event_map.next_value_seed map <> None
          && map.map_rejected_audio_file_ids = Some (J.Array [])
          && Rollout_event_map.next_key_seed map = Some "type") );
  ]

let check_count = List.length checks
