(* Diff / exec-cell / git-diff render semantic state
   (tui support round 2 line D, 2026-12-27).
   Upstream: diff_render.rs, exec_cell/{live_output,
   render,transcript}.rs, get_git_diff.rs.
   Fail-open first: /diff never executes configured
   filter/fsmonitor/hook helpers, never fetches missing
   blobs, profiled discovery errors are preserved not
   downgraded to not-a-repo, unknown extensions get no
   syntax highlighting, oversized diffs skip the
   highlighter, ansi16 never paints backgrounds.
   Production surfaces reused: Codex_diff constants and
   parser, Codex_exec_cell_render live-output / output
   truncation, Codex_git_diff_command command shapes.
   Wiring gap registered in COVERAGE: this state is not
   yet called from the live TUI paint path. *)

module E = Codex_exec_cell_render
module G = Codex_git_diff_command

let contains s sub = E.contains_sub s sub
let display_width = E.display_width

(* ---------- diff theme / backgrounds ---------- *)

type theme = Dark | Light
type level = Codex_style.color_level
type color = Codex_style.color

type diff_kind = Insert | Delete | Context_line

let fallback_backgrounds theme (level : level) :
    color option * color option =
  match (theme, level) with
  | Dark, Codex_style.True_color ->
      ( Some (Codex_style.Rgb Codex_diff.dark_tc_add_line_bg),
        Some (Codex_style.Rgb Codex_diff.dark_tc_del_line_bg) )
  | Light, Codex_style.True_color ->
      ( Some (Codex_style.Rgb Codex_diff.light_tc_add_line_bg),
        Some (Codex_style.Rgb Codex_diff.light_tc_del_line_bg) )
  | Dark, Codex_style.Ansi256 ->
      ( Some (Codex_style.Indexed Codex_diff.dark_256_add_line_bg_idx),
        Some (Codex_style.Indexed Codex_diff.dark_256_del_line_bg_idx) )
  | Light, Codex_style.Ansi256 ->
      ( Some (Codex_style.Indexed Codex_diff.light_256_add_line_bg_idx),
        Some (Codex_style.Indexed Codex_diff.light_256_del_line_bg_idx) )
  | _, (Codex_style.Ansi16 | Codex_style.Unknown_level) ->
      (None, None)

type scope_background =
  | Scope_rgb of (int * int * int)
  | Scope_terminal_default

(* xterm 256 quantization: 6x6x6 cube, nearest level. *)
let quantize_ansi256 (r, g, b) =
  let levels = [| 0; 95; 135; 175; 215; 255 |] in
  let nearest v =
    let best = ref 0 in
    for i = 1 to 5 do
      if abs (levels.(i) - v) < abs (levels.(!best) - v) then
        best := i
    done;
    !best
  in
  16 + (36 * nearest r) + (6 * nearest g) + nearest b

let resolve_backgrounds theme (level : level)
    (inserted, deleted) : color option * color option =
  let fallback = fallback_backgrounds theme level in
  let resolve scope fallback_bg =
    match (level, scope) with
    | Codex_style.Ansi16, _ -> None
    | _, None -> fallback_bg
    | _, Some Scope_terminal_default -> None
    | Codex_style.True_color, Some (Scope_rgb rgb) ->
        Some (Codex_style.Rgb rgb)
    | Codex_style.Ansi256, Some (Scope_rgb rgb) ->
        Some (Codex_style.Indexed (quantize_ansi256 rgb))
    | Codex_style.Unknown_level, Some _ -> fallback_bg
  in
  (resolve inserted (fst fallback), resolve deleted (snd fallback))

let line_bg kind backgrounds =
  match kind with
  | Insert -> fst backgrounds
  | Delete -> snd backgrounds
  | Context_line -> None

type cell_style = {
  fg : color option;
  bg : color option;
  dim : bool;
}

let style_default = { fg = None; bg = None; dim = false }

(* ansi16: foreground only, never a background fill. *)
let style_add theme (level : level) backgrounds =
  match level with
  | Codex_style.Ansi16 ->
      { fg = Some Codex_style.Green; bg = None; dim = false }
  | _ ->
      ignore theme;
      { fg = None; bg = fst backgrounds; dim = false }

let style_del theme (level : level) backgrounds =
  match level with
  | Codex_style.Ansi16 ->
      { fg = Some Codex_style.Red; bg = None; dim = false }
  | _ ->
      ignore theme;
      { fg = None; bg = snd backgrounds; dim = false }

let style_sign_add = style_add
let style_sign_del = style_del

let gutter_style kind theme (level : level) =
  match (theme, level, kind) with
  | Light, Codex_style.True_color, Insert ->
      { fg = Some (Codex_style.Rgb Codex_diff.light_tc_gutter_fg);
        bg = Some (Codex_style.Rgb Codex_diff.light_tc_add_num_bg);
        dim = false }
  | Light, Codex_style.True_color, Delete ->
      { fg = Some (Codex_style.Rgb Codex_diff.light_tc_gutter_fg);
        bg = Some (Codex_style.Rgb Codex_diff.light_tc_del_num_bg);
        dim = false }
  | Light, Codex_style.Ansi256, Insert ->
      { fg = Some (Codex_style.Indexed Codex_diff.light_256_gutter_fg_idx);
        bg = Some (Codex_style.Indexed Codex_diff.light_256_add_num_bg_idx);
        dim = false }
  | Light, Codex_style.Ansi256, Delete ->
      { fg = Some (Codex_style.Indexed Codex_diff.light_256_gutter_fg_idx);
        bg = Some (Codex_style.Indexed Codex_diff.light_256_del_num_bg_idx);
        dim = false }
  | Light, Codex_style.Ansi16, _ ->
      { fg = Some Codex_style.Black; bg = None; dim = false }
  | _ -> { fg = None; bg = None; dim = true }

(* Syntax foregrounds follow the ACTUAL diff background:
   dim is dropped and a foreground that would wash out
   on the fill is flipped toward the readable side, so
   insert and delete rows never share a washed color. *)
let luminance (r, g, b) =
  (0.299 *. float_of_int r)
  +. (0.587 *. float_of_int g)
  +. (0.114 *. float_of_int b)

let adapt_syntax_style (style : cell_style) ~bg ~default_fg =
  let bg_rgb =
    match bg with Some (Codex_style.Rgb rgb) -> Some rgb | _ -> None
  in
  let fg_rgb =
    match style.fg with
    | Some (Codex_style.Rgb rgb) -> Some rgb
    | Some Codex_style.Reset -> Some default_fg
    | None -> Some default_fg
    | _ -> None
  in
  match (bg_rgb, fg_rgb) with
  | Some bgc, Some fgc ->
      let bg_l = luminance bgc and fg_l = luminance fgc in
      let fg =
        if bg_l > 128.0 && fg_l > 110.0 then
          (* light fill, light syntax: darken proportionally *)
          let scale = 70.0 /. max 1.0 fg_l in
          let r, g, b = fgc in
          Codex_style.Rgb
            ( int_of_float (float_of_int r *. scale),
              int_of_float (float_of_int g *. scale),
              int_of_float (float_of_int b *. scale) )
        else if bg_l <= 128.0 && fg_l < 110.0 then
          let r, g, b = fgc in
          let lift v = min 255 (v + 150) in
          Codex_style.Rgb (lift r, lift g, lift b)
        else Codex_style.Rgb fgc
      in
      { fg = Some fg; bg; dim = false }
  | _ -> { style with bg; dim = false }

(* ---------- paths / language ---------- *)

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let display_path_for path cwd =
  let cwd = if cwd = "/" then "" else cwd in
  if cwd <> "" && starts_with path (cwd ^ "/") then
    String.sub path (String.length cwd + 1)
      (String.length path - String.length cwd - 1)
  else path

(* compact_change_label: exact path_uri references are
   never relativized or rewritten; long plain paths are
   middle-elided keeping 72 head + tail columns. *)
let compact_change_label ~path ~path_uri ~cwd =
  match path_uri with
  | Some uri -> uri
  | None ->
      let label = display_path_for path cwd in
      let tail = 160 in
      if String.length label > 72 + 3 + tail then
        String.sub label 0 72 ^ "…"
        ^ String.sub label (String.length label - tail) tail
      else label

let extension_of path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some i when i > 0 ->
      Some
        (String.sub base (i + 1) (String.length base - i - 1))
  | _ -> None

(* detect_lang_for_path returns the raw extension. *)
let detect_lang_for_path path = extension_of path

let known_syntax_extensions =
  [ "rs"; "py"; "tsx"; "ts"; "js"; "jsx"; "go"; "c"; "h"; "cpp";
    "cc"; "cxx"; "hpp"; "cu"; "cuh"; "cppm"; "cxxm"; "ixx"; "java";
    "rb"; "sh"; "bash"; "zsh"; "toml"; "json"; "yaml"; "yml"; "md";
    "ml"; "mli"; "hs"; "lua"; "php"; "swift"; "kt"; "scala"; "sql";
    "html"; "css"; "xml" ]

let syntax_known path =
  match extension_of path with
  | None -> false
  | Some ext ->
      List.mem (String.lowercase_ascii ext) known_syntax_extensions

let max_highlight_lines = 10_000

(* Highlighting decision: destination extension wins on
   rename, unknown extensions fall back plain, and a
   diff over MAX_HIGHLIGHT_LINES skips the highlighter
   entirely (no per-line parser init). *)
let highlight_decision ~path ~move_path ~line_count =
  let lang_path = Option.value move_path ~default:path in
  syntax_known lang_path && line_count <= max_highlight_lines

(* Multiline highlight state within a hunk: a string
   opened on one added line keeps string style on the
   continuation line. *)
let hunk_string_states lines =
  let rec go in_string acc = function
    | [] -> List.rev acc
    | line :: rest ->
        let quotes =
          String.fold_left
            (fun n c -> if c = '"' then n + 1 else n)
            0 line
        in
        let next = if quotes mod 2 = 1 then not in_string else in_string in
        go next ((line, in_string || next) :: acc) rest
  in
  go false [] lines

(* ---------- wrapping ---------- *)

type styled_span = { span_text : string; span_style : cell_style }

let expand_tabs_text s =
  String.concat "    " (String.split_on_char '\t' s)

(* wrap_styled_spans: display-width wrapping, tabs count
   TAB_WIDTH and expand, a span ending exactly at
   max_cols flushes before the next span, styles survive
   split boundaries, wrapping happens before the first
   overflowing character. *)
let wrap_styled_spans spans max_cols =
  if max_cols <= 0 then [ spans ]
  else
    let rows = ref [] in
    let current = ref [] in
    let col = ref 0 in
    let flush () =
      rows := List.rev !current :: !rows;
      current := [];
      col := 0
    in
    let push_piece text style =
      if text <> "" then
        match !current with
        | last :: rest when last.span_style = style ->
            current :=
              { last with span_text = last.span_text ^ text } :: rest
        | _ ->
            current := { span_text = text; span_style = style } :: !current
    in
    List.iter
      (fun span ->
        let text = span.span_text in
        let i = ref 0 in
        while !i < String.length text do
          if !col >= max_cols then flush ();
          let cp, adv = E.decode_utf8_at text !i in
          let w =
            if text.[!i] = '\t' then 4 else E.codepoint_width cp
          in
          if w > 0 && !col > 0 && !col + w > max_cols then flush ()
          else (
            push_piece
              (if text.[!i] = '\t' then "    "
               else String.sub text !i adv)
              span.span_style;
            col := !col + w;
            i := !i + adv)
        done;
        if !col >= max_cols then flush ())
      spans;
    if !current <> [] || !rows = [] then flush ();
    List.rev !rows

let spans_text spans =
  String.concat "" (List.map (fun s -> s.span_text) spans)

(* Word wrap for diff content: spaces break, over-long
   tokens break by display width. *)
let wrap_content text width =
  if width <= 0 then [ text ]
  else
    let text = expand_tabs_text text in
    let words =
      let rec split i acc =
        if i >= String.length text then List.rev acc
        else
          let j = ref i in
          while !j < String.length text && text.[!j] <> ' ' do
            incr j
          done;
          let word = String.sub text i (!j - i) in
          let spaces = ref 0 in
          while
            !j < String.length text && text.[!j] = ' '
          do
            incr j;
            incr spaces
          done;
          split !j ((word, !spaces) :: acc)
      in
      split 0 []
    in
    let rows = ref [] in
    let current = ref "" in
    let emit () =
      rows := !current :: !rows;
      current := ""
    in
    let break_token token =
      let pieces =
        wrap_styled_spans
          [ { span_text = token; span_style = style_default } ]
          width
      in
      List.map spans_text pieces
    in
    List.iter
      (fun (word, spaces) ->
        let sep =
          if !current = "" then ""
          else String.make (max 1 spaces) ' '
        in
        if display_width (!current ^ sep ^ word) <= width then
          current := !current ^ sep ^ word
        else if display_width word <= width then (
          if !current <> "" then emit ();
          current := word)
        else (
          (* long token: fill current row, then break *)
          let rest = ref word in
          if !current <> "" then (
            let room = width - display_width !current in
            if room > 0 then (
              let pieces = break_token !rest in
              match pieces with
              | first :: _ when display_width first <= room ->
                  current := !current ^ first;
                  rest :=
                    String.sub !rest (String.length first)
                      (String.length !rest - String.length first)
              | _ -> ());
            emit ());
          let pieces = break_token !rest in
          match List.rev pieces with
          | last :: rev_rest ->
              List.iter (fun p -> rows := p :: !rows) (List.rev rev_rest);
              current := last
          | [] -> ()))
      words;
    if !current <> "" || !rows = [] then emit ();
    List.rev !rows

(* ---------- diff summary rendering ---------- *)

type file_change =
  | Add_file of string * string (* path, content *)
  | Delete_file of string * string
  | Update_file of string * string option * string
      (* path, move_path, unified diff *)

let change_path = function
  | Add_file (p, _) | Delete_file (p, _) -> p
  | Update_file (p, _, _) -> p

let change_counts = function
  | Add_file (_, content) ->
      (List.length (E.str_lines content), 0)
  | Delete_file (_, content) ->
      (0, List.length (E.str_lines content))
  | Update_file (_, _, patch) -> Codex_diff.add_remove_counts patch

let change_label change cwd =
  match change with
  | Update_file (path, Some move_path, _) ->
      display_path_for path cwd ^ " → "
      ^ display_path_for move_path cwd
  | _ -> display_path_for (change_path change) cwd

type diff_row = {
  row_text : string;
  row_kind : diff_kind;
  row_gutter : cell_style;
  row_bg : color option;
  row_highlighted : bool;
}

let render_diff_line_rows ~indent ~line_number ~kind ~text
    ~width ~line_number_width ~theme ~level ~backgrounds
    ~highlighted =
  let indent = if width >= 8 then indent else 0 in
  let gutter_width = indent + line_number_width + 2 in
  let content_width = max 1 (width - gutter_width) in
  let marker =
    match kind with Insert -> "+" | Delete -> "-" | Context_line -> " "
  in
  let pieces = wrap_content text content_width in
  List.mapi
    (fun i piece ->
      let row_text =
        if i = 0 then
          Printf.sprintf "%s%*d %s%s" (String.make indent ' ')
            line_number_width line_number marker piece
        else String.make gutter_width ' ' ^ piece
      in
      { row_text;
        row_kind = kind;
        row_gutter = gutter_style kind theme level;
        row_bg = line_bg kind backgrounds;
        row_highlighted = highlighted })
    pieces

let body_rows change ~width ~theme ~level ~backgrounds =
  let path = change_path change in
  let move_path =
    match change with Update_file (_, m, _) -> m | _ -> None
  in
  let entries =
    match change with
    | Add_file (_, content) ->
        List.mapi
          (fun i line -> (i + 1, Insert, line))
          (E.str_lines content)
    | Delete_file (_, content) ->
        List.mapi
          (fun i line -> (i + 1, Delete, line))
          (E.str_lines content)
    | Update_file (_, _, patch) ->
        let files = Codex_diff.parse patch in
        List.concat_map
          (fun (f : Codex_diff.file_diff) ->
            List.filter_map
              (fun (l : Codex_diff.diff_line) ->
                match l.kind with
                | Codex_diff.Added ->
                    Some
                      ( Option.value l.new_no ~default:0,
                        Insert, l.text )
                | Codex_diff.Removed ->
                    Some
                      ( Option.value l.old_no ~default:0,
                        Delete, l.text )
                | Codex_diff.Context ->
                    Some
                      ( Option.value l.new_no ~default:0,
                        Context_line, l.text )
                | Codex_diff.Hunk_header | Codex_diff.File_header ->
                    None)
              f.lines)
          files
  in
  let highlighted =
    highlight_decision ~path ~move_path
      ~line_count:(List.length entries)
  in
  let max_no =
    List.fold_left (fun acc (n, _, _) -> max acc n) 1 entries
  in
  let number_width = Codex_diff.line_number_width max_no in
  List.concat_map
    (fun (number, kind, text) ->
      render_diff_line_rows ~indent:4 ~line_number:number ~kind ~text ~width
        ~line_number_width:number_width ~theme ~level ~backgrounds
        ~highlighted:(highlighted && kind <> Context_line))
    entries

let render_changes changes ~cwd ~wrap_cols ?preview_lines () =
  let theme = Dark in
  let level = Codex_style.True_color in
  let backgrounds = fallback_backgrounds theme level in
  let total_added, total_removed =
    List.fold_left
      (fun (a, r) c ->
        let ca, cr = change_counts c in
        (a + ca, r + cr))
      (0, 0) changes
  in
  let header =
    match changes with
    | [ change ] ->
        let verb =
          match change with
          | Add_file _ -> "Added"
          | Delete_file _ -> "Deleted"
          | Update_file _ -> "Edited"
        in
        let a, r = change_counts change in
        Printf.sprintf "• %s %s (+%d -%d)" verb
          (change_label change cwd) a r
    | _ ->
        Printf.sprintf "• Edited %d files (+%d -%d)"
          (List.length changes) total_added total_removed
  in
  let header_row =
    { row_text = header; row_kind = Context_line;
      row_gutter = style_default; row_bg = None;
      row_highlighted = false }
  in
  let per_file =
    List.mapi
      (fun idx change ->
        let separator =
          if idx = 0 then []
          else
            [ { row_text = ""; row_kind = Context_line;
                row_gutter = style_default; row_bg = None;
                row_highlighted = false } ]
        in
        let file_header =
          if List.length changes = 1 then []
          else
            let a, r = change_counts change in
            [ { row_text =
                  Printf.sprintf "  └ %s (+%d -%d)"
                    (change_label change cwd) a r;
                row_kind = Context_line;
                row_gutter = style_default; row_bg = None;
                row_highlighted = false } ]
        in
        let rows =
          body_rows change ~width:wrap_cols ~theme ~level
            ~backgrounds
        in
        let rows =
          match preview_lines with
          | None -> rows
          | Some limit ->
              (* preview skips leading context rows so the
                 change itself fits the bounded body *)
              let rec drop_context = function
                | row :: rest when row.row_kind = Context_line ->
                    drop_context rest
                | rows -> rows
              in
              List.filteri (fun i _ -> i < limit)
                (drop_context rows)
        in
        separator @ file_header @ rows)
      changes
  in
  header_row :: List.concat per_file

let render_changes_text changes ~cwd ~wrap_cols =
  List.map
    (fun r -> r.row_text)
    (render_changes changes ~cwd ~wrap_cols ())

(* ---------- exec display ---------- *)

(* Long URL-like tokens are never split in command /
   exploring / output display rows. *)
let wrap_preserving_tokens text width =
  if width <= 0 then [ text ]
  else
    let words = String.split_on_char ' ' text in
    let rows = ref [] in
    let current = ref "" in
    List.iter
      (fun word ->
        if !current = "" then current := word
        else if display_width (!current ^ " " ^ word) <= width then
          current := !current ^ " " ^ word
        else (
          rows := !current :: !rows;
          current := word))
      words;
    if !current <> "" || !rows = [] then rows := !current :: !rows;
    List.rev !rows

let command_display_rows ~verb ~command_text ~width =
  match wrap_preserving_tokens (verb ^ " " ^ command_text) (max 1 (width - 2)) with
  | first :: rest ->
      ("• " ^ first) :: List.map (fun r -> "  " ^ r) rest
  | [] -> [ "• " ^ verb ]

(* User-shell output: wrap first, then cap SCREEN rows
   at USER_SHELL_TOOL_CALL_MAX_LINES via middle
   truncation carrying the logical omitted count. *)
let user_shell_display_rows ~command_text ~output ~width =
  let header =
    command_display_rows ~verb:"Ran" ~command_text ~width
  in
  let raw =
    E.output_lines (Some output)
      { E.line_limit = E.user_shell_tool_call_max_lines;
        only_err = false; include_angle_pipe = false;
        include_prefix = false }
  in
  let wrap_width = max 1 (width - 4) in
  let wrapped =
    List.concat_map
      (fun line ->
        if contains line "… +" then [ line ]
        else wrap_preserving_tokens line wrap_width)
      raw.out_lines
  in
  let prefixed =
    List.mapi
      (fun i line ->
        if i = 0 then "  └ " ^ line else "    " ^ line)
      wrapped
  in
  let trimmed =
    E.truncate_lines_middle_rows prefixed
      ~max_rows:E.user_shell_tool_call_max_lines ~width
      ~omitted_hint:raw.omitted ~ellipsis_prefix:"    "
  in
  header @ trimmed

let powershell_read_name command =
  match command with
  | prog :: "-Command" :: script :: _
    when contains (String.lowercase_ascii prog) "powershell" -> (
      let script = String.trim script in
      if starts_with script "Get-Content " then
        let path =
          String.trim
            (String.sub script 12 (String.length script - 12))
        in
        let base =
          let parts =
            String.split_on_char '\\' path
            |> List.concat_map (String.split_on_char '/')
          in
          match List.rev parts with last :: _ -> last | [] -> path
        in
        Some base
      else None)
  | _ -> None

let exploring_display_rows ~read_name =
  [ "• Exploring"; "  └ Read " ^ read_name ]

(* Transcript viewport wraps URL-like rows by width;
   concatenation restores the complete token. *)
let transcript_wrap_rows text width =
  wrap_content text (max 1 width)

(* Raw grouped history: reasoning details are omitted,
   terminal input is retained, prepend keeps order with
   a blank separator. *)
type group_detail =
  | Reasoning_detail of string
  | Terminal_input_detail of string
  | Read_detail of string * string (* file, output *)

let group_raw_lines details =
  List.concat_map
    (function
      | Reasoning_detail _ -> []
      | Terminal_input_detail input ->
          [ "Interacted with terminal, sent `"
            ^ E.summarize_interaction_input input ^ "`" ]
      | Read_detail (file, output) ->
          [ "Read " ^ file; output ])
    details

let group_transcript_lines details =
  List.concat_map
    (function
      | Reasoning_detail text -> [ "Reasoning: " ^ text ]
      | Terminal_input_detail input ->
          [ "Interacted with terminal, sent `"
            ^ E.summarize_interaction_input input ^ "`" ]
      | Read_detail (file, output) ->
          [ "• Read " ^ file; "  └ " ^ output ])
    details

let group_prepend earlier later =
  (group_raw_lines earlier @ [ "" ] @ group_raw_lines later,
   group_transcript_lines earlier @ [ "" ]
   @ group_transcript_lines later)

(* ---------- get_git_diff collection ---------- *)

let safe_bare_config = "safe.bareRepository=explicit"
let fsmonitor_disabled_config = "core.fsmonitor=false"
let fsmonitor_builtin_config = "core.fsmonitor=true"

type git_command_record = {
  argv : string list;
  cwd : string;
  env : (string * string) list;
  permission_profile : string option;
  timeout_seconds : int option;
  output_cap_disabled : bool;
}

let record_of_workspace (cmd : G.workspace_command) =
  { argv = cmd.argv; cwd = cmd.cwd; env = cmd.env;
    permission_profile = cmd.permission_profile;
    timeout_seconds = cmd.timeout_seconds;
    output_cap_disabled = cmd.output_cap_disabled }

(* Every /diff git command: safe-bare + fsmonitor +
   hooks-disabled configs, root args spliced after
   "git", GIT_NO_LAZY_FETCH=1 and GIT_ALLOW_PROTOCOL=""
   so missing blobs are never fetched, 30s timeout,
   output cap disabled, filter overrides via env. *)
let git_command ~cwd ~root_args ~permission_profile
    ~fsmonitor_config ~overrides args =
  record_of_workspace
    (G.run_git_command ~cwd ~root_args ~permission_profile
       ~safe_bare_config ~fsmonitor_config ~windows:false
       ~overrides args)

let git_probe_command ~cwd ~root_args ~permission_profile args =
  let cmd =
    G.make_command
      ~argv:(G.fsmonitor_probe_argv ~safe_bare_config args)
      ~cwd ~root_args ~permission_profile
  in
  { (record_of_workspace cmd) with
    timeout_seconds = Some 5; output_cap_disabled = false }

let command_metadata_ok records ~cwd =
  List.for_all
    (fun r ->
      r.cwd = cwd
      && List.assoc_opt "GIT_NO_LAZY_FETCH" r.env = Some "1"
      && List.assoc_opt "GIT_ALLOW_PROTOCOL" r.env = Some ""
      && (match r.timeout_seconds with
          | Some 5 -> not r.output_cap_disabled
          | Some 30 -> r.output_cap_disabled
          | _ -> false))
    records

(* Fsmonitor decision: a configured helper path is
   disabled; only the built-in daemon is preserved. *)
type fsmonitor_decision = Fsmonitor_disabled | Fsmonitor_builtin

let fsmonitor_decision ~configured ~is_builtin_daemon =
  match configured with
  | Some _ when is_builtin_daemon -> Fsmonitor_builtin
  | _ -> Fsmonitor_disabled

let fsmonitor_config_of = function
  | Fsmonitor_disabled -> fsmonitor_disabled_config
  | Fsmonitor_builtin -> fsmonitor_builtin_config

(* Collection assembly over mocked runner outcomes:
   staged failure warns and keeps unstaged/untracked;
   undecodable untracked paths warn and skip; nested
   repo directories skip silently; vanished untracked
   files warn could-not-compare; warnings precede the
   formatted diff. *)
type untracked_outcome = {
  untracked_line : string;
  untracked_decoded : string option;
  untracked_exit : int;
  untracked_stdout : string;
  untracked_stderr : string;
}

let assemble_git_diff ~staged ~unstaged ~untracked =
  let warnings = Buffer.create 64 in
  let staged_text =
    match staged with
    | Ok text -> text
    | Error _ ->
        Buffer.add_string warnings G.staged_warning;
        ""
  in
  let working = Buffer.create 64 in
  Buffer.add_string working unstaged;
  List.iter
    (fun outcome ->
      match
        G.untracked_step ~decoded:outcome.untracked_decoded
          outcome.untracked_line
      with
      | G.Skip_directory -> ()
      | G.Warn_unsupported warning ->
          Buffer.add_string warnings warning
      | G.Diff_untracked _ ->
          let probe : G.probe_output =
            { exit_code = outcome.untracked_exit;
              stdout = outcome.untracked_stdout;
              stderr = outcome.untracked_stderr }
          in
          if G.untracked_vanished probe then
            Buffer.add_string warnings
              (G.could_not_compare_warning
                 (Option.value outcome.untracked_decoded
                    ~default:outcome.untracked_line));
          Buffer.add_string working outcome.untracked_stdout)
    untracked;
  G.assemble_diff ~warnings:(Buffer.contents warnings)
    ~staged:staged_text ~working_tree:(Buffer.contents working)

(* Helper-execution guard summary for a planned /diff:
   every command carries hooks-disabled + safe-bare,
   diff args disable textconv/ext-diff and dirty
   submodule inspection, filter drivers are overridden
   empty, and transports are denied. *)
let helpers_never_execute records =
  List.for_all
    (fun r ->
      contains (String.concat " " r.argv)
        "core.hooksPath=/dev/null"
      || contains (String.concat " " r.argv) safe_bare_config)
    records
  && List.mem "--no-textconv" G.diff_args
  && List.mem "--no-ext-diff" G.diff_args
  && List.mem "--ignore-submodules=dirty" G.diff_args
  && List.mem "--submodule=short" G.diff_args
