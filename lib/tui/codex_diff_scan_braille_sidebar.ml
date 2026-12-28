(* Differential scan list, round 20: registration
   only, NO capture executed (hard rule until
   2026-12-24 07:36 CST).  24 NEW entries (97-120
   cumulative).  Global deviations as round 17:
   oracle alpha.9 vs source 52baeae drift first;
   hybrid permission gate; copy-style ococ reuse
   (mini/notty/input/dialog/permission/tui_util, no
   dune dep); registered approximations (grapheme/
   bidi/trim/emoji, f32 storage, Style tags, PathUri
   strings).  TUI entries name PTY size + keys. *)
module S17 = Codex_diff_scan_registry
module S18 = Codex_diff_scan_sleep_daemon
module S19 = Codex_diff_scan_blossom_clipboard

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
  [ entry "blossom braille raster settled"
      "empty_state_animation/renderer.rs frame"
      "codex_braille_device_login"
      [ Pty_screen; Golden_snapshot ]
      "PTY 80x24 and 120x40, fresh thread, no keys, settled frame; expect Braille logo cells + rgb"
      "f32 depth/shape storage; pose cache; .snap decides";
    entry "blossom braille morph phases"
      "empty_state_animation/renderer.rs spin/morph"
      "codex_braille_device_login"
      [ Pty_screen; Pty_narrow_resize ]
      "PTY 60x20 -> resize 40x16 mid-spin; phases 0/0.25/0.5/0.75 frames"
      "wall-clock phase; compare phase-pinned frames";
    entry "blossom braille pixel fit"
      "empty_state_animation/renderer.rs window_size fit"
      "codex_braille_device_login"
      [ Platform_oracle; Pty_screen ]
      "PTY 80x24 with cell pixel sizes reported/absent/HiDPI fractional; settled frame"
      "crossterm WindowSize oracle; 800x550 canvas fit";
    entry "blossom braille colour averaging"
      "empty_state_animation/renderer.rs DOT_BITS cells"
      "codex_braille_device_login"
      [ Golden_snapshot; Byte_stream ]
      "PTY 80x24 truecolor vs 256-colour TERM; settled frame bytes"
      "per-dot rgb averaged (sum+count/2)/count; Ansi256 cache";
    entry "device login needs gate"
      "device_login.rs needs_device_login"
      "codex_braille_device_login"
      [ Golden_snapshot; Platform_oracle ]
      "seeded gateway read matrix required x status x supports x prefer; startup PTY 80x24, no keys (post-hard-rule)"
      "login flow deferred by instruction; fixtures only";
    entry "device login provider selection"
      "device_login.rs start_if_needed"
      "codex_braille_device_login"
      [ Golden_snapshot ]
      "explicit/resume NotLoaded/loaded provider matrix; expect selected provider in read params"
      "app-server session other track";
    entry "device login older server probe"
      "device_login.rs invalid-request probe"
      "codex_braille_device_login"
      [ Golden_snapshot; Platform_oracle ]
      "named read invalid-request no data, unnamed object with/without supportsDeviceAuth"
      "JSONRPC error shapes injected";
    entry "device login event handling"
      "device_login.rs handle_event_during_device_login"
      "codex_braille_device_login"
      [ Pty_key_sequence; Golden_snapshot ]
      "PTY 80x24 code on screen; events succeeded/failed/started/other-login/disconnect/lagged/server-request; Esc cancels (1s)"
      "reject code -32000 copied 1:1; no live login";
    entry "sidebar chooser layout wide narrow"
      "sidebar_chooser.rs paint/ChoiceRows"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_screen; Pty_narrow_resize ]
      "PTY 120x40 and 60x24, open sidebar chooser, seeded chats/agents/files; Up/Down/PgDn/Home/End"
      "wide threshold body width 58; subtitle rows";
    entry "sidebar chooser waiting state"
      "sidebar_chooser.rs paint waiting"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_screen; Pty_narrow_resize ]
      "PTY 80x24 fresh thread no message, open chooser; expect waiting text wrap + footer"
      "none known";
    entry "sidebar chooser discovery states"
      "sidebar_chooser.rs Discovery paint/footer"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 80x24 loading/refreshing/failed/retry rows; Enter retry, Esc back"
      "spinner glyph timing wall-clock";
    entry "sidebar chooser footer hints"
      "sidebar_chooser.rs footer"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 100x30 and 50x20; select chat/file/agent/disabled; p path, hide-pane key, Esc"
      "keymap labels config track";
    entry "sidebar chooser file path view"
      "sidebar_chooser.rs paint_file_path"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 60x20 long path with / and backslash; p, Down/PgDn scroll, Esc back"
      "textwrap FirstFit separator wrap approximated";
    entry "sidebar chooser row targets mouse"
      "sidebar_chooser.rs row_targets/wheel_scroll"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_key_sequence ]
      "PTY 100x30; wheel down/up past selection, click rows incl disabled agent + unavailable file"
      "mouse protocol terminal oracle; wheel_scrolled flag";
    entry "sidebar tab strip overflow"
      "sidebar_tab_strip.rs strip_targets"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY widths 30/50/80/120, 1/3/8 tabs, selected first/middle/last; click tab/close/overflow/add/hide"
      "preferred width clamp 12..22; 1-col gap noninteractive";
    entry "sidebar tab strip styles hover"
      "sidebar_tab_strip.rs render"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_screen; Byte_stream ]
      "PTY 100x30 chooser/chat active-inactive-absent, hover each target; frame bytes"
      "Style tags; readable/hover colour engines";
    entry "sidebar directory file list"
      "sidebar_chooser/file_list.rs Directory"
      "codex_sidebar_chooser_tabstrip"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "PTY 80x24 directory with folders/files, loading/empty; Up/Down/Enter/Esc, wheel, return restore by name"
      "folders-first (is_file,name) sort; middle_label title";
    entry "sidebar file default action matrix"
      "sidebar_file.rs default_action/transcript_action"
      "codex_precision_sidebar_file_image"
      [ Golden_snapshot; Pty_key_sequence ]
      "PTY 80x24 click transcript links html/png/svg/zip/tar.xz/rs/md with image preview on/off"
      "extension table copied 1:1; source target stays in reader";
    entry "sidebar file viewer eligibility"
      "sidebar_file.rs from_cap_metadata/actions"
      "codex_precision_sidebar_file_image"
      [ Golden_snapshot; Platform_oracle ]
      "seeded files: safe ext, media, image 50MiB edge, executable bit, control-char name, macOS .app bundle; o/f keys"
      "metadata injected; platform label matrix";
    entry "sidebar file macos handoff"
      "sidebar_file.rs macOS perform/open_command"
      "codex_precision_sidebar_file_image"
      [ Platform_oracle ]
      "macOS: reveal/open/preview/browser, alias file, changed file, unsupported handler app"
      "LaunchServices/NSWorkspace oracle; viewer allowlist 1:1";
    entry "sidebar file linux portal handoff"
      "sidebar_file/linux.rs perform/GuardedFile"
      "codex_precision_sidebar_file_image"
      [ Platform_oracle ]
      "Linux portal v2/v3, open ask chooser, reveal, file moved during chooser, owner loss, 120s timeout"
      "D-Bus portal + inotify host oracle";
    entry "sidebar file windows handoff"
      "sidebar_file/windows.rs inspect/perform"
      "codex_precision_sidebar_file_image"
      [ Platform_oracle ]
      "Windows fixed/removable drive, reparse component, html SidebarOnly, notepad/explorer/browser/shell-open"
      "Win32 Shell/COM oracle; 8MiB viewer cap";
    entry "sidebar image paint geometry"
      "sidebar_image.rs paint"
      "codex_precision_sidebar_file_image"
      [ Pty_screen; Pty_narrow_resize; Byte_stream ]
      "PTY 100x30 and 50x18 image tab kitty/sixel/no-protocol, tmux virtual base, resize refit"
      "graphics protocol terminal oracle; sixel box 160x80, rows cap 6 tmux";
    entry "sidebar image decode label"
      "sidebar_image.rs decode/supports_path"
      "codex_precision_sidebar_file_image"
      [ Golden_snapshot; Pty_screen ]
      "PTY 80x24 png/jpg/gif/webp/bmp/oversize 768+ edge; expect label EXT · w × h or unsupported"
      "image crate guess/decode/thumbnail injected";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S19.cumulative_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
    @ List.map (fun e -> e.surface) S18.new_entries
    @ List.map (fun e -> e.surface) S19.new_entries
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
