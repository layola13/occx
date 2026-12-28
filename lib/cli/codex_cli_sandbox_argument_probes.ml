(* Resident negative/positive probes for the CLI sandbox
   argument surface (sandbox full-logic scan, cli track):
   -s/--sandbox three modes, -a/--ask-for-approval two modes,
   --full-auto removal, --approve-for-me / --not-so-yolo,
   --dangerously-bypass-approvals-and-sandbox / --yolo,
   codex sandbox subcommand (--sandbox-state-json,
   -P/--permission-profile, argv0 helper identity), exec-mode
   approval rejection (never hangs waiting for a human), and
   illegal-value error wording / exit code 2.

   Every expectation was oracle-probed against
   /opt/hatch-image/bin/codex (0.164.0-alpha.9) and cross-checked
   against upstream shared_options.rs / sandbox_mode_cli_arg.rs /
   approval_mode_cli_arg.rs / cli/src/lib.rs LinuxSandboxCommand.
   The exec sandbox-outside-write failure itself is exercised
   by the sandbox track (bwrap read-only mount); here the cli
   half is pinned: exec approval requests are rejected
   immediately with the upstream wording, so a sandboxed write
   failure returns to the model instead of prompting. *)

open Codex_cli_parse

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let is_error_with argv substr =
  match parse argv with
  | Error msg -> exit_code (Error msg) = 2 && contains msg substr
  | _ -> false

let parsed argv = match parse argv with Parsed m -> Some m | _ -> None

let help_of argv =
  match parse argv with Help text -> Some text | _ -> None

let help_contains argv substr =
  match help_of argv with
  | Some text -> contains text substr
  | None -> false

let flag argv id =
  match parsed argv with
  | Some m -> Clap.get_flag m id
  | None -> false

let one argv id =
  match parsed argv with
  | Some m -> Clap.get_one m id
  | None -> None

let all argv id =
  match parsed argv with
  | Some m -> Clap.get_all m id
  | None -> []

let pos argv id =
  match parsed argv with
  | Some m -> Clap.get_positional m id
  | None -> None

let invalid_sandbox =
  "error: invalid value 'bogus' for '--sandbox <SANDBOX_MODE>'\n  \
   [possible values: read-only, workspace-write, danger-full-access]"

let missing_sandbox =
  "error: a value is required for '--sandbox <SANDBOX_MODE>' but none \
   was supplied\n  [possible values: read-only, workspace-write, \
   danger-full-access]"

let invalid_approval =
  "error: invalid value 'bogus' for '--ask-for-approval \
   <APPROVAL_POLICY>'\n  [possible values: on-request, never]"

let probes () =
  [
    (* -s three modes, root and exec, attached/equal forms *)
    ( "sandbox read-only root",
      one [ "-s"; "read-only"; "hi" ] "sandbox_mode" = Some "read-only" );
    ( "sandbox workspace-write exec",
      one [ "exec"; "-s"; "workspace-write"; "hi" ] "sandbox_mode"
      = Some "workspace-write" );
    ( "sandbox danger-full-access attached",
      one [ "-sdanger-full-access"; "hi" ] "sandbox_mode"
      = Some "danger-full-access" );
    ( "sandbox equal form",
      one [ "--sandbox=read-only"; "hi" ] "sandbox_mode" = Some "read-only"
    );
    (* illegal -s values: wording + exit 2, case/underscore rejected *)
    ("sandbox bogus root", is_error_with [ "-s"; "bogus"; "hi" ] invalid_sandbox);
    ( "sandbox bogus exec",
      is_error_with [ "exec"; "-s"; "bogus"; "hi" ] invalid_sandbox );
    ( "sandbox bogus before exec",
      is_error_with [ "-s"; "bogus"; "exec"; "hi" ] invalid_sandbox );
    ( "sandbox case sensitive",
      is_error_with [ "-s"; "READ-ONLY"; "hi" ]
        "invalid value 'READ-ONLY' for '--sandbox <SANDBOX_MODE>'" );
    ( "sandbox underscore similar tip",
      is_error_with [ "-s"; "read_only"; "hi" ]
        "tip: a similar value exists: 'read-only'" );
    ("sandbox missing value", is_error_with [ "-s" ] missing_sandbox);
    ("sandbox empty separate", is_error_with [ "-s"; ""; "hi" ] missing_sandbox);
    ("sandbox empty equal", is_error_with [ "--sandbox="; "hi" ] missing_sandbox);
    ( "sandbox duplicate",
      is_error_with
        [ "--sandbox"; "read-only"; "--sandbox"; "workspace-write"; "hi" ]
        "the argument '--sandbox <SANDBOX_MODE>' cannot be used multiple \
         times" );
    (* -a two modes only; legacy untrusted/on-failure rejected *)
    ( "approval on-request",
      one [ "-a"; "on-request"; "hi" ] "approval_policy"
      = Some "on-request" );
    ("approval never", one [ "-anever"; "hi" ] "approval_policy" = Some "never");
    ("approval bogus", is_error_with [ "-a"; "bogus"; "hi" ] invalid_approval);
    ( "approval untrusted rejected",
      is_error_with [ "-a"; "untrusted"; "hi" ]
        "[possible values: on-request, never]" );
    ( "approval on-failure rejected",
      is_error_with [ "-a"; "on-failure"; "hi" ]
        "[possible values: on-request, never]" );
    ( "approval empty equal",
      is_error_with [ "--ask-for-approval="; "hi" ]
        "a value is required for '--ask-for-approval <APPROVAL_POLICY>'" );
    ( "approval not an exec flag",
      is_error_with [ "exec"; "-a"; "never"; "hi" ]
        "error: unexpected argument '-a' found" );
    (* parameter differential: changing -s/-a/-c must
       change the parsed result (bridge regression guard) *)
    ( "differential sandbox value changes result",
      one [ "-s"; "read-only"; "hi" ] "sandbox_mode"
      <> one [ "-s"; "workspace-write"; "hi" ] "sandbox_mode"
      && one [ "-s"; "workspace-write"; "hi" ] "sandbox_mode"
         <> one [ "-s"; "danger-full-access"; "hi" ]
              "sandbox_mode" );
    ( "differential approval value changes result",
      one [ "-a"; "on-request"; "hi" ] "approval_policy"
      <> one [ "-a"; "never"; "hi" ] "approval_policy" );
    ( "differential config override value changes result",
      (match
         ( parsed [ "-c"; "model=alpha"; "hi" ],
           parsed [ "-c"; "model=beta"; "hi" ] )
       with
       | Some m, Some n ->
           Clap.get_all m "raw_overrides"
           <> Clap.get_all n "raw_overrides"
           && Clap.get_all m "raw_overrides" <> []
       | _ -> false) );
    ( "differential config override key changes result",
      (match
         ( parsed [ "-c"; "model=alpha"; "hi" ],
           parsed [ "-c"; "other=alpha"; "hi" ] )
       with
       | Some m, Some n ->
           Clap.get_all m "raw_overrides"
           <> Clap.get_all n "raw_overrides"
       | _ -> false) );
    (* help/error differential against oracle
       0.164.0-alpha.9: -s/-a/-c wording must move
       with the flag, the level and -h vs --help *)
    ( "approval duplicate wording",
      is_error_with
        [ "-a"; "never"; "-a"; "on-request"; "hi" ]
        "the argument '--ask-for-approval <APPROVAL_POLICY>' cannot be \
         used multiple times" );
    ( "config missing value root",
      is_error_with [ "-c" ]
        "error: a value is required for '--config <key=value>' but none \
         was supplied" );
    ( "config missing value exec",
      is_error_with [ "exec"; "--config" ]
        "error: a value is required for '--config <key=value>' but none \
         was supplied" );
    ( "config repeatable accumulates in order",
      match parsed [ "-c"; "a=1"; "-c"; "b=2"; "hi" ] with
      | Some m -> Clap.get_all m "raw_overrides" = [ "a=1"; "b=2" ]
      | None -> false );
    ( "differential config order changes result",
      match
        ( parsed [ "-c"; "a=1"; "-c"; "b=2"; "hi" ],
          parsed [ "-c"; "b=2"; "-c"; "a=1"; "hi" ] )
      with
      | Some m, Some n ->
          Clap.get_all m "raw_overrides"
          <> Clap.get_all n "raw_overrides"
      | _ -> false );
    ( "config equal and separate forms agree",
      match
        ( parsed [ "--config=a=1"; "hi" ],
          parsed [ "-c"; "a=1"; "hi" ] )
      with
      | Some m, Some n ->
          Clap.get_all m "raw_overrides"
          = Clap.get_all n "raw_overrides"
          && Clap.get_all m "raw_overrides" = [ "a=1" ]
      | _ -> false );
    ( "config value keeps inner equals and empty value",
      match parsed [ "-c"; "a=b=c"; "-c"; "d="; "hi" ] with
      | Some m ->
          Clap.get_all m "raw_overrides" = [ "a=b=c"; "d=" ]
      | None -> false );
    ( "sandbox forms agree, approval forms agree",
      one [ "-sread-only"; "hi" ] "sandbox_mode"
      = one [ "--sandbox=read-only"; "hi" ] "sandbox_mode"
      && one [ "-anever"; "hi" ] "approval_policy"
         = one [ "--ask-for-approval=never"; "hi" ]
             "approval_policy" );
    ( "differential exec sandbox value changes result",
      one [ "exec"; "-s"; "read-only"; "hi" ] "sandbox_mode"
      <> one [ "exec"; "-s"; "danger-full-access"; "hi" ]
           "sandbox_mode" );
    ( "root long help sandbox line and values",
      help_contains [ "--help" ]
        "-s, --sandbox <SANDBOX_MODE>"
      && help_contains [ "--help" ]
           "[possible values: read-only, workspace-write, \
            danger-full-access]" );
    ( "root long help approval values with descriptions",
      help_contains [ "--help" ]
        "-a, --ask-for-approval <APPROVAL_POLICY>"
      && help_contains [ "--help" ]
           "on-request: The model decides when to ask the user for \
            approval"
      && help_contains [ "--help" ]
           "never:" );
    (* -c help: upstream 52baeae config_override.rs
       reads Deprecated/legacy; oracle 0.164.0-alpha.9
       still shows the older Override a configuration
       value text -- version drift, registered, the
       source wording is pinned here *)
    ( "root long help config line",
      help_contains [ "--help" ] "-c, --config <key=value>"
      && help_contains [ "--help" ]
           "Deprecated. Override a legacy configuration key" );
    ( "exec long help has sandbox and config, no approval",
      help_contains [ "exec"; "--help" ]
        "-s, --sandbox <SANDBOX_MODE>"
      && help_contains [ "exec"; "--help" ]
           "-c, --config <key=value>"
      && not
           (help_contains [ "exec"; "--help" ]
              "--ask-for-approval") );
    ( "short help differs from long help on approval",
      help_contains [ "-h" ] "[possible"
      && help_of [ "-h" ] <> help_of [ "--help" ]
      && help_of [ "-h" ] <> None );
    ( "invalid sandbox error tail wording",
      is_error_with [ "-s"; "bogus"; "hi" ]
        "For more information, try '--help'." );
    ( "invalid approval error tail wording",
      is_error_with [ "-a"; "bogus"; "hi" ]
        "For more information, try '--help'." );
    (* --full-auto removed upstream: unexpected argument, both levels *)
    ( "full-auto removed root",
      is_error_with [ "--full-auto"; "hi" ]
        "error: unexpected argument '--full-auto' found" );
    ( "full-auto removed exec",
      is_error_with [ "exec"; "--full-auto"; "hi" ]
        "error: unexpected argument '--full-auto' found" );
    (* approve-for-me / bypass aliases and same-level conflicts *)
    ("approve-for-me flag", flag [ "--approve-for-me"; "hi" ] "auto_review");
    ("not-so-yolo alias", flag [ "--not-so-yolo"; "hi" ] "auto_review");
    ( "yolo alias",
      flag [ "--yolo"; "hi" ] "dangerously_bypass_approvals_and_sandbox" );
    ( "bypass long flag",
      flag
        [ "--dangerously-bypass-approvals-and-sandbox"; "hi" ]
        "dangerously_bypass_approvals_and_sandbox" );
    ( "conflict sandbox approve root",
      is_error_with [ "--sandbox"; "read-only"; "--approve-for-me"; "hi" ]
        "the argument '--sandbox <SANDBOX_MODE>' cannot be used with \
         '--approve-for-me'" );
    ( "conflict approve bypass root",
      is_error_with
        [ "--approve-for-me"; "--dangerously-bypass-approvals-and-sandbox";
          "hi" ]
        "the argument '--approve-for-me' cannot be used with \
         '--dangerously-bypass-approvals-and-sandbox'" );
    ( "conflict approval bypass root",
      is_error_with
        [ "-a"; "never"; "--dangerously-bypass-approvals-and-sandbox"; "hi" ]
        "the argument '--ask-for-approval <APPROVAL_POLICY>' cannot be \
         used with '--dangerously-bypass-approvals-and-sandbox'" );
    ( "conflict approval approve root",
      is_error_with [ "-a"; "never"; "--approve-for-me"; "hi" ]
        "cannot be used with '--approve-for-me'" );
    ( "conflict sandbox approve exec",
      is_error_with [ "exec"; "-s"; "read-only"; "--approve-for-me"; "hi" ]
        "Usage: codex exec [OPTIONS] [PROMPT]" );
    ( "conflict root pair reports root usage",
      is_error_with [ "-s"; "read-only"; "--approve-for-me"; "exec"; "hi" ]
        "Usage: codex [OPTIONS] [PROMPT]" );
    (* cross-level trio: no clap conflict, resolution by order *)
    ( "cross approve then exec sandbox parses",
      parsed [ "--approve-for-me"; "exec"; "-s"; "read-only"; "hi" ] <> None
    );
    ( "cross approve then exec sandbox keeps explicit mode",
      one [ "--approve-for-me"; "exec"; "-s"; "read-only"; "hi" ]
        "sandbox_mode"
      = Some "read-only" );
    ( "cross approve then exec sandbox keeps on-request approval",
      one [ "--approve-for-me"; "exec"; "-s"; "read-only"; "hi" ]
        "approval_policy"
      = Some "on-request" );
    ( "cross approve then exec sandbox expands auto reviewer",
      match
        parsed [ "--approve-for-me"; "exec"; "-s"; "read-only"; "hi" ]
      with
      | Some m ->
          List.mem "approvals_reviewer=\"auto_review\""
            (Clap.get_all m "raw_overrides")
          && not (Clap.get_flag m "auto_review")
      | None -> false );
    ( "cross sandbox then exec approve keeps auto",
      flag [ "-s"; "read-only"; "exec"; "--approve-for-me"; "hi" ]
        "auto_review" );
    ( "cross bypass then exec approve discards auto",
      flag [ "--yolo"; "exec"; "--not-so-yolo"; "hi" ]
        "dangerously_bypass_approvals_and_sandbox"
      && not (flag [ "--yolo"; "exec"; "--not-so-yolo"; "hi" ] "auto_review")
    );
    ( "cross approve then exec bypass discards auto",
      not (flag [ "--not-so-yolo"; "exec"; "--yolo"; "hi" ] "auto_review") );
    ( "cross bypass then exec sandbox parses",
      parsed
        [ "--dangerously-bypass-approvals-and-sandbox"; "exec"; "-s";
          "read-only"; "hi" ]
      <> None );
    ( "cross approval then exec sandbox",
      one [ "-a"; "never"; "exec"; "-s"; "read-only"; "hi" ]
        "approval_policy"
      = Some "never" );
    ( "root sandbox inherited by exec",
      one [ "-s"; "read-only"; "exec"; "hi" ] "sandbox_mode"
      = Some "read-only" );
    ( "exec sandbox overrides root sandbox",
      one [ "-s"; "read-only"; "exec"; "-s"; "workspace-write"; "hi" ]
        "sandbox_mode"
      = Some "workspace-write" );
    (* codex sandbox subcommand surface *)
    ( "sandbox subcommand command positional",
      match parsed [ "sandbox"; "--"; "/bin/echo"; "hi" ] with
      | Some m -> Clap.get_positionals m "command" = [ "/bin/echo"; "hi" ]
      | None -> false );
    ( "sandbox subcommand state json",
      one
        [ "sandbox"; "--sandbox-state-json"; "{}"; "--"; "/bin/true" ]
        "sandbox_state_json"
      = Some "{}" );
    ( "sandbox subcommand permission profile",
      one [ "sandbox"; "-P"; ":workspace"; "--"; "/bin/true" ]
        "permissions_profile"
      = Some ":workspace" );
    ( "sandbox state conflicts profile",
      is_error_with
        [ "sandbox"; "--sandbox-state-json"; "{}"; "-P"; "foo"; "--";
          "/bin/true" ]
        "the argument '--sandbox-state-json <JSON>' cannot be used with \
         '--permission-profile <NAME>'" );
    ( "sandbox readable root requires state",
      is_error_with
        [ "sandbox"; "--sandbox-state-readable-root"; "/tmp"; "--";
          "/bin/true" ]
        "--sandbox-state-json <JSON>" );
    ( "sandbox disable network requires state",
      is_error_with
        [ "sandbox"; "--sandbox-state-disable-network"; "--"; "/bin/true" ]
        "--sandbox-state-json <JSON>" );
    ( "sandbox cd requires profile",
      is_error_with [ "sandbox"; "-C"; "/tmp"; "--"; "/bin/true" ]
        "--permission-profile <NAME>" );
    ( "sandbox include managed requires profile",
      is_error_with
        [ "sandbox"; "--include-managed-config"; "--"; "/bin/true" ]
        "--permission-profile <NAME>" );
    ( "sandbox uninstall subcommand",
      match parsed [ "sandbox"; "uninstall" ] with
      | Some m ->
          m.Clap.command_path = [ "codex"; "sandbox"; "uninstall" ]
      | None -> false );
    (* argv0 helper identity *)
    ( "argv0 linux sandbox helper",
      Arg0.decide ~argv0:"/x/codex-linux-sandbox" ~args:[]
      = Arg0.Linux_sandbox );
    ( "argv0 plain codex is main",
      Arg0.decide ~argv0:"/x/codex" ~args:[ "sandbox" ] = Arg0.Main );
    (* exec approval: immediate rejection, never a prompt/hang *)
    ( "exec command approval rejected",
      Exec_run_logic.server_request_decision
        ~method_:"item/commandExecution/requestApproval" ~thread_id:"t1"
      = Exec_run_logic.Reject_with
          "command execution approval is not supported in exec mode for \
           thread `t1`" );
    ( "exec file change approval rejected",
      Exec_run_logic.server_request_decision
        ~method_:"item/fileChange/requestApproval" ~thread_id:"t1"
      = Exec_run_logic.Reject_with
          "file change approval is not supported in exec mode for thread \
           `t1`" );
    ( "exec permissions approval rejected",
      Exec_run_logic.server_request_decision
        ~method_:"item/permissions/requestApproval" ~thread_id:"t1"
      = Exec_run_logic.Reject_with
          "permissions approval is not supported in exec mode for thread \
           `t1`" );
    ( "exec human approval warning",
      match
        Exec_run_logic.human_approval_warning ~policy:"on-request"
          ~reviewer:"user" ~flags_supported:true
      with
      | first :: _ ->
          contains first "immediately rejects approval requests"
      | [] -> false );
    ( "exec never policy no warning",
      Exec_run_logic.human_approval_warning ~policy:"never" ~reviewer:"user"
        ~flags_supported:true
      = [] );
    ( "exec auto reviewer no warning",
      Exec_run_logic.human_approval_warning ~policy:"on-request"
        ~reviewer:"auto-review" ~flags_supported:true
      = [] );
    (* round 65 parameter differential probes, oracle-probed
       against 0.164.0-alpha.9: form agreement must keep the
       value, changing form or value must change the result,
       and malformed forms keep the oracle wording *)
    ( "approval short equal form keeps never",
      one [ "-a=never"; "hi" ] "approval_policy" = Some "never" );
    ( "approval short attached form keeps never",
      one [ "-anever"; "hi" ] "approval_policy" = Some "never"
      && one [ "-anever"; "hi" ] "approval_policy"
         <> one [ "-a"; "on-request"; "hi" ] "approval_policy" );
    ( "approval long equal form keeps never",
      one [ "--ask-for-approval=never"; "hi" ] "approval_policy"
      = Some "never" );
    ( "sandbox short equal form keeps read-only",
      one [ "-s=read-only"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && one [ "-s=read-only"; "hi" ] "sandbox_mode"
         <> one [ "-s=workspace-write"; "hi" ] "sandbox_mode" );
    ( "config short attached form keeps override",
      match parsed [ "-cfoo=bar"; "hi" ] with
      | Some m -> Clap.get_all m "raw_overrides" = [ "foo=bar" ]
      | None -> false );
    ( "config attached value change changes override",
      match
        ( parsed [ "-cfoo=bar"; "hi" ],
          parsed [ "-cfoo=baz"; "hi" ] )
      with
      | Some m, Some n ->
          Clap.get_all m "raw_overrides"
          <> Clap.get_all n "raw_overrides"
      | _ -> false );
    ( "exec approval short flag rejected with tip",
      is_error_with [ "exec"; "-a"; "never"; "hi" ]
        "error: unexpected argument '-a' found"
      && is_error_with [ "exec"; "-a"; "never"; "hi" ]
           "tip: to pass '-a' as a value, use '-- -a'"
      && is_error_with [ "exec"; "-a"; "never"; "hi" ]
           "Usage: codex exec [OPTIONS] [PROMPT]" );
    ( "sandbox abbreviation rejected with suggestion",
      is_error_with [ "--sand"; "read-only"; "hi" ]
        "error: unexpected argument '--sand' found"
      && is_error_with [ "--sand"; "read-only"; "hi" ]
           "tip: a similar argument exists: '--sandbox'" );
    ( "sandbox empty value is missing value",
      is_error_with [ "-s"; ""; "hi" ]
        "error: a value is required for '--sandbox \
         <SANDBOX_MODE>' but none was supplied" );
    ( "sandbox uppercase value rejected",
      is_error_with [ "-s"; "READ-ONLY"; "hi" ]
        "error: invalid value 'READ-ONLY' for '--sandbox \
         <SANDBOX_MODE>'" );
    ( "sandbox flag as value is missing value",
      is_error_with [ "--sandbox"; "-a"; "hi" ]
        "error: a value is required for '--sandbox \
         <SANDBOX_MODE>' but none was supplied" );
    ( "sandbox separator as value is missing value",
      is_error_with [ "-s"; "--"; "hi" ]
        "error: a value is required for '--sandbox \
         <SANDBOX_MODE>' but none was supplied" );
    ( "config dash value rejected as unexpected short",
      is_error_with [ "-c"; "-foo=bar"; "hi" ]
        "error: unexpected argument '-f' found" );
    ( "separator makes sandbox flag a prompt",
      (match parsed [ "--"; "-s" ] with
       | Some m ->
           Clap.get_one m "sandbox_mode" = None
           && Clap.get_positionals m "prompt" = [ "-s" ]
       | None -> false)
      && one [ "-s"; "read-only"; "--"; "hi" ] "sandbox_mode"
         = Some "read-only" );
    ( "exec separator makes config flag a prompt",
      (match parsed [ "exec"; "--"; "-c" ] with
       | Some m ->
           Clap.get_all m "raw_overrides" = []
           && Clap.get_positionals m "prompt" = [ "-c" ]
       | None -> false)
      && is_error_with [ "exec"; "--"; "-c"; "foo=bar" ]
           "error: unexpected argument 'foo=bar' found" );
    ( "sandbox undefined short as value is unexpected",
      is_error_with [ "-s"; "-x"; "hi" ]
        "error: unexpected argument '-x' found" );
    ( "config undefined long as value is unexpected",
      is_error_with [ "-c"; "--bogus"; "hi" ]
        "error: unexpected argument '--bogus' found" );
    ( "config defined flag as value is missing value",
      is_error_with [ "-c"; "-s"; "read-only"; "hi" ]
        "error: a value is required for '--config <key=value>' \
         but none was supplied" );
    ( "root config before exec accumulates with exec config",
      match
        parsed [ "-c"; "a=1"; "exec"; "-c"; "b=2"; "hi" ]
      with
      | Some m ->
          Clap.get_all m "raw_overrides" = [ "a=1"; "b=2" ]
      | None -> false );
    (* round 66 parameter differential probes, oracle-probed
       against 0.164.0-alpha.9: short clusters bind the rest
       as the value, duplicates reject even when equal,
       help/version win only when they come first, a lone
       dash is a value, and empty -c values pass clap to
       the post-parse override validation *)
    ( "approval cluster binds rest as value",
      is_error_with [ "-as"; "hi" ]
        "error: invalid value 's' for '--ask-for-approval \
         <APPROVAL_POLICY>'" );
    ( "sandbox cluster binds rest as value",
      is_error_with [ "-sa"; "hi" ]
        "error: invalid value 'a' for '--sandbox \
         <SANDBOX_MODE>'"
      && is_error_with [ "-sa"; "hi" ]
           "tip: a similar value exists: 'read-only'" );
    ( "attached sandbox and approval both parse",
      one [ "-sread-only"; "-anever"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && one [ "-sread-only"; "-anever"; "hi" ]
           "approval_policy"
         = Some "never"
      && one [ "-sworkspace-write"; "-anever"; "hi" ]
           "sandbox_mode"
         <> one [ "-sread-only"; "-anever"; "hi" ]
              "sandbox_mode" );
    ( "approval duplicate rejected",
      is_error_with [ "-a"; "never"; "-a"; "on-request"; "hi" ]
        "the argument '--ask-for-approval \
         <APPROVAL_POLICY>' cannot be used multiple times" );
    ( "sandbox duplicate same value rejected",
      is_error_with
        [ "--sandbox"; "read-only"; "--sandbox"; "read-only";
          "hi" ]
        "the argument '--sandbox <SANDBOX_MODE>' cannot be \
         used multiple times" );
    ( "invalid sandbox before help is error",
      is_error_with [ "-s"; "bogus"; "--help" ] invalid_sandbox
      && help_contains [ "--help"; "-s"; "bogus" ]
           "Usage: codex [OPTIONS] [PROMPT]" );
    ( "version before invalid sandbox wins",
      (match parse [ "-V"; "-s"; "bogus" ] with
       | Version -> true
       | _ -> false)
      && is_error_with [ "-s"; "bogus"; "-V" ] invalid_sandbox
      && (match parse [ "--version"; "-s"; "bogus" ] with
          | Version -> true
          | _ -> false) );
    ( "exec invalid sandbox before help is error",
      is_error_with [ "exec"; "-s"; "bogus"; "--help" ]
        invalid_sandbox
      && help_contains [ "exec"; "--help"; "-s"; "bogus" ]
           "Usage: codex exec [OPTIONS] [PROMPT]" );
    ( "sandbox lone dash is invalid value",
      is_error_with [ "-s"; "-"; "hi" ]
        "error: invalid value '-' for '--sandbox \
         <SANDBOX_MODE>'"
      && is_error_with [ "--sandbox"; "-"; "hi" ]
           "error: invalid value '-' for '--sandbox \
            <SANDBOX_MODE>'" );
    ( "approval lone dash is invalid value with tip",
      is_error_with [ "-a"; "-"; "hi" ]
        "error: invalid value '-' for '--ask-for-approval \
         <APPROVAL_POLICY>'"
      && is_error_with [ "-a"; "-"; "hi" ]
           "tip: a similar value exists: 'on-request'" );
    ( "sandbox equal value keeps inner equals",
      is_error_with [ "--sandbox=read-only=extra"; "hi" ]
        "error: invalid value 'read-only=extra' for \
         '--sandbox <SANDBOX_MODE>'"
      && is_error_with [ "--sandbox=read-only=extra"; "hi" ]
           "tip: a similar value exists: 'read-only'" );
    ( "config quoted value kept verbatim",
      match parsed [ "-c"; "a = \"b c\""; "hi" ] with
      | Some m ->
          Clap.get_all m "raw_overrides" = [ "a = \"b c\"" ]
      | None -> false );
    ( "config lone dash passes clap as override",
      match parsed [ "-c"; "-"; "hi" ] with
      | Some m -> Clap.get_all m "raw_overrides" = [ "-" ]
      | None -> false );
    ( "config empty equal passes clap as override",
      (match parsed [ "-c="; "hi" ] with
       | Some m -> Clap.get_all m "raw_overrides" = [ "" ]
       | None -> false)
      && (match parsed [ "--config="; "hi" ] with
          | Some m -> Clap.get_all m "raw_overrides" = [ "" ]
          | None -> false)
      && (match parsed [ "exec"; "-c="; "hi" ] with
          | Some m -> Clap.get_all m "raw_overrides" = [ "" ]
          | None -> false) );
    ( "excess positional after sandbox approval",
      is_error_with
        [ "--sandbox=read-only"; "--ask-for-approval=never";
          "extra1"; "extra2" ]
        "error: unrecognized subcommand 'extra2'" );
    ( "exec separator excess plain word is subcommand",
      is_error_with [ "exec"; "-s"; "read-only"; "--"; "-a";
                      "never" ]
        "error: unrecognized subcommand 'never'" );
    ( "config empty separate value passes clap",
      (match parsed [ "-c"; ""; "hi" ] with
       | Some m -> Clap.get_all m "raw_overrides" = [ "" ]
       | None -> false)
      && (match parsed [ "--config"; ""; "hi" ] with
          | Some m -> Clap.get_all m "raw_overrides" = [ "" ]
          | None -> false) );
    ( "approval equal value keeps inner equals",
      is_error_with [ "-a=never=extra"; "hi" ]
        "error: invalid value 'never=extra' for \
         '--ask-for-approval <APPROVAL_POLICY>'"
      && is_error_with [ "-a=never=extra"; "hi" ]
           "tip: a similar value exists: 'never'" );
    ( "exec approval equal form rejected with tip",
      is_error_with [ "exec"; "-a=never"; "hi" ]
        "error: unexpected argument '-a' found"
      && is_error_with [ "exec"; "-a=never"; "hi" ]
           "tip: to pass '-a' as a value, use '-- -a'" );

    (* round 67 parameter differential probes, oracle-probed
       against 0.164.0-alpha.9: short equal forms, flags after
       the prompt still parse, root and exec sandbox are
       separate occurrences (exec wins, not a duplicate),
       missing-value precedence over duplicate, and unknown
       abbreviation/short suggestions *)
    ( "sandbox short equal form parses and changes",
      one [ "-s=read-only"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && one [ "-s=workspace-write"; "hi" ] "sandbox_mode"
         = Some "workspace-write" );
    ( "config short equal form keeps override",
      match parsed [ "-c=a=1"; "hi" ] with
      | Some m -> Clap.get_all m "raw_overrides" = [ "a=1" ]
      | None -> false );
    ( "approval abbreviation rejected with suggestion",
      is_error_with [ "--ask"; "never"; "hi" ]
        "error: unexpected argument '--ask' found"
      && is_error_with [ "--ask"; "never"; "hi" ]
           "tip: a similar argument exists: \
            '--ask-for-approval'" );
    ( "unknown short rejected with separator tip",
      is_error_with [ "-z"; "hi" ]
        "error: unexpected argument '-z' found"
      && is_error_with [ "-z"; "hi" ]
           "tip: to pass '-z' as a value, use '-- -z'" );
    ( "prompt then invalid sandbox is invalid value",
      is_error_with [ "hi"; "-s"; "bogus" ] invalid_sandbox
      && is_error_with [ "exec"; "hi"; "-s"; "bogus" ]
           invalid_sandbox );
    ( "prompt then sandbox flag still parses",
      (match parsed [ "hi"; "-s"; "read-only" ] with
       | Some m ->
           Clap.get_one m "sandbox_mode" = Some "read-only"
           && Clap.get_positionals m "prompt" = [ "hi" ]
       | None -> false)
      && one [ "hi"; "-s"; "workspace-write" ]
           "sandbox_mode"
         <> one [ "hi"; "-s"; "read-only" ] "sandbox_mode" );
    ( "root sandbox then exec sandbox exec wins",
      one
        [ "-s"; "read-only"; "exec"; "-s"; "workspace-write";
          "hi" ]
        "sandbox_mode"
      = Some "workspace-write"
      && one
           [ "-s"; "workspace-write"; "exec"; "-s";
             "read-only"; "hi" ]
           "sandbox_mode"
         = Some "read-only" );
    ( "valid overrides then version wins",
      match
        parse
          [ "-s"; "read-only"; "-a"; "never"; "-c"; "x=1";
            "--version" ]
      with
      | Version -> true
      | _ -> false );
    ( "duplicate sandbox missing value precedence",
      is_error_with [ "--sandbox=read-only"; "--sandbox" ]
        missing_sandbox );
    ( "duplicate approval missing value precedence",
      is_error_with [ "-a"; "never"; "-a" ]
        "error: a value is required for '--ask-for-approval \
         <APPROVAL_POLICY>' but none was supplied" );
    ( "sandbox then approval flag is missing sandbox",
      is_error_with [ "-s"; "-a"; "never"; "hi" ]
        missing_sandbox );
    ( "approval then sandbox flag is missing approval",
      is_error_with [ "-a"; "-s"; "read-only"; "hi" ]
        "error: a value is required for '--ask-for-approval \
         <APPROVAL_POLICY>' but none was supplied" );
    ( "attached sandbox keeps inner equals",
      is_error_with [ "-sread-only=extra"; "hi" ]
        "error: invalid value 'read-only=extra' for \
         '--sandbox <SANDBOX_MODE>'"
      && is_error_with [ "-sread-only=extra"; "hi" ]
           "tip: a similar value exists: 'read-only'" );
    ( "attached approval keeps inner equals",
      is_error_with [ "-anever=extra"; "hi" ]
        "error: invalid value 'never=extra' for \
         '--ask-for-approval <APPROVAL_POLICY>'"
      && is_error_with [ "-anever=extra"; "hi" ]
           "tip: a similar value exists: 'never'" );
    ( "short help first wins over invalid sandbox",
      help_contains [ "-h"; "-s"; "bogus" ]
        "Usage: codex [OPTIONS] [PROMPT]"
      && help_contains [ "exec"; "-h"; "-s"; "bogus" ]
           "Usage: codex exec [OPTIONS] [PROMPT]" );
    ( "exec version and version before exec",
      (match parse [ "exec"; "-V" ] with
       | Version -> true
       | _ -> false)
      && (match parse [ "-V"; "exec" ] with
          | Version -> true
          | _ -> false) );
    ( "exec sandbox equal invalid value",
      is_error_with [ "exec"; "--sandbox=bogus"; "hi" ]
        invalid_sandbox );
    ( "sandbox separator value is missing value",
      is_error_with [ "--sandbox"; "--"; "read-only" ]
        missing_sandbox );
    ( "config duplicate key accumulates in order",
      (match
         parsed [ "-c"; "a=1"; "-c"; "a=2"; "hi" ]
       with
       | Some m ->
           Clap.get_all m "raw_overrides" = [ "a=1"; "a=2" ]
       | None -> false)
      && (match
            ( parsed [ "-c"; "a=1"; "-c"; "a=2"; "hi" ],
              parsed [ "-c"; "a=2"; "-c"; "a=1"; "hi" ] )
          with
          | Some m, Some n ->
              Clap.get_all m "raw_overrides"
              <> Clap.get_all n "raw_overrides"
          | _ -> false) );
    ( "config then invalid sandbox is invalid sandbox",
      is_error_with [ "-c"; "x=1"; "-s"; "bogus"; "hi" ]
        invalid_sandbox
      && is_error_with [ "-c"; "x=1"; "-a"; "bogus"; "hi" ]
           invalid_approval );

    (* round 68 parameter differential probes, oracle-probed
       against 0.164.0-alpha.9: mixed short/long duplicate
       spellings are one occurrence, long-flag-then-flag is
       missing value, exec rejects the long approval form,
       unknown long/short suggestions, dash-led attached
       values keep the dash, help/version precedence by
       position, root help before the exec word stays root
       help, and excess positional wording differs by level
       (root unrecognized subcommand, exec unexpected
       argument) *)
    ( "sandbox short duplicate rejected",
      is_error_with
        [ "-s"; "read-only"; "-s"; "workspace-write"; "hi" ]
        "the argument '--sandbox <SANDBOX_MODE>' cannot be \
         used multiple times" );
    ( "approval mixed duplicate rejected",
      is_error_with
        [ "-a"; "never"; "--ask-for-approval"; "on-request";
          "hi" ]
        "the argument '--ask-for-approval \
         <APPROVAL_POLICY>' cannot be used multiple times"
      && is_error_with [ "-a"; "never"; "-a=never"; "hi" ]
           "cannot be used multiple times" );
    ( "sandbox long then short duplicate rejected",
      is_error_with
        [ "--sandbox"; "read-only"; "-s"; "workspace-write";
          "hi" ]
        "cannot be used multiple times"
      && is_error_with
           [ "--sandbox"; "read-only"; "--sandbox=read-only";
             "hi" ]
           "cannot be used multiple times" );
    ( "sandbox long then approval flag is missing sandbox",
      is_error_with
        [ "--sandbox"; "--ask-for-approval"; "never"; "hi" ]
        missing_sandbox );
    ( "approval long then sandbox flag is missing approval",
      is_error_with
        [ "--ask-for-approval"; "--sandbox"; "read-only";
          "hi" ]
        "a value is required for '--ask-for-approval \
         <APPROVAL_POLICY>' but none was supplied" );
    ( "exec sandbox missing value short and long",
      is_error_with [ "exec"; "-s" ] missing_sandbox
      && is_error_with [ "exec"; "--sandbox" ] missing_sandbox
      && is_error_with [ "exec"; "-s"; "read-only"; "--sandbox" ]
           missing_sandbox );
    ( "exec long approval rejected with tip",
      is_error_with
        [ "exec"; "--ask-for-approval"; "never"; "hi" ]
        "error: unexpected argument '--ask-for-approval' found"
      && is_error_with
           [ "exec"; "--ask-for-approval"; "never"; "hi" ]
           "tip: to pass '--ask-for-approval' as a value, use \
            '-- --ask-for-approval'" );
    ( "root sandbox then exec long approval rejected",
      is_error_with
        [ "-s"; "read-only"; "exec"; "--ask-for-approval";
          "never"; "hi" ]
        "error: unexpected argument '--ask-for-approval' found" );
    ( "unknown long suggestions sandbox config approve",
      is_error_with [ "--sandboxx"; "read-only"; "hi" ]
        "tip: a similar argument exists: '--sandbox'"
      && is_error_with [ "--confi"; "a=1"; "hi" ]
           "tip: a similar argument exists: '--config'"
      && is_error_with [ "--approv"; "never"; "hi" ]
           "tip: a similar argument exists: '--approve-for-me'" );
    ( "unknown short root and exec rejected with tip",
      is_error_with [ "-x"; "hi" ]
        "error: unexpected argument '-x' found"
      && is_error_with [ "exec"; "-x"; "hi" ]
           "tip: to pass '-x' as a value, use '-- -x'" );
    ( "attached dash sandbox approval invalid with tips",
      is_error_with [ "-s-read-only"; "hi" ]
        "error: invalid value '-read-only' for '--sandbox \
         <SANDBOX_MODE>'"
      && is_error_with [ "-s-read-only"; "hi" ]
           "tip: a similar value exists: 'read-only'"
      && is_error_with [ "-a-never"; "hi" ]
           "error: invalid value '-never' for \
            '--ask-for-approval <APPROVAL_POLICY>'"
      && is_error_with [ "-a-never"; "hi" ]
           "tip: a similar value exists: 'never'" );
    ( "sandbox equal dash value invalid with tip",
      is_error_with [ "--sandbox=-read-only"; "hi" ]
        "error: invalid value '-read-only' for '--sandbox \
         <SANDBOX_MODE>'"
      && is_error_with [ "--sandbox=-read-only"; "hi" ]
           "tip: a similar value exists: 'read-only'" );
    ( "config second missing value root and exec",
      is_error_with [ "-c"; "a=1"; "-c" ]
        "error: a value is required for '--config <key=value>' \
         but none was supplied"
      && is_error_with [ "exec"; "-c"; "a=1"; "-c" ]
           "error: a value is required for '--config \
            <key=value>' but none was supplied" );
    ( "invalid value before version or help is error",
      is_error_with [ "-s"; "bogus"; "-V" ] invalid_sandbox
      && is_error_with [ "-a"; "bogus"; "--help" ]
           invalid_approval );
    ( "help before invalid value wins root and exec",
      help_contains [ "--help"; "-a"; "bogus" ]
        "Usage: codex [OPTIONS] [PROMPT]"
      && help_contains [ "exec"; "--help"; "-s"; "bogus" ]
           "Usage: codex exec [OPTIONS] [PROMPT]" );
    ( "root help before exec word stays root help",
      help_contains [ "-h"; "exec" ]
        "Usage: codex [OPTIONS] [PROMPT]"
      && help_contains [ "--help"; "exec" ]
           "Usage: codex [OPTIONS] [PROMPT]"
      && not
           (help_contains [ "-h"; "exec" ]
              "Usage: codex exec") );
    ( "excess positional wording differs by level",
      is_error_with [ "-s"; "read-only"; "hi"; "extra" ]
        "error: unrecognized subcommand 'extra'"
      && is_error_with [ "exec"; "hi"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "separator exec prompt excess is unexpected",
      is_error_with [ "--"; "exec"; "hi" ]
        "error: unexpected argument 'hi' found" );
    ( "config then defined flag is missing config",
      is_error_with [ "-c"; "--sandbox"; "read-only"; "hi" ]
        "error: a value is required for '--config <key=value>' \
         but none was supplied"
      && is_error_with [ "-c"; "-a"; "never"; "hi" ]
           "error: a value is required for '--config \
            <key=value>' but none was supplied" );
    ( "all three overrides bind and each changes result",
      one
        [ "-s"; "workspace-write"; "-a"; "on-request"; "-c";
          "model=x"; "hi" ]
        "sandbox_mode"
      = Some "workspace-write"
      && one
           [ "-s"; "workspace-write"; "-a"; "on-request"; "-c";
             "model=x"; "hi" ]
           "approval_policy"
         = Some "on-request"
      && one
           [ "-s"; "read-only"; "-a"; "on-request"; "-c";
             "model=x"; "hi" ]
           "sandbox_mode"
         <> one
              [ "-s"; "workspace-write"; "-a"; "on-request";
                "-c"; "model=x"; "hi" ]
              "sandbox_mode"
      && (match
            ( parsed
                [ "-s"; "workspace-write"; "-a"; "on-request";
                  "-c"; "model=x"; "hi" ],
              parsed
                [ "-s"; "workspace-write"; "-a"; "on-request";
                  "-c"; "model=y"; "hi" ] )
          with
          | Some m, Some n ->
              Clap.get_all m "raw_overrides" = [ "model=x" ]
              && Clap.get_all m "raw_overrides"
                 <> Clap.get_all n "raw_overrides"
          | _ -> false) );
    ( "exec sandbox and config bind and change",
      one
        [ "exec"; "-s"; "danger-full-access"; "-c"; "a=1";
          "hi" ]
        "sandbox_mode"
      = Some "danger-full-access"
      && one [ "exec"; "-s"; "read-only"; "-c"; "a=1"; "hi" ]
           "sandbox_mode"
         <> one
              [ "exec"; "-s"; "danger-full-access"; "-c"; "a=1";
                "hi" ]
              "sandbox_mode"
      && (match
            parsed
              [ "exec"; "-s"; "danger-full-access"; "-c"; "a=1";
                "hi" ]
          with
          | Some m -> Clap.get_all m "raw_overrides" = [ "a=1" ]
          | None -> false) );
    ( "long equal and attached forms bind same values",
      one
        [ "--sandbox=workspace-write";
          "--ask-for-approval=on-request"; "hi" ]
        "sandbox_mode"
      = one [ "-sworkspace-write"; "-aon-request"; "hi" ]
          "sandbox_mode"
      && one
           [ "--sandbox=workspace-write";
             "--ask-for-approval=on-request"; "hi" ]
           "approval_policy"
         = one [ "-sworkspace-write"; "-aon-request"; "hi" ]
             "approval_policy"
      && one [ "-sworkspace-write"; "-aon-request"; "hi" ]
           "sandbox_mode"
         = Some "workspace-write" );
    ( "root sandbox approval before exec parse and bind",
      one [ "-s"; "read-only"; "-a"; "never"; "exec"; "hi" ]
        "sandbox_mode"
      = Some "read-only"
      && one [ "-s"; "read-only"; "-a"; "never"; "exec"; "hi" ]
           "approval_policy"
         = Some "never"
      && one
           [ "-s"; "workspace-write"; "-a"; "never"; "exec";
             "hi" ]
           "sandbox_mode"
         <> one
              [ "-s"; "read-only"; "-a"; "never"; "exec"; "hi" ]
              "sandbox_mode" );
    ( "config short equal then separate accumulates",
      (match parsed [ "-c=a=1"; "-c"; "b=2"; "hi" ] with
       | Some m ->
           Clap.get_all m "raw_overrides" = [ "a=1"; "b=2" ]
       | None -> false)
      && (match
            ( parsed [ "-c=a=1"; "-c"; "b=2"; "hi" ],
              parsed [ "-c=b=2"; "-c"; "a=1"; "hi" ] )
          with
          | Some m, Some n ->
              Clap.get_all m "raw_overrides"
              <> Clap.get_all n "raw_overrides"
          | _ -> false) );
      (* round 69: override neighbours differential --
       changing each value must change the binding;
       oracle-probed 0.164.0-alpha.9 with --help tail *)
    ( "config long form binds and value changes result",
      all [ "--config"; "a=1"; "hi" ] "raw_overrides" = [ "a=1" ]
      && all [ "--config"; "a=2"; "hi" ] "raw_overrides"
         <> all [ "--config"; "a=1"; "hi" ] "raw_overrides"
      && all [ "exec"; "--config"; "a=1"; "hi" ]
           "raw_overrides"
         = [ "a=1" ] );
    ( "config dotted key binds verbatim and changes",
      all [ "-c"; "foo.bar=1"; "hi" ] "raw_overrides"
      = [ "foo.bar=1" ]
      && all [ "-c"; "foo.baz=1"; "hi" ] "raw_overrides"
         <> all [ "-c"; "foo.bar=1"; "hi" ] "raw_overrides" );
    ( "enable accumulates in order and changes",
      all [ "--enable"; "foo"; "--enable"; "bar"; "hi" ]
        "enable"
      = [ "foo"; "bar" ]
      && all [ "--enable"; "bar"; "--enable"; "foo"; "hi" ]
           "enable"
         <> all
              [ "--enable"; "foo"; "--enable"; "bar"; "hi" ]
              "enable" );
    ( "disable binds separately from enable",
      all [ "--disable"; "foo"; "hi" ] "disable" = [ "foo" ]
      && all [ "--disable"; "foo"; "hi" ] "enable" = []
      && all [ "--enable"; "foo"; "hi" ] "disable" = [] );
    ( "enable missing value wording",
      is_error_with [ "--enable" ]
        "error: a value is required for '--enable <FEATURE>' \
         but none was supplied" );
    ( "model binds root and exec and changes",
      one [ "-m"; "alpha"; "hi" ] "model" = Some "alpha"
      && one [ "-m"; "beta"; "hi" ] "model"
         <> one [ "-m"; "alpha"; "hi" ] "model"
      && one [ "exec"; "-m"; "alpha"; "hi" ] "model"
         = Some "alpha"
      && one [ "--model=alpha"; "hi" ] "model" = Some "alpha" );
    ( "model duplicate rejected wording",
      is_error_with [ "-m"; "alpha"; "-m"; "beta"; "hi" ]
        "error: the argument '--model <MODEL>' cannot be \
         used multiple times" );
    ( "cd binds and changes, duplicate rejected",
      one [ "-C"; "/tmp"; "hi" ] "cwd" = Some "/tmp"
      && one [ "-C"; "/var"; "hi" ] "cwd"
         <> one [ "-C"; "/tmp"; "hi" ] "cwd"
      && is_error_with [ "-C"; "/tmp"; "-C"; "/var"; "hi" ]
           "error: the argument '--cd <DIR>' cannot be used \
            multiple times" );
    ( "profile binds and changes, duplicate rejected",
      one [ "-p"; "prof"; "hi" ] "config_profile_v2"
      = Some "prof"
      && one [ "-p"; "other"; "hi" ] "config_profile_v2"
         <> one [ "-p"; "prof"; "hi" ] "config_profile_v2"
      && is_error_with [ "-p"; "a"; "-p"; "b"; "hi" ]
           "error: the argument '--profile \
            <CONFIG_PROFILE_V2>' cannot be used multiple \
            times" );
    ( "oss flag toggles and local provider binds",
      flag [ "--oss"; "hi" ] "oss"
      && not (flag [ "hi" ] "oss")
      && one [ "--local-provider"; "ollama"; "hi" ]
           "oss_provider"
         = Some "ollama"
      && one [ "--local-provider"; "lmstudio"; "hi" ]
           "oss_provider"
         <> one [ "--local-provider"; "ollama"; "hi" ]
              "oss_provider" );
    ( "local provider free value passes clap",
      one [ "--local-provider"; "bogus"; "hi" ] "oss_provider"
      = Some "bogus" );
    ( "add-dir accumulates in order and changes",
      all [ "--add-dir"; "/tmp"; "--add-dir"; "/var"; "hi" ]
        "add_dir"
      = [ "/tmp"; "/var" ]
      && all [ "--add-dir"; "/var"; "--add-dir"; "/tmp"; "hi" ]
           "add_dir"
         <> all
              [ "--add-dir"; "/tmp"; "--add-dir"; "/var"; "hi" ]
              "add_dir" );
    ( "search flag root only, exec rejects with tip",
      flag [ "--search"; "hi" ] "web_search"
      && not (flag [ "hi" ] "web_search")
      && is_error_with [ "exec"; "--search"; "hi" ]
           "error: unexpected argument '--search' found" );
    ( "exec short approval rejected with tip",
      is_error_with [ "exec"; "-a"; "never"; "hi" ]
        "error: unexpected argument '-a' found" );
    ( "exec approve-for-me flag binds",
      flag [ "exec"; "--approve-for-me"; "hi" ] "auto_review"
      && not (flag [ "exec"; "hi" ] "auto_review") );
    ( "review config binds but sandbox rejected",
      all [ "review"; "-c"; "a=1" ] "raw_overrides"
      = [ "a=1" ]
      && is_error_with [ "review"; "-s"; "read-only" ]
           "error: unexpected argument '-s' found" );
    ( "sandbox subcommand rejects sandbox flag",
      is_error_with [ "sandbox"; "-s"; "read-only"; "true" ]
        "error: unexpected argument '-s' found" );
    ( "resume sandbox binds and changes",
      one [ "resume"; "-s"; "read-only" ] "sandbox_mode"
      = Some "read-only"
      && one [ "resume"; "-s"; "workspace-write" ]
           "sandbox_mode"
         <> one [ "resume"; "-s"; "read-only" ]
              "sandbox_mode" );
    ( "sandbox with yolo both bind root",
      one [ "-s"; "read-only"; "--yolo"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && flag [ "-s"; "read-only"; "--yolo"; "hi" ]
           "dangerously_bypass_approvals_and_sandbox"
      && one [ "-s"; "workspace-write"; "--yolo"; "hi" ]
           "sandbox_mode"
         <> one [ "-s"; "read-only"; "--yolo"; "hi" ]
              "sandbox_mode" );
    (* source mark_tui_args conflicts bypass with
       approval_policy; oracle 0.164.0-alpha.9 still
       allows -a with --yolo at root and resume --
       version drift registered, not a defect, so this
       pins the source wording *)
    ( "approval with yolo conflict source wording",
      is_error_with [ "-a"; "never"; "--yolo"; "hi" ]
        "cannot be used with"
      && is_error_with
           [ "--yolo"; "-a"; "on-request"; "hi" ]
           "cannot be used with"
      && one [ "-a"; "never"; "hi" ] "approval_policy"
         = Some "never"
      && flag [ "--yolo"; "hi" ]
           "dangerously_bypass_approvals_and_sandbox" );
    ( "strict config flag root and exec toggles",
      flag [ "--strict-config"; "hi" ] "strict_config"
      && flag [ "exec"; "--strict-config"; "hi" ]
           "strict_config"
      && not (flag [ "hi" ] "strict_config") );
    ( "separator dash s is prompt not sandbox",
      parsed [ "--"; "-s" ] <> None
      && one [ "--"; "-s" ] "sandbox_mode" = None
      && one [ "-s"; "read-only"; "--"; "hi" ] "sandbox_mode"
         = Some "read-only" );
    (* round 70: image/remote/tui/exec-output neighbours
       differential -- changing each value must change the
       binding; oracle-probed 0.164.0-alpha.9 with --help
       tail, no inference *)
    (* images is num_args 1.. with comma delimiter
       (shared_options.rs), so a separate-form -i greedily
       takes following positionals as images too *)
    ( "image binds root and changes",
      all [ "-i"; "a.png" ] "images" = [ "a.png" ]
      && all [ "-i"; "b.png" ] "images"
         <> all [ "-i"; "a.png" ] "images"
      && all [ "--image=a.png" ] "images" = [ "a.png" ]
      && all [ "-i"; "a.png"; "hi" ] "images"
         = [ "a.png"; "hi" ] );
    ( "image repeated accumulates in order",
      all [ "-i"; "a.png"; "-i"; "b.png" ] "images"
      = [ "a.png"; "b.png" ]
      && all [ "-i"; "b.png"; "-i"; "a.png" ] "images"
         <> all [ "-i"; "a.png"; "-i"; "b.png" ] "images" );
    ( "image comma delimiter splits root and exec",
      all [ "-i"; "a.png,b.png" ] "images" = [ "a.png"; "b.png" ]
      && all [ "exec"; "-i"; "a.png,b.png" ] "images"
         = [ "a.png"; "b.png" ] );
    ( "image missing value wording",
      is_error_with [ "-i" ]
        "error: a value is required for '--image <FILE>...' \
         but none was supplied" );
    ( "remote binds and changes, duplicate rejected",
      one [ "--remote"; "ws://127.0.0.1:9"; "hi" ] "remote"
      = Some "ws://127.0.0.1:9"
      && one [ "--remote"; "unix://"; "hi" ] "remote"
         <> one [ "--remote"; "ws://127.0.0.1:9"; "hi" ] "remote"
      && is_error_with
           [ "--remote"; "ws://a"; "--remote"; "ws://b"; "hi" ]
           "error: the argument '--remote <ADDR>' cannot be \
            used multiple times" );
    ( "remote missing value wording",
      is_error_with [ "--remote" ]
        "error: a value is required for '--remote <ADDR>' \
         but none was supplied" );
    ( "remote auth token env binds without remote",
      one [ "--remote-auth-token-env"; "MYTOK"; "hi" ]
        "remote_auth_token_env"
      = Some "MYTOK"
      && one [ "--remote-auth-token-env"; "OTHER"; "hi" ]
           "remote_auth_token_env"
         <> one [ "--remote-auth-token-env"; "MYTOK"; "hi" ]
              "remote_auth_token_env"
      && one [ "hi" ] "remote_auth_token_env" = None );
    ( "no alt screen root only, exec rejects",
      flag [ "--no-alt-screen"; "hi" ] "no_alt_screen"
      && not (flag [ "hi" ] "no_alt_screen")
      && is_error_with [ "exec"; "--no-alt-screen"; "hi" ]
           "error: unexpected argument '--no-alt-screen' found" );
    ( "no daemon root only, exec rejects",
      flag [ "--no-daemon"; "hi" ] "no_daemon"
      && not (flag [ "hi" ] "no_daemon")
      && is_error_with [ "exec"; "--no-daemon"; "hi" ]
           "error: unexpected argument '--no-daemon' found" );
    ( "worktree flag root and exec toggles",
      flag [ "--worktree"; "hi" ] "worktree"
      && flag [ "exec"; "--worktree"; "hi" ] "worktree"
      && not (flag [ "hi" ] "worktree") );
    ( "bypass hook trust root and exec toggles",
      flag [ "--dangerously-bypass-hook-trust"; "hi" ]
        "bypass_hook_trust"
      && flag
           [ "exec"; "--dangerously-bypass-hook-trust"; "hi" ]
           "bypass_hook_trust"
      && not (flag [ "hi" ] "bypass_hook_trust") );
    ( "exec json and experimental alias, root rejects",
      flag [ "exec"; "--json"; "hi" ] "json"
      && flag [ "exec"; "--experimental-json"; "hi" ] "json"
      && not (flag [ "exec"; "hi" ] "json")
      && is_error_with [ "--json"; "hi" ]
           "error: unexpected argument '--json' found" );
    ( "exec color binds and changes",
      one [ "exec"; "--color"; "always"; "hi" ] "color"
      = Some "always"
      && one [ "exec"; "--color"; "never"; "hi" ] "color"
         <> one [ "exec"; "--color"; "always"; "hi" ] "color" );
    (* clap default auto is applied by the consumer
       (codex_cli_parse exec_options), not materialised
       in occurrences *)
    ( "exec color absent at clap, explicit auto binds",
      one [ "exec"; "hi" ] "color" = None
      && one [ "exec"; "--color"; "auto"; "hi" ] "color"
         = Some "auto" );
    ( "exec color bogus duplicate and missing wording",
      is_error_with [ "exec"; "--color"; "bogus"; "hi" ]
        "error: invalid value 'bogus' for '--color <COLOR>'"
      && is_error_with
           [ "exec"; "--color"; "always"; "--color"; "never";
             "hi" ]
           "error: the argument '--color <COLOR>' cannot be \
            used multiple times"
      && is_error_with [ "exec"; "--color" ]
           "error: a value is required for '--color <COLOR>' \
            but none was supplied" );
    ( "exec output last message binds and duplicate",
      one [ "exec"; "-o"; "out.txt"; "hi" ] "last_message_file"
      = Some "out.txt"
      && one [ "exec"; "--output-last-message=other.txt"; "hi" ]
           "last_message_file"
         <> one [ "exec"; "-o"; "out.txt"; "hi" ]
              "last_message_file"
      && is_error_with [ "exec"; "-o"; "a"; "-o"; "b"; "hi" ]
           "error: the argument '--output-last-message <FILE>' \
            cannot be used multiple times" );
    ( "exec output schema binds and changes",
      one [ "exec"; "--output-schema"; "s.json"; "hi" ]
        "output_schema"
      = Some "s.json"
      && one [ "exec"; "--output-schema"; "t.json"; "hi" ]
           "output_schema"
         <> one [ "exec"; "--output-schema"; "s.json"; "hi" ]
              "output_schema" );
    ( "exec session flags toggle, root ephemeral rejects",
      flag [ "exec"; "--skip-git-repo-check"; "hi" ]
        "skip_git_repo_check"
      && flag [ "exec"; "--ephemeral"; "hi" ] "ephemeral"
      && flag [ "exec"; "--ignore-user-config"; "hi" ]
           "ignore_user_config"
      && flag [ "exec"; "--ignore-rules"; "hi" ] "ignore_rules"
      && not (flag [ "exec"; "hi" ] "ephemeral")
      && is_error_with [ "--ephemeral"; "hi" ]
           "error: unexpected argument '--ephemeral' found" );
    ( "exec thread source free value binds and changes",
      one [ "exec"; "--thread-source"; "foo"; "hi" ]
        "thread_source"
      = Some "foo"
      && one [ "exec"; "--thread-source"; "bar"; "hi" ]
           "thread_source"
         <> one [ "exec"; "--thread-source"; "foo"; "hi" ]
              "thread_source" );
    ( "exec cyber access program binds, bogus wording",
      one
        [ "exec"; "--cyber-access-program"; "standard"; "hi" ]
        "cyber_access_program"
      = Some "standard"
      && one
           [ "exec"; "--cyber-access-program"; "daybreak_red";
             "hi" ]
           "cyber_access_program"
         <> one
              [ "exec"; "--cyber-access-program"; "standard";
                "hi" ]
              "cyber_access_program"
      && is_error_with
           [ "exec"; "--cyber-access-program"; "bogus"; "hi" ]
           "error: invalid value 'bogus' for \
            '--cyber-access-program <PROGRAM>'" );
    (* source exec --remote (exec_remote, global) is newer
       than oracle 0.164.0-alpha.9, which rejects it as
       unexpected -- version drift registered, not a
       defect, so this pins the source binding *)
    ( "exec remote source binding, oracle drift",
      one [ "exec"; "--remote"; "ws://127.0.0.1:9"; "hi" ]
        "exec_remote"
      = Some "ws://127.0.0.1:9"
      && one [ "exec"; "--remote"; "unix://"; "hi" ]
           "exec_remote"
         <> one [ "exec"; "--remote"; "ws://127.0.0.1:9"; "hi" ]
              "exec_remote" );
    ( "image attached short form binds",
      all [ "-ia.png"; "hi" ] "images" = [ "a.png" ]
      && all [ "-ib.png"; "hi" ] "images"
         <> all [ "-ia.png"; "hi" ] "images" );
    ( "remote equal form binds same as separate",
      one [ "--remote=ws://127.0.0.1:9"; "hi" ] "remote"
      = one [ "--remote"; "ws://127.0.0.1:9"; "hi" ] "remote"
      && one [ "--remote=ws://127.0.0.1:9"; "hi" ] "remote"
         = Some "ws://127.0.0.1:9" );
    (* round 71: subcommand neighbours differential --
       resume/fork/review/login/completion/archive/queue/
       features/doctor; changing each value must change the
       binding; oracle-probed 0.164.0-alpha.9 with --help
       tail (required-argument wording probed bare, parse
       error before any execution), no inference *)
    ( "resume last all include-non-interactive toggle",
      flag [ "resume"; "--last" ] "last"
      && flag [ "resume"; "--all" ] "all"
      && flag [ "resume"; "--include-non-interactive" ]
           "include_non_interactive"
      && not (flag [ "resume" ] "last")
      && not (flag [ "resume" ] "all") );
    ( "resume session id and prompt bind and change",
      pos [ "resume"; "sess-a"; "hi" ] "session_id"
      = Some "sess-a"
      && pos [ "resume"; "sess-b"; "hi" ] "session_id"
         <> pos [ "resume"; "sess-a"; "hi" ] "session_id"
      && pos [ "resume"; "sess-a"; "hi" ] "prompt" = Some "hi"
      && pos [ "resume"; "sess-a"; "yo" ] "prompt"
         <> pos [ "resume"; "sess-a"; "hi" ] "prompt" );
    ( "fork last all toggle, include-non-interactive rejects",
      flag [ "fork"; "--last" ] "last"
      && flag [ "fork"; "--all" ] "all"
      && not (flag [ "fork" ] "last")
      && is_error_with [ "fork"; "--include-non-interactive" ]
           "error: unexpected argument \
            '--include-non-interactive' found" );
    ( "review uncommitted toggles",
      flag [ "review"; "--uncommitted" ] "uncommitted"
      && not (flag [ "review" ] "uncommitted") );
    ( "review base binds and changes",
      one [ "review"; "--base"; "main" ] "base" = Some "main"
      && one [ "review"; "--base"; "dev" ] "base"
         <> one [ "review"; "--base"; "main" ] "base"
      && one [ "review" ] "base" = None );
    ( "review commit and title bind and change",
      one [ "review"; "--commit"; "abc123"; "--title"; "T" ]
        "commit"
      = Some "abc123"
      && one [ "review"; "--commit"; "def456"; "--title"; "T" ]
           "commit"
         <> one [ "review"; "--commit"; "abc123"; "--title"; "T" ]
              "commit"
      && one [ "review"; "--commit"; "abc123"; "--title"; "T" ]
           "commit_title"
         = Some "T"
      && one [ "review"; "--commit"; "abc123"; "--title"; "U" ]
           "commit_title"
         <> one [ "review"; "--commit"; "abc123"; "--title"; "T" ]
              "commit_title"
      && is_error_with [ "review"; "--title"; "T" ]
           "error: the following required arguments were not \
            provided:\n  --commit <SHA>" );
    ( "review base missing and duplicate wording",
      is_error_with [ "review"; "--base" ]
        "error: a value is required for '--base <BRANCH>' \
         but none was supplied"
      && is_error_with [ "review"; "--base"; "a"; "--base"; "b" ]
           "error: the argument '--base <BRANCH>' cannot be \
            used multiple times" );
    ( "login stdin credential flags toggle",
      flag [ "login"; "--with-api-key" ] "with_api_key"
      && flag [ "login"; "--with-access-token" ]
           "with_access_token"
      && not (flag [ "login" ] "with_api_key")
      && not (flag [ "login" ] "with_access_token") );
    ( "login device auth toggles",
      flag [ "login"; "--device-auth" ] "use_device_code"
      && not (flag [ "login" ] "use_device_code") );
    ( "login status extra argument wording",
      is_error_with [ "login"; "status"; "extra" ]
        "error: unexpected argument 'extra' found" );
    ( "completion shell binds and changes",
      pos [ "completion"; "zsh" ] "shell" = Some "zsh"
      && pos [ "completion"; "bash" ] "shell"
         <> pos [ "completion"; "zsh" ] "shell"
      && pos [ "completion"; "fish" ] "shell" = Some "fish" );
    ( "completion bogus shell wording",
      is_error_with [ "completion"; "bogus" ]
        "error: invalid value 'bogus' for '[SHELL]'\n  \
         [possible values: bash, elvish, fish, powershell, \
         zsh]" );
    ( "archive session binds and changes",
      pos [ "archive"; "sess-a" ] "target" = Some "sess-a"
      && pos [ "archive"; "sess-b" ] "target"
         <> pos [ "archive"; "sess-a" ] "target" );
    ( "archive delete unarchive required session wording",
      is_error_with [ "archive" ]
        "error: the following required arguments were not \
         provided:\n  <SESSION>"
      && is_error_with [ "delete" ] "<SESSION>"
      && is_error_with [ "unarchive" ] "<SESSION>" );
    ( "queue thread and message bind and change",
      one [ "queue"; "--thread"; "t1"; "--message"; "hi" ]
        "thread"
      = Some "t1"
      && one [ "queue"; "--thread"; "t2"; "--message"; "hi" ]
           "thread"
         <> one [ "queue"; "--thread"; "t1"; "--message"; "hi" ]
              "thread"
      && one [ "queue"; "--thread"; "t1"; "--message"; "hi" ]
           "message"
         = Some "hi"
      && one [ "queue"; "--thread"; "t1"; "--message"; "yo" ]
           "message"
         <> one [ "queue"; "--thread"; "t1"; "--message"; "hi" ]
              "message" );
    ( "queue missing thread wording",
      is_error_with [ "queue"; "--message"; "hi" ]
        "error: the following required arguments were not \
         provided:\n  --thread <THREAD>" );
    ( "queue missing message wording",
      is_error_with [ "queue"; "--thread"; "t1" ]
        "error: the following required arguments were not \
         provided:\n  --message <TEXT>" );
    ( "features enable feature binds and changes",
      pos [ "features"; "enable"; "foo" ] "feature" = Some "foo"
      && pos [ "features"; "enable"; "bar" ] "feature"
         <> pos [ "features"; "enable"; "foo" ] "feature"
      && pos [ "features"; "disable"; "foo" ] "feature"
         = Some "foo" );
    ( "features enable missing feature wording",
      is_error_with [ "features"; "enable" ]
        "error: the following required arguments were not \
         provided:\n  <FEATURE>" );
    ( "features bogus subcommand wording",
      is_error_with [ "features"; "bogus" ]
        "error: unrecognized subcommand 'bogus'" );
    ( "doctor json summary flags toggle, bogus rejects",
      flag [ "doctor"; "--json" ] "json"
      && flag [ "doctor"; "--summary" ] "summary"
      && not (flag [ "doctor" ] "json")
      && is_error_with [ "doctor"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "review prompt binds and changes",
      pos [ "review"; "check it" ] "prompt" = Some "check it"
      && pos [ "review"; "check that" ] "prompt"
         <> pos [ "review"; "check it" ] "prompt" );
    (* round 72: mcp/plugin/debug/execpolicy neighbours
       differential -- changing each value must change the
       binding; oracle-probed 0.164.0-alpha.9 with --help
       tail (required-argument wording probed bare, parse
       error before any execution), no inference.  Version
       drift registered, not a defect: oracle has a cloud
       subcommand (exec/status/list/apply/diff) that
       upstream source 52baeae and therefore occx do not
       have; no probe pins it. *)
    ( "mcp list json toggles",
      flag [ "mcp"; "list"; "--json" ] "json"
      && not (flag [ "mcp"; "list" ] "json") );
    ( "mcp get name and json bind and change",
      pos [ "mcp"; "get"; "--json"; "srv-a" ] "name"
      = Some "srv-a"
      && pos [ "mcp"; "get"; "srv-b" ] "name"
         <> pos [ "mcp"; "get"; "srv-a" ] "name"
      && flag [ "mcp"; "get"; "--json"; "srv-a" ] "json"
      && not (flag [ "mcp"; "get"; "srv-a" ] "json") );
    ( "mcp get remove logout required name wording",
      is_error_with [ "mcp"; "get" ]
        "error: the following required arguments were not \
         provided:\n  <NAME>"
      && is_error_with [ "mcp"; "remove" ] "<NAME>"
      && is_error_with [ "mcp"; "logout" ] "<NAME>" );
    ( "mcp add name and url bind and change",
      pos [ "mcp"; "add"; "srv-a"; "--url"; "https://a" ]
        "name"
      = Some "srv-a"
      && one [ "mcp"; "add"; "srv-a"; "--url"; "https://a" ]
           "url"
         = Some "https://a"
      && one [ "mcp"; "add"; "srv-a"; "--url"; "https://b" ]
           "url"
         <> one [ "mcp"; "add"; "srv-a"; "--url"; "https://a" ]
              "url" );
    ( "mcp add url duplicate wording",
      is_error_with
        [ "mcp"; "add"; "srv"; "--url"; "https://a"; "--url";
          "https://b" ]
        "error: the argument '--url <URL>' cannot be used \
         multiple times" );
    ( "mcp add env appends in order and changes",
      all
        [ "mcp"; "add"; "srv"; "--env"; "A=1"; "--env"; "B=2";
          "--"; "echo"; "hi" ]
        "env"
      = [ "A=1"; "B=2" ]
      && all
           [ "mcp"; "add"; "srv"; "--env"; "A=9"; "--"; "echo" ]
           "env"
         <> all
              [ "mcp"; "add"; "srv"; "--env"; "A=1"; "--";
                "echo" ]
              "env" );
    ( "mcp add env without equals wording",
      is_error_with
        [ "mcp"; "add"; "srv"; "--env"; "NOEQUALS"; "--";
          "echo" ]
        "error: invalid value 'NOEQUALS' for '--env \
         <KEY=VALUE>': environment entries must be in \
         KEY=VALUE form" );
    ( "mcp add oauth registration binds and changes",
      one
        [ "mcp"; "add"; "srv"; "--url"; "https://a";
          "--oauth-client-registration"; "cimd" ]
        "oauth_client_registration"
      = Some "cimd"
      && one
           [ "mcp"; "add"; "srv"; "--url"; "https://a";
             "--oauth-client-registration"; "dcr" ]
           "oauth_client_registration"
         <> one
              [ "mcp"; "add"; "srv"; "--url"; "https://a";
                "--oauth-client-registration"; "cimd" ]
              "oauth_client_registration" );
    ( "mcp add oauth registration bogus wording",
      is_error_with
        [ "mcp"; "add"; "srv"; "--url"; "https://a";
          "--oauth-client-registration"; "bogus" ]
        "error: invalid value 'bogus' for \
         '--oauth-client-registration <AUTO|CIMD|DCR>'\n  \
         [possible values: auto, cimd, dcr]" );
    ( "mcp add bearer without url or command wording",
      is_error_with
        [ "mcp"; "add"; "srv"; "--bearer-token-env-var"; "TOK" ]
        "error: the following required arguments were not \
         provided:" );
    ( "mcp login no-browser scopes bind and change",
      flag [ "mcp"; "login"; "srv"; "--no-browser" ]
        "no_browser"
      && not (flag [ "mcp"; "login"; "srv" ] "no_browser")
      && all [ "mcp"; "login"; "srv"; "--scopes"; "a,b" ]
           "scopes"
         = [ "a"; "b" ]
      && all [ "mcp"; "login"; "srv"; "--scopes"; "a,c" ]
           "scopes"
         <> all [ "mcp"; "login"; "srv"; "--scopes"; "a,b" ]
              "scopes" );
    ( "mcp bogus subcommand wording",
      is_error_with [ "mcp"; "bogus" ]
        "error: unrecognized subcommand 'bogus'" );
    ( "plugin list marketplace json available bind",
      one
        [ "plugin"; "list"; "-m"; "debug"; "--json";
          "--available" ]
        "marketplace_name"
      = Some "debug"
      && one [ "plugin"; "list"; "-m"; "other" ]
           "marketplace_name"
         <> one [ "plugin"; "list"; "-m"; "debug" ]
              "marketplace_name"
      && flag [ "plugin"; "list"; "--json"; "--available" ]
           "available"
      && not (flag [ "plugin"; "list"; "--json" ] "available") );
    ( "plugin list available without json wording",
      is_error_with [ "plugin"; "list"; "--available" ]
        "error: the following required arguments were not \
         provided:\n  --json" );
    ( "plugin list marketplace duplicate wording",
      is_error_with [ "plugin"; "list"; "-m"; "a"; "-m"; "b" ]
        "error: the argument '--marketplace <MARKETPLACE>' \
         cannot be used multiple times" );
    ( "plugin add selector marketplace json bind",
      pos [ "plugin"; "add"; "foo@bar"; "--json" ] "plugin"
      = Some "foo@bar"
      && pos [ "plugin"; "add"; "baz@bar" ] "plugin"
         <> pos [ "plugin"; "add"; "foo@bar" ] "plugin"
      && one
           [ "plugin"; "add"; "--marketplace"; "debug"; "foo" ]
           "marketplace_name"
         = Some "debug"
      && flag [ "plugin"; "add"; "foo@bar"; "--json" ] "json" );
    ( "plugin remove required selector wording",
      is_error_with [ "plugin"; "remove" ]
        "error: the following required arguments were not \
         provided:\n  <PLUGIN[@MARKETPLACE]>" );
    ( "plugin marketplace add source ref sparse json bind",
      pos
        [ "plugin"; "marketplace"; "add"; "src-a"; "--ref";
          "main"; "--sparse"; "a"; "--sparse"; "b"; "--json" ]
        "source"
      = Some "src-a"
      && one
           [ "plugin"; "marketplace"; "add"; "src-a"; "--ref";
             "main" ]
           "ref_name"
         = Some "main"
      && one
           [ "plugin"; "marketplace"; "add"; "src-a"; "--ref";
             "dev" ]
           "ref_name"
         <> one
              [ "plugin"; "marketplace"; "add"; "src-a";
                "--ref"; "main" ]
              "ref_name"
      && all
           [ "plugin"; "marketplace"; "add"; "src-a";
             "--sparse"; "a"; "--sparse"; "b" ]
           "sparse_paths"
         = [ "a"; "b" ] );
    ( "plugin marketplace list upgrade remove bind",
      flag [ "plugin"; "marketplace"; "list"; "--json" ] "json"
      && pos
           [ "plugin"; "marketplace"; "upgrade"; "name-a";
             "--json" ]
           "marketplace_name"
         = Some "name-a"
      && is_error_with [ "plugin"; "marketplace"; "remove" ]
           "error: the following required arguments were not \
            provided:\n  <MARKETPLACE_NAME>" );
    ( "debug models bundled and prompt-input bind",
      flag [ "debug"; "models"; "--bundled" ] "bundled"
      && not (flag [ "debug"; "models" ] "bundled")
      && pos [ "debug"; "prompt-input"; "hello" ] "prompt"
         = Some "hello"
      && pos [ "debug"; "prompt-input"; "bye" ] "prompt"
         <> pos [ "debug"; "prompt-input"; "hello" ] "prompt"
      && is_error_with [ "debug"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    ( "execpolicy check rules pretty command bind",
      all
        [ "execpolicy"; "check"; "--rules"; "a.rules";
          "--rules"; "b.rules"; "--pretty"; "--"; "ls"; "-la" ]
        "rules"
      = [ "a.rules"; "b.rules" ]
      && flag
           [ "execpolicy"; "check"; "--rules"; "a.rules";
             "--pretty"; "--"; "ls" ]
           "pretty"
      && pos
           [ "execpolicy"; "check"; "--rules"; "a.rules"; "--";
             "ls" ]
           "command"
         = Some "ls" );
    ( "execpolicy check missing rules wording",
      is_error_with [ "execpolicy"; "check"; "ls" ]
        "error: the following required arguments were not \
         provided:\n  --rules <PATH>" );
    (* round 73: agents/logout/update/migrate-rollouts/
       app-server/remote-control/exec-server/help
       neighbours differential -- changing each value
       must change the binding; oracle-probed
       0.164.0-alpha.9 with --help tail (required-
       argument and conflict wording probed bare, parse
       error before any execution), no inference.
       Version drift registered, not a defect: oracle
       has apply (alias a, required TASK_ID) and cloud
       subcommands that upstream source 52baeae and
       therefore occx do not have; no probe pins them.
       agents --no-daemon is hidden in oracle help but
       accepted, matching occx. *)
    ( "agents remote cd no-alt-screen no-daemon bind",
      one [ "agents"; "--remote"; "ws://a:1"; "-C"; "/tmp/a";
            "--no-alt-screen"; "--no-daemon" ]
        "remote"
      = Some "ws://a:1"
      && one [ "agents"; "--remote"; "ws://b:2" ] "remote"
         <> one [ "agents"; "--remote"; "ws://a:1" ] "remote"
      && one [ "agents"; "-C"; "/tmp/b" ] "cwd" = Some "/tmp/b"
      && one [ "agents"; "-C"; "/tmp/b" ] "cwd"
         <> one [ "agents"; "-C"; "/tmp/a" ] "cwd"
      && flag [ "agents"; "--no-alt-screen" ] "no_alt_screen"
      && flag [ "agents"; "--no-daemon" ] "no_daemon"
      && not (flag [ "agents" ] "no_daemon") );
    ( "agents extra and remote duplicate wording",
      is_error_with [ "agents"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with
           [ "agents"; "--remote"; "ws://a:1"; "--remote";
             "ws://b:2" ]
           "error: the argument '--remote <ADDR>' cannot be \
            used multiple times" );
    ( "logout config enable bind, extra wording",
      all [ "logout"; "-c"; "a=b"; "--enable"; "foo" ] "raw_overrides"
      = [ "a=b" ]
      && all [ "logout"; "-c"; "a=c" ] "raw_overrides"
         <> all [ "logout"; "-c"; "a=b" ] "raw_overrides"
      && all [ "logout"; "--enable"; "foo" ] "enable"
         = [ "foo" ]
      && is_error_with [ "logout"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "update config disable bind, bogus wording",
      all [ "update"; "-c"; "a=b"; "--disable"; "foo" ]
        "disable"
      = [ "foo" ]
      && all [ "update"; "--disable"; "bar" ] "disable"
         <> all [ "update"; "--disable"; "foo" ] "disable"
      && is_error_with [ "update"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "migrate rollouts apply json verbose toggle",
      flag [ "migrate-rollouts"; "--apply" ] "apply"
      && flag [ "migrate-rollouts"; "--json" ] "json"
      && flag [ "migrate-rollouts"; "--verbose" ] "verbose"
      && not (flag [ "migrate-rollouts" ] "apply")
      && not (flag [ "migrate-rollouts" ] "json") );
    ( "migrate rollouts thread appends and changes",
      all
        [ "migrate-rollouts"; "--thread";
          "123e4567-e89b-12d3-a456-426614174000"; "--thread";
          "123e4567-e89b-12d3-a456-426614174001" ]
        "thread"
      = [ "123e4567-e89b-12d3-a456-426614174000";
          "123e4567-e89b-12d3-a456-426614174001" ]
      && all
           [ "migrate-rollouts"; "--thread";
             "123e4567-e89b-12d3-a456-426614174002" ]
           "thread"
         <> all
              [ "migrate-rollouts"; "--thread";
                "123e4567-e89b-12d3-a456-426614174000" ]
              "thread" );
    ( "migrate rollouts thread invalid wording",
      is_error_with [ "migrate-rollouts"; "--thread"; "t1" ]
        "error: invalid value 't1' for '--thread \
         <THREAD_ID>': invalid character: expected an \
         optional prefix of `urn:uuid:` followed by \
         [0-9a-fA-F-], found `t` at 1" );
    ( "migrate rollouts max mib binds, bogus zero wording",
      one [ "migrate-rollouts"; "--max-mib-per-second"; "5" ]
        "max_mib_per_second"
      = Some "5"
      && one [ "migrate-rollouts"; "--max-mib-per-second"; "9" ]
           "max_mib_per_second"
         <> one
              [ "migrate-rollouts"; "--max-mib-per-second"; "5" ]
              "max_mib_per_second"
      && is_error_with
           [ "migrate-rollouts"; "--max-mib-per-second";
             "bogus" ]
           "error: invalid value 'bogus' for \
            '--max-mib-per-second <MIB>': invalid digit \
            found in string"
      && is_error_with
           [ "migrate-rollouts"; "--max-mib-per-second"; "0" ]
           "error: invalid value '0' for \
            '--max-mib-per-second <MIB>': 0 is not in \
            1..18446744073709551615" );
    ( "app server listen binds changes, absent at clap",
      one [ "app-server"; "--listen"; "ws://127.0.0.1:9" ]
        "listen"
      = Some "ws://127.0.0.1:9"
      && one [ "app-server"; "--listen"; "off" ] "listen"
         <> one
              [ "app-server"; "--listen"; "ws://127.0.0.1:9" ]
              "listen"
      && one [ "app-server" ] "listen" = None );
    ( "app server listen bogus wording",
      is_error_with [ "app-server"; "--listen"; "bogus" ]
        "error: invalid value 'bogus' for '--listen <URL>': \
         unsupported --listen URL `bogus`; expected \
         `stdio://`, `unix://`, `unix://PATH`, \
         `ws://IP:PORT`, or `off`" );
    ( "app server stdio conflicts listen wording",
      flag [ "app-server"; "--stdio" ] "stdio"
      && is_error_with
           [ "app-server"; "--stdio"; "--listen"; "off" ]
           "error: the argument '--stdio' cannot be used \
            with '--listen <URL>'" );
    ( "app server ws auth binds, bogus wording",
      one [ "app-server"; "--ws-auth"; "capability-token" ]
        "ws_auth"
      = Some "capability-token"
      && one [ "app-server"; "--ws-auth"; "signed-bearer-token" ]
           "ws_auth"
         <> one
              [ "app-server"; "--ws-auth"; "capability-token" ]
              "ws_auth"
      && is_error_with [ "app-server"; "--ws-auth"; "bogus" ]
           "error: invalid value 'bogus' for '--ws-auth \
            <MODE>'\n  [possible values: capability-token, \
            signed-bearer-token]" );
    ( "app server bogus and daemon bogus wording",
      is_error_with [ "app-server"; "bogus" ]
        "error: unrecognized subcommand 'bogus'"
      && is_error_with [ "app-server"; "daemon"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    ( "app server daemon bootstrap remote control toggle",
      flag
        [ "app-server"; "daemon"; "bootstrap";
          "--remote-control" ]
        "remote_control"
      && not
           (flag [ "app-server"; "daemon"; "bootstrap" ]
              "remote_control") );
    ( "app server generate ts out binds, missing wording",
      one [ "app-server"; "generate-ts"; "--out"; "/tmp/a" ]
        "out_dir"
      = Some "/tmp/a"
      && one [ "app-server"; "generate-ts"; "-o"; "/tmp/b" ]
           "out_dir"
         <> one [ "app-server"; "generate-ts"; "--out"; "/tmp/a" ]
              "out_dir"
      && is_error_with [ "app-server"; "generate-ts" ]
           "error: the following required arguments were not \
            provided:\n  --out <DIR>"
      && is_error_with [ "app-server"; "generate-json-schema" ]
           "--out <DIR>" );
    ( "remote control json no-daemon toggle",
      flag [ "remote-control"; "--json" ] "json"
      && flag [ "remote-control"; "--no-daemon" ] "no_daemon"
      && not (flag [ "remote-control" ] "json")
      && not (flag [ "remote-control" ] "no_daemon") );
    ( "remote control start pair json global, no-daemon \
       rejects",
      flag [ "remote-control"; "start"; "--json" ] "json"
      && flag [ "remote-control"; "pair"; "--json" ] "json"
      && not (flag [ "remote-control"; "stop" ] "json")
      && is_error_with
           [ "remote-control"; "start"; "--no-daemon" ]
           "error: unexpected argument '--no-daemon' found" );
    ( "remote control bogus subcommand wording",
      is_error_with [ "remote-control"; "bogus" ]
        "error: unrecognized subcommand 'bogus'" );
    ( "exec server listen transport env name bind",
      one [ "exec-server"; "--listen"; "ws://127.0.0.1:9" ]
        "listen"
      = Some "ws://127.0.0.1:9"
      && one [ "exec-server"; "--listen"; "stdio" ] "listen"
         <> one
              [ "exec-server"; "--listen"; "ws://127.0.0.1:9" ]
              "listen"
      && one
           [ "exec-server"; "--remote"; "https://x";
             "--environment-id"; "e1"; "--aws-sigv4";
             "--remote-transport"; "direct" ]
           "remote_transport"
         = Some "direct"
      && one
           [ "exec-server"; "--remote"; "https://x";
             "--environment-id"; "e1"; "--remote-transport";
             "noise" ]
           "remote_transport"
         = Some "noise"
      && one [ "exec-server"; "--environment-id"; "env-a" ]
           "environment_id"
         = Some "env-a"
      && one [ "exec-server"; "--name"; "box-a" ] "name"
         = Some "box-a"
      && one [ "exec-server"; "--name"; "box-b" ] "name"
         <> one [ "exec-server"; "--name"; "box-a" ] "name" );
    ( "exec server pid namespace binds, bogus wording",
      one
        [ "exec-server"; "--linux-sandbox-pid-namespace";
          "inherit" ]
        "linux_sandbox_pid_namespace"
      = Some "inherit"
      && one
           [ "exec-server"; "--linux-sandbox-pid-namespace";
             "isolate" ]
           "linux_sandbox_pid_namespace"
         <> one
              [ "exec-server"; "--linux-sandbox-pid-namespace";
                "inherit" ]
              "linux_sandbox_pid_namespace"
      && is_error_with
           [ "exec-server"; "--linux-sandbox-pid-namespace";
             "bogus" ]
           "error: invalid value 'bogus' for \
            '--linux-sandbox-pid-namespace <MODE>': expected \
            'isolate' or 'inherit'"
      && is_error_with
           [ "exec-server"; "--remote-transport"; "bogus" ]
           "error: invalid value 'bogus' for \
            '--remote-transport <REMOTE_TRANSPORT>'\n  \
            [possible values: noise, direct]" );
    ( "exec server concurrent requests binds, bogus zero \
       wording",
      one [ "exec-server"; "--concurrent-requests"; "4" ]
        "request_dispatch_mode"
      = Some "4"
      && one [ "exec-server"; "--concurrent-requests"; "8" ]
           "request_dispatch_mode"
         <> one [ "exec-server"; "--concurrent-requests"; "4" ]
              "request_dispatch_mode"
      && is_error_with
           [ "exec-server"; "--concurrent-requests"; "bogus" ]
           "error: invalid value 'bogus' for \
            '--concurrent-requests <COUNT>': invalid digit \
            found in string"
      && is_error_with
           [ "exec-server"; "--concurrent-requests"; "0" ]
           "error: invalid value '0' for \
            '--concurrent-requests <COUNT>': number would be \
            zero for non-zero type" );
    ( "exec server forward required wording",
      is_error_with [ "exec-server"; "forward" ]
        "error: the following required arguments were not \
         provided:\n  --remote <URL>\n  --environment-id \
         <ID>\n  --connect <URL>"
      && one
           [ "exec-server"; "forward"; "--remote";
             "https://a"; "--environment-id"; "env-a";
             "--connect"; "ws://127.0.0.1:9" ]
           "connect"
         = Some "ws://127.0.0.1:9" );
    ( "help exec usage and help bogus wording",
      help_contains [ "help"; "exec" ] "Usage: codex exec"
      && is_error_with [ "help"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    (* round 74: override-consumer neighbours differential
       -- exec resume/fork/review, features, doctor, debug,
       sandbox profile, queue, login, mcp/plugin/app-server
       daemon/remote-control global -c positions and
       archive/delete consumers; changing each value must
       change the binding; oracle-probed 0.164.0-alpha.9
       with --help tail (required-argument wording probed
       bare, parse error before any execution), no
       inference.  Version drift registered, not defects:
       oracle rejects doctor --network-only and queue
       --resume, both present in upstream source 52baeae
       and therefore occx; no probe pins the oracle
       rejection.  Sandbox -P/-p/-C parse acceptance was
       oracle-probed to the downstream permissions error,
       past clap. *)
    ( "exec resume config enable model image last bind",
      all
        [ "exec"; "resume"; "-c"; "a=b"; "--enable"; "foo";
          "-m"; "mod1"; "-i"; "img.png"; "--last" ]
        "raw_overrides"
      = [ "a=b" ]
      && all [ "exec"; "resume"; "-c"; "a=c" ] "raw_overrides"
         <> all [ "exec"; "resume"; "-c"; "a=b" ] "raw_overrides"
      && all [ "exec"; "resume"; "--enable"; "foo" ] "enable"
         = [ "foo" ]
      && one [ "exec"; "resume"; "-m"; "mod2" ] "model"
         <> one [ "exec"; "resume"; "-m"; "mod1" ] "model"
      && all [ "exec"; "resume"; "-i"; "img.png" ] "images"
         = [ "img.png" ]
      && flag [ "exec"; "resume"; "--last" ] "last"
      && not (flag [ "exec"; "resume" ] "last") );
    ( "exec resume sandbox approval reject wording",
      is_error_with [ "exec"; "resume"; "-s"; "read-only" ]
        "error: unexpected argument '-s' found"
      && is_error_with [ "exec"; "resume"; "-a"; "never" ]
           "error: unexpected argument '-a' found" );
    ( "exec resume session flags toggle, color rejects",
      flag [ "exec"; "resume"; "--ephemeral" ] "ephemeral"
      && flag [ "exec"; "resume"; "--ignore-user-config" ]
           "ignore_user_config"
      && flag [ "exec"; "resume"; "--json" ] "json"
      && not (flag [ "exec"; "resume" ] "ephemeral")
      && is_error_with [ "exec"; "resume"; "--color"; "never" ]
           "error: unexpected argument '--color' found" );
    ( "exec fork session config disable model bind, missing \
       wording",
      pos [ "exec"; "fork"; "sess1"; "hi"; "-c"; "a=b";
            "--disable"; "bar"; "-m"; "mod1" ]
        "session_id"
      = Some "sess1"
      && all [ "exec"; "fork"; "sess1"; "-c"; "a=c" ]
           "raw_overrides"
         <> all [ "exec"; "fork"; "sess1"; "-c"; "a=b" ]
              "raw_overrides"
      && all [ "exec"; "fork"; "sess1"; "--disable"; "bar" ]
           "disable"
         = [ "bar" ]
      && one [ "exec"; "fork"; "sess1"; "-m"; "mod2" ] "model"
         <> one [ "exec"; "fork"; "sess1"; "-m"; "mod1" ] "model"
      && is_error_with [ "exec"; "fork" ]
           "error: the following required arguments were not \
            provided:\n  <SESSION_ID>" );
    ( "exec review config model uncommitted bind, sandbox \
       approval reject",
      all
        [ "exec"; "review"; "-c"; "a=b"; "--uncommitted";
          "-m"; "mod1" ]
        "raw_overrides"
      = [ "a=b" ]
      && one [ "exec"; "review"; "-m"; "mod2" ] "model"
         <> one [ "exec"; "review"; "-m"; "mod1" ] "model"
      && flag [ "exec"; "review"; "--uncommitted" ] "uncommitted"
      && is_error_with [ "exec"; "review"; "-s"; "read-only" ]
           "error: unexpected argument '-s' found"
      && is_error_with [ "exec"; "review"; "-a"; "never" ]
           "error: unexpected argument '-a' found" );
    ( "features global config positions bind, extra wording",
      all [ "features"; "-c"; "a=b"; "list" ] "raw_overrides"
      = [ "a=b" ]
      && all [ "features"; "list"; "-c"; "a=c" ] "raw_overrides"
         <> all [ "features"; "list"; "-c"; "a=b" ]
              "raw_overrides"
      && all [ "features"; "list"; "--enable"; "foo" ] "enable"
         = [ "foo" ]
      && is_error_with [ "features"; "list"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "features disable feature config bind, missing wording",
      pos [ "features"; "disable"; "foo"; "-c"; "a=b" ] "feature"
      = Some "foo"
      && pos [ "features"; "disable"; "bar" ] "feature"
         <> pos [ "features"; "disable"; "foo" ] "feature"
      && all [ "features"; "disable"; "foo"; "-c"; "a=c" ]
           "raw_overrides"
         <> all [ "features"; "disable"; "foo"; "-c"; "a=b" ]
              "raw_overrides"
      && is_error_with [ "features"; "disable" ]
           "error: the following required arguments were not \
            provided:\n  <FEATURE>" );
    ( "doctor config display flags bind, bogus wording",
      all
        [ "doctor"; "-c"; "a=b"; "--all"; "--no-color";
          "--ascii"; "--json" ]
        "raw_overrides"
      = [ "a=b" ]
      && flag [ "doctor"; "--all" ] "all"
      && flag [ "doctor"; "--no-color" ] "no_color"
      && flag [ "doctor"; "--ascii" ] "ascii"
      && not (flag [ "doctor" ] "all")
      && is_error_with [ "doctor"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "doctor hidden feedback probe path bind and change",
      flag [ "doctor"; "--feedback" ] "feedback"
      && one [ "doctor"; "--probe-filesystem-path"; "/tmp/a" ]
           "probe_filesystem_path"
         = Some "/tmp/a"
      && one [ "doctor"; "--probe-filesystem-path"; "/tmp/b" ]
           "probe_filesystem_path"
         <> one [ "doctor"; "--probe-filesystem-path"; "/tmp/a" ]
              "probe_filesystem_path" );
    ( "debug global config models bundled, bogus wording",
      all [ "debug"; "-c"; "a=b"; "models"; "--bundled" ]
        "raw_overrides"
      = [ "a=b" ]
      && flag [ "debug"; "models"; "--bundled" ] "bundled"
      && is_error_with [ "debug"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    ( "debug app server send message config bind, bogus \
       wording",
      pos
        [ "debug"; "app-server"; "send-message-v2"; "hello";
          "-c"; "a=b" ]
        "user_message"
      = Some "hello"
      && pos [ "debug"; "app-server"; "send-message-v2"; "bye" ]
           "user_message"
         <> pos
              [ "debug"; "app-server"; "send-message-v2";
                "hello" ]
              "user_message"
      && is_error_with [ "debug"; "app-server"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    ( "sandbox permission config profile cd managed bind",
      one
        [ "sandbox"; "-P"; "prof"; "-p"; "cfg"; "-C"; "/tmp";
          "--include-managed-config"; "-c"; "a=b"; "--"; "true" ]
        "permissions_profile"
      = Some "prof"
      && one [ "sandbox"; "-P"; "other"; "--"; "true" ]
           "permissions_profile"
         <> one [ "sandbox"; "-P"; "prof"; "--"; "true" ]
              "permissions_profile"
      && one
           [ "sandbox"; "-P"; "prof"; "-p"; "cfg2"; "--";
             "true" ]
           "config_profile"
         <> one
              [ "sandbox"; "-P"; "prof"; "-p"; "cfg"; "--";
                "true" ]
              "config_profile"
      && flag
           [ "sandbox"; "-P"; "prof"; "--include-managed-config";
             "--"; "true" ]
           "include_managed_config" );
    ( "queue sandbox model profile config bind, bogus wording",
      one
        [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-s";
          "read-only"; "-m"; "mod1"; "-p"; "prof"; "-c"; "a=b" ]
        "sandbox_mode"
      = Some "read-only"
      && one
           [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-s";
             "workspace-write" ]
           "sandbox_mode"
         <> one
              [ "queue"; "--thread"; "t1"; "--message"; "hi";
                "-s"; "read-only" ]
              "sandbox_mode"
      && one
           [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-p";
             "prof2" ]
           "config_profile_v2"
         <> one
              [ "queue"; "--thread"; "t1"; "--message"; "hi";
                "-p"; "prof" ]
              "config_profile_v2"
      && is_error_with
           [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-s";
             "bogus" ]
           "error: invalid value 'bogus' for '--sandbox \
            <SANDBOX_MODE>'" );
    ( "queue approval rejects, add-dir cd worktree image bind",
      is_error_with
        [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-a";
          "never" ]
        "error: unexpected argument '-a' found"
      && all
           [ "queue"; "--thread"; "t1"; "--message"; "hi";
             "--add-dir"; "/tmp/a"; "--add-dir"; "/tmp/b" ]
           "add_dir"
         = [ "/tmp/a"; "/tmp/b" ]
      && one
           [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-C";
             "/tmp/b" ]
           "cwd"
         <> one
              [ "queue"; "--thread"; "t1"; "--message"; "hi";
                "-C"; "/tmp/a" ]
              "cwd"
      && flag
           [ "queue"; "--thread"; "t1"; "--message"; "hi";
             "--worktree" ]
           "worktree"
      && all
           [ "queue"; "--thread"; "t1"; "--message"; "hi"; "-i";
             "a.png" ]
           "images"
         = [ "a.png" ] );
    ( "login global config status positions, credential \
       rejects on status",
      all [ "login"; "-c"; "a=b"; "--enable"; "foo"; "status" ]
        "raw_overrides"
      = [ "a=b" ]
      && all [ "login"; "status"; "-c"; "a=c" ] "raw_overrides"
         <> all [ "login"; "status"; "-c"; "a=b" ]
              "raw_overrides"
      && is_error_with [ "login"; "status"; "--with-api-key" ]
           "error: unexpected argument '--with-api-key' found" );
    ( "login credential flags combine and toggle",
      flag [ "login"; "--with-api-key"; "--device-auth" ]
        "with_api_key"
      && flag [ "login"; "--with-api-key"; "--device-auth" ]
           "use_device_code"
      && flag [ "login"; "--with-access-token" ]
           "with_access_token"
      && not (flag [ "login" ] "with_api_key") );
    ( "mcp global config positions bind and change",
      all [ "mcp"; "-c"; "a=b"; "list"; "--json" ]
        "raw_overrides"
      = [ "a=b" ]
      && all [ "mcp"; "list"; "-c"; "a=c" ] "raw_overrides"
         <> all [ "mcp"; "list"; "-c"; "a=b" ] "raw_overrides" );
    ( "plugin global config positions bind and change",
      all [ "plugin"; "-c"; "a=b"; "list" ] "raw_overrides"
      = [ "a=b" ]
      && all [ "plugin"; "list"; "-c"; "a=c" ] "raw_overrides"
         <> all [ "plugin"; "list"; "-c"; "a=b" ]
              "raw_overrides" );
    ( "app server daemon global config positions bind",
      all [ "app-server"; "daemon"; "-c"; "a=b"; "version" ]
        "raw_overrides"
      = [ "a=b" ]
      && all [ "app-server"; "daemon"; "version"; "-c"; "a=c" ]
           "raw_overrides"
         <> all [ "app-server"; "daemon"; "version"; "-c"; "a=b" ]
              "raw_overrides" );
    ( "remote control global config stop json bind",
      all [ "remote-control"; "-c"; "a=b"; "stop"; "--json" ]
        "raw_overrides"
      = [ "a=b" ]
      && all [ "remote-control"; "-c"; "a=c"; "stop" ]
           "raw_overrides"
         <> all [ "remote-control"; "-c"; "a=b"; "stop" ]
              "raw_overrides"
      && flag [ "remote-control"; "stop"; "--json" ] "json" );
    ( "archive delete config sandbox force bind, approval \
       rejects",
      all [ "archive"; "sess1"; "-c"; "a=b" ] "raw_overrides"
      = [ "a=b" ]
      && one [ "delete"; "sess1"; "--force"; "-s"; "read-only" ]
           "sandbox_mode"
         = Some "read-only"
      && flag [ "delete"; "sess1"; "--force" ] "force"
      && not (flag [ "delete"; "sess1" ] "force")
      && is_error_with [ "archive"; "sess1"; "-a"; "never" ]
           "error: unexpected argument '-a' found"
      && is_error_with [ "delete" ]
           "error: the following required arguments were not \
            provided:\n  <SESSION>" );
    ( "exec resume image and fork model missing wording",
      is_error_with [ "exec"; "resume"; "--image" ]
        "error: a value is required for '--image <FILE>' but \
         none was supplied"
      && is_error_with [ "exec"; "fork"; "sess1"; "--model" ]
           "error: a value is required for '--model <MODEL>' \
            but none was supplied" );

    (* round 75: lexical-form differential -- abbreviation
       and case suggestions, short/long equals and attached
       forms, bool equals-value rejection, help/version
       precedence, exec alias and prompt-shaped subcommand
       words, duplicate singleton wording, hyphen-led
       values, empty equals values and missing-value
       wording before --help; oracle-probed against
       0.164.0-alpha.9 with --help tail (parse acceptance
       or parse error before any execution), no
       inference. *)
    ( "model abbreviation suggests, uppercase tip wording",
      is_error_with [ "--mod"; "mod1" ]
        "error: unexpected argument '--mod' found"
      && is_error_with [ "--mod"; "mod1" ]
           "tip: a similar argument exists: '--model'"
      && is_error_with [ "--MODEL"; "mod1" ]
           "tip: to pass '--MODEL' as a value, use \
            '-- --MODEL'" );
    ( "model short equals attached and empty equals bind",
      one [ "-m=mod1"; "hi" ] "model" = Some "mod1"
      && one [ "-mmod2"; "hi" ] "model" = Some "mod2"
      && one [ "--model="; "hi" ] "model" = Some ""
      && one [ "--model=mod3"; "hi" ] "model"
         <> one [ "--model=mod1"; "hi" ] "model" );
    ( "bool equals value rejected exec root login mcp",
      is_error_with [ "exec"; "--json=true" ]
        "error: unexpected value 'true' for '--json' \
         found; no more were expected"
      && is_error_with [ "--search=true" ]
           "error: unexpected value 'true' for '--search' \
            found; no more were expected"
      && is_error_with [ "login"; "--with-api-key=true" ]
           "error: unexpected value 'true' for \
            '--with-api-key' found; no more were expected"
      && is_error_with [ "mcp"; "list"; "--json=true" ]
           "error: unexpected value 'true' for '--json' \
            found; no more were expected" );
    ( "help precedence over later bogus, error before help",
      help_contains [ "--help"; "--bogus" ] "Usage: codex"
      && is_error_with [ "--bogus"; "--help" ]
           "error: unexpected argument '--bogus' found"
      && help_contains [ "-h"; "exec" ] "Usage: codex"
      && help_contains [ "exec"; "-h"; "bogus" ]
           "Usage: codex exec" );
    ( "version precedence and exec version arm",
      (match parse [ "-V"; "--bogus" ] with
       | Version -> true
       | _ -> false)
      && is_error_with [ "--bogus"; "-V" ]
           "error: unexpected argument '--bogus' found"
      && (match parse [ "exec"; "--version" ] with
          | Version -> true
          | _ -> false) );
    ( "exec alias e and prompt shaped subcommand words",
      help_contains [ "e"; "--help" ] "Usage: codex exec"
      && help_contains [ "e"; "resume"; "--help" ]
           "Usage: codex exec resume"
      && pos [ "Exec" ] "prompt" = Some "Exec"
      && pos [ "exce" ] "prompt" = Some "exce"
      && pos [ "exec"; "e" ] "prompt" = Some "e" );
    ( "duplicate singleton model json cd oss output wording",
      is_error_with [ "-m"; "mod1"; "-m"; "mod2" ]
        "error: the argument '--model <MODEL>' cannot be \
         used multiple times"
      && is_error_with [ "exec"; "--json"; "--json" ]
           "error: the argument '--json' cannot be used \
            multiple times"
      && is_error_with [ "-C"; "/tmp"; "-C"; "/var" ]
           "error: the argument '--cd <DIR>' cannot be \
            used multiple times"
      && is_error_with [ "--oss"; "--oss" ]
           "error: the argument '--oss' cannot be used \
            multiple times"
      && is_error_with
           [ "exec"; "-o"; "a.txt"; "-o"; "b.txt" ]
           "error: the argument '--output-last-message \
            <FILE>' cannot be used multiple times" );
    ( "hyphen led model value needs equals form",
      is_error_with [ "--model"; "-foo" ]
        "error: unexpected argument '-f' found"
      && is_error_with [ "-m"; "-foo" ]
           "error: unexpected argument '-f' found"
      && one [ "--model=-foo"; "hi" ] "model"
         = Some "-foo"
      && is_error_with [ "--model"; "--"; "hi" ]
           "error: a value is required for '--model \
            <MODEL>' but none was supplied" );
    ( "config equals forms and enable image equals bind",
      all [ "-c=a=b"; "hi" ] "raw_overrides" = [ "a=b" ]
      && all [ "--config=a=c"; "hi" ] "raw_overrides"
         <> all [ "--config=a=b"; "hi" ] "raw_overrides"
      && all [ "--enable=foo"; "--enable"; "bar"; "hi" ]
           "enable"
         = [ "foo"; "bar" ]
      && all [ "--image=a.png,b.png" ] "images"
         = [ "a.png"; "b.png" ] );
    ( "completion case extra and features json wording",
      is_error_with [ "completion"; "BASH" ]
        "error: invalid value 'BASH' for '[SHELL]'"
      && is_error_with [ "completion"; "bash"; "extra" ]
           "error: unexpected argument 'extra' found"
      && is_error_with [ "features"; "list"; "--json" ]
           "error: unexpected argument '--json' found" );
    ( "empty remote equals binds, empty color missing",
      one [ "--remote="; "hi" ] "remote" = Some ""
      && one [ "--remote=ws://a"; "hi" ] "remote"
         <> one [ "--remote="; "hi" ] "remote"
      && is_error_with [ "exec"; "--color"; "" ]
           "error: a value is required for '--color \
            <COLOR>' but none was supplied" );
    ( "missing value before help wording config enable schema",
      is_error_with [ "-c"; "--help" ]
        "error: a value is required for '--config \
         <key=value>' but none was supplied"
      && is_error_with [ "--enable"; "--help" ]
           "error: a value is required for '--enable \
            <FEATURE>' but none was supplied"
      && is_error_with [ "exec"; "--output-schema"; "--help" ]
           "error: a value is required for \
            '--output-schema <FILE>' but none was supplied" );

    (* round 76: short forms, help subcommand, variadic
       image, empty-value and validator wording; every
       expectation oracle-probed against
       0.164.0-alpha.9 (--help-tail acceptance, parse
       error before execution) *)
    ( "short attached sandbox approval cd bind",
      one [ "-sread-only"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && one [ "-anever"; "hi" ] "approval_policy"
         = Some "never"
      && one [ "-C/tmp"; "hi" ] "cwd" = Some "/tmp" );
    ( "short equals form strips equals bind",
      one [ "-s=read-only"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && one [ "-a=never"; "hi" ] "approval_policy"
         = Some "never"
      && one [ "-C=/tmp"; "hi" ] "cwd" = Some "/tmp" );
    ( "unknown short tip and cluster value wording",
      is_error_with [ "-x" ]
        "error: unexpected argument '-x' found"
      && is_error_with [ "-x" ]
           "tip: to pass '-x' as a value, use '-- -x'"
      && is_error_with [ "-sm"; "--help" ]
           "error: invalid value 'm' for '--sandbox \
            <SANDBOX_MODE>'" );
    ( "help subcommand exec bogus and help help",
      help_contains [ "help"; "exec" ]
        "Usage: codex exec [OPTIONS] [PROMPT]"
      && is_error_with [ "help"; "bogus" ]
           "error: unrecognized subcommand 'bogus'"
      && help_contains [ "help"; "help" ]
           "Usage: codex help [COMMAND]..." );
    ( "duplicate bool search strict ephemeral wording",
      is_error_with [ "--search"; "--search"; "hi" ]
        "error: the argument '--search' cannot be used \
         multiple times"
      && is_error_with
           [ "--strict-config"; "--strict-config"; "hi" ]
           "error: the argument '--strict-config' cannot \
            be used multiple times"
      && is_error_with
           [ "exec"; "--ephemeral"; "--ephemeral"; "hi" ]
           "error: the argument '--ephemeral' cannot be \
            used multiple times" );
    ( "image variadic space values bind",
      all [ "-i"; "a.png"; "b.png" ] "images"
      = [ "a.png"; "b.png" ]
      && all [ "--image"; "a.png"; "b.png"; "hi" ]
           "images"
         = [ "a.png"; "b.png"; "hi" ] );
    ( "image variadic stops at flag prompt binds",
      all [ "-i"; "a.png"; "--model"; "m1"; "hi" ]
        "images"
      = [ "a.png" ]
      && pos [ "-i"; "a.png"; "--model"; "m1"; "hi" ]
           "prompt"
         = Some "hi" );
    ( "possible value case wording similar tip",
      is_error_with [ "exec"; "--color"; "NEVER"; "hi" ]
        "error: invalid value 'NEVER' for '--color \
         <COLOR>'"
      && is_error_with [ "--sandbox"; "Read-Only"; "hi" ]
           "tip: a similar value exists: 'read-only'" );
    ( "long prefix abbreviation suggestion wording",
      is_error_with [ "--sear"; "hi" ]
        "error: unexpected argument '--sear' found"
      && is_error_with [ "--sear"; "hi" ]
           "tip: a similar argument exists: '--search'" );
    ( "uppercase EXEC binds as prompt not subcommand",
      pos [ "EXEC" ] "prompt" = Some "EXEC"
      && pos [ "Exec" ] "prompt" = Some "Exec" );
    ( "cd empty equals and empty spaced missing wording",
      is_error_with [ "--cd="; "hi" ]
        "error: a value is required for '--cd <DIR>' but \
         none was supplied"
      && is_error_with [ "-C"; ""; "hi" ]
           "error: a value is required for '--cd <DIR>' \
            but none was supplied"
      && is_error_with [ "--add-dir="; "hi" ]
           "error: a value is required for '--add-dir \
            <DIR>' but none was supplied"
      && is_error_with [ "--image="; "hi" ]
           "error: a value is required for '--image \
            <FILE>...' but none was supplied"
      && is_error_with [ "exec"; "-o="; "hi" ]
           "error: a value is required for \
            '--output-last-message <FILE>' but none was \
            supplied"
      && is_error_with [ "exec"; "--output-schema="; "hi" ]
           "error: a value is required for \
            '--output-schema <FILE>' but none was \
            supplied" );
    ( "second positional unexpected root exec wording",
      is_error_with [ "hi"; "there" ]
        "error: unexpected argument 'there' found"
      && is_error_with [ "exec"; "hi"; "there" ]
           "error: unexpected argument 'there' found" );
    ( "hyphen number tip wording root exec",
      is_error_with [ "-1" ]
        "error: unexpected argument '-1' found"
      && is_error_with [ "-1" ]
           "tip: to pass '-1' as a value, use '-- -1'"
      && is_error_with [ "exec"; "-1"; "hi" ]
           "error: unexpected argument '-1' found" );
    ( "apply cloud retired names require explicit prompt",
      (* oracle 0.164.0-alpha.9 has apply/cloud
         subcommands (registered version drift);
         upstream 52baeae retired both names: bare use
         is InvalidSubcommand, explicit -- prompt binds *)
      is_error_with [ "apply" ]
        "error: unrecognized subcommand 'apply'"
      && is_error_with [ "cloud" ]
           "error: unrecognized subcommand 'cloud'"
      && pos [ "--"; "apply" ] "prompt" = Some "apply"
      && pos [ "--"; "cloud" ] "prompt" = Some "cloud" );
    ( "resume last duplicate wording",
      is_error_with [ "resume"; "--last"; "--last" ]
        "error: the argument '--last' cannot be used \
         multiple times"
      && flag [ "resume"; "--last" ] "last" );
    ( "completion elvish bind and shell values wording",
      pos [ "completion"; "elvish" ] "shell"
      = Some "elvish"
      && is_error_with [ "completion"; "BASH" ]
           "[possible values: bash, elvish, fish, \
            powershell, zsh]" );
    ( "remote auth token env missing and empty bind",
      is_error_with [ "--remote-auth-token-env" ]
        "error: a value is required for \
         '--remote-auth-token-env <ENV_VAR>' but none \
         was supplied"
      && one [ "--remote-auth-token-env="; "hi" ]
           "remote_auth_token_env"
         = Some "" );
    ( "features enable missing required extra wording",
      is_error_with [ "features"; "enable" ]
        "error: the following required arguments were \
         not provided:"
      && is_error_with [ "features"; "enable" ] "<FEATURE>"
      && is_error_with [ "features"; "enable"; "x"; "y" ]
           "error: unexpected argument 'y' found" );
    ( "bogus subcommand and extra positional wording",
      is_error_with [ "features"; "bogus" ]
        "error: unrecognized subcommand 'bogus'"
      && is_error_with [ "agents"; "bogus" ]
           "error: unexpected argument 'bogus' found"
      && is_error_with [ "update"; "extra" ]
           "error: unexpected argument 'extra' found"
      && is_error_with [ "logout"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "empty and unicode prompt bind",
      pos [ "" ] "prompt" = Some ""
      && pos [ "exec"; "" ] "prompt" = Some "" );
    ( "enable comma value does not split bind",
      all [ "--enable"; "a,b"; "hi" ] "enable" = [ "a,b" ]
      && all [ "--disable"; "a,b"; "hi" ] "disable"
         = [ "a,b" ] );
    ( "mcp add env bind validator and doctor json dup",
      all [ "mcp"; "add"; "srv"; "--env"; "K=V"; "--"; "cmd" ]
        "env"
      = [ "K=V" ]
      && is_error_with
           [ "mcp"; "add"; "srv"; "--env"; "NOVAL" ]
           "environment entries must be in KEY=VALUE form"
      && is_error_with [ "doctor"; "--json"; "--json" ]
           "error: the argument '--json' cannot be used \
            multiple times" );


    (* round 77 parameter differential probes, oracle
       0.164.0-alpha.9 parse checks *)
    ( "dashdash hyphen prompt binds root exec",
      pos [ "--"; "-x" ] "prompt" = Some "-x"
      && pos [ "exec"; "--"; "-hi" ] "prompt"
         = Some "-hi" );
    ( "dashdash dash prompt then extra unexpected",
      pos [ "--"; "--" ] "prompt" = Some "--"
      && is_error_with [ "--"; "--"; "hi" ]
           "error: unexpected argument 'hi' found" );
    ( "single dash prompt binds root exec",
      pos [ "-" ] "prompt" = Some "-"
      && pos [ "exec"; "-" ] "prompt" = Some "-" );
    ( "version after prompt and exec short version",
      (match parse [ "hi"; "--version" ] with
       | Version -> true
       | _ -> false)
      && (match parse [ "exec"; "-V" ] with
          | Version -> true
          | _ -> false) );
    ( "help before subcommand word is root help",
      help_contains [ "--help"; "exec" ]
        "Usage: codex [OPTIONS] [PROMPT]"
      && help_contains [ "-h" ]
           "Usage: codex [OPTIONS] [PROMPT]" );
    ( "oss local provider free value binds",
      flag [ "--oss"; "--local-provider"; "bogus"; "hi" ]
        "oss"
      && one
           [ "--oss"; "--local-provider"; "bogus"; "hi" ]
           "oss_provider"
         = Some "bogus" );
    ( "unknown long equals strips value wording",
      is_error_with [ "--bogus=1" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "--=x" ]
           "error: unexpected argument '--' found" );
    ( "completion default shell bash binds",
      pos [ "completion" ] "shell" = Some "bash" );
    ( "review base commit conflict wording",
      is_error_with
        [ "review"; "--base"; "main"; "--commit"; "abc" ]
        "error: the argument '--base <BRANCH>' cannot \
         be used with '--commit <SHA>'"
      && is_error_with
           [ "exec"; "review"; "--base"; "main";
             "--commit"; "abc" ]
           "error: the argument '--base <BRANCH>' cannot \
            be used with '--commit <SHA>'" );
    ( "exec review uncommitted prompt conflict wording",
      is_error_with
        [ "exec"; "review"; "--uncommitted"; "extra1" ]
        "error: the argument '--uncommitted' cannot be \
         used with '[PROMPT]'" );
    ( "login both credential flags bind at parse",
      flag
        [ "login"; "--with-api-key"; "--with-access-token" ]
        "with_api_key"
      && flag
           [ "login"; "--with-api-key";
             "--with-access-token" ]
           "with_access_token" );
    ( "archive delete mcp get missing required wording",
      is_error_with [ "archive" ] "<SESSION>"
      && is_error_with [ "delete"; "--force" ] "<SESSION>"
      && is_error_with [ "mcp"; "get" ] "<NAME>" );
    ( "remote duplicate wording",
      is_error_with
        [ "--remote"; "ws://127.0.0.1:1"; "--remote";
          "ws://127.0.0.1:2"; "hi" ]
        "error: the argument '--remote <ADDR>' cannot be \
         used multiple times" );
    ( "config append multiple equals inside value",
      all [ "-c"; "a=1"; "-c"; "b=2"; "hi" ]
        "raw_overrides"
      = [ "a=1"; "b=2" ]
      && all [ "-c"; "a=b=c"; "hi" ] "raw_overrides"
         = [ "a=b=c" ] );
    ( "image comma delimiter splits empty segment errors",
      all
        [ "--image=a.png,b.png"; "--model"; "m1"; "hi" ]
        "images"
      = [ "a.png"; "b.png" ]
      && all
           [ "exec"; "--image=a.png,b.png"; "--model";
             "m1"; "hi" ]
           "images"
         = [ "a.png"; "b.png" ]
      && is_error_with [ "--image=,a.png"; "hi" ]
           "error: a value is required for '--image \
            <FILE>...' but none was supplied"
      && is_error_with [ "exec"; "--image=a.png,"; "hi" ]
           "error: a value is required for '--image \
            <FILE>...' but none was supplied" );
    ( "add dir append multiple binds",
      all [ "--add-dir"; "/tmp"; "--add-dir"; "/var"; "hi" ]
        "add_dir"
      = [ "/tmp"; "/var" ] );
    ( "enable append multiple accumulates",
      all [ "--enable"; "x"; "--enable"; "y"; "hi" ]
        "enable"
      = [ "x"; "y" ] );
    ( "skip git duplicate and yolo alias duplicate wording",
      is_error_with
        [ "exec"; "--skip-git-repo-check";
          "--skip-git-repo-check"; "hi" ]
        "error: the argument '--skip-git-repo-check' \
         cannot be used multiple times"
      && is_error_with [ "--yolo"; "--yolo"; "hi" ]
           "error: the argument \
            '--dangerously-bypass-approvals-and-sandbox' \
            cannot be used multiple times" );
    ( "resume session prompt and last session bind",
      pos [ "resume"; "abc123"; "extra" ] "session_id"
      = Some "abc123"
      && pos [ "resume"; "abc123"; "extra" ] "prompt"
         = Some "extra"
      && flag [ "resume"; "--last"; "abc123" ] "last" );
    ( "strict config before exec dispatch exec bind",
      flag [ "--strict-config"; "exec"; "hi" ]
        "strict_config"
      && pos [ "--strict-config"; "exec"; "hi" ] "prompt"
         = Some "hi"
      && flag [ "exec"; "--strict-config"; "hi" ]
           "strict_config" );
    ( "color root unexpected exec binds",
      is_error_with [ "--color"; "never"; "hi" ]
        "error: unexpected argument '--color' found"
      && one [ "exec"; "--color"; "never"; "hi" ] "color"
         = Some "never" );
    ( "doctor summary all and list json duplicate wording",
      flag [ "doctor"; "--summary"; "--all" ] "summary"
      && flag [ "doctor"; "--summary"; "--all" ] "all"
      && is_error_with [ "mcp"; "list"; "--json"; "--json" ]
           "error: the argument '--json' cannot be used \
            multiple times"
      && is_error_with
           [ "plugin"; "list"; "--json"; "--json" ]
           "error: the argument '--json' cannot be used \
            multiple times"
      && is_error_with [ "features"; "list"; "--json" ]
           "error: unexpected argument '--json' found" );


    (* round 78 parameter differential probes, oracle
       0.164.0-alpha.9 parse checks *)
    ( "abbreviated long flag similar tip wording",
      is_error_with [ "--mod"; "gpt"; "hi" ]
        "tip: a similar argument exists: '--model'"
      && is_error_with [ "doctor"; "--summar" ]
           "tip: a similar argument exists: '--summary'" );
    ( "short equals sandbox binds and changes",
      one [ "-s=read-only"; "hi" ] "sandbox_mode"
      = Some "read-only"
      && one [ "-s=workspace-write"; "hi" ] "sandbox_mode"
         = Some "workspace-write" );
    ( "model missing value and duplicate wording",
      is_error_with [ "--model" ]
        "error: a value is required for '--model <MODEL>' \
         but none was supplied"
      && is_error_with [ "-m"; "a"; "-m"; "b"; "hi" ]
           "error: the argument '--model <MODEL>' cannot \
            be used multiple times" );
    ( "cd duplicate and short missing wording",
      is_error_with
        [ "--cd"; "/tmp"; "--cd"; "/var"; "hi" ]
        "error: the argument '--cd <DIR>' cannot be used \
         multiple times"
      && is_error_with [ "-C" ]
           "error: a value is required for '--cd <DIR>' \
            but none was supplied" );
    ( "logout update extra positional unexpected",
      is_error_with [ "logout"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "update"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "features enable disable missing feature wording",
      is_error_with [ "features"; "enable" ] "<FEATURE>"
      && is_error_with [ "features"; "list"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "mcp add missing name command group wording",
      is_error_with [ "mcp"; "add" ] "<NAME>"
      && is_error_with [ "mcp"; "add" ]
           "<COMMAND|--url <URL>>"
      && is_error_with [ "mcp"; "remove" ] "<NAME>" );
    ( "exec output schema and last message missing dup",
      is_error_with [ "exec"; "--output-schema" ]
        "error: a value is required for '--output-schema \
         <FILE>' but none was supplied"
      && is_error_with [ "exec"; "-o" ]
           "error: a value is required for \
            '--output-last-message <FILE>' but none was \
            supplied"
      && is_error_with
           [
             "exec";
             "--output-last-message";
             "a";
             "--output-last-message";
             "b";
             "hi";
           ]
           "error: the argument '--output-last-message \
            <FILE>' cannot be used multiple times" );
    ( "exec ephemeral json duplicate wording",
      is_error_with
        [ "exec"; "--ephemeral"; "--ephemeral"; "hi" ]
        "error: the argument '--ephemeral' cannot be used \
         multiple times"
      && is_error_with [ "exec"; "--json"; "--json"; "hi" ]
           "error: the argument '--json' cannot be used \
            multiple times" );
    ( "profile duplicate wording root",
      is_error_with [ "-p"; "a"; "-p"; "b"; "hi" ]
        "error: the argument '--profile \
         <CONFIG_PROFILE_V2>' cannot be used multiple \
         times" );
    ( "disable appends multiple and changes",
      all [ "--disable"; "x"; "--disable"; "y"; "hi" ]
        "disable"
      = [ "x"; "y" ]
      && all [ "--disable"; "y"; "--disable"; "x"; "hi" ]
           "disable"
         = [ "y"; "x" ] );
    ( "fork last session and resume all last bind",
      flag [ "fork"; "--last"; "abc123" ] "last"
      && pos [ "fork"; "--last"; "abc123" ] "session_id"
         = Some "abc123"
      && flag [ "resume"; "--all"; "--last" ] "all"
      && flag [ "resume"; "--all"; "--last" ] "last" );
    ( "exec resume last session binds fork last rejects",
      flag [ "exec"; "resume"; "--last"; "abc123" ] "last"
      && pos
           [ "exec"; "resume"; "--last"; "abc123" ]
           "session_id"
         = Some "abc123"
      && is_error_with [ "exec"; "fork"; "--last"; "abc" ]
           "error: unexpected argument '--last' found" );
    ( "review title uncommitted binds",
      flag
        [ "review"; "--title"; "t"; "--uncommitted" ]
        "uncommitted"
      && one
           [ "review"; "--title"; "t"; "--uncommitted" ]
           "commit_title"
         = Some "t" );
    ( "remote auth token env missing wording",
      is_error_with [ "--remote-auth-token-env" ]
        "error: a value is required for \
         '--remote-auth-token-env <ENV_VAR>' but none was \
         supplied" );
    ( "help subcommand and alias e exec help",
      help_contains [ "help"; "exec" ]
        "Usage: codex exec [OPTIONS] [PROMPT]"
      && help_contains [ "e"; "--help" ]
           "Usage: codex exec [OPTIONS] [PROMPT]"
      && is_error_with [ "help"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    ( "ignore rules root unexpected exec duplicate",
      is_error_with [ "--ignore-rules"; "hi" ]
        "error: unexpected argument '--ignore-rules' found"
      && is_error_with
           [
             "exec";
             "--ignore-rules";
             "--ignore-rules";
             "hi";
           ]
           "error: the argument '--ignore-rules' cannot be \
            used multiple times"
      && flag [ "exec"; "--ignore-rules"; "hi" ]
           "ignore_rules" );
    ( "bypass hook trust duplicate approve sandbox conflict",
      is_error_with
        [
          "--dangerously-bypass-hook-trust";
          "--dangerously-bypass-hook-trust";
          "hi";
        ]
        "error: the argument \
         '--dangerously-bypass-hook-trust' cannot be used \
         multiple times"
      && is_error_with
           [ "--approve-for-me"; "-s"; "read-only"; "hi" ]
           "error: the argument '--approve-for-me' cannot \
            be used with '--sandbox <SANDBOX_MODE>'"
      && is_error_with
           [ "--approve-for-me"; "-a"; "never"; "hi" ]
           "error: the argument '--approve-for-me' cannot \
            be used with '--ask-for-approval \
            <APPROVAL_POLICY>'" );
    ( "include non interactive resume only fork rejects",
      flag [ "resume"; "--include-non-interactive" ]
        "include_non_interactive"
      && is_error_with
           [ "fork"; "--include-non-interactive" ]
           "error: unexpected argument \
            '--include-non-interactive' found"
      && is_error_with
           [ "exec"; "resume"; "--include-non-interactive" ]
           "error: unexpected argument \
            '--include-non-interactive' found" );
    ( "delete force duplicate archive extra wording",
      is_error_with [ "delete"; "--force"; "--force"; "abc" ]
        "error: the argument '--force' cannot be used \
         multiple times"
      && is_error_with [ "archive"; "abc"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "queue thread duplicate login status extra wording",
      is_error_with
        [
          "queue";
          "--thread";
          "a";
          "--thread";
          "b";
          "--message";
          "hi";
        ]
        "error: the argument '--thread <THREAD>' cannot \
         be used multiple times"
      && is_error_with [ "login"; "status"; "extra" ]
           "error: unexpected argument 'extra' found"
      && is_error_with [ "mcp"; "list"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "no alt screen duplicate root exec unexpected",
      is_error_with
        [ "--no-alt-screen"; "--no-alt-screen"; "hi" ]
        "error: the argument '--no-alt-screen' cannot be \
         used multiple times"
      && is_error_with [ "exec"; "--no-alt-screen"; "hi" ]
           "error: unexpected argument '--no-alt-screen' \
            found"
      && flag [ "--no-alt-screen"; "hi" ] "no_alt_screen" );
    ( "config enable add dir missing value wording",
      is_error_with [ "-c" ]
        "error: a value is required for '--config \
         <key=value>' but none was supplied"
      && is_error_with [ "exec"; "-c" ]
           "error: a value is required for '--config \
            <key=value>' but none was supplied"
      && is_error_with [ "--enable" ]
           "error: a value is required for '--enable \
            <FEATURE>' but none was supplied"
      && is_error_with [ "--add-dir" ]
           "error: a value is required for '--add-dir \
            <DIR>' but none was supplied" );
    ( "plugin remove missing and completion extra wording",
      is_error_with [ "plugin"; "remove" ]
        "<PLUGIN[@MARKETPLACE]>"
      && is_error_with [ "completion"; "bash"; "extra" ]
           "error: unexpected argument 'extra' found"
      && is_error_with [ "debug"; "models"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );

    (* round 79 parameter differential probes, oracle
       0.164.0-alpha.9 parse errors/help only *)
    ( "agents bogus and help wording",
      is_error_with [ "agents"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && help_contains [ "help"; "agents" ]
           "Open the agent command center" );
    ( "unarchive missing and extra wording",
      is_error_with [ "unarchive" ] "<SESSION>"
      && is_error_with [ "unarchive"; "abc"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "migrate rollouts bogus wording",
      is_error_with [ "migrate-rollouts"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "exec server bogus wording",
      is_error_with [ "exec-server"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "search duplicate root exec unexpected",
      is_error_with [ "--search"; "--search"; "hi" ]
        "error: the argument '--search' cannot be used \
         multiple times"
      && is_error_with [ "exec"; "--search"; "hi" ]
           "error: unexpected argument '--search' found"
      && flag [ "--search"; "hi" ] "web_search" );
    ( "not so yolo alias duplicate wording",
      is_error_with
        [ "--not-so-yolo"; "--not-so-yolo"; "hi" ]
        "error: the argument '--approve-for-me' cannot \
         be used multiple times"
      && flag [ "--not-so-yolo"; "hi" ] "auto_review" );
    ( "image missing value root exec wording",
      is_error_with [ "-i" ]
        "error: a value is required for '--image \
         <FILE>...' but none was supplied"
      && is_error_with [ "exec"; "-i" ]
           "error: a value is required for '--image \
            <FILE>...' but none was supplied" );
    ( "mcp get extra wording",
      is_error_with [ "mcp"; "get"; "abc"; "extra" ]
        "error: unexpected argument 'extra' found" );
    ( "plugin list extra add missing wording",
      is_error_with [ "plugin"; "list"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "plugin"; "add" ]
           "<PLUGIN[@MARKETPLACE]>" );
    ( "app server listen missing wording",
      is_error_with [ "app-server"; "--listen" ]
        "error: a value is required for '--listen \
         <URL>' but none was supplied" );
    ( "fork all binds",
      flag [ "fork"; "--all" ] "all" );
    ( "completion bogus flag wording",
      is_error_with [ "completion"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "exec color invalid value wording",
      is_error_with [ "exec"; "--color"; "bogus"; "hi" ]
        "error: invalid value 'bogus' for '--color \
         <COLOR>'" );
    ( "queue missing thread message wording",
      is_error_with [ "queue" ] "--thread <THREAD>"
      && is_error_with [ "queue" ] "--message <TEXT>" );
    ( "delete extra archive force wording",
      is_error_with [ "delete"; "abc"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "archive"; "--force"; "abc" ]
           "error: unexpected argument '--force' found" );
    ( "debug bogus wording",
      is_error_with [ "debug"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "sandbox permission profile missing wording",
      is_error_with [ "sandbox"; "-P" ]
        "error: a value is required for \
         '--permission-profile <NAME>' but none was \
         supplied" );
    ( "remote control bogus wording",
      is_error_with [ "remote-control"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "model empty equals duplicate wording",
      is_error_with [ "--model="; "--model=x"; "hi" ]
        "error: the argument '--model <MODEL>' cannot \
         be used multiple times" );
    ( "login status bogus wording",
      is_error_with [ "login"; "status"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "features bogus wording",
      is_error_with [ "features"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "login with api key flag binds parse",
      flag [ "login"; "--with-api-key" ] "with_api_key" );

    (* round 80 parameter differential probes, oracle
       0.164.0-alpha.9 parse errors/help only *)
    ( "logout bogus and extra wording",
      is_error_with [ "logout"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "logout"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "update bogus and extra wording",
      is_error_with [ "update"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "update"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "doctor bogus and summary duplicate wording",
      is_error_with [ "doctor"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with
           [ "doctor"; "--summary"; "--summary" ]
           "error: the argument '--summary' cannot be \
            used multiple times" );
    ( "mcp bogus and get missing wording",
      is_error_with [ "mcp"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "mcp"; "get" ] "<NAME>" );
    ( "plugin bogus and marketplace bogus wording",
      is_error_with [ "plugin"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with
           [ "plugin"; "marketplace"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "login bogus and device auth duplicate wording",
      is_error_with [ "login"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with
           [ "login"; "--device-auth"; "--device-auth" ]
           "error: the argument '--device-auth' cannot \
            be used multiple times" );
    ( "resume bogus and last duplicate wording",
      is_error_with [ "resume"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "resume"; "--last"; "--last" ]
           "error: the argument '--last' cannot be used \
            multiple times" );
    ( "fork bogus and last duplicate wording",
      is_error_with [ "fork"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "fork"; "--last"; "--last" ]
           "error: the argument '--last' cannot be used \
            multiple times" );
    ( "review bogus wording",
      is_error_with [ "review"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "help mcp and plugin wording",
      help_contains [ "help"; "mcp" ]
        "Usage: codex mcp [OPTIONS] <COMMAND>"
      && help_contains [ "help"; "plugin" ]
           "Usage: codex plugin [OPTIONS] <COMMAND>" );
    ( "exec review bogus wording",
      is_error_with [ "exec"; "review"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "sandbox bogus wording",
      is_error_with [ "sandbox"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "app server bogus wording",
      is_error_with [ "app-server"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "features list extra wording",
      is_error_with [ "features"; "list"; "extra" ]
        "error: unexpected argument 'extra' found" );
    ( "debug prompt input bogus wording",
      is_error_with [ "debug"; "prompt-input"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );
    ( "queue extra positional wording",
      is_error_with
        [
          "queue";
          "--thread";
          "a";
          "--message";
          "hi";
          "extra";
        ]
        "error: unexpected argument 'extra' found" );
    ( "archive and delete missing session wording",
      is_error_with [ "archive" ] "<SESSION>"
      && is_error_with [ "delete" ] "<SESSION>" );
    ( "remote missing value wording",
      is_error_with [ "--remote" ]
        "error: a value is required for '--remote \
         <ADDR>' but none was supplied" );
    ( "remote auth token env duplicate wording",
      is_error_with
        [
          "--remote-auth-token-env";
          "X";
          "--remote-auth-token-env";
          "Y";
          "hi";
        ]
        "error: the argument '--remote-auth-token-env \
         <ENV_VAR>' cannot be used multiple times" );
    ( "completion invalid shell wording",
      is_error_with [ "completion"; "bogus-shell" ]
        "error: invalid value 'bogus-shell' for \
         '[SHELL]'" );
    ( "plugin remove extra wording",
      is_error_with [ "plugin"; "remove"; "a"; "extra" ]
        "error: unexpected argument 'extra' found" );
    ( "help logout and doctor wording",
      help_contains [ "help"; "logout" ]
        "Usage: codex logout [OPTIONS]"
      && help_contains [ "help"; "doctor" ]
           "Usage: codex doctor [OPTIONS]" );


    (* round 81 parameter differential probes, oracle
       0.164.0-alpha.9 parse errors/help only *)
    ( "help resume and fork wording",
      help_contains [ "help"; "resume" ]
        "Usage: codex resume [OPTIONS] [SESSION_ID] \
         [PROMPT]"
      && help_contains [ "help"; "fork" ]
           "Usage: codex fork [OPTIONS] [SESSION_ID] \
            [PROMPT]" );
    ( "help review and completion wording",
      help_contains [ "help"; "review" ]
        "Usage: codex review [OPTIONS] [PROMPT]"
      && help_contains [ "help"; "completion" ]
           "Usage: codex completion [OPTIONS] [SHELL]" );
    ( "help sandbox and queue wording",
      help_contains [ "help"; "sandbox" ]
        "Usage: codex sandbox [OPTIONS] [COMMAND]... \
         [COMMAND]"
      && help_contains [ "help"; "queue" ]
           "Usage: codex queue [OPTIONS] --thread \
            <THREAD> --message <TEXT>" );
    ( "help archive and delete wording",
      help_contains [ "help"; "archive" ]
        "Usage: codex archive [OPTIONS] <SESSION>"
      && help_contains [ "help"; "delete" ]
           "Usage: codex delete [OPTIONS] <SESSION>" );
    ( "help login and update wording",
      help_contains [ "help"; "login" ]
        "Usage: codex login [OPTIONS] [COMMAND]"
      && help_contains [ "help"; "update" ]
           "Usage: codex update [OPTIONS]" );
    ( "help features and debug wording",
      help_contains [ "help"; "features" ]
        "Usage: codex features [OPTIONS] <COMMAND>"
      && help_contains [ "help"; "debug" ]
           "Usage: codex debug [OPTIONS] <COMMAND>" );
    ( "mcp get extra and login missing wording",
      is_error_with [ "mcp"; "get"; "a"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "mcp"; "login" ] "<NAME>" );
    ( "plugin marketplace add missing and list extra \
       wording",
      is_error_with [ "plugin"; "marketplace"; "add" ]
        "<SOURCE>"
      && is_error_with
           [ "plugin"; "marketplace"; "list"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "plugin add extra wording",
      is_error_with [ "plugin"; "add"; "a"; "extra" ]
        "error: unexpected argument 'extra' found" );
    ( "exec resume and fork bogus wording",
      is_error_with [ "exec"; "resume"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "exec"; "fork"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "queue thread and message missing wording",
      is_error_with [ "queue"; "--thread" ]
        "error: a value is required for '--thread \
         <THREAD>' but none was supplied"
      && is_error_with [ "queue"; "--message" ]
           "error: a value is required for '--message \
            <TEXT>' but none was supplied" );
    ( "archive and delete bogus wording",
      is_error_with [ "archive"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "delete"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "cd and config missing wording",
      is_error_with [ "--cd" ]
        "error: a value is required for '--cd <DIR>' \
         but none was supplied"
      && is_error_with [ "--config" ]
           "error: a value is required for '--config \
            <key=value>' but none was supplied" );
    ( "disable and profile missing wording",
      is_error_with [ "--disable" ]
        "error: a value is required for '--disable \
         <FEATURE>' but none was supplied"
      && is_error_with [ "--profile" ]
           "error: a value is required for '--profile \
            <CONFIG_PROFILE_V2>' but none was supplied" );
    ( "review uncommitted duplicate wording",
      is_error_with
        [ "review"; "--uncommitted"; "--uncommitted" ]
        "error: the argument '--uncommitted' cannot be \
         used multiple times" );
    ( "resume and fork all duplicate wording",
      is_error_with [ "resume"; "--all"; "--all" ]
        "error: the argument '--all' cannot be used \
         multiple times"
      && is_error_with [ "fork"; "--all"; "--all" ]
           "error: the argument '--all' cannot be used \
            multiple times" );
    ( "app server daemon and remote control start bogus \
       wording",
      is_error_with [ "app-server"; "daemon"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with
           [ "remote-control"; "start"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "features list and debug bogus wording",
      is_error_with [ "features"; "list"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "debug"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "sandbox cd and exec output last message missing \
       wording",
      is_error_with [ "sandbox"; "--cd" ]
        "error: a value is required for '--cd <DIR>' \
         but none was supplied"
      && is_error_with [ "exec"; "--output-last-message" ]
           "error: a value is required for \
            '--output-last-message <FILE>' but none was \
            supplied" );
    ( "login device auth extra and doctor summary extra \
       wording",
      is_error_with [ "login"; "--device-auth"; "extra" ]
        "error: unrecognized subcommand 'extra'"
      && is_error_with [ "doctor"; "--summary"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "resume and fork third positional wording",
      is_error_with
        [ "resume"; "--last"; "extra1"; "extra2"; "extra3" ]
        "error: unexpected argument 'extra3' found"
      && is_error_with
           [ "fork"; "--last"; "extra1"; "extra2"; "extra3" ]
           "error: unexpected argument 'extra3' found" );
    ( "mcp get bogus wording",
      is_error_with [ "mcp"; "get"; "--bogus" ]
        "error: unexpected argument '--bogus' found" );


    (* round 82 parameter differential probes, oracle
       0.164.0-alpha.9 parse errors/help only *)
    ( "help exec and app server wording",
      help_contains [ "help"; "exec" ]
        "Usage: codex exec [OPTIONS] [PROMPT]"
      && help_contains [ "help"; "app-server" ]
           "Usage: codex app-server [OPTIONS] [COMMAND]" );
    ( "help remote control and mcp get wording",
      help_contains [ "help"; "remote-control" ]
        "Usage: codex remote-control [OPTIONS] [COMMAND]"
      && help_contains [ "help"; "mcp"; "get" ]
           "Usage: codex mcp get [OPTIONS] <NAME>" );
    ( "exec output schema missing and color invalid \
       wording",
      is_error_with [ "exec"; "--output-schema" ]
        "error: a value is required for \
         '--output-schema <FILE>' but none was supplied"
      && is_error_with [ "exec"; "--color"; "bogus" ]
           "error: invalid value 'bogus' for \
            '--color <COLOR>'" );
    ( "root color unexpected and model missing wording",
      is_error_with [ "--color"; "bogus" ]
        "error: unexpected argument '--color' found"
      && is_error_with [ "--model" ]
           "error: a value is required for \
            '--model <MODEL>' but none was supplied" );
    ( "short model and add dir missing wording",
      is_error_with [ "-m" ]
        "error: a value is required for '--model <MODEL>' \
         but none was supplied"
      && is_error_with [ "--add-dir" ]
           "error: a value is required for \
            '--add-dir <DIR>' but none was supplied" );
    ( "image missing and exec ephemeral duplicate \
       wording",
      is_error_with [ "--image" ]
        "error: a value is required for \
         '--image <FILE>...' but none was supplied"
      && is_error_with
           [ "exec"; "--ephemeral"; "--ephemeral" ]
           "error: the argument '--ephemeral' cannot be \
            used multiple times" );
    ( "review base and commit missing wording",
      is_error_with [ "review"; "--base" ]
        "error: a value is required for '--base <BRANCH>' \
         but none was supplied"
      && is_error_with [ "review"; "--commit" ]
           "error: a value is required for \
            '--commit <SHA>' but none was supplied" );
    ( "review title missing and mcp add required \
       wording",
      is_error_with [ "review"; "--title" ]
        "error: a value is required for \
         '--title <TITLE>' but none was supplied"
      && is_error_with [ "mcp"; "add" ] "<NAME>" );
    ( "mcp remove required and list extra wording",
      is_error_with [ "mcp"; "remove" ] "<NAME>"
      && is_error_with [ "mcp"; "list"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "plugin list extra and marketplace remove \
       required wording",
      is_error_with [ "plugin"; "list"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with
           [ "plugin"; "marketplace"; "remove" ]
           "<MARKETPLACE_NAME>" );
    ( "features enable required and disable extra \
       wording",
      is_error_with [ "features"; "enable" ] "<FEATURE>"
      && is_error_with
           [ "features"; "disable"; "a"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "remote control bogus and sandbox permission \
       profile missing wording",
      is_error_with [ "remote-control"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "sandbox"; "--permission-profile" ]
           "error: a value is required for \
            '--permission-profile <NAME>' but none was \
            supplied" );
    ( "completion extra and queue thread duplicate \
       wording",
      is_error_with [ "completion"; "bash"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with
           [ "queue"; "--thread"; "a"; "--thread"; "b";
             "--message"; "x" ]
           "error: the argument '--thread <THREAD>' \
            cannot be used multiple times" );
    ( "resume include non interactive duplicate and \
       fork unexpected wording",
      is_error_with
        [ "resume"; "--include-non-interactive";
          "--include-non-interactive" ]
        "error: the argument \
         '--include-non-interactive' cannot be used \
         multiple times"
      && is_error_with
           [ "fork"; "--include-non-interactive" ]
           "error: unexpected argument \
            '--include-non-interactive' found" );
    ( "exec json and root search duplicate wording",
      is_error_with [ "exec"; "--json"; "--json" ]
        "error: the argument '--json' cannot be used \
         multiple times"
      && is_error_with [ "--search"; "--search" ]
           "error: the argument '--search' cannot be used \
            multiple times" );
    ( "login with api key extra and debug models bogus \
       wording",
      is_error_with [ "login"; "--with-api-key"; "extra" ]
        "error: unrecognized subcommand 'extra'"
      && is_error_with [ "debug"; "models"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "app server listen missing and exec skip git \
       duplicate wording",
      is_error_with [ "app-server"; "--listen" ]
        "error: a value is required for '--listen <URL>' \
         but none was supplied"
      && is_error_with
           [ "exec"; "--skip-git-repo-check";
             "--skip-git-repo-check" ]
           "error: the argument \
            '--skip-git-repo-check' cannot be used \
            multiple times" );
    ( "mcp get named bogus and features list bogus \
       wording",
      is_error_with [ "mcp"; "get"; "a"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "features"; "list"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "help exec resume wording",
      help_contains [ "help"; "exec"; "resume" ]
        "Usage: codex exec resume [OPTIONS] [SESSION_ID] \
         [PROMPT]" );
    ( "exec color missing wording",
      is_error_with [ "exec"; "--color" ]
        "error: a value is required for '--color <COLOR>' \
         but none was supplied" );
    ( "review uncommitted with base conflict wording",
      is_error_with
        [ "review"; "--uncommitted"; "--base"; "main" ]
        "error: the argument '--uncommitted' cannot be \
         used with '--base <BRANCH>'" );
    ( "queue message duplicate wording",
      is_error_with
        [ "queue"; "--thread"; "a"; "--message"; "x";
          "--message"; "y" ]
        "error: the argument '--message <TEXT>' cannot \
         be used multiple times" );

    (* round 83 parameter differential probes, oracle
       0.164.0-alpha.9 parse errors/help only *)
    ( "help mcp add and remove wording",
      help_contains [ "help"; "mcp"; "add" ]
        "Usage: codex mcp add [OPTIONS] <NAME> \
         (--url <URL> | -- <COMMAND>...)"
      && help_contains [ "help"; "mcp"; "remove" ]
           "Usage: codex mcp remove [OPTIONS] <NAME>" );
    ( "help mcp list and plugin marketplace wording",
      help_contains [ "help"; "mcp"; "list" ]
        "Usage: codex mcp list [OPTIONS]"
      && help_contains [ "help"; "plugin"; "marketplace" ]
           "Usage: codex plugin marketplace [OPTIONS] \
            <COMMAND>" );
    ( "help plugin add and list wording",
      help_contains [ "help"; "plugin"; "add" ]
        "Usage: codex plugin add [OPTIONS] \
         <PLUGIN[@MARKETPLACE]>"
      && help_contains [ "help"; "plugin"; "list" ]
           "Usage: codex plugin list [OPTIONS]" );
    ( "help features enable and disable wording",
      help_contains [ "help"; "features"; "enable" ]
        "Usage: codex features enable [OPTIONS] <FEATURE>"
      && help_contains [ "help"; "features"; "disable" ]
           "Usage: codex features disable [OPTIONS] \
            <FEATURE>" );
    ( "help features list and debug models wording",
      help_contains [ "help"; "features"; "list" ]
        "Usage: codex features list [OPTIONS]"
      && help_contains [ "help"; "debug"; "models" ]
           "Usage: codex debug models [OPTIONS]" );
    ( "help debug prompt input and app server daemon \
       wording",
      help_contains [ "help"; "debug"; "prompt-input" ]
        "Usage: codex debug prompt-input [OPTIONS] [PROMPT]"
      && help_contains [ "help"; "app-server"; "daemon" ]
           "Usage: codex app-server daemon [OPTIONS] \
            <COMMAND>" );
    ( "help remote control start and stop wording",
      help_contains [ "help"; "remote-control"; "start" ]
        "Usage: codex remote-control start [OPTIONS]"
      && help_contains [ "help"; "remote-control"; "stop" ]
           "Usage: codex remote-control stop [OPTIONS]" );
    ( "help login status and queue wording",
      help_contains [ "help"; "login"; "status" ]
        "Usage: codex login status [OPTIONS]"
      && help_contains [ "help"; "queue" ]
           "Usage: codex queue [OPTIONS] --thread <THREAD> \
            --message <TEXT>" );
    ( "mcp add env and bearer token env var missing \
       wording",
      is_error_with [ "mcp"; "add"; "x"; "--env" ]
        "error: a value is required for \
         '--env <KEY=VALUE>' but none was supplied"
      && is_error_with
           [ "mcp"; "add"; "x"; "--bearer-token-env-var" ]
           "error: a value is required for \
            '--bearer-token-env-var <ENV_VAR>' but none \
            was supplied" );
    ( "plugin add and remove required wording",
      is_error_with [ "plugin"; "add" ]
        "<PLUGIN[@MARKETPLACE]>"
      && is_error_with [ "plugin"; "remove" ]
           "<PLUGIN[@MARKETPLACE]>" );
    ( "features disable required and debug models extra \
       wording",
      is_error_with [ "features"; "disable" ] "<FEATURE>"
      && is_error_with [ "debug"; "models"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "exec review commit and title missing wording",
      is_error_with [ "exec"; "review"; "--commit" ]
        "error: a value is required for '--commit <SHA>' \
         but none was supplied"
      && is_error_with [ "exec"; "review"; "--title" ]
           "error: a value is required for \
            '--title <TITLE>' but none was supplied" );
    ( "exec review uncommitted commit conflict and \
       review base duplicate wording",
      is_error_with
        [ "exec"; "review"; "--uncommitted"; "--commit"; "x" ]
        "error: the argument '--uncommitted' cannot be \
         used with '--commit <SHA>'"
      && is_error_with
           [ "review"; "--base"; "a"; "--base"; "b" ]
           "error: the argument '--base <BRANCH>' cannot \
            be used multiple times" );
    ( "remote control stop extra and login status extra \
       wording",
      is_error_with [ "remote-control"; "stop"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "login"; "status"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "exec and root short cd missing wording",
      is_error_with [ "exec"; "-C" ]
        "error: a value is required for '--cd <DIR>' but \
         none was supplied"
      && is_error_with [ "-C" ]
           "error: a value is required for '--cd <DIR>' \
            but none was supplied" );
    ( "exec add dir missing and queue thread missing \
       wording",
      is_error_with [ "exec"; "--add-dir" ]
        "error: a value is required for '--add-dir <DIR>' \
         but none was supplied"
      && is_error_with [ "queue"; "--thread" ]
           "error: a value is required for \
            '--thread <THREAD>' but none was supplied" );
    ( "queue message missing and resume cd missing \
       wording",
      is_error_with [ "queue"; "--message" ]
        "error: a value is required for \
         '--message <TEXT>' but none was supplied"
      && is_error_with [ "resume"; "--cd" ]
           "error: a value is required for '--cd <DIR>' \
            but none was supplied" );
    ( "fork cd missing and exec resume image missing \
       wording",
      is_error_with [ "fork"; "--cd" ]
        "error: a value is required for '--cd <DIR>' but \
         none was supplied"
      && is_error_with [ "exec"; "resume"; "--image" ]
           "error: a value is required for \
            '--image <FILE>' but none was supplied" );
    ( "sandbox state json missing and queue bogus \
       wording",
      is_error_with [ "sandbox"; "--sandbox-state-json" ]
        "error: a value is required for \
         '--sandbox-state-json <JSON>' but none was \
         supplied"
      && is_error_with [ "queue"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "exec and root oss duplicate wording",
      is_error_with [ "exec"; "--oss"; "--oss" ]
        "error: the argument '--oss' cannot be used \
         multiple times"
      && is_error_with [ "--oss"; "--oss" ]
           "error: the argument '--oss' cannot be used \
            multiple times" );
    ( "exec full auto unexpected and debug prompt input \
       bogus wording",
      is_error_with [ "exec"; "--full-auto" ]
        "error: unexpected argument '--full-auto' found"
      && is_error_with [ "debug"; "prompt-input"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "completion bogus invalid and doctor bogus \
       wording",
      is_error_with [ "completion"; "bogus" ]
        "error: invalid value 'bogus' for '[SHELL]'"
      && is_error_with [ "doctor"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );


    (* round 84 parameter differential probes, oracle
       0.164.0-alpha.9 parse errors/help only *)
    ( "help unarchive and migrate rollouts wording",
      help_contains [ "help"; "unarchive" ]
        "Usage: codex unarchive [OPTIONS] <SESSION>"
      && help_contains [ "help"; "migrate-rollouts" ]
           "Usage: codex migrate-rollouts [OPTIONS]" );
    ( "help agents and exec server wording",
      help_contains [ "help"; "agents" ]
        "Usage: codex agents [OPTIONS]"
      && help_contains [ "help"; "exec-server" ]
           "Usage: codex exec-server [OPTIONS] [COMMAND]" );
    ( "help plugin remove and marketplace add wording",
      help_contains [ "help"; "plugin"; "remove" ]
        "Usage: codex plugin remove [OPTIONS] \
         <PLUGIN[@MARKETPLACE]>"
      && help_contains
           [ "help"; "plugin"; "marketplace"; "add" ]
           "Usage: codex plugin marketplace add \
            [OPTIONS] <SOURCE>" );
    ( "help marketplace list and upgrade wording",
      help_contains
        [ "help"; "plugin"; "marketplace"; "list" ]
        "Usage: codex plugin marketplace list [OPTIONS]"
      && help_contains
           [ "help"; "plugin"; "marketplace"; "upgrade" ]
           "Usage: codex plugin marketplace upgrade \
            [OPTIONS] [MARKETPLACE_NAME]" );
    ( "help marketplace remove and mcp login wording",
      help_contains
        [ "help"; "plugin"; "marketplace"; "remove" ]
        "Usage: codex plugin marketplace remove \
         [OPTIONS] <MARKETPLACE_NAME>"
      && help_contains [ "help"; "mcp"; "login" ]
           "Usage: codex mcp login [OPTIONS] <NAME>" );
    ( "help mcp logout and get wording",
      help_contains [ "help"; "mcp"; "logout" ]
        "Usage: codex mcp logout [OPTIONS] <NAME>"
      && help_contains [ "help"; "mcp"; "get" ]
           "Usage: codex mcp get [OPTIONS] <NAME>" );
    ( "help app server proxy and generate json schema \
       wording",
      help_contains [ "help"; "app-server"; "proxy" ]
        "Usage: codex app-server proxy [OPTIONS]"
      && help_contains
           [ "help"; "app-server"; "generate-json-schema" ]
           "Usage: codex app-server \
            generate-json-schema [OPTIONS] --out <DIR>" );
    ( "help daemon start and version wording",
      help_contains
        [ "help"; "app-server"; "daemon"; "start" ]
        "Usage: codex app-server daemon start [OPTIONS]"
      && help_contains
           [ "help"; "app-server"; "daemon"; "version" ]
           "Usage: codex app-server daemon version \
            [OPTIONS]" );
    ( "help debug app server and exec server forward \
       wording",
      help_contains [ "help"; "debug"; "app-server" ]
        "Usage: codex debug app-server [OPTIONS] \
         <COMMAND>"
      && help_contains [ "help"; "exec-server"; "forward" ]
           "Usage: codex exec-server forward [OPTIONS] \
            --remote <URL> --environment-id <ID> \
            --connect <URL>" );
    ( "help sandbox uninstall and generate ts wording",
      help_contains [ "help"; "sandbox"; "uninstall" ]
        "Usage: codex sandbox uninstall [OPTIONS]"
      && help_contains
           [ "help"; "app-server"; "generate-ts" ]
           "Usage: codex app-server generate-ts \
            [OPTIONS] --out <DIR>" );
    ( "marketplace add and remove required wording",
      is_error_with [ "plugin"; "marketplace"; "add" ]
        "<SOURCE>"
      && is_error_with [ "plugin"; "marketplace"; "remove" ]
           "<MARKETPLACE_NAME>" );
    ( "marketplace list extra and mcp login required \
       wording",
      is_error_with
        [ "plugin"; "marketplace"; "list"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "mcp"; "login" ] "<NAME>" );
    ( "mcp logout required and get extra wording",
      is_error_with [ "mcp"; "logout" ] "<NAME>"
      && is_error_with [ "mcp"; "get"; "x"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "generate json schema out required and missing \
       wording",
      is_error_with
        [ "app-server"; "generate-json-schema" ]
        "--out <DIR>"
      && is_error_with
           [ "app-server"; "generate-json-schema"; "--out" ]
           "error: a value is required for '--out <DIR>' \
            but none was supplied" );
    ( "app server proxy and daemon start extra wording",
      is_error_with [ "app-server"; "proxy"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with
           [ "app-server"; "daemon"; "start"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "daemon version extra and debug app server bogus \
       wording",
      is_error_with
        [ "app-server"; "daemon"; "version"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "debug"; "app-server"; "bogus" ]
           "error: unrecognized subcommand 'bogus'" );
    ( "exec server forward environment and connect \
       missing wording",
      is_error_with
        [ "exec-server"; "forward"; "--environment-id" ]
        "error: a value is required for \
         '--environment-id <ID>' but none was supplied"
      && is_error_with
           [ "exec-server"; "forward"; "--connect" ]
           "error: a value is required for \
            '--connect <URL>' but none was supplied" );
    ( "sandbox uninstall and migrate rollouts extra \
       wording",
      is_error_with [ "sandbox"; "uninstall"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "migrate-rollouts"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "agents and archive remote missing wording",
      is_error_with [ "agents"; "--remote" ]
        "error: a value is required for \
         '--remote <ADDR>' but none was supplied"
      && is_error_with [ "archive"; "--remote" ]
           "error: a value is required for \
            '--remote <ADDR>' but none was supplied" );
    ( "plugin remove marketplace and mcp login scopes \
       missing wording",
      is_error_with [ "plugin"; "remove"; "--marketplace" ]
        "error: a value is required for \
         '--marketplace <MARKETPLACE>' but none was \
         supplied"
      && is_error_with [ "mcp"; "login"; "x"; "--scopes" ]
           "error: a value is required for \
            '--scopes <SCOPE,SCOPE>' but none was \
            supplied" );
    ( "daemon bootstrap extra and remote control start \
       bogus wording",
      is_error_with
        [ "app-server"; "daemon"; "bootstrap"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with
           [ "remote-control"; "start"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "exec server bogus and mcp logout extra wording",
      is_error_with [ "exec-server"; "bogus" ]
        "error: unrecognized subcommand 'bogus'"
      && is_error_with [ "mcp"; "logout"; "x"; "y" ]
           "error: unexpected argument 'y' found" );
    ( "features bogus subcommand and unarchive bogus \
       flag wording",
      is_error_with [ "features"; "bogus" ]
        "error: unrecognized subcommand 'bogus'"
      && is_error_with [ "unarchive"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "features list extra and enable required wording",
      is_error_with [ "features"; "list"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "features"; "enable" ] "<FEATURE>" );
    ( "features disable required and queue help wording",
      is_error_with [ "features"; "disable" ] "<FEATURE>"
      && help_contains [ "queue"; "--help" ]
           "Queue a message for an existing session" );
    ( "queue extra and last flag wording",
      is_error_with
        [ "queue"; "extra1"; "extra2"; "extra3" ]
        "error: unexpected argument 'extra1' found"
      && is_error_with [ "queue"; "--last" ]
           "error: unexpected argument '--last' found" );
    ( "fork and delete bogus flag wording",
      is_error_with [ "fork"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "delete"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "resume bogus flag and apply prompt fallback \
       wording",
      is_error_with [ "resume"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "apply" ]
           "error: unrecognized subcommand 'apply'" );
    ( "login bogus and logout extra wording",
      is_error_with [ "login"; "bogus" ]
        "error: unrecognized subcommand 'bogus'"
      && is_error_with [ "logout"; "extra" ]
           "error: unexpected argument 'extra' found" );
    ( "completion bogus shell and doctor bogus wording",
      is_error_with [ "completion"; "bogus" ]
        "error: invalid value 'bogus' for '[SHELL]'"
      && is_error_with [ "doctor"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "update extra and review bogus wording",
      is_error_with [ "update"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with [ "review"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "cloud retired name and bogus flag wording",
      is_error_with [ "cloud" ]
        "error: unrecognized subcommand 'cloud'"
      && pos [ "--"; "cloud" ] "prompt" = Some "cloud" );
    ( "delete force extra and completion shells wording",
      is_error_with
        [ "delete"; "--force"; "extra1"; "extra2" ]
        "error: unexpected argument 'extra2' found"
      && is_error_with [ "completion"; "bogus" ]
           "[possible values: bash, elvish, fish, \
            powershell, zsh]" );
    (* round 86 probes, oracle 0.164.0-alpha.9 *)
    ( "mcp add url missing and marketplace ref missing \
       wording",
      is_error_with [ "mcp"; "add"; "x"; "--url" ]
        "error: a value is required for '--url <URL>' \
         but none was supplied"
      && is_error_with
           [ "plugin"; "marketplace"; "add"; "x"; "--ref" ]
           "error: a value is required for '--ref <REF>' \
            but none was supplied" );
    ( "marketplace sparse missing and features enable \
       bogus wording",
      is_error_with
        [ "plugin"; "marketplace"; "add"; "x"; "--sparse" ]
        "error: a value is required for \
         '--sparse <PATH>' but none was supplied"
      && is_error_with [ "features"; "enable"; "x"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "exec resume last duplicate and review uncommitted \
       prompt conflict wording",
      is_error_with
        [ "exec"; "resume"; "--last"; "--last" ]
        "error: the argument '--last' cannot be used \
         multiple times"
      && is_error_with [ "review"; "--uncommitted"; "extra" ]
           "error: the argument '--uncommitted' cannot be \
            used with '[PROMPT]'" );
    ( "debug prompt input second positional and completion \
       bogus wording",
      is_error_with [ "debug"; "prompt-input"; "a"; "b" ]
        "error: unexpected argument 'b' found"
      && is_error_with [ "completion"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "doctor json duplicate and update bogus wording",
      is_error_with [ "doctor"; "--json"; "--json" ]
        "error: the argument '--json' cannot be used \
         multiple times"
      && is_error_with [ "update"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "agents bogus and unarchive second positional \
       wording",
      is_error_with [ "agents"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "unarchive"; "a"; "b" ]
           "error: unexpected argument 'b' found" );
    ( "fork last duplicate and mcp get json duplicate \
       wording",
      is_error_with [ "fork"; "--last"; "--last" ]
        "error: the argument '--last' cannot be used \
         multiple times"
      && is_error_with
           [ "mcp"; "get"; "x"; "--json"; "--json" ]
           "error: the argument '--json' cannot be used \
            multiple times" );
    ( "plugin list marketplace missing and marketplace \
       upgrade bogus wording",
      is_error_with [ "plugin"; "list"; "--marketplace" ]
        "error: a value is required for \
         '--marketplace <MARKETPLACE>' but none was \
         supplied"
      && is_error_with
           [ "plugin"; "marketplace"; "upgrade"; "--bogus" ]
           "error: unexpected argument '--bogus' found" );
    ( "login status bogus and exec fork all wording",
      is_error_with [ "login"; "status"; "--bogus" ]
        "error: unexpected argument '--bogus' found"
      && is_error_with [ "exec"; "fork"; "--all" ]
           "error: unexpected argument '--all' found" );
    ( "queue message extra and app server listen extra \
       wording",
      is_error_with [ "queue"; "--message"; "hi"; "extra" ]
        "error: unexpected argument 'extra' found"
      && is_error_with
           [ "app-server"; "--listen"; "stdio://"; "extra" ]
           "error: unrecognized subcommand 'extra'" );
    ( "exec review base prompt conflict and mcp add env \
       missing wording",
      is_error_with
        [ "exec"; "review"; "--base"; "main"; "extra" ]
        "error: the argument '--base <BRANCH>' cannot be \
         used with '[PROMPT]'"
      && is_error_with [ "mcp"; "add"; "x"; "--env" ]
           "error: a value is required for \
            '--env <KEY=VALUE>' but none was supplied" );
  ]
