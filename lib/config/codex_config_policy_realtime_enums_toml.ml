(* Typed policy / realtime enum TOML surface
   (config/src/browser_computer_use_requirements.rs
   AllowDenyRequirementToml, config/src/config_toml.rs
   CircuitBreakAction / ResponseProcessMode / RealtimeWsMode /
   RealtimeTransport, protocol/src/protocol.rs
   RealtimeConversationVersion re-exported as RealtimeWsVersion,
   config/src/mcp_ema.rs McpEmaTokenEndpointAuthMethod,
   round 76).

   All seven are serde derives consumed by [browser_use]
   (default_origin_policy / origins access / downloads / uploads /
   full_cdp_access), [computer_use] (default_app_access,
   macos.bundle_ids / windows.aumids maps, windows.exes access),
   [auto_review] circuit_break_action, [responses] process_mode,
   [realtime] version / type / transport and the EMA
   token_endpoint_auth_method (mcp_enterprise_managed_auth.idp and
   mcp_servers.*.oauth), but every wiring site used the custom
   string-only "unit variant" wording (FEnum / FEnumMap in the
   field-check tables, the mcp oauth checks), so a non-string
   value reported the wrong error and a TOML datetime spelling
   was not an unknown variant; the typed decoders also dropped
   or mis-worded arms (decode_oauth silently mapped a bogus /
   private_key_jwt / none method to None, the two enterprise
   decoders omitted the expected-variant list, bc_allow_deny
   rejected a datetime as an invalid type).  Those sites now
   report the derive wording (FDeriveEnum / FDeriveEnumMap in
   the tables); this module carries the typed serde surface
   that had no exact bodies: decode, encode, Debug, Default
   and as_str.  AllowDenyRequirementToml reuses the
   Codex_config_extensions allow_deny type (no duplicate
   variants); McpEmaTokenEndpointAuthMethod is a fresh
   two-variant type because the Codex_config_mcp record type
   also carries the non-serde Private_key_jwt / None_auth_method
   constructors, which are unknown variants here.

   Serde shape (all seven):
   - Externally-tagged unit variants only: a string (or a TOML
     datetime, which deserializes as its string spelling) naming
     a variant decodes; any other string is the unknown-variant
     wording listing the canonical spellings in declaration
     order; any non-string shape is "invalid type: ..., expected
     enum <Name>".
   - Rename rules: AllowDenyRequirementToml is rename_all =
     "lowercase" (allow / deny); the other six are rename_all =
     "snake_case" (default / strict, streaming /
     after_complete_response, v1 / v2 / v3, conversational /
     transcription, client_secret_basic / client_secret_post),
     with RealtimeTransport::WebRtc explicitly renamed "webrtc"
     (websocket for Websocket).
   - Defaults: CircuitBreakAction::Default,
     ResponseProcessMode::Streaming,
     RealtimeConversationVersion::V2 (not V1),
     RealtimeWsMode::Conversational, RealtimeTransport::WebRtc,
     McpEmaTokenEndpointAuthMethod::ClientSecretBasic.
     AllowDenyRequirementToml derives no Default upstream and
     none is invented here.
   - Display: none of the seven implements Display upstream and
     none is invented here; McpEmaTokenEndpointAuthMethod has
     as_str (the canonical spelling) and the others' to_string
     is the serde spelling only.
   - Serialize is the bare canonical variant string; Debug is
     the derived variant name (Allow / Deny, Default / Strict,
     Streaming / AfterCompleteResponse, V1 / V2 / V3,
     Conversational / Transcription, WebRtc / Websocket,
     ClientSecretBasic / ClientSecretPost).
   - Wiring: every field above is Option<Enum> except the
     windows exe access (required, missing-field after present
     errors) and the bundle_ids / aumids map values; the
     realtime fields are Option in RealtimeToml (the resolved
     RealtimeConfig carries the defaults) and voice is the
     legacy skip_serializing string, not an enum.

   Reuse note: ococ has no browser/computer-use, auto-review,
   responses, realtime or EMA config-enum TOML surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Ext = Codex_config_extensions
module T = Codex_toml

(* ---------- AllowDenyRequirementToml ---------- *)
type allow_deny_requirement = Ext.allow_deny = Allow | Deny

let allow_deny_requirement_to_string = Ext.allow_deny_to_string

let allow_deny_requirement_of_string = Ext.allow_deny_of_string

let allow_deny_requirement_debug = Ext.allow_deny_debug

let decode_allow_deny_requirement =
  Apps.decode_derive_enum "AllowDenyRequirementToml" [ "allow"; "deny" ]
    allow_deny_requirement_of_string

let encode_allow_deny_requirement v =
  T.String (allow_deny_requirement_to_string v)

(* ---------- CircuitBreakAction ---------- *)
type circuit_break_action = Circuit_default | Circuit_strict

let default_circuit_break_action = Circuit_default

let circuit_break_action_to_string = function
  | Circuit_default -> "default"
  | Circuit_strict -> "strict"

let circuit_break_action_of_string = function
  | "default" -> Some Circuit_default
  | "strict" -> Some Circuit_strict
  | _ -> None

let circuit_break_action_debug = function
  | Circuit_default -> "Default"
  | Circuit_strict -> "Strict"

let decode_circuit_break_action =
  Apps.decode_derive_enum "CircuitBreakAction" [ "default"; "strict" ]
    circuit_break_action_of_string

let encode_circuit_break_action v =
  T.String (circuit_break_action_to_string v)

(* ---------- ResponseProcessMode ---------- *)
type response_process_mode = Streaming | After_complete_response

let default_response_process_mode = Streaming

let response_process_mode_to_string = function
  | Streaming -> "streaming"
  | After_complete_response -> "after_complete_response"

let response_process_mode_of_string = function
  | "streaming" -> Some Streaming
  | "after_complete_response" -> Some After_complete_response
  | _ -> None

let response_process_mode_debug = function
  | Streaming -> "Streaming"
  | After_complete_response -> "AfterCompleteResponse"

let decode_response_process_mode =
  Apps.decode_derive_enum "ResponseProcessMode"
    [ "streaming"; "after_complete_response" ]
    response_process_mode_of_string

let encode_response_process_mode v =
  T.String (response_process_mode_to_string v)

(* ---------- RealtimeWsVersion (RealtimeConversationVersion) ---------- *)
type realtime_ws_version = V1 | V2 | V3

let default_realtime_ws_version = V2

let realtime_ws_version_to_string = function
  | V1 -> "v1"
  | V2 -> "v2"
  | V3 -> "v3"

let realtime_ws_version_of_string = function
  | "v1" -> Some V1
  | "v2" -> Some V2
  | "v3" -> Some V3
  | _ -> None

let realtime_ws_version_debug = function
  | V1 -> "V1"
  | V2 -> "V2"
  | V3 -> "V3"

(* the derive name is the protocol enum's own name; the
   RealtimeWsVersion alias does not rename it *)
let decode_realtime_ws_version =
  Apps.decode_derive_enum "RealtimeConversationVersion" [ "v1"; "v2"; "v3" ]
    realtime_ws_version_of_string

let encode_realtime_ws_version v = T.String (realtime_ws_version_to_string v)

(* ---------- RealtimeWsMode ---------- *)
type realtime_ws_mode = Conversational | Transcription

let default_realtime_ws_mode = Conversational

let realtime_ws_mode_to_string = function
  | Conversational -> "conversational"
  | Transcription -> "transcription"

let realtime_ws_mode_of_string = function
  | "conversational" -> Some Conversational
  | "transcription" -> Some Transcription
  | _ -> None

let realtime_ws_mode_debug = function
  | Conversational -> "Conversational"
  | Transcription -> "Transcription"

let decode_realtime_ws_mode =
  Apps.decode_derive_enum "RealtimeWsMode"
    [ "conversational"; "transcription" ] realtime_ws_mode_of_string

let encode_realtime_ws_mode v = T.String (realtime_ws_mode_to_string v)

(* ---------- RealtimeTransport ---------- *)
type realtime_transport = Web_rtc | Websocket

let default_realtime_transport = Web_rtc

let realtime_transport_to_string = function
  | Web_rtc -> "webrtc"
  | Websocket -> "websocket"

let realtime_transport_of_string = function
  | "webrtc" -> Some Web_rtc
  | "websocket" -> Some Websocket
  | _ -> None

let realtime_transport_debug = function
  | Web_rtc -> "WebRtc"
  | Websocket -> "Websocket"

let decode_realtime_transport =
  Apps.decode_derive_enum "RealtimeTransport" [ "webrtc"; "websocket" ]
    realtime_transport_of_string

let encode_realtime_transport v = T.String (realtime_transport_to_string v)

(* ---------- McpEmaTokenEndpointAuthMethod ---------- *)
type mcp_ema_token_endpoint_auth_method =
  | Client_secret_basic
  | Client_secret_post

let default_mcp_ema_token_endpoint_auth_method = Client_secret_basic

let mcp_ema_token_endpoint_auth_method_to_string = function
  | Client_secret_basic -> "client_secret_basic"
  | Client_secret_post -> "client_secret_post"

(* McpEmaTokenEndpointAuthMethod::as_str (manual impl) *)
let mcp_ema_token_endpoint_auth_method_as_str =
  mcp_ema_token_endpoint_auth_method_to_string

let mcp_ema_token_endpoint_auth_method_of_string = function
  | "client_secret_basic" -> Some Client_secret_basic
  | "client_secret_post" -> Some Client_secret_post
  | _ -> None

let mcp_ema_token_endpoint_auth_method_debug = function
  | Client_secret_basic -> "ClientSecretBasic"
  | Client_secret_post -> "ClientSecretPost"

let decode_mcp_ema_token_endpoint_auth_method =
  Apps.decode_derive_enum "McpEmaTokenEndpointAuthMethod"
    [ "client_secret_basic"; "client_secret_post" ]
    mcp_ema_token_endpoint_auth_method_of_string

let encode_mcp_ema_token_endpoint_auth_method v =
  T.String (mcp_ema_token_endpoint_auth_method_to_string v)
