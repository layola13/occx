(* Crate goldens / deciding cases, round 18.
   Registration only; no capture executed (hard rule).
   Recomputed pins are produced by transcribed engines
   in codex_sleep_blossom_tooltip / codex_markdown_copy_selection /
   codex_daemon_remote_presentation / codex_precision_hyperlink_diff.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml, tui_util.  0 moved. *)

module L = Codex_sleep_blossom_tooltip
module C = Codex_markdown_copy_selection
module D = Codex_daemon_remote_presentation
module P = Codex_precision_hyperlink_diff
module S = Codex_diff_scan_sleep_daemon

type capture_route =
  | Crate_data | Oracle_pty | Upstream_snapshot
  | Platform_oracle | Host_library

type classifier = Pin | Convention | Resolution | Inconclusive

type deciding_case = {
  name : string;
  route : capture_route;
  probe : string;
  pinned : string;
  alternative : string;
  classifier : classifier;
}

let case name route probe pinned alternative classifier =
  { name; route; probe; pinned; alternative; classifier }

let deciding_cases =
  [ case "linux inhibit denied keeps listening" Platform_oracle
      "AccessDenied/AuthFailed/PolicyKit vs other D-Bus errors"
      "denied stops acquire, signal listen continues; other retries 1,2,4..30s"
      "all errors retry / denied stops monitor" Pin;
    case "linux generation invalidation" Upstream_snapshot
      "stop/start and Ctrl-Z/fg during pending Inhibit reply"
      "generation bump + held drop; stale reply fd dropped"
      "reply adopted if voice active again" Pin;
    case "macos sleep at session start boundary" Platform_oracle
      "kernel sleep == started, before started, no started"
      "recorded iff first None and sleep >= started"
      "strictly after start" Pin;
    case "macos power capabilities zero" Platform_oracle
      "capabilities 0 / nonzero / absent / wrong type"
      "0 -> received instant; else kernel last_sleep"
      "any notification means sleep" Pin;
    case "blossom settled snapshot" Upstream_snapshot
      "first-screen replay fade + onboarding settled logo .snap"
      "phase 0.5, opacity 0.18, Braille dots + lighting rgb"
      "phase from wall clock" Pin;
    case "blossom path strings verbatim" Crate_data
      "paths.rs CODEX/OPENAI SVG path + bounds"
      "bounds pinned in sleep_blossom_tooltip; full path capture decides raster"
      "bounds-only approximation" Resolution;
    case "blossom geometry field sampling" Crate_data
      "geometry.rs GRID 160 EXTENT 1.08 signed fields f32"
      "field blend + bevel/side layers per renderer constants"
      "f64 fields (rounding drift)" Pin;
    case "tooltip key placeholder skip" Upstream_snapshot
      "unbound, unknown context.action, missing }, leader chord"
      "tip omitted; valid label in padded `` label `` span"
      "default keymap substituted" Pin;
    case "announcement last matching" Upstream_snapshot
      "multiple matching announcements, to_date == today"
      "last wins; to exclusive, from inclusive"
      "first wins / to inclusive" Pin;
    case "announcement unknown plan/os rejection"
      Upstream_snapshot
      "target_plan_types with unknown, target_oses unknown"
      "whole tip dropped at parse"
      "unknown entry ignored, tip kept" Pin;
    case "markdown copy delimiter entity boundary"
      Upstream_snapshot
      "word_char adjacent to _/** /~~ wrappers both sides"
      "numeric entity replaces boundary word char, no space"
      "space inserted / boundary unprotected" Pin;
    case "markdown copy code fence padding" Upstream_snapshot
      "code starting/ending backtick or space, all-spaces, table pipe"
      "padding space except all-spaces; fence longest run+1; \\| in table"
      "fixed single backtick" Pin;
    case "markdown copy depth cap" Crate_data
      "inline nesting beyond 64, block stack beyond 64"
      "marks truncated 64, block push/pop gated, depth still counts"
      "unbounded stacks" Pin;
    case "clipboard html rejected link" Upstream_snapshot
      "non-web dest, image, raw HTML, nested links"
      "dest appended as (dest) text, alt only, HTML escaped"
      "link dropped silently / image fetched" Pin;
    case "daemon override allowlist" Upstream_snapshot
      "features table empty/mixed, tui extra key, features.a.b"
      "only pinned shapes allowed, else config exclusion"
      "any features.* allowed" Pin;
    case "daemon compatibility absent feature" Upstream_snapshot
      "requested enabled/disabled, daemon absent/removed/equal"
      "absent keeps iff enabled; removed/equal dropped"
      "absent always mismatch" Pin;
    case "recovery initial selection cancel" Oracle_pty
      "open recovery view, press Enter immediately"
      "index 2 Cancel -> error, no restart/run-without"
      "recommended restart preselected" Pin;
    case "remote retry-disable subtitle" Oracle_pty
      "status Disabled, saved true/None/false"
      "retry only when saved <> Some false; Disable item"
      "Enable whenever disabled" Pin;
    case "remote saved preference mismatch" Platform_oracle
      "settings missing key/file, corrupt JSON, wrong bool"
      "missing -> false; corrupt -> None; mismatch error wording"
      "readback ignored" Pin;
    case "hyperlink destination cap + control" Crate_data
      "8192/8193-byte dest, embedded controls incl C1"
      "over cap None; controls stripped before parse"
      "truncate to cap" Pin;
    case "trusted workspace lexical gate" Platform_oracle
      "512/513 bytes, colon, dotfile, empty component, bad ext"
      "lexical reject before canonicalize"
      "canonicalize decides all" Pin;
    case "bare url question closer" Upstream_snapshot
      "url?) url?] url?x (url?)"
      "? trimmed only before unmatched closer"
      "? always trimmed/kept" Pin;
    case "source width lam-alef" Crate_data
      "lam-alef + wide + combining link text columns"
      "per-grapheme display_width sum, ASCII fast path"
      "whole-string width (ligature)" Pin;
    case "git diff vanished untracked" Host_library
      "ls-files then delete, exit1 empty stdout + stderr"
      "warning, other patches kept, exit accepted"
      "whole /diff errors" Pin;
    case "scan registry cumulative" Crate_data
      "round17 48 + round18 new surfaces disjoint"
      "72 cumulative, validators in diff_scan_sleep_daemon"
      "duplicate surface names" Pin;
  ]

let deciding_case_count = List.length deciding_cases

(* Recomputed pins from transcribed engines. *)
let recomputed_pins =
  [ ("linux backoff cap", L.linux_backoff 20 = 30);
    ("linux denied name",
     L.linux_denied ~fdo_kind:None
       ~method_error_name:
         (Some "org.freedesktop.PolicyKit1.Error.NotAuthorized"));
    ("settled spin ms",
     int_of_float (L.settled_blossom *. L.loop_seconds *. 1000.0)
     = 3600);
    ("static opacity at fade end",
     L.sequence_static_opacity ~elapsed_ms:400 ~from:1.0
     = L.static_opacity);
    ("tooltip pool size", List.length L.raw_tips = 57);
    ("tooltip placeholder render",
     L.render_tooltip "Press {key:global.copy} now"
       ~label_of:(fun _ _ -> Some "ctrl+y")
     = Some "Press `` ctrl+y `` now");
    ("quote content strip",
     C.quote_content "  > hello\nplain\n" = "hello\nplain\n");
    ("fence longest run", C.fence "a```b" 1 = "````");
    ("escape ordered marker", C.escape "1. x" = "1\\. x");
    ("daemon exclusion order",
     D.daemon_exclusion ~no_daemon:true ~oss:true
       ~oss_env_set:true ~workload_identity:true
       ~executor_env_set:true ~profile:true ~config:None
     = Some "--no-daemon");
    ("recovery feature cap",
     List.length
       (D.recovery_feature_lines
          [ ("a", true); ("b", false); ("c", true);
            ("d", true) ])
     = 4);
    ("remote menu no status one item",
     let (_, _, items) =
       D.remote_menu ~status:None ~saved:None
         ~unavailable:"x"
     in
     List.length items = 1);
    ("trailing url balanced",
     P.trailing_url_end "https://x.test/a_(b)"
     = String.length "https://x.test/a_(b)");
    ("trailing url unmatched",
     P.trailing_url_end "https://x.test/a)"
     = String.length "https://x.test/a");
    ("format diff staged only",
     P.format_diff "S" "" = "\027[1mStaged\027[0m\nS");
    ("scan cumulative 72", S.cumulative_entry_count = 72);
    ("scan registry valid", S.scan_registry_valid) ]

let recomputed_pins_all_hold =
  List.for_all snd recomputed_pins

(* Upstream inline test counts by grep (registered). *)
let upstream_test_counts =
  [ ("tooltips.rs", 14); ("terminal_hyperlinks.rs", 18);
    ("empty_state_animation_tests.rs", 8);
    ("system_sleep/linux_tests.rs", 5);
    ("system_sleep/macos_tests.rs", 2) ]
