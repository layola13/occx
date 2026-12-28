(* Completeness deepening round 28 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg/allow/expect/thiserror/
   instrument layers are closed, so this round clears
   #[cfg_attr(...)] (5 non-derive, plus the 10 derive
   ones bodied in round 22 re-bodied here so the
   cfg_attr denominator closes at 15) and the next
   sibling-attribute layer -- every remaining residual
   attribute path in the masked census over the 18
   owning crates (upstream 52baeae; string/comment/
   char-literal masked; 4,837 attributes over 33 paths,
   the rest already bodied or the test-marker layer
   test/tokio::test/test_case closed in earlier
   rounds): default 21, ignore 10, arg 10,
   traced_test 6 + tracing_test::traced_test 1,
   serial 5, tokio::main 5, clap 4, must_use 3,
   track_caller 3, divan::bench 2, link 2, command 2,
   serde_as 2, should_panic 1, starlark_module 1,
   recursion_limit 1 (inner).  With cfg_attr 15 this
   round bodies 94 occurrences semantic 1:1, closing
   the attribute surface; private [use] imports
   (~10,960 rough grep) remain the largest later
   declaration layer and are not claimed.  This module
   bodies the rmcp-client share (32 occurrences,
   23 files; ignore 9, traced_test 6, serial 5, default 5, tokio::main 3, cfg_attr 2, link 2; owners fn 23, variant 5, extern block 2, struct 1, field 1)
   semantic 1:1: each attribute is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), path, argument
   text verbatim (whitespace collapsed), ordered
   top-level argument keys, cfg_attr condition and
   applied attribute, the named string value where the
   attribute carries one (must_use/ignore message,
   link/command name, should_panic expected,
   serde_as conversion, tokio::main flavor,
   recursion_limit), owner kind and owner declaration
   line verbatim (whitespace collapsed; the inner
   attribute owns its file).  [category] classifies
   each path, [applies] evaluates cfg_attr conditions
   under a caller-supplied leaf predicate as rustc
   does, [runs_by_default]/[serial_group]/
   [recursion_limit] are the test/compiler decisions;
   host effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no cfg_attr or
   residual-attribute surface; registered only, no
   replacement. *)

type residual_attr = {
  source : string; header : string; path : string;
  args : string; keys : string list;
  condition : string option; applied : string option;
  value : string option; owner_kind : string; owner : string; }
let run ~check attr = check attr
let count_path path attrs =
  List.length (List.filter (fun a -> a.path = path) attrs)
let count_owner_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_with_key key attrs =
  List.length (List.filter (has_key key) attrs)
(* Semantic category of each residual attribute path:
   cfg_attr is conditional application of another
   attribute; default picks the derived-Default variant;
   must_use/track_caller are usage diagnostics;
   ignore/serial/traced_test/should_panic govern test
   execution; divan::bench registers a benchmark;
   tokio::main builds the async runtime entry point;
   link names the native library of an extern block;
   arg/clap/command are clap's CLI surface; serde_as
   selects serde_with conversions; starlark_module
   registers Starlark globals; recursion_limit raises
   the compiler recursion limit for its file. *)
let category attr =
  match attr.path with
  | "cfg_attr" -> "conditional"
  | "default" -> "derive-default"
  | "must_use" -> "usage"
  | "track_caller" -> "caller-location"
  | "ignore" | "serial" | "traced_test"
  | "tracing_test::traced_test" | "should_panic" -> "test"
  | "divan::bench" -> "bench"
  | "tokio::main" -> "runtime-entry"
  | "link" -> "ffi"
  | "arg" | "clap" | "command" -> "cli"
  | "serde_as" -> "serialization"
  | "starlark_module" -> "macro-registration"
  | "recursion_limit" -> "compiler-limit"
  | _ -> "other"
let count_category cat attrs =
  List.length (List.filter (fun a -> category a = cat) attrs)
let is_cfg_attr attr = attr.path = "cfg_attr"
let count_cfg_attr attrs =
  List.length (List.filter is_cfg_attr attrs)
(* The attribute cfg_attr applies when its condition
   holds, e.g. [allow(dead_code)] or [derive(PartialEq)];
   its path is the leading path of [applied]. *)
let applied_path attr =
  match attr.applied with
  | None -> None
  | Some applied ->
      let n = String.length applied in
      let rec go i =
        if i < n
           && (match applied.[i] with
               | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | ':'
                 -> true
               | _ -> false)
        then go (i + 1)
        else i
      in
      Some (String.sub applied 0 (go 0))
let count_applied_path path attrs =
  List.length
    (List.filter (fun a -> applied_path a = Some path) attrs)
(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [windows], [target_os = "linux"])
   or [all(...)] / [any(...)] / [not(...)] over nested
   conditions.  The caller supplies leaf truth, exactly
   as rustc supplies the target/test configuration. *)
type cfg_expr =
  | Leaf of string
  | All of cfg_expr list
  | Any of cfg_expr list
  | Not of cfg_expr
let parse_condition condition =
  let n = String.length condition in
  let pos = ref 0 in
  let skip () =
    while !pos < n && condition.[!pos] = ' ' do incr pos done
  in
  let ident () =
    skip ();
    let start = !pos in
    while !pos < n
          && (match condition.[!pos] with
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
              | _ -> false)
    do incr pos done;
    String.sub condition start (!pos - start)
  in
  let expect c =
    skip ();
    if !pos < n && condition.[!pos] = c then incr pos
    else failwith ("cfg condition: expected " ^ String.make 1 c)
  in
  let rec expr () =
    let name = ident () in
    skip ();
    if !pos < n && condition.[!pos] = '(' then begin
      incr pos;
      let args = args () in
      expect ')';
      match name with
      | "all" -> All args
      | "any" -> Any args
      | "not" ->
        (match args with
         | [ single ] -> Not single
         | _ -> failwith "cfg condition: not takes one argument")
      | _ -> failwith ("cfg condition: unknown combinator " ^ name)
    end else if !pos < n && condition.[!pos] = '=' then begin
      incr pos; skip (); expect '"';
      let start = !pos in
      while !pos < n && condition.[!pos] <> '"' do incr pos done;
      let value = String.sub condition start (!pos - start) in
      expect '"';
      Leaf (name ^ " = \"" ^ value ^ "\"")
    end else Leaf name
  and args () =
    skip ();
    if !pos < n && condition.[!pos] = ')' then []
    else
      let first = expr () in
      skip ();
      if !pos < n && condition.[!pos] = ',' then begin
        incr pos; first :: args ()
      end else [ first ]
  in
  let parsed = expr () in
  skip ();
  if !pos <> n then failwith "cfg condition: trailing input";
  parsed
let rec eval_expr ~predicate = function
  | Leaf leaf -> predicate leaf
  | All args -> List.for_all (eval_expr ~predicate) args
  | Any args -> List.exists (eval_expr ~predicate) args
  | Not arg -> not (eval_expr ~predicate arg)
(* Whether the attribute is in effect under the caller's
   cfg configuration: unconditional attributes always
   apply; cfg_attr applies exactly when its condition
   holds, and then its [applied] attribute takes effect
   on the owner. *)
let applies ~predicate attr =
  match attr.condition with
  | None -> true
  | Some condition ->
      eval_expr ~predicate (parse_condition condition)
let is_test_attr attr = category attr = "test"
(* #[ignore] tests do not run unless explicitly
   requested (the child-process and capacity tests);
   every other residual attribute leaves its owner
   running by default. *)
let runs_by_default attr = attr.path <> "ignore"
let serial_group attr =
  if attr.path = "serial" then
    match attr.keys with group :: _ -> Some group | [] -> None
  else None
let is_default_variant attr = attr.path = "default"
let recursion_limit attr =
  if attr.path = "recursion_limit" then
    match attr.value with
    | Some v -> int_of_string_opt v
    | None -> None
  else None

let bodied_occurrences = 32

module RmcpClientSrcAuthStatus = struct
  let serial_determine_auth_status_uses_bearer_token_when_env_authorization_header_present () : residual_attr =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[serial(auth_status_env)]";
      path = "serial"; args = "auth_status_env";
      keys = ["auth_status_env"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn determine_auth_status_uses_bearer_token_when_env_authorization_header_present() {" }
  let all = [
    serial_determine_auth_status_uses_bearer_token_when_env_authorization_header_present ();
  ]
end

module RmcpClientSrcEnterpriseOauthLoginTests = struct
  let traced_test_enterprise_callback_errors_and_sdk_logs_exclude_credentials () : residual_attr =
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      header = "#[traced_test]";
      path = "traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn enterprise_callback_errors_and_sdk_logs_exclude_credentials() -> Result<()> {" }
  let traced_test_enterprise_public_api_storage_and_privacy () : residual_attr =
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      header = "#[traced_test]";
      path = "traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn enterprise_public_api_storage_and_privacy() -> Result<()> {" }
  let all = [
    traced_test_enterprise_callback_errors_and_sdk_logs_exclude_credentials ();
    traced_test_enterprise_public_api_storage_and_privacy ();
  ]
end

module RmcpClientSrcExecutorProcessTransport = struct
  let cfg_attr_line_buffer () : residual_attr =
    { source = "rmcp-client/src/executor_process_transport.rs";
      header = "#[cfg_attr(test, derive(Debug, PartialEq, Eq))]";
      path = "cfg_attr"; args = "test, derive(Debug, PartialEq, Eq)";
      keys = ["Debug"; "PartialEq"; "Eq"];
      condition = Some "test";
      applied = Some "derive(Debug, PartialEq, Eq)";
      value = None;
      owner_kind = "struct";
      owner = "struct LineBuffer {" }
  let all = [
    cfg_attr_line_buffer ();
  ]
end

module RmcpClientSrcHttpClientAdapterTests = struct
  let default_json () : residual_attr =
    { source = "rmcp-client/src/http_client_adapter_tests.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Json," }
  let all = [
    default_json ();
  ]
end

module RmcpClientSrcOauthClientRegistration = struct
  let default_auto () : residual_attr =
    { source = "rmcp-client/src/oauth_client_registration.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Auto," }
  let all = [
    default_auto ();
  ]
end

module RmcpClientSrcOauthRefreshMode = struct
  let default_legacy () : residual_attr =
    { source = "rmcp-client/src/oauth_refresh_mode.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Legacy," }
  let all = [
    default_legacy ();
  ]
end

module RmcpClientSrcParentSocket = struct
  let cfg_attr_path () : residual_attr =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg_attr(windows, serde(default, deserialize_with = \"windows::binding_field\"))]";
      path = "cfg_attr"; args = "windows, serde(default, deserialize_with = \"windows::binding_field\")";
      keys = ["default"; "deserialize_with"];
      condition = Some "windows";
      applied = Some "serde(default, deserialize_with = \"windows::binding_field\")";
      value = None;
      owner_kind = "field";
      owner = "path: PathBuf," }
  let all = [
    cfg_attr_path ();
  ]
end

module RmcpClientSrcProtocolMode = struct
  let default_legacy () : residual_attr =
    { source = "rmcp-client/src/protocol_mode.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Legacy," }
  let all = [
    default_legacy ();
  ]
end

module RmcpClientSrcUserVerificationCancellationTests = struct
  let traced_test_recovered_connections_accept_elicitations_with_previously_cancelled_ids () : residual_attr =
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      header = "#[traced_test]";
      path = "traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn recovered_connections_accept_elicitations_with_previously_cancelled_ids()" }
  let all = [
    traced_test_recovered_connections_accept_elicitations_with_previously_cancelled_ids ();
  ]
end

module RmcpClientSrcUtils = struct
  let serial_create_env_includes_additional_whitelisted_variables () : residual_attr =
    { source = "rmcp-client/src/utils.rs";
      header = "#[serial(extra_rmcp_env)]";
      path = "serial"; args = "extra_rmcp_env";
      keys = ["extra_rmcp_env"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn create_env_includes_additional_whitelisted_variables() {" }
  let serial_create_remote_env_overlay_only_forwards_explicit_variables () : residual_attr =
    { source = "rmcp-client/src/utils.rs";
      header = "#[serial(extra_rmcp_env)]";
      path = "serial"; args = "extra_rmcp_env";
      keys = ["extra_rmcp_env"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn create_remote_env_overlay_only_forwards_explicit_variables() {" }
  let serial_create_remote_env_overlay_does_not_copy_remote_source_variables () : residual_attr =
    { source = "rmcp-client/src/utils.rs";
      header = "#[serial(extra_rmcp_env)]";
      path = "serial"; args = "extra_rmcp_env";
      keys = ["extra_rmcp_env"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn create_remote_env_overlay_does_not_copy_remote_source_variables() {" }
  let serial_create_env_preserves_path_when_it_is_not_utf8 () : residual_attr =
    { source = "rmcp-client/src/utils.rs";
      header = "#[serial(extra_rmcp_env)]";
      path = "serial"; args = "extra_rmcp_env";
      keys = ["extra_rmcp_env"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn create_env_preserves_path_when_it_is_not_utf8() {" }
  let all = [
    serial_create_env_includes_additional_whitelisted_variables ();
    serial_create_remote_env_overlay_only_forwards_explicit_variables ();
    serial_create_remote_env_overlay_does_not_copy_remote_source_variables ();
    serial_create_env_preserves_path_when_it_is_not_utf8 ();
  ]
end

module RmcpClientSrcWwwAuthenticate = struct
  let default_missing () : residual_attr =
    { source = "rmcp-client/src/www_authenticate.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Missing," }
  let all = [
    default_missing ();
  ]
end

module RmcpClientSrcWwwAuthenticateTests = struct
  let traced_test_discovery_keeps_scope_and_the_local_pointer_without_logging_rejected_urls () : residual_attr =
    { source = "rmcp-client/src/www_authenticate_tests.rs";
      header = "#[traced_test]";
      path = "traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn discovery_keeps_scope_and_the_local_pointer_without_logging_rejected_urls() {" }
  let all = [
    traced_test_discovery_keeps_scope_and_the_local_pointer_without_logging_rejected_urls ();
  ]
end

module RmcpClientSrcBinRmcpTestServer = struct
  let tokio_main_main () : residual_attr =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs";
      header = "#[tokio::main]";
      path = "tokio::main"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn main() -> Result<(), Box<dyn std::error::Error>> {" }
  let all = [
    tokio_main_main ();
  ]
end

module RmcpClientSrcBinTestStdioServer = struct
  let tokio_main_main () : residual_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[tokio::main]";
      path = "tokio::main"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn main() -> Result<(), Box<dyn std::error::Error>> {" }
  let link_extern_block () : residual_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[link(name = \"kernel32\")]";
      path = "link"; args = "name = \"kernel32\"";
      keys = ["name"];
      condition = None;
      applied = None;
      value = Some "kernel32";
      owner_kind = "extern block";
      owner = "unsafe extern \"system\" {" }
  let all = [
    tokio_main_main ();
    link_extern_block ();
  ]
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let tokio_main_main () : residual_attr =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[tokio::main]";
      path = "tokio::main"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn main() -> Result<(), Box<dyn std::error::Error>> {" }
  let all = [
    tokio_main_main ();
  ]
end

module RmcpClientSrcOauthEmaIdentityTests = struct
  let traced_test_enterprise_credential_errors_and_keyring_traces_hide_account_key () : residual_attr =
    { source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      header = "#[traced_test]";
      path = "traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn enterprise_credential_errors_and_keyring_traces_hide_account_key() -> Result<()> {" }
  let all = [
    traced_test_enterprise_credential_errors_and_keyring_traces_hide_account_key ();
  ]
end

module RmcpClientSrcOauthTestsPersistorTests = struct
  let traced_test_rejection_callback_failure_keeps_reauthentication_and_redacts_diagnostics () : residual_attr =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      header = "#[traced_test]";
      path = "traced_test"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn rejection_callback_failure_keeps_reauthentication_and_redacts_diagnostics() -> Result<()> {" }
  let all = [
    traced_test_rejection_callback_failure_keeps_reauthentication_and_redacts_diagnostics ();
  ]
end

module RmcpClientSrcOauthTestsStoreLockTests = struct
  let ignore_store_lock_is_released_when_holder_process_exits_child () : residual_attr =
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      header = "#[ignore = \"child process for store_lock_is_released_when_holder_process_exits\"]";
      path = "ignore"; args = "= \"child process for store_lock_is_released_when_holder_process_exits\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "child process for store_lock_is_released_when_holder_process_exits";
      owner_kind = "fn";
      owner = "fn store_lock_is_released_when_holder_process_exits_child() -> Result<()> {" }
  let all = [
    ignore_store_lock_is_released_when_holder_process_exits_child ();
  ]
end

module RmcpClientTestsMcp2026StdioDiscovery = struct
  let ignore_local_stdio_inherits_ca_certificate_variables_child () : residual_attr =
    { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs";
      header = "#[ignore = \"child process for local_stdio_inherits_ca_certificate_variables\"]";
      path = "ignore"; args = "= \"child process for local_stdio_inherits_ca_certificate_variables\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "child process for local_stdio_inherits_ca_certificate_variables";
      owner_kind = "fn";
      owner = "async fn local_stdio_inherits_ca_certificate_variables_child() -> anyhow::Result<()> {" }
  let all = [
    ignore_local_stdio_inherits_ca_certificate_variables_child ();
  ]
end

module RmcpClientTestsStdioMessageLimits = struct
  let link_extern_block () : residual_attr =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[link(name = \"kernel32\")]";
      path = "link"; args = "name = \"kernel32\"";
      keys = ["name"];
      condition = None;
      applied = None;
      value = Some "kernel32";
      owner_kind = "extern block";
      owner = "unsafe extern \"system\" {" }
  let all = [
    link_extern_block ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStartup = struct
  let ignore_oauth_tool_call_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[ignore = \"spawned by tool_call_preserves_challenge_only_after_silent_refresh_fails\"]";
      path = "ignore"; args = "= \"spawned by tool_call_preserves_challenge_only_after_silent_refresh_fails\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by tool_call_preserves_challenge_only_after_silent_refresh_fails";
      owner_kind = "fn";
      owner = "async fn oauth_tool_call_child() -> anyhow::Result<()> {" }
  let ignore_persisted_credentials_auth_status_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[ignore = \"spawned by reports_auth_status_for_persisted_credentials\"]";
      path = "ignore"; args = "= \"spawned by reports_auth_status_for_persisted_credentials\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by reports_auth_status_for_persisted_credentials";
      owner_kind = "fn";
      owner = "async fn persisted_credentials_auth_status_child() -> anyhow::Result<()> {" }
  let ignore_oauth_startup_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[ignore = \"spawned by refreshes_expired_persisted_token_before_initialize\"]";
      path = "ignore"; args = "= \"spawned by refreshes_expired_persisted_token_before_initialize\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by refreshes_expired_persisted_token_before_initialize";
      owner_kind = "fn";
      owner = "async fn oauth_startup_child() -> anyhow::Result<()> {" }
  let ignore_expired_unrefreshable_startup_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[ignore = \"spawned by identifies_expired_unrefreshable_token_startup_error\"]";
      path = "ignore"; args = "= \"spawned by identifies_expired_unrefreshable_token_startup_error\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by identifies_expired_unrefreshable_token_startup_error";
      owner_kind = "fn";
      owner = "async fn expired_unrefreshable_startup_child() -> anyhow::Result<()> {" }
  let ignore_issuer_startup_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      header = "#[ignore = \"spawned by issuer startup tests\"]";
      path = "ignore"; args = "= \"spawned by issuer startup tests\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by issuer startup tests";
      owner_kind = "fn";
      owner = "async fn issuer_startup_child() -> anyhow::Result<()> {" }
  let all = [
    ignore_oauth_tool_call_child ();
    ignore_persisted_credentials_auth_status_child ();
    ignore_oauth_startup_child ();
    ignore_expired_unrefreshable_startup_child ();
    ignore_issuer_startup_child ();
  ]
end

module RmcpClientTestsStreamableHttpOauthStorePinning = struct
  let ignore_auto_store_remains_pinned_across_session_recovery_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      header = "#[ignore = \"spawned by auto_store_remains_pinned_across_session_recovery\"]";
      path = "ignore"; args = "= \"spawned by auto_store_remains_pinned_across_session_recovery\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by auto_store_remains_pinned_across_session_recovery";
      owner_kind = "fn";
      owner = "async fn auto_store_remains_pinned_across_session_recovery_child() -> anyhow::Result<()> {" }
  let all = [
    ignore_auto_store_remains_pinned_across_session_recovery_child ();
  ]
end

module RmcpClientTestsStreamableHttpOauthToolCall = struct
  let ignore_runtime_oauth_child () : residual_attr =
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs";
      header = "#[ignore = \"spawned by OAuth recovery tests with an isolated CODEX_HOME\"]";
      path = "ignore"; args = "= \"spawned by OAuth recovery tests with an isolated CODEX_HOME\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "spawned by OAuth recovery tests with an isolated CODEX_HOME";
      owner_kind = "fn";
      owner = "async fn runtime_oauth_child() -> anyhow::Result<()> {" }
  let all = [
    ignore_runtime_oauth_child ();
  ]
end

let all_attrs =
  RmcpClientSrcAuthStatus.all
  @ RmcpClientSrcEnterpriseOauthLoginTests.all
  @ RmcpClientSrcExecutorProcessTransport.all
  @ RmcpClientSrcHttpClientAdapterTests.all
  @ RmcpClientSrcOauthClientRegistration.all
  @ RmcpClientSrcOauthRefreshMode.all
  @ RmcpClientSrcParentSocket.all
  @ RmcpClientSrcProtocolMode.all
  @ RmcpClientSrcUserVerificationCancellationTests.all
  @ RmcpClientSrcUtils.all
  @ RmcpClientSrcWwwAuthenticate.all
  @ RmcpClientSrcWwwAuthenticateTests.all
  @ RmcpClientSrcBinRmcpTestServer.all
  @ RmcpClientSrcBinTestStdioServer.all
  @ RmcpClientSrcBinTestStreamableHttpServer.all
  @ RmcpClientSrcOauthEmaIdentityTests.all
  @ RmcpClientSrcOauthTestsPersistorTests.all
  @ RmcpClientSrcOauthTestsStoreLockTests.all
  @ RmcpClientTestsMcp2026StdioDiscovery.all
  @ RmcpClientTestsStdioMessageLimits.all
  @ RmcpClientTestsStreamableHttpOauthStartup.all
  @ RmcpClientTestsStreamableHttpOauthStorePinning.all
  @ RmcpClientTestsStreamableHttpOauthToolCall.all
