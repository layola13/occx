(* Typed model-provider config-TOML surface
   (model-provider-info/src/lib.rs ResidencyRequirement /
   WireApi / ModelProviderInfo / ModelProviderAwsAuthInfo /
   CredentialExportConfig / AwsAuthRefreshConfig,
   model-provider-info/src/capabilities.rs
   ModelProviderCapabilities / RemoteCompactionSupport,
   protocol/src/config_types.rs ModelProviderAuthInfo,
   round 86).

   The typed decode bodies live in
   Codex_config_model_provider (decode_provider and the
   sub-table decoders, fixed this round to document-order
   duplicate-field / unknown-ignored / datetime-string /
   u64-range semantics); this module carries the exact
   enum and sub-struct decode/encode/Debug/Default bodies
   that had none, reusing those types and decoders.

   Serde shape:
   - ResidencyRequirement is a derive enum, lowercase,
     single variant "us", Deserialize only (no Serialize,
     no Default upstream; none invented here).  A datetime
     deserializes as its string spelling (unknown variant),
     a non-string is "expected enum ResidencyRequirement".
   - WireApi serializes lowercase "responses" (the only
     variant, also the derived Default and the Display
     spelling) but deserializes through a custom impl over
     String: "chat" is the removal guidance, any other
     string (datetime spelling included) an unknown
     variant, a non-string "expected a string".
   - RemoteCompactionSupport is a derive enum, snake_case
     "unsupported" / "v2", no Default upstream.
   - ModelProviderInfo and every sub-struct carry only
     #[schemars(deny_unknown_fields)]: unknown keys are
     ignored by serde even repeated or ill-typed, the
     serde(skip) include_internal_metadata /
     tool_search_fallback keys included.  Known fields
     decode in document order; a duplicate known field
     errors before its second value decodes, and an
     ill-typed first sighting errors first.  Missing
     command (auth / credential_export / auth_refresh)
     reports after every present-field error.
   - Defaults: name "", wire_api Responses, the three
     booleans false, include_internal_metadata false;
     Option fields None.  CredentialExportConfig args []
     and timeout_ms 30_000, AwsAuthRefreshConfig args []
     and timeout_ms 300_000, ModelProviderAuthInfo args [],
     timeout_ms 5_000 (NonZeroU64), refresh_interval_ms
     300_000 (u64, zero allowed), cwd the default
     AbsolutePathBuf (kept as None here; resolution against
     the defining config's base stays with the consumer).
     Capabilities Option fields None, tool_search_fallback
     false.
   - String / RedactedString / PathBuf / AbsolutePathBuf
     fields and string-list / string-map values accept a
     TOML datetime as its string spelling.  u64 fields
     reject negatives; NonZeroU64 timeouts reject zero and
     negatives.  HashMap fields (query_params /
     http_headers / env_http_headers, and the
     model_providers map itself) decode every sighting,
     last wins.
   - Serialize: declaration order, Option fields skip when
     None, name / wire_api / the three booleans always
     encode, include_internal_metadata and
     tool_search_fallback never encode, unknown keys drop,
     encode does not re-validate.  Debug is derived
     (RedactedString fields render <redacted>, the gateway
     config its custom delivery-only form).

   Reuse note: ococ has no model-provider config-TOML
   struct surface (registration only, no linking). *)

module Prov = Codex_config_model_provider
module T = Codex_toml

(* ---------- ResidencyRequirement ---------- *)

let residency_requirement_to_string = Prov.residency_requirement_to_string

let residency_requirement_of_string = function
  | "us" -> Ok Prov.Us
  | other ->
      Error (Printf.sprintf "unknown variant `%s`, expected `us`" other)

let decode_residency_requirement value =
  match Prov.string_of_value value with
  | Some s -> residency_requirement_of_string s
  | None ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum \
                         ResidencyRequirement" (T.unexpected value))

let residency_requirement_debug = function Prov.Us -> "Us"

(* ---------- WireApi ---------- *)

let wire_api_to_string = Prov.wire_api_to_string
let wire_api_of_string = Prov.wire_api_of_string
let decode_wire_api = Prov.decode_wire_api_value
let encode_wire_api wire_api = T.String (wire_api_to_string wire_api)
let wire_api_debug = function Prov.Responses -> "Responses"
let default_wire_api = Prov.Responses
let wire_api_display = wire_api_to_string

(* ---------- RemoteCompactionSupport ---------- *)

let remote_compaction_to_string = function
  | Prov.Unsupported -> "unsupported"
  | Prov.V2 -> "v2"

let remote_compaction_of_string = function
  | "unsupported" -> Ok Prov.Unsupported
  | "v2" -> Ok Prov.V2
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `unsupported` or `v2`" other)

let decode_remote_compaction = Prov.decode_remote_compaction_value

let encode_remote_compaction support =
  T.String (remote_compaction_to_string support)

let remote_compaction_debug = function
  | Prov.Unsupported -> "Unsupported"
  | Prov.V2 -> "V2"

(* ---------- sub-struct decode (value level) ---------- *)

let decode_credential_export value =
  Prov.decode_credential_export value
    Prov.default_credential_export_timeout_ms

let decode_aws_auth_refresh = Prov.decode_aws_auth_refresh

let decode_aws value =
  match Prov.decode_aws_value value with
  | Ok (Some aws) -> Ok aws
  | Ok None -> assert false
  | Error _ as e -> e

let decode_auth value =
  match Prov.decode_auth_value value with
  | Ok (Some auth) -> Ok auth
  | Ok None -> assert false
  | Error _ as e -> e

let decode_capabilities value =
  match Prov.decode_capabilities_value value with
  | Ok (Some caps) -> Ok caps
  | Ok None -> assert false
  | Error _ as e -> e

let decode_provider = Prov.decode_provider
let default_provider = Prov.default_provider
let default_capabilities = Prov.default_capabilities

(* ---------- encode ---------- *)

let encode_credential_export (c : Prov.credential_export_config) =
  T.Table
    [
      ("command", T.String c.command);
      ("args", T.Array (List.map (fun a -> T.String a) c.args));
      ("timeout_ms", T.Integer c.timeout_ms);
    ]

let encode_aws_auth_refresh (c : Prov.aws_auth_refresh_config) =
  encode_credential_export
    { command = c.command; args = c.args; timeout_ms = c.timeout_ms }

let opt_entry key encode = function
  | None -> []
  | Some value -> [ (key, encode value) ]

let encode_aws (aws : Prov.model_provider_aws_auth_info) =
  T.Table
    (opt_entry "profile" (fun s -> T.String s) aws.profile
    @ opt_entry "region" (fun s -> T.String s) aws.region
    @ opt_entry "credential_export" encode_credential_export
        aws.credential_export
    @ opt_entry "auth_refresh" encode_aws_auth_refresh aws.auth_refresh)

let encode_auth (auth : Prov.model_provider_auth_info) =
  T.Table
    ([
       ("command", T.String auth.command);
       ("args", T.Array (List.map (fun a -> T.String a) auth.args));
       ("timeout_ms", T.Integer auth.timeout_ms);
       ("refresh_interval_ms", T.Integer auth.refresh_interval_ms);
     ]
    @ opt_entry "cwd" (fun s -> T.String s) auth.cwd)

let encode_capabilities (caps : Prov.model_provider_capabilities) =
  T.Table
    (opt_entry "cyber_access_programs" (fun b -> T.Boolean b)
       caps.cyber_access_programs
    @ opt_entry "external_web_access" (fun b -> T.Boolean b)
        caps.external_web_access
    @ opt_entry "remote_compaction" encode_remote_compaction
        caps.remote_compaction)

let encode_provider = Prov.provider_to_toml_value

(* ---------- Debug ---------- *)

let credential_export_debug = Prov.credential_export_debug

let aws_auth_refresh_debug (c : Prov.aws_auth_refresh_config) =
  Printf.sprintf
    "AwsAuthRefreshConfig { command: %s, args: [%s], timeout_ms: %Ld }"
    (T.rust_debug_string c.command)
    (String.concat ", " (List.map (fun _ -> "<redacted>") c.args))
    c.timeout_ms

let opt_debug encode = function
  | None -> "None"
  | Some value -> "Some(" ^ encode value ^ ")"

let aws_debug (aws : Prov.model_provider_aws_auth_info) =
  Printf.sprintf
    "ModelProviderAwsAuthInfo { profile: %s, region: %s, \
     credential_export: %s, auth_refresh: %s }"
    (opt_debug T.rust_debug_string aws.profile)
    (opt_debug T.rust_debug_string aws.region)
    (opt_debug credential_export_debug aws.credential_export)
    (opt_debug aws_auth_refresh_debug aws.auth_refresh)

let auth_debug (auth : Prov.model_provider_auth_info) =
  Printf.sprintf
    "ModelProviderAuthInfo { command: %s, args: [%s], timeout_ms: %Ld, \
     refresh_interval_ms: %Ld, cwd: %s }"
    (T.rust_debug_string auth.command)
    (String.concat ", " (List.map (fun _ -> "<redacted>") auth.args))
    auth.timeout_ms auth.refresh_interval_ms
    (match auth.cwd with
     | None -> "None"
     | Some cwd -> T.rust_debug_string cwd)

let capabilities_debug (caps : Prov.model_provider_capabilities) =
  Printf.sprintf
    "ModelProviderCapabilities { cyber_access_programs: %s, \
     external_web_access: %s, remote_compaction: %s, \
     tool_search_fallback: %b }"
    (opt_debug (fun b -> string_of_bool b) caps.cyber_access_programs)
    (opt_debug (fun b -> string_of_bool b) caps.external_web_access)
    (opt_debug remote_compaction_debug caps.remote_compaction)
    caps.tool_search_fallback

let provider_debug = Prov.provider_debug
