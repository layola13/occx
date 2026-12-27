(* Unit-test transcription round 28 (appserver line,
   tui-support sixth round): cloud-provider login gate +
   Bedrock credential/region/profile unicode-trim value
   arms, semantic 1:1 from upstream
   app-server/src/request_processors/account_processor.rs
   (ensure_provider_login_allowed: workload-identity,
   then external-auth, then the Api forced/managed login
   policy, rejecting invalid_request "{Amazon Bedrock
   login|Google Cloud setup} is disabled. Use ChatGPT
   login instead."; login_amazon_bedrock_v2: credential
   blankness on Rust str::trim, region trimmed before
   the supported-region gate, credentials and the
   session token stored trimmed with a blank token
   dropped) and account_processor/bedrock_setup.rs
   (bedrock_discover / bedrock_setup run the same gate
   first; profile and region trimmed, a blank profile
   rejects "AWS profile name must not be empty." after
   the region gate; non_empty_env_var trims and drops
   blank AWS env values) and
   account_processor/gcp_setup.rs (handle_gcp_setup runs
   the gate before any config/credential work).

   What the probes found: the production policy gate in
   login_start covered only the apiKey/chatgpt arms, so
   a managed/forced chatgpt-only policy still let
   amazonBedrock / amazonBedrockAccessKeys login write
   bedrock credentials to auth.json, and
   account/bedrock/discover, account/bedrock/setup and
   account/gcp/setup ran with no external-auth or
   policy gate at all.  Every Bedrock trim in
   production was ASCII String.trim / nonblank, so an
   NBSP/ideographic-space-only api key, access key id
   or secret was accepted and persisted, unicode
   padding survived on stored credentials, a blank
   unicode session token was stored instead of
   dropped, a unicode-padded supported region was
   rejected as unsupported (and a blank one reported
   with its padding inside the backticks), an
   NBSP-only AWS profile fell through to the
   failed-to-load wording, and NBSP-only AWS env
   values counted as present credentials in discover /
   environment setup.  This module is the shared
   decision surface the production arms now call; the
   trim alphabet is the round-27 Unicode White_Space
   trim.  Workload-identity selection has no production
   state surface yet and stays registered, not faked;
   the managed-credentials priority arm of
   bedrock_setup and the GCP project/location/ADC
   verification arms likewise stay registered.

   Lion four-class: pure semantic = the gate order and
   per-arm error wording + codes below; mock IO =
   in-process dispatch probes in codex_selftest.ml
   (rejections leave auth.json untouched, padded
   credentials echo trimmed in the stored file);
   blocked = the 14 native census arms (13 windows /
   1 macOS, re-audited per arm this round, none
   fake-converted); implementation detail = none
   beyond the pinned wording.  ococ overlap: none (no
   app-server account/bedrock surface); registered
   only. *)

module NT = Codex_appserver_unit_name_trim_value_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/account_processor.rs";
    "app-server/src/request_processors/account_processor/bedrock_setup.rs";
    "app-server/src/request_processors/account_processor/gcp_setup.rs";
  ]

let invalid_request_code = -32600

let trim = NT.trim
let is_blank = NT.is_blank

let external_auth_active_message =
  "External auth is active. Use account/login/start \
   (chatgptAuthTokens) to update it or account/logout to clear it."

(* ensure_provider_login_allowed, minus the workload arm
   (registered): external auth rejects before the login
   policy, and the policy is the Api method allowance
   naming the cloud operation. *)
let provider_login_gate ~external_auth_active ~api_allowed operation =
  if external_auth_active then
    Error (invalid_request_code, external_auth_active_message)
  else if not api_allowed then
    Error
      ( invalid_request_code,
        operation ^ " is disabled. Use ChatGPT login instead." )
  else Ok ()

let bedrock_login_operation = "Amazon Bedrock login"
let gcp_setup_operation = "Google Cloud setup"

(* login_amazon_bedrock_v2 credential arms: blankness on
   the unicode trim, stored value is the trim. *)
let bedrock_api_key api_key =
  let trimmed = trim api_key in
  if trimmed = "" then
    Error
      (invalid_request_code, "Amazon Bedrock API key must not be empty.")
  else Ok trimmed

let bedrock_access_keys access_key_id secret_access_key =
  let id = trim access_key_id and secret = trim secret_access_key in
  if id = "" || secret = "" then
    Error
      ( invalid_request_code,
        "AWS access key ID and secret access key must not be empty." )
  else Ok (id, secret)

(* session_token: map(str::trim).filter(non-empty). *)
let bedrock_session_token = function
  | None -> None
  | Some token ->
      let trimmed = trim token in
      if trimmed = "" then None else Some trimmed

(* Region is trimmed before the supported-region gate
   and reported trimmed in the rejection. *)
let bedrock_region ~is_supported region =
  let trimmed = trim region in
  if is_supported trimmed then Ok trimmed
  else
    Error
      ( invalid_request_code,
        Printf.sprintf "Amazon Bedrock does not support region `%s`"
          trimmed )

(* bedrock_setup profile arm, after the region gate. *)
let bedrock_profile profile =
  let trimmed = trim profile in
  if trimmed = "" then
    Error (invalid_request_code, "AWS profile name must not be empty.")
  else Ok trimmed

(* non_empty_env_var: trim, blank is absent. *)
let non_empty_env_value = function
  | None -> None
  | Some value ->
      let trimmed = trim value in
      if trimmed = "" then None else Some trimmed
