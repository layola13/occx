(* Completeness deepening round 14 (2026-12-25): plugin
   command-migration and manifest root supply, semantic 1:1 at
   52baeae.  Transcribes the本体 the generic engine only pinned
   in codex_provider_surface_plugin /
   codex_provider_census_media_plugin for:
   plugin-materialization/src/command_migration.rs (+ plugin.rs,
   render.rs), manifest.rs (+ manifest_cache.rs,
   agent_plugin_manifest.rs) and the utils/plugins manifest
   discovery those bodies delegate to.

   Command migration is real filesystem work over the supplied
   paths (recursive .md collection, frontmatter description,
   unique-name rule, rendered SKILL.md writes, size limit);
   manifest parsing is the real raw->resolved ladder (legacy
   and Agent Plugins root manifests, codex extension / overlay
   application, path resolution guards, default-prompt and
   interface normalization, manifest cache digest/recency).
   Copy complete first; literals verbatim.

   JSON boundary convention (as registered): path/content
   parameters are strings (an object carrying ["path"] /
   ["value"] / ["contents"] is also accepted); profile and
   overlay parameters are objects; [self] state (rewrite
   profile, manifest cache) is real module state unless a
   parameter object carries ["self"] / ["state"].  Results are
   [{ok:true, value|...}] / [{ok:false, error:{kind,message}}]
   with upstream io::ErrorKind names, except Option-returning
   entries which return the value or JSON null and
   bool/string entries which return the bare value. *)

module J = Codex_json
module R = Codex_provider_plugin_root_semantics

(* ---------- constants (verbatim) ---------- *)

let command_skill_prefix = "source-command"
let max_skill_name_len = 64
let plugin_commands_dir = "commands"
let max_migrated_command_skill_bytes = 4_000
let max_default_prompt_count = 3
let max_default_prompt_len = 512
let manifest_cache_capacity = 128
let manifest_cache_max_input_len = 64 * 1024
let agent_plugin_manifest_relative_path = "plugin.json"
let codex_agent_plugin_extension_namespace = "com.openai"

let agent_plugin_fields =
  [ "$schema"; "name"; "version"; "description"; "author"; "homepage";
    "repository"; "license"; "keywords"; "extensions" ]

let discoverable_plugin_manifest_paths =
  [ ".codex-plugin/plugin.json"; ".claude-plugin/plugin.json";
    ".cursor-plugin/plugin.json" ]

let registry_count = 16
let codex_provider_plugin_command_manifest_root_registry_count = registry_count

(* ---------- JSON / string helpers ---------- *)

let field name j = J.get name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]

let io_error kind message =
  J.obj
    [ ("ok", J.bool false);
      ("error", J.obj [ ("kind", J.str kind); ("message", J.str message) ]) ]

let other_error message = io_error "Other" message

let string_param names j =
  match j with
  | J.Str s -> s
  | J.Obj _ ->
      let rec go = function
        | [] -> string_or_empty (Option.value (field "value" j) ~default:J.Null)
        | name :: rest -> (
            match field name j with
            | Some (J.Str s) -> s
            | _ -> go rest)
      in
      go names
  | _ -> ""

let path_param j = string_param [ "path" ] j
let contents_param j = string_param [ "contents"; "content" ] j

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> field name j | _ -> None)
    params

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  m = 0
  ||
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  go 0

let find_sub s sub start =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some start else go (max 0 start)

let trim = R.trim

let split_whitespace s =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b' || c = '\x0c'
  in
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else if is_space s.[i] then go (i + 1) acc
    else
      let rec stop j =
        if j < n && not (is_space s.[j]) then stop (j + 1) else j
      in
      let j = stop i in
      go j (String.sub s i (j - i) :: acc)
  in
  go 0 []

(* UTF-8 char length at byte [i]; invalid lead bytes count as 1. *)
let utf8_len s i =
  let c = Char.code s.[i] in
  if c < 0x80 then 1
  else if c >= 0xc2 && c <= 0xdf then 2
  else if c >= 0xe0 && c <= 0xef then 3
  else if c >= 0xf0 && c <= 0xf4 then 4
  else 1

let chars_count s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc else go (i + min (utf8_len s i) (n - i)) (acc + 1)
  in
  go 0 0

let path_join a b =
  if a = "" then b
  else if b = "" then a
  else if ends_with "/" a then a ^ b
  else a ^ "/" ^ b

let path_parent p =
  let p =
    if String.length p > 1 && ends_with "/" p then
      String.sub p 0 (String.length p - 1)
    else p
  in
  match String.rindex_opt p '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub p 0 i)

let path_basename p =
  let p =
    if String.length p > 1 && ends_with "/" p then
      String.sub p 0 (String.length p - 1)
    else p
  in
  match String.rindex_opt p '/' with
  | None -> if p = "" then None else Some p
  | Some i ->
      let base = String.sub p (i + 1) (String.length p - i - 1) in
      if base = "" then None else Some base

let is_absolute_path p = starts_with "/" p

(* AbsolutePathBuf::from_absolute_path: absolutize against cwd,
   resolving "." / ".." lexically, expanding a leading "~". *)
let absolutize p =
  let p =
    if p = "~" || starts_with "~/" p then
      match Sys.getenv_opt "HOME" with
      | Some home -> home ^ String.sub p 1 (String.length p - 1)
      | None -> p
    else p
  in
  let p = if is_absolute_path p then p else path_join (Sys.getcwd ()) p in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | part -> part :: acc)
      [] (String.split_on_char '/' p)
  in
  "/" ^ String.concat "/" (List.rev parts)

(* ---------- filesystem primitives (io::Result shape) ---------- *)

type io_result = (unit, string * string) result
(* (kind, message) *)

let io_kind_of_unix_error = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.EEXIST -> "AlreadyExists"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.ENOTDIR -> "NotADirectory"
  | Unix.EISDIR -> "IsADirectory"
  | _ -> "Other"

let io_error_of_unix context err =
  (io_kind_of_unix_error err, context ^ ": " ^ Unix.error_message err)

let exists p =
  match Unix.lstat p with _ -> true | exception Unix.Unix_error _ -> false

let is_dir p =
  match Unix.stat p with
  | st -> st.Unix.st_kind = Unix.S_DIR
  | exception Unix.Unix_error _ -> false

let is_file p =
  match Unix.stat p with
  | st -> st.Unix.st_kind = Unix.S_REG
  | exception Unix.Unix_error _ -> false

let is_symlink p =
  match Unix.lstat p with
  | st -> st.Unix.st_kind = Unix.S_LNK
  | exception Unix.Unix_error _ -> false

let read_file p =
  match Unix.openfile p [ Unix.O_RDONLY ] 0 with
  | exception Unix.Unix_error (err, _, _) ->
      Error
        ( io_kind_of_unix_error err,
          p ^ ": " ^ Unix.error_message err )
  | fd ->
      let ic = Unix.in_channel_of_descr fd in
      let buf = Buffer.create 4096 in
      (try
         while true do
           Buffer.add_channel buf ic 4096
         done
       with End_of_file -> ());
      close_in ic;
      Ok (Buffer.contents buf)

let write_file p contents =
  match open_out_bin p with
  | exception Sys_error msg -> Error ("Other", msg)
  | oc ->
      output_string oc contents;
      close_out oc;
      Ok ()

let rec create_dir_all p =
  if p = "" || p = "/" || is_dir p then Ok ()
  else
    match path_parent p with
    | Some parent when parent <> p -> (
        match create_dir_all parent with
        | Error _ as e -> e
        | Ok () -> mkdir_one p)
    | _ -> mkdir_one p

and mkdir_one p =
  match Unix.mkdir p 0o777 with
  | () -> Ok ()
  | exception Unix.Unix_error (Unix.EEXIST, _, _) when is_dir p -> Ok ()
  | exception Unix.Unix_error (err, _, _) ->
      Error (io_error_of_unix ("failed to create directory " ^ p) err)

let rec remove_dir_all p =
  match Unix.lstat p with
  | exception Unix.Unix_error (err, _, _) ->
      Error (io_error_of_unix ("failed to remove " ^ p) err)
  | st ->
      if st.Unix.st_kind = Unix.S_DIR then
        let names = try Sys.readdir p with Sys_error _ -> [||] in
        let rec go i =
          if i >= Array.length names then
            match Unix.rmdir p with
            | () -> Ok ()
            | exception Unix.Unix_error (err, _, _) ->
                Error (io_error_of_unix ("failed to remove " ^ p) err)
          else
            match remove_dir_all (path_join p names.(i)) with
            | Ok () -> go (i + 1)
            | Error _ as e -> e
        in
        go 0
      else
        match Unix.unlink p with
        | () -> Ok ()
        | exception Unix.Unix_error (err, _, _) ->
            Error (io_error_of_unix ("failed to remove " ^ p) err)

let remove_file p =
  match Unix.unlink p with
  | () -> Ok ()
  | exception Unix.Unix_error (err, _, _) ->
      Error (io_error_of_unix ("failed to remove " ^ p) err)

let result_json = function
  | Ok v -> ok_value v
  | Error (kind, message) -> io_error kind message

let unit_result_json = function
  | Ok () -> ok_unit
  | Error (kind, message) -> io_error kind message

(* ---------- render.rs ---------- *)

type rewrite_profile = {
  doc_file_name : string;
  term_variants : string list;
  case_sensitive_term_variants : string list;
}

let plugin_rewrite_profile =
  { doc_file_name = "AGENTS.md"; term_variants = [];
    case_sensitive_term_variants = [] }

let current_rewrite_profile = ref plugin_rewrite_profile

let string_list_of_json j =
  list_of_json j |> List.filter_map string_of_json

let rewrite_profile_of_json j =
  let obj =
    match field "rewrite_profile" j with Some o -> o | None -> j
  in
  { doc_file_name =
      Option.value (J.get_string "doc_file_name" obj) ~default:"AGENTS.md";
    term_variants =
      string_list_of_json
        (Option.value (field "term_variants" obj) ~default:(J.arr []));
    case_sensitive_term_variants =
      string_list_of_json
        (Option.value (field "case_sensitive_term_variants" obj)
           ~default:(J.arr [])) }

let rewrite_profile_json p =
  J.obj
    [ ("doc_file_name", J.str p.doc_file_name);
      ("term_variants", J.arr (List.map J.str p.term_variants));
      ( "case_sensitive_term_variants",
        J.arr (List.map J.str p.case_sensitive_term_variants) ) ]

let is_word_byte c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let replace_with_boundaries_impl input needle replacement searchable =
  let n = String.length input and m = String.length needle in
  let buf = Buffer.create n in
  let last_emitted = ref 0 in
  let search_start = ref 0 in
  let rec go () =
    match find_sub searchable needle !search_start with
    | None -> ()
    | Some start ->
        let stop = start + m in
        let boundary_before = start = 0 || not (is_word_byte input.[start - 1]) in
        let boundary_after = stop = n || not (is_word_byte input.[stop]) in
        if boundary_before && boundary_after then begin
          Buffer.add_string buf
            (String.sub input !last_emitted (start - !last_emitted));
          Buffer.add_string buf replacement;
          last_emitted := stop
        end;
        search_start := start + 1;
        go ()
  in
  go ();
  if !last_emitted = 0 then input
  else begin
    Buffer.add_string buf
      (String.sub input !last_emitted (n - !last_emitted));
    Buffer.contents buf
  end

let replace_with_boundaries input needle replacement =
  if needle = "" then input
  else replace_with_boundaries_impl input needle replacement input

let replace_case_insensitive_with_boundaries input needle replacement =
  let needle_lower = String.lowercase_ascii needle in
  if needle_lower = "" then input
  else
    replace_with_boundaries_impl input needle_lower replacement
      (String.lowercase_ascii input)

let rewrite_terms content profile =
  let rewritten =
    replace_case_insensitive_with_boundaries content profile.doc_file_name
      "AGENTS.md"
  in
  let rewritten =
    List.fold_left
      (fun acc from ->
        replace_case_insensitive_with_boundaries acc from "Codex")
      rewritten profile.term_variants
  in
  List.fold_left
    (fun acc from -> replace_with_boundaries acc from "Codex")
    rewritten profile.case_sensitive_term_variants

let slugify_name value =
  let buf = Buffer.create (String.length value) in
  let last_was_dash = ref false in
  let n = String.length value in
  let rec go i =
    if i < n then begin
      let len = min (utf8_len value i) (n - i) in
      let c = value.[i] in
      if len = 1
         && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9'))
      then begin
        Buffer.add_char buf (Char.lowercase_ascii c);
        last_was_dash := false
      end
      else if not !last_was_dash then begin
        Buffer.add_char buf '-';
        last_was_dash := true
      end;
      go (i + len)
    end
  in
  go 0;
  let slug = Buffer.contents buf in
  let slug =
    let a = ref 0 and b = ref (String.length slug) in
    while !a < !b && slug.[!a] = '-' do
      incr a
    done;
    while !b > !a && slug.[!b - 1] = '-' do
      decr b
    done;
    String.sub slug !a (!b - !a)
  in
  if slug = "" then "migrated" else slug

let yaml_string value =
  let buf = Buffer.create (String.length value + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      if c = '\\' then Buffer.add_string buf "\\\\"
      else if c = '"' then Buffer.add_string buf "\\\""
      else Buffer.add_char buf c)
    value;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* ---------- command_migration.rs ---------- *)

type description_mode = Require_frontmatter | Use_source_name_fallback

type migration_profile = {
  rewrite : rewrite_profile;
  description_mode : description_mode;
}

let plugin_migration_profile =
  { rewrite = plugin_rewrite_profile; description_mode = Require_frontmatter }

let migration_profile_of_json j =
  match j with
  | J.Obj _ ->
      let mode =
        match J.get_string "description_mode" j with
        | Some "UseSourceNameFallback" -> Use_source_name_fallback
        | _ -> Require_frontmatter
      in
      { rewrite = rewrite_profile_of_json j; description_mode = mode }
  | _ -> plugin_migration_profile

type parsed_command = { description : string option; body : string }

type command_source = {
  source_file : string;
  name : string;
  source_name : string;
}

type size_limit = Unbounded | Max_bytes of int

let frontmatter_end rest =
  let delimiters =
    [ "\r\n---\r\n"; "\r\n---\n"; "\n---\r\n"; "\n---\n"; "\r\n---"; "\n---" ]
  in
  List.fold_left
    (fun best delimiter ->
      match find_sub rest delimiter 0 with
      | None -> best
      | Some end_ -> (
          let candidate = (end_, end_ + String.length delimiter) in
          match best with
          | None -> Some candidate
          | Some (best_end, _) when end_ < best_end -> Some candidate
          | some -> some))
    None delimiters

(* serde_yaml scalar subset for the description key: plain,
   single/double quoted, bool/number scalars are kept (trimmed);
   null / sequence / mapping / tagged values are not. *)
let yaml_scalar raw =
  let value = trim raw in
  if value = "" || value = "~" || value = "null" || value = "Null"
     || value = "NULL"
  then None
  else if starts_with "[" value || starts_with "{" value
          || starts_with "!" value || starts_with "&" value
          || starts_with "*" value
  then None
  else if String.length value >= 2 && value.[0] = '"' && ends_with "\"" value
  then
    match J.of_string value with
    | Ok (J.Str s) -> Some (trim s)
    | _ -> None
  else if String.length value >= 2 && value.[0] = '\'' && ends_with "'" value
  then
    let inner = String.sub value 1 (String.length value - 2) in
    let buf = Buffer.create (String.length inner) in
    let rec go i =
      if i < String.length inner then
        if inner.[i] = '\'' && i + 1 < String.length inner
           && inner.[i + 1] = '\''
        then begin
          Buffer.add_char buf '\'';
          go (i + 2)
        end
        else begin
          Buffer.add_char buf inner.[i];
          go (i + 1)
        end
    in
    go 0;
    Some (trim (Buffer.contents buf))
  else
    (* plain scalar: strip a trailing comment *)
    let value =
      match find_sub value " #" 0 with
      | Some i -> trim (String.sub value 0 i)
      | None -> value
    in
    if value = "" then None else Some value

let parse_command_description raw_frontmatter =
  let lines = String.split_on_char '\n' raw_frontmatter in
  let rec go = function
    | [] -> None
    | line :: rest ->
        let line =
          if ends_with "\r" line then
            String.sub line 0 (String.length line - 1)
          else line
        in
        if line = "" || line.[0] = ' ' || line.[0] = '\t' || line.[0] = '#'
        then go rest
        else
          match String.index_opt line ':' with
          | None -> go rest
          | Some i ->
              let key = trim (String.sub line 0 i) in
              if key <> "description" then go rest
              else
                let raw =
                  String.sub line (i + 1) (String.length line - i - 1)
                in
                let raw_trimmed = trim raw in
                if raw_trimmed = "|" || raw_trimmed = ">" || raw_trimmed = "|-"
                   || raw_trimmed = ">-" || raw_trimmed = "|+"
                   || raw_trimmed = ">+"
                then
                  (* block scalar: following indented lines *)
                  let block =
                    let rec collect acc = function
                      | l :: ls
                        when l = "" || (String.length l > 0
                                        && (l.[0] = ' ' || l.[0] = '\t')) ->
                          collect (trim l :: acc) ls
                      | _ -> List.rev acc
                    in
                    collect [] rest
                  in
                  let joined =
                    String.concat
                      (if starts_with ">" raw_trimmed then " " else "\n")
                      (List.filter (fun l -> l <> "") block)
                  in
                  if trim joined = "" then None else Some (trim joined)
                else yaml_scalar raw
  in
  go lines

let parse_command_content content =
  let rest =
    if starts_with "---\n" content then
      Some (String.sub content 4 (String.length content - 4))
    else if starts_with "---\r\n" content then
      Some (String.sub content 5 (String.length content - 5))
    else None
  in
  match rest with
  | None -> { description = None; body = content }
  | Some rest -> (
      match frontmatter_end rest with
      | None -> { description = None; body = content }
      | Some (end_, body_start) ->
          { description =
              parse_command_description (String.sub rest 0 end_);
            body =
              String.sub rest body_start (String.length rest - body_start) })

let parse_command source_file =
  match read_file source_file with
  | Ok content -> Ok (parse_command_content content)
  | Error _ as e -> e

let command_skill_description document source_name mode =
  match document.description with
  | Some value when trim value <> "" -> Some value
  | _ -> (
      match mode with
      | Require_frontmatter -> None
      | Use_source_name_fallback ->
          Some (Printf.sprintf "Migrated source command `%s`" source_name))

let contains_numbered_argument_placeholder template =
  let n = String.length template in
  let rec go i =
    i + 1 < n
    && ((template.[i] = '$' && template.[i + 1] >= '0'
         && template.[i + 1] <= '9')
        || go (i + 1))
  in
  go 0

let has_unsupported_command_template_features template =
  contains_sub template "$ARGUMENTS"
  || contains_numbered_argument_placeholder template
  || (contains_sub template "{{" && contains_sub template "}}")
  || contains_sub template "!`" || contains_sub template "! `"
  || List.exists
       (fun token ->
         String.length token > 1 && token.[0] = '@')
       (split_whitespace template)

let command_skill_name source_name =
  slugify_name (command_skill_prefix ^ "-" ^ source_name)

let file_stem path =
  match path_basename path with
  | None -> None
  | Some base -> (
      match String.rindex_opt base '.' with
      | Some 0 -> Some base
      | Some i -> Some (String.sub base 0 i)
      | None -> Some base)

let extension_of path =
  match path_basename path with
  | None -> None
  | Some base -> (
      match String.rindex_opt base '.' with
      | Some i when i > 0 ->
          Some (String.sub base (i + 1) (String.length base - i - 1))
      | _ -> None)

let command_skill_name_if_supported source_name source_file document mode =
  if file_stem source_file = Some "README" then None
  else
    match command_skill_description document source_name mode with
    | None -> None
    | Some _ ->
        let name = command_skill_name source_name in
        if chars_count name > max_skill_name_len
           || has_unsupported_command_template_features document.body
        then None
        else Some name

let command_source_name source_commands source_file =
  if is_file source_commands then
    Option.value (file_stem source_file) ~default:""
  else
    let relative =
      if starts_with (source_commands ^ "/") source_file then
        String.sub source_file
          (String.length source_commands + 1)
          (String.length source_file - String.length source_commands - 1)
      else source_file
    in
    let without_extension =
      match String.rindex_opt relative '.' with
      | Some i
        when (match String.rindex_opt relative '/' with
              | Some slash -> i > slash
              | None -> true) ->
          String.sub relative 0 i
      | _ -> relative
    in
    String.concat "-"
      (List.filter (fun c -> c <> "" && c <> ".")
         (String.split_on_char '/' without_extension))

let rec collect_markdown_files dir files =
  if not (is_dir dir) then Ok files
  else
    match Sys.readdir dir with
    | exception Sys_error msg -> Error ("Other", msg)
    | names ->
        let rec go i acc =
          if i >= Array.length names then Ok acc
          else
            let path = path_join dir names.(i) in
            match Unix.lstat path with
            | exception Unix.Unix_error (err, _, _) ->
                Error (io_error_of_unix ("failed to inspect " ^ path) err)
            | st ->
                if st.Unix.st_kind = Unix.S_DIR then
                  match collect_markdown_files path acc with
                  | Ok acc -> go (i + 1) acc
                  | Error _ as e -> e
                else if st.Unix.st_kind = Unix.S_REG
                        && extension_of path = Some "md"
                then go (i + 1) (path :: acc)
                else go (i + 1) acc
        in
        go 0 files

let command_source_files source_commands =
  if is_file source_commands then
    Ok
      (if extension_of source_commands = Some "md" then [ source_commands ]
       else [])
  else
    match collect_markdown_files source_commands [] with
    | Ok files -> Ok (List.sort String.compare files)
    | Error _ as e -> e

let supported_command_sources source_commands mode =
  match command_source_files source_commands with
  | Error _ as e -> e
  | Ok files ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | source_file :: rest -> (
            match parse_command source_file with
            | Error _ as e -> e
            | Ok document ->
                let source_name =
                  command_source_name source_commands source_file
                in
                (match
                   command_skill_name_if_supported source_name source_file
                     document mode
                 with
                 | None -> go acc rest
                 | Some name ->
                     go ({ source_file; name; source_name } :: acc) rest))
      in
      go [] files

(* BTreeMap by name, then by source file; names with more than
   one distinct source file are dropped entirely. *)
let unique_command_sources sources =
  let by_name =
    List.fold_left
      (fun acc source ->
        let existing =
          Option.value (List.assoc_opt source.name acc) ~default:[]
        in
        let existing =
          (source.source_file, source.source_name)
          :: List.remove_assoc source.source_file existing
        in
        (source.name, existing) :: List.remove_assoc source.name acc)
      [] sources
  in
  by_name
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  |> List.filter_map (fun (name, source_files) ->
         match List.sort (fun (a, _) (b, _) -> String.compare a b) source_files with
         | [ (source_file, source_name) ] ->
             Some { source_file; name; source_name }
         | _ -> None)

let unique_supported_command_sources source_commands mode =
  match supported_command_sources source_commands mode with
  | Ok sources -> Ok (unique_command_sources sources)
  | Error _ as e -> e

let render_command_skill body name description source_name profile =
  let body = rewrite_terms (trim body) profile in
  let template_body =
    if body = "" then "No command template body was found." else body
  in
  Printf.sprintf
    "---\nname: %s\ndescription: %s\n---\n\n# %s\n\nUse this skill when \
     the user asks to run the migrated source command `%s`.\n\n## Command \
     Template\n\n%s\n"
    (yaml_string name)
    (yaml_string (rewrite_terms description profile))
    name source_name template_body

let import_command_sources sources target_skills profile size_limit =
  if sources = [] then Ok []
  else
    let rec go imported = function
      | [] -> Ok (List.rev imported)
      | source :: rest -> (
          match parse_command source.source_file with
          | Error _ as e -> e
          | Ok document ->
              let target_dir = path_join target_skills source.name in
              if exists target_dir then go imported rest
              else
                match
                  command_skill_description document source.source_name
                    profile.description_mode
                with
                | None -> go imported rest
                | Some description ->
                    let rendered =
                      render_command_skill document.body source.name
                        description source.source_name profile.rewrite
                    in
                    let too_large =
                      match size_limit with
                      | Max_bytes max_bytes ->
                          String.length rendered > max_bytes
                      | Unbounded -> false
                    in
                    if too_large then go imported rest
                    else
                      match create_dir_all target_dir with
                      | Error _ as e -> e
                      | Ok () -> (
                          match
                            write_file (path_join target_dir "SKILL.md")
                              rendered
                          with
                          | Error _ as e -> e
                          | Ok () -> go (source.name :: imported) rest))
    in
    go [] sources

let missing_command_names source_commands target_skills profile =
  match unique_supported_command_sources source_commands profile.description_mode with
  | Error _ as e -> e
  | Ok sources ->
      Ok
        (sources
        |> List.filter (fun source ->
               not (exists (path_join target_skills source.name)))
        |> List.map (fun source -> source.name))

let import_commands source_commands target_skills profile =
  if not (is_dir source_commands) then Ok []
  else
    match create_dir_all target_skills with
    | Error _ as e -> e
    | Ok () -> (
        match
          unique_supported_command_sources source_commands
            profile.description_mode
        with
        | Error _ as e -> e
        | Ok sources ->
            import_command_sources sources target_skills profile Unbounded)

(* ---------- manifest.rs: raw -> resolved ---------- *)

type manifest_paths = {
  skills : string list;
  onboarding_skill : string option;
  mcp_servers : J.t option;
  apps : string option;
  hooks : J.t option;
}

type plugin_manifest = {
  manifest_name : string;
  manifest_version : string option;
  manifest_description : string option;
  manifest_keywords : string list;
  manifest_paths : manifest_paths;
  manifest_interface : J.t option;
}

let manifest_json m =
  J.obj
    [ ("name", J.str m.manifest_name);
      ("version", opt_string_json m.manifest_version);
      ("description", opt_string_json m.manifest_description);
      ("keywords", J.arr (List.map J.str m.manifest_keywords));
      ( "paths",
        J.obj
          [ ("skills", J.arr (List.map J.str m.manifest_paths.skills));
            ( "onboarding_skill",
              opt_string_json m.manifest_paths.onboarding_skill );
            ( "mcp_servers",
              Option.value m.manifest_paths.mcp_servers ~default:J.Null );
            ("apps", opt_string_json m.manifest_paths.apps);
            ("hooks", Option.value m.manifest_paths.hooks ~default:J.Null) ]
      );
      ( "interface",
        Option.value m.manifest_interface ~default:J.Null ) ]

let json_value_type = function
  | J.Null -> "null"
  | J.Bool _ -> "boolean"
  | J.Num _ -> "number"
  | J.Str _ -> "string"
  | J.Arr _ -> "array"
  | J.Obj _ -> "object"

let warnings = ref ([] : string list)
let warn message = warnings := message :: !warnings
let take_warnings () =
  let ws = List.rev !warnings in
  warnings := [];
  ws

let infer_windows_convention root =
  (* file:///C:/... or a drive-letter path *)
  contains_sub root ":/"
  && (let i = Option.value (find_sub root ":/" 0) ~default:0 in
      i > 0
      && let c = root.[i - 1] in
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))

let join_uri root relative =
  if ends_with "/" root then root ^ relative else root ^ "/" ^ relative

let resolve_manifest_path plugin_root field_name path =
  match path with
  | None -> None
  | Some path ->
      if path = "" then None
      else if not (starts_with "./" path) then begin
        warn
          (Printf.sprintf
             "ignoring %s: path must start with `./` relative to plugin root"
             field_name);
        None
      end
      else
        let relative = String.sub path 2 (String.length path - 2) in
        if relative = "" then begin
          warn (Printf.sprintf "ignoring %s: path must not be `./`" field_name);
          None
        end
        else
          let windows = infer_windows_convention plugin_root in
          let components =
            if windows then
              String.split_on_char '/'
                (String.map (fun c -> if c = '\\' then '/' else c) relative)
            else String.split_on_char '/' relative
          in
          if List.mem ".." components then begin
            warn
              (Printf.sprintf "ignoring %s: path must not contain '..'"
                 field_name);
            None
          end
          else
            let has_windows_root =
              windows
              && (starts_with "\\" relative
                  || (String.length relative >= 2 && relative.[1] = ':'
                      && let c = relative.[0] in
                         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')))
            in
            if starts_with "/" relative || has_windows_root then begin
              warn
                (Printf.sprintf
                   "ignoring %s: path must stay within the plugin root"
                   field_name);
              None
            end
            else
              let resolved = join_uri plugin_root relative in
              if not (starts_with plugin_root resolved) then begin
                warn
                  (Printf.sprintf
                     "ignoring %s: path must stay within the plugin root"
                     field_name);
                None
              end
              else Some resolved

let resolve_manifest_paths plugin_root field_name paths =
  match paths with
  | None -> []
  | Some (J.Str path) -> (
      match resolve_manifest_path plugin_root field_name (Some path) with
      | Some resolved -> [ resolved ]
      | None -> [])
  | Some (J.Arr items) ->
      if List.for_all (function J.Str _ -> true | _ -> false) items then
        List.filter_map
          (fun item ->
            resolve_manifest_path plugin_root field_name (string_of_json item))
          items
      else begin
        warn
          (Printf.sprintf
             "ignoring %s: expected a string or string array; found %s"
             field_name
             (json_value_type (J.Arr items)));
        []
      end
  | Some other ->
      warn
        (Printf.sprintf
           "ignoring %s: expected a string or string array; found %s"
           field_name (json_value_type other));
      []

let resolve_manifest_hooks plugin_root hooks =
  match hooks with
  | None -> None
  | Some (J.Str path) -> (
      match resolve_manifest_path plugin_root "hooks" (Some path) with
      | Some resolved ->
          Some
            (J.obj
               [ ("kind", J.str "Paths");
                 ("paths", J.arr [ J.str resolved ]) ])
      | None -> None)
  | Some (J.Arr items)
    when List.for_all (function J.Str _ -> true | _ -> false) items ->
      let resolved =
        List.filter_map
          (fun item ->
            resolve_manifest_path plugin_root "hooks" (string_of_json item))
          items
      in
      if resolved = [] then None
      else
        Some
          (J.obj
             [ ("kind", J.str "Paths");
               ("paths", J.arr (List.map J.str resolved)) ])
  | Some (J.Obj _ as inline) ->
      Some (J.obj [ ("kind", J.str "Inline"); ("hooks", J.arr [ inline ]) ])
  | Some (J.Arr items)
    when List.for_all (function J.Obj _ -> true | _ -> false) items ->
      if items = [] then None
      else Some (J.obj [ ("kind", J.str "Inline"); ("hooks", J.arr items) ])
  | Some other ->
      warn
        (Printf.sprintf
           "ignoring hooks: expected a string, string array, object, or \
            object array; found %s"
           (json_value_type other));
      None

let resolve_manifest_mcp_servers plugin_root servers =
  match servers with
  | None -> None
  | Some (J.Str path) -> (
      match resolve_manifest_path plugin_root "mcpServers" (Some path) with
      | Some resolved ->
          Some (J.obj [ ("kind", J.str "Path"); ("path", J.str resolved) ])
      | None -> None)
  | Some (J.Obj _ as obj) ->
      Some
        (J.obj
           [ ("kind", J.str "Object"); ("object", J.str (J.to_string obj)) ])
  | Some other ->
      warn
        (Printf.sprintf "ignoring mcpServers: expected a string or object; \
                         found %s"
           (json_value_type other));
      None

let resolve_openai_onboarding_skill plugin_root extension =
  match extension with
  | None -> None
  | Some ext -> (
      match J.get_string "onboardingSkill" ext with
      | None -> None
      | Some path ->
          let stripped =
            if starts_with "./" path then
              String.sub path 2 (String.length path - 2)
            else path
          in
          resolve_manifest_path plugin_root
            "extensions[\"com.openai\"].onboardingSkill"
            (Some ("./" ^ stripped)))

let warn_invalid_default_prompt manifest_path field_name message =
  warn (Printf.sprintf "ignoring %s: %s (path %s)" field_name message manifest_path)

let resolve_default_prompt_str manifest_path field_name prompt =
  let prompt = String.concat " " (split_whitespace prompt) in
  if prompt = "" then begin
    warn_invalid_default_prompt manifest_path field_name
      "prompt must not be empty";
    None
  end
  else if chars_count prompt > max_default_prompt_len then begin
    warn_invalid_default_prompt manifest_path field_name
      (Printf.sprintf "prompt must be at most %d characters"
         max_default_prompt_len);
    None
  end
  else Some prompt

let resolve_default_prompts manifest_path value =
  match value with
  | None -> None
  | Some (J.Str prompt) -> (
      match
        resolve_default_prompt_str manifest_path "interface.defaultPrompt"
          prompt
      with
      | Some prompt -> Some [ prompt ]
      | None -> None)
  | Some (J.Arr items) ->
      let rec go prompts index = function
        | [] -> List.rev prompts
        | item :: rest ->
            if List.length prompts >= max_default_prompt_count then begin
              warn_invalid_default_prompt manifest_path
                "interface.defaultPrompt"
                (Printf.sprintf "maximum of %d prompts is supported"
                   max_default_prompt_count);
              List.rev prompts
            end
            else
              let field_name =
                Printf.sprintf "interface.defaultPrompt[%d]" index
              in
              (match item with
               | J.Str prompt -> (
                   match
                     resolve_default_prompt_str manifest_path field_name prompt
                   with
                   | Some prompt -> go (prompt :: prompts) (index + 1) rest
                   | None -> go prompts (index + 1) rest)
               | other ->
                   warn_invalid_default_prompt manifest_path field_name
                     (Printf.sprintf "expected a string, found %s"
                        (json_value_type other));
                   go prompts (index + 1) rest)
      in
      let prompts = go [] 0 items in
      if prompts = [] then None else Some prompts
  | Some other ->
      warn_invalid_default_prompt manifest_path "interface.defaultPrompt"
        (Printf.sprintf "expected a string or array of strings, found %s"
           (json_value_type other));
      None

let opt_string_field obj names =
  List.find_map (fun name -> J.get_string name obj) names

let resolve_interface plugin_root manifest_path interface =
  match interface with
  | None -> None
  | Some (J.Obj _ as obj) ->
      let display_name = opt_string_field obj [ "displayName" ] in
      let short_description = opt_string_field obj [ "shortDescription" ] in
      let long_description = opt_string_field obj [ "longDescription" ] in
      let developer_name = opt_string_field obj [ "developerName" ] in
      let category = opt_string_field obj [ "category" ] in
      let capabilities =
        string_list_of_json
          (Option.value (field "capabilities" obj) ~default:(J.arr []))
      in
      let website_url = opt_string_field obj [ "websiteUrl"; "websiteURL" ] in
      let privacy_policy_url =
        opt_string_field obj [ "privacyPolicyUrl"; "privacyPolicyURL" ]
      in
      let terms_of_service_url =
        opt_string_field obj [ "termsOfServiceUrl"; "termsOfServiceURL" ]
      in
      let default_prompt =
        resolve_default_prompts manifest_path (field "defaultPrompt" obj)
      in
      let brand_color = opt_string_field obj [ "brandColor" ] in
      let asset field_name names =
        resolve_manifest_path plugin_root field_name
          (opt_string_field obj names)
      in
      let composer_icon = asset "interface.composerIcon" [ "composerIcon" ] in
      let logo = asset "interface.logo" [ "logo" ] in
      let logo_dark = asset "interface.logoDark" [ "logoDark" ] in
      let screenshots =
        string_list_of_json
          (Option.value (field "screenshots" obj) ~default:(J.arr []))
        |> List.filter_map (fun shot ->
               resolve_manifest_path plugin_root "interface.screenshots"
                 (Some shot))
      in
      let has_fields =
        display_name <> None || short_description <> None
        || long_description <> None || developer_name <> None
        || category <> None || capabilities <> [] || website_url <> None
        || privacy_policy_url <> None || terms_of_service_url <> None
        || default_prompt <> None || brand_color <> None
        || composer_icon <> None || logo <> None || logo_dark <> None
        || screenshots <> []
      in
      if not has_fields then None
      else
        Some
          (J.obj
             [ ("display_name", opt_string_json display_name);
               ("short_description", opt_string_json short_description);
               ("long_description", opt_string_json long_description);
               ("developer_name", opt_string_json developer_name);
               ("category", opt_string_json category);
               ("capabilities", J.arr (List.map J.str capabilities));
               ("website_url", opt_string_json website_url);
               ("privacy_policy_url", opt_string_json privacy_policy_url);
               ("terms_of_service_url", opt_string_json terms_of_service_url);
               ( "default_prompt",
                 match default_prompt with
                 | None -> J.Null
                 | Some prompts -> J.arr (List.map J.str prompts) );
               ("brand_color", opt_string_json brand_color);
               ("composer_icon", opt_string_json composer_icon);
               ("logo", opt_string_json logo);
               ("logo_dark", opt_string_json logo_dark);
               ("screenshots", J.arr (List.map J.str screenshots)) ])
  | Some _ -> None

(* RawPluginManifest serde shape: unknown fields ignored, typed
   fields must match their declared type when present. *)
let raw_string_field obj name =
  match field name obj with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "invalid type for `%s`: expected a string" name)

let raw_string_list_field obj name =
  match field name obj with
  | None -> Ok []
  | Some (J.Arr items)
    when List.for_all (function J.Str _ -> true | _ -> false) items ->
      Ok (List.filter_map string_of_json items)
  | Some _ ->
      Error (Printf.sprintf "invalid type for `%s`: expected a sequence" name)

let resolve_raw_plugin_manifest plugin_root manifest_path raw =
  match raw with
  | J.Obj _ as obj -> (
      match
        ( raw_string_field obj "name", raw_string_field obj "version",
          raw_string_field obj "description",
          raw_string_list_field obj "keywords" )
      with
      | Ok raw_name, Ok version, Ok description, Ok keywords ->
          let raw_name = Option.value raw_name ~default:"" in
          let name =
            if trim raw_name = "" then
              Option.value (path_basename plugin_root) ~default:raw_name
            else raw_name
          in
          let version =
            match version with
            | None -> None
            | Some version ->
                let version = trim version in
                if version = "" then None else Some version
          in
          let extensions =
            Option.value (field "extensions" obj) ~default:J.Null
          in
          Ok
            { manifest_name = name;
              manifest_version = version;
              manifest_description = description;
              manifest_keywords = keywords;
              manifest_paths =
                { skills =
                    resolve_manifest_paths plugin_root "skills"
                      (field "skills" obj);
                  onboarding_skill =
                    resolve_openai_onboarding_skill plugin_root
                      (field codex_agent_plugin_extension_namespace
                         extensions);
                  mcp_servers =
                    resolve_manifest_mcp_servers plugin_root
                      (field "mcpServers" obj);
                  apps =
                    resolve_manifest_path plugin_root "apps"
                      (opt_string_field obj [ "apps" ]);
                  hooks =
                    resolve_manifest_hooks plugin_root (field "hooks" obj) };
              manifest_interface =
                resolve_interface plugin_root manifest_path
                  (field "interface" obj) }
      | Error message, _, _, _ | _, Error message, _, _
      | _, _, Error message, _ | _, _, _, Error message ->
          Error message)
  | _ -> Error "invalid type: expected struct RawPluginManifest"

let parse_legacy_plugin_manifest_uri plugin_root manifest_path contents =
  match J.of_string contents with
  | Error message -> Error message
  | Ok raw -> resolve_raw_plugin_manifest plugin_root manifest_path raw

(* ---------- agent_plugin_manifest.rs ---------- *)

let non_empty_trimmed value =
  let value = trim value in
  if value = "" then None else Some value

let is_valid_agent_plugin_name name =
  name <> "" && String.length name <= 64
  && not (contains_sub name "--")
  && not (contains_sub name "..")
  && (let ok = ref true in
      String.iter
        (fun c ->
          if not
               ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '.'
               || c = '-')
          then ok := false)
        name;
      !ok)
  && (let c = name.[0] in
      (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
  && (let c = name.[String.length name - 1] in
      (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))

let rec apply_codex_agent_plugin_extension resolved plugin_root source_path
    contents =
  match parse_legacy_plugin_manifest_uri plugin_root source_path contents with
  | Error _ as e -> e
  | Ok extension ->
      Ok
        { resolved with
          manifest_paths =
            { resolved.manifest_paths with
              apps = extension.manifest_paths.apps;
              hooks = extension.manifest_paths.hooks;
              onboarding_skill = extension.manifest_paths.onboarding_skill };
          manifest_interface =
            (if extension.manifest_interface <> None then
               extension.manifest_interface
             else resolved.manifest_interface) }

and parse_agent_plugin_manifest_uri plugin_root manifest_path contents overlay
    =
  match J.of_string contents with
  | Error message -> Error message
  | Ok (J.Obj fields) ->
      List.iter
        (fun (name, _) ->
          if not (List.mem name agent_plugin_fields) then
            warn
              (Printf.sprintf
                 "ignoring unknown Agent Plugins manifest field %s (path %s)"
                 name manifest_path))
        fields;
      let fields =
        List.filter (fun (name, _) -> List.mem name agent_plugin_fields) fields
      in
      let obj = J.obj fields in
      let obj =
        match field "extensions" obj with
        | Some (J.Obj _) | None -> obj
        | Some _ ->
            warn
              (Printf.sprintf
                 "ignoring non-object Agent Plugins `extensions` field \
                  (path %s)"
                 manifest_path);
            J.obj (List.remove_assoc "extensions" fields)
      in
      let codex_extension =
        match field "extensions" obj with
        | Some extensions -> (
            match field codex_agent_plugin_extension_namespace extensions with
            | Some (J.Obj _ as ext) -> Some ext
            | Some _ ->
                warn
                  (Printf.sprintf
                     "ignoring non-object Agent Plugins extension (path %s)"
                     manifest_path);
                None
            | None -> None)
        | None -> None
      in
      let null_field =
        List.find_opt
          (fun name -> field name obj = Some J.Null)
          [ "version"; "description"; "author"; "homepage"; "repository";
            "license" ]
      in
      (match null_field with
       | Some name ->
           Error
             (Printf.sprintf
                "Agent Plugins `%s` must use its declared type when present"
                name)
       | None ->
           let author_null =
             match field "author" obj with
             | Some author ->
                 List.find_opt
                   (fun name -> field name author = Some J.Null)
                   [ "name"; "email"; "url" ]
             | None -> None
           in
           (match author_null with
            | Some name ->
                Error
                  (Printf.sprintf
                     "Agent Plugins `author.%s` must be a string when present"
                     name)
            | None ->
                let onboarding_skill =
                  resolve_openai_onboarding_skill plugin_root codex_extension
                in
                let schema = J.get_string "$schema" obj in
                let name = J.get_string "name" obj in
                (match (schema, name) with
                 | None, _ ->
                     Error "missing field `$schema`"
                 | _, None -> Error "missing field `name`"
                 | Some schema, Some name ->
                     if not
                          (List.mem schema
                             R.supported_agent_plugin_schema_uris)
                     then
                       Error
                         (if starts_with R.agent_plugin_schema_prefix schema
                          then
                            Printf.sprintf
                              "unsupported Agent Plugins schema `%s`; \
                               supported schemas: `%s`"
                              schema R.agent_plugin_schema_uri
                          else
                            Printf.sprintf
                              "root `plugin.json` is not an Agent Plugins \
                               manifest; expected `$schema` `%s`"
                              R.agent_plugin_schema_uri)
                     else if not (is_valid_agent_plugin_name name) then
                       Error
                         (Printf.sprintf
                            "invalid Agent Plugins name `%s`; use lowercase \
                             letters, numbers, dots, or hyphens"
                            name)
                     else
                       let typed_string field_name =
                         match field field_name obj with
                         | None -> Ok None
                         | Some (J.Str s) -> Ok (Some s)
                         | Some _ ->
                             Error
                               (Printf.sprintf
                                  "invalid type for `%s`: expected a string"
                                  field_name)
                       in
                       (match
                          ( typed_string "version",
                            typed_string "description",
                            typed_string "homepage",
                            raw_string_list_field obj "keywords" )
                        with
                        | Ok version, Ok description, Ok homepage, Ok keywords
                          ->
                            let developer_name =
                              match field "author" obj with
                              | Some author -> J.get_string "name" author
                              | None -> None
                            in
                            let version =
                              Option.bind version non_empty_trimmed
                            in
                            let description =
                              Option.bind description non_empty_trimmed
                            in
                            let raw =
                              J.obj
                                [ ("name", J.str name);
                                  ("version", opt_string_json version);
                                  ( "description",
                                    opt_string_json description );
                                  ( "keywords",
                                    J.arr (List.map J.str keywords) );
                                  ("skills", J.str "./skills");
                                  ("mcpServers", J.str "./mcp.json");
                                  ( "interface",
                                    J.obj
                                      [ ("displayName", J.str name);
                                        ( "shortDescription",
                                          opt_string_json description );
                                        ( "longDescription",
                                          opt_string_json description );
                                        ( "developerName",
                                          opt_string_json
                                            (Option.bind developer_name
                                               non_empty_trimmed) );
                                        ("category", J.str "Other");
                                        ( "websiteUrl",
                                          opt_string_json
                                            (Option.bind homepage
                                               non_empty_trimmed) ) ] ) ]
                            in
                            (match
                               resolve_raw_plugin_manifest plugin_root
                                 manifest_path raw
                             with
                             | Error _ as e -> e
                             | Ok resolved -> (
                                 match codex_extension with
                                 | Some extension -> (
                                     match
                                       apply_codex_agent_plugin_extension
                                         resolved plugin_root manifest_path
                                         (J.to_string extension)
                                     with
                                     | Error _ as e -> e
                                     | Ok applied ->
                                         Ok
                                           { applied with
                                             manifest_paths =
                                               { applied.manifest_paths with
                                                 onboarding_skill } })
                                 | None -> (
                                     match overlay with
                                     | Some (overlay_path, overlay_contents)
                                       -> (
                                         match
                                           apply_codex_agent_plugin_extension
                                             resolved plugin_root overlay_path
                                             overlay_contents
                                         with
                                         | Error _ as e -> e
                                         | Ok applied ->
                                             Ok
                                               { applied with
                                                 manifest_paths =
                                                   { applied.manifest_paths
                                                     with
                                                     hooks = None } })
                                     | None -> Ok resolved)))
                        | Error message, _, _, _ | _, Error message, _, _
                        | _, _, Error message, _ | _, _, _, Error message ->
                            Error message))))
  | Ok _ ->
      Error "Agent Plugins root `plugin.json` must contain a JSON object"

let parse_resolved_plugin_manifest_uri plugin_root manifest_path contents
    overlay =
  let root_manifest_path =
    join_uri plugin_root agent_plugin_manifest_relative_path
  in
  if manifest_path = root_manifest_path then
    parse_agent_plugin_manifest_uri plugin_root manifest_path contents overlay
  else parse_legacy_plugin_manifest_uri plugin_root manifest_path contents

(* ---------- utils/plugins discovery + manifest_cache.rs ---------- *)

let find_plugin_manifest_path plugin_root =
  let agent_manifest_path =
    path_join plugin_root agent_plugin_manifest_relative_path
  in
  let agent_result =
    match Unix.lstat agent_manifest_path with
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> `Continue
    | exception Unix.Unix_error _ -> `None
    | st ->
        if st.Unix.st_kind = Unix.S_LNK || st.Unix.st_kind <> Unix.S_REG then
          `None
        else
          (match read_file agent_manifest_path with
           | Ok contents
             when R.agent_plugin_schema_status contents <> R.Unrelated ->
               `Some agent_manifest_path
           | _ -> `Continue)
  in
  match agent_result with
  | `Some path -> Some path
  | `None -> None
  | `Continue ->
      let rec go = function
        | [] -> None
        | relative :: rest ->
            let manifest_path = path_join plugin_root relative in
            (match path_parent manifest_path with
             | None -> None
             | Some parent -> (
                 match Unix.lstat parent with
                 | exception Unix.Unix_error (Unix.ENOENT, _, _) -> go rest
                 | exception Unix.Unix_error _ -> None
                 | st when st.Unix.st_kind <> Unix.S_DIR -> None
                 | _ -> (
                     match Unix.lstat manifest_path with
                     | exception Unix.Unix_error (Unix.ENOENT, _, _) -> go rest
                     | exception Unix.Unix_error _ -> None
                     | st when st.Unix.st_kind = Unix.S_REG ->
                         Some manifest_path
                     | _ -> None)))
      in
      go discoverable_plugin_manifest_paths

type manifest_format = Legacy | Agent_plugin

let format_name = function Legacy -> "Legacy" | Agent_plugin -> "AgentPlugin"

type loaded_manifest = { loaded : plugin_manifest; format : manifest_format }

let loaded_json loaded =
  J.obj
    [ ("manifest", manifest_json loaded.loaded);
      ("format", J.str (format_name loaded.format)) ]

(* ManifestCache: digest-keyed entries, recency-ordered, bounded.
   Disabled caches parse directly. *)
type cache_entry = {
  contents_digest : string;
  overlay_digest : (string * string) option;
  cached : plugin_manifest;
}

let manifest_cache_state : ((string * string) * cache_entry) list ref = ref []
let manifest_cache_enabled = ref false

let sha256_hex s =
  let digest = Codex_encoding_utilities.sha256 s in
  let buf = Buffer.create 64 in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  Buffer.contents buf

let cache_parse plugin_root manifest_path contents overlay parse =
  if not !manifest_cache_enabled then parse ()
  else
    let input_len =
      String.length contents
      + (match overlay with Some (_, c) -> String.length c | None -> 0)
    in
    let key = (plugin_root, manifest_path) in
    if input_len > manifest_cache_max_input_len then begin
      manifest_cache_state := List.remove_assoc key !manifest_cache_state;
      parse ()
    end
    else
      let previous = List.assoc_opt key !manifest_cache_state in
      manifest_cache_state := List.remove_assoc key !manifest_cache_state;
      let contents_digest = sha256_hex contents in
      let overlay_digest =
        Option.map (fun (path, c) -> (path, sha256_hex c)) overlay
      in
      match previous with
      | Some entry
        when entry.contents_digest = contents_digest
             && entry.overlay_digest = overlay_digest ->
          manifest_cache_state := (key, entry) :: !manifest_cache_state;
          Ok entry.cached
      | _ -> (
          match parse () with
          | Error _ as e -> e
          | Ok manifest ->
              let state = !manifest_cache_state in
              let state =
                if List.length state >= manifest_cache_capacity then
                  (* drop least-recently-used (tail) *)
                  let rec drop_last = function
                    | [] -> []
                    | [ _ ] -> []
                    | x :: xs -> x :: drop_last xs
                  in
                  drop_last state
                else state
              in
              manifest_cache_state :=
                (key, { contents_digest; overlay_digest; cached = manifest })
                :: state;
              Ok manifest)

let parse_resolved_plugin_manifest plugin_root manifest_path contents overlay =
  cache_parse plugin_root manifest_path contents overlay (fun () ->
      parse_resolved_plugin_manifest_uri plugin_root manifest_path contents
        overlay)

let load_from_path plugin_root manifest_path =
  match read_file manifest_path with
  | Error _ -> None
  | Ok contents ->
      let is_agent_plugin =
        manifest_path
        = path_join plugin_root agent_plugin_manifest_relative_path
      in
      let overlay =
        if is_agent_plugin then
          let overlay_path =
            path_join plugin_root ".codex-plugin/plugin.json"
          in
          match read_file overlay_path with
          | Ok overlay_contents -> Some (overlay_path, overlay_contents)
          | Error _ -> None
        else None
      in
      (match
         parse_resolved_plugin_manifest plugin_root manifest_path contents
           overlay
       with
       | Ok manifest ->
           Some
             { loaded = manifest;
               format = (if is_agent_plugin then Agent_plugin else Legacy) }
       | Error err ->
           warn
             (Printf.sprintf "failed to parse plugin manifest: %s (path %s)"
                err manifest_path);
           None)

let load_plugin_manifest_with_format plugin_root =
  (* ManifestCache::disabled().load *)
  let previous = !manifest_cache_enabled in
  manifest_cache_enabled := false;
  let result =
    match find_plugin_manifest_path plugin_root with
    | None -> None
    | Some manifest_path -> load_from_path plugin_root manifest_path
  in
  manifest_cache_enabled := previous;
  result

let load_plugin_manifest plugin_root =
  Option.map (fun loaded -> loaded.loaded)
    (load_plugin_manifest_with_format plugin_root)

let is_agent_plugin_manifest plugin_root =
  match load_plugin_manifest_with_format plugin_root with
  | Some loaded -> loaded.format = Agent_plugin
  | None -> false

let load_plugin_command_paths plugin_root =
  match find_plugin_manifest_path plugin_root with
  | None -> Ok None
  | Some manifest_path -> (
      match read_file manifest_path with
      | Error _ as e -> e
      | Ok contents -> (
          match J.of_string contents with
          | Error message -> Error ("InvalidData", message)
          | Ok raw -> (
              match field "commands" raw with
              | None -> Ok None
              | Some commands ->
                  let resolved =
                    resolve_manifest_paths plugin_root "commands"
                      (Some commands)
                  in
                  Ok (Some resolved))))

let migrated_command_skills_root plugin_root =
  path_join (path_join plugin_root ".codex-plugin") "migrated-command-skills"

let plugin_command_sources plugin_root =
  match load_plugin_command_paths plugin_root with
  | Error _ as e -> e
  | Ok command_paths ->
      let command_paths =
        Option.value command_paths
          ~default:[ path_join plugin_root plugin_commands_dir ]
      in
      let rec go acc = function
        | [] -> Ok (unique_command_sources (List.concat (List.rev acc)))
        | command_path :: rest -> (
            match
              supported_command_sources command_path Require_frontmatter
            with
            | Error _ as e -> e
            | Ok sources -> go (sources :: acc) rest)
      in
      go [] command_paths

let migrate_plugin_commands plugin_root =
  let absolute_plugin_root = absolutize plugin_root in
  let target_skills = migrated_command_skills_root absolute_plugin_root in
  let removal =
    if is_dir target_skills then remove_dir_all target_skills
    else if exists target_skills then remove_file target_skills
    else Ok ()
  in
  match removal with
  | Error _ as e -> e
  | Ok () -> (
      match plugin_command_sources plugin_root with
      | Error _ as e -> e
      | Ok sources -> (
          match
            import_command_sources sources target_skills
              plugin_migration_profile
              (Max_bytes max_migrated_command_skill_bytes)
          with
          | Ok _ -> Ok ()
          | Error _ as e -> e))

(* ---------- JSON adapters (registry entries) ---------- *)

let with_warnings result =
  let ws = take_warnings () in
  match result with
  | J.Obj fields when ws <> [] ->
      J.obj (fields @ [ ("warnings", J.arr (List.map J.str ws)) ])
  | other -> other

let count_missing_commands_with_profile_json ~source_commands ~target_skills
    ~profile =
  let profile = migration_profile_of_json profile in
  result_json
    (match
       missing_command_names (path_param source_commands)
         (path_param target_skills) profile
     with
     | Ok names -> Ok (J.int (List.length names))
     | Error _ as e -> e)

let missing_command_names_with_profile_json ~source_commands ~target_skills
    ~profile =
  let profile = migration_profile_of_json profile in
  result_json
    (match
       missing_command_names (path_param source_commands)
         (path_param target_skills) profile
     with
     | Ok names -> Ok (J.arr (List.map J.str names))
     | Error _ as e -> e)

let import_commands_with_profile_json ~source_commands ~target_skills ~profile
    =
  let profile = migration_profile_of_json profile in
  result_json
    (match
       import_commands (path_param source_commands) (path_param target_skills)
         profile
     with
     | Ok names -> Ok (J.arr (List.map J.str names))
     | Error _ as e -> e)

let migrate_plugin_commands_json ~plugin_root =
  unit_result_json (migrate_plugin_commands (path_param plugin_root))

let load_from_path_json ~plugin_root ~manifest_path =
  (match injected "cache_enabled" [ plugin_root; manifest_path ] with
   | Some (J.Bool enabled) -> manifest_cache_enabled := enabled
   | _ -> ());
  let result =
    load_from_path (path_param plugin_root) (path_param manifest_path)
  in
  with_warnings
    (match result with None -> J.Null | Some loaded -> loaded_json loaded)

let with_case_sensitive_term_variants_json ~term_variants =
  let self_profile =
    match injected "self" [ term_variants ] with
    | Some self -> rewrite_profile_of_json self
    | None -> (
        match injected "profile" [ term_variants ] with
        | Some profile -> rewrite_profile_of_json profile
        | None -> !current_rewrite_profile)
  in
  let variants =
    match term_variants with
    | J.Arr _ -> string_list_of_json term_variants
    | J.Obj _ ->
        string_list_of_json
          (Option.value (field "term_variants" term_variants)
             ~default:(J.arr []))
    | _ -> []
  in
  let updated =
    { self_profile with case_sensitive_term_variants = variants }
  in
  current_rewrite_profile := updated;
  rewrite_profile_json updated

let rewrite_terms_json ~content ~profile =
  J.str
    (rewrite_terms (contents_param content) (rewrite_profile_of_json profile))

let slugify_name_json ~value = J.str (slugify_name (string_param [] value))
let yaml_string_json ~value = J.str (yaml_string (string_param [] value))

let overlay_of_json overlay =
  match overlay with
  | J.Null -> None
  | J.Obj _ -> (
      match (J.get_string "path" overlay, J.get_string "contents" overlay) with
      | Some path, Some contents -> Some (path, contents)
      | _ -> (
          match field "overlay" overlay with
          | Some inner -> (
              match
                (J.get_string "path" inner, J.get_string "contents" inner)
              with
              | Some path, Some contents -> Some (path, contents)
              | _ -> None)
          | None -> None))
  | _ -> None

let manifest_result_json = function
  | Ok manifest -> with_warnings (ok_value (manifest_json manifest))
  | Error message ->
      with_warnings (io_error "InvalidData" message)

let parse_agent_plugin_manifest_uri_json ~plugin_root ~manifest_path ~contents
    ~overlay =
  manifest_result_json
    (parse_agent_plugin_manifest_uri (path_param plugin_root)
       (path_param manifest_path) (contents_param contents)
       (overlay_of_json overlay))

let is_agent_plugin_manifest_json ~plugin_root =
  J.bool (is_agent_plugin_manifest (path_param plugin_root))

let load_plugin_command_paths_json ~plugin_root =
  result_json
    (match load_plugin_command_paths (path_param plugin_root) with
     | Ok None -> Ok J.Null
     | Ok (Some paths) -> Ok (J.arr (List.map J.str paths))
     | Error _ as e -> e)

let load_plugin_manifest_with_format_json ~plugin_root =
  let result = load_plugin_manifest_with_format (path_param plugin_root) in
  with_warnings
    (match result with None -> J.Null | Some loaded -> loaded_json loaded)

let parse_plugin_manifest_json ~plugin_root ~manifest_path ~contents =
  (* parse_resolved_plugin_manifest with a disabled cache *)
  let previous = !manifest_cache_enabled in
  manifest_cache_enabled := false;
  let result =
    parse_resolved_plugin_manifest (path_param plugin_root)
      (path_param manifest_path) (contents_param contents) None
  in
  manifest_cache_enabled := previous;
  manifest_result_json result

let parse_plugin_manifest_uri_json ~plugin_root ~manifest_path ~contents =
  manifest_result_json
    (parse_resolved_plugin_manifest_uri (path_param plugin_root)
       (path_param manifest_path) (contents_param contents) None)

let parse_resolved_plugin_manifest_uri_json ~plugin_root ~manifest_path
    ~contents ~overlay =
  manifest_result_json
    (parse_resolved_plugin_manifest_uri (path_param plugin_root)
       (path_param manifest_path) (contents_param contents)
       (overlay_of_json overlay))
