(* Completeness deepening round 4 (2026-12-24): plugin store
   root supply and remote-plugin identity semantics, the shallow
   surface the generic naming-contract engine only pinned in
   codex_provider_surface_plugin.  Transcribes at baseline 52baeae:
   plugin-materialization/src/store.rs (root supply, version
   resolution, receipt staging, entry-state classification,
   staging root, old-version retention), remote.rs (scope /
   marketplace canonicalization, local id, valid remote id),
   remote_bundle.rs (bundle validation ladder, download failure
   reason, sub error type), and the core-plugin-common installed /
   plugin_id / identity helpers those bodies delegate to, plus
   utils/plugins agent-plugin schema recognition.  Filesystem
   effects stay decisions over supplied entries/contents; the one
   real directory read (active version) mirrors upstream exactly.
   Copy complete first; literals and error wording verbatim.
   Overlap registered only: SHA-256 reused from
   Codex_encoding_utilities; nothing replaced. *)

module J = Codex_json

(* ---------- constants (verbatim) ---------- *)

let default_plugin_version = "local"
let plugins_cache_dir = "plugins/cache"
let plugins_data_dir = "plugins/data"
let agent_plugins_data_dir = "agent-plugins"
let remote_plugin_staging_dir = ".remote-plugin-install-staging"
let remote_plugin_install_metadata_file = ".codex-remote-plugin-install.json"
let remote_plugin_install_metadata_schema_version = 1
let max_remote_install_metadata_bytes = 16 * 1024
let max_remote_plugin_id_bytes = 1024
let default_agent_plugin_version = "1.0.0"
let remote_global_marketplace_name = "openai-curated-remote"
let remote_created_by_me_marketplace_name = "created-by-me-remote"
let remote_workspace_marketplace_name = "workspace-directory"
let remote_workspace_shared_with_me_marketplace_name =
  "workspace-shared-with-me"

let remote_workspace_shared_with_me_private_marketplace_name =
  "workspace-shared-with-me-private"

let remote_workspace_shared_with_me_unlisted_marketplace_name =
  "workspace-shared-with-me-unlisted"

let remote_global_marketplace_display_name = "OpenAI Curated Remote"
let remote_created_by_me_marketplace_display_name = "Created by me"
let remote_workspace_marketplace_display_name = "Workspace Directory"
let remote_workspace_shared_with_me_private_marketplace_display_name =
  "Shared with me"

let remote_workspace_shared_with_me_unlisted_marketplace_display_name =
  "Shared with me (unlisted)"

let oai_product_sku_header = "OAI-Product-Sku"
let codex_product_sku = "codex"
let remote_plugin_catalog_timeout_secs = 30
let max_remote_installed_plugin_pages = 100
let remote_plugin_list_page_limit = 200

let remote_installed_marketplace_display_order =
  [
    (remote_global_marketplace_name, remote_global_marketplace_display_name);
    ( remote_created_by_me_marketplace_name,
      remote_created_by_me_marketplace_display_name );
    ( remote_workspace_marketplace_name,
      remote_workspace_marketplace_display_name );
    ( remote_workspace_shared_with_me_marketplace_name,
      remote_workspace_shared_with_me_private_marketplace_display_name );
    ( remote_workspace_shared_with_me_private_marketplace_name,
      remote_workspace_shared_with_me_private_marketplace_display_name );
    ( remote_workspace_shared_with_me_unlisted_marketplace_name,
      remote_workspace_shared_with_me_unlisted_marketplace_display_name );
  ]

let agent_plugin_manifest_relative_path = "plugin.json"

let agent_plugin_schema_uri =
  "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"

let supported_agent_plugin_schema_uris = [ agent_plugin_schema_uri ]
let agent_plugin_schema_prefix = "https://agent-plugins.org/schemas/"

(* ---------- small helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0

(* Rust str::trim: Unicode Pattern_White_Space.  The ASCII set plus
   the common Unicode spaces encoded in UTF-8; byte-wise scan is
   safe because none of these sequences occur inside another
   multi-byte character. *)
let trim s =
  let spaces =
    [
      " "; "\t"; "\n"; "\x0b"; "\x0c"; "\r"; "\xc2\x85"; "\xc2\xa0";
      "\xe1\x9a\x80"; "\xe2\x80\x80"; "\xe2\x80\x81"; "\xe2\x80\x82";
      "\xe2\x80\x83"; "\xe2\x80\x84"; "\xe2\x80\x85"; "\xe2\x80\x86";
      "\xe2\x80\x87"; "\xe2\x80\x88"; "\xe2\x80\x89"; "\xe2\x80\x8a";
      "\xe2\x80\xa8"; "\xe2\x80\xa9"; "\xe2\x80\xaf"; "\xe2\x81\x9f";
      "\xe3\x80\x80";
    ]
  in
  let strip_front s =
    let rec go s =
      match List.find_opt (fun p -> starts_with p s) spaces with
      | Some p -> go (String.sub s (String.length p) (String.length s - String.length p))
      | None -> s
    in
    go s
  in
  let strip_back s =
    let rec go s =
      match List.find_opt (fun p -> ends_with p s) spaces with
      | Some p -> go (String.sub s 0 (String.length s - String.length p))
      | None -> s
    in
    go s
  in
  strip_back (strip_front s)

let is_ascii_alphanumeric c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')

let all_chars pred s =
  let rec go i = i >= String.length s || (pred s.[i] && go (i + 1)) in
  go 0

let hex_prefix bytes count =
  let hex = "0123456789abcdef" in
  let buf = Buffer.create (count * 2) in
  let take = min count (String.length bytes) in
  for i = 0 to take - 1 do
    let byte = Char.code bytes.[i] in
    Buffer.add_char buf hex.[byte lsr 4];
    Buffer.add_char buf hex.[byte land 0x0f]
  done;
  Buffer.contents buf

(* PathBuf::join on POSIX: an absolute component replaces, a
   relative one appends with exactly one separator; empty
   component leaves a trailing separator in Rust display of the
   joined path only when the base has none. *)
let path_join base component =
  if component = "" then base
  else if component.[0] = '/' then component
  else if base = "" then component
  else if ends_with "/" base then base ^ component
  else base ^ "/" ^ component

let path_parent path =
  let trimmed =
    let rec strip s =
      if String.length s > 1 && ends_with "/" s then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  match String.rindex_opt trimmed '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub trimmed 0 i)

let path_file_name path =
  let trimmed =
    let rec strip s =
      if String.length s > 1 && ends_with "/" s then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  match String.rindex_opt trimmed '/' with
  | None -> if trimmed = "" then None else Some trimmed
  | Some i ->
      let name =
        String.sub trimmed (i + 1) (String.length trimmed - i - 1)
      in
      if name = "" || name = "." || name = ".." then None else Some name

(* ---------- plugin id (core-plugin-common/plugin_id.rs) ---------- *)

type plugin_id = { plugin_name : string; marketplace_name : string }

let validate_plugin_segment segment kind =
  if segment = "" then
    Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else
    let allow_dots = kind = "plugin name" in
    if allow_dots && (segment = "." || segment = "..") then
      Error (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
    else if
      allow_dots
      && (starts_with "." segment || ends_with "." segment
         || contains_sub segment "..")
    then
      Error
        (Printf.sprintf
           "invalid %s: dots must separate non-empty name segments" kind)
    else if
      not
        (all_chars
           (fun ch ->
             is_ascii_alphanumeric ch || ch = '-' || ch = '_'
             || (allow_dots && ch = '.'))
           segment)
    then
      let allowed_characters =
        if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
        else "ASCII letters, digits, `_`, and `-`"
      in
      Error
        (Printf.sprintf "invalid %s: only %s are allowed" kind
           allowed_characters)
    else Ok ()

let plugin_id_new plugin_name marketplace_name =
  match validate_plugin_segment plugin_name "plugin name" with
  | Error e -> Error e
  | Ok () -> (
      match validate_plugin_segment marketplace_name "marketplace name" with
      | Error e -> Error e
      | Ok () -> Ok { plugin_name; marketplace_name })

let plugin_id_parse plugin_key =
  match String.rindex_opt plugin_key '@' with
  | None ->
      Error
        (Printf.sprintf
           "invalid plugin key `%s`; expected <plugin>@<marketplace>"
           plugin_key)
  | Some i ->
      let plugin_name = String.sub plugin_key 0 i in
      let marketplace_name =
        String.sub plugin_key (i + 1) (String.length plugin_key - i - 1)
      in
      if plugin_name = "" || marketplace_name = "" then
        Error
          (Printf.sprintf
             "invalid plugin key `%s`; expected <plugin>@<marketplace>"
             plugin_key)
      else
        match plugin_id_new plugin_name marketplace_name with
        | Ok id -> Ok id
        | Error message ->
            Error (Printf.sprintf "%s in `%s`" message plugin_key)

let plugin_id_as_key id = id.plugin_name ^ "@" ^ id.marketplace_name

(* core-plugin-common/identity.rs *)
type plugin_identity =
  | Remote_identity of string
  | Local_identity of string

let plugin_identity_as_str = function
  | Remote_identity remote_plugin_id -> remote_plugin_id
  | Local_identity plugin_id -> plugin_id

(* ---------- installed versions (core-plugin-common/installed.rs) ---------- *)

let validate_plugin_version_segment plugin_version =
  if plugin_version = "" then
    Error "invalid plugin version: must not be empty"
  else if plugin_version = "." || plugin_version = ".." then
    Error "invalid plugin version: path traversal is not allowed"
  else if
    not
      (all_chars
         (fun ch ->
           is_ascii_alphanumeric ch || ch = '-' || ch = '_' || ch = '.'
           || ch = '+')
         plugin_version)
  then
    Error
      "invalid plugin version: only ASCII letters, digits, `.`, `+`, `_`, \
       and `-` are allowed"
  else Ok ()

(* semver::Version::parse + Ord: strict X.Y.Z numeric core without
   leading zeros, dot-separated prerelease identifiers (numeric
   compared numerically and below alphanumeric, shorter prefix
   below longer, release above any prerelease), build metadata
   validated but ignored for precedence. *)
type semver = {
  major : int64;
  minor : int64;
  patch : int64;
  prerelease : string list;
}

let is_digit c = c >= '0' && c <= '9'
let is_semver_ident_char c = is_ascii_alphanumeric c || c = '-'

let parse_semver_number s =
  if s = "" || not (all_chars is_digit s) then None
  else if String.length s > 1 && s.[0] = '0' then None
  else Int64.of_string_opt s

let parse_semver s =
  let core_pre, build =
    match String.index_opt s '+' with
    | None -> (s, None)
    | Some i ->
        ( String.sub s 0 i,
          Some (String.sub s (i + 1) (String.length s - i - 1)) )
  in
  let build_ok =
    match build with
    | None -> true
    | Some b ->
        b <> ""
        && List.for_all
             (fun ident -> ident <> "" && all_chars is_semver_ident_char ident)
             (String.split_on_char '.' b)
  in
  if not build_ok then None
  else
    let core, prerelease =
      match String.index_opt core_pre '-' with
      | None -> (core_pre, [])
      | Some i ->
          ( String.sub core_pre 0 i,
            String.split_on_char '.'
              (String.sub core_pre (i + 1) (String.length core_pre - i - 1))
          )
    in
    let prerelease_ok =
      List.for_all
        (fun ident ->
          ident <> "" && all_chars is_semver_ident_char ident
          && not
               (all_chars is_digit ident && String.length ident > 1
               && ident.[0] = '0'))
        prerelease
    in
    if not prerelease_ok then None
    else
      match String.split_on_char '.' core with
      | [ major; minor; patch ] -> (
          match
            ( parse_semver_number major,
              parse_semver_number minor,
              parse_semver_number patch )
          with
          | Some major, Some minor, Some patch ->
              Some { major; minor; patch; prerelease }
          | _ -> None)
      | _ -> None

let compare_semver left right =
  let core =
    let c = Int64.compare left.major right.major in
    if c <> 0 then c
    else
      let c = Int64.compare left.minor right.minor in
      if c <> 0 then c else Int64.compare left.patch right.patch
  in
  if core <> 0 then core
  else
    match (left.prerelease, right.prerelease) with
    | [], [] -> 0
    | [], _ -> 1
    | _, [] -> -1
    | l, r ->
        let rec go l r =
          match (l, r) with
          | [], [] -> 0
          | [], _ -> -1
          | _, [] -> 1
          | a :: l', b :: r' ->
              let a_num = all_chars is_digit a in
              let b_num = all_chars is_digit b in
              let c =
                if a_num && b_num then
                  (* no leading zeros: length then lexical *)
                  let by_len = compare (String.length a) (String.length b) in
                  if by_len <> 0 then by_len else String.compare a b
                else if a_num then -1
                else if b_num then 1
                else String.compare a b
              in
              if c <> 0 then c else go l' r'
        in
        go l r

let compare_plugin_versions left right =
  match (parse_semver left, parse_semver right) with
  | Some l, Some r -> compare_semver l r
  | _ -> String.compare left right

(* Directory-entry decision core of active_plugin_version: only
   directory entries with a valid version segment count; sorted
   by compare_plugin_versions; "local" wins over every version;
   otherwise the greatest. *)
let active_plugin_version_of_entries entries =
  let discovered =
    entries
    |> List.filter_map (fun (name, is_dir) ->
           if is_dir && validate_plugin_version_segment name = Ok () then
             Some name
           else None)
    |> List.sort compare_plugin_versions
  in
  if discovered = [] then None
  else if List.mem default_plugin_version discovered then
    Some default_plugin_version
  else Some (List.nth discovered (List.length discovered - 1))

let active_plugin_version_of_dir plugin_base_root =
  match Sys.readdir plugin_base_root with
  | exception Sys_error _ -> None
  | names ->
      let entries =
        Array.to_list names
        |> List.map (fun name ->
               let is_dir =
                 try Sys.is_directory (path_join plugin_base_root name)
                 with Sys_error _ -> false
               in
               (name, is_dir))
      in
      active_plugin_version_of_entries entries

(* parse_remote_plugin_id over receipt contents.  serde error text
   is not reproduced; the wording around it is verbatim and the
   parse failure class is named. *)
let parse_remote_plugin_id contents =
  match J.of_string contents with
  | Error _ ->
      Error "failed to parse remote plugin install metadata: invalid JSON"
  | Ok json -> (
      let schema_version =
        match J.get "schema_version" json with
        | Some (J.Num n) -> int_of_string_opt n
        | _ -> None
      in
      let remote_plugin_id = J.get_string "remote_plugin_id" json in
      match (schema_version, remote_plugin_id) with
      | None, _ | _, None ->
          Error "failed to parse remote plugin install metadata: invalid JSON"
      | Some schema_version, Some remote_plugin_id ->
          if schema_version <> remote_plugin_install_metadata_schema_version
          then
            Error
              (Printf.sprintf
                 "unsupported remote plugin install metadata schema \
                  version: %d"
                 schema_version)
          else
            let remote_plugin_id = trim remote_plugin_id in
            if remote_plugin_id = "" then
              Error
                "invalid remote plugin install metadata: remote plugin id \
                 must not be blank"
            else Ok remote_plugin_id)

(* read_remote_plugin_id decision over the bytes read (the
   nonblocking regular-file open stays root/environment). *)
let read_remote_plugin_id_of_contents contents =
  if String.length contents > max_remote_install_metadata_bytes then
    Error "remote installation metadata exceeds its byte limit"
  else
    match parse_remote_plugin_id contents with
    | Error e -> Error e
    | Ok id ->
        if String.length id > max_remote_plugin_id_bytes then
          Error "remote plugin ID exceeds its byte limit"
        else Ok (Some id)

(* ---------- store root supply (store.rs) ---------- *)

type plugin_store_roots = {
  store_codex_home : string;
  store_root : string;
  store_data_root : string;
}

(* try_new: cache root and data root are resolved (and must be
   absolute) before the home itself, in that error order. *)
let plugin_store_try_new codex_home =
  let root = path_join codex_home plugins_cache_dir in
  let data_root = path_join codex_home plugins_data_dir in
  let absolute p = starts_with "/" p in
  if not (absolute root) then
    Error "failed to resolve plugin cache root: path is not absolute"
  else if not (absolute data_root) then
    Error "failed to resolve plugin data root: path is not absolute"
  else if not (absolute codex_home) then
    Error "failed to resolve Codex home: path is not absolute"
  else Ok { store_codex_home = codex_home; store_root = root; store_data_root = data_root }

let plugin_store_new codex_home =
  match plugin_store_try_new codex_home with
  | Ok roots -> roots
  | Error err ->
      failwith
        (Printf.sprintf "plugin cache root should be absolute: %s" err)

let plugin_base_root roots plugin_id =
  path_join (path_join roots.store_root plugin_id.marketplace_name)
    plugin_id.plugin_name

let plugin_root roots plugin_id plugin_version =
  path_join (plugin_base_root roots plugin_id) plugin_version

let plugin_data_root roots plugin_id =
  path_join roots.store_data_root
    (plugin_id.plugin_name ^ "-" ^ plugin_id.marketplace_name)

let agent_plugin_data_root roots plugin_id =
  let digest_input =
    plugin_id.marketplace_name ^ "\000" ^ plugin_id.plugin_name
  in
  let digest = Codex_encoding_utilities.sha256 digest_input in
  path_join
    (path_join roots.store_data_root agent_plugins_data_dir)
    (hex_prefix digest 32)

type plugin_manifest_format = Legacy | Agent_plugin

let plugin_data_root_for_format roots plugin_id = function
  | Agent_plugin -> agent_plugin_data_root roots plugin_id
  | Legacy -> plugin_data_root roots plugin_id

let remote_plugin_install_metadata_path roots plugin_id =
  path_join (plugin_base_root roots plugin_id)
    remote_plugin_install_metadata_file

(* Active installation over supplied base-root entries. *)
let active_plugin_root_of_entries roots plugin_id entries =
  match active_plugin_version_of_entries entries with
  | None -> None
  | Some version -> Some (plugin_root roots plugin_id version)

type active_plugin_installation = {
  installation_plugin_id : plugin_id;
  installation_root : string;
  installation_metadata_path : string;
}

let active_plugin_installation_of_entries roots plugin_id entries =
  match active_plugin_root_of_entries roots plugin_id entries with
  | None -> None
  | Some root ->
      Some
        {
          installation_plugin_id = plugin_id;
          installation_root = root;
          installation_metadata_path =
            remote_plugin_install_metadata_path roots plugin_id;
        }

let is_installed_of_entries entries =
  active_plugin_version_of_entries entries <> None

(* write_remote_plugin_id gate + staged receipt contents
   (stage_remote_plugin_install_metadata): trim, blank and byte
   limit wording, pretty JSON plus trailing newline. *)
let stage_remote_plugin_install_metadata_contents remote_plugin_id =
  let remote_plugin_id = trim remote_plugin_id in
  if remote_plugin_id = "" then
    Error
      "invalid remote plugin install metadata: remote plugin id must not \
       be blank"
  else if String.length remote_plugin_id > max_remote_plugin_id_bytes then
    Error "remote plugin ID exceeds its byte limit"
  else
    Ok
      (J.to_string_pretty
         (J.obj
            [
              ( "schema_version",
                J.int remote_plugin_install_metadata_schema_version );
              ("remote_plugin_id", J.str remote_plugin_id);
            ])
      ^ "\n")

let write_remote_plugin_id_decision ~installed plugin_id remote_plugin_id =
  if not installed then
    Error
      (Printf.sprintf
         "cannot write remote identity for uninstalled plugin `%s`"
         (plugin_id_as_key plugin_id))
  else stage_remote_plugin_install_metadata_contents remote_plugin_id

let error_context_sub_error_type context =
  String.map
    (fun c -> if c = ' ' then '_' else Char.lowercase_ascii c)
    context

type plugin_store_error =
  | Store_io of string * string (* context, source display *)
  | Store_invalid of string

let plugin_store_error_display = function
  | Store_io (context, source) -> context ^ ": " ^ source
  | Store_invalid message -> message

let plugin_store_error_sub_error_type = function
  | Store_io (context, _) -> Some (error_context_sub_error_type context)
  | Store_invalid _ -> None

(* ---------- manifest version resolution (store.rs) ---------- *)

type agent_plugin_schema_status = Supported | Unsupported | Unrelated

let agent_plugin_schema_status contents =
  match J.of_string contents with
  | Error _ -> Unrelated
  | Ok value -> (
      match J.get_string "$schema" value with
      | None -> Unrelated
      | Some schema ->
          if List.mem schema supported_agent_plugin_schema_uris then
            Supported
          else if starts_with agent_plugin_schema_prefix schema then
            Unsupported
          else Unrelated)

type install_manifest = On_disk | Fallback of string

(* resolve_install_manifest: a real on-disk manifest always wins
   over the fallback. *)
let resolve_install_manifest ~on_disk_manifest_present = function
  | Fallback _ when on_disk_manifest_present -> On_disk
  | manifest -> manifest

(* plugin_manifest_version_for_source over manifest contents. *)
let plugin_manifest_version_of_contents contents =
  let is_agent_plugin = agent_plugin_schema_status contents = Supported in
  match J.of_string contents with
  | Error _ -> Error "failed to parse plugin.json: invalid JSON"
  | Ok json -> (
      match J.get "version" json with
      | None | Some J.Null -> Ok (None, is_agent_plugin)
      | Some (J.Str version) ->
          let version = trim version in
          if is_agent_plugin then
            Ok
              ( (if version = "" then None else Some version),
                true )
          else if version = "" then
            Error
              "invalid plugin version in plugin.json: must not be blank"
          else Ok (Some version, false)
      | Some _ ->
          Error
            "invalid plugin version in plugin.json: expected string")

(* plugin_version_for_install_manifest: defaults local / 1.0.0;
   an invalid agent-plugin version becomes a hashed segment
   instead of an error. *)
let plugin_version_for_manifest_contents contents =
  match plugin_manifest_version_of_contents contents with
  | Error e -> Error e
  | Ok (version, is_agent_plugin) ->
      let plugin_version =
        match version with
        | Some v -> v
        | None ->
            if is_agent_plugin then default_agent_plugin_version
            else default_plugin_version
      in
      (match validate_plugin_version_segment plugin_version with
       | Ok () -> Ok plugin_version
       | Error _ when is_agent_plugin ->
           let digest = Codex_encoding_utilities.sha256 plugin_version in
           Ok ("agent-plugins-" ^ hex_prefix digest 12)
       | Error message -> Error message)

(* validated_install_manifest name gate over the loaded name. *)
let validated_install_manifest_name ~manifest_name plugin_id =
  match validate_plugin_segment manifest_name "plugin name" with
  | Error e -> Error e
  | Ok () ->
      if manifest_name <> plugin_id.plugin_name then
        Error
          (Printf.sprintf
             "plugin.json name `%s` does not match marketplace plugin \
              name `%s`"
             manifest_name plugin_id.plugin_name)
      else Ok ()

(* migrate_staged_commands gate: agent plugins skip migration. *)
let migrate_staged_commands_decision ~plugin_json_contents =
  match plugin_json_contents with
  | Some contents when agent_plugin_schema_status contents = Supported ->
      `Skip_agent_plugin
  | _ -> `Migrate

(* ---------- entry state / replacement decisions ---------- *)

type plugin_store_entry_state =
  | Absent
  | Symlink of string
  | Remote of string * string option
  | Missing_receipt of string
  | Replaceable of string option

let is_valid_remote_plugin_id plugin_id =
  plugin_id <> ""
  && all_chars
       (fun ch -> is_ascii_alphanumeric ch || ch = '-' || ch = '_' || ch = '~')
       plugin_id

(* PluginStoreEntryState::read classification over the receipt
   read outcome and the active version.  [receipt] is
   Ok id-option, or Error (context, kind) for an io failure;
   permission-denied and symlinked receipts degrade to
   Replaceable instead of erroring. *)
let entry_state_classify ~receipt ~receipt_is_symlink ~active_version =
  match (receipt, active_version) with
  | Ok (Some id), version when is_valid_remote_plugin_id id ->
      Ok (Remote (id, version))
  | Ok None, Some version -> Ok (Missing_receipt version)
  | Error (context, kind), _
    when kind <> "permission_denied" && not receipt_is_symlink ->
      Error (Store_io (context, kind))
  | _, version -> Ok (Replaceable version)

let entry_state_matches_remote_release state ~remote_id ~version =
  match state with
  | Remote (id, Some local) -> id = remote_id && local = version
  | _ -> false

(* backfill_remote_plugin_id gate after the same-release check. *)
let backfill_decision state ~version =
  match state with
  | Missing_receipt local when local = version -> `Proceed
  | _ -> `Error "plugin changed before receipt backfill"

(* staging_dir_for: staging lives inside the marketplace parent
   so renames stay on one mount. *)
let staging_dir_for live =
  match path_parent live with
  | None -> Error "invalid plugin cache root"
  | Some marketplace -> Ok (path_join marketplace remote_plugin_staging_dir)

let staging_dir_safety_decision ~is_dir =
  if is_dir then Ok () else Error "unsafe plugin staging directory"

(* remove_old_plugin_versions selection + retention rule. *)
let old_plugin_version_would_stay_active ~old_version ~new_version =
  old_version = default_plugin_version
  || compare_plugin_versions old_version new_version > 0

let removable_old_versions ~entries ~new_version =
  entries
  |> List.filter_map (fun (name, is_dir) ->
         if
           is_dir && name <> new_version
           && validate_plugin_version_segment name = Ok ()
         then Some name
         else None)

let remove_old_failure_error ~new_version ~version =
  Printf.sprintf
    "failed to activate updated plugin cache version `%s` while `%s` \
     remains active"
    new_version version

(* replace_remote_plugin_root preconditions. *)
let replace_remote_precondition ~staged_present ~before ~current =
  if (not staged_present && before = Absent) || current <> before then
    Error "plugin cache entry changed or is locally owned"
  else Ok ()

(* Local fast-path activation gate in replace_local_plugin_root. *)
let local_fast_path_decision ~target_exists ~target_version_exists
    ~receipt_is_symlink ~receipt_id =
  target_exists && not target_version_exists && not receipt_is_symlink
  && receipt_id = Ok None

(* ---------- remote scope / canonicalization (remote.rs) ---------- *)

type remote_plugin_scope = Global | User | Workspace

let remote_plugin_scope_telemetry_label = function
  | Global -> "marketplace"
  | Workspace -> "workspace"
  | User -> "user"

let remote_plugin_scope_api_value = function
  | Global -> "GLOBAL"
  | User -> "USER"
  | Workspace -> "WORKSPACE"

let remote_plugin_scope_of_api_value = function
  | "GLOBAL" -> Some Global
  | "USER" -> Some User
  | "WORKSPACE" -> Some Workspace
  | _ -> None

let remote_plugin_scope_marketplace_name = function
  | Global -> remote_global_marketplace_name
  | User -> remote_created_by_me_marketplace_name
  | Workspace -> remote_workspace_marketplace_name

let remote_plugin_scope_marketplace_display_name = function
  | Global -> remote_global_marketplace_display_name
  | User -> remote_created_by_me_marketplace_display_name
  | Workspace -> remote_workspace_marketplace_display_name

let remote_plugin_scope_from_marketplace_name name =
  if name = remote_global_marketplace_name then Some Global
  else if name = remote_created_by_me_marketplace_name then Some User
  else if
    name = remote_workspace_marketplace_name
    || name = remote_workspace_shared_with_me_marketplace_name
    || name = remote_workspace_shared_with_me_private_marketplace_name
    || name = remote_workspace_shared_with_me_unlisted_marketplace_name
  then Some Workspace
  else None

type remote_plugin_share_discoverability = Listed | Private | Unlisted

let workspace_plugin_discoverability ~plugin_id ~discoverability =
  match discoverability with
  | Some d -> Ok d
  | None ->
      Error
        (Printf.sprintf
           "workspace plugin `%s` did not include discoverability"
           plugin_id)

let remote_plugin_canonical_marketplace_name ~plugin_id ~scope
    ~discoverability =
  match scope with
  | Global -> Ok remote_global_marketplace_name
  | User -> Ok remote_created_by_me_marketplace_name
  | Workspace -> (
      match workspace_plugin_discoverability ~plugin_id ~discoverability with
      | Error e -> Error e
      | Ok Listed -> Ok remote_workspace_marketplace_name
      | Ok (Private | Unlisted) ->
          Ok remote_workspace_shared_with_me_marketplace_name)

let local_plugin_id ~plugin_id ~name ~scope ~discoverability =
  match
    remote_plugin_canonical_marketplace_name ~plugin_id ~scope
      ~discoverability
  with
  | Error e -> Error e
  | Ok marketplace_name -> (
      match plugin_id_new name marketplace_name with
      | Ok id -> Ok id
      | Error err ->
          Error
            (Printf.sprintf
               "invalid remote plugin config id for `%s` in `%s`: %s" name
               marketplace_name err))

type remote_plugin_install_policy_source =
  | Workspace_setting
  | Implicit_canonical_app
  | Unknown_policy_source

let remote_plugin_install_policy_source_of_wire = function
  | "WORKSPACE_SETTING" -> Workspace_setting
  | "IMPLICIT_CANONICAL_APP" -> Implicit_canonical_app
  | _ -> Unknown_policy_source

let install_policy_source_into_protocol = function
  | Workspace_setting -> Some "WorkspaceSetting"
  | Implicit_canonical_app -> Some "ImplicitCanonicalApp"
  | Unknown_policy_source -> None

(* with_cached_clients product SKU default. *)
let remote_plugin_product_sku = function
  | Some sku -> sku
  | None -> codex_product_sku

(* prepare_authenticated_request origin gate wording. *)
let authenticated_request_origin_decision ~same_origin ~runtime_present
    ~runtime_initialized =
  if not same_origin then
    Error "authenticated plugin request must use the configured service origin"
  else if runtime_present && not runtime_initialized then
    Error "runtime authentication has not been initialized"
  else Ok ()

(* ---------- bundle validation (remote_bundle.rs) ---------- *)

type bundle_download_error =
  | Unsigned_blocked
  | Signature_rejected
  | Invalid_metadata
  | Url_unavailable

let bundle_download_error_as_str = function
  | Unsigned_blocked -> "unsigned_blocked"
  | Signature_rejected -> "signature_rejected"
  | Invalid_metadata -> "invalid_metadata"
  | Url_unavailable -> "url_unavailable"

let bundle_download_error_of_str = function
  | "unsigned_blocked" -> Some Unsigned_blocked
  | "signature_rejected" -> Some Signature_rejected
  | "invalid_metadata" -> Some Invalid_metadata
  | "url_unavailable" -> Some Url_unavailable
  | _ -> None

type remote_plugin_bundle_install_error =
  | Missing_release_version of string
  | Invalid_release_version of string * string
  | Missing_bundle_download_url of
      string * bundle_download_error option * string option
  | Invalid_bundle_download_url of string * string
  | Unsupported_bundle_download_url_scheme of string * string
  | Invalid_plugin_id of string * string
  | Download_request of string * string
  | Download_status of string * int * string
  | Download_body of string * string
  | Download_too_large of string * int64
  | Unsupported_bundle_download_final_url of string * string
  | Archive_verification of string * string * string
  | Extracted_bundle_too_large of int64 * int64
  | Bundle_io of string * string
  | Invalid_bundle of string
  | Bundle_store of plugin_store_error

let bundle_install_error_display = function
  | Missing_release_version remote_plugin_id ->
      Printf.sprintf
        "backend did not return a release version for remote plugin `%s`"
        remote_plugin_id
  | Invalid_release_version (remote_plugin_id, message) ->
      Printf.sprintf
        "backend returned an invalid release version for remote plugin \
         `%s`: %s"
        remote_plugin_id message
  | Missing_bundle_download_url (remote_plugin_id, _, _) ->
      Printf.sprintf
        "backend did not return a download URL for remote plugin `%s`"
        remote_plugin_id
  | Invalid_bundle_download_url (remote_plugin_id, source) ->
      Printf.sprintf
        "backend returned an invalid download URL for remote plugin \
         `%s`: %s"
        remote_plugin_id source
  | Unsupported_bundle_download_url_scheme (remote_plugin_id, scheme) ->
      Printf.sprintf
        "backend returned an unsupported download URL scheme for remote \
         plugin `%s`: %s"
        remote_plugin_id scheme
  | Invalid_plugin_id (remote_plugin_id, source) ->
      Printf.sprintf
        "backend returned an invalid local plugin id for remote plugin \
         `%s`: %s"
        remote_plugin_id source
  | Download_request (host, source) ->
      Printf.sprintf
        "failed to send remote plugin bundle download request to %s: %s"
        host source
  | Download_status (host, status, body) ->
      Printf.sprintf
        "remote plugin bundle download from %s failed with status %d: %s"
        host status body
  | Download_body (host, source) ->
      Printf.sprintf
        "failed to read remote plugin bundle download response from %s: %s"
        host source
  | Download_too_large (host, max_bytes) ->
      Printf.sprintf
        "remote plugin bundle download from %s exceeded maximum size of \
         %Ld bytes"
        host max_bytes
  | Unsupported_bundle_download_final_url (host, scheme) ->
      Printf.sprintf
        "remote plugin bundle download from %s resolved to unsupported \
         URL scheme %s"
        host scheme
  | Archive_verification (plugin_id, plugin_version, source) ->
      Printf.sprintf
        "plugin `%s` version `%s` failed archive verification: %s"
        plugin_id plugin_version source
  | Extracted_bundle_too_large (bytes, max_bytes) ->
      Printf.sprintf
        "remote plugin bundle extracted size would be %Ld bytes, \
         exceeding the maximum total size of %Ld bytes"
        bytes max_bytes
  | Bundle_io (context, source) -> context ^ ": " ^ source
  | Invalid_bundle message -> message
  | Bundle_store err -> plugin_store_error_display err

let download_failure_reason = function
  | Missing_bundle_download_url (_, reason, _) ->
      Some
        (match reason with
         | None -> "unknown"
         | Some reason -> bundle_download_error_as_str reason)
  | Invalid_bundle_download_url _
  | Unsupported_bundle_download_url_scheme _
  | Download_request _ | Download_status _ | Download_body _
  | Download_too_large _ | Unsupported_bundle_download_final_url _ ->
      Some "download_error"
  | Missing_release_version _ | Invalid_release_version _
  | Invalid_plugin_id _ | Archive_verification _
  | Extracted_bundle_too_large _ | Bundle_io _ | Invalid_bundle _
  | Bundle_store _ ->
      None

let http_status_sub_error_type = function
  | 401 -> "http_401"
  | 403 -> "http_403"
  | 404 -> "http_404"
  | 409 -> "http_409"
  | 429 -> "http_429"
  | status when status >= 500 && status < 600 -> "http_5xx"
  | _ -> "http_other"

let bundle_install_error_sub_error_type = function
  | Archive_verification (_, _, reason) -> Some reason
  | Bundle_io (context, _) -> Some (error_context_sub_error_type context)
  | Bundle_store err -> plugin_store_error_sub_error_type err
  | Download_status (_, status, _) ->
      Some (http_status_sub_error_type status)
  | Missing_release_version _ | Invalid_release_version _
  | Missing_bundle_download_url _ | Invalid_bundle_download_url _
  | Unsupported_bundle_download_url_scheme _ | Invalid_plugin_id _
  | Download_request _ | Download_body _ | Download_too_large _
  | Unsupported_bundle_download_final_url _
  | Extracted_bundle_too_large _ | Invalid_bundle _ ->
      None

(* URL scheme/host extraction for the download gate: Url::parse
   lowercases the scheme and host; only the scheme, host kind and
   loopback decision are consumed upstream. *)
type parsed_bundle_url = { url_scheme : string; url_host : string option }

let parse_bundle_url url =
  let is_scheme_char c =
    is_ascii_alphanumeric c || c = '+' || c = '-' || c = '.'
  in
  match String.index_opt url ':' with
  | None -> Error "relative URL without a base"
  | Some i ->
      let scheme = String.sub url 0 i in
      if
        scheme = ""
        || not
             ((scheme.[0] >= 'a' && scheme.[0] <= 'z')
             || (scheme.[0] >= 'A' && scheme.[0] <= 'Z'))
        || not (all_chars is_scheme_char scheme)
      then Error "relative URL without a base"
      else
        let rest =
          String.sub url (i + 1) (String.length url - i - 1)
        in
        let host =
          if starts_with "//" rest then
            let authority =
              let after = String.sub rest 2 (String.length rest - 2) in
              let stop =
                List.fold_left
                  (fun acc c ->
                    match String.index_opt after c with
                    | Some j -> min acc j
                    | None -> acc)
                  (String.length after) [ '/'; '?'; '#' ]
              in
              String.sub after 0 stop
            in
            let authority =
              match String.rindex_opt authority '@' with
              | Some at ->
                  String.sub authority (at + 1)
                    (String.length authority - at - 1)
              | None -> authority
            in
            let host =
              if starts_with "[" authority then
                match String.index_opt authority ']' with
                | Some j -> String.sub authority 1 (j - 1)
                | None -> authority
              else
                match String.index_opt authority ':' with
                | Some j -> String.sub authority 0 j
                | None -> authority
            in
            if host = "" then None else Some (String.lowercase_ascii host)
          else None
        in
        Ok
          {
            url_scheme = String.lowercase_ascii scheme;
            url_host = host;
          }

let is_loopback_host = function
  | None -> false
  | Some host ->
      host = "localhost" || host = "::1"
      || (starts_with "127." host
          && all_chars (fun c -> is_digit c || c = '.') host)

let is_allowed_bundle_download_url parsed ~allow_loopback_http =
  match parsed.url_scheme with
  | "https" -> true
  | "http" -> allow_loopback_http && is_loopback_host parsed.url_host
  | _ -> false

type validated_remote_plugin_bundle = {
  bundle_plugin_id : plugin_id;
  bundle_plugin_version : string;
  bundle_scope : remote_plugin_scope;
  bundle_remote_plugin_id : string;
  bundle_app_manifest : J.t option;
  bundle_download_url : string;
}

(* validate_remote_plugin_bundle ladder, in upstream order:
   trimmed remote id byte limit, local id, trimmed non-empty
   release version, version segment, trimmed non-empty download
   URL, URL parse, scheme gate.  The debug-only loopback env
   override is supplied as [allow_loopback_http]. *)
let validate_remote_plugin_bundle ~remote_plugin_id
    ~remote_marketplace_name ~scope ~plugin_name ~release_version
    ~bundle_download_url ~bundle_download_error ~plugin_release_id
    ~app_manifest ~allow_loopback_http =
  if String.length (trim remote_plugin_id) > max_remote_plugin_id_bytes then
    Error
      (Bundle_store
         (Store_invalid "remote plugin ID exceeds its byte limit"))
  else
    match plugin_id_new plugin_name remote_marketplace_name with
    | Error source -> Error (Invalid_plugin_id (remote_plugin_id, source))
    | Ok plugin_id -> (
        let version =
          match release_version with
          | Some v ->
              let v = trim v in
              if v = "" then None else Some v
          | None -> None
        in
        match version with
        | None -> Error (Missing_release_version remote_plugin_id)
        | Some plugin_version -> (
            match validate_plugin_version_segment plugin_version with
            | Error message ->
                Error (Invalid_release_version (remote_plugin_id, message))
            | Ok () -> (
                let url =
                  match bundle_download_url with
                  | Some u ->
                      let u = trim u in
                      if u = "" then None else Some u
                  | None -> None
                in
                match url with
                | None ->
                    Error
                      (Missing_bundle_download_url
                         ( remote_plugin_id,
                           bundle_download_error,
                           plugin_release_id ))
                | Some bundle_download_url -> (
                    match parse_bundle_url bundle_download_url with
                    | Error source ->
                        Error
                          (Invalid_bundle_download_url
                             (remote_plugin_id, source))
                    | Ok parsed ->
                        if
                          not
                            (is_allowed_bundle_download_url parsed
                               ~allow_loopback_http)
                        then
                          Error
                            (Unsupported_bundle_download_url_scheme
                               (remote_plugin_id, parsed.url_scheme))
                        else
                          Ok
                            {
                              bundle_plugin_id = plugin_id;
                              bundle_plugin_version = plugin_version;
                              bundle_scope = scope;
                              bundle_remote_plugin_id = remote_plugin_id;
                              bundle_app_manifest = app_manifest;
                              bundle_download_url;
                            }))))

(* ---------- JSON boundary adapters ---------- *)

let string_of_json = function J.Str s -> Some s | _ -> None

let plugin_id_of_json json =
  match json with
  | J.Str key -> (
      match plugin_id_parse key with Ok id -> Some id | Error _ -> None)
  | J.Obj _ -> (
      match
        ( J.get_string "plugin_name" json,
          J.get_string "marketplace_name" json )
      with
      | Some plugin_name, Some marketplace_name ->
          Some { plugin_name; marketplace_name }
      | _ -> (
          match (J.get_string "name" json, J.get_string "marketplace" json) with
          | Some plugin_name, Some marketplace_name ->
              Some { plugin_name; marketplace_name }
          | _ -> None))
  | _ -> None

let roots_of_json json =
  let home =
    match json with
    | J.Str s -> Some s
    | J.Obj _ -> (
        match J.get_string "codex_home" json with
        | Some _ as h -> h
        | None -> J.get_string "home" json)
    | _ -> None
  in
  match home with
  | Some home -> (
      match plugin_store_try_new home with Ok r -> r | Error _ ->
        { store_codex_home = home; store_root = path_join home plugins_cache_dir; store_data_root = path_join home plugins_data_dir })
  | None ->
      let root =
        match J.get_string "root" json with Some r -> r | None -> ""
      in
      let data_root =
        match J.get_string "data_root" json with
        | Some r -> r
        | None -> ""
      in
      { store_codex_home = ""; store_root = root; store_data_root = data_root }

let entries_of_json = function
  | J.Arr items ->
      List.filter_map
        (function
          | J.Str name -> Some (name, true)
          | J.Obj _ as item -> (
              match J.get_string "name" item with
              | Some name ->
                  let is_dir =
                    match J.get_bool "is_dir" item with
                    | Some b -> b
                    | None -> true
                  in
                  Some (name, is_dir)
              | None -> None)
          | _ -> None)
        items
  | _ -> []

let ok_error_json = function
  | Ok () -> J.obj [ ("ok", J.bool true) ]
  | Error message ->
      J.obj [ ("ok", J.bool false); ("error", J.str message) ]

let result_string_json = function
  | Ok value -> J.obj [ ("ok", J.bool true); ("value", J.str value) ]
  | Error message ->
      J.obj [ ("ok", J.bool false); ("error", J.str message) ]

let option_string_json = function
  | Some value -> J.str value
  | None -> J.Null

let plugin_base_root_json ~store ~plugin_id =
  match plugin_id_of_json plugin_id with
  | Some id -> J.str (plugin_base_root (roots_of_json store) id)
  | None -> J.Null

let plugin_root_json ~store ~plugin_id ~plugin_version =
  match (plugin_id_of_json plugin_id, string_of_json plugin_version) with
  | Some id, Some version ->
      J.str (plugin_root (roots_of_json store) id version)
  | _ -> J.Null

let plugin_data_root_json ~store ~plugin_id =
  match plugin_id_of_json plugin_id with
  | Some id -> J.str (plugin_data_root (roots_of_json store) id)
  | None -> J.Null

let plugin_data_root_for_format_json ~store ~plugin_id ~manifest_format =
  match plugin_id_of_json plugin_id with
  | None -> J.Null
  | Some id ->
      let format =
        match string_of_json manifest_format with
        | Some ("AgentPlugin" | "agent_plugin" | "agent-plugin") ->
            Agent_plugin
        | _ -> Legacy
      in
      J.str (plugin_data_root_for_format (roots_of_json store) id format)

let active_plugin_version_json ~entries =
  option_string_json
    (active_plugin_version_of_entries (entries_of_json entries))

let active_plugin_root_json ~store ~plugin_id ~entries =
  match plugin_id_of_json plugin_id with
  | None -> J.Null
  | Some id ->
      option_string_json
        (active_plugin_root_of_entries (roots_of_json store) id
           (entries_of_json entries))

let is_installed_json ~entries =
  J.bool (is_installed_of_entries (entries_of_json entries))

let validate_plugin_version_segment_json ~plugin_version =
  match string_of_json plugin_version with
  | Some v -> ok_error_json (validate_plugin_version_segment v)
  | None -> ok_error_json (Error "invalid plugin version: must not be empty")

let error_context_sub_error_type_json ~context =
  match string_of_json context with
  | Some c -> J.str (error_context_sub_error_type c)
  | None -> J.Null

let plugin_version_for_manifest_contents_json ~contents =
  match string_of_json contents with
  | Some c -> result_string_json (plugin_version_for_manifest_contents c)
  | None -> result_string_json (Error "missing plugin.json")

let from_marketplace_name_json ~name =
  match string_of_json name with
  | Some name -> (
      match remote_plugin_scope_from_marketplace_name name with
      | Some scope -> J.str (remote_plugin_scope_api_value scope)
      | None -> J.Null)
  | None -> J.Null

let scope_of_json json =
  match string_of_json json with
  | Some s -> (
      match remote_plugin_scope_of_api_value s with
      | Some _ as scope -> scope
      | None -> remote_plugin_scope_from_marketplace_name s)
  | None -> None

let discoverability_of_json json =
  match string_of_json json with
  | Some "LISTED" | Some "Listed" -> Some Listed
  | Some "PRIVATE" | Some "Private" -> Some Private
  | Some "UNLISTED" | Some "Unlisted" -> Some Unlisted
  | _ -> None

let remote_plugin_canonical_marketplace_name_json ~plugin =
  let plugin_id =
    match J.get_string "id" plugin with Some id -> id | None -> ""
  in
  match scope_of_json (match J.get "scope" plugin with Some s -> s | None -> J.Null) with
  | None -> result_string_json (Error "missing remote plugin scope")
  | Some scope ->
      result_string_json
        (remote_plugin_canonical_marketplace_name ~plugin_id ~scope
           ~discoverability:
             (discoverability_of_json
                (match J.get "discoverability" plugin with
                 | Some d -> d
                 | None -> J.Null)))

let local_plugin_id_json ~plugin =
  let plugin_id =
    match J.get_string "id" plugin with Some id -> id | None -> ""
  in
  let name =
    match J.get_string "name" plugin with Some n -> n | None -> ""
  in
  match scope_of_json (match J.get "scope" plugin with Some s -> s | None -> J.Null) with
  | None -> result_string_json (Error "missing remote plugin scope")
  | Some scope -> (
      match
        local_plugin_id ~plugin_id ~name ~scope
          ~discoverability:
            (discoverability_of_json
               (match J.get "discoverability" plugin with
                | Some d -> d
                | None -> J.Null))
      with
      | Ok id -> result_string_json (Ok (plugin_id_as_key id))
      | Error e -> result_string_json (Error e))

let into_protocol_json ~source =
  match string_of_json source with
  | Some s ->
      option_string_json
        (install_policy_source_into_protocol
           (remote_plugin_install_policy_source_of_wire s))
  | None -> J.Null

let download_failure_reason_json ~error =
  let variant =
    match error with
    | J.Str s -> Some s
    | J.Obj _ -> J.get_string "variant" error
    | _ -> None
  in
  let reason =
    match J.get_string "reason" error with
    | Some r -> bundle_download_error_of_str r
    | None -> None
  in
  let parsed =
    match variant with
    | Some "MissingBundleDownloadUrl" ->
        Some (Missing_bundle_download_url ("", reason, None))
    | Some "InvalidBundleDownloadUrl" ->
        Some (Invalid_bundle_download_url ("", ""))
    | Some "UnsupportedBundleDownloadUrlScheme" ->
        Some (Unsupported_bundle_download_url_scheme ("", ""))
    | Some "DownloadRequest" -> Some (Download_request ("", ""))
    | Some "DownloadStatus" -> Some (Download_status ("", 0, ""))
    | Some "DownloadBody" -> Some (Download_body ("", ""))
    | Some "DownloadTooLarge" -> Some (Download_too_large ("", 0L))
    | Some "UnsupportedBundleDownloadFinalUrl" ->
        Some (Unsupported_bundle_download_final_url ("", ""))
    | Some "MissingReleaseVersion" -> Some (Missing_release_version "")
    | Some "InvalidReleaseVersion" ->
        Some (Invalid_release_version ("", ""))
    | Some "InvalidPluginId" -> Some (Invalid_plugin_id ("", ""))
    | Some "ArchiveVerification" -> Some (Archive_verification ("", "", ""))
    | Some "ExtractedBundleTooLarge" ->
        Some (Extracted_bundle_too_large (0L, 0L))
    | Some "Io" -> Some (Bundle_io ("", ""))
    | Some "InvalidBundle" -> Some (Invalid_bundle "")
    | Some "Store" -> Some (Bundle_store (Store_invalid ""))
    | _ -> None
  in
  match parsed with
  | Some err -> option_string_json (download_failure_reason err)
  | None -> J.Null

let validate_remote_plugin_bundle_json ~remote_plugin_id
    ~remote_marketplace_name ~scope ~plugin_name ~release_version
    ~archive_download ~app_manifest =
  let str_or_empty = function Some s -> s | None -> "" in
  let scope =
    match scope_of_json scope with Some s -> s | None -> Global
  in
  let bundle_download_url = J.get_string "bundle_download_url" archive_download in
  let bundle_download_error =
    match J.get_string "bundle_download_error" archive_download with
    | Some r -> bundle_download_error_of_str r
    | None -> None
  in
  match
    validate_remote_plugin_bundle
      ~remote_plugin_id:(str_or_empty (string_of_json remote_plugin_id))
      ~remote_marketplace_name:
        (str_or_empty (string_of_json remote_marketplace_name))
      ~scope
      ~plugin_name:(str_or_empty (string_of_json plugin_name))
      ~release_version:(string_of_json release_version)
      ~bundle_download_url ~bundle_download_error
      ~plugin_release_id:(J.get_string "release_id" archive_download)
      ~app_manifest:(if app_manifest = J.Null then None else Some app_manifest)
      ~allow_loopback_http:false
  with
  | Ok bundle ->
      J.obj
        [
          ("ok", J.bool true);
          ("plugin_id", J.str (plugin_id_as_key bundle.bundle_plugin_id));
          ("plugin_version", J.str bundle.bundle_plugin_version);
          ("scope", J.str (remote_plugin_scope_api_value bundle.bundle_scope));
          ("remote_plugin_id", J.str bundle.bundle_remote_plugin_id);
          ("bundle_download_url", J.str bundle.bundle_download_url);
        ]
  | Error err ->
      J.obj
        [
          ("ok", J.bool false);
          ("error", J.str (bundle_install_error_display err));
          ( "download_failure_reason",
            option_string_json (download_failure_reason err) );
        ]

let staging_dir_for_json ~live =
  match string_of_json live with
  | Some live -> result_string_json (staging_dir_for live)
  | None -> result_string_json (Error "invalid plugin cache root")

let persisted_remote_plugin_id_json ~contents =
  match string_of_json contents with
  | None -> J.obj [ ("ok", J.bool true); ("value", J.Null) ]
  | Some contents -> (
      match read_remote_plugin_id_of_contents contents with
      | Ok id ->
          J.obj
            [ ("ok", J.bool true); ("value", option_string_json id) ]
      | Error e -> J.obj [ ("ok", J.bool false); ("error", J.str e) ])

(* ---------- registry ---------- *)

let codex_provider_plugin_root_semantics_registry =
  [
    ("core-plugin-common", "plugin_id.rs", "fn", "validate_plugin_segment");
    ("core-plugin-common", "plugin_id.rs", "fn", "new");
    ("core-plugin-common", "plugin_id.rs", "fn", "parse");
    ("core-plugin-common", "plugin_id.rs", "fn", "as_key");
    ("core-plugin-common", "identity.rs", "fn", "as_str");
    ( "core-plugin-common",
      "installed.rs",
      "fn",
      "validate_plugin_version_segment" );
    ("core-plugin-common", "installed.rs", "fn", "compare_plugin_versions");
    ("core-plugin-common", "installed.rs", "fn", "active_plugin_version");
    ("core-plugin-common", "installed.rs", "fn", "parse_remote_plugin_id");
    ("core-plugin-common", "installed.rs", "fn", "read_remote_plugin_id");
    ("plugin-materialization", "store.rs", "fn", "try_new");
    ("plugin-materialization", "store.rs", "fn", "plugin_base_root");
    ("plugin-materialization", "store.rs", "fn", "plugin_root");
    ("plugin-materialization", "store.rs", "fn", "plugin_data_root");
    ( "plugin-materialization",
      "store.rs",
      "fn",
      "plugin_data_root_for_format" );
    ("plugin-materialization", "store.rs", "fn", "active_plugin_version");
    ("plugin-materialization", "store.rs", "fn", "active_plugin_root");
    ( "plugin-materialization",
      "store.rs",
      "fn",
      "active_plugin_installation" );
    ("plugin-materialization", "store.rs", "fn", "is_installed");
    ("plugin-materialization", "store.rs", "fn", "write_remote_plugin_id");
    ( "plugin-materialization",
      "store.rs",
      "fn",
      "stage_remote_plugin_install_metadata" );
    ( "plugin-materialization",
      "store.rs",
      "fn",
      "error_context_sub_error_type" );
    ( "plugin-materialization",
      "store.rs",
      "fn",
      "plugin_version_for_install_manifest" );
    ( "plugin-materialization",
      "store.rs",
      "fn",
      "validated_install_manifest" );
    ("plugin-materialization", "store.rs", "fn", "staging_dir_for");
    ("plugin-materialization", "remote.rs", "fn", "is_valid_remote_plugin_id");
    ("plugin-materialization", "remote.rs", "fn", "from_marketplace_name");
    ( "plugin-materialization",
      "remote.rs",
      "fn",
      "remote_plugin_canonical_marketplace_name" );
    ("plugin-materialization", "remote.rs", "fn", "local_plugin_id");
    ("plugin-materialization", "remote.rs", "fn", "into_protocol");
    ( "plugin-materialization",
      "remote_bundle.rs",
      "fn",
      "validate_remote_plugin_bundle" );
    ( "plugin-materialization",
      "remote_bundle.rs",
      "fn",
      "download_failure_reason" );
  ]

let codex_provider_plugin_root_semantics_registry_count =
  List.length codex_provider_plugin_root_semantics_registry
