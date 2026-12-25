(* Git action directives + goal files + status format surface.
   Upstream: git_action_directives.rs (10 non-test residual
   declarations; its inline test stays registered), goal_files.rs
   (11) and status/format.rs (11) non-test bodies at 52baeae.
   Directive attribute parsing and file IO are host effects;
   stripping, rewriting, materialization order and layout math
   follow upstream.  ococ overlap: tui_message markdown shapes
   registered only. *)

(* ---- git_action_directives.rs ---- *)

type git_action_directive =
  | Stage of string
  | Commit of string
  | Create_branch of string * string
  | Push of string * string
  | Create_pr of string * string * string option * bool

let created_branch_cwd = function
  | Create_branch (cwd, _) -> Some cwd
  | Stage _ | Commit _ | Push _ | Create_pr _ -> None

type parsed_assistant_markdown = {
  visible_markdown : string;
  git_actions : git_action_directive list;
}

let last_created_branch_cwd parsed =
  List.find_map created_branch_cwd (List.rev parsed.git_actions)

type assistant_directive = {
  name : string;
  attributes : (string * string) list;
  raw : string;
}

let attr directive name = List.assoc_opt name directive.attributes

(* Rust str::trim / trim_start / trim_end are Unicode
   White_Space; OCaml String.trim is ASCII only. *)
let trim_unicode = Codex_markdown_table_render.trim_whitespace

let trim_start_unicode text =
  let lo, _ =
    Codex_markdown_table_render.trim_whitespace_bounds text
  in
  String.sub text lo (String.length text - lo)

let trim_end_unicode =
  Codex_markdown_table_render.trim_end_whitespace

let parse_git_action directive =
  match attr directive "cwd" with
  | None -> None
  | Some cwd ->
      (match directive.name with
       | "git-stage" -> Some (Stage cwd)
       | "git-commit" -> Some (Commit cwd)
       | "git-create-branch" ->
           Option.map (fun branch -> Create_branch (cwd, branch))
             (attr directive "branch")
       | "git-push" ->
           Option.map (fun branch -> Push (cwd, branch))
             (attr directive "branch")
       | "git-create-pr" ->
           Option.map
             (fun branch ->
               Create_pr
                 (cwd, branch, attr directive "url",
                  attr directive "isDraft" = Some "true"))
             (attr directive "branch")
       | _ -> None)

let directive_integer directive name =
  match attr directive name with
  | None -> None
  | Some value ->
      let value = trim_unicode value in
      let rec strip_p i =
        if i < String.length value
           && (value.[i] = 'P' || value.[i] = 'p')
        then strip_p (i + 1)
        else i
      in
      let i = strip_p 0 in
      let digits =
        String.sub value i (String.length value - i)
      in
      (* Rust i64::from_str: optional sign then ASCII digits
         only; OCaml int_of_string_opt would also accept
         0x.. / underscores. *)
      let body =
        if String.length digits > 0
           && (digits.[0] = '+' || digits.[0] = '-')
        then String.sub digits 1 (String.length digits - 1)
        else digits
      in
      if
        body = ""
        || not
             (String.for_all
                (fun ch -> ch >= '0' && ch <= '9')
                body)
      then None
      else
        Option.map Int64.to_int (Int64.of_string_opt digits)

let title_has_priority title =
  let title = trim_start_unicode title in
  String.length title >= 4 && title.[0] = '['
  && (title.[1] = 'P' || title.[1] = 'p')
  && title.[2] >= '0' && title.[2] <= '9' && title.[3] = ']'

let find_sub_from s sub start =
  let ls = String.length s and lb = String.length sub in
  let rec go i =
    if i + lb > ls then None
    else if String.sub s i lb = sub then Some i
    else go (i + 1)
  in
  go start

(* strip_line_directives: [parse_directive] is the host
   parse_assistant_directive (Literal quoting) at a "::git-" start. *)
let strip_line_directives ~parse_directive line =
  let rec go visible actions remaining =
    match find_sub_from remaining "::git-" 0 with
    | None -> (visible ^ remaining, List.rev actions)
    | Some start ->
        let visible = visible ^ String.sub remaining 0 start in
        let source =
          String.sub remaining start (String.length remaining - start)
        in
        (match parse_directive source with
         | Some directive ->
             let actions =
               match parse_git_action directive with
               | Some action -> action :: actions
               | None -> actions
             in
             let rest =
               String.sub source (String.length directive.raw)
                 (String.length source - String.length directive.raw)
             in
             go visible actions rest
         | None ->
             (match find_sub_from source "{" 0 with
              | Some brace ->
                  let after =
                    String.sub source (brace + 1)
                      (String.length source - brace - 1)
                  in
                  (match find_sub_from after "}" 0 with
                   | Some close ->
                       let suffix =
                         String.sub after (close + 1)
                           (String.length after - close - 1)
                       in
                       go visible actions suffix
                   | None -> (visible ^ source, List.rev actions))
              | None -> (visible ^ source, List.rev actions)))
  in
  go "" [] line

let replace_char s old repl =
  String.map (fun ch -> if ch = old then repl else ch) s

(* rewrite_code_comment_line *)
let rewrite_code_comment_line ~parse_directive ~parse_suffix ~cwd line =
  let indent_len =
    let rec go i =
      if i < String.length line && (line.[i] = ' ' || line.[i] = '\t')
      then go (i + 1) else i
    in
    go 0
  in
  let indent = String.sub line 0 indent_len in
  let content =
    String.sub line indent_len (String.length line - indent_len)
  in
  match parse_directive content with
  | None -> None
  | Some directive ->
      if directive.name <> "code-comment" then None
      else
        match (attr directive "title", attr directive "body",
               attr directive "file") with
        | Some title, Some body, Some file ->
            let title = trim_unicode title in
            let body = trim_unicode body in
            let file = trim_unicode file in
            if title = "" || body = "" || file = "" then None
            else
              let start =
                max 1 (Option.value (directive_integer directive "start")
                         ~default:1)
              in
              let end_ =
                max start
                  (Option.value (directive_integer directive "end")
                     ~default:start)
              in
              let title =
                if title_has_priority title then title
                else
                  match directive_integer directive "priority" with
                  | Some priority when priority >= 0 && priority <= 3 ->
                      Printf.sprintf "[P%d] %s" priority title
                  | _ -> title
              in
              let file =
                let stripped =
                  if String.length file > String.length cwd
                     && String.sub file 0 (String.length cwd) = cwd
                     && file.[String.length cwd] = '/'
                  then
                    String.sub file (String.length cwd + 1)
                      (String.length file - String.length cwd - 1)
                  else file
                in
                replace_char stripped '\\' '/'
              in
              let location =
                if start = end_ then Printf.sprintf "%s:%d" file start
                else Printf.sprintf "%s:%d-%d" file start end_
              in
              let suffix =
                String.sub content (String.length directive.raw)
                  (String.length content - String.length directive.raw)
              in
              let suffix, actions = parse_suffix suffix in
              Some
                ( Printf.sprintf "%s- %s \xe2\x80\x94 %s\n%s  %s%s" indent
                    title location indent body suffix,
                  actions )
        | _ -> None

let trim_end s = trim_end_unicode s

(* parse_assistant_markdown *)
let parse_assistant_markdown ~rewrite_line ~strip_line markdown =
  let lines = String.split_on_char '\n' markdown in
  let visible, actions =
    List.fold_left
      (fun (visible, actions) line ->
        let visible_line, line_actions =
          match rewrite_line line with
          | Some result -> result
          | None -> strip_line line
        in
        let actions =
          List.fold_left
            (fun acc action ->
              if List.mem action acc then acc else acc @ [ action ])
            actions line_actions
        in
        let visible_line =
          if visible_line = line then visible_line else trim_end visible_line
        in
        (visible @ [ visible_line ], actions))
      ([], []) lines
  in
  let rec drop_trailing_blank = function
    | [] -> []
    | lines ->
        (match List.rev lines with
         | last :: rest when trim_unicode last = "" ->
             drop_trailing_blank (List.rev rest)
         | _ -> lines)
  in
  { visible_markdown = String.concat "\n" (drop_trailing_blank visible);
    git_actions = actions }

(* ---- goal_files.rs ---- *)

let goal_file_prefix = "Read the Codex goal objective file at "
let goal_file_suffix = " before continuing."
let goal_file_name = "goal-objective.md"
let max_thread_goal_objective_chars = 4000
let attachment_dir = "attachments"

type goal_file_path = string

type goal_draft = {
  objective : string;
  placeholders : string list;
  local_images : (string * string) list; (* placeholder, path *)
  remote_image_urls : string list;
}

let append_section objective heading lines =
  if lines = [] then objective
  else
    let objective =
      if String.length objective > 0
         && objective.[String.length objective - 1] = '\n'
      then objective
      else objective ^ "\n\n"
    in
    objective ^ heading ^ "\n" ^ String.concat "\n" lines

let image_extension path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | None -> "png"
  | Some i ->
      let ext =
        String.sub base (i + 1) (String.length base - i - 1)
      in
      let filtered =
        let buf = Buffer.create 8 in
        String.iter
          (fun ch ->
            if Buffer.length buf < 8
               && ((ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')
                   || (ch >= '0' && ch <= '9'))
            then Buffer.add_char buf ch)
          ext;
        Buffer.contents buf
      in
      if filtered = "" then "png" else filtered

let ensure_goal_output_dir ~create_dir output_dir =
  match output_dir with
  | Some dir -> Ok (dir, output_dir)
  | None ->
      (match create_dir () with
       | Ok dir -> Ok (dir, Some dir)
       | Error e -> Error e)

let objective_file_reference ~max_chars path =
  let reference = goal_file_prefix ^ path ^ goal_file_suffix in
  let actual = String.length reference in
  if actual > max_chars then
    Error
      (Printf.sprintf
         "Goal objective file reference is too long: %d characters. Limit: %d characters."
         actual max_chars)
  else Ok reference

let strip_prefix_suffix s prefix suffix =
  let ls = String.length s in
  let lp = String.length prefix and lx = String.length suffix in
  if ls >= lp + lx && String.sub s 0 lp = prefix
     && String.sub s (ls - lx) lx = suffix
  then Some (String.sub s lp (ls - lp - lx))
  else None

let is_uuid s =
  String.length s = 36
  && List.for_all
       (fun i -> s.[i] = '-')
       [ 8; 13; 18; 23 ]

(* objective_file_path *)
let objective_file_path ~attachment_dir objective codex_home =
  match strip_prefix_suffix objective goal_file_prefix goal_file_suffix with
  | None -> None
  | Some path ->
      if String.length path = 0 || path.[0] <> '/' then None
      else
        let parts = String.split_on_char '/' path in
        let n = List.length parts in
        if n < 2 then None
        else
          let attachment_id = List.nth parts (n - 2) in
          (match codex_home with
           | None -> None
           | Some home ->
               let expected =
                 home ^ "/" ^ attachment_dir ^ "/" ^ attachment_id ^ "/"
                 ^ goal_file_name
               in
               if path = expected && is_uuid attachment_id then Some path
               else None)

let objective_text_for_edit ~attachment_dir ~read_file objective codex_home =
  match objective_file_path ~attachment_dir objective codex_home with
  | None -> Ok objective
  | Some path ->
      (match read_file path with
       | Ok text -> Ok text
       | Error err ->
           Error
             (Printf.sprintf "Could not read goal objective file %s: %s"
                path err))

(* materialize_goal_draft decision core: host expands pastes, reads
   and writes attachments; effects record the write order. *)
let materialize_goal_draft ~max_chars ~expanded_objective draft
    ~output_dir =
  if Codex_markdown_table_render.trim_whitespace
       expanded_objective
     = ""
  then
    Error "Goal objective must not be empty."
  else
    let active = ref draft.placeholders in
    let replacements = ref [] in
    let image_lines = ref [] in
    let writes = ref [] in
    List.iteri
      (fun idx (placeholder, path) ->
        let skip =
          if placeholder = "" then false
          else if List.mem placeholder !active then begin
            active := List.filter (fun p -> p <> placeholder) !active;
            false
          end else true
        in
        if not skip then begin
          let extension = image_extension path in
          let dest =
            Printf.sprintf "%s/image-%d.%s" output_dir (idx + 1) extension
          in
          writes := !writes @ [ (path, dest) ];
          if placeholder = "" then
            image_lines :=
              !image_lines
              @ [ Printf.sprintf "- [Image #%d]: %s" (idx + 1) dest ]
          else
            replacements :=
              !replacements @ [ (placeholder, "image file: " ^ dest) ]
        end)
      draft.local_images;
    let objective =
      List.fold_left
        (fun text (placeholder, replacement) ->
          (* placeholder substitution, first occurrence per element *)
          match find_sub_from text placeholder 0 with
          | None -> text
          | Some i ->
              String.sub text 0 i ^ replacement
              ^ String.sub text (i + String.length placeholder)
                  (String.length text - i - String.length placeholder))
        (Codex_markdown_table_render.trim_whitespace
           expanded_objective)
        !replacements
    in
    let objective =
      append_section objective "Referenced image files:" !image_lines
    in
    let objective =
      append_section objective "Referenced image URLs:"
        (List.mapi
           (fun idx url -> Printf.sprintf "- [Image #%d]: %s" (idx + 1) url)
           draft.remote_image_urls)
    in
    if String.length objective > max_chars then
      let path = output_dir ^ "/" ^ goal_file_name in
      match objective_file_reference ~max_chars path with
      | Error e -> Error e
      | Ok reference ->
          Ok (reference, Some output_dir, !writes @ [ ("<objective>", path) ])
    else
      Ok
        ( objective,
          (if !writes = [] then None else Some output_dir),
          !writes )

(* ---- status/format.rs ---- *)

type status_field_id =
  | Named of string
  | Primary of string * int option
  | Secondary of string * int option
  | Credits of string
  | Monthly of string

type status_field = {
  field_id : status_field_id;
  label : string;
  value : string;
}

type report_row = {
  row_field : status_field option;
  row_lines : string list;
}

let report_row_spacer = { row_field = None; row_lines = [ "" ] }

type status_tab = {
  tab_lines : string list;
  tab_fields : ((int * int) * status_field) list;
}

type field_formatter = {
  indent : string;
  label_width : int;
  value_offset : int;
  value_indent : string;
}

let display_width s = String.length s

let from_labels labels max_label_width indent =
  let label_width =
    min max_label_width
      (List.fold_left (fun acc l -> max acc (display_width l)) 0 labels)
  in
  let value_offset = display_width indent + label_width + 1 + 2 in
  { indent; label_width; value_offset;
    value_indent = String.make value_offset ' ' }

let label_span formatter label =
  let padding = 2 + max 0 (formatter.label_width - display_width label) in
  formatter.indent ^ label ^ ":" ^ String.make padding ' '

let full_spans formatter label value_spans =
  label_span formatter label :: value_spans

let row_with_value formatter label spans value =
  { row_field =
      Some
        { field_id = Named label;
          label =
            (let rec drop i =
               if i < String.length label && label.[i] = ' ' then drop (i + 1)
               else i
             in
             let i = drop 0 in
             String.sub label i (String.length label - i));
          value };
    row_lines = [ String.concat "" (full_spans formatter label spans) ] }

let wrap_words width text =
  let width = max 1 width in
  let words = String.split_on_char ' ' text in
  let rec go line acc = function
    | [] -> List.rev (if line = "" then acc else line :: acc)
    | word :: rest ->
        let candidate = if line = "" then word else line ^ " " ^ word in
        if String.length candidate <= width || line = "" then
          go candidate acc rest
        else go word (line :: acc) rest
  in
  go "" [] words

let wrapped_row formatter label value width =
  let wrapped = wrap_words width value in
  match wrapped with
  | [] -> row_with_value formatter label [] value
  | first :: rest ->
      let row = row_with_value formatter label [ first ] value in
      { row with
        row_lines =
          row.row_lines
          @ List.map (fun line -> formatter.value_indent ^ line) rest }

let push_label labels seen label =
  if List.mem label seen then (labels, seen)
  else (labels @ [ label ], label :: seen)
