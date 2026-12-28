(* Environment-filtering boundary semantics, completeness
   deepening round 64 (sandbox line).

   Upstream: codex-rs/protocol/src/shell_environment.rs
   (NON_INHERITABLE_ENV_VARS, is_non_inheritable_env_var,
   set_tool_call_id_env_var, scrub_non_inheritable_env_vars,
   populate_env steps 1-6 plus the final restricted retain,
   UNIX_CORE_ENV_VARS), protocol/src/config_types.rs
   (ShellEnvironmentPolicy, EnvironmentVariablePattern =
   WildMatchPattern<'*','?'> new_case_insensitive),
   exec-server/src/local_process.rs (child_env,
   apply_exec_metadata, shell_environment_policy), and
   core/src/spawn.rs (spawn_child_async env retain,
   CODEX_SANDBOX_NETWORK_DISABLED marker) at 52baeae.
   Earlier rounds deepened the bwrap filesystem planner,
   protected-path spelling/symlink walk (63) and seccomp/
   mount render (62); this round re-embodies the environment
   filtering algebra under upstream names, cross-checking the
   production bodies (Codex_debug_sandbox_command,
   Codex_local_process, Codex_spawn_exec,
   Codex_fs_sandbox_helper_semantics) on shared scenarios.

   56 bodies: non-inheritable table 8 (exact nine-name table,
   case-insensitive match, near-miss names kept,
   SPIFFE_ENDPOINT_SOCKET kept, session/thread/tool names
   kept, empty/short names kept, scrubber removal set over
   inherited plus configured names, predicate agreement
   across production modules), wildmatch pattern 12 (star
   over empty, question arity, question over one multibyte
   character, Cyrillic fold, Greek fold, Latin-1 fold,
   literal dot anchoring, *KEY* substring, star backtrack,
   empty pattern, star-heavy termination, question exclude
   removing a multibyte name), populate_env 18 (inherit all,
   inherit none, core case-insensitive, core drops non-core
   secret, default KEY/SECRET/TOKEN excludes, ignore-default
   keeps KEY, custom exclude, set override, set cannot
   restore restricted, set KEY after excludes kept,
   include_only after set, include_only cannot re-add
   excluded, filters form, unknown inherit inherits nothing,
   duplicate later wins, case-variant duplicates kept,
   thread id after include_only, restricted dropped despite
   include_only), child_env/metadata 12 (exact env, policy
   plus overlay, overlay restricted dropped, exit marker
   exact-name only, absent metadata preserves thread and
   drops stale tool call, thread-only metadata, tool-only
   metadata, empty metadata, NUL tool id, empty tool id,
   set_tool_call mixed-case kept, metadata overrides policy
   set), spawn/debug env 6 (spawn scrub, restricted marker
   override, enabled stale marker kept, debug child_env
   scrub, debug marker with scrub, network env after scrub).

   Upstream allowances kept exactly, never tightened:
   SPIFFE_ENDPOINT_SOCKET and CODEX_SESSION_ID/THREAD_ID are
   inheritable, a set entry named like a default-excluded
   KEY survives (set runs after excludes), mixed-case
   CODEX_THREAD_ID/CODEX_TOOL_CALL_ID spellings are distinct
   Unix variables and survive metadata rewriting, and a
   stale CODEX_SANDBOX_NETWORK_DISABLED stays when the
   network policy is enabled (spawn only sets it when
   restricted).  platform_verified = false: plan-only 0, but
   the full platform argv stays unverified in this VM, never
   fake-green.  ococ overlap registered only: no ococ
   shell-environment filtering code to reuse; the config
   line's unicode wildmatch was noted, not linked. *)

let platform_verified = false

let deepened_count = 56

module Dbg = Codex_debug_sandbox_command
module Lp = Codex_local_process
module Sp = Codex_spawn_exec
module Fs = Codex_fs_sandbox_helper_semantics

(* ---- shell_environment.rs transcription ---- *)

let codex_session_id_env_var = "CODEX_SESSION_ID"
let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"

let non_inheritable_env_vars = Dbg.non_inheritable_env_vars
let is_non_inheritable_env_var = Dbg.is_non_inheritable_env_var
let env_pattern_matches = Dbg.env_pattern_matches
let unix_core_env_vars = Dbg.unix_core_env_vars

(* scrub_non_inheritable_env_vars removal set: every restricted
   name unconditionally, plus any inherited or configured name
   matching case-insensitively. *)
let scrub_removed_names ~inherited ~configured =
  let extra =
    List.filter is_non_inheritable_env_var (inherited @ configured)
  in
  List.sort_uniq String.compare (non_inheritable_env_vars @ extra)

type inherit_strategy = Inherit_all | Inherit_none | Inherit_core

(* populate_env steps 1-6 plus the restricted retain. *)
let populate_env ~vars ~inherit_strategy ~ignore_default_excludes ~exclude ~set
    ~include_only ~thread_id =
  let dedupe entries =
    List.fold_left
      (fun acc (key, value) -> (key, value) :: List.remove_assoc key acc)
      [] entries
    |> List.rev
  in
  let matches_any name patterns =
    List.exists (fun pattern -> env_pattern_matches pattern name) patterns
  in
  let env =
    match inherit_strategy with
    | Inherit_all -> vars
    | Inherit_none -> []
    | Inherit_core ->
        List.filter
          (fun (key, _) ->
            List.exists
              (fun allowed ->
                String.lowercase_ascii allowed = String.lowercase_ascii key)
              unix_core_env_vars)
          vars
  in
  let env = dedupe env in
  let env =
    if ignore_default_excludes then env
    else
      List.filter
        (fun (key, _) ->
          not (matches_any key [ "*KEY*"; "*SECRET*"; "*TOKEN*" ]))
        env
  in
  let env =
    if exclude = [] then env
    else List.filter (fun (key, _) -> not (matches_any key exclude)) env
  in
  let env = dedupe (env @ set) in
  let env =
    if include_only = [] then env
    else List.filter (fun (key, _) -> matches_any key include_only) env
  in
  let env =
    match thread_id with
    | Some id ->
        (codex_thread_id_env_var, id)
        :: List.remove_assoc codex_thread_id_env_var env
    | None -> env
  in
  List.filter (fun (key, _) -> not (is_non_inheritable_env_var key)) env

(* ---- probe helpers ---- *)

type probe = { probe_name : string; probe_passed : bool }

let sorted env = List.sort (fun (a, _) (b, _) -> String.compare a b) env
let env_eq a b = sorted a = sorted b
let names env = List.map fst (sorted env)

let policy ?(inherit_name = "all") ?(ignore_default_excludes = true)
    ?(exclude = []) ?(set = []) ?(include_only = []) ?(filters = []) () =
  { Dbg.shell_env_inherit = inherit_name;
    shell_env_ignore_default_excludes = ignore_default_excludes;
    shell_env_exclude = exclude;
    shell_env_set = set;
    shell_env_include_only = include_only;
    shell_env_filters = filters }

let shell_env vars p = Dbg.create_shell_env ~vars p

let child ~policy_env ~params_env ~metadata =
  Lp.child_env ~policy_env ~params_env
    ~is_non_inheritable:is_non_inheritable_env_var ~metadata

let debug_cmd env network_enabled =
  { Dbg.sandbox_exe = None;
    sandbox_policy_cwd = "/ws";
    command_cwd = "/ws";
    permission_profile_json = "{}";
    enforcement = Dbg.Managed;
    network_enabled;
    env;
    transparent_tcp = false;
    use_legacy_landlock = false;
    managed_network_json = None;
    expected_cwd_identity = None;
    inherit_pid_namespace = false;
    command = [ "/bin/true" ] }

let negative_probes =
  let probe probe_name probe_passed = { probe_name; probe_passed } in
  [ (* ---- non-inheritable table ---- *)
    probe "non-inheritable table exact nine"
      (non_inheritable_env_vars
       = [ "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN"; "NODE_REPL_AUTH_TOKEN";
           "CODEX_GUARDIAN_DECISIONS_API_KEY"; "OPENAI_FEDERATION_RULE_ID";
           "OPENAI_IDENTITY_TOKEN_FILE"; "OPENAI_IDENTITY_TOKEN_SOURCE";
           "OPENAI_SPIFFE_AUDIENCE"; "OPENAI_SPIFFE_ID";
           "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ]);
    probe "non-inheritable case-insensitive"
      (List.for_all
         (fun name ->
           is_non_inheritable_env_var (String.lowercase_ascii name)
           && is_non_inheritable_env_var name)
         non_inheritable_env_vars);
    probe "non-inheritable near-miss kept"
      (not
         (List.exists is_non_inheritable_env_var
            [ "XNODE_REPL_AUTH_TOKEN"; "NODE_REPL_AUTH_TOKEN_X";
              "NODE_REPL_AUTH"; "OPENAI_SPIFFE_ID2"; "OPENAI_SPIFFE" ]));
    probe "spiffe endpoint socket kept"
      (not (is_non_inheritable_env_var "SPIFFE_ENDPOINT_SOCKET"));
    probe "session thread tool names kept"
      (not
         (List.exists is_non_inheritable_env_var
            [ codex_session_id_env_var; codex_thread_id_env_var;
              codex_tool_call_id_env_var ]));
    probe "empty and short names kept"
      (not (List.exists is_non_inheritable_env_var [ ""; "A"; "TOKEN" ]));
    probe "scrubber removal set inherited plus configured"
      (let removed =
         scrub_removed_names
           ~inherited:[ "PATH"; "node_repl_auth_token"; "SAFE" ]
           ~configured:[ "OpenAI_Spiffe_Id"; "OTHER" ]
       in
       List.mem "node_repl_auth_token" removed
       && List.mem "OpenAI_Spiffe_Id" removed
       && List.mem "CODEX_GUARDIAN_DECISIONS_API_KEY" removed
       && not (List.mem "PATH" removed)
       && not (List.mem "SAFE" removed));
    probe "predicate agreement across production modules"
      (List.for_all
         (fun name ->
           Dbg.is_non_inheritable_env_var name
           = Fs.is_non_inheritable_env_var name)
         (non_inheritable_env_vars
          @ [ "path"; "SPIFFE_ENDPOINT_SOCKET"; "node_repl_auth_token" ]));
    (* ---- wildmatch pattern ---- *)
    probe "pattern star over empty"
      (env_pattern_matches "*" "" && env_pattern_matches "**" "anything");
    probe "pattern question arity"
      (env_pattern_matches "P?TH" "PATH"
       && not (env_pattern_matches "P?TH" "PTH")
       && not (env_pattern_matches "?" ""));
    probe "pattern question one multibyte character"
      (env_pattern_matches "?" "\xc3\xa9"
       && not (env_pattern_matches "?" "\xc3\xa9\xc3\xa9"));
    probe "pattern cyrillic fold"
      (env_pattern_matches "?\xd1\x81" "\xd0\xa1\xd1\x81"
       && env_pattern_matches "\xd0\xa1*" "\xd1\x81ecret");
    probe "pattern greek fold"
      (env_pattern_matches "\xce\x91*" "\xce\xb1lpha");
    probe "pattern latin1 fold"
      (env_pattern_matches "\xc3\x80*" "\xc3\xa0bc");
    probe "pattern literal dot anchored"
      (env_pattern_matches "a.c" "A.C"
       && not (env_pattern_matches "a.c" "abc")
       && not (env_pattern_matches "PATH" "PATHX"));
    probe "pattern key substring case-insensitive"
      (env_pattern_matches "*KEY*" "my_key_id"
       && env_pattern_matches "*KEY*" "monkey"
       && env_pattern_matches "*SECRET*" "a_secret_b");
    probe "pattern star backtrack"
      (env_pattern_matches "*a*b*c" "xaaybbzc"
       && not (env_pattern_matches "*a*b*c" "xcba"));
    probe "pattern empty only empty"
      (env_pattern_matches "" "" && not (env_pattern_matches "" "A"));
    probe "pattern star-heavy terminates"
      (not
         (env_pattern_matches "*a*a*a*a*a*a*b"
            (String.make 48 'a')));
    probe "question exclude removes multibyte name"
      (names
         (shell_env
            [ ("\xc3\xa9", "1"); ("AB", "2") ]
            (policy ~exclude:[ "?" ] ()))
       = [ "AB" ]);
    (* ---- populate_env ---- *)
    probe "populate inherit all"
      (env_eq
         (shell_env [ ("A", "1"); ("B", "2") ] (policy ()))
         [ ("A", "1"); ("B", "2") ]
       && env_eq
            (populate_env ~vars:[ ("A", "1") ] ~inherit_strategy:Inherit_all
               ~ignore_default_excludes:true ~exclude:[] ~set:[]
               ~include_only:[] ~thread_id:None)
            [ ("A", "1") ]);
    probe "populate inherit none only set"
      (env_eq
         (shell_env [ ("A", "1") ]
            (policy ~inherit_name:"none" ~set:[ ("S", "v") ] ()))
         [ ("S", "v") ]);
    probe "populate core case-insensitive spelling kept"
      (env_eq
         (shell_env
            [ ("path", "/usr/bin"); ("home", "/home/u");
              ("TmpDir", "/tmp/x"); ("OTHER", "1") ]
            (policy ~inherit_name:"core" ()))
         [ ("TmpDir", "/tmp/x"); ("home", "/home/u"); ("path", "/usr/bin") ]);
    probe "populate core drops non-core secret"
      (names
         (shell_env
            [ ("PATH", "/usr/bin"); ("OPENAI_API_KEY", "s") ]
            (policy ~inherit_name:"core" ~ignore_default_excludes:true ()))
       = [ "PATH" ]);
    probe "populate default excludes substrings"
      (names
         (shell_env
            [ ("MY_KEY", "1"); ("A_SECRET_B", "2"); ("TOKEN_X", "3");
              ("SAFE", "4") ]
            (policy ~ignore_default_excludes:false ()))
       = [ "SAFE" ]);
    probe "populate ignore-default keeps key"
      (names
         (shell_env [ ("MY_KEY", "1") ]
            (policy ~ignore_default_excludes:true ()))
       = [ "MY_KEY" ]);
    probe "populate custom exclude"
      (names
         (shell_env [ ("AWS_PROFILE", "1"); ("SAFE", "2") ]
            (policy ~exclude:[ "aws_*" ] ()))
       = [ "SAFE" ]);
    probe "populate set overrides inherited"
      (env_eq
         (shell_env [ ("A", "old") ] (policy ~set:[ ("A", "new") ] ()))
         [ ("A", "new") ]);
    probe "populate set cannot restore restricted"
      (names
         (shell_env [ ("SAFE", "1") ]
            (policy
               ~set:
                 [ ("NODE_REPL_AUTH_TOKEN", "x");
                   ("openai_spiffe_id", "y") ]
               ()))
       = [ "SAFE" ]);
    probe "populate set key after excludes kept"
      (names
         (shell_env [ ("MY_KEY", "inherited") ]
            (policy ~ignore_default_excludes:false
               ~set:[ ("MY_KEY", "set") ] ()))
       = [ "MY_KEY" ]);
    probe "populate include-only after set"
      (names
         (shell_env [ ("KEEP_A", "1") ]
            (policy ~set:[ ("DROP_B", "2") ]
               ~include_only:[ "KEEP_*" ] ()))
       = [ "KEEP_A" ]);
    probe "populate include-only cannot re-add excluded"
      (names
         (shell_env [ ("MY_KEY", "1"); ("SAFE", "2") ]
            (policy ~ignore_default_excludes:false
               ~include_only:[ "*KEY*"; "SAFE" ] ()))
       = [ "SAFE" ]);
    probe "populate filters form"
      (names
         (shell_env [ ("KEEP_A", "1"); ("DROP_B", "2"); ("OTHER", "3") ]
            (policy
               ~filters:[ ("KEEP_*", "include"); ("DROP_*", "exclude") ]
               ()))
       = [ "KEEP_A" ]);
    probe "populate unknown inherit inherits nothing"
      (shell_env [ ("A", "1"); ("PATH", "/usr/bin") ]
         (policy ~inherit_name:"bogus" ())
       = []
       && shell_env [ ("A", "1") ] (policy ~inherit_name:"ALL" ()) = []);
    probe "populate duplicate later wins"
      (env_eq
         (shell_env [ ("A", "1"); ("B", "2"); ("A", "3") ] (policy ()))
         [ ("A", "3"); ("B", "2") ]);
    probe "populate case-variant duplicates kept"
      (names
         (shell_env [ ("Path", "1"); ("PATH", "2") ] (policy ()))
       = [ "PATH"; "Path" ]);
    probe "populate thread id after include-only"
      (env_eq
         (populate_env ~vars:[ ("SAFE", "1") ] ~inherit_strategy:Inherit_all
            ~ignore_default_excludes:true ~exclude:[]
            ~set:[ ("CODEX_THREAD_ID", "set-thread") ]
            ~include_only:[ "SAFE" ] ~thread_id:(Some "real-thread"))
         [ ("CODEX_THREAD_ID", "real-thread"); ("SAFE", "1") ]);
    probe "populate restricted dropped despite include-only"
      (names
         (shell_env
            [ ("node_repl_auth_token", "x"); ("SAFE", "1") ]
            (policy ~include_only:[ "*" ] ()))
       = [ "SAFE" ]);
    (* ---- child_env / metadata ---- *)
    probe "child exact env no policy"
      (env_eq
         (child ~policy_env:None ~params_env:[ ("ONLY_THIS", "1") ]
            ~metadata:None)
         [ ("ONLY_THIS", "1") ]);
    probe "child policy plus overlay wins"
      (env_eq
         (child ~policy_env:(Some [ ("A", "policy"); ("B", "policy") ])
            ~params_env:[ ("B", "overlay"); ("C", "overlay") ]
            ~metadata:None)
         [ ("A", "policy"); ("B", "overlay"); ("C", "overlay") ]);
    probe "child overlay restricted dropped"
      (names
         (child ~policy_env:(Some [ ("SAFE", "1") ])
            ~params_env:
              [ ("openai_identity_token_file", "/run/id");
                ("Node_Repl_Auth_Token", "x") ]
            ~metadata:None)
       = [ "SAFE" ]);
    probe "child exit marker exact name only"
      (names
         (child ~policy_env:None
            ~params_env:
              [ ("CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE", "1");
                ("codex_exec_server_exit_on_stdin_close", "kept");
                ("SAFE", "1") ]
            ~metadata:None)
       = [ "SAFE"; "codex_exec_server_exit_on_stdin_close" ]);
    probe "child absent metadata preserves thread drops tool"
      (env_eq
         (child ~policy_env:None
            ~params_env:
              [ ("CODEX_THREAD_ID", "prewarm");
                ("Codex_Thread_Id", "mixed");
                ("CODEX_TOOL_CALL_ID", "stale");
                ("Codex_Tool_Call_Id", "mixed-call") ]
            ~metadata:None)
         [ ("CODEX_THREAD_ID", "prewarm"); ("Codex_Thread_Id", "mixed");
           ("Codex_Tool_Call_Id", "mixed-call") ]);
    probe "child thread-only metadata removes tool"
      (env_eq
         (child ~policy_env:None
            ~params_env:
              [ ("CODEX_THREAD_ID", "stale");
                ("CODEX_TOOL_CALL_ID", "stale-call"); ("OTHER", "1") ]
            ~metadata:(Some (Some "thread-1", None)))
         [ ("CODEX_THREAD_ID", "thread-1"); ("OTHER", "1") ]);
    probe "child tool-only metadata removes exact thread"
      (env_eq
         (child ~policy_env:None
            ~params_env:
              [ ("CODEX_THREAD_ID", "stale");
                ("Codex_Thread_Id", "mixed");
                ("CODEX_TOOL_CALL_ID", "stale-call"); ("OTHER", "1") ]
            ~metadata:(Some (None, Some "call-1")))
         [ ("CODEX_TOOL_CALL_ID", "call-1"); ("Codex_Thread_Id", "mixed");
           ("OTHER", "1") ]);
    probe "child empty metadata removes both exact"
      (env_eq
         (child ~policy_env:None
            ~params_env:
              [ ("CODEX_THREAD_ID", "stale");
                ("CODEX_TOOL_CALL_ID", "stale-call"); ("OTHER", "1") ]
            ~metadata:(Some (None, None)))
         [ ("OTHER", "1") ]);
    probe "child nul tool id dropped stale removed"
      (names
         (child ~policy_env:None
            ~params_env:[ ("CODEX_TOOL_CALL_ID", "stale"); ("OTHER", "1") ]
            ~metadata:(Some (None, Some "bad\000call")))
       = [ "OTHER" ]);
    probe "child empty tool id set"
      (List.assoc_opt "CODEX_TOOL_CALL_ID"
         (child ~policy_env:None ~params_env:[]
            ~metadata:(Some (None, Some "")))
       = Some "");
    probe "set tool call mixed-case kept"
      (env_eq
         (Lp.set_tool_call_id_env_var
            [ ("CODEX_TOOL_CALL_ID", "stale");
              ("codex_tool_call_id", "lower"); ("OTHER", "1") ]
            (Some "call-2"))
         [ ("CODEX_TOOL_CALL_ID", "call-2");
           ("codex_tool_call_id", "lower"); ("OTHER", "1") ]);
    probe "child metadata overrides policy set"
      (env_eq
         (child
            ~policy_env:
              (Some
                 [ ("POLICY_SET", "policy");
                   ("CODEX_THREAD_ID", "policy-thread");
                   ("CODEX_TOOL_CALL_ID", "policy-call") ])
            ~params_env:
              [ ("POLICY_SET", "overlay-wins");
                ("CODEX_THREAD_ID", "overlay-thread");
                ("CODEX_TOOL_CALL_ID", "overlay-call") ]
            ~metadata:(Some (Some "real-thread", Some "current-call")))
         [ ("CODEX_THREAD_ID", "real-thread");
           ("CODEX_TOOL_CALL_ID", "current-call");
           ("POLICY_SET", "overlay-wins") ]);
    (* ---- spawn / debug env ---- *)
    probe "spawn scrub case-insensitive"
      (names
         (Sp.spawn_child_env
            ~env:
              [ ("PATH", "/usr/bin"); ("node_repl_auth_token", "x");
                ("OPENAI_IDENTITY_TOKEN_FILE", "/run/id");
                ("SPIFFE_ENDPOINT_SOCKET", "/run/spiffe") ]
            ~is_non_inheritable:is_non_inheritable_env_var ~network_env:[]
            ~network_enabled:true)
       = [ "PATH"; "SPIFFE_ENDPOINT_SOCKET" ]);
    probe "spawn restricted marker override"
      (List.assoc_opt "CODEX_SANDBOX_NETWORK_DISABLED"
         (Sp.spawn_child_env
            ~env:[ ("CODEX_SANDBOX_NETWORK_DISABLED", "0") ]
            ~is_non_inheritable:is_non_inheritable_env_var ~network_env:[]
            ~network_enabled:false)
       = Some "1");
    probe "spawn enabled stale marker kept allowance"
      (List.assoc_opt "CODEX_SANDBOX_NETWORK_DISABLED"
         (Sp.spawn_child_env
            ~env:[ ("CODEX_SANDBOX_NETWORK_DISABLED", "1") ]
            ~is_non_inheritable:is_non_inheritable_env_var ~network_env:[]
            ~network_enabled:true)
       = Some "1");
    probe "debug child env scrub direct"
      (names
         (Dbg.child_env
            (debug_cmd
               [ ("PATH", "/usr/bin"); ("NODE_REPL_AUTH_TOKEN", "x");
                 ("openai_federation_rule_id", "y") ]
               true))
       = [ "PATH" ]);
    probe "debug marker with scrub"
      (env_eq
         (Dbg.child_env
            (debug_cmd
               [ ("PATH", "/usr/bin");
                 ("CODEX_GUARDIAN_DECISIONS_API_KEY", "x") ]
               false))
         [ ("CODEX_SANDBOX_NETWORK_DISABLED", "1"); ("PATH", "/usr/bin") ]);
    probe "spawn network env after scrub"
      (List.assoc_opt "HTTPS_PROXY"
         (Sp.spawn_child_env ~env:[ ("NODE_REPL_AUTH_TOKEN", "x") ]
            ~is_non_inheritable:is_non_inheritable_env_var
            ~network_env:[ ("HTTPS_PROXY", "http://127.0.0.1:9") ]
            ~network_enabled:false)
       = Some "http://127.0.0.1:9") ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun probe -> probe.probe_passed) negative_probes
  && not platform_verified
