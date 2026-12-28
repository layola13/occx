(* Differential-loop scan list, round 18: registration
   only, NO capture executed (hard rule until
   2026-12-24 07:36 CST).  24 NEW entries (49-72 in the
   cumulative registry; rounds 1-17 entries live in
   Codex_diff_scan_registry).  Each: surface, upstream source,
   occx module, method (PTY screen incl. narrow/resize,
   key sequence, byte stream, golden/snapshot, platform
   oracle), input, known deviation.

   Global deviations (from round 17, still applying):
   oracle codex-cli 0.164.0-alpha.9 vs source 52baeae
   (classify version drift first); hybrid permission
   gate by user decision; copy-style ococ reuse (frame
   timing may differ, final frames must match);
   registered approximations (grapheme/word, bidi,
   trim/case, emoji shortcodes).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml, tui_util.  Data only. *)

module S17 = Codex_diff_scan_registry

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
  [ entry "system sleep linux logind inhibitor"
      "system_sleep/linux.rs, system_sleep.rs"
      "codex_sleep_blossom_tooltip"
      [ Platform_oracle; Byte_stream ]
      "voice call + PrepareForSleep true/false, denied inhibit, Ctrl-Z during acquire"
      "logind/D-Bus is host oracle; 1s cleanup, 250ms job-control wait";
    entry "system sleep macos powerd observation"
      "system_sleep/macos.rs"
      "codex_sleep_blossom_tooltip"
      [ Platform_oracle ]
      "capabilities 0/non-zero, kernel sleep before/after session start, coalesced wake"
      "IOKit/notify + mach clock are macOS oracle; no mac host here";
    entry "system sleep windows suspend callback"
      "system_sleep/windows.rs"
      "codex_sleep_blossom_tooltip"
      [ Platform_oracle ]
      "PBT_APMSUSPEND vs other events, register failure, drop unregister"
      "Win32 power oracle; registration failure only debug-logs";
    entry "empty-state blossom settled pose"
      "empty_state_animation.rs, empty_state_animation/renderer.rs"
      "codex_sleep_blossom_tooltip"
      [ Pty_screen; Pty_narrow_resize; Golden_snapshot ]
      "fresh thread widths 40/80/120, settled frame + scrollback"
      "Braille raster + lighting floats; upstream .snap decides";
    entry "empty-state blossom replay click"
      "empty_state_animation.rs (handle_mouse/render_first_screen)"
      "codex_sleep_blossom_tooltip"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "left click on stage, click outside, drafting click, resize mid-replay"
      "50ms frame interval wall-clock; compare settled + phase classes";
    entry "empty-state fade static mark"
      "empty_state_animation/sequence.rs, policy.rs"
      "codex_sleep_blossom_tooltip"
      [ Pty_screen; Golden_snapshot ]
      "Animated->Faded->Animated, hidden pause, startup-cell allowlist cells"
      "400ms smootherstep fade; unknown cell types are activity";
    entry "tooltip pool + key placeholder"
      "tooltips.rs, assets/tooltips.txt"
      "codex_sleep_blossom_tooltip"
      [ Pty_screen; Pty_narrow_resize; Golden_snapshot ]
      "seeded pick, unbound/invalid {key:...} tips, leader chord label, narrow wrap"
      "RNG pick needs seed injection; keymap labels from config track";
    entry "announcement tip selection"
      "tooltips.rs announcement submodule"
      "codex_sleep_blossom_tooltip"
      [ Golden_snapshot; Platform_oracle ]
      "TOML doc vs bare array, date/version/plan/os matrix, last matching wins"
      "network prewarm deferred; cache-file fixtures only, 2s timeout";
    entry "desktop app tooltip platform gate"
      "tooltips.rs app_tooltip/linux_app_tooltip"
      "codex_sleep_blossom_tooltip"
      [ Platform_oracle; Pty_narrow_resize ]
      "macOS/Windows/Linux display+WSL matrix, 8/10 promotion"
      "DISPLAY/WAYLAND_DISPLAY/WSL env oracle";
    entry "markdown copy selection markup"
      "markdown_copy.rs"
      "codex_markdown_copy_selection"
      [ Pty_key_sequence; Golden_snapshot ]
      "select bold/link/code/heading spans, partial words, nested delimiters"
      "balanced markup reconstruction, not source spelling; entity boundary";
    entry "markdown copy quote/table/task"
      "markdown_copy.rs, markdown_copy/table.rs, block.rs"
      "codex_markdown_copy_selection"
      [ Pty_key_sequence; Pty_narrow_resize; Golden_snapshot ]
      "quote-only, table fragment/rectangle, checkbox list, code in quote"
      "table grid geometry golden; rectangle scoped to first table";
    entry "clipboard html rich copy"
      "clipboard_html.rs"
      "codex_markdown_copy_selection"
      [ Golden_snapshot; Platform_oracle ]
      "raw HTML, image alt, rejected link dest, nested links; paste into rich app"
      "pulldown-cmark HTML shape; plain format stays Markdown";
    entry "daemon startup exclusion matrix"
      "daemon_startup.rs"
      "codex_daemon_remote_presentation"
      [ Golden_snapshot; Pty_screen ]
      "--no-daemon/oss/profile/overrides/loader/strict/bypass matrix"
      "config-track override parsing; exclusion order pinned";
    entry "daemon compatibility restart prompt"
      "daemon_startup.rs, daemon_recovery.rs"
      "codex_daemon_remote_presentation"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "feature mismatch, managed vs unmanaged, Cancel default, restart+recheck"
      "daemon lifecycle other track; initial selection Cancel";
    entry "daemon menu + confirmations"
      "app/daemon_menu.rs"
      "codex_daemon_remote_presentation"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "menu states remote/no-cli/policy-error, restart/update confirm Esc/Enter"
      "package layout + policy verdicts injected";
    entry "daemon telemetry outcome tags"
      "daemon_telemetry.rs"
      "codex_daemon_remote_presentation"
      [ Golden_snapshot; Platform_oracle ]
      "started/already/restarted/stopped/failed, drop unrecorded"
      "counter emission metrics-track; consent passthrough";
    entry "remote control menu states"
      "app/remote_control.rs menu/pairing"
      "codex_daemon_remote_presentation"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "disabled/enabled/retry-disable/no-daemon, Add device gating"
      "pairing code runtime value, redacted in diagnostics";
    entry "remote control operation errors"
      "app/remote_control.rs handle/run/bounded"
      "codex_daemon_remote_presentation"
      [ Pty_screen; Golden_snapshot ]
      "pending, timeout menu vs mutation, auth/managed errors, saved-pref mismatch"
      "30s timeout; daemon verification other track";
    entry "hyperlink destination policy"
      "terminal_hyperlinks.rs web/trusted/markdown destination"
      "codex_precision_hyperlink_diff"
      [ Byte_stream; Golden_snapshot ]
      "http/https/file/thread destinations, 8KiB cap, control strip, hostless"
      "WHATWG parse corners; only web/trusted get OSC8";
    entry "trusted workspace file links"
      "terminal_hyperlinks.rs TrustedWorkspaceFile/viewed_image"
      "codex_precision_hyperlink_diff"
      [ Platform_oracle; Byte_stream ]
      "dot components, symlink escape, extension change, image symlink to script"
      "canonicalize/filesystem oracle; Windows reparse points";
    entry "bare URL detection trailing punctuation"
      "terminal_hyperlinks.rs web_link_ranges/trailing_url_end"
      "codex_precision_hyperlink_diff"
      [ Pty_screen; Golden_snapshot ]
      "balanced parens, ? before closer, leading punctuation, lam-alef columns"
      "per-grapheme source width; split-whitespace tokenization";
    entry "hyperlink wrap remap fragments"
      "terminal_hyperlinks.rs remap_source_wrapped_line/remap_wrapped_line"
      "codex_precision_hyperlink_diff"
      [ Pty_narrow_resize; Byte_stream ]
      "link split across rows widths 20/40, prefix indent, repeated labels"
      "legacy vs source-range projection; destination never reconstructed";
    entry "hyperlink buffer marking wide cells"
      "terminal_hyperlinks.rs mark_buffer_hyperlinks/decorate_spans"
      "codex_precision_hyperlink_diff"
      [ Byte_stream; Pty_narrow_resize ]
      "wide glyph, halfwidth dakuten, Skip cells, scroll rows, cyan-underlined"
      "ForcedWidth cell shape vs ratatui diff; OSC8 per cell";
    entry "git diff warnings + headings"
      "get_git_diff.rs format_diff/collection"
      "codex_precision_hyperlink_diff, codex_git_diff_command"
      [ Pty_screen; Pty_narrow_resize; Golden_snapshot ]
      "staged-only, staged+unstaged, vanished untracked, staged unavailable, subdir"
      "git version/host oracle; warnings prepended before headings";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S17.scan_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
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
