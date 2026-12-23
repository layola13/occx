(* Effect-wiring plan body: the registered long tail
   after the crypto/text differential scan, transcribed
   as an executable registry.  Every entry names one
   actual effect the integrator/session/provider/sandbox
   lines still have to wire against a body already
   transcribed in this library: the upstream source, the
   occx body module carrying the decision semantics, the
   owning line, the ordered effect steps, the error
   mapping surface, cancellation/timeout shape, and the
   readiness class.  Registration only: nothing is
   spawned, opened, connected, decoded or run here
   (hard rule to 2026-12-24 07:36 CST), and no step
   carries a credential value -- presence/shape only.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   the scan entry/method vocabulary of
   Codex_differential_scan_body and the detailed-entry
   shape of Codex_differential_scan_diagnostics_policy
   _body are reused unchanged for the compare method
   each wiring must pass post-hard-rule. *)

module Scan = Codex_differential_scan_body

type owner_line =
  | Owner_integrator
  | Owner_session
  | Owner_provider
  | Owner_sandbox
  | Owner_tui
  | Owner_appserver

let owner_line_name = function
  | Owner_integrator -> "integrator"
  | Owner_session -> "session"
  | Owner_provider -> "provider"
  | Owner_sandbox -> "sandbox"
  | Owner_tui -> "tui"
  | Owner_appserver -> "appserver"

type readiness =
  | Body_ready_effect_missing
  | Table_data_missing
  | Verify_only
  | Child_process_missing

let readiness_name = function
  | Body_ready_effect_missing -> "body-ready-effect-missing"
  | Table_data_missing -> "table-data-missing"
  | Verify_only -> "verify-only"
  | Child_process_missing -> "child-process-missing"

type effect_wiring = {
  effect_id : string;
  upstream : string;
  occx_body_module : string;
  owner : owner_line;
  readiness : readiness;
  steps : string list;
  error_surface : string;
  cancellation : string;
  compare_method : Scan.compare_method;
  depends_on : string list;
}

let wiring effect_id upstream occx_body_module owner readiness
    steps error_surface cancellation compare_method depends_on =
  {
    effect_id;
    upstream;
    occx_body_module;
    owner;
    readiness;
    steps;
    error_surface;
    cancellation;
    compare_method;
    depends_on;
  }

let effect_wirings =
  [
    wiring "git-spawn"
      "git-utils/src/git_process.rs + operations.rs"
      "codex_git_utils_body" Owner_integrator
      Body_ready_effect_missing
      [
        "scrub environment per git_process rules";
        "spawn in own process group with hooksPath pinned";
        "collect stdout/stderr with the transcribed caps";
        "kill-tree on timeout, preserve-descendants gate";
        "map exit 128 and signal deaths per operations";
      ]
      "git error wording verbatim from errors.rs"
      "timeout kills the tree; armed/disarmed guard decides \
       descendant preservation"
      Scan.State_compare [];
    wiring "gix-objects"
      "git-utils gix usage (decode_git_path, object reads)"
      "codex_diff_regex_quote_body" Owner_integrator
      Body_ready_effect_missing
      [
        "open repository through the trust-validated path";
        "read objects/index through gix-equivalent reader";
        "ansi-c undo via the transcribed quote body";
        "surface missing-blob wording for apply fallback";
      ]
      "repository lacks the necessary blob wording"
      "no cancellation surface; bounded reads only"
      Scan.State_compare [ "git-spawn" ];
    wiring "filesystem-effects"
      "file-system crate + exec-server fs_helper"
      "codex_file_system_body" Owner_session
      Body_ready_effect_missing
      [
        "route read/write/metadata/remove through the \
         sandbox-context shape";
        "follow-symlinks flag threaded per operation";
        "metadata_batch bounds enforced before dispatch";
        "map_fs_error kinds preserved on the wire";
      ]
      "Exec* tagged error kinds, legacy-cwd wire rule"
      "chunk contracts bound each transfer"
      Scan.State_compare [];
    wiring "notify-watcher"
      "file-watcher crate (notify backend)"
      "codex_file_search_watcher_body" Owner_session
      Body_ready_effect_missing
      [
        "register watches with the transcribed debounce";
        "coalesce events into snapshot invalidations";
        "drop watchers in registration-reverse order";
      ]
      "watcher error kinds pass through unmapped"
      "dropping the watcher cancels pending debounce"
      Scan.State_compare [ "filesystem-effects" ];
    wiring "http-reqwest"
      "http-client crate (reqwest-equivalent)"
      "codex_http_client_tls_body" Owner_provider
      Body_ready_effect_missing
      [
        "resolve outbound proxy per transcribed precedence";
        "build TLS with custom CA / native roots order";
        "redirect hops with the transcribed cap";
        "Retry-After parsing on retryable statuses";
        "header wire order duplicate-sensitive";
      ]
      "reqwest error kinds mapped to provider wording"
      "request future drop cancels the dial/body stream"
      Scan.Wire_bytes [];
    wiring "sqlx-driver"
      "state/src/sqlite.rs + goals store"
      "codex_goals_sqlite_pool" Owner_session
      Body_ready_effect_missing
      [
        "open with JournalModePolicy per database spec";
        "migrate in the transcribed phase order";
        "busy-timeout retry classification on lock";
        "RecoveryMode::BackupAndRebuild on corruption";
      ]
      "sqlite error kinds + backup path in wording"
      "pool checkout timeout bounds waiting"
      Scan.State_compare [ "filesystem-effects" ];
    wiring "image-codecs"
      "utils/image (image crate decode/resize/encode)"
      "codex_image_pixel_codec" Owner_session
      Body_ready_effect_missing
      [
        "guess format, decode with dimension caps";
        "EXIF orientation pixel transform";
        "Triangle resize to the prompt budget";
        "PNG row-filter adaptive choice / JPEG quality";
        "cache key/resolve/cost/evict per codec body";
      ]
      "decode failure placeholder wording verbatim"
      "no cancellation; caps bound the work"
      Scan.Render_bytes [];
    wiring "symphonia-audio"
      "utils/audio (symphonia decode)"
      "codex_utils_cli_audio_body" Owner_session
      Body_ready_effect_missing
      [
        "mime canonicalization before decode";
        "decode_audio validation order + 50MiB cap";
        "opus packet sample accounting";
        "short PCM16 RIFF recovery path";
        "placeholder text on undecodable input";
      ]
      "placeholder wording verbatim, counts only"
      "no cancellation; caps bound the work"
      Scan.Render_bytes [];
    wiring "spawn-socket-dial"
      "utils/pty spawn + exec-server transport dial/bind"
      "codex_spawn_socket_dial_body" Owner_integrator
      Body_ready_effect_missing
      [
        "child_command construction + process group";
        "pipe/PTY session start, chunk capacities";
        "websocket/stdio/stdio-mux listener selection";
        "origin-header rejection before upgrade";
      ]
      "spawn errno classification + wording"
      "terminator signal then reap order"
      Scan.State_compare [];
    wiring "rusty-v8-isolate"
      "code-mode-runtime (rusty_v8 isolate)"
      "codex_code_mode_interpreter_body" Owner_session
      Body_ready_effect_missing
      [
        "create isolate per cell actor";
        "run_cell biased select loop order";
        "value conversion per the V8 conversion body";
        "callback task policy + shutdown/drop order";
      ]
      "JS exception rendering per conversion body"
      "cell cancellation terminates the isolate script"
      Scan.State_compare [ "spawn-socket-dial" ];
    wiring "noise-clatter"
      "exec-server noise listener (clatter Noise)"
      "codex_exec_server_transport" Owner_appserver
      Body_ready_effect_missing
      [
        "noise handshake before authorization";
        "listener authorization gate order";
        "frame encrypt/decrypt with replay counters";
      ]
      "handshake failure closes without wording leak"
      "connection drop ends the session keys"
      Scan.Wire_bytes [ "spawn-socket-dial" ];
    wiring "nucleo-threads"
      "file-search nucleo matcher threads"
      "codex_unicode_nucleo_ansi_body" Owner_tui
      Body_ready_effect_missing
      [
        "inject snapshot items into the matcher";
        "pattern atoms: fuzzy/exact/prefix/suffix/equal";
        "optimal-alignment DP scoring per named table";
        "rank + truncate to the snapshot cap";
      ]
      "no error surface; empty result on no match"
      "pattern change restarts scoring"
      Scan.Score_order [];
    wiring "quic-h3-tunnel"
      "tcp-tunnel QUIC/H3 transport"
      "codex_tcp_tunnel_uds_body" Owner_appserver
      Body_ready_effect_missing
      [
        "dial per transport selection order";
        "ssh/http2/websocket fallback shapes";
        "stream multiplexing + half-close rules";
      ]
      "transport error kinds preserved per leg"
      "stream reset cancels one leg only"
      Scan.Wire_bytes [ "http-reqwest" ];
    wiring "starlark-evaluator"
      "execpolicy Starlark evaluation"
      "codex_execpolicy_body" Owner_sandbox
      Body_ready_effect_missing
      [
        "load policy files in requirements order";
        "evaluate rules with transcribed builtins";
        "deferred example checks after parse";
        "decision order + host-executable resolution";
      ]
      "execpolicy error locations + wording verbatim"
      "evaluation is bounded; no cancellation surface"
      Scan.Error_wording [];
    wiring "plugin-host-child"
      "plugin-host helper process"
      "codex_context_plugin_body" Owner_integrator
      Child_process_missing
      [
        "spawn helper with transcribed argv";
        "READY handshake, 32 instance cap";
        "LE length-delimited 1MiB framing";
        "stderr 16KiB tail retained on failure";
        "close/drop steps in transcribed order";
      ]
      "redacted script error shape on the wire"
      "close frame then kill after grace"
      Scan.Wire_bytes [ "spawn-socket-dial" ];
    wiring "headers-helper-child"
      "http-headers-helper command"
      "codex_ansi_ids_diagnostics_attachment_body"
      Owner_provider Child_process_missing
      [
        "shell vs executable command shape selection";
        "10s timeout, 64KiB output bound";
        "wire-order duplicate-sensitive header parse";
        "drop order: stdin, wait, kill";
      ]
      "every helper error wording transcribed"
      "timeout kills the helper process group"
      Scan.Wire_bytes [ "http-reqwest" ];
    wiring "tree-sitter-tables"
      "tree-sitter-bash/powershell grammar crates"
      "codex_tree_sitter_table_execution" Owner_sandbox
      Table_data_missing
      [
        "extract parse tables + node-types.json";
        "bind tables into the GLR version graph";
        "external scanner state serialization";
        "query cursor over the real CST";
      ]
      "parse error cost accounting unchanged"
      "incremental reparse changed-range bound"
      Scan.Golden_snapshot [];
    wiring "legacy-fields-regen"
      "utils/cli legacy_fields generation"
      "codex_cli_legacy_fields_data" Owner_integrator
      Verify_only
      [
        "regenerate fields() match from config schema";
        "byte-compare against the extracted table";
        "classify drift per CONTRACT section 7";
      ]
      "drift reported as known-diff, never rolled back"
      "no runtime cancellation surface"
      Scan.Golden_snapshot [];
    wiring "miniz-byte-identity"
      "flate2/miniz_oxide level-6 encoder"
      "codex_deflate_miniz_body" Owner_integrator Verify_only
      [
        "encode fixed corpus at Compression::default";
        "compare block choice + match tokens";
        "classify probe-order/flush-point drift";
      ]
      "byte drift classified, not silently accepted"
      "no runtime cancellation surface"
      Scan.Wire_bytes [];
    wiring "unicode-table-verify"
      "nucleo-matcher + unicode tables"
      "codex_unicode_nucleo_ansi_body" Owner_tui Verify_only
      [
        "score-table vectors through the DP";
        "fold/grapheme/canonical table sweeps";
        "ansi SGR span vectors";
      ]
      "table drift registered per surface"
      "no runtime cancellation surface"
      Scan.Score_order [ "nucleo-threads" ];
    wiring "regex-table-verify"
      "regex-syntax generated Unicode tables"
      "codex_unicode_property_ranges_body" Owner_session
      Verify_only
      [
        "property class sweeps per category/script";
        "POSIX class vectors, unicode and (?-u) forms";
        "rejection wording vectors (look-around etc)";
      ]
      "error wording drift registered per pattern"
      "no runtime cancellation surface"
      Scan.Error_wording [];
  ]

let effect_wiring_count = List.length effect_wirings

let effect_wiring_ids = List.map (fun w -> w.effect_id) effect_wirings

let effect_wiring_ids_unique =
  let sorted = List.sort compare effect_wiring_ids in
  let rec go = function
    | a :: (b :: _ as rest) -> a <> b && go rest
    | _ -> true
  in
  go sorted

let effect_wirings_complete =
  List.for_all
    (fun w ->
      w.effect_id <> "" && w.upstream <> ""
      && w.occx_body_module <> "" && w.steps <> []
      && w.error_surface <> "" && w.cancellation <> "")
    effect_wirings

let effect_wiring_dependencies_known =
  List.for_all
    (fun w ->
      List.for_all
        (fun dep -> List.mem dep effect_wiring_ids)
        w.depends_on)
    effect_wirings

(* Dependencies must precede dependents in registry
   order, so the integrator can wire top-down. *)
let effect_wiring_order_valid =
  let seen = ref [] in
  List.for_all
    (fun w ->
      let ok =
        List.for_all (fun dep -> List.mem dep !seen) w.depends_on
      in
      seen := w.effect_id :: !seen;
      ok)
    effect_wirings

let effect_wirings_by_owner owner =
  List.filter (fun w -> w.owner = owner) effect_wirings

let effect_wirings_by_readiness readiness =
  List.filter (fun w -> w.readiness = readiness) effect_wirings

let effect_wiring_find effect_id =
  List.find_opt (fun w -> w.effect_id = effect_id) effect_wirings

let effect_wiring_owner_counts =
  List.map
    (fun owner ->
      ( owner_line_name owner,
        List.length (effect_wirings_by_owner owner) ))
    [
      Owner_integrator; Owner_session; Owner_provider;
      Owner_sandbox; Owner_tui; Owner_appserver;
    ]

let effect_wiring_readiness_counts =
  List.map
    (fun readiness ->
      ( readiness_name readiness,
        List.length (effect_wirings_by_readiness readiness) ))
    [
      Body_ready_effect_missing; Table_data_missing;
      Verify_only; Child_process_missing;
    ]
