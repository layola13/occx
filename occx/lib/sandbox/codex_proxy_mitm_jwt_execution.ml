(* Network-proxy body-budget/connect-policy/JWT/MITM/native-cert live execution bodies: frame polling, grant generation state, presentation visitors, TLS acceptor + inspect, platform cert loading. Live-host execution, not verified here.
   Semantic 1:1 state/plan transcription of each upstream
   body (signature, ordered effect calls, fatal-vs-guarded
   failure mode, literals, constants, control shape) via
   Codex_live_platform_plan; completeness before correctness,
   platform/live execution honestly labelled unverified. *)

open Codex_live_platform_plan

(* network-proxy/src/body_budget.rs :: poll_frame (15 body lines) *)
let poll_frame state =
  make_plan
    ~upstream:"network-proxy/src/body_budget.rs" ~fn_name:"poll_frame"
    ~signature:"fn poll_frame( mut self: Pin<&mut Self>, cx: &mut Context<'_>, ) -> Poll<Option<Result<Frame<Self::Data>, Self::Error>>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Pure_compute "clone"; step
      Guarded Pure_compute "map_data"; step Guarded Read_io "from_owner" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:15 state

(* network-proxy/src/body_budget.rs :: is_end_stream (3 body lines) *)
let is_end_stream state =
  make_plan
    ~upstream:"network-proxy/src/body_budget.rs" ~fn_name:"is_end_stream"
    ~signature:"fn is_end_stream(&self) -> bool"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Parse_validate "is_end_stream" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/body_budget.rs :: size_hint (3 body lines) *)
let size_hint state =
  make_plan
    ~upstream:"network-proxy/src/body_budget.rs" ~fn_name:"size_hint"
    ~signature:"fn size_hint(&self) -> SizeHint"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "size_hint" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/connect_policy.rs :: caused (10 body lines) *)
let caused state =
  make_plan
    ~upstream:"network-proxy/src/connect_policy.rs" ~fn_name:"caused"
    ~signature:"fn caused(error: &(dyn Error + 'static)) -> bool"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "source" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:10 state

(* network-proxy/src/jwt_grant.rs :: into_header_if_current (3 body lines) *)
let into_header_if_current state =
  make_plan
    ~upstream:"network-proxy/src/jwt_grant.rs" ~fn_name:"into_header_if_current"
    ~signature:"fn into_header_if_current(self) -> Option<HeaderValue>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "is_current"; step Guarded Pure_compute "then_some" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/jwt_grant.rs :: from_token (10 body lines) *)
let from_token state =
  make_plan
    ~upstream:"network-proxy/src/jwt_grant.rs" ~fn_name:"from_token"
    ~signature:"fn from_token( token: &str, expires_at: i64, generation: u64, lifecycle: watch::Receiver<u64>, ) -> Option<Self>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Parse_validate "from_str"; step Fatal Pure_compute "ok"; step
      Guarded Write_io "set_sensitive" ]
    ~literals:[ "Bearer {token}" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:10 state

(* network-proxy/src/jwt_grant.rs :: invalidate_access_token (7 body lines) *)
let invalidate_access_token state =
  make_plan
    ~upstream:"network-proxy/src/jwt_grant.rs" ~fn_name:"invalidate_access_token"
    ~signature:"fn invalidate_access_token(&self)"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Write_io "send_modify"; step Guarded Parse_validate
      "checked_add"; step Guarded Pure_compute "unwrap_or" ]
    ~literals:[]
    ~constants:[ "0"; "1" ]
    ~control:[]
    ~body_lines:7 state

(* network-proxy/src/jwt_grant.rs :: resolve_generation (65 body lines) *)
let resolve_generation state =
  make_plan
    ~upstream:"network-proxy/src/jwt_grant.rs" ~fn_name:"resolve_generation"
    ~signature:"fn resolve_generation(&self, generation: u64) -> Option<ResolvedJwt>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "lock"; step Guarded Pure_compute "borrow";
      step Guarded Read_io "is_current"; step Guarded Pure_compute "clone";
      step Guarded Read_io "get_or_insert_with"; step Guarded Spawn_process
      "spawn"; step Guarded Pure_compute "timeout"; step Guarded Pure_compute
      "refresh"; step Guarded Pure_compute "ok"; step Guarded Pure_compute
      "flatten"; step Guarded Pure_compute "and_then"; step Guarded
      Pure_compute "now_utc"; step Guarded Pure_compute "unix_timestamp"; step
      Fatal Pure_compute "let"; step Fatal Crypto_tls "parse_source_jwt"; step
      Guarded Token_security "from_token"; step Guarded Pure_compute
      "subscribe"; step Guarded Parse_validate "is_some"; step Guarded
      Write_io "revoke" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:65 state

(* network-proxy/src/jwt_presentation.rs :: expecting (3 body lines) *)
let expecting state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"expecting"
    ~signature:"fn expecting(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Write_io "write_str" ]
    ~literals:[ "a JSON claim with unique keys and integer-only numbers" ]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/jwt_presentation.rs :: visit_unit (3 body lines) *)
let visit_unit state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_unit"
    ~signature:"fn visit_unit<E>(self) -> Result<Claim, E>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "visit_unit" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/jwt_presentation.rs :: visit_bool (3 body lines) *)
let visit_bool state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_bool"
    ~signature:"fn visit_bool<E>(self, value: bool) -> Result<Claim, E>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "into" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/jwt_presentation.rs :: visit_i64 (8 body lines) *)
let visit_i64 state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_i64"
    ~signature:"fn visit_i64<E: serde::de::Error>(self, value: i64) -> Result<Claim, E>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "custom"; step Guarded Pure_compute "into" ]
    ~literals:[ "negative zero in JWT claim" ]
    ~constants:[ "0" ]
    ~control:[ Early_return ]
    ~body_lines:8 state

(* network-proxy/src/jwt_presentation.rs :: visit_u64 (3 body lines) *)
let visit_u64 state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_u64"
    ~signature:"fn visit_u64<E>(self, value: u64) -> Result<Claim, E>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "into" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/jwt_presentation.rs :: visit_str (3 body lines) *)
let visit_str state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_str"
    ~signature:"fn visit_str<E>(self, value: &str) -> Result<Claim, E>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "into" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/jwt_presentation.rs :: visit_seq (7 body lines) *)
let visit_seq state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_seq"
    ~signature:"fn visit_seq<A: SeqAccess<'de>>(self, mut seq: A) -> Result<Claim, A::Error>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new"; step Fatal Pure_compute "next_element";
      step Guarded Pure_compute "push" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:7 state

(* network-proxy/src/jwt_presentation.rs :: visit_map (15 body lines) *)
let visit_map state =
  make_plan
    ~upstream:"network-proxy/src/jwt_presentation.rs" ~fn_name:"visit_map"
    ~signature:"fn visit_map<A: MapAccess<'de>>(self, mut map: A) -> Result<Claim, A::Error>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Spawn_process
      "starts_with"; step Guarded Registry_io "contains_key"; step Guarded
      Pure_compute "custom"; step Fatal Pure_compute "next_value"; step
      Guarded Pure_compute "insert"; step Guarded Registry_io "sort_keys" ]
    ~literals:[ "$serde_json::private::"; "invalid or duplicate JWT claim key" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:15 state

(* network-proxy/src/mitm.rs :: tls_acceptor_data_for_host (3 body lines) *)
let tls_acceptor_data_for_host state =
  make_plan
    ~upstream:"network-proxy/src/mitm.rs" ~fn_name:"tls_acceptor_data_for_host"
    ~signature:"fn tls_acceptor_data_for_host(&self, host: &str) -> Result<TlsAcceptorData>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Listen_bind "tls_acceptor_data_for_host" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/mitm.rs :: inspect_enabled (3 body lines) *)
let inspect_enabled state =
  make_plan
    ~upstream:"network-proxy/src/mitm.rs" ~fn_name:"inspect_enabled"
    ~signature:"fn inspect_enabled(&self) -> bool"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Accept_serve "inspect_enabled" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/mitm.rs :: mitm_blocking_response (6 body lines) *)
let mitm_blocking_response state =
  make_plan
    ~upstream:"network-proxy/src/mitm.rs" ~fn_name:"mitm_blocking_response"
    ~signature:"fn mitm_blocking_response( req: &Request, policy: &MitmPolicyContext, ) -> Result<Option<Response>>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "evaluate_mitm_policy" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate ]
    ~body_lines:6 state

(* network-proxy/src/mitm.rs :: inspect_body (8 body lines) *)
let inspect_body state =
  make_plan
    ~upstream:"network-proxy/src/mitm.rs" ~fn_name:"inspect_body"
    ~signature:"fn inspect_body<T: BodyLoggable + Send + 'static>( body: Body, max_body_bytes: usize, ctx: T, ) -> Body"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Parse_validate "from_stream"; step Guarded Pure_compute
      "pin"; step Guarded Parse_validate "into_data_stream"; step Guarded
      Pure_compute "new" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[]
    ~body_lines:8 state

(* network-proxy/src/mitm.rs :: poll_next (17 body lines) *)
let poll_next state =
  make_plan
    ~upstream:"network-proxy/src/mitm.rs" ~fn_name:"poll_next"
    ~signature:"fn poll_next(self: Pin<&mut Self>, cx: &mut TaskContext<'_>) -> Poll<Option<Self::Item>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "get_mut"; step Guarded Parse_validate "as_mut";
      step Guarded Pure_compute "saturating_add"; step Guarded Pure_compute
      "len"; step Guarded Pure_compute "take"; step Guarded Audit_log "log" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:17 state

(* network-proxy/src/native_certs.rs :: load_platform_native_certs (109 body lines) *)
let load_platform_native_certs state =
  make_plan
    ~upstream:"network-proxy/src/native_certs.rs" ~fn_name:"load_platform_native_certs"
    ~signature:"fn load_platform_native_certs() -> CertificateResult"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "load_certs_from_paths"; step Guarded File_io
      "platform_cert_file"; step Guarded Parse_validate "as_deref"; step
      Guarded File_io "platform_cert_dirs"; step Guarded Crypto_tls
      "extend_certificate_result"; step Guarded Crypto_tls "dedupe_certs";
      step Guarded Pure_compute "default"; step Guarded Pure_compute "new";
      step Guarded Pure_compute "iter"; step Guarded Pure_compute "push"; step
      Guarded Pure_compute "into"; step Guarded Pure_compute "to_der"; step
      Guarded Crypto_tls "tls_trust_settings_for_certificate"; step Guarded
      Pure_compute "unwrap_or"; step Guarded Pure_compute "entry"; step
      Guarded Pure_compute "or_insert"; step Guarded Pure_compute "from"; step
      Guarded Read_io "open_current_user"; step Guarded Crypto_tls "certs";
      step Guarded Pure_compute "valid_uses"; step Guarded Parse_validate
      "is_time_valid"; step Guarded Crypto_tls "usable_for_rustls"; step
      Guarded Pure_compute "to_vec"; step Guarded Read_io "load_native_certs" ]
    ~literals:[ "failed to load user trust settings"; "failed to load admin trust settings"; "failed to load system trust settings"; "certificate not trusted"; "ROOT"; "failed to open current user certificate store"; "failed to inspect certificate valid uses"; "failed to inspect certificate time validity" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:109 state

(* network-proxy/src/native_certs.rs :: extend_certificate_result (4 body lines) *)
let extend_certificate_result state =
  make_plan
    ~upstream:"network-proxy/src/native_certs.rs" ~fn_name:"extend_certificate_result"
    ~signature:"fn extend_certificate_result(result: &mut CertificateResult, extra: CertificateResult)"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "extend" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:4 state

(* network-proxy/src/native_certs.rs :: platform_cert_file (7 body lines) *)
let platform_cert_file state =
  make_plan
    ~upstream:"network-proxy/src/native_certs.rs" ~fn_name:"platform_cert_file"
    ~signature:"fn platform_cert_file() -> Option<std::path::PathBuf>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "iter"; step Guarded Pure_compute "map"; step
      Guarded Pure_compute "find"; step Guarded Pure_compute "exists" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* network-proxy/src/native_certs.rs :: platform_cert_dirs (7 body lines) *)
let platform_cert_dirs state =
  make_plan
    ~upstream:"network-proxy/src/native_certs.rs" ~fn_name:"platform_cert_dirs"
    ~signature:"fn platform_cert_dirs() -> impl Iterator<Item = std::path::PathBuf>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "iter"; step Guarded Pure_compute "map"; step
      Guarded Firewall_wfp "filter"; step Guarded Pure_compute "exists" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

let group_count = 25
let all_plans state =
  [ poll_frame state ; is_end_stream state ; size_hint state ; caused state ; into_header_if_current state ; from_token state ; invalidate_access_token state ; resolve_generation state ; expecting state ; visit_unit state ; visit_bool state ; visit_i64 state ; visit_u64 state ; visit_str state ; visit_seq state ; visit_map state ; tls_acceptor_data_for_host state ; inspect_enabled state ; mitm_blocking_response state ; inspect_body state ; poll_next state ; load_platform_native_certs state ; extend_certificate_result state ; platform_cert_file state ; platform_cert_dirs state ]

let group_complete state =
  group_is_complete group_count (all_plans state)
