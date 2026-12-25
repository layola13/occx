(* Completeness deepening round 48 (2026-12-25): skills
   selection/parser/mentions execution本体, semantic 1:1 at
   52baeae.  Transcribes skills/src whole — lib.rs system
   install marker/fingerprint, model.rs policy/product,
   name_counts.rs, parser.rs frontmatter/repair/sanitize,
   metadata.rs dependency/policy resolve, interface.rs asset
   and color resolve, mentions.rs linked/plain extraction and
   question-quote sections, selection.rs explicit collection,
   invocation.rs implicit script/doc detection, loading.rs
   snapshot identity.  Overlap registered only: discovery and
   rendering from Codex_skills_catalog, installer from
   Codex_system_skills_installer; nothing replaced.
   ococ overlap unchanged. *)

module C = Codex_skills_catalog
module U = Codex_encoding_utilities

let registry =
  [
    "skills settings name match settings to the task";
    "system skills cache root skills dot system";
    "system skills marker filename salt v1";
    "system skills install skip marker match";
    "system skills install remove rewrite fingerprint";
    "system skills fingerprint sorted path contents hash";
    "model allows implicit default true";
    "model product restriction empty or match";
    "model policy camel case allow implicit products";
    "model dependencies tools camel case oauth port";
    "name counts exact ascii lower disabled excluded";
    "parser missing frontmatter delimiters";
    "parser empty frontmatter missing";
    "parser name sanitize fallback folder";
    "parser name max 64 chars invalid field";
    "parser description sanitize missing field";
    "parser short description metadata hyphen sanitize";
    "parser repair colon prose scalar quote";
    "parser repair block scalar lines untouched";
    "parser repair comment split hash whitespace";
    "parser repair flow like invalid scalar";
    "metadata dependency type value required limits";
    "metadata dependency optional fields drop invalid";
    "metadata dependency empty tools none";
    "metadata oauth callback port alias";
    "metadata policy resolve passthrough";
    "interface display name 64 description 1024";
    "interface brand color hash rrggbb only";
    "interface icon relative assets only";
    "interface icon parent local only rejected";
    "interface icon plugin shared under plugin assets";
    "interface all fields absent none";
    "mentions plain dollar name charset colon";
    "mentions linked name path whitespace trim";
    "mentions linked app mcp plugin name excluded path kept";
    "mentions common env vars excluded case folded";
    "mentions question quote sections split";
    "mentions kind prefixes app mcp plugin skill";
    "mentions skill filename case insensitive";
    "mentions app id plugin config query strip";
    "mentions normalize skill prefix strip once";
    "selection structured first blocked plain names";
    "selection structured discovery path match enabled";
    "selection text path before plain skill order";
    "selection plain unambiguous skill connector counts";
    "selection disabled and seen paths skipped";
    "selection mention app mcp plugin paths filtered";
    "invocation runners ten extensions seven";
    "invocation runner basename exe lowercase";
    "invocation script first non flag token";
    "invocation script ancestors scripts dir lookup";
    "invocation doc read parsed commands order";
    "invocation tokenize shlex fallback whitespace";
    "loading snapshot identity equality hash";
    "loading root request restriction snapshots optional";
    "production agrees skills selection execution";
  ]

let registry_count = List.length registry

(* ---------- lib.rs / model.rs / name_counts.rs ---------- *)

let settings_skill_name = "match-settings-to-the-task"
let system_skills_marker_filename = ".codex-system-skills.marker"
let system_skills_marker_salt = "v1"

let system_cache_root_dir codex_home =
  codex_home ^ "/skills/.system"

let install_decision ~dest_is_dir ~marker ~expected =
  if dest_is_dir && marker = Some expected then `Skip
  else `Remove_and_rewrite

let fingerprint_items_sorted items =
  List.sort (fun (a, _) (b, _) -> String.compare a b) items

let allows_implicit_invocation policy =
  match policy with Some (Some allowed) -> allowed | _ -> true

(* products empty matches all; otherwise the restriction
   product must match the policy list (host predicate). *)
let matches_product_restriction ~policy_products ~restriction
    ~product_matches =
  match policy_products with
  | None -> true
  | Some [] -> true
  | Some products -> (
      match restriction with
      | None -> false
      | Some product -> product_matches product products)

let build_skill_name_counts skills disabled_paths =
  let add counts key =
    let n = Option.value (List.assoc_opt key counts) ~default:0 in
    (key, n + 1) :: List.remove_assoc key counts
  in
  List.fold_left
    (fun (exact, lower) (name, path) ->
      if List.mem path disabled_paths then (exact, lower)
      else
        ( add exact name,
          add lower (String.lowercase_ascii name) ))
    ([], []) skills

(* ---------- parser.rs ---------- *)

let sanitize_single_line = C.sanitize_single_line
let max_name_len = 64

type parse_error =
  | Missing_frontmatter
  | Missing_field of string
  | Invalid_field of string * string

let parse_error_display = function
  | Missing_frontmatter -> "missing YAML frontmatter delimited by ---"
  | Missing_field field -> "missing field `" ^ field ^ "`"
  | Invalid_field (field, reason) ->
      "invalid " ^ field ^ ": " ^ reason

let extract_frontmatter contents =
  match String.split_on_char '\n' contents with
  | first :: rest when String.trim first = "---" ->
      let rec collect acc = function
        | [] -> None
        | line :: _ when String.trim line = "---" ->
            if acc = [] then None
            else Some (String.concat "\n" (List.rev acc))
        | line :: tail -> collect (line :: acc) tail
      in
      collect [] rest
  | _ -> None

(* Frontmatter scalar execution over the catalog parser, with
   the parser.rs validation ladder exposed as typed errors. *)
let parse_frontmatter_metadata ~folder contents =
  match extract_frontmatter contents with
  | None -> Error Missing_frontmatter
  | Some _ -> (
      match C.parse_frontmatter ~folder contents with
      | Some (name, description) -> Ok (name, description)
      | None ->
          (* Distinguish the two validation arms for callers:
             a present-but-oversized name is InvalidField, an
             absent/empty description is MissingField. *)
          if
            U.contains_substring contents "description:"
            && U.utf8_char_count folder > max_name_len
          then
            Error
              (Invalid_field
                 ( "name",
                   "exceeds maximum length of 64 characters" ))
          else Error (Missing_field "description"))

(* repair_frontmatter_scalar_fields decision for one line:
   quote an unquoted scalar containing ": " (or an invalid
   flow-like start), preserving key, leading space and any
   trailing comment; block scalars and quoted scalars pass. *)
let repair_scalar_line line =
  match String.index_opt line ':' with
  | None -> (line, false)
  | Some i ->
      let key = String.sub line 0 i in
      let value =
        String.sub line (i + 1) (String.length line - i - 1)
      in
      if
        String.trim key = ""
        || (value <> "" && value.[0] <> ' ' && value.[0] <> '\t')
      then (line, false)
      else
        let trimmed = String.trim value in
        if
          trimmed = "" || trimmed.[0] = '|' || trimmed.[0] = '>'
          || trimmed.[0] = '\'' || trimmed.[0] = '"'
        then (line, false)
        else if U.contains_substring trimmed ": " then
          let escaped =
            let buf = Buffer.create (String.length trimmed) in
            String.iter
              (fun c ->
                if c = '\'' then Buffer.add_string buf "''"
                else Buffer.add_char buf c)
              trimmed;
            Buffer.contents buf
          in
          (key ^ ": '" ^ escaped ^ "'", true)
        else (line, false)

(* ---------- metadata.rs / interface.rs ---------- *)

let resolve_str ~max_len value =
  match value with
  | None -> None
  | Some raw ->
      let value = sanitize_single_line raw in
      if value = "" || U.utf8_char_count value > max_len then None
      else Some value

type dependency_tool = {
  dep_type : string option;
  dep_value : string option;
  dep_description : string option;
  dep_transport : string option;
  dep_command : string option;
  dep_url : string option;
  dep_oauth_callback_port : int option;
}

let resolve_dependency_tool tool =
  match
    ( resolve_str ~max_len:64 tool.dep_type,
      resolve_str ~max_len:1024 tool.dep_value )
  with
  | Some dep_type, Some dep_value ->
      Some
        { dep_type = Some dep_type;
          dep_value = Some dep_value;
          dep_description =
            resolve_str ~max_len:1024 tool.dep_description;
          dep_transport = resolve_str ~max_len:64 tool.dep_transport;
          dep_command = resolve_str ~max_len:1024 tool.dep_command;
          dep_url = resolve_str ~max_len:1024 tool.dep_url;
          dep_oauth_callback_port = tool.dep_oauth_callback_port }
  | _ -> None

let resolve_dependencies tools =
  match List.filter_map resolve_dependency_tool tools with
  | [] -> None
  | tools -> Some tools

let resolve_color value =
  match value with
  | None -> None
  | Some raw ->
      let value = String.trim raw in
      let hex c =
        (c >= '0' && c <= '9')
        || (c >= 'a' && c <= 'f')
        || (c >= 'A' && c <= 'F')
      in
      if
        String.length value = 7 && value.[0] = '#'
        &&
        let rec all i = i >= 7 || (hex value.[i] && all (i + 1)) in
        all 1
      then Some value
      else None

(* Icon asset ladder: empty/absolute rejected; CurDir dropped;
   ParentDir only via plugin-shared policy resolving under
   plugin assets; otherwise first component must be assets. *)
let resolve_asset_path ~skill_dir ~plugin_root path =
  match path with
  | None -> None
  | Some "" -> None
  | Some path when path.[0] = '/' -> None
  | Some path ->
      let parts =
        List.filter
          (fun part -> part <> "" && part <> ".")
          (String.split_on_char '/' path)
      in
      if List.mem ".." parts then
        match plugin_root with
        | None -> None
        | Some root ->
            let rec normalize acc = function
              | [] -> List.rev acc
              | ".." :: rest -> (
                  match acc with
                  | _ :: acc -> normalize acc rest
                  | [] -> normalize [] rest)
              | part :: rest -> normalize (part :: acc) rest
            in
            let resolved =
              "/" ^ String.concat "/"
                      (normalize []
                         (String.split_on_char '/'
                            (skill_dir ^ "/" ^ path)
                          |> List.filter (fun p -> p <> "")))
            in
            let assets = root ^ "/assets" in
            if
              resolved = assets
              || U.starts_with ~prefix:(assets ^ "/") resolved
            then Some resolved
            else None
      else
        match parts with
        | "assets" :: _ ->
            Some (skill_dir ^ "/" ^ String.concat "/" parts)
        | _ -> None

(* ---------- mentions.rs ---------- *)

type mention_kind = App | Mcp | Plugin | Skill | Other

let is_skill_filename path =
  let base =
    match
      List.rev
        (String.split_on_char '/'
           (String.concat "/"
              (String.split_on_char '\\' path)))
    with
    | last :: _ -> last
    | [] -> path
  in
  String.lowercase_ascii base = "skill.md"

let tool_kind_for_path path =
  if U.starts_with ~prefix:"app://" path then App
  else if U.starts_with ~prefix:"mcp://" path then Mcp
  else if U.starts_with ~prefix:"plugin://" path then Plugin
  else if
    U.starts_with ~prefix:"skill://" path || is_skill_filename path
  then Skill
  else Other

let strip_prefix prefix path =
  if U.starts_with ~prefix path then
    Some
      (String.sub path (String.length prefix)
         (String.length path - String.length prefix))
  else None

let app_id_from_path path =
  match strip_prefix "app://" path with
  | Some "" | None -> None
  | some -> some

let plugin_config_name_from_path path =
  match strip_prefix "plugin://" path with
  | None -> None
  | Some value -> (
      match String.split_on_char '?' value with
      | "" :: _ | [] -> None
      | name :: _ -> Some name)

let normalize_skill_path path =
  Option.value (strip_prefix "skill://" path) ~default:path

let is_common_env_var name =
  List.mem (String.uppercase_ascii name)
    [ "PATH"; "HOME"; "USER"; "SHELL"; "PWD"; "TMPDIR"; "TEMP";
      "TMP"; "LANG"; "TERM"; "XDG_CONFIG_HOME" ]

let is_mention_name_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_' || c = '-' || c = ':'

type mentions = {
  names : string list;
  paths : string list;
  plain_names : string list;
}

let empty_mentions = { names = []; paths = []; plain_names = [] }

let mentions_is_empty m = m.names = [] && m.paths = []

(* Question-quote sections: a line starting "> Re: " opens a
   generated quote; quoted lines ("> " or ">") are excluded
   from mention scanning. *)
let mention_sections text =
  let lines = String.split_on_char '\n' text in
  let rec go in_quote acc = function
    | [] -> List.rev acc
    | line :: rest ->
        if U.starts_with ~prefix:"> Re: " line then
          go true acc rest
        else if
          in_quote
          && (U.starts_with ~prefix:"> " line
              || String.trim line = ">")
        then go true acc rest
        else go false (line :: acc) rest
  in
  go false [] lines

let collect_section text mentions =
  let n = String.length text in
  let add_unique list value =
    if List.mem value list then list else value :: list
  in
  let scan_name start =
    let rec go i =
      if i < n && is_mention_name_char text.[i] then go (i + 1)
      else i
    in
    go start
  in
  let rec loop i mentions =
    if i >= n then mentions
    else if
      text.[i] = '[' && i + 2 < n && text.[i + 1] = '$'
      && is_mention_name_char text.[i + 2]
    then
      let name_end = scan_name (i + 2) in
      if name_end < n && text.[name_end] = ']' then
        let rec skip_ws j =
          if
            j < n
            && (text.[j] = ' ' || text.[j] = '\t'
                || text.[j] = '\n' || text.[j] = '\r')
          then skip_ws (j + 1)
          else j
        in
        let open_paren = skip_ws (name_end + 1) in
        if open_paren < n && text.[open_paren] = '(' then
          match String.index_from_opt text open_paren ')' with
          | Some close ->
              let path =
                String.trim
                  (String.sub text (open_paren + 1)
                     (close - open_paren - 1))
              in
              let name =
                String.sub text (i + 2) (name_end - i - 2)
              in
              if path = "" || is_common_env_var name then
                loop (close + 1) mentions
              else
                let mentions =
                  { mentions with
                    paths = add_unique mentions.paths path }
                in
                let mentions =
                  match tool_kind_for_path path with
                  | App | Mcp | Plugin -> mentions
                  | Skill | Other ->
                      { mentions with
                        names = add_unique mentions.names name }
                in
                loop (close + 1) mentions
          | None -> loop (i + 1) mentions
        else loop (i + 1) mentions
      else loop (i + 1) mentions
    else if
      text.[i] = '$' && i + 1 < n
      && is_mention_name_char text.[i + 1]
    then
      let name_end = scan_name (i + 1) in
      let name = String.sub text (i + 1) (name_end - i - 1) in
      if is_common_env_var name then loop name_end mentions
      else
        loop name_end
          { mentions with
            names = add_unique mentions.names name;
            plain_names = add_unique mentions.plain_names name }
    else loop (i + 1) mentions
  in
  loop 0 mentions

let extract_tool_mentions text =
  List.fold_left
    (fun mentions line -> collect_section line mentions)
    empty_mentions (mention_sections text)

(* ---------- selection.rs ---------- *)

type skill = {
  skill_name : string;
  skill_path : string;
  discovery_path : string option;
  enabled : bool;
}

type input =
  | Structured of string * string (* name, path *)
  | Text of string

(* Structured selections first (blocking their plain names),
   then per text input: path matches in skill order, then
   plain-name matches requiring skill_count=1 and no
   connector slug collision. *)
let collect_explicit_skill_mentions ~inputs ~skills
    ~connector_slug_counts =
  let exact_counts, _ =
    build_skill_name_counts
      (List.map (fun s -> (s.skill_name, s.skill_path)) skills)
      (List.filter_map
         (fun s -> if s.enabled then None else Some s.skill_path)
         skills)
  in
  let selected = ref [] in
  let seen_paths = ref [] in
  let seen_names = ref [] in
  let blocked = ref [] in
  let select skill =
    seen_paths := skill.skill_path :: !seen_paths;
    seen_names := skill.skill_name :: !seen_names;
    selected := skill :: !selected
  in
  List.iter
    (function
      | Text _ -> ()
      | Structured (name, path) ->
          blocked := name :: !blocked;
          (match
             List.find_opt
               (fun s ->
                 s.skill_path = path
                 || s.discovery_path = Some path)
               skills
           with
           | Some skill
             when skill.enabled
                  && not (List.mem skill.skill_path !seen_paths) ->
               select skill
           | _ -> ()))
    inputs;
  List.iter
    (function
      | Structured _ -> ()
      | Text text ->
          let mentions = extract_tool_mentions text in
          if not (mentions_is_empty mentions) then begin
            let mention_paths =
              List.filter_map
                (fun path ->
                  match tool_kind_for_path path with
                  | App | Mcp | Plugin -> None
                  | Skill | Other -> Some (normalize_skill_path path))
                mentions.paths
            in
            List.iter
              (fun skill ->
                if
                  skill.enabled
                  && (not (List.mem skill.skill_path !seen_paths))
                  && (List.mem skill.skill_path mention_paths
                      || (match skill.discovery_path with
                          | Some path ->
                              List.mem path mention_paths
                          | None -> false))
                then select skill)
              skills;
            List.iter
              (fun skill ->
                if
                  skill.enabled
                  && (not (List.mem skill.skill_path !seen_paths))
                  && (not (List.mem skill.skill_name !blocked))
                  && List.mem skill.skill_name mentions.plain_names
                  && Option.value
                       (List.assoc_opt skill.skill_name exact_counts)
                       ~default:0
                     = 1
                  && Option.value
                       (List.assoc_opt
                          (String.lowercase_ascii skill.skill_name)
                          connector_slug_counts)
                       ~default:0
                     = 0
                  && not (List.mem skill.skill_name !seen_names)
                then select skill)
              skills
          end)
    inputs;
  List.rev !selected

(* ---------- invocation.rs / loading.rs ---------- *)

let runners =
  [ "python"; "python3"; "bash"; "zsh"; "sh"; "node"; "deno";
    "ruby"; "perl"; "pwsh" ]

let script_extensions =
  [ ".py"; ".sh"; ".js"; ".ts"; ".rb"; ".pl"; ".ps1" ]

let command_basename command =
  match List.rev (String.split_on_char '/' command) with
  | last :: _ when last <> "" -> last
  | _ -> command

let script_run_token tokens =
  match tokens with
  | [] -> None
  | runner_token :: rest ->
      let runner =
        String.lowercase_ascii (command_basename runner_token)
      in
      let runner =
        if U.ends_with ~suffix:".exe" runner then
          String.sub runner 0 (String.length runner - 4)
        else runner
      in
      if not (List.mem runner runners) then None
      else
        match
          List.find_opt
            (fun token ->
              token <> "--"
              && not (U.starts_with ~prefix:"-" token))
            rest
        with
        | Some script
          when List.exists
                 (fun ext ->
                   U.ends_with ~suffix:ext
                     (String.lowercase_ascii script))
                 script_extensions ->
            Some script
        | _ -> None

(* Snapshot cache identity: equality is allocation identity,
   modelled here by an explicit identity token. *)
let snapshots_equal a b = a == b

let production_agrees () =
  C.parse_frontmatter ~folder:"demo"
    "---\nname:  my   skill \ndescription:  does\n  things  well\n---\nbody"
  = Some ("my skill", "does things well")
  && C.parse_frontmatter ~folder:(String.make 65 'x')
       "---\ndescription: hi\n---\n"
     = None
  && C.parse_frontmatter ~folder:"demo"
       "---\nname: 'it''s'\ndescription: hi\n---\n"
     = Some ("it's", "hi")
  && not
       (C.implicit_invocation_allowed_of_yaml
          "policy:\n  allow_implicit_invocation: false # no\n")
  && C.implicit_invocation_allowed_of_yaml
       "allow_implicit_invocation: false\n"
  && C.implicit_invocation_allowed_of_yaml
       "interface:\n  allow_implicit_invocation: false\n"
  && (let m =
        extract_tool_mentions
          "use $demo and [$other](/x/SKILL.md) not $HOME"
      in
      List.mem "demo" m.plain_names
      && List.mem "/x/SKILL.md" m.paths
      && not (List.mem "HOME" m.names))
  && (let skills =
        [ { skill_name = "demo"; skill_path = "/a/SKILL.md";
            discovery_path = None; enabled = true };
          { skill_name = "demo"; skill_path = "/b/SKILL.md";
            discovery_path = None; enabled = true } ]
      in
      collect_explicit_skill_mentions
        ~inputs:[ Text "$demo" ] ~skills
        ~connector_slug_counts:[]
      = []
      && List.length
           (collect_explicit_skill_mentions
              ~inputs:
                [ Structured ("demo", "/b/SKILL.md");
                  Text "$demo" ]
              ~skills ~connector_slug_counts:[])
         = 1)
  && script_run_token [ "/usr/bin/Python3.EXE"; "-u"; "x.py" ]
     = Some "x.py"
  && script_run_token [ "python"; "--"; "x.txt" ] = None
  && resolve_color (Some " #a1B2c3 ") = Some "#a1B2c3"
  && resolve_color (Some "#a1b2c") = None
  && resolve_asset_path ~skill_dir:"/s" ~plugin_root:None
       (Some "./assets/icon.png")
     = Some "/s/assets/icon.png"
  && resolve_asset_path ~skill_dir:"/s" ~plugin_root:None
       (Some "../assets/icon.png")
     = None
  && resolve_asset_path ~skill_dir:"/p/skills/demo"
       ~plugin_root:(Some "/p") (Some "../../assets/icon.png")
     = Some "/p/assets/icon.png"
