(* Cli unit-test surface, nineteenth executable-pinning
   round (2026-12-27; upstream 52baeae).  Cli denominator
   447 closed 447/447 (round 14); adjacent utils/cli 28/28
   (round 15) and websocket-auth 14/14 (round 18), separate
   calibers, never mixed.  This round opens the execpolicy
   adjacent series (38: amend.rs 6, sandbox_migration 1,
   tests/basic.rs 31) and pins the amend + migration
   cluster plus the basic.rs dedupe case that exercises
   the same append body: 8 of 38 executable, remaining 30
   (basic.rs parser/engine cases).  Expectations are
   upstream semantics 1:1, assertions never loosened;
   negative neighbours and parameter differentials pinned
   (wildcard/scheme/whitespace hosts fail closed before
   any filesystem touch, exact-line dedupe, one-shot
   marker gate).  Lion classes: A pure host/line
   semantics; B real filesystem append/lock/migration;
   C/D none.  Skip count: 0. *)

open Codex_cli_parse

module E = Adjacent_crates

let counter = ref 0

let temp_dir () =
  incr counter;
  let base =
    Filename.temp_file
      (Printf.sprintf "occx-execpolicy-%d-" !counter)
      ""
  in
  Sys.remove base;
  Unix.mkdir base 0o700;
  base

let rec remove_tree path =
  match Unix.lstat path with
  | stats when stats.Unix.st_kind = Unix.S_DIR ->
      Array.iter
        (fun name ->
          if name <> "." && name <> ".." then
            remove_tree (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path
  | _ -> Sys.remove path
  | exception Unix.Unix_error _ -> ()

let with_temp f =
  let dir = temp_dir () in
  let result = try f dir with _ -> false in
  remove_tree dir;
  result

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents =
    really_input_string ic (in_channel_length ic)
  in
  close_in ic;
  contents

let exists path = Sys.file_exists path

let amend_err (result : (unit, E.amend_error) result) =
  match result with
  | Error e -> Some (E.amend_error_display e)
  | Ok () -> None

let echo_rule =
  "prefix_rule(pattern=[\"echo\", \"Hello, world!\"], \
   decision=\"allow\")\n"

let ls_rule =
  "prefix_rule(pattern=[\"ls\"], decision=\"allow\")"

let network_line =
  "network_rule(host=\"api.github.com\", \
   protocol=\"https\", decision=\"allow\", \
   justification=\"Allow https_connect access to \
   api.github.com\")\n"

let banned =
  [ [ "cmd.exe"; "/k" ]; [ "git" ]; [ "pwsh"; "-ec" ];
    [ "pwsh"; "-f" ] ]

let probes () =
  [
    (* amend.rs appends_rule_and_creates_directories *)
    ( "appends_rule_and_creates_directories",
      with_temp (fun tmp ->
          let policy =
            Filename.concat (Filename.concat tmp "rules")
              "default.rules"
          in
          E.blocking_append_allow_prefix_rule policy
            [ "echo"; "Hello, world!" ]
          = Ok ()
          && read_file policy = echo_rule) );
    (* amend.rs appends_rule_without_duplicate_newline *)
    ( "appends_rule_without_duplicate_newline",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          Unix.mkdir rules 0o755;
          let policy = Filename.concat rules "default.rules" in
          write_file policy (ls_rule ^ "\n");
          E.blocking_append_allow_prefix_rule policy
            [ "echo"; "Hello, world!" ]
          = Ok ()
          && read_file policy = ls_rule ^ "\n" ^ echo_rule) );
    (* amend.rs inserts_newline_when_missing_before_append *)
    ( "inserts_newline_when_missing_before_append",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          Unix.mkdir rules 0o755;
          let policy = Filename.concat rules "default.rules" in
          write_file policy ls_rule;
          E.blocking_append_allow_prefix_rule policy
            [ "echo"; "Hello, world!" ]
          = Ok ()
          && read_file policy = ls_rule ^ "\n" ^ echo_rule) );
    (* amend.rs appends_network_rule: host lowercased *)
    ( "appends_network_rule",
      with_temp (fun tmp ->
          let policy =
            Filename.concat (Filename.concat tmp "rules")
              "default.rules"
          in
          E.blocking_append_network_rule policy
            ~host:"Api.GitHub.com" ~protocol:E.Https
            ~decision:E.Allow
            ~justification:
              (Some
                 "Allow https_connect access to \
                  api.github.com")
          = Ok ()
          && read_file policy = network_line) );
    (* amend.rs appends_prefix_and_network_rules *)
    ( "appends_prefix_and_network_rules",
      with_temp (fun tmp ->
          let policy =
            Filename.concat (Filename.concat tmp "rules")
              "default.rules"
          in
          E.blocking_append_allow_prefix_rule policy [ "curl" ]
          = Ok ()
          && E.blocking_append_network_rule policy
               ~host:"api.github.com" ~protocol:E.Https
               ~decision:E.Allow
               ~justification:
                 (Some
                    "Allow https_connect access to \
                     api.github.com")
             = Ok ()
          && read_file policy
             = "prefix_rule(pattern=[\"curl\"], \
                decision=\"allow\")\n"
               ^ network_line) );
    (* amend.rs rejects_wildcard_network_rule_host, exact
       error, and no directory/file is created *)
    ( "rejects_wildcard_network_rule_host",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          let policy = Filename.concat rules "default.rules" in
          amend_err
            (E.blocking_append_network_rule policy
               ~host:"*.example.com" ~protocol:E.Https
               ~decision:E.Allow ~justification:None)
          = Some
              "invalid network rule: invalid rule: \
               network_rule host must be a specific host; \
               wildcards are not allowed"
          && not (exists rules)) );
    (* basic.rs append_allow_prefix_rule_dedupes_existing_rule *)
    ( "append_allow_prefix_rule_dedupes_existing_rule",
      with_temp (fun tmp ->
          let policy =
            Filename.concat (Filename.concat tmp "rules")
              "default.rules"
          in
          E.blocking_append_allow_prefix_rule policy
            [ "python3" ]
          = Ok ()
          && E.blocking_append_allow_prefix_rule policy
               [ "python3" ]
             = Ok ()
          && read_file policy
             = "prefix_rule(pattern=[\"python3\"], \
                decision=\"allow\")\n") );
    (* sandbox_migration removes_banned_allow_rules_once *)
    ( "removes_banned_allow_rules_once",
      with_temp (fun home ->
          let rules = Filename.concat home "rules" in
          Unix.mkdir rules 0o755;
          let policy = Filename.concat rules "default.rules" in
          write_file policy
            "prefix_rule(pattern=[\"git\"], \
             decision=\"allow\")\n\
             prefix_rule(pattern=[\"git\"], \
             decision=\"prompt\")\n\
             prefix_rule(pattern=[\"git\"], \
             decision=\"deny\")\n\
             prefix_rule(pattern=[\"git\", \"status\"], \
             decision=\"allow\")\n\
             prefix_rule(pattern=[\"CMD.EXE\", \"/K\"], \
             decision=\"allow\")\n\
             prefix_rule(pattern=[\"PWSH\", \"-EC\"], \
             decision=\"allow\")\n\
             prefix_rule(pattern=[\"PwSh\", \"-F\"], \
             decision=\"allow\")\n\
             network_rule(host=\"api.github.com\", \
             protocol=\"https\", decision=\"allow\")\n";
          E.prefix_rule_migration home policy banned = Ok ()
          && read_file policy
             = "prefix_rule(pattern=[\"git\"], \
                decision=\"prompt\")\n\
                prefix_rule(pattern=[\"git\"], \
                decision=\"deny\")\n\
                prefix_rule(pattern=[\"git\", \"status\"], \
                decision=\"allow\")\n\
                network_rule(host=\"api.github.com\", \
                protocol=\"https\", decision=\"allow\")\n"
          && read_file
               (Filename.concat home ".sandbox_migration")
             = "v1\n"
          &&
          let post =
            "prefix_rule(pattern=[\"git\"], \
             decision=\"allow\")\n"
          in
          write_file policy post;
          E.prefix_rule_migration home policy banned = Ok ()
          && read_file policy = post) );
    (* empty prefix fails before any filesystem touch *)
    ( "empty_prefix_rejected_without_touching_fs",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          let policy = Filename.concat rules "default.rules" in
          amend_err
            (E.blocking_append_allow_prefix_rule policy [])
          = Some "prefix rule requires at least one token"
          && not (exists rules)) );
    (* serde_json token escaping: quote, backslash,
       newline, backspace, formfeed, other control,
       non-ASCII kept readable *)
    ( "prefix_tokens_serde_escaped",
      with_temp (fun tmp ->
          let policy =
            Filename.concat (Filename.concat tmp "rules")
              "default.rules"
          in
          E.blocking_append_allow_prefix_rule policy
            [ "a\"b"; "c\\d"; "e\nf"; "\x08\x0c\x01";
              "caf\xc3\xa9" ]
          = Ok ()
          && read_file policy
             = "prefix_rule(pattern=[\"a\\\"b\", \"c\\\\d\", \
                \"e\\nf\", \"\\b\\f\\u0001\", \
                \"caf\xc3\xa9\"], decision=\"allow\")\n") );
    (* dedupe sees through CRLF line endings (Rust lines) *)
    ( "dedupe_crlf_seed_is_noop",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          Unix.mkdir rules 0o755;
          let policy = Filename.concat rules "default.rules" in
          write_file policy (ls_rule ^ "\r\n");
          E.blocking_append_allow_prefix_rule policy [ "ls" ]
          = Ok ()
          && read_file policy = ls_rule ^ "\r\n") );
    (* non-UTF8 policy file fails closed on append *)
    ( "append_non_utf8_policy_fails_closed",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          Unix.mkdir rules 0o755;
          let policy = Filename.concat rules "default.rules" in
          write_file policy "\xff\xfe\n";
          amend_err
            (E.blocking_append_allow_prefix_rule policy
               [ "ls" ])
          = Some
              (Printf.sprintf
                 "failed to read policy file %s: stream did \
                  not contain valid UTF-8"
                 policy)
          && read_file policy = "\xff\xfe\n") );
    (* parent shapes: root has no parent, bare filename
       parent "" fails create_dir, missing grandparent
       fails single-level create_dir, parent-as-file
       tolerates EEXIST then fails open ENOTDIR *)
    ( "append_parent_shapes",
      with_temp (fun tmp ->
          amend_err
            (E.blocking_append_allow_prefix_rule "/" [ "ls" ])
          = Some "policy path has no parent: /"
          && amend_err
               (E.blocking_append_allow_prefix_rule
                  "default.rules" [ "ls" ])
             = Some
                 "failed to create policy directory : No \
                  such file or directory (os error 2)"
          &&
          let deep =
            Filename.concat
              (Filename.concat (Filename.concat tmp "a") "b")
              "default.rules"
          in
          (match
             amend_err
               (E.blocking_append_allow_prefix_rule deep
                  [ "ls" ])
           with
           | Some msg ->
               String.starts_with
                 ~prefix:"failed to create policy directory "
                 msg
               && not (exists (Filename.concat tmp "a"))
           | None -> false)
          &&
          let file_parent = Filename.concat tmp "afile" in
          write_file file_parent "x";
          match
            amend_err
              (E.blocking_append_allow_prefix_rule
                 (Filename.concat file_parent "default.rules")
                 [ "ls" ])
          with
          | Some msg ->
              String.starts_with
                ~prefix:"failed to open policy file " msg
          | None -> false) );
    (* advisory lock: a child process holding the lock
       delays the append until release *)
    ( "append_waits_for_advisory_lock",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          Unix.mkdir rules 0o755;
          let policy = Filename.concat rules "default.rules" in
          write_file policy (ls_rule ^ "\n");
          let ready = Filename.concat tmp "ready" in
          match Unix.fork () with
          | 0 ->
              let fd =
                Unix.openfile policy [ Unix.O_RDWR ] 0
              in
              Unix.lockf fd Unix.F_LOCK 0;
              write_file ready "1";
              Unix.sleepf 0.6;
              Unix.close fd;
              Unix._exit 0
          | pid ->
              let rec wait_ready tries =
                exists ready
                || (tries > 0
                   && (Unix.sleepf 0.02;
                       wait_ready (tries - 1)))
              in
              let ready_ok = wait_ready 100 in
              let started = Unix.gettimeofday () in
              let result =
                E.blocking_append_allow_prefix_rule policy
                  [ "echo" ]
              in
              let elapsed = Unix.gettimeofday () -. started in
              let _, status = Unix.waitpid [] pid in
              ready_ok && result = Ok () && elapsed >= 0.3
              && status = Unix.WEXITED 0
              && read_file policy
                 = ls_rule
                   ^ "\nprefix_rule(pattern=[\"echo\"], \
                      decision=\"allow\")\n") );
    (* normalize_network_rule_host differential table *)
    ( "normalize_host_table",
      let ok raw expected =
        E.normalize_network_rule_host raw = Ok expected
      in
      let err raw needle =
        match E.normalize_network_rule_host raw with
        | Error msg ->
            let n = String.length needle in
            let rec go i =
              i + n <= String.length msg
              && (String.sub msg i n = needle || go (i + 1))
            in
            go 0
        | Ok _ -> false
      in
      ok "Api.GitHub.com" "api.github.com"
      && ok " example.com. " "example.com"
      && ok "example.com..." "example.com"
      && ok "example.com:443" "example.com"
      && ok "[::1]:8080" "::1" && ok "[::1]" "::1"
      && ok "[2001:DB8::1]" "2001:db8::1"
      && ok "::1" "::1"
      (* single-colon non-numeric port and empty candidate
         are kept verbatim upstream *)
      && ok "example.com:abc" "example.com:abc"
      && ok "example.com:" "example.com:"
      && ok ":443" ":443"
      && ok "\xc2\xa0example.com\xc2\xa0" "example.com"
      && err "" "host cannot be empty"
      && err "   " "host cannot be empty"
      && err "..." "host cannot be empty"
      && err "*" "wildcards are not allowed"
      && err "x.*.com" "wildcards are not allowed"
      && err "https://example.com" "without scheme or path"
      && err "example.com/path" "without scheme or path"
      && err "example.com?x" "without scheme or path"
      && err "example.com#x" "without scheme or path"
      && err "[::1" "invalid bracketed IPv6 literal"
      && err "[::1]x" "unsupported suffix: [::1]x"
      && err "[::1]:" "unsupported suffix"
      && err "exa mple.com" "cannot contain whitespace"
      && err "exa\xc2\xa0mple.com"
           "cannot contain whitespace" );
    (* network guard order: host, justification, decision;
       forbidden serialises deny, prompt-user rejected,
       protocol strings, justification omitted when None *)
    ( "network_guard_order_and_decisions",
      with_temp (fun tmp ->
          let rules = Filename.concat tmp "rules" in
          let policy = Filename.concat rules "default.rules" in
          let append ~host ~decision ~justification =
            E.blocking_append_network_rule policy ~host
              ~protocol:E.Https ~decision ~justification
          in
          (match
             amend_err
               (append ~host:"*.example.com"
                  ~decision:E.Prompt_user
                  ~justification:(Some "  "))
           with
           | Some msg ->
               String.ends_with
                 ~suffix:"wildcards are not allowed" msg
           | None -> false)
          && amend_err
               (append ~host:"example.com"
                  ~decision:E.Prompt_user
                  ~justification:(Some "  "))
             = Some
                 "invalid network rule: justification \
                  cannot be empty"
          && amend_err
               (append ~host:"example.com"
                  ~decision:E.Prompt_user
                  ~justification:(Some "why"))
             = Some
                 "invalid network rule: prompt-user is only \
                  supported in managed command rules"
          && not (exists rules)
          && E.blocking_append_network_rule policy
               ~host:"example.com" ~protocol:E.Socks5_udp
               ~decision:E.Forbidden ~justification:None
             = Ok ()
          && E.blocking_append_network_rule policy
               ~host:"example.org" ~protocol:E.Http
               ~decision:E.Prompt ~justification:None
             = Ok ()
          && E.blocking_append_network_rule policy
               ~host:"example.net" ~protocol:E.Socks5_tcp
               ~decision:E.Allow ~justification:None
             = Ok ()
          && read_file policy
             = "network_rule(host=\"example.com\", \
                protocol=\"socks5_udp\", \
                decision=\"deny\")\n\
                network_rule(host=\"example.org\", \
                protocol=\"http\", decision=\"prompt\")\n\
                network_rule(host=\"example.net\", \
                protocol=\"socks5_tcp\", \
                decision=\"allow\")\n") );
    (* strip strictness: JSON escapes count, spacing inside
       the pattern counts, anything outside the exact
       prefix/suffix shape is kept *)
    ( "strip_banned_strictness",
      let strip contents =
        E.strip_banned_allow_rules contents banned
      in
      let keep = "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n" in
      strip
        ("prefix_rule(pattern=[\"\\u0067it\"], \
          decision=\"allow\")\n"
        ^ keep)
      = keep
      && strip
           ("prefix_rule(pattern=[ \"git\" ], \
             decision=\"allow\")\n"
           ^ keep)
         = keep
      && strip
           ("prefix_rule(pattern=[\"git\"], \
             decision=\"allow\") \n"
           ^ keep)
         <> keep
      && strip
           ("prefix_rule(pattern=[\"git\"], \
             decision = \"allow\")\n"
           ^ keep)
         <> keep
      && strip
           ("prefix_rule(pattern=[\"git\",], \
             decision=\"allow\")\n"
           ^ keep)
         <> keep
      && strip
           ("prefix_rule(pattern=['git'], \
             decision=\"allow\")\n"
           ^ keep)
         <> keep
      && strip
           ("prefix_rule(pattern=[\"git\" \"status\"], \
             decision=\"allow\")\n"
           ^ keep)
         <> keep
      && strip
           ("prefix_rule(pattern=[\"\\ud800\"], \
             decision=\"allow\")\n"
           ^ keep)
         <> keep
      && strip
           ("prefix_rule(pattern=[\"git\"], \
             decision=\"allow\", justification=\"x\")\n"
           ^ keep)
         <> keep
      (* CRLF banned line and final line without newline *)
      && strip
           ("prefix_rule(pattern=[\"git\"], \
             decision=\"allow\")\r\n"
           ^ keep)
         = keep
      && strip
           (keep
           ^ "prefix_rule(pattern=[\"GIT\"], \
              decision=\"allow\")")
         = keep
      (* banned list itself is case-folded *)
      && E.strip_banned_allow_rules
           ("prefix_rule(pattern=[\"git\"], \
             decision=\"allow\")\n"
           ^ keep)
           [ [ "GIT" ] ]
         = keep
      && E.strip_banned_allow_rules keep [] = keep );
    (* migration: missing policy and missing home still
       create home + marker; unchanged policy not rewritten *)
    ( "migration_missing_and_unchanged",
      with_temp (fun tmp ->
          let home = Filename.concat tmp "home" in
          let policy =
            Filename.concat
              (Filename.concat home "rules") "default.rules"
          in
          E.prefix_rule_migration home policy banned = Ok ()
          && read_file
               (Filename.concat home ".sandbox_migration")
             = "v1\n"
          && not (exists policy))
      && with_temp (fun home ->
             let policy = Filename.concat home "default.rules" in
             write_file policy (ls_rule ^ "\n");
             Unix.utimes policy 1000000.0 1000000.0;
             E.prefix_rule_migration home policy banned
             = Ok ()
             && (Unix.stat policy).Unix.st_mtime = 1000000.0
             && read_file policy = ls_rule ^ "\n") );
    (* migration failures: non-UTF8 policy errors with no
       marker; pre-existing marker (even a directory)
       gates everything; home-as-file surfaces ENOTDIR
       from try_exists before touching the policy *)
    ( "migration_failure_shapes",
      with_temp (fun home ->
          let policy = Filename.concat home "default.rules" in
          write_file policy "\xff\xfe\n";
          E.prefix_rule_migration home policy banned
          = Error "stream did not contain valid UTF-8"
          && not
               (exists
                  (Filename.concat home ".sandbox_migration")))
      && with_temp (fun home ->
             let policy = Filename.concat home "default.rules" in
             let git_rule =
               "prefix_rule(pattern=[\"git\"], \
                decision=\"allow\")\n"
             in
             write_file policy git_rule;
             Unix.mkdir
               (Filename.concat home ".sandbox_migration")
               0o755;
             E.prefix_rule_migration home policy banned
             = Ok ()
             && read_file policy = git_rule)
      && with_temp (fun tmp ->
             let home = Filename.concat tmp "afile" in
             write_file home "x";
             let policy = Filename.concat tmp "default.rules" in
             let git_rule =
               "prefix_rule(pattern=[\"git\"], \
                decision=\"allow\")\n"
             in
             write_file policy git_rule;
             (match
                E.prefix_rule_migration home policy banned
              with
              | Error msg ->
                  String.ends_with
                    ~suffix:"(os error 20)" msg
              | Ok () -> false)
             && read_file policy = git_rule) );
  ]
