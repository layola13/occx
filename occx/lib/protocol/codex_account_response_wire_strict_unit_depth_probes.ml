(* Protocol unit-test surface round 22 (2026-12-27, protocol
   line): account response wire strictness cluster, the
   residual registered in round 21 -- the tagged Account /
   LoginAccountResponse response shapes, plus the
   GetAccountResponse wrapper that carries Account and
   WorkspaceRouting.  The depth tail is 0 named cases, so
   this continues the neighbouring fail-open surface: the
   envelope carried these shapes as normalize_tagged specs,
   and normalize_specs checks presence/defaults/duplicates
   but not the type of a present field, so a numeric email /
   planType / loginId / authUrl / userCode, a string
   usesCodexManagedCredentials flag and a forged routing
   override all decoded as typed wire; make_client_response
   additionally dropped every non-ThreadStart response to
   an empty object.  No upstream cases are transcribed
   (these response arms have no upstream unit cases of
   their own beyond the already-pinned common.rs surface),
   so the 399 denominator is unchanged; every pin is the
   upstream production serde semantics (v2/account.rs
   Account / LoginAccountResponse tag="type" camelCase,
   GetAccountResponse, WorkspaceRouting with
   AccountRoutingOverride snake_case + NO_CONSTRAINT,
   protocol account PlanType lowercase with #[serde(other)]
   Unknown), semantic 1:1, no assertion weakened to pass.
   Unknown fields stay ignored; Option fields absent-or-
   null read None; duplicate known fields error (never
   first-wins); serde defaults fill on decode
   (usesCodexManagedCredentials, userId).  An unrecognized
   planType string is NOT an error upstream: serde(other)
   folds it to Unknown, rendered "unknown".
   Lion four-way: pure semantics 28 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Deviations are fixed in production bodies, never here. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false

let account s = C.account_of_json (parse s)
let login_response s = C.login_account_response_to_json (parse s)

let get_account s =
  C.make_client_response "GetAccount" (C.Integer_id 7) (parse s)

let login_client_response s =
  C.make_client_response "LoginAccount" (C.Integer_id 7) (parse s)

let response_of result =
  match result with
  | Ok response -> (
      match J.find "response" (C.client_response_to_json response) with
      | Some value -> value
      | None -> J.Null)
  | Error _ -> J.Null

let json_eq a b = J.to_string a = J.to_string b

(* ---------- Account ---------- *)

let checks_account =
  [
    ( "account_unit_variants_roundtrip",
      (match account {|{"type":"apiKey"}|} with
       | Ok v -> json_eq v (parse {|{"type":"apiKey"}|})
       | Error _ -> false)
      && (match account {|{"type":"gcp","future":1}|} with
          | Ok v -> json_eq v (parse {|{"type":"gcp"}|})
          | Error _ -> false) );
    ( "account_chatgpt_roundtrip_and_null_fill",
      (match
         account
           {|{"type":"chatgpt","email":"user@example.com","planType":"plus","workspaceName":"Acme"}|}
       with
       | Ok v ->
           json_eq v
             (parse
                {|{"type":"chatgpt","email":"user@example.com","planType":"plus","workspaceName":"Acme"}|})
       | Error _ -> false)
      && (match account {|{"type":"chatgpt","planType":"pro"}|} with
          | Ok v ->
              json_eq v
                (parse
                   {|{"type":"chatgpt","email":null,"planType":"pro","workspaceName":null}|})
          | Error _ -> false) );
    ( "account_chatgpt_numeric_identity_never_decodes",
      (* a numeric email / workspace must never read as an
         identified workspace account *)
      is_error (account {|{"type":"chatgpt","email":1,"planType":"plus"}|})
      && is_error
           (account
              {|{"type":"chatgpt","email":null,"planType":"plus","workspaceName":2}|})
      && is_error
           (account {|{"type":"chatgpt","email":true,"planType":"plus"}|}) );
    ( "account_plan_type_typed_and_closed_spellings",
      List.for_all
        (fun plan ->
          match
            account
              ({|{"type":"chatgpt","email":null,"planType":"|} ^ plan
             ^ {|","workspaceName":null}|})
          with
          | Ok v -> J.find "planType" v = Some (J.String plan)
          | Error _ -> false)
        [ "free"; "go"; "plus"; "pro"; "prolite"; "promax"; "team";
          "self_serve_business_prolite";
          "self_serve_business_usage_based"; "business"; "ent26";
          "hc_consumption"; "law"; "finserv";
          "enterprise_cbp_automation"; "enterprise_cbp_usage_based";
          "enterprise"; "edu"; "edu_plus"; "edu_pro"; "sci";
          "sci_plus"; "unknown" ]
      && is_error (account {|{"type":"chatgpt","planType":1}|})
      && is_error (account {|{"type":"chatgpt","planType":null}|})
      && is_error (account {|{"type":"chatgpt","email":null}|}) );
    ( "account_plan_type_unknown_string_folds_to_unknown",
      (* #[serde(other)]: unrecognized plan strings fold to
         Unknown, never error and never keep the forged
         spelling; auth-side aliases do not apply here *)
      List.for_all
        (fun plan ->
          match
            account
              ({|{"type":"chatgpt","planType":"|} ^ plan ^ {|"}|})
          with
          | Ok v -> J.find "planType" v = Some (J.String "unknown")
          | Error _ -> false)
        [ "Plus"; "pro_lite"; "hc"; "education"; "enterprise_cbp";
          "future_plan" ] );
    ( "account_bedrock_flag_bool_default_typed",
      (match account {|{"type":"amazonBedrock"}|} with
       | Ok v ->
           json_eq v
             (parse
                {|{"type":"amazonBedrock","usesCodexManagedCredentials":false}|})
       | Error _ -> false)
      && (match
            account
              {|{"type":"amazonBedrock","usesCodexManagedCredentials":true}|}
          with
          | Ok v ->
              J.find "usesCodexManagedCredentials" v = Some (J.Bool true)
          | Error _ -> false)
      && is_error
           (account
              {|{"type":"amazonBedrock","usesCodexManagedCredentials":"yes"}|})
      && is_error
           (account
              {|{"type":"amazonBedrock","usesCodexManagedCredentials":1}|})
      && is_error
           (account
              {|{"type":"amazonBedrock","usesCodexManagedCredentials":null}|}) );
    ( "account_forged_tag_never_decodes",
      is_error (account {|{"type":"chat_gpt","planType":"plus"}|})
      && is_error (account {|{"type":"Chatgpt","planType":"plus"}|})
      && is_error (account {|{"type":1}|})
      && is_error (account {|{"planType":"plus"}|})
      && is_error (C.account_of_json J.Null)
      && is_error (C.account_of_json (J.String "chatgpt")) );
    ( "account_duplicate_known_fields_never_first_win",
      is_error
        (account {|{"type":"chatgpt","type":"apiKey","planType":"plus"}|})
      && is_error
           (account
              {|{"type":"chatgpt","planType":"plus","planType":"free"}|})
      && is_error
           (account
              {|{"type":"chatgpt","email":"a@example.com","email":null,"planType":"plus"}|})
      && is_error
           (account
              {|{"type":"amazonBedrock","usesCodexManagedCredentials":true,"usesCodexManagedCredentials":false}|}) );
  ]

(* ---------- LoginAccountResponse ---------- *)

let checks_login_response =
  [
    ( "login_response_unit_variants_roundtrip",
      List.for_all
        (fun tag ->
          match login_response ({|{"type":"|} ^ tag ^ {|"}|}) with
          | Ok v -> json_eq v (parse ({|{"type":"|} ^ tag ^ {|"}|}))
          | Error _ -> false)
        [ "apiKey"; "chatgptAuthTokens"; "amazonBedrock" ]
      && (match login_response {|{"type":"apiKey","future":1}|} with
          | Ok v -> json_eq v (parse {|{"type":"apiKey"}|})
          | Error _ -> false) );
    ( "login_response_chatgpt_roundtrip",
      match
        login_response
          {|{"type":"chatgpt","loginId":"login-1","authUrl":"https://example.com/auth"}|}
      with
      | Ok v ->
          json_eq v
            (parse
               {|{"type":"chatgpt","loginId":"login-1","authUrl":"https://example.com/auth"}|})
      | Error _ -> false );
    ( "login_response_chatgpt_forged_fields_never_decode",
      (* a numeric login id / auth URL must never start a
         browser login flow *)
      is_error
        (login_response
           {|{"type":"chatgpt","loginId":1,"authUrl":"https://example.com/auth"}|})
      && is_error
           (login_response
              {|{"type":"chatgpt","loginId":"login-1","authUrl":2}|})
      && is_error
           (login_response
              {|{"type":"chatgpt","loginId":null,"authUrl":"https://example.com/auth"}|})
      && is_error (login_response {|{"type":"chatgpt","loginId":"login-1"}|})
      && is_error
           (login_response
              {|{"type":"chatgpt","authUrl":"https://example.com/auth"}|}) );
    ( "login_response_device_code_roundtrip",
      match
        login_response
          {|{"type":"chatgptDeviceCode","loginId":"login-2","verificationUrl":"https://example.com/device","userCode":"ABCD-1234"}|}
      with
      | Ok v ->
          json_eq v
            (parse
               {|{"type":"chatgptDeviceCode","loginId":"login-2","verificationUrl":"https://example.com/device","userCode":"ABCD-1234"}|})
      | Error _ -> false );
    ( "login_response_device_code_forged_fields_never_decode",
      is_error
        (login_response
           {|{"type":"chatgptDeviceCode","loginId":1,"verificationUrl":"https://example.com/device","userCode":"ABCD-1234"}|})
      && is_error
           (login_response
              {|{"type":"chatgptDeviceCode","loginId":"login-2","verificationUrl":2,"userCode":"ABCD-1234"}|})
      && is_error
           (login_response
              {|{"type":"chatgptDeviceCode","loginId":"login-2","verificationUrl":"https://example.com/device","userCode":1234}|})
      && is_error
           (login_response
              {|{"type":"chatgptDeviceCode","loginId":"login-2","verificationUrl":"https://example.com/device"}|}) );
    ( "login_response_forged_tag_never_decodes",
      is_error (login_response {|{"type":"chatgpt_device_code"}|})
      && is_error (login_response {|{"type":"Chatgpt"}|})
      && is_error (login_response {|{"type":"gcp"}|})
      && is_error (login_response {|{"loginId":"login-1"}|})
      && is_error (C.login_account_response_to_json J.Null) );
    ( "login_response_duplicate_known_fields_never_first_win",
      is_error
        (login_response
           {|{"type":"chatgpt","loginId":"a","loginId":"b","authUrl":"https://example.com/auth"}|})
      && is_error
           (login_response {|{"type":"apiKey","type":"chatgpt"}|})
      && is_error
           (login_response
              {|{"type":"chatgptDeviceCode","loginId":"l","verificationUrl":"u","userCode":"A","userCode":"B"}|}) );
  ]

(* ---------- GetAccountResponse via client response ---------- *)

let routing_json override =
  {|{"chatgptAccountId":"acct-1","backendOrigin":"https://example.com","accountRoutingOverride":"|}
  ^ override ^ {|"}|}

let checks_get_account =
  [
    ( "get_account_full_roundtrip",
      json_eq
        (response_of
           (get_account
              ({|{"account":{"type":"chatgpt","email":"user@example.com","planType":"plus","workspaceName":null},"userId":"user-1","requiresOpenaiAuth":true,"workspaceRouting":|}
              ^ routing_json "NO_CONSTRAINT" ^ "}")))
        (parse
           ({|{"account":{"type":"chatgpt","email":"user@example.com","planType":"plus","workspaceName":null},"userId":"user-1","requiresOpenaiAuth":true,"workspaceRouting":|}
           ^ routing_json "NO_CONSTRAINT" ^ "}")) );
    ( "get_account_defaults_fill_nulls",
      json_eq
        (response_of (get_account {|{"requiresOpenaiAuth":false}|}))
        (parse
           {|{"account":null,"userId":null,"requiresOpenaiAuth":false,"workspaceRouting":null}|})
      && json_eq
           (response_of
              (get_account
                 {|{"account":null,"userId":null,"requiresOpenaiAuth":true,"workspaceRouting":null,"future":1}|}))
           (parse
              {|{"account":null,"userId":null,"requiresOpenaiAuth":true,"workspaceRouting":null}|}) );
    ( "get_account_requires_auth_bool_required_typed",
      is_error (get_account {|{"account":null}|})
      && is_error
           (get_account {|{"account":null,"requiresOpenaiAuth":"yes"}|})
      && is_error (get_account {|{"account":null,"requiresOpenaiAuth":1}|})
      && is_error
           (get_account {|{"account":null,"requiresOpenaiAuth":null}|}) );
    ( "get_account_numeric_user_id_never_decodes",
      is_error
        (get_account
           {|{"account":null,"userId":1,"requiresOpenaiAuth":true}|})
      && is_error
           (get_account
              {|{"account":null,"userId":true,"requiresOpenaiAuth":true}|}) );
    ( "get_account_forged_inner_account_never_decodes",
      is_error
        (get_account
           {|{"account":{"type":"chatgpt","email":1,"planType":"plus"},"requiresOpenaiAuth":true}|})
      && is_error
           (get_account
              {|{"account":{"type":"chatgpt","planType":1},"requiresOpenaiAuth":true}|})
      && is_error
           (get_account
              {|{"account":{"type":"amazonBedrock","usesCodexManagedCredentials":"yes"},"requiresOpenaiAuth":true}|})
      && is_error
           (get_account
              {|{"account":{"type":"chat_gpt"},"requiresOpenaiAuth":true}|})
      && is_error
           (get_account
              {|{"account":"chatgpt","requiresOpenaiAuth":true}|}) );
    ( "get_account_inner_plan_unknown_folds",
      J.find "account"
        (response_of
           (get_account
              {|{"account":{"type":"chatgpt","planType":"future_plan"},"requiresOpenaiAuth":true}|}))
      = Some
          (parse
             {|{"type":"chatgpt","email":null,"planType":"unknown","workspaceName":null}|}) );
    ( "workspace_routing_override_closed_spellings",
      List.for_all
        (fun override ->
          match
            get_account
              ({|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":|}
              ^ routing_json override ^ "}")
          with
          | Ok _ -> true
          | Error _ -> false)
        [ "NO_CONSTRAINT"; "us"; "us_cr" ]
      && List.for_all
           (fun override ->
             is_error
               (get_account
                  ({|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":|}
                  ^ routing_json override ^ "}")))
           [ "noConstraint"; "no_constraint"; "US"; "us-cr"; "eu" ] );
    ( "workspace_routing_forged_fields_never_decode",
      is_error
        (get_account
           {|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":{"chatgptAccountId":1,"backendOrigin":"https://example.com","accountRoutingOverride":"us"}}|})
      && is_error
           (get_account
              {|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":{"chatgptAccountId":"acct-1","backendOrigin":2,"accountRoutingOverride":"us"}}|})
      && is_error
           (get_account
              {|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":{"chatgptAccountId":"acct-1","backendOrigin":"https://example.com","accountRoutingOverride":1}}|})
      && is_error
           (get_account
              {|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":{"backendOrigin":"https://example.com","accountRoutingOverride":"us"}}|})
      && is_error
           (get_account
              {|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":"us"}|}) );
    ( "get_account_duplicate_known_fields_never_first_win",
      is_error
        (get_account
           {|{"account":null,"requiresOpenaiAuth":true,"requiresOpenaiAuth":false}|})
      && is_error
           (get_account
              {|{"account":null,"account":{"type":"apiKey"},"requiresOpenaiAuth":true}|})
      && is_error
           (get_account
              ({|{"account":null,"requiresOpenaiAuth":true,"workspaceRouting":|}
              ^ routing_json "us" ^ {|,"workspaceRouting":null}|})) );
  ]

(* ---------- envelope level ---------- *)

let checks_envelope =
  [
    ( "client_response_login_account_strict_and_rendered",
      is_error
        (login_client_response
           {|{"type":"chatgpt","loginId":1,"authUrl":"https://example.com/auth"}|})
      && (match
            login_client_response
              {|{"type":"chatgpt","loginId":"login-1","authUrl":"https://example.com/auth"}|}
          with
          | Ok response ->
              C.client_response_method response = "account/login/start"
              && C.client_response_id response = C.Integer_id 7
              && json_eq
                   (response_of
                      (Ok response))
                   (parse
                      {|{"type":"chatgpt","loginId":"login-1","authUrl":"https://example.com/auth"}|})
          | Error _ -> false) );
    ( "client_response_get_account_method_and_forged",
      (match get_account {|{"account":{"type":"apiKey"},"requiresOpenaiAuth":true}|} with
       | Ok response -> C.client_response_method response = "account/read"
       | Error _ -> false)
      && is_error
           (get_account
              {|{"account":{"type":"chatgpt","email":1,"planType":"plus"},"requiresOpenaiAuth":true}|}) );
    ( "account_to_json_same_strictness_as_of_json",
      is_error
        (C.account_to_json
           (parse {|{"type":"chatgpt","email":1,"planType":"plus"}|}))
      && is_error
           (C.account_to_json
              (parse
                 {|{"type":"amazonBedrock","usesCodexManagedCredentials":"yes"}|}))
      && (match
            C.account_to_json
              (parse {|{"type":"chatgpt","planType":"future_plan"}|})
          with
          | Ok v -> J.find "planType" v = Some (J.String "unknown")
          | Error _ -> false) );
    ( "account_response_unknown_fields_ignored_control",
      (match
         account
           {|{"type":"chatgpt","email":null,"planType":"plus","workspaceName":null,"future":1,"future":2}|}
       with
       | Ok v -> J.find "future" v = None
       | Error _ -> false)
      && (match
            login_response
              {|{"type":"chatgpt","loginId":"l","authUrl":"u","future":1}|}
          with
          | Ok v -> J.find "future" v = None
          | Error _ -> false) );
  ]

let checks =
  checks_account @ checks_login_response @ checks_get_account
  @ checks_envelope

(* Zero upstream cases for these response arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict client-response
   constructor so the cluster is reachable on the sub path,
   not only from the selfcheck. *)
let account_response_wire_strict_depth_gate variant id wire =
  C.make_client_response variant id wire

let wiring_registry =
  [
    ("account_of_json", "main");
    ("login_account_response_to_json", "main");
    ("make_client_response", "main");
    ("account_response_wire_strict_depth_gate", "sub");
  ]
