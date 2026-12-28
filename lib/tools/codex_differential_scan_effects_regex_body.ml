(* Differential-loop scan registry expansion: regex
   full syntax + effect-wiring long tail (tools side).
   Registration only: no comparison is executed here
   (hard rule to 2026-12-24 07:36 CST).  Extends the
   crypto/text registry with the surfaces transcribed in
   Codex_regex_unicode_syntax_body,
   Codex_unicode_property_ranges_body and
   Codex_effect_wiring_plan_body, plus the standing
   filename-naming-norm scan the user ordered: every
   round re-checks that no serial/index/non-semantic
   filename survives in this library.  Each entry is
   concrete: command or harness call, exact input,
   expected surface byte-for-byte post-hard-rule.
   Classification per CONTRACT section 7.

   ococ reuse (copy-style): Codex_differential_scan_body
   entry type, Codex_differential_scan_diagnostics
   _policy_body detailed_entry, and
   Codex_differential_scan_crypto_text_body combined
   count reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_diagnostics_policy =
  Codex_differential_scan_diagnostics_policy_body
module Scan_crypto_text =
  Codex_differential_scan_crypto_text_body
module Wiring = Codex_effect_wiring_plan_body

let detailed = Scan_diagnostics_policy.detailed

(* Standing filename-naming norm (user order): filenames
   are true semantic class/module names.  Forbidden:
   round/serial/index tokens (roundNN, _rNN, partN, _N
   suffixes, vN version suffixes), and non-semantic
   filler tokens (misc, extra, tail, longtail, deep,
   edges, precision, adjacent, small, live, ext, sched
   and kin).  Allowed proper-name digits: bm25 (the
   ranking algorithm), v8 (the JS engine).  The _body
   suffix is the library convention for an
   implementation body beneath a surface module, and
   upstream-mirroring names (registry, spec_plan, exec,
   execpolicy) keep the upstream module name.  Every
   round re-runs this scan over occx/lib/tools and
   registers any residue as a defect, not a rename
   candidate for later. *)
let filename_norm_forbidden_tokens =
  [
    "round"; "part"; "misc"; "extra"; "tail"; "longtail";
    "deep"; "edges"; "precision"; "adjacent"; "small";
    "live"; "ext"; "sched"; "wiring"; "pipeline-root";
  ]

let filename_norm_allowed_proper_names = [ "bm25"; "v8" ]

let filename_norm_standing_check =
  "ls occx/lib/tools/*.ml; reject any name matching \
   (round|_r|part|precision|live|scan)[0-9], _[0-9]+$ \
   suffix, or a forbidden filler token; bm25/v8 proper \
   names and the _body implementation-body convention \
   are the only exceptions"

let effects_regex_scan_entries =
  [
    detailed "filename naming norm scan (standing)"
      "user naming order, occx/lib/tools inventory"
      "codex_differential_scan_effects_regex_body"
      Scan.Render_bytes "none-known"
      filename_norm_standing_check
      "full .ml/.mli filename list of occx/lib/tools"
      "zero serial/index/filler names; every filename a \
       semantic class/module name";
    detailed "regex unicode property categories"
      "regex-syntax 0.8.8 \\p{..} general categories"
      "codex_unicode_property_ranges_body" Scan.Wire_bytes
      "table-verify"
      "harness: compile \\p{L}/\\p{Lu}/\\p{Nd}/\\p{P} + sweep"
      "codepoint sweep 0..0x2FFFF per category"
      "match sets identical to regex-syntax tables";
    detailed "regex unicode property scripts and keys"
      "regex-syntax \\p{sc=..}/\\p{gc=..}/script names"
      "codex_unicode_property_ranges_body" Scan.Wire_bytes
      "table-verify"
      "harness: \\p{Greek} \\p{sc=Han} \\p{gc=Letter} sweeps"
      "representative codepoints per script + boundaries"
      "script/key resolution + match sets identical";
    detailed "regex negated property and single letter"
      "regex-syntax \\P{..} and \\pL forms"
      "codex_regex_unicode_syntax_body" Scan.Wire_bytes
      "table-verify"
      "harness: \\P{L}+ and \\pL+ on mixed text"
      "abc123 + CJK + combining marks"
      "complement and single-letter forms identical";
    detailed "regex posix classes unicode"
      "regex-syntax [:alpha:]..[:xdigit:]"
      "codex_unicode_property_ranges_body" Scan.Wire_bytes
      "table-verify"
      "harness: [[:alpha:]]+ [[:^digit:]]+ sweeps"
      "ascii + accented + CJK samples"
      "unicode-aware posix sets identical";
    detailed "regex posix classes ascii mode"
      "regex-syntax (?-u)[:alpha:] byte classes"
      "codex_unicode_property_ranges_body" Scan.Wire_bytes
      "none-known"
      "harness: (?-u)[[:alpha:]]+ on accented input"
      "cafe with acute accent"
      "ascii-only match, accent excluded";
    detailed "regex nested class intersection"
      "regex-syntax [\\w&&\\S] set operations"
      "codex_regex_unicode_syntax_body" Scan.Wire_bytes
      "none-known"
      "harness: [\\w&&\\S]+ and [a-z&&[^e]]+"
      "word chars with spaces; vowels"
      "intersection semantics identical";
    detailed "regex class difference symmetric"
      "regex-syntax class -- and ~~ operations"
      "codex_regex_unicode_syntax_body" Scan.Wire_bytes
      "wording-verify"
      "harness: [[a-z]--[e]]+ [[a-c]~~[b-d]]+"
      "letter samples"
      "difference/symmetric sets or rejection identical";
    detailed "regex scoped flag groups"
      "regex-syntax (?i:..) (?-i:..) (?flags) scoping"
      "codex_regex_unicode_syntax_body" Scan.Render_bytes
      "none-known"
      "harness: (?i:ab)c and a(?i)b(?-i)c patterns"
      "ABc / aBc / abc case matrix"
      "flag scope boundaries identical";
    detailed "regex swap greed and crlf flags"
      "regex-syntax (?U) and (?R) flags"
      "codex_regex_unicode_syntax_body" Scan.Render_bytes
      "none-known"
      "harness: (?U)a+ lazy swap; (?R)^b$ on CRLF text"
      "aaa; a CRLF b CRLF"
      "greediness swap + CRLF line anchors identical";
    detailed "regex unicode toggle perl classes"
      "regex-syntax (?-u)\\d\\w\\s\\b ascii forms"
      "codex_regex_unicode_syntax_body" Scan.Wire_bytes
      "none-known"
      "harness: (?-u)\\w+ vs \\w+ on accented word"
      "cafe-acute + arabic-indic digits"
      "ascii vs unicode perl class split identical";
    detailed "regex word boundary variants"
      "regex-syntax \\b{start}/\\b{end}/half forms"
      "codex_regex_unicode_syntax_body" Scan.Render_bytes
      "none-known"
      "harness: \\b{start}foo\\b{end} and half forms"
      "foo bar, xfoo, foox"
      "boundary variant positions identical";
    detailed "regex hex unicode escapes"
      "regex-syntax \\xHH \\x{..} \\uFFFF \\U{..}"
      "codex_regex_unicode_syntax_body" Scan.Wire_bytes
      "none-known"
      "harness: escape matrix compile + match"
      "\\x41 \\x{1F600} \\u00E9 \\U0001F600"
      "decoded codepoints identical";
    detailed "regex duplicate capture names"
      "regex crate duplicate named groups"
      "codex_regex_unicode_syntax_body" Scan.Render_bytes
      "none-known"
      "harness: (?P<x>a)|(?P<x>b) capture lookup"
      "inputs a and b"
      "participating group resolves the name";
    detailed "regex lookaround rejection"
      "regex-syntax look-around rejection"
      "codex_regex_unicode_syntax_body" Scan.Error_wording
      "none-known"
      "harness: compile (?=a) (?!a) (?<=a) (?<!a)"
      "four lookaround spellings"
      "look-around, including look-ahead and \
       look-behind, is not supported";
    detailed "regex backreference rejection"
      "regex-syntax backreference rejection"
      "codex_regex_unicode_syntax_body" Scan.Error_wording
      "wording-verify"
      "harness: compile (a)\\1 and \\k<name>"
      "numbered and named backreferences"
      "rejection wording identical";
    detailed "regex repetition bounds rejection"
      "regex-syntax {m,n} validation"
      "codex_regex_unicode_syntax_body" Scan.Error_wording
      "wording-verify"
      "harness: compile a{2,1} a{65536} a++ a**"
      "inverted, oversized, nested repetitions"
      "rejection wording identical";
    detailed "regex unknown property flag rejection"
      "regex-syntax unknown name/flag errors"
      "codex_regex_unicode_syntax_body" Scan.Error_wording
      "wording-verify"
      "harness: compile \\p{Nope} (?q)a [[:nope:]]"
      "unknown property, flag, posix class"
      "rejection wording identical";
    detailed "hook matcher classification"
      "hooks/src/engine/matcher.rs HookMatcher::new"
      "codex_regex_unicode_syntax_body" Scan.State_compare
      "none-known"
      "harness: new() over pattern matrix + matches()"
      "empty, *, Bash|Edit, ^Bash$, a b"
      "All/Exact/Regex split + match results identical";
    detailed "mcp full value regex wrap"
      "config/src/mcp_requirements.rs compile_full_regex"
      "codex_regex_unicode_syntax_body" Scan.Error_wording
      "none-known"
      "harness: validate + matches_value matrix"
      "a|b against a, ab, ba; invalid ( pattern"
      "full-value anchoring + error wordings verbatim";
    detailed "marketplace host pattern compile"
      "core-plugins marketplace_policy HostPattern"
      "codex_regex_unicode_syntax_body" Scan.Error_wording
      "none-known"
      "harness: host_pattern compile matrix"
      "empty, spaces, valid host regex, invalid ("
      "missing host_pattern / passthrough error identical";
    detailed "git apply patterns full grammar"
      "git-utils/src/apply.rs patterns under regex 1.12.3"
      "codex_regex_unicode_syntax_body" Scan.Wire_bytes
      "none-known"
      "harness: compile (?i)+each apply pattern, match log"
      "22 pattern names + sample git apply output"
      "all compile; path captures identical";
    detailed "effect wiring git spawn"
      "git-utils git_process/operations effect"
      "codex_effect_wiring_plan_body" Scan.State_compare
      "host-injection"
      "harness: drive git-spawn wiring steps in a fixture repo"
      "status/apply/log invocations + timeout case"
      "argv/env/kill-tree/exit mapping identical";
    detailed "effect wiring filesystem notify"
      "file-system + file-watcher notify backend"
      "codex_effect_wiring_plan_body" Scan.State_compare
      "host-injection"
      "harness: fs ops + watch invalidation sequence"
      "write/rename/delete burst"
      "error kinds + debounce coalescing identical";
    detailed "effect wiring http tls proxy"
      "http-client reqwest-equivalent effect"
      "codex_effect_wiring_plan_body" Scan.Wire_bytes
      "host-injection"
      "harness: local server redirect/retry/proxy matrix"
      "301 chain, 429 Retry-After, proxy env set"
      "hop cap, retry timing shape, header order identical";
    detailed "effect wiring sqlite goals"
      "state sqlite pool + goals store effect"
      "codex_effect_wiring_plan_body" Scan.State_compare
      "host-injection"
      "harness: open/migrate/lock/corrupt fixture dbs"
      "goals db fresh, locked, corrupted header"
      "journal mode, busy retry, backup-rebuild identical";
    detailed "effect wiring image audio codecs"
      "utils/image + utils/audio codec effects"
      "codex_effect_wiring_plan_body" Scan.Render_bytes
      "host-injection"
      "harness: decode/resize/encode fixture media"
      "png/jpeg with EXIF, wav/opus samples"
      "pixels, placeholders, token math identical";
    detailed "effect wiring v8 isolate"
      "code-mode-runtime rusty_v8 effect"
      "codex_effect_wiring_plan_body" Scan.State_compare
      "host-injection"
      "harness: cell run/callback/cancel sequence"
      "script with tool callback + throw + cancel"
      "select order, conversion, exception text identical";
    detailed "effect wiring noise tunnel"
      "exec-server Noise + tcp-tunnel QUIC/H3"
      "codex_effect_wiring_plan_body" Scan.Wire_bytes
      "host-injection"
      "harness: handshake + stream relay fixtures"
      "valid/invalid handshake, half-close stream"
      "frame bytes + failure silence identical";
    detailed "effect wiring starlark execpolicy"
      "execpolicy Starlark evaluator effect"
      "codex_effect_wiring_plan_body" Scan.Error_wording
      "host-injection"
      "harness: evaluate fixture policies + examples"
      "allow/deny/host-executable rule sets"
      "decisions + error locations identical";
    detailed "effect wiring plugin headers children"
      "plugin-host + http-headers-helper children"
      "codex_effect_wiring_plan_body" Scan.Wire_bytes
      "host-injection"
      "harness: spawn fixture helpers, framing + bounds"
      "READY, oversized frame, slow headers helper"
      "framing, caps, drop order, wording identical";
    detailed "tree sitter table extraction"
      "tree-sitter-bash/powershell grammar tables"
      "codex_effect_wiring_plan_body" Scan.Golden_snapshot
      "table-missing"
      "harness: extract tables + node-types, parse corpus"
      "bash/powershell fixture scripts"
      "CST + node-types byte-identical";
    detailed "legacy fields regeneration"
      "utils/cli legacy_fields generation"
      "codex_effect_wiring_plan_body" Scan.Golden_snapshot
      "oracle-skew"
      "harness: regenerate fields() and byte-compare"
      "config schema at 52baeae"
      "295 path entries identical or drift classified";
    detailed "miniz byte identity differential"
      "flate2/miniz_oxide level-6 encoder"
      "codex_effect_wiring_plan_body" Scan.Wire_bytes
      "none-known"
      "harness: encode corpus at Compression::default"
      "empty, repetitive, random, 1MiB patterned inputs"
      "compressed bytes or drift class identical";
    detailed "nucleo unicode table verify"
      "nucleo-matcher score + unicode tables"
      "codex_effect_wiring_plan_body" Scan.Score_order
      "table-verify"
      "harness: DP score vectors + fold/grapheme sweeps"
      "boundary/camel/consecutive cases, GB9c text"
      "scores, order, clusters identical";
  ]

let effects_regex_scan_entry_count =
  List.length effects_regex_scan_entries

let effects_regex_scan_method_counts =
  let count method_ =
    List.length
      (List.filter
         (fun e ->
           e.Scan_diagnostics_policy.base.Scan.method_ = method_)
         effects_regex_scan_entries)
  in
  List.map
    (fun method_ -> (Scan.compare_method_name method_, count method_))
    [
      Scan.Tool_round_bytes; Scan.State_compare;
      Scan.Golden_snapshot; Scan.Wire_bytes; Scan.Render_bytes;
      Scan.Score_order; Scan.Error_wording;
    ]

let combined_scan_entry_count =
  Scan_crypto_text.combined_scan_entry_count
  + effects_regex_scan_entry_count

let effects_regex_scan_surfaces_unique =
  let surfaces =
    List.map
      (fun e -> e.Scan_diagnostics_policy.base.Scan.surface)
      effects_regex_scan_entries
  in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)

let effects_regex_scan_all_detailed =
  List.for_all
    (fun e ->
      e.Scan_diagnostics_policy.command <> ""
      && e.Scan_diagnostics_policy.input <> ""
      && e.Scan_diagnostics_policy.expected <> "")
    effects_regex_scan_entries

(* The wiring registry and this scan stay in lockstep:
   every effect id is named by at least one scan surface
   family above (checked by count parity registration,
   executed post-hard-rule). *)
let wiring_registry_entry_count = Wiring.effect_wiring_count
