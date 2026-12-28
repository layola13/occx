(* Completeness deepening round 23 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive layers are closed, so this round
   opens the next sibling-attribute layer -- every
   #[serde(...)] attribute, the wire-format surface
   (rename/tag/skip/default/flatten) each owning-crate
   type, variant and field declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 467
   serde attributes (68 source files; 567 key slots
   over 16 distinct keys -- default 172, rename_all
   147, skip_serializing_if 133, rename 41,
   deny_unknown_fields 20, tag 12, untagged 9;
   owners 180 container / 274 field / 13 variant;
   one multiline attribute, one inline tuple-field
   attribute in ByteChunk, the rest single-line at
   line start after indent; 371 headers absent
   verbatim from prior body text, 96 already present
   in production bodies and re-bodied here so the
   layer denominator closes).  This module bodies
   the rmcp-client share (36 occurrences) semantic 1:1:
   each attribute is a real binding returning its
   source, header verbatim (whitespace outside string
   literals collapsed), ordered serde keys, owner
   kind and owner declaration line verbatim
   (whitespace collapsed).  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: ococ has no serde-attribute surface;
   registered only, no replacement.  cfg/allow/
   expect/error/instrument attributes and private
   [use] imports are later layers, not claimed. *)

type serde_attr = {
  source : string; header : string;
  keys : string list; owner_kind : string;
  owner : string; }
let bodied_occurrences = 36
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_key key attrs =
  List.length (List.filter (has_key key) attrs)
let total_keys_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.keys) 0 attrs
let owner_name attr =
  let o = attr.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let ident_from start =
    let rec stop i =
      if i >= String.length o then i
      else
        match o.[i] with
        | ' ' | '<' | '(' | '{' | ';' | ':' | ',' -> i
        | _ -> stop (i + 1)
    in
    String.sub o start (stop start - start)
  in
  if attr.owner_kind = "container" then
    match find "struct " 0 with
    | Some i -> ident_from i
    | None ->
      (match find "enum " 0 with
       | Some i -> ident_from i | None -> ident_from 0)
  else if String.length o > 4 && String.sub o 0 4 = "pub " then
    let rest = String.sub o 4 (String.length o - 4) in
    if String.length rest > 2 && String.sub rest 0 2 = "r#" then
      ident_from 6
    else ident_from 4
  else ident_from 0
let find_owner name attrs =
  List.filter (fun a -> owner_name a = name) attrs

module RmcpClientSrcBinTestStdioServer = struct
  let serde_timeout_ms () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(default = \"default_sync_timeout_ms\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "timeout_ms: u64," }
  let serde_sleep_before_ms () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "sleep_before_ms: Option<u64>," }
  let serde_sleep_after_ms () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "sleep_after_ms: Option<u64>," }
  let serde_barrier () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "barrier: Option<SyncBarrierArgs>," }
  let serde_image_scenario () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "enum ImageScenario {" }
  let serde_caption () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "caption: Option<String>," }
  let serde_data_url () : serde_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "data_url: Option<String>," }
  let all = [
    serde_timeout_ms (); serde_sleep_before_ms (); serde_sleep_after_ms ();
    serde_barrier (); serde_image_scenario (); serde_caption ();
    serde_data_url ();
  ]
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let serde_www_authenticate_headers () : serde_attr =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "www_authenticate_headers: Vec<String>," }
  let all = [
    serde_www_authenticate_headers ();
  ]
end

module RmcpClientSrcElicitationClientService = struct
  let serde_open_ai_elicitation_request_params () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(tag = \"mode\")]";
      keys = ["tag"]; owner_kind = "container";
      owner = "enum OpenAiElicitationRequestParams {" }
  let serde_form () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(rename = \"form\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Form(OpenAiFormRequestParams)," }
  let serde_open_ai_form_request_params () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct OpenAiFormRequestParams {" }
  let serde_meta () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(rename = \"_meta\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "meta: Option<Value>," }
  let serde_create_elicitation_result_with_meta () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct CreateElicitationResultWithMeta {" }
  let serde_content () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "content: Option<Value>," }
  let serde_meta_2 () : serde_attr =
    { source = "rmcp-client/src/elicitation_client_service.rs";
      header = "#[serde(rename = \"_meta\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "meta: Option<Value>," }
  let all = [
    serde_open_ai_elicitation_request_params (); serde_form ();
    serde_open_ai_form_request_params (); serde_meta ();
    serde_create_elicitation_result_with_meta (); serde_content ();
    serde_meta_2 ();
  ]
end

module RmcpClientSrcEmaAuth = struct
  let serde_additional_fields () : serde_attr =
    { source = "rmcp-client/src/ema_auth.rs";
      header = "#[serde(flatten)]";
      keys = ["flatten"]; owner_kind = "field";
      owner = "additional_fields: HashMap<String, Value>," }
  let all = [
    serde_additional_fields ();
  ]
end

module RmcpClientSrcEmaClaims = struct
  let serde_o_auth_resource () : serde_attr =
    { source = "rmcp-client/src/ema_claims.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "enum OAuthResource {" }
  let all = [
    serde_o_auth_resource ();
  ]
end

module RmcpClientSrcEmaResource = struct
  let serde_authorization_servers () : serde_attr =
    { source = "rmcp-client/src/ema_resource.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "authorization_servers: Vec<String>," }
  let all = [
    serde_authorization_servers ();
  ]
end

module RmcpClientSrcOauth = struct
  let serde_issuer () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub issuer: Option<String>," }
  let serde_expires_at () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub expires_at: Option<u64>," }
  let serde_issuer_2 () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "issuer: Option<String>," }
  let serde_expires_at_2 () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "expires_at: Option<u64>," }
  let serde_refresh_token () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "refresh_token: Option<String>," }
  let serde_scopes () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "scopes: Vec<String>," }
  let serde_executor_owned () : serde_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "executor_owned: bool," }
  let all = [
    serde_issuer (); serde_expires_at (); serde_issuer_2 ();
    serde_expires_at_2 (); serde_refresh_token (); serde_scopes ();
    serde_executor_owned ();
  ]
end

module RmcpClientSrcParentSocket = struct
  let serde_host () : serde_attr =
    { source = "rmcp-client/src/parent_socket.rs";
      header = "#[serde(flatten)]";
      keys = ["flatten"]; owner_kind = "field";
      owner = "host: windows::HostProcess," }
  let all = [
    serde_host ();
  ]
end

module RmcpClientSrcParentSocketWindows = struct
  let serde_pid () : serde_attr =
    { source = "rmcp-client/src/parent_socket_windows.rs";
      header = "#[serde(default, deserialize_with = \"binding_field\")]";
      keys = ["default"; "deserialize_with"]; owner_kind = "field";
      owner = "pid: i32," }
  let serde_creation_time () : serde_attr =
    { source = "rmcp-client/src/parent_socket_windows.rs";
      header = "#[serde(default, deserialize_with = \"binding_field\")]";
      keys = ["default"; "deserialize_with"]; owner_kind = "field";
      owner = "creation_time: String," }
  let serde_host_process () : serde_attr =
    { source = "rmcp-client/src/parent_socket_windows.rs";
      header = "#[serde(from = \"HostIdentity\")]";
      keys = ["from"]; owner_kind = "container";
      owner = "pub(super) struct HostProcess {" }
  let all = [
    serde_pid (); serde_creation_time (); serde_host_process ();
  ]
end

module RmcpClientSrcRequestInput = struct
  let serde_required_input () : serde_attr =
    { source = "rmcp-client/src/request_input.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct RequiredInput {" }
  let all = [
    serde_required_input ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let serde_elicitation_response () : serde_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ElicitationResponse {" }
  let serde_meta () : serde_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[serde(rename = \"_meta\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "pub meta: Option<serde_json::Value>," }
  let all = [
    serde_elicitation_response (); serde_meta ();
  ]
end

module RmcpClientSrcUserVerification = struct
  let serde_user_verification_reason () : serde_attr =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum UserVerificationReason {" }
  let serde_request_params () : serde_attr =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]";
      keys = ["rename_all"; "deny_unknown_fields"]; owner_kind = "container";
      owner = "struct RequestParams {" }
  let serde_meta () : serde_attr =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[serde(rename = \"_meta\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "meta: Option<serde_json::Map<String, serde_json::Value>>," }
  let serde_proof () : serde_attr =
    { source = "rmcp-client/src/user_verification.rs";
      header = "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]";
      keys = ["rename_all"; "deny_unknown_fields"]; owner_kind = "container";
      owner = "struct Proof<'a> {" }
  let all = [
    serde_user_verification_reason (); serde_request_params ();
    serde_meta (); serde_proof ();
  ]
end

let all_attrs =
  RmcpClientSrcBinTestStdioServer.all @ RmcpClientSrcBinTestStreamableHttpServer.all @ RmcpClientSrcElicitationClientService.all @ RmcpClientSrcEmaAuth.all @ RmcpClientSrcEmaClaims.all @ RmcpClientSrcEmaResource.all @ RmcpClientSrcOauth.all @ RmcpClientSrcParentSocket.all @ RmcpClientSrcParentSocketWindows.all @ RmcpClientSrcRequestInput.all @ RmcpClientSrcRmcpClient.all @ RmcpClientSrcUserVerification.all
let total_keys = total_keys_of all_attrs
