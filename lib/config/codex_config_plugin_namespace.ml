(* Plugin identity, namespace manifest discovery and mention
   sigils: the utils/plugins crate body, which earlier config
   rounds only met through plugin config tables and archive
   download facts.

   Upstream correspondence (baseline 52baeae):
   - utils/plugins/src/lib.rs (95 lines): marketplace names,
     SkillDiscoveryMode, PluginIdentity, PluginIndex /
     PluginMetadata / PluginPriority (for_local_id),
     PluginSkillRoot, migrated_command_skills_root.
   - utils/plugins/src/mcp_connector.rs (21 lines):
     sanitize_name / sanitize_slug.
   - utils/plugins/src/mention_syntax.rs (7 lines): tool and
     plugin plaintext mention sigils.
   - utils/plugins/src/plugin_namespace.rs (249 lines incl.
     tests): Agent Plugins schema recognition and
     find_plugin_manifest_path precedence, over the ordered
     DISCOVERABLE_PLUGIN_MANIFEST_PATHS constant from
     exec-server-protocol/src/protocol.rs.

   Filesystem facts (symlink metadata, manifest contents) are
   injected, exactly as upstream splits std::fs from the
   decision logic; nothing here touches the real filesystem
   (transcription only, no differential execution yet).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): JSON parsing from
   Codex_config_cloud_bundle_delivery (serde_json value shape),
   io error kinds from Codex_config_home_directory, path
   joining follows Codex_config_path_utilities.  ococ has no
   plugin manifest discovery, priority or slug body; those are
   new, transcribed from upstream.  照抄登记: marketplace
   names, schema URI/prefix, manifest relative paths, sigils,
   metadata directory names and the empty-slug fallback live
   in code only. *)

module Cloud = Codex_config_cloud_bundle_delivery
module Home = Codex_config_home_directory

let plugin_namespace_coverage =
  [ ("marketplace names", "primary runtime, bundled, bundled alpha");
    ("PluginPriority::for_local_id",
     "bundled marketplaces by last @ segment, else user");
    ("PluginIndex", "BTreeMap order by local configuration id");
    ("migrated_command_skills_root",
     "metadata dir + migrated command skills dir join");
    ("sanitize_slug / sanitize_name",
     "ascii alnum lower, other chars hyphen, trim, fallback");
    ("mention sigils", "tool dollar, plugin at-sign");
    ("agent_plugin_schema_status",
     "supported / unsupported prefix / unrelated arms");
    ("find_plugin_manifest_path",
     "root schema manifest, then legacy precedence, fail closed") ]

(* ---------- lib.rs constants and types ---------- *)

let openai_primary_runtime_marketplace_name =
  "openai-primary-runtime"

let openai_bundled_marketplace_name = "openai-bundled"
let openai_bundled_alpha_marketplace_name = "openai-bundled-alpha"

let marketplace_names =
  [ openai_primary_runtime_marketplace_name;
    openai_bundled_marketplace_name;
    openai_bundled_alpha_marketplace_name ]

type skill_discovery_mode =
  | Discovery_recursive
  | Discovery_direct_children

let skill_discovery_mode_default = Discovery_recursive

let skill_discovery_mode_to_string = function
  | Discovery_recursive -> "Recursive"
  | Discovery_direct_children -> "DirectChildren"

(* The local identifier and optional remote identifier for a
   plugin. *)
type plugin_identity = {
  identity_plugin_id : string;
  identity_remote_plugin_id : string option;
}

let plugin_identity plugin_id remote_plugin_id =
  { identity_plugin_id = plugin_id;
    identity_remote_plugin_id = remote_plugin_id }

(* Ordering reflects the effective distribution policy.  Local
   installations do not record whether the user manually
   installed a plugin before its policy changed.  Declaration
   order is the derived Ord order upstream. *)
type plugin_priority =
  | Priority_user
  | Priority_managed
  | Priority_marketplace_default
  | Priority_bundled

let plugin_priority_default = Priority_user

let plugin_priority_rank = function
  | Priority_user -> 0
  | Priority_managed -> 1
  | Priority_marketplace_default -> 2
  | Priority_bundled -> 3

let plugin_priority_compare left right =
  compare (plugin_priority_rank left) (plugin_priority_rank right)

let plugin_priority_to_string = function
  | Priority_user -> "User"
  | Priority_managed -> "Managed"
  | Priority_marketplace_default -> "MarketplaceDefault"
  | Priority_bundled -> "Bundled"

(* rsplit_once('@'): only the segment after the LAST '@' is
   compared against the bundled marketplace names; an id with
   no '@', or whose last segment is anything else, is User.
   Note the empty-name arm: "@openai-bundled" still splits and
   is Bundled, while "openai-bundled" alone is User. *)
let rsplit_once_at id =
  let rec find i =
    if i < 0 then None
    else if id.[i] = '@' then
      Some
        ( String.sub id 0 i,
          String.sub id (i + 1) (String.length id - i - 1) )
    else find (i - 1)
  in
  find (String.length id - 1)

let plugin_priority_for_local_id id =
  match rsplit_once_at id with
  | Some (_, marketplace)
    when marketplace = openai_bundled_marketplace_name
         || marketplace = openai_bundled_alpha_marketplace_name
         || marketplace = openai_primary_runtime_marketplace_name ->
      Priority_bundled
  | _ -> Priority_user

type plugin_metadata = {
  metadata_remote_id : string option;
  metadata_description : string option;
  metadata_priority : plugin_priority;
}

let plugin_metadata_default =
  { metadata_remote_id = None; metadata_description = None;
    metadata_priority = plugin_priority_default }

(* Metadata from the same inventory as the loaded plugins,
   keyed by local configuration ID.  A catalog may enrich a
   visible skill from this index, but never authorize one.
   BTreeMap: iteration and equality are in sorted key order;
   inserting an existing key replaces its metadata. *)
type plugin_index = (string * plugin_metadata) list

let plugin_index_empty : plugin_index = []

let plugin_index_insert index id metadata =
  let rec go = function
    | [] -> [ (id, metadata) ]
    | (key, _) :: rest when key = id -> (id, metadata) :: rest
    | (key, value) :: rest when key < id ->
        (key, value) :: go rest
    | entries -> (id, metadata) :: entries
  in
  go index

let plugin_index_get index id = List.assoc_opt id index
let plugin_index_keys index = List.map fst index
let plugin_index_len index = List.length index
let plugin_index_is_empty index = index = []

type plugin_skill_root = {
  skill_root_path : string;
  skill_root_identity : plugin_identity;
  skill_root_namespace : string;
  skill_root_plugin_root : string;
  skill_root_discovery_mode : skill_discovery_mode;
}

(* Directory containing private plugin metadata, and the
   directory containing commands converted into skills during
   plugin installation.  AbsolutePathBuf::join semantics at
   the native-string boundary: a trailing separator on the
   root is not doubled. *)
let plugin_metadata_dir = ".codex-plugin"
let migrated_command_skills_dir = "migrated-command-skills"

let path_join root component =
  if root = "" then component
  else if root.[String.length root - 1] = '/' then root ^ component
  else root ^ "/" ^ component

(* Returns the install-time command migration output directory
   for a plugin. *)
let migrated_command_skills_root plugin_root =
  path_join (path_join plugin_root plugin_metadata_dir)
    migrated_command_skills_dir

(* ---------- mcp_connector.rs: slug sanitizing ---------- *)

(* Rust chars(): one entry per Unicode scalar.  Only the
   leading-byte length matters here because every non-ASCII
   scalar maps to a single hyphen. *)
let utf8_char_lengths text =
  let n = String.length text in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let byte = Char.code text.[i] in
      let len =
        if byte < 0x80 then 1
        else if byte land 0xe0 = 0xc0 then 2
        else if byte land 0xf0 = 0xe0 then 3
        else if byte land 0xf8 = 0xf0 then 4
        else 1
      in
      let len = min len (n - i) in
      go (i + len) (len :: acc)
  in
  go 0 []

let is_ascii_alphanumeric c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')

(* Returns a lowercase, hyphen-separated slug, falling back
   to "app" for empty slugs.  Interior hyphen runs are kept
   verbatim (no collapsing); only the ends are trimmed. *)
let sanitize_slug name =
  let buf = Buffer.create (String.length name) in
  let rec go i = function
    | [] -> ()
    | len :: rest ->
        if len = 1 && is_ascii_alphanumeric name.[i] then
          Buffer.add_char buf (Char.lowercase_ascii name.[i])
        else Buffer.add_char buf '-';
        go (i + len) rest
  in
  go 0 (utf8_char_lengths name);
  let normalized = Buffer.contents buf in
  let first = ref 0 in
  let last = ref (String.length normalized) in
  while !first < !last && normalized.[!first] = '-' do
    incr first
  done;
  while !last > !first && normalized.[!last - 1] = '-' do
    decr last
  done;
  let trimmed = String.sub normalized !first (!last - !first) in
  if trimmed = "" then "app" else trimmed

let sanitize_name name =
  String.map
    (fun c -> if c = '-' then '_' else c)
    (sanitize_slug name)

(* ---------- mention_syntax.rs: plaintext sigils ---------- *)

(* Default plaintext sigil for tools. *)
let tool_mention_sigil = '$'

(* Plugins use '@' in linked plaintext outside TUI. *)
let plugin_text_mention_sigil = '@'

(* ---------- plugin_namespace.rs: schema recognition ---------- *)

let agent_plugin_manifest_relative_path = "plugin.json"

let agent_plugin_schema_uri =
  "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"

let supported_agent_plugin_schema_uris = [ agent_plugin_schema_uri ]

let agent_plugin_schema_prefix = "https://agent-plugins.org/schemas/"

type agent_plugin_schema_status =
  | Schema_supported
  | Schema_unsupported
  | Schema_unrelated

let agent_plugin_schema_status_to_string = function
  | Schema_supported -> "Supported"
  | Schema_unsupported -> "Unsupported"
  | Schema_unrelated -> "Unrelated"

let starts_with prefix text =
  let m = String.length prefix in
  String.length text >= m && String.sub text 0 m = prefix

(* Parse failure, a non-object document, a missing "$schema"
   key, or a non-string "$schema" value are all Unrelated.
   An exact supported URI is Supported; any other URI under
   the schema prefix is Unsupported; everything else is
   Unrelated.  Duplicate "$schema" keys keep the last value,
   matching serde_json Value object semantics. *)
let agent_plugin_schema_status contents =
  match Cloud.json_parse contents with
  | Ok (Cloud.Json_object entries) -> (
      let schema =
        List.fold_left
          (fun acc (key, value) ->
            if key = "$schema" then Some value else acc)
          None entries
      in
      match schema with
      | Some (Cloud.Json_string schema) ->
          if List.mem schema supported_agent_plugin_schema_uris
          then Schema_supported
          else if starts_with agent_plugin_schema_prefix schema then
            Schema_unsupported
          else Schema_unrelated
      | _ -> Schema_unrelated)
  | _ -> Schema_unrelated

(* ---------- plugin_namespace.rs: manifest discovery ---------- *)

(* Ordered plugin manifest paths recognized beneath a plugin
   root (exec-server-protocol DISCOVERABLE_PLUGIN_MANIFEST_PATHS,
   re-exported by utils/plugins). *)
let discoverable_plugin_manifest_paths =
  [ ".codex-plugin/plugin.json"; ".claude-plugin/plugin.json";
    ".cursor-plugin/plugin.json" ]

type manifest_file_kind =
  | Manifest_regular_file
  | Manifest_directory
  | Manifest_symlink
  | Manifest_other

type manifest_facts = {
  symlink_metadata :
    string -> (manifest_file_kind, Home.io_error) result;
  read_to_string : string -> (string, Home.io_error) result;
}

let path_parent path =
  let rec find i =
    if i < 0 then None
    else if path.[i] = '/' then
      if i = 0 then Some "/" else Some (String.sub path 0 i)
    else find (i - 1)
  in
  find (String.length path - 1)

(* find_plugin_manifest_path, guard order verbatim:
   1. Root plugin.json: symlink or non-regular fails closed
      (None, no legacy fallback); a regular file whose
      contents declare a related schema wins; unrelated or
      unreadable contents fall through to the legacy paths;
      NotFound falls through; any other metadata error fails
      closed.
   2. Each legacy path in order: a manifest path with no
      parent ends the search (None); the parent must exist
      as a directory (symlink_metadata, so a symlinked parent
      is not a directory and fails closed; NotFound skips to
      the next path; other errors fail closed); the manifest
      itself must be a regular file by symlink_metadata (a
      symlink fails closed before lower-precedence paths);
      NotFound continues; other errors fail closed. *)
let find_plugin_manifest_path facts plugin_root =
  let agent_manifest_path =
    path_join plugin_root agent_plugin_manifest_relative_path
  in
  let root_outcome =
    match facts.symlink_metadata agent_manifest_path with
    | Ok Manifest_symlink -> `Fail_closed
    | Ok kind when kind <> Manifest_regular_file -> `Fail_closed
    | Ok _ -> (
        match facts.read_to_string agent_manifest_path with
        | Ok contents
          when agent_plugin_schema_status contents
               <> Schema_unrelated ->
            `Found agent_manifest_path
        | _ -> `Fall_through)
    | Error err when err.Home.kind = Home.Kind_not_found ->
        `Fall_through
    | Error _ -> `Fail_closed
  in
  match root_outcome with
  | `Found path -> Some path
  | `Fail_closed -> None
  | `Fall_through ->
      let rec go = function
        | [] -> None
        | relative_path :: rest -> (
            let manifest_path = path_join plugin_root relative_path in
            match path_parent manifest_path with
            | None -> None
            | Some manifest_parent -> (
                match facts.symlink_metadata manifest_parent with
                | Ok Manifest_directory -> (
                    match facts.symlink_metadata manifest_path with
                    | Ok Manifest_regular_file -> Some manifest_path
                    | Ok _ -> None
                    | Error err
                      when err.Home.kind = Home.Kind_not_found ->
                        go rest
                    | Error _ -> None)
                | Ok _ -> None
                | Error err
                  when err.Home.kind = Home.Kind_not_found ->
                    go rest
                | Error _ -> None))
      in
      go discoverable_plugin_manifest_paths

let plugin_namespace_remaining_long_tail =
  [ "real std::fs symlink_metadata/read_to_string mechanics \
     behind the injected facts (platform capture)";
    "serde_json Value duplicate-key and depth behaviour at \
     the schema probe (crate golden)";
    "AbsolutePathBuf join spelling on Windows separators \
     (platform capture)" ]
