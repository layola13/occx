(* Completeness deepening round 27 (2026-12-25, tools line):
   named/fn/non-fn/impl/module-declaration/re-export/derive/serde/cfg/allow/expect
   layers are closed, so this round opens the next two
   sibling-attribute layers -- every thiserror
   #[error]/#[from]/#[source] and every tracing
   #[instrument]. Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal masked)
   finds 97 thiserror attributes (#[error] 77, #[from] 12,
   #[source] 8; 16 source files; 12 transparent, 5 with extra
   format args; owners variant 73, field 20, struct 4) and 58
   instrument attributes (#[instrument] 36,
   #[tracing::instrument] 22; 24 source files; all fn owners,
   all skip_all). This round bodies both layers semantic 1:1
   (155 total). This module bodies the rmcp-client share (39
   occurrences, 7 files; error 29, from 5, source 5; 6
   transparent, 4 with extra format args; owners variant 28,
   field 10, struct 1) semantic 1:1: each attribute is a real
   binding returning its source, header verbatim (whitespace
   collapsed), kind, Display template (unescaped) or
   transparent delegation, extra format arguments verbatim,
   owner kind and owner declaration line verbatim (whitespace
   collapsed). [render] is the Display impl thiserror
   derives, [generates_from]/[exposes_source] the
   From/Error::source surface; host effects stay with the
   caller via [run]'s check callback. ococ overlap: ococ
   formats errors ad hoc with no thiserror surface;
   registered only, no replacement. cfg_attr attributes and
   private [use] imports are later layers, not claimed. *)

type thiserror_attr = {
  source : string; header : string; kind : string;
  display : string option; transparent : bool;
  fmt_args : string list; owner_kind : string; owner : string; }
let bodied_occurrences = 39
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.kind = kind) attrs)
let count_owner_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let is_transparent attr = attr.transparent
let count_transparent attrs =
  List.length (List.filter is_transparent attrs)
(* #[from] generates the From impl and implies the field
   is the error source; #[source] only exposes it via
   Error::source.  A field merely named [source] is also
   treated as the source by thiserror, but that is not an
   attribute occurrence and is not counted here. *)
let generates_from attr = attr.kind = "from"
let exposes_source attr = attr.kind = "from" || attr.kind = "source"
let count_exposes_source attrs =
  List.length (List.filter exposes_source attrs)
let has_display attr = attr.display <> None
(* Placeholders thiserror passes to write!: {field},
   {0}, {field:?}, {field:.0?} and bare {} fed by the
   extra format arguments in order. *)
let placeholders attr =
  match attr.display with
  | None -> []
  | Some tpl ->
      let n = String.length tpl in
      let rec go i acc =
        if i >= n then List.rev acc
        else if tpl.[i] = '{' && i + 1 < n && tpl.[i + 1] = '{'
        then go (i + 2) acc
        else if tpl.[i] = '{' then
          match String.index_from_opt tpl i '}' with
          | Some j -> go (j + 1) (String.sub tpl (i + 1) (j - i - 1) :: acc)
          | None -> List.rev acc
        else go (i + 1) acc
      in
      go 0 []
let placeholder_key ph =
  match String.index_opt ph ':' with
  | Some i -> String.sub ph 0 i
  | None -> ph
(* Render the Display impl: named/indexed placeholders
   resolve through [values], bare {} through [positional]
   (the evaluated fmt_args); transparent delegates to the
   inner error's Display. *)
let render ~values ~positional ~inner attr =
  if attr.transparent then inner
  else
    match attr.display with
    | None -> inner
    | Some tpl ->
        let buf = Buffer.create (String.length tpl + 16) in
        let n = String.length tpl in
        let pos = ref positional in
        let rec go i =
          if i < n then
            if tpl.[i] = '{' && i + 1 < n && tpl.[i + 1] = '{' then begin
              Buffer.add_char buf '{'; go (i + 2)
            end
            else if tpl.[i] = '}' && i + 1 < n && tpl.[i + 1] = '}' then begin
              Buffer.add_char buf '}'; go (i + 2)
            end
            else if tpl.[i] = '{' then begin
              match String.index_from_opt tpl i '}' with
              | Some j ->
                  let key =
                    placeholder_key (String.sub tpl (i + 1) (j - i - 1))
                  in
                  let v =
                    if key = "" then
                      match !pos with
                      | v :: rest -> pos := rest; v
                      | [] -> ""
                    else
                      match List.assoc_opt key values with
                      | Some v -> v
                      | None -> "{" ^ key ^ "}"
                  in
                  Buffer.add_string buf v; go (j + 1)
              | None -> Buffer.add_char buf tpl.[i]; go (i + 1)
            end
            else begin Buffer.add_char buf tpl.[i]; go (i + 1) end
        in
        go 0; Buffer.contents buf


module RmcpClientSrcEmaAuthPolicy = struct
  let error_invalid_grant () : thiserror_attr =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[error(\"invalid_grant\")]";
      kind = "error"; display = Some "invalid_grant";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "InvalidGrant { grant_source: EmaInvalidGrantSource }," }
  let error_insufficient_user_authentication () : thiserror_attr =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[error(\"insufficient_user_authentication\")]";
      kind = "error"; display = Some "insufficient_user_authentication";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "InsufficientUserAuthentication { grant_source: EmaInvalidGrantSource }," }
  let error_identity_client_rejected () : thiserror_attr =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[error(\"enterprise identity rejected the OAuth client\")]";
      kind = "error"; display = Some "enterprise identity rejected the OAuth client";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "IdentityClientRejected," }
  let error_reauthentication_required () : thiserror_attr =
    { source = "rmcp-client/src/ema_auth_policy.rs";
      header = "#[error(\"enterprise identity requires authentication\")]";
      kind = "error"; display = Some "enterprise identity requires authentication";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ReauthenticationRequired," }
  let all = [
    error_invalid_grant ();
    error_insufficient_user_authentication ();
    error_identity_client_rejected ();
    error_reauthentication_required ();
  ]
end

module RmcpClientSrcHttpClientAdapter = struct
  let error_auth () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "Auth(#[from] codex_api::AuthError)," }
  let from_auth () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "Auth(#[from] codex_api::AuthError)," }
  let error_session_expired404 () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(\"streamable HTTP session expired with 404 Not Found\")]";
      kind = "error"; display = Some "streamable HTTP session expired with 404 Not Found";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "SessionExpired404," }
  let error_http_request () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "HttpRequest(#[from] ExecServerError)," }
  let from_http_request () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "HttpRequest(#[from] ExecServerError)," }
  let error_handshake_http_request () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "HandshakeHttpRequest(ExecServerError)," }
  let error_request_hook () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(\"MCP request hook rejected the message: {0}\")]";
      kind = "error"; display = Some "MCP request hook rejected the message: {0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "RequestHook(String)," }
  let error_http_status () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(\"unexpected server response: HTTP {status}: {body}\")]";
      kind = "error"; display = Some "unexpected server response: HTTP {status}: {body}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "HttpStatus {" }
  let error_header () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(\"invalid HTTP header: {0}\")]";
      kind = "error"; display = Some "invalid HTTP header: {0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Header(String)," }
  let error_response_too_large () : thiserror_attr =
    { source = "rmcp-client/src/http_client_adapter.rs";
      header = "#[error(\"MCP response body exceeds {maximum_bytes} bytes\")]";
      kind = "error"; display = Some "MCP response body exceeds {maximum_bytes} bytes";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ResponseTooLarge { maximum_bytes: usize }," }
  let all = [
    error_auth ();
    from_auth ();
    error_session_expired404 ();
    error_http_request ();
    from_http_request ();
    error_handshake_http_request ();
    error_request_hook ();
    error_http_status ();
    error_header ();
    error_response_too_large ();
  ]
end

module RmcpClientSrcOauth = struct
  let error_store_lock () : thiserror_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "StoreLock(#[from] OAuthStoreLockFailure)," }
  let from_store_lock () : thiserror_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "StoreLock(#[from] OAuthStoreLockFailure)," }
  let error_backend () : thiserror_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[error(\"{0}\")]";
      kind = "error"; display = Some "{0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Backend(#[from] anyhow::Error)," }
  let from_backend () : thiserror_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "Backend(#[from] anyhow::Error)," }
  let all = [
    error_store_lock ();
    from_store_lock ();
    error_backend ();
    from_backend ();
  ]
end

module RmcpClientSrcOauthHttpClient = struct
  let error_unsupported_redirect_policy () : thiserror_attr =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[error(\"unsupported OAuth HTTP redirect policy\")]";
      kind = "error"; display = Some "unsupported OAuth HTTP redirect policy";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "UnsupportedRedirectPolicy," }
  let error_timed_out () : thiserror_attr =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[error(\"OAuth HTTP request timed out\")]";
      kind = "error"; display = Some "OAuth HTTP request timed out";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "TimedOut," }
  let error_too_many_redirects () : thiserror_attr =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[error(\"OAuth HTTP request exceeded {MAX_OAUTH_HTTP_REDIRECTS} redirects\")]";
      kind = "error"; display = Some "OAuth HTTP request exceeded {MAX_OAUTH_HTTP_REDIRECTS} redirects";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "TooManyRedirects," }
  let error_response_body_too_large () : thiserror_attr =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[error(\"OAuth HTTP response body exceeds {maximum_bytes} bytes\")]";
      kind = "error"; display = Some "OAuth HTTP response body exceeds {maximum_bytes} bytes";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ResponseBodyTooLarge { maximum_bytes: usize }," }
  let error_authorization_metadata_issuer_origin_mismatch () : thiserror_attr =
    { source = "rmcp-client/src/oauth_http_client.rs";
      header = "#[error(\"OAuth authorization server issuer does not match authorization metadata origin\")]";
      kind = "error"; display = Some "OAuth authorization server issuer does not match authorization metadata origin";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "AuthorizationMetadataIssuerOriginMismatch," }
  let all = [
    error_unsupported_redirect_policy ();
    error_timed_out ();
    error_too_many_redirects ();
    error_response_body_too_large ();
    error_authorization_metadata_issuer_origin_mismatch ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let error_validation () : thiserror_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "Validation(anyhow::Error)," }
  let error_service () : thiserror_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "Service(#[from] rmcp::service::ServiceError)," }
  let from_service () : thiserror_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "Service(#[from] rmcp::service::ServiceError)," }
  let error_task () : thiserror_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[error(\"MCP task request failed with code {0:?}\")]";
      kind = "error"; display = Some "MCP task request failed with code {0:?}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Task(crate::service_error::TaskError)," }
  let error_timeout () : thiserror_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[error(\"timed out awaiting {label} after {duration:.0?}\")]";
      kind = "error"; display = Some "timed out awaiting {label} after {duration:.0?}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Timeout { label: String, duration: Duration }," }
  let all = [
    error_validation ();
    error_service ();
    from_service ();
    error_task ();
    error_timeout ();
  ]
end

module RmcpClientSrcStreamableHttpRetry = struct
  let error_handshake_error () : thiserror_attr =
    { source = "rmcp-client/src/streamable_http_retry.rs";
      header = "#[error(\"handshaking with MCP server failed: {source}\")]";
      kind = "error"; display = Some "handshaking with MCP server failed: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "struct";
      owner = "pub(crate) struct HandshakeError {" }
  let source_source () : thiserror_attr =
    { source = "rmcp-client/src/streamable_http_retry.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "pub(super) source: ClientInitializeError," }
  let all = [
    error_handshake_error ();
    source_source ();
  ]
end

module RmcpClientSrcOauthStoreLock = struct
  let error_codex_home () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[error(\"failed to resolve CODEX_HOME for MCP OAuth {store} aggregate-store lock\")]";
      kind = "error"; display = Some "failed to resolve CODEX_HOME for MCP OAuth {store} aggregate-store lock";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "CodexHome {" }
  let source_source () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "source: io::Error," }
  let error_create_dir () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[error(\"failed to create MCP OAuth {store} aggregate-store lock directory {}\", path.display())]";
      kind = "error"; display = Some "failed to create MCP OAuth {store} aggregate-store lock directory {}";
      transparent = false; fmt_args = ["path.display()"];
      owner_kind = "variant";
      owner = "CreateDir {" }
  let source_source_2 () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "source: io::Error," }
  let error_open () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[error(\"failed to open MCP OAuth {store} aggregate-store lock {}\", path.display())]";
      kind = "error"; display = Some "failed to open MCP OAuth {store} aggregate-store lock {}";
      transparent = false; fmt_args = ["path.display()"];
      owner_kind = "variant";
      owner = "Open {" }
  let source_source_3 () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "source: io::Error," }
  let error_timeout () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[error( \"timed out after {acquire_timeout:?} waiting for MCP OAuth {store} aggregate-store lock {}\", path.display() )]";
      kind = "error"; display = Some "timed out after {acquire_timeout:?} waiting for MCP OAuth {store} aggregate-store lock {}";
      transparent = false; fmt_args = ["path.display()"];
      owner_kind = "variant";
      owner = "Timeout {" }
  let error_lock () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[error(\"failed to lock MCP OAuth {store} aggregate-store lock {}\", path.display())]";
      kind = "error"; display = Some "failed to lock MCP OAuth {store} aggregate-store lock {}";
      transparent = false; fmt_args = ["path.display()"];
      owner_kind = "variant";
      owner = "Lock {" }
  let source_source_4 () : thiserror_attr =
    { source = "rmcp-client/src/oauth/store_lock.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "source: io::Error," }
  let all = [
    error_codex_home ();
    source_source ();
    error_create_dir ();
    source_source_2 ();
    error_open ();
    source_source_3 ();
    error_timeout ();
    error_lock ();
    source_source_4 ();
  ]
end

let all_attrs =
  RmcpClientSrcEmaAuthPolicy.all @ RmcpClientSrcHttpClientAdapter.all @ RmcpClientSrcOauth.all @ RmcpClientSrcOauthHttpClient.all @ RmcpClientSrcRmcpClient.all @ RmcpClientSrcStreamableHttpRetry.all @ RmcpClientSrcOauthStoreLock.all
