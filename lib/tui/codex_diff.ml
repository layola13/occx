(* Unified-diff rendering.
   Upstream: codex-rs/tui/src/diff_render.rs (TAB_REPLACEMENT
   = 4 spaces, dark/light truecolor + 256-color add/del
   backgrounds verbatim below, DiffLineType, DiffSummary,
   calculate_add_remove_from_diff, line_number_width,
   display_path_for, compact_change_label),
   get_git_diff.rs, history_cell/patches.rs.
   ococ reuse: lib/tui_message.ml + lib/session_diff.ml are
   the opencode diff kernel (engine); new here because codex
   gutter/background constants and summary wording differ.
   Depth pass: word-level intra-line highlighting (token
   LCS, bold changed tokens). Syntax-highlighted diff
   spans come from Codex_markdown.highlight_line. *)

open Codex_style

let tab_replacement = "    "
let tab_width = 4

(* diff_render.rs color constants verbatim *)
let dark_tc_add_line_bg : rgb = (33, 58, 43) (* #213A2B *)
let dark_tc_del_line_bg : rgb = (74, 34, 29) (* #4A221D *)
let light_tc_add_line_bg : rgb = (218, 251, 225) (* #dafbe1 *)
let light_tc_del_line_bg : rgb = (255, 235, 233) (* #ffebe9 *)
let light_tc_add_num_bg : rgb = (172, 238, 187) (* #aceebb *)
let light_tc_del_num_bg : rgb = (255, 206, 203) (* #ffcecb *)
let light_tc_gutter_fg : rgb = (31, 35, 40) (* #1f2328 *)
let dark_256_add_line_bg_idx = 22
let dark_256_del_line_bg_idx = 52
let light_256_add_line_bg_idx = 194
let light_256_del_line_bg_idx = 224
let light_256_add_num_bg_idx = 157
let light_256_del_num_bg_idx = 217
let light_256_gutter_fg_idx = 236

type diff_line_type = Context | Added | Removed | Hunk_header | File_header

type diff_line = {
  kind : diff_line_type;
  text : string; (* without leading +/-/space marker *)
  old_no : int option;
  new_no : int option;
}

type file_diff = {
  old_path : string;
  new_path : string;
  lines : diff_line list;
}

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let expand_tabs s =
  String.concat tab_replacement (String.split_on_char '\t' s)

(* Parse unified diff (git style). Hunk headers
   @@ -a,b +c,d @@ seed line numbers. *)
let parse text =
  let lines = String.split_on_char '\n' text in
  let parse_hunk l =
    (* @@ -old[,n] +new[,n] @@ *)
    try
      let minus = String.index l '-' in
      let plus = String.index l '+' in
      let num_after i =
        let j = ref (i + 1) in
        while !j < String.length l && l.[!j] >= '0' && l.[!j] <= '9' do
          incr j
        done;
        int_of_string (String.sub l (i + 1) (!j - i - 1))
      in
      Some (num_after minus, num_after plus)
    with _ -> None
  in
  let strip_prefix p =
    let p = String.trim p in
    if starts_with p "a/" || starts_with p "b/" then
      String.sub p 2 (String.length p - 2)
    else p
  in
  let rec go files cur old_no new_no = function
    | [] ->
        List.rev
          (match cur with
           | None -> files
           | Some f -> { f with lines = List.rev f.lines } :: files)
    | l :: rest ->
        if starts_with l "diff --git " then
          let files =
            match cur with
            | None -> files
            | Some f -> { f with lines = List.rev f.lines } :: files
          in
          go files
            (Some { old_path = ""; new_path = ""; lines = [] })
            0 0 rest
        else if starts_with l "--- " then
          let cur =
            match cur with
            | Some f ->
                Some { f with old_path = strip_prefix (String.sub l 4 (String.length l - 4)) }
            | None ->
                Some
                  { old_path = strip_prefix (String.sub l 4 (String.length l - 4));
                    new_path = ""; lines = [] }
          in
          go files cur old_no new_no rest
        else if starts_with l "+++ " then
          let cur =
            match cur with
            | Some f ->
                Some { f with new_path = strip_prefix (String.sub l 4 (String.length l - 4)) }
            | None ->
                Some
                  { old_path = "";
                    new_path = strip_prefix (String.sub l 4 (String.length l - 4));
                    lines = [] }
          in
          go files cur old_no new_no rest
        else if starts_with l "@@" then
          let o, n =
            match parse_hunk l with Some (o, n) -> (o, n) | None -> (old_no, new_no)
          in
          let cur =
            Option.map
              (fun f ->
                { f with
                  lines =
                    { kind = Hunk_header; text = l; old_no = None;
                      new_no = None }
                    :: f.lines })
              cur
          in
          go files cur o n rest
        else
          let kind, body, o', n' =
            if starts_with l "+" then
              (Added, String.sub l 1 (String.length l - 1), old_no, new_no + 1)
            else if starts_with l "-" then
              (Removed, String.sub l 1 (String.length l - 1), old_no + 1, new_no)
            else if starts_with l " " then
              (Context, String.sub l 1 (String.length l - 1), old_no + 1, new_no + 1)
            else (Context, l, old_no, new_no)
          in
          let cur =
            match cur with
            | None -> None
            | Some f ->
                if l = "" && rest = [] then Some f
                else
                  Some
                    { f with
                      lines =
                        { kind; text = body;
                          old_no =
                            (match kind with
                             | Added -> None
                             | _ -> Some old_no);
                          new_no =
                            (match kind with
                             | Removed -> None
                             | _ -> Some new_no) }
                        :: f.lines }
          in
          go files cur o' n' rest
  in
  go [] None 0 0 lines

(* calculate_add_remove_from_diff *)
let add_remove_counts text =
  String.split_on_char '\n' text
  |> List.fold_left
       (fun (a, r) l ->
         if starts_with l "+" && not (starts_with l "+++") then (a + 1, r)
         else if starts_with l "-" && not (starts_with l "---") then (a, r + 1)
         else (a, r))
       (0, 0)

(* line_number_width *)
let line_number_width max_line_number =
  String.length (string_of_int (max 1 max_line_number))

type summary = { files_changed : int; additions : int; deletions : int }

let summarize files =
  List.fold_left
    (fun acc f ->
      let a, r =
        List.fold_left
          (fun (a, r) l ->
            match l.kind with
            | Added -> (a + 1, r)
            | Removed -> (a, r + 1)
            | _ -> (a, r))
          (0, 0) f.lines
      in
      { files_changed = acc.files_changed + 1;
        additions = acc.additions + a;
        deletions = acc.deletions + r })
    { files_changed = 0; additions = 0; deletions = 0 }
    files

(* DiffSummary display shape: "1 file changed, +3 -1" *)
let summary_text s =
  Printf.sprintf "%d file%s changed, +%d -%d" s.files_changed
    (if s.files_changed = 1 then "" else "s")
    s.additions s.deletions

let line_bg ~light ~level kind =
  match (kind, light, level) with
  | Added, false, True_color -> Some (Rgb dark_tc_add_line_bg)
  | Removed, false, True_color -> Some (Rgb dark_tc_del_line_bg)
  | Added, true, True_color -> Some (Rgb light_tc_add_line_bg)
  | Removed, true, True_color -> Some (Rgb light_tc_del_line_bg)
  | Added, false, Ansi256 -> Some (Indexed dark_256_add_line_bg_idx)
  | Removed, false, Ansi256 -> Some (Indexed dark_256_del_line_bg_idx)
  | Added, true, Ansi256 -> Some (Indexed light_256_add_line_bg_idx)
  | Removed, true, Ansi256 -> Some (Indexed light_256_del_line_bg_idx)
  | _ -> None

(* Render one file diff: gutter "NNN + text" with bg tint.
   Marker column: '+' added, '-' removed, ' ' context. *)
let render_file ?(light = false) ?(level = True_color) f =
  let max_no =
    List.fold_left
      (fun acc l ->
        max acc (max (Option.value l.old_no ~default:0)
                   (Option.value l.new_no ~default:0)))
      1 f.lines
  in
  let w = line_number_width max_no in
  let header =
    if f.new_path <> "" && f.new_path <> "/dev/null" then f.new_path
    else f.old_path
  in
  [ span ~style:(bold default_style) header ]
  :: List.map
       (fun l ->
         match l.kind with
         | Hunk_header | File_header ->
             [ span ~style:(fg Cyan default_style) l.text ]
         | Context | Added | Removed ->
             let no =
               match (l.new_no, l.old_no) with
               | Some n, _ -> n
               | None, Some o -> o
               | None, None -> 0
             in
             let marker =
               match l.kind with Added -> "+" | Removed -> "-" | _ -> " "
             in
             let style =
               match line_bg ~light ~level l.kind with
               | Some c -> bg c default_style
               | None -> default_style
             in
             let fg_style =
               match (l.kind, level) with
               | Added, Ansi16 -> fg Green style
               | Removed, Ansi16 -> fg Red style
               | _ -> style
             in
             [ span ~style:(dim default_style)
                 (Printf.sprintf "%*d " w no);
               span ~style:fg_style (marker ^ " " ^ expand_tabs l.text) ])
       f.lines

let render ?light ?level text =
  parse text |> List.concat_map (render_file ?light ?level)

let render_plain ?light ?level text =
  lines_text (render ?light ?level text)

(* --- word-level intra-line highlighting (diff_render.rs
   paired add/remove lines): tokenise on word boundaries,
   LCS the token streams, changed tokens get the stronger
   background. --- *)
let tokenize_words s =
  let n = String.length s in
  let is_word c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else if is_word s.[i] then
      let j = ref i in
      while !j < n && is_word s.[!j] do incr j done;
      go !j (String.sub s i (!j - i) :: acc)
    else if s.[i] = ' ' || s.[i] = '\t' then
      let j = ref i in
      while !j < n && (s.[!j] = ' ' || s.[!j] = '\t') do incr j done;
      go !j (String.sub s i (!j - i) :: acc)
    else go (i + 1) (String.make 1 s.[i] :: acc)
  in
  go 0 []

(* (token, changed) list for [new_s] against [old_s]. *)
let word_diff old_s new_s =
  let a = Array.of_list (tokenize_words old_s) in
  let b = Array.of_list (tokenize_words new_s) in
  let na = Array.length a and nb = Array.length b in
  let lcs = Array.make_matrix (na + 1) (nb + 1) 0 in
  for i = na - 1 downto 0 do
    for j = nb - 1 downto 0 do
      lcs.(i).(j) <-
        if a.(i) = b.(j) then lcs.(i + 1).(j + 1) + 1
        else max lcs.(i + 1).(j) lcs.(i).(j + 1)
    done
  done;
  let rec walk i j acc =
    if j >= nb then List.rev acc
    else if i < na && a.(i) = b.(j) then
      walk (i + 1) (j + 1) ((b.(j), false) :: acc)
    else if i < na && lcs.(i + 1).(j) >= lcs.(i).(j + 1) then
      walk (i + 1) j acc
    else walk i (j + 1) ((b.(j), true) :: acc)
  in
  walk 0 0 []

(* Render a removed/added pair with changed tokens bold. *)
let render_word_pair ?(light = false) old_s new_s =
  let render_side kind other s =
    let bg = line_bg ~light ~level:True_color kind in
    word_diff other s
    |> List.map (fun (tok, changed) ->
           let style =
             match bg with
             | Some c -> Codex_style.bg c default_style
             | None -> default_style
           in
           span ~style:(if changed then bold style else style) tok)
  in
  (render_side Removed new_s old_s, render_side Added old_s new_s)
