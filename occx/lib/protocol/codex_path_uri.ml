(* PathUri / EnvironmentPathUri / RegisteredPath (round 4, T2).
   Upstream: codex-rs/utils/path-uri/src/{lib,environment_path_uri,
   registered_path,windows,absolute_path_normalization,platform}.rs,
   utils/absolute-path/src/lib.rs (normalize_windows_device_path),
   utils/model-facing-id/src/environment.rs (ModelEnvironmentId alias,
   RegisteredEnvironmentId).
   Reuse: ococ has no file-URI engine (lib/ URL handling is HTTP-shaped
   with opencode semantics; lion criterion => re-transcribe). Percent
   codec + base64 patterns follow Codex_event_payloads (round 3).
   Representation: canonical encoded path + optional UNC host, mirroring
   upstream's wrapped url::Url. Url-crate normalization transcribed for
   the file: scheme (scheme/host lowercasing, dot-segment resolution,
   drive-letter canonicalization, localhost authority removal); IDNA /
   IPv4-host rewriting of the url crate is NOT reproduced (host kept
   verbatim lowercased) -- parse_link_path's rewrite detection covers
   the file-link surface where upstream depends on it. *)

(* ---------- small string helpers ---------- *)

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with ~suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some (String.sub s (String.length prefix) (String.length s - String.length prefix))
  else None

let split_once_char c s =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      Some (String.sub s 0 i, String.sub s (i + 1) (String.length s - i - 1))

let is_ascii_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_ascii_digit c = c >= '0' && c <= '9'
let is_ascii_hex c =
  is_ascii_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let hex_val c =
  if is_ascii_digit c then Char.code c - Char.code '0'
  else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
  else Char.code c - Char.code 'A' + 10

let percent_encode_byte buf b =
  Buffer.add_string buf (Printf.sprintf "%%%02X" b)

(* urlencoding::decode_binary: %XX -> byte, malformed % kept literal *)
let percent_decode_binary s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then Buffer.contents buf
    else if
      s.[i] = '%' && i + 2 < n && is_ascii_hex s.[i + 1] && is_ascii_hex s.[i + 2]
    then begin
      Buffer.add_char buf (Char.chr ((hex_val s.[i + 1] lsl 4) lor hex_val s.[i + 2]));
      go (i + 3)
    end
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0

let utf8_valid s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1)
      else
        let len, minv =
          if b land 0xE0 = 0xC0 then (2, 0x80)
          else if b land 0xF0 = 0xE0 then (3, 0x800)
          else if b land 0xF8 = 0xF0 then (4, 0x10000)
          else (0, 0)
        in
        if len = 0 || i + len > n then false
        else begin
          let v = ref (b land (0x7F lsr len)) in
          let ok = ref true in
          for k = 1 to len - 1 do
            let cb = Char.code s.[i + k] in
            if cb land 0xC0 <> 0x80 then ok := false
            else v := (!v lsl 6) lor (cb land 0x3F)
          done;
          !ok && !v >= minv && !v <= 0x10FFFF
          && not (!v >= 0xD800 && !v <= 0xDFFF)
          && go (i + len)
        end
  in
  go 0

(* decode_uri_path: percent-decode when valid UTF-8, else keep spelling *)
let decode_uri_path path =
  let decoded = percent_decode_binary path in
  if utf8_valid decoded then decoded else path

(* base64 URL_SAFE_NO_PAD (opaque fallback URIs) *)
let b64url_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

let base64_url_no_pad_encode data =
  let n = String.length data in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let b0 = Char.code data.[i] in
      let b1 = if i + 1 < n then Char.code data.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code data.[i + 2] else 0 in
      Buffer.add_char buf b64url_alphabet.[b0 lsr 2];
      Buffer.add_char buf b64url_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf b64url_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)];
      if i + 2 < n then Buffer.add_char buf b64url_alphabet.[b2 land 63];
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_url_no_pad_decode s =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '-' -> 62
    | '_' -> 63
    | _ -> -1
  in
  let n = String.length s in
  if n mod 4 = 1 then None
  else begin
    let buf = Buffer.create (n / 4 * 3 + 3) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        let rem = n - i in
        let v k = if k < rem then value s.[i + k] else 0 in
        let a, b, c, d = (v 0, v 1, v 2, v 3) in
        if a < 0 || b < 0 || (rem > 2 && c < 0) || (rem > 3 && d < 0) then None
        else begin
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          if rem > 2 then
            Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if rem > 3 then Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4)
        end
    in
    go 0
  end

(* ---------- PathConvention / Platform (lib.rs, platform.rs) ---------- *)

type path_convention = Posix | Windows

let path_convention_to_string = function Posix -> "posix" | Windows -> "windows"

let path_convention_of_string = function
  | "posix" -> Some Posix
  | "windows" -> Some Windows
  | _ -> None

let path_convention_display = function Posix -> "POSIX" | Windows -> "Windows"

(* this host is Linux (unix) *)
let native_path_convention = Posix

let home_relative_suffix convention path =
  match strip_prefix ~prefix:"~" path with
  | None -> None
  | Some suffix ->
      if
        suffix = "" || starts_with ~prefix:"/" suffix
        || (convention = Windows && starts_with ~prefix:"\\" suffix)
      then Some suffix
      else None

let path_segments convention path =
  (* empty segments retained, upstream split semantics *)
  let is_sep = function
    | '/' -> true
    | '\\' -> convention = Windows
    | _ -> false
  in
  let n = String.length path in
  let rec go start i acc =
    if i >= n then List.rev (String.sub path start (n - start) :: acc)
    else if is_sep path.[i] then
      go (i + 1) (i + 1) (String.sub path start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

type platform = Platform_linux | Platform_macos | Platform_windows | Platform_unknown

let platform_of_platform_os = function
  | Some "linux" -> Platform_linux
  | Some "macos" -> Platform_macos
  | Some "windows" -> Platform_windows
  | Some _ | None -> Platform_unknown

let platform_native = Platform_linux

let platform_path_convention = function
  | Platform_linux | Platform_macos -> Some Posix
  | Platform_windows -> Some Windows
  | Platform_unknown -> None

(* ---------- PathUriParseError (lib.rs, wording verbatim) ---------- *)

type parse_error =
  | Invalid_reference of string
  | Invalid_uri of string (* url::ParseError display *)
  | Unsupported_scheme of string
  | Invalid_file_uri_path of string
  | Credentials_not_allowed
  | Port_not_allowed
  | Query_not_allowed
  | Fragment_not_allowed
  | Join_path_must_be_descendant of string
  | Parent_component of string

let parse_error_to_string = function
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
        "path `%s` must resolve to a relative descendant when joining a path URI"
        path
  | Parent_component path -> "path contains a parent component: " ^ path

(* ---------- PathUri core ---------- *)

let file_scheme = "file"
let bad_path_uri_prefix = "file:///%00/bad/path/"

type path_uri = { pu_host : string option; pu_path : string }
(* pu_path: canonical percent-encoded path, always starts with '/' *)

let path_uri_to_string u =
  match u.pu_host with
  | None -> "file://" ^ u.pu_path
  | Some host -> "file://" ^ host ^ u.pu_path

let encoded_path u = u.pu_path
let host_str u = u.pu_host
let decoded_path_bytes u = percent_decode_binary u.pu_path

let is_windows_drive_uri_segment segment =
  let n = String.length segment in
  (n = 2 && is_ascii_alpha segment.[0] && segment.[1] = ':')
  || (n = 4 && is_ascii_alpha segment.[0] && segment.[1] = '%'
      && segment.[2] = '3' && (segment.[3] = 'A' || segment.[3] = 'a'))

let starts_with_drive_pipe path =
  let n = String.length path in
  n >= 2 && is_ascii_alpha path.[0] && path.[1] = '|'
  && (n = 2 || path.[2] = '/')

let decode_bad_path_uri u =
  match strip_prefix ~prefix:bad_path_uri_prefix (path_uri_to_string u) with
  | None -> None
  | Some encoded ->
      if encoded = "" || String.contains encoded '/' then None
      else
        match base64_url_no_pad_decode encoded with
        | Some bytes when base64_url_no_pad_encode bytes = encoded -> Some bytes
        | _ -> None

let is_opaque u = decode_bad_path_uri u <> None
let opaque_fallback_bytes = decode_bad_path_uri

let infer_opaque_path_convention path_bytes =
  if starts_with ~prefix:"/" path_bytes && not (starts_with ~prefix:"/\x00" path_bytes)
  then Some Posix
  else if String.length path_bytes mod 2 <> 0 then None
  else if String.length path_bytes < 4 then None
  else begin
    let unit i =
      Char.code path_bytes.[i] lor (Char.code path_bytes.[i + 1] lsl 8)
    in
    let first = unit 0 and second = unit 2 in
    let has_drive =
      first < 128 && is_ascii_alpha (Char.chr first) && second = Char.code ':'
    in
    let is_sep c = c = Char.code '\\' || c = Char.code '/' in
    if has_drive || (is_sep first && is_sep second) then Some Windows else None
  end

let segments_of_encoded u =
  (* url::Url::path_segments: split on '/', leading empty dropped *)
  match String.split_on_char '/' u.pu_path with
  | "" :: rest -> rest
  | parts -> parts

let infer_path_convention u =
  match opaque_fallback_bytes u with
  | Some bytes -> infer_opaque_path_convention bytes
  | None ->
      if u.pu_host <> None then Some Windows
      else
        let has_drive =
          match List.find_opt (fun s -> s <> "") (segments_of_encoded u) with
          | Some seg -> is_windows_drive_uri_segment seg
          | None -> false
        in
        Some (if has_drive then Windows else Posix)

(* append_segment (absolute_path_normalization.rs) *)
let append_segment buf segment first =
  let drive_pipe = first && starts_with_drive_pipe segment in
  Buffer.add_char buf '/';
  String.iteri
    (fun i c ->
      let b = Char.code c in
      if b <= Char.code ' ' || c = '%' || c = '?' || c = '#' || c = '\\' || b >= 0x7F
      then percent_encode_byte buf b
      else if c = '|' && drive_pipe then Buffer.add_string buf "%7C"
      else begin
        ignore i;
        Buffer.add_char buf c
      end)
    segment

(* normalize_segments: returns (parts, retained, trailing) *)
let normalize_segments convention base segments =
  let anchor = if convention = Windows then 1 else 0 in
  let parts = ref base in
  let retained = ref (List.length base) in
  let trailing = ref false in
  List.iter
    (fun part ->
      trailing := part = "";
      match part with
      | "" | "." -> ()
      | ".." ->
          if List.length !parts > anchor then begin
            let rec drop_last = function
              | [] -> []
              | [ _ ] -> []
              | x :: xs -> x :: drop_last xs
            in
            parts := drop_last !parts;
            while
              match List.rev !parts with "" :: _ -> true | _ -> false
            do
              parts := drop_last !parts
            done;
            retained := min !retained (List.length !parts)
          end
      | name -> parts := !parts @ [ name ])
    segments;
  (!parts, !retained, !trailing)

let validate_file_url u =
  if
    List.exists (fun p -> p = "." || p = "..") (String.split_on_char '/' u.pu_path)
    || (String.contains (percent_decode_binary u.pu_path) '\x00'
        && decode_bad_path_uri u = None)
  then Error (Invalid_file_uri_path (path_uri_to_string u))
  else Ok ()

let without_localhost_authority u =
  if u.pu_host = Some "localhost" then { u with pu_host = None } else u

let with_normalized_windows_drive_letter u =
  if u.pu_host <> None then u
  else begin
    let path = u.pu_path in
    let n = String.length path in
    let rec find i = if i < n && path.[i] = '/' then find (i + 1) else i in
    let drive_start = find 0 in
    if drive_start >= n then u
    else
      let rest = String.sub path drive_start (n - drive_start) in
      let drive =
        match split_once_char '/' rest with Some (d, _) -> d | None -> rest
      in
      if
        (not (is_windows_drive_uri_segment drive))
        || (drive.[0] >= 'A' && drive.[0] <= 'Z')
      then u
      else
        let letter = Char.uppercase_ascii drive.[0] in
        let normalized =
          String.sub path 0 drive_start
          ^ String.make 1 letter
          ^ String.sub path (drive_start + 1) (n - drive_start - 1)
        in
        { u with pu_path = normalized }
  end

(* TryFrom<Url>: scheme check + validate + localhost/drive normalization *)
let path_uri_of_parts host path =
  let u = { pu_host = host; pu_path = path } in
  match validate_file_url u with
  | Error e -> Error e
  | Ok () ->
      let u = with_normalized_windows_drive_letter (without_localhost_authority u) in
      let u =
        match strip_prefix ~prefix:"/" u.pu_path with
        | Some rest when starts_with_drive_pipe rest ->
            (* replacen('|', "%7C", 1) *)
            let idx = String.index u.pu_path '|' in
            {
              u with
              pu_path =
                String.sub u.pu_path 0 idx ^ "%7C"
                ^ String.sub u.pu_path (idx + 1)
                    (String.length u.pu_path - idx - 1);
            }
        | _ -> u
      in
      Ok u

(* url crate path percent-encode set for special schemes: controls, space,
   '"', '#', '<', '>', '?', '^', '`', '{', '}', and non-ASCII bytes are
   UTF-8 percent-encoded. Existing %XX kept as-is. *)
let url_encode_path_segment_text s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      let b = Char.code c in
      if
        b <= 0x20 || b >= 0x7F || c = '"' || c = '#' || c = '<' || c = '>'
        || c = '?' || c = '^' || c = '`' || c = '{' || c = '}'
      then percent_encode_byte buf b
      else Buffer.add_char buf c)
    s;
  Buffer.contents buf

let is_dot_segment seg =
  let lower = String.lowercase_ascii seg in
  lower = "." || lower = "%2e"

let is_double_dot_segment seg =
  let lower = String.lowercase_ascii seg in
  lower = ".." || lower = ".%2e" || lower = "%2e." || lower = "%2e%2e"

(* WHATWG URL path normalization for file URLs (url crate): dot segments
   resolved, drive letter segment kept as anchor. Input path text uses
   '/' (and '\' already folded for special scheme). *)
let url_normalize_path path =
  let segments = String.split_on_char '/' path in
  let out = ref [] in
  let trailing_slash = ref false in
  List.iteri
    (fun i seg ->
      if i = 0 && seg = "" then ()
      else if is_double_dot_segment seg then begin
        (match !out with
         | [ drive ] when is_windows_drive_uri_segment drive -> ()
         | _ :: rest -> out := rest
         | [] -> ());
        trailing_slash := true
      end
      else if is_dot_segment seg then trailing_slash := true
      else begin
        out := url_encode_path_segment_text seg :: !out;
        trailing_slash := seg = ""
      end)
    segments;
  let parts = List.rev !out in
  let joined = "/" ^ String.concat "/" parts in
  if !trailing_slash && not (ends_with ~suffix:"/" joined) then joined ^ "/"
  else joined

(* PathUri::parse: url::Url::parse then TryFrom *)
let path_uri_parse uri =
  (* url crate: strip leading/trailing C0+space, remove tab/LF/CR *)
  let trimmed =
    let n = String.length uri in
    let rec lo i = if i < n && Char.code uri.[i] <= 0x20 then lo (i + 1) else i in
    let rec hi i = if i > 0 && Char.code uri.[i - 1] <= 0x20 then hi (i - 1) else i in
    let a = lo 0 and b = hi n in
    if b <= a then "" else String.sub uri a (b - a)
  in
  let cleaned =
    let buf = Buffer.create (String.length trimmed) in
    String.iter
      (fun c -> if c <> '\t' && c <> '\n' && c <> '\r' then Buffer.add_char buf c)
      trimmed;
    Buffer.contents buf
  in
  match split_once_char ':' cleaned with
  | None -> Error (Invalid_uri "relative URL without a base")
  | Some (scheme_raw, rest) ->
      let scheme = String.lowercase_ascii scheme_raw in
      if
        scheme = "" || not (is_ascii_alpha scheme.[0])
        || not
             (String.for_all
                (fun c -> is_ascii_alpha c || is_ascii_digit c || c = '+' || c = '-' || c = '.')
                scheme)
      then Error (Invalid_uri "relative URL without a base")
      else if scheme <> file_scheme then Error (Unsupported_scheme scheme)
      else begin
        (* fragment / query detection on the raw remainder *)
        let rest_no_frag, has_fragment =
          match split_once_char '#' rest with
          | Some (a, _) -> (a, true)
          | None -> (rest, false)
        in
        let rest_no_query, has_query =
          match split_once_char '?' rest_no_frag with
          | Some (a, _) -> (a, true)
          | None -> (rest_no_frag, false)
        in
        (* special scheme: backslash is a slash *)
        let rest =
          String.map (fun c -> if c = '\\' then '/' else c) rest_no_query
        in
        let host, path_text, credentials, port =
          if starts_with ~prefix:"//" rest then begin
            let after = String.sub rest 2 (String.length rest - 2) in
            let authority, path =
              match split_once_char '/' after with
              | Some (a, p) -> (a, "/" ^ p)
              | None -> (after, "")
            in
            let credentials, hostport =
              match String.rindex_opt authority '@' with
              | Some at ->
                  ( true,
                    String.sub authority (at + 1)
                      (String.length authority - at - 1) )
              | None -> (false, authority)
            in
            let host, port =
              if starts_with ~prefix:"[" hostport then
                match split_once_char ']' hostport with
                | Some (h, p) ->
                    ( h ^ "]",
                      if starts_with ~prefix:":" p then
                        Some (String.sub p 1 (String.length p - 1))
                      else None )
                | None -> (hostport, None)
              else
                match split_once_char ':' hostport with
                | Some (h, p) -> (h, Some p)
                | None -> (hostport, None)
            in
            let host =
              if host = "" then None else Some (String.lowercase_ascii host)
            in
            (host, path, credentials, port)
          end
          else (None, rest, false, None)
        in
        if credentials then Error Credentials_not_allowed
        else if port <> None && port <> Some "" then Error Port_not_allowed
        else if has_query then Error Query_not_allowed
        else if has_fragment then Error Fragment_not_allowed
        else begin
          let path_text =
            if path_text = "" then "/"
            else if starts_with ~prefix:"/" path_text then path_text
            else "/" ^ path_text
            (* file:C:/x and file:relative both root at / in url crate
               when a drive letter leads; plain relative becomes /relative *)
          in
          path_uri_of_parts host (url_normalize_path path_text)
        end
      end

let path_uri_of_string = path_uri_parse

(* ---------- lexical operations ---------- *)

let windows_identity_path_bytes u =
  if infer_path_convention u <> Some Windows || opaque_fallback_bytes u <> None
  then None
  else if
    List.exists
      (fun segment ->
        let decoded = percent_decode_binary segment in
        String.contains decoded '/' || String.contains decoded '\\')
      (segments_of_encoded u)
  then None
  else Some (percent_decode_binary u.pu_path)

let path_uri_equal a b =
  if a = b then true
  else
    match (windows_identity_path_bytes a, windows_identity_path_bytes b) with
    | Some pa, Some pb ->
        a.pu_host = b.pu_host
        && String.lowercase_ascii pa = String.lowercase_ascii pb
    | _ -> false

let path_uri_hash_key u =
  match windows_identity_path_bytes u with
  | None -> path_uri_to_string u
  | Some path ->
      Printf.sprintf "%s\x00%d\x00%s"
        (Option.value u.pu_host ~default:"")
        (String.length path) (String.lowercase_ascii path)

let basename u =
  if decode_bad_path_uri u <> None then None
  else
    match
      List.find_opt (fun s -> s <> "") (List.rev (segments_of_encoded u))
    with
    | Some seg -> Some (decode_uri_path seg)
    | None -> None

let parent u =
  if decode_bad_path_uri u <> None then None
  else
    match infer_path_convention u with
    | None -> None
    | Some convention ->
        let anchor_depth = if convention = Windows then 1 else 0 in
        let segments = segments_of_encoded u in
        let depth = List.length (List.filter (fun s -> s <> "") segments) in
        if depth <= anchor_depth then None
        else begin
          (* pop_if_empty().pop() on url path segments *)
          let segs =
            match List.rev segments with
            | "" :: rest -> List.rev rest
            | _ -> segments
          in
          let segs =
            match List.rev segs with
            | _ :: rest -> List.rev rest
            | [] -> []
          in
          Some { u with pu_path = "/" ^ String.concat "/" segs }
        end

let ancestors u =
  let rec go acc cur =
    match parent cur with
    | None -> List.rev (cur :: acc)
    | Some p -> go (cur :: acc) p
  in
  go [] u

let containment_path_segments u convention =
  let segments = List.filter (fun s -> s <> "") (segments_of_encoded u) in
  let windows = convention = Windows in
  let path = u.pu_path in
  let suspicious =
    String.exists (fun c -> c = '%' || (windows && c = '\\')) path
  in
  if
    suspicious
    && List.exists
         (fun segment ->
           let decoded = percent_decode_binary segment in
           String.contains decoded '/' || (windows && String.contains decoded '\\'))
         segments
  then None
  else Some segments

let strip_native_path_segments_prefix path base convention =
  let rec go path base =
    match (path, base) with
    | _, [] -> Some path
    | [], _ :: _ -> None
    | p :: prest, b :: brest ->
        let eq =
          match convention with
          | Posix ->
              p = b
              || ((String.contains p '%' || String.contains b '%')
                  && percent_decode_binary p = percent_decode_binary b)
          | Windows ->
              String.lowercase_ascii p = String.lowercase_ascii b
              || String.lowercase_ascii (decode_uri_path p)
                 = String.lowercase_ascii (decode_uri_path b)
        in
        if eq then go prest brest else None
  in
  go path base

let starts_with_uri u base =
  if path_uri_equal u base then true
  else if decode_bad_path_uri u <> None || decode_bad_path_uri base <> None then false
  else if u.pu_host <> base.pu_host then false
  else
    let convention = infer_path_convention u in
    if convention <> infer_path_convention base then false
    else
      let convention = Option.value convention ~default:Posix in
      match
        (containment_path_segments u convention, containment_path_segments base convention)
      with
      | Some path_segments, Some base_segments ->
          strip_native_path_segments_prefix path_segments base_segments convention
          <> None
      | _ -> false

let lexical_depth u =
  if decode_bad_path_uri u <> None then None
  else
    match infer_path_convention u with
    | None -> None
    | Some convention ->
        Option.map List.length (containment_path_segments u convention)

let overlaps u other =
  if path_uri_equal u other then Some true
  else
    match (lexical_depth u, lexical_depth other) with
    | Some _, Some _ -> Some (starts_with_uri u other || starts_with_uri other u)
    | _ -> None

let relative_path_from u base =
  if path_uri_equal u base then Some ""
  else if
    decode_bad_path_uri u <> None || decode_bad_path_uri base <> None
    || u.pu_host <> base.pu_host
    || infer_path_convention u <> infer_path_convention base
  then None
  else
    match infer_path_convention u with
    | None -> None
    | Some convention -> (
        match
          ( containment_path_segments u convention,
            containment_path_segments base convention )
        with
        | Some path_segments, Some base_segments -> (
            match
              strip_native_path_segments_prefix path_segments base_segments convention
            with
            | None -> None
            | Some rest ->
                let separator = match convention with Posix -> "/" | Windows -> "\\" in
                Some (String.concat separator (List.map decode_uri_path rest)))
        | _ -> None)

(* ---------- native path construction ---------- *)

let from_opaque_path_bytes path_bytes =
  let encoded = base64_url_no_pad_encode path_bytes in
  match path_uri_parse (bad_path_uri_prefix ^ encoded) with
  | Ok u -> u
  | Error _ -> failwith "URL-safe base64 always produces a valid fallback path URI"

let path_uri_from_segments convention host segments =
  let normalized, _retained, trailing =
    normalize_segments convention [] segments
  in
  let normalized =
    if
      trailing
      || (convention = Windows && host = None && List.length normalized = 1)
    then normalized @ [ "" ]
    else normalized
  in
  let buf = Buffer.create 64 in
  List.iteri
    (fun i segment -> append_segment buf segment (i = 0))
    normalized;
  let path = if Buffer.length buf = 0 then "/" else Buffer.contents buf in
  match path_uri_of_parts host path with Ok u -> Some u | Error _ -> None

let parse_posix_path path =
  match strip_prefix ~prefix:"/" path with
  | None -> None
  | Some rest ->
      if String.contains path '\x00' then
        Some (from_opaque_path_bytes ("/" ^ rest))
      else
        path_uri_from_segments Posix None (String.split_on_char '/' rest)

let is_windows_separator_char c = c = '\\' || c = '/'
let is_windows_separator_byte = is_windows_separator_char

let normalize_windows_device_path path =
  (* utils/absolute-path normalize_windows_device_path *)
  let drive_absolute p =
    String.length p >= 3 && is_ascii_alpha p.[0] && p.[1] = ':'
    && is_windows_separator_char p.[2]
  in
  match strip_prefix ~prefix:"\\\\?\\UNC\\" path with
  | Some unc -> Some ("\\\\" ^ unc)
  | None -> (
      match strip_prefix ~prefix:"\\\\.\\UNC\\" path with
      | Some unc -> Some ("\\\\" ^ unc)
      | None -> (
          match strip_prefix ~prefix:"\\\\?\\" path with
          | Some p when drive_absolute p -> Some p
          | _ -> (
              match strip_prefix ~prefix:"\\\\.\\" path with
              | Some p when drive_absolute p -> Some p
              | _ -> None)))

let windows_opaque_path_uri path =
  (* UTF-16LE of the path text (BMP + surrogate pairs) *)
  let buf = Buffer.create (String.length path * 2) in
  let push_unit u =
    Buffer.add_char buf (Char.chr (u land 0xFF));
    Buffer.add_char buf (Char.chr ((u lsr 8) land 0xFF))
  in
  let n = String.length path in
  let rec go i =
    if i < n then begin
      let b = Char.code path.[i] in
      let len, v0 =
        if b < 0x80 then (1, b)
        else if b land 0xE0 = 0xC0 then (2, b land 0x1F)
        else if b land 0xF0 = 0xE0 then (3, b land 0x0F)
        else if b land 0xF8 = 0xF0 then (4, b land 0x07)
        else (1, b)
      in
      let v = ref v0 in
      for k = 1 to len - 1 do
        if i + k < n then v := (!v lsl 6) lor (Char.code path.[i + k] land 0x3F)
      done;
      if !v >= 0x10000 then begin
        let v = !v - 0x10000 in
        push_unit (0xD800 + (v lsr 10));
        push_unit (0xDC00 + (v land 0x3FF))
      end
      else push_unit !v;
      go (i + len)
    end
  in
  go 0;
  from_opaque_path_bytes (Buffer.contents buf)

(* A UNC server the url crate would rewrite while parsing a file
   URL (non-ASCII domain to punycode, percent-decoded host, or a
   non-canonical IPv4 form such as 0x7f000001 / 1 / 1.2.3):
   has_unc_server then fails upstream and the path falls back to
   the opaque encoding. Canonical dotted-decimal IPv4 and plain
   ASCII domains survive unchanged (case aside). *)
let unc_host_rewritten host =
  String.exists (fun c -> Char.code c >= 0x80 || c = '%') host
  ||
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with "" :: rest -> List.rev rest | _ -> parts
  in
  let numeric_form part =
    part <> ""
    && (String.for_all is_ascii_digit part
        || (String.length part > 2
            && part.[0] = '0'
            && (part.[1] = 'x' || part.[1] = 'X')
            && String.for_all is_ascii_hex
                 (String.sub part 2 (String.length part - 2))))
  in
  let canonical_ipv4 =
    List.length parts = 4
    && List.for_all
         (fun part ->
           String.for_all is_ascii_digit part
           && (String.length part = 1 || part.[0] <> '0')
           && int_of_string part <= 255)
         parts
  in
  match List.rev parts with
  | [] -> false
  | last :: _ -> numeric_form last && not canonical_ipv4

let has_unc_server u server =
  match u.pu_host with
  | Some host -> String.lowercase_ascii host = String.lowercase_ascii server
  | None -> false

let rec parse_windows_path path =
  match normalize_windows_device_path path with
  | Some normalized ->
      let bad_unc =
        match strip_prefix ~prefix:"\\\\" normalized with
        | None -> false
        | Some unc ->
            let components = path_segments Windows unc in
            let nth i = try List.nth components i with _ -> "" in
            let bad s = s = "" || s = "." || s = ".." in
            bad (nth 0) || bad (nth 1)
      in
      if bad_unc then Some (windows_opaque_path_uri path)
      else
        let parsed =
          match parse_unnormalized_windows_path normalized with
          | Some uri
            when infer_path_convention uri = Some Windows
                 && opaque_fallback_bytes uri = None
                 && (not (starts_with ~prefix:"\\\\" normalized)
                     || (match uri.pu_host with
                         | Some h -> h <> ""
                         | None -> false)) ->
              Some uri
          | _ -> None
        in
        Some (Option.value parsed ~default:(windows_opaque_path_uri path))
  | None -> parse_unnormalized_windows_path path

and parse_unnormalized_windows_path path =
  let n = String.length path in
  let uses_namespace =
    n >= 4 && is_windows_separator_char path.[0]
    && is_windows_separator_char path.[1]
    && (path.[2] = '.' || path.[2] = '?')
    && is_windows_separator_char path.[3]
  in
  if uses_namespace || String.contains path '\x00' then
    Some (windows_opaque_path_uri path)
  else if
    n >= 3 && is_ascii_alpha path.[0] && path.[1] = ':'
    && is_windows_separator_char path.[2]
  then
    path_uri_from_segments Windows None
      (String.sub path 0 2 :: path_segments Windows (String.sub path 3 (n - 3)))
  else if
    n >= 2 && is_windows_separator_char path.[0]
    && is_windows_separator_char path.[1]
  then begin
    let components = path_segments Windows (String.sub path 2 (n - 2)) in
    match components with
    | host :: share :: rest when host <> "" && share <> "" ->
        if
          host = "." || host = ".." || share = "." || share = ".."
          || unc_host_rewritten host
        then Some (windows_opaque_path_uri path)
        else
          let parsed =
            path_uri_from_segments Windows (Some (String.lowercase_ascii host))
              (share :: rest)
          in
          Some
            (match parsed with
             | Some uri when has_unc_server uri host -> uri
             | _ -> windows_opaque_path_uri path)
    | _ -> None
  end
  else None

let from_absolute_native_path path convention =
  let uri =
    match convention with
    | Posix -> parse_posix_path path
    | Windows -> parse_windows_path path
  in
  match uri with
  | None -> None
  | Some uri ->
      if uri.pu_host <> Some "" && infer_path_convention uri = Some convention
      then Some uri
      else
        Some
          (match convention with
           | Posix -> from_opaque_path_bytes path
           | Windows -> windows_opaque_path_uri path)

(* from_abs_path on this (POSIX) host *)
let from_abs_path path =
  let uri =
    match parse_posix_path path with
    | Some uri
      when uri.pu_host <> Some ""
           && infer_path_convention uri = Some native_path_convention ->
        Some uri
    | _ -> None
  in
  match uri with Some u -> u | None -> from_opaque_path_bytes path

(* from_abs_path on a Windows host: Url::from_file_path over the
   AbsolutePathBuf spelling (a single-component device namespace
   root gains its trailing separator, e.g. \\.\COM1\), falling
   back to the opaque UTF-16LE encoding when no ordinary URI
   spelling preserves the path. *)
let from_abs_path_windows path =
  let n = String.length path in
  let device_root =
    n >= 5 && is_windows_separator_char path.[0]
    && is_windows_separator_char path.[1]
    && (path.[2] = '.' || path.[2] = '?')
    && is_windows_separator_char path.[3]
    && not
         (String.exists is_windows_separator_char
            (String.sub path 4 (n - 4)))
  in
  let path = if device_root then path ^ "\\" else path in
  match parse_windows_path path with
  | Some uri
    when uri.pu_host <> Some ""
         && infer_path_convention uri = Some Windows
         && opaque_fallback_bytes uri = None ->
      uri
  | _ -> windows_opaque_path_uri path

let from_host_native_path path =
  if not (starts_with ~prefix:"/" path) then
    Error
      (Printf.sprintf "path is not absolute: %s" path)
  else Ok (from_abs_path path)

(* to_abs_path on this (POSIX) host: returns native path text *)
let to_abs_path u =
  if infer_path_convention u <> Some native_path_convention then
    Error (Invalid_file_uri_path (path_uri_to_string u))
  else
    match decode_bad_path_uri u with
    | Some path_bytes ->
        if
          starts_with ~prefix:"/" path_bytes
          && path_uri_equal (from_abs_path path_bytes) u
        then Ok path_bytes
        else Error (Invalid_file_uri_path (path_uri_to_string u))
    | None ->
        let decoded = percent_decode_binary u.pu_path in
        if starts_with ~prefix:"/" decoded then Ok decoded
        else Error (Invalid_file_uri_path (path_uri_to_string u))

(* ---------- join ---------- *)

let join u path =
  if String.contains path '\x00' then Error (Invalid_file_uri_path path)
  else if path = "" then Ok u
  else
    match infer_path_convention u with
    | None -> Error (Invalid_file_uri_path (path_uri_to_string u))
    | Some convention -> (
        match from_absolute_native_path path convention with
        | Some absolute -> Ok absolute
        | None -> (
            let path_result =
              if
                convention = Windows && String.length path >= 2
                && is_ascii_alpha path.[0] && path.[1] = ':'
              then begin
                let same_drive =
                  match
                    List.find_opt (fun s -> s <> "") (segments_of_encoded u)
                  with
                  | Some segment ->
                      is_windows_drive_uri_segment segment
                      && Char.lowercase_ascii segment.[0]
                         = Char.lowercase_ascii path.[0]
                  | None -> false
                in
                if not same_drive then Error (Invalid_file_uri_path path)
                else
                  Ok (String.sub path 2 (String.length path - 2))
              end
              else Ok path
            in
            match path_result with
            | Error e -> Error e
            | Ok path ->
                if decode_bad_path_uri u <> None then
                  Error (Invalid_file_uri_path (path_uri_to_string u))
                else begin
                  let windows_root_relative =
                    convention = Windows && String.length path >= 1
                    && is_windows_separator_char path.[0]
                    && not
                         (String.length path >= 2
                          && is_windows_separator_char path.[1])
                  in
                  let encoded = u.pu_path in
                  let trimmed =
                    let rec strip s =
                      if ends_with ~suffix:"/" s && String.length s > 0 then
                        strip (String.sub s 0 (String.length s - 1))
                      else s
                    in
                    strip encoded
                  in
                  let base_all =
                    match String.split_on_char '/' trimmed with
                    | "" :: rest -> rest
                    | parts -> parts
                  in
                  let base =
                    if windows_root_relative then
                      match base_all with x :: _ -> [ x ] | [] -> []
                    else base_all
                  in
                  let parts, retained, _trailing =
                    normalize_segments convention base
                      (path_segments convention path)
                  in
                  if retained = 0 && convention = Posix then
                    match
                      from_absolute_native_path
                        ("/" ^ String.concat "/" parts) convention
                    with
                    | Some uri -> Ok uri
                    | None -> Error (Invalid_file_uri_path path)
                  else begin
                    (* retained prefix keeps its encoded spelling; appended
                       names are escaped via append_segment, then the whole
                       is re-parsed (url join) for canonicalization *)
                    let buf = Buffer.create 64 in
                    List.iteri
                      (fun index name ->
                        if index < retained then begin
                          Buffer.add_char buf '/';
                          Buffer.add_string buf name
                        end
                        else append_segment buf name (index = 0))
                      parts;
                    let new_path =
                      if Buffer.length buf = 0 then "/" else Buffer.contents buf
                    in
                    path_uri_of_parts u.pu_host new_path
                  end
                end))

let join_descendant u path =
  match join u path with
  | Error e -> Error e
  | Ok descendant ->
      let windows = infer_path_convention u = Some Windows in
      if
        starts_with ~prefix:"/" path
        || (windows
            && (starts_with ~prefix:"\\" path
                || List.exists
                     (fun segment -> String.contains segment ':')
                     (path_segments Windows path)))
        || not (starts_with_uri descendant u)
      then Error (Join_path_must_be_descendant path)
      else Ok descendant

(* ---------- windows file-link checks (windows.rs) ---------- *)

let matches_any_ci name choices =
  List.exists
    (fun c -> String.lowercase_ascii name = String.lowercase_ascii c)
    choices

let is_windows_device_name name =
  let base =
    match split_once_char '.' name with Some (b, _) -> b | None -> name
  in
  let stem =
    let rec strip s =
      if ends_with ~suffix:" " s then strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip base
  in
  let port_prefix =
    let n = String.length stem in
    if n = 0 then None
    else
      let last3 =
        if n >= 3 then String.sub stem (n - 3) 3 else ""
      in
      if last3 = "\xC2\xB9" || last3 = "\xC2\xB2" || last3 = "\xC2\xB3" then
        Some (String.sub stem 0 (n - 3))
      else if stem.[n - 1] >= '1' && stem.[n - 1] <= '9' then
        Some (String.sub stem 0 (n - 1))
      else None
  in
  matches_any_ci stem [ "CON"; "PRN"; "AUX"; "NUL"; "CONIN$"; "CONOUT$" ]
  || (match port_prefix with
      | Some prefix -> matches_any_ci prefix [ "COM"; "LPT" ]
      | None -> false)

let windows_check_file_access u =
  if is_opaque u then Error (Invalid_reference "expected a Windows file path")
  else
    let decoded = percent_decode_binary u.pu_path in
    if not (utf8_valid decoded) then
      Error (Invalid_reference "expected a UTF-8 Windows path")
    else begin
      let path = decoded in
      let names =
        String.split_on_char '/'
          (if String.length path > 0 then
             String.sub path 1 (String.length path - 1)
           else path)
      in
      let root = match names with x :: _ -> x | [] -> "" in
      (* The drive/share root is consumed before the filename
         checks; only the remaining names are inspected. *)
      let names = match names with _ :: rest -> rest | [] -> [] in
      let last = match List.rev names with x :: _ -> x | [] -> "" in
      let invalid_chars name =
        String.exists
          (fun c ->
            Char.code c <= 31 || c = '<' || c = '>' || c = ':' || c = '"'
            || c = '|' || c = '?' || c = '*')
          name
      in
      let host_check =
        match u.pu_host with
        | Some host ->
            let invalid s =
              let trimmed =
                let rec strip s =
                  if ends_with ~suffix:" " s || ends_with ~suffix:"." s then
                    strip (String.sub s 0 (String.length s - 1))
                  else s
                in
                strip s
              in
              trimmed = "" || invalid_chars s
            in
            if
              invalid host || invalid root
              || matches_any_ci root [ "pipe"; "mailslot"; "IPC$" ]
            then Error (Invalid_reference "invalid UNC server or share")
            else Ok ()
        | None ->
            if is_windows_device_name last then
              Error (Invalid_reference "invalid Windows filename")
            else Ok ()
      in
      match host_check with
      | Error e -> Error e
      | Ok () ->
          if
            ends_with ~suffix:" " last
            || List.exists
                 (fun s -> ends_with ~suffix:"." s || invalid_chars s)
                 names
          then Error (Invalid_reference "invalid Windows filename")
          else Ok ()
    end

let check_file_link_target u =
  if infer_path_convention u = Some Windows then windows_check_file_access u
  else Ok ()

(* into_file_link: canonical file-link form *)
let into_file_link u =
  match lexical_depth u with
  | None -> Error (Invalid_reference "ambiguous file path")
  | Some depth ->
      let convention = infer_path_convention u in
      let drive_or_share = convention = Some Windows in
      let root = depth = (if drive_or_share then 1 else 0) in
      let encoded = u.pu_path in
      if starts_with ~prefix:"//" encoded || (drive_or_share && depth = 0) then
        Error (Invalid_reference "ambiguous UNC server")
      else if
        ends_with ~suffix:"/" encoded && ((not root) || ends_with ~suffix:"//" encoded)
      then Error (Invalid_reference "unexpected trailing separator")
      else begin
        let bytes = decoded_path_bytes u in
        let parts =
          List.filter (fun s -> s <> "") (String.split_on_char '/' bytes)
        in
        let buf = Buffer.create (String.length encoded) in
        List.iteri (fun i part -> append_segment buf part (i = 0)) parts;
        if root then Buffer.add_char buf '/';
        let canonical =
          if Buffer.length buf = 0 then "/" else Buffer.contents buf
        in
        let u' = { u with pu_path = canonical } in
        if infer_path_convention u' <> convention then
          Error (Invalid_reference "ambiguous drive letter")
        else Ok u'
      end

(* for_file_link on this (POSIX) host *)
let for_file_link path =
  match from_host_native_path path with
  | Error _ -> None
  | Ok uri ->
      if decoded_path_bytes uri <> path then None
      else (match into_file_link uri with Ok u -> Some u | Error _ -> None)

(* parse_link_path: part after the owner slash *)
let parse_link_path text =
  let server, path =
    match strip_prefix ~prefix:"/" text with
    | Some unc -> (
        match split_once_char '/' unc with
        | Some (server, path) -> (Some server, path)
        | None -> (None, ""))
    | None -> (None, text)
  in
  if server = None && starts_with ~prefix:"/" text then
    Error (Invalid_reference "missing UNC share")
  else begin
    let malformed_percent =
      match String.split_on_char '%' text with
      | _ :: rest ->
          List.exists
            (fun part ->
              not
                (String.length part >= 2 && is_ascii_hex part.[0]
                 && is_ascii_hex part.[1]))
            rest
      | [] -> false
    in
    if malformed_percent then Error (Invalid_reference "malformed percent escape")
    else
      match path_uri_parse ("file:/" ^ text) with
      | Error e -> Error e
      | Ok url ->
          let raw = percent_decode_binary path in
          let url_path_tail =
            let p = url.pu_path in
            if String.length p > 0 then String.sub p 1 (String.length p - 1) else p
          in
          if
            String.exists
              (fun c -> Char.code c <= Char.code ' ' || c = '\\' || Char.code c = 0x7F)
              text
            || raw <> percent_decode_binary url_path_tail
            (* The url crate reads a leading C| as the C: drive. *)
            || (server = None && starts_with_drive_pipe text)
          then Error (Invalid_reference "file URL would change the path")
          else if
            match server with
            | Some host ->
                unc_host_rewritten host || not (has_unc_server url host)
            | None -> false
          then Error (Invalid_reference "file URL would change the UNC server")
          else Ok url
  end

(* relative_path_to (registered_path.rs): sibling via .. allowed *)
let relative_path_to u path =
  (* dir = self with last segment popped, trailing empty pushed *)
  let dir_segments =
    let segs = segments_of_encoded u in
    let segs =
      match List.rev segs with "" :: rest -> List.rev rest | _ -> segs
    in
    (match List.rev segs with _ :: rest -> List.rev rest | [] -> []) @ [ "" ]
  in
  if u.pu_host <> path.pu_host then None
  else begin
    let dir_parts = List.filter (fun s -> s <> "") dir_segments in
    let target_parts =
      List.filter (fun s -> s <> "") (segments_of_encoded path)
    in
    (* url make_relative: common prefix, then ../ per remaining dir part *)
    let rec common a b =
      match (a, b) with
      | x :: xs, y :: ys when x = y -> 1 + common xs ys
      | _ -> 0
    in
    let c = common dir_parts target_parts in
    let ups = List.length dir_parts - c in
    let rest =
      let rec drop n = function
        | [] -> []
        | _ :: xs when n > 0 -> drop (n - 1) xs
        | xs -> xs
      in
      drop c target_parts
    in
    let relative =
      String.concat "/"
        (List.init ups (fun _ -> "..") @ rest)
    in
    let name = percent_decode_binary relative in
    if name = "" || not (utf8_valid name) then None
    else
      match join u name with
      | Ok joined when joined = path -> Some name
      | _ -> None
  end

(* ---------- ModelEnvironmentId / RegisteredEnvironmentId ----------
   utils/model-facing-id/src/environment.rs *)

let model_environment_id_prefix = "env"

let padded_digits value =
  let s = Int64.to_string value in
  let width = ((String.length s + 2) / 3) * 3 in
  String.make (width - String.length s) '0' ^ s

let model_environment_id_to_string id =
  model_environment_id_prefix ^ padded_digits id

let model_environment_id_of_string value =
  let invalid = "expected a model environment name such as env731" in
  if String.length value < String.length model_environment_id_prefix then
    Error invalid
  else
    let digits =
      String.sub value
        (String.length model_environment_id_prefix)
        (String.length value - String.length model_environment_id_prefix)
    in
    (* Rust u64 parse: optional leading '+', digits only, no overflow *)
    let digits' =
      match strip_prefix ~prefix:"+" digits with Some d -> d | None -> digits
    in
    if digits' = "" || not (String.for_all is_ascii_digit digits') then
      Error invalid
    else
      match Int64.of_string_opt digits' with
      | None -> Error invalid
      | Some id ->
          if
            String.lowercase_ascii value
            <> String.lowercase_ascii (model_environment_id_to_string id)
          then Error invalid
          else Ok id

(* ---------- RegisteredPath (registered_path.rs) ---------- *)

type registered_path = {
  rp_environment_id : string; (* RegisteredEnvironmentId, transparent *)
  rp_path : path_uri;
}

let registered_path_new environment_id path =
  { rp_environment_id = environment_id; rp_path = path }

(* ---------- EnvironmentPathUri (environment_path_uri.rs) ---------- *)

type environment_path_uri = { epu_registered : registered_path }

type environment_file_owner =
  | Owner_registered of string
  | Owner_alias of int64 (* ModelEnvironmentId *)

let environment_path_uri_supports_owner id =
  let alias =
    match strip_prefix ~prefix:model_environment_id_prefix id with
    | Some digits -> digits <> "" && String.for_all is_ascii_digit digits
    | None -> false
  in
  id <> "" && id <> "r" && not alias
  && (let n = String.length id in
      id.[0] <> '-' && id.[n - 1] <> '-')
  && String.for_all
       (fun c -> (c >= 'a' && c <= 'z') || is_ascii_digit c || c = '-')
       id

let environment_path_uri_supports_remote_owner id =
  id <> "local" && environment_path_uri_supports_owner id

let environment_path_uri_new environment_id path =
  if not (environment_path_uri_supports_owner environment_id) then
    Error (Invalid_reference "expected a lowercase environment ID")
  else
    match into_file_link path with
    | Error e -> Error e
    | Ok path ->
        Ok { epu_registered = registered_path_new environment_id path }

let environment_path_uri_environment_id u = u.epu_registered.rp_environment_id
let environment_path_uri_path u = u.epu_registered.rp_path

let write_reference owner path =
  let buf = Buffer.create 64 in
  Buffer.add_string buf "env://";
  Buffer.add_string buf owner;
  (match path.pu_host with
   | Some server ->
       Buffer.add_string buf "//";
       Buffer.add_string buf server
   | None -> ());
  Buffer.add_string buf (encoded_path path);
  Buffer.contents buf

let environment_path_uri_to_string u =
  write_reference (environment_path_uri_environment_id u)
    (environment_path_uri_path u)

let require_model_path path =
  if utf8_valid (decoded_path_bytes path) then Ok ()
  else Error (Invalid_reference "Model file references require a UTF-8 path")

let parse_reference value =
  (* split_once("://") with scheme eq_ignore_ascii_case "env" *)
  let find_scheme_end =
    let n = String.length value in
    let rec go i =
      if i + 2 >= n then None
      else if value.[i] = ':' && value.[i + 1] = '/' && value.[i + 2] = '/'
      then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_scheme_end with
  | None -> Error (Invalid_reference "expected env://")
  | Some i ->
      let scheme = String.sub value 0 i in
      if String.lowercase_ascii scheme <> "env" then
        Error (Invalid_reference "expected env://")
      else
        let rest = String.sub value (i + 3) (String.length value - i - 3) in
        (match split_once_char '/' rest with
         | None -> Error (Invalid_reference "missing absolute path")
         | Some (owner, path) -> (
             match parse_link_path path with
             | Error e -> Error e
             | Ok uri -> (
                 match into_file_link uri with
                 | Error e -> Error e
                 | Ok uri ->
                     let owner = String.lowercase_ascii owner in
                     if environment_path_uri_supports_owner owner then
                       Ok (Owner_registered owner, uri)
                     else
                       (match model_environment_id_of_string owner with
                        | Error msg -> Error (Invalid_reference msg)
                        | Ok alias -> (
                            match require_model_path uri with
                            | Error e -> Error e
                            | Ok () -> Ok (Owner_alias alias, uri))))))

let environment_path_uri_of_string value =
  match parse_reference value with
  | Error e -> Error e
  | Ok (Owner_registered environment_id, path) ->
      Ok { epu_registered = { rp_environment_id = environment_id; rp_path = path } }
  | Ok (Owner_alias _, _) ->
      Error (Invalid_reference "expected a registered file owner")

let parse_environment_path value =
  match parse_reference value with
  | Error e -> Error e
  | Ok (owner, path) -> (
      match check_file_link_target path with
      | Error e -> Error e
      | Ok () -> Ok (owner, path))

(* RegisteredPath::resolve_uri *)
let registered_path_resolve_uri (registered : registered_path) path =
  match infer_path_convention registered.rp_path with
  | None -> None
  | Some convention -> (
      let segments = path_segments convention path in
      let last = match List.rev segments with x :: _ -> Some x | [] -> None in
      match last with
      | None -> None
      | Some ("" | "." | "..") -> None
      | Some _ -> (
          match join registered.rp_path path with
          | Error _ -> None
          | Ok joined -> (
              match check_file_link_target joined with
              | Error _ -> None
              | Ok () -> (
                  match
                    environment_path_uri_new registered.rp_environment_id joined
                  with
                  | Ok uri -> Some uri
                  | Error _ -> None))))

(* ---------- LegacyAppPathString (api_path_string.rs) ----------------- *)

type legacy_app_path_string = { laps_value : string }

type legacy_app_path_string_error =
  | Laps_opaque_fallback of { path : string }
  | Laps_incompatible_convention of { path : string; convention : path_convention }
  | Laps_invalid_native_path of {
      path : string;
      convention : path_convention option;
    }
  | Laps_unsupported_config_path of { path : string; convention : path_convention }
  | Laps_missing_base_convention of { cwd : string }
  | Laps_missing_home_directory of { path : string }
  | Laps_mismatched_convention of {
      path : string;
      path_convention : path_convention;
      cwd : string;
      convention : path_convention;
    }
  | Laps_path_uri of parse_error

let legacy_app_path_string_error_to_string = function
  | Laps_opaque_fallback { path } ->
      Printf.sprintf
        "opaque fallback path URI `%s` cannot be recovered as a native path" path
  | Laps_incompatible_convention { path; convention } ->
      Printf.sprintf "path URI `%s` cannot be rendered using %s path syntax" path
        (path_convention_display convention)
  | Laps_invalid_native_path { path; convention } ->
      Printf.sprintf "path `%s` is not absolute%s" path
        (match convention with
         | Some c ->
             Printf.sprintf " using %s path syntax" (path_convention_display c)
         | None -> "")
  | Laps_unsupported_config_path { path; convention } ->
      Printf.sprintf "unsupported configuration path %S using %s path syntax"
        path (path_convention_display convention)
  | Laps_missing_base_convention { cwd } ->
      Printf.sprintf "path URI `%s` has no path convention" cwd
  | Laps_missing_home_directory { path } ->
      Printf.sprintf
        "cannot resolve home-relative path `%s` without an executor home" path
  | Laps_mismatched_convention { path; path_convention; cwd; convention } ->
      Printf.sprintf "path %s uses %s paths, but executor cwd %s uses %s paths"
        path
        (path_convention_display path_convention)
        cwd
        (path_convention_display convention)
  | Laps_path_uri e -> parse_error_to_string e

let legacy_app_path_string_from_string path = { laps_value = path }
let legacy_app_path_string_as_str s = s.laps_value
let legacy_app_path_string_into_string s = s.laps_value

let utf8_lossy = Codex_json.utf8_lossy

let decode_native_segment segment = utf8_lossy (percent_decode_binary segment)

let laps_incompatible path convention =
  Laps_incompatible_convention
    { path = path_uri_to_string path; convention }

let render_posix_path path =
  if path.pu_host <> None then Error (laps_incompatible path Posix)
  else begin
    let buf = Buffer.create 64 in
    List.iter
      (fun segment ->
        Buffer.add_char buf '/';
        Buffer.add_string buf (decode_native_segment segment))
      (segments_of_encoded path);
    Ok (Buffer.contents buf)
  end

let render_windows_path path =
  let segments = segments_of_encoded path in
  let buf = Buffer.create 64 in
  let rest_result =
    match path.pu_host with
    | Some host -> (
        match segments with
        | [] -> Error (laps_incompatible path Windows)
        | share :: rest ->
            let share = decode_native_segment share in
            if share = "" then Error (laps_incompatible path Windows)
            else begin
              Buffer.add_string buf "\\\\";
              Buffer.add_string buf host;
              Buffer.add_char buf '\\';
              Buffer.add_string buf share;
              Ok rest
            end)
    | None -> (
        match segments with
        | [] -> Error (laps_incompatible path Windows)
        | drive :: rest ->
            let drive = decode_native_segment drive in
            if
              String.length drive <> 2
              || not (is_ascii_alpha drive.[0])
              || drive.[1] <> ':'
            then Error (laps_incompatible path Windows)
            else begin
              Buffer.add_string buf drive;
              Ok rest
            end)
  in
  match rest_result with
  | Error e -> Error e
  | Ok rest ->
      List.iter
        (fun segment ->
          Buffer.add_char buf '\\';
          Buffer.add_string buf (decode_native_segment segment))
        rest;
      let rendered = Buffer.contents buf in
      if String.length rendered = 2 && rendered.[1] = ':' then
        Ok (rendered ^ "\\")
      else Ok rendered

let render_windows_opaque_fallback path_bytes =
  if String.length path_bytes mod 2 <> 0 then None
  else begin
    let units =
      List.init (String.length path_bytes / 2) (fun i ->
          Char.code path_bytes.[2 * i]
          lor (Char.code path_bytes.[(2 * i) + 1] lsl 8))
    in
    let is_sep u = u = Char.code '\\' || u = Char.code '/' in
    let has_drive_root =
      match units with
      | drive :: colon :: separator :: _ ->
          drive < 128 && is_ascii_alpha (Char.chr drive)
          && colon = Char.code ':' && is_sep separator
      | _ -> false
    in
    let has_namespace_or_unc_root =
      match units with
      | first :: second :: _ -> is_sep first && is_sep second
      | _ -> false
    in
    if has_drive_root || has_namespace_or_unc_root then begin
      let buf = Buffer.create (List.length units) in
      let rec go = function
        | [] -> ()
        | hi :: lo :: rest when hi >= 0xD800 && hi <= 0xDBFF && lo >= 0xDC00
                                && lo <= 0xDFFF ->
            let cp = 0x10000 + ((hi - 0xD800) lsl 10) + (lo - 0xDC00) in
            Buffer.add_string buf
              (let b = Buffer.create 4 in
               if cp < 0x800 then begin
                 Buffer.add_char b (Char.chr (0xC0 lor (cp lsr 6)));
                 Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
               end
               else begin
                 Buffer.add_char b (Char.chr (0xF0 lor (cp lsr 18)));
                 Buffer.add_char b
                   (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
                 Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
                 Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
               end;
               Buffer.contents b);
            go rest
        | u :: rest ->
            if u < 0x80 then Buffer.add_char buf (Char.chr u)
            else if u < 0x800 then begin
              Buffer.add_char buf (Char.chr (0xC0 lor (u lsr 6)));
              Buffer.add_char buf (Char.chr (0x80 lor (u land 0x3F)))
            end
            else if u >= 0xD800 && u <= 0xDFFF then
              Buffer.add_string buf "\xEF\xBF\xBD"
            else begin
              Buffer.add_char buf (Char.chr (0xE0 lor (u lsr 12)));
              Buffer.add_char buf (Char.chr (0x80 lor ((u lsr 6) land 0x3F)));
              Buffer.add_char buf (Char.chr (0x80 lor (u land 0x3F)))
            end;
            go rest
      in
      go units;
      Some (Buffer.contents buf)
    end
    else None
  end

let legacy_app_path_string_from_path_uri path convention =
  match opaque_fallback_bytes path with
  | Some path_bytes ->
      let rendered =
        match convention with
        | Posix when starts_with ~prefix:"/" path_bytes ->
            Some (utf8_lossy path_bytes)
        | Windows -> render_windows_opaque_fallback path_bytes
        | Posix -> None
      in
      (match rendered with
       | Some s -> Ok { laps_value = s }
       | None ->
           Error (Laps_opaque_fallback { path = path_uri_to_string path }))
  | None ->
      (match convention with
       | Posix -> render_posix_path path
       | Windows -> render_windows_path path)
      |> Result.map (fun s -> { laps_value = s })

let legacy_app_path_string_to_path_uri s convention =
  match from_absolute_native_path s.laps_value convention with
  | Some uri -> Ok uri
  | None ->
      Error
        (Laps_invalid_native_path
           { path = s.laps_value; convention = Some convention })

let legacy_app_path_string_from_path_uri_exact path convention =
  match legacy_app_path_string_from_path_uri path convention with
  | Error _ -> None
  | Ok native -> (
      match legacy_app_path_string_to_path_uri native convention with
      | Error _ -> None
      | Ok parsed -> (
          match relative_path_from parsed path with
          | Some "" -> Some native
          | _ -> None))

let legacy_app_path_string_from_inferred_path_uri_exact path =
  match infer_path_convention path with
  | None -> None
  | Some convention ->
      legacy_app_path_string_from_path_uri_exact path convention

let legacy_app_path_string_with_file_reference path owner =
  let remote = match owner with Some id -> id <> "local" | None -> false in
  let link =
    match owner with
    | None -> None
    | Some id -> (
        match environment_path_uri_new id path with
        | Ok uri -> (
            match check_file_link_target (environment_path_uri_path uri) with
            | Ok () -> Some uri
            | Error _ -> None)
        | Error _ -> None)
  in
  let label =
    match legacy_app_path_string_from_inferred_path_uri_exact path with
    | Some s -> s
    | None -> legacy_app_path_string_from_string (path_uri_to_string path)
  in
  if remote && link = None then
    (legacy_app_path_string_from_string ("[remote] " ^ label.laps_value), None)
  else (label, link)

let legacy_app_path_string_infer_absolute_path_convention s =
  let v = s.laps_value in
  let n = String.length v in
  let has_windows_drive_root =
    n >= 3 && is_ascii_alpha v.[0] && v.[1] = ':'
    && is_windows_separator_char v.[2]
  in
  let has_windows_unc_root =
    n >= 2 && is_windows_separator_char v.[0] && is_windows_separator_char v.[1]
  in
  if has_windows_drive_root || has_windows_unc_root then Some Windows
  else if starts_with ~prefix:"/" v then Some Posix
  else None

let legacy_app_path_string_resolve_against s cwd user_home_dir =
  match infer_path_convention cwd with
  | None ->
      Error (Laps_missing_base_convention { cwd = path_uri_to_string cwd })
  | Some convention -> (
      let is_windows = convention = Windows in
      let path = s.laps_value in
      match home_relative_suffix convention path with
      | Some suffix -> (
          match user_home_dir with
          | None -> Error (Laps_missing_home_directory { path })
          | Some home ->
              let trimmed =
                let rec strip i =
                  if
                    i < String.length suffix
                    && (suffix.[i] = '/' || (is_windows && suffix.[i] = '\\'))
                  then strip (i + 1)
                  else String.sub suffix i (String.length suffix - i)
                in
                strip 0
              in
              (match join home trimmed with
               | Ok uri -> Ok uri
               | Error e -> Error (Laps_path_uri e)))
      | None ->
          if
            is_windows
            && (starts_with ~prefix:"//" path || starts_with ~prefix:"\\\\" path)
          then legacy_app_path_string_to_path_uri s Windows
          else
            match legacy_app_path_string_infer_absolute_path_convention s with
            | Some path_convention when path_convention = convention ->
                legacy_app_path_string_to_path_uri s convention
            | Some Posix when is_windows -> (
                match join cwd path with
                | Ok uri -> Ok uri
                | Error e -> Error (Laps_path_uri e))
            | Some path_convention ->
                Error
                  (Laps_mismatched_convention
                     {
                       path;
                       path_convention;
                       cwd = path_uri_to_string cwd;
                       convention;
                     })
            | None -> (
                match join cwd path with
                | Ok uri -> Ok uri
                | Error e -> Error (Laps_path_uri e)))

let legacy_app_path_string_to_inferred_path_uri s =
  match legacy_app_path_string_infer_absolute_path_convention s with
  | None -> None
  | Some convention -> from_absolute_native_path s.laps_value convention

(* inferred_native_path_string: render through the inferred
   convention's LegacyAppPathString conversion, falling back to
   the URI spelling when that conversion rejects the path. *)
let inferred_native_path_string u =
  match infer_path_convention u with
  | None -> path_uri_to_string u
  | Some convention -> (
      match legacy_app_path_string_from_path_uri u convention with
      | Ok rendered -> rendered.laps_value
      | Error _ -> path_uri_to_string u)

let to_path_buf_string = inferred_native_path_string

let legacy_app_path_string_render_for_ui s =
  match legacy_app_path_string_to_inferred_path_uri s with
  | Some path -> inferred_native_path_string path
  | None -> s.laps_value

let legacy_app_path_string_of_path_uri path =
  { laps_value = inferred_native_path_string path }
