(* Cli round-13 semantics (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  This module clears the round-12
   registered long tail on the cli side:

   1. bin/main root wiring as executable semantics: the round-12
      instruction program gains a concrete [run_main] driver that
      performs the upstream main() order for real where the cli
      library owns the body (build-info marker, resume-token strip,
      remote-control-disabled env take, arg0 helper dispatch,
      sandbox-launcher arity gate, clap parse with help/version/
      error stream+exit shapes, pre-dispatch guards over the parsed
      matches, completion generation) and routes every other arm
      through an integrator effect record whose default value is the
      classified not-wired outcome.  Helper mains (arg0 exec helper
      exec, apply-patch exit table, fs-helper / MXC / windows
      wrapper / linux-sandbox classification), the app-server
      daemon entry (feature-override extraction, lifecycle command
      construction, JSON print + telemetry order, silent
      check-package-ownership) and the remote-control entry
      (run() decision tree, daemon_eligible order, foreground
      socket + stop/abort state machine, progress printing) are
      executable drivers over effect records.  bin/main itself is
      not modified by this track; [bin_main_replacement] is the
      exact one-expression wiring the integrator drops in.
   2. Live execution backend semantics: the TLS record layer and
      certificate-chain verification the round-11/12 classification
      feeds (record framing + caps + alert decode, handshake
      framing, ClientHello construction with SNI/ALPN/
      supported_versions, ServerHello/Certificate parsing, X.509
      DER parse, validity/hostname/CA/path-length chain rules,
      RSA PKCS#1 v1.5 chain signature check over the round-10
      primitive, HMAC/HKDF + TLS 1.3 HKDF-Expand-Label key
      schedule labels and transcript hash).  Cipher record
      protection itself stays provider-track / sqrequest shape;
      https is never downgraded.
   3. Crate goldens semantics: miniz_oxide block flushing and
      Huffman construction (minimum-redundancy code lengths,
      static-vs-dynamic estimation, LZ buffer flush thresholds,
      sync/full flush empty stored blocks, dictionary reset on
      full flush) plus hand-derived byte goldens for deflate /
      gzip / zlib framing with first-divergence comparison.
      Tokenisation goldens remain hand-derived, not crate-captured
      (hard rule); what is pinned is the flushing/construction
      semantics the goldens observe.
   4. Precision corners: anyhow Debug chain rendering, clap
      error.exit stream assignment, Rust println broken-pipe
      panic shape + exit 101, process::exit forced app-server
      teardown, ssh_stdout redirect semantics, non-UTF8 argv
      classification, daemon feature extraction corners
      (imagegenext alias precedence, table toggle field, BTreeMap
      order), remote-control progress/flush wording.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   no network, login/dialogue or oracle work; minimum compile
   sanity only.  Wording/logic is semantic transcription of the
   upstream named per section.

   Reuse (ococ): lib/cli.ml, lib/platform.ml, lib/http_server.ml
   and sqrequest/ checked -- opencode/Bun shapes, no codex root
   dispatch, daemon, remote-control, TLS record or miniz wording;
   per the lion criterion nothing is carried verbatim.  In-library
   reuse: Codex_arg0 (decide/run_dispatch/scrub), Codex_clap +
   Codex_cli_spec (parse), Codex_completion (generate),
   Codex_cli_dispatch (guards + subcommand inventory),
   Codex_cli_daemon_helper_bodies (daemon JSON shapes),
   Codex_cli_codec_hash_primitives (SHA-256, RSA verify, bit writer,
   canonical codes), Codex_cli_tls_deflate_sandbox (deflate emission),
   Codex_cli_root_interpreter (root program, golden compare, miniz
   tokenisation).  New-write share: 100% of this module. *)

(* Split (2026-12-23, 2000-line file rule): the body moved
   verbatim into three semantic submodules --
   Codex_cli_main_driver (sections 1-6: precision corners,
   main() prologue/root driver, helper mains, daemon and
   remote-control entries), Codex_cli_tls_handshake_chain (sections
   7-9: TLS record/handshake, X.509 chain verification,
   HMAC/HKDF key schedule) and Codex_cli_miniz_flush_huffman
   (section 10: miniz flushing/Huffman + byte goldens) -- and
   this file is the facade re-exporting them via [include], so
   existing references (e.g. Codex_cli_parse.Executable_backend) are
   unchanged.  Code was only moved; no semantic change. *)

include Codex_cli_main_driver
include Codex_cli_tls_handshake_chain
include Codex_cli_miniz_flush_huffman
