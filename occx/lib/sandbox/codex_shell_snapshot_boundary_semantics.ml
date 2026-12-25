(* Shell-snapshot capture / credential / restore boundary
   semantics, completeness deepening round 70 (sandbox line).

   Upstream: shell-command/src/shell_snapshot_{capture,
   credentials,exports,literals,render,restore}.rs at 52baeae
   -- CapturedSnapshot::parse (NUL record framing, POSIX
   startup marker, sh declaration environment, tied-array
   decoding through literals::literal_word_bytes),
   prepare_snapshot_credentials (credential-alias detection,
   dummy splicing, tied-array element checks, final literal
   sweep), render / render_script / Value::render quoting,
   and build_brokered_credential_exports.  Earlier rounds
   transcribed the snapshot surface (round 18 restore seam,
   literals CST projection); this round re-embodies the
   boundary algebra under upstream names, cross-checking
   production Codex_shell_snapshot on shared scenarios.  No
   shell is spawned and no snapshot is sourced here; the
   broker virtualizer and literal-word sweep enter as the
   same injected seams upstream uses.

   52 bodies: capture parse 12 (bash framing exact, missing
   marker, incomplete export record, invalid UTF-8 aliases,
   invalid UTF-8 key with lossy source, thread/tool exports
   omitted, sh declaration environment filtering, sh value
   quoting injection, sh startup marker, startup marker
   ignored for bash, PowerShell/Cmd refused, state prefix
   stripped with raw environment kept), tied-array literal
   decoding 12 (basic values, explicit separator, tab
   separated declaration, mid-word expansion, command
   substitution, ANSI-C element, ANSI-C concatenation,
   dollar-double-quote, glob/tilde/brace literals, subscript
   and nested elements, operator elements, missing equals
   and bare separator), render/quoting 8 (policy admission
   with set override, literal plus credential splicing,
   empty value and NUL refusal, array and array-binding
   shapes, shlex quote table, state render without export
   header, assignment declaration, captured source verbatim),
   credential preparation 12 (brokered key dropped,
   allowed-unset gate, long dummy alias spliced, disallowed
   alias rejected, short dummy unconfirmed allowance,
   unparsed tied alias poisons, credential crossing array
   elements poisons, tied alias elements rendered, configured
   tied override binding, zsh configured plain dropped while
   bash kept, final literal and snapshot sweeps, empty alias
   key vacuous rule), brokered restore 8 (value copy exact
   with xtrace wrapper, invalid suffix names ignored, unset
   marker exact, sorted order, copies kept, value block
   before unset block, unrelated environment empty, valid
   name shapes).

   Production fail-open deviations fixed this round:
   (1) decode_literal_word rejected dynamic characters only
   at the first byte, so a tied element like x$HOME or
   x$(id) decoded as invented literal bytes instead of
   UnparsedArray; bare $ and backtick now reject anywhere,
   as do bare shell operators and parentheses, while
   glob/tilde/brace spellings decode as the literal bytes
   upstream literal_word_bytes returns for a word node.
   (2) ANSI-C elements $'...' and dollar-double-quoted
   elements were refused instead of decoded (the zsh
   literal decoder in Codex_shell_snapshot_literals), so a
   credential reconstructed through ANSI-C quoting in a
   tied element never reached the element checks as its
   real bytes.  (3) is_tied_declaration split on spaces
   only; upstream split_whitespace also splits tabs and
   other Unicode whitespace, so a tab-separated tied
   declaration was treated as a plain export and skipped
   credential virtualization.  (4) decode_tied_array took
   the first parenthesis anywhere; upstream requires the
   array to be the assignment value, so a missing equals
   or a bare operator separator now yields UnparsedArray.
   (5) from_utf8_lossy emitted one U+FFFD per byte; Rust
   substitutes one per maximal invalid subpart, so a
   truncated sequence in a captured source decoded to
   different bytes than upstream.  (6) the credential-alias
   name filter required a non-empty name; upstream
   bytes().all(...) passes vacuously for the empty key.

   Upstream allowances kept exactly, never tightened: a
   short dummy containment without broker confirmation is
   not an alias and its captured export replays natively,
   glob and tilde spellings are literal tied-element bytes,
   and the export key / declaration text enter the rendered
   binding exactly as captured (capture names are validated
   by the exports script, not re-validated here).
   platform_verified = false.  ococ overlap registered only:
   ococ has no shell-snapshot credential broker to reuse. *)

let platform_verified = false

let deepened_count = 52

module S = Codex_shell_snapshot

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let replace_all s ~from ~into =
  if from = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let n = String.length s and m = String.length from in
    let rec go i =
      if i + m <= n && String.sub s i m = from then begin
        Buffer.add_string buf into;
        go (i + m)
      end
      else if i < n then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

(* ---- capture framing helpers ---- *)

let records parts = String.concat "\x00" parts

let bash_capture exports environment =
  records
    ([ "# Snapshot file\nstate\n"; "alias x=y\n" ]
     @ List.concat_map (fun (k, v) -> [ k; v ]) exports
     @ [ "" ])
  ^ "\x00" ^ environment

let parse_bash exports =
  S.parse_captured_snapshot S.Bash
    (bash_capture exports "FOO=bar\x00")

let tied_value source =
  match
    S.parse_captured_snapshot S.Zsh
      (records
         [ "# Snapshot file\nstate\n"; ""; "X"; source; "" ]
       ^ "\x00")
  with
  | Some { S.exports = [ export ]; _ } -> Some export.S.value
  | _ -> None

let tied_values source =
  match tied_value source with
  | Some (S.Tied_array array) ->
      Some (array.S.values, array.S.separator)
  | _ -> None

let is_unparsed source = tied_value source = Some S.Unparsed_array

(* ---- credential preparation fixtures ---- *)

let real = "real-0123456789abcdef"
let dummy = "dummy-0123456789abcdef"
let brokered = [ "VENDOR_PASSWORD" ]

let virtualize text =
  Some (replace_all text ~from:real ~into:dummy)

let no_literals _ = Some []

let env ?(original = []) ?(restored = []) ?(configured = [])
    ?(discovered = []) ?(allowed = [])
    ?(is_allowed_unset = fun _ -> true)
    ?(brokered_keys = brokered) ?(brokered_alias_keys = [])
    ?(allowed_brokered_keys = brokered) () :
    S.snapshot_credential_environment =
  { S.original;
    restored;
    configured;
    discovered;
    allowed;
    is_allowed_unset;
    brokered_keys;
    brokered_alias_keys;
    allowed_brokered_keys }

let captured ?(shell_type = S.Bash) ?(state = "# Snapshot file\n")
    exports : S.captured_snapshot =
  { S.startup_environment = None;
    shell_type;
    state;
    aliases = "";
    exports;
    environment = "" }

let export key source : S.captured_export =
  { S.source; key; value = S.Plain }

let tied_export key source values separator : S.captured_export =
  let span_start = String.index source '(' in
  let span_end = String.index source ')' + 1 in
  { S.source;
    key;
    value =
      S.Tied_array { S.span_start; span_end; values; separator } }

let prepare ?(virtualize_text = virtualize)
    ?(literal_words = no_literals) captured environment =
  S.prepare_snapshot_credentials captured environment
    ~virtualize_text ~literal_words

let alias_env ?(allowed_brokered_keys = brokered) () =
  env
    ~original:
      [ ("VENDOR_PASSWORD", dummy);
        ("ALIAS", "prefix " ^ dummy ^ " suffix") ]
    ~restored:[ ("VENDOR_PASSWORD", real) ]
    ~discovered:[ ("VENDOR_PASSWORD", dummy) ]
    ~allowed:
      [ ("VENDOR_PASSWORD", dummy);
        ("ALIAS", "prefix " ^ dummy ^ " suffix") ]
    ~allowed_brokered_keys ()

let alias_export =
  export "ALIAS" ("export ALIAS='prefix " ^ dummy ^ " suffix'\n")

let negative_probes =
  [ (* capture parse *)
    probe "bash capture framing exact"
      (match parse_bash [ ("FOO", "export FOO=bar\n") ] with
       | Some captured ->
           captured.S.state = "# Snapshot file\nstate\n"
           && captured.S.aliases = "alias x=y\n"
           && List.map (fun e -> e.S.key) captured.S.exports
              = [ "FOO" ]
           && captured.S.environment = "FOO=bar\x00"
           && captured.S.startup_environment = None
       | None -> false);
    probe "missing snapshot marker rejected"
      (S.parse_captured_snapshot S.Bash
         (records [ "no marker\n"; ""; "" ] ^ "\x00")
       = None);
    probe "incomplete export record rejected"
      (S.parse_captured_snapshot S.Bash
         (records [ "# Snapshot file\n"; ""; "FOO" ])
       = None);
    probe "invalid utf8 aliases rejected"
      (S.parse_captured_snapshot S.Bash
         (records [ "# Snapshot file\n"; "alias \xff\n"; "" ]
          ^ "\x00")
       = None);
    probe "invalid utf8 key rejected source lossy"
      (S.parse_captured_snapshot S.Bash
         (records
            [ "# Snapshot file\n"; ""; "FO\xffO";
              "export FOO=bar\n"; "" ]
          ^ "\x00")
       = None
       && S.from_utf8_lossy "a\xe2\x82b" = "a\xef\xbf\xbdb"
       && S.from_utf8_lossy "\xf0\x9f\x92" = "\xef\xbf\xbd"
       && S.from_utf8_lossy "\xed\xa0\x80"
          = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd");
    probe "thread and tool exports omitted"
      (match
         parse_bash
           [ ("CODEX_THREAD_ID", "export CODEX_THREAD_ID=1\n");
             ("CODEX_TOOL_CALL_ID", "export CODEX_TOOL_CALL_ID=2\n");
             ("FOO", "export FOO=bar\n") ]
       with
       | Some captured ->
           List.map (fun e -> e.S.key) captured.S.exports = [ "FOO" ]
       | None -> false);
    probe "sh declaration environment filtering"
      (match
         S.parse_captured_snapshot S.Sh
           (records
              [ "# Snapshot file\nstate\n"; ""; ""; "FOO=a b";
                "PWD=/x"; "OLDPWD=/y"; "9BAD=x"; "BAD-NAME=x";
                "_OK=1"; "" ]
            ^ "\x00RAW=1\x00")
       with
       | Some captured ->
           List.map
             (fun e -> (e.S.key, e.S.source))
             captured.S.exports
           = [ ("FOO", "export FOO='a b'\n");
               ("_OK", "export _OK=1\n") ]
           && captured.S.environment = "RAW=1\x00"
       | None -> false);
    probe "sh value quoting injection contained"
      (match
         S.parse_captured_snapshot S.Sh
           (records
              [ "# Snapshot file\n"; ""; "";
                "FOO=x';evil $(id) #"; "" ]
            ^ "\x00")
       with
       | Some { S.exports = [ e ]; _ } ->
           e.S.source
           = "export FOO='x'\\'';evil $(id) #'\n"
       | _ -> false);
    probe "sh startup marker captured"
      (match
         S.parse_captured_snapshot S.Sh
           ("\x00CODEX_SNAPSHOT_POSIX_STARTUP\x00/home/u/.shrc\
             \x00PATH=/bin\x00\x00"
            ^ records [ "# Snapshot file\nstate\n"; ""; ""; "" ]
            ^ "\x00ENV=1\x00")
       with
       | Some captured -> (
           match captured.S.startup_environment with
           | Some startup ->
               startup.S.startup_path = "/home/u/.shrc"
               && startup.S.startup_environment = "PATH=/bin\x00"
               && captured.S.environment = "ENV=1\x00"
           | None -> false)
       | None -> false);
    probe "startup marker ignored for bash"
      (S.parse_captured_snapshot S.Bash
         ("\x00CODEX_SNAPSHOT_POSIX_STARTUP\x00/home/u/.shrc\x00"
          ^ records [ "# Snapshot file\nstate\n"; ""; "" ]
          ^ "\x00")
       = None);
    probe "powershell and cmd capture refused"
      (S.parse_captured_snapshot S.Power_shell "# Snapshot file\n"
       = None
       && S.parse_captured_snapshot S.Cmd "# Snapshot file\n" = None
       && S.snapshot_capture_script S.Power_shell
            { S.startup = S.Interactive;
              declarations = true;
              environment = true }
          = None);
    probe "state prefix stripped raw environment kept"
      (match
         S.parse_captured_snapshot S.Bash
           (records
              [ "startup junk\n# Snapshot file\nstate\n"; ""; "" ]
            ^ "\x00BAD=\xff\x00")
       with
       | Some captured ->
           captured.S.state = "# Snapshot file\nstate\n"
           && captured.S.environment = "BAD=\xff\x00"
       | None -> false);
    (* tied-array literal decoding *)
    probe "tied array basic values"
      (tied_values "typeset -xT PATH path=(/bin /usr/bin)\n"
       = Some ([ "/bin"; "/usr/bin" ], ":"));
    probe "tied array explicit separator"
      (tied_values "typeset -xT X x=(a b) '|'\n"
       = Some ([ "a"; "b" ], "|")
       && tied_values "typeset -xT X x=(a b) '\t'\n"
          = Some ([ "a"; "b" ], "\t"));
    probe "tied declaration tab separated"
      (tied_values "typeset\t-xT\tPATH\tpath=(a b)\n"
       = Some ([ "a"; "b" ], ":")
       && tied_values "typeset -x\n-T PATH path=(a b)\n"
          = Some ([ "a"; "b" ], ":"));
    probe "tied mid-word expansion unparsed"
      (is_unparsed "typeset -xT X x=(a$HOME b)\n"
       && is_unparsed "typeset -xT X x=($HOME)\n"
       && is_unparsed "typeset -xT X x=(a${HOME}b)\n");
    probe "tied command substitution unparsed"
      (is_unparsed "typeset -xT X x=(a$(id))\n"
       && is_unparsed "typeset -xT X x=(a`id`)\n"
       && tied_values "typeset -xT X x=(\"(a)\" 'b$c')\n"
          = Some ([ "(a)"; "b$c" ], ":"));
    probe "tied ansi-c element decoded"
      (tied_values "typeset -xT X x=($'\\x41\\x42')\n"
       = Some ([ "AB" ], ":"));
    probe "tied ansi-c concatenation decoded"
      (tied_values "typeset -xT X x=(pre$'\\n'post)\n"
       = Some ([ "pre\npost" ], ":"));
    probe "tied dollar double quote decoded"
      (tied_values "typeset -xT X x=($\"abc\")\n"
       = Some ([ "$abc" ], ":"));
    probe "tied glob tilde brace literals"
      (tied_values "typeset -xT X x=(*.txt ~/x [abc] {a,b})\n"
       = Some ([ "*.txt"; "~/x"; "[abc]"; "{a,b}" ], ":"));
    probe "tied subscript and nested unparsed"
      (is_unparsed "typeset -xT X x=([1]=a)\n"
       && is_unparsed "typeset -xT X x=((a))\n"
       && is_unparsed "typeset -xT X x=(a[1]=b)\n");
    probe "tied operator elements unparsed"
      (is_unparsed "typeset -xT X x=(a;b)\n"
       && is_unparsed "typeset -xT X x=(a|b)\n"
       && is_unparsed "typeset -xT X x=(a>b)\n");
    probe "tied missing equals bare separator unparsed"
      (is_unparsed "typeset -xT PATH (a b)\n"
       && is_unparsed "typeset -xT X x=(a b) |\n"
       && is_unparsed "typeset -xT X x= (a b)\n");
    (* render / quoting *)
    probe "render script policy admission"
      (let captured =
         captured
           [ export "FOO" "export FOO=1\n";
             export "BAR" "export BAR=2\n";
             export "BAZ" "export BAZ=3\n" ]
       in
       S.render_script captured ~allowed:[ "FOO"; "BAR" ]
         ~set_overrides:[ "BAR" ]
       = "# Snapshot file\n# exports (native declarations)\n\
          export FOO=1\n");
    probe "render value literal credential splice"
      (S.render_value
         { S.parts =
             [ S.Literal "prefix ";
               S.Credential "VENDOR_PASSWORD";
               S.Literal " suffix" ] }
       = Some "'prefix '\"${VENDOR_PASSWORD-}\"' suffix'");
    probe "render value empty and nul"
      (S.render_value { S.parts = [] } = Some "''"
       && S.render_value { S.parts = [ S.Literal "a\x00b" ] }
          = None
       && S.render_exports ~state:"" ~aliases:""
            [ S.Assignment
                { declaration = "export FOO";
                  value = { S.parts = [ S.Literal "\x00" ] } } ]
          = None);
    probe "render array and binding shapes"
      (S.render_exports ~state:"state\n" ~aliases:""
         [ S.Array
             { prefix = "typeset -xT X x=";
               elements =
                 [ { S.parts = [ S.Literal "a b" ] };
                   { S.parts = [ S.Credential "KEY" ] } ];
               suffix = " ':'\n" };
           S.Array_binding
             { key = "X";
               declaration = "typeset -xT X x";
               suffix = " ':'\n" } ]
       = Some
           "state\n# exports (native declarations)\n\
            typeset -xT X x=('a b' \"${KEY-}\") ':'\n\
            if [ \"${X+x}\" = x ]; then\n\
            typeset -xT X x ':'\nfi\n");
    probe "shlex quote table"
      (S.shlex_try_quote "" = Some "''"
       && S.shlex_try_quote "abc-1_2.txt" = Some "abc-1_2.txt"
       && S.shlex_try_quote "a b" = Some "'a b'"
       && S.shlex_try_quote "$HOME" = Some "'$HOME'"
       && S.shlex_try_quote "~/x" = Some "'~/x'"
       && S.shlex_try_quote "a'b" = Some "'a'\\''b'"
       && S.shlex_try_quote "a;b" = Some "'a;b'"
       && S.shlex_try_quote "a\x00b" = None);
    probe "render state without export header"
      (let captured =
         { (captured []) with S.aliases = "alias x=y\n" }
       in
       S.render_state captured = "# Snapshot file\nalias x=y\n"
       && S.render_exports ~state:"s\n" ~aliases:"a\n" []
          = Some "s\na\n");
    probe "render assignment declaration"
      (S.render_exports ~state:"" ~aliases:""
         [ S.Assignment
             { declaration = "typeset -x FOO";
               value = { S.parts = [ S.Literal "a'b" ] } } ]
       = Some
           "# exports (native declarations)\n\
            typeset -x FOO='a'\\''b'\n");
    probe "render captured source verbatim"
      (S.render_exports ~state:"" ~aliases:""
         [ S.Captured "export FOO=$(native)\n" ]
       = Some
           "# exports (native declarations)\n\
            export FOO=$(native)\n");
    (* credential preparation *)
    probe "brokered key export dropped"
      (match
         prepare
           (captured
              [ export "VENDOR_PASSWORD"
                  ("export VENDOR_PASSWORD=" ^ dummy ^ "\n");
                export "FOO" "export FOO=1\n" ])
           (env
              ~original:
                [ ("VENDOR_PASSWORD", dummy); ("FOO", "1") ]
              ~restored:[ ("VENDOR_PASSWORD", real) ]
              ~allowed:[ ("FOO", "1") ] ())
       with
       | Some prepared ->
           contains prepared.S.script "export FOO=1"
           && not (contains prepared.S.script dummy)
       | None -> false);
    probe "allowed unset gate"
      (let make is_allowed_unset original =
         prepare
           (captured [ export "UNSET_ME" "export UNSET_ME\n" ])
           (env ~original ~is_allowed_unset ())
       in
       (match make (fun _ -> true) [] with
        | Some prepared ->
            contains prepared.S.script "export UNSET_ME"
        | None -> false)
       && (match make (fun _ -> false) [] with
           | Some prepared ->
               not (contains prepared.S.script "UNSET_ME")
           | None -> false)
       && (match
             make (fun _ -> true) [ ("UNSET_ME", "x") ]
           with
           | Some prepared ->
               not (contains prepared.S.script "UNSET_ME")
           | None -> false));
    probe "long dummy alias spliced"
      (match prepare (captured [ alias_export ]) (alias_env ()) with
       | Some prepared ->
           contains prepared.S.script "\"${VENDOR_PASSWORD-}\""
           && not (contains prepared.S.script real)
           && prepared.S.aliases
              = [ ("ALIAS", "prefix " ^ dummy ^ " suffix") ]
           && prepared.S.rejected_alias_keys = []
       | None -> false);
    probe "disallowed alias rejected"
      (match
         prepare (captured [ alias_export ])
           (alias_env ~allowed_brokered_keys:[] ())
       with
       | Some prepared ->
           prepared.S.rejected_alias_keys = [ "ALIAS" ]
           && not (contains prepared.S.script "ALIAS")
       | None -> false);
    probe "short dummy unconfirmed allowance"
      (let short = "dum123" in
       match
         prepare
           (captured
              [ export "ALIAS" "export ALIAS='x dum123 y'\n" ])
           (env
              ~original:
                [ ("VENDOR_PASSWORD", short);
                  ("ALIAS", "x dum123 y") ]
              ~restored:[ ("VENDOR_PASSWORD", real) ]
              ~discovered:[ ("VENDOR_PASSWORD", short) ]
              ~allowed:
                [ ("VENDOR_PASSWORD", short);
                  ("ALIAS", "x dum123 y") ]
              ())
       with
       | Some prepared ->
           contains prepared.S.script "export ALIAS='x dum123 y'"
           && prepared.S.aliases = []
       | None -> false);
    probe "unparsed tied alias poisons"
      (prepare
         (captured
            [ { S.source = "typeset -xT ALIAS alias=(a$HOME)\n";
                key = "ALIAS";
                value = S.Unparsed_array } ])
         (alias_env ())
       = None);
    probe "credential crossing array elements poisons"
      (let half = String.length dummy / 2 in
       let values =
         [ String.sub dummy 0 half;
           String.sub dummy half (String.length dummy - half) ]
       in
       prepare
         (captured ~shell_type:S.Zsh
            [ tied_export "ALIAS"
                "typeset -xT ALIAS alias=(x y) ''\n" values "" ])
         (env
            ~original:
              [ ("VENDOR_PASSWORD", dummy); ("ALIAS", dummy) ]
            ~restored:[ ("VENDOR_PASSWORD", real) ]
            ~discovered:[ ("VENDOR_PASSWORD", dummy) ]
            ~allowed:
              [ ("VENDOR_PASSWORD", dummy); ("ALIAS", dummy) ]
            ())
       = None);
    probe "tied alias elements rendered"
      (let element = "https://user:" ^ dummy ^ "@example.invalid" in
       match
         prepare
           (captured ~shell_type:S.Zsh
              [ tied_export "SERVICE_URLS"
                  "typeset -xT SERVICE_URLS service_urls=(x plain) ':'\n"
                  [ element; "plain" ] ":" ])
           (env
              ~original:
                [ ("VENDOR_PASSWORD", dummy);
                  ("SERVICE_URLS", element ^ ":plain") ]
              ~restored:[ ("VENDOR_PASSWORD", real) ]
              ~discovered:[ ("VENDOR_PASSWORD", dummy) ]
              ~allowed:
                [ ("VENDOR_PASSWORD", dummy);
                  ("SERVICE_URLS", element ^ ":plain") ]
              ())
       with
       | Some prepared ->
           contains prepared.S.script "\"${VENDOR_PASSWORD-}\""
           && not (contains prepared.S.script real)
           && prepared.S.aliases
              = [ ("SERVICE_URLS", element ^ ":plain") ]
       | None -> false);
    probe "configured tied override binding"
      (match
         prepare
           (captured ~shell_type:S.Zsh
              [ tied_export "SERVICE_URLS"
                  "typeset -xT SERVICE_URLS service_urls=(old) ':'\n"
                  [ "old" ] ":" ])
           (env
              ~configured:[ ("SERVICE_URLS", "override") ]
              ~allowed:[ ("SERVICE_URLS", "override") ]
              ~brokered_keys:[] ~allowed_brokered_keys:[] ())
       with
       | Some prepared ->
           contains prepared.S.script
             "if [ \"${SERVICE_URLS+x}\" = x ]; then"
           && contains prepared.S.script
                "typeset -xT SERVICE_URLS service_urls ':'"
           && not (contains prepared.S.script "(old)")
       | None -> false);
    probe "zsh configured plain dropped bash kept"
      (let make shell_type =
         prepare
           (captured ~shell_type
              [ export "FOO" "typeset -x FOO=old\n" ])
           (env ~configured:[ ("FOO", "new") ]
              ~allowed:[ ("FOO", "new") ] ~brokered_keys:[]
              ~allowed_brokered_keys:[] ())
       in
       (match make S.Zsh with
        | Some prepared ->
            not (contains prepared.S.script "FOO=old")
        | None -> false)
       && (match make S.Bash with
           | Some prepared -> contains prepared.S.script "FOO=old"
           | None -> false));
    probe "final literal and snapshot sweeps"
      (prepare ~literal_words:(fun _ -> Some [ real ])
         (captured [ export "FOO" "export FOO=1\n" ])
         (env ~allowed:[ ("FOO", "1") ] ())
       = None
       && prepare
            (captured ~state:("# Snapshot file\n" ^ real ^ "\n")
               [ export "FOO" "export FOO=1\n" ])
            (env ~allowed:[ ("FOO", "1") ] ())
          = None);
    probe "empty alias key vacuous rule"
      (match
         prepare (captured [])
           (env ~original:[ ("", dummy) ]
              ~restored:[ ("VENDOR_PASSWORD", real) ]
              ~discovered:[ ("VENDOR_PASSWORD", dummy) ]
              ~allowed:[] ())
       with
       | Some prepared -> prepared.S.rejected_alias_keys = [ "" ]
       | None -> false);
    (* brokered restore *)
    probe "brokered value copy exact"
      (let script =
         S.build_brokered_credential_exports
           [ ( S.snapshot_brokered_value_env_prefix
               ^ "VENDOR_PASSWORD",
               "copy" ) ]
           ~remove_copies:true
       in
       contains script "case $- in"
       && contains script
            "export VENDOR_PASSWORD=\"${CODEX_NETWORK_PROXY_\
             SNAPSHOT_BROKERED_VALUE_VENDOR_PASSWORD}\""
       && contains script
            "unset CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_VALUE_\
             VENDOR_PASSWORD || exit 1"
       && contains script "set +x"
       && contains script "set -x");
    probe "brokered invalid suffix names ignored"
      (S.build_brokered_credential_exports
         [ (S.snapshot_brokered_value_env_prefix ^ "9BAD", "x");
           (S.snapshot_brokered_value_env_prefix ^ "BAD-NAME", "x");
           (S.snapshot_brokered_value_env_prefix, "x");
           ( S.snapshot_brokered_unset_env_prefix ^ "BAD NAME",
             "x" ) ]
         ~remove_copies:true
       = "");
    probe "brokered unset marker exact"
      (let script =
         S.build_brokered_credential_exports
           [ (S.snapshot_brokered_unset_env_prefix ^ "OLD_KEY", "1") ]
           ~remove_copies:true
       in
       contains script "unset OLD_KEY || exit 1"
       && contains script
            "unset CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_UNSET_\
             OLD_KEY || exit 1");
    probe "brokered restore sorted order"
      (let script =
         S.build_brokered_credential_exports
           [ (S.snapshot_brokered_value_env_prefix ^ "ZEBRA", "1");
             (S.snapshot_brokered_value_env_prefix ^ "ALPHA", "2") ]
           ~remove_copies:false
       in
       let find sub =
         let rec go i =
           if i + String.length sub > String.length script then -1
           else if String.sub script i (String.length sub) = sub
           then i
           else go (i + 1)
         in
         go 0
       in
       find "export ALPHA=" >= 0
       && find "export ALPHA=" < find "export ZEBRA=");
    probe "brokered copies kept"
      (let script =
         S.build_brokered_credential_exports
           [ (S.snapshot_brokered_value_env_prefix ^ "KEY", "1") ]
           ~remove_copies:false
       in
       contains script "export KEY="
       && not
            (contains script
               "unset CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_VALUE_KEY"));
    probe "brokered value block before unset block"
      (let script =
         S.build_brokered_credential_exports
           [ (S.snapshot_brokered_unset_env_prefix ^ "OLD", "1");
             (S.snapshot_brokered_value_env_prefix ^ "NEW", "2") ]
           ~remove_copies:false
       in
       let find sub =
         let rec go i =
           if i + String.length sub > String.length script then -1
           else if String.sub script i (String.length sub) = sub
           then i
           else go (i + 1)
         in
         go 0
       in
       find "export NEW=" >= 0
       && find "export NEW=" < find "unset OLD");
    probe "brokered unrelated environment empty"
      (S.build_brokered_credential_exports
         [ ("PATH", "/bin"); ("CODEX_THREAD_ID", "1") ]
         ~remove_copies:true
       = "");
    probe "brokered valid name shapes"
      (let script =
         S.build_brokered_credential_exports
           [ (S.snapshot_brokered_value_env_prefix ^ "_a1", "1");
             (S.snapshot_brokered_value_env_prefix ^ "lower", "2") ]
           ~remove_copies:false
       in
       contains script "export _a1="
       && contains script "export lower=") ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
