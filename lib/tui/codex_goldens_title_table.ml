(* Crate goldens / deciding cases, round 17.
   Registration only: inputs, pinned expectations,
   alternatives and classifiers for the round-17 bodies;
   no capture is executed (hard rule).  Pinned values
   marked recomputed are produced by the transcribed
   engines in codex_terminal_title_status / codex_precision_table_text.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml hybrid popup, tui_util
   width engine.  Estimate: 0 lines moved. *)

module L = Codex_terminal_title_status
module P = Codex_precision_table_text
module S = Codex_diff_scan_registry

type capture_route =
  | Crate_data
  | Oracle_pty
  | Upstream_snapshot
  | Platform_oracle
  | Host_library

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
  [ case "title screen ascii snapshot" Upstream_snapshot
      "sanitize Ascii vs Unicode on spinner/cloud/CJK title"
      "Screen: ? * | | ?[31m thread | ??? ?af? (upstream insta)"
      "Unicode passthrough under Screen (byte truncation spill)"
      Pin;
    case "title pending-space at 240 cap" Upstream_snapshot
      "239 a's + space + b"
      "240 chars ending in b, space dropped"
      "trailing space kept, b dropped" Pin;
    case "cloud selector retention" Upstream_snapshot
      "U+2601 U+FE0F with/without pending space, Ascii vs Unicode"
      "kept only Unicode + adjacent; Ascii cloud -> ? and selector stripped"
      "selector kept generally (FE0F in disallowed range)" Pin;
    case "program status dedupe + invalidate" Oracle_pty
      "working, working, invalidate, working; detail-only change off iTerm"
      "bytes on 1st/3rd only; detail change dedupes when osc_21337 false"
      "emit every draw" Pin;
    case "vte version gate 5400" Platform_oracle
      "VTE backend version 5399/5400/unknown, stdout tty or not"
      "7501 off/on/on; non-tty always off"
      "unknown version treated as unsafe" Pin;
    case "dialog child record isolation" Oracle_pty
      "trust dialog over working root, then hooks, then clear"
      "7501 id=startup/trust blocked permission, clear by id, root untouched, no 21337"
      "root cleared/reported by dialog" Pin;
    case "terminal size buckets" Crate_data
      "width 0/39/40/479/480, height 0/14/15/119/120"
      "unknown/under-40/40-79/240-479/480-and-up; rows likewise"
      "<40 style labels (rejected by metrics validation)" Pin;
    case "sleep replace re-sends" Upstream_snapshot
      "observe, replace mailbox, begin session, delayed publish"
      "new mailbox gets SystemSleep on replace; begin clears first"
      "observation lost on reconnect" Pin;
    case "thread label prefix budget" Oracle_pty
      "cloud label at width 2/3/10"
      "width<=2: no prefix, plain truncate; else dim cloud prefix + width-2 label"
      "prefix always shown, label clipped to zero" Pin;
    case "turn tip exposure" Oracle_pty
      "measure/clip tip, then draw fitting tip, then narrow draw"
      "rendered recorded only on fitting draw; desired_height 0 when clipped"
      "exposure on measure" Pin;
    case "workspace headline pick" Crate_data
      "archived headline, blank headline, real headline; feature off"
      "first unarchived non-blank trimmed; disabled short-circuits"
      "first headline regardless" Pin;
    case "subscription label matrix" Crate_data
      "every PlanType x Status/Analytics"
      "Business Premium/Edu Plus only on Status; Analytics collapses to Business/Education/Account"
      "single label per plan" Pin;
    case "update version ordering" Upstream_snapshot
      "is_newer prerelease, daemon search-mcp matrix, server notice matrix"
      "loose triple rejects prerelease patch; strict semver notice kinds per upstream tables"
      "one parser for both" Pin;
    case "dismiss version cache repair" Platform_oracle
      "missing/corrupt/valid version.json dismissal"
      "corrupt replaced with epoch last_checked; JSON line + newline, dismissed set"
      "error propagates, popup repeats" Pin;
    case "user prompt heading offset" Upstream_snapshot
      "context + image-first items; heading inside user text; no heading"
      "first text item prefixed in place, ranges shifted, offset=context+1; rsplit last heading"
      "new text item always prepended" Pin;
    case "table segments escaped pipe" Upstream_snapshot
      "| A \\| B | C |, single segment, no pipe"
      "[A \\| B; C]; | only | allowed; bare text None"
      "split on every pipe" Pin;
    case "delimiter segment colons" Upstream_snapshot
      "--- :--- ---: :---: -- ::--- ---::"
      "first four valid, rest invalid (one colon stripped per side, >=3 dashes)"
      "any colon/dash mix" Pin;
    case "fence tracker blockquote" Upstream_snapshot
      "> ```sh, plain ```, > ```; 4-space indent; trailing content close"
      "blockquote fence closes only blockquoted; 4 spaces not a fence; trailing content no close"
      "any marker line closes" Pin;
    case "json compact key order" Crate_data
      "{\"b\":1,\"a\":2} and duplicate keys"
      "serde Value BTreeMap: sorted keys, last duplicate wins (transcribed)"
      "preserve_order insertion order" Resolution;
    case "json compact spacing walk" Upstream_snapshot
      "nested object/array/empty/primitives, strings with : , escapes"
      "{\"name\": \"John\", \"age\": 30} shape; in-string separators untouched"
      "serde to_string compact (no spaces)" Pin;
    case "truncate_text grapheme budget" Upstream_snapshot
      "Hello at 0/1/2/3/5/8, emoji at 3/4"
      "\"\" H He ... Hello Hello...; emoji ... / first+..."
      "byte/char truncation" Pin;
    case "centre truncate combo order" Upstream_snapshot
      "~/hello/the/fox/is/very/fast at 24; long single segment at 18"
      "~/hello/the/…/very/fast; ~/…cexpialidocious"
      "middle-out greedy without suffix priority" Pin;
    case "proper join oxford comma" Upstream_snapshot
      "0/1/2/3/4 items"
      "apple, banana and cherry (no Oxford comma)"
      "Oxford comma" Pin;
    case "line truncation zero-width spans" Oracle_pty
      "styled line with zero-width span past budget"
      "zero-width kept before budget check; after overflow span, later spans dropped"
      "all zero-width spans kept" Pin;
    case "document label directory budget" Upstream_snapshot
      "parts filename..root at widths <4, narrow, wide"
      "directory min(width/2, dir width), filename remainder; width<4 filename only"
      "filename priority always" Pin;
    case "markdown text merge ranges" Crate_data
      "Text,Text,Code,Text event stream with ranges"
      "adjacent text merged, start=first start, end=last end; code breaks run"
      "reconstruct from source slice" Pin;
    case "live wrap fragmentation invariance" Upstream_snapshot
      "26-char token whole vs 3-char chunks at width 7; exact-boundary newline"
      "identical rows; boundary newline yields empty explicit row"
      "chunk-dependent rows" Pin;
    case "live wrap indivisible grapheme" Upstream_snapshot
      "halfwidth sound-mark grapheme at width 1"
      "grapheme emitted whole as its own row"
      "split grapheme or infinite loop" Pin;
    case "grapheme segmentation exactness" Crate_data
      "ZWJ family, flags, keycap, Indic conjuncts vs unicode-segmentation"
      "registered approximation: base+extend/ZWJ/RI-pair"
      "full UAX #29 extended clusters" Resolution;
    case "bidi class ranges" Crate_data
      "R/AL/AN probe vs unicode-bidi table"
      "block-range approximation transcribed"
      "exact Bidi_Class table" Resolution;
    case "unicode trim/case tables" Host_library
      "trim/capitalize on NBSP, ß, İ, Greek"
      "ASCII+Latin-1+ß transcribed; full tables pending crate data"
      "char::to_uppercase / Pattern_White_Space exact" Resolution;
    case "oracle version drift" Oracle_pty
      "any surface diff vs 0.164.0-alpha.9 binary"
      "classify oracle-version before transcription bug (source 52baeae, workspace 0.0.0)"
      "assume binary == source" Inconclusive;
  ]

let deciding_case_count = List.length deciding_cases

(* Recomputed pins from the transcribed engines. *)
let recomputed_pins =
  [ ("title_ascii_japanese",
     L.sanitize_terminal_title
       "\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e" L.Ascii = "???");
    ("title_osc_bel",
     L.set_window_title_ansi "hello" = "\x1b]0;hello\x07");
    ("size_bucket_40",
     L.terminal_size_tags ~width:40 ~height:24
     = [ ("terminal_columns", "40-79");
         ("terminal_rows", "24-39") ]);
    ("headline_first_real",
     L.workspace_headline_from_response ~feature_enabled:true
       [ { L.archived = true; is_headline = true; body = "old" };
         { L.archived = false; is_headline = true; body = "  " };
         { L.archived = false; is_headline = true;
           body = " hi " } ]
     = L.Headline_available (Some "hi"));
    ("subscription_business_premium",
     L.subscription_label L.Status_display
       L.Plan_self_serve_business_pro_lite
     = "Business Premium");
    ("is_newer_prerelease_none",
     L.is_newer ~latest:"0.11.0-beta.1" ~current:"0.11.0"
     = None);
    ("daemon_search_mcp_alpha",
     not
       (L.daemon_supports_search_mcp ~client:"0.10.0"
          ~server:(Some "0.10.0-alpha.1")));
    ("table_escaped_pipe",
     P.parse_table_segments "| A \\| B | C |"
     = Some [ "A \\| B"; "C" ]);
    ("delimiter_two_dashes",
     not (P.is_table_delimiter_line "| -- | -- |"));
    ("json_compact_object",
     P.format_json_compact "{ \"name\": \"John\", \"age\": 30 }"
     = Some "{\"name\": \"John\", \"age\": 30}");
    ("truncate_hello_3", P.truncate_text "Hello" 3 = "...");
    ("centre_truncate_24",
     P.center_truncate_path "~/hello/the/fox/is/very/fast" 24
     = "~/hello/the/\xe2\x80\xa6/very/fast");
    ("proper_join_3",
     P.proper_join [ "apple"; "banana"; "cherry" ]
     = "apple, banana and cherry");
    ("scan_registry_valid", S.scan_registry_valid);
    ("scan_entries_nonempty", S.scan_entry_count >= 40) ]

let recomputed_pins_all_hold =
  List.for_all snd recomputed_pins

(* Upstream test-name registration for round-17 files
   (names verbatim where read; counts by grep method
   recorded in COVERAGE). *)
let upstream_test_files =
  [ ("terminal_title.rs inline tests", 6);
    ("table_detect.rs inline tests", 30);
    ("text_formatting.rs inline tests", 18);
    ("update_versions.rs inline tests", 11);
    ("live_wrap.rs inline tests", 6) ]
