(* Cli completeness deepening round 48: live-test
   helper explicit type surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-47 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure and aggregate surfaces, but no
   round extracted the explicit type spellings the
   141 helper fns themselves carry -- round 20 kept
   only a parameter count and the top return type,
   round 39 counted the 34 let ascriptions as a
   binding flag, rounds 34/43/44 each counted one
   turbofish family, round 35 four of the casts and
   round 45 the reference types, so the parameter
   types every scenario is driven through, the
   generic parameters and where bounds, the closure
   parameter annotations and the full turbofish /
   cast census were never a surface.  This module
   transcribes that surface 1:1 per helper, in
   source order (signature first, then body), over
   all 67 live-test .rs files (string/comment/
   raw-string aware, nested fn bodies excluded from
   their parent and counted in their own row,
   closure bodies included, attribute spans
   excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-47 rows exactly with
   async agreement): 441 entries, every helper
   carrying at least one (358 signature spellings
   against 83 in-body; 28 helpers spell a type
   in-body, 113 signature only).  Async helpers
   carry 243 entries against 198 sync; the in-body
   layer is async-led too, 66 of its 83 in 18 of
   the 55 async helpers against 17 in 10 sync.
   Domains integration 299, exec 107, support 27,
   doctor 8 (doctor signature only, no in-body type
   at all); 39 files define helpers, 18 carry an
   in-body type; max 28 in worktree_start_and_fork,
   then daemon_startup 15 -- the two scenario
   helpers hold 43 of the 441, respond_to_queue_
   request 10 next.  The subject is the normalized
   type spelling itself (whitespace collapsed, no
   string or fixture values), the detail names the
   site (param:<pattern>, return:explicit,
   bound:<bound> or bound:none, let:<pattern>,
   closure:<name>, const:<name>, method:/path:
   <callee> for a turbofish, cast:arg/close for the
   token after a cast), the int is the maximum
   bracket nesting inside the spelling (0 for a
   bare path or reference, the bound's nesting for
   a generic parameter or where bound).

   - Param_type 222 in 116 helpers, the drive
     surface: &Path 44, &str 36, &[&str] 15,
     &AbsolutePathBuf 15, &PermissionProfile 8,
     &std::path::Path 6, Option<&'static str> and
     Vec<String> 4 each; 169 of the 222 are
     references, 20 of those slices.  Self
     receivers 21 (&Self 16, &mut Self 4, the one
     mut self of Login::finish spelled Self), so
     201 named parameters over 99 distinct names,
     codex_home 23 the mode, then args 11, source
     and workspace 7 each, path 6, cwd 5.  Params
     per helper (self included): 0 x25, 1 x56,
     2 x37, 3 x8, 4 x10, 5 x2, 6 x3.  65 distinct
     parameter types; the impl-trait parameters
     are singletons (impl FnOnce(MockResponses
     Config) -> MockResponsesConfig in the remote
     exec start, the two &mut (impl AsyncWrite /
     AsyncBufRead + Unpin) readers).
   - Return_type 128, one per helper that spells
     one; the other 13 return unit implicitly and
     no helper spells -> ().  Result<()> 24,
     Result<assert_cmd::Command> 16, Result<Value>
     7, Result<Self> and Result<(TempDir, TempDir)>
     and anyhow::Result<String> 5 each, String and
     anyhow::Result<()> and Output 4 each; 102 of
     the 128 are a Result family, 50 distinct
     returns.  Doctor spells all 5 of its returns,
     support 8 of 9.
   - Generic_param 5 in 4 helpers and Where_bound
     3 in 2, the whole generic surface: S in
     respond_to_queue_request (bound:none inline,
     tokio::io::AsyncRead + tokio::io::AsyncWrite
     + Unpin in the where clause), R: AsyncRead +
     Unpin inline in next_event, T unbounded in
     stop_launcher, F and Fut in run_code_under_
     sandbox with where bounds FnOnce() -> Fut +
     Send + 'static and Future<Output = ()> + Send
     + 'static.  No lifetime or const generic
     parameter anywhere.
   - Let_annotation 34 in 17 helpers, the in-body
     ascription spine: Value 11 plus serde_json::
     Value 4 (15 Value ascriptions), BTreeMap<_, _>
     4 and BTreeMap<String, Value> 1, Vec<_> 3,
     Vec<String> 2, Result<Value, _> 2 (both the
     let Ok(item) let-else extractions in resume),
     the daemon VecDeque<(&str, &[u8])> step queue
     and Vec<(&str, &[u8])> query list, &[u8],
     String, ThreadStartResponse and HashMap<
     String, String> singletons, the &mut (dyn
     tokio::io::AsyncRead + Unpin) reader the sole
     dyn spelling.  Mut patterns 5, plain 27,
     variant 2; integration 29, exec 4, support 1,
     doctor none.
   - Turbofish 35 in 10 helpers, every ::<...>
     spelling in the bodies: method 20 (collect 18
     -- Vec<_> 7, String 6, the HashMap and Result
     targets 5 -- and parse 2, u32/i64 in
     daemon_startup) against path 15 (Ok::<_, any
     how::Error> 11, serde_json from_slice 2 and
     from_str 2).  Worktree_start_and_fork alone
     holds 18.  Subjects Vec<_> 7 and String 6
     repeat the collect targets; 66 entries across
     all kinds spell an underscore the compiler
     infers.
   - Cast 8 in 4 helpers: the value casts usize 2,
     u32 and u64, and the 4 raw-pointer casts of
     unix_sock_body, *const and *mut libc::c_void,
     twice each, the libc FFI sends); cast:close 4
     (the value casts, each closing a call or index)
     against cast:arg 4 (the pointers, each a call
     argument).  Closure_param_type 5 in 4 helpers,
     all integration: &wiremock::Request 4 (the
     mock responders, one on a wildcard) and &str
     1; no closure return annotation anywhere.
     Const_annotation 1, the MODEL_LABEL &str in
     daemon_startup; no static and no in-body type
     alias anywhere.  Subjects 128 distinct, &Path
     44 the mode, then &str 38; the 11 subjects
     with >= 10 entries hold 218 of 441, 73 are
     singletons.  Details 144 distinct, return:
     explicit 128 the mode by construction, then
     param:codex_home 23 and param:self 21.
     Nesting 0 holds 255 entries, 1 holds 125, 2
     holds 57, 3 holds 4 (the env_overrides slice
     of pairs, the two daemon tuple queues and
     Result<Option<(TempDir, Output)>>), none
     deeper.  Kinds per helper: 34 one, 80 two, 19
     three, 5 four, 3 five.

   Outside the taxonomy, counted here: the 13
   implicit unit returns; the type spellings inside
   nested definitions (fixture struct fields, enum
   variants, nested impl methods -- round 20's
   definition surface, excluded with the nested fn
   bodies); generic arguments nested inside a
   counted spelling are part of that subject, not
   separate entries, and no qualified <Type as
   Trait>:: path is spelled in any helper.  Recheck
   of rounds 20/34/35/39/43/44/45/47 against this
   extractor (registered, earlier rounds not
   rewritten): round 39's ascription census
   reproduces term for term (34 = Plain 27 + Mut 5
   + Variant 2, Value 15, BTreeMap 5, Vec 6,
   Result 2, slice and dyn singletons), round 34's
   collect turbofish 18 with its Vec<_> 7 / String
   6 split, round 44's 11 turbofish Ok constructors,
   round 43's 20 turbofish method calls and its 3
   serde_json turbofish calls (the fourth serde
   spelling here is the .map(serde_json::from_str::
   <Value>) fn-pointer reference in exec worktree,
   not a call), round 35's Cast 4 as the value
   casts (the 4 raw-pointer casts sat outside its
   conversion taxonomy), round 45's dyn reference
   type and 3 [u8] slice types (the &[u8] let
   annotation here plus the two tuple queues), and
   round 47's 2 tuple types as the same two daemon
   queues.  Against round 20 the top returns
   reproduce (Result<()> 24, Result<assert_cmd::
   Command> 16, Result<Value> 7, Result<Self> 5,
   Result<(TempDir, TempDir)> 5, anyhow::Result<
   String> 5) with three registered deviations in
   its detail strings: its () 14 is the 13 implicit
   returns plus workspace_fixture, whose tuple
   return (TempDir, AbsolutePathBuf) it filed as
   (); its self census (&self 13, &mut 4, mut 1,
   free 123) misses the 3 pub(super) &self methods
   of TestDaemon, filed free with self counted in
   params (command/lifecycle/pid, and new filed
   params:1 for params:0), so its params
   distribution (0 x31, 1 x57, 2 x31, 3 x7, 4 x10,
   5 x3, 6 x2) and this round's differ exactly
   there and at remote_exec start (6 named
   parameters here, params:5 there) and run_code_
   under_sandbox (3 here, params:4 there with the
   where clause folded into its return detail).
   The漏登记 is the explicit-type layer itself:
   441 spellings no round registered as a surface,
   in particular the 222 parameter types, 128
   returns and 35 turbofish targets.  No
   production deviation found this round (test-only
   surface, no production cli code touched).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-47
   rows (exact set and order equality on file/
   name/line, async agreement), pin every type
   spelling and per-domain split, the subject/
   detail shapes and nesting.  Nothing here runs a
   test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper type data is upstream semantics
   copied 1:1; type spellings, site names and
   counts only, no string or fixture values). *)

type helper_type_kind =
  | Generic_param
  | Where_bound
  | Param_type
  | Return_type
  | Let_annotation
  | Closure_param_type
  | Const_annotation
  | Cast
  | Turbofish

type helper_type_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_type_case = {
  ht_file : string;
  ht_name : string;
  ht_line : int;
  ht_async : bool;
  ht_entries :
    (helper_type_kind * string * string * int) list;
      (* kind, normalized type spelling, site detail,
         bracket nesting, in source order *)
}

let ht file name line async_ entries =
  {
    ht_file = file;
    ht_name = name;
    ht_line = line;
    ht_async = async_;
    ht_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_type_cases =
  [


    (* cli/tests/app_server.rs *)
    ht "cli/tests/app_server.rs" "codex_command" 14 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/app_server_daemon/package.rs *)
    ht "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Param_type, "&str", "param:action", 0);
        (Param_type, "InitialDaemon", "param:initial", 0);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Let_annotation, "Value", "let:output", 0);
        (Let_annotation, "Value", "let:output", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    ht "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Return_type, "Result<Self>", "return:explicit", 1)];
    ht "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Param_type, "&Self", "param:self", 0);
        (Return_type, "Command", "return:explicit", 0)];
    ht "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&str", "param:action", 0);
        (Return_type, "Result<Value>", "return:explicit", 1)];
    ht "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&str", "param:name", 0);
        (Return_type, "Result<u32>", "return:explicit", 1);
        (Turbofish, "Value", "path:from_slice", 0);
        (Cast, "u32", "cast:close", 0)];
    ht "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Param_type, "&mut Self", "param:self", 0)];
    ht "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Param_type, "u32", "param:pid", 0);
        (Param_type, "libc::c_int", "param:signal", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Param_type, "u32", "param:pid", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];

    (* cli/tests/app_server_daemon_windows.rs *)
    ht "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Param_type, "&mut Self", "param:self", 0)];

    (* cli/tests/cloud_config.rs *)
    ht "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Return_type, "Result<Option<Self>>", "return:explicit", 2)];
    ht "cli/tests/cloud_config.rs" "new" 105 true
      [(Return_type, "Result<Option<Self>>", "return:explicit", 2)];
    ht "cli/tests/cloud_config.rs" "command" 142 false
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Return_type, "Result<Command>", "return:explicit", 1)];
    ht "cli/tests/cloud_config.rs" "output" 160 true
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Return_type, "Result<Output>", "return:explicit", 1)];
    ht "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Param_type, "&Self", "param:self", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Param_type, "&MockServer", "param:server", 0);
        (Param_type, "u16", "param:status", 0);
        (Param_type, "&str", "param:config", 0);
        (Param_type, "&str", "param:requirements", 0);
        (Closure_param_type, "&str", "closure:contents", 0)];
    ht "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Param_type, "&mut Command", "param:command", 0);
        (Return_type, "Result<Value>", "return:explicit", 1)];
    ht "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Param_type, "&str", "param:config", 0);
        (Param_type, "Option<(&str, &str)>", "param:bundle", 2);
        (Param_type, "&str", "param:registration_auth", 0);
        (Param_type, "&str", "param:expected_error", 0);
        (Param_type, "&[&str]", "param:expected_paths", 1);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Let_annotation, "Vec<_>", "let:paths", 1)];

    (* cli/tests/common/remote_exec.rs *)
    ht "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Param_type, "&Path", "param:codex", 0);
        (Param_type, "&Path", "param:server_home", 0);
        (Param_type, "&str", "param:response", 0);
        (Param_type, "u64", "param:expected_requests", 0);
        (Param_type, "impl FnOnce(MockResponsesConfig) -> MockResponsesConfig", "param:configure", 1);
        (Param_type, "&[(&str, Option<&str>)]", "param:env_overrides", 3);
        (Return_type, "Result<(Self, RemoteAppServerClient, String)>", "return:explicit", 2);
        (Let_annotation, "ThreadStartResponse", "let:started", 0)];
    ht "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Param_type, "&Self", "param:self", 0);
        (Return_type, "Command", "return:explicit", 0)];

    (* cli/tests/daemon_startup.rs *)
    ht "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Param_type, "u32", "param:pid", 0);
        (Param_type, "&std::path::Path", "param:executable", 0);
        (Param_type, "&std::path::Path", "param:cwd", 0);
        (Param_type, "&str", "param:token", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Param_type, "&str", "param:command", 0);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Const_annotation, "&str", "const:MODEL_LABEL", 0);
        (Turbofish, "std::collections::HashMap<_, _>", "method:collect", 1);
        (Let_annotation, "VecDeque<(&str, &[u8])>", "let:mut steps", 3);
        (Let_annotation, "&[u8]", "let:input", 1);
        (Let_annotation, "Vec<(&str, &[u8])>", "let:mut queries", 3);
        (Let_annotation, "String", "let:text", 0);
        (Let_annotation, "serde_json::Value", "let:settings", 0);
        (Turbofish, "Vec<_>", "method:collect", 1);
        (Let_annotation, "serde_json::Value", "let:settings", 0);
        (Turbofish, "u32", "method:parse", 0);
        (Turbofish, "i64", "method:parse", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    ht "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/debug_models.rs *)
    ht "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/doctor_enterprise_network.rs *)
    ht "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Return_type, "Result<(MockServer, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Param_type, "&TempDir", "param:home", 0);
        (Return_type, "Result<Command>", "return:explicit", 1)];
    ht "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<Value>", "return:explicit", 1)];

    (* cli/tests/doctor_path_safety.rs *)
    ht "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Return_type, "Result<Self>", "return:explicit", 1)];
    ht "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Param_type, "&Self", "param:self", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/exec_server.rs *)
    ht "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Param_type, "PatCredentialChange", "param:change", 0);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Closure_param_type, "&wiremock::Request", "closure:_", 0);
        (Cast, "usize", "cast:close", 0)];
    ht "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Param_type, "&TcpListener", "param:listener", 0);
        (Param_type, "Duration", "param:timeout", 0);
        (Return_type, "Result<WebSocketStream<tokio::net::TcpStream>>", "return:explicit", 2)];
    ht "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Param_type, "&MockServer", "param:registry", 0);
        (Return_type, "Result<NoiseChannelPublicKey>", "return:explicit", 1);
        (Let_annotation, "serde_json::Value", "let:body", 0)];
    ht "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Param_type, "WebSocketStream<tokio::net::TcpStream>", "param:mut environment", 1);
        (Param_type, "WebSocketStream<tokio::net::TcpStream>", "param:mut harness", 1);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Param_type, "&mut (impl tokio::io::AsyncWrite + Unpin)", "param:stdin", 1);
        (Param_type, "&serde_json::Value", "param:message", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Param_type, "&mut (impl tokio::io::AsyncBufRead + Unpin)", "param:stdout", 1);
        (Param_type, "i64", "param:expected_id", 0);
        (Return_type, "Result<serde_json::Value>", "return:explicit", 1);
        (Let_annotation, "serde_json::Value", "let:message", 0)];
    ht "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Param_type, "&[serde_json::Value]", "param:payloads", 1);
        (Param_type, "&str", "param:name", 0);
        (Param_type, "&[(&str, &str)]", "param:attributes", 2);
        (Param_type, "Option<i64>", "param:value", 1)];

    (* cli/tests/features.rs *)
    ht "cli/tests/features.rs" "codex_command" 22 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/login.rs *)
    ht "cli/tests/login.rs" "codex_command" 33 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Param_type, "&Path", "param:token_file", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/login.rs" "read_auth_json" 59 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<Value>", "return:explicit", 1)];

    (* cli/tests/marketplace_add.rs *)
    ht "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Param_type, "&Path", "param:source", 0);
        (Param_type, "&str", "param:marker", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];

    (* cli/tests/marketplace_remove.rs *)
    ht "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Return_type, "MarketplaceConfigUpdate<'static>", "return:explicit", 1)];
    ht "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Param_type, "&str", "param:marketplace_name", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];

    (* cli/tests/marketplace_upgrade.rs *)
    ht "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/mcp_add_remove.rs *)
    ht "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/mcp_list.rs *)
    ht "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Param_type, "&Path", "param:codex_home", 0);
        (Param_type, "&str", "param:url", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];

    (* cli/tests/mcp_login.rs *)
    ht "cli/tests/mcp_login.rs" "new" 41 true
      [(Param_type, "Option<&'static str>", "param:client_secret", 1);
        (Return_type, "Result<Self>", "return:explicit", 1)];
    ht "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Param_type, "Option<&'static str>", "param:client_secret", 1);
        (Param_type, "&[&str]", "param:scopes", 1);
        (Return_type, "Result<Self>", "return:explicit", 1)];
    ht "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "Option<&'static str>", "param:client_secret", 1);
        (Closure_param_type, "&wiremock::Request", "closure:request", 0);
        (Let_annotation, "BTreeMap<_, _>", "let:body", 1)];
    ht "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&[&str]", "param:scopes", 1);
        (Param_type, "Option<&str>", "param:challenge_scope", 1)];
    ht "cli/tests/mcp_login.rs" "start" 136 true
      [(Param_type, "&Self", "param:self", 0);
        (Return_type, "Result<Login>", "return:explicit", 1)];
    ht "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Param_type, "&mut BufReader<ChildStdout>", "param:stdout", 1);
        (Param_type, "&mut String", "param:transcript", 0);
        (Return_type, "Result<Url>", "return:explicit", 1)];
    ht "cli/tests/mcp_login.rs" "callback" 201 false
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&str", "param:issuer", 0);
        (Return_type, "Result<Url>", "return:explicit", 1);
        (Let_annotation, "BTreeMap<_, _>", "let:params", 1)];
    ht "cli/tests/mcp_login.rs" "finish" 212 true
      [(Param_type, "Self", "param:self", 0);
        (Return_type, "Result<Output>", "return:explicit", 1)];
    ht "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Param_type, "Fixture", "param:fixture", 0);
        (Param_type, "Option<&'static str>", "param:client_secret", 1);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Let_annotation, "BTreeMap<_, _>", "let:params", 1);
        (Let_annotation, "Vec<_>", "let:tokens", 1);
        (Let_annotation, "BTreeMap<_, _>", "let:mut exchange", 1);
        (Let_annotation, "BTreeMap<String, Value>", "let:credentials", 1);
        (Turbofish, "Vec<_>", "method:collect", 1)];

    (* cli/tests/plugin_cli.rs *)
    ht "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Param_type, "&str", "param:marketplace_name", 0);
        (Param_type, "&Path", "param:root", 0);
        (Return_type, "String", "return:explicit", 0)];
    ht "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Param_type, "&Path", "param:current_dir", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Param_type, "&str", "param:source", 0);
        (Return_type, "MarketplaceConfigUpdate<'_>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Param_type, "&Path", "param:source", 0);
        (Param_type, "&str", "param:marketplace_manifest", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [(Param_type, "&Path", "param:source", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [(Param_type, "&Path", "param:source", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Return_type, "Result<(TempDir, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Return_type, "Result<(TempDir, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Return_type, "Result<(TempDir, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Return_type, "Result<(TempDir, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Return_type, "Result<(TempDir, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Return_type, "Result<(TempDir, TempDir, TempDir)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Return_type, "Result<(TempDir, std::path::PathBuf)>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Param_type, "&str", "param:plugin_key", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Return_type, "Result<TempDir>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Return_type, "Result<TempDir>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Param_type, "assert_cmd::assert::Assert", "param:assert", 0);
        (Param_type, "&Path", "param:source", 0);
        (Param_type, "&str", "param:detail", 0)];
    ht "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Param_type, "assert_cmd::assert::Assert", "param:assert", 0);
        (Param_type, "&str", "param:marketplace_name", 0);
        (Param_type, "&Path", "param:source", 0);
        (Param_type, "&str", "param:detail", 0)];
    ht "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Param_type, "&[&str]", "param:args", 1);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Turbofish, "Vec<_>", "method:collect", 1)];
    ht "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Return_type, "Result<Vec<u8>>", "return:explicit", 2);
        (Cast, "u64", "cast:close", 0)];
    ht "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Return_type, "Result<Self>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Param_type, "&Self", "param:self", 0);
        (Return_type, "Result<Value>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Return_type, "Result<Output>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Return_type, "Result<String>", "return:explicit", 1)];
    ht "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Param_type, "bool", "param:enabled", 0);
        (Return_type, "Value", "return:explicit", 0)];

    (* cli/tests/queue.rs *)
    ht "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Return_type, "Result<TempDir>", "return:explicit", 1)];
    ht "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Generic_param, "S", "bound:none", 0);
        (Param_type, "S", "param:stream", 0);
        (Param_type, "&Path", "param:codex_home", 0);
        (Param_type, "QueueResponse", "param:response", 0);
        (Return_type, "Result<Value>", "return:explicit", 1);
        (Where_bound, "S", "bound:tokio::io::AsyncRead + tokio::io::AsyncWrite + Unpin", 0);
        (Let_annotation, "Value", "let:initialize", 0);
        (Let_annotation, "Value", "let:initialized", 0);
        (Let_annotation, "Value", "let:request", 0);
        (Let_annotation, "Value", "let:rpc", 0)];
    ht "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Param_type, "QueueResponse", "param:response", 0);
        (Return_type, "Result<(Output, Value)>", "return:explicit", 2)];
    ht "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Param_type, "&Path", "param:socket_path", 0);
        (Return_type, "Result<()>", "return:explicit", 2);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0)];
    ht "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Param_type, "&[&str]", "param:overrides", 1);
        (Return_type, "Result<()>", "return:explicit", 2)];

    (* cli/tests/rollout_trace.rs *)
    ht "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Param_type, "&Path", "param:codex", 0);
        (Param_type, "&Path", "param:home", 0);
        (Param_type, "&Path", "param:bundle", 0);
        (Return_type, "Result<RolloutTrace>", "return:explicit", 1)];

    (* cli/tests/sandbox_cloud_config.rs *)
    ht "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Param_type, "&[&str]", "param:args", 1);
        (Param_type, "Value", "param:bundle", 0);
        (Return_type, "Result<Option<TempDir>>", "return:explicit", 2)];
    ht "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Param_type, "&Path", "param:codex", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Param_type, "Value", "param:bundle", 0);
        (Param_type, "impl FnOnce(&mut Command)", "param:child", 1);
        (Return_type, "Result<Option<(TempDir, Output)>>", "return:explicit", 3);
        (Let_annotation, "Vec<_>", "let:cloud_bundle_request_paths", 1)];

    (* cli/tests/sandbox_network_proxy.rs *)
    ht "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Param_type, "&str", "param:stderr", 0);
        (Return_type, "Result<bool>", "return:explicit", 1)];

    (* cli/tests/sandbox_tty.rs *)
    ht "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Param_type, "&str", "param:program", 0);
        (Param_type, "Vec<String>", "param:args", 1);
        (Param_type, "&Path", "param:cwd", 0);
        (Param_type, "&HashMap<String, String>", "param:env", 1);
        (Return_type, "anyhow::Result<()>", "return:explicit", 2);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ht "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Return_type, "Result<bool>", "return:explicit", 1)];
    ht "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Return_type, "Result<bool>", "return:explicit", 1)];
    ht "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Param_type, "&TempDir", "param:home", 0);
        (Param_type, "Stdio", "param:stdin", 0);
        (Param_type, "Stdio", "param:stdout", 0);
        (Return_type, "Result<Child>", "return:explicit", 1)];
    ht "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Param_type, "&TempDir", "param:home", 0);
        (Return_type, "Result<(Child, ChildStdin, Output)>", "return:explicit", 2)];
    ht "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Generic_param, "R", "bound:AsyncRead + Unpin", 0);
        (Param_type, "&mut Lines<BufReader<R>>", "param:output", 2);
        (Return_type, "Result<Value>", "return:explicit", 1);
        (Let_annotation, "Value", "let:event", 0)];
    ht "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Generic_param, "T", "bound:none", 0);
        (Param_type, "&mut Child", "param:child", 0);
        (Param_type, "T", "param:input", 0);
        (Return_type, "Result<()>", "return:explicit", 2)];

    (* cli/tests/update.rs *)
    ht "cli/tests/update.rs" "codex_command" 6 false
      [(Param_type, "&Path", "param:codex_home", 0);
        (Return_type, "Result<assert_cmd::Command>", "return:explicit", 1)];

    (* cli/tests/worktree.rs *)
    ht "cli/tests/worktree.rs" "git" 20 false
      [(Param_type, "&Path", "param:cwd", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Return_type, "anyhow::Result<String>", "return:explicit", 1)];
    ht "cli/tests/worktree.rs" "feed" 44 false
      [(Param_type, "&mut Self", "param:self", 0);
        (Param_type, "&[u8]", "param:bytes", 1);
        (Return_type, "Vec<u8>", "return:explicit", 1)];
    ht "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Param_type, "&Path", "param:program", 0);
        (Param_type, "&[String]", "param:args", 1);
        (Param_type, "&Path", "param:cwd", 0);
        (Param_type, "&HashMap<String, String>", "param:env", 1);
        (Param_type, "&str", "param:expected", 0);
        (Return_type, "anyhow::Result<String>", "return:explicit", 1);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Turbofish, "String", "method:collect", 0);
        (Turbofish, "String", "method:collect", 0)];
    ht "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Param_type, "&str", "param:backend", 0);
        (Return_type, "anyhow::Result<()>", "return:explicit", 2);
        (Let_annotation, "HashMap<String, String>", "let:mut env", 1);
        (Let_annotation, "Vec<String>", "let:worktree_args", 1);
        (Let_annotation, "Vec<String>", "let:mut previous", 1);
        (Closure_param_type, "&wiremock::Request", "closure:request", 0);
        (Closure_param_type, "&wiremock::Request", "closure:request", 0);
        (Let_annotation, "Value", "let:metadata", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Let_annotation, "Value", "let:body", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Let_annotation, "Value", "let:payload", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Turbofish, "String", "method:collect", 0);
        (Turbofish, "_, anyhow::Error", "path:Ok", 0);
        (Turbofish, "Value", "path:from_slice", 0);
        (Turbofish, "serde_json::Result<Vec<_>>", "method:collect", 2);
        (Turbofish, "Vec<_>", "method:collect", 1);
        (Turbofish, "anyhow::Result<HashMap<_, _>>", "method:collect", 2);
        (Turbofish, "Vec<_>", "method:collect", 1);
        (Turbofish, "anyhow::Result<HashMap<_, _>>", "method:collect", 2);
        (Turbofish, "String", "method:collect", 0);
        (Turbofish, "String", "method:collect", 0);
        (Turbofish, "String", "method:collect", 0);
        (Turbofish, "Vec<_>", "method:collect", 1);
        (Turbofish, "Vec<_>", "method:collect", 1)];
    ht "cli/tests/worktree.rs" "drop" 279 false
      [(Param_type, "&mut Self", "param:self", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    ht "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Param_type, "&str", "param:id", 0);
        (Return_type, "Vec<ThreadEvent>", "return:explicit", 1)];
    ht "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Param_type, "Vec<ThreadItem>", "param:items", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    ht "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Param_type, "&str", "param:config_toml", 0);
        (Param_type, "&[&str]", "param:extra_args", 1);
        (Return_type, "anyhow::Result<(String, responses::ResponseMock)>", "return:explicit", 2)];
    ht "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Param_type, "&[&str]", "param:extra_args", 1);
        (Return_type, "anyhow::Result<String>", "return:explicit", 1)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ht "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Param_type, "&wiremock::Request", "param:request", 0);
        (Param_type, "&str", "param:text", 0);
        (Return_type, "bool", "return:explicit", 0)];

    (* exec/tests/suite/daybreak.rs *)
    ht "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Param_type, "std::process::Output", "param:output", 0);
        (Return_type, "anyhow::Result<String>", "return:explicit", 1);
        (Turbofish, "serde_json::Value", "path:from_str", 0)];
    ht "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Return_type, "anyhow::Result<(TestCodexExecBuilder, wiremock::MockServer)>", "return:explicit", 2)];

    (* exec/tests/suite/ephemeral.rs *)
    ht "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Return_type, "String", "return:explicit", 0)];
    ht "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Param_type, "&std::path::Path", "param:home_path", 0);
        (Return_type, "usize", "return:explicit", 0)];

    (* exec/tests/suite/resume.rs *)
    ht "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Param_type, "&std::path::Path", "param:sessions_dir", 0);
        (Param_type, "&str", "param:marker", 0);
        (Return_type, "Option<std::path::PathBuf>", "return:explicit", 1);
        (Let_annotation, "Result<Value, _>", "let:Ok(item)", 1)];
    ht "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Param_type, "&std::path::Path", "param:path", 0);
        (Return_type, "String", "return:explicit", 0);
        (Let_annotation, "Value", "let:meta", 0)];
    ht "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Param_type, "&std::path::Path", "param:path", 0);
        (Return_type, "usize", "return:explicit", 0);
        (Let_annotation, "Result<Value, _>", "let:Ok(item)", 1)];
    ht "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Param_type, "usize", "param:index", 0);
        (Return_type, "String", "return:explicit", 0)];
    ht "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Param_type, "&MockServer", "param:server", 0);
        (Param_type, "usize", "param:count", 0);
        (Return_type, "core_test_support::responses::ResponseMock", "return:explicit", 0)];

    (* exec/tests/suite/sandbox.rs *)
    ht "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Param_type, "Vec<String>", "param:command", 1);
        (Param_type, "AbsolutePathBuf", "param:command_cwd", 0);
        (Param_type, "&PermissionProfile", "param:permission_profile", 0);
        (Param_type, "&AbsolutePathBuf", "param:sandbox_cwd", 0);
        (Param_type, "StdioPolicy", "param:stdio_policy", 0);
        (Param_type, "HashMap<String, String>", "param:env", 1);
        (Return_type, "std::io::Result<Child>", "return:explicit", 1)];
    ht "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Return_type, "Option<HashMap<String, String>>", "return:explicit", 2)];
    ht "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Param_type, "&PermissionProfile", "param:permission_profile", 0);
        (Param_type, "&AbsolutePathBuf", "param:command_cwd", 0);
        (Param_type, "&AbsolutePathBuf", "param:sandbox_cwd", 0);
        (Param_type, "HashMap<String, String>", "param:env", 1);
        (Return_type, "bool", "return:explicit", 0)];
    ht "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Cast, "*const libc::c_void", "cast:arg", 0);
        (Cast, "*mut libc::c_void", "cast:arg", 0);
        (Cast, "usize", "cast:close", 0);
        (Cast, "*const libc::c_void", "cast:arg", 0);
        (Cast, "*mut libc::c_void", "cast:arg", 0)];
    ht "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Generic_param, "F", "bound:none", 0);
        (Generic_param, "Fut", "bound:none", 0);
        (Param_type, "&str", "param:test_selector", 0);
        (Param_type, "&PermissionProfile", "param:permission_profile", 0);
        (Param_type, "F", "param:child_body", 0);
        (Return_type, "io::Result<Option<ExitStatus>>", "return:explicit", 2);
        (Where_bound, "F", "bound:FnOnce() -> Fut + Send + 'static", 1);
        (Where_bound, "Fut", "bound:Future<Output = ()> + Send + 'static", 2)];

    (* exec/tests/suite/seatbelt.rs *)
    ht "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Return_type, "(TempDir, AbsolutePathBuf)", "return:explicit", 1)];
    ht "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "Vec<(FileSystemPath, FileSystemAccessMode)>", "param:restricted_paths", 2);
        (Return_type, "PermissionProfile", "return:explicit", 0)];
    ht "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "String", "param:pattern", 0);
        (Return_type, "PermissionProfile", "return:explicit", 0)];
    ht "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Param_type, "Vec<String>", "param:command", 1);
        (Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "&PermissionProfile", "param:permission_profile", 0);
        (Return_type, "Output", "return:explicit", 0)];
    ht "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Param_type, "&str", "param:executable", 0);
        (Param_type, "&AbsolutePathBuf", "param:path", 0);
        (Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "&PermissionProfile", "param:profile", 0);
        (Return_type, "Output", "return:explicit", 0)];
    ht "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Param_type, "&AbsolutePathBuf", "param:path", 0);
        (Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "&PermissionProfile", "param:profile", 0)];
    ht "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Param_type, "&AbsolutePathBuf", "param:path", 0);
        (Param_type, "&str", "param:contents", 0)];
    ht "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Param_type, "&str", "param:script", 0);
        (Param_type, "&AbsolutePathBuf", "param:path", 0);
        (Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "&PermissionProfile", "param:profile", 0);
        (Return_type, "Output", "return:explicit", 0)];
    ht "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Param_type, "&str", "param:operation", 0);
        (Param_type, "&AbsolutePathBuf", "param:target", 0);
        (Param_type, "Vec<String>", "param:extra_args", 1);
        (Param_type, "&AbsolutePathBuf", "param:workspace", 0);
        (Param_type, "&PermissionProfile", "param:profile", 0);
        (Param_type, "impl FnOnce()", "param:setup", 1);
        (Return_type, "Output", "return:explicit", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    ht "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Param_type, "&Self", "param:self", 0);
        (Param_type, "&core_test_support::test_codex_exec::TestCodexExecBuilder", "param:test", 0);
        (Param_type, "&wiremock::MockServer", "param:server", 0);
        (Param_type, "Stdio", "param:writer", 0);
        (Return_type, "tokio::process::Command", "return:explicit", 0)];
    ht "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Param_type, "BlockedPipe", "param:pipe", 0);
        (Return_type, "anyhow::Result<()>", "return:explicit", 2);
        (Let_annotation, "&mut (dyn tokio::io::AsyncRead + Unpin)", "let:reader", 1)];

    (* exec/tests/suite/worktree.rs *)
    ht "exec/tests/suite/worktree.rs" "git" 24 false
      [(Param_type, "&Path", "param:cwd", 0);
        (Param_type, "&[&str]", "param:args", 1);
        (Return_type, "anyhow::Result<()>", "return:explicit", 2)];
    ht "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Param_type, "Output", "param:output", 0);
        (Return_type, "anyhow::Result<String>", "return:explicit", 1);
        (Turbofish, "Value", "path:from_str", 0);
        (Turbofish, "Result<Vec<_>, _>", "method:collect", 2)];
  ]


let live_helper_type_case_count =
  List.length live_helper_type_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.ht_file c.ht_name c.ht_line)
       live_helper_type_cases)

let all_entries =
  List.concat_map (fun c -> c.ht_entries)
    live_helper_type_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.ht_entries)
       live_helper_type_cases)

let subject_count subject =
  List.length
    (List.filter
       (fun (_, s, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  go 0

let detail_contains_count needle =
  List.length
    (List.filter
       (fun (_, _, d, _) -> contains d needle)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ht_file = domain then
          List.length c.ht_entries
        else 0)
    0 live_helper_type_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ht_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.ht_entries)
        else 0)
    0 live_helper_type_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ht_file = domain)
       live_helper_type_cases)

let is_body_kind = function
  | Let_annotation | Closure_param_type
  | Const_annotation | Cast | Turbofish -> true
  | Generic_param | Where_bound | Param_type
  | Return_type -> false

let body_entries =
  List.filter (fun (k, _, _, _) -> is_body_kind k)
    all_entries

let cases_with_body =
  List.filter
    (fun c ->
      List.exists (fun (k, _, _, _) -> is_body_kind k)
        c.ht_entries)
    live_helper_type_cases

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.ht_entries))
         = n)
       live_helper_type_cases)

let cases_with_param_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.filter
              (fun (k, _, _, _) -> k = Param_type)
              c.ht_entries)
         = n)
       live_helper_type_cases)



let live_helper_type_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.filter_map
         (fun i ->
           let open Codex_cli_live_test_fixture_surface in
           if i.lf_kind = Helper_fn then
             Some (key i.lf_file i.lf_name i.lf_line)
           else None)
         Codex_cli_live_test_fixture_surface
         .live_fixture_items)
  in
  let round47_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_aggregate_surface
           in
           key c.hag_file c.hag_name c.hag_line)
         Codex_cli_live_test_helper_aggregate_surface
         .live_helper_aggregate_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-47 rows",
      live_helper_type_case_count = 141
      && row_keys = registry_keys
      && row_keys = round47_keys );
    ( "row order and async flags agree with round 47, \
       55 async",
      List.length
        (List.filter (fun c -> c.ht_async)
           live_helper_type_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_aggregate_surface
             in
             c.ht_file = d.hag_file
             && c.ht_name = d.hag_name
             && c.ht_line = d.hag_line
             && c.ht_async = d.hag_async)
           live_helper_type_cases
           Codex_cli_live_test_helper_aggregate_surface
           .live_helper_aggregate_cases );
    ( "441 entries, every helper carrying one, 358 \
       signature and 83 in-body",
      List.length all_entries = 441
      && List.for_all
           (fun c -> c.ht_entries <> [])
           live_helper_type_cases
      && List.length body_entries = 83
      && List.length cases_with_body = 28 );
    ( "async 243 against sync 198, in-body 66 in 18 \
       async against 17 in 10 sync",
      List.fold_left
        (fun acc c ->
          acc
          + if c.ht_async then List.length c.ht_entries
            else 0)
        0 live_helper_type_cases
      = 243
      && List.length
           (List.filter (fun c -> c.ht_async)
              cases_with_body)
         = 18
      && List.fold_left
           (fun acc c ->
             acc
             + if c.ht_async then
                 List.length
                   (List.filter
                      (fun (k, _, _, _) ->
                        is_body_kind k)
                      c.ht_entries)
               else 0)
           0 live_helper_type_cases
         = 66 );
    ( "299 integration, 107 exec, 8 doctor, 27 \
       support entries",
      domain_entries Integration_helper = 299
      && domain_entries Exec_helper = 107
      && domain_entries Doctor_helper = 8
      && domain_entries Support_helper = 27 );
    ( "95/32/5/9 rows, in-body 68/12/0/3 by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_kind_count Doctor_helper Let_annotation
         = 0
      && domain_kind_count Doctor_helper Turbofish = 0
      && domain_kind_count Integration_helper
           Let_annotation
         = 29
      && domain_kind_count Exec_helper Let_annotation
         = 4
      && domain_kind_count Support_helper
           Let_annotation
         = 1 );
    ( "39 files define helpers, 18 carry an in-body \
       type",
      distinct
        (List.map (fun c -> c.ht_file)
           live_helper_type_cases)
      = 39
      && distinct
           (List.map (fun c -> c.ht_file)
              cases_with_body)
         = 18 );
    ( "max 28 entries in one helper, two scenario \
       helpers hold 43",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.ht_entries))
        0 live_helper_type_cases
      = 28
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.ht_name = "worktree_start_and_fork"
                 || c.ht_name = "daemon_startup"
               then List.length c.ht_entries
               else 0)
           0 live_helper_type_cases
         = 43 );
    ( "Param_type 222 in 116, self 21, named 201",
      kind_count Param_type = 222
      && kind_cases Param_type = 116
      && kind_detail_count Param_type "param:self" = 21
      && kind_subject_count Param_type "&Self" = 16
      && kind_subject_count Param_type "&mut Self" = 4
      && kind_subject_count Param_type "Self" = 1 );
    ( "params per helper 0/1/2/3/4/5/6 as \
       25/56/37/8/10/2/3",
      cases_with_param_count 0 = 25
      && cases_with_param_count 1 = 56
      && cases_with_param_count 2 = 37
      && cases_with_param_count 3 = 8
      && cases_with_param_count 4 = 10
      && cases_with_param_count 5 = 2
      && cases_with_param_count 6 = 3 );
    ( "param subjects &Path 44, &str 36, slices 15, \
       codex_home 23, args 11",
      kind_subject_count Param_type "&Path" = 44
      && kind_subject_count Param_type "&str" = 36
      && kind_subject_count Param_type "&[&str]" = 15
      && kind_subject_count Param_type
           "&AbsolutePathBuf"
         = 15
      && kind_detail_count Param_type
           "param:codex_home"
         = 23
      && kind_detail_count Param_type "param:args"
         = 11 );
    ( "Return_type 128, 13 implicit, Result<()> 24, \
       command 16, 50 distinct",
      kind_count Return_type = 128
      && kind_cases Return_type = 128
      && kind_subject_count Return_type "Result<()>"
         = 24
      && kind_subject_count Return_type
           "Result<assert_cmd::Command>"
         = 16
      && kind_subject_count Return_type "Result<Value>"
         = 7
      && kind_subject_count Return_type "()" = 0
      && distinct
           (List.filter_map
              (fun (k, s, _, _) ->
                if k = Return_type then Some s
                else None)
              all_entries)
         = 50 );
    ( "Generic_param 5 in 4, Where_bound 3 in 2, \
       bound:none 4",
      kind_count Generic_param = 5
      && kind_cases Generic_param = 4
      && kind_count Where_bound = 3
      && kind_cases Where_bound = 2
      && detail_count "bound:none" = 4
      && kind_detail_contains_count Generic_param
           "AsyncRead"
         = 1 );
    ( "Let_annotation 34 in 17, Value 15, BTreeMap \
       5, mut 5, Ok(item) 2",
      kind_count Let_annotation = 34
      && kind_cases Let_annotation = 17
      && kind_subject_count Let_annotation "Value"
         = 11
      && kind_subject_count Let_annotation
           "serde_json::Value"
         = 4
      && kind_detail_contains_count Let_annotation
           "let:mut"
         = 5
      && kind_detail_count Let_annotation "let:Ok(item)"
         = 2 );
    ( "Turbofish 35 in 10, collect 18, Ok 11, parse \
       2, serde path 4",
      kind_count Turbofish = 35
      && kind_cases Turbofish = 10
      && kind_detail_count Turbofish "method:collect"
         = 18
      && kind_detail_count Turbofish "path:Ok" = 11
      && kind_detail_count Turbofish "method:parse"
         = 2
      && kind_detail_count Turbofish "path:from_slice"
         = 2
      && kind_detail_count Turbofish "path:from_str"
         = 2
      && kind_detail_contains_count Turbofish "method:"
         = 20 );
    ( "Cast 8 in 4, pointers 4, closure 5, const 1",
      kind_count Cast = 8
      && kind_cases Cast = 4
      && kind_subject_count Cast "*const libc::c_void"
         = 2
      && kind_subject_count Cast "*mut libc::c_void"
         = 2
      && kind_detail_count Cast "cast:close" = 4
      && kind_detail_count Cast "cast:arg" = 4
      && kind_count Closure_param_type = 5
      && kind_subject_count Closure_param_type
           "&wiremock::Request"
         = 4
      && kind_count Const_annotation = 1 );
    ( "128 distinct subjects, &Path 44, 11 subjects \
       >= 10 hold 218, 73 singletons",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 128
      && subject_count "&Path" = 44
      && subject_count "&str" = 38
      && List.length
           (List.filter (fun (_, n) -> n >= 10)
              subject_counts)
         = 11
      && List.fold_left
           (fun acc (_, n) ->
             if n >= 10 then acc + n else acc)
           0 subject_counts
         = 218
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 73 );
    ( "144 distinct details, return:explicit 128, \
       param:self 21",
      distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
      = 144
      && detail_count "return:explicit" = 128
      && detail_count "param:codex_home" = 23
      && detail_count "param:self" = 21
      && detail_contains_count "param:" = 222 );
    ( "nesting 0/1/2/3 as 255/125/57/4, max 3",
      List.length
        (List.filter (fun (_, _, _, n) -> n = 0)
           all_entries)
      = 255
      && List.length
           (List.filter (fun (_, _, _, n) -> n = 1)
              all_entries)
         = 125
      && List.length
           (List.filter (fun (_, _, _, n) -> n = 2)
              all_entries)
         = 57
      && List.length
           (List.filter (fun (_, _, _, n) -> n = 3)
              all_entries)
         = 4
      && List.fold_left
           (fun acc (_, _, _, n) -> max acc n)
           0 all_entries
         = 3 );
    ( "kinds per helper: 34 one, 80 two, 19 three, \
       5 four, 3 five",
      cases_with_kind_count 1 = 34
      && cases_with_kind_count 2 = 80
      && cases_with_kind_count 3 = 19
      && cases_with_kind_count 4 = 5
      && cases_with_kind_count 5 = 3 );
    ( "recheck rounds 34/35/39/43/44/47: collect \
       18, value cast 4, ascription 34, method \
       turbofish 20, Ok 11, tuple queues 2",
      kind_detail_count Turbofish "method:collect"
      = 18
      && kind_count Cast
         - kind_detail_count Cast "cast:arg"
         = 4
      && kind_count Let_annotation = 34
      && kind_detail_contains_count Turbofish "method:"
         = 20
      && kind_detail_count Turbofish "path:Ok" = 11
      && kind_subject_count Let_annotation
           "VecDeque<(&str, &[u8])>"
         = 1
      && kind_subject_count Let_annotation
           "Vec<(&str, &[u8])>"
         = 1 );
  ]

