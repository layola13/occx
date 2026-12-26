(* Completeness deepening round 88 (appserver line; unit-test
   surface dispatch, next production-wiring layer after the
   fs/* decode layer of round 87): blocked-arm re-audit plus
   the account/login/start decode wiring.
   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows at prepare_install.rs:629, junction test repeats
   cfg(windows)), process-exec console exit (1, cfg(windows)
   on the test), managed preferences (1, cfg(target_os =
   "macos") on test and loader), feedback sandbox log (1,
   cfg(target_os = "windows") on test and helper), permission
   validation before provisioning (5 cases in 1 registry
   entry, cfg(target_os = "windows") on the fn).  All fourteen
   registry entries stay Blocked (13 windows / 1 macOS); none
   is fake-converted and the rescan criteria in the verdict
   registry are unchanged (basis now deepening66+...+88).
   Wiring layer: account/login/start still answered fail-open
   at decode while serde derive on the internally-tagged
   LoginAccountParams enum (app-server-protocol v2/account.rs)
   rejects before any processor body upstream:
   - a wrong-typed `type` tag or required credential field
     read as missing, and the missing-field wording masked
     the type error;
   - chatgpt codexStreamlinedLogin / useHostedLoginSuccessPage
     are serde-default bools (null rejects) and appBrand an
     Option<LoginAppBrand> (codex|chatgpt), but wrong-typed
     or unknown values were ignored and the login started;
   - chatgptAuthTokens chatgptPlanType is Option<String>, but
     a wrong-typed value was dropped while external auth was
     still activated in memory;
   - amazonBedrock / amazonBedrockAccessKeys providerId is
     Option<BedrockProviderId> (amazon-bedrock |
     amazon-bedrock-runtime) and sessionToken Option<String>,
     but malformed values were dropped and auth.json was
     still written with the remaining credentials.
   Decisions transcribed here, wired fail-closed in
   codex_appserver_account_marketplace_processors.ml
   login_start before the managed-login policy gate, the
   external-auth gate, any auth.json write or external-auth
   activation; negative probes resident in codex_selftest.ml.
   thread/goal/get likewise now decodes its required threadId
   strictly (goal/clear already did) instead of reading a
   wrong-typed id as missing.  ococ overlap: none (no
   app-server login surface); registered only.  The live
   OAuth/device-code network flow and credential persistence
   stay behind these decode decisions. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/v2/account.rs", 0) ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let missing name = Printf.sprintf "missing field `%s`" name

let ( let* ) = Result.bind

let required_string params name =
  match J.find name params with
  | None -> Error (missing name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* serde(default) bool: absent is false, null and wrong-typed
   values reject. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let optional_enum params name variants =
  match optional_string params name with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some value) ->
      if List.mem value variants then Ok (Some value)
      else
        Error
          (Printf.sprintf
             "unknown variant `%s` for `%s`, expected one of %s" value
             name
             (String.concat ", "
                (List.map (fun v -> "`" ^ v ^ "`") variants)))

let login_variants =
  [
    "apiKey";
    "chatgpt";
    "chatgptDeviceCode";
    "chatgptAuthTokens";
    "amazonBedrock";
    "amazonBedrockAccessKeys";
  ]

(* Per-variant decode in upstream field declaration order
   (v2/account.rs LoginAccountParams), so the first malformed
   field is the one named.  Returns the variant tag; the arm
   re-reads the now-validated fields.  Unknown fields are
   ignored, as serde derive does without deny_unknown_fields. *)
let login_start_of_params params =
  let* kind = required_string params "type" in
  match kind with
  | "apiKey" ->
      let* _api_key = required_string params "apiKey" in
      Ok kind
  | "chatgpt" ->
      let* _streamlined =
        defaulted_bool params "codexStreamlinedLogin"
      in
      let* _hosted =
        defaulted_bool params "useHostedLoginSuccessPage"
      in
      let* _brand =
        optional_enum params "appBrand" [ "codex"; "chatgpt" ]
      in
      Ok kind
  | "chatgptDeviceCode" -> Ok kind
  | "chatgptAuthTokens" ->
      let* _access_token = required_string params "accessToken" in
      let* _account_id = required_string params "chatgptAccountId" in
      let* _plan_type = optional_string params "chatgptPlanType" in
      Ok kind
  | "amazonBedrock" ->
      let* _api_key = required_string params "apiKey" in
      let* _region = required_string params "region" in
      let* _provider_id =
        optional_enum params "providerId"
          [ "amazon-bedrock"; "amazon-bedrock-runtime" ]
      in
      Ok kind
  | "amazonBedrockAccessKeys" ->
      let* _access_key_id = required_string params "accessKeyId" in
      let* _secret = required_string params "secretAccessKey" in
      let* _session_token = optional_string params "sessionToken" in
      let* _region = required_string params "region" in
      let* _provider_id =
        optional_enum params "providerId"
          [ "amazon-bedrock"; "amazon-bedrock-runtime" ]
      in
      Ok kind
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `apiKey`, `chatgpt`, \
            `chatgptDeviceCode`, `chatgptAuthTokens`, `amazonBedrock`, \
            `amazonBedrockAccessKeys`"
           other)
