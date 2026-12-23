(* Transport wiring point for OCCX-012/013/014.
   Upstream: codex-client HttpTransport + codex-api endpoint
   session; login HTTP via login/src/auth/default_client.rs.
   Reuse plan: ococ sqrequest/ (pure OCaml TLS/HTTP/WS companion
   binary, ALIGNMENT 8-9) driven as a subprocess, as ococ does
   today; ococ lib/responses_ws.ml is the WS mechanism reference.
   First pass: interface + explicit STUBs only, no dune
   dependency on the ococ main library. Every stub names its
   upstream file and the remaining work. *)

type http_request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
}

type http_response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

module type TRANSPORT = sig
  val send : http_request -> (http_response, string) result
  val send_streaming :
    http_request -> (string -> unit) -> (int * (string * string) list, string) result
end

let stub_error what upstream =
  Error
    (Printf.sprintf "STUB: %s not implemented yet (upstream: %s)" what
       upstream)

(* STUB: sqrequest subprocess transport.
   TODO(occx): spawn sqrequest next to the codex binary, frame
   request/response, map proxy env + TLS shape; verify ChatGPT
   backend accepts the transport (plan OCCX-014). *)
module Stub_transport : TRANSPORT = struct
  let send _req =
    stub_error "HTTP transport via sqrequest" "codex-client/src/lib.rs"

  let send_streaming _req _on_chunk =
    stub_error "streaming HTTP transport via sqrequest"
      "codex-api/src/endpoint/responses.rs"
end

(* STUB: browser OAuth callback server (bind 127.0.0.1:1455,
   fallback 1457, /auth/callback, /cancel, success page).
   Authorize URL + PKCE + callback validation are real in
   codex_auth.ml. Upstream: login/src/server.rs,
   login/src/success_page.rs. TODO(occx): tiny_http equivalent
   over Unix sockets, open browser, exchange code, persist. *)
let run_login_server_stub ~issuer:_ ~client_id:_ =
  stub_error "browser login server" "login/src/server.rs"

(* STUB: device code polling loop (15 min, interval from
   usercode response). Payloads/prompt are real in codex_auth.ml.
   Upstream: login/src/device_code_auth.rs. *)
let run_device_code_login_stub ~issuer:_ ~client_id:_ =
  stub_error "device code login polling" "login/src/device_code_auth.rs"

(* STUB: token exchange / refresh / revoke HTTP calls.
   Bodies and endpoints are real in codex_auth.ml.
   Upstream: login/src/server.rs exchange_code_for_tokens,
   login/src/auth/manager.rs request_chatgpt_token_refresh,
   login/src/auth/revoke.rs. *)
let exchange_code_stub ~issuer:_ ~client_id:_ ~redirect_uri:_ ~pkce:_ ~code:_
    =
  stub_error "authorization code exchange" "login/src/server.rs"

let refresh_tokens_stub ~endpoint:_ ~client_id:_ ~refresh_token:_ =
  stub_error "token refresh" "login/src/auth/manager.rs"

let revoke_tokens_stub ~endpoint:_ ~refresh_token:_ =
  stub_error "token revocation" "login/src/auth/revoke.rs"

(* STUB: Responses streaming POST + SSE consumption over the
   transport. Request body/headers and SSE state machine are
   real in codex_responses.ml / codex_sse.ml.
   Upstream: codex-api/src/endpoint/responses.rs,
   codex-api/src/sse/responses.rs spawn_response_stream.
   TODO(occx): 401 -> refresh -> retry once (manager.rs
   UnauthorizedRecovery), rate-limit header snapshots
   (codex-api/src/rate_limits.rs), models etag hints
   (codex-api/src/responses_headers.rs). *)
let stream_responses_stub ~base_url:_ ~headers:_ ~request:_ =
  stub_error "Responses streaming request"
    "codex-api/src/endpoint/responses.rs"

(* STUB: models catalog remote refresh (GET models?client_version=,
   etag revalidation, models_cache.json store).
   Strategy/cache logic is real in codex_models.ml.
   Upstream: codex-api/src/endpoint/models.rs,
   models-manager/src/manager.rs, model-provider/src/
   models_endpoint.rs. *)
let refresh_models_stub ~base_url:_ ~client_version:_ ~strategy:_ =
  stub_error "models catalog refresh" "codex-api/src/endpoint/models.rs"

(* STUB: Responses-over-WebSocket (response.create frames,
   beta headers). Frame body builder is real in
   codex_responses.ml (ws_request_to_json).
   Upstream: codex-api/src/endpoint/responses_websocket.rs;
   ococ reuse candidate lib/responses_ws.ml. *)
let responses_websocket_stub ~base_url:_ ~headers:_ ~request:_ =
  stub_error "Responses websocket transport"
    "codex-api/src/endpoint/responses_websocket.rs"
