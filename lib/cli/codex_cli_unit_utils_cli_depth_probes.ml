(* Cli unit-test surface, seventeenth executable-pinning round
   (2026-12-27; upstream 52baeae).  The cli denominator 447
   closed 447/447 in round 14 and the adjacent utils/cli unit
   tests closed 28/28 in round 15 (separate calibers, never
   mixed, no cross-track sum); round 16 probed the typed flag
   surface.  This round depth-probes the utils/cli production
   files that carry ZERO upstream unit tests and so were never
   in either denominator: terminal_text.rs
   (sanitize_terminal_text, both occx copies differentially),
   cloud_options.rs (CloudOptions::validate / inherit through
   exec startup), conversation_flag.rs (apply/select warning
   and value rendering), server_startup.rs (apply warnings,
   warn_about_server_options, credential_stores, startup_path).
   Expectations are upstream semantics 1:1; assertions never
   loosened to pass.  Lion classes: A pure semantics
   throughout; B/C/D none in cluster (invalid UTF-8 input is
   outside the upstream &str domain: pinned only for copy
   agreement and ASCII never being swallowed).  Skip count: 0. *)

open Codex_cli_parse

module U = Utils_options
module E = Exec_run_logic

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let parsed argv = match parse argv with Parsed m -> Some m | _ -> None

let opts argv =
  match parsed argv with
  | Some m -> Some (exec_options_of_matches m)
  | None -> None

(* exec startup with all effects succeeding (same harness shape
   as the transcription probes): a guard rejection is Exec_exit 1
   with the upstream wording; acceptance proceeds. *)
let startup argv =
  let log = ref [] in
  let fx : Subcommand_driver.exec_effects =
    {
      print_err = (fun s -> log := s :: !log);
      stdin_is_terminal = (fun () -> true);
      read_stdin = (fun () -> Ok "");
      load_config = (fun _ -> Ok []);
      login_restrictions = (fun () -> Ok ());
      in_git_repo = (fun ~cwd:_ -> true);
      auth_ready = (fun () -> Ok ());
    }
  in
  match parsed argv with
  | None -> `Parse_error
  | Some m -> (
      match Subcommand_driver.run_exec_startup fx m with
      | Subcommand_driver.Exec_exit code ->
          `Exit (code, String.concat "" (List.rev !log))
      | Subcommand_driver.Exec_proceed { prompt; _ } -> `Proceed prompt)

let exits_with argv substr =
  match startup argv with
  | `Exit (1, text) -> contains text substr
  | _ -> false

let proceeds argv =
  match startup argv with `Proceed _ -> true | _ -> false

let nil_uuid = "00000000-0000-0000-0000-000000000000"

(* Both sanitize copies must agree with upstream on every case:
   the utils/cli copy and the exec human-output copy. *)
let sanitizes input expected =
  U.sanitize_terminal_text input = expected
  && E.sanitize_terminal_text input = expected

let flag_of_key key =
  List.find (fun f -> f.U.cf_key = key) U.conversation_flags

let usage_of raw =
  match U.override_usage_capture raw with Ok u -> Some u | Error _ -> None

let probes () =
  [
    (* ---- terminal_text.rs: CSI ---- *)
    ( "sanitize csi private params and final byte range",
      sanitizes "a\x1b[?25lb" "ab"
      && sanitizes "a\x1b[1;2H b" "a b"
      (* final byte is exactly @..~ : @ and ~ terminate *)
      && sanitizes "a\x1b[31@b" "ab"
      && sanitizes "a\x1b[31~b" "ab"
      (* DEL is not a final byte: consumed through the m *)
      && sanitizes "a\x1b[31\x7fmb" "ab"
      (* intermediate space then final q (cursor style) *)
      && sanitizes "a\x1b[2 qb" "ab" );
    ( "sanitize unterminated csi drops the rest",
      sanitizes "keep\x1b[31" "keep"
      && sanitizes "keep\x1b[" "keep"
      (* the final-byte search crosses controls: \n is eaten,
         b is the final byte, only c survives *)
      && sanitizes "a\x1b[\nbc" "ac"
      (* negative neighbour: plain text untouched *)
      && sanitizes "plain [31m text" "plain [31m text" );
    ( "sanitize c1 csi introducer",
      sanitizes "\xc2\x9b31mred\xc2\x9b0m" "red"
      && sanitizes "keep\xc2\x9b31" "keep"
      && sanitizes "a\xc2\x9b?25lb" "ab" );
    (* ---- terminal_text.rs: OSC 8 ---- *)
    ( "sanitize osc8 bel st and c1 terminators keep visible text",
      sanitizes
        "a\x1b]8;;https://example.com\x07link\x1b]8;;\x07b" "alinkb"
      && sanitizes "a\x1b]8;;u\x1b\\link\x1b]8;;\x1b\\b" "alinkb"
      && sanitizes "a\x1b]8;;u\xc2\x9clink\x1b]8;;\xc2\x9cb" "alinkb"
      (* C1 OSC introducer U+009D *)
      && sanitizes "a\xc2\x9d8;;u\x07link\xc2\x9d8;;\x07b" "alinkb"
      (* literal URL between the pair stays visible upstream *)
      && sanitizes "\x1b]8;;u\x07https://example.com\x1b]8;;\x07"
           "https://example.com" );
    ( "sanitize unterminated osc8 drops rest incl at exact end",
      sanitizes "keep\x1b]8;;https://example.com" "keep"
      && sanitizes "keep\x1b]8;;visible" "keep"
      (* introducer at the exact end of input still opens OSC 8 *)
      && sanitizes "keep\x1b]8;" "keep"
      && sanitizes "keep\xc2\x9d8;" "keep"
      (* an ESC not followed by backslash does not close it *)
      && sanitizes "a\x1b]8;;u\x1bXlink\x07b" "ab" );
    ( "sanitize non-osc8 escapes drop only the control char",
      (* upstream special-cases only CSI and OSC 8: a window
         title OSC loses ESC and BEL, the payload stays visible *)
      sanitizes "a\x1b]0;title\x07b" "a]0;titleb"
      && sanitizes "a\x1b]8b" "a]8b"
      && sanitizes "a\x1b\\b" "a\\b"
      && sanitizes "a\x1bb" "ab"
      && sanitizes "keep\x1b" "keep"
      (* DCS payload is not special-cased upstream either *)
      && sanitizes "a\x1bPz$rb\x1b\\c" "aPz$rb\\c" );
    ( "sanitize controls dropped tab newline kept",
      sanitizes "a\x00\x08\x0b\x0c\x0db" "ab"
      && sanitizes "a\tb\nc" "a\tb\nc"
      && sanitizes "a\x7fb" "ab"
      (* C1 controls U+0080, U+0085 (NEL), U+009F *)
      && sanitizes "a\xc2\x80b\xc2\x85c\xc2\x9fd" "abcd" );
    ( "sanitize multibyte text preserved verbatim",
      sanitizes "caf\xc3\xa9 \xe4\xb8\xad\xe6\x96\x87 \
                 \xf0\x9f\xa6\xa1"
        "caf\xc3\xa9 \xe4\xb8\xad\xe6\x96\x87 \xf0\x9f\xa6\xa1"
      && sanitizes "\x1b[31m\xe4\xb8\xad\x1b[0m" "\xe4\xb8\xad"
      (* continuation bytes in 0x80..0x9F are not C1 controls:
         U+0100 is C4 80 and must survive whole *)
      && sanitizes "a\xc4\x80b" "a\xc4\x80b" );
    ( "sanitize copies agree on invalid utf8 ascii not swallowed",
      (* outside the upstream &str domain (D): the two copies
         must still agree and never eat following ASCII *)
      sanitizes "a\xc2Ab" "a\xc2Ab"
      && sanitizes "a\xe2(b" "a\xe2(b"
      (* a raw 0x85 byte is a lone C1 control; a raw 0x9B is
         the CSI introducer and eats the final byte, exactly
         as U+009B does upstream *)
      && sanitizes "a\x85b" "ab"
      && sanitizes "a\x9bb" "a"
      && sanitizes "a\xffb" "a\xffb" );
    (* ---- cloud_options.rs: validate allowlist ---- *)
    ( "cloud validate allowlist exact keys proceed",
      List.for_all
        (fun kv -> proceeds [ "exec"; "--cloud"; "-c"; kv; "hello" ])
        [
          "model=gpt-x";
          "forced_login_method=chatgpt";
          "forced_chatgpt_workspace_id=ws-1";
          "cli_auth_credentials_store=file";
          "features.tui_multi_backend=true";
          "tui.theme=dark";
          "tui.notifications=true";
        ]
      (* differential: one character more is a different key *)
      && exits_with
           [ "exec"; "--cloud"; "-c"; "modelx=gpt-x"; "hello" ]
           "--cloud cannot enforce the local config override modelx" );
    ( "cloud validate allowlist neighbours rejected by name",
      List.for_all
        (fun (kv, key) ->
          exits_with
            [ "exec"; "--cloud"; "-c"; kv; "hello" ]
            ("--cloud cannot enforce the local config override " ^ key))
        [
          ("tui=dark", "tui");
          ("tui2.theme=dark", "tui2.theme");
          ("TUI.theme=dark", "TUI.theme");
          ("model.name=gpt-x", "model.name");
          ( "features.tui_multi_backend.enabled=true",
            "features.tui_multi_backend.enabled" );
          ("sandbox_mode=read-only", "sandbox_mode");
        ]
      (* negative neighbour: the tui. prefix itself passes *)
      && proceeds [ "exec"; "--cloud"; "-c"; "tui.x=1"; "hello" ] );
    ( "cloud validate first rejected override is named",
      exits_with
        [
          "exec"; "--cloud"; "-c"; "tui.theme=dark"; "-c";
          "sandbox_mode=read-only"; "-c"; "approval_policy=never";
          "hello";
        ]
        "--cloud cannot enforce the local config override sandbox_mode"
      && exits_with
           [
             "exec"; "--cloud"; "-c"; "approval_policy=never"; "-c";
             "sandbox_mode=read-only"; "hello";
           ]
           "--cloud cannot enforce the local config override \
            approval_policy" );
    ( "cloud validate canonicalised legacy key named canonically",
      (* parse_overrides canonicalises use_legacy_landlock to
         features.use_legacy_landlock before validate sees it *)
      exits_with
        [ "exec"; "--cloud"; "-c"; "use_legacy_landlock=true"; "hello" ]
        "--cloud cannot enforce the local config override \
         features.use_legacy_landlock"
      && exits_with
           [
             "exec"; "--cloud"; "-c";
             "features.use_legacy_landlock=true"; "hello";
           ]
           "--cloud cannot enforce the local config override \
            features.use_legacy_landlock" );
    ( "cloud validate malformed override errors not ignored",
      (* parse_overrides errors propagate out of validate *)
      exits_with
        [ "exec"; "--cloud"; "-c"; "sandbox_mode"; "hello" ]
        "Error: Invalid override (missing '='): sandbox_mode"
      && exits_with
           [ "exec"; "--cloud"; "-c"; "=read-only"; "hello" ]
           "Empty key in override: =read-only"
      (* order: local-option rejection precedes override parsing *)
      && exits_with
           [ "exec"; "--cloud"; "--oss"; "-c"; "sandbox_mode"; "hello" ]
           "--cloud cannot apply local provider, profile, permission, \
            or worktree options"
      (* differential: without cloud the same malformed
         override surfaces through the config-parse channel,
         not validate's bare anyhow message *)
      && exits_with
           [ "exec"; "-c"; "sandbox_mode"; "hello" ]
           "Error parsing -c overrides: Invalid override" );
    ( "cloud validate saved settings resume scope",
      (* resume: env/model managed by cloud; other allowlisted
         overrides still fine *)
      proceeds
        [
          "exec"; "resume"; "--cloud"; "-c"; "tui.theme=dark";
          nil_uuid; "hello";
        ]
      && exits_with
           [
             "exec"; "resume"; "--cloud"; "-c"; "model=gpt-x";
             nil_uuid; "hello";
           ]
           "Cloud manages the environment and model when you resume \
            or fork"
      (* fresh prompt: the same model override is allowed *)
      && proceeds [ "exec"; "--cloud"; "-c"; "model=gpt-x"; "hello" ] );
    ( "cloud validate env trimming and requires cloud",
      exits_with
        [ "exec"; "--cloud"; "--env"; "   "; "hello" ]
        "--env requires a saved environment ID"
      && exits_with
           [ "exec"; "--env"; "saved"; "hello" ] "--env requires --cloud"
      && proceeds [ "exec"; "--cloud"; "--env"; " saved "; "hello" ] );
    ( "cloud inherit root exec merging",
      (* root --cloud + exec --env, root --env + exec --cloud,
         and root pair alone all enable cloud with the env *)
      (match opts [ "--cloud"; "--env"; "root-env"; "exec"; "hello" ] with
       | Some o -> o.cloud && o.cloud_env = Some "root-env"
       | None -> false)
      && (match opts [ "--env"; "root-env"; "exec"; "--cloud"; "hello" ]
          with
          | Some o -> o.cloud && o.cloud_env = Some "root-env"
          | None -> false)
      && (match opts [ "--cloud"; "exec"; "--env"; "exec-env"; "hello" ]
          with
          | Some o -> o.cloud && o.cloud_env = Some "exec-env"
          | None -> false)
      (* differential: an exec env wins over the root env *)
      && (match
            opts
              [
                "--cloud"; "--env"; "root-env"; "exec"; "--env";
                "exec-env"; "hello";
              ]
          with
          | Some o -> o.cloud && o.cloud_env = Some "exec-env"
          | None -> false)
      && proceeds [ "--cloud"; "--env"; "root-env"; "exec"; "hello" ] );
    (* ---- conversation_flag.rs ---- *)
    ( "conversation flag apply warns only when legacy key used",
      match usage_of [ "service_tier=fast" ] with
      | None -> false
      | Some used ->
          let warning, raw =
            U.conversation_flag_apply used (flag_of_key "service_tier")
              (Some (U.TString "fast")) []
          in
          warning
          = Some
              "Warning: -c/--config for service_tier is deprecated. \
               Use --service-tier <TIER>."
          && raw = [ "service_tier=\"fast\"" ]
          (* differential: same flag, legacy key not used *)
          && (match usage_of [ "model=gpt-x" ] with
              | None -> false
              | Some unused ->
                  let warning, raw =
                    U.conversation_flag_apply unused
                      (flag_of_key "service_tier")
                      (Some (U.TString "fast")) []
                  in
                  warning = None && raw = [ "service_tier=\"fast\"" ]) );
    ( "conversation flag apply none value warns but pushes nothing",
      match usage_of [ "agents.enabled=true" ] with
      | None -> false
      | Some used ->
          let warning, raw =
            U.conversation_flag_apply used (flag_of_key "agents.enabled")
              None [ "model=gpt-x" ]
          in
          warning
          = Some
              "Warning: -c/--config for agents.enabled is deprecated. \
               Use --subagents or --no-subagents."
          && raw = [ "model=gpt-x" ]
          (* typed value appends after existing overrides *)
          && (let _, raw =
                U.conversation_flag_apply used
                  (flag_of_key "agents.enabled") (Some (U.TBool false))
                  [ "model=gpt-x" ]
              in
              raw = [ "model=gpt-x"; "agents.enabled=false" ]) );
    ( "conversation flag value rendering is toml display",
      (* upstream format is key={toml Value}: strings quoted with
         TOML escapes, non-ASCII kept readable, bool bare *)
      (match usage_of [ "model=gpt-x" ] with
       | None -> false
       | Some unused ->
           let render v =
             snd
               (U.conversation_flag_apply unused
                  (flag_of_key "service_tier") (Some v) [])
           in
           render (U.TString "caf\xc3\xa9")
           = [ "service_tier=\"caf\xc3\xa9\"" ]
           && render (U.TString "a\"b\\c\nd")
              = [ "service_tier=\"a\\\"b\\\\c\\nd\"" ]
           && render (U.TBool true) = [ "service_tier=true" ]
           && render (U.TFloat 1.0) = [ "service_tier=1.0" ]
           && render (U.TFloat infinity) = [ "service_tier=inf" ]) );
    ( "conversation flag table keys and usages frozen",
      U.conversation_flag_keys
      = [
          "agents.enabled";
          "approvals_reviewer";
          "memories.use_memories";
          "model";
          "model_reasoning_effort";
          "model_reasoning_summary";
          "model_verbosity";
          "service_tier";
          "web_search";
        ]
      (* the bare model key carries no flag usage upstream *)
      && (flag_of_key "model").U.cf_usage = "" );
    (* ---- server_startup.rs ---- *)
    ( "server startup apply warnings options order not raw order",
      let options =
        List.map
          (fun (k, f) -> (k, f, None))
          (U.server_startup_options ~local_dev_build:false)
      in
      U.server_startup_apply_warnings
        [ "model_provider=oss"; "log_dir=/tmp/x" ] options
      = [
          "-c/--config for log_dir is deprecated. Use --log-dir <DIR>.";
          "-c/--config for model_provider is deprecated. Use \
           --model-provider <ID>.";
        ]
      (* duplicates warn once; spaced keys match; no-= and
         near-miss keys do not *)
      && U.server_startup_apply_warnings
           [
             " log_dir = /tmp/x"; "log_dir=/tmp/y"; "log_dir";
             "log_dirx=/tmp/z";
           ]
           options
         = [
             "-c/--config for log_dir is deprecated. Use --log-dir \
              <DIR>.";
           ]
      && U.server_startup_apply_warnings [] options = [] );
    ( "server startup local dev guidance differential",
      let guidance local_dev =
        List.assoc "cli_auth_credentials_store"
          (U.server_startup_options ~local_dev_build:local_dev)
      in
      guidance false = "--auth-credentials-store <STORE>"
      && contains (guidance true) "development build"
      && U.credential_store_values ~local_dev_build:false
         = [ "file"; "keyring"; "auto"; "ephemeral" ]
      && U.credential_store_values ~local_dev_build:true
         = [ "file"; "auto"; "ephemeral" ] );
    ( "server startup path tilde component semantics",
      (* Path::starts_with("~") is component-wise upstream:
         ~ and ~/... pass through, ~user/... absolutizes *)
      U.startup_path_decision "~" = `Passthrough "~"
      && U.startup_path_decision "~/logs" = `Passthrough "~/logs"
      && U.startup_path_decision "~user/logs" = `Absolutize "~user/logs"
      && U.startup_path_decision "relative/logs"
         = `Absolutize "relative/logs"
      && U.startup_path_decision "/abs/logs" = `Absolutize "/abs/logs" );
    ( "server startup warn lines path and catalog wording",
      match
        usage_of [ "log_dir=/tmp/x"; "model_catalog_json=/tmp/c.json" ]
      with
      | None -> false
      | Some usage -> (
          match U.warn_about_server_options_lines usage with
          | [ log_line; catalog_line ] ->
              contains log_line
                "Warning: -c/--config for log_dir is deprecated. Set \
                 log_dir in config.toml on the client or server"
              && contains log_line
                   "Use an absolute path to keep the same location."
              && contains catalog_line
                   "A trusted project's catalog takes precedence over \
                    --profile NAME."
              && contains catalog_line
                   "Use an absolute path to keep the same location."
          | _ -> false)
      (* non-path key gets no path hint *)
      && (match usage_of [ "model_provider=oss" ] with
          | None -> false
          | Some usage -> (
              match U.warn_about_server_options_lines usage with
              | [ line ] ->
                  contains line "Restart a shared server"
                  && not (contains line "absolute path")
              | _ -> false)) );
  ]
