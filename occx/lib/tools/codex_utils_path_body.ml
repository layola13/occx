(* Utils path bodies, round 18 (tools side).
   Semantic transcription of upstream codex-rs
   utils/absolute-path (lib + absolutize +
   system_aliases), utils/path-uri (lib +
   api_path_string + platform/windows/registered/
   environment/config/native_path_bytes shapes),
   utils/path-utils (lib + env + regular_file +
   system_commands + windows_private plans) and
   utils/home-dir.  Nothing here touches the real
   filesystem except through injected probes: the
   integrator/session lines own canonicalize/stat/
   read_link effects; this module carries the lexical
   rules, validation order, error wording and state
   machines those effects must follow.

   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_json reused unchanged for serde
   shapes; ococ lib/file_access + location shapes
   were semantic reference only (opencode path
   handling not carried). *)

(* ---------- shared lexical helpers ---------- *)

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

let strip_prefix s prefix =
  if starts_with s prefix then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let split_on c s =
  let rec go i acc start =
    if i = String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (String.sub s start (i - start) :: acc) (i + 1)
    else go (i + 1) acc start
  in
  go 0 [] 0

let is_ascii_alpha c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let is_ascii_digit c = c >= '0' && c <= '9'

let ascii_lower s =
  String.map
    (fun c ->
      if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32)
      else c)
    s

let ascii_upper s =
  String.map
    (fun c ->
      if c >= 'a' && c <= 'z' then Char.chr (Char.code c - 32)
      else c)
    s

let trim_start_matches s c =
  let i = ref 0 in
  while !i < String.length s && s.[!i] = c do
    incr i
  done;
  String.sub s !i (String.length s - !i)

type io_error_kind =
  | Not_found
  | Invalid_input
  | Invalid_data
  | Permission_denied
  | Already_exists
  | Other_kind

let io_error_kind_name = function
  | Not_found -> "NotFound"
  | Invalid_input -> "InvalidInput"
  | Invalid_data -> "InvalidData"
  | Permission_denied -> "PermissionDenied"
  | Already_exists -> "AlreadyExists"
  | Other_kind -> "Other"

type io_error = { kind : io_error_kind; message : string }

let io_err kind message = Error { kind; message }

(* Rust Path display / Debug quoting for the wording
   below: Debug wraps in double quotes and escapes
   quote, backslash and control characters. *)
let debug_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* ---------- utils/absolute-path ---------- *)

(* absolutize: lexical normalization.  "." components
   drop, ".." pops a normal component, ".." at the
   root of an absolute path is dropped, ".." that
   would escape a relative base is retained.  A
   trailing separator is not preserved except at the
   root itself.  Windows drive/UNC roots keep their
   prefix component. *)
type path_root =
  | Posix_root
  | Windows_drive of char (* uppercase letter *)
  | Windows_unc of string * string (* server, share *)
  | Relative_root

let classify_root s =
  if starts_with s "\\\\" then
    match split_on '\\' (String.sub s 2 (String.length s - 2)) with
    | server :: share :: _ when server <> "" && share <> "" ->
        (Windows_unc (server, share), server ^ "\\" ^ share)
    | _ -> (Relative_root, "")
  else if
    String.length s >= 3
    && is_ascii_alpha s.[0]
    && s.[1] = ':'
    && (s.[2] = '\\' || s.[2] = '/')
  then (Windows_drive (Char.uppercase_ascii s.[0]), String.sub s 0 2)
  else if starts_with s "/" then (Posix_root, "")
  else (Relative_root, "")

let is_absolute_lexical s =
  match fst (classify_root s) with
  | Posix_root | Windows_drive _ | Windows_unc _ -> true
  | Relative_root -> false

let path_components s =
  let sep = if String.contains s '\\' then '\\' else '/' in
  split_on sep s |> List.filter (fun c -> c <> "")

let normalize_components ~absolute comps =
  let rec go acc = function
    | [] -> List.rev acc
    | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with
        | ".." :: _ -> go (".." :: acc) rest
        | _ :: tail -> go tail rest
        | [] -> if absolute then go [] rest else go [ ".." ] rest)
    | c :: rest -> go (c :: acc) rest
  in
  go [] comps

let render_normalized root comps =
  match root with
  | Posix_root -> "/" ^ String.concat "/" comps
  | Windows_drive d ->
      Printf.sprintf "%c:\\%s" d (String.concat "\\" comps)
  | Windows_unc (server, share) ->
      "\\\\" ^ server ^ "\\" ^ share
      ^ if comps = [] then "" else "\\" ^ String.concat "\\" comps
  | Relative_root ->
      if comps = [] then "." else String.concat "/" comps

let absolutize_from path base =
  let root, _ = classify_root path in
  match root with
  | Relative_root ->
      let broot, _ = classify_root base in
      let bcomps =
        match broot with
        | Windows_unc (server, share) ->
            let all = path_components base in
            (* drop server/share from component walk *)
            (match all with
             | _ :: _ :: rest -> rest
             | _ -> [])
            |> fun cs ->
            ignore (server, share);
            cs
        | Windows_drive _ ->
            (match path_components base with
             | _ :: rest -> rest
             | [] -> [])
        | _ -> path_components base
      in
      let absolute = broot <> Relative_root in
      render_normalized broot
        (normalize_components ~absolute (bcomps @ path_components path))
  | _ ->
      let comps =
        match root with
        | Windows_unc _ -> (
            match path_components path with
            | _ :: _ :: rest -> rest
            | _ -> [])
        | Windows_drive _ -> (
            match path_components path with
            | _ :: rest -> rest
            | [] -> [])
        | _ -> path_components path
      in
      render_normalized root (normalize_components ~absolute:true comps)

(* absolutize (no base): relative paths resolve
   against the process cwd, injected here. *)
let absolutize ~cwd path =
  if is_absolute_lexical path then Ok (absolutize_from path "/")
  else if cwd = "" then
    io_err Other_kind "failed to determine current directory"
  else Ok (absolutize_from path cwd)

(* normalize_windows_device_path: verbatim prefix
   rules, applied on any host. *)
let is_windows_drive_absolute_path s =
  String.length s >= 3
  && is_ascii_alpha s.[0]
  && s.[1] = ':'
  && (s.[2] = '\\' || s.[2] = '/')

let normalize_windows_device_path path =
  match strip_prefix path "\\\\?\\UNC\\" with
  | Some unc -> Some ("\\\\" ^ unc)
  | None -> (
      match strip_prefix path "\\\\.\\UNC\\" with
      | Some unc -> Some ("\\\\" ^ unc)
      | None -> (
          match strip_prefix path "\\\\?\\" with
          | Some rest when is_windows_drive_absolute_path rest ->
              Some rest
          | _ -> (
              match strip_prefix path "\\\\.\\" with
              | Some rest when is_windows_drive_absolute_path rest ->
                  Some rest
              | _ -> None)))

let normalize_path_for_platform ~windows path =
  if windows then
    match normalize_windows_device_path path with
    | Some n -> n
    | None -> path
  else path

(* AbsolutePathBufGuard: thread-local base + home
   override.  Modelled as explicit state so the
   integrator can thread it; drop clears the base
   unconditionally (nested guards do not restore the
   previous base upstream -- only the home override
   restores), which is preserved here. *)
type guard_state = {
  mutable base : string option;
  mutable home_override : string option;
}

let new_guard_state () = { base = None; home_override = None }

let guard_new st base_path = st.base <- Some base_path

let guard_drop st = st.base <- None

let guard_home_directory st ~dirs_home =
  match st.home_override with
  | Some h -> Some h
  | None -> dirs_home

let guard_with_home_directory st home f =
  let previous = st.home_override in
  st.home_override <- Some home;
  let result =
    try f ()
    with exn ->
      st.home_override <- previous;
      raise exn
  in
  st.home_override <- previous;
  result

(* deserialization_base: checked before home
   expansion or namespace normalization; does not
   look up cwd. *)
let deserialization_base st path =
  match st.base with
  | None when not (is_absolute_lexical path) ->
      Error "AbsolutePathBuf deserialized without a base path"
  | base -> Ok base

(* maybe_expand_home_directory: "~" alone and "~/..."
   (plus "~\\..." on windows) expand; "~user" does
   not.  Repeated separators after the prefix are
   trimmed before joining. *)
let maybe_expand_home_directory ~windows ~home path =
  match strip_prefix path "~" with
  | None -> path
  | Some rest -> (
      match home with
      | None -> path
      | Some home ->
          if rest = "" then home
          else
            match strip_prefix rest "/" with
            | Some r ->
                absolutize_from (trim_start_matches r '/') home
            | None ->
                if windows then
                  match strip_prefix rest "\\" with
                  | Some r ->
                      absolutize_from (trim_start_matches r '\\') home
                  | None -> path
                else path)

type absolute_path = string

let resolve_path_against_base ~windows ~home path base =
  let expanded = maybe_expand_home_directory ~windows ~home path in
  let expanded = normalize_path_for_platform ~windows expanded in
  let base = normalize_path_for_platform ~windows base in
  absolutize_from expanded base

let from_absolute_path ~windows ~home ~cwd path =
  let expanded = maybe_expand_home_directory ~windows ~home path in
  let expanded = normalize_path_for_platform ~windows expanded in
  absolutize ~cwd expanded

let from_absolute_path_checked ~windows ~home path =
  let expanded = maybe_expand_home_directory ~windows ~home path in
  let expanded = normalize_path_for_platform ~windows expanded in
  if not (is_absolute_lexical expanded) then
    io_err Invalid_input
      (Printf.sprintf "path is not absolute: %s" path)
  else Ok (absolutize_from expanded "/")

let relative_to_current_dir ~windows ~home ~cwd path =
  if is_absolute_lexical path then
    from_absolute_path ~windows ~home ~cwd path
  else Ok (resolve_path_against_base ~windows ~home path cwd)

let absolute_join ~windows ~home self path =
  resolve_path_against_base ~windows ~home path self

(* join_literal: no home expansion of a literal "~". *)
let absolute_join_literal self suffix = absolutize_from suffix self

let absolute_parent p =
  let root, _ = classify_root p in
  let comps =
    match root with
    | Windows_unc _ -> (
        match path_components p with
        | _ :: _ :: rest -> rest
        | _ -> [])
    | Windows_drive _ -> (
        match path_components p with _ :: rest -> rest | [] -> [])
    | _ -> path_components p
  in
  match List.rev comps with
  | [] -> None
  | _ :: rev_rest -> Some (render_normalized root (List.rev rev_rest))

let absolute_ancestors p =
  let rec go acc cur =
    match absolute_parent cur with
    | None -> List.rev (cur :: acc)
    | Some parent -> go (cur :: acc) parent
  in
  go [] p

let absolute_file_name p =
  match List.rev (path_components p) with
  | [] -> None
  | name :: _ -> Some name

(* canonicalize_preserving_symlinks decision over
   injected probe results.  should_preserve: some
   ancestor (including self) is a symlink whose
   grandparent exists -- top-level system aliases
   such as /var -> /private/var do not count, so
   they stay canonicalized. *)
let should_preserve_logical_path ~is_symlink logical =
  List.exists
    (fun ancestor ->
      is_symlink ancestor
      &&
      match absolute_parent ancestor with
      | Some parent -> absolute_parent parent <> None
      | None -> false)
    (absolute_ancestors logical)

let canonicalize_preserving_symlinks_decision ~logical
    ~preserve ~canonical =
  match canonical with
  | Ok c when preserve && c <> logical -> Ok logical
  | Ok c -> Ok c
  | Error _ -> Ok logical

let canonicalize_existing_preserving_symlinks_decision ~logical
    ~preserve ~canonical =
  match canonical with
  | Ok c when preserve && c <> logical -> Ok logical
  | Ok c -> Ok c
  | Error e -> Error e

(* system_aliases: macOS top-level aliases that
   canonicalization rewrites and callers expect
   stable. *)
let system_aliases =
  [
    ("/var", "/private/var");
    ("/tmp", "/private/tmp");
    ("/etc", "/private/etc");
  ]

let apply_system_alias path =
  let rec go = function
    | [] -> path
    | (alias, target) :: rest ->
        if path = alias then target
        else if starts_with path (alias ^ "/") then
          target
          ^ String.sub path (String.length alias)
              (String.length path - String.length alias)
        else go rest
  in
  go system_aliases

(* test_support::test_path_buf *)
let test_path_buf ~windows unix_path =
  if windows then
    let comps =
      split_on '/' (trim_start_matches unix_path '/')
      |> List.filter (fun s -> s <> "")
    in
    "C:\\" ^ String.concat "\\" comps
  else unix_path

(* Deserialize: base present -> resolve against it;
   absent -> from_absolute_path (absolute only,
   enforced by deserialization_base first). *)
let deserialize_absolute st ~windows ~home ~cwd path =
  match deserialization_base st path with
  | Error msg -> io_err Other_kind msg
  | Ok (Some base) ->
      Ok (resolve_path_against_base ~windows ~home path base)
  | Ok None -> from_absolute_path ~windows ~home ~cwd path

(* ---------- utils/home-dir ---------- *)

(* find_codex_home_from_env over injected metadata /
   canonicalize / home probes.  Empty CODEX_HOME is
   filtered before this point (treated as unset). *)
let codex_home_env_filter = function
  | Some "" -> None
  | other -> other

type metadata_probe =
  | Meta_dir
  | Meta_file
  | Meta_error of io_error

let find_codex_home_from_env ~env ~metadata ~canonicalize
    ~dirs_home =
  match env with
  | Some value -> (
      match metadata value with
      | Meta_error { kind = Not_found; _ } ->
          io_err Not_found
            (Printf.sprintf
               "CODEX_HOME points to %s, but that path does not exist"
               (debug_quote value))
      | Meta_error { kind; message } ->
          io_err kind
            (Printf.sprintf "failed to read CODEX_HOME %s: %s"
               (debug_quote value) message)
      | Meta_file ->
          io_err Invalid_input
            (Printf.sprintf
               "CODEX_HOME points to %s, but that path is not a directory"
               (debug_quote value))
      | Meta_dir -> (
          match canonicalize value with
          | Error { kind; message } ->
              io_err kind
                (Printf.sprintf
                   "failed to canonicalize CODEX_HOME %s: %s"
                   (debug_quote value) message)
          | Ok canonical -> Ok canonical))
  | None -> (
      match dirs_home with
      | None -> io_err Not_found "Could not find home directory"
      | Some home -> Ok (absolutize_from ".codex" home))

(* ---------- utils/path-uri ---------- *)

let file_scheme = "file"
let bad_path_uri_prefix = "file:///%00/bad/path/"

type path_convention = Posix_convention | Windows_convention

let path_convention_name = function
  | Posix_convention -> "posix"
  | Windows_convention -> "windows"

type path_uri_parse_error =
  | Invalid_reference of string
  | Invalid_scheme of string
  | Missing_authority
  | Opaque_path
  | Url_parse of string

let path_uri_parse_error_message = function
  | Invalid_reference msg -> msg
  | Invalid_scheme scheme ->
      Printf.sprintf "unsupported path URI scheme: %s" scheme
  | Missing_authority -> "file URI is missing an authority"
  | Opaque_path -> "file URI has an opaque path"
  | Url_parse msg -> msg

(* Percent coding: unreserved + sub-delims kept,
   everything else %XX uppercase; decoding is
   bytewise and lossy only at render time. *)
let hex_digit n =
  if n < 10 then Char.chr (Char.code '0' + n)
  else Char.chr (Char.code 'A' + n - 10)

let percent_encode_segment seg =
  let buf = Buffer.create (String.length seg) in
  String.iter
    (fun c ->
      let keep =
        is_ascii_alpha c || is_ascii_digit c
        || List.mem c
             [ '-'; '.'; '_'; '~'; '!'; '$'; '&'; '\''; '('; ')';
               '*'; '+'; ','; ';'; '='; ':'; '@' ]
      in
      if keep then Buffer.add_char buf c
      else (
        Buffer.add_char buf '%';
        Buffer.add_char buf (hex_digit (Char.code c lsr 4));
        Buffer.add_char buf (hex_digit (Char.code c land 15))))
    seg;
  Buffer.contents buf

let hex_value c =
  if is_ascii_digit c then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then
    Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then
    Some (Char.code c - Char.code 'A' + 10)
  else None

let percent_decode s =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i >= String.length s then ()
    else if
      s.[i] = '%' && i + 2 < String.length s
      && hex_value s.[i + 1] <> None
      && hex_value s.[i + 2] <> None
    then (
      let hi = Option.get (hex_value s.[i + 1]) in
      let lo = Option.get (hex_value s.[i + 2]) in
      Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo));
      go (i + 3))
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

let malformed_percent_escape s =
  let rec go i =
    if i >= String.length s then false
    else if s.[i] = '%' then
      if
        i + 2 < String.length s
        && hex_value s.[i + 1] <> None
        && hex_value s.[i + 2] <> None
      then go (i + 3)
      else true
    else go (i + 1)
  in
  go 0

(* PathUri canonical form: "file://" + authority
   ("" or UNC server) + "/"-joined encoded segments.
   localhost authority is dropped; windows drive
   letters canonicalize to uppercase; drive pipe
   "C|" becomes "C:". *)
type path_uri = {
  authority : string option;
  segments : string list; (* percent-encoded *)
  trailing_slash : bool;
}

let is_windows_drive_uri_segment seg =
  String.length seg = 2
  && is_ascii_alpha seg.[0]
  && (seg.[1] = ':' || seg.[1] = '|')

let normalize_drive_segment seg =
  if is_windows_drive_uri_segment seg then
    Printf.sprintf "%c:" (Char.uppercase_ascii seg.[0])
  else seg

let path_uri_to_string uri =
  let auth = Option.value uri.authority ~default:"" in
  "file://" ^ auth ^ "/"
  ^ String.concat "/" uri.segments
  ^ if uri.trailing_slash && uri.segments <> [] then "/" else ""

let path_uri_parse s =
  match strip_prefix s "file:" with
  | None ->
      let scheme =
        match String.index_opt s ':' with
        | Some i -> String.sub s 0 i
        | None -> s
      in
      Error (Invalid_scheme scheme)
  | Some rest ->
      if starts_with rest "//" then
        let after = String.sub rest 2 (String.length rest - 2) in
        let authority, path =
          match String.index_opt after '/' with
          | Some i ->
              ( String.sub after 0 i,
                String.sub after i (String.length after - i) )
          | None -> (after, "")
        in
        if path = "" then Error Opaque_path
        else
          let authority =
            if authority = "" || ascii_lower authority = "localhost"
            then None
            else Some authority
          in
          let trailing = ends_with path "/" && path <> "/" in
          let segments =
            split_on '/' path
            |> List.filter (fun x -> x <> "")
            |> List.map normalize_drive_segment
          in
          Ok { authority; segments; trailing_slash = trailing }
      else if starts_with rest "/" then
        let trailing = ends_with rest "/" && rest <> "/" in
        let segments =
          split_on '/' rest
          |> List.filter (fun x -> x <> "")
          |> List.map normalize_drive_segment
        in
        Ok { authority = None; segments; trailing_slash = trailing }
      else Error Opaque_path

let path_uri_basename uri =
  match List.rev uri.segments with
  | [] -> None
  | last :: _ -> Some (percent_decode last)

let path_uri_parent uri =
  match List.rev uri.segments with
  | [] -> None
  | [ _ ] ->
      Some { uri with segments = []; trailing_slash = false }
  | _ :: rest ->
      Some
        {
          uri with
          segments = List.rev rest;
          trailing_slash = false;
        }

let path_uri_join uri segment =
  if segment = "" || segment = "." then uri
  else if segment = ".." then
    Option.value (path_uri_parent uri) ~default:uri
  else
    {
      uri with
      segments =
        uri.segments @ [ percent_encode_segment segment ];
      trailing_slash = false;
    }

let path_uri_lexical_depth uri = List.length uri.segments

let infer_path_convention uri =
  match uri.segments with
  | first :: _ when is_windows_drive_uri_segment first ->
      Some Windows_convention
  | _ -> (
      match uri.authority with
      | Some _ -> Some Windows_convention
      | None -> Some Posix_convention)

(* Windows identity: decoded path bytes compared
   ASCII-case-insensitively, authority must match;
   POSIX identity is exact. *)
let windows_identity_bytes uri =
  match infer_path_convention uri with
  | Some Windows_convention ->
      Some
        ("/"
        ^ String.concat "/"
            (List.map percent_decode uri.segments))
  | _ -> None

let path_uri_equal a b =
  if path_uri_to_string a = path_uri_to_string b then true
  else
    match (windows_identity_bytes a, windows_identity_bytes b) with
    | Some pa, Some pb ->
        a.authority = b.authority
        && ascii_lower pa = ascii_lower pb
    | _ -> false

let path_uri_hash_key uri =
  match windows_identity_bytes uri with
  | Some p ->
      Option.value uri.authority ~default:"" ^ "\x00"
      ^ ascii_lower p
  | None -> path_uri_to_string uri

(* from_abs_path fallback: paths that cannot be
   represented lexically become opaque bad-path URIs
   carrying base64 of the raw bytes; lexical ops on
   them are refused by callers via is_opaque. *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode s =
  let buf = Buffer.create ((String.length s + 2) / 3 * 4) in
  let rec go i =
    if i < String.length s then
      let a = Char.code s.[i] in
      let b =
        if i + 1 < String.length s then Char.code s.[i + 1] else 0
      in
      let c =
        if i + 2 < String.length s then Char.code s.[i + 2] else 0
      in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf
        base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < String.length s then
           base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < String.length s then
           base64_alphabet.[c land 63]
         else '=');
      go (i + 3)
  in
  go 0;
  Buffer.contents buf

let opaque_bad_path_uri raw_bytes =
  bad_path_uri_prefix ^ percent_encode_segment (base64_encode raw_bytes)

let is_opaque_bad_path s = starts_with s bad_path_uri_prefix

let from_abs_path ~windows path =
  if windows && is_windows_drive_absolute_path path then
    let drive = Char.uppercase_ascii path.[0] in
    let rest = String.sub path 3 (String.length path - 3) in
    let segments =
      Printf.sprintf "%c:" drive
      :: (split_on '\\' rest
          |> List.filter (fun x -> x <> "")
          |> List.map percent_encode_segment)
    in
    path_uri_to_string
      { authority = None; segments; trailing_slash = false }
  else if starts_with path "/" then
    let segments =
      split_on '/' path
      |> List.filter (fun x -> x <> "")
      |> List.map percent_encode_segment
    in
    path_uri_to_string
      { authority = None; segments; trailing_slash = false }
  else opaque_bad_path_uri path

(* parse_link_path validation order: UNC share,
   malformed percent escape, URL rewrite detection
   (control/backslash bytes or decoded mismatch),
   UNC server preservation. *)
let parse_link_path text =
  let server, path =
    match strip_prefix text "/" with
    | Some unc -> (
        match String.index_opt unc '/' with
        | None -> (Some "", unc)
        | Some i ->
            ( Some (String.sub unc 0 i),
              String.sub unc (i + 1) (String.length unc - i - 1) ))
    | None -> (None, text)
  in
  if server = Some "" then
    Error (Invalid_reference "missing UNC share")
  else if malformed_percent_escape text then
    Error (Invalid_reference "malformed percent escape")
  else if
    String.exists
      (fun c -> Char.code c <= 0x20 || c = '\\' || Char.code c = 0x7f)
      text
  then Error (Invalid_reference "file URL would change the path")
  else
    match path_uri_parse ("file:/" ^ text) with
    | Error e -> Error e
    | Ok uri ->
        ignore path;
        (match server with
         | Some host
           when not
                  (match uri.authority with
                   | Some a -> ascii_lower a = ascii_lower host
                   | None -> false) ->
             Error
               (Invalid_reference
                  "file URL would change the UNC server")
         | _ -> Ok uri)

(* into_file_link canonicalization guards. *)
let into_file_link uri =
  let depth = path_uri_lexical_depth uri in
  let convention = infer_path_convention uri in
  let drive_or_share = convention = Some Windows_convention in
  let root = depth = if drive_or_share then 1 else 0 in
  let encoded = "/" ^ String.concat "/" uri.segments in
  if starts_with encoded "//" || (drive_or_share && depth = 0)
  then Error (Invalid_reference "ambiguous UNC server")
  else if uri.trailing_slash && not root then
    Error (Invalid_reference "unexpected trailing separator")
  else
    let segments =
      uri.segments
      |> List.map (fun s -> percent_encode_segment (percent_decode s))
      |> List.mapi (fun i s ->
             if i = 0 then normalize_drive_segment s else s)
    in
    let canonical = { uri with segments; trailing_slash = root } in
    if infer_path_convention canonical <> convention then
      Error (Invalid_reference "ambiguous drive letter")
    else Ok canonical

(* windows device names / stream / IPC rejection for
   file links (windows::check_file_access). *)
let windows_device_names =
  [
    "CON"; "PRN"; "AUX"; "NUL"; "COM1"; "COM2"; "COM3"; "COM4";
    "COM5"; "COM6"; "COM7"; "COM8"; "COM9"; "LPT1"; "LPT2";
    "LPT3"; "LPT4"; "LPT5"; "LPT6"; "LPT7"; "LPT8"; "LPT9";
    "COM\u{00b9}"; "LPT\u{00b9}";
  ]

let is_windows_device_name segment =
  let stem =
    match String.index_opt segment '.' with
    | Some i -> String.sub segment 0 i
    | None -> segment
  in
  let stem = ascii_upper (String.trim stem) in
  List.mem stem windows_device_names

let check_file_link_target uri =
  match infer_path_convention uri with
  | Some Windows_convention ->
      let bad =
        List.exists
          (fun seg ->
            let decoded = percent_decode seg in
            is_windows_device_name decoded
            || (String.contains decoded ':'
                && not (is_windows_drive_uri_segment decoded)))
          uri.segments
      in
      if bad then
        Error (Invalid_reference "windows device or stream path")
      else Ok ()
  | _ -> Ok ()

(* LegacyAppPathString rendering. *)
type legacy_error =
  | Incompatible_convention of path_convention
  | Opaque_fallback

let legacy_error_message = function
  | Incompatible_convention c ->
      Printf.sprintf "path convention %s is not supported here"
        (path_convention_name c)
  | Opaque_fallback -> "opaque path cannot be rendered"

let render_posix_path uri =
  match infer_path_convention uri with
  | Some Windows_convention ->
      Error (Incompatible_convention Windows_convention)
  | _ ->
      Ok
        ("/"
        ^ String.concat "/"
            (List.map percent_decode uri.segments))

let render_windows_path uri =
  match uri.segments with
  | drive :: rest when is_windows_drive_uri_segment drive ->
      Ok
        (normalize_drive_segment drive ^ "\\"
        ^ String.concat "\\" (List.map percent_decode rest))
  | _ -> (
      match uri.authority with
      | Some server ->
          Ok
            ("\\\\" ^ server ^ "\\"
            ^ String.concat "\\"
                (List.map percent_decode uri.segments))
      | None -> Error (Incompatible_convention Posix_convention))

let legacy_render ~windows uri =
  if windows then render_windows_path uri else render_posix_path uri

(* RegisteredPath / EnvironmentPathUri shapes:
   owner-prefixed link text "owner/path" where the
   owner is a registered environment id and the path
   part must survive parse_link_path unchanged. *)
let parse_environment_path text =
  match String.index_opt text '/' with
  | None -> Error (Invalid_reference "missing environment owner")
  | Some i ->
      let owner = String.sub text 0 i in
      let rest =
        String.sub text (i + 1) (String.length text - i - 1)
      in
      if owner = "" then
        Error (Invalid_reference "missing environment owner")
      else
        (match parse_link_path rest with
         | Ok uri -> Ok (owner, uri)
         | Error e -> Error e)

(* ---------- utils/path-utils ---------- *)

let symlink_metadata_if_exists_decision = function
  | Ok meta -> Ok (Some meta)
  | Error { kind = Not_found; _ } -> Ok None
  | Error e -> Error e

let is_wsl_case_insensitive_path path =
  match split_on '/' path with
  | "" :: mnt :: drive :: _
    when ascii_lower mnt = "mnt"
         && String.length drive = 1
         && is_ascii_alpha drive.[0] ->
      true
  | _ -> false

let normalize_for_wsl ~is_wsl path =
  if is_wsl && is_wsl_case_insensitive_path path then
    ascii_lower path
  else path

let normalize_for_native_workdir ~windows path =
  if windows then
    Option.value (normalize_windows_device_path path) ~default:path
  else path

let paths_match_after_normalization ~normalize left right =
  if left = right then true
  else
    match (normalize left, normalize right) with
    | Ok l, Ok r -> l = r
    | _ -> left = right

let replace_path_and_deduplicate paths old_path new_path =
  let replaced =
    List.map (fun p -> if p = old_path then new_path else p) paths
  in
  let rec dedupe seen = function
    | [] -> []
    | p :: rest ->
        if List.mem p seen then dedupe seen rest
        else p :: dedupe (p :: seen) rest
  in
  dedupe [] replaced

(* resolve_symlink_write_paths state machine over
   injected metadata/read_link probes.  Cycle or any
   resolution failure: read_path None, write_path =
   original absolute root.  NotFound mid-chain: the
   missing target is both read and write path. *)
type symlink_probe =
  | Probe_missing
  | Probe_regular
  | Probe_symlink of string (* raw target *)
  | Probe_error

type symlink_write_paths = {
  read_path : string option;
  write_path : string;
}

let resolve_symlink_write_paths ~probe path =
  let root =
    if is_absolute_lexical path then absolutize_from path "/"
    else path
  in
  let rec go visited current =
    match probe current with
    | Probe_missing ->
        { read_path = Some current; write_path = current }
    | Probe_regular ->
        { read_path = Some current; write_path = current }
    | Probe_error -> { read_path = None; write_path = root }
    | Probe_symlink target ->
        if List.mem current visited then
          { read_path = None; write_path = root }
        else
          let next =
            if is_absolute_lexical target then
              Some (absolutize_from target "/")
            else
              match absolute_parent current with
              | Some parent ->
                  Some (absolutize_from target parent)
              | None -> None
          in
          (match next with
           | None -> { read_path = None; write_path = root }
           | Some next -> go (current :: visited) next)
  in
  go [] root

(* write_atomically plan: parent required, create
   parent dirs, temp file in parent, write, keep,
   rename over destination (std rename, not
   tempfile persist -- Windows overlapping readers),
   disable cleanup only after rename succeeds. *)
type atomic_write_step =
  | Create_parent_dirs of string
  | Create_temp_in of string
  | Write_temp_contents
  | Keep_temp_path
  | Rename_temp_over of string
  | Disable_temp_cleanup

let write_atomically_plan write_path =
  match absolute_parent write_path with
  | None ->
      io_err Invalid_input
        (Printf.sprintf "path %s has no parent directory" write_path)
  | Some parent ->
      Ok
        [
          Create_parent_dirs parent;
          Create_temp_in parent;
          Write_temp_contents;
          Keep_temp_path;
          Rename_temp_over write_path;
          Disable_temp_cleanup;
        ]

(* env::is_wsl detection inputs. *)
let is_wsl_decision ~proc_version ~env_wsl_distro =
  match env_wsl_distro with
  | Some v when v <> "" -> true
  | _ ->
      let v = ascii_lower proc_version in
      let contains sub =
        let n = String.length sub in
        let rec go i =
          i + n <= String.length v
          && (String.sub v i n = sub || go (i + 1))
        in
        go 0
      in
      contains "microsoft" || contains "wsl"

(* regular_file: open + validate modes. *)
type regular_file_mode = Read_only | Read_write | Create_new

let validate_regular_file_decision ~is_file ~is_symlink ~mode =
  if is_symlink then
    io_err Invalid_input "path is a symlink, not a regular file"
  else if not is_file then
    io_err Invalid_input "path is not a regular file"
  else Ok mode

(* system_commands: trusted system executable lookup
   ignores PATH; linux list is fixed. *)
let linux_system_dirs = [ "/usr/bin"; "/bin"; "/usr/sbin"; "/sbin" ]

let system_path_dirs ~windows =
  if windows then [ "C:\\Windows\\System32" ] else linux_system_dirs

let system_executable_plan ~windows name =
  List.map
    (fun dir ->
      if windows then dir ^ "\\" ^ name else dir ^ "/" ^ name)
    (system_path_dirs ~windows)

(* windows_private plans: SDDL shape, inheritance
   flags, share modes, validation order.  SID values
   are injected; nothing credential-shaped is stored. *)
type private_object = Private_directory | Private_file
  | Private_sidecar

let private_sddl ~sid object_ =
  let inheritance =
    match object_ with Private_directory -> "OICI" | _ -> ""
  in
  Printf.sprintf "O:%sD:P(A;%s;FA;;;%s)" sid inheritance sid

let private_file_path_decision path =
  if ends_with path "/" || ends_with path "\\" then
    io_err Invalid_input ""
  else Ok path

type private_open_plan = {
  access : string list;
  share : string list;
  flags : string list;
  create_disposition : string;
}

let open_private_directory_plan =
  {
    access =
      [ "READ_CONTROL"; "FILE_READ_ATTRIBUTES";
        "FILE_LIST_DIRECTORY" ];
    share = [ "FILE_SHARE_READ"; "FILE_SHARE_WRITE" ];
    flags =
      [ "FILE_FLAG_BACKUP_SEMANTICS";
        "FILE_FLAG_OPEN_REPARSE_POINT" ];
    create_disposition = "OPEN_EXISTING";
  }

let create_private_file_plan =
  {
    access = [ "GENERIC_READ"; "GENERIC_WRITE" ];
    share =
      [ "FILE_SHARE_READ"; "FILE_SHARE_WRITE";
        "FILE_SHARE_DELETE" ];
    flags =
      [ "FILE_ATTRIBUTE_NORMAL"; "FILE_FLAG_OPEN_REPARSE_POINT" ];
    create_disposition = "CREATE_NEW";
  }

(* validate_handle order: reparse point rejected,
   directory/file type must match object, owner must
   be current user, DACL must be protected with a
   single allow ACE for the current user. *)
let validate_private_handle_decision ~is_reparse ~is_directory
    ~object_ ~owner_is_current ~dacl_protected ~ace_count
    ~ace_is_current_user_allow =
  if is_reparse then
    io_err Invalid_input "private path is a reparse point"
  else if
    (object_ = Private_directory) <> is_directory
  then io_err Invalid_input "private path has wrong type"
  else if not owner_is_current then
    io_err Permission_denied "private path owner is not current user"
  else if not dacl_protected then
    io_err Permission_denied "private path DACL is not protected"
  else if ace_count <> 1 || not ace_is_current_user_allow then
    io_err Permission_denied
      "private path DACL must allow only the current user"
  else Ok ()

let prepare_private_directory_steps =
  [
    "absolute(directory)";
    "create_dir_all(parent)";
    "private_path: canonicalize parent, join name";
    "open_private_directory; NotFound falls through";
    "CreateDirectoryW with private SDDL; AlreadyExists tolerated";
    "open_private_directory again and return guard";
  ]

(* Differential surfaces registered for this module
   (registration only, see scan body round 18). *)
let differential_surfaces =
  [
    "absolute-path home expansion + guard";
    "windows device path normalization";
    "canonicalize preserving symlinks";
    "path-uri parse/render/equality";
    "legacy app path string render";
    "environment path uri owner split";
    "path-utils wsl normalization";
    "symlink write path resolution";
    "atomic write rename semantics";
    "windows private DACL validation";
    "codex home env resolution";
  ]
