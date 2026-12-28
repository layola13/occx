(* Precision corners, round 19: terminal_hyperlinks
   paragraph/source submodule depth (round 18
   remainder), daybreak program selection, inline
   visualization directive/viewer.  Upstream:
   terminal_hyperlinks/{paragraph,source}.rs,
   daybreak.rs, inline_visualization.rs,
   inline_visualization/viewer.rs at 52baeae.
   Transcription only (hard rule until 2026-12-24
   07:36 CST).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): tui_notty paint/OSC8 cells, mini/
   mini_live scrollback + frame owner, tui_input
   selection over logical lines, tui_dialog picker
   (model/daybreak surfaces), permission.ml hybrid
   Once/Always/Reject shape for viewer/file trust
   prompts, tui_util width/grapheme.  ococ has no
   hyperlink paragraph/source projection, Daybreak
   programs, or inline-vis directives; new-written
   codex surface.  0 lines moved.

   Registered approximations: ratatui Style/Modifier
   are opaque string tags; unicode-bidi levels are
   int list; Url is string; UUIDv7 timestamp decode
   injected; pulldown code-block ranges injected. *)

(* ---- terminal_hyperlinks/source.rs ---- *)

type line_wrap_policy =
  | Wrap_word (* default *)
  | Wrap_url_aware
    (* keep fitting URL tokens intact, split oversized *)
  | Wrap_hard

(* LogicalLineSource: logical text and margins retained
   when display wrapping removes whitespace or adds a
   gutter.  Wrapped fragments share text; prefix_bytes
   counts synthetic display bytes before the fragment,
   so selection never infers whether a gutter belongs
   to the source. *)
type logical_line_source = {
  text : string;
  message : bool;
  markdown_reply : bool;
  bidi_levels : int list option;
  has_copy : bool;
  labelled_body : (int * logical_line_source) option;
  copy_as_prose : bool;
  styles : ((int * int) * string) list;
  span_modifiers : string list;
  line_style : string;
  span_style : string;
  range : int * int;
  prefix_bytes : int;
  wrap_policy : line_wrap_policy;
  continuation_indent : string;
  right_reserve : int;
}

let logical_source_new text =
  let stop = String.length text in
  { text;
    message = false;
    markdown_reply = false;
    bidi_levels = None;
    has_copy = false;
    labelled_body = None;
    copy_as_prose = false;
    styles = [ ((0, stop), "default") ];
    span_modifiers = [];
    line_style = "default";
    span_style = "default";
    range = (0, stop);
    prefix_bytes = 0;
    wrap_policy = Wrap_word;
    continuation_indent = "";
    right_reserve = 0 }

(* from_line: text = concat span contents; styles at
   cumulative byte offsets; span_modifiers = union of
   span add_modifier; line_style from the Line. *)
let logical_source_from_spans line_style spans =
  let text =
    String.concat "" (List.map (fun (c, _, _) -> c) spans)
  in
  let _, styles, modifiers =
    List.fold_left
      (fun (offset, styles, mods) (content, style, add) ->
        let start = offset in
        let offset = offset + String.length content in
        ( offset,
          styles @ [ ((start, offset), style) ],
          mods @ add ))
      (0, [], []) spans
  in
  { (logical_source_new text) with
    line_style;
    styles;
    span_modifiers = List.sort_uniq compare modifiers }

(* styled_range(range): intersect each style range,
   keep non-empty, patch line_style <- span style <-
   span_style (order copied 1:1). *)
let logical_styled_range src (r0, r1) =
  List.filter_map
    (fun ((s0, s1), style) ->
      let start = max s0 r0 in
      let stop = min s1 r1 in
      if start < stop then
        Some
          ( String.sub src.text start (stop - start),
            src.line_style ^ "|" ^ style ^ "|"
            ^ src.span_style )
      else None)
    src.styles

(* wrapped(displayed, prefix_bytes): clamp displayed
   into [prefix_bytes, prefix_bytes + range.len];
   range shifts by the clamped offset; new
   prefix_bytes grows by the part of displayed that
   fell before the source, capped at displayed.len. *)
let logical_wrapped src (d0, d1) prefix_bytes =
  let source_start = src.prefix_bytes in
  let source_end =
    source_start + (snd src.range - fst src.range)
  in
  let clamp v = max source_start (min source_end v) in
  let start = clamp d0 in
  let stop = clamp d1 in
  { src with
    range =
      ( fst src.range + start - source_start,
        fst src.range + stop - source_start );
    prefix_bytes =
      prefix_bytes
      + min (max 0 (start - d0)) (d1 - d0) }

(* ---- terminal_hyperlinks/paragraph.rs ---- *)

let max_hyperlink_destination_bytes = 8192

type hyperlink_span = {
  columns : int * int;
  destination : string option;
    (* terminal_destination() verdict, precision_hyperlink_diff *)
}

type hyperlink_line = {
  visible : string;
  hyperlinks : hyperlink_span list;
}

(* HyperlinkText: owns word-wrapped paragraph whose web
   destinations survive clipping/wrapping; render =
   HyperlinkParagraph default style; desired_height =
   line_count(width).  annotate_web_urls injected. *)
type hyperlink_text = { text_lines : hyperlink_line list }

let hyperlink_text_new ~annotate lines =
  { text_lines = annotate lines }

(* HyperlinkParagraph: Wrap { trim: false }, vertical
   scroll applies to text and links alike
   (mark_buffer_hyperlinks with scroll_rows). *)
type hyperlink_paragraph = {
  para_lines : hyperlink_line list;
  para_style : string;
  scroll_rows : int;
  trim : bool;
}

let hyperlink_paragraph_new lines style =
  { para_lines = lines;
    para_style = style;
    scroll_rows = 0;
    trim = false }

let hyperlink_paragraph_scroll p rows =
  { p with scroll_rows = rows }

(* HyperlinkRows: pre-wrapped rows; render clips to
   viewport height, one row each; desired_height =
   0 at width 0 else min(len, u16::MAX). *)
let hyperlink_rows_desired_height width count =
  if width = 0 then 0 else min count 65535

let hyperlink_rows_render_count area_height count =
  min area_height count

(* mark_cells: empty area no-op; per link with a
   terminal destination, clamp columns to area width,
   mark Rect(x+start, y, end-start saturating, 1). *)
let mark_cells_plan area_x area_y area_width line =
  if area_width <= 0 then []
  else
    List.filter_map
      (fun link ->
        match link.destination with
        | None -> None
        | Some dest ->
            let start = min (fst link.columns) area_width in
            let stop = min (snd link.columns) area_width in
            Some
              ( area_x + start,
                area_y,
                max 0 (stop - start),
                dest ))
      line.hyperlinks

(* mark_hyperlink_cells: destination over the byte cap
   is dropped; walk cells, Skip cells advance 1
   unmarked; width = cell_width or 1; symbol becomes
   ESC ]8;;dest BEL symbol ESC ]8;; BEL with
   ForcedWidth(width) diff option. *)
type buffer_cell = {
  symbol : string;
  cell_width : int;
  skip : bool;
}

let osc8_wrap destination symbol =
  "\027]8;;" ^ destination ^ "\007" ^ symbol
  ^ "\027]8;;\007"

let mark_hyperlink_cells destination cells =
  if String.length destination > max_hyperlink_destination_bytes
  then cells
  else
    List.map
      (fun cell ->
        if cell.skip then cell
        else
          { cell with
            symbol = osc8_wrap destination cell.symbol })
      cells

let forced_width cell = max 1 cell.cell_width

(* render_fitted: Paragraph over borrowed line, then
   mark_cells; fitted left-aligned row using terminal
   cell widths of graphemes. *)
let render_fitted_plan area line =
  let x, y, w, _h = area in
  mark_cells_plan x y w line

(* ---- daybreak.rs ---- *)

(* Account-scoped Daybreak eligibility and per-turn
   program selection.  Pending or failed discovery
   never implies access. *)
type cyber_program =
  | Program_standard
  | Program_daybreak_blue
  | Program_daybreak_red

type access_programs = { cyber : cyber_program list }

let programs_requires_daybreak p =
  p.cyber <> []
  && not (List.mem Program_standard p.cyber)

let programs_daybreak p =
  List.find_opt
    (function
      | Program_daybreak_blue | Program_daybreak_red -> true
      | Program_standard -> false)
    p.cyber

let programs_standard p =
  if List.mem Program_standard p.cyber then
    Some Program_standard
  else None

type model_preset = {
  model : string;
  show_in_picker : bool;
  is_default : bool;
  model_specialty : string option;
  available_access_programs : access_programs option;
}

let model_specialty_cyber = "cyber"
let luna_reserve_model = "gpt-reserve"

let find_model models model =
  List.find_opt (fun e -> e.model = model) models

let model_programs models model =
  match find_model models model with
  | Some e -> e.available_access_programs
  | None -> None

(* program_for_turn: ineligible account + enabled=true
   is an error, else None; missing/empty program list
   preserves server automatic treatment (None);
   enabled defaults to requires_daybreak. *)
let daybreak_program_for_turn models model eligible enabled =
  if not eligible then
    if enabled = Some true then
      Error
        "Daybreak requires the OpenAI provider with \
         either ChatGPT sign-in or an API key with \
         Daybreak support enabled. Turn it off to \
         continue."
    else Ok None
  else
    match model_programs models model with
    | Some programs when programs.cyber <> [] ->
        let want_daybreak =
          match enabled with
          | Some v -> v
          | None -> programs_requires_daybreak programs
        in
        if want_daybreak then
          match programs_daybreak programs with
          | Some p -> Ok (Some p)
          | None ->
              Error
                ("Daybreak support for model " ^ model
               ^ " could not be confirmed by the \
                  connected server. Use /daybreak to \
                  turn it off, or choose a compatible \
                  model and server.")
        else (
          match programs_standard programs with
          | Some p -> Ok (Some p)
          | None ->
              Error
                (model
               ^ " requires Daybreak. Choose a model \
                  with Standard access."))
    | _ -> Ok None

(* side_chat_program_for_turn: side chats always use
   Standard; a Daybreak-only model is an error rather
   than omitting the program (server would choose). *)
let daybreak_side_chat_program models model eligible =
  match model_programs models model with
  | Some programs when programs_requires_daybreak programs ->
      Error
        (model
       ^ " requires Daybreak. Side chats need a model \
          with Standard access.")
  | _ ->
      daybreak_program_for_turn models model eligible
        (Some false)

type daybreak_notice =
  | Notice_apply
  | Notice_astra
  | Notice_disabled
  | Notice_enabled
  | Notice_switch_model of string

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* notice_for_setting: when current model has Standard
   but no Daybreak, prefer visible Blue default then
   picker order (min_by_key !is_default, stable);
   exclusions copied 1:1; Astra models get their own
   notice when disabling and no switch; else Enabled /
   Disabled (daybreak exists) / Apply. *)
let daybreak_notice_for_setting models model enabled
    can_switch_model =
  let programs = model_programs models model in
  let standard_only =
    match programs with
    | Some p ->
        programs_standard p <> None
        && programs_daybreak p = None
    | None -> false
  in
  if standard_only then begin
    let candidates =
      List.filter
        (fun c ->
          c.show_in_picker
          && c.model_specialty <> Some model_specialty_cyber
          && not
               (List.mem c.model
                  [ "auto";
                    "gpt-daybreak-blue-latest";
                    "gpt-daybreak-red-latest";
                    luna_reserve_model ])
          && not (starts_with c.model "codex-auto-")
          &&
          match c.available_access_programs with
          | Some p ->
              programs_daybreak p
              = Some Program_daybreak_blue
          | None -> false)
        models
    in
    let target =
      match
        List.find_opt (fun c -> c.is_default) candidates
      with
      | Some _ as t -> t
      | None -> (
          match candidates with
          | first :: _ -> Some first
          | [] -> None)
    in
    match (can_switch_model, target) with
    | true, Some t -> Notice_switch_model t.model
    | _ ->
        if
          (not enabled)
          && List.mem model [ "gpt-6-astra"; "gpt-6-astra-wm" ]
        then Notice_astra
        else if enabled then Notice_enabled
        else if
          match programs with
          | Some p -> programs_daybreak p <> None
          | None -> false
        then Notice_disabled
        else Notice_apply
  end
  else if enabled then Notice_enabled
  else if
    match programs with
    | Some p -> programs_daybreak p <> None
    | None -> false
  then Notice_disabled
  else Notice_apply

let daybreak_available models =
  List.exists
    (fun m ->
      match m.available_access_programs with
      | Some p -> programs_daybreak p <> None
      | None -> false)
    models

(* availability: missing/empty program lists do not
   establish lack of access -> None unless every model
   reports a non-empty list (then Some false). *)
let daybreak_availability models =
  if daybreak_available models then Some true
  else if models = [] then None
  else if
    List.for_all
      (fun m ->
        match m.available_access_programs with
        | Some p -> p.cyber <> []
        | None -> false)
      models
  then Some false
  else None

(* ---- inline_visualization.rs ---- *)

(* Terminal fallback for assistant-authored inline
   visualization directives.  Constants copied 1:1;
   private-use markers are UTF-8 bytes for U+E200,
   U+E202, U+E201. *)
let directive_prefix = "::codex-inline-vis{"
let content_reference_prefix =
  "\238\128\128visualize\238\128\130"
let content_reference_suffix = "\238\128\129"
let max_fragment_bytes = 2 * 1024 * 1024
let link_placeholder_prefix =
  "https://codex.invalid/inline-visualization/"
let visualization_unavailable =
  "_Visualization unavailable on this device._"

let contains_substring s needle =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = needle then true
    else go (i + 1)
  in
  m = 0 || go 0

let contains_inline_visualization markdown =
  contains_substring markdown directive_prefix
  || contains_substring markdown content_reference_prefix

let trim_ws s =
  let n = String.length s in
  let a = ref 0 and b = ref n in
  let ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  while !a < !b && ws s.[!a] do incr a done;
  while !b > !a && ws s.[!b - 1] do decr b done;
  String.sub s !a (!b - !a)

let strip_prefix s prefix =
  if starts_with s prefix then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let strip_suffix s suffix =
  let n = String.length s and m = String.length suffix in
  if n >= m && String.sub s (n - m) m = suffix then
    Some (String.sub s 0 (n - m))
  else None

(* parse_directive_file: ::codex-inline-vis{file="x"}
   (non-empty, no embedded quote) or content-reference
   JSON payload with absolute "path".  JSON decode
   injected as [json_path]. *)
let parse_directive_file ~json_path directive =
  match strip_prefix directive directive_prefix with
  | Some attributes -> (
      match strip_suffix attributes "}" with
      | None -> None
      | Some attributes -> (
          let attributes = trim_ws attributes in
          match strip_prefix attributes "file=\"" with
          | None -> None
          | Some rest -> (
              match strip_suffix rest "\"" with
              | None -> None
              | Some value ->
                  if
                    value <> ""
                    && not (contains_substring value "\"")
                  then Some value
                  else None)))
  | None -> (
      match strip_prefix directive content_reference_prefix with
      | None -> None
      | Some rest -> (
          match strip_suffix rest content_reference_suffix with
          | None -> None
          | Some payload -> (
              match json_path payload with
              | Some path when starts_with path "/" ->
                  Some path
              | _ -> None)))

(* relative_thread_dir: UUIDv7 timestamp -> %Y/%m/%d/
   <thread-id>; timestamp decode + date format
   injected.  is_visualization_thread_dir: exactly
   four Normal components, last parses as UUID. *)
let is_visualization_thread_dir ~uuid_ok components =
  match components with
  | [ _; _; _; thread_id ] -> uuid_ok thread_id
  | _ -> false

type inline_vis_context = {
  visualizations_dir : string;
  thread_dir : string;
  viewer_dir : string;
}

(* resolve() gates, in order: full-disk write access
   -> None; writable roots resolve failure -> None;
   viewer cache (codex_home/visualization-viewers or
   viewer_dir grandparent) writable by policy or
   under/over a writable root -> None.  Exactly one
   granted visualization thread dir wins, else the
   default dated dir. *)
type resolve_verdict =
  | Resolve_none_full_disk
  | Resolve_none_roots
  | Resolve_none_viewer_writable
  | Resolve_context

let inline_vis_resolve_verdict ~full_disk_write
    ~roots_ok ~viewer_cache_writable =
  if full_disk_write then Resolve_none_full_disk
  else if not roots_ok then Resolve_none_roots
  else if viewer_cache_writable then
    Resolve_none_viewer_writable
  else Resolve_context

let choose_thread_dir granted default_dir =
  match granted with
  | [ only ] -> only
  | _ -> default_dir

(* link_for gates: relative path (absolute must strip
   thread_dir prefix), extension exactly "html",
   single Normal component, canonical thread dir under
   canonical visualizations dir, canonical fragment
   under thread dir; then materialize + file URL. *)
let link_file_gate ~extension ~components =
  extension = Some "html" && components = 1

(* needs_viewer: any question, or a non-code line whose
   trim parses as a directive.  Question titles/bodies
   render separately, fences cannot span them.
   lines_with_code_blocks: pulldown CodeBlock ranges;
   unclosed block runs to EOF; a line is code when a
   block starts before the line ends. *)
let needs_viewer ~has_questions lines =
  has_questions
  || List.exists
       (fun (line, is_code) ->
         (not is_code)
         &&
         match
           parse_directive_file
             ~json_path:(fun _ -> None)
             (trim_ws line)
         with
         | Some _ -> true
         | None -> false)
       lines

let code_block_ranges events markdown_len =
  let ranges = ref [] in
  let start = ref None in
  List.iter
    (function
      | `Start_code_block at -> start := Some at
      | `End_code_block at -> (
          match !start with
          | Some s ->
              ranges := (s, at) :: !ranges;
              start := None
          | None -> ()))
    events;
  (match !start with
   | Some s -> ranges := (s, markdown_len) :: !ranges
   | None -> ());
  List.rev !ranges

(* escape_markdown_label: backslash before every ASCII
   punctuation char. *)
let escape_markdown_label label =
  let buf = Buffer.create (String.length label) in
  String.iter
    (fun c ->
      let code = Char.code c in
      let punct =
        (code >= 0x21 && code <= 0x2f)
        || (code >= 0x3a && code <= 0x40)
        || (code >= 0x5b && code <= 0x5e)
        || code = 0x60
        || (code >= 0x7b && code <= 0x7e)
      in
      if punct then Buffer.add_char buf '\\';
      Buffer.add_char buf c)
    label;
  Buffer.contents buf

let file_stem file =
  let base =
    match String.rindex_opt file '/' with
    | Some i ->
        String.sub file (i + 1)
          (String.length file - i - 1)
    | None -> file
  in
  match String.rindex_opt base '.' with
  | Some i when i > 0 -> String.sub base 0 i
  | _ -> base

(* visualization_link_labels: stem or "generated";
   markdown label escaped, display label raw. *)
let visualization_link_labels file =
  let name =
    let stem = file_stem file in
    if stem = "" then "generated" else stem
  in
  ( "Open " ^ escape_markdown_label name
    ^ " visualization in the browser",
    "Open " ^ name ^ " visualization in the browser" )

(* link_placeholder: 24 random bytes, base64url no pad
   (32 chars); randomness/encoding injected. *)
let link_placeholder token = link_placeholder_prefix ^ token
let placeholder_token_bytes = 24
let placeholder_token_chars = 32

type trusted_file_link = {
  destination : string;
  markdown_label : string;
  display_label : string;
  markdown_destination_label : string;
}

(* rewrite_inline_visualizations: no marker -> borrowed
   unchanged; per line (code lines untouched, newline
   preserved): directive with resolvable link ->
   "{label}  \n[{escaped dest}]({placeholder})" and a
   trusted-link entry; directive unresolvable, or
   malformed content-reference/directive closers ->
   unavailable line; other marker lines that fail
   parse and lack closers are dropped (empty). *)
let rewrite_line ~json_path ~link_for ~placeholder
    (line, is_code) =
  let trimmed = trim_ws line in
  if
    is_code
    || (not (starts_with trimmed directive_prefix)
       && not (starts_with trimmed content_reference_prefix))
  then (line, None)
  else
    match parse_directive_file ~json_path trimmed with
    | Some file -> (
        match link_for file with
        | Some destination ->
            let ph = placeholder () in
            let markdown_label, display_label =
              visualization_link_labels file
            in
            let markdown_destination_label =
              escape_markdown_label destination
            in
            ( markdown_label ^ "  \n["
              ^ markdown_destination_label ^ "](" ^ ph
              ^ ")",
              Some
                ( ph,
                  { destination;
                    markdown_label;
                    display_label;
                    markdown_destination_label } ) )
        | None -> (visualization_unavailable, None))
    | None ->
        if
          strip_suffix trimmed content_reference_suffix
          <> None
          || (starts_with trimmed directive_prefix
             && strip_suffix trimmed "}" <> None)
        then (visualization_unavailable, None)
        else ("", None)

(* ---- inline_visualization/viewer.rs ---- *)

let fragment_placeholder =
  "<!--__INLINE_VISUALIZATION_FRAGMENT__-->"
let viewer_directory_name = ".codex-viewers"

(* FRAME_CSP / SHELL_STYLE copied 1:1 (masking later
   per user rule).  Stylesheet/runtime are asset files
   (visualize.css / visualize.html) injected. *)
let frame_csp =
  "default-src 'none'; script-src 'unsafe-inline' \
   'unsafe-eval' 'wasm-unsafe-eval' blob: data: \
   https://cdnjs.cloudflare.com \
   https://cdn.jsdelivr.net https://esm.sh \
   https://fonts.bunny.net https://fonts.googleapis.com \
   https://fonts.gstatic.com https://unpkg.com; \
   style-src 'unsafe-inline' blob: data: \
   https://cdnjs.cloudflare.com \
   https://cdn.jsdelivr.net https://esm.sh \
   https://fonts.bunny.net https://fonts.googleapis.com \
   https://fonts.gstatic.com https://unpkg.com; \
   img-src blob: data: https://cdnjs.cloudflare.com \
   https://cdn.jsdelivr.net https://esm.sh \
   https://fonts.bunny.net https://fonts.googleapis.com \
   https://fonts.gstatic.com https://unpkg.com; \
   font-src blob: data: https://cdnjs.cloudflare.com \
   https://cdn.jsdelivr.net https://esm.sh \
   https://fonts.bunny.net https://fonts.googleapis.com \
   https://fonts.gstatic.com https://unpkg.com; \
   media-src blob: data:; worker-src blob:; \
   connect-src blob: data:; frame-src 'none'; \
   object-src 'none'; base-uri 'none'; form-action \
   'none'"

let shell_style =
  ":root{color-scheme:light dark;background:light-dark\
   (rgb(255 255 255), rgb(24 24 24))}html,body{margin:\
   0}body{box-sizing:border-box;padding:1rem;background:\
   inherit}iframe{display:block;width:100%;max-width:\
   736px;height:calc(100vh - 2rem);margin:0 auto;\
   border:0}"

let escape_html input =
  let buf = Buffer.create (String.length input) in
  String.iter
    (function
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | '"' -> Buffer.add_string buf "&quot;"
      | '\'' -> Buffer.add_string buf "&#39;"
      | c -> Buffer.add_char buf c)
    input;
  Buffer.contents buf

let replace_first s needle repl =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then s
    else if String.sub s i m = needle then
      String.sub s 0 i ^ repl
      ^ String.sub s (i + m) (n - i - m)
    else go (i + 1)
  in
  go 0

(* render_fragment: runtime with placeholder replaced
   once; frame document with FRAME_CSP; shell grants
   frame-src 'self' (srcdoc inherits parent CSP),
   sandboxed iframe allow-scripts, no
   allow-same-origin. *)
let render_fragment ~stylesheet ~runtime fragment title =
  let runtime =
    replace_first runtime fragment_placeholder fragment
  in
  let escaped_title = escape_html title in
  let frame =
    "<!doctype html><html lang=\"en\"><head><meta \
     charset=\"utf-8\"><meta name=\"viewport\" \
     content=\"width=device-width,initial-scale=1\">\
     <meta name=\"referrer\" content=\"no-referrer\">\
     <meta http-equiv=\"Content-Security-Policy\" \
     content=\"" ^ frame_csp ^ "\"><title>"
    ^ escaped_title ^ "</title><style>" ^ stylesheet
    ^ "\nhtml>body{padding:0}</style></head><body>"
    ^ runtime ^ "</body></html>"
  in
  let shell_csp =
    replace_first frame_csp "frame-src 'none'"
      "frame-src 'self'"
  in
  "<!doctype html><html lang=\"en\"><head><meta \
   charset=\"utf-8\"><meta name=\"viewport\" \
   content=\"width=device-width,initial-scale=1\"><meta \
   name=\"referrer\" content=\"no-referrer\"><meta \
   http-equiv=\"Content-Security-Policy\" content=\""
  ^ shell_csp ^ "\"><title>" ^ escaped_title
  ^ "</title><style>" ^ shell_style
  ^ "</style></head><body><iframe \
     sandbox=\"allow-scripts\" \
     referrerpolicy=\"no-referrer\" title=\""
  ^ escaped_title ^ "\" srcdoc=\"" ^ escape_html frame
  ^ "\"></iframe></body></html>"

(* materialize_document gates/errors, in order. *)
let materialize_error_vocabulary =
  [ "invalid visualization fragment";
    "visualization viewer directory must not contain \
     symbolic links";
    "visualization fragment has no file name";
    "visualization viewer cache is unavailable" ]

let materialize_gate ~is_file ~len =
  is_file && len <= max_fragment_bytes

(* Title: file stem, '-' -> ' ', fallback
   "Visualization".  Cache hit on identical document
   returns existing path; else NamedTempFile in viewer
   dir, write+flush+persist, cache insert. *)
let viewer_title file =
  let stem = file_stem file in
  if stem = "" then "Visualization"
  else
    String.map (fun c -> if c = '-' then ' ' else c) stem

let precision19_pins =
  [ ("rows height width0", hyperlink_rows_desired_height 0 5 = 0);
    ( "rows height cap",
      hyperlink_rows_desired_height 80 70000 = 65535 );
    ("osc8 shape", osc8_wrap "u" "x" = "\027]8;;u\007x\027]8;;\007");
    ("max fragment 2MiB", max_fragment_bytes = 2097152);
    ( "escape label",
      escape_markdown_label "a.b" = "a\\.b" );
    ( "escape html",
      escape_html "<a&'\">" = "&lt;a&amp;&#39;&quot;&gt;" );
    ( "directive parse",
      parse_directive_file ~json_path:(fun _ -> None)
        "::codex-inline-vis{file=\"x.html\"}"
      = Some "x.html" );
    ( "availability empty",
      daybreak_availability [] = None ) ]

let precision_hyperlink_daybreak_pins_hold =
  List.for_all snd precision19_pins
