(* Unit-test round 32 (appserver line, tui-support tenth
   round): initialize params strict-decode + seq-form
   value arms, semantic 1:1 from upstream
   app-server-protocol/src/protocol/v1.rs (InitializeParams
   { clientInfo: ClientInfo, capabilities:
   Option<InitializeCapabilities> }, ClientInfo { name:
   String, title: Option<String>, version: String },
   InitializeCapabilities { requiredHumanApproval /
   explicitGatewayOauth / experimentalApi /
   requestAttestation / mcpServerOpenaiFormElicitation:
   #[serde(default)] bool, optOutNotificationMethods:
   Option<Vec<String>>, extensions: Option<HashMap<String,
   Value>> }; no deny_unknown_fields anywhere) and
   app-server/src/message_processor.rs
   (deserialize_client_request runs before the processor,
   so a malformed initialize is invalid_request -32600
   "Invalid request: {serde error}" even on an
   already-initialized connection, and a rejected
   initialize commits nothing).

   Serde derive arms: absent capabilities / title /
   optOutNotificationMethods / extensions and explicit
   nulls for those Option fields decode as None; absent
   capability bools default false; unknown fields are
   ignored at every level; empty name/title/version are
   ordinary strings (the clientInfo.name header-value
   gate lives in initialize_processor.rs, after decode).
   A present-field type error surfaces during the scan,
   before the missing-field error raised at the end of
   the struct.  Structs also decode from the seq form:
   every field is a positional element in declaration
   order (InitializeParams [clientInfo, capabilities],
   ClientInfo [name, title, version],
   InitializeCapabilities [requiredHumanApproval,
   explicitGatewayOauth, experimentalApi,
   requestAttestation, mcpServerOpenaiFormElicitation,
   optOutNotificationMethods, extensions]), too few
   elements is "invalid length N, expected struct X with
   M elements" (defaults and Option do not fill a short
   seq), and extra trailing elements are ignored.

   What the probes found: the generic typed-params
   decoder (codex_params) already rejects wrong-typed
   object-form arms with the serde wording and accepts
   the full-length seq forms, but the initialize handler
   re-read the buffered raw params object-only, so a
   seq-form params / clientInfo / capabilities that
   upstream initializes was rejected after typed decode
   (fail-closed: missing clientInfo/name before this
   round, a type wording with the first cut of this
   module).  This module is the shared decision surface
   codex_protocol's initialize_params_of_json now calls,
   decoding both forms with the serde wording so the
   handler agrees with the typed decode ahead of it.

   Lion four-class: pure semantic = decode decisions
   below; mock IO = in-process dispatch probes in
   codex_selftest.ml (fresh session per arm, seq forms
   initialize with name/opt-out/experimental arms live,
   rejections commit nothing and a valid retry
   initializes, decode precedes Already-initialized);
   blocked = the 14 native census arms (13 windows / 1
   macOS, re-audited per arm this round, none
   fake-converted); implementation detail = none beyond
   the pinned serde wording.  ococ overlap: none (no
   app-server initialize surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/protocol/v1.rs";
    "app-server/src/message_processor.rs";
    "app-server/src/request_processors/initialize_processor.rs";
  ]

type decoded = {
  name : string;
  title : string option;
  version : string;
  required_human_approval : bool;
  explicit_gateway_oauth : bool;
  experimental_api : bool;
  request_attestation : bool;
  mcp_server_openai_form_elicitation : bool;
  opt_out_notification_methods : string list option;
  extensions : J.t option;
}

(* serde::de::Unexpected wording, as in codex_params. *)
let unexpected = function
  | J.Null -> "unit value"
  | J.Bool b -> Printf.sprintf "boolean `%b`" b
  | J.Number text ->
      if
        String.contains text '.' || String.contains text 'e'
        || String.contains text 'E'
      then Printf.sprintf "floating point `%s`" text
      else Printf.sprintf "integer `%s`" text
  | J.String s -> Printf.sprintf "string \"%s\"" s
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"

let invalid_type json expected =
  Printf.sprintf "invalid type: %s, expected %s" (unexpected json)
    expected

let invalid_length count struct_name field_count =
  Printf.sprintf "invalid length %d, expected struct %s with %d elements"
    count struct_name field_count

let ( let* ) result f =
  match result with Ok value -> f value | Error _ as error -> error

(* Field value decoders shared by the map and seq forms. *)
let string_value = function
  | J.String value -> Ok value
  | json -> Error (invalid_type json "a string")

let optional_string_value = function
  | J.Null -> Ok None
  | json -> (
      match string_value json with
      | Ok value -> Ok (Some value)
      | Error _ as error -> error)

let bool_value = function
  | J.Bool value -> Ok value
  | json -> Error (invalid_type json "a boolean")

let optional_string_list_value = function
  | J.Null -> Ok None
  | J.Array items ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String value :: rest -> go (value :: acc) rest
        | json :: _ -> Error (invalid_type json "a string")
      in
      go [] items
  | json -> Error (invalid_type json "a sequence")

let optional_object_value = function
  | J.Null -> Ok None
  | J.Object _ as value -> Ok (Some value)
  | json -> Error (invalid_type json "a map")

(* Map-form field access: present-field type errors are
   reported in declaration order, missing required fields
   only after every type check, as serde does. *)
let required_string params name =
  match J.find name params with
  | None -> Ok None
  | Some json -> (
      match string_value json with
      | Ok value -> Ok (Some value)
      | Error _ as error -> error)

let optional_string params name =
  match J.find name params with
  | None -> Ok None
  | Some json -> optional_string_value json

let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some json -> bool_value json

let optional_string_list params name =
  match J.find name params with
  | None -> Ok None
  | Some json -> optional_string_list_value json

let optional_object params name =
  match J.find name params with
  | None -> Ok None
  | Some json -> optional_object_value json

let decode_client_info = function
  | None -> Ok None
  | Some (J.Object _ as info) ->
      let* name = required_string info "name" in
      let* title = optional_string info "title" in
      let* version = required_string info "version" in
      Ok (Some (name, title, version))
  | Some (J.Array items) -> (
      match items with
      | name :: title :: version :: _ ->
          let* name = string_value name in
          let* title = optional_string_value title in
          let* version = string_value version in
          Ok (Some (Some name, title, Some version))
      | _ -> Error (invalid_length (List.length items) "ClientInfo" 3))
  | Some json -> Error (invalid_type json "struct ClientInfo")

let default_capabilities =
  (false, false, false, false, false, None, None)

let decode_capabilities = function
  | None | Some J.Null -> Ok default_capabilities
  | Some (J.Object _ as caps) ->
      let* required_human_approval =
        defaulted_bool caps "requiredHumanApproval"
      in
      let* explicit_gateway_oauth =
        defaulted_bool caps "explicitGatewayOauth"
      in
      let* experimental_api = defaulted_bool caps "experimentalApi" in
      let* request_attestation =
        defaulted_bool caps "requestAttestation"
      in
      let* mcp_server_openai_form_elicitation =
        defaulted_bool caps "mcpServerOpenaiFormElicitation"
      in
      let* opt_out =
        optional_string_list caps "optOutNotificationMethods"
      in
      let* extensions = optional_object caps "extensions" in
      Ok
        ( required_human_approval,
          explicit_gateway_oauth,
          experimental_api,
          request_attestation,
          mcp_server_openai_form_elicitation,
          opt_out,
          extensions )
  | Some (J.Array items) -> (
      match items with
      | rha :: ego :: ea :: ra :: mcp :: opt_out :: extensions :: _ ->
          let* required_human_approval = bool_value rha in
          let* explicit_gateway_oauth = bool_value ego in
          let* experimental_api = bool_value ea in
          let* request_attestation = bool_value ra in
          let* mcp_server_openai_form_elicitation = bool_value mcp in
          let* opt_out = optional_string_list_value opt_out in
          let* extensions = optional_object_value extensions in
          Ok
            ( required_human_approval,
              explicit_gateway_oauth,
              experimental_api,
              request_attestation,
              mcp_server_openai_form_elicitation,
              opt_out,
              extensions )
      | _ ->
          Error
            (invalid_length (List.length items)
               "InitializeCapabilities" 7))
  | Some json ->
      Error (invalid_type json "struct InitializeCapabilities")

let assemble client_info capabilities =
  let ( required_human_approval,
        explicit_gateway_oauth,
        experimental_api,
        request_attestation,
        mcp_server_openai_form_elicitation,
        opt_out_notification_methods,
        extensions ) =
    capabilities
  in
  match client_info with
  | None -> Error "missing field `clientInfo`"
  | Some (None, _, _) -> Error "missing field `name`"
  | Some (_, _, None) -> Error "missing field `version`"
  | Some (Some name, title, Some version) ->
      Ok
        {
          name;
          title;
          version;
          required_human_approval;
          explicit_gateway_oauth;
          experimental_api;
          request_attestation;
          mcp_server_openai_form_elicitation;
          opt_out_notification_methods;
          extensions;
        }

(* InitializeParams decode, map and seq forms.  Params
   absent is reported by the generic typed decode ahead
   of the handler ("missing field `params`"); here it
   decodes as an empty object so the missing clientInfo
   is reported, matching the previous handler surface. *)
let decode params =
  match params with
  | None ->
      let* client_info = decode_client_info None in
      let* capabilities = decode_capabilities None in
      assemble client_info capabilities
  | Some (J.Object _ as params) ->
      let* client_info =
        decode_client_info (J.find "clientInfo" params)
      in
      let* capabilities =
        decode_capabilities (J.find "capabilities" params)
      in
      assemble client_info capabilities
  | Some (J.Array items) -> (
      match items with
      | client_info :: capabilities :: _ ->
          let* client_info = decode_client_info (Some client_info) in
          let* capabilities =
            decode_capabilities (Some capabilities)
          in
          assemble client_info capabilities
      | _ ->
          Error
            (invalid_length (List.length items) "InitializeParams" 2))
  | Some json ->
      Error (invalid_type json "struct InitializeParams")
