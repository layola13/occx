(* Completeness deepening round 24 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde layers are closed, so this
   round opens the next sibling-attribute layer --
   every #[cfg(...)] / #![cfg(...)] gate, the
   conditional-compilation surface each owning-crate
   module, fn, import, item, field and statement
   declares.  Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal
   masked) finds 543 cfg attributes (514 outer + 29
   inner, 258 source files; conditions test 272,
   unix 118, windows 83, not(windows) 19,
   target_os = "macos" 15, target_os = "linux" 10,
   the rest nested all/any/not or codex_bazel;
   owners module 222, fn 120, use 48, statement 47,
   inner 29, item 26, block 20, expression 14,
   field 13, arm 3, variant 1; every attribute
   single-line at line start after indent, no inline
   remainder; 94 headers absent verbatim from prior
   body text, 449 already present in production
   bodies and re-bodied here so the layer denominator
   closes; 1 duplicate (source, header, owner)
   triple bodied as separate bindings).  This module
   bodies the rmcp-client share
   (168 occurrences, 58 files, 10 inner;
   owners module 46, fn 33, statement 24, use 19, item 17, inner 10, block 9, expression 7, field 3; predicate slots
   177: windows 65, unix 55, test 52, target_os = "linux" 4, target_os = "macos" 1)
   semantic 1:1: each gate is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), condition,
   ordered leaf predicates, top combinator, owner
   kind and owner declaration line verbatim
   (whitespace collapsed; inner gates own their
   file).  [eval] evaluates the condition under a
   caller-supplied leaf predicate, as rustc does.
   Host effects stay with the caller via [run]'s
   check callback.  ococ overlap: ococ has no
   cfg-attribute surface; registered only, no
   replacement.  allow/expect/error/instrument/
   cfg_attr attributes and private [use] imports are
   later layers, not claimed. *)

type cfg_gate = {
  source : string; header : string; condition : string;
  predicates : string list; combinator : string;
  owner_kind : string; owner : string; }
let bodied_occurrences = 168
let run ~check gate = check gate
let count_kind kind gates =
  List.length (List.filter (fun g -> g.owner_kind = kind) gates)
let count_combinator comb gates =
  List.length (List.filter (fun g -> g.combinator = comb) gates)
let has_predicate pred gate = List.mem pred gate.predicates
let count_predicate pred gates =
  List.length (List.filter (has_predicate pred) gates)
let total_predicates_of gates =
  List.fold_left (fun acc g -> acc + List.length g.predicates) 0 gates
let is_test_gate gate = has_predicate "test" gate
let is_platform_gate gate =
  List.exists
    (fun p ->
      p = "unix" || p = "windows"
      || (String.length p > 9 && String.sub p 0 9 = "target_os"))
    gate.predicates

(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [unix], [target_os = "macos"]) or
   [all(...)] / [any(...)] / [not(...)] over nested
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
let eval ~predicate gate =
  eval_expr ~predicate (parse_condition gate.condition)
let find_owner name gates =
  List.filter
    (fun g ->
      let o = g.owner in
      let rec contains i =
        i + String.length name <= String.length o
        && (String.sub o i (String.length name) = name
            || contains (i + 1))
      in
      contains 0)
    gates

module RmcpClientSrcAuthStatus = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcElicitationClientService = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_user_verification_dispatch_tests () : cfg_gate =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod user_verification_dispatch_tests;" }
  let all = [
    cfg_tests (); cfg_user_verification_dispatch_tests ();
  ]
end

module RmcpClientSrcEmaAuth = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/ema_auth.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcEmaAuthPolicy = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcEmaExchange = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/ema_exchange.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcEmaHttpClient = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/ema_http_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcEmaIdentity = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/ema_identity.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcEnterpriseOauthLogin = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/enterprise_oauth_login.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcExecutorProcessTransport = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/executor_process_transport.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcHttpClientAdapter = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcHttpClientRedirect = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/http_client_redirect.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcHttpHeaders = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/http_headers.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcHttpHeadersTests = struct
  let cfg_header_value () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use http::HeaderValue;" }
  let cfg_ungranted_helper_runs_an_absolute_script_without_a_shebang () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn ungranted_helper_runs_an_absolute_script_without_a_shebang() -> anyhow::Result<()> {" }
  let cfg_granted_helper_requires_an_explicit_exe_at_startup () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn granted_helper_requires_an_explicit_exe_at_startup() {" }
  let cfg_helper_attempt_is_shared_after_cancellation () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn helper_attempt_is_shared_after_cancellation() {" }
  let cfg_failed_refresh_is_shared_without_replacing_credentials () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn failed_refresh_is_shared_without_replacing_credentials() {" }
  let cfg_connection_headers_are_cached_and_origin_bound () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn connection_headers_are_cached_and_origin_bound() {" }
  let cfg_concurrent_rejected_posts_share_one_headers_refresh () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn concurrent_rejected_posts_share_one_headers_refresh() {" }
  let cfg_helper_refresh_preserves_oauth_challenges_and_retries_at_most_once () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn helper_refresh_preserves_oauth_challenges_and_retries_at_most_once() {" }
  let cfg_refresh_retry_rechecks_deadline_and_redirects () : cfg_gate =
    { source = "rmcp-client/src/http_headers_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn refresh_retry_rechecks_deadline_and_redirects() {" }
  let all = [
    cfg_header_value ();
    cfg_ungranted_helper_runs_an_absolute_script_without_a_shebang ();
    cfg_granted_helper_requires_an_explicit_exe_at_startup ();
    cfg_helper_attempt_is_shared_after_cancellation ();
    cfg_failed_refresh_is_shared_without_replacing_credentials ();
    cfg_connection_headers_are_cached_and_origin_bound ();
    cfg_concurrent_rejected_posts_share_one_headers_refresh ();
    cfg_helper_refresh_preserves_oauth_challenges_and_retries_at_most_once ();
    cfg_refresh_retry_rechecks_deadline_and_redirects ();
  ]
end

module RmcpClientSrcLocalStdioTransport = struct
  let cfg_take_child () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_transport.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(super) fn take_child(&mut self) -> Option<Box<Child>> {" }
  let all = [
    cfg_take_child ();
  ]
end

module RmcpClientSrcOauth = struct
  let cfg_test_support () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "pub(crate) mod test_support;" }
  let cfg_unix_block () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_windows_block () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_unix_block_2 () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_fallback_file_is_private_at_creation () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn fallback_file_is_private_at_creation() -> Result<()> {" }
  let cfg_permissions_ext () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::unix::fs::PermissionsExt;" }
  let cfg_fs () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "field";
      owner = "fs::set_permissions(&path, fs::Permissions::from_mode(0o644))?;" }
  let cfg_assert_eq_fs () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "assert_eq!(fs::metadata(&path)?.permissions().mode() & 0o777, 0o600);" }
  let cfg_fallback_file_write_does_not_follow_symlinks () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(any(unix, windows))]";
      condition = "any(unix, windows)";
      predicates = ["unix"; "windows"]; combinator = "any";
      owner_kind = "fn";
      owner = "fn fallback_file_write_does_not_follow_symlinks() -> Result<()> {" }
  let cfg_symlink () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::unix::fs::symlink;" }
  let cfg_symlink_2 () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::windows::fs::symlink_file as symlink;" }
  let cfg_if_linked () : cfg_gate =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if linked" }
  let all = [
    cfg_test_support (); cfg_unix_block (); cfg_windows_block ();
    cfg_unix_block_2 (); cfg_tests ();
    cfg_fallback_file_is_private_at_creation (); cfg_permissions_ext ();
    cfg_fs (); cfg_assert_eq_fs ();
    cfg_fallback_file_write_does_not_follow_symlinks (); cfg_symlink ();
    cfg_symlink_2 (); cfg_if_linked ();
  ]
end

module RmcpClientSrcOauthCallback = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth_callback.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthCallbackInput = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth_callback_input.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthClientRegistration = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth_client_registration.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthDiscovery = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth_discovery.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthDiscoveryTests = struct
  let cfg_oauth_discovery_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/oauth_discovery_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/oauth_discovery_tests.rs" }
  let all = [
    cfg_oauth_discovery_tests_inner ();
  ]
end

module RmcpClientSrcOauthHttpClient = struct
  let cfg_new_ () : cfg_gate =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn new(" }
  let cfg_security_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod security_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_new_ (); cfg_security_tests (); cfg_tests ();
  ]
end

module RmcpClientSrcOrderedByteTransport = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/ordered_byte_transport.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcParentSocket = struct
  let cfg_io () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "use";
      owner = "use std::io;" }
  let cfg_windows () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod windows;" }
  let cfg_pid () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "field";
      owner = "pid: i32," }
  let cfg_host () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "field";
      owner = "host: windows::HostProcess," }
  let cfg_parent () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let parent = Some(std::os::unix::process::parent_id());" }
  let cfg_parent_2 () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let parent = windows::parent_pid();" }
  let cfg_parent_3 () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let parent = None;" }
  let cfg_connect () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) async fn connect(&self) -> io::Result<Box<dyn ByteStream>> {" }
  let cfg_connect_2 () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "fn";
      owner = "pub(crate) async fn connect(&self) -> io::Result<Box<dyn ByteStream>> {" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[cfg(all(test, any(target_os = \"linux\", target_os = \"macos\")))]";
      condition = "all(test, any(target_os = \"linux\", target_os = \"macos\"))";
      predicates = ["test"; "target_os = \"linux\""; "target_os = \"macos\""]; combinator = "all";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_io (); cfg_windows (); cfg_pid (); cfg_host (); cfg_parent ();
    cfg_parent_2 (); cfg_parent_3 (); cfg_connect (); cfg_connect_2 ();
    cfg_tests ();
  ]
end

module RmcpClientSrcParentSocketTests = struct
  let cfg_parent_socket_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/parent_socket_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/parent_socket_tests.rs" }
  let all = [
    cfg_parent_socket_tests_inner ();
  ]
end

module RmcpClientSrcParentSocketWindows = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/parent_socket_windows.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcPerformOauthLogin = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcProgramResolver = struct
  let cfg_resolve () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn resolve(" }
  let cfg_resolve_2 () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub fn resolve(" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_fs () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::fs;" }
  let cfg_test_unix_executes_script_without_extension () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_unix_executes_script_without_extension() -> Result<()> {" }
  let cfg_test_windows_fails_without_extension () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_windows_fails_without_extension() -> Result<()> {" }
  let cfg_test_windows_succeeds_with_extension () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn test_windows_succeeds_with_extension() -> Result<()> {" }
  let cfg_env () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let env = {" }
  let cfg_extra_env_insert () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "extra_env.insert(OsString::from(\"PATHEXT\"), Self::ensure_cmd_extension());" }
  let cfg_windows_block () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_unix_block () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_ensure_cmd_extension () : cfg_gate =
    { source = "rmcp-client/src/program_resolver.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn ensure_cmd_extension() -> OsString {" }
  let all = [
    cfg_resolve (); cfg_resolve_2 (); cfg_tests (); cfg_fs ();
    cfg_test_unix_executes_script_without_extension ();
    cfg_test_windows_fails_without_extension ();
    cfg_test_windows_succeeds_with_extension (); cfg_env ();
    cfg_extra_env_insert (); cfg_windows_block (); cfg_unix_block ();
    cfg_ensure_cmd_extension ();
  ]
end

module RmcpClientSrcProtocolMode = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/protocol_mode.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcRecoveryHandshakeCleanup = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcRecoveryHandshakeCleanupTests = struct
  let cfg_recovery_handshake_cleanup_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/recovery_handshake_cleanup_tests.rs" }
  let all = [
    cfg_recovery_handshake_cleanup_tests_inner ();
  ]
end

module RmcpClientSrcRequestHook = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/request_hook.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcRequestHookTests = struct
  let cfg_request_hook_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/request_hook_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/request_hook_tests.rs" }
  let all = [
    cfg_request_hook_tests_inner ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let cfg_tool_input_tests () : cfg_gate =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tool_input_tests;" }
  let cfg_user_verification_cancellation_tests () : cfg_gate =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod user_verification_cancellation_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tool_input_tests (); cfg_user_verification_cancellation_tests ();
    cfg_tests ();
  ]
end

module RmcpClientSrcServiceError = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/service_error.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcStdioServerLauncher = struct
  let cfg_owned_handle () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::windows::io::OwnedHandle;" }
  let cfg_mutex () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::sync::Mutex;" }
  let cfg_sleep () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::thread::sleep;" }
  let cfg_spawn () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::thread::spawn;" }
  let cfg_child () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::Child;" }
  let cfg_descriptor_policy () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::DescriptorPolicy;" }
  let cfg_kill_process_group () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::process_group::kill_process_group;" }
  let cfg_terminate_process_group () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::process_group::terminate_process_group;" }
  let cfg_try_terminate_process_group_via_pidfd () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::process_group::try_terminate_process_group_via_pidfd;" }
  let cfg_wait_for_process_group_exit () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_utils_pty::process_group::wait_for_process_group_exit;" }
  let cfg_process_group_term_grace_period () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "const PROCESS_GROUP_TERM_GRACE_PERIOD: Duration = Duration::from_secs(2);" }
  let cfg_restart_drain_grace_period () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "const RESTART_DRAIN_GRACE_PERIOD: Duration = Duration::from_millis(250);" }
  let cfg_local_process_terminator () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "struct LocalProcessTerminator {" }
  let cfg_kill_process_group_on_drop () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "struct KillProcessGroupOnDrop(Arc<Mutex<Option<Box<Child>>>>);" }
  let cfg_impl_kill_process_group_on_drop () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "impl KillProcessGroupOnDrop {" }
  let cfg_impl_drop () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "impl Drop for KillProcessGroupOnDrop {" }
  let cfg_local_process_terminator_2 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "enum LocalProcessTerminator {" }
  let cfg_local_process_terminator_3 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "item";
      owner = "struct LocalProcessTerminator;" }
  let cfg_command_descriptor_policy () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "command.descriptor_policy(DescriptorPolicy::Explicit);" }
  let cfg_command () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let mut command = build_command();" }
  let cfg_command_2 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let command = build_command();" }
  let cfg_job () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let job = match codex_utils_pty::JobObject::create_without_breakaway() {" }
  let cfg_stdio () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let (stdio, job) = match job {" }
  let cfg_protocol_mode () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let protocol_mode = if job.is_none() && protocol_mode == McpProtocolMode::DiscoverLocalStdio" }
  let cfg_terminator () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let terminator = match job {" }
  let cfg_transport () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let (transport, terminator) = {" }
  let cfg_terminator_2 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let terminator = process_id.map(|_| LocalProcessTerminator);" }
  let cfg_take_leader () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn take_leader(&self) -> Option<Box<Child>> {" }
  let cfg_terminate_and_wait () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn terminate_and_wait(&self, reason: StdioTermination) -> io::Result<()> {" }
  let cfg_child_2 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let mut child = child;" }
  let cfg_if_try_terminate_process_group_via_pidfd () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(target_os = \"linux\")]";
      condition = "target_os = \"linux\"";
      predicates = ["target_os = \"linux\""]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if try_terminate_process_group_via_pidfd(&mut child, term_grace)? {" }
  let cfg_terminate () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn terminate(&self) {" }
  let cfg_terminate_and_wait_2 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn terminate_and_wait(&self, _reason: StdioTermination) -> io::Result<()> {" }
  let cfg_terminate_2 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn terminate(&self) {" }
  let cfg_terminate_and_wait_3 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn terminate_and_wait(&self, _reason: StdioTermination) -> io::Result<()> {" }
  let cfg_terminate_3 () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(not(any(unix, windows)))]";
      condition = "not(any(unix, windows))";
      predicates = ["unix"; "windows"]; combinator = "not";
      owner_kind = "fn";
      owner = "fn terminate(&self) {}" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_idle_local_mcp_pipe_reads_leave_blocking_io_available () : cfg_gate =
    { source = "rmcp-client/src/stdio_server_launcher.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn idle_local_mcp_pipe_reads_leave_blocking_io_available() -> anyhow::Result<()> {" }
  let all = [
    cfg_owned_handle (); cfg_mutex (); cfg_sleep (); cfg_spawn ();
    cfg_child (); cfg_descriptor_policy (); cfg_kill_process_group ();
    cfg_terminate_process_group ();
    cfg_try_terminate_process_group_via_pidfd ();
    cfg_wait_for_process_group_exit ();
    cfg_process_group_term_grace_period ();
    cfg_restart_drain_grace_period (); cfg_local_process_terminator ();
    cfg_kill_process_group_on_drop ();
    cfg_impl_kill_process_group_on_drop (); cfg_impl_drop ();
    cfg_local_process_terminator_2 (); cfg_local_process_terminator_3 ();
    cfg_command_descriptor_policy (); cfg_command (); cfg_command_2 ();
    cfg_job (); cfg_stdio (); cfg_protocol_mode (); cfg_terminator ();
    cfg_transport (); cfg_terminator_2 (); cfg_take_leader ();
    cfg_terminate_and_wait (); cfg_child_2 ();
    cfg_if_try_terminate_process_group_via_pidfd (); cfg_terminate ();
    cfg_terminate_and_wait_2 (); cfg_terminate_2 ();
    cfg_terminate_and_wait_3 (); cfg_terminate_3 (); cfg_tests ();
    cfg_idle_local_mcp_pipe_reads_leave_blocking_io_available ();
  ]
end

module RmcpClientSrcStreamableHttpRetry = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/streamable_http_retry.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcToolTask = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/tool_task.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcTraceContext = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/trace_context.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcUserVerification = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcUtils = struct
  let cfg_env_retain () : cfg_gate =
    { source = "rmcp-client/src/utils.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "env.retain(|key, _| !key.to_string_lossy().eq_ignore_ascii_case(name));" }
  let cfg_default_env_vars () : cfg_gate =
    { source = "rmcp-client/src/utils.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "item";
      owner = "pub(crate) const DEFAULT_ENV_VARS: &[&str] = &[" }
  let cfg_default_env_vars_2 () : cfg_gate =
    { source = "rmcp-client/src/utils.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "pub(crate) const DEFAULT_ENV_VARS: &[&str] =" }
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/utils.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_create_env_preserves_path_when_it_is_not_utf8 () : cfg_gate =
    { source = "rmcp-client/src/utils.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn create_env_preserves_path_when_it_is_not_utf8() {" }
  let all = [
    cfg_env_retain (); cfg_default_env_vars (); cfg_default_env_vars_2 ();
    cfg_tests (); cfg_create_env_preserves_path_when_it_is_not_utf8 ();
  ]
end

module RmcpClientSrcWwwAuthenticate = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/www_authenticate.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcBinTestStdioServer = struct
  let cfg_if_std () : cfg_gate =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if std::env::var_os(\"MCP_TEST_DESCENDANT_ROLE\").is_some() {" }
  let cfg_if_let () : cfg_gate =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Ok(console_state_file) = std::env::var(\"MCP_TEST_CONSOLE_STATE_FILE\") {" }
  let cfg_if_let_2 () : cfg_gate =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Ok(marker_file) = std::env::var(\"MCP_TEST_BREAKAWAY_DENIED_FILE\") {" }
  let cfg_if_let_3 () : cfg_gate =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Ok(pid_file) = std::env::var(\"MCP_TEST_DESCENDANT_PID_FILE\") {" }
  let all = [
    cfg_if_std (); cfg_if_let (); cfg_if_let_2 (); cfg_if_let_3 ();
  ]
end

module RmcpClientSrcLocalStdioIoMod = struct
  let cfg_windows () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod windows;" }
  let cfg_stdin () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "pub(super) type Stdin = tokio::net::windows::named_pipe::NamedPipeServer;" }
  let cfg_stdout () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "pub(super) type Stdout = tokio::net::windows::named_pipe::NamedPipeServer;" }
  let cfg_stderr () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "pub(super) type Stderr = tokio::net::windows::named_pipe::NamedPipeServer;" }
  let cfg_stdin_2 () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "item";
      owner = "pub(super) type Stdin = tokio::process::ChildStdin;" }
  let cfg_stdout_2 () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "item";
      owner = "pub(super) type Stdout = tokio::process::ChildStdout;" }
  let cfg_stderr_2 () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "item";
      owner = "pub(super) type Stderr = tokio::process::ChildStderr;" }
  let cfg_windows_block () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_not_windows_block () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/mod.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "block";
      owner = "{" }
  let all = [
    cfg_windows (); cfg_stdin (); cfg_stdout (); cfg_stderr ();
    cfg_stdin_2 (); cfg_stdout_2 (); cfg_stderr_2 (); cfg_windows_block ();
    cfg_not_windows_block ();
  ]
end

module RmcpClientSrcLocalStdioIoWindows = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/windows.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcLocalStdioIoWindowsTests = struct
  let cfg_windows_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/local_stdio_io/windows_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/local_stdio_io/windows_tests.rs" }
  let all = [
    cfg_windows_tests_inner ();
  ]
end

module RmcpClientSrcOauthEmaIdentity = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth/ema_identity.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthEnterpriseGeneration = struct
  let cfg_unix_block () : cfg_gate =
    { source = "rmcp-client/src/oauth/enterprise_generation.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_windows_block () : cfg_gate =
    { source = "rmcp-client/src/oauth/enterprise_generation.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let all = [
    cfg_unix_block (); cfg_windows_block ();
  ]
end

module RmcpClientSrcOauthRefreshLock = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth/refresh_lock.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthStoreLock = struct
  let cfg_tests () : cfg_gate =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module RmcpClientSrcOauthTestsCredentialStoreTests = struct
  let cfg_credential_store_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/oauth/tests/credential_store_tests.rs" }
  let all = [
    cfg_credential_store_tests_inner ();
  ]
end

module RmcpClientSrcOauthTestsStoreLockTests = struct
  let cfg_store_lock_tests_inner () : cfg_gate =
    { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/src/oauth/tests/store_lock_tests.rs" }
  let all = [
    cfg_store_lock_tests_inner ();
  ]
end

module RmcpClientTestsForeignStdioCwd = struct
  let cfg_cwd () : cfg_gate =
    { source = "rmcp-client/tests/foreign_stdio_cwd.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let cwd = r\"C:\\Users\\openai\\share\";" }
  let cfg_cwd_2 () : cfg_gate =
    { source = "rmcp-client/tests/foreign_stdio_cwd.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let cwd = \"/home/openai/share\";" }
  let cfg_expected_cwd () : cfg_gate =
    { source = "rmcp-client/tests/foreign_stdio_cwd.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let expected_cwd: PathUri = \"file:///C:/Users/openai/share\"" }
  let cfg_expected_cwd_2 () : cfg_gate =
    { source = "rmcp-client/tests/foreign_stdio_cwd.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let expected_cwd: PathUri = \"file:///home/openai/share\"" }
  let all = [
    cfg_cwd (); cfg_cwd_2 (); cfg_expected_cwd (); cfg_expected_cwd_2 ();
  ]
end

module RmcpClientTestsMcp2026Stdio = struct
  let cfg_server () : cfg_gate =
    { source = "rmcp-client/tests/mcp_2026_stdio.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let server = if use_executor {" }
  let cfg_if_use_executor () : cfg_gate =
    { source = "rmcp-client/tests/mcp_2026_stdio.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if !use_executor {" }
  let all = [
    cfg_server (); cfg_if_use_executor ();
  ]
end

module RmcpClientTestsMcp2026StdioDiscovery = struct
  let cfg_requests_ca_bundle () : cfg_gate =
    { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let requests_ca_bundle = match source_dir.components().next() {" }
  let cfg_requests_ca_bundle_2 () : cfg_gate =
    { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let requests_ca_bundle = \"certs/custom-ca.pem\";" }
  let all = [
    cfg_requests_ca_bundle (); cfg_requests_ca_bundle_2 ();
  ]
end

module RmcpClientTestsProcessGroupCleanup = struct
  let cfg_process_group_cleanup_inner () : cfg_gate =
    { source = "rmcp-client/tests/process_group_cleanup.rs";
      header = "#![cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/tests/process_group_cleanup.rs" }
  let all = [
    cfg_process_group_cleanup_inner ();
  ]
end

module RmcpClientTestsStdioDescriptorBoundary = struct
  let cfg_stdio_descriptor_boundary_inner () : cfg_gate =
    { source = "rmcp-client/tests/stdio_descriptor_boundary.rs";
      header = "#![cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/tests/stdio_descriptor_boundary.rs" }
  let all = [
    cfg_stdio_descriptor_boundary_inner ();
  ]
end

module RmcpClientTestsStdioMessageLimits = struct
  let cfg_as_raw_handle () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::windows::io::AsRawHandle;" }
  let cfg_from_raw_handle () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::windows::io::FromRawHandle;" }
  let cfg_owned_handle () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::windows::io::OwnedHandle;" }
  let cfg_extern_system () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "item";
      owner = "unsafe extern \"system\" {" }
  let cfg_open_process_for_wait () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn open_process_for_wait(process_id: u32) -> std::io::Result<OwnedHandle> {" }
  let cfg_wait_for_process_exit () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn wait_for_process_exit(process: &OwnedHandle) -> std::io::Result<()> {" }
  let cfg_local_stdio_initializes_without_a_console_directly_and_through_cmd () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn local_stdio_initializes_without_a_console_directly_and_through_cmd() -> anyhow::Result<()>" }
  let cfg_local_stdio_shutdown_terminates_descendants_after_server_exit () : cfg_gate =
    { source = "rmcp-client/tests/stdio_message_limits.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn local_stdio_shutdown_terminates_descendants_after_server_exit() -> anyhow::Result<()> {" }
  let all = [
    cfg_as_raw_handle (); cfg_from_raw_handle (); cfg_owned_handle ();
    cfg_extern_system (); cfg_open_process_for_wait ();
    cfg_wait_for_process_exit ();
    cfg_local_stdio_initializes_without_a_console_directly_and_through_cmd ();
    cfg_local_stdio_shutdown_terminates_descendants_after_server_exit ();
  ]
end

module RmcpClientTestsStdioStderrCleanup = struct
  let cfg_stdio_stderr_cleanup_inner () : cfg_gate =
    { source = "rmcp-client/tests/stdio_stderr_cleanup.rs";
      header = "#![cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "rmcp-client/tests/stdio_stderr_cleanup.rs" }
  let all = [
    cfg_stdio_stderr_cleanup_inner ();
  ]
end

let all_gates =
  RmcpClientSrcAuthStatus.all @ RmcpClientSrcElicitationClientService.all @ RmcpClientSrcEmaAuth.all @ RmcpClientSrcEmaAuthPolicy.all @ RmcpClientSrcEmaExchange.all @ RmcpClientSrcEmaHttpClient.all @ RmcpClientSrcEmaIdentity.all @ RmcpClientSrcEnterpriseOauthLogin.all @ RmcpClientSrcExecutorProcessTransport.all @ RmcpClientSrcHttpClientAdapter.all @ RmcpClientSrcHttpClientRedirect.all @ RmcpClientSrcHttpHeaders.all @ RmcpClientSrcHttpHeadersTests.all @ RmcpClientSrcLocalStdioTransport.all @ RmcpClientSrcOauth.all @ RmcpClientSrcOauthCallback.all @ RmcpClientSrcOauthCallbackInput.all @ RmcpClientSrcOauthClientRegistration.all @ RmcpClientSrcOauthDiscovery.all @ RmcpClientSrcOauthDiscoveryTests.all @ RmcpClientSrcOauthHttpClient.all @ RmcpClientSrcOrderedByteTransport.all @ RmcpClientSrcParentSocket.all @ RmcpClientSrcParentSocketTests.all @ RmcpClientSrcParentSocketWindows.all @ RmcpClientSrcPerformOauthLogin.all @ RmcpClientSrcProgramResolver.all @ RmcpClientSrcProtocolMode.all @ RmcpClientSrcRecoveryHandshakeCleanup.all @ RmcpClientSrcRecoveryHandshakeCleanupTests.all @ RmcpClientSrcRequestHook.all @ RmcpClientSrcRequestHookTests.all @ RmcpClientSrcRmcpClient.all @ RmcpClientSrcServiceError.all @ RmcpClientSrcStdioServerLauncher.all @ RmcpClientSrcStreamableHttpRetry.all @ RmcpClientSrcToolTask.all @ RmcpClientSrcTraceContext.all @ RmcpClientSrcUserVerification.all @ RmcpClientSrcUtils.all @ RmcpClientSrcWwwAuthenticate.all @ RmcpClientSrcBinTestStdioServer.all @ RmcpClientSrcLocalStdioIoMod.all @ RmcpClientSrcLocalStdioIoWindows.all @ RmcpClientSrcLocalStdioIoWindowsTests.all @ RmcpClientSrcOauthEmaIdentity.all @ RmcpClientSrcOauthEnterpriseGeneration.all @ RmcpClientSrcOauthRefreshLock.all @ RmcpClientSrcOauthStoreLock.all @ RmcpClientSrcOauthTestsCredentialStoreTests.all @ RmcpClientSrcOauthTestsStoreLockTests.all @ RmcpClientTestsForeignStdioCwd.all @ RmcpClientTestsMcp2026Stdio.all @ RmcpClientTestsMcp2026StdioDiscovery.all @ RmcpClientTestsProcessGroupCleanup.all @ RmcpClientTestsStdioDescriptorBoundary.all @ RmcpClientTestsStdioMessageLimits.all @ RmcpClientTestsStdioStderrCleanup.all
let total_predicates = total_predicates_of all_gates
