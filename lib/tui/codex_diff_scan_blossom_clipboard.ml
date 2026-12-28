(* Differential scan list, round 19: registration only,
   NO capture executed (hard rule until 2026-12-24
   07:36 CST).  24 NEW entries (73-96 cumulative).
   Global deviations as round 17: oracle alpha.9 vs
   source 52baeae drift first; hybrid permission gate;
   copy-style ococ reuse (mini/notty/input/dialog/
   permission/tui_util, no dune dep); registered
   approximations (grapheme/bidi/trim/emoji, f32 field
   storage, Arc identity). *)
module S17 = Codex_diff_scan_registry
module S18 = Codex_diff_scan_sleep_daemon

type compare_method = S17.compare_method =
  | Pty_screen | Pty_narrow_resize | Pty_key_sequence
  | Byte_stream | Golden_snapshot | Platform_oracle

type scan_entry = S17.scan_entry = {
  surface : string;
  upstream : string;
  occx_module : string;
  methods : compare_method list;
  keys_or_input : string;
  known_deviation : string;
}

let entry = S17.entry

let new_entries =
  [ entry "blossom path raster coverage"
      "empty_state_animation/paths.rs, geometry.rs blossom_coverage"
      "codex_blossom_geometry"
      [ Pty_screen; Golden_snapshot ]
      "recap closing frame widths 40/80/120, fractional offsets"
      "8 sub-row samples, 64-step Bezier, f32 mask";
    entry "blossom signed distance field morph"
      "empty_state_animation/geometry.rs field/FIELDS"
      "codex_blossom_geometry"
      [ Pty_screen; Pty_narrow_resize; Golden_snapshot ]
      "codex->openai morph settled + mid-blend frames"
      "GRID 160 chamfer field; f32 storage rounding";
    entry "blossom studio lighting palette"
      "empty_state_animation/lighting.rs, color.rs is_light"
      "codex_blossom_geometry"
      [ Pty_screen; Byte_stream ]
      "light/dark fg-bg pairs, truecolor vs 256-colour TERM"
      "diffuse/bounce/edge/gloss coefficients copied 1:1";
    entry "blossom sequence fade timing"
      "empty_state_animation/sequence.rs, policy.rs"
      "codex_blossom_geometry"
      [ Pty_screen; Pty_key_sequence ]
      "animated->faded, startup-cell allowlist, warning notice cell"
      "400ms smootherstep, opacity 0.18, spin 10.8s wall-clock";
    entry "markdown copy block ancestry depth"
      "markdown_copy/block.rs"
      "codex_clipboard_copy_grid"
      [ Pty_key_sequence; Golden_snapshot ]
      "nested quote/list/code depth 63/64/65, adjacent identical blocks"
      "Arc identity; depth cap counts but does not link";
    entry "markdown copy table grid cell hit"
      "markdown_copy/table.rs cell_at/grid_cell_column"
      "codex_clipboard_copy_grid"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "click padding, trailing empty cell, record label row"
      "grid boundaries vs fragment-adjacent space rule";
    entry "markdown copy table rectangle render"
      "markdown_copy/table.rs render"
      "codex_clipboard_copy_grid"
      [ Pty_key_sequence; Golden_snapshot ]
      "rectangle plain escape pipe/backslash, empty rows, separator only"
      "header row 0 always materialised with alignments";
    entry "markdown copy table fragment merge"
      "markdown_copy/table.rs render/append"
      "codex_clipboard_copy_grid"
      [ Pty_key_sequence; Pty_narrow_resize; Golden_snapshot ]
      "wrapped cell fragments, whitespace gap, blank selected row"
      "same-source identity merge; unselected cells hide text";
    entry "clipboard worker busy primary retain"
      "clipboard_copy/worker.rs select/copy_to"
      "codex_clipboard_copy_grid"
      [ Pty_key_sequence; Platform_oracle ]
      "selection during copy, empty selection, owner drop"
      "busy retains PRIMARY only, CLIPBOARD never defers";
    entry "clipboard worker setup abandon"
      "clipboard_copy/worker.rs CopySetup"
      "codex_clipboard_copy_grid"
      [ Platform_oracle; Byte_stream ]
      "setup over 5s, delivery begun before deadline, late result"
      "abandon cannot interrupt OS call; delivery must finish";
    entry "clipboard worker read queueing"
      "clipboard_copy/worker.rs read_text"
      "codex_clipboard_copy_grid"
      [ Pty_key_sequence; Platform_oracle ]
      "PRIMARY read behind publication, CLIPBOARD read while busy"
      "one pending read, 5s budget follows until consumed";
    entry "clipboard wsl clip writer choice"
      "clipboard_copy/wsl.rs copy/clip_input"
      "codex_clipboard_copy_grid"
      [ Platform_oracle ]
      "even/odd ASCII, newline, unicode, adapter present/absent"
      "WSL interop oracle; clip 200ms discovery, 1s writer cap";
    entry "clipboard wsl powershell fallback"
      "clipboard_copy/wsl.rs copy_with_writers/write_command"
      "codex_clipboard_copy_grid"
      [ Platform_oracle; Byte_stream ]
      "clip failure then powershell, late spawn, writer timeout reap"
      "exact PowerShell signature; null stderr hides contents";
    entry "clipboard primary local only"
      "clipboard_copy/primary.rs"
      "codex_clipboard_copy_grid"
      [ Platform_oracle; Pty_key_sequence ]
      "local X11/Wayland primary, ssh/tmux/wsl session copy"
      "never forward PRIMARY over ssh/tmux/WSL";
    entry "hyperlink paragraph scroll alignment"
      "terminal_hyperlinks/paragraph.rs HyperlinkParagraph"
      "codex_precision_hyperlink_daybreak"
      [ Pty_screen; Pty_narrow_resize; Byte_stream ]
      "wrapped links scrolled 1/N rows, trim false spacing"
      "same scroll for text and OSC8 marking";
    entry "hyperlink rows prewrapped clip"
      "terminal_hyperlinks/paragraph.rs HyperlinkRows"
      "codex_precision_hyperlink_daybreak"
      [ Pty_narrow_resize; Byte_stream ]
      "rows over viewport, width 0, link past right edge"
      "no rewrap; columns clamped to area width";
    entry "hyperlink source wrapped projection"
      "terminal_hyperlinks/source.rs wrapped/styled_range"
      "codex_precision_hyperlink_daybreak"
      [ Pty_narrow_resize; Golden_snapshot ]
      "gutter prefix, omitted whitespace, labelled body, right reserve"
      "prefix_bytes accounting; style patch order";
    entry "hyperlink cell marking skip wide"
      "terminal_hyperlinks/paragraph.rs mark_hyperlink_cells"
      "codex_precision_hyperlink_daybreak"
      [ Byte_stream; Pty_narrow_resize ]
      "Skip cells, wide glyph, destination at 8192/8193 bytes"
      "ForcedWidth per cell; over-cap destination dropped";
    entry "daybreak program per turn"
      "daybreak.rs program_for_turn"
      "codex_precision_hyperlink_daybreak"
      [ Golden_snapshot; Pty_screen ]
      "eligible/ineligible x enabled on/off/unset x program lists"
      "missing discovery preserves server automatic choice";
    entry "daybreak side chat standard only"
      "daybreak.rs side_chat_program_for_turn"
      "codex_precision_hyperlink_daybreak"
      [ Pty_key_sequence; Golden_snapshot ]
      "side chat on daybreak-only model, standard model"
      "explicit Standard, never omit program";
    entry "daybreak notice switch target"
      "daybreak.rs notice_for_setting/availability"
      "codex_precision_hyperlink_daybreak"
      [ Pty_screen; Golden_snapshot ]
      "blue default vs picker order, astra, excluded models"
      "specialty/auto/reserve exclusions copied 1:1";
    entry "inline vis directive rewrite"
      "inline_visualization.rs rewrite/parse_directive_file"
      "codex_precision_hyperlink_daybreak"
      [ Pty_screen; Golden_snapshot ]
      "directive in/out of fence, content reference, malformed closer"
      "random placeholder retarget; unavailable wording";
    entry "inline vis viewer materialize"
      "inline_visualization/viewer.rs, inline_visualization.rs link_for"
      "codex_precision_hyperlink_daybreak"
      [ Platform_oracle; Golden_snapshot ]
      "fragment 2MiB cap, symlink viewer dir, cache hit, html gate"
      "CSP/sandbox shell copied 1:1; filesystem oracle";
    entry "inline vis context resolve gates"
      "inline_visualization.rs resolve/MessageVisualizations"
      "codex_precision_hyperlink_daybreak"
      [ Golden_snapshot; Platform_oracle ]
      "full-disk write, writable viewer cache, granted thread dir"
      "permission policy injected; one shared check per batch";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S18.cumulative_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
    @ List.map (fun e -> e.surface) S18.new_entries
  in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)
  && List.for_all (fun s -> not (List.mem s old)) surfaces
  && List.for_all
       (fun e ->
         e.methods <> [] && e.upstream <> ""
         && e.occx_module <> "" && e.known_deviation <> ""
         && e.keys_or_input <> "")
       new_entries

let pty_new_entries =
  List.filter
    (fun e ->
      List.exists
        (function
          | Pty_screen | Pty_narrow_resize | Pty_key_sequence ->
              true
          | _ -> false)
        e.methods)
    new_entries

let narrow_resize_new_entries =
  List.filter
    (fun e -> List.mem Pty_narrow_resize e.methods)
    new_entries
