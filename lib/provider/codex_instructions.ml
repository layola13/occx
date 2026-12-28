(* AGENTS.md discovery + base/developer instruction assembly.
   Upstream: core/src/agents_md.rs (load_project_instructions,
   read_agents_md, agents_md_paths, candidate_filenames,
   LoadedAgentsMd text assembly), codex-home/src/instructions/
   mod.rs (global $CODEX_HOME AGENTS.override.md / AGENTS.md),
   core/src/context/{user_instructions,developer_instructions,
   base_instructions}.rs + context-fragments render,
   prompts/src/model_instructions.rs render_model_instructions,
   core/src/session/mod.rs base-instructions resolution
   (config override, then inherited, then model template).
   Config inputs (project_doc_max_bytes default 32 KiB,
   project_doc_fallback_filenames, project_root_markers default
   [".git"]) come from the config track; this module takes them
   as values so provider stays config-independent.
   Reuse: ococ instruction-file loading carries opencode names
   and semantics, so per lion criterion the surface is
   re-transcribed; only the read-files mechanism is shared. *)

let default_agents_md_filename = "AGENTS.md"
let local_agents_md_filename = "AGENTS.override.md"
let agents_md_separator = "\n\n--- project-doc ---\n\n"

let project_doc_budget_guidance =
  "Trim your project instructions to fit the budget. If you need to keep \
   them all, increase `project_doc_max_bytes`."

let default_project_doc_max_bytes = 32768
let default_project_root_markers = [ ".git" ]

(* Rust str::trim (Unicode White_Space) over UTF-8. *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F || cp = 0x3000

let utf8_decode_at s i =
  let n = String.length s in
  let b j = Char.code s.[j] in
  if i >= n then None
  else
    let c = b i in
    if c < 0x80 then Some (c, 1)
    else if c >= 0xC2 && c <= 0xDF && i + 1 < n && b (i + 1) land 0xC0 = 0x80
    then Some (((c land 0x1F) lsl 6) lor (b (i + 1) land 0x3F), 2)
    else if
      c >= 0xE0 && c <= 0xEF && i + 2 < n
      && b (i + 1) land 0xC0 = 0x80
      && b (i + 2) land 0xC0 = 0x80
    then
      Some
        ( ((c land 0x0F) lsl 12)
          lor ((b (i + 1) land 0x3F) lsl 6)
          lor (b (i + 2) land 0x3F),
          3 )
    else if
      c >= 0xF0 && c <= 0xF4 && i + 3 < n
      && b (i + 1) land 0xC0 = 0x80
      && b (i + 2) land 0xC0 = 0x80
      && b (i + 3) land 0xC0 = 0x80
    then
      Some
        ( ((c land 0x07) lsl 18)
          lor ((b (i + 1) land 0x3F) lsl 12)
          lor ((b (i + 2) land 0x3F) lsl 6)
          lor (b (i + 3) land 0x3F),
          4 )
    else None

let trim s =
  let n = String.length s in
  let rec start i =
    match utf8_decode_at s i with
    | Some (cp, len) when is_unicode_whitespace cp -> start (i + len)
    | _ -> i
  in
  let rec last_non_ws i acc =
    if i >= n then acc
    else
      match utf8_decode_at s i with
      | Some (cp, len) ->
          last_non_ws (i + len) (if is_unicode_whitespace cp then acc else i + len)
      | None -> last_non_ws (i + 1) (i + 1)
  in
  let a = start 0 in
  let b = last_non_ws a a in
  if b <= a then "" else String.sub s a (b - a)

let is_blank s = trim s = ""

(* String::from_utf8_lossy: invalid sequences become U+FFFD. *)
let utf8_lossy s =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      match utf8_decode_at s i with
      | Some (_, len) ->
          Buffer.add_substring buf s i len;
          go (i + len)
      | None ->
          Buffer.add_string buf "\xef\xbf\xbd";
          go (i + 1)
  in
  go 0;
  Buffer.contents buf

(* ---------- loaded instruction set (LoadedAgentsMd) ---------- *)

type instructions = { text : string; source : string option }

type provenance =
  | Project of { source_path : string; environment_id : string; cwd : string }
  | Internal

type entry = { contents : string; provenance : provenance }

type loaded = {
  user_instructions : instructions option;
  thread_instructions : instructions option;
  entries : entry list;
}

let empty_loaded =
  { user_instructions = None; thread_instructions = None; entries = [] }

let new_user ~contents ~path =
  if is_blank contents then empty_loaded
  else
    {
      empty_loaded with
      user_instructions = Some { text = contents; source = Some path };
    }

let with_instructions loaded ~user_instructions ~thread_instructions =
  let keep = function
    | Some ins when not (is_blank ins.text) -> Some ins
    | _ -> None
  in
  let loaded =
    {
      loaded with
      user_instructions = keep user_instructions;
      thread_instructions = keep thread_instructions;
    }
  in
  if
    loaded.user_instructions = None
    && loaded.thread_instructions = None
    && List.for_all (fun e -> is_blank e.contents) loaded.entries
  then None
  else Some loaded

let sources loaded =
  let from_instructions = function
    | Some { source = Some path; _ } -> [ path ]
    | _ -> []
  in
  from_instructions loaded.user_instructions
  @ from_instructions loaded.thread_instructions
  @ List.filter_map
      (fun e ->
        match e.provenance with
        | Project { source_path; _ } -> Some source_path
        | Internal -> None)
      loaded.entries

let has_multiple_project_environments loaded =
  let rec go first = function
    | [] -> false
    | { provenance = Project { environment_id; _ }; _ } :: rest -> (
        match first with
        | Some id -> id <> environment_id || go first rest
        | None -> go (Some environment_id) rest)
    | _ :: rest -> go first rest
  in
  go None loaded.entries

let single_project_cwd loaded =
  List.find_map
    (fun e ->
      match e.provenance with
      | Project { cwd; _ } -> Some cwd
      | Internal -> None)
    loaded.entries

(* LoadedAgentsMd::text. Legacy (single environment): user and
   thread instructions joined by "\n\n", then project entries;
   the first project entry after user/internal text is preceded
   by the project-doc separator, later entries by "\n\n".
   Multiple environments label each environment group once with
   "for `{id}` with root {cwd}\n\n" and use plain "\n\n"
   separators throughout. *)
let text loaded =
  let buf = Buffer.create 1024 in
  let has_previous = ref false in
  let push_separator sep =
    if !has_previous then Buffer.add_string buf sep
  in
  let push_head ins =
    push_separator "\n\n";
    Buffer.add_string buf ins.text;
    has_previous := true
  in
  Option.iter push_head loaded.user_instructions;
  Option.iter push_head loaded.thread_instructions;
  if has_multiple_project_environments loaded then begin
    let previous_environment = ref None in
    List.iter
      (fun e ->
        match e.provenance with
        | Project { environment_id; cwd; _ } ->
            push_separator "\n\n";
            let environment = (environment_id, cwd) in
            if !previous_environment <> Some environment then
              Buffer.add_string buf
                (Printf.sprintf "for `%s` with root %s\n\n" environment_id cwd);
            Buffer.add_string buf e.contents;
            previous_environment := Some environment;
            has_previous := true
        | Internal ->
            push_separator "\n\n";
            Buffer.add_string buf e.contents;
            previous_environment := None;
            has_previous := true)
      loaded.entries
  end
  else begin
    let previous_was_project = ref false in
    List.iter
      (fun e ->
        let is_project =
          match e.provenance with Project _ -> true | Internal -> false
        in
        if !has_previous then
          Buffer.add_string buf
            (if is_project && not !previous_was_project then
               agents_md_separator
             else "\n\n");
        Buffer.add_string buf e.contents;
        has_previous := true;
        previous_was_project := is_project)
      loaded.entries
  end;
  Buffer.contents buf

(* ContextualUserFragment render for UserInstructions:
   role "user", markers ("# AGENTS.md instructions",
   "</INSTRUCTIONS>"), body " for {cwd}\n\n<INSTRUCTIONS>\n
   {text}\n" (directory omitted for multi-environment, where
   the body labels each environment itself). *)
let contextual_user_text loaded =
  let directory =
    if has_multiple_project_environments loaded then None
    else single_project_cwd loaded
  in
  let directory =
    match directory with Some d -> " for " ^ d | None -> ""
  in
  Printf.sprintf "# AGENTS.md instructions%s\n\n<INSTRUCTIONS>\n%s\n</INSTRUCTIONS>"
    directory (text loaded)

let contextual_user_item loaded =
  Codex_responses.user_message (contextual_user_text loaded)

(* ---------- global instructions ($CODEX_HOME) ---------- *)

(* CodexHomeUserInstructionsProvider: AGENTS.override.md wins
   over AGENTS.md; contents are trimmed; an empty/whitespace
   file falls through to the next candidate; read failures warn
   with the upstream wording, keep the last good value, and
   each distinct warning is reported once until it clears. *)
type global_provider = {
  codex_home : string;
  mutable last_successful : instructions option;
  mutable active_warnings : string list;
}

let global_provider ~codex_home =
  { codex_home; last_successful = None; active_warnings = [] }

let read_file_bytes path =
  let ic = open_in_bin path in
  let body = really_input_string ic (in_channel_length ic) in
  close_in ic;
  body

let is_regular_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG
  with Unix.Unix_error _ -> false

let load_global provider =
  let warnings = ref [] in
  let rec go = function
    | [] -> None
    | candidate :: rest ->
        let path = Filename.concat provider.codex_home candidate in
        if not (Sys.file_exists path) then go rest
        else if not (is_regular_file path) then go rest
        else
          match read_file_bytes path with
          | exception Sys_error msg ->
              warnings :=
                Printf.sprintf
                  "Failed to read global AGENTS.md instructions from `%s`: %s"
                  path msg
                :: !warnings;
              go rest
          | data ->
              let trimmed = trim (utf8_lossy data) in
              if trimmed = "" then go rest
              else Some { text = trimmed; source = Some path }
  in
  let loaded =
    go [ local_agents_md_filename; default_agents_md_filename ]
  in
  let warnings = List.rev !warnings in
  let instructions =
    if loaded <> None || warnings = [] then begin
      provider.last_successful <- loaded;
      loaded
    end
    else provider.last_successful
  in
  let previous = provider.active_warnings in
  let fresh =
    List.filter (fun w -> not (List.mem w previous)) warnings
  in
  provider.active_warnings <- warnings;
  (instructions, fresh)

(* ---------- project instructions discovery ---------- *)

(* candidate_filenames: override, AGENTS.md, then configured
   fallbacks; empty, "." / "..", or path-syntax entries are
   ignored (Linux path convention), duplicates dropped. *)
let candidate_filenames fallback_filenames =
  let names = ref [ local_agents_md_filename; default_agents_md_filename ] in
  List.iter
    (fun candidate ->
      if
        candidate <> "" && candidate <> "." && candidate <> ".."
        && (not (String.contains candidate '/'))
        && (not (String.contains candidate '\000'))
        && not (List.mem candidate !names)
      then names := !names @ [ candidate ])
    fallback_filenames;
  !names

let parent_dir dir =
  let parent = Filename.dirname dir in
  if parent = dir then None else Some parent

(* find_nearest_ancestor_with_markers: nearest ancestor of cwd
   (inclusive) containing any marker entry; empty marker list
   disables parent traversal upstream (only cwd is searched). *)
let project_root ~cwd ~markers =
  if markers = [] then None
  else
    let rec go dir =
      if
        List.exists
          (fun marker -> Sys.file_exists (Filename.concat dir marker))
          markers
      then Some dir
      else match parent_dir dir with Some p -> go p | None -> None
    in
    go cwd

let search_dirs ~cwd ~markers =
  match project_root ~cwd ~markers with
  | None -> [ cwd ]
  | Some root ->
      let rec go dir acc =
        if dir = root then dir :: acc
        else
          match parent_dir dir with
          | Some p -> go p (dir :: acc)
          | None -> dir :: acc
      in
      go cwd []

(* Per directory, the first candidate that is a regular file
   wins (override shadows AGENTS.md shadows fallbacks). *)
let agents_md_paths ~cwd ~markers ~fallback_filenames =
  let filenames = candidate_filenames fallback_filenames in
  List.filter_map
    (fun dir ->
      List.find_map
        (fun name ->
          let path = Filename.concat dir name in
          if is_regular_file path then Some path else None)
        filenames)
    (search_dirs ~cwd ~markers)

(* read_agents_md for one environment: entries root-to-cwd,
   byte budget shared across files, oversized files truncated
   to the remaining budget with the upstream warning, blank
   files skipped without consuming budget, contents kept
   verbatim (lossy UTF-8, no trim). *)
let read_project ~cwd ~environment_id ~markers ~fallback_filenames
    ~project_doc_max_bytes ~max_total =
  let paths = agents_md_paths ~cwd ~markers ~fallback_filenames in
  let remaining = ref max_total in
  let entries = ref [] in
  let warnings = ref [] in
  let exhausted = ref false in
  List.iter
    (fun path ->
      if not !exhausted then
        if !remaining = 0 then begin
          warnings :=
            Printf.sprintf
              "Skipped project instructions in environment `%s` starting \
               at `%s` because the %d-byte budget was exhausted. %s"
              environment_id path project_doc_max_bytes
              project_doc_budget_guidance
            :: !warnings;
          exhausted := true
        end
        else
          match read_file_bytes path with
          | exception Sys_error _ -> ()
          | data ->
              let size = String.length data in
              let data =
                if size > !remaining then begin
                  warnings :=
                    Printf.sprintf
                      "Loaded only %d of %d bytes from `%s` in \
                       environment `%s` under the %d-byte project \
                       instruction budget. %s"
                      !remaining size path environment_id
                      project_doc_max_bytes project_doc_budget_guidance
                    :: !warnings;
                  String.sub data 0 !remaining
                end
                else data
              in
              let contents = utf8_lossy data in
              if not (is_blank contents) then begin
                entries :=
                  {
                    contents;
                    provenance =
                      Project
                        { source_path = path; environment_id; cwd };
                  }
                  :: !entries;
                remaining := !remaining - String.length data
              end)
    paths;
  (List.rev !entries, List.rev !warnings)

(* load_project_instructions (single local environment):
   untrusted projects and a zero budget load nothing. *)
let load_project ~cwd ?(environment_id = "local") ?(trusted = true)
    ?(markers = default_project_root_markers) ?(fallback_filenames = [])
    ?(project_doc_max_bytes = default_project_doc_max_bytes) () =
  if (not trusted) || project_doc_max_bytes = 0 then (empty_loaded, [])
  else
    let entries, warnings =
      read_project ~cwd ~environment_id ~markers ~fallback_filenames
        ~project_doc_max_bytes ~max_total:project_doc_max_bytes
    in
    ({ empty_loaded with entries }, warnings)

(* Full assembly: global user instructions + project entries,
   thread instructions between them in text order. *)
let load_all ~codex_home ~cwd ?environment_id ?trusted ?markers
    ?fallback_filenames ?project_doc_max_bytes ?thread_instructions () =
  let provider = global_provider ~codex_home in
  let user_instructions, global_warnings = load_global provider in
  let project, project_warnings =
    load_project ~cwd ?environment_id ?trusted ?markers ?fallback_filenames
      ?project_doc_max_bytes ()
  in
  let loaded =
    with_instructions project ~user_instructions ~thread_instructions
  in
  (loaded, global_warnings @ project_warnings)

(* ---------- base / developer instructions ---------- *)

(* Bundled fallback template for unknown slugs
   (models-manager/prompt.md, BASE_INSTRUCTIONS). *)
let fallback_base_instructions =
  Codex_base_instructions_data.base_instructions

(* render_model_instructions: the model's instructions_template,
   empty when the catalog carries none. Unknown slugs reach
   here through model_info_from_slug, whose template is the
   bundled fallback above, never empty. *)
let render_model_instructions model =
  Option.value (Codex_models.instructions_template model) ~default:""

(* Base instructions resolution (session/mod.rs): explicit
   config override wins, then inherited history, then the
   model template. *)
let resolve_base_instructions ~config_override ~inherited ~model =
  match config_override with
  | Some text -> text
  | None -> (
      match inherited with
      | Some text -> text
      | None -> render_model_instructions model)

(* BaseInstructionsFragment: developer role, no markers, body
   verbatim. DeveloperInstructions likewise; upstream only
   injects it when non-empty. *)
let base_instructions_item text = Codex_responses.developer_message text

let developer_instructions_item = function
  | Some text when text <> "" ->
      Some (Codex_responses.developer_message text)
  | _ -> None

(* Instruction prefix items in injection order: base
   instructions (developer), developer instructions
   (developer, when set), AGENTS.md fragment (user, when any
   instructions loaded). *)
let instruction_items ~base_instructions ~developer_instructions ~agents =
  let items = [ base_instructions_item base_instructions ] in
  let items =
    match developer_instructions_item developer_instructions with
    | Some item -> items @ [ item ]
    | None -> items
  in
  match agents with
  | Some loaded -> items @ [ contextual_user_item loaded ]
  | None -> items

(* One-call instruction prefix supply for the root integrator:
   resolve base instructions (config override, inherited, model
   template / bundled fallback for unknown slugs) and build the
   developer/user prefix items in injection order. The caller
   prepends these to the turn input; skills and environment
   context items remain session/tools supply. *)
let instruction_prefix_items ~config_override ~inherited ~model
    ~developer_instructions ~agents =
  let base_instructions =
    resolve_base_instructions ~config_override ~inherited ~model
  in
  instruction_items ~base_instructions ~developer_instructions ~agents
