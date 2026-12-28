(* Default host skills catalog supply for the exec surface,
   transcribed from ext/skills host_roots + render
   (CoreCompatible ordering) + catalog_prompt HostAliases
   rendering and skills parser frontmatter rules at 52baeae.
   Root supply through assemble_exec_request_supplied still
   wins verbatim: plugin/cloud/executor skills, config
   [[skills.config]] enable/disable overrides, and skill
   budget truncation remain outside this default. System
   skills are installed before scanning, as upstream
   ensure_system_skills_installed runs inside the host
   skills load path (ext/skills host_service), gated by
   [skills.bundled] enabled (default true; disabled also
   drops the System root). Skills whose agents/openai.yaml
   sets allow_implicit_invocation: false are explicit-only
   and stay out of the catalog rendering. Overlap
   registered: protocol track carries skills_instructions
   section parsing, appserver track the same installer;
   this is discovery + prompt rendering only. *)

type scope = System | Admin | Repo | User

let scope_rank = function
  | System -> 0
  | Admin -> 1
  | Repo -> 2
  | User -> 3

type entry = {
  name : string;
  description : string;
  root : string;
  (* path relative to [root], slash-separated, ending SKILL.md *)
  relative : string;
  scope : scope;
  root_order : int;
}

let trim = String.trim

(* parser sanitize_single_line: split_whitespace (Unicode
   White_Space) joined with single spaces. *)
let sanitize_single_line value =
  let module U = Codex_encoding_utilities in
  let is_space cp =
    List.mem cp
      [ 0x09; 0x0a; 0x0b; 0x0c; 0x0d; 0x20; 0x85; 0xa0; 0x1680;
        0x2000; 0x2001; 0x2002; 0x2003; 0x2004; 0x2005; 0x2006;
        0x2007; 0x2008; 0x2009; 0x200a; 0x2028; 0x2029; 0x202f;
        0x205f; 0x3000 ]
  in
  let n = String.length value in
  let rec go i current acc =
    if i >= n then
      List.rev
        (match current with
         | [] -> acc
         | cps -> (let buf = Buffer.create 16 in
               List.iter (U.utf8_encode_into buf) (List.rev cps);
               Buffer.contents buf) :: acc)
    else
      let cp, used = U.utf8_decode_at value i in
      let cp = match cp with Some c -> c | None -> 0xfffd in
      if is_space cp then
        go (i + used) []
          (match current with
           | [] -> acc
           | cps -> (let buf = Buffer.create 16 in
               List.iter (U.utf8_encode_into buf) (List.rev cps);
               Buffer.contents buf) :: acc)
      else go (i + used) (cp :: current) acc
  in
  String.concat " " (go 0 [] [])

let char_count value =
  Codex_encoding_utilities.utf8_char_count value

let unquote value =
  let value = trim value in
  let len = String.length value in
  if len >= 2 && value.[0] = '"' && value.[len - 1] = '"' then
    (* YAML double-quoted scalar: resolve the common escapes;
       unknown escapes keep the escaped character. *)
    let buf = Buffer.create len in
    let i = ref 1 in
    while !i < len - 1 do
      if value.[!i] = '\\' && !i + 1 < len - 1 then begin
        (match value.[!i + 1] with
         | 'n' -> Buffer.add_char buf '\n'
         | 't' -> Buffer.add_char buf '\t'
         | c -> Buffer.add_char buf c);
        i := !i + 2
      end
      else begin
        Buffer.add_char buf value.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  else if len >= 2 && value.[0] = '\'' && value.[len - 1] = '\'' then
    (* YAML single-quoted scalar: '' is an escaped quote. *)
    let inner = String.sub value 1 (len - 2) in
    let buf = Buffer.create len in
    let i = ref 0 in
    while !i < String.length inner do
      if
        inner.[!i] = '\''
        && !i + 1 < String.length inner
        && inner.[!i + 1] = '\''
      then begin
        Buffer.add_char buf '\'';
        i := !i + 2
      end
      else begin
        Buffer.add_char buf inner.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  else value

(* Frontmatter between the opening and closing --- lines:
   top-level name/description scalars, including folded (>)
   and literal (|) block scalars. A missing name falls back
   to the skill folder name upstream; a missing or empty
   description rejects the skill (parser MissingField). *)
let parse_frontmatter ~folder contents =
  let lines = String.split_on_char '\n' contents in
  match lines with
  | first :: rest when trim first = "---" ->
      let rec collect acc = function
        | [] -> None
        | line :: _ when trim line = "---" -> Some (List.rev acc)
        | line :: tail -> collect (line :: acc) tail
      in
      (match collect [] rest with
       | None -> None
       | Some block ->
           let name = ref None in
           let description = ref None in
           let rec scan = function
             | [] -> ()
             | line :: tail ->
                 let key_value =
                   match String.index_opt line ':' with
                   | Some i
                     when i > 0
                          && line.[0] <> ' '
                          && line.[0] <> '\t' ->
                       Some
                         ( trim (String.sub line 0 i),
                           trim
                             (String.sub line (i + 1)
                                (String.length line - i - 1)) )
                   | _ -> None
                 in
                 (match key_value with
                  | Some (("name" | "description") as key, value) ->
                      let value, tail =
                        if value = ">" || value = "|" || value = ">-"
                           || value = "|-"
                        then
                          let rec block_lines acc = function
                            | l :: t
                              when String.length l > 0
                                   && (l.[0] = ' ' || l.[0] = '\t') ->
                                block_lines (trim l :: acc) t
                            | t -> (List.rev acc, t)
                          in
                          let parts, tail = block_lines [] tail in
                          let joiner =
                            if value.[0] = '>' then " " else "\n"
                          in
                          (String.concat joiner parts, tail)
                        else if
                          value <> "" && value.[0] <> '"'
                          && value.[0] <> '\''
                        then
                          (* YAML plain scalar: indented
                             continuation lines fold in with a
                             single space. *)
                          let rec continuation acc = function
                            | l :: t
                              when String.length l > 0
                                   && (l.[0] = ' ' || l.[0] = '\t')
                                   && trim l <> "" ->
                                continuation (trim l :: acc) t
                            | t -> (List.rev acc, t)
                          in
                          let parts, tail =
                            continuation [] tail
                          in
                          ( String.concat " " (value :: parts),
                            tail )
                        else (unquote value, tail)
                      in
                      if key = "name" then name := Some value
                      else description := Some value;
                      scan tail
                  | _ -> scan tail)
           in
           scan block;
           (* parser.rs: name/description are sanitize_single_line;
              the resolved name (frontmatter or folder fallback)
              must be 1..=64 chars or the skill is rejected. *)
           let description =
             Option.map sanitize_single_line !description
           in
           (match description with
            | Some description when description <> "" ->
                let name =
                  match Option.map sanitize_single_line !name with
                  | Some name when name <> "" -> name
                  | _ -> folder
                in
                if char_count name >= 1 && char_count name <= 64
                then Some (name, description)
                else None
            | _ -> None))
  | _ -> None

(* metadata.rs Policy is nested under top-level `policy:` only;
   a top-level or interface-level allow_implicit_invocation is
   not the policy field.  Trailing comments are YAML comments. *)
let implicit_invocation_allowed_of_yaml yaml =
  let strip_comment line =
    match String.index_opt line '#' with
    | Some i when i = 0 || line.[i - 1] = ' ' || line.[i - 1] = '\t'
      ->
        trim (String.sub line 0 i)
    | _ -> trim line
  in
  let rec go in_policy = function
    | [] -> true
    | line :: rest ->
        let indented =
          String.length line > 0
          && (line.[0] = ' ' || line.[0] = '\t')
        in
        let text = strip_comment line in
        if not indented then
          go (text = "policy:" || text = "policy: {}") rest
        else if
          in_policy
          && (text = "allow_implicit_invocation: false"
              || text = "allow_implicit_invocation:false")
        then false
        else go in_policy rest
  in
  go false (String.split_on_char '\n' yaml)

let read_file path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let contents = really_input_string ic len in
    close_in ic;
    Some contents
  with _ -> None

let is_directory path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false

(* Recursive scan to MAX_SCAN_DEPTH directories below the
   root; hidden directories are skipped (the .system cache
   is its own root, never double-counted under the user
   root). A directory holding SKILL.md is a skill and is not
   descended into further. *)
let scan_root ~root ~scope ~root_order =
  let entries = ref [] in
  let dirs_seen = ref 0 in
  let rec walk depth relative dir =
    if depth <= 6 && !dirs_seen < 2000 then begin
      incr dirs_seen;
      let skill_md = Filename.concat dir "SKILL.md" in
      if depth > 0 && Sys.file_exists skill_md then begin
        match read_file skill_md with
        | Some contents ->
            let folder = Filename.basename dir in
            let implicit_allowed =
              match
                read_file
                  (Filename.concat
                     (Filename.concat dir "agents")
                     "openai.yaml")
              with
              | None -> true
              | Some yaml ->
                  implicit_invocation_allowed_of_yaml yaml
            in
            (match parse_frontmatter ~folder contents with
             | Some (name, description) when implicit_allowed ->
                 entries :=
                   {
                     name;
                     description;
                     root;
                     relative = relative ^ "/SKILL.md";
                     scope;
                     root_order;
                   }
                   :: !entries
             | Some _ | None -> ())
        | None -> ()
      end
      else
        match try Some (Sys.readdir dir) with _ -> None with
        | None -> ()
        | Some names ->
            Array.sort String.compare names;
            Array.iter
              (fun name ->
                if name <> "" && name.[0] <> '.' then
                  let path = Filename.concat dir name in
                  if is_directory path then
                    walk (depth + 1)
                      (if relative = "" then name
                       else relative ^ "/" ^ name)
                      path)
              names
    end
  in
  if is_directory root then walk 0 "" root;
  List.rev !entries

let codex_home = Codex_user_config_defaults.codex_home

(* Repo .agents/skills candidates: cwd ancestors up to the
   project root (nearest .git marker), outermost first; with
   no marker only cwd itself (host_roots repo_agents). *)
let repo_agents_roots cwd =
  let rec ancestors acc dir =
    let parent = Filename.dirname dir in
    if parent = dir then List.rev (dir :: acc)
    else ancestors (dir :: acc) parent
  in
  let chain = ancestors [] cwd in
  (* Walk from cwd upward to the nearest .git marker; with no
     marker the project root is cwd itself. *)
  let rec collect = function
    | [] -> []
    | dir :: tail ->
        if Sys.file_exists (Filename.concat dir ".git") then [ dir ]
        else dir :: collect tail
  in
  let dirs =
    match collect (List.rev chain) with
    | dirs
      when List.exists
             (fun dir ->
               Sys.file_exists (Filename.concat dir ".git"))
             dirs ->
        dirs
    | _ -> [ cwd ]
  in
  List.rev_map
    (fun dir -> Filename.concat (Filename.concat dir ".agents") "skills")
    dirs

(* Host roots in upstream discovery (alias) order: project
   .codex/skills, deprecated $CODEX_HOME/skills, ~/.agents/
   skills, system cache $CODEX_HOME/skills/.system, then repo
   .agents/skills. Missing roots contribute nothing and take
   no alias. *)
let host_roots ~cwd =
  let home = Sys.getenv_opt "HOME" in
  let roots = ref [] in
  let push scope path = roots := (scope, path) :: !roots in
  push Repo
    (Filename.concat (Filename.concat cwd ".codex") "skills");
  (match codex_home () with
   | Some codex_home ->
       push User (Filename.concat codex_home "skills")
   | None -> ());
  (match home with
   | Some home when home <> "" ->
       push User
         (Filename.concat (Filename.concat home ".agents") "skills")
   | _ -> ());
  (match codex_home () with
   | Some codex_home ->
       push System
         (Filename.concat
            (Filename.concat codex_home "skills")
            ".system")
   | None -> ());
  List.iter (push Repo) (repo_agents_roots cwd);
  List.rev !roots

let discover ~cwd =
  let bundled_enabled =
    Codex_user_config_defaults.bundled_skills_enabled ()
  in
  if bundled_enabled then
    (match codex_home () with
     | Some home ->
         Codex_system_skills_installer.install_system_skills
           ~codex_home:home
     | None -> ());
  let roots =
    List.filter
      (fun (scope, _) -> bundled_enabled || scope <> System)
      (host_roots ~cwd)
  in
  let entries =
    List.concat
      (List.mapi
         (fun root_order (scope, root) ->
           scan_root ~root ~scope ~root_order)
         roots)
  in
  (* Same path reached through two roots (e.g. ~/.agents when
     cwd is $HOME) is one skill; first root wins. *)
  let seen = Hashtbl.create 16 in
  List.filter
    (fun entry ->
      let path = entry.root ^ "/" ^ entry.relative in
      if Hashtbl.mem seen path then false
      else begin
        Hashtbl.add seen path ();
        true
      end)
    entries

(* HostAliases rendering: roots that contribute an included
   skill take r0.. aliases in discovery order; entries order
   by scope rank, then name, then path (CoreCompatible). *)
(* ext/skills catalog_prompt.rs HostAliases usage block,
   appended when the model advertises
   include_skills_usage_instructions (pass 14 known-slug
   capture; the fallback model metadata leaves it off). *)
let usage_instructions =
  "### How to use skills\n\
   - Discovery: The list above is the skills available in \
   this session (name + description + short path). Skill \
   bodies live on disk at the listed paths after expanding \
   the matching alias from `### Skill roots`.\n\
   - Trigger rules: If the user names a skill (with \
   `$SkillName` or plain text) OR the task clearly matches \
   a skill's description shown above, you must use that \
   skill for that turn. Multiple mentions mean use them \
   all. Do not carry skills across turns unless \
   re-mentioned.\n\
   - Missing/blocked: If a named skill isn't in the list or \
   the path can't be read, say so briefly and continue with \
   the best fallback.\n\
   - How to use a skill (progressive disclosure):\n\
  \  1) After deciding to use a skill, the main agent must \
   expand the listed short `path` with the matching alias \
   from `### Skill roots`, then open and read its \
   `SKILL.md` completely before taking task actions. If a \
   read is truncated or paginated, continue until EOF.\n\
  \  2) When `SKILL.md` references relative paths (e.g., \
   `scripts/foo.py`), resolve them relative to the \
   directory containing that expanded `SKILL.md` first, and \
   only consider other paths if needed.\n\
  \  3) If `SKILL.md` points to extra folders such as \
   `references/`, use its routing instructions to identify \
   the resources required for the task. The main agent must \
   read each required instruction or reference file itself \
   before acting on it. Do not delegate reading, \
   summarizing, or interpreting skill instructions to a \
   subagent. Subagents may still perform task work when the \
   selected skill allows it.\n\
  \  4) If `scripts/` exist, prefer running or patching \
   them instead of retyping large code blocks.\n\
  \  5) If `assets/` or templates exist, reuse them instead \
   of recreating from scratch.\n\
   - Coordination and sequencing:\n\
  \  - If multiple skills apply, choose the minimal set that \
   covers the request and state the order you'll use them.\n\
  \  - Announce which skill(s) you're using and why (one \
   short line). If you skip an obvious skill, say why.\n\
   - Context hygiene:\n\
  \  - Progressive disclosure applies to selecting relevant \
   files, not partially reading a selected instruction \
   file. Do not load unrelated references, scripts, or \
   assets.\n\
  \  - Avoid deep reference-chasing: prefer opening only \
   files directly linked from `SKILL.md` unless you're \
   blocked.\n\
  \  - When variants exist (frameworks, providers, \
   domains), pick only the relevant reference file(s) and \
   note that choice.\n\
   - Safety and fallback: If a skill can't be applied \
   cleanly (missing files, unclear instructions), state the \
   issue, pick the next-best approach, and continue.\n"

let render ?(include_usage = false) entries =
  match entries with
  | [] -> None
  | _ ->
      let alias_roots =
        let seen = ref [] in
        List.iter
          (fun entry ->
            if not (List.mem entry.root !seen) then
              seen := entry.root :: !seen)
          (List.sort
             (fun a b -> compare a.root_order b.root_order)
             entries);
        List.rev !seen
      in
      let alias_of root =
        let rec find i = function
          | [] -> "r?"
          | r :: _ when r = root -> Printf.sprintf "r%d" i
          | _ :: tail -> find (i + 1) tail
        in
        find 0 alias_roots
      in
      let ordered =
        List.sort
          (fun a b ->
            let by_scope =
              compare (scope_rank a.scope) (scope_rank b.scope)
            in
            if by_scope <> 0 then by_scope
            else
              let by_name = String.compare a.name b.name in
              if by_name <> 0 then by_name
              else
                String.compare
                  (a.root ^ "/" ^ a.relative)
                  (b.root ^ "/" ^ b.relative))
          entries
      in
      let buf = Buffer.create 1024 in
      Buffer.add_string buf
        "<skills_instructions>\n## Skills\nA skill is a set of \
         local instructions to follow that is stored in a \
         `SKILL.md` file. Below is the list of skills that can \
         be used. Each entry includes a name, description, and \
         a short path that can be expanded into an absolute \
         path using the skill roots table.\n### Skill roots\n";
      List.iteri
        (fun i root ->
          Buffer.add_string buf
            (Printf.sprintf "- `r%d` = `%s`\n" i root))
        alias_roots;
      Buffer.add_string buf "### Available skills\n";
      List.iter
        (fun entry ->
          Buffer.add_string buf
            (Printf.sprintf "- %s: %s (file: %s/%s)\n" entry.name
               entry.description (alias_of entry.root)
               entry.relative))
        ordered;
      if include_usage then
        Buffer.add_string buf usage_instructions;
      Buffer.add_string buf "</skills_instructions>";
      Some (Buffer.contents buf)

let skills_instructions_text ~include_usage ~cwd =
  render ~include_usage (discover ~cwd)
