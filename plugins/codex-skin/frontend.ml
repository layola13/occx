(* codex-skin frontend renderer: the plugin's own TUI process,
   reproducing the Muse TUI layout cell by cell (see
   CODEX-TUI-PARITY.md for the item-by-item comparison against
   codex-rs/tui).

   Covered: 2-column gutter, session header, getting-started,
   user/assistant/reasoning/error cells, exec cells (Ran/Running
   + "  │ " command continuations capped at 2 + "  └ " output
   preview of 3 rows + "+N lines (⌃t to view transcript)"),
   exploring aggregation (• Explored + Read/Search/List),
   plan cells (Updated Plan ✔/□), approval decision cells
   (✔/✗), patch cells (• Edited file (+N -M) + diff rows),
   pending-input preview sections, context-left percentage
   (last-step usage), bash/patch syntax highlighting,
   exploring exit suffixes, proposed-plan markdown block,
   approval decision history cells, patch hunk ⋮ spacers,
   summary shimmer against the probed terminal palette
   (OSC 10/11 via host snapshot; dim when unknown) with
   reasoning-title 3.5s sampling + fade/reveal handoff,
   Ansi256/Ansi16 color downgrade, and the ctrl+t transcript
   pager (scroll, mouse wheel/drag, / + F3 find with ctrl+n/p
   continuing into unloaded older history in bounded chunks,
   ctrl+space character/line selection with vim counts, word
   motions and yank operators, y/enter copy via host clipboard
   hook). *)
open Plugin_sdk

(* ---------- color level / downgrade ---------- *)

type color_level = True_color | Ansi256 | Ansi16 | No_color

let color_level =
  if Sys.getenv_opt "NO_COLOR" <> None then No_color
  else
    match Sys.getenv_opt "COLORTERM" with
    | Some ("truecolor" | "24bit") -> True_color
    | _ -> (
        match Sys.getenv_opt "TERM" with
        | Some term ->
            let contains needle =
              let n = String.length needle and h = String.length term in
              let rec go i =
                i + n <= h && (String.sub term i n = needle || go (i + 1))
              in
              go 0
            in
            if contains "256color" || contains "kitty" || contains "wezterm"
               || contains "ghostty" || contains "alacritty"
            then
              if contains "ghostty" then True_color else Ansi256
            else if term = "dumb" then No_color
            else Ansi16
        | None -> Ansi16)

(* xterm 256 palette (16..255) for Ansi256 quantization:
   nearest by CIE76 Lab distance (terminal_palette.rs). *)
let xterm_rgb index =
  if index < 232 then
    let n = index - 16 in
    let level = function 0 -> 0 | v -> 55 + (40 * v) in
    (level (n / 36), level (n / 6 mod 6), level (n mod 6))
  else
    let v = 8 + (10 * (index - 232)) in
    (v, v, v)

let lab (r, g, b) =
  let linear c =
    let c = float_of_int c /. 255. in
    if c <= 0.04045 then c /. 12.92
    else Float.pow ((c +. 0.055) /. 1.055) 2.4
  in
  let r = linear r and g = linear g and b = linear b in
  let x = (r *. 0.4124) +. (g *. 0.3576) +. (b *. 0.1805) in
  let y = (r *. 0.2126) +. (g *. 0.7152) +. (b *. 0.0722) in
  let z = (r *. 0.0193) +. (g *. 0.1192) +. (b *. 0.9505) in
  let f t =
    if t > 0.008856 then Float.pow t (1. /. 3.)
    else (7.787 *. t) +. (16. /. 116.)
  in
  let fx = f (x /. 0.95047) and fy = f y and fz = f (z /. 1.08883) in
  ( (116. *. fy) -. 16.,
    500. *. (fx -. fy),
    200. *. (fy -. fz) )

let quantize256 rgb =
  let target = lab rgb in
  let best = ref 16 and best_d = ref infinity in
  for i = 16 to 255 do
    let l, a, b = lab (xterm_rgb i) in
    let tl, ta, tb = target in
    let d =
      ((l -. tl) ** 2.) +. ((a -. ta) ** 2.) +. ((b -. tb) ** 2.)
    in
    if d < !best_d then begin
      best_d := d;
      best := i
    end
  done;
  !best

let parse_rgb text =
  match String.split_on_char ';' text |> List.map int_of_string_opt with
  | [ Some r; Some g; Some b ] -> (r, g, b)
  | _ -> (230, 230, 230)

(* named ANSI fallback for Ansi16: nearest basic hue *)
let ansi16_code (r, g, b) =
  let mx = max r (max g b) and mn = min r (min g b) in
  if mx - mn < 30 then if mx > 160 then "37" else "90"
  else if r = mx && g > b + 40 then "33"
  else if r = mx then "31"
  else if g = mx then "32"
  else if b = mx && r > g + 40 then "35"
  else if b = mx && g > r + 40 then "36"
  else "34"

let fg rgb text =
  match color_level with
  | No_color -> text
  | True_color -> fe_style ~fg:rgb text
  | Ansi256 ->
      "\027[38;5;" ^ string_of_int (quantize256 (parse_rgb rgb)) ^ "m"
      ^ text ^ "\027[0m"
  | Ansi16 -> "\027[" ^ ansi16_code (parse_rgb rgb) ^ "m" ^ text ^ "\027[0m"

let bg_rgb (r, g, b) text =
  match color_level with
  | No_color | Ansi16 -> text
  | True_color ->
      Printf.sprintf "\027[48;2;%d;%d;%dm%s\027[0m" r g b text
  | Ansi256 ->
      "\027[48;5;" ^ string_of_int (quantize256 (r, g, b)) ^ "m" ^ text
      ^ "\027[0m"

(* terminal default colors from the host OSC 10/11 probe;
   empty until probed / when the terminal does not answer *)
let terminal_fg : (int * int * int) option ref = ref None
let terminal_bg : (int * int * int) option ref = ref None

let is_light_bg (r, g, b) =
  (0.299 *. float_of_int r) +. (0.587 *. float_of_int g)
  +. (0.114 *. float_of_int b)
  > 160.

let accent_rgb () =
  match !terminal_bg with
  | Some bg when is_light_bg bg -> "28;100;200" (* LIGHT_BG_ACCENT *)
  | _ -> "99;168;248" (* style.rs dark accent #63A8F8 *)

let accent = "99;168;248" (* default; prefer [accent_rgb ()] *)
let red = "224;108;96"
let green = "76;175;125"
let magenta = "198;120;221"
let cyan = "86;182;194"

let dim text =
  if color_level = No_color then text else "\027[2m" ^ text ^ "\027[0m"

let bold text =
  if color_level = No_color then text else "\027[1m" ^ text ^ "\027[0m"

let italic_dim text =
  if color_level = No_color then text else "\027[2;3m" ^ text ^ "\027[0m"

let strike_dim text =
  if color_level = No_color then text else "\027[2;9m" ^ text ^ "\027[0m"

(* user/composer/plan fill (style.rs shade_rgb): blend the
   terminal bg toward white 12% (dark) or black 4% (light);
   unknown-bg fallback #444444 *)
let fill_rgb () =
  match !terminal_bg with
  | None -> (68, 68, 68)
  | Some ((r, g, b) as bg) ->
      if is_light_bg bg then
        ( int_of_float (0.96 *. float_of_int r),
          int_of_float (0.96 *. float_of_int g),
          int_of_float (0.96 *. float_of_int b) )
      else
        let mix c = int_of_float ((0.12 *. 255.) +. (0.88 *. float_of_int c)) in
        (mix r, mix g, mix b)

let filled width text =
  let pad = max 0 (width - fe_width text) in
  bg_rgb (fill_rgb ()) text ^ bg_rgb (fill_rgb ()) (String.make pad ' ')

let home_relative directory =
  match Sys.getenv_opt "HOME" with
  | Some home
    when String.length directory >= String.length home
         && String.sub directory 0 (String.length home) = home
         && (String.length directory = String.length home
             || directory.[String.length home] = '/') ->
      "~"
      ^ String.sub directory (String.length home)
          (String.length directory - String.length home)
  | _ -> directory

(* ---------- state ---------- *)

let started = ref false
let shortcuts = ref false
let working_since = ref None
let all_settled : (string * string * string) list ref = ref []
let pager_open = ref false
let expand_transcript = ref false (* transcript pager: no preview caps *)
let pager_offset = ref 0 (* lines from bottom; 0 = follow tail *)
type pager_mode = Browse | Search_edit | Search_read | Select_mode

let pager_mode = ref Browse
let pager_query = ref ""
let pager_matches : int list ref = ref []
let pager_match_index = ref 0
let pager_saved_offset = ref 0
let pager_cursor = ref 0 (* absolute line in select mode *)
let pager_cursor_col = ref 0 (* codepoint column in select mode *)
let pager_preferred_col = ref 0
type pager_unit = Char_unit | Line_unit

let pager_unit = ref Char_unit
(* mark anchor as (line, codepoint column); [pager_unit] decides
   whether the mark expands to whole lines (V) or stays
   characterwise (v/space), select_mode.rs SelectionUnit *)
let pager_anchor : (int * int) option ref = ref None
let pager_count : int option ref = ref None (* vim numeric prefix *)
let pager_yank_pending = ref false
let pager_dragging = ref false
(* unloaded older history (search.rs): entries the host served
   in chunks before the loaded replay window, whether more
   remain, and the in-flight chunk request bookkeeping *)
let older_settled : (string * string * string) list ref = ref []
let pager_has_older = ref false
let pager_awaiting_chunk = ref false
let pager_pre_load_total = ref 0
let pager_search_loading = ref false
let pager_search_exhausted = ref false
let pager_last_session = ref ""
let pager_notice = ref ""
let pager_plain : string list ref = ref []
let pager_body_height = ref 19
(* approval decision history: ids already emitted as settled
   cells, all decision lines (for the pager), and lines queued
   while the pager is open *)
let seen_decisions : string list ref = ref []
let decision_lines_all : string list ref = ref []
let queued_settled : string list ref = ref []
let last_height = ref 24
let last_width = ref 80

(* reasoning-title sampling (status_indicator_widget.rs) *)
let sample_title = ref "Working"
let sample_outgoing : string option ref = ref None
let sample_next : float option ref = ref None
let header_started_at = ref 0.
let sample_is_reasoning = ref false

(* ---------- header ---------- *)

let header_lines ~width json =
  let version = fe_string "version" json in
  let directory = home_relative (fe_string "directory" json) in
  [
    "";
    fe_pad width
      ("  " ^ fg (accent_rgb ()) ">_ " ^ bold "OpenAI Codex"
      ^ dim (" (v" ^ version ^ ")"));
    fe_pad width (dim ("     " ^ fe_truncate (max 1 (width - 5)) directory));
    "";
    fe_pad width
      (dim "  To get started, describe a task or try one of these commands:");
    "";
    fe_pad width
      ("  /init" ^ dim " - create an AGENTS.md file with instructions for Codex");
    fe_pad width
      ("  /status"
      ^ dim " - show current session configuration");
    fe_pad width
      ("  /permissions" ^ dim " - choose what Codex is allowed to do");
    fe_pad width
      ("  /model"
      ^ dim " - choose what model and reasoning effort to use");
    fe_pad width
      ("  /review" ^ dim " - review any changes and find issues");
    "";
  ]

let wrap_prefixed ~width ~first ~cont ~style text =
  let body_width = max 10 (width - 2) in
  let lines =
    String.split_on_char '\n' text
    |> List.concat_map (fun line ->
           if line = "" then [ "" ] else fe_wrap body_width line)
  in
  List.mapi
    (fun i line -> fe_pad width ((if i = 0 then first else cont) ^ style line))
    lines

(* ---------- tool detail parsing ---------- *)

let detail_fields detail =
  match Json.parse detail with
  | Ok (Json.Object fields) -> fields
  | _ -> []

let detail_string fields name =
  match List.assoc_opt name fields with
  | Some (Json.String s) -> s
  | _ -> ""

let detail_exit fields =
  match List.assoc_opt "_metadata" fields with
  | Some (Json.Object meta) -> (
      match List.assoc_opt "exit" meta with
      | Some (Json.Number n) -> int_of_string_opt n
      | _ -> None)
  | _ -> (
      match List.assoc_opt "exit" fields with
      | Some (Json.Number n) -> int_of_string_opt n
      | _ -> None)

let detail_status fields = detail_string fields "_status"

let tool_name_of text =
  match String.split_on_char '\n' text with h :: _ -> String.trim h | [] -> ""

let tool_output_of text =
  match String.split_on_char '\n' text with
  | _ :: rest -> rest
  | [] -> []

let is_exec name =
  List.mem name [ "shell"; "bash"; "exec"; "run"; "command" ]

let explore_kind name =
  match name with
  | "read" | "view" | "cat" -> Some "Read"
  | "grep" | "search" | "glob" | "find" -> Some "Search"
  | "list" | "ls" -> Some "List"
  | _ -> None

let explore_target name fields =
  let first_of names =
    List.find_map
      (fun n ->
        match detail_string fields n with "" -> None | s -> Some s)
      names
  in
  match explore_kind name with
  | Some "Read" ->
      Option.value
        (first_of [ "filePath"; "path"; "file"; "filename" ])
        ~default:name
  | Some "Search" ->
      let query =
        Option.value
          (first_of [ "pattern"; "query"; "regex" ])
          ~default:""
      in
      let path = first_of [ "path"; "directory"; "include" ] in
      if query = "" then name
      else
        query
        ^ (match path with Some p -> dim " in " ^ p | None -> "")
  | Some "List" ->
      Option.value (first_of [ "path"; "directory" ]) ~default:name
  | _ -> name

(* ---------- syntax highlighting ----------
   Tokenizer approximating syntect/two-face output for the two
   places codex highlights: bash commands in exec heads
   (highlight_bash_to_lines) and patch content by file
   extension (highlight_code_prefix). Guardrail mirrors
   highlight_bash_to_lines: a token over 256 bytes disables
   highlighting for the whole command. *)

let hl_keyword = "198;120;221"
let hl_string = "152;195;121"
let hl_number = "209;154;102"
let hl_variable = "224;108;96"
let hl_type = "229;192;123"
let hl_operator = "86;182;194"

let bash_keywords =
  [
    "if"; "then"; "else"; "elif"; "fi"; "for"; "while"; "until";
    "do"; "done"; "case"; "esac"; "function"; "in"; "select";
    "time"; "coproc"; "return"; "local"; "export"; "readonly";
    "declare"; "typeset"; "set"; "unset"; "shift"; "source";
    "alias"; "unalias"; "trap"; "eval"; "exec"; "exit"; "break";
    "continue"; "test"; "echo"; "printf"; "read"; "cd"; "pwd";
    "pushd"; "popd"; "dirs"; "jobs"; "fg"; "bg"; "kill"; "wait";
    "true"; "false"; "let"; "getopts"; "umask"; "ulimit";
  ]

let code_keywords lang =
  let common =
    [
      "if"; "else"; "for"; "while"; "return"; "break"; "continue";
      "switch"; "case"; "default"; "try"; "catch"; "throw";
      "throws"; "new"; "delete"; "sizeof"; "static"; "const";
      "final"; "public"; "private"; "protected"; "void"; "int";
      "long"; "short"; "char"; "float"; "double"; "bool";
      "boolean"; "true"; "false"; "null"; "nil"; "None"; "True";
      "False"; "this"; "self"; "super"; "import"; "from";
      "package"; "namespace"; "using"; "include"; "struct";
      "enum"; "union"; "typedef"; "class"; "interface"; "extends";
      "implements"; "abstract"; "virtual"; "override"; "async";
      "await"; "yield"; "lambda"; "pass"; "raise"; "with"; "as";
      "in"; "is"; "not"; "and"; "or"; "def"; "fn"; "func";
      "function"; "let"; "var"; "mut"; "ref"; "match"; "when";
      "then"; "begin"; "end"; "module"; "open"; "type"; "of";
      "rec"; "fun"; "val"; "go"; "defer"; "chan"; "map"; "range";
      "select"; "impl"; "trait"; "pub"; "use"; "mod"; "where";
      "do"; "done"; "object"; "method"; "inherit"; "initializer";
      "exception"; "external"; "lazy"; "assert"; "print";
    ]
  in
  ignore lang;
  common

let is_word_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || c = '-' || c = '.'
  || c = '/' || c = '~' || c = ':' || c = '@' || c = '%'
  || c = '+' || c = ','

(* spans: (text, color option); None = plain, Some "dim" *)
let render_spans spans =
  String.concat ""
    (List.map
       (fun (text, color) ->
         match color with
         | None -> text
         | Some "dim" -> italic_dim text
         | Some rgb -> fg rgb text)
       spans)

(* Lexer state carried across logical lines (syntect parses the
   whole script in highlight_bash_to_lines, so a string or block
   comment opened on one line keeps its style on the wrapped /
   continuation rows until it closes). *)
type hl_state =
  | Hl_normal
  | Hl_string of char (* the open quote character *)
  | Hl_block_comment of string (* close marker text *)
  | Hl_heredoc of string * bool (* delimiter, strip leading tabs (<<-) *)
  | Hl_pending_heredoc of string * bool (* opener seen on this line *)

let highlight_line_state ~bash ~lang state line =
  let n = String.length line in
  let spans = ref [] in
  let push text color =
    if text <> "" then spans := (text, color) :: !spans
  in
  let i = ref 0 in
  let command_pos = ref true in
  let state = ref state in
  (* resume an unterminated string / block comment from the
     previous logical line before tokenizing afresh *)
  (match !state with
   | Hl_normal | Hl_pending_heredoc _ -> ()
   | Hl_heredoc (delim, strip_tabs) ->
       let trimmed =
         if strip_tabs then
           let j = ref 0 in
           while !j < n && line.[!j] = '\t' do incr j done;
           String.sub line !j (n - !j)
         else line
       in
       push line (Some hl_string);
       i := n;
       command_pos := false;
       if String.trim trimmed = delim then state := Hl_normal
   | Hl_string quote ->
       let start = !i in
       let closed = ref false in
       while !i < n && not !closed do
         if line.[!i] = '\\' && quote <> '\'' then i := min n (!i + 2)
         else if line.[!i] = quote then begin
           incr i;
           closed := true
         end
         else incr i
       done;
       push (String.sub line start (!i - start)) (Some hl_string);
       command_pos := false;
       if !closed then state := Hl_normal
   | Hl_block_comment close ->
       let m = String.length close in
       let start = !i in
       let closed = ref false in
       while !i + m <= n && not !closed do
         if String.sub line !i m = close then begin
           i := !i + m;
           closed := true
         end
         else incr i
       done;
       if not !closed then i := n;
       push (String.sub line start (!i - start)) (Some "dim");
       command_pos := false;
       if !closed then state := Hl_normal);
  let hash_comment =
    bash || List.mem lang [ "py"; "rb"; "sh"; "bash"; "zsh"; "pl"; "r"; "toml"; "yaml"; "yml" ]
  in
  while !i < n do
    let c = line.[!i] in
    if c = ' ' || c = '\t' then begin
      let start = !i in
      while !i < n && (line.[!i] = ' ' || line.[!i] = '\t') do
        incr i
      done;
      push (String.sub line start (!i - start)) None
    end
    else if hash_comment && c = '#'
            && (!i = 0 || line.[!i - 1] = ' ' || line.[!i - 1] = '\t'
                || line.[!i - 1] = ';')
    then begin
      push (String.sub line !i (n - !i)) (Some "dim");
      i := n
    end
    else if (not bash) && c = '/' && !i + 1 < n && line.[!i + 1] = '/' then begin
      push (String.sub line !i (n - !i)) (Some "dim");
      i := n
    end
    else if (not bash) && c = '/' && !i + 1 < n && line.[!i + 1] = '*' then begin
      let start = !i in
      i := !i + 2;
      while !i + 1 < n && not (line.[!i] = '*' && line.[!i + 1] = '/') do
        incr i
      done;
      if !i + 1 < n then i := !i + 2
      else begin
        i := n;
        state := Hl_block_comment "*/"
      end;
      push (String.sub line start (!i - start)) (Some "dim")
    end
    else if (not bash) && c = '(' && !i + 1 < n && line.[!i + 1] = '*' then begin
      let start = !i in
      i := !i + 2;
      while !i + 1 < n && not (line.[!i] = '*' && line.[!i + 1] = ')') do
        incr i
      done;
      if !i + 1 < n then i := !i + 2
      else begin
        i := n;
        state := Hl_block_comment "*)"
      end;
      push (String.sub line start (!i - start)) (Some "dim")
    end
    else if c = '"' || c = '\'' || (not bash && c = '`') then begin
      let quote = c in
      let start = !i in
      incr i;
      while !i < n && line.[!i] <> quote do
        if line.[!i] = '\\' && quote <> '\'' then incr i;
        if !i < n then incr i
      done;
      if !i < n then incr i else state := Hl_string quote;
      push (String.sub line start (!i - start)) (Some hl_string);
      command_pos := false
    end
    else if bash && c = '$' then begin
      let start = !i in
      incr i;
      if !i < n && (line.[!i] = '{' || line.[!i] = '(') then begin
        let close = if line.[!i] = '{' then '}' else ')' in
        let depth = ref 0 in
        while !i < n do
          if line.[!i] = '{' || line.[!i] = '(' then incr depth
          else if line.[!i] = close then decr depth;
          incr i;
          if !depth = 0 then i := n
        done;
        (* rescan end: simpler bounded take *)
        i := start + 1;
        let depth = ref 0 in
        let stop = ref false in
        while !i < n && not !stop do
          let ch = line.[!i] in
          if ch = '{' || ch = '(' then incr depth
          else if ch = '}' || ch = ')' then begin
            decr depth;
            if !depth = 0 then stop := true
          end;
          incr i
        done
      end
      else
        while
          !i < n
          && ((line.[!i] >= 'a' && line.[!i] <= 'z')
              || (line.[!i] >= 'A' && line.[!i] <= 'Z')
              || (line.[!i] >= '0' && line.[!i] <= '9')
              || line.[!i] = '_' || line.[!i] = '@' || line.[!i] = '#'
              || line.[!i] = '?' || line.[!i] = '!' || line.[!i] = '*')
        do
          incr i
        done;
      push (String.sub line start (!i - start)) (Some hl_variable);
      command_pos := false
    end
    else if c >= '0' && c <= '9' then begin
      let start = !i in
      while
        !i < n
        && ((line.[!i] >= '0' && line.[!i] <= '9')
            || line.[!i] = '.' || line.[!i] = 'x' || line.[!i] = 'X'
            || (line.[!i] >= 'a' && line.[!i] <= 'f')
            || (line.[!i] >= 'A' && line.[!i] <= 'F')
            || line.[!i] = '_')
      do
        incr i
      done;
      push (String.sub line start (!i - start)) (Some hl_number);
      command_pos := false
    end
    else if is_word_char c then begin
      let start = !i in
      while !i < n && is_word_char line.[!i] do
        incr i
      done;
      let word = String.sub line start (!i - start) in
      let assignment =
        bash && !i < n && line.[!i] = '='
        && String.length word > 0
        && not (String.contains word '/')
        && not (String.contains word '.')
      in
      let color =
        if assignment then Some hl_variable
        else if String.length word > 1 && word.[0] = '-' then
          Some hl_type
        else if
          List.mem word
            (if bash then bash_keywords else code_keywords lang)
        then Some hl_keyword
        else if
          String.length word > 0 && word.[0] >= 'A' && word.[0] <= 'Z'
          && not bash
        then Some hl_type
        else if !i < n && line.[!i] = '(' && not bash then
          Some (accent_rgb ())
        else if bash && !command_pos then Some (accent_rgb ())
        else None
      in
      push word color;
      if not assignment then command_pos := false
    end
    else if
      bash && c = '<' && !i + 1 < n && line.[!i + 1] = '<'
      && not (!i + 2 < n && line.[!i + 2] = '<')
    then begin
      (* heredoc opener <<[-]['"]DELIM['"]; body lines lex as
         string until the delimiter line (syntect bash grammar) *)
      let start = !i in
      i := !i + 2;
      let strip_tabs = !i < n && line.[!i] = '-' in
      if strip_tabs then incr i;
      while !i < n && (line.[!i] = ' ' || line.[!i] = '\t') do incr i done;
      let quote =
        if !i < n && (line.[!i] = '\'' || line.[!i] = '"') then begin
          let q = line.[!i] in
          incr i;
          Some q
        end
        else None
      in
      let dstart = !i in
      while
        !i < n
        && ((line.[!i] >= 'a' && line.[!i] <= 'z')
            || (line.[!i] >= 'A' && line.[!i] <= 'Z')
            || (line.[!i] >= '0' && line.[!i] <= '9')
            || line.[!i] = '_')
      do
        incr i
      done;
      let delim = String.sub line dstart (!i - dstart) in
      (match quote with
       | Some q when !i < n && line.[!i] = q -> incr i
       | _ -> ());
      if delim <> "" then
        state := Hl_pending_heredoc (delim, strip_tabs);
      push (String.sub line start (!i - start)) (Some hl_operator);
      command_pos := false
    end
    else begin
      (* operators / punctuation *)
      let start = !i in
      while
        !i < n
        && List.mem line.[!i]
             [ '|'; '&'; ';'; '<'; '>'; '='; '!'; '?'; '*'; '('; ')';
               '['; ']'; '{'; '}'; '^' ]
      do
        incr i
      done;
      if !i = start then incr i;
      let op = String.sub line start (!i - start) in
      push op (Some hl_operator);
      if String.contains op '|' || String.contains op '&'
         || String.contains op ';' || String.contains op '('
      then command_pos := true
    end
  done;
  let final_state =
    match !state with
    | Hl_pending_heredoc (delim, strip_tabs) -> Hl_heredoc (delim, strip_tabs)
    | other -> other
  in
  (List.rev !spans, final_state)

let highlight_line ~bash ~lang line =
  fst (highlight_line_state ~bash ~lang Hl_normal line)

let highlight_bash line =
  let too_long =
    String.split_on_char ' ' line
    |> List.exists (fun token -> String.length token > 256)
  in
  if too_long then line
  else render_spans (highlight_line ~bash:true ~lang:"bash" line)

(* Whole-script bash spans, one span list per logical line,
   lexer state threaded across lines (highlight_bash_to_lines).
   The 256-byte token guardrail scans the whole script's
   whitespace-split tokens, as upstream does. *)
let highlight_bash_script command =
  let logical = String.split_on_char '\n' command in
  let too_long =
    String.split_on_char '\n' command
    |> List.concat_map (String.split_on_char ' ')
    |> List.concat_map (String.split_on_char '\t')
    |> List.exists (fun token -> String.length token > 256)
  in
  if too_long then List.map (fun line -> [ (line, None) ]) logical
  else
    let _, rev =
      List.fold_left
        (fun (state, acc) line ->
          let spans, state =
            highlight_line_state ~bash:true ~lang:"bash" state line
          in
          (state, spans :: acc))
        (Hl_normal, []) logical
    in
    List.rev rev

(* Word-wrap styled spans to [width], preserving each span's
   style on every wrapped row (a string that wraps mid-token
   keeps its color on the continuation row). Mirrors fe_wrap:
   greedy words, the breaking space is dropped, long words
   hard-split; leading indent of the logical line is kept. *)
let wrap_spans width spans =
  if width <= 0 then [ render_spans spans ]
  else
    (* flatten to (codepoint text, color) cells *)
    let cells =
      List.concat_map
        (fun (text, color) ->
          List.map (fun (_, ch) -> (ch, color)) (fe_codepoints text))
        spans
    in
    let cell_width (ch, _) =
      match fe_codepoints ch with
      | (cp, _) :: _ -> fe_cp_width cp
      | [] -> 0
    in
    (* split into words and space runs, keeping order *)
    let tokens =
      let rec go cells cur cur_space acc =
        match cells with
        | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
        | ((ch, _) as cell) :: rest ->
            let space = ch = " " || ch = "\t" in
            if cur = [] then go rest [ cell ] space acc
            else if space = cur_space then go rest (cell :: cur) space acc
            else go rest [ cell ] space (List.rev cur :: acc)
      in
      go cells [] false []
    in
    let token_width token =
      List.fold_left (fun acc cell -> acc + cell_width cell) 0 token
    in
    let is_space_token = function
      | (ch, _) :: _ -> ch = " " || ch = "\t"
      | [] -> false
    in
    let render_cells cells =
      (* merge adjacent same-color cells back into spans *)
      let rec merge acc = function
        | [] -> List.rev acc
        | (ch, color) :: rest -> (
            match acc with
            | (text, c) :: tail when c = color ->
                merge ((text ^ ch, c) :: tail) rest
            | _ -> merge ((ch, color) :: acc) rest)
      in
      render_spans (merge [] cells)
    in
    let rows = ref [] in
    let cur = ref [] in
    let cur_w = ref 0 in
    let push () =
      rows := render_cells (List.rev !cur) :: !rows;
      cur := [];
      cur_w := 0
    in
    let add_cells cells =
      List.iter
        (fun cell ->
          cur := cell :: !cur;
          cur_w := !cur_w + cell_width cell)
        cells
    in
    let add_word token =
      let w = token_width token in
      if w > width then begin
        if !cur <> [] then push ();
        List.iter
          (fun cell ->
            let cw = cell_width cell in
            if !cur_w + cw > width && !cur <> [] then push ();
            add_cells [ cell ])
          token
      end
      else if !cur_w + w <= width then add_cells token
      else begin
        push ();
        add_cells token
      end
    in
    List.iter
      (fun token ->
        if is_space_token token then begin
          (* spaces ride along when they fit and the row already
             has content (or this is the leading indent); a space
             run at a wrap point is dropped like fe_wrap *)
          if !cur = [] && !rows = [] then add_cells token
          else if !cur <> [] && !cur_w + token_width token <= width
          then add_cells token
          else if !cur <> [] then push ()
        end
        else add_word token)
      tokens;
    if !cur <> [] || !rows = [] then push ();
    List.rev !rows

let lang_of_path path =
  match String.rindex_opt path '.' with
  | Some at when at + 1 < String.length path ->
      String.lowercase_ascii
        (String.sub path (at + 1) (String.length path - at - 1))
  | _ -> ""

let highlight_code ~path line =
  let lang = lang_of_path path in
  if lang = "sh" || lang = "bash" || lang = "zsh" then highlight_bash line
  else render_spans (highlight_line ~bash:false ~lang line)

(* ---------- markdown (proposed plan block) ----------
   plans.rs: ProposedPlanCell renders raw markdown at
   width-4 on the proposed-plan fill, 2-space prefix. *)

let inline_spans text =
  let n = String.length text in
  let spans = ref [] in
  let buf = Buffer.create 64 in
  let flush () =
    if Buffer.length buf > 0 then begin
      spans := (Buffer.contents buf, None) :: !spans;
      Buffer.clear buf
    end
  in
  let i = ref 0 in
  let find_close marker from =
    let m = String.length marker in
    let rec go j =
      if j + m > n then None
      else if String.sub text j m = marker then Some j
      else go (j + 1)
    in
    go from
  in
  while !i < n do
    if !i + 1 < n && text.[!i] = '*' && text.[!i + 1] = '*' then
      match find_close "**" (!i + 2) with
      | Some close ->
          flush ();
          spans :=
            (String.sub text (!i + 2) (close - !i - 2), Some "bold")
            :: !spans;
          i := close + 2
      | None ->
          Buffer.add_char buf text.[!i];
          incr i
    else if !i + 1 < n && text.[!i] = '~' && text.[!i + 1] = '~' then
      match find_close "~~" (!i + 2) with
      | Some close ->
          flush ();
          spans :=
            (String.sub text (!i + 2) (close - !i - 2), Some "strike")
            :: !spans;
          i := close + 2
      | None ->
          Buffer.add_char buf text.[!i];
          incr i
    else if text.[!i] = '`' then
      match find_close "`" (!i + 1) with
      | Some close ->
          flush ();
          spans :=
            (String.sub text (!i + 1) (close - !i - 1), Some hl_operator)
            :: !spans;
          i := close + 1
      | None ->
          Buffer.add_char buf text.[!i];
          incr i
    else if
      text.[!i] = '*'
      || (text.[!i] = '_'
          && (!i = 0 || text.[!i - 1] = ' ' || text.[!i - 1] = '('))
    then
      match find_close (String.make 1 text.[!i]) (!i + 1) with
      | Some close when close > !i + 1 ->
          flush ();
          spans :=
            (String.sub text (!i + 1) (close - !i - 1), Some "italic")
            :: !spans;
          i := close + 1
      | _ ->
          Buffer.add_char buf text.[!i];
          incr i
    else if text.[!i] = '[' then
      match find_close "](" !i with
      | Some mid -> (
          match find_close ")" (mid + 2) with
          | Some close ->
              flush ();
              let label = String.sub text (!i + 1) (mid - !i - 1) in
              let url =
                String.sub text (mid + 2) (close - mid - 2)
              in
              spans :=
                (label ^ " (" ^ url ^ ")", Some (accent_rgb ()))
                :: !spans;
              i := close + 1
          | None ->
              Buffer.add_char buf text.[!i];
              incr i)
      | None ->
          Buffer.add_char buf text.[!i];
          incr i
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  flush ();
  List.rev !spans
  |> List.map (fun (text, color) ->
         match color with
         | Some "bold" -> (bold text, None)
         | Some "italic" -> (italic_dim text, None)
         | Some "strike" -> (strike_dim text, None)
         | _ -> (text, color))

let render_inline text = render_spans (inline_spans text)

let markdown_lines ~width text =
  let body_width = max 10 (width - 4) in
  let in_fence = ref None in
  (* table column widths from every table row in the block *)
  let table_widths =
    let widths = ref [] in
    String.split_on_char '\n' text
    |> List.iter (fun raw ->
           let line = String.trim raw in
           if String.length line > 0 && line.[0] = '|' then
             let cells =
               String.split_on_char '|' line
               |> List.map String.trim
               |> List.filter (fun c -> c <> "")
             in
             if
               not
                 (List.for_all
                    (fun c ->
                      String.for_all
                        (fun ch -> ch = '-' || ch = ':' || ch = ' ')
                        c)
                    cells)
             then
               widths :=
                 List.mapi
                   (fun i cell ->
                     let w = min 32 (fe_width cell) in
                     match List.nth_opt !widths i with
                     | Some old -> max old w
                     | None -> w)
                   cells
                 @ List.filteri (fun i _ -> i >= List.length cells) !widths);
    !widths
  in
  String.split_on_char '\n' text
  |> List.concat_map (fun raw ->
         let line = String.trim raw in
         match !in_fence with
         | Some lang ->
             if String.length line >= 3 && String.sub line 0 3 = "```"
             then begin
               in_fence := None;
               []
             end
             else
               [
                 highlight_code ~path:("x." ^ lang)
                   (fe_truncate body_width raw);
               ]
         | None ->
             if String.length line >= 3 && String.sub line 0 3 = "```"
             then begin
               in_fence :=
                 Some
                   (String.trim
                      (String.sub line 3 (String.length line - 3)));
               []
             end
             else if line = "" then [ "" ]
             else if line.[0] = '#' then
               let title =
                 let rec strip s =
                   if String.length s > 0 && s.[0] = '#' then
                     strip (String.sub s 1 (String.length s - 1))
                   else String.trim s
                 in
                 strip line
               in
               [ bold (fg (accent_rgb ()) (fe_truncate body_width title)) ]
             else if
               String.length line > 2
               && (String.sub line 0 2 = "- " || String.sub line 0 2 = "* "
                   || String.sub line 0 2 = "+ ")
             then
               let item = String.sub line 2 (String.length line - 2) in
               fe_wrap (body_width - 2) item
               |> List.mapi (fun i part ->
                      (if i = 0 then "• " else "  ")
                      ^ render_inline part)
             else if
               String.length line > 0 && line.[0] >= '0' && line.[0] <= '9'
               && String.contains line '.'
               && (let dot = String.index line '.' in
                   dot <= 3 && dot + 1 < String.length line
                   && line.[dot + 1] = ' ')
             then
               let dot = String.index line '.' in
               let marker = String.sub line 0 (dot + 2) in
               let item =
                 String.sub line (dot + 2) (String.length line - dot - 2)
               in
               fe_wrap (body_width - String.length marker) item
               |> List.mapi (fun i part ->
                      (if i = 0 then marker
                       else String.make (String.length marker) ' ')
                      ^ render_inline part)
             else if line.[0] = '>' then
               fe_wrap (body_width - 2)
                 (String.trim (String.sub line 1 (String.length line - 1)))
               |> List.map (fun part -> dim "│ " ^ italic_dim part)
             else if line.[0] = '|' then
               let cells =
                 String.split_on_char '|' line
                 |> List.map String.trim
                 |> List.filter (fun c -> c <> "")
               in
               if
                 List.for_all
                   (fun c ->
                     String.for_all
                       (fun ch -> ch = '-' || ch = ':' || ch = ' ')
                       c)
                   cells
               then [ dim (String.make (min body_width 40) '-') ]
               else
                 [
                   fe_truncate body_width
                     (String.concat (dim " │ ")
                        (List.mapi
                           (fun i cell ->
                             let w =
                               Option.value (List.nth_opt table_widths i)
                                 ~default:(fe_width cell)
                             in
                             render_inline cell
                             ^ String.make (max 0 (w - fe_width cell)) ' ')
                           cells));
                 ]
             else if line = "---" || line = "***" then
               [ dim (String.make (min body_width 40) '-') ]
             else
               fe_wrap body_width line |> List.map render_inline)

let proposed_plan_lines ~width markdown =
  let body =
    if String.trim markdown = "" then [ italic_dim "(empty)" ]
    else markdown_lines ~width markdown
  in
  [ fe_pad width (dim "• " ^ bold "Proposed Plan"); "" ]
  @ [ filled width "" ]
  @ List.map (fun line -> filled width ("  " ^ line)) body
  @ [ filled width ""; "" ]


(* ---------- cells ---------- *)

let exec_lines ~width ~running name detail output =
  let fields = detail_fields detail in
  let command =
    match
      List.find_map
        (fun n ->
          match detail_string fields n with "" -> None | s -> Some s)
        [ "command"; "cmd"; "script" ]
    with
    | Some c -> c
    | None -> if detail <> "" && detail.[0] <> '{' then detail else name
  in
  let title = if running then "Running" else "Ran" in
  let failed =
    (not running)
    && (detail_status fields = "error"
        || (match detail_exit fields with
            | Some code -> code <> 0
            | None -> false))
  in
  let bullet =
    if running then dim "•"
    else if failed then fg red (bold "•")
    else fg green (bold "•")
  in
  let head_prefix = bullet ^ " " ^ bold title ^ " " in
  let head_width = max 10 (width - fe_width head_prefix) in
  (* highlight the whole script first, then wrap the styled
     spans: a multi-line string keeps its style across logical
     lines and across wrapped continuation rows *)
  let script_spans = highlight_bash_script command in
  let first_spans = match script_spans with h :: _ -> h | [] -> [] in
  let rest_spans = match script_spans with _ :: r -> r | [] -> [] in
  let wrapped_first = wrap_spans head_width first_spans in
  let head_shown = match wrapped_first with h :: _ -> h | [] -> "" in
  let overflow = match wrapped_first with _ :: r -> r | [] -> [] in
  let cont_all =
    overflow
    @ List.concat_map (wrap_spans (max 10 (width - 4))) rest_spans
  in
  let cont_shown, cont_hidden =
    if !expand_transcript || List.length cont_all <= 2 then (cont_all, 0)
    else
      ( List.filteri (fun i _ -> i < 2) cont_all,
        List.length cont_all - 2 )
  in
  let output_rows =
    output
    |> List.concat_map (fun line ->
           if line = "" then [ "" ] else fe_wrap (max 10 (width - 4)) line)
  in
  let shown, hidden =
    if !expand_transcript || List.length output_rows <= 3 then (output_rows, 0)
    else
      ( List.filteri (fun i _ -> i < 3) output_rows,
        List.length output_rows - 3 )
  in
  [ fe_pad width (head_prefix ^ head_shown) ]
  @ List.map (fun line -> fe_pad width (dim "  │ " ^ line)) cont_shown
  @ (if cont_hidden > 0 then
       [
         fe_pad width
           (dim
              (Printf.sprintf "  │ … +%d line%s" cont_hidden
                 (if cont_hidden = 1 then "" else "s")));
       ]
     else [])
  @ (if output_rows = [] then
       if running then [] else [ fe_pad width (dim "  └ (no output)") ]
     else
       List.mapi
         (fun i line ->
           fe_pad width (dim ((if i = 0 then "  └ " else "    ") ^ line)))
         shown
       @
       if hidden > 0 then
         [
           fe_pad width
             (dim
                (Printf.sprintf "    +%d line%s (⌃t to view transcript)"
                   hidden
                   (if hidden = 1 then "" else "s")));
         ]
       else [])
  @ [ "" ]

let exploring_lines ~width ~running items =
  (* items: (title, target, exit); consecutive successful
     Reads merge, a nonzero exit breaks the merge and gets an
     " (exit N)" suffix on its last row (exec_cell/render.rs
     exploring_display_lines); search exit 1 is dim, not red *)
  let merged =
    List.fold_left
      (fun acc (title, target, exit) ->
        match (acc, title, exit) with
        | (("Read", prev, None) :: rest), "Read", None ->
            let names =
              String.split_on_char ',' (fe_strip_ansi prev)
              |> List.map String.trim
            in
            if List.mem target names then acc
            else ("Read", prev ^ dim ", " ^ target, None) :: rest
        | _ -> (title, target, exit) :: acc)
      [] items
    |> List.rev
  in
  let head =
    dim "•" ^ " " ^ bold (if running then "Exploring" else "Explored")
  in
  [ fe_pad width head ]
  @ List.concat
      (List.mapi
         (fun i (title, target, exit) ->
           let suffix =
             match exit with
             | Some code when code <> 0 ->
                 let text = Printf.sprintf " (exit %d)" code in
                 if code = 1 && title = "Search" then dim text
                 else fg red text
             | _ -> ""
           in
           let avail = max 10 (width - 4 - fe_width title - 1) in
           let rows =
             if target = "" then [ "" ] else fe_wrap avail target
           in
           List.mapi
             (fun j row ->
               fe_pad width
                 (dim (if i = 0 && j = 0 then "  └ " else "    ")
                 ^ (if j = 0 then fg (accent_rgb ()) title ^ " " else
                      String.make (fe_width title + 1) ' ')
                 ^ row
                 ^ if j = List.length rows - 1 then suffix else ""))
             rows)
         merged)
  @ [ "" ]

let plan_lines ~width detail =
  let fields = detail_fields detail in
  let todos =
    match List.assoc_opt "todos" fields with
    | Some (Json.Array items) -> items
    | _ -> (
        match List.assoc_opt "steps" fields with
        | Some (Json.Array items) -> items
        | _ -> [])
  in
  let step_of item =
    match item with
    | Json.Object f ->
        let text =
          match
            List.find_map
              (fun n ->
                match List.assoc_opt n f with
                | Some (Json.String s) when s <> "" -> Some s
                | _ -> None)
              [ "content"; "step"; "text"; "title" ]
          with
          | Some s -> s
          | None -> ""
        in
        let status = detail_string f "status" in
        (text, status)
    | Json.String s -> (s, "")
    | _ -> ("", "")
  in
  let steps = List.map step_of todos |> List.filter (fun (t, _) -> t <> "") in
  let explanation = detail_string fields "explanation" in
  let proposed =
    List.find_map
      (fun n ->
        match detail_string fields n with "" -> None | v -> Some v)
      [ "proposedPlan"; "planMarkdown"; "proposed_plan" ]
  in
  let body =
    (if String.trim explanation = "" then []
     else
       fe_wrap (max 10 (width - 4)) (String.trim explanation)
       |> List.map italic_dim)
    @ (if steps = [] then [ italic_dim "(no steps provided)" ]
       else
         List.concat_map
           (fun (text, status) ->
             let marker, style =
               match status with
               | "completed" | "complete" | "done" ->
                   (strike_dim "✔ ", strike_dim)
               | "in_progress" | "inProgress" | "active" ->
                   ( fg (accent_rgb ()) (bold "□ "),
                     fun t -> fg (accent_rgb ()) (bold t) )
               | _ -> (dim "□ ", dim)
             in
             fe_wrap (max 10 (width - 6)) text
             |> List.mapi (fun j row ->
                    (if j = 0 then marker else "  ") ^ style row))
           steps)
  in
  [ fe_pad width (dim "• " ^ bold "Updated Plan") ]
  @ List.mapi
      (fun i line ->
        fe_pad width (dim (if i = 0 then "  └ " else "    ") ^ line))
      body
  @ [ "" ]
  @ (match proposed with
     | Some markdown -> proposed_plan_lines ~width markdown
     | None -> [])

(* Patch cell (diff_render.rs): header verb by change kind,
   per-file counts, hunks separated by a dim ⋮ spacer row in
   the line-number gutter, real old/new line numbers from @@
   headers, syntax-highlighted content on add/delete tint. *)
let parse_hunk_header line =
  (* @@ -old[,n] +new[,n] @@ *)
  try
    let parts = String.split_on_char ' ' line in
    let range prefix =
      List.find_map
        (fun part ->
          if
            String.length part > 1 && part.[0] = prefix
          then
            let body =
              String.sub part 1 (String.length part - 1)
            in
            let start =
              match String.split_on_char ',' body with
              | h :: _ -> int_of_string_opt h
              | [] -> None
            in
            start
          else None)
        parts
    in
    match (range '-', range '+') with
    | Some old_start, Some new_start -> Some (old_start, new_start)
    | _ -> None
  with _ -> None

let patch_file_lines ~width ~path ~status diff_text =
  let lines =
    let lines = String.split_on_char '\n' diff_text in
    (* trailing newline is not a context row *)
    match List.rev lines with
    | "" :: rest -> List.rev rest
    | _ -> lines
  in
  let added = ref 0 and removed = ref 0 in
  List.iter
    (fun l ->
      if
        String.length l > 0 && l.[0] = '+'
        && not (String.length l >= 3 && String.sub l 0 3 = "+++")
      then incr added
      else if
        String.length l > 0 && l.[0] = '-'
        && not (String.length l >= 3 && String.sub l 0 3 = "---")
      then incr removed)
    lines;
  (* first pass: max line number for gutter width *)
  let max_ln = ref 1 in
  let old_ln = ref 1 and new_ln = ref 1 in
  List.iter
    (fun l ->
      if String.length l >= 2 && String.sub l 0 2 = "@@" then
        match parse_hunk_header l with
        | Some (o, n) ->
            old_ln := o;
            new_ln := n
        | None -> ()
      else if String.length l > 0 then
        match l.[0] with
        | '+' when not (String.length l >= 3 && String.sub l 0 3 = "+++") ->
            max_ln := max !max_ln !new_ln;
            incr new_ln
        | '-' when not (String.length l >= 3 && String.sub l 0 3 = "---") ->
            max_ln := max !max_ln !old_ln;
            incr old_ln
        | ' ' ->
            max_ln := max !max_ln !new_ln;
            incr old_ln;
            incr new_ln
        | _ -> ())
    lines;
  let gutter = max 1 (String.length (string_of_int !max_ln)) in
  old_ln := 1;
  new_ln := 1;
  let seen_hunk = ref false in
  let in_hunk = ref false in
  let rows = ref [] in
  let row_bg rgb content =
    let pad = max 0 (width - fe_width content) in
    bg_rgb rgb content ^ bg_rgb rgb (String.make pad ' ')
  in
  List.iter
    (fun l ->
      if String.length l >= 2 && String.sub l 0 2 = "@@" then begin
        (match parse_hunk_header l with
         | Some (o, n) ->
             old_ln := o;
             new_ln := n
         | None -> ());
        if !seen_hunk then
          rows :=
            fe_pad width
              ("    " ^ String.make gutter ' ' ^ " " ^ dim "⋮")
            :: !rows;
        seen_hunk := true;
        in_hunk := true
      end
      else if
        String.length l >= 3
        && (String.sub l 0 3 = "+++" || String.sub l 0 3 = "---")
      then ()
      else if
        (not !in_hunk)
        && (String.length l >= 4 && String.sub l 0 4 = "diff"
            || String.length l >= 6 && String.sub l 0 6 = "index "
            || String.length l >= 3 && String.sub l 0 3 = "***")
      then ()
      else if l = "" && not !in_hunk then ()
      else begin
        let sign, content, kind =
          if String.length l > 0 && l.[0] = '+' then
            ("+", String.sub l 1 (String.length l - 1), `Add)
          else if String.length l > 0 && l.[0] = '-' then
            ("-", String.sub l 1 (String.length l - 1), `Del)
          else if String.length l > 0 && l.[0] = ' ' then
            (" ", String.sub l 1 (String.length l - 1), `Ctx)
          else (" ", l, `Ctx)
        in
        let ln =
          match kind with
          | `Add ->
              let v = !new_ln in
              incr new_ln;
              v
          | `Del ->
              let v = !old_ln in
              incr old_ln;
              v
          | `Ctx ->
              let v = !new_ln in
              incr old_ln;
              incr new_ln;
              v
        in
        let prefix =
          Printf.sprintf "    %*d %s" gutter ln sign
        in
        let avail = max 10 (width - fe_width prefix) in
        (* diff_render.rs: hard-wrap long lines, tab = 4
           spaces, gutter dim with colored sign only, light
           theme tint when terminal bg is light *)
        let content =
          String.concat "    " (String.split_on_char '\t' content)
        in
        let wrapped =
          if content = "" then [ "" ] else fe_wrap avail content
        in
        let light =
          match !terminal_bg with
          | Some bg -> is_light_bg bg
          | None -> false
        in
        List.iteri
          (fun j part ->
            let highlighted = highlight_code ~path part in
            let sign_styled =
              match kind with
              | `Add -> fg green sign
              | `Del -> fg red sign
              | `Ctx -> dim sign
            in
            let row_prefix =
              if j = 0 then
                dim (Printf.sprintf "    %*d " gutter ln) ^ sign_styled
              else String.make (fe_width prefix) ' '
            in
            let rendered =
              match kind with
              | `Add ->
                  row_bg
                    (if light then (218, 251, 225) else (33, 58, 43))
                    (row_prefix ^ highlighted)
              | `Del ->
                  row_bg
                    (if light then (255, 235, 233) else (74, 34, 29))
                    (row_prefix ^ highlighted)
              | `Ctx -> fe_pad width (row_prefix ^ highlighted)
            in
            rows := rendered :: !rows)
          wrapped
      end)
    lines;
  let verb =
    match status with
    | "added" | "add" | "created" -> "Added"
    | "deleted" | "delete" | "removed" -> "Deleted"
    | _ -> "Edited"
  in
  (verb, !added, !removed, List.rev !rows)

let patch_lines ~width detail output =
  let fields = detail_fields detail in
  let meta_files =
    match List.assoc_opt "_metadata" fields with
    | Some (Json.Object meta) -> (
        match List.assoc_opt "files" meta with
        | Some (Json.Array items) ->
            List.filter_map
              (function
                | Json.Object f ->
                    Some
                      ( detail_string f "file",
                        detail_string f "patch",
                        detail_string f "status" )
                | _ -> None)
              items
        | _ -> [])
    | _ -> []
  in
  let files =
    if meta_files <> [] then meta_files
    else
      let path =
        match
          List.find_map
            (fun n ->
              match detail_string fields n with
              | "" -> None
              | s -> Some s)
            [ "filePath"; "path"; "file" ]
        with
        | Some p -> p
        | None -> "file"
      in
      let diff_text =
        match
          List.find_map
            (fun n ->
              match detail_string fields n with
              | "" -> None
              | s -> Some s)
            [ "diff"; "patch"; "patchText" ]
        with
        | Some d -> d
        | None -> (
            (* write/edit input fallback: old/new strings *)
            let old_s = detail_string fields "oldString" in
            let new_s =
              match detail_string fields "newString" with
              | "" -> detail_string fields "content"
              | s -> s
            in
            if old_s = "" && new_s = "" then
              String.concat "\n" output
            else
              (if old_s = "" then ""
               else
                 String.split_on_char '\n' old_s
                 |> List.map (fun l -> "-" ^ l)
                 |> String.concat "\n")
              ^ (if old_s <> "" && new_s <> "" then "\n" else "")
              ^ (String.split_on_char '\n' new_s
                 |> List.map (fun l -> "+" ^ l)
                 |> String.concat "\n"))
      in
      (* apply_patch envelope: *** Update File: path sections *)
      if
        String.length diff_text >= 3
        && String.sub diff_text 0 3 = "***"
      then
        let sections = ref [] in
        let current_path = ref path in
        let current = ref [] in
        let flush () =
          if !current <> [] then
            sections :=
              (!current_path, String.concat "\n" (List.rev !current), "")
              :: !sections;
          current := []
        in
        List.iter
          (fun l ->
            let header prefix =
              String.length l > String.length prefix
              && String.sub l 0 (String.length prefix) = prefix
            in
            if header "*** Update File: " then begin
              flush ();
              current_path :=
                String.trim
                  (String.sub l 17 (String.length l - 17))
            end
            else if header "*** Add File: " then begin
              flush ();
              current_path :=
                String.trim
                  (String.sub l 14 (String.length l - 14))
            end
            else if header "*** Delete File: " then begin
              flush ();
              current_path :=
                String.trim
                  (String.sub l 17 (String.length l - 17))
            end
            else if header "***" then ()
            else current := l :: !current)
          (String.split_on_char '\n' diff_text);
        flush ();
        match List.rev !sections with
        | [] -> [ (path, diff_text, "") ]
        | sections -> sections
      else [ (path, diff_text, "") ]
  in
  let rendered =
    List.map
      (fun (path, diff, status) ->
        (path, patch_file_lines ~width ~path ~status diff))
      files
  in
  let total_added =
    List.fold_left (fun acc (_, (_, a, _, _)) -> acc + a) 0 rendered
  in
  let total_removed =
    List.fold_left (fun acc (_, (_, _, r, _)) -> acc + r) 0 rendered
  in
  let counts added removed =
    "(" ^ fg green (Printf.sprintf "+%d" added) ^ " "
    ^ fg red (Printf.sprintf "-%d" removed) ^ ")"
  in
  let header =
    match rendered with
    | [ (path, (verb, added, removed, _)) ] ->
        fe_pad width
          (dim "• " ^ bold verb ^ " " ^ path ^ " "
          ^ counts added removed)
    | _ ->
        fe_pad width
          (dim "• " ^ bold "Edited" ^ " "
          ^ Printf.sprintf "%d files " (List.length rendered)
          ^ counts total_added total_removed)
  in
  let body =
    rendered
    |> List.mapi (fun i (path, (_, added, removed, rows)) ->
           (if i > 0 then [ "" ] else [])
           @ (if List.length rendered > 1 then
                [
                  fe_pad width
                    (dim "  └ " ^ path ^ " " ^ counts added removed);
                ]
              else [])
           @ rows)
    |> List.concat
  in
  let shown =
    if !expand_transcript || List.length body <= 10 then body
    else List.filteri (fun i _ -> i < 10) body
  in
  [ header ] @ shown @ [ "" ]


(* Approval decision history cells (history_cell/approvals.rs):
   settled into the transcript once the host reports the
   decision, so they persist after the blocker footer is gone.
   Snippet = first line (+ " ..."), truncated to 80 graphemes. *)
let approval_snippet target =
  let first =
    match String.split_on_char '\n' target with
    | h :: _ -> if String.contains target '\n' then h ^ " ..." else h
    | [] -> target
  in
  fe_truncate 80 first

(* Wording matrix from history_cell/approvals.rs
   (new_approval_decision_cell + guardian denied/timed-out
   patch/action cells): actor user|guardian ("You " /
   "Auto-reviewer "), subject command|network|patch|action,
   decision once|always|always-prefix|persist-allow|
   persist-deny|reject|timeout|cancel. The host records user
   decisions (cancel = interrupt-cancelled waiter); guardian /
   timeout / persist variants render exactly when a host
   reports them. *)
let approval_decision_lines ~width fields =
  let action = detail_string fields "action" in
  let decision = detail_string fields "decision" in
  let guardian = detail_string fields "actor" = "guardian" in
  let actor = if guardian then "Auto-reviewer " else "You " in
  let resources =
    match List.assoc_opt "resources" fields with
    | Some (Json.Array items) ->
        List.filter_map
          (function Json.String r -> Some r | _ -> None)
          items
    | _ -> []
  in
  let kind =
    if action = "shell" || action = "bash" then `Command
    else if action = "webfetch" || action = "websearch" then `Network
    else if
      List.mem action
        [ "edit"; "write"; "apply_patch"; "patch"; "multiedit" ]
    then `Patch
    else `Action
  in
  (* network target is the origin (scheme://host[:port]), as in
     the upstream network approval history cells *)
  let network_target url =
    let strip_suffix_from s chars =
      let cut =
        List.fold_left
          (fun acc c ->
            match String.index_opt s c with
            | Some at -> min acc at
            | None -> acc)
          (String.length s) chars
      in
      String.sub s 0 cut
    in
    match String.index_opt url ':' with
    | Some colon
      when colon + 2 < String.length url
           && String.sub url (colon + 1) 2 = "//" ->
        let rest =
          String.sub url (colon + 3) (String.length url - colon - 3)
        in
        String.sub url 0 (colon + 3)
        ^ strip_suffix_from rest [ '/'; '?'; '#' ]
    | _ -> approval_snippet url
  in
  let snippet =
    match resources with
    | r :: _ -> (
        match kind with
        | `Network -> network_target r
        | _ -> approval_snippet r)
    | [] -> ""
  in
  let has_target = snippet <> "" in
  let patch_touching =
    match resources with
    | [ file ] -> "a patch touching " ^ dim (approval_snippet file)
    | [] -> "a patch"
    | files ->
        "a patch touching "
        ^ dim (string_of_int (List.length files))
        ^ " files"
  in
  let verb =
    match detail_string fields "summary" with
    | "" ->
        if has_target then action ^ " " ^ dim snippet else action
    | summary -> dim (approval_snippet summary)
  in
  (* "codex to ..." / "codex could ..." subject phrases *)
  let to_phrase, could_phrase =
    match kind with
    | `Command ->
        ( "codex to run " ^ dim snippet,
          "codex could run " ^ dim snippet )
    | `Network ->
        ( "codex network access to " ^ dim snippet,
          "codex could access " ^ dim snippet )
    | `Patch ->
        ( "codex to apply " ^ patch_touching,
          "codex could apply " ^ patch_touching )
    | `Action -> ("codex to " ^ verb, "codex could " ^ verb)
  in
  let check = fg green "✔ " and cross = fg red "✗ " in
  let symbol, summary =
    match decision with
    | "always" ->
        if has_target || kind <> `Command then
          ( check,
            actor ^ bold "approved" ^ " " ^ to_phrase ^ " "
            ^ bold "every time this session" )
        else
          ( check,
            actor ^ bold "approved" ^ " this request "
            ^ bold "every time this session" )
    | "always-prefix" | "execpolicy" ->
        ( check,
          actor ^ bold "approved"
          ^ " codex to always run commands that start with "
          ^ dim snippet )
    | "persist-allow" ->
        ( check,
          actor ^ bold "persisted" ^ " Codex network access to "
          ^ dim snippet )
    | "persist-deny" ->
        ( cross,
          actor ^ bold "denied" ^ " codex network access to "
          ^ dim snippet ^ " and saved that rule" )
    | "reject" | "denied" ->
        if guardian then
          if has_target || kind <> `Command then
            (cross, "Request " ^ bold "denied" ^ " for " ^ to_phrase)
          else (cross, "Request " ^ bold "denied")
        else if has_target || kind <> `Command then
          (cross, actor ^ bold "did not approve" ^ " " ^ to_phrase)
        else (cross, actor ^ bold "did not approve" ^ " this request")
    | "timeout" | "timed-out" ->
        if has_target || kind <> `Command then
          ( cross,
            "Review " ^ bold "timed out" ^ " before " ^ could_phrase )
        else
          ( cross,
            "Review " ^ bold "timed out"
            ^ " before this request could be approved" )
    | "cancel" | "abort" | "canceled" ->
        let request =
          match kind with
          | `Command ->
              if has_target then "the request to run " ^ dim snippet
              else "this request"
          | `Network ->
              "the request for codex network access to " ^ dim snippet
          | `Patch -> "the request to apply " ^ patch_touching
          | `Action -> "the request to " ^ verb
        in
        (cross, actor ^ bold "canceled" ^ " " ^ request)
    | _ ->
        if has_target || kind <> `Command then
          ( check,
            actor ^ bold "approved" ^ " " ^ to_phrase ^ " "
            ^ bold "this time" )
        else
          ( check,
            actor ^ bold "approved" ^ " this request "
            ^ bold "this time" )
  in
  wrap_prefixed ~width ~first:symbol ~cont:"  "
    ~style:(fun l -> l) summary
  @ [ "" ]

(* Emit decision cells for decisions not seen yet; returns the
   settled lines to paint now (queued while the pager is open). *)
let collect_decision_lines ~width json =
  let decisions =
    match Json.find "approvalDecisions" json with
    | Some (Json.Array items) ->
        List.filter_map
          (function Json.Object f -> Some f | _ -> None)
          items
    | _ -> []
  in
  let fresh =
    List.filter
      (fun fields ->
        not (List.mem (detail_string fields "id") !seen_decisions))
      decisions
  in
  List.iter
    (fun fields ->
      seen_decisions := detail_string fields "id" :: !seen_decisions)
    fresh;
  let lines =
    List.concat_map (approval_decision_lines ~width) fresh
  in
  decision_lines_all := !decision_lines_all @ lines;
  lines

let tool_lines ~width ~running (text, detail) =
  let name = tool_name_of text in
  let output = tool_output_of text in
  if is_exec name then exec_lines ~width ~running name detail output
  else if name = "todowrite" || name = "update_plan" || name = "plan" then
    plan_lines ~width detail
  else if
    List.mem name [ "edit"; "write"; "apply_patch"; "patch"; "multiedit" ]
  then patch_lines ~width detail output
  else
    (* generic tool cell *)
    let shown, hidden =
      if !expand_transcript || List.length output <= 3 then (output, 0)
      else
        ( List.filteri (fun i _ -> i < 3) output,
          List.length output - 3 )
    in
    [ fe_pad width (fg green (bold "•") ^ " " ^ bold name) ]
    @ List.mapi
        (fun i line ->
          fe_pad width (dim ((if i = 0 then "  └ " else "    ") ^ line)))
        shown
    @ (if hidden > 0 then
         [
           fe_pad width
             (dim
                (Printf.sprintf "    +%d lines (⌃t to view transcript)"
                   hidden));
         ]
       else [])
    @ [ "" ]

(* group consecutive exploring tools into one Explored cell *)
(* Assistant prose renders markdown (messages.rs
   render_markdown_agent_with_list_spacing): headings, lists,
   fences with syntax highlight, tables, blockquote, inline
   bold/italic/code/links. First row carries the dim bullet,
   continuations the 2-col gutter. *)
let assistant_lines ~width text =
  let body = markdown_lines ~width:(width + 2) text in
  let body =
    match body with "" :: rest -> rest | _ -> body
  in
  (match body with
   | [] -> [ fe_pad width (dim "• ") ]
   | first :: rest ->
       fe_pad width (dim "• " ^ first)
       :: List.map (fun line -> fe_pad width ("  " ^ line)) rest)
  @ [ "" ]

let has_markup text =
  List.exists
    (fun marker ->
      let n = String.length marker and h = String.length text in
      let rec go i = i + n <= h && (String.sub text i n = marker || go (i + 1)) in
      go 0)
    [ "**"; "`"; "\n# "; "\n- "; "\n> "; "```" ]
  || (String.length text > 2 && String.sub text 0 2 = "# ")

let entries_lines ~width ~running entries =
  let rec go acc = function
    | [] -> List.concat (List.rev acc)
    | ("tool", text, detail) :: rest
      when explore_kind (tool_name_of text) <> None ->
        let rec collect items = function
          | ("tool", t, d) :: r when explore_kind (tool_name_of t) <> None ->
              let name = tool_name_of t in
              collect
                (( Option.value (explore_kind name) ~default:"Run",
                   explore_target name (detail_fields d),
                   detail_exit (detail_fields d) )
                :: items)
                r
          | rest -> (List.rev items, rest)
        in
        let items, rest =
          collect
            [
              ( Option.value (explore_kind (tool_name_of text)) ~default:"Run",
                explore_target (tool_name_of text) (detail_fields detail),
                detail_exit (detail_fields detail) );
            ]
            rest
        in
        go (exploring_lines ~width ~running items :: acc) rest
    | (kind, text, detail) :: rest ->
        go (entry_lines ~width ~running (kind, text, detail) :: acc) rest
  and entry_lines ~width ~running (kind, text, detail) =
    let text = String.trim (Waterfall_actions.explain_entry kind text) in
    if text = "" && kind <> "tool" then []
    else
      match kind with
      | "user" ->
          let lines =
            if has_markup text then
              (* user cell renders markdown when markup is
                 visible (messages.rs), else literal *)
              match markdown_lines ~width:(width + 2) text with
              | [] -> [ bold (dim "› ") ]
              | first :: rest ->
                  (bold (dim "› ") ^ first)
                  :: List.map (fun line -> "  " ^ line) rest
            else
              wrap_prefixed ~width ~first:(bold (dim "› ")) ~cont:"  "
                ~style:(fun l -> l) text
          in
          filled width "" :: List.map (filled width) lines
          @ [ filled width ""; "" ]
      | "assistant" -> (
          (* <proposed_plan>…</proposed_plan> renders as the
             Proposed Plan markdown block (plans.rs), prose
             around it stays a normal assistant cell *)
          let open_tag = "<proposed_plan>" in
          let close_tag = "</proposed_plan>" in
          let find needle from =
            let n = String.length needle and h = String.length text in
            let rec go i =
              if i + n > h then None
              else if String.sub text i n = needle then Some i
              else go (i + 1)
            in
            go from
          in
          match find open_tag 0 with
          | None -> assistant_lines ~width text
          | Some open_at ->
              let body_start = open_at + String.length open_tag in
              let close_at =
                Option.value (find close_tag body_start)
                  ~default:(String.length text)
              in
              let before =
                String.trim (String.sub text 0 open_at)
              in
              let markdown =
                String.trim
                  (String.sub text body_start (close_at - body_start))
              in
              let after =
                if close_at + String.length close_tag
                   <= String.length text
                then
                  String.trim
                    (String.sub text
                       (close_at + String.length close_tag)
                       (String.length text - close_at
                      - String.length close_tag))
                else ""
              in
              (if before = "" then [] else assistant_lines ~width before)
              @ proposed_plan_lines ~width markdown
              @
              if after = "" then [] else assistant_lines ~width after)
      | "reasoning" ->
          let body =
            if
              String.length text >= 9
              && String.sub text 0 9 = "Thinking:"
            then String.trim (String.sub text 9 (String.length text - 9))
            else text
          in
          (* reasoning renders markdown then patches whole cell
             dim+italic (messages.rs:405-433) *)
          (match markdown_lines ~width:(width + 2) body with
           | [] -> [ fe_pad width (dim "• ") ]
           | first :: rest ->
               fe_pad width (dim "• " ^ italic_dim first)
               :: List.map
                    (fun line -> fe_pad width ("  " ^ italic_dim line))
                    rest)
          @ [ "" ]
      | "error" ->
          let lines =
            String.split_on_char '\n' text
            |> List.concat_map (fun line ->
                   if line = "" then [ "" ]
                   else fe_wrap (max 10 (width - 2)) line)
          in
          List.mapi
            (fun i line ->
              fe_pad width (fg red ((if i = 0 then "■ " else "  ") ^ line)))
            lines
          @ [ "" ]
      | "warning" ->
          wrap_prefixed ~width ~first:(fg "229;192;123" "⚠ ") ~cont:"  "
            ~style:(fun l -> l) text
          @ [ "" ]
      | "info" | "notice" ->
          wrap_prefixed ~width ~first:(dim "• ") ~cont:"  "
            ~style:dim text
          @ [ "" ]
      | "tool" -> tool_lines ~width ~running (text, detail)
      | _ ->
          wrap_prefixed ~width ~first:(dim "• ") ~cont:"  "
            ~style:(fun l -> l) text
          @ [ "" ]
  in
  go [] entries

(* ---------- shimmer / working header ---------- *)

let blend (r1, g1, b1) (r2, g2, b2) alpha =
  let mix a b = int_of_float ((alpha *. float_of_int a) +. ((1. -. alpha) *. float_of_int b)) in
  (mix r1 r2, mix g1 g2, mix b1 b2)

(* summary_shimmer.rs: 600ms delay, 1s sweep / 4s interval,
   fade 0.1s, reveal 0.74s, soft edge 2 cols *)
let shimmer_header ~now ~elapsed_since_start text =
  (* summary_shimmer.rs palette(): truecolor + probed default
     fg/bg, otherwise the plain dim header *)
  match (!terminal_fg, !terminal_bg) with
  | Some fg_rgb, Some bg_rgb' when color_level = True_color ->
    begin
    let elapsed = elapsed_since_start in
    let outgoing = !sample_outgoing in
    match outgoing with
    | Some old when elapsed < 0.1 ->
        let alpha = 0.5 *. (1. -. (elapsed /. 0.1)) in
        let r, g, b = blend fg_rgb bg_rgb' alpha in
        fe_style ~fg:(Printf.sprintf "%d;%d;%d" r g b) old
    | _ ->
        let sweep_time, reveal =
          match outgoing with
          | Some _ ->
              (elapsed, min 1.0 ((1.08 *. elapsed /. 0.74) -. 0.08))
          | None -> (max 0. (elapsed -. 0.6), 1.0)
        in
        let sweep = min (mod_float sweep_time 4.0) 1.0 in
        let width = float_of_int (max 1 (fe_width text)) in
        let half = max (0.25 *. width) 3.0 in
        let travel = max (1.75 *. width) (width +. (2. *. half)) in
        let position = (sweep *. travel) -. half in
        let edge = reveal *. (width +. 2.0) in
        ignore now;
        let buf = Buffer.create 256 in
        let col = ref 0 in
        List.iter
          (fun (_cp, ch) ->
            let w = fe_width ch in
            let center = float_of_int !col +. (float_of_int w /. 2.) in
            let distance =
              min (abs_float (center -. position) /. half) 1.0
            in
            let intensity =
              0.5 *. (1. +. cos (Float.pi *. distance))
            in
            let opacity =
              max 0. (min 1. ((edge -. center) /. 2.0))
            in
            let alpha = (0.5 +. (0.5 *. intensity)) *. opacity in
            if opacity <= 0. then
              Buffer.add_string buf (String.make (max 1 w) ' ')
            else begin
              let r, g, b = blend fg_rgb bg_rgb' alpha in
              Buffer.add_string buf
                (fe_style ~fg:(Printf.sprintf "%d;%d;%d" r g b) ch)
            end;
            col := !col + w)
          (fe_codepoints text);
        Buffer.contents buf
    end
  | _ -> dim text

let reasoning_title live =
  (* last usable line of the live reasoning entry *)
  let reasoning =
    List.filter_map
      (function
        | "reasoning", text, _ -> Some text
        | _ -> None)
      live
  in
  match List.rev reasoning with
  | [] -> None
  | text :: _ ->
      let lines = String.split_on_char '\n' text |> List.rev in
      List.find_map
        (fun line ->
          let line = String.trim line in
          let line =
            if
              String.length line >= 9
              && String.sub line 0 9 = "Thinking:"
            then String.trim (String.sub line 9 (String.length line - 9))
            else line
          in
          let stripped =
            let rec strip s =
              if String.length s > 0 && s.[0] = '#' then
                strip (String.sub s 1 (String.length s - 1))
              else String.trim s
            in
            strip line
          in
          if
            stripped = "" || stripped = "*" || stripped = "<"
            || (String.length stripped >= 4
                && String.sub stripped 0 4 = "<!--")
          then None
          else
            let cleaned =
              (* **bold**rest -> boldrest *)
              let buf = Buffer.create (String.length stripped) in
              let i = ref 0 in
              while !i < String.length stripped do
                if
                  !i + 1 < String.length stripped
                  && stripped.[!i] = '*' && stripped.[!i + 1] = '*'
                then i := !i + 2
                else begin
                  Buffer.add_char buf stripped.[!i];
                  incr i
                end
              done;
              Buffer.contents buf
            in
            Some cleaned)
        lines

let update_sample ~now ~running live =
  if not running then begin
    sample_title := "Working";
    sample_outgoing := None;
    sample_next := None;
    sample_is_reasoning := false;
    header_started_at := now
  end
  else
    match reasoning_title live with
    | None ->
        if !sample_is_reasoning then begin
          (* keep last reasoning title through tool phase *)
          ()
        end
        else if !sample_title <> "Working" then begin
          sample_title := "Working";
          sample_outgoing := None;
          header_started_at := now
        end
    | Some title ->
        if color_level <> True_color then begin
          (* no sampling without palette: immediate *)
          if title <> !sample_title then header_started_at := now;
          sample_title := title;
          sample_is_reasoning := true;
          sample_outgoing := None
        end
        else begin
          let due =
            match !sample_next with Some t -> t | None -> now
          in
          if now >= due then begin
            let late = mod_float (now -. due) 3.5 in
            sample_next := Some (now +. 3.5 -. late);
            if title <> !sample_title then begin
              sample_outgoing := Some !sample_title;
              sample_title := title;
              header_started_at := now
            end;
            sample_is_reasoning := true
          end
        end

let elapsed_text seconds =
  let s = max 0 (int_of_float seconds) in
  if s < 60 then Printf.sprintf "%ds" s
  else if s < 3600 then Printf.sprintf "%dm %02ds" (s / 60) (s mod 60)
  else
    Printf.sprintf "%dh %02dm %02ds" (s / 3600) (s mod 3600 / 60)
      (s mod 60)

(* ---------- pending preview / context ---------- *)

let pending_lines ~width json =
  let items =
    match Json.find "pendingTexts" json with
    | Some (Json.Array arr) ->
        List.filter_map
          (function
            | Json.Object f ->
                Some (detail_string f "text", detail_string f "delivery")
            | _ -> None)
          arr
    | _ -> []
  in
  let steers = List.filter (fun (_, d) -> d = "steer") items in
  let queued = List.filter (fun (_, d) -> d <> "steer") items in
  let section title hint entries style =
    if entries = [] then []
    else
      [ fe_pad width (dim "• " ^ title ^ hint) ]
      @ List.concat_map
          (fun (text, _) ->
            let lines =
              String.split_on_char '\n' text
              |> List.concat_map (fe_wrap (max 10 (width - 4)))
            in
            let shown =
              if List.length lines <= 3 then lines
              else List.filteri (fun i _ -> i < 3) lines @ [ "…" ]
            in
            List.mapi
              (fun i line ->
                fe_pad width
                  (dim (if i = 0 then "  ↳ " else "    ") ^ style line))
              shown)
          entries
      @ [ "" ]
  in
  section "Messages to be submitted after next tool call"
    (dim " (press " ^ bold "esc" ^ dim " to interrupt and send immediately)")
    steers dim
  @ section "Queued follow-up inputs" "" queued italic_dim
  @
  if queued <> [] then
    [ fe_pad width (dim "    shift+← edit last queued message"); "" ]
  else []

let context_left json =
  let used = fe_int "contextUsed" json in
  let limit = fe_int "contextLimit" json in
  if limit <= 12000 then None
  else
    let effective = limit - 12000 in
    let used' = max 0 (used - 12000) in
    let remaining = max 0 (effective - used') in
    let percent =
      int_of_float
        (Float.round
           (max 0.
              (min 100.
                 (100. *. float_of_int remaining
                  /. float_of_int effective))))
    in
    Some percent

(* ---------- pager ----------
   ctrl+t transcript overlay (pager_overlay/transcript.rs +
   transcript_view): scroll/wheel, / and F3 find (type to
   search, ctrl+p older / ctrl+n newer, enter accept, esc
   cancel), ctrl+space select mode (arrows/hjkl move, v/space/V
   mark lines, y/ctrl+c copy, enter copy & latest, esc clear).
   Copy goes through the host clipboard hook ("copy:" action). *)

let pager_all_lines ~width live =
  (* transcript view shows full tool output / patch bodies, so
     search and selection cover text the settled preview caps *)
  expand_transcript := true;
  let lines =
    entries_lines ~width ~running:false (!older_settled @ !all_settled)
    @ !decision_lines_all
    @ entries_lines ~width ~running:true live
  in
  expand_transcript := false;
  lines

let contains_ci haystack needle =
  let lower = String.lowercase_ascii in
  let haystack = lower haystack and needle = lower needle in
  let n = String.length needle and h = String.length haystack in
  if n = 0 then false
  else
    let rec go i =
      i + n <= h && (String.sub haystack i n = needle || go (i + 1))
    in
    go 0

let find_ci_from haystack needle =
  let lower = String.lowercase_ascii in
  let hay = lower haystack and nee = lower needle in
  let n = String.length nee and h = String.length hay in
  let rec go i =
    if i + n > h then None
    else if String.sub hay i n = nee then Some i
    else go (i + 1)
  in
  if n = 0 then None else go 0

let pager_recompute_matches () =
  pager_matches :=
    if !pager_query = "" then []
    else
      List.concat
        (List.mapi
           (fun i line ->
             if contains_ci line !pager_query then [ i ] else [])
           !pager_plain)

let pager_jump_to_line line =
  let total = List.length !pager_plain in
  let body = max 1 !pager_body_height in
  (* put the line near the top third, clamped *)
  let start = max 0 (min (max 0 (total - body)) (line - (body / 3))) in
  pager_offset := max 0 (total - body - start)

let pager_jump_match index =
  match List.nth_opt !pager_matches index with
  | Some line ->
      pager_match_index := index;
      pager_jump_to_line line
  | None -> ()

(* Ask the host for the next older-history chunk. The reply
   rides the next frame snapshot ([olderEntries]); search keeps
   scanning chunk by chunk until a match or exhaustion
   (search.rs AwaitingHistory), browse/select keep their place
   by shifting offsets by the prepended line count. *)
let pager_request_older () =
  pager_awaiting_chunk := true;
  pager_pre_load_total := List.length !pager_plain;
  "load-older-history"

let pager_begin_search () =
  if !pager_mode = Browse || !pager_mode = Select_mode then
    pager_saved_offset := !pager_offset;
  pager_mode := Search_edit;
  pager_notice := "";
  pager_search_loading := false;
  pager_search_exhausted := false;
  pager_recompute_matches ()

(* ---------- selection (select_mode.rs) ---------- *)

let pager_line_cps line =
  match List.nth_opt !pager_plain line with
  | Some text -> fe_codepoints text
  | None -> []

let pager_line_len line = List.length (pager_line_cps line)

let pager_clamp_cursor () =
  let total = List.length !pager_plain in
  pager_cursor := max 0 (min (max 0 (total - 1)) !pager_cursor);
  pager_cursor_col :=
    max 0 (min (max 0 (pager_line_len !pager_cursor - 1)) !pager_cursor_col)

let pager_first_nonblank line =
  let cps = pager_line_cps line in
  let rec go i = function
    | [] -> 0
    | (_, ch) :: rest -> if ch = " " || ch = "\t" then go (i + 1) rest else i
  in
  go 0 cps

let pager_begin_select () =
  let total = List.length !pager_plain in
  let body = max 1 !pager_body_height in
  (* from an accepted Find hit, enter at the match
     (begin_select_mode match_anchor) *)
  (match
     if !pager_mode = Search_read then
       List.nth_opt !pager_matches !pager_match_index
     else None
   with
   | Some line ->
       pager_cursor := line;
       pager_cursor_col :=
         (match List.nth_opt !pager_plain line with
          | Some text ->
              Option.value (find_ci_from text !pager_query) ~default:0
              |> fun byte ->
              (* byte offset -> codepoint column *)
              List.length (fe_codepoints (String.sub text 0 byte))
          | None -> 0)
   | None ->
       let start = max 0 (total - body - !pager_offset) in
       pager_cursor := max 0 (min (total - 1) (start + body - 1));
       while
         !pager_cursor > start
         && String.trim (List.nth !pager_plain !pager_cursor) = ""
       do
         decr pager_cursor
       done;
       pager_cursor_col := pager_first_nonblank !pager_cursor);
  pager_preferred_col := !pager_cursor_col;
  pager_anchor := None;
  pager_count := None;
  pager_yank_pending := false;
  pager_mode := Select_mode;
  pager_notice := ""

let pager_ensure_cursor_visible () =
  let total = List.length !pager_plain in
  let body = max 1 !pager_body_height in
  let start = max 0 (total - body - !pager_offset) in
  if !pager_cursor < start then
    pager_offset := max 0 (total - body - !pager_cursor)
  else if !pager_cursor >= start + body then
    pager_offset :=
      max 0 (total - body - (!pager_cursor - body + 1))

(* normalized (first_line, first_col, last_line, last_col),
   inclusive both ends *)
let pager_selected_span () =
  match !pager_anchor with
  | None -> (!pager_cursor, !pager_cursor_col, !pager_cursor, !pager_cursor_col)
  | Some (line, col) ->
      if (line, col) <= (!pager_cursor, !pager_cursor_col) then
        (line, col, !pager_cursor, !pager_cursor_col)
      else (!pager_cursor, !pager_cursor_col, line, col)

let pager_selected_range () =
  let first, _, last, _ = pager_selected_span () in
  (first, last)

let pager_trim_right text =
  let rec trim s =
    if String.length s > 0 && s.[String.length s - 1] = ' ' then
      trim (String.sub s 0 (String.length s - 1))
    else s
  in
  trim text

let pager_slice_line line first_col last_col =
  pager_line_cps line
  |> List.filteri (fun i _ -> i >= first_col && i <= last_col)
  |> List.map snd |> String.concat ""

let pager_copy_text () =
  let first, first_col, last, last_col = pager_selected_span () in
  let lines =
    List.init (last - first + 1) (fun i ->
        let line = first + i in
        if !pager_unit = Line_unit || !pager_anchor = None then
          pager_trim_right
            (Option.value (List.nth_opt !pager_plain line) ~default:"")
        else
          let lo = if line = first then first_col else 0 in
          let hi =
            if line = last then last_col else pager_line_len line - 1
          in
          (* keep a deliberate trailing space inside the line
             (yw); only the padded tail trims *)
          let slice = pager_slice_line line lo hi in
          if line = last && hi < pager_line_len line - 1 then slice
          else pager_trim_right slice)
  in
  let count =
    if !pager_unit = Char_unit && !pager_anchor <> None then
      List.fold_left
        (fun acc line -> acc + List.length (fe_codepoints line))
        0 lines
    else List.length lines
  in
  (String.concat "\n" lines, count)

let pager_copy_notice count =
  if !pager_unit = Char_unit && !pager_anchor <> None then
    Printf.sprintf "Copied %d char%s" count (if count = 1 then "" else "s")
  else
    Printf.sprintf "Copied %d line%s" count (if count = 1 then "" else "s")

(* motions; [count] is the vim numeric prefix (default 1) *)
let pager_move_rows delta =
  pager_cursor := !pager_cursor + delta;
  pager_clamp_cursor ();
  pager_cursor_col :=
    min !pager_preferred_col (max 0 (pager_line_len !pager_cursor - 1));
  pager_ensure_cursor_visible ()

let pager_move_chars delta =
  let step dir =
    if dir > 0 then
      if !pager_cursor_col < pager_line_len !pager_cursor - 1 then
        incr pager_cursor_col
      else if !pager_cursor < List.length !pager_plain - 1 then begin
        incr pager_cursor;
        pager_cursor_col := 0
      end
    else if !pager_cursor_col > 0 then decr pager_cursor_col
    else if !pager_cursor > 0 then begin
      decr pager_cursor;
      pager_cursor_col := max 0 (pager_line_len !pager_cursor - 1)
    end
  in
  for _ = 1 to abs delta do
    step delta
  done;
  pager_preferred_col := !pager_cursor_col;
  pager_ensure_cursor_visible ()

type pager_char_class = Space | Word | Punct

let pager_class_at line col =
  match List.nth_opt (pager_line_cps line) col with
  | None -> Space
  | Some (cp, _) ->
      if cp = 32 || cp = 9 then Space
      else if
        (cp >= 48 && cp <= 57)
        || (cp >= 65 && cp <= 90)
        || (cp >= 97 && cp <= 122)
        || cp = 95 || cp >= 128
      then Word
      else Punct

(* one codepoint forward/backward across lines; false at ends *)
let pager_step_pos dir =
  if dir > 0 then
    if !pager_cursor_col < pager_line_len !pager_cursor - 1 then begin
      incr pager_cursor_col;
      true
    end
    else if !pager_cursor < List.length !pager_plain - 1 then begin
      incr pager_cursor;
      pager_cursor_col := 0;
      true
    end
    else false
  else if !pager_cursor_col > 0 then begin
    decr pager_cursor_col;
    true
  end
  else if !pager_cursor > 0 then begin
    decr pager_cursor;
    pager_cursor_col := max 0 (pager_line_len !pager_cursor - 1);
    true
  end
  else false

let pager_word_forward count =
  for _ = 1 to count do
    let class0 = pager_class_at !pager_cursor !pager_cursor_col in
    if class0 <> Space then
      while
        pager_class_at !pager_cursor !pager_cursor_col = class0
        && pager_step_pos 1
      do
        ()
      done;
    while
      pager_class_at !pager_cursor !pager_cursor_col = Space
      && pager_step_pos 1
    do
      ()
    done
  done;
  pager_preferred_col := !pager_cursor_col;
  pager_ensure_cursor_visible ()

let pager_word_backward count =
  for _ = 1 to count do
    if pager_step_pos (-1) then begin
      while
        pager_class_at !pager_cursor !pager_cursor_col = Space
        && pager_step_pos (-1)
      do
        ()
      done;
      let class0 = pager_class_at !pager_cursor !pager_cursor_col in
      while
        pager_step_pos (-1)
        && pager_class_at !pager_cursor !pager_cursor_col = class0
      do
        ()
      done;
      if pager_class_at !pager_cursor !pager_cursor_col <> class0 then
        ignore (pager_step_pos 1)
    end
  done;
  pager_preferred_col := !pager_cursor_col;
  pager_ensure_cursor_visible ()

let pager_word_end count =
  for _ = 1 to count do
    if pager_step_pos 1 then begin
      while
        pager_class_at !pager_cursor !pager_cursor_col = Space
        && pager_step_pos 1
      do
        ()
      done;
      let class0 = pager_class_at !pager_cursor !pager_cursor_col in
      let rec advance () =
        let line, col = (!pager_cursor, !pager_cursor_col) in
        if pager_step_pos 1 then
          if pager_class_at !pager_cursor !pager_cursor_col = class0 then
            advance ()
          else begin
            pager_cursor := line;
            pager_cursor_col := col
          end
      in
      advance ()
    end
  done;
  pager_preferred_col := !pager_cursor_col;
  pager_ensure_cursor_visible ()

let highlight_match ~width plain query =
  let lower_plain = String.lowercase_ascii plain in
  let lower_query = String.lowercase_ascii query in
  let n = String.length lower_query and h = String.length lower_plain in
  let rec find i =
    if i + n > h then None
    else if String.sub lower_plain i n = lower_query then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> fe_pad width plain
  | Some at ->
      let before = String.sub plain 0 at in
      let hit = String.sub plain at n in
      let after =
        String.sub plain (at + n) (String.length plain - at - n)
      in
      fe_pad width
        (before
        ^ (if color_level = No_color then hit
           else "\027[7m" ^ hit ^ "\027[27m")
        ^ after)

let pager_lines ~width ~height json live =
  ignore json;
  let body_height = max 1 (height - 5) in
  pager_body_height := body_height;
  let all = pager_all_lines ~width live in
  pager_plain := List.map fe_strip_ansi all;
  if !pager_mode = Search_edit || !pager_mode = Search_read then
    pager_recompute_matches ();
  let total = List.length all in
  (* an older-history chunk just prepended: shift reading
     positions by the added lines, then let an in-flight search
     claim the newest match inside the chunk or ask for the
     next chunk (bounded incremental scan, search.rs) *)
  if !pager_awaiting_chunk then begin
    pager_awaiting_chunk := false;
    let added = max 0 (total - !pager_pre_load_total) in
    pager_offset := !pager_offset + added;
    pager_cursor := !pager_cursor + added;
    pager_anchor :=
      Option.map (fun (line, col) -> (line + added, col)) !pager_anchor;
    if !pager_search_loading then begin
      let in_chunk =
        List.filter (fun line -> line < added) !pager_matches
      in
      match List.rev in_chunk with
      | newest :: _ ->
          pager_search_loading := false;
          pager_jump_match
            (List.length !pager_matches - List.length in_chunk
             + (List.length in_chunk - 1));
          ignore newest
      | [] ->
          if !pager_has_older then begin
            pager_awaiting_chunk := true;
            pager_pre_load_total := total;
            fe_frame_action := Some "load-older-history"
          end
          else begin
            pager_search_loading := false;
            pager_search_exhausted := true
          end
    end
  end;
  (* typing a query with no loaded match scans earlier history
     automatically, chunk by chunk *)
  if
    !pager_mode = Search_edit && !pager_query <> ""
    && !pager_matches = [] && !pager_has_older
    && not !pager_search_loading
  then begin
    pager_search_loading := true;
    pager_awaiting_chunk := true;
    pager_pre_load_total := total;
    fe_frame_action := Some "load-older-history"
  end;
  let max_offset = max 0 (total - body_height) in
  if !pager_offset > max_offset then pager_offset := max_offset;
  if !pager_offset < 0 then pager_offset := 0;
  let start = max 0 (total - body_height - !pager_offset) in
  let body =
    List.filteri (fun i _ -> i >= start && i < start + body_height) all
    |> List.mapi (fun i line ->
           let index = start + i in
           let plain = List.nth !pager_plain index in
           if !pager_mode = Select_mode then
             let first, first_col, last, last_col =
               pager_selected_span ()
             in
             let marked = !pager_anchor <> None in
             if marked && index >= first && index <= last then
               if color_level = No_color then
                 fe_pad width ("> " ^ fe_truncate (width - 2) plain)
               else if !pager_unit = Line_unit then
                 "\027[7m" ^ fe_pad width plain ^ "\027[27m"
               else
                 let lo = if index = first then first_col else 0 in
                 let hi =
                   if index = last then last_col
                   else pager_line_len index - 1
                 in
                 let before = pager_slice_line index 0 (lo - 1) in
                 let hit = pager_slice_line index lo hi in
                 let after =
                   pager_slice_line index (hi + 1)
                     (pager_line_len index - 1)
                 in
                 fe_pad width
                   (before ^ "\027[7m" ^ hit ^ "\027[27m" ^ after)
             else if index = !pager_cursor then
               (* caret cell when nothing is marked *)
               if color_level = No_color then
                 fe_pad width ("> " ^ fe_truncate (width - 2) plain)
               else
                 let col = !pager_cursor_col in
                 let before = pager_slice_line index 0 (col - 1) in
                 let hit =
                   let cell = pager_slice_line index col col in
                   if cell = "" then " " else cell
                 in
                 let after =
                   pager_slice_line index (col + 1)
                     (pager_line_len index - 1)
                 in
                 fe_pad width
                   (before ^ "\027[7m" ^ hit ^ "\027[27m" ^ after)
             else line
           else if
             (!pager_mode = Search_edit || !pager_mode = Search_read)
             && !pager_query <> ""
             && contains_ci plain !pager_query
           then highlight_match ~width plain !pager_query
           else line)
  in
  let body =
    body
    @ List.init (max 0 (body_height - List.length body)) (fun _ -> "")
  in
  let title = "/ T R A N S C R I P T" in
  let rule =
    let buf = Buffer.create width in
    while Buffer.length buf < width do
      Buffer.add_string buf "/ "
    done;
    String.sub (Buffer.contents buf) 0 width
  in
  let header =
    dim
      (title
      ^ String.sub rule (min (String.length title) width)
          (max 0 (width - String.length title)))
  in
  let match_status =
    if !pager_query = "" then "Type to find"
    else if !pager_search_loading then "Searching earlier history…"
    else if !pager_matches = [] then "No matches"
    else if !pager_search_exhausted && !pager_match_index = 0 then
      Printf.sprintf "No more matches · match %d/%d"
        (!pager_match_index + 1) (List.length !pager_matches)
    else
      Printf.sprintf "match %d/%d" (!pager_match_index + 1)
        (List.length !pager_matches)
  in
  let status, hints =
    match !pager_mode with
    | Search_edit ->
        ( fe_pad width (" " ^ dim "Find: " ^ !pager_query),
          [
            fe_pad width
              (dim
                 (" " ^ match_status
                ^ " · enter accept · ctrl+p older · ctrl+n newer"));
            fe_pad width (dim " esc cancel");
          ] )
    | Search_read ->
        ( fe_pad width
            (" " ^ dim ("Find · " ^ match_status)),
          [
            fe_pad width (dim " ctrl+p older · ctrl+n newer");
            fe_pad width (dim " esc latest · / find again");
          ] )
    | Select_mode ->
        let _, count = pager_copy_text () in
        let unit_text =
          if !pager_anchor = None then "caret"
          else if !pager_unit = Line_unit then
            Printf.sprintf "%d line%s" count
              (if count = 1 then "" else "s")
          else
            Printf.sprintf "%d char%s" count
              (if count = 1 then "" else "s")
        in
        let pending =
          (match !pager_count with
           | Some n -> dim (Printf.sprintf " · %d" n)
           | None -> "")
          ^ if !pager_yank_pending then dim " · y" else ""
        in
        ( fe_pad width
            (" "
            ^ bold
                (Printf.sprintf "Select · %s · Ln %d, Col %d" unit_text
                   (!pager_cursor + 1) (!pager_cursor_col + 1))
            ^ pending
            ^ if !pager_notice <> "" then dim (" · " ^ !pager_notice)
              else ""),
          [
            fe_pad width
              (dim
                 " hjkl/wbe move · v char · V line · count prefix · yy/Y/y+motion yank");
            fe_pad width
              (dim " o swap · n/N find · y copy · enter copy & latest · esc clear");
          ] )
    | Browse ->
        if !pager_notice <> "" then
          ( fe_pad width (" " ^ dim !pager_notice),
            [
              fe_pad width
                (dim " ↑/↓ to scroll · pgup/pgdn to page · home/end to jump");
              fe_pad width
                (dim " / find · ctrl+space select · q close");
            ] )
        else if !pager_offset > 0 then
          ( fe_pad width (" " ^ bold "end" ^ dim " latest"),
            [
              fe_pad width
                (dim " ↑/↓ to scroll · pgup/pgdn to page · home/end to jump");
              fe_pad width
                (dim " / find · ctrl+space select · q close · esc browse prompts");
            ] )
        else
          ( fe_pad width (" " ^ dim "ctrl+space select"),
            [
              fe_pad width
                (dim " ↑/↓ to scroll · pgup/pgdn to page · home/end to jump");
              fe_pad width
                (dim " / find · q close · esc browse prompts");
            ] )
  in
  [ fe_pad width header ] @ body @ [ ""; status ] @ hints



(* ---------- prompt rail (cxu ChatFloorRail semantics) ----------
   ctrl+l opens the rail over the transcript pager: Prompts
   tab lists user messages (1-based floors, compactLine labels),
   click / enter jumps the transcript to that user message
   (align start, 1.4s flash); Scheduled (n) tab lists the
   plugin scheduled-task store; Requests chip counts live
   requests (running turn + queued prompts) and opens their
   table. The rail shrinks to a grip (collapse, persisted)
   and drags VERTICALLY ONLY by its header (cxu: drag handle
   moves translateY, clamped to the container, 4px threshold,
   click suppressed after a drag, offset persisted). Active
   floor = last floor at/above the first visible transcript
   line; the list auto-follows it (centered) unless the user
   interacted within the last 1.2s. *)
type rail_tab = Rail_prompts | Rail_scheduled | Rail_requests

let rail_open = ref false
let rail_collapsed = ref false
let rail_offset = ref 0
let rail_tab = ref Rail_prompts
let rail_prefs_loaded = ref false
let rail_scroll = ref 0
let rail_sel = ref 0
let rail_flash_line = ref (-1)
let rail_flash_until = ref 0.
let rail_suppress_follow_until = ref 0.
let rail_rect = ref (0, 0, 0, 0) (* x,y,w,h, 0-based *)
let rail_row_actions : (int * string) list ref = ref []
let rail_last_live : (string * string * string) list ref = ref []
let rail_drag : (int * int * int * bool * string) option ref = ref None
let rail_body_h = ref 10
let rail_just_opened = ref false
(* start_y, start_offset, max_offset, moved, pending_action *)
let rail_sched_cache : (float * Json.t list) ref = ref (0., [])

let rail_config_dir () =
  match Sys.getenv_opt "XDG_CONFIG_HOME" with
  | Some dir when dir <> "" -> Filename.concat dir "opencode"
  | _ ->
      Filename.concat
        (Option.value (Sys.getenv_opt "HOME") ~default:".")
        ".config/opencode"

let rail_prefs_path () =
  Filename.concat (rail_config_dir ()) "codex-prompt-rail.json"

let rail_sched_path () =
  Filename.concat (rail_config_dir ()) "codex-scheduled-tasks.json"

let rail_read_file path =
  try
    let ic = open_in path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some text
  with _ -> None

let rail_load_prefs () =
  if not !rail_prefs_loaded then begin
    rail_prefs_loaded := true;
    match rail_read_file (rail_prefs_path ()) with
    | Some text -> (
        match Json.parse text with
        | Ok json ->
            rail_collapsed := fe_bool "collapsed" json;
            rail_offset := max 0 (fe_int "offset" json);
            rail_tab :=
              (match fe_string "tab" json with
               | "scheduled" -> Rail_scheduled
               | "requests" -> Rail_requests
               | _ -> Rail_prompts)
        | Error _ -> ())
    | None -> ()
  end

let rail_save_prefs () =
  let path = rail_prefs_path () in
  let rec mkdir_p dir =
    if dir = "" || dir = "." || Sys.file_exists dir then ()
    else begin
      mkdir_p (Filename.dirname dir);
      try Unix.mkdir dir 0o755 with _ -> ()
    end
  in
  mkdir_p (Filename.dirname path);
  try
    let oc = open_out path in
    output_string oc
      (Json.to_string
         (Json.Object
            [
              ("collapsed", Json.Bool !rail_collapsed);
              ("offset", Json.Number (string_of_int !rail_offset));
              ( "tab",
                Json.String
                  (match !rail_tab with
                   | Rail_prompts -> "prompts"
                   | Rail_scheduled -> "scheduled"
                   | Rail_requests -> "requests") );
            ]));
    close_out oc
  with _ -> ()

let rail_scheduled_tasks () =
  let path = rail_sched_path () in
  let mtime =
    try (Unix.stat path).Unix.st_mtime with _ -> 0.
  in
  if mtime = fst !rail_sched_cache then snd !rail_sched_cache
  else
    let tasks =
      match rail_read_file path with
      | Some text -> (
          match Json.parse text with
          | Ok (Json.Array items) -> items
          | Ok json -> (
              match Json.find "tasks" json with
              | Some (Json.Array items) -> items
              | _ -> [])
          | Error _ -> [])
      | None -> []
    in
    rail_sched_cache := (mtime, tasks);
    tasks

(* chatRows.ts compactLine: collapse whitespace, 80 cap *)
let rail_compact_label text =
  let buf = Buffer.create (String.length text) in
  let pending_space = ref false in
  String.iter
    (fun c ->
      if c = ' ' || c = '\t' || c = '\n' || c = '\r' then
        pending_space := Buffer.length buf > 0
      else begin
        if !pending_space then Buffer.add_char buf ' ';
        pending_space := false;
        Buffer.add_char buf c
      end)
    text;
  let line = Buffer.contents buf in
  if fe_width line > 80 then
    let kept = ref "" and used = ref 0 and stopped = ref false in
    List.iter
      (fun (cp, ch) ->
        if not !stopped then begin
          let w = fe_cp_width cp in
          if !used + w <= 77 then begin
            kept := !kept ^ ch;
            used := !used + w
          end
          else stopped := true
        end)
      (fe_codepoints line);
    !kept ^ "..."
  else line

(* floors: user entries in order, zipped with their rendered
   transcript lines (user cells start with the prompt glyph) *)
let rail_floors () =
  let users =
    (!older_settled @ !all_settled @ !rail_last_live)
    |> List.filter_map (fun (kind, text, _detail) ->
           if kind = "user" && String.trim text <> "" then
             Some (rail_compact_label text)
           else None)
  in
  let user_lines =
    !pager_plain
    |> List.mapi (fun i line -> (i, line))
    |> List.filter_map (fun (i, line) ->
           if
             String.length line >= 4
             && String.sub line 0 4 = "\226\128\186 "
           then Some i
           else None)
  in
  let rec zip index labels lines =
    match (labels, lines) with
    | label :: labels, line :: lines ->
        (index, label, line) :: zip (index + 1) labels lines
    | label :: labels, [] -> (index, label, -1) :: zip (index + 1) labels []
    | [], _ -> []
  in
  zip 1 users user_lines

let rail_requests json =
  let running =
    if fe_bool "running" json then
      [
        ( fe_string "provider" json,
          fe_string "model" json,
          "running",
          "main" );
      ]
    else []
  in
  let queued =
    match Json.find "pendingTexts" json with
    | Some (Json.Array items) ->
        List.map
          (fun item ->
            ( fe_string "provider" json,
              fe_string "model" json,
              "queued: " ^ rail_compact_label (fe_string "text" item),
              fe_string "delivery" item ))
          items
    | _ -> []
  in
  running @ queued

let rail_schedule_label task =
  let schedule =
    match Json.find "schedule" task with Some s -> s | None -> task
  in
  let when_ =
    match fe_string "kind" schedule with
    | "every" -> Printf.sprintf "every %ds" (fe_int "seconds" schedule)
    | "at" ->
        let ms =
          match Json.find "atMs" schedule with
          | Some (Json.Number n) -> float_of_string_opt n
          | _ -> None
        in
        (match ms with
         | Some ms ->
             let tm = Unix.localtime (ms /. 1000.) in
             Printf.sprintf "once %04d-%02d-%02d %02d:%02d"
               (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1)
               tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
         | None -> "once")
    | _ ->
        let expr = fe_string "expression" schedule in
        let tz = fe_string "timezone" schedule in
        if tz = "" then expr else expr ^ " (" ^ tz ^ ")"
  in
  let kind = if fe_string "kind" task = "patrol" then "patrol" else "task" in
  let focus =
    match Json.find "meta" task with
    | Some meta ->
        let focus = fe_string "focus" meta in
        if focus = "" then ""
        else " \194\183 " ^ fe_truncate 40 focus
    | None -> ""
  in
  let state =
    if Json.find "enabled" task = Some (Json.Bool false) then
      " \194\183 disabled"
    else ""
  in
  Printf.sprintf "%s %s \194\183 %s%s%s" kind (fe_string "name" task)
    when_ focus state

(* ANSI-aware splice: keep the left [x] cells of [line], then
   [panel] (already padded to its width), then pad to [width] *)
let rail_splice ~width ~x line panel =
  let buf = Buffer.create (String.length line) in
  let used = ref 0 and i = ref 0 in
  while !i < String.length line && !used < x do
    if line.[!i] = '\027' && !i + 1 < String.length line
       && line.[!i + 1] = '['
    then begin
      let start = !i in
      i := !i + 2;
      while
        !i < String.length line
        && not (line.[!i] >= '@' && line.[!i] <= '~')
      do
        incr i
      done;
      if !i < String.length line then incr i;
      Buffer.add_string buf (String.sub line start (!i - start))
    end
    else begin
      let rest = String.sub line !i (String.length line - !i) in
      match fe_codepoints rest with
      | (cp, ch) :: _ ->
          let w = fe_cp_width cp in
          if !used + w <= x then begin
            Buffer.add_string buf ch;
            used := !used + w
          end;
          i := !i + String.length ch
      | [] -> i := String.length line
    end
  done;
  let left = fe_pad x (Buffer.contents buf ^ "\027[0m") in
  fe_pad width (left ^ panel)

let rail_jump_to_floor (index, _label, line) =
  if line >= 0 then begin
    let total = List.length !pager_plain in
    let body = max 1 !pager_body_height in
    (* jumpToRow align start *)
    pager_offset := max 0 (total - body - line);
    rail_flash_line := line;
    rail_flash_until := Unix.gettimeofday () +. 1.4;
    rail_suppress_follow_until := Unix.gettimeofday () +. 1.2;
    rail_sel := index - 1
  end

let rail_overlay ~width ~height json lines =
  rail_load_prefs ();
  let floors = rail_floors () in
  let tasks = rail_scheduled_tasks () in
  let requests = rail_requests json in
  (* cxu auto-hide: <2 floors and no scheduled tab data; an
     explicitly opened rail stays visible so the user can see
     the counts, the panel just lists what exists *)
  let panel_w =
    if !rail_collapsed then 6 else min 36 (max 20 (width - 4))
  in
  let panel_h =
    if !rail_collapsed then 3
    else min 26 (max 6 (height * 52 / 100))
  in
  let x = max 0 (width - panel_w - 1) in
  let max_offset = max 0 (height - panel_h) in
  if !rail_offset > max_offset then rail_offset := max_offset;
  let y = !rail_offset in
  rail_rect := (x, y, panel_w, panel_h);
  let accent = accent_rgb () in
  let tab_text label selected =
    if selected then fg accent (bold label) else dim label
  in
  let actions = ref [] in
  let panel = Array.make panel_h "" in
  let border_row row =
    fe_pad panel_w (dim ("\226\148\130" ^ row))
  in
  if !rail_collapsed then begin
    panel.(0) <- border_row " \226\139\174  \226\152\176";
    panel.(1) <- border_row "";
    panel.(2) <- border_row "";
    actions := [ (y, "collapse") ]
  end
  else begin
    let header =
      " \226\139\174 \226\152\176 "
      ^ tab_text "Prompts" (!rail_tab = Rail_prompts)
      ^ "  "
      ^ tab_text
          (Printf.sprintf "\226\151\183 Scheduled (%d)"
             (List.length tasks))
          (!rail_tab = Rail_scheduled)
    in
    panel.(0) <-
      border_row
        (fe_pad (panel_w - 3) header
        ^ fg accent "\226\128\186");
    actions :=
      [
        (y, "header");
        (y + 1, "requests");
      ];
    let body_start = ref 1 in
    if requests <> [] || !rail_tab = Rail_requests then begin
      panel.(1) <-
        border_row
          ("  "
          ^ tab_text
              (Printf.sprintf "\226\150\166 Requests %d"
                 (List.length requests))
              (!rail_tab = Rail_requests));
      body_start := 2
    end;
    let body_h = max 0 (panel_h - !body_start) in
    rail_body_h := max 1 body_h;
    rail_sel :=
      max 0 (min (max 0 (List.length floors - 1)) !rail_sel);
    rail_scroll :=
      max 0
        (min
           (max 0
              ((match !rail_tab with
                | Rail_prompts -> List.length floors
                | Rail_scheduled -> List.length tasks
                | Rail_requests -> List.length requests)
               - body_h))
           !rail_scroll);
    if !rail_tab <> Rail_prompts then rail_just_opened := false;
    let rows =
      match !rail_tab with
      | Rail_prompts ->
          let total = List.length !pager_plain in
          let body = max 1 !pager_body_height in
          let first_visible = max 0 (total - body - !pager_offset) in
          let active =
            List.fold_left
              (fun acc (index, _label, line) ->
                if line >= 0 && line <= first_visible then index
                else acc)
              (match floors with (i, _, _) :: _ -> i | [] -> 0)
              floors
          in
          if !rail_just_opened && active > 0 then begin
            rail_just_opened := false;
            rail_sel := active - 1
          end;
          if
            Unix.gettimeofday () >= !rail_suppress_follow_until
            && active > 0
          then
            rail_scroll :=
              max 0
                (min
                   (max 0 (List.length floors - body_h))
                   (active - 1 - (body_h / 2)));
          floors
          |> List.filteri (fun i _ ->
                 i >= !rail_scroll && i < !rail_scroll + body_h)
          |> List.map (fun (index, label, _line) ->
                 let is_active = index = active in
                 let is_sel = index - 1 = !rail_sel in
                 let dot =
                   if is_active then fg accent "\226\151\143"
                   else dim "\226\151\139"
                 in
                 let text =
                   Printf.sprintf "%d. %s" index label
                 in
                 let text =
                   if is_active || is_sel then fg accent text
                   else dim text
                 in
                 ( " " ^ dot ^ " " ^ text,
                   "floor:" ^ string_of_int index ))
      | Rail_scheduled ->
          if tasks = [] then
            [
              ( " " ^ dim "No scheduled tasks.",
                "none" );
              ( " " ^ dim "Ask: remind me in 1 hour\226\128\166",
                "none" );
            ]
          else
            tasks
            |> List.filteri (fun i _ ->
                   i >= !rail_scroll && i < !rail_scroll + body_h)
            |> List.mapi (fun i task ->
                   let enabled =
                     Json.find "enabled" task <> Some (Json.Bool false)
                   in
                   let dot =
                     if enabled then fg accent "\226\151\143"
                     else dim "\226\151\139"
                   in
                   ( Printf.sprintf " %s %d. %s" dot
                       (!rail_scroll + i + 1)
                       (rail_schedule_label task),
                     "none" ))
      | Rail_requests ->
          if requests = [] then
            [ (" " ^ dim "No requests yet.", "none") ]
          else
            requests
            |> List.filteri (fun i _ ->
                   i >= !rail_scroll && i < !rail_scroll + body_h)
            |> List.mapi (fun i (provider, model, status, source) ->
                   ( Printf.sprintf " %d. %s \194\183 %s/%s \194\183 %s"
                       (!rail_scroll + i + 1) status provider model
                       source,
                     "none" ))
    in
    List.iteri
      (fun i (row, action) ->
        let at = !body_start + i in
        if at < panel_h then begin
          panel.(at) <- border_row row;
          actions := (y + at, action) :: !actions
        end)
      rows;
    for i = !body_start + List.length rows to panel_h - 1 do
      panel.(i) <- border_row ""
    done
  end;
  rail_row_actions := !actions;
  let now = Unix.gettimeofday () in
  let total = List.length !pager_plain in
  let body = max 1 !pager_body_height in
  let first_visible = max 0 (total - body - !pager_offset) in
  List.mapi
    (fun i line ->
      let line =
        (* flash feedback on the jumped-to user row (1.4s) *)
        if
          !rail_flash_line >= 0 && now < !rail_flash_until
          && first_visible + (i - 1) = !rail_flash_line && i >= 1
        then "\027[7m" ^ fe_pad width (fe_strip_ansi line) ^ "\027[27m"
        else line
      in
      if i >= y && i < y + panel_h then
        rail_splice ~width ~x line panel.(i - y)
      else line)
    lines

let rail_action action =
  rail_suppress_follow_until := Unix.gettimeofday () +. 1.2;
  match action with
  | "collapse" ->
      rail_collapsed := not !rail_collapsed;
      rail_save_prefs ()
  | "requests" ->
      rail_tab := Rail_requests;
      rail_scroll := 0;
      rail_save_prefs ()
  | _ when String.length action > 6 && String.sub action 0 6 = "floor:" ->
      let index =
        int_of_string_opt (String.sub action 6 (String.length action - 6))
      in
      (match index with
       | Some index ->
           List.iter
             (fun ((i, _, _) as floor) ->
               if i = index then rail_jump_to_floor floor)
             (rail_floors ())
       | None -> ())
  | _ -> ()

(* mouse for the rail; returns Some action when consumed.
   Header press starts a vertical-only drag session; a press
   that does not move executes its pending action on release
   (tab / collapse / floor / requests), a moved drag
   suppresses the click (cxu consumeClickSuppression). *)
let rail_mouse key =
  match String.split_on_char ':' key with
  | [ "mouse"; button; xs; ys; phase ] -> (
      match (int_of_string_opt button, int_of_string_opt xs,
             int_of_string_opt ys) with
      | Some button, Some mx, Some my ->
          let x, y, w, h = !rail_rect in
          let inside =
            mx - 1 >= x && mx - 1 < x + w && my - 1 >= y
            && my - 1 < y + h
          in
          if button = 0 && phase = "press" && inside then begin
            let row_action =
              Option.value (List.assoc_opt (my - 1) !rail_row_actions)
                ~default:"none"
            in
            let pending =
              if my - 1 = y && not !rail_collapsed then
                (* header zones: collapse chevron at the right,
                   Scheduled tab right of Prompts *)
                if mx - 1 >= x + w - 3 then "collapse"
                else if mx - 1 >= x + 15 then "tab:scheduled"
                else if mx - 1 >= x + 6 then "tab:prompts"
                else "header"
              else row_action
            in
            rail_drag :=
              Some
                ( my,
                  !rail_offset,
                  max 0 (!last_height - h),
                  false,
                  pending );
            Some "repaint"
          end
          else if button = 32 && phase = "press" then (
            match !rail_drag with
            | Some (start_y, start_offset, max_offset, _moved, pending) ->
                let dy = my - start_y in
                if abs dy >= 1 then begin
                  (* vertical only: x is ignored entirely *)
                  rail_offset :=
                    max 0 (min max_offset (start_offset + dy));
                  rail_drag :=
                    Some (start_y, start_offset, max_offset, true, pending)
                end;
                Some "repaint"
            | None -> None)
          else if button = 0 && phase = "release" then (
            match !rail_drag with
            | Some (_start_y, _start_offset, _max, moved, pending) ->
                rail_drag := None;
                if moved then rail_save_prefs ()
                else begin
                  match pending with
                  | "tab:prompts" ->
                      rail_tab := Rail_prompts;
                      rail_scroll := 0;
                      rail_save_prefs ()
                  | "tab:scheduled" ->
                      rail_tab := Rail_scheduled;
                      rail_scroll := 0;
                      rail_save_prefs ()
                  | action -> rail_action action
                end;
                Some "repaint"
            | None -> None)
          else if inside then Some "repaint"
          else None
      | _ -> None)
  | _ -> None


(* ---------- blockers (approval_overlay.rs /
   request_user_input) ----------
   The renderer draws question/permission blockers itself
   (serve_frontend_blockers); host keeps key handling and
   selection state in the snapshot. *)
let selection_rows ~width ~selected rows =
  List.mapi
    (fun i (label, description) ->
      let marker = if i = selected then fg (accent_rgb ()) (bold "› ") else "  " in
      let number = dim (string_of_int (i + 1) ^ ". ") in
      let text =
        if i = selected then bold label else label
      in
      let desc =
        if description = "" then "" else dim ("  " ^ description)
      in
      fe_pad width ("  " ^ marker ^ number ^ text ^ desc))
    rows

let approval_block ~width (a : fe_approval) =
  let title =
    match a.stage with
    | "reject" -> "Tell Codex what to do instead"
    | "always" -> "Allow this for the rest of the session?"
    | _ ->
        if a.action = "bash" || a.action = "shell" then
          "Would you like to run the following command?"
        else if a.action = "webfetch" || a.action = "network" then
          (match a.resources with
           | host :: _ when host <> "" ->
               Printf.sprintf
                 "Do you want to approve network access to \"%s\"?" host
           | _ -> "Would you like to allow network access?")
        else if a.action = "edit" || a.action = "write" || a.action = "patch" then
          "Would you like to make the following edits?"
        else "Would you like to allow the following action?"
  in
  let head =
    [ ""; fe_pad width ("  " ^ bold title) ]
    @ (if a.message = "" then []
       else
         fe_wrap (max 10 (width - 4)) a.message
         |> List.map (fun line -> fe_pad width ("  " ^ italic_dim line)))
    @ List.concat_map
        (fun resource ->
          if a.action = "bash" || a.action = "shell" then
            highlight_bash_script resource
            |> List.mapi (fun i spans ->
                   fe_pad width
                     ("  " ^ (if i = 0 then dim "$ " else "  ")
                      ^ render_spans spans))
          else
            fe_wrap (max 10 (width - 4)) resource
            |> List.map (fun line -> fe_pad width ("  " ^ line)))
        a.resources
    @ List.concat_map
        (fun line ->
          fe_wrap (max 10 (width - 4)) line
          |> List.map (fun l -> fe_pad width ("  " ^ dim l)))
        a.always_lines
    @ (if a.reject_message = "" then []
       else [ fe_pad width ("  " ^ a.reject_message) ])
    @ [ "" ]
  in
  let network = a.action = "webfetch" || a.action = "network" in
  let edits =
    a.action = "edit" || a.action = "write" || a.action = "patch"
  in
  let label = function
    | "Allow once" ->
        ((if network then "Yes, just this once" else "Yes, proceed"), "")
    | "Always allow" ->
        ( (if network then
             "Yes, and allow this host for this conversation"
           else if edits then "Yes, and don't ask again for these files"
           else
             "Yes, and don't ask again for this command in this session"),
          "" )
    | "Reject" -> ("No, and tell Codex what to do differently", "")
    | "Confirm" -> ("Yes, proceed", "")
    | "Cancel" -> ("Cancel", "")
    | other -> (other, "")
  in
  let rows = selection_rows ~width ~selected:a.selected (List.map label a.options) in
  let hint =
    [ fe_pad width ("  " ^ bold "enter" ^ dim " to confirm · " ^ bold "esc" ^ dim " to cancel") ]
  in
  (head @ rows @ [ "" ] @ hint,
   (List.length head + min a.selected (max 0 (List.length rows - 1)), 2))

let question_block ~width (q : fe_question) =
  let total = List.length q.fields in
  let progress =
    if q.review then "Review answers"
    else Printf.sprintf "Question %d/%d" (q.tab + 1) (max 1 total)
  in
  let head =
    [ ""; fe_pad width ("  " ^ dim progress) ]
    @ (if q.title = "" then []
       else [ fe_pad width ("  " ^ bold q.title) ])
  in
  let error_lines =
    if q.error = "" then []
    else [ fe_pad width ("  " ^ fg red q.error) ]
  in
  let hint =
    [ fe_pad width
        ("  " ^ bold "enter" ^ dim " select · " ^ bold "tab" ^ dim " next · "
         ^ bold "esc" ^ dim " cancel") ]
  in
  if q.review then
    let rows =
      List.concat_map
        (fun (f : fe_field) ->
          fe_wrap (max 10 (width - 4)) (f.label ^ ": " ^ f.answer)
          |> List.map (fun line -> fe_pad width ("  " ^ line)))
        q.fields
      @ [ fe_pad width ("  " ^ fg (accent_rgb ()) (bold "› ") ^ bold "Submit answers") ]
    in
    (head @ rows @ error_lines @ [ "" ] @ hint,
     (List.length head + List.length rows - 1, 2))
  else
    match List.nth_opt q.fields q.tab with
    | None -> (head @ error_lines @ hint, (0, 2))
    | Some field ->
        let label =
          fe_wrap (max 10 (width - 4)) field.label
          |> List.map (fun line -> fe_pad width ("  " ^ bold line))
        in
        let description =
          if field.description = "" then []
          else
            fe_wrap (max 10 (width - 4)) field.description
            |> List.map (fun line -> fe_pad width ("  " ^ dim line))
        in
        let textual =
          field.type_ = "number" || field.type_ = "integer"
          || (field.type_ = "string" && field.options = [])
          || field.type_ = "external"
        in
        let head = head @ label @ description @ [ "" ] in
        if textual then
          let shown = if q.text = "" then dim "Add notes" else q.text in
          ( head
            @ [ filled width ("› " ^ shown); "" ]
            @ error_lines @ hint,
            (List.length head, 2 + fe_width q.text) )
        else
          let options =
            List.map
              (fun (opt : fe_option) ->
                ( (if field.type_ = "multiselect" then
                     (if opt.checked then "[x] " else "[ ] ") ^ opt.label
                   else opt.label),
                  opt.description ))
              field.options
          in
          let rows = selection_rows ~width ~selected:q.selected options in
          let custom_row =
            if not field.custom then []
            else if q.editing then
              [ filled width ("› " ^ if q.text = "" then dim "Add notes" else q.text) ]
            else
              let i = List.length options in
              selection_rows ~width ~selected:q.selected
                (List.init (i + 1) (fun j ->
                     if j = i then ("None of the above", "type your own answer")
                     else ("", "")))
              |> List.filteri (fun j _ -> j = i)
          in
          ( head @ rows @ custom_row @ error_lines @ [ "" ] @ hint,
            ( List.length head
              + min q.selected (max 0 (List.length rows + List.length custom_row - 1)),
              2 ) )


(* ---------- render ---------- *)

let render json =
  let width = max 20 (fe_int "width" json) in
  let height = max 10 (fe_int "height" json) in
  last_width := width;
  last_height := height;
  (match fe_string "terminalFg" json with
   | "" -> ()
   | text -> terminal_fg := Some (parse_rgb text));
  (match fe_string "terminalBg" json with
   | "" -> ()
   | text -> terminal_bg := Some (parse_rgb text));
  if fe_bool "reset" json then begin
    started := false;
    rail_sel := 0;
    rail_scroll := 0;
    rail_flash_line := -1;
    all_settled := [];
    seen_decisions := [];
    decision_lines_all := [];
    queued_settled := []
  end;
  (* older-history chunks prepend; a session switch drops them
     (and any in-flight search over them) *)
  let session_id = fe_string "sessionID" json in
  if session_id <> "" && session_id <> !pager_last_session then begin
    if !pager_last_session <> "" then begin
      rail_sel := 0;
      rail_scroll := 0;
      rail_flash_line := -1;
      older_settled := [];
      pager_search_loading := false;
      pager_awaiting_chunk := false
    end;
    pager_last_session := session_id
  end;
  pager_has_older := fe_bool "hasOlderHistory" json;
  let older_entries = fe_entries_detail "olderEntries" json in
  if older_entries <> [] then
    older_settled := older_entries @ !older_settled;
  let settled_entries = fe_entries_detail "settled" json in
  all_settled := !all_settled @ settled_entries;
  let live = fe_entries_detail "live" json in
  rail_last_live := live;
  let running = fe_bool "running" json in
  let now =
    match Json.find "now" json with
    | Some (Json.Number n) ->
        float_of_string_opt n |> Option.value ~default:0.
    | _ -> 0.
  in
  let decision_fresh = collect_decision_lines ~width json in
  let blocker =
    match (fe_approval json, fe_question json) with
    | Some approval, _ -> Some (approval_block ~width approval)
    | None, Some question -> Some (question_block ~width question)
    | None, None -> None
  in
  if blocker <> None then begin
    shortcuts := false;
    queued_settled := !queued_settled @ decision_fresh;
    let lines, (crow, ccol) = Option.get blocker in
    let header =
      if !started then []
      else begin started := true; header_lines ~width json end
    in
    {
      settled =
        header @ entries_lines ~width ~running:false settled_entries;
      live = entries_lines ~width ~running live;
      footer = lines;
      cursor_row = crow;
      cursor_col = ccol;
    }
  end
  else if !pager_open then begin
    queued_settled := !queued_settled @ decision_fresh;
    {
      settled = [];
      live = [];
      footer =
        (let lines = pager_lines ~width ~height json live in
         if !rail_open then rail_overlay ~width ~height json lines
         else lines);
      cursor_row =
        (if !pager_mode = Search_edit then
           max 0 (height - 3)
         else 0);
      cursor_col =
        (if !pager_mode = Search_edit then
           7 + fe_width !pager_query
         else 0);
    }
  end
  else begin
    let header =
      if !started then []
      else begin
        started := true;
        header_lines ~width json
      end
    in
    let settled =
      header @ entries_lines ~width ~running:false settled_entries
      @ !queued_settled @ decision_fresh
    in
    queued_settled := [];
    let live_lines = entries_lines ~width ~running live in
    (match (running, !working_since) with
     | true, None ->
         working_since := Some now;
         header_started_at := now
     | false, _ -> working_since := None
     | _ -> ());
    update_sample ~now ~running live;
    let working =
      if running then
        let elapsed =
          match !working_since with
          | Some since -> elapsed_text (now -. since)
          | None -> "0s"
        in
        let bullet =
          if color_level = True_color then fg (accent_rgb ()) "•"
          else if int_of_float (now /. 0.6) mod 2 = 0 then "•"
          else dim "◦"
        in
        let title =
          shimmer_header ~now
            ~elapsed_since_start:(now -. !header_started_at)
            !sample_title
        in
        let line =
          if width < 24 then
            bullet ^ " " ^ dim "(" ^ bold "esc" ^ dim ": stop)"
          else if width < 44 then
            bullet ^ " " ^ title ^ " " ^ dim "(" ^ bold "esc"
            ^ dim " to stop)"
          else
            bullet ^ " " ^ title ^ " " ^ dim ("(" ^ elapsed ^ " • ")
            ^ bold "esc" ^ dim " to interrupt)"
        in
        [ fe_pad width line; "" ]
      else []
    in
    let overlay =
      if !shortcuts then
        (* shortcut_overlay.rs: Compose / Session / Transcript
           groups, list fallback; ctrl+p toggles (host owns ?
           typing), esc closes via host interrupt path *)
        let row key desc =
          fe_pad width ("  " ^ bold key ^ dim ("  " ^ desc))
        in
        let group name = fe_pad width (fg (accent_rgb ()) (bold name)) in
        [
          fe_pad width (bold "Keyboard shortcuts");
          group "Compose";
          row "enter" "submit (steer while running)";
          row "tab" "queue message while running";
          row "esc" "interrupt / edit previous message";
          row "ctrl+c" "interrupt / quit";
          row "ctrl+j" "insert newline";
          row "ctrl+u" "delete line";
          row "ctrl+w" "delete word";
          row "ctrl+a / ctrl+e" "start / end of line";
          row "up / down" "history / cursor";
          group "Session";
          row "ctrl+t" "transcript pager";
          row "ctrl+l" "prompt rail (prompts/scheduled/requests)";
          row "ctrl+p" "shortcuts (this overlay)";
          row "/model" "choose model";
          row "/permissions" "choose what Codex is allowed to do";
          row "/status" "session configuration and token usage";
          row "/opencode" "back to opencode frontend";
          group "Transcript";
          row "up/down pgup/pgdn" "scroll / page";
          row "home / end" "jump to top / latest";
          row "/" "find in transcript";
          row "ctrl+space" "select text";
          row "v / V" "character / line selection";
          row "y" "copy selection";
          row "q" "close transcript";
          fe_pad width (dim "  ctrl+p to close");
          "";
        ]
      else []
    in
    let input = fe_string "input" json in
    let shell = fe_bool "shell" json in
    let inner = max 10 (width - 3) in
    let logical =
      if input = "" then [ "" ]
      else
        String.split_on_char '\n' input
        |> List.concat_map (fun line ->
               if line = "" then [ "" ] else fe_wrap inner line)
    in
    (* real cursor: snapshot cursor is a codepoint offset;
       wrap the prefix the same way to find its row/col, and
       window the 6-row composer around the cursor row *)
    let cursor_offset = fe_int "cursor" json in
    let cursor_prefix =
      fe_codepoints input
      |> List.filteri (fun i _ -> i < cursor_offset)
      |> List.map snd |> String.concat ""
    in
    let prefix_rows =
      if cursor_prefix = "" then [ "" ]
      else
        String.split_on_char '\n' cursor_prefix
        |> List.concat_map (fun line ->
               if line = "" then [ "" ] else fe_wrap inner line)
    in
    let cursor_logical_row = List.length prefix_rows - 1 in
    let cursor_logical_col =
      match List.rev prefix_rows with
      | last :: _ -> fe_width last
      | [] -> 0
    in
    let max_rows = 6 in
    let window_start =
      let n = List.length logical in
      if n <= max_rows then 0
      else
        max 0
          (min (n - max_rows)
             (cursor_logical_row - max_rows + 1))
    in
    let shown_rows, hidden_above =
      ( List.filteri
          (fun i _ -> i >= window_start && i < window_start + max_rows)
          logical,
        window_start > 0 )
    in
    let prompt_glyph =
      if shell then fg "255;135;135" (bold "!") else bold "›"
    in
    let composer_rows =
      List.mapi
        (fun i line ->
          let prefix =
            if i = 0 && not hidden_above then prompt_glyph ^ " " else "  "
          in
          let scroll =
            if i = 0 && hidden_above then dim " ↑"
            else if
              i = List.length shown_rows - 1
              && window_start + List.length shown_rows
                 < List.length logical
            then dim " ↓"
            else ""
          in
          let body =
            if input = "" && not shell then
              dim (fe_truncate inner "Ask Codex to do anything")
            else if scroll <> "" then fe_truncate (inner - 2) line
            else line
          in
          filled width (prefix ^ body ^ scroll))
        shown_rows
    in
    let composer = filled width "" :: composer_rows @ [ filled width "" ] in
    let pending = pending_lines ~width json in
    let cursor_row =
      List.length working + List.length pending
      + List.length overlay + 1
      + max 0 (min (List.length shown_rows - 1)
                 (cursor_logical_row - window_start))
    in
    let cursor_col = 2 + cursor_logical_col in
    let left =
      (* footer.rs: queue hint only running+draft, shortcuts
         only empty composer, otherwise no left hint *)
      if fe_bool "exitArmed" json then bold "ctrl+c" ^ dim " again to quit"
      else if !shortcuts then bold "?/esc" ^ dim " close"
      else if running && input <> "" then
        bold "tab" ^ dim " to queue message"
      else if input = "" then bold "?" ^ dim " for shortcuts"
      else ""
    in
    let context =
      match context_left json with
      | Some percent -> dim (Printf.sprintf " · %d%% context left" percent)
      | None ->
          let used = fe_int "contextUsed" json in
          if used > 0 then
            dim (Printf.sprintf " · %dk used" (used / 1000))
          else dim " · 100% context left"
    in
    let right =
      let model = fe_string "model" json in
      let directory = home_relative (fe_string "directory" json) in
      let fixed =
        fe_width left + fe_width context + String.length " · " + 4
      in
      let budget = max 0 (width - fixed) in
      let model, directory =
        if fe_width model + fe_width directory <= budget then
          (model, directory)
        else if fe_width model + 4 <= budget then
          (model, fe_truncate (budget - fe_width model) directory)
        else (fe_truncate budget model, "")
      in
      fg cyan model
      ^ (if directory = "" then ""
         else dim " · " ^ fg green directory)
      ^ context
    in
    let footer_line =
      let left_w = fe_width left and right_w = fe_width right in
      let gap = max 1 (width - 4 - left_w - right_w) in
      fe_pad width ("  " ^ left ^ String.make gap ' ' ^ right ^ "  ")
    in
    {
      settled;
      live = live_lines;
      footer =
        working @ pending @ overlay @ composer @ [ footer_line ];
      cursor_row;
      cursor_col;
    }
  end

let () =
  Waterfall_actions.enter_mode "codex";
  serve_frontend_blockers ~name:"codex"
    ~on_context:(Waterfall_actions.handle_context ~mode:"codex")
    ~on_command:(Waterfall_actions.handle_command ~mode:"codex")
    ~on_tool:(Waterfall_actions.handle_tool ~mode:"codex")
    ~on_header:(Waterfall_actions.handle_header ~mode:"codex")
    ~on_cleanup:Waterfall_actions.leave_mode
    ~exit_slashes:[ "opencode"; "codex-skin"; "codex-off" ]
    ~keys:[ "ctrl+t"; "ctrl+p"; "ctrl+l" ] ~render
    ~on_key:(fun key _ ->
      let page = max 1 (!last_height - 5) in
      let close_pager () =
        rail_open := false;
        pager_open := false;
        pager_mode := Browse;
        pager_anchor := None;
        pager_count := None;
        pager_yank_pending := false;
        pager_search_loading := false;
        "unmodal"
      in
      (* ctrl+p older: step within loaded matches, then keep
         scanning unloaded older history chunk by chunk *)
      let search_older () =
        if !pager_match_index > 0 && !pager_matches <> [] then begin
          pager_jump_match (!pager_match_index - 1);
          "repaint"
        end
        else if !pager_has_older && not !pager_search_loading then begin
          pager_search_loading := true;
          pager_request_older ()
        end
        else begin
          if not !pager_has_older then pager_search_exhausted := true;
          "repaint"
        end
      in
      let search_newer () =
        if !pager_matches <> [] then
          pager_jump_match
            (min (List.length !pager_matches - 1)
               (!pager_match_index + 1));
        "repaint"
      in
      let at_top () =
        let total = List.length !pager_plain in
        !pager_offset >= max 0 (total - max 1 !pager_body_height)
      in
      (* mouse drag selection: press anchors a character mark,
         drag extends it, release keeps it for y/enter copy *)
      let mouse_key () =
        match String.split_on_char ':' key with
        | [ "mouse"; button; x; y; phase ] -> (
            match
              ( int_of_string_opt button,
                int_of_string_opt x,
                int_of_string_opt y )
            with
            | Some button, Some x, Some y ->
                let total = List.length !pager_plain in
                let body = max 1 !pager_body_height in
                let start = max 0 (total - body - !pager_offset) in
                let row = y - 2 in
                if row < 0 || row >= body || total = 0 then
                  Some "repaint"
                else
                  let line = min (total - 1) (start + row) in
                  (* display column -> codepoint column *)
                  let col =
                    let rec go i used = function
                      | [] -> i
                      | (cp, _) :: rest ->
                          if used + fe_cp_width cp > x - 1 then i
                          else go (i + 1) (used + fe_cp_width cp) rest
                    in
                    go 0 0 (pager_line_cps line)
                  in
                  let col =
                    max 0 (min (max 0 (pager_line_len line - 1)) col)
                  in
                  if button = 0 && phase = "press" then begin
                    pager_mode := Select_mode;
                    pager_cursor := line;
                    pager_cursor_col := col;
                    pager_preferred_col := col;
                    pager_anchor := Some (line, col);
                    pager_unit := Char_unit;
                    pager_count := None;
                    pager_yank_pending := false;
                    pager_dragging := true;
                    Some "repaint"
                  end
                  else if button = 32 && phase = "press"
                          && !pager_dragging
                  then begin
                    pager_cursor := line;
                    pager_cursor_col := col;
                    pager_preferred_col := col;
                    Some "repaint"
                  end
                  else if button = 0 && phase = "release" then begin
                    pager_dragging := false;
                    if !pager_anchor = Some (!pager_cursor, !pager_cursor_col)
                    then pager_anchor := None;
                    Some "repaint"
                  end
                  else Some "repaint"
            | _ -> Some "repaint")
        | _ -> None
      in
      if not !pager_open then
        match key with
        | "ctrl+t" ->
            pager_open := true;
            pager_offset := 0;
            pager_mode := Browse;
            pager_notice := "";
            "modal"
        | "ctrl+p" ->
            shortcuts := not !shortcuts;
            "repaint"
        | "ctrl+l" ->
            pager_open := true;
            rail_open := true;
            rail_just_opened := true;
            pager_mode := Browse;
            pager_notice := "";
            "modal"
        | _ -> "repaint"
      else
        match (if !rail_open then rail_mouse key else None) with
        | Some action -> action
        | None -> (
        match mouse_key () with
        | Some action -> action
        | None -> (
            match !pager_mode with
            | Search_edit -> (
                match key with
                | "esc" | "ctrl+c" ->
                    pager_mode := Browse;
                    pager_offset := !pager_saved_offset;
                    pager_search_loading := false;
                    "repaint"
                | "enter" ->
                    pager_mode := Search_read;
                    "repaint"
                | "ctrl+p" -> search_older ()
                | "ctrl+n" -> search_newer ()
                | "backspace" ->
                    let q = !pager_query in
                    if q <> "" then begin
                      let chars = fe_codepoints q in
                      pager_query :=
                        List.filteri
                          (fun i _ -> i < List.length chars - 1)
                          chars
                        |> List.map snd |> String.concat "";
                      pager_search_loading := false;
                      pager_search_exhausted := false;
                      pager_recompute_matches ();
                      if !pager_matches <> [] then
                        pager_jump_match
                          (List.length !pager_matches - 1)
                    end;
                    "repaint"
                | "up" ->
                    pager_offset := !pager_offset + 1;
                    "repaint"
                | "down" ->
                    pager_offset := max 0 (!pager_offset - 1);
                    "repaint"
                | "wheel-up" ->
                    pager_offset := !pager_offset + 3;
                    "repaint"
                | "wheel-down" ->
                    pager_offset := max 0 (!pager_offset - 3);
                    "repaint"
                | text
                  when String.length text <= 4
                       && not (String.contains text '+') ->
                    pager_query := !pager_query ^ text;
                    pager_search_loading := false;
                    pager_search_exhausted := false;
                    pager_recompute_matches ();
                    if !pager_matches <> [] then
                      pager_jump_match (List.length !pager_matches - 1);
                    "repaint"
                | _ -> "repaint")
            | Search_read -> (
                match key with
                | "esc" ->
                    pager_mode := Browse;
                    pager_offset := 0;
                    pager_search_loading := false;
                    "repaint"
                | "ctrl+p" -> search_older ()
                | "ctrl+n" -> search_newer ()
                | "/" | "f3" | "ctrl+f" ->
                    pager_begin_search ();
                    "repaint"
                | "ctrl+space" ->
                    pager_begin_select ();
                    "repaint"
                | "q" | "ctrl+t" -> close_pager ()
                | "up" | "k" ->
                    pager_offset := !pager_offset + 1;
                    "repaint"
                | "down" | "j" ->
                    pager_offset := max 0 (!pager_offset - 1);
                    "repaint"
                | "wheel-up" ->
                    pager_offset := !pager_offset + 3;
                    "repaint"
                | "wheel-down" ->
                    pager_offset := max 0 (!pager_offset - 3);
                    "repaint"
                | _ -> "repaint")
            | Select_mode -> (
                let total = List.length !pager_plain in
                (* vim count prefix: digits accumulate, 0 alone
                   is line-start *)
                let digit =
                  if String.length key = 1 && key.[0] >= '0'
                     && key.[0] <= '9'
                  then Some (Char.code key.[0] - 48)
                  else None
                in
                match digit with
                | Some d when d > 0 || !pager_count <> None ->
                    pager_count :=
                      Some
                        (min 9999
                           ((Option.value !pager_count ~default:0 * 10)
                            + d));
                    "repaint"
                | _ ->
                    let count =
                      Option.value !pager_count ~default:1
                    in
                    let had_count = !pager_count <> None in
                    pager_count := None;
                    let yank = !pager_yank_pending in
                    pager_yank_pending := false;
                    (* run a motion; with a pending yank operator
                       the motion range is copied instead *)
                    let motion ~linewise ?(exclusive = false) run =
                      if not yank then begin
                        run ();
                        "repaint"
                      end
                      else begin
                        let start_line, start_col =
                          (!pager_cursor, !pager_cursor_col)
                        in
                        run ();
                        (* vim charwise yank motions h/l/w/b/0 are
                           exclusive: the far endpoint char is not
                           yanked (yw = word + trailing space) *)
                        if
                          exclusive && not linewise
                          && (!pager_cursor, !pager_cursor_col)
                             <> (start_line, start_col)
                        then
                          ignore
                            (pager_step_pos
                               (if
                                  (!pager_cursor, !pager_cursor_col)
                                  > (start_line, start_col)
                                then -1
                                else 1));
                        pager_anchor := Some (start_line, start_col);
                        pager_unit :=
                          if linewise then Line_unit else Char_unit;
                        let text, copied = pager_copy_text () in
                        pager_notice := pager_copy_notice copied;
                        pager_anchor := None;
                        (* yank leaves the caret at the region
                           start for backward motions *)
                        if
                          (!pager_cursor, !pager_cursor_col)
                          < (start_line, start_col)
                        then begin
                          pager_cursor := start_line;
                          pager_cursor_col := start_col
                        end;
                        "copy:" ^ text
                      end
                    in
                    let copy_current () =
                      let text, copied = pager_copy_text () in
                      pager_notice := pager_copy_notice copied;
                      pager_anchor := None;
                      "copy:" ^ text
                    in
                    let toggle_mark unit =
                      (match !pager_anchor with
                       | Some _ when !pager_unit = unit ->
                           pager_anchor := None
                       | Some _ -> pager_unit := unit
                       | None ->
                           pager_anchor :=
                             Some (!pager_cursor, !pager_cursor_col);
                           pager_unit := unit);
                      "repaint"
                    in
                    (match key with
                     | "esc" ->
                         if yank || had_count then "repaint"
                         else if !pager_anchor <> None then begin
                           pager_anchor := None;
                           "repaint"
                         end
                         else begin
                           pager_mode := Browse;
                           "repaint"
                         end
                     | "q" | "ctrl+t" -> close_pager ()
                     | "y" ->
                         if yank then begin
                           (* yy: count whole lines *)
                           pager_anchor :=
                             Some (!pager_cursor, !pager_cursor_col);
                           pager_unit := Line_unit;
                           pager_cursor :=
                             min (max 0 (total - 1))
                               (!pager_cursor + count - 1);
                           copy_current ()
                         end
                         else if !pager_anchor <> None then
                           copy_current ()
                         else begin
                           pager_yank_pending := true;
                           pager_count :=
                             if had_count then Some count else None;
                           "repaint"
                         end
                     | "Y" ->
                         pager_anchor :=
                           Some (!pager_cursor, !pager_cursor_col);
                         pager_unit := Line_unit;
                         pager_cursor :=
                           min (max 0 (total - 1))
                             (!pager_cursor + count - 1);
                         copy_current ()
                     | "ctrl+c" -> copy_current ()
                     | "enter" ->
                         let action = copy_current () in
                         pager_mode := Browse;
                         pager_offset := 0;
                         action
                     | "v" | " " -> toggle_mark Char_unit
                     | "V" -> toggle_mark Line_unit
                     | "o" ->
                         (match !pager_anchor with
                          | Some (line, col) ->
                              pager_anchor :=
                                Some (!pager_cursor, !pager_cursor_col);
                              pager_cursor := line;
                              pager_cursor_col := col;
                              pager_preferred_col := col;
                              pager_ensure_cursor_visible ()
                          | None -> ());
                         "repaint"
                     | "/" | "f3" | "ctrl+f" ->
                         pager_begin_search ();
                         "repaint"
                     | "n" | "N" when !pager_query <> "" ->
                         pager_recompute_matches ();
                         let older = key = "n" in
                         let target =
                           if older then
                             List.rev !pager_matches
                             |> List.find_opt (fun line ->
                                    line < !pager_cursor)
                           else
                             List.find_opt
                               (fun line -> line > !pager_cursor)
                               !pager_matches
                         in
                         (match target with
                          | Some line ->
                              pager_cursor := line;
                              pager_cursor_col :=
                                (match
                                   List.nth_opt !pager_plain line
                                 with
                                 | Some text ->
                                     Option.value
                                       (find_ci_from text !pager_query)
                                       ~default:0
                                     |> fun byte ->
                                     List.length
                                       (fe_codepoints
                                          (String.sub text 0 byte))
                                 | None -> 0);
                              pager_preferred_col := !pager_cursor_col;
                              pager_ensure_cursor_visible ()
                          | None ->
                              if older && !pager_has_older then
                                pager_notice :=
                                  "older matches in unloaded history (ctrl+p in find)");
                         "repaint"
                     | "up" | "k" ->
                         if !pager_cursor = 0 && !pager_has_older
                            && not yank
                         then pager_request_older ()
                         else
                           motion ~linewise:true (fun () ->
                               pager_move_rows (-count))
                     | "down" | "j" ->
                         motion ~linewise:true (fun () ->
                             pager_move_rows count)
                     | "left" | "h" ->
                         motion ~linewise:false ~exclusive:true (fun () ->
                             pager_move_chars (-count))
                     | "right" | "l" ->
                         motion ~linewise:false ~exclusive:true (fun () ->
                             pager_move_chars count)
                     | "shift+up" | "shift+down" | "shift+left"
                     | "shift+right" ->
                         if !pager_anchor = None then begin
                           pager_anchor :=
                             Some (!pager_cursor, !pager_cursor_col);
                           pager_unit := Char_unit
                         end;
                         (match key with
                          | "shift+up" -> pager_move_rows (-count)
                          | "shift+down" -> pager_move_rows count
                          | "shift+left" -> pager_move_chars (-count)
                          | _ -> pager_move_chars count);
                         "repaint"
                     | "w" ->
                         motion ~linewise:false ~exclusive:true (fun () ->
                             pager_word_forward count)
                     | "b" ->
                         motion ~linewise:false ~exclusive:true (fun () ->
                             pager_word_backward count)
                     | "e" ->
                         motion ~linewise:false (fun () ->
                             pager_word_end count)
                     | "0" | "home" ->
                         motion ~linewise:false (fun () ->
                             pager_cursor_col := 0;
                             pager_preferred_col := 0)
                     | "^" ->
                         motion ~linewise:false (fun () ->
                             pager_cursor_col :=
                               pager_first_nonblank !pager_cursor;
                             pager_preferred_col := !pager_cursor_col)
                     | "$" | "end" ->
                         motion ~linewise:false (fun () ->
                             pager_cursor_col :=
                               max 0
                                 (pager_line_len
                                    (min (total - 1)
                                       (!pager_cursor + count - 1))
                                  - 1);
                             pager_cursor :=
                               min (max 0 (total - 1))
                                 (!pager_cursor + count - 1);
                             pager_preferred_col := !pager_cursor_col;
                             pager_ensure_cursor_visible ())
                     | "pageup" | "ctrl+u" ->
                         motion ~linewise:true (fun () ->
                             pager_move_rows (-(page * count)))
                     | "pagedown" | "ctrl+d" ->
                         motion ~linewise:true (fun () ->
                             pager_move_rows (page * count))
                     | "g" ->
                         if !pager_cursor = 0 && !pager_has_older
                            && not yank && not had_count
                         then pager_request_older ()
                         else
                           motion ~linewise:true (fun () ->
                               pager_cursor :=
                                 if had_count then
                                   min (max 0 (total - 1)) (count - 1)
                                 else 0;
                               pager_cursor_col :=
                                 pager_first_nonblank !pager_cursor;
                               pager_preferred_col := !pager_cursor_col;
                               pager_ensure_cursor_visible ())
                     | "G" ->
                         motion ~linewise:true (fun () ->
                             pager_cursor :=
                               if had_count then
                                 min (max 0 (total - 1)) (count - 1)
                               else max 0 (total - 1);
                             pager_cursor_col :=
                               pager_first_nonblank !pager_cursor;
                             pager_preferred_col := !pager_cursor_col;
                             pager_ensure_cursor_visible ())
                     | "wheel-up" ->
                         pager_offset := !pager_offset + 3;
                         "repaint"
                     | "wheel-down" ->
                         pager_offset := max 0 (!pager_offset - 3);
                         "repaint"
                     | _ -> "repaint"))
            | Browse -> (
                match key with
                | "ctrl+l" ->
                    rail_open := not !rail_open;
                    if !rail_open then rail_just_opened := true;
                    "repaint"
                | "esc" when !rail_open ->
                    rail_open := false;
                    "repaint"
                | "tab" when !rail_open ->
                    rail_tab :=
                      (match !rail_tab with
                       | Rail_prompts -> Rail_scheduled
                       | Rail_scheduled -> Rail_requests
                       | Rail_requests -> Rail_prompts);
                    rail_scroll := 0;
                    rail_save_prefs ();
                    "repaint"
                | "c" when !rail_open ->
                    rail_collapsed := not !rail_collapsed;
                    rail_save_prefs ();
                    "repaint"
                | ("j" | "down") when !rail_open && !rail_tab = Rail_prompts ->
                    rail_sel :=
                      min
                        (max 0 (List.length (rail_floors ()) - 1))
                        (!rail_sel + 1);
                    rail_suppress_follow_until :=
                      Unix.gettimeofday () +. 1.2;
                    if !rail_sel >= !rail_scroll + !rail_body_h then
                      rail_scroll := !rail_sel - !rail_body_h + 1;
                    "repaint"
                | ("k" | "up") when !rail_open && !rail_tab = Rail_prompts ->
                    rail_sel := max 0 (!rail_sel - 1);
                    rail_suppress_follow_until :=
                      Unix.gettimeofday () +. 1.2;
                    if !rail_sel < !rail_scroll then
                      rail_scroll := !rail_sel;
                    "repaint"
                | ("j" | "down") when !rail_open ->
                    (* scheduled/requests: scroll the list itself *)
                    rail_scroll := !rail_scroll + 1;
                    rail_suppress_follow_until :=
                      Unix.gettimeofday () +. 1.2;
                    "repaint"
                | ("k" | "up") when !rail_open ->
                    rail_scroll := max 0 (!rail_scroll - 1);
                    rail_suppress_follow_until :=
                      Unix.gettimeofday () +. 1.2;
                    "repaint"
                | "enter" when !rail_open && !rail_tab = Rail_prompts ->
                    (match List.nth_opt (rail_floors ()) !rail_sel with
                     | Some floor -> rail_jump_to_floor floor
                     | None -> ());
                    "repaint"
                | "ctrl+t" | "q" | "ctrl+c" | "esc" -> close_pager ()
                | "/" | "f3" | "ctrl+f" ->
                    pager_begin_search ();
                    "repaint"
                | "ctrl+space" ->
                    pager_begin_select ();
                    "repaint"
                | "up" | "k" ->
                    if at_top () && !pager_has_older then
                      pager_request_older ()
                    else begin
                      pager_offset := !pager_offset + 1;
                      "repaint"
                    end
                | "down" | "j" ->
                    pager_offset := max 0 (!pager_offset - 1);
                    "repaint"
                | "pageup" ->
                    if at_top () && !pager_has_older then
                      pager_request_older ()
                    else begin
                      pager_offset := !pager_offset + page;
                      "repaint"
                    end
                | "pagedown" | " " ->
                    pager_offset := max 0 (!pager_offset - page);
                    "repaint"
                | "ctrl+u" ->
                    pager_offset := !pager_offset + ((page + 1) / 2);
                    "repaint"
                | "ctrl+d" ->
                    pager_offset :=
                      max 0 (!pager_offset - ((page + 1) / 2));
                    "repaint"
                | "home" | "g" ->
                    pager_offset := 1_000_000;
                    if !pager_has_older then pager_request_older ()
                    else "repaint"
                | "end" | "G" ->
                    pager_offset := 0;
                    "repaint"
                | "wheel-up"
                  when !rail_open && !rail_tab <> Rail_prompts ->
                    rail_scroll := max 0 (!rail_scroll - 3);
                    rail_suppress_follow_until :=
                      Unix.gettimeofday () +. 1.2;
                    "repaint"
                | "wheel-down"
                  when !rail_open && !rail_tab <> Rail_prompts ->
                    rail_scroll := !rail_scroll + 3;
                    rail_suppress_follow_until :=
                      Unix.gettimeofday () +. 1.2;
                    "repaint"
                | "wheel-up" ->
                    if at_top () && !pager_has_older then
                      pager_request_older ()
                    else begin
                      pager_offset := !pager_offset + 3;
                      "repaint"
                    end
                | "wheel-down" ->
                    pager_offset := max 0 (!pager_offset - 3);
                    "repaint"
                | _ -> "repaint"))))
    ()
