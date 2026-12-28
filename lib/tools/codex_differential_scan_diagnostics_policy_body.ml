(* Differential-loop scan registry expansion,
   round 20 (tools side).  Registration only: no
   comparison is executed here (hard rule to
   2026-12-24 07:36 CST).  Extends rounds 17-19
   (135 entries) with the small-crates /
   context-fragments / plugin-host / execpolicy
   surfaces transcribed this round.  Each entry is
   concrete: the command or harness call to drive,
   the exact input, and the expected surface to
   compare byte-for-byte post-hard-rule.
   Classification per CONTRACT section 7.

   ococ reuse (copy-style): Codex_differential_scan
   _body entry type and Codex_differential_scan_git_filesystem
   _body combined count reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_git_filesystem = Codex_differential_scan_git_filesystem_body

type detailed_entry = {
  base : Scan.scan_entry;
  command : string;
  input : string;
  expected : string;
}

let detailed surface upstream occx_module method_ deviation
    command input expected =
  {
    base = Scan.entry surface upstream occx_module method_ deviation;
    command;
    input;
    expected;
  }

let diagnostics_policy_scan_entries =
  [
    detailed "ansi tab expansion + line warning"
      "ansi-escape/src/lib.rs ansi_escape_line"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Render_bytes "none-known"
      "harness: ansi_escape_line(input) capture tracing warn"
      "ESC[31mfirst ESC[0m LF x*8 LF last; and a tabbed line"
      "first line red span only; warn input_bytes/line_count=3, \
       no payload; tab -> 4 spaces";
    detailed "ansi parse error panic wording"
      "ansi-escape/src/lib.rs ansi_escape"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Error_wording "oracle-injected"
      "harness: ansi_escape with failing into_text"
      "NomError(msg) and Utf8Error(msg) cases"
      "error log wording verbatim then panic, both arms";
    detailed "thread context id allocation"
      "thread-context-ids/src/lib.rs"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "uuid-oracle"
      "harness: next_item/next_turn_item_id/user_input_response_id"
      "kind=message; admission uuid fixed vector"
      "with_suffix(kind, uuidv7); turn id fresh v7; admission \
       uuid reused; prefix ids unassigned";
    detailed "request ids content derivation"
      "thread-context-ids/src/lib.rs request_ids"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Wire_bytes "uuid-v5-oracle"
      "harness: request_ids(thread).id_by_content(kind, bytes)"
      "fixed thread id string, kind=message, content=b\"hello\""
      "namespace uuid5(OID, thread) then uuid5(ns, content) \
       suffix id, stable across calls";
    detailed "headers helper shell command shape"
      "http-headers-helper/src/lib.rs shell_command"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "none-known"
      "harness: shell_command(cmd) unix + windows COMSPEC set/unset"
      "cmd = \"get-headers --json\""
      "unix sh -c cmd; windows cmd.exe /Q /D /C raw \"cmd\"";
    detailed "headers helper bounds + error wording"
      "http-headers-helper/src/lib.rs run"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Error_wording "host-injection"
      "helper scripts: sleep 11; head -c 65537; exit 3; no stdout"
      "four helper programs via shell_command"
      "timeout 10s / exceeds 64 KiB / exited with status / \
       stdout unavailable wordings, no output leaked";
    detailed "headers parse duplicates + sensitivity"
      "http-headers-helper/src/lib.rs parse_headers"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Wire_bytes "none-known"
      "harness: parse_headers(bytes)"
      "{\"X-A\":\"1\",\"x-a\":\"2\"}; bad name; bad value; \
       trailing junk; non-UTF8; {\"A\":\"b\"}"
      "duplicate/invalid/trailing/non-UTF8 wordings; ok case \
       lowercased name, sensitive=true";
    detailed "milestone watch one-shot claim"
      "turn-milestones/src/lib.rs Watch::try_claim"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "none-known"
      "harness: two threads match+claim one tool watch"
      "uris app://link-a/send and app://link-b/send, both match"
      "exactly one claim true; accessor then None; text watch \
       still pending";
    detailed "milestone registration take-once"
      "turn-milestones/src/lib.rs TurnMilestoneWatches::take"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "none-known"
      "harness: take() twice on one registration"
      "assistant_text watch only"
      "first take Some with text watch, second None";
    detailed "diagnostics gauge register-once + saturate"
      "diagnostics/src/lib.rs Gauge"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "none-known"
      "harness: increment x2, track/drop x2, decrement at 0"
      "gauge diagnostics.tests.registered / .guard"
      "one snapshot entry value 2; guard 2->1->0; decrement \
       floors at 0; gauges sorted by name";
    detailed "diagnostics linux process snapshot"
      "diagnostics/src/lib.rs process_snapshot linux"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "host-injection"
      "harness: snapshot() on linux"
      "live /proc/self/statm + sysconf page size"
      "id = pid, resident = statm field1 * page_size > 0, \
       physical footprint None";
    detailed "build info from_version + display"
      "build-info/src/lib.rs from_version/display_version"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Render_bytes "none-known"
      "harness: from_version(s).display_version()/Display"
      "\"1.2.3\", 40-hex commit, \"0.0.0\", \"dev\", \"1.2.3-alpha.4\""
      "unknown commit for releases; raw string commit for \
       0.0.0/unparseable; dev wins display; target None";
    detailed "build id sha256 identity"
      "build-info/src/lib.rs build_id"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Wire_bytes "sha256-oracle"
      "harness: build_id(commit, target)"
      "40-hex upper/lower, 39-hex, non-hex, empty target"
      "sha256:<hex of git:<lower>:<target>> or None per gate";
    detailed "build info resolve manifest fallthrough"
      "build-info/src/lib.rs resolve"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.State_compare "host-injection"
      "packaged exe with codex-package.json variants"
      "{\"version\":\"1.2.3-alpha.4\"}, {}, invalid version, none"
      "manifest version or 0.0.0; stamp commit; target Some";
    detailed "attachment inline store + redacted debug"
      "attachment-store/src/lib.rs InlineAttachmentStore"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Tool_round_bytes "none-known"
      "harness: upload image/audio, resolve file_123, Debug"
      "PNG/JPEG/WAVE byte vectors, thread-1"
      "inline bytes identical; resolve NotFound wording; \
       is_resolvable true; Debug redacts data/file_url";
    detailed "attachment metadata serde skips"
      "attachment-store/src/lib.rs AttachmentMetadata"
      "codex_ansi_ids_diagnostics_attachment_body" Scan.Wire_bytes "none-known"
      "harness: serde_json::to_string(metadata)"
      "default; image format_specific; audio duration_ms"
      "{} for default; kind-tagged format_specific; None \
       fields omitted in declaration order";
    detailed "annotated content zip padding"
      "context-fragments/src/annotated_content.rs"
      "codex_context_plugin_body" Scan.State_compare "none-known"
      "harness: to_annotated_content then set_annotated_content"
      "legacy message 2 parts no passthrough; kinds shorter \
       than content; all-default metadata"
      "unknown/default padding; metadata vec None when all \
       default, Some otherwise";
    detailed "replace unavailable images"
      "context-fragments/src/annotated_content.rs"
      "codex_context_plugin_body" Scan.State_compare "none-known"
      "harness: replace_unavailable_message_images(pred)"
      "text+image+image, second unavailable; none unavailable"
      "only missing part becomes [image unavailable] harness \
       images.unavailable; untouched when none missing";
    detailed "truncate annotated text notice placement"
      "context-fragments/src/annotated_content.rs"
      "codex_context_plugin_body" Scan.Render_bytes "none-known"
      "harness: truncate_annotated_text(parts, max_tokens)"
      "two text parts + image between, budget cutting middle"
      "single unknown/harness marker at first cut; slices \
       keep kind/metadata; image retained in place";
    detailed "fragment render + marker matching"
      "context-fragments/src/fragment.rs"
      "codex_context_plugin_body" Scan.Render_bytes "none-known"
      "harness: render() and matches_text(text)"
      "marked text body; non-text body; unmarked; case/space \
       variants of markers"
      "start^body^end no separators; non-text passthrough; \
       empty markers never match; case-insensitive trim match";
    detailed "answered question envelope + fallback"
      "context-fragments/src/answered_question.rs"
      "codex_context_plugin_body" Scan.Render_bytes "none-known"
      "harness: AnsweredQuestion::new(id,q,a) render"
      "id<=512 with $/@ in q; id>512; q>512 bytes multibyte; \
       empty q slash answer"
      "JSON entry sigils escaped in q/id only; fallback \
       quoted question (Re: prefix when sigils) + blank + answer";
    detailed "recap prompt byte budget"
      "context-fragments/src/recap_prompt.rs"
      "codex_context_plugin_body" Scan.Render_bytes "none-known"
      "harness: RecapPrompt::new(history) body length"
      "history at/over HISTORY_MAX_BYTES, multibyte boundary"
      "prefix verbatim; total <= MAX_BYTES=32768; char-boundary \
       truncation";
    detailed "side conversation policy + boundary"
      "context-fragments/src/side_conversation.rs"
      "codex_context_plugin_body" Scan.Render_bytes "none-known"
      "harness: instructions(existing), fork_items()"
      "Attached/Temporary x existing None/blank/text"
      "developer fragment marked, boundary user message \
       second; Temporary worktree sentence appended";
    detailed "plugin framing length-delimited codec"
      "plugin-host/src/framing.rs"
      "codex_context_plugin_body" Scan.Wire_bytes "none-known"
      "harness: codec encode/decode frames"
      "payload 0, 1MiB, 1MiB+1, split header"
      "LE u32 length prefix; over-max rejected; incomplete \
       waits";
    detailed "plugin protocol packet serde"
      "plugin-host/src/protocol.rs"
      "codex_context_plugin_body" Scan.Wire_bytes "none-known"
      "harness: serde_json Packet<HostMessage/RuntimeMessage>"
      "initialize/dispatch/close; reply/error scriptError; \
       unknown field"
      "tag=type camelCase, returnMode/scriptError renames, \
       deny_unknown_fields; script error Debug redacted";
    detailed "plugin process spawn + handshake"
      "plugin-host/src/process.rs PluginProcess::spawn"
      "codex_context_plugin_body" Scan.State_compare "host-injection"
      "spawn fixture helper variants"
      "relative path; wrong READY frame; EOF; canceled; ok"
      "absolute/env_clear/cwd=parent plan; invalid handshake \
       + close report; cancel Interrupted";
    detailed "plugin close report + stderr tail"
      "plugin-host/src/process.rs close"
      "codex_context_plugin_body" Scan.State_compare "host-injection"
      "helper writes >16KiB stderr then exits; close x2"
      "stderr pattern with known last 16KiB"
      "tail exact last 16384 bytes; Debug shows byte count \
       only; second close same report";
    detailed "execpolicy decision parse + order"
      "execpolicy-rules/src/decision.rs"
      "codex_execpolicy_body" Scan.Error_wording "none-known"
      "harness: Decision::parse(s), max of matches"
      "allow/prompt/forbidden/prompt-user/deny/empty"
      "prompt-user and deny invalid here; order allow<prompt<\
       prompt-user<forbidden";
    detailed "execpolicy prefix match alts + canonical"
      "execpolicy-rules/src/rule.rs PrefixPattern"
      "codex_execpolicy_body" Scan.State_compare "unicode-fold-approx"
      "codex-execpolicy check -r rules -- cmd..."
      "alts rest token; canonical_matching case/accent variants; \
       short cmd"
      "matchedPrefix original spellings; canonical equality \
       NFD+fold; no match when short";
    detailed "execpolicy network host normalization"
      "execpolicy-rules/src/rule.rs normalize_network_rule_host"
      "codex_execpolicy_body" Scan.Error_wording "none-known"
      "harness: normalize_network_rule_host(s)"
      "Api.GitHub.com:443, [::1]:8080, *.example.com, \
       https://x, host., a b, empty"
      "lowercased port-stripped host or verbatim InvalidRule \
       wording per case";
    detailed "execpolicy evaluation + heuristics fallback"
      "execpolicy-rules/src/policy.rs check"
      "codex_execpolicy_body" Scan.State_compare "none-known"
      "harness: policy.check(cmd, fallback)"
      "allow+forbidden both match; nothing matches"
      "decision = max; heuristics match only when empty; \
       is_match false for heuristics-only";
    detailed "execpolicy host executable resolution"
      "execpolicy-rules/src/policy.rs match_host_executable_rules"
      "codex_execpolicy_body" Scan.State_compare "none-known"
      "codex-execpolicy check -r rules --resolve-host-executables \
       -- /usr/bin/git status"
      "basename rule + host_executable gate in/out paths"
      "resolvedProgram set when gated-in; exact rules win \
       over basename; gated-out falls to heuristics/none";
    detailed "execpolicy allowed prefixes + domains compile"
      "execpolicy-rules/src/policy.rs"
      "codex_execpolicy_body" Scan.Render_bytes "none-known"
      "harness: get_allowed_prefixes/compiled_network_domains"
      "alts allow rule dup; allow then deny same host; prompt rule"
      "[a|b] render sorted dedup; last decision wins host \
       moves lists; prompt ignored";
    detailed "execpolicy preserves managed requirements"
      "execpolicy-rules/src/policy.rs preserves_managed_requirements"
      "codex_execpolicy_body" Scan.State_compare "none-known"
      "harness: snapshot.preserves_managed_requirements(managed)"
      "exact-path allow weakening basename deny; covering \
       stricter rule; network denial overridden"
      "false on weaken/override/host-exec mismatch; true \
       when covered or identical";
    detailed "execpolicy parser builtins validation order"
      "execpolicy/src/parser.rs policy_builtins"
      "codex_execpolicy_body" Scan.Error_wording "starlark-oracle"
      "codex-execpolicy check -r bad.rules -- ls"
      "blank justification; empty pattern; bad example; \
       not_match hit; host_executable relative path"
      "first error in builtin order with verbatim wording + \
       one-based location";
    detailed "execpolicy example validation deferred"
      "execpolicy/src/parser.rs validate_pending_examples_from"
      "codex_execpolicy_body" Scan.Error_wording "starlark-oracle"
      "two rule files, second adds host_executable for first"
      "match example via absolute path; not_match example hit"
      "validation after full file, own rules + host execs, \
       not_match checked before match";
    detailed "execpolicy amend line rendering + dedupe"
      "execpolicy/src/amend.rs"
      "codex_execpolicy_body" Scan.Render_bytes "host-injection"
      "harness: blocking_append_allow_prefix_rule/network_rule"
      "echo Hello, world!; Api.GitHub.com https allow; \
       prompt-user; duplicate append; no trailing newline"
      "exact rule lines; deny rendering; prompt-user wording; \
       dedupe no-op; newline inserted";
    detailed "execpolicy sandbox migration strip"
      "execpolicy/src/sandbox_migration.rs"
      "codex_execpolicy_body" Scan.State_compare "host-injection"
      "harness: prefix_rule_migration(home, policy, banned)"
      "banned allow line case variant, CRLF, near-miss lines, \
       marker present"
      "only exact banned allow lines removed; marker v1\\n \
       once; second run no-op";
    detailed "execpolicy check CLI JSON output"
      "execpolicy/src/execpolicycheck.rs + main.rs"
      "codex_execpolicy_body" Scan.Wire_bytes "none-known"
      "codex-execpolicy check -r a.rules -r b.rules [--pretty] \
       -- git status"
      "matching, non-matching, hyphen-leading command tokens"
      "{matchedRules:[...],decision} or decision omitted; \
       pretty 2-space; trailing var arg verbatim";
  ]

let diagnostics_policy_scan_entry_count = List.length diagnostics_policy_scan_entries

let diagnostics_policy_scan_method_counts =
  let count method_ =
    List.length
      (List.filter (fun e -> e.base.Scan.method_ = method_)
         diagnostics_policy_scan_entries)
  in
  [ (Scan.Tool_round_bytes, count Scan.Tool_round_bytes);
    (Scan.State_compare, count Scan.State_compare);
    (Scan.Golden_snapshot, count Scan.Golden_snapshot);
    (Scan.Wire_bytes, count Scan.Wire_bytes);
    (Scan.Render_bytes, count Scan.Render_bytes);
    (Scan.Score_order, count Scan.Score_order);
    (Scan.Error_wording, count Scan.Error_wording) ]

let combined_scan_entry_count =
  Scan_git_filesystem.combined_scan_entry_count + diagnostics_policy_scan_entry_count

let diagnostics_policy_scan_surfaces_unique =
  let names = List.map (fun e -> e.base.Scan.surface) diagnostics_policy_scan_entries in
  List.length names
  = List.length (List.sort_uniq String.compare names)

let diagnostics_policy_scan_all_detailed =
  List.for_all
    (fun e -> e.command <> "" && e.input <> "" && e.expected <> "")
    diagnostics_policy_scan_entries
