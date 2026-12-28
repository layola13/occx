(* Unit-test transcription round 18: login token-data claims slice
   whose bodies live in this partition
   (codex_config_auth_claims_proxy_routing, round 9 semantic):
   login/src/token_data_tests.rs (14 fns),
   login/src/auth/account_user_id_tests.rs (6 fns, membership
   selection over parse_chatgpt_account_user_id; the CodexAuth
   wrapper arms are pinned at the parse boundary they delegate to),
   protocol/src/auth.rs plan_type_deserializes_raw_aliases (1 fn),
   plus code-derived arms for the untested bodies in the same
   slice (plan display/workspace table, TokenData serde shape,
   managed_session_id, bearer fedramp outcome).  Independent
   caliber: not merged into the 640 registry or any prior series.
   Rest of login/ (auth manager, OAuth session, storage) stays
   with its owning track.

   Lion four-class: pure semantic (claim extraction, plan
   classification, expiration, membership scoping, TokenData
   round-trip); mock IO none; blocked sub-arms only (real
   auth.json storage / CodexAuth construction in the account-user
   wrapper tests -- the parse verdicts they assert are pinned);
   implementation detail (JSON key order on encode, error layout
   beyond typed variant/category).  Negative probes resident,
   fail-open first: an uppercase or unknown plan never becomes a
   known/workspace plan through serde claims, a non-object auth
   namespace or top-level claims value errors instead of silently
   defaulting fedramp/workspace off, duplicate known claim fields
   error instead of first-wins, membership never synthesizes from
   user_id/chatgpt_user_id and never crosses workspaces, legacy
   TokenData never infers OAuth provenance from token claims. *)

module Live = Codex_config.Codex_config_auth_claims_proxy_routing
module TD = Codex_config.Codex_config_token_data_claims
module C = Codex_config.Codex_config_cloud_bundle_delivery

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

(* base64url-no-pad encode, mirroring the upstream fake_jwt helper *)
let b64url bytes =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let n = String.length bytes in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code bytes.[i] in
      let b = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      if i + 2 < n then Buffer.add_char buf alphabet.[c land 63];
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let fake_jwt payload_json =
  b64url {|{"alg":"none","typ":"JWT"}|} ^ "." ^ b64url payload_json
  ^ "." ^ b64url "sig"

let auth_jwt auth_json =
  fake_jwt
    (Printf.sprintf {|{"email":"user@example.com","https://api.openai.com/auth":%s}|}
       auth_json)

let plan_jwt raw = auth_jwt (Printf.sprintf {|{"chatgpt_plan_type":"%s"}|} raw)

let claims jwt =
  match Live.parse_chatgpt_jwt_claims jwt with
  | Ok info -> info
  | Error e -> failwith (Live.id_token_info_error_to_string e)

let plan_display raw = TD.id_token_plan_display (claims (plan_jwt raw))
let plan_raw raw = TD.id_token_plan_raw (claims (plan_jwt raw))
let plan_workspace raw = TD.id_token_is_workspace_account (claims (plan_jwt raw))

let is_data_error = function
  | Error (Live.Id_json (Live.Sj_data, _)) -> true
  | _ -> false

let () =
  (* ---- token_data_tests: plan parsing / display / workspace ---- *)
  check "id_token_info_parses_email_and_plan"
    (let info = claims (plan_jwt "pro") in
     info.Live.email = Some "user@example.com"
     && TD.id_token_plan_display info = Some "Pro (More)");
  check "id_token_info_parses_go_plan"
    (plan_display "go" = Some "Go");
  check "id_token_info_parses_hc_plan_as_enterprise"
    (plan_display "hc" = Some "Enterprise" && plan_workspace "hc"
     && plan_raw "hc" = Some "enterprise");
  check "id_token_info_parses_ent26_plan"
    (plan_display "ent26" = Some "Enterprise"
     && plan_raw "ent26" = Some "ent26" && plan_workspace "ent26");
  check "id_token_info_parses_usage_based_business_plans"
    (plan_display "self_serve_business_usage_based"
     = Some "Self Serve Business Usage Based"
     && plan_raw "self_serve_business_usage_based"
        = Some "self_serve_business_usage_based"
     && plan_workspace "self_serve_business_usage_based"
     && plan_display "enterprise_cbp_usage_based"
        = Some "Enterprise CBP Usage Based"
     && plan_raw "enterprise_cbp_usage_based"
        = Some "enterprise_cbp_usage_based"
     && plan_workspace "enterprise_cbp_usage_based");
  check "id_token_info_parses_enterprise_cbp_automation_plan"
    (plan_display "enterprise_cbp_automation"
     = Some "Enterprise (Automation)"
     && plan_raw "enterprise_cbp_automation"
        = Some "enterprise_cbp_automation"
     && plan_workspace "enterprise_cbp_automation");
  check "id_token_info_parses_self_serve_business_prolite_plan"
    (plan_display "self_serve_business_prolite"
     = Some "Self Serve Business ProLite"
     && plan_raw "self_serve_business_prolite"
        = Some "self_serve_business_prolite"
     && plan_workspace "self_serve_business_prolite");
  check "id_token_info_handles_missing_fields"
    (let info = claims (fake_jwt {|{"sub":"123"}|}) in
     info.Live.email = None
     && TD.id_token_plan_display info = None
     && not (Live.id_token_is_fedramp_account info)
     && not (TD.id_token_is_workspace_account info));
  check "id_token_info_parses_fedramp_account_claim"
    (let info =
       claims
         (auth_jwt
            {|{"chatgpt_account_id":"account-fed","chatgpt_account_is_fedramp":true}|})
     in
     info.Live.chatgpt_account_id = Some "account-fed"
     && Live.id_token_is_fedramp_account info);
  check "jwt_expiration_parses_exp_claim"
    (Live.parse_jwt_expiration (fake_jwt {|{"exp":1700000000}|})
     = Ok (Some 1700000000L));
  check "jwt_expiration_handles_missing_exp"
    (Live.parse_jwt_expiration (fake_jwt {|{"sub":"123"}|}) = Ok None);
  check "jwt_expiration_rejects_malformed_jwt"
    (match Live.parse_jwt_expiration "not-a-jwt" with
     | Error e -> Live.id_token_info_error_to_string e = "invalid ID token format"
     | Ok _ -> false);
  check "workspace_account_detection_matches_workspace_plans"
    (let with_plan p =
       TD.id_token_is_workspace_account
         { Live.id_token_info_default with
           Live.chatgpt_plan_type = Some (Live.Plan_known p) }
     in
     with_plan Live.Plan_business
     && not (with_plan Live.Plan_pro)
     && not (with_plan Live.Plan_prolite));

  (* ---- token_data_tests: legacy TokenData provenance ---- *)
  check "legacy_account_token_record_has_no_inferred_oauth_provenance"
    (let legacy =
       Printf.sprintf
         {|{"id_token":"%s","access_token":"account-access","refresh_token":"account-refresh","account_id":"workspace"}|}
         (fake_jwt {|{"iss":"https://untrusted.example"}|})
     in
     match C.json_parse legacy with
     | Error _ -> false
     | Ok value -> (
         match TD.token_data_of_json value with
         | Error _ -> false
         | Ok tokens ->
             tokens.TD.oauth_provenance = None
             && TD.token_data_to_json tokens = value
             &&
             let tokens =
               { tokens with
                 TD.oauth_provenance =
                   Some
                     { TD.issuer = "https://idp.example";
                       TD.client_id = "codex-client" };
                 TD.login_owner_id = Some "completed-login" }
             in
             TD.token_data_of_json (TD.token_data_to_json tokens) = Ok tokens));

  (* ---- account_user_id_tests at the parse boundary ---- *)
  let member_jwt auth_json =
    fake_jwt
      (Printf.sprintf {|{"https://api.openai.com/auth":%s}|} auth_json)
  in
  let member auth_json account =
    Live.parse_chatgpt_account_user_id (member_jwt auth_json)
      ~account_id:account
  in
  check "account_user_id_comes_from_the_access_token_without_synthesis"
    (member
       {|{"chatgpt_account_user_id":"opaque-membership","chatgpt_account_id":"workspace-a","chatgpt_user_id":"chatgpt-user","user_id":"auth-user"}|}
       "workspace-a"
     = Ok (Some "opaque-membership"));
  check "account_user_id_rejects_missing_malformed_or_unscoped_claims"
    (List.for_all
       (fun auth_json ->
         match member auth_json "workspace-a" with
         | Ok None -> true
         | Error _ -> true (* caller .ok().flatten() *)
         | Ok (Some _) -> false)
       [ "null";
         {|{"user_id":"auth-user","chatgpt_account_id":"workspace-a"}|};
         {|{"chatgpt_user_id":"chatgpt-user","chatgpt_account_id":"workspace-a"}|};
         {|{"chatgpt_account_user_id":null,"chatgpt_account_id":"workspace-a"}|};
         {|{"chatgpt_account_user_id":"","chatgpt_account_id":"workspace-a"}|};
         {|{"chatgpt_account_user_id":" membership ","chatgpt_account_id":"workspace-a"}|};
         {|{"chatgpt_account_user_id":123,"chatgpt_account_id":"workspace-a"}|};
         {|{"chatgpt_account_user_id":"membership"}|};
         {|{"chatgpt_account_user_id":"membership","chatgpt_account_id":"workspace-b"}|};
         {|{"chatgpt_account_user_id":"membership","chatgpt_account_id":123}|} ]
     && List.for_all
          (fun token ->
            match
              Live.parse_chatgpt_account_user_id token
                ~account_id:"workspace-a"
            with
            | Ok None -> true
            | Error _ -> true
            | Ok (Some _) -> false)
          [ "not-a-jwt"; "e30.!.c2ln";
            member_jwt
              {|{"chatgpt_account_user_id":"membership","chatgpt_account_id":"workspace-a"}|}
            ^ ".extra" ]);
  check "account_user_id_requires_a_selected_account"
    (List.for_all
       (fun account ->
         member
           {|{"chatgpt_account_user_id":"membership","chatgpt_account_id":"workspace-a"}|}
           account
         = Ok None)
       [ ""; " workspace-a " ]);
  check "external_account_user_id_must_match_the_selected_workspace"
    (let token =
       member_jwt
         {|{"chatgpt_account_user_id":"membership-a","chatgpt_account_id":"workspace-a"}|}
     in
     Live.parse_chatgpt_account_user_id token ~account_id:"workspace-a"
     = Ok (Some "membership-a")
     && Live.parse_chatgpt_account_user_id token ~account_id:"workspace-b"
        = Ok None);
  check "malformed_account_user_id_does_not_break_ordinary_external_auth"
    (let token =
       member_jwt
         {|{"chatgpt_account_user_id":123,"chatgpt_account_id":"workspace-a","chatgpt_user_id":"chatgpt-user"}|}
     in
     (match Live.parse_chatgpt_account_user_id token ~account_id:"workspace-a" with
      | Ok None -> true
      | Error _ -> true
      | Ok (Some _) -> false)
     &&
     let info = claims token in
     info.Live.chatgpt_user_id = Some "chatgpt-user"
     && info.Live.chatgpt_account_id = Some "workspace-a");
  check "api_key_and_header_auth_do_not_expose_an_account_user_id"
    (* wrapper arm: no token data, so no membership is ever read;
       pinned as the empty-account guard at this boundary *)
    (member
       {|{"chatgpt_account_user_id":"membership","chatgpt_account_id":"workspace-a"}|}
       ""
     = Ok None);

  (* ---- protocol auth: plan_type_deserializes_raw_aliases ---- *)
  check "plan_type_deserializes_raw_aliases"
    (TD.plan_type_of_serde_raw "hc" = Live.Plan_known Live.Plan_enterprise
     && TD.plan_type_of_serde_raw "education" = Live.Plan_known Live.Plan_edu
     && TD.plan_type_of_serde_raw "enterprise_cbp_automation"
        = Live.Plan_known Live.Plan_enterprise_cbp_automation
     && List.for_all
          (fun (raw, known) ->
            Live.plan_type_of_raw_value raw = Live.Plan_known known
            && TD.plan_type_of_serde_raw raw = Live.Plan_known known
            && Live.known_plan_raw_value known = raw)
          [ ("promax", Live.Plan_promax);
            ("hc_consumption", Live.Plan_hc_consumption);
            ("law", Live.Plan_law);
            ("finserv", Live.Plan_finserv);
            ("edu_plus", Live.Plan_edu_plus);
            ("edu_pro", Live.Plan_edu_pro);
            ("sci", Live.Plan_sci);
            ("sci_plus", Live.Plan_sci_plus) ]);

  (* ---- code-derived: full plan display/workspace table ---- *)
  check "plan_display_workspace_table"
    (List.for_all
       (fun (raw, display, workspace) ->
         plan_display raw = Some display && plan_workspace raw = workspace
         && plan_raw raw = Some raw)
       [ ("free", "Free", false); ("plus", "Plus", false);
         ("prolite", "Pro", false); ("promax", "Pro (Max)", false);
         ("team", "Team", true); ("business", "Business", true);
         ("hc_consumption", "Enterprise", true);
         ("law", "Enterprise", true); ("finserv", "Enterprise", true);
         ("enterprise", "Enterprise", true); ("edu", "Edu", true);
         ("edu_plus", "Edu Plus", true); ("edu_pro", "Edu Pro", true);
         ("sci", "Academic Researchers", true);
         ("sci_plus", "Academic Researchers Plus", true) ]
     && plan_display "education" = Some "Edu"
     && plan_raw "education" = Some "edu" && plan_workspace "education");

  (* ---- negative probes: serde plan strictness ---- *)
  check "uppercase_plan_is_unknown_not_known"
    (plan_display "PRO" = Some "PRO" && plan_raw "PRO" = Some "PRO"
     && not (plan_workspace "PRO")
     && plan_display "Enterprise" = Some "Enterprise"
     && not (plan_workspace "Enterprise")
     && plan_display "HC" = Some "HC" && not (plan_workspace "HC")
     (* from_raw_value itself lowercases; only serde claims differ *)
     && Live.plan_type_of_raw_value "PRO" = Live.Plan_known Live.Plan_pro);
  check "unknown_plan_passthrough"
    (plan_display "future_plan" = Some "future_plan"
     && plan_raw "future_plan" = Some "future_plan"
     && not (plan_workspace "future_plan")
     && plan_display "" = Some "" && not (plan_workspace ""));
  check "non_string_plan_is_data_error"
    (is_data_error
       (Live.parse_chatgpt_jwt_claims (auth_jwt {|{"chatgpt_plan_type":7}|}))
     && is_data_error
          (Live.parse_chatgpt_jwt_claims
             (auth_jwt {|{"chatgpt_plan_type":true}|})));

  (* ---- negative probes: namespace / top-level shape ---- *)
  check "non_object_auth_namespace_errors"
    (is_data_error
       (Live.parse_chatgpt_jwt_claims
          (fake_jwt {|{"https://api.openai.com/auth":"yes"}|}))
     && is_data_error
          (Live.parse_chatgpt_jwt_claims
             (fake_jwt {|{"https://api.openai.com/auth":[]}|}))
     && Live.with_bearer_token_outcome ~is_config_server:false
          ~token_present:true
          (fake_jwt {|{"https://api.openai.com/auth":"yes"}|})
        = Live.Bearer_invalid_claims);
  check "non_object_profile_namespace_errors"
    (is_data_error
       (Live.parse_chatgpt_jwt_claims
          (fake_jwt {|{"https://api.openai.com/profile":"x"}|})));
  check "non_object_top_level_claims_error"
    (is_data_error (Live.parse_chatgpt_jwt_claims (fake_jwt {|[]|}))
     && is_data_error (Live.parse_chatgpt_jwt_claims (fake_jwt {|"x"|}))
     && is_data_error (Live.parse_jwt_expiration (fake_jwt {|[]|}))
     && is_data_error
          (Live.parse_chatgpt_account_user_id (fake_jwt {|[]|})
             ~account_id:"workspace-a"));
  check "null_namespaces_are_absent"
    (let info =
       claims
         (fake_jwt
            {|{"email":"a@b.c","https://api.openai.com/profile":null,"https://api.openai.com/auth":null}|})
     in
     info.Live.email = Some "a@b.c"
     && not (Live.id_token_is_fedramp_account info));
  check "duplicate_known_claim_fields_error"
    (is_data_error
       (Live.parse_chatgpt_jwt_claims
          (fake_jwt {|{"email":"a@b.c","email":"d@e.f"}|}))
     && is_data_error
          (Live.parse_chatgpt_jwt_claims
             (auth_jwt
                {|{"chatgpt_account_is_fedramp":true,"chatgpt_account_is_fedramp":false}|}))
     && is_data_error
          (Live.parse_jwt_expiration (fake_jwt {|{"exp":1,"exp":2}|})));
  check "fedramp_null_or_string_errors"
    (is_data_error
       (Live.parse_chatgpt_jwt_claims
          (auth_jwt {|{"chatgpt_account_is_fedramp":null}|}))
     && is_data_error
          (Live.parse_chatgpt_jwt_claims
             (auth_jwt {|{"chatgpt_account_is_fedramp":"yes"}|})));

  (* ---- code-derived: email / user fallback precedence ---- *)
  check "profile_email_fallback_and_precedence"
    ((claims
        (fake_jwt
           {|{"https://api.openai.com/profile":{"email":"p@b.c"}}|}))
       .Live.email
     = Some "p@b.c"
     && (claims
           (fake_jwt
              {|{"email":"t@b.c","https://api.openai.com/profile":{"email":"p@b.c"}}|}))
          .Live.email
        = Some "t@b.c"
     && (claims
           (fake_jwt
              {|{"email":null,"https://api.openai.com/profile":{"email":"p@b.c"}}|}))
          .Live.email
        = Some "p@b.c");
  check "user_id_fallback_and_precedence"
    ((claims (auth_jwt {|{"user_id":"legacy"}|})).Live.chatgpt_user_id
     = Some "legacy"
     && (claims (auth_jwt {|{"chatgpt_user_id":"new","user_id":"legacy"}|}))
          .Live.chatgpt_user_id
        = Some "new"
     && (claims (auth_jwt {|{"chatgpt_user_id":null,"user_id":"legacy"}|}))
          .Live.chatgpt_user_id
        = Some "legacy");

  (* ---- code-derived: expiration bounds ---- *)
  check "expiration_bounds_collapse_to_none"
    (Live.parse_jwt_expiration (fake_jwt {|{"exp":null}|}) = Ok None
     && Live.parse_jwt_expiration (fake_jwt {|{"exp":-1}|}) = Ok (Some (-1L))
     && Live.parse_jwt_expiration (fake_jwt {|{"exp":8210266876799}|})
        = Ok (Some 8210266876799L)
     && Live.parse_jwt_expiration (fake_jwt {|{"exp":8210266876800}|})
        = Ok None
     && Live.parse_jwt_expiration (fake_jwt {|{"exp":-8334601228800}|})
        = Ok (Some (-8334601228800L))
     && Live.parse_jwt_expiration (fake_jwt {|{"exp":-8334601228801}|})
        = Ok None);

  (* ---- negative probes: JWT envelope / base64 ---- *)
  check "jwt_envelope_strictness"
    (Live.parse_chatgpt_jwt_claims "" = Error Live.Id_invalid_format
     && Live.parse_chatgpt_jwt_claims "a..c" = Error Live.Id_invalid_format
     && Live.parse_chatgpt_jwt_claims ".b.c" = Error Live.Id_invalid_format
     && Live.parse_chatgpt_jwt_claims "a.b." = Error Live.Id_invalid_format
     (* fourth segment unchecked on the claims path (upstream quirk),
        rejected on the membership path *)
     && Result.is_ok
          (Live.parse_chatgpt_jwt_claims (fake_jwt {|{}|} ^ ".extra"))
     && Live.parse_chatgpt_account_user_id
          (fake_jwt {|{}|} ^ ".extra")
          ~account_id:"workspace-a"
        = Error Live.Id_invalid_format);
  check "jwt_payload_base64_strictness"
    (match Live.parse_chatgpt_jwt_claims "h.eyJ9=.s" with
     | Error (Live.Id_base64 _) -> true
     | _ -> false)
    ;
  check "jwt_payload_not_json_is_syntax_not_data"
    (match Live.parse_chatgpt_jwt_claims (fake_jwt "not json") with
     | Error (Live.Id_json (Live.Sj_syntax, _)) -> true
     | Error (Live.Id_json (Live.Sj_eof, _)) -> true
     | _ -> false);

  (* ---- code-derived: bearer fedramp outcome ---- *)
  check "bearer_fedramp_outcome_arms"
    (Live.with_bearer_token_outcome ~is_config_server:false
       ~token_present:true
       (auth_jwt {|{"chatgpt_account_is_fedramp":true}|})
     = Live.Bearer_fedramp true
     && Live.with_bearer_token_outcome ~is_config_server:false
          ~token_present:true (auth_jwt {|{}|})
        = Live.Bearer_fedramp false
     && Live.with_bearer_token_outcome ~is_config_server:true
          ~token_present:true
          (auth_jwt {|{"chatgpt_account_is_fedramp":true}|})
        = Live.Bearer_opaque
     && Live.with_bearer_token_outcome ~is_config_server:false
          ~token_present:false "x"
        = Live.Bearer_opaque
     && Live.with_bearer_token_outcome ~is_config_server:false
          ~token_present:true "opaque"
        = Live.Bearer_opaque);

  (* ---- code-derived: TokenData serde shape ---- *)
  check "token_data_serde_shape"
    (let jwt = fake_jwt {|{"sub":"1"}|} in
     let json s = match C.json_parse s with Ok v -> v | Error _ -> assert false in
     (* account_id Option: missing decodes None, encodes null *)
     (match
        TD.token_data_of_json
          (json
             (Printf.sprintf
                {|{"id_token":"%s","access_token":"a","refresh_token":"r"}|}
                jwt))
      with
      | Ok tokens ->
          tokens.TD.account_id = None
          && TD.token_data_to_json tokens
             = json
                 (Printf.sprintf
                    {|{"id_token":"%s","access_token":"a","refresh_token":"r","account_id":null}|}
                    jwt)
      | Error _ -> false)
     (* missing required token fields error, unknown fields ignored *)
     && Result.is_error
          (TD.token_data_of_json
             (json {|{"access_token":"a","refresh_token":"r"}|}))
     && Result.is_error
          (TD.token_data_of_json
             (json
                (Printf.sprintf {|{"id_token":"%s","refresh_token":"r"}|} jwt)))
     && Result.is_ok
          (TD.token_data_of_json
             (json
                (Printf.sprintf
                   {|{"id_token":"%s","access_token":"a","refresh_token":"r","account_id":null,"future":1}|}
                   jwt)))
     (* malformed id_token inside the record errors with its Display *)
     && TD.token_data_of_json
          (json
             {|{"id_token":"not-a-jwt","access_token":"a","refresh_token":"r","account_id":null}|})
        = Error "invalid ID token format"
     (* provenance requires both fields *)
     && Result.is_error
          (TD.token_data_of_json
             (json
                (Printf.sprintf
                   {|{"id_token":"%s","access_token":"a","refresh_token":"r","account_id":null,"oauth_provenance":{"issuer":"i"}}|}
                   jwt))));

  (* ---- code-derived: managed_session_id ---- *)
  check "managed_session_id_arms"
    (let base =
       { TD.id_token =
           { Live.id_token_info_default with
             Live.chatgpt_user_id = Some "user-1" };
         TD.access_token = "a"; TD.refresh_token = "r";
         TD.oauth_provenance = None; TD.login_owner_id = None;
         TD.account_id = Some "workspace-a" }
     in
     TD.managed_session_id base = Some "user-1"
     && TD.managed_session_id
          { base with TD.login_owner_id = Some "owner-1" }
        = Some "owner-1"
     && TD.managed_session_id { base with TD.login_owner_id = Some "" }
        = Some "user-1"
     && TD.managed_session_id
          { base with
            TD.id_token =
              { Live.id_token_info_default with
                Live.chatgpt_user_id = Some "" };
            TD.login_owner_id = Some "owner-1" }
        = None
     && TD.managed_session_id
          { base with TD.id_token = Live.id_token_info_default }
        = None);

  (* ---- serialize/deserialize id_token round-trip ---- *)
  check "id_token_serialize_round_trip"
    (let jwt = plan_jwt "plus" in
     match Live.deserialize_id_token jwt with
     | Ok info ->
         Live.serialize_id_token info = jwt
         && TD.id_token_plan_display info = Some "Plus"
     | Error _ -> false)
    ;
  check "id_token_deserialize_error_wording"
    (Live.deserialize_id_token "not-a-jwt"
     = Error "invalid ID token format");

  Printf.printf "token-data series: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
