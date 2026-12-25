(* Config long-tail semantics (semantic round 5, T1 config).

   Upstream correspondence (baseline 52baeae):
   - Config-path resolution / validation / glob-directory checks:
     utils/path-uri/src/config_path.rs + api_path_string.rs
     (LegacyAppPathStringError wording verbatim) + lib.rs
     PathConvention::{home_relative_suffix,path_segments} +
     absolute_path_normalization.rs normalize_segments, rendered at
     the native-string boundary the config layer consumes (the URI
     form is Codex_protocol's PathUri, not linked here: the config
     library is unix/str-only per CONTRACT and the native spelling
     is what config paths persist).
   - AbsolutePathBuf lexical normalization + home expansion +
     Windows device-path aliases: utils/absolute-path/src/{lib,
     absolutize}.rs.  Environment variables are NOT expanded in
     config paths upstream ("${HOME}/Codex" is a relative path and
     is rejected where an absolute path is required;
     application_storage_requirements_tests.rs); only "~" / "~/"
     (and the backslash form on Windows) expand, against the supplied home.
   - Shell-environment policy conversion + create_env_from_vars +
     non-inheritable variables: config/src/shell_environment_policy.rs
     and protocol/src/{config_types,shell_environment}.rs
     (EnvironmentVariablePattern = wildmatch '*','?' case-insensitive).
   - Project trust lookup: config/src/project_trust.rs
     (ProjectTrustLookup / get_active_project_for_lookup).
   - Profile-v2 migration + validate_client_config:
     config/src/loader/mod.rs legacy-profile conflict,
     core/src/config/mod.rs validate_client_config /
     resolve_profile_v2_config_path, config/src/profile_toml.rs
     ConfigProfile field set, config/src/types.rs QuickDial::validate.
   - Schema canonicalization is in Codex_config_schema; the
     shell-environment allOf-not constraint shape is mirrored here
     as data for the diagnostics layer.

   Reuse note: ococ has no config-path resolver, shell-env policy,
   project-trust lookup or profile migration (opencode config is
   JSON with different semantics, lion criterion); ococ
   lib/unicode_norm.ml table style was followed in earlier passes.
   Nothing here links ococ. *)

module T = Codex_toml

let starts_with ~prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with ~suffix s =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let contains_char s c = String.contains s c

let is_ascii_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_ascii_digit c = c >= '0' && c <= '9'

(* Rust str::trim / trim_start (Unicode Pattern_White_Space); the
   config surfaces trimmed here are ASCII in practice, but the full
   set is cheap: space, tab, LF, VT, FF, CR, NEL, and the Unicode
   space separators encoded in UTF-8. *)
let trim_ascii_ws s =
  let is_ws = function
    | ' ' | '\t' | '\n' | '\x0b' | '\x0c' | '\r' -> true
    | _ -> false
  in
  let n = String.length s in
  let i = ref 0 in
  while !i < n && is_ws s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_ws s.[!j] do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* ---------- path convention (path-uri lib.rs) ---------- *)

type path_convention = Posix | Windows

let path_convention_to_string = function
  | Posix -> "POSIX"
  | Windows -> "Windows"

type platform = Linux | Macos | Windows_platform | Unknown_platform

let platform_of_platform_os = function
  | Some "linux" -> Linux
  | Some "macos" -> Macos
  | Some "windows" -> Windows_platform
  | Some _ | None -> Unknown_platform

let platform_path_convention = function
  | Linux | Macos -> Some Posix
  | Windows_platform -> Some Windows
  | Unknown_platform -> None

let native_path_convention = Posix (* Linux x64 first, CONTRACT *)

let home_relative_suffix convention path =
  if path = "" || path.[0] <> '~' then None
  else
    let suffix = String.sub path 1 (String.length path - 1) in
    if
      suffix = "" || suffix.[0] = '/'
      || (convention = Windows && suffix.[0] = '\\')
    then Some suffix
    else None

let path_segments convention path =
  let is_sep c =
    c = '/' || (convention = Windows && c = '\\')
  in
  let n = String.length path in
  let rec go start i acc =
    if i = n then List.rev (String.sub path start (n - start) :: acc)
    else if is_sep path.[i] then
      go (i + 1) (i + 1) (String.sub path start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

(* normalize_windows_device_path (utils/absolute-path lib.rs):
   verbatim/device aliases for drive and UNC paths only. *)
let is_windows_drive_absolute_path path =
  String.length path >= 3
  && is_ascii_alpha path.[0]
  && path.[1] = ':'
  && (path.[2] = '\\' || path.[2] = '/')

let normalize_windows_device_path path =
  let strip prefix =
    if starts_with ~prefix path then
      Some (String.sub path (String.length prefix)
              (String.length path - String.length prefix))
    else None
  in
  match strip "\\\\?\\UNC\\" with
  | Some unc -> Some ("\\\\" ^ unc)
  | None -> (
      match strip "\\\\.\\UNC\\" with
      | Some unc -> Some ("\\\\" ^ unc)
      | None -> (
          match strip "\\\\?\\" with
          | Some rest when is_windows_drive_absolute_path rest -> Some rest
          | _ -> (
              match strip "\\\\.\\" with
              | Some rest when is_windows_drive_absolute_path rest ->
                  Some rest
              | _ -> None)))

(* ---------- LegacyAppPathStringError (api_path_string.rs) ---------- *)

type legacy_app_path_string_error =
  | Opaque_fallback of { path : string }
  | Incompatible_convention of { path : string; convention : path_convention }
  | Invalid_native_path of {
      path : string;
      convention : path_convention option;
    }
  | Unsupported_config_path of {
      path : string;
      convention : path_convention;
    }
  | Missing_base_convention of { cwd : string }
  | Missing_home_directory of { path : string }
  | Mismatched_convention of {
      path : string;
      path_convention : path_convention;
      cwd : string;
      convention : path_convention;
    }
  | Invalid_file_uri_path of { path : string }

(* Rust {:?} for a string (round 38: delegate to the shared
   spelling in Codex_toml -- grapheme-extend and C1 controls
   escape as \u{..}; the byte-wise copy kept both verbatim). *)
let rust_debug_string = T.rust_debug_string

let legacy_app_path_string_error_to_string = function
  | Opaque_fallback { path } ->
      Printf.sprintf
        "opaque fallback path URI `%s` cannot be recovered as a native path"
        path
  | Incompatible_convention { path; convention } ->
      Printf.sprintf "path URI `%s` cannot be rendered using %s path syntax"
        path
        (path_convention_to_string convention)
  | Invalid_native_path { path; convention } ->
      Printf.sprintf "path `%s` is not absolute%s" path
        (match convention with
        | Some convention ->
            Printf.sprintf " using %s path syntax"
              (path_convention_to_string convention)
        | None -> "")
  | Unsupported_config_path { path; convention } ->
      Printf.sprintf "unsupported configuration path %s using %s path syntax"
        (rust_debug_string path)
        (path_convention_to_string convention)
  | Missing_base_convention { cwd } ->
      Printf.sprintf "path URI `%s` has no path convention" cwd
  | Missing_home_directory { path } ->
      Printf.sprintf
        "cannot resolve home-relative path `%s` without an executor home"
        path
  | Mismatched_convention { path; path_convention; cwd; convention } ->
      Printf.sprintf "path %s uses %s paths, but executor cwd %s uses %s paths"
        path
        (path_convention_to_string path_convention)
        cwd
        (path_convention_to_string convention)
  | Invalid_file_uri_path { path } ->
      (* PathUriParseError::InvalidFileUriPath Display, OS = linux *)
      Printf.sprintf "'%s' is invalid on 'linux'" path

let contains_glob_metacharacter path =
  String.exists
    (function '*' | '?' | '[' | ']' | '{' | '}' -> true | _ -> false)
    path

(* validate_config_path_text (config_path.rs) *)
let validate_config_path_text input convention =
  let native_input =
    Option.value (normalize_windows_device_path input) ~default:input
  in
  let has_windows_component_colon =
    convention = Windows
    && List.exists
         (fun (index, segment) ->
           let segment =
             if
               index = 0 && String.length segment >= 2
               && is_ascii_alpha segment.[0]
               && segment.[1] = ':'
             then String.sub segment 2 (String.length segment - 2)
             else segment
           in
           contains_char segment ':')
         (List.mapi (fun i s -> (i, s)) (path_segments Windows native_input))
  in
  let mixed_home_separators =
    convention = Windows
    &&
    match home_relative_suffix Windows input with
    | None -> false
    | Some suffix ->
        let trim_start c s =
          let i = ref 0 in
          while !i < String.length s && s.[!i] = c do
            incr i
          done;
          String.sub s !i (String.length s - !i)
        in
        (starts_with ~prefix:"/" suffix
        && starts_with ~prefix:"\\" (trim_start '/' suffix))
        || (starts_with ~prefix:"\\" suffix
           && starts_with ~prefix:"/" (trim_start '\\' suffix))
  in
  let bare_windows_drive =
    convention = Windows && String.length native_input = 2
    && is_ascii_alpha native_input.[0]
    && native_input.[1] = ':'
  in
  if
    contains_char input '\x00' || has_windows_component_colon
    || mixed_home_separators || bare_windows_drive
  then Error (Unsupported_config_path { path = input; convention })
  else Ok ()

(* ---------- native config-path resolution (config_path.rs) ---------- *)

type native_root =
  | Posix_root
  | Drive_root of char (* uppercase drive letter *)
  | Unc_root of { host : string; share : string } (* host lowercased *)

type native_path = { root : native_root; segments : string list }
(* segments are normalized: no "", "." or ".." entries *)

let render_native_path path =
  match path.root with
  | Posix_root -> "/" ^ String.concat "/" path.segments
  | Drive_root drive ->
      Printf.sprintf "%c:\\%s" drive (String.concat "\\" path.segments)
  | Unc_root { host; share } ->
      "\\\\" ^ host ^ "\\" ^ share
      ^ String.concat "" (List.map (fun s -> "\\" ^ s) path.segments)

(* to_config_path_string: UNC share root keeps a trailing separator *)
let render_config_path path =
  let rendered = render_native_path path in
  match path.root with
  | Unc_root _ when path.segments = [] -> rendered ^ "\\"
  | _ -> rendered

(* normalize_segments (absolute_path_normalization.rs): "." and ""
   drop, ".." pops but never crosses the root anchor. *)
let normalize_segments base segments =
  let rec go parts = function
    | [] -> parts
    | ("" | ".") :: rest -> go parts rest
    | ".." :: rest ->
        let parts =
          match List.rev parts with
          | [] -> []
          | _ :: rev_rest -> List.rev rev_rest
        in
        go parts rest
    | name :: rest -> go (parts @ [ name ]) rest
  in
  go base segments

let valid_unc_host host =
  let n = String.length host in
  n > 0
  && String.for_all
       (fun c ->
         Char.code c < 0x80
         && (is_ascii_alpha c || is_ascii_digit c || c = '-' || c = '.'
            || c = '_'))
       host
  && host.[0] <> '.' && host.[n - 1] <> '.'
  && not (starts_with ~prefix:"0x" (String.lowercase_ascii host))
  &&
  (* a purely numeric dotted host must be a valid IPv4 address *)
  let labels = String.split_on_char '.' host in
  if
    List.for_all
      (fun label ->
        label <> "" && String.for_all is_ascii_digit label)
      labels
  then
    List.length labels = 4
    && List.for_all
         (fun label ->
           match int_of_string_opt label with
           | Some v -> v <= 255 && string_of_int v = label
           | None -> false)
         labels
  else true

let parse_absolute_native convention input =
  match convention with
  | Posix ->
      if starts_with ~prefix:"/" input then
        Some
          {
            root = Posix_root;
            segments = normalize_segments [] (path_segments Posix input);
          }
      else None
  | Windows -> (
      let input =
        Option.value (normalize_windows_device_path input) ~default:input
      in
      if is_windows_drive_absolute_path input then
        let rest = String.sub input 2 (String.length input - 2) in
        Some
          {
            root = Drive_root (Char.uppercase_ascii input.[0]);
            segments = normalize_segments [] (path_segments Windows rest);
          }
      else if
        String.length input >= 2
        && (input.[0] = '\\' || input.[0] = '/')
        && (input.[1] = '\\' || input.[1] = '/')
      then
        (* UNC: \\host\share\... ; host/share must be present and the
           share may not be "." or ".." (config_path_tests) *)
        let segments =
          List.filter (fun s -> s <> "") (path_segments Windows input)
        in
        match segments with
        | host :: share :: rest
          when valid_unc_host host && share <> "." && share <> ".." ->
            Some
              {
                root =
                  Unc_root
                    { host = String.lowercase_ascii host; share };
                segments = normalize_segments [] rest;
              }
        | _ -> None
      else None)

let is_unc_shaped input =
  String.length input >= 2
  && (input.[0] = '\\' || input.[0] = '/')
  && (input.[1] = '\\' || input.[1] = '/')

(* infer_absolute_path_convention (api_path_string.rs), plus the
   drive-shaped first POSIX segment rule of infer_path_convention *)
let infer_absolute_path_convention input =
  if
    is_windows_drive_absolute_path input || is_unc_shaped input
  then Some Windows
  else if starts_with ~prefix:"/" input then
    match
      List.find_opt (fun s -> s <> "") (path_segments Posix input)
    with
    | Some first
      when String.length first = 2 && is_ascii_alpha first.[0]
           && first.[1] = ':' ->
        Some Windows
    | _ -> Some Posix
  else None

let validate_native_fact convention fact =
  match parse_absolute_native convention fact with
  | None ->
      Error (Incompatible_convention { path = fact; convention })
  | Some parsed ->
      if
        convention = Posix
        && infer_absolute_path_convention fact = Some Windows
      then Error (Incompatible_convention { path = fact; convention })
      else
        match validate_config_path_text (render_native_path parsed) convention with
        | Ok () -> Ok parsed
        | Error e -> Error e

let validate_glob_directory convention fact parsed =
  let rendered = render_native_path parsed in
  if
    contains_glob_metacharacter rendered
    || (convention = Posix && contains_char rendered '\\')
  then Error (Unsupported_config_path { path = rendered; convention })
  else
    let _ = fact in
    Ok ()

let join_native base convention input =
  {
    base with
    segments =
      normalize_segments base.segments (path_segments convention input);
  }

(* PathUri::resolve_config_path at the native-string boundary:
   [base] and [user_home_dir] are native absolute spellings in
   [convention].  Unused facts are never validated. *)
let resolve_config_path ~convention ~base ~user_home_dir input =
  let ( let* ) = Result.bind in
  let* () = validate_config_path_text input convention in
  let finish resolved =
    let* () =
      validate_config_path_text (render_native_path resolved) convention
    in
    Ok (render_config_path resolved)
  in
  match home_relative_suffix convention input with
  | Some suffix -> (
      match user_home_dir with
      | None -> Error (Missing_home_directory { path = input })
      | Some home ->
          let* home_path = validate_native_fact convention home in
          let* () =
            if contains_glob_metacharacter input then
              validate_glob_directory convention home home_path
            else Ok ()
          in
          let trimmed =
            let i = ref 0 in
            while
              !i < String.length suffix
              && (suffix.[!i] = '/'
                 || (convention = Windows && suffix.[!i] = '\\'))
            do
              incr i
            done;
            String.sub suffix !i (String.length suffix - !i)
          in
          finish (join_native home_path convention trimmed))
  | None -> (
      match parse_absolute_native convention input with
      | Some absolute
        when not
               (convention = Posix
               && infer_absolute_path_convention input = Some Windows
               && not (is_unc_shaped input)) ->
          (* POSIX "/C:/src" is an opaque fallback upstream and
             renders back literally; it is still a POSIX path. *)
          finish absolute
      | _ -> (
          if convention = Windows && is_unc_shaped input then
            Error
              (Invalid_native_path
                 { path = input; convention = Some Windows })
          else
            match base with
            | None ->
                Error
                  (Invalid_native_path
                     { path = input; convention = Some convention })
            | Some base -> (
                match infer_absolute_path_convention input with
                | Some other
                  when other <> convention
                       && not (other = Posix && convention = Windows) ->
                    Error
                      (Mismatched_convention
                         {
                           path = input;
                           path_convention = other;
                           cwd = base;
                           convention;
                         })
                | _ ->
                    let* base_path = validate_native_fact convention base in
                    let* () =
                      if contains_glob_metacharacter input then
                        validate_glob_directory convention base base_path
                      else Ok ()
                    in
                    finish (join_native base_path convention input))))

(* ---------- AbsolutePathBuf (utils/absolute-path) ---------- *)

let maybe_expand_home_directory ~convention ~home path =
  match home with
  | None -> path
  | Some home -> (
      if path = "~" then home
      else if starts_with ~prefix:"~/" path then
        let rest = String.sub path 2 (String.length path - 2) in
        let rest =
          let i = ref 0 in
          while !i < String.length rest && rest.[!i] = '/' do
            incr i
          done;
          String.sub rest !i (String.length rest - !i)
        in
        if rest = "" then home
        else
          render_native_path
            (join_native
               (Option.value (parse_absolute_native convention home)
                  ~default:{ root = Posix_root; segments = [] })
               convention rest)
      else if convention = Windows && starts_with ~prefix:"~\\" path then
        let rest = String.sub path 2 (String.length path - 2) in
        let rest =
          let i = ref 0 in
          while !i < String.length rest && rest.[!i] = '\\' do
            incr i
          done;
          String.sub rest !i (String.length rest - !i)
        in
        if rest = "" then home
        else
          render_native_path
            (join_native
               (Option.value (parse_absolute_native convention home)
                  ~default:{ root = Posix_root; segments = [] })
               convention rest)
      else path)

(* absolutize_from (absolutize.rs) at the native boundary *)
let absolutize_from ~convention ~base path =
  match parse_absolute_native convention path with
  | Some absolute -> render_native_path absolute
  | None -> (
      match parse_absolute_native convention base with
      | None -> path
      | Some base_path ->
          if
            convention = Windows && String.length path >= 2
            && is_ascii_alpha path.[0]
            && path.[1] = ':'
          then
            (* drive-relative: path prefix + base tail *)
            let rest = String.sub path 2 (String.length path - 2) in
            if rest = "" then
              render_native_path
                {
                  root = Drive_root (Char.uppercase_ascii path.[0]);
                  segments = [];
                }
            else
              render_native_path
                {
                  root = Drive_root (Char.uppercase_ascii path.[0]);
                  segments =
                    normalize_segments base_path.segments
                      (path_segments Windows rest);
                }
          else if
            convention = Windows && path <> ""
            && (path.[0] = '\\' || path.[0] = '/')
          then
            (* root-relative: base prefix + path *)
            render_native_path
              {
                base_path with
                segments =
                  normalize_segments [] (path_segments Windows path);
              }
          else render_native_path (join_native base_path convention path))

let resolve_path_against_base ~convention ~home ~base path =
  let expanded = maybe_expand_home_directory ~convention ~home path in
  let expanded =
    if convention = Windows then
      Option.value (normalize_windows_device_path expanded)
        ~default:expanded
    else expanded
  in
  absolutize_from ~convention ~base expanded

let from_absolute_path_checked ~convention ~home path =
  let expanded = maybe_expand_home_directory ~convention ~home path in
  let expanded =
    if convention = Windows then
      Option.value (normalize_windows_device_path expanded)
        ~default:expanded
    else expanded
  in
  match parse_absolute_native convention expanded with
  | None -> Error (Printf.sprintf "path is not absolute: %s" path)
  | Some absolute -> Ok (render_native_path absolute)

let absolute_path_deserialization_base ~convention ~base path =
  match base with
  | Some _ -> Ok base
  | None ->
      if parse_absolute_native convention path <> None then Ok None
      else Error "AbsolutePathBuf deserialized without a base path"

let absolute_path_parent ~convention path =
  match parse_absolute_native convention path with
  | None -> None
  | Some { segments = []; _ } -> None
  | Some parsed ->
      let segments =
        match List.rev parsed.segments with
        | [] -> []
        | _ :: rest -> List.rev rest
      in
      Some (render_native_path { parsed with segments })

let absolute_path_ancestors ~convention path =
  let rec go acc current =
    match absolute_path_parent ~convention current with
    | None -> List.rev (current :: acc)
    | Some parent -> go (current :: acc) parent
  in
  match parse_absolute_native convention path with
  | None -> []
  | Some parsed -> go [] (render_native_path parsed)

(* ---------- shell environment policy ---------- *)

(* EnvironmentVariablePattern = WildMatchPattern<'*','?'> with
   new_case_insensitive: '*' matches any sequence, '?' any single
   character; matching is over Unicode scalar values, case-folded
   with Unicode lowercase (ASCII fast path here, non-ASCII bytes
   compare literally after ASCII folding). *)
let utf8_codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len =
        if b < 0x80 then 1
        else if b >= 0xf0 then 4
        else if b >= 0xe0 then 3
        else if b >= 0xc0 then 2
        else 1
      in
      let len = min len (n - i) in
      go (i + len) (String.sub s i len :: acc)
  in
  go 0 []

let fold_case s = Codex_config_unicode.lowercase_string s

let env_pattern_matches pattern name =
  let pattern = Array.of_list (utf8_codepoints (fold_case pattern)) in
  let name = Array.of_list (utf8_codepoints (fold_case name)) in
  let memo =
    Array.make_matrix (Array.length pattern + 1) (Array.length name + 1) None
  in
  let rec go pi ni =
    match memo.(pi).(ni) with
    | Some result -> result
    | None ->
        let result =
          if pi = Array.length pattern then ni = Array.length name
          else if pattern.(pi) = "*" then
            go (pi + 1) ni || (ni < Array.length name && go pi (ni + 1))
          else if ni >= Array.length name then false
          else if pattern.(pi) = "?" || pattern.(pi) = name.(ni) then
            go (pi + 1) (ni + 1)
          else false
        in
        memo.(pi).(ni) <- Some result;
        result
  in
  go 0 0

type shell_environment_policy_inherit = Inherit_core | Inherit_all | Inherit_none

type shell_environment_policy_filter = Filter_include | Filter_exclude

type shell_environment_policy_toml = {
  inherit_ : shell_environment_policy_inherit option;
  ignore_default_excludes : bool option;
  exclude : string list option;
  set : (string * string) list option;
  include_only : string list option;
  filters : (string * shell_environment_policy_filter) list option;
  experimental_use_profile : bool option;
}

(* ShellEnvironmentPolicyToml Deserialize validation
   (shell_environment_policy.rs), wording verbatim.  [filters] keys
   arrive in BTreeMap (sorted) order upstream; duplicate detection
   reports the later key in that order. *)
let validate_shell_environment_policy_toml policy =
  if
    policy.filters <> None
    && (policy.exclude <> None || policy.include_only <> None)
  then Error "cannot mix `filters` with legacy `exclude` or `include_only`"
  else
    match policy.filters with
    | None -> Ok ()
    | Some filters ->
        let sorted =
          List.sort (fun (a, _) (b, _) -> String.compare a b) filters
        in
        let rec go seen = function
          | [] -> Ok ()
          | (pattern, _) :: rest ->
              let folded = Codex_config_unicode.lowercase_string pattern in
              if List.mem folded seen then
                Error
                  (Printf.sprintf
                     "duplicate shell environment filter `%s` ignoring case"
                     pattern)
              else go (folded :: seen) rest
        in
        go [] sorted

(* validate_shell_environment_policy_filter_config: only the filter
   representation of a raw overlay is checked; a non-table policy
   value passes (the full decode reports it elsewhere). *)
let validate_shell_environment_policy_filter_config value =
  match T.get "shell_environment_policy" value with
  | Some (T.Table _ as policy) ->
      let string_list key =
        match T.get key policy with
        | None -> Ok None
        | Some (T.Array xs) ->
            if List.for_all (function T.String _ -> true | _ -> false) xs
            then
              Ok
                (Some
                   (List.filter_map
                      (function T.String s -> Some s | _ -> None)
                      xs))
            else
              Error
                (Printf.sprintf
                   "invalid type: %s, expected a string at \
                    shell_environment_policy.%s"
                   (T.unexpected
                      (List.find
                         (function T.String _ -> false | _ -> true)
                         xs))
                   key)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected a sequence"
                 (T.unexpected v))
      in
      let ( let* ) = Result.bind in
      let* exclude = string_list "exclude" in
      let* include_only = string_list "include_only" in
      let* filters =
        match T.get "filters" policy with
        | None -> Ok None
        | Some (T.Table entries) ->
            let rec go acc = function
              | [] -> Ok (Some (List.rev acc))
              | (pattern, T.String "include") :: rest ->
                  go ((pattern, Filter_include) :: acc) rest
              | (pattern, T.String "exclude") :: rest ->
                  go ((pattern, Filter_exclude) :: acc) rest
              | (_, T.String other) :: _ ->
                  Error
                    (Printf.sprintf
                       "unknown variant `%s`, expected `include` or `exclude`"
                       other)
              | (_, v) :: _ ->
                  Error
                    (Printf.sprintf
                       "invalid type: %s, expected enum \
                        ShellEnvironmentPolicyFilter"
                       (T.unexpected v))
            in
            go [] entries
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected a map"
                 (T.unexpected v))
      in
      validate_shell_environment_policy_toml
        {
          inherit_ = None;
          ignore_default_excludes = None;
          exclude;
          set = None;
          include_only;
          filters;
          experimental_use_profile = None;
        }
  | _ -> Ok ()

type shell_environment_policy = {
  policy_inherit : shell_environment_policy_inherit;
  policy_ignore_default_excludes : bool;
  policy_exclude : string list;
  policy_set : (string * string) list;
  policy_include_only : string list;
  policy_use_profile : bool;
}

let default_shell_environment_policy =
  {
    policy_inherit = Inherit_all;
    policy_ignore_default_excludes = true;
    policy_exclude = [];
    policy_set = [];
    policy_include_only = [];
    policy_use_profile = false;
  }

(* ShellEnvironmentPolicyToml Deserialize
   (shell_environment_policy.rs): the Raw struct decodes in
   document order (first ill-typed known field errors, unknown
   fields ignored, a duplicate known field is a serde
   duplicate-field error), then the mix/duplicate validation
   runs.  Wordings follow the filter-config validator above. *)
let shell_environment_policy_toml_of_value value =
  match value with
  | T.Table entries ->
      let string_list key = function
        | T.Array xs ->
            if List.for_all (function T.String _ -> true | _ -> false) xs
            then
              Ok
                (List.filter_map
                   (function T.String s -> Some s | _ -> None)
                   xs)
            else
              Error
                (Printf.sprintf
                   "invalid type: %s, expected a string at \
                    shell_environment_policy.%s"
                   (T.unexpected
                      (List.find
                         (function T.String _ -> false | _ -> true)
                         xs))
                   key)
        | v ->
            Error
              (Printf.sprintf "invalid type: %s, expected a sequence"
                 (T.unexpected v))
      in
      let bool_value = function
        | T.Boolean b -> Ok b
        | v ->
            Error
              (Printf.sprintf "invalid type: %s, expected a boolean"
                 (T.unexpected v))
      in
      let empty =
        {
          inherit_ = None;
          ignore_default_excludes = None;
          exclude = None;
          set = None;
          include_only = None;
          filters = None;
          experimental_use_profile = None;
        }
      in
      let known =
        [
          "inherit";
          "ignore_default_excludes";
          "exclude";
          "set";
          "include_only";
          "filters";
          "experimental_use_profile";
        ]
      in
      let rec go seen policy = function
        | [] -> (
            match validate_shell_environment_policy_toml policy with
            | Ok () -> Ok policy
            | Error e -> Error e)
        | (key, v) :: rest ->
            if not (List.mem key known) then go seen policy rest
            else if List.mem key seen then
              Error (Printf.sprintf "duplicate field `%s`" key)
            else
              let seen = key :: seen in
              let ( let* ) = Result.bind in
              let* policy =
                match key with
                | "inherit" -> (
                    match v with
                    | T.String "core" ->
                        Ok { policy with inherit_ = Some Inherit_core }
                    | T.String "all" ->
                        Ok { policy with inherit_ = Some Inherit_all }
                    | T.String "none" ->
                        Ok { policy with inherit_ = Some Inherit_none }
                    | T.String s ->
                        Error
                          (Printf.sprintf
                             "unknown variant `%s`, expected one of \
                              `core`, `all`, `none`"
                             s)
                    | _ ->
                        Error
                          "invalid type: unit variant, expected string only")
                | "ignore_default_excludes" ->
                    let* b = bool_value v in
                    Ok { policy with ignore_default_excludes = Some b }
                | "experimental_use_profile" ->
                    let* b = bool_value v in
                    Ok { policy with experimental_use_profile = Some b }
                | "exclude" ->
                    let* xs = string_list key v in
                    Ok { policy with exclude = Some xs }
                | "include_only" ->
                    let* xs = string_list key v in
                    Ok { policy with include_only = Some xs }
                | "set" -> (
                    match v with
                    | T.Table set_entries ->
                        if
                          List.for_all
                            (function
                              | _, T.String _ -> true | _ -> false)
                            set_entries
                        then
                          Ok
                            {
                              policy with
                              set =
                                Some
                                  (List.filter_map
                                     (function
                                       | k, T.String s -> Some (k, s)
                                       | _ -> None)
                                     set_entries);
                            }
                        else
                          Error
                            (Printf.sprintf
                               "invalid type: %s, expected a string"
                               (T.unexpected
                                  (snd
                                     (List.find
                                        (function
                                          | _, T.String _ -> false
                                          | _ -> true)
                                        set_entries))))
                    | _ ->
                        Error
                          (Printf.sprintf
                             "invalid type: %s, expected a map"
                             (T.unexpected v)))
                | "filters" -> (
                    match v with
                    | T.Table filter_entries ->
                        let rec collect acc = function
                          | [] -> Ok (List.rev acc)
                          | (pattern, T.String "include") :: rest ->
                              collect
                                ((pattern, Filter_include) :: acc)
                                rest
                          | (pattern, T.String "exclude") :: rest ->
                              collect
                                ((pattern, Filter_exclude) :: acc)
                                rest
                          | (_, T.String other) :: _ ->
                              Error
                                (Printf.sprintf
                                   "unknown variant `%s`, expected \
                                    `include` or `exclude`"
                                   other)
                          | (_, bad) :: _ ->
                              Error
                                (Printf.sprintf
                                   "invalid type: %s, expected enum \
                                    ShellEnvironmentPolicyFilter"
                                   (T.unexpected bad))
                        in
                        let* filters = collect [] filter_entries in
                        Ok { policy with filters = Some filters }
                    | _ ->
                        Error
                          (Printf.sprintf
                             "invalid type: %s, expected a map"
                             (T.unexpected v)))
                | _ -> Ok policy
              in
              go seen policy rest
      in
      go [] empty entries
  | v ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected struct ShellEnvironmentPolicyToml"
           (T.unexpected v))

(* From<ShellEnvironmentPolicyToml>: filters fold in BTreeMap key
   order into include_only/exclude pattern lists. *)
let shell_environment_policy_of_toml toml =
  let exclude, include_only =
    match toml.filters with
    | Some filters ->
        let sorted =
          List.sort (fun (a, _) (b, _) -> String.compare a b) filters
        in
        List.fold_left
          (fun (exclude, include_only) (pattern, filter) ->
            match filter with
            | Filter_include -> (exclude, include_only @ [ pattern ])
            | Filter_exclude -> (exclude @ [ pattern ], include_only))
          ([], []) sorted
    | None ->
        ( Option.value toml.exclude ~default:[],
          Option.value toml.include_only ~default:[] )
  in
  {
    policy_inherit = Option.value toml.inherit_ ~default:Inherit_all;
    policy_ignore_default_excludes =
      Option.value toml.ignore_default_excludes ~default:true;
    policy_exclude = exclude;
    policy_set = Option.value toml.set ~default:[];
    policy_include_only = include_only;
    policy_use_profile =
      Option.value toml.experimental_use_profile ~default:false;
  }

let codex_session_id_env_var = "CODEX_SESSION_ID"
let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"

let non_inheritable_env_vars =
  [
    "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN";
    "NODE_REPL_AUTH_TOKEN";
    "CODEX_GUARDIAN_DECISIONS_API_KEY";
    "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE";
    "OPENAI_SPIFFE_ID";
    "SPIFFE_ENDPOINT_SOCKET";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT";
  ]

let is_non_inheritable_env_var name =
  List.exists
    (fun restricted ->
      String.lowercase_ascii restricted = String.lowercase_ascii name)
    non_inheritable_env_vars

let unix_core_env_vars =
  [
    "PATH"; "SHELL"; "TMPDIR"; "TEMP"; "TMP"; "HOME"; "LANG"; "LC_ALL";
    "LC_CTYPE"; "LOGNAME"; "USER";
  ]

let windows_core_env_vars =
  [
    "PATH"; "PATHEXT"; "SHELL"; "COMSPEC"; "SYSTEMROOT"; "WINDIR";
    "SYSTEMDRIVE"; "USERNAME"; "USERDOMAIN"; "USERPROFILE"; "HOMEDRIVE";
    "HOMEPATH"; "PROGRAMFILES"; "PROGRAMFILES(X86)"; "PROGRAMW6432";
    "PROGRAMDATA"; "LOCALAPPDATA"; "APPDATA"; "TEMP"; "TMP"; "TMPDIR";
    "POWERSHELL"; "PWSH";
  ]

(* populate_env (protocol shell_environment.rs).  [vars] is the
   process environment as an association list; later duplicates win
   (HashMap collect).  On Windows, [set] first removes any
   case-insensitive match and PATHEXT is inserted when missing. *)
let populate_env ~convention vars policy thread_id =
  let dedupe_last pairs =
    List.fold_left
      (fun acc (k, v) -> (k, v) :: List.filter (fun (ek, _) -> ek <> k) acc)
      [] pairs
    |> List.rev
  in
  let env_map =
    match policy.policy_inherit with
    | Inherit_all -> dedupe_last vars
    | Inherit_none -> []
    | Inherit_core ->
        let core =
          match convention with
          | Posix -> unix_core_env_vars
          | Windows -> windows_core_env_vars
        in
        dedupe_last
          (List.filter
             (fun (k, _) ->
               List.exists
                 (fun allowed ->
                   String.lowercase_ascii allowed
                   = String.lowercase_ascii k)
                 core)
             vars)
  in
  let matches_any name patterns =
    List.exists (fun pattern -> env_pattern_matches pattern name) patterns
  in
  let env_map =
    if policy.policy_ignore_default_excludes then env_map
    else
      List.filter
        (fun (k, _) -> not (matches_any k [ "*KEY*"; "*SECRET*"; "*TOKEN*" ]))
        env_map
  in
  let env_map =
    if policy.policy_exclude = [] then env_map
    else
      List.filter
        (fun (k, _) -> not (matches_any k policy.policy_exclude))
        env_map
  in
  let env_map =
    List.fold_left
      (fun acc (key, value) ->
        let acc =
          if convention = Windows then
            List.filter
              (fun (existing, _) ->
                String.lowercase_ascii existing
                <> String.lowercase_ascii key)
              acc
          else List.filter (fun (existing, _) -> existing <> key) acc
        in
        acc @ [ (key, value) ])
      env_map policy.policy_set
  in
  let env_map =
    if policy.policy_include_only = [] then env_map
    else
      List.filter
        (fun (k, _) -> matches_any k policy.policy_include_only)
        env_map
  in
  let env_map =
    match thread_id with
    | None -> env_map
    | Some thread_id ->
        List.filter (fun (k, _) -> k <> codex_thread_id_env_var) env_map
        @ [ (codex_thread_id_env_var, thread_id) ]
  in
  List.filter (fun (name, _) -> not (is_non_inheritable_env_var name)) env_map

let create_env_from_vars ~convention vars policy thread_id =
  let env_map = populate_env ~convention vars policy thread_id in
  if
    convention = Windows
    && not
         (List.exists
            (fun (k, _) -> String.lowercase_ascii k = "pathext")
            env_map)
  then env_map @ [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ]
  else env_map

(* set_tool_call_id_env_var *)
let set_tool_call_id_env_var ~convention env tool_call_id =
  let env =
    if convention = Windows then
      List.filter
        (fun (name, _) ->
          String.lowercase_ascii name
          <> String.lowercase_ascii codex_tool_call_id_env_var)
        env
    else List.filter (fun (name, _) -> name <> codex_tool_call_id_env_var) env
  in
  match tool_call_id with
  | Some id when not (contains_char id '\x00') ->
      env @ [ (codex_tool_call_id_env_var, id) ]
  | _ -> env

(* schema.rs add_shell_environment_policy_constraints, as data:
   allOf [ not {required:[exclude,filters]},
           not {required:[filters,include_only]} ] *)
let shell_environment_policy_schema_constraints =
  [ [ "exclude"; "filters" ]; [ "filters"; "include_only" ] ]

(* ---------- project trust lookup (project_trust.rs) ---------- *)

type project_trust_path = { original : string; canonical : string option }

type project_trust_lookup = {
  lookup_convention : path_convention;
  lookup_keys : string list;
}

let normalize_lookup_key convention key =
  match convention with
  | Windows -> String.lowercase_ascii key
  | Posix -> key

let project_trust_lookup_from_paths convention cwd repo_root =
  let keys = ref [] in
  let add path =
    let original = normalize_lookup_key convention path.original in
    let canonical =
      match path.canonical with
      | Some canonical -> normalize_lookup_key convention canonical
      | None -> original
    in
    if canonical <> original then keys := !keys @ [ canonical ];
    keys := !keys @ [ original ]
  in
  add cwd;
  (match repo_root with Some repo -> add repo | None -> ());
  { lookup_convention = convention; lookup_keys = !keys }

(* get_active_project_for_lookup over the merged [projects] table:
   exact key first, then the deterministically smallest candidate
   differing only in ASCII case (Windows).  A cwd entry without a
   trust level still wins over repository-root entries because the
   entry itself is returned. *)
let get_active_project_for_lookup projects lookup =
  let rec go = function
    | [] -> None
    | key :: rest -> (
        match List.assoc_opt key projects with
        | Some project -> Some (key, project)
        | None -> (
            let candidates =
              List.filter
                (fun (candidate, _) ->
                  normalize_lookup_key lookup.lookup_convention candidate
                  = key)
                projects
            in
            match
              List.sort
                (fun (a, _) (b, _) -> String.compare a b)
                candidates
            with
            | (candidate, project) :: _ -> Some (candidate, project)
            | [] -> go rest))
  in
  go lookup.lookup_keys

(* project_trust_key / normalized keys (loader/mod.rs): the trust
   key is the project root spelling; lookup also tries the
   canonicalized spelling when it differs. *)
let project_trust_keys ~convention ~cwd ~cwd_canonical ~repo_root
    ~repo_root_canonical =
  (project_trust_lookup_from_paths convention
     { original = cwd; canonical = cwd_canonical }
     (Option.map
        (fun original -> { original; canonical = repo_root_canonical })
        repo_root))
    .lookup_keys

(* normalized_project_trust_keys / project_trust_key (loader/mod.rs):
   canonical spelling first, original second, deduplicated after
   platform key normalization.  Canonicalization (normalize_path,
   i.e. filesystem canonicalize with fallback to the input) is the
   caller's fact. *)
let normalized_project_trust_keys ~convention ~path ~canonical =
  let normalized_path = normalize_lookup_key convention path in
  let normalized_canonical =
    normalize_lookup_key convention (Option.value canonical ~default:path)
  in
  if normalized_path = normalized_canonical then [ normalized_canonical ]
  else [ normalized_canonical; normalized_path ]

let project_trust_key ~convention ~path ~canonical =
  match normalized_project_trust_keys ~convention ~path ~canonical with
  | key :: _ -> key
  | [] -> normalize_lookup_key convention path

type trust_level = Trusted | Untrusted

type project_trust_decision = {
  decision_trust_level : trust_level option;
  decision_trust_key : string;
}

(* project_trust_for_lookup_key: exact, then (Windows only) the
   smallest ASCII-case-insensitive candidate key. *)
let project_trust_for_lookup_key ~convention projects_trust lookup_key =
  match List.assoc_opt lookup_key projects_trust with
  | Some level -> Some (lookup_key, level)
  | None ->
      if convention <> Windows then None
      else
        let candidates =
          List.filter
            (fun (key, _) ->
              String.lowercase_ascii key
              = String.lowercase_ascii lookup_key)
            projects_trust
        in
        (match
           List.sort (fun (a, _) (b, _) -> String.compare a b) candidates
         with
        | (key, level) :: _ -> Some (key, level)
        | [] -> None)

(* ProjectTrustContext::decision_for_dir: the directory's own keys,
   then project-root keys, then repo-root keys; the fallback write
   key is the repo root when present, else the project root. *)
let project_trust_decision_for_dir ~convention ~projects_trust ~dir_keys
    ~project_root_lookup_keys ~repo_root_lookup_keys ~project_root_key
    ~repo_root_key =
  let keys =
    dir_keys @ project_root_lookup_keys
    @ Option.value repo_root_lookup_keys ~default:[]
  in
  let rec go = function
    | [] -> None
    | key :: rest -> (
        match project_trust_for_lookup_key ~convention projects_trust key with
        | Some (trust_key, level) ->
            Some
              {
                decision_trust_level = Some level;
                decision_trust_key = trust_key;
              }
        | None -> go rest)
  in
  match go keys with
  | Some decision -> decision
  | None ->
      {
        decision_trust_level = None;
        decision_trust_key =
          Option.value repo_root_key ~default:project_root_key;
      }

(* disabled_reason_for_decision, wording verbatim *)
let project_trust_disabled_reason decision user_config_file =
  if decision.decision_trust_level = Some Trusted then None
  else
    let gated_features = "project-local config, hooks, and exec policies" in
    match decision.decision_trust_level with
    | Some Untrusted ->
        Some
          (Printf.sprintf
             "%s is marked as untrusted in the effective configuration. To \
              load %s, update its trust setting. If that setting is managed \
              by your organization, contact your administrator."
             decision.decision_trust_key gated_features)
    | _ ->
        Some
          (Printf.sprintf "To load %s, add %s as a trusted project in %s."
             gated_features decision.decision_trust_key user_config_file)

(* ---------- profile-v2 migration ---------- *)

module Ty = Codex_config_toml_types

let config_profile_v2_suffix = ".config.toml"

let resolve_profile_v2_config_path codex_home profile_name =
  absolutize_from ~convention:Posix ~base:codex_home
    (profile_name ^ config_profile_v2_suffix)

(* loader/mod.rs legacy-profile conflict, wording verbatim *)
let legacy_profile_conflict ~base_user_file ~active_user_file ~profile
    base_config =
  let legacy_selected = T.get "profile" base_config = Some (T.String profile) in
  let legacy_table =
    match T.get "profiles" base_config with
    | Some (T.Table profiles) -> List.mem_assoc profile profiles
    | _ -> false
  in
  if legacy_selected || legacy_table then
    Some
      (Printf.sprintf
         "--profile `%s` cannot be used while %s contains legacy `profile \
          = \"%s\"` or `[profiles.%s]` config; move those settings into %s \
          and remove the legacy profile selector/table. See \
          https://developers.openai.com/codex/config-advanced#profiles for \
          more information."
         profile base_user_file profile profile active_user_file)
  else None

type profile_v2_migration = {
  migration_profile_name : string;
  migration_profile_file : string;
  (* [profiles.<name>] settings, to become <name>.config.toml *)
  migration_settings : T.value;
  migration_settings_toml : string;
  (* base config with the legacy selector/table removed *)
  migration_base_config : T.value;
  migration_was_selected : bool;
}

let plan_profile_v2_migration ~codex_home ~profile base_config =
  let ( let* ) = Result.bind in
  let* _ = Ty.validate_profile_v2_name profile in
  let* settings =
    match T.get "profiles" base_config with
    | None -> Ok (T.Table [])
    | Some (T.Table profiles) -> (
        match List.assoc_opt profile profiles with
        | None -> Ok (T.Table [])
        | Some (T.Table _ as settings) -> Ok settings
        | Some v ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected struct ConfigProfile for key \
                  `profiles.%s`"
                 (T.unexpected v) profile))
    | Some v ->
        Error
          (Printf.sprintf "invalid type: %s, expected a map for key \
                           `profiles`"
             (T.unexpected v))
  in
  let* () =
    match settings with
    | T.Table entries -> (
        match
          List.find_opt
            (fun (k, _) -> not (List.mem k Ty.config_profile_field_names))
            entries
        with
        | None -> Ok ()
        | Some (k, _) ->
            Error
              (Printf.sprintf "unknown field `%s`, expected one of %s" k
                 (String.concat ", "
                    (List.map
                       (Printf.sprintf "`%s`")
                       Ty.config_profile_field_names))))
    | _ -> Ok ()
  in
  let was_selected = T.get "profile" base_config = Some (T.String profile) in
  let base_config =
    match base_config with
    | T.Table entries ->
        let entries =
          List.filter_map
            (fun (k, v) ->
              if k = "profile" && v = T.String profile then None
              else if k = "profiles" then
                match v with
                | T.Table profiles ->
                    let profiles =
                      List.filter (fun (name, _) -> name <> profile) profiles
                    in
                    if profiles = [] then None
                    else Some (k, T.Table profiles)
                | _ -> Some (k, v)
              else Some (k, v))
            entries
        in
        T.Table entries
    | other -> other
  in
  Ok
    {
      migration_profile_name = profile;
      migration_profile_file =
        resolve_profile_v2_config_path codex_home profile;
      migration_settings = settings;
      migration_settings_toml = T.to_string settings;
      migration_base_config = base_config;
      migration_was_selected = was_selected;
    }

(* validate_client_config (core/src/config/mod.rs) over the merged
   raw TOML, with io::ErrorKind classification preserved. *)
type config_error_kind = Invalid_input | Invalid_data

let validate_client_config_toml raw =
  let invalid kind message = Error (kind, message) in
  if T.get "experimental_thread_store_endpoint" raw <> None then
    invalid Invalid_input
      "`experimental_thread_store_endpoint` is no longer supported; remove \
       it from config.toml"
  else
    match T.get "profile" raw with
    | Some (T.String profile) ->
        invalid Invalid_data
          (Printf.sprintf
             "legacy `profile = \"%s\"` config is no longer supported; use \
              `--profile %s` with `%s.config.toml` instead"
             profile profile profile)
    | _ ->
        if T.get "approval_policy" raw = Some (T.String "untrusted") then
          invalid Invalid_data
            "approval_policy = \"untrusted\" is no longer supported; remove \
             this setting"
        else
          let presets =
            match T.get_path [ "tui"; "presets" ] raw with
            | Some (T.Table entries) ->
                List.sort (fun (a, _) (b, _) -> String.compare a b) entries
            | _ -> []
          in
          let rec go = function
            | [] -> Ok ()
            | (slot, dial) :: rest ->
                if
                  not
                    (String.length slot = 1
                    && slot.[0] >= '0' && slot.[0] <= '9')
                then
                  invalid Invalid_input
                    (Printf.sprintf
                       "tui.presets.%s: slot must be a single digit from 0 \
                        to 9"
                       slot)
                else
                  let input =
                    match T.get "input" dial with
                    | Some (T.String s) -> s
                    | _ -> ""
                  in
                  let reason =
                    if trim_ascii_ws input = "" then
                      Some "Preset input cannot be empty."
                    else
                      let trimmed_start =
                        let i = ref 0 in
                        while
                          !i < String.length input
                          && (input.[!i] = ' ' || input.[!i] = '\t'
                             || input.[!i] = '\n' || input.[!i] = '\r')
                        do
                          incr i
                        done;
                        String.sub input !i (String.length input - !i)
                      in
                      if starts_with ~prefix:"!" trimmed_start then
                        Some
                          "Presets support prompts and slash commands, not \
                           shell commands."
                      else if String.length input > 8000 then
                        Some "Preset input cannot exceed 8,000 UTF-8 bytes."
                      else None
                  in
                  (match reason with
                  | Some reason ->
                      invalid Invalid_input
                        (Printf.sprintf "tui.presets.%s: %s" slot reason)
                  | None -> go rest)
          in
          go presets
