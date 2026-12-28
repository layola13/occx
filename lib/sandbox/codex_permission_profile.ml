(* PermissionProfile typed form + PathUri convention inference.

   Upstream (openai/codex 52baeae):
   - codex-rs/protocol/src/models.rs (PermissionProfile,
     ManagedFileSystemPermissions, ActivePermissionProfile,
     built-in profile ids, legacy/tagged serde shapes,
     intersect_with_read_only, legacy label/template projection)
   - codex-rs/protocol/src/permissions.rs (FileSystemSandboxPolicy
     kind/entry algebra surface the profile projects to)
   - codex-rs/utils/path-uri/src/lib.rs (PathUri parse/identity,
     infer_path_convention, parent/ancestors/starts_with/overlaps/
     join/join_descendant, PathUriParseError wording,
     PathConvention home_relative_suffix/path_segments)
   - codex-rs/utils/path-uri/src/{platform,windows}.rs (native
     convention, device names)

   Reuse: entry/access projection types are
   Codex_sandbox_launch.fs_entry / Codex_sandbox_integrity
   file_system_access_mode (already transcribed); JSON value shape
   is Codex_linux_sandbox.json (ococ lib/json.ml shape reference).
   ococ has no permission-profile or PathUri code (permission.ml is
   the approval popup, CONTRACT section 6), so the typed form is
   new-written here. Host path probing (canonicalize, symlink
   resolution) stays with the caller; this module is the lexical /
   typed semantics, identical on the Linux host. *)

module L = Codex_sandbox_launch
module I = Codex_sandbox_integrity
module J = Codex_linux_sandbox

(* ---- PathConvention (utils/path-uri) ---- *)

type path_convention = L.path_convention (* Posix | Windows *)

let native_path_convention : path_convention = L.Posix (* cfg(unix) *)

let path_convention_to_string = function
  | L.Posix -> "POSIX"
  | L.Windows -> "Windows"

let path_convention_serde = function
  | L.Posix -> "posix"
  | L.Windows -> "windows"

(* home_relative_suffix: named-user paths (~someone/private) are not
   home-relative. *)
let home_relative_suffix convention path =
  let n = String.length path in
  if n = 0 || path.[0] <> '~' then None
  else
    let suffix = String.sub path 1 (n - 1) in
    if
      suffix = "" || suffix.[0] = '/'
      || (convention = L.Windows && suffix.[0] = '\\')
    then Some suffix
    else None

(* path_segments: lexical split, empty segments retained. *)
let path_segments convention path =
  let sep c =
    match convention with
    | L.Posix -> c = '/'
    | L.Windows -> c = '/' || c = '\\'
  in
  let n = String.length path in
  let rec go start i acc =
    if i = n then List.rev (String.sub path start (n - start) :: acc)
    else if sep path.[i] then
      go (i + 1) (i + 1) (String.sub path start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let is_windows_drive_uri_segment seg =
  String.length seg = 2
  && ((seg.[0] >= 'A' && seg.[0] <= 'Z')
     || (seg.[0] >= 'a' && seg.[0] <= 'z'))
  && seg.[1] = ':'

(* Windows device names (utils/path-uri windows.rs): CON, PRN, AUX,
   NUL, COM1-9, LPT1-9, with optional extension, case-insensitive. *)
let is_windows_device_name name =
  let base =
    match String.index_opt name '.' with
    | Some i -> String.sub name 0 i
    | None -> name
  in
  let upper = String.uppercase_ascii base in
  List.mem upper [ "CON"; "PRN"; "AUX"; "NUL" ]
  || (String.length upper = 4
      && (String.sub upper 0 3 = "COM" || String.sub upper 0 3 = "LPT")
      && upper.[3] >= '1' && upper.[3] <= '9')

(* ---- PathUri ---- *)

let file_scheme = "file"
let bad_path_uri_prefix = "file:///%00/bad/path/"

type path_uri = {
  host : string option; (* UNC server; None = no authority *)
  encoded_path : string; (* always starts with '/' *)
  opaque : string option; (* decoded fallback bytes, if bad-path form *)
}

type path_uri_parse_error =
  | Invalid_reference of string
  | Invalid_uri of string
  | Unsupported_scheme of string
  | Invalid_file_uri_path of string
  | Credentials_not_allowed
  | Port_not_allowed
  | Query_not_allowed
  | Fragment_not_allowed
  | Join_path_must_be_descendant of string
  | Parent_component of string

let path_uri_parse_error_to_string = function
  | Invalid_reference msg -> msg
  | Invalid_uri msg -> "invalid URI: " ^ msg
  | Unsupported_scheme scheme ->
      Printf.sprintf "unsupported path URI scheme `%s`" scheme
  | Invalid_file_uri_path path ->
      Printf.sprintf "'%s' is invalid on 'linux'" path
  | Credentials_not_allowed -> "credentials are not allowed in path URIs"
  | Port_not_allowed -> "ports are not allowed in path URIs"
  | Query_not_allowed -> "query parameters are not allowed in path URIs"
  | Fragment_not_allowed -> "fragments are not allowed in path URIs"
  | Join_path_must_be_descendant path ->
      Printf.sprintf
        "path `%s` must resolve to a relative descendant when joining a \
         path URI"
        path
  | Parent_component path ->
      Printf.sprintf "path contains a parent component: %s" path

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let percent_decode s =
  let n = String.length s in
  let buf = Buffer.create n in
  let hex c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let rec go i =
    if i < n then
      if s.[i] = '%' && i + 2 < n && hex s.[i + 1] >= 0 && hex s.[i + 2] >= 0
      then (
        Buffer.add_char buf
          (Char.chr ((hex s.[i + 1] lsl 4) lor hex s.[i + 2]));
        go (i + 3))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* Base64url-no-pad for the opaque fallback (from_opaque_path_bytes). *)
let b64url_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let n = String.length s in
  let buf = Buffer.create ((n * 4 / 3) + 4) in
  let rec go i =
    if i + 3 <= n then (
      let v =
        (Char.code s.[i] lsl 16)
        lor (Char.code s.[i + 1] lsl 8)
        lor Char.code s.[i + 2]
      in
      Buffer.add_char buf alphabet.[(v lsr 18) land 63];
      Buffer.add_char buf alphabet.[(v lsr 12) land 63];
      Buffer.add_char buf alphabet.[(v lsr 6) land 63];
      Buffer.add_char buf alphabet.[v land 63];
      go (i + 3))
    else if i < n then (
      let rem = n - i in
      let v =
        Char.code s.[i] lsl 16
        lor if rem = 2 then Char.code s.[i + 1] lsl 8 else 0
      in
      Buffer.add_char buf alphabet.[(v lsr 18) land 63];
      Buffer.add_char buf alphabet.[(v lsr 12) land 63];
      if rem = 2 then Buffer.add_char buf alphabet.[(v lsr 6) land 63])
  in
  go 0;
  Buffer.contents buf

let b64url_decode s =
  let value c =
    if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
    else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 26
    else if c >= '0' && c <= '9' then Char.code c - Char.code '0' + 52
    else if c = '-' then 62
    else if c = '_' then 63
    else -1
  in
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i acc bits =
    if i = n then Some (Buffer.contents buf)
    else
      let v = value s.[i] in
      if v < 0 then None
      else
        let acc = (acc lsl 6) lor v and bits = bits + 6 in
        if bits >= 8 then (
          Buffer.add_char buf (Char.chr ((acc lsr (bits - 8)) land 0xff));
          go (i + 1) (acc land ((1 lsl (bits - 8)) - 1)) (bits - 8))
        else go (i + 1) acc bits
  in
  go 0 0 0

let from_opaque_path_bytes bytes =
  { host = None;
    encoded_path = "/%00/bad/path/" ^ b64url_encode bytes;
    opaque = Some bytes }

let is_opaque uri = uri.opaque <> None
let encoded_path uri = uri.encoded_path
let decoded_path_bytes uri = percent_decode uri.encoded_path

let path_uri_to_string uri =
  match uri.host with
  | Some host -> "file://" ^ host ^ uri.encoded_path
  | None -> "file://" ^ uri.encoded_path

(* infer_path_convention: opaque bytes first, then UNC host, then a
   drive-letter first non-empty segment, else Posix. Never None for
   a validated file URI except opaque bytes that match neither
   grammar. *)
let infer_opaque_path_convention bytes =
  if String.length bytes > 0 && bytes.[0] = '/' then Some L.Posix
  else if
    String.length bytes >= 3
    && is_windows_drive_uri_segment (String.sub bytes 0 2)
    && (bytes.[2] = '\\' || bytes.[2] = '/')
  then Some L.Windows
  else if starts_with bytes "\\\\" then Some L.Windows
  else None

let infer_path_convention uri =
  match uri.opaque with
  | Some bytes -> infer_opaque_path_convention bytes
  | None ->
      if uri.host <> None then Some L.Windows
      else
        let segments = path_segments L.Posix uri.encoded_path in
        match List.find_opt (fun s -> s <> "") segments with
        | Some seg when is_windows_drive_uri_segment (percent_decode seg) ->
            Some L.Windows
        | _ -> Some L.Posix

(* Native-path convention inference (Fs_path / executor paths):
   absolute POSIX is Posix; drive-letter and UNC are Windows;
   relative or drive-relative spellings are ambiguous (None). This
   completes the Posix/drive-letter subset in Codex_sandbox_launch. *)
let infer_native_path_convention path =
  if starts_with path "\\\\" then Some L.Windows
  else if
    String.length path >= 3
    && is_windows_drive_uri_segment (String.sub path 0 2)
    && (path.[2] = '\\' || path.[2] = '/')
  then Some L.Windows
  else if String.length path > 0 && path.[0] = '/' then Some L.Posix
  else None

(* PathUri::parse validation: file scheme only, no credentials,
   port, query or fragment, no ./.. segments, NUL only in the
   opaque bad-path form. *)
let parse_path_uri text =
  let scheme_end =
    let rec find i =
      if i >= String.length text then None
      else if text.[i] = ':' then Some i
      else find (i + 1)
    in
    find 0
  in
  match scheme_end with
  | None -> Error (Invalid_uri "relative URL without a base")
  | Some i ->
      let scheme = String.lowercase_ascii (String.sub text 0 i) in
      if scheme <> file_scheme then Error (Unsupported_scheme scheme)
      else
        let rest = String.sub text (i + 1) (String.length text - i - 1) in
        if String.contains rest '?' then Error Query_not_allowed
        else if String.contains rest '#' then Error Fragment_not_allowed
        else if not (starts_with rest "//") then
          Error (Invalid_file_uri_path text)
        else
          let after = String.sub rest 2 (String.length rest - 2) in
          let host, path =
            match String.index_opt after '/' with
            | Some j ->
                ( String.sub after 0 j,
                  String.sub after j (String.length after - j) )
            | None -> (after, "/")
          in
          if String.contains host '@' then Error Credentials_not_allowed
          else if String.contains host ':' then Error Port_not_allowed
          else
            let segments = path_segments L.Posix path in
            if List.exists (fun s -> s = "." || s = "..") segments then
              Error (Invalid_file_uri_path text)
            else
              let opaque =
                if starts_with text bad_path_uri_prefix then
                  b64url_decode
                    (String.sub text
                       (String.length bad_path_uri_prefix)
                       (String.length text
                       - String.length bad_path_uri_prefix))
                else None
              in
              if
                opaque = None
                && String.contains (percent_decode path) '\000'
              then Error (Invalid_file_uri_path text)
              else
                Ok
                  { host = (if host = "" then None else Some host);
                    encoded_path = path;
                    opaque }

let uri_segments uri =
  path_segments L.Posix uri.encoded_path
  |> List.filter (fun s -> s <> "")
  |> List.map percent_decode

let basename uri =
  if is_opaque uri then None
  else
    match List.rev (uri_segments uri) with
    | [] -> None
    | last :: _ -> Some last

let lexical_depth uri =
  if is_opaque uri then None else Some (List.length (uri_segments uri))

(* parent: Windows drive/UNC root keeps its anchor segment. *)
let parent uri =
  if is_opaque uri then None
  else
    match infer_path_convention uri with
    | None -> None
    | Some convention ->
        let anchor = if convention = L.Windows then 1 else 0 in
        let segments = uri_segments uri in
        if List.length segments <= anchor then None
        else
          let kept =
            List.rev (List.tl (List.rev segments))
          in
          Some
            { uri with
              encoded_path =
                "/" ^ String.concat "/" kept
                ^ (if kept = [] then "" else "/") }

let rec ancestors uri =
  uri :: (match parent uri with None -> [] | Some p -> ancestors p)

(* Identity: Windows paths compare decoded ASCII-case-folded with
   equal host; POSIX paths compare the URI spelling. *)
let path_uri_equal a b =
  if a.host = b.host && a.encoded_path = b.encoded_path && a.opaque = b.opaque
  then true
  else
    match (infer_path_convention a, infer_path_convention b) with
    | Some L.Windows, Some L.Windows
      when (not (is_opaque a)) && not (is_opaque b) ->
        a.host = b.host
        && String.lowercase_ascii (decoded_path_bytes a)
           = String.lowercase_ascii (decoded_path_bytes b)
    | _ -> false

let segment_equal convention a b =
  match convention with
  | L.Windows -> String.lowercase_ascii a = String.lowercase_ascii b
  | L.Posix -> a = b

let starts_with_uri uri base =
  if path_uri_equal uri base then true
  else if is_opaque uri || is_opaque base then false
  else if uri.host <> base.host then false
  else
    match (infer_path_convention uri, infer_path_convention base) with
    | Some c, Some c' when c = c' ->
        let segs = uri_segments uri and base_segs = uri_segments base in
        let rec prefix = function
          | [], _ -> true
          | _ :: _, [] -> false
          | b :: bs, s :: ss -> segment_equal c b s && prefix (bs, ss)
        in
        prefix (base_segs, segs)
    | _ -> false

let overlaps a b =
  if path_uri_equal a b then Some true
  else
    match (lexical_depth a, lexical_depth b) with
    | Some _, Some _ -> Some (starts_with_uri a b || starts_with_uri b a)
    | _ -> None

let relative_path_from uri base =
  if path_uri_equal uri base then Some ""
  else if
    is_opaque uri || is_opaque base || uri.host <> base.host
    || infer_path_convention uri <> infer_path_convention base
  then None
  else
    match infer_path_convention uri with
    | None -> None
    | Some convention ->
        let segs = uri_segments uri and base_segs = uri_segments base in
        let rec strip = function
          | [], rest -> Some rest
          | _ :: _, [] -> None
          | b :: bs, s :: ss ->
              if segment_equal convention b s then strip (bs, ss) else None
        in
        (match strip (base_segs, segs) with
         | None -> None
         | Some rest ->
             let sep = match convention with L.Posix -> "/" | L.Windows -> "\\" in
             Some (String.concat sep rest))

(* join: empty is identity; absolute native path replaces; drive-
   relative same-drive strips the drive; .. cannot escape the
   anchor; NUL and opaque bases are errors with upstream wording. *)
let join uri path =
  if String.contains path '\000' then
    Error (Invalid_file_uri_path path)
  else if path = "" then Ok uri
  else
    match infer_path_convention uri with
    | None -> Error (Invalid_file_uri_path (path_uri_to_string uri))
    | Some convention -> (
        match infer_native_path_convention path with
        | Some c when c = convention ->
            (* absolute native path, already resolved *)
            let encoded =
              match convention with
              | L.Posix -> path
              | L.Windows ->
                  "/" ^ String.map (fun ch -> if ch = '\\' then '/' else ch) path
            in
            Ok { host = uri.host; encoded_path = encoded; opaque = None }
        | _ ->
            if is_opaque uri then
              Error (Invalid_file_uri_path (path_uri_to_string uri))
            else
              let rel_segments =
                path_segments convention path
                |> List.filter (fun s -> s <> "" && s <> ".")
              in
              let base_segments = uri_segments uri in
              let anchor = if convention = L.Windows then 1 else 0 in
              let rec apply segs = function
                | [] -> segs
                | ".." :: rest ->
                    if List.length segs > anchor then
                      apply (List.rev (List.tl (List.rev segs))) rest
                    else apply segs rest
                | seg :: rest -> apply (segs @ [ seg ]) rest
              in
              let joined = apply base_segments rel_segments in
              Ok
                { uri with
                  encoded_path = "/" ^ String.concat "/" joined })

let join_descendant uri path =
  match join uri path with
  | Error e -> Error e
  | Ok descendant ->
      let windows = infer_path_convention uri = Some L.Windows in
      if
        (String.length path > 0 && path.[0] = '/')
        || (windows
            && ((String.length path > 0 && path.[0] = '\\')
               || List.exists
                    (fun s -> String.contains s ':')
                    (path_segments L.Windows path)))
        || not (starts_with_uri descendant uri)
      then Error (Join_path_must_be_descendant path)
      else Ok descendant

(* to_abs_path gate: convention must be native (Posix here). *)
let to_abs_path uri =
  if infer_path_convention uri <> Some native_path_convention then
    Error (Invalid_file_uri_path (path_uri_to_string uri))
  else
    match uri.opaque with
    | Some bytes -> Ok bytes
    | None -> Ok (decoded_path_bytes uri)

(* ---- PermissionProfile typed form (protocol models.rs) ---- *)

let built_in_permission_profile_read_only = ":read-only"
let built_in_permission_profile_workspace = ":workspace"
let built_in_permission_profile_danger_full_access = ":danger-full-access"

type network_sandbox_policy = Network_restricted | Network_enabled

let network_is_enabled = function
  | Network_enabled -> true
  | Network_restricted -> false

type managed_file_system_permissions =
  | Managed_restricted of {
      entries : L.fs_entry list;
      glob_scan_max_depth : int option; (* NonZeroUsize *)
    }
  | Managed_unrestricted

type permission_profile =
  | Managed of {
      file_system : managed_file_system_permissions;
      network : network_sandbox_policy;
    }
  | Disabled
  | External of { network : network_sandbox_policy }

type sandbox_enforcement = Enforcement_managed | Enforcement_disabled
  | Enforcement_external

type active_permission_profile = { id : string; extends : string option }

let active_permission_profile_new id = { id; extends = None }
let active_permission_profile_read_only =
  active_permission_profile_new built_in_permission_profile_read_only

let permission_profile_default =
  Managed
    { file_system =
        Managed_restricted { entries = []; glob_scan_max_depth = None };
      network = Network_restricted }

let enforcement = function
  | Managed _ -> Enforcement_managed
  | Disabled -> Enforcement_disabled
  | External _ -> Enforcement_external

let network_sandbox_policy_of = function
  | Managed { network; _ } | External { network } -> network
  | Disabled -> Network_enabled

(* FileSystemSandboxPolicy projection kinds. *)
type file_system_sandbox_kind =
  | Fs_restricted
  | Fs_unrestricted
  | Fs_external_sandbox

type file_system_sandbox_policy = {
  kind : file_system_sandbox_kind;
  entries : L.fs_entry list;
  glob_scan_max_depth : int option;
}

let fs_policy_unrestricted =
  { kind = Fs_unrestricted; entries = []; glob_scan_max_depth = None }

let fs_policy_external =
  { kind = Fs_external_sandbox; entries = []; glob_scan_max_depth = None }

let managed_to_sandbox_policy = function
  | Managed_restricted { entries; glob_scan_max_depth } ->
      { kind = Fs_restricted; entries; glob_scan_max_depth }
  | Managed_unrestricted -> fs_policy_unrestricted

let file_system_sandbox_policy_of = function
  | Managed { file_system; _ } -> managed_to_sandbox_policy file_system
  | Disabled -> fs_policy_unrestricted
  | External _ -> fs_policy_external

let managed_from_sandbox_policy policy =
  match policy.kind with
  | Fs_restricted ->
      Managed_restricted
        { entries = policy.entries;
          glob_scan_max_depth =
            (match policy.glob_scan_max_depth with
             | Some d when d > 0 -> Some d
             | _ -> None) }
  | Fs_unrestricted -> Managed_unrestricted
  | Fs_external_sandbox ->
      invalid_arg
        "external filesystem policies are represented by \
         PermissionProfile::External"

let from_runtime_permissions_with_enforcement enforcement_kind policy network =
  match policy.kind with
  | Fs_external_sandbox -> External { network }
  | Fs_unrestricted when enforcement_kind = Enforcement_disabled -> Disabled
  | Fs_restricted | Fs_unrestricted ->
      Managed
        { file_system = managed_from_sandbox_policy policy; network }

let from_runtime_permissions policy network =
  let kind =
    match policy.kind with
    | Fs_restricted | Fs_unrestricted -> Enforcement_managed
    | Fs_external_sandbox -> Enforcement_external
  in
  from_runtime_permissions_with_enforcement kind policy network

let to_runtime_permissions profile =
  (file_system_sandbox_policy_of profile, network_sandbox_policy_of profile)

(* read_only / workspace_write constructors over symbolic entries:
   :root read for read-only; :workspace_roots write + protected
   metadata handled by the entry algebra in Codex_sandbox_launch. *)
let entry path access : L.fs_entry = { L.path; L.access }

let read_only_profile =
  Managed
    { file_system =
        Managed_restricted
          { entries = [ entry (L.Fs_special L.Root) I.Read ];
            glob_scan_max_depth = None };
      network = Network_restricted }

let workspace_write_entries ~writable_roots ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  let roots =
    entry (L.Fs_special (L.Project_roots None)) I.Write
    :: List.map (fun root -> entry (L.Fs_path root) I.Write) writable_roots
  in
  let tmp =
    (if exclude_tmpdir_env_var then []
     else [ entry (L.Fs_special L.Tmpdir) I.Write ])
    @ if exclude_slash_tmp then []
      else [ entry (L.Fs_special L.Slash_tmp) I.Write ]
  in
  entry (L.Fs_special L.Root) I.Read :: (roots @ tmp)

let workspace_write_with ~writable_roots ~network ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  Managed
    { file_system =
        Managed_restricted
          { entries =
              workspace_write_entries ~writable_roots
                ~exclude_tmpdir_env_var ~exclude_slash_tmp;
            glob_scan_max_depth = None };
      network }

let workspace_write =
  workspace_write_with ~writable_roots:[] ~network:Network_restricted
    ~exclude_tmpdir_env_var:false ~exclude_slash_tmp:false

(* intersect_with_read_only: write/read entries clamp to read, deny
   stays; unrestricted becomes read-only; external is None. *)
let intersect_with_read_only profile =
  let policy = file_system_sandbox_policy_of profile in
  match policy.kind with
  | Fs_external_sandbox -> None
  | Fs_unrestricted -> Some read_only_profile
  | Fs_restricted ->
      let entries =
        List.map
          (fun (e : L.fs_entry) ->
            { e with
              L.access =
                (match e.L.access with
                 | I.Read | I.Write -> I.Read
                 | I.Deny -> I.Deny) })
          policy.entries
      in
      Some
        (from_runtime_permissions
           { policy with entries } Network_restricted)

let has_inherited_metadata profile =
  match profile with
  | Managed { file_system = Managed_restricted { entries; _ }; _ } ->
      List.exists
        (fun (e : L.fs_entry) ->
          match e.L.path with
          | L.Fs_special (L.Inherited_metadata _) -> true
          | _ -> false)
        entries
  | _ -> false

let has_workspace_root_rules profile =
  match profile with
  | Managed { file_system = Managed_restricted { entries; _ }; _ } ->
      List.exists
        (fun (e : L.fs_entry) ->
          match e.L.path with
          | L.Fs_special (L.Project_roots _) -> true
          | _ -> false)
        entries
  | _ -> false

(* materialize_project_roots: symbolic :workspace_roots entries are
   replaced by each concrete root (subpath appended); Disabled and
   External pass through. *)
let materialize_project_roots profile workspace_roots =
  match profile with
  | Disabled | External _ -> profile
  | Managed { file_system; network } ->
      let policy = managed_to_sandbox_policy file_system in
      let expand (e : L.fs_entry) =
        match e.L.path with
        | L.Fs_special (L.Project_roots subpath) ->
            List.map
              (fun root ->
                entry
                  (L.Fs_path
                     (match subpath with
                      | None -> root
                      | Some sub -> root ^ "/" ^ sub))
                  e.L.access)
              workspace_roots
        | _ -> [ e ]
      in
      Managed
        { file_system =
            managed_from_sandbox_policy
              { policy with entries = List.concat_map expand policy.entries };
          network }

(* Legacy label: danger-full-access / external-sandbox /
   workspace-write / read-only diagnostic spelling. *)
let legacy_sandbox_policy_label profile ~has_full_disk_write ~has_write_intent =
  match profile with
  | Disabled -> "danger-full-access"
  | External _ -> "external-sandbox"
  | Managed { network; _ } ->
      if has_full_disk_write then
        if network_is_enabled network then "danger-full-access"
        else "external-sandbox"
      else if has_write_intent then "workspace-write"
      else "read-only"

let legacy_template_error =
  "permission profile cannot be represented by a legacy sandbox template"

(* ---- serde shapes: tagged (current) + legacy (pre-tagged) ---- *)

let access_to_string = function
  | I.Deny -> "deny"
  | I.Read -> "read"
  | I.Write -> "write"

let access_of_string = function
  | "deny" -> Some I.Deny
  | "read" -> Some I.Read
  | "write" -> Some I.Write
  | _ -> None

let special_to_string = function
  | L.Root -> ":root"
  | L.Project_roots None -> ":workspace_roots"
  | L.Project_roots (Some sub) -> ":workspace_roots/" ^ sub
  | L.Tmpdir -> ":tmpdir"
  | L.Slash_tmp -> ":slash_tmp"
  | L.Minimal -> ":minimal"
  | L.Inherited_metadata src -> ":inherited_metadata/" ^ src
  | L.Unknown_special s -> s

(* FileSystemSpecialPath serde (permissions.rs): internally
   tagged by "kind", snake_case; subpath/source/path fields
   only where the variant carries them.  Unit-test round 15:
   the previous body emitted the config token string
   (":root") as the value, which upstream deserialize
   rejects. *)
let special_to_json = function
  | L.Root -> J.JObject [ ("kind", J.JString "root") ]
  | L.Minimal -> J.JObject [ ("kind", J.JString "minimal") ]
  | L.Project_roots subpath ->
      J.JObject
        ([ ("kind", J.JString "project_roots") ]
        @
        match subpath with
        | Some sub -> [ ("subpath", J.JString sub) ]
        | None -> [])
  | L.Tmpdir -> J.JObject [ ("kind", J.JString "tmpdir") ]
  | L.Slash_tmp -> J.JObject [ ("kind", J.JString "slash_tmp") ]
  | L.Inherited_metadata source ->
      J.JObject
        [ ("kind", J.JString "inherited_metadata");
          ("source", J.JString source) ]
  | L.Unknown_special path ->
      J.JObject
        [ ("kind", J.JString "unknown"); ("path", J.JString path) ]

let entry_to_json (e : L.fs_entry) : J.json =
  let path =
    match e.L.path with
    | L.Fs_path p ->
        J.JObject [ ("type", J.JString "path"); ("path", J.JString p) ]
    | L.Fs_glob p ->
        J.JObject
          [ ("type", J.JString "glob_pattern"); ("pattern", J.JString p) ]
    | L.Fs_special s ->
        J.JObject
          [ ("type", J.JString "special"); ("value", special_to_json s) ]
  in
  J.JObject
    [ ("path", path); ("access", J.JString (access_to_string e.L.access)) ]

let network_to_json network =
  J.JString (if network_is_enabled network then "enabled" else "restricted")

let permission_profile_to_json = function
  | Managed { file_system; network } ->
      let fs =
        match file_system with
        | Managed_unrestricted ->
            J.JObject [ ("type", J.JString "unrestricted") ]
        | Managed_restricted { entries; glob_scan_max_depth } ->
            J.JObject
              ([ ("type", J.JString "restricted");
                 ("entries", J.JArray (List.map entry_to_json entries)) ]
              @
              match glob_scan_max_depth with
              | Some d ->
                  [ ("glob_scan_max_depth", J.JNumber (string_of_int d)) ]
              | None -> [])
      in
      J.JObject
        [ ("type", J.JString "managed");
          ("file_system", fs);
          ("network", network_to_json network) ]
  | Disabled -> J.JObject [ ("type", J.JString "disabled") ]
  | External { network } ->
      J.JObject
        [ ("type", J.JString "external");
          ("network", network_to_json network) ]

let json_field obj key =
  match obj with
  | J.JObject fields -> List.assoc_opt key fields
  | _ -> None

let network_of_json = function
  | Some (J.JString "enabled") -> Some Network_enabled
  | Some (J.JString "restricted") -> Some Network_restricted
  | _ -> None

let special_of_string s =
  match s with
  | ":root" -> L.Root
  | ":workspace_roots" -> L.Project_roots None
  | ":tmpdir" -> L.Tmpdir
  | ":slash_tmp" -> L.Slash_tmp
  | ":minimal" -> L.Minimal
  | _ ->
      if starts_with s ":workspace_roots/" then
        L.Project_roots
          (Some (String.sub s 17 (String.length s - 17)))
      else if starts_with s ":inherited_metadata/" then
        L.Inherited_metadata (String.sub s 20 (String.length s - 20))
      else L.Unknown_special s

let entry_of_json json =
  match (json_field json "path", json_field json "access") with
  | Some path, Some (J.JString access) -> (
      match access_of_string access with
      | None -> None
      | Some access -> (
          match
            ( json_field path "type",
              json_field path "path",
              json_field path "pattern",
              json_field path "value" )
          with
          | Some (J.JString "path"), Some (J.JString p), _, _ ->
              Some (entry (L.Fs_path p) access)
          | Some (J.JString "glob_pattern"), _, Some (J.JString p), _ ->
              Some (entry (L.Fs_glob p) access)
          | Some (J.JString "special"), _, _, Some (J.JString v) ->
              (* occx-persisted legacy token spelling. *)
              Some (entry (L.Fs_special (special_of_string v)) access)
          | Some (J.JString "special"), _, _, Some (J.JObject _ as value) -> (
              match json_field value "kind" with
              | Some (J.JString "root") ->
                  Some (entry (L.Fs_special L.Root) access)
              | Some (J.JString "minimal") ->
                  Some (entry (L.Fs_special L.Minimal) access)
              | Some (J.JString "project_roots") ->
                  let subpath =
                    match json_field value "subpath" with
                    | Some (J.JString sub) -> Some sub
                    | _ -> None
                  in
                  Some
                    (entry (L.Fs_special (L.Project_roots subpath)) access)
              | Some (J.JString "tmpdir") ->
                  Some (entry (L.Fs_special L.Tmpdir) access)
              | Some (J.JString "slash_tmp") ->
                  Some (entry (L.Fs_special L.Slash_tmp) access)
              | Some (J.JString "inherited_metadata") -> (
                  match json_field value "source" with
                  | Some (J.JString source) ->
                      Some
                        (entry
                           (L.Fs_special (L.Inherited_metadata source))
                           access)
                  | _ -> None)
              | Some (J.JString "unknown") -> (
                  match json_field value "path" with
                  | Some (J.JString path) ->
                      Some
                        (entry (L.Fs_special (L.Unknown_special path))
                           access)
                  | _ -> None)
              | _ -> None)
          | _ -> None))
  | _ -> None

let entries_of_json = function
  | Some (J.JArray items) ->
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | item :: rest -> (
            match entry_of_json item with
            | Some e -> go (e :: acc) rest
            | None -> None)
      in
      go [] items
  | _ -> None

let glob_depth_of_json obj =
  match json_field obj "glob_scan_max_depth" with
  | Some (J.JNumber n) -> (
      match int_of_string_opt n with Some d when d > 0 -> Some d | _ -> None)
  | _ -> None

(* Deserialize: tagged shape first, then the pre-tagged legacy shape
   {network:{enabled}, file_system:{entries, glob_scan_max_depth}}
   with deny_unknown_fields; legacy defaults to restricted-empty +
   restricted network. *)
let permission_profile_of_json json =
  match json_field json "type" with
  | Some (J.JString "disabled") -> Some Disabled
  | Some (J.JString "external") -> (
      match network_of_json (json_field json "network") with
      | Some network -> Some (External { network })
      | None -> None)
  | Some (J.JString "managed") -> (
      match
        (json_field json "file_system", network_of_json (json_field json "network"))
      with
      | Some fs, Some network -> (
          match json_field fs "type" with
          | Some (J.JString "unrestricted") ->
              Some (Managed { file_system = Managed_unrestricted; network })
          | Some (J.JString "restricted") -> (
              match entries_of_json (json_field fs "entries") with
              | Some entries ->
                  Some
                    (Managed
                       { file_system =
                           Managed_restricted
                             { entries;
                               glob_scan_max_depth = glob_depth_of_json fs };
                         network })
              | None -> None)
          | _ -> None)
      | _ -> None)
  | Some _ -> None
  | None -> (
      (* legacy untagged *)
      match json with
      | J.JObject fields
        when List.for_all
               (fun (k, _) -> k = "network" || k = "file_system")
               fields ->
          let network =
            match json_field json "network" with
            | Some net -> (
                match json_field net "enabled" with
                | Some (J.JBool true) -> Network_enabled
                | _ -> Network_restricted)
            | None -> Network_restricted
          in
          let file_system =
            match json_field json "file_system" with
            | None ->
                Managed_restricted { entries = []; glob_scan_max_depth = None }
            | Some fs -> (
                match entries_of_json (json_field fs "entries") with
                | Some entries ->
                    Managed_restricted
                      { entries; glob_scan_max_depth = glob_depth_of_json fs }
                | None ->
                    Managed_restricted
                      { entries = []; glob_scan_max_depth = None })
          in
          Some (Managed { file_system; network })
      | _ -> None)
