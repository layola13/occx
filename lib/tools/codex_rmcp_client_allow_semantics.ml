(* Completeness deepening round 25 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg layers are closed, so
   this round opens the next sibling-attribute layer
   -- every #[allow(...)] / #![allow(...)] lint
   suppression, the surface each owning-crate fn,
   item, module, import, statement, block, expression,
   variant, field and file declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 81 allow
   attributes (70 outer + 11 inner, 44 source files;
   lints clippy::too_many_arguments 35, deprecated
   15, clippy::expect_used 9, clippy::unwrap_used 8,
   dead_code 7, clippy::large_enum_variant 2, five
   singletons; owners fn 41, inner 11, statement 14,
   block 4, item 3, module 2, use 2, expression 2,
   variant 1, field 1; every attribute single-line at
   line start after indent, one with a trailing
   comment, one carrying a reason; 76 headers absent
   verbatim from prior body text, 5 already present
   in production bodies and re-bodied here so the
   layer denominator closes; 4 duplicate (source,
   header, owner) triples bodied as separate
   bindings).  This module bodies the rmcp-client share
   (19 occurrences, 8 files,
   1 inner; owners fn 15, use 2, field 1, inner 1;
   lints clippy::too_many_arguments 13, deprecated 3, dead_code 2, clippy::result_large_err 1)
   semantic 1:1: each suppression is a real binding
   returning its source, header verbatim (whitespace
   collapsed), ordered suppressed lints, optional
   reason, owner kind and owner declaration line
   verbatim (whitespace collapsed; inner attributes
   own their file).  [suppresses] is the lint-level
   decision rustc/clippy makes at that scope; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   allow-attribute surface; registered only, no
   replacement.  expect/error/from/source/
   instrument/cfg_attr attributes and private [use]
   imports are later layers, not claimed. *)


type allow_attr = {
  source : string; header : string; lints : string list;
  reason : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 19
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_lint lint attr = List.mem lint attr.lints
let count_lint lint attrs =
  List.length (List.filter (has_lint lint) attrs)
let total_lints_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.lints) 0 attrs
let is_inner attr =
  String.length attr.header >= 2
  && String.sub attr.header 0 2 = "#!"
let scope attr = if is_inner attr then "file" else attr.owner_kind
let suppresses ~lint attr = has_lint lint attr
let is_clippy_lint lint =
  String.length lint > 8 && String.sub lint 0 8 = "clippy::"
let clippy_lints attr = List.filter is_clippy_lint attr.lints
let has_reason attr = attr.reason <> None


module RmcpClientSrcAuthStatus = struct
  let allow_determine_streamable_http_auth_status () : allow_attr =
    { source = "rmcp-client/src/auth_status.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn determine_streamable_http_auth_status(" }
  let all = [
    allow_determine_streamable_http_auth_status ();
  ]
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let allow_env_var () : allow_attr =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "field";
      owner = "env_var: Option<String>," }
  let all = [
    allow_env_var ();
  ]
end

module RmcpClientSrcLoggingClientHandler = struct
  let allow_use_logginglevel () : allow_attr =
    { source = "rmcp-client/src/logging_client_handler.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "use";
      owner = "use rmcp::model::LoggingLevel;" }
  let allow_use_loggingmessagenotificationparam () : allow_attr =
    { source = "rmcp-client/src/logging_client_handler.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "use";
      owner = "use rmcp::model::LoggingMessageNotificationParam;" }
  let allow_on_logging_message () : allow_attr =
    { source = "rmcp-client/src/logging_client_handler.rs";
      header = "#[allow(deprecated)]";
      lints = ["deprecated"]; reason = None;
      owner_kind = "fn";
      owner = "async fn on_logging_message(" }
  let all = [
    allow_use_logginglevel ();
    allow_use_loggingmessagenotificationparam ();
    allow_on_logging_message ();
  ]
end

module RmcpClientSrcOauthCallbackInput = struct
  let allow_perform_oauth_login_with_callback_input () : allow_attr =
    { source = "rmcp-client/src/oauth_callback_input.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn perform_oauth_login_with_callback_input<F>(" }
  let all = [
    allow_perform_oauth_login_with_callback_input ();
  ]
end

module RmcpClientSrcPerformOauthLogin = struct
  let allow_perform_oauth_login () : allow_attr =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn perform_oauth_login(" }
  let allow_perform_oauth_login_silent () : allow_attr =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn perform_oauth_login_silent(" }
  let allow_perform_oauth_login_with_browser_output () : allow_attr =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "async fn perform_oauth_login_with_browser_output(" }
  let allow_perform_oauth_login_return_url () : allow_attr =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn perform_oauth_login_return_url(" }
  let allow_new () : allow_attr =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn new(" }
  let allow_start_authorization () : allow_attr =
    { source = "rmcp-client/src/perform_oauth_login.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "async fn start_authorization(" }
  let all = [
    allow_perform_oauth_login ();
    allow_perform_oauth_login_silent ();
    allow_perform_oauth_login_with_browser_output ();
    allow_perform_oauth_login_return_url ();
    allow_new ();
    allow_start_authorization ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let allow_new_stdio_client_with_protocol_mode () : allow_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn new_stdio_client_with_protocol_mode(" }
  let allow_new_streamable_http_client () : allow_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn new_streamable_http_client(" }
  let allow_new_streamable_http_client_with_protocol_mode () : allow_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn new_streamable_http_client_with_protocol_mode(" }
  let allow_new_streamable_http_client_with_protocol_mode_and_redirect_mode () : allow_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn new_streamable_http_client_with_protocol_mode_and_redirect_mode(" }
  let allow_create_oauth_transport_and_runtime () : allow_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "async fn create_oauth_transport_and_runtime(" }
  let all = [
    allow_new_stdio_client_with_protocol_mode ();
    allow_new_streamable_http_client ();
    allow_new_streamable_http_client_with_protocol_mode ();
    allow_new_streamable_http_client_with_protocol_mode_and_redirect_mode ();
    allow_create_oauth_transport_and_runtime ();
  ]
end

module RmcpClientSrcSessionExpiryTransport = struct
  let allow_serve_http_transport () : allow_attr =
    { source = "rmcp-client/src/session_expiry_transport.rs";
      header = "#[allow(clippy::result_large_err, reason = \"rmcp owns this error type\")]";
      lints = ["clippy::result_large_err"]; reason = Some "rmcp owns this error type";
      owner_kind = "fn";
      owner = "pub(super) async fn serve_http_transport<T>(" }
  let all = [
    allow_serve_http_transport ();
  ]
end

module RmcpClientTestsStreamableHttpTestSupport = struct
  let allow_streamable_http_test_support_inner () : allow_attr =
    { source = "rmcp-client/tests/streamable_http_test_support.rs";
      header = "#![allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "inner";
      owner = "rmcp-client/tests/streamable_http_test_support.rs" }
  let all = [
    allow_streamable_http_test_support_inner ();
  ]
end

let all_attrs =
  RmcpClientSrcAuthStatus.all @ RmcpClientSrcBinTestStreamableHttpServer.all @ RmcpClientSrcLoggingClientHandler.all @ RmcpClientSrcOauthCallbackInput.all @ RmcpClientSrcPerformOauthLogin.all @ RmcpClientSrcRmcpClient.all @ RmcpClientSrcSessionExpiryTransport.all @ RmcpClientTestsStreamableHttpTestSupport.all
let total_lints = total_lints_of all_attrs
