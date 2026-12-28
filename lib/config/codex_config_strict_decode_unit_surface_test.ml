(* Unit-test transcription round 13: strict decode surface --
   field retention on the config decode main path.

   Series: the strict-decode slice of config_toml_tests /
   mcp_types_tests / strict_config_tests semantics as they land
   on Ty.decode (the loader main path), not the typed
   sub-decoders: every known ModelProviderInfo / RawMcpServerConfig
   field that upstream retains after decode must survive
   Ty.decode in the decoded record, not only in [raw].  The
   bearer class is the motivating cluster: a field validated
   then discarded (let* _ = ...) is silently dropped for every
   consumer of the decoded record.

   Lion four-class: pure semantic (retention, defaults,
   unknown-ignored, duplicate-field, ill-typed retained fields,
   inline bearer_token rejection on both transports); mock IO
   none; blocked none in this series; implementation detail
   (record field order, raw retention alongside typed fields).
   Negative probes resident, fail-open first: inline
   bearer_token never decodes on either transport, an
   ill-typed retained field is an error never a silent
   default, unknown fields stay ignored (never promoted),
   the legacy mcp [name] field is accepted and dropped as
   upstream _name. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module D = Codex_config.Codex_config_diagnostics

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then (
    incr failures;
    Printf.printf "FAIL %s\n%!" name)

let decode src =
  match T.parse src with
  | Error e -> Error e.message
  | Ok v -> (
      match Ty.decode v with
      | Ok cfg -> Ok cfg
      | Error e -> Error (String.concat "." e.Ty.path ^ ": " ^ e.Ty.message))

let provider src =
  match decode src with
  | Ok cfg -> (
      match cfg.Ty.model_providers with [ p ] -> Some p | _ -> None)
  | Error _ -> None

let server src =
  match decode src with
  | Ok cfg -> ( match cfg.Ty.mcp_servers with [ s ] -> Some s | _ -> None)
  | Error _ -> None

let err_contains src needle =
  match decode src with
  | Error e ->
      let n = String.length needle and m = String.length e in
      let rec go i =
        i + n <= m && (String.sub e i n = needle || go (i + 1))
      in
      go 0
  | Ok _ -> false

(* ---------- provider field retention ---------- *)

let full_provider =
  "[model_providers.custom]\n\
   name = \"Custom\"\n\
   base_url = \"https://example.com/v1\"\n\
   model_catalog_url = \"https://example.com/catalog\"\n\
   usage_url = \"https://example.com/usage\"\n\
   env_key = \"CUSTOM_KEY\"\n\
   env_key_instructions = \"set it\"\n\
   experimental_bearer_token = \"tok-123\"\n\
   project_id = \"proj\"\n\
   location = \"us-central1\"\n\
   credential_file = \"/tmp/adc.json\"\n\
   wire_api = \"responses\"\n\
   websocket_connect_timeout_ms = 1234\n\
   requires_openai_auth = true\n\
   supports_websockets = true\n\
   supports_standalone_web_search = true\n\
   [model_providers.custom.capabilities]\n\
   external_web_access = true\n"

let () =
  check "provider_retains_catalog_and_usage_urls"
    (match provider full_provider with
     | Some p ->
         p.Ty.model_catalog_url = Some "https://example.com/catalog"
         && p.Ty.usage_url = Some "https://example.com/usage"
     | None -> false);
  check "provider_retains_bearer_token"
    (match provider full_provider with
     | Some p -> p.Ty.experimental_bearer_token = Some "tok-123"
     | None -> false);
  check "provider_retains_gcp_fields"
    (match provider full_provider with
     | Some p ->
         p.Ty.project_id = Some "proj"
         && p.Ty.location = Some "us-central1"
         && p.Ty.credential_file = Some "/tmp/adc.json"
     | None -> false);
  check "provider_retains_websocket_timeout_and_flags"
    (match provider full_provider with
     | Some p ->
         p.Ty.websocket_connect_timeout_ms = Some 1234L
         && p.Ty.requires_openai_auth && p.Ty.supports_websockets
         && p.Ty.supports_standalone_web_search
     | None -> false);
  check "provider_retains_capabilities_table"
    (match provider full_provider with
     | Some p ->
         p.Ty.auth = None && p.Ty.aws = None
         && p.Ty.gateway_oauth = None
         && (match p.Ty.capabilities with
             | Some v ->
                 T.get "external_web_access" v = Some (T.Boolean true)
             | None -> false)
     | None -> false);
  check "provider_retains_auth_table"
    (match
       provider
         "[model_providers.custom]\nname = \"Custom\"\n\
          [model_providers.custom.auth]\ncommand = \"get-token\"\n"
     with
     | Some p -> (
         match p.Ty.auth with
         | Some v -> T.get "command" v = Some (T.String "get-token")
         | None -> false)
     | None -> false);
  check "provider_retains_aws_table_on_bedrock"
    (match
       provider
         "[model_providers.amazon-bedrock.aws]\n\
          profile = \"prof\"\nregion = \"us-east-1\"\n"
     with
     | Some p -> (
         match p.Ty.aws with
         | Some v -> T.get "region" v = Some (T.String "us-east-1")
         | None -> false)
     | None -> false);
  check "provider_defaults_for_absent_retained_fields"
    (match
       provider "[model_providers.custom]\nname = \"Custom\"\n"
     with
     | Some p ->
         p.Ty.model_catalog_url = None && p.Ty.usage_url = None
         && p.Ty.project_id = None && p.Ty.location = None
         && p.Ty.credential_file = None
         && p.Ty.websocket_connect_timeout_ms = None
         && not p.Ty.requires_openai_auth
         && not p.Ty.supports_websockets
         && not p.Ty.supports_standalone_web_search
         && p.Ty.auth = None && p.Ty.aws = None
         && p.Ty.gateway_oauth = None && p.Ty.capabilities = None
     | None -> false);
  (* negative: ill-typed retained fields error, never default *)
  check "provider_ill_typed_websocket_timeout_rejected"
    (err_contains
       "[model_providers.custom]\nname = \"C\"\n\
        websocket_connect_timeout_ms = -1\n"
       "websocket_connect_timeout_ms");
  check "provider_ill_typed_flag_rejected"
    (err_contains
       "[model_providers.custom]\nname = \"C\"\n\
        requires_openai_auth = \"yes\"\n"
       "requires_openai_auth");
  check "provider_ill_typed_bearer_rejected"
    (err_contains
       "[model_providers.custom]\nname = \"C\"\n\
        experimental_bearer_token = 42\n"
       "experimental_bearer_token");
  check "provider_unknown_field_ignored_not_promoted"
    (match
       provider
         "[model_providers.custom]\nname = \"C\"\nunknown_timeout = 1\n"
     with
     | Some p -> p.Ty.name = "C"
     | None -> false)

(* ---------- mcp server field retention ---------- *)

let full_http_server =
  "[mcp_servers.docs]\n\
   url = \"https://example.com/mcp\"\n\
   bearer_token_env_var = \"DOCS_TOKEN\"\n\
   http_headers_helper = \"/usr/bin/helper\"\n\
   http_headers_helper_env_vars = [\"A\", \"B\"]\n\
   auth = \"chatgpt\"\n\
   startup_readiness = \"catalog\"\n\
   supports_parallel_tool_calls = true\n\
   tool_input_schema_max_bytes = 9000\n\
   omit_tools_from = [\"direct\"]\n\
   scopes = [\"read\"]\n\
   oauth_resource = \"https://example.com\"\n\
   [mcp_servers.docs.oauth]\n\
   client_id = \"cid\"\n\
   [mcp_servers.docs.tools.search]\n\
   approval_mode = \"prompt\"\n"

let () =
  check "mcp_retains_bearer_token_env_var"
    (match server full_http_server with
     | Some s -> s.Ty.bearer_token_env_var = Some "DOCS_TOKEN"
     | None -> false);
  check "mcp_retains_headers_helper"
    (match server full_http_server with
     | Some s ->
         s.Ty.http_headers_helper = Some "/usr/bin/helper"
         && s.Ty.http_headers_helper_env_vars = Some [ "A"; "B" ]
     | None -> false);
  check "mcp_retains_auth_and_startup_readiness"
    (match server full_http_server with
     | Some s ->
         s.Ty.auth = Some "chatgpt"
         && s.Ty.startup_readiness = Some "catalog"
     | None -> false);
  check "mcp_retains_parallel_and_schema_limit"
    (match server full_http_server with
     | Some s ->
         s.Ty.supports_parallel_tool_calls
         && s.Ty.tool_input_schema_max_bytes = Some 9000L
     | None -> false);
  check "mcp_retains_omit_scopes_oauth_resource"
    (match server full_http_server with
     | Some s ->
         s.Ty.omit_tools_from = Some [ "direct" ]
         && s.Ty.scopes = Some [ "read" ]
         && s.Ty.oauth_resource = Some "https://example.com"
     | None -> false);
  check "mcp_retains_oauth_and_tools_tables"
    (match server full_http_server with
     | Some s ->
         (match s.Ty.oauth with
          | Some v -> T.get "client_id" v = Some (T.String "cid")
          | None -> false)
         && (match s.Ty.tools with
             | Some v -> T.get "search" v <> None
             | None -> false)
     | None -> false);
  check "mcp_defaults_for_absent_retained_fields"
    (match server "[mcp_servers.docs]\ncommand = \"docs-server\"\n" with
     | Some s ->
         s.Ty.auth = None && s.Ty.startup_readiness = None
         && not s.Ty.supports_parallel_tool_calls
         && s.Ty.tool_input_schema_max_bytes = None
         && s.Ty.omit_tools_from = None && s.Ty.scopes = None
         && s.Ty.oauth_resource = None
         && s.Ty.http_headers_helper = None
         && s.Ty.http_headers_helper_env_vars = None
         && s.Ty.oauth = None && s.Ty.tools = None
     | None -> false);
  (* negative probes, fail-open first *)
  check "mcp_inline_bearer_token_rejected_http"
    (err_contains
       "[mcp_servers.docs]\nurl = \"https://example.com\"\n\
        bearer_token = \"secret\"\n"
       "bearer_token is not supported");
  check "mcp_inline_bearer_token_rejected_stdio"
    (err_contains
       "[mcp_servers.docs]\ncommand = \"docs-server\"\n\
        bearer_token = \"secret\"\n"
       "bearer_token is not supported");
  check "mcp_unknown_field_ignored"
    (match
       server
         "[mcp_servers.docs]\ncommand = \"docs-server\"\n\
          trust_level = \"trusted\"\n"
     with
     | Some s -> s.Ty.command = Some "docs-server" && s.Ty.enabled
     | None -> false);
  check "mcp_legacy_name_accepted_and_dropped"
    (match
       server "[mcp_servers.docs]\ncommand = \"docs-server\"\nname = \"Docs\"\n"
     with
     | Some s -> s.Ty.name = "docs"
     | None -> false);
  check "mcp_ill_typed_retained_field_rejected"
    (err_contains
       "[mcp_servers.docs]\nurl = \"https://example.com\"\n\
        supports_parallel_tool_calls = \"yes\"\n"
       "supports_parallel_tool_calls");
  check "mcp_zero_schema_limit_rejected"
    (err_contains
       "[mcp_servers.docs]\ncommand = \"docs-server\"\n\
        tool_input_schema_max_bytes = 0\n"
       "tool_input_schema_max_bytes");
  check "mcp_unknown_omit_surface_rejected"
    (err_contains
       "[mcp_servers.docs]\ncommand = \"docs-server\"\n\
        omit_tools_from = [\"bogus\"]\n"
       "omit_tools_from")

(* ---------- strict unknown-field surface ---------- *)

let () =
  check "strict_bearer_fields_are_known_not_ignored"
    (match T.parse full_provider with
     | Ok v ->
         let paths = D.unknown_field_paths v in
         not
           (List.exists
              (fun p ->
                List.mem "experimental_bearer_token" p
                || List.mem "model_catalog_url" p
                || List.mem "websocket_connect_timeout_ms" p)
              paths)
     | Error _ -> false);
  check "strict_unknown_provider_field_reported"
    (match
       T.parse
         "[model_providers.custom]\nname = \"C\"\nunknown_timeout = 1\n"
     with
     | Ok v ->
         List.mem
           [ "model_providers"; "custom"; "unknown_timeout" ]
           (D.unknown_field_paths v)
     | Error _ -> false)

let () =
  Printf.printf "strict-decode round13: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
