(* Plugin bundle materialization semantics, round 6 (tools side).
   Upstream: codex-rs/plugin-materialization/src/{lib,
   plugin_bundle_archive,remote_bundle,store,store/writer,
   reconcile,manifest,agent_plugin_manifest,error_subtype,
   http_client_selector}.rs, core-plugin-common/src/{plugin_id,
   installed,identity}.rs, utils/plugins/src/plugin_namespace.rs,
   exec-server-protocol DISCOVERABLE_PLUGIN_MANIFEST_PATHS,
   core-plugins/src/{loader (materialize_marketplace_plugin_source*,
   clone_git_plugin_source, refresh_*_plugin_cache),npm_source,
   marketplace (MarketplacePluginSource/policy)}.rs.
   ococ reuse: Codex_json (this library; ococ lib/json.ml lineage)
   for manifest/receipt JSON; ococ has no plugin bundle, tar, or
   marketplace materializer, and lib/permission.ml approval
   semantics are not reused here (bundle trust is receipt/hook
   based upstream, not an opencode permission ruleset).
   Host injection: filesystem, tar/gzip codec, git/npm processes,
   HTTP download and archive signature verification are host
   effects. This module transcribes the decision layer those
   effects must obey: layout, validation order, limits, staging /
   activation state machines and error wording verbatim. *)

(* ---- bundle / cache layout (store.rs, installed.rs) ---- *)

let plugins_cache_dir = "plugins/cache"
let plugins_data_dir = "plugins/data"
let agent_plugins_data_dir = "agent-plugins"
let default_plugin_version = "local"
let default_agent_plugin_version = "1.0.0"
let remote_plugin_staging_dir = ".remote-plugin-install-staging"
let remote_plugin_install_metadata_file = ".codex-remote-plugin-install.json"
let remote_plugin_install_metadata_schema_version = 1
let max_remote_install_metadata_bytes = 16 * 1024
let max_remote_plugin_id_bytes = 1024
let marketplace_source_staging_dir = "plugins/.marketplace-plugin-source-staging"
let agent_plugin_manifest_relative_path = "plugin.json"
let legacy_plugin_manifest_relative_path = ".codex-plugin/plugin.json"

let discoverable_plugin_manifest_paths =
  [ ".codex-plugin/plugin.json"; ".claude-plugin/plugin.json";
    ".cursor-plugin/plugin.json" ]

let agent_plugin_schema_uri =
  "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"

let supported_agent_plugin_schema_uris = [ agent_plugin_schema_uri ]
let agent_plugin_schema_prefix = "https://agent-plugins.org/schemas/"
let codex_agent_plugin_extension_namespace = "com.openai"

(* remote.rs marketplace names / display order *)
let remote_global_marketplace_name = "openai-curated-remote"
let remote_created_by_me_marketplace_name = "created-by-me-remote"
let remote_workspace_marketplace_name = "workspace-directory"

let remote_workspace_shared_with_me_marketplace_name =
  "workspace-shared-with-me"

let remote_workspace_shared_with_me_private_marketplace_name =
  "workspace-shared-with-me-private"

let remote_workspace_shared_with_me_unlisted_marketplace_name =
  "workspace-shared-with-me-unlisted"

let remote_installed_marketplace_display_order =
  [ (remote_global_marketplace_name, "OpenAI Curated Remote");
    (remote_created_by_me_marketplace_name, "Created by me");
    (remote_workspace_marketplace_name, "Workspace Directory");
    (remote_workspace_shared_with_me_marketplace_name, "Shared with me");
    ( remote_workspace_shared_with_me_private_marketplace_name,
      "Shared with me" );
    ( remote_workspace_shared_with_me_unlisted_marketplace_name,
      "Shared with me (unlisted)" ) ]

type remote_plugin_scope = Scope_global | Scope_user | Scope_workspace

let remote_plugin_scope_of_marketplace_name name =
  if name = remote_global_marketplace_name then Some Scope_global
  else if name = remote_created_by_me_marketplace_name then Some Scope_user
  else if
    List.mem name
      [ remote_workspace_marketplace_name;
        remote_workspace_shared_with_me_marketplace_name;
        remote_workspace_shared_with_me_private_marketplace_name;
        remote_workspace_shared_with_me_unlisted_marketplace_name ]
  then Some Scope_workspace
  else None

let join_path base segment =
  if base = "" then segment
  else if base.[String.length base - 1] = '/' then base ^ segment
  else base ^ "/" ^ segment

let join_paths base segments = List.fold_left join_path base segments

(* ---- small helpers ---- *)

let trim = String.trim

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with ~suffix s =
  let ls = String.length suffix and ln = String.length s in
  ln >= ls && String.sub s (ln - ls) ls = suffix

let contains_sub s sub =
  let ln = String.length s and lm = String.length sub in
  if lm = 0 then true
  else
    let rec go i =
      if i + lm > ln then false
      else if String.sub s i lm = sub then true
      else go (i + 1)
    in
    go 0

let is_ascii_alnum c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')

let all_chars pred s =
  let rec go i = i >= String.length s || (pred s.[i] && go (i + 1)) in
  go 0

(* SHA-256 (sha2 crate upstream): needed for the agent-plugin data
   root, invalid-version fallback segment and pending-hook-trust
   marker name. Pure transcription of the FIPS 180-4 algorithm. *)
let sha256_hex input =
  let k =
    [| 0x428a2f98l; 0x71374491l; 0xb5c0fbcfl; 0xe9b5dba5l; 0x3956c25bl;
       0x59f111f1l; 0x923f82a4l; 0xab1c5ed5l; 0xd807aa98l; 0x12835b01l;
       0x243185bel; 0x550c7dc3l; 0x72be5d74l; 0x80deb1fel; 0x9bdc06a7l;
       0xc19bf174l; 0xe49b69c1l; 0xefbe4786l; 0x0fc19dc6l; 0x240ca1ccl;
       0x2de92c6fl; 0x4a7484aal; 0x5cb0a9dcl; 0x76f988dal; 0x983e5152l;
       0xa831c66dl; 0xb00327c8l; 0xbf597fc7l; 0xc6e00bf3l; 0xd5a79147l;
       0x06ca6351l; 0x14292967l; 0x27b70a85l; 0x2e1b2138l; 0x4d2c6dfcl;
       0x53380d13l; 0x650a7354l; 0x766a0abbl; 0x81c2c92el; 0x92722c85l;
       0xa2bfe8a1l; 0xa81a664bl; 0xc24b8b70l; 0xc76c51a3l; 0xd192e819l;
       0xd6990624l; 0xf40e3585l; 0x106aa070l; 0x19a4c116l; 0x1e376c08l;
       0x2748774cl; 0x34b0bcb5l; 0x391c0cb3l; 0x4ed8aa4al; 0x5b9cca4fl;
       0x682e6ff3l; 0x748f82eel; 0x78a5636fl; 0x84c87814l; 0x8cc70208l;
       0x90befffal; 0xa4506cebl; 0xbef9a3f7l; 0xc67178f2l |]
  in
  let h =
    [| 0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
       0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l |]
  in
  let ( +^ ) = Int32.add in
  let rotr x n = Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n)) in
  let len = String.length input in
  let bitlen = Int64.mul (Int64.of_int len) 8L in
  let padded_len = ((len + 9 + 63) / 64) * 64 in
  let msg = Bytes.make padded_len '\000' in
  Bytes.blit_string input 0 msg 0 len;
  Bytes.set msg len '\128';
  for i = 0 to 7 do
    Bytes.set msg (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bitlen (8 * i)) 0xffL)))
  done;
  let w = Array.make 64 0l in
  for block = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = block * 64 + i * 4 in
      w.(i) <-
        Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code (Bytes.get msg o))) 24)
          (Int32.logor
             (Int32.shift_left (Int32.of_int (Char.code (Bytes.get msg (o + 1)))) 16)
             (Int32.logor
                (Int32.shift_left (Int32.of_int (Char.code (Bytes.get msg (o + 2)))) 8)
                (Int32.of_int (Char.code (Bytes.get msg (o + 3))))))
    done;
    for i = 16 to 63 do
      let s0 =
        Int32.logxor (rotr w.(i - 15) 7)
          (Int32.logxor (rotr w.(i - 15) 18)
             (Int32.shift_right_logical w.(i - 15) 3))
      in
      let s1 =
        Int32.logxor (rotr w.(i - 2) 17)
          (Int32.logxor (rotr w.(i - 2) 19)
             (Int32.shift_right_logical w.(i - 2) 10))
      in
      w.(i) <- w.(i - 16) +^ s0 +^ w.(i - 7) +^ s1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 63 do
      let s1 =
        Int32.logxor (rotr !e 6) (Int32.logxor (rotr !e 11) (rotr !e 25))
      in
      let ch =
        Int32.logxor (Int32.logand !e !f)
          (Int32.logand (Int32.lognot !e) !g)
      in
      let t1 = !hh +^ s1 +^ ch +^ k.(i) +^ w.(i) in
      let s0 =
        Int32.logxor (rotr !a 2) (Int32.logxor (rotr !a 13) (rotr !a 22))
      in
      let maj =
        Int32.logxor (Int32.logand !a !b)
          (Int32.logxor (Int32.logand !a !c) (Int32.logand !b !c))
      in
      let t2 = s0 +^ maj in
      hh := !g; g := !f; f := !e; e := !d +^ t1;
      d := !c; c := !b; b := !a; a := t1 +^ t2
    done;
    h.(0) <- h.(0) +^ !a; h.(1) <- h.(1) +^ !b; h.(2) <- h.(2) +^ !c;
    h.(3) <- h.(3) +^ !d; h.(4) <- h.(4) +^ !e; h.(5) <- h.(5) +^ !f;
    h.(6) <- h.(6) +^ !g; h.(7) <- h.(7) +^ !hh
  done;
  let buf = Buffer.create 64 in
  Array.iter (fun x -> Printf.bprintf buf "%08lx" x) h;
  Buffer.contents buf

(* hex_prefix(bytes, count): first [count] bytes as lowercase hex *)
let hex_prefix_of_hex hex count = String.sub hex 0 (min (count * 2) (String.length hex))

(* ---- plugin_id.rs ---- *)

type plugin_id = { plugin_name : string; marketplace_name : string }

let validate_plugin_segment ~kind segment =
  if segment = "" then Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else
    let allow_dots = kind = "plugin name" in
    if allow_dots && (segment = "." || segment = "..") then
      Error (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
    else if
      allow_dots
      && (starts_with ~prefix:"." segment || ends_with ~suffix:"." segment
         || contains_sub segment "..")
    then
      Error
        (Printf.sprintf
           "invalid %s: dots must separate non-empty name segments" kind)
    else if
      not
        (all_chars
           (fun ch ->
             is_ascii_alnum ch || ch = '-' || ch = '_' || (allow_dots && ch = '.'))
           segment)
    then
      let allowed =
        if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
        else "ASCII letters, digits, `_`, and `-`"
      in
      Error (Printf.sprintf "invalid %s: only %s are allowed" kind allowed)
    else Ok ()

let plugin_id_new plugin_name marketplace_name =
  match validate_plugin_segment ~kind:"plugin name" plugin_name with
  | Error _ as e -> e
  | Ok () -> (
      match validate_plugin_segment ~kind:"marketplace name" marketplace_name with
      | Error _ as e -> e
      | Ok () -> Ok { plugin_name; marketplace_name })

let plugin_id_as_key id = id.plugin_name ^ "@" ^ id.marketplace_name

(* PluginId::parse splits on the LAST '@' *)
let plugin_id_parse plugin_key =
  match String.rindex_opt plugin_key '@' with
  | None ->
      Error
        (Printf.sprintf
           "invalid plugin key `%s`; expected <plugin>@<marketplace>" plugin_key)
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
        | Error message -> Error (Printf.sprintf "%s in `%s`" message plugin_key)

(* remote.rs is_valid_remote_plugin_id *)
let is_valid_remote_plugin_id plugin_id =
  plugin_id <> ""
  && all_chars (fun ch -> is_ascii_alnum ch || ch = '-' || ch = '_' || ch = '~') plugin_id

(* ---- installed.rs version segment / ordering ---- *)

let validate_plugin_version_segment plugin_version =
  if plugin_version = "" then Error "invalid plugin version: must not be empty"
  else if plugin_version = "." || plugin_version = ".." then
    Error "invalid plugin version: path traversal is not allowed"
  else if
    not
      (all_chars
         (fun ch ->
           is_ascii_alnum ch || ch = '-' || ch = '_' || ch = '.' || ch = '+')
         plugin_version)
  then
    Error
      "invalid plugin version: only ASCII letters, digits, `.`, `+`, `_`, \
       and `-` are allowed"
  else Ok ()

(* semver::Version parse (strict: MAJOR.MINOR.PATCH, no leading
   zeroes in numeric core/prerelease identifiers, build metadata
   ignored for ordering). compare_plugin_versions falls back to
   plain string ordering unless BOTH sides parse. *)
type semver = {
  major : int;
  minor : int;
  patch : int;
  prerelease : string list;
}

let parse_semver s =
  let core_pre, _build =
    match String.index_opt s '+' with
    | Some i ->
        ( String.sub s 0 i,
          Some (String.sub s (i + 1) (String.length s - i - 1)) )
    | None -> (s, None)
  in
  let core, prerelease =
    match String.index_opt core_pre '-' with
    | Some i ->
        ( String.sub core_pre 0 i,
          Some (String.sub core_pre (i + 1) (String.length core_pre - i - 1)) )
    | None -> (core_pre, None)
  in
  let numeric_no_leading_zero part =
    part <> ""
    && all_chars (fun c -> c >= '0' && c <= '9') part
    && (String.length part = 1 || part.[0] <> '0')
  in
  match String.split_on_char '.' core with
  | [ a; b; c ]
    when numeric_no_leading_zero a && numeric_no_leading_zero b
         && numeric_no_leading_zero c -> (
      let pre_parts =
        match prerelease with
        | None -> Some []
        | Some pre ->
            let parts = String.split_on_char '.' pre in
            if
              List.for_all
                (fun p ->
                  p <> ""
                  && all_chars (fun ch -> is_ascii_alnum ch || ch = '-') p
                  && (not (all_chars (fun ch -> ch >= '0' && ch <= '9') p)
                     || numeric_no_leading_zero p))
                parts
            then Some parts
            else None
      in
      match pre_parts with
      | None -> None
      | Some prerelease ->
          Some
            { major = int_of_string a; minor = int_of_string b;
              patch = int_of_string c; prerelease })
  | _ -> None

let compare_semver a b =
  let c = compare (a.major, a.minor, a.patch) (b.major, b.minor, b.patch) in
  if c <> 0 then c
  else
    match (a.prerelease, b.prerelease) with
    | [], [] -> 0
    | [], _ -> 1 (* release > prerelease *)
    | _, [] -> -1
    | pa, pb ->
        let rec go xs ys =
          match (xs, ys) with
          | [], [] -> 0
          | [], _ -> -1
          | _, [] -> 1
          | x :: xr, y :: yr ->
              let xnum = all_chars (fun ch -> ch >= '0' && ch <= '9') x in
              let ynum = all_chars (fun ch -> ch >= '0' && ch <= '9') y in
              let c =
                match (xnum, ynum) with
                | true, true -> compare (int_of_string x) (int_of_string y)
                | true, false -> -1 (* numeric < alphanumeric *)
                | false, true -> 1
                | false, false -> String.compare x y
              in
              if c <> 0 then c else go xr yr
        in
        go pa pb

let compare_plugin_versions left right =
  match (parse_semver left, parse_semver right) with
  | Some l, Some r -> compare_semver l r
  | _ -> String.compare left right

(* active_plugin_version over directory-entry facts: only real
   directories (not symlinks) with valid version segments count;
   "local" wins over every numbered version, else the greatest. *)
type cache_entry_fact = { entry_name : string; entry_is_dir : bool }

let active_plugin_version entries =
  let versions =
    entries
    |> List.filter (fun e -> e.entry_is_dir)
    |> List.map (fun e -> e.entry_name)
    |> List.filter (fun v -> validate_plugin_version_segment v = Ok ())
    |> List.sort compare_plugin_versions
  in
  match versions with
  | [] -> None
  | _ ->
      if List.mem default_plugin_version versions then
        Some default_plugin_version
      else Some (List.nth versions (List.length versions - 1))

let old_plugin_version_would_stay_active ~old_version ~new_version =
  old_version = default_plugin_version
  || compare_plugin_versions old_version new_version > 0

(* ---- store layout paths ---- *)

type plugin_store_layout = {
  codex_home : string;
  cache_root : string; (* <home>/plugins/cache *)
  data_root : string; (* <home>/plugins/data *)
}

let plugin_store_layout codex_home =
  { codex_home;
    cache_root = join_path codex_home plugins_cache_dir;
    data_root = join_path codex_home plugins_data_dir }

let plugin_base_root layout id =
  join_paths layout.cache_root [ id.marketplace_name; id.plugin_name ]

let plugin_root layout id version = join_path (plugin_base_root layout id) version

let plugin_data_root layout id =
  join_path layout.data_root (id.plugin_name ^ "-" ^ id.marketplace_name)

(* agent plugins: data/agent-plugins/<sha256(marketplace\0name)[..32 bytes hex]> *)
let agent_plugin_data_root layout id =
  let digest =
    sha256_hex (id.marketplace_name ^ "\000" ^ id.plugin_name)
  in
  join_paths layout.data_root
    [ agent_plugins_data_dir; hex_prefix_of_hex digest 32 ]

type plugin_manifest_format = Manifest_legacy | Manifest_agent_plugin

let plugin_data_root_for_format layout id = function
  | Manifest_agent_plugin -> agent_plugin_data_root layout id
  | Manifest_legacy -> plugin_data_root layout id

let remote_plugin_install_metadata_path layout id =
  join_path (plugin_base_root layout id) remote_plugin_install_metadata_file

(* staging_dir_for: sibling of the live entry inside the same
   marketplace dir (each marketplace may be a separate mount, so
   renames stay within it); a symlinked/non-dir staging dir is
   "unsafe plugin staging directory". *)
let staging_dir_for live =
  match String.rindex_opt live '/' with
  | None | Some 0 -> Error "invalid plugin cache root"
  | Some i ->
      Ok (join_path (String.sub live 0 i) remote_plugin_staging_dir)

let check_staging_dir_fact ~exists_as_real_dir =
  if exists_as_real_dir then Ok () else Error "unsafe plugin staging directory"

(* ---- remote install receipt (installed.rs) ---- *)

(* parse_remote_plugin_id: schemaVersion must equal 1, id trimmed
   non-blank. Field names are serde snake_case as declared. *)
let parse_remote_plugin_id contents =
  match Codex_json.of_string contents with
  | Error _ -> Error "failed to parse remote plugin install metadata: invalid JSON"
  | Ok json -> (
      let schema = Codex_json.(member "schema_version" json |> fun v -> Option.bind v to_int_opt) in
      let id =
        Codex_json.(member "remote_plugin_id" json |> fun v -> Option.bind v to_string_opt)
      in
      match (schema, id) with
      | Some version, _ when version <> remote_plugin_install_metadata_schema_version ->
          Error
            (Printf.sprintf
               "unsupported remote plugin install metadata schema version: %d"
               version)
      | Some _, Some raw ->
          let id = trim raw in
          if id = "" then
            Error
              "invalid remote plugin install metadata: remote plugin id must \
               not be blank"
          else Ok id
      | _ ->
          Error "failed to parse remote plugin install metadata: missing field")

(* read_remote_plugin_id over host facts: no-follow regular-file
   open (FIFO/symlink rejected by host), 16KiB cap, UTF-8, then
   parse, then 1024-byte id cap. NotFound is Ok None. *)
type receipt_read_fact =
  | Receipt_missing
  | Receipt_contents of string
  | Receipt_io_error of string (* host io error display *)

let read_remote_plugin_id_fact = function
  | Receipt_missing -> Ok None
  | Receipt_io_error message -> Error message
  | Receipt_contents contents ->
      if String.length contents > max_remote_install_metadata_bytes then
        Error "remote installation metadata exceeds its byte limit"
      else
        match parse_remote_plugin_id contents with
        | Error _ as e -> e
        | Ok id ->
            if String.length id > max_remote_plugin_id_bytes then
              Error "remote plugin ID exceeds its byte limit"
            else Ok (Some id)

(* stage_remote_plugin_install_metadata validation + pretty JSON
   with trailing newline; host writes via NamedTempFile in the
   entry root then persist (rename) / persist_noclobber. *)
let render_remote_plugin_install_metadata remote_plugin_id =
  let remote_plugin_id = trim remote_plugin_id in
  if remote_plugin_id = "" then
    Error
      "invalid remote plugin install metadata: remote plugin id must not be \
       blank"
  else if String.length remote_plugin_id > max_remote_plugin_id_bytes then
    Error "remote plugin ID exceeds its byte limit"
  else
    Ok
      (Printf.sprintf
         "{\n  \"schema_version\": %d,\n  \"remote_plugin_id\": %s\n}\n"
         remote_plugin_install_metadata_schema_version
         (Codex_json.to_string (Codex_json.String remote_plugin_id)))

(* ---- manifest discovery (plugin_namespace.rs) ---- *)

type agent_plugin_schema_status =
  | Schema_supported
  | Schema_unsupported
  | Schema_unrelated

let agent_plugin_schema_status contents =
  match Codex_json.of_string contents with
  | Error _ -> Schema_unrelated
  | Ok json -> (
      match
        Codex_json.(member "$schema" json |> fun v -> Option.bind v to_string_opt)
      with
      | None -> Schema_unrelated
      | Some schema ->
          if List.mem schema supported_agent_plugin_schema_uris then
            Schema_supported
          else if starts_with ~prefix:agent_plugin_schema_prefix schema then
            Schema_unsupported
          else Schema_unrelated)

(* find_plugin_manifest_path over symlink_metadata facts. A
   symlinked or non-file root plugin.json hides everything (None,
   no fallthrough); a regular root plugin.json only counts when
   its $schema is agent-plugin related (supported or unsupported),
   otherwise discovery continues to the legacy paths. Each legacy
   candidate: parent must be a real directory (symlink parent is
   a dir by file_type? upstream checks !is_dir on symlink_metadata,
   so a symlinked parent fails), manifest must be a regular file;
   any non-NotFound error aborts with None. *)
type manifest_fs_fact =
  | Fact_missing
  | Fact_file of string option (* contents when read *)
  | Fact_symlink
  | Fact_other (* dir/fifo/... *)
  | Fact_error

type manifest_discovery_input = {
  root_manifest : manifest_fs_fact; (* plugin.json *)
  legacy_candidates : (string * manifest_fs_fact * manifest_fs_fact) list;
      (* relative path, parent fact, manifest fact, in
         DISCOVERABLE_PLUGIN_MANIFEST_PATHS order *)
}

let find_plugin_manifest_path input =
  let legacy () =
    let rec go = function
      | [] -> None
      | (relative, parent, manifest) :: rest -> (
          match parent with
          | Fact_missing -> go rest
          | Fact_other -> None (* parent exists but is not a dir *)
          | Fact_symlink -> None
          | Fact_error -> None
          | Fact_file _ -> (
              (* parent is a real directory *)
              match manifest with
              | Fact_file _ -> Some relative
              | Fact_missing -> go rest
              | Fact_symlink | Fact_other | Fact_error -> None))
    in
    go input.legacy_candidates
  in
  match input.root_manifest with
  | Fact_symlink | Fact_other | Fact_error -> None
  | Fact_missing -> legacy ()
  | Fact_file contents -> (
      match contents with
      | Some contents
        when agent_plugin_schema_status contents <> Schema_unrelated ->
          Some agent_plugin_manifest_relative_path
      | _ -> legacy ())

let is_standard_plugin_root input = find_plugin_manifest_path input <> None

(* agent_plugin_manifest.rs name rule *)
let is_valid_agent_plugin_name name =
  name <> "" && String.length name <= 64
  && not (contains_sub name "--")
  && not (contains_sub name "..")
  && all_chars
       (fun ch ->
         (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch = '.'
         || ch = '-')
       name
  && is_ascii_alnum name.[0]
  && is_ascii_alnum name.[String.length name - 1]

let agent_plugin_name_error name =
  Printf.sprintf
    "invalid Agent Plugins name `%s`; use lowercase letters, numbers, dots, \
     or hyphens"
    name

(* manifest.rs default-prompt caps: at most 3 entries, each at most
   512 chars; invalid entries are dropped with a warning, not an
   error. *)
let max_default_prompt_count = 3
let max_default_prompt_len = 512

let resolve_default_prompts prompts =
  prompts
  |> List.filter_map (fun prompt ->
         let prompt = trim prompt in
         if prompt = "" || String.length prompt > max_default_prompt_len then
           None
         else Some prompt)
  |> fun kept ->
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  take max_default_prompt_count kept

(* ---- version for source (store.rs) ---- *)

type install_manifest_source =
  | Install_on_disk
  | Install_fallback of string (* generated manifest contents *)

(* resolve_install_manifest: a real on-disk manifest always wins;
   the fallback only fills the gap for marketplace sources that
   may be user-owned and cannot be changed in place. *)
let resolve_install_manifest ~has_on_disk_manifest = function
  | Install_fallback _ when has_on_disk_manifest -> Install_on_disk
  | manifest -> manifest

(* plugin_manifest_version_for_source over manifest contents:
   version must be a JSON string when present; agent plugins trim
   and treat blank as absent, legacy treats blank as an error. *)
let plugin_manifest_version_of_contents contents =
  let is_agent =
    agent_plugin_schema_status contents = Schema_supported
  in
  match Codex_json.of_string contents with
  | Error _ -> Error "failed to parse plugin.json: invalid JSON"
  | Ok json -> (
      match Codex_json.member "version" json with
      | None | Some Codex_json.Null -> Ok (None, is_agent)
      | Some (Codex_json.String raw) ->
          let version = trim raw in
          if is_agent then
            Ok ((if version = "" then None else Some version), true)
          else if version = "" then
            Error "invalid plugin version in plugin.json: must not be blank"
          else Ok (Some version, false)
      | Some _ ->
          Error "invalid plugin version in plugin.json: expected string")

(* plugin_version_for_install_manifest: absent version defaults to
   "1.0.0" (agent) / "local" (legacy); an invalid agent version
   segment is hashed to agent-plugins-<sha256[..12 bytes hex]>,
   an invalid legacy segment is an error. *)
let plugin_version_for_manifest_contents contents =
  match plugin_manifest_version_of_contents contents with
  | Error _ as e -> e
  | Ok (version, is_agent) ->
      let version =
        match version with
        | Some v -> v
        | None ->
            if is_agent then default_agent_plugin_version
            else default_plugin_version
      in
      (match validate_plugin_version_segment version with
       | Ok () -> Ok version
       | Error _ when is_agent ->
           Ok ("agent-plugins-" ^ hex_prefix_of_hex (sha256_hex version) 12)
       | Error message -> Error message)

(* validated_install_manifest name checks *)
let validate_manifest_name_for_id ~manifest_name id =
  match validate_plugin_segment ~kind:"plugin name" manifest_name with
  | Error _ as e -> e
  | Ok () ->
      if manifest_name <> id.plugin_name then
        Error
          (Printf.sprintf
             "plugin.json name `%s` does not match marketplace plugin name `%s`"
             manifest_name id.plugin_name)
      else Ok ()

let missing_manifest_error = "missing or invalid plugin.json"
let missing_manifest_error_short = "missing plugin.json"

(* migrate_staged_commands: agent plugins skip command->skill
   migration; legacy migration failure is a warning, never fatal. *)
let should_migrate_staged_commands ~root_plugin_json_contents =
  match root_plugin_json_contents with
  | Some contents -> agent_plugin_schema_status contents <> Schema_supported
  | None -> true

let migrate_commands_warning = "failed to migrate plugin commands into skills"

(* ---- plugin_bundle_archive.rs: pack ---- *)

type pack_error =
  | Pack_invalid_plugin_path of { path : string; reason : string }
  | Pack_archive_too_large of { bytes : int; max_bytes : int }
  | Pack_io of string

let pack_error_to_string = function
  | Pack_invalid_plugin_path { path; reason } ->
      Printf.sprintf "invalid plugin path `%s`: %s" path reason
  | Pack_archive_too_large { bytes; max_bytes } ->
      Printf.sprintf
        "plugin archive would be %d bytes, exceeding maximum size of %d bytes"
        bytes max_bytes
  | Pack_io source -> Printf.sprintf "failed to archive plugin bundle: %s" source

(* pack_plugin_bundle_tar_gz preconditions, in order: directory,
   then .codex-plugin/plugin.json file OR any loadable manifest. *)
let check_pack_preconditions ~path ~is_dir ~has_legacy_manifest_file
    ~has_loadable_manifest =
  if not is_dir then
    Error
      (Pack_invalid_plugin_path { path; reason = "expected a plugin directory" })
  else if (not has_legacy_manifest_file) && not has_loadable_manifest then
    Error
      (Pack_invalid_plugin_path
         { path;
           reason =
             "missing .codex-plugin/plugin.json or valid Agent Plugin manifest"
         })
  else Ok ()

(* append_plugin_tree: entries sorted by file name at every level,
   dirs appended then recursed, regular files appended with their
   relative path, anything else (symlink/fifo/device) is an error.
   No exclusions: the whole tree is packed. *)
type pack_entry_kind = Pack_dir | Pack_file | Pack_other

type pack_entry = {
  relative_path : string;
  kind : pack_entry_kind;
  children : pack_entry list; (* for dirs, unsorted input *)
}

let rec plan_pack_tree entries =
  let sorted =
    List.sort
      (fun a b -> String.compare a.relative_path b.relative_path)
      entries
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | entry :: rest -> (
        match entry.kind with
        | Pack_other ->
            Error
              (Pack_io
                 (Printf.sprintf "unsupported plugin archive entry type: %s"
                    entry.relative_path))
        | Pack_file -> go (entry.relative_path :: acc) rest
        | Pack_dir -> (
            match plan_pack_tree entry.children with
            | Error _ as e -> e
            | Ok child_paths ->
                go (List.rev_append child_paths (entry.relative_path :: acc)) rest))
  in
  go [] sorted

(* SizeLimitedBuffer: gzip output is capped while writing; the
   failing write reports the would-be total length. *)
type size_limited_buffer = { mutable buffered : int; max_bytes : int }

let size_limited_write buffer chunk_len =
  let next_len = buffer.buffered + chunk_len in
  if next_len > buffer.max_bytes then
    Error
      (Pack_archive_too_large { bytes = next_len; max_bytes = buffer.max_bytes })
  else begin
    buffer.buffered <- next_len;
    Ok chunk_len
  end

let archive_size_limit_display ~bytes ~max_bytes =
  Printf.sprintf "archive would be %d bytes, exceeding maximum size of %d bytes"
    bytes max_bytes

(* ---- plugin_bundle_archive.rs: unpack ---- *)

type unpack_error =
  | Unpack_extracted_too_large of { bytes : int64; max_bytes : int64 }
  | Unpack_io of { context : string; source : string }
  | Unpack_invalid_bundle of string

let unpack_error_to_string = function
  | Unpack_extracted_too_large { bytes; max_bytes } ->
      Printf.sprintf
        "plugin bundle extracted size would be %Ld bytes, exceeding maximum \
         total size of %Ld bytes"
        bytes max_bytes
  | Unpack_io { context; source } -> Printf.sprintf "%s: %s" context source
  | Unpack_invalid_bundle message -> message

(* checked_tar_output_path: only Normal components (and CurDir,
   skipped) may join the destination; ParentDir/RootDir/Prefix
   escape. On Windows a Normal component containing ':' also
   escapes (nested drive prefix reparse). Empty path is invalid. *)
let checked_tar_output_path ~windows ~destination entry_name =
  let components =
    String.split_on_char '/' entry_name
    |> List.concat_map (String.split_on_char '\\')
  in
  let rec go output has_component = function
    | [] ->
        if not has_component then
          Error
            (Unpack_invalid_bundle "plugin bundle tar entry has an empty path")
        else Ok output
    | ("" | ".") :: rest -> go output has_component rest
    | ".." :: _ ->
        Error
          (Unpack_invalid_bundle
             (Printf.sprintf
                "plugin bundle tar entry `%s` escapes extraction root"
                entry_name))
    | component :: rest ->
        if windows && contains_sub component ":" then
          Error
            (Unpack_invalid_bundle
               (Printf.sprintf
                  "plugin bundle tar entry `%s` escapes extraction root"
                  entry_name))
        else go (join_path output component) true rest
  in
  if starts_with ~prefix:"/" entry_name then
    Error
      (Unpack_invalid_bundle
         (Printf.sprintf "plugin bundle tar entry `%s` escapes extraction root"
            entry_name))
  else go destination false components

(* enforce_total_extracted_size: checked add, cap is on the sum of
   declared file sizes, enforced before each file is written. *)
let enforce_total_extracted_size ~entry_size ~extracted_bytes ~max_total_bytes =
  let next_total = Int64.add extracted_bytes entry_size in
  if next_total < extracted_bytes then
    Error
      (Unpack_extracted_too_large
         { bytes = Int64.max_int; max_bytes = max_total_bytes })
  else if next_total > max_total_bytes then
    Error
      (Unpack_extracted_too_large
         { bytes = next_total; max_bytes = max_total_bytes })
  else Ok next_total

(* unpack entry classification: dirs created, regular files
   unpacked (tar header mode preserved by the host codec, incl.
   the executable bit; upstream test asserts 0o755 survives),
   hard/sym links rejected, every other type rejected with its
   Debug type name. Destination must be private to the extraction
   (fresh staging dir); contents are never merged into an existing
   directory and links are never followed. *)
type tar_entry_kind =
  | Tar_dir
  | Tar_file
  | Tar_hard_link
  | Tar_symlink
  | Tar_other of string (* Debug name, e.g. "Char", "Block", "Fifo" *)

type tar_entry = {
  entry_path : string;
  entry_kind : tar_entry_kind;
  entry_size : int64;
  entry_mode : int; (* header mode, preserved on unpack *)
}

type unpack_action =
  | Create_dir of string
  | Write_file of { output_path : string; mode : int; size : int64 }

let plan_unpack_entries ~windows ~destination ~max_total_bytes entries =
  let rec go extracted actions = function
    | [] -> Ok (List.rev actions)
    | entry :: rest -> (
        match
          checked_tar_output_path ~windows ~destination entry.entry_path
        with
        | Error _ as e -> e
        | Ok output_path -> (
            match entry.entry_kind with
            | Tar_dir -> go extracted (Create_dir output_path :: actions) rest
            | Tar_file -> (
                match
                  enforce_total_extracted_size ~entry_size:entry.entry_size
                    ~extracted_bytes:extracted ~max_total_bytes
                with
                | Error _ as e -> e
                | Ok next ->
                    go next
                      (Write_file
                         { output_path; mode = entry.entry_mode;
                           size = entry.entry_size }
                      :: actions)
                      rest)
            | Tar_hard_link | Tar_symlink ->
                Error
                  (Unpack_invalid_bundle
                     (Printf.sprintf "plugin bundle tar entry `%s` is a link"
                        entry.entry_path))
            | Tar_other type_name ->
                Error
                  (Unpack_invalid_bundle
                     (Printf.sprintf
                        "plugin bundle tar entry `%s` has unsupported type %s"
                        entry.entry_path type_name))))
  in
  go 0L [] entries

let unpack_io_contexts =
  [ "failed to create plugin bundle extraction directory";
    "failed to read plugin bundle tar";
    "failed to read plugin bundle tar entry";
    "failed to read plugin bundle tar entry path";
    "failed to create plugin bundle directory";
    "failed to unpack plugin bundle entry" ]

(* unpack_npm_plugin_package: fresh <staging>/extracted (create_dir,
   never reuse/follow), 250MiB extracted cap, root is package/. *)
let npm_max_extracted_bytes = Int64.mul 250L (Int64.mul 1024L 1024L)

let npm_extracted_root staging = join_paths staging [ "extracted"; "package" ]

let npm_missing_package_error plugin_root =
  Printf.sprintf
    "npm pack completed without creating plugin package directory %s"
    plugin_root

(* ---- error_subtype.rs / store error context ---- *)

let http_status_sub_error_type status =
  match status with
  | 401 -> "http_401"
  | 403 -> "http_403"
  | 404 -> "http_404"
  | 409 -> "http_409"
  | 429 -> "http_429"
  | _ when status >= 500 && status < 600 -> "http_5xx"
  | _ -> "http_other"

let error_context_sub_error_type context =
  context |> String.lowercase_ascii
  |> String.map (fun c -> if c = ' ' then '_' else c)

type plugin_store_error =
  | Store_io of { context : string; source : string }
  | Store_invalid of string

let plugin_store_error_to_string = function
  | Store_io { context; source } -> Printf.sprintf "%s: %s" context source
  | Store_invalid message -> message

let plugin_store_error_sub_error_type = function
  | Store_io { context; _ } -> Some (error_context_sub_error_type context)
  | Store_invalid _ -> None

(* ---- remote_bundle.rs ---- *)

let remote_bundle_download_timeout_secs = 60
let remote_bundle_max_download_bytes = Int64.mul 100L (Int64.mul 1024L 1024L)
let remote_bundle_error_body_max_bytes = 8 * 1024
let remote_bundle_max_extracted_bytes = Int64.mul 512L (Int64.mul 1024L 1024L)

let test_allow_loopback_http_env =
  "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS"

type remote_bundle_error =
  | Rb_missing_release_version of { remote_plugin_id : string }
  | Rb_invalid_release_version of { remote_plugin_id : string; message : string }
  | Rb_missing_download_url of {
      remote_plugin_id : string;
      reason : string option; (* BundleDownloadError::as_str *)
    }
  | Rb_invalid_download_url of { remote_plugin_id : string; source : string }
  | Rb_unsupported_url_scheme of { remote_plugin_id : string; scheme : string }
  | Rb_invalid_plugin_id of { remote_plugin_id : string; source : string }
  | Rb_download_request of { host : string; source : string }
  | Rb_download_status of { host : string; status : int; body : string }
  | Rb_download_body of { host : string; source : string }
  | Rb_download_too_large of { host : string; max_bytes : int64 }
  | Rb_unsupported_final_url of { host : string; scheme : string }
  | Rb_archive_verification of {
      plugin_id : string;
      plugin_version : string;
      source : string; (* ArchiveVerificationFailure display *)
      failure_kind : string; (* ArchiveVerificationFailure::as_str *)
    }
  | Rb_extracted_too_large of { bytes : int64; max_bytes : int64 }
  | Rb_io of { context : string; source : string }
  | Rb_invalid_bundle of string
  | Rb_store of plugin_store_error

let remote_bundle_error_to_string = function
  | Rb_missing_release_version { remote_plugin_id } ->
      Printf.sprintf
        "backend did not return a release version for remote plugin `%s`"
        remote_plugin_id
  | Rb_invalid_release_version { remote_plugin_id; message } ->
      Printf.sprintf
        "backend returned an invalid release version for remote plugin `%s`: %s"
        remote_plugin_id message
  | Rb_missing_download_url { remote_plugin_id; _ } ->
      Printf.sprintf
        "backend did not return a download URL for remote plugin `%s`"
        remote_plugin_id
  | Rb_invalid_download_url { remote_plugin_id; source } ->
      Printf.sprintf
        "backend returned an invalid download URL for remote plugin `%s`: %s"
        remote_plugin_id source
  | Rb_unsupported_url_scheme { remote_plugin_id; scheme } ->
      Printf.sprintf
        "backend returned an unsupported download URL scheme for remote \
         plugin `%s`: %s"
        remote_plugin_id scheme
  | Rb_invalid_plugin_id { remote_plugin_id; source } ->
      Printf.sprintf
        "backend returned an invalid local plugin id for remote plugin `%s`: %s"
        remote_plugin_id source
  | Rb_download_request { host; source } ->
      Printf.sprintf
        "failed to send remote plugin bundle download request to %s: %s" host
        source
  | Rb_download_status { host; status; body } ->
      Printf.sprintf
        "remote plugin bundle download from %s failed with status %d: %s" host
        status body
  | Rb_download_body { host; source } ->
      Printf.sprintf
        "failed to read remote plugin bundle download response from %s: %s"
        host source
  | Rb_download_too_large { host; max_bytes } ->
      Printf.sprintf
        "remote plugin bundle download from %s exceeded maximum size of %Ld \
         bytes"
        host max_bytes
  | Rb_unsupported_final_url { host; scheme } ->
      Printf.sprintf
        "remote plugin bundle download from %s resolved to unsupported URL \
         scheme %s"
        host scheme
  | Rb_archive_verification { plugin_id; plugin_version; source; _ } ->
      Printf.sprintf "plugin `%s` version `%s` failed archive verification: %s"
        plugin_id plugin_version source
  | Rb_extracted_too_large { bytes; max_bytes } ->
      (* note: "the maximum" here vs archive layer's "maximum" *)
      Printf.sprintf
        "remote plugin bundle extracted size would be %Ld bytes, exceeding \
         the maximum total size of %Ld bytes"
        bytes max_bytes
  | Rb_io { context; source } -> Printf.sprintf "%s: %s" context source
  | Rb_invalid_bundle message -> message
  | Rb_store err -> plugin_store_error_to_string err

(* Only failures before verification count as download failures. *)
let remote_bundle_download_failure_reason = function
  | Rb_missing_download_url { reason; _ } ->
      Some (Option.value reason ~default:"unknown")
  | Rb_invalid_download_url _ | Rb_unsupported_url_scheme _
  | Rb_download_request _ | Rb_download_status _ | Rb_download_body _
  | Rb_download_too_large _ | Rb_unsupported_final_url _ ->
      Some "download_error"
  | Rb_missing_release_version _ | Rb_invalid_release_version _
  | Rb_invalid_plugin_id _ | Rb_archive_verification _
  | Rb_extracted_too_large _ | Rb_io _ | Rb_invalid_bundle _ | Rb_store _ ->
      None

let remote_bundle_sub_error_type = function
  | Rb_archive_verification { failure_kind; _ } -> Some failure_kind
  | Rb_io { context; _ } -> Some (error_context_sub_error_type context)
  | Rb_store err -> plugin_store_error_sub_error_type err
  | Rb_download_status { status; _ } -> Some (http_status_sub_error_type status)
  | _ -> None

(* URL scheme gate: https always; http only for loopback hosts and
   only when the debug test env equals "1". Applied to the issued
   URL at validation and again to the final URL after redirects. *)
let is_loopback_host host =
  let host = String.lowercase_ascii host in
  host = "localhost" || host = "::1"
  || (starts_with ~prefix:"127." host
      && all_chars (fun c -> (c >= '0' && c <= '9') || c = '.') host)

let is_allowed_bundle_download_url ~scheme ~host ~allow_loopback_http =
  match scheme with
  | "https" -> true
  | "http" -> allow_loopback_http && is_loopback_host host
  | _ -> false

let allow_test_loopback_http ~debug_assertions ~env_value =
  debug_assertions && env_value = Some "1"

type validated_remote_bundle = {
  bundle_plugin_id : plugin_id;
  bundle_plugin_version : string;
  bundle_scope : remote_plugin_scope;
  bundle_remote_plugin_id : string;
  bundle_download_url : string;
  bundle_has_app_manifest : bool;
}

(* validate_remote_plugin_bundle, in upstream order: remote id byte
   cap (trimmed), local PluginId, trimmed non-empty release
   version, version segment, trimmed non-empty download URL, URL
   parse (host), scheme gate. Debug output exposes only plugin_id,
   plugin_version, remote_plugin_id (non-exhaustive). *)
let validate_remote_plugin_bundle ~remote_plugin_id ~remote_marketplace_name
    ~scope ~plugin_name ~release_version ~bundle_download_url
    ~download_error_reason ~has_app_manifest ~parsed_url
    ~allow_loopback_http =
  if String.length (trim remote_plugin_id) > max_remote_plugin_id_bytes then
    Error (Rb_store (Store_invalid "remote plugin ID exceeds its byte limit"))
  else
    match plugin_id_new plugin_name remote_marketplace_name with
    | Error source -> Error (Rb_invalid_plugin_id { remote_plugin_id; source })
    | Ok bundle_plugin_id -> (
        let version =
          Option.bind release_version (fun v ->
              let v = trim v in
              if v = "" then None else Some v)
        in
        match version with
        | None -> Error (Rb_missing_release_version { remote_plugin_id })
        | Some bundle_plugin_version -> (
            match validate_plugin_version_segment bundle_plugin_version with
            | Error message ->
                Error
                  (Rb_invalid_release_version { remote_plugin_id; message })
            | Ok () -> (
                let url =
                  Option.bind bundle_download_url (fun u ->
                      let u = trim u in
                      if u = "" then None else Some u)
                in
                match url with
                | None ->
                    Error
                      (Rb_missing_download_url
                         { remote_plugin_id; reason = download_error_reason })
                | Some bundle_download_url -> (
                    match parsed_url with
                    | Error source ->
                        Error
                          (Rb_invalid_download_url { remote_plugin_id; source })
                    | Ok (scheme, host) ->
                        if
                          not
                            (is_allowed_bundle_download_url ~scheme ~host
                               ~allow_loopback_http)
                        then
                          Error
                            (Rb_unsupported_url_scheme
                               { remote_plugin_id; scheme })
                        else
                          Ok
                            { bundle_plugin_id; bundle_plugin_version;
                              bundle_scope = scope;
                              bundle_remote_plugin_id = remote_plugin_id;
                              bundle_download_url; bundle_has_app_manifest =
                                has_app_manifest }))))

(* download limit: caller limit is clamped to the 100MiB ceiling *)
let effective_download_limit = function
  | None -> remote_bundle_max_download_bytes
  | Some limit -> Int64.min limit remote_bundle_max_download_bytes

let enforce_download_size_limit ~host ~bytes ~max_bytes =
  if bytes > max_bytes then Error (Rb_download_too_large { host; max_bytes })
  else Ok ()

(* error-body capture: at most 8KiB, lossy UTF-8, truncation and
   read-error suffixes appended in that order *)
let render_download_error_body ~body ~truncated ~read_error =
  let body =
    if truncated then
      body
      ^ Printf.sprintf "\n[response body truncated after %d bytes]"
          remote_bundle_error_body_max_bytes
    else body
  in
  match read_error with
  | None -> body
  | Some source -> body ^ Printf.sprintf "\n[failed to read response body: %s]" source

let unknown_host = "unknown-host"

(* stage_remote_plugin_bundle plan: staging tempdir
   (.plugin-install- prefix) inside staging_dir_for(live), entry/<version>
   extraction root, standard-root check, global-marketplace
   manifest/app overrides, validated manifest, command migration,
   receipt written into entry/, workspace hook root recorded only
   for workspace-directory bundles declaring hooks (manifest paths
   or legacy hooks/hooks.json). *)
type staged_bundle_plan = {
  staged_entry_dir : string; (* <staging>/entry *)
  staged_version_dir : string; (* <staging>/entry/<version> *)
  staged_receipt_path : string;
  staged_hook_root : string option;
}

let plan_stage_remote_bundle ~staging_dir ~bundle ~manifest_declares_hooks
    ~legacy_hooks_file_exists =
  let staged_entry_dir = join_path staging_dir "entry" in
  let staged_version_dir =
    join_path staged_entry_dir bundle.bundle_plugin_version
  in
  let has_workspace_hooks =
    bundle.bundle_plugin_id.marketplace_name = remote_workspace_marketplace_name
    && (manifest_declares_hooks || legacy_hooks_file_exists)
  in
  { staged_entry_dir; staged_version_dir;
    staged_receipt_path =
      join_path staged_entry_dir remote_plugin_install_metadata_file;
    staged_hook_root =
      (if has_workspace_hooks then Some staged_version_dir else None) }

let stage_io_contexts =
  [ "failed to stage plugin entry"; "invalid staged hook root";
    "failed to join remote plugin bundle install task";
    "failed to join remote plugin bundle extraction task" ]

(* prepare_extracted_remote_plugin_root: only the global curated
   marketplace gets version + app-manifest overwrites; a supported
   Agent Plugin manifest keeps its own version. JSON overrides are
   pretty-printed with a trailing newline. *)
let should_overwrite_manifest_version ~marketplace_name
    ~manifest_is_supported_agent_plugin =
  marketplace_name = remote_global_marketplace_name
  && not manifest_is_supported_agent_plugin

let overwrite_manifest_version_contents ~contents ~plugin_version =
  match Codex_json.of_string contents with
  | Error _ ->
      Error
        (Rb_invalid_bundle "failed to parse remote plugin manifest: invalid JSON")
  | Ok (Codex_json.Object fields) ->
      let fields =
        ("version", Codex_json.String plugin_version)
        :: List.remove_assoc "version" fields
      in
      Ok (Codex_json.to_string (Codex_json.Object fields) ^ "\n")
  | Ok _ ->
      Error (Rb_invalid_bundle "remote plugin manifest must be a JSON object")

let invalid_plugin_json_error =
  Rb_invalid_bundle "remote plugin bundle did not contain a valid plugin.json"

let non_standard_root_error =
  Rb_invalid_bundle
    "remote plugin bundle did not contain a standard plugin root with \
     plugin.json"

(* extract-to-path (checkout): destination must not exist, parent
   created, extraction in a remote-plugin-checkout- tempdir in the
   parent, manifest name must match, then rename into place. Note
   the staged path renamed is the tempdir root, so a bundle whose
   standard root is the extraction root lands as-is. *)
let check_checkout_destination ~destination ~exists ~has_parent =
  if exists then
    Error
      (Rb_invalid_bundle
         (Printf.sprintf "plugin checkout destination already exists: %s"
            destination))
  else if not has_parent then
    Error
      (Rb_invalid_bundle
         (Printf.sprintf "plugin checkout destination has no parent: %s"
            destination))
  else Ok ()

let check_checkout_manifest_name ~manifest_name ~plugin_name =
  if manifest_name <> plugin_name then
    Error
      (Rb_invalid_bundle
         (Printf.sprintf
            "plugin.json name `%s` does not match remote plugin name `%s`"
            manifest_name plugin_name))
  else Ok ()

(* unpack error mapping into remote-bundle errors *)
let remote_error_of_unpack_error = function
  | Unpack_extracted_too_large { bytes; max_bytes } ->
      Rb_extracted_too_large { bytes; max_bytes }
  | Unpack_io { context; source } -> Rb_io { context; source }
  | Unpack_invalid_bundle message -> Rb_invalid_bundle message

(* ---- store.rs entry state / replacement ---- *)

type plugin_store_entry_state =
  | Entry_absent
  | Entry_symlink of string (* link target *)
  | Entry_remote of { remote_id : string; version : string option }
  | Entry_missing_receipt of { version : string }
  | Entry_replaceable of { version : string option }

(* PluginStoreEntryState::read decision over host facts. A parent
   symlink that is not a directory is invalid; a symlinked live
   entry is its own state; a non-dir entry is invalid. Receipt +
   active version classify: valid remote receipt -> Remote; no
   receipt + version -> MissingReceipt; receipt IO error (not
   permission-denied, receipt not a symlink) propagates; anything
   else (invalid receipt, permission-denied, symlinked receipt)
   is Replaceable. *)
type entry_read_facts = {
  parent_symlink_not_dir : bool;
  live_kind : [ `Absent | `Symlink of string | `Dir | `Other ];
  receipt : (string option, plugin_store_error) result;
  receipt_is_symlink : bool;
  receipt_permission_denied : bool;
  active_version : string option;
}

let read_entry_state facts =
  if facts.parent_symlink_not_dir then
    Error (Store_invalid "invalid plugin marketplace link")
  else
    match facts.live_kind with
    | `Absent -> Ok Entry_absent
    | `Symlink target -> Ok (Entry_symlink target)
    | `Other -> Error (Store_invalid "plugin cache entry is not a directory")
    | `Dir -> (
        match (facts.receipt, facts.active_version) with
        | Ok (Some id), version when is_valid_remote_plugin_id id ->
            Ok (Entry_remote { remote_id = id; version })
        | Ok None, Some version -> Ok (Entry_missing_receipt { version })
        | Error (Store_io _ as err), _
          when (not facts.receipt_permission_denied)
               && not facts.receipt_is_symlink ->
            Error err
        | _, version -> Ok (Entry_replaceable { version }))

let entry_matches_remote_release state ~remote_id ~version =
  match state with
  | Entry_remote { remote_id = id; version = Some local } ->
      id = remote_id && local = version
  | _ -> false

(* replace_remote_plugin_root: refuse when removing an absent
   entry or when the live state changed since [before] was read
   ("changed or is locally owned"); staging dir rechecked even on
   first install; detach live to .plugin-backup- prefix/entry, rename
   staged entry in (or nothing for removal); on failure restore
   the backup, preserving it with a warning if restore fails. If
   the failure is because another writer already installed the
   same release, report SameReleaseInstalled. *)
type remote_replacement_outcome =
  | Replacement_applied of { backup_to_clean : bool }
  | Replacement_same_release_installed

let plan_remote_replacement ~has_staged ~before ~current =
  if (not has_staged && before = Entry_absent) || current <> before then
    Error (Store_invalid "plugin cache entry changed or is locally owned")
  else Ok ()

let remote_replacement_failure_outcome ~current ~remote_id ~version =
  if entry_matches_remote_release current ~remote_id ~version then
    Some Replacement_same_release_installed
  else None

let detached_changed_error = Store_invalid "detached plugin cache entry changed"

let restore_failure_error ~error ~saved_path ~restore =
  Store_invalid
    (Printf.sprintf "%s. Could not restore previous entry (saved at %s): %s"
       error saved_path restore)

let backup_preserved_warning = "plugin backup preserved for recovery"
let backup_cleanup_warning = "failed to clean up detached plugin files"

(* replace_local_plugin_root fast path: existing entry, new version
   dir absent, receipt not a symlink and reads as no remote id ->
   rename just the version dir in, then remove old versions.
   Otherwise detach whole entry and replace. Staged manifest must
   be byte-identical to the source manifest at the same relative
   path, else staging is rejected. *)
let local_install_fast_path ~target_exists ~target_version_exists
    ~receipt_is_symlink ~receipt_remote_id =
  target_exists && not target_version_exists && not receipt_is_symlink
  && receipt_remote_id = None

let check_staged_manifest ~staged_relative_path ~source_relative_path
    ~staged_contents ~source_contents =
  if staged_relative_path = None then
    Error (Store_invalid "plugin manifest is missing after installation staging")
  else if staged_relative_path <> Some source_relative_path then
    Error (Store_invalid "plugin manifest changed during installation staging")
  else if staged_contents <> source_contents then
    Error
      (Store_invalid "plugin manifest contents changed during installation staging")
  else Ok ()

(* remove_old_plugin_versions: only real dirs with valid version
   segments other than the new version; removal failure is fatal
   only if the old version would stay active. *)
let plan_remove_old_versions ~entries ~new_version =
  entries
  |> List.filter (fun e ->
         e.entry_is_dir && e.entry_name <> new_version
         && validate_plugin_version_segment e.entry_name = Ok ())
  |> List.map (fun e -> e.entry_name)

let old_version_removal_error ~new_version ~old_version =
  Store_invalid
    (Printf.sprintf
       "failed to activate updated plugin cache version `%s` while `%s` \
        remains active"
       new_version old_version)

(* copy_dir_recursive: dirs recursed, regular files copied (host
   fs::copy preserves permission bits), symlinks/other silently
   skipped — a symlinked skill/executable in the source does not
   materialize. *)
type copy_entry_kind = Copy_dir | Copy_file | Copy_skip

let copy_action_of_kind = function
  | Pack_dir -> Copy_dir
  | Pack_file -> Copy_file
  | Pack_other -> Copy_skip

(* install_with_version_and_manifest validation order: source is a
   directory, manifest resolves + name validates, version segment
   validates, then replace. *)
let check_install_source ~source_path ~is_dir =
  if not is_dir then
    Error
      (Store_invalid
         (Printf.sprintf "plugin source path is not a directory: %s" source_path))
  else Ok ()

let write_remote_id_uninstalled_error id =
  Store_invalid
    (Printf.sprintf "cannot write remote identity for uninstalled plugin `%s`"
       (plugin_id_as_key id))

(* backfill_remote_plugin_id: already-matching release is a no-op;
   only MissingReceipt at the same version may backfill, via
   persist_noclobber; a race that lands the same release is Ok. *)
type backfill_decision =
  | Backfill_noop
  | Backfill_write_receipt
  | Backfill_changed_error

let plan_backfill ~current ~remote_id ~version =
  if entry_matches_remote_release current ~remote_id ~version then Backfill_noop
  else
    match current with
    | Entry_missing_receipt { version = local } when local = version ->
        Backfill_write_receipt
    | _ -> Backfill_changed_error

let backfill_changed_error =
  Store_invalid "plugin changed before receipt backfill"

(* uninstall vs uninstall_remote: local detach backs up under the
   cache root, remote detach under the marketplace staging dir;
   both are no-ops when the entry is absent. *)
type uninstall_backup_parent = Backup_cache_root | Backup_staging_dir

(* ---- store/writer.rs gate ---- *)

(* One permit per server gate. try_acquire: busy -> None (skip
   without queueing), closed -> error. The writer clone keeps gate
   + permit alive across spawn_blocking even if the join handle is
   dropped. *)
type writer_gate_state = Gate_free | Gate_busy | Gate_closed

type writer_acquire_result =
  | Writer_acquired
  | Writer_busy_skip
  | Writer_gate_closed

let try_acquire_writer = function
  | Gate_free -> Writer_acquired
  | Gate_busy -> Writer_busy_skip
  | Gate_closed -> Writer_gate_closed

let writer_gate_closed_error = Store_invalid "plugin writer gate closed"
let writer_permits = 1

(* ---- marketplace materialization (loader.rs / npm_source.rs) ---- *)

type marketplace_plugin_source =
  | Source_local of string (* absolute path *)
  | Source_git of {
      url : string;
      path : string option; (* sparse checkout subpath *)
      ref_name : string option;
      sha : string option;
    }
  | Source_npm of {
      package : string;
      version : string option;
      registry : string option;
    }

let source_is_install_materialized = function
  | Source_git _ | Source_npm _ -> true
  | Source_local _ -> false

type marketplace_install_policy =
  | Policy_not_available (* NOT_AVAILABLE *)
  | Policy_available (* AVAILABLE, default *)
  | Policy_installed_by_default (* INSTALLED_BY_DEFAULT *)

type marketplace_auth_policy = Auth_on_install | Auth_on_use

let install_policy_wire = function
  | Policy_not_available -> "NOT_AVAILABLE"
  | Policy_available -> "AVAILABLE"
  | Policy_installed_by_default -> "INSTALLED_BY_DEFAULT"

let auth_policy_wire = function
  | Auth_on_install -> "ON_INSTALL"
  | Auth_on_use -> "ON_USE"

(* materialize_marketplace_plugin_source: Local is used in place
   (no tempdir); Git/Npm materialize into a
   marketplace-plugin-source- tempdir under
   plugins/.marketplace-plugin-source-staging whose lifetime is
   tied to the returned handle. *)
type materialized_source_plan = {
  materialized_path : string;
  owns_tempdir : bool;
}

let plan_materialize_local path =
  { materialized_path = path; owns_tempdir = false }

let plan_materialize_git ~tempdir ~path =
  { materialized_path =
      (match path with Some sub -> join_path tempdir sub | None -> tempdir);
    owns_tempdir = true }

let staging_dir_create_error ~staging_root ~source =
  Printf.sprintf
    "failed to create marketplace plugin source staging directory %s: %s"
    staging_root source

let staging_tempdir_create_error ~staging_root ~source =
  Printf.sprintf
    "failed to create marketplace plugin source staging directory in %s: %s"
    staging_root source

let materialized_path_resolve_error source =
  Printf.sprintf "failed to resolve materialized plugin source path: %s" source

(* clone_git_plugin_source argv plans. Git trust mode: Automatic
   clones with cwd=codex_home (trusted-repository config), Manual
   has no clone cwd and strips GIT_DIR for in-repo commands;
   GIT_TERMINAL_PROMPT=0 always. Sparse path clones blobless +
   sparse + no-checkout, sets sparse-checkout --no-cone, then
   checkout order: sha (verified against rev-parse HEAD,
   case-insensitive) > ref > bare checkout (sparse only). *)
type plugin_git_mode = Git_manual | Git_automatic

type git_command_plan = {
  git_args : string list;
  git_cwd : [ `Codex_home | `Destination | `None ];
  git_env : (string * string option) list;
}

let git_env_for ~mode ~is_clone =
  let base = [ ("GIT_TERMINAL_PROMPT", Some "0") ] in
  if (not is_clone) && mode = Git_manual then ("GIT_DIR", None) :: base
  else base

let plan_clone_git_source ~mode ~url ~destination ~sparse_path ~ref_name ~sha =
  let clone_cwd =
    match mode with Git_automatic -> `Codex_home | Git_manual -> `None
  in
  let clone_args =
    match sparse_path with
    | Some _ ->
        [ "clone"; "--filter=blob:none"; "--sparse"; "--no-checkout"; url;
          destination ]
    | None -> [ "clone"; url; destination ]
  in
  let commands =
    [ { git_args = clone_args; git_cwd = clone_cwd;
        git_env = git_env_for ~mode ~is_clone:true } ]
  in
  let commands =
    match sparse_path with
    | Some sparse ->
        commands
        @ [ { git_args =
                [ "sparse-checkout"; "set"; "--no-cone"; "--"; sparse ];
              git_cwd = `Destination;
              git_env = git_env_for ~mode ~is_clone:false } ]
    | None -> commands
  in
  let checkout =
    match (sha, ref_name, sparse_path) with
    | Some sha, _, _ ->
        [ { git_args = [ "checkout"; sha ]; git_cwd = `Destination;
            git_env = git_env_for ~mode ~is_clone:false };
          { git_args = [ "rev-parse"; "HEAD" ]; git_cwd = `Destination;
            git_env = git_env_for ~mode ~is_clone:false } ]
    | None, Some ref_name, _ ->
        [ { git_args = [ "checkout"; ref_name ]; git_cwd = `Destination;
            git_env = git_env_for ~mode ~is_clone:false } ]
    | None, None, Some _ ->
        [ { git_args = [ "checkout" ]; git_cwd = `Destination;
            git_env = git_env_for ~mode ~is_clone:false } ]
    | None, None, None -> []
  in
  commands @ checkout

let check_checked_out_sha ~checked_out_sha ~requested_sha =
  if String.lowercase_ascii checked_out_sha = String.lowercase_ascii requested_sha
  then Ok ()
  else
    Error
      (Printf.sprintf
         "checked out Git SHA %s does not match requested SHA %s"
         checked_out_sha requested_sha)

let git_run_error ~args ~status ~stdout ~stderr =
  Printf.sprintf "git %s failed with status %s\nstdout:\n%s\nstderr:\n%s"
    (String.concat " " args) status (trim stdout) (trim stderr)

let git_spawn_error ~args ~source =
  Printf.sprintf "failed to run git %s: %s" (String.concat " " args) source

(* npm_source.rs: npm pack --ignore-scripts (scripts never run),
   optional --registry, "--" then package[@version]; exactly one
   .tgz archive, at most 50MiB, unpacked with the npm rules above,
   package.json name must match the requested package. *)
let npm_max_archive_bytes = Int64.mul 50L (Int64.mul 1024L 1024L)

let npm_command ~windows = if windows then "npm.cmd" else "npm"

let npm_package_spec ~package ~version =
  match version with
  | None -> package
  | Some version -> Printf.sprintf "%s@%s" package version

let plan_npm_pack ~destination ~package ~version ~registry =
  [ "pack"; "--ignore-scripts"; "--pack-destination"; destination ]
  @ (match registry with Some r -> [ "--registry"; r ] | None -> [])
  @ [ "--"; npm_package_spec ~package ~version ]

let npm_pack_failure_error ~status ~stdout ~stderr =
  Printf.sprintf "npm pack failed with status %s\nstdout:\n%s\nstderr:\n%s"
    status (trim stdout) (trim stderr)

let check_npm_archive_count count =
  if count <> 1 then
    Error
      (Printf.sprintf
         "npm pack completed with %d package archives; expected exactly one"
         count)
  else Ok ()

let check_npm_archive_size size =
  if size > npm_max_archive_bytes then
    Error
      (Printf.sprintf
         "npm package archive is %Ld bytes, exceeding maximum size of %Ld bytes"
         size npm_max_archive_bytes)
  else Ok ()

let check_npm_package_name ~metadata_name ~package =
  if metadata_name <> package then
    Error
      (Printf.sprintf
         "npm plugin package name '%s' does not match requested package '%s'"
         metadata_name package)
  else Ok ()

(* ---- cache refresh rules (loader.rs) ---- *)

let curated_plugin_cache_version_sha_prefix_len = 8

let is_full_git_sha value =
  String.length value = 40
  && all_chars
       (fun ch ->
         (ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f')
         || (ch >= 'A' && ch <= 'F'))
       value

let curated_plugin_cache_version plugin_version =
  if is_full_git_sha plugin_version then
    String.sub plugin_version 0 curated_plugin_cache_version_sha_prefix_len
  else plugin_version

let curated_marketplace_relative_paths =
  [ ".tmp/plugins/.agents/plugins/marketplace.json";
    ".tmp/plugins/.agents/plugins/api_marketplace.json" ]

(* refresh_curated_plugin_cache decision per configured id:
   unknown marketplace -> skip; known marketplace but plugin gone
   -> uninstall stale cache; non-local source -> skip (only Local
   sources are collected, first duplicate wins); already at the
   cache version -> skip; else install_with_version. *)
type curated_refresh_decision =
  | Curated_skip_unknown_marketplace
  | Curated_uninstall_stale
  | Curated_skip_no_local_source
  | Curated_skip_current
  | Curated_install

let plan_curated_refresh ~marketplace_loaded ~plugin_in_marketplace
    ~has_local_source ~active_version ~cache_version =
  if not plugin_in_marketplace then
    if not marketplace_loaded then Curated_skip_unknown_marketplace
    else Curated_uninstall_stale
  else if not has_local_source then Curated_skip_no_local_source
  else if active_version = Some cache_version then Curated_skip_current
  else Curated_install

(* refresh_non_curated_plugin_cache: configured keys parsed,
   curated marketplaces excluded, sorted by key; duplicates first
   wins; each plugin materialized (git mode of the initiating
   operation), version read (fallback manifest when present),
   IfVersionChanged skips equal versions, install errors are
   collected per marketplace instead of aborting the sweep. *)
type non_curated_refresh_mode = Refresh_if_version_changed | Refresh_always

let plan_non_curated_refresh ~mode ~active_version ~plugin_version =
  match mode with
  | Refresh_if_version_changed when active_version = Some plugin_version ->
      `Skip_current
  | _ -> `Install

let materialize_source_error ~plugin_key ~source =
  Printf.sprintf "failed to materialize plugin source for %s: %s" plugin_key
    source

let read_plugin_version_error ~plugin_key ~source =
  Printf.sprintf "failed to read plugin version for %s: %s" plugin_key source

let refresh_plugin_cache_error ~plugin_key ~source =
  Printf.sprintf "failed to refresh plugin cache for %s: %s" plugin_key source

(* ---- reconcile.rs ---- *)

let reconcile_max_parallel_downloads = 8
let reconcile_max_batch_bytes = Int64.mul 16L (Int64.mul 1024L 1024L)

(* CODEX_MAX_PARALLEL_PLUGIN_DOWNLOADS: parse, default 1, clamp 1..8 *)
let reconcile_download_limit env_value =
  let parsed =
    Option.bind env_value (fun v -> int_of_string_opt (trim v))
  in
  let limit = Option.value parsed ~default:1 in
  max 1 (min reconcile_max_parallel_downloads limit)

type bundle_selection = Select_all | Select_requires_executor

type pending_update_kind =
  | Pending_install
  | Pending_verify_hooks
  | Pending_backfill_receipt

type hook_trust_plan = Hook_skip | Hook_install_and_verify | Hook_verify_only

(* pending hook-trust marker: .codex-pending-hook-trust-<sha256
   hex of "remote_id\0version">; claiming it must not change the
   receipt or consume a concurrent upgrade's marker. *)
let pending_hook_trust_file ~remote_id ~version =
  ".codex-pending-hook-trust-" ^ sha256_hex (remote_id ^ "\000" ^ version)

(* BundleChanges accounting: failed ids are the union of staging
   failures and backfill failures; materialized_concurrently still
   forces a runtime refresh; cache_write_failed is set by any
   backfill/activate/remove failure. *)
type bundle_changes = {
  hook_checks : string list;
  materialized_plugins : string list;
  materialized_concurrently : string list;
  removed : string list;
  receipts_changed : bool;
  failed_ids : string list;
  failed_backfill_ids : string list;
  cache_write_failed : bool;
}

let empty_bundle_changes =
  { hook_checks = []; materialized_plugins = [];
    materialized_concurrently = []; removed = []; receipts_changed = false;
    failed_ids = []; failed_backfill_ids = []; cache_write_failed = false }

let failed_remote_plugin_ids changes =
  List.sort_uniq String.compare
    (changes.failed_ids @ changes.failed_backfill_ids)

(* batch byte budget: each staged download charges its size (or the
   whole 16MiB batch budget when size is unknown) against the
   remaining budget; oversized remote ids fail before download. *)
let reconcile_charge_batch ~remaining ~size =
  let charge = Option.value size ~default:reconcile_max_batch_bytes in
  let next = Int64.sub remaining charge in
  if next < 0L then 0L else next

let reconcile_remote_id_too_long remote_id =
  String.length remote_id > max_remote_plugin_id_bytes

let reconcile_warnings =
  [ "failed to claim pending hook trust";
    "failed to stage remote plugin";
    "failed to scan remote plugin cache";
    "plugin staging task failed";
    "failed to backfill remote plugin receipt";
    "failed to activate remote plugin";
    "plugin commit task failed" ]

(* http_client_selector.rs: route selection stays coupled to the
   request URL; for_current_account rebinds, request_for_account
   returns None when the account binding cannot be applied. *)
type http_client_selector_plan = {
  selector_rebinds_for_current_account : bool;
  selector_request_uses_url_for_route : bool;
}

let http_client_selector_contract =
  { selector_rebinds_for_current_account = true;
    selector_request_uses_url_for_route = true }
