(* Completeness deepening round 73 (2026-12-26):
   backend-client types/usage wire serde strictness execution
  本体, semantic 1:1 at 52baeae.  Upstream shape:
   backend-client/src/types.rs (reset credits, workspace
   messages, user settings, voice settings, consume code,
   AccountEntry/accounts-check, token-usage profile, the
   flattened RateLimitStatusWithResetCredits wrapper) and
   client/{profile,plan_history,gateway_organization_messages,
   chatgpt_turn_cost,task_usage,thread_usage,turn_usage,
   statsig}.rs.  Earlier rounds left this decoder requiring
   Option keys serde derive defaults to None, missing
   duplicate-field checks in the usage/profile/plan/gateway
   decoders, accepting OCaml number spellings (hex,
   underscore, leading zero, leading plus) for i64/u64/f64,
   absorbing unknown plan SKUs to None instead of the
   untagged Unknown arm, keeping the first duplicate
   accounts-map key instead of HashMap last-wins, accepting
   out-of-i32/underscore TaskCredits exponents, and reading
   the rate-limit wrapper fail-open with no strict decoder
   (likewise the turn-costs response wrappers).  All fixed in
   Codex_provider_backend_types_usage_wire_semantics; this
   module executes it with negative probes.  Upstream
   leniency is preserved where it exists: unknown fields are
   ignored, unknown workspace-message/invocation/dimension
   spellings collapse through other arms, malformed plan SKU
   values absorb to None, and the upsell value is raw.
   Overlap registered only: the analytics response arm still
   validates JSON shape only (typed models are the round-72
   OpenAPI surface); nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module X = Codex_provider_backend_types_usage_wire_semantics
module J = Codex_json

let set_on name value = function
  | J.Obj fields ->
      J.Obj ((name, value) :: List.filter (fun (k, _) -> k <> name) fields)
  | other -> other

let add_on name value = function
  | J.Obj fields -> J.Obj (fields @ [ (name, value) ])
  | other -> other

let drop_on name fields =
  J.Obj (List.filter (fun (k, _) -> k <> name) fields)

let ok r = Result.is_ok r
let err r = Result.is_error r

let summary_fields = [ ("available_count", J.int 3) ]
let summary = J.obj summary_fields

let credit_fields =
  [
    ("id", J.str "c1"); ("reset_type", J.str "weekly");
    ("status", J.str "available"); ("granted_at", J.str "2026-01-01");
    ("expires_at", J.null); ("title", J.str "Reset");
    ("description", J.null);
  ]

let credit = J.obj credit_fields

let credits_details =
  J.obj [ ("credits", J.arr [ credit ]); ("available_count", J.int 1) ]

let ws_message_fields =
  [
    ("message_id", J.str "m1"); ("message_type", J.str "headline");
    ("message_body", J.str "Body"); ("created_at", J.str "2026-01-01");
    ("archived_at", J.null);
  ]

let ws_message = J.obj ws_message_fields

let voice_option_fields =
  [
    ("voice", J.str "v1"); ("name", J.str "Voice");
    ("description", J.null); ("accent", J.null); ("preview_url", J.null);
  ]

let voice_option = J.obj voice_option_fields

let voice_settings =
  J.obj [ ("selected", J.str "v1"); ("voices", J.arr [ voice_option ]) ]

let account_fields =
  [
    ("id", J.str "a1"); ("can_access_with_session", J.bool true);
    ("sso_connection_name", J.null);
    ("workspace_backend_origin", J.str "https://gov.chatgpt.com");
    ("account_routing_override", J.null); ("plan_type", J.str "plus");
  ]

let account = J.obj account_fields

let map_entry id name =
  J.obj
    [
      ( "account",
        J.obj [ ("account_id", J.str id); ("name", J.str name) ] );
      ("can_access_with_session", J.bool true);
      ("sso_connection_name", J.null);
    ]

let accounts_map entries ordering =
  J.obj
    [
      ("accounts", J.obj entries);
      ("account_ordering", J.arr (List.map J.str ordering));
    ]

let stats_fields =
  [
    ("lifetime_tokens", J.int 100); ("peak_daily_tokens", J.null);
    ( "daily_usage_buckets",
      J.arr
        [ J.obj [ ("start_date", J.str "2026-01-01"); ("tokens", J.int 5) ] ]
    );
  ]

let stats = J.obj stats_fields

let profile =
  J.obj
    [
      ( "profile",
        J.obj [ ("display_name", J.str "Ada"); ("username", J.null) ] );
      ("metadata", J.obj [ ("stats_as_of", J.str "2026-01-01") ]);
      ( "stats",
        J.obj
          (stats_fields
          @ [
              ("fast_mode_usage_percentage", J.Num "12.5");
              ("unique_skills_used", J.int 2);
              ( "top_invocations",
                J.arr
                  [
                    J.obj
                      [
                        ("type", J.str "plugin");
                        ("plugin_name", J.str "p");
                        ("usage_count", J.int 3);
                      ];
                  ] );
            ]) );
    ]

let plan_period_fields =
  [
    ("id", J.str "p1"); ("window_minutes", J.int 10080);
    ("plan_type", J.str "plus"); ("starts_at", J.str "2026-01-01");
    ("ends_at", J.str "2026-01-08"); ("accounting_complete", J.bool true);
    ("used_basis_points", J.Num "250.5");
    ( "breakdowns",
      J.arr
        [
          J.obj
            [
              ("dimension", J.str "model");
              ( "rows",
                J.arr
                  [
                    J.obj
                      [
                        ("key", J.str "gpt-x");
                        ("basis_points", J.Num "250.5");
                      ];
                  ] );
            ];
        ] );
  ]

let plan_period = J.obj plan_period_fields

let plan_history =
  J.obj
    [
      ("coverage_complete", J.bool true);
      ("periods", J.arr [ plan_period ]);
    ]

let gateway_message_fields =
  [
    ("message_id", J.str "g1"); ("message_body", J.str "Hi");
    ("created_at", J.int 123); ("archived_at", J.null);
  ]

let gateway =
  J.obj
    [
      ("scope_id", J.str "org1");
      ("messages", J.arr [ J.obj gateway_message_fields ]);
    ]

let turn_cost_fields =
  [
    ("turn_id", J.str "t1"); ("model", J.str "gpt-x");
    ("estimated_usage_usd_micros", J.int 5);
    ("native_usage_usd_micros", J.int 2);
    ("settled_response_ids", J.arr [ J.str "r1" ]);
  ]

let turn_cost = J.obj turn_cost_fields

let task_thread_fields =
  [
    ("thread_id", J.str "a"); ("data_status", J.str "available");
    ("usage_source", J.str "backend");
    ("five_hour_limit_percent", J.Num "12.5");
    ("balance_usage_credits", J.str "1.25");
    ( "groups",
      J.arr
        [
          J.obj
            [
              ("model", J.str "gpt-x");
              ("weekly_limit_percent", J.Num "3.5");
              ("balance_usage_credits", J.null);
            ];
        ] );
  ]

let task_thread = J.obj task_thread_fields

let task_response threads =
  J.obj [ ("threads", J.arr threads) ]

let thread_row_fields =
  [
    ("thread_id", J.str "a");
    ("estimated_usage_credits_micros", J.int 7);
    ( "groups",
      J.arr
        [
          J.obj
            [
              ("model", J.str "gpt-x");
              ("estimated_usage_credits_micros", J.int 7);
            ];
        ] );
  ]

let thread_row = J.obj thread_row_fields

let api_cost_fields =
  [
    ("turn_id", J.str "t1"); ("status", J.str "priced");
    ("total_usd", J.str "0.01"); ("event_count", J.int 2);
    ( "responses",
      J.arr
        [ J.obj [ ("response_id", J.str "r1"); ("total_usd", J.str "0.01") ] ]
    );
    ("model", J.str "gpt-x");
  ]

let api_cost = J.obj api_cost_fields

let window =
  J.obj
    [
      ("used_percent", J.int 10); ("limit_window_seconds", J.int 3600);
      ("reset_after_seconds", J.int 60); ("reset_at", J.int 123);
    ]

let details =
  J.obj
    [
      ("allowed", J.bool true); ("limit_reached", J.bool false);
      ("primary_window", window); ("secondary_window", J.null);
    ]

let additional_fields =
  [
    ("limit_name", J.str "weekly"); ("metered_feature", J.str "codex");
    ("rate_limit", details); ("normal_model_slug", J.str "gpt-x");
  ]

let status_fields =
  [
    ("plan_type", J.str "plus"); ("rate_limit", details);
    ("additional_rate_limits", J.arr [ J.obj additional_fields ]);
    ("rate_limit_reset_credits", summary);
    ("account_id", J.str "a1"); ("user_id", J.str "u1");
    ("rate_limit_upsell", J.obj [ ("banner", J.str "hi") ]);
  ]

let status = J.obj status_fields

let account_plan json =
  match X.account_entry_of_json json with
  | Ok e -> e.X.plan_type
  | Error _ -> Some "<error>"

let probes =
  [
    ("summary valid", ok (X.reset_credits_summary_of_json summary));
    ( "summary missing count rejected",
      err (X.reset_credits_summary_of_json (J.obj [])) );
    ( "summary fraction rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "1.5") summary)) );
    ( "summary exponent rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "1e2") summary)) );
    ( "summary hex spelling rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "0x3") summary)) );
    ( "summary underscore spelling rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "1_0") summary)) );
    ( "summary leading zero rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "03") summary)) );
    ( "summary leading plus rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "+3") summary)) );
    ( "summary i64 max kept",
      ok
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "9223372036854775807") summary)) );
    ( "summary i64 overflow rejected",
      err
        (X.reset_credits_summary_of_json
           (set_on "available_count" (J.Num "9223372036854775808") summary)) );
    ( "summary duplicate rejected",
      err
        (X.reset_credits_summary_of_json
           (add_on "available_count" (J.int 4) summary)) );
    ("credit valid", ok (X.reset_credit_details_of_json credit));
    ( "credit options missing valid",
      ok
        (X.reset_credit_details_of_json
           (drop_on "expires_at" credit_fields
           |> fun j ->
           match j with
           | J.Obj f -> drop_on "title" f
           | other -> other)) );
    ( "credit option wrong type rejected",
      err
        (X.reset_credit_details_of_json
           (set_on "title" (J.int 1) credit)) );
    ( "credit missing id rejected",
      err (X.reset_credit_details_of_json (drop_on "id" credit_fields)) );
    ( "credit duplicate title rejected",
      err
        (X.reset_credit_details_of_json
           (add_on "title" J.null credit)) );
    ("credits details valid", ok (X.reset_credits_details_of_json credits_details));
    ( "credits details non array rejected",
      err
        (X.reset_credits_details_of_json
           (set_on "credits" (J.obj []) credits_details)) );
    ( "credits details malformed item rejected",
      err
        (X.reset_credits_details_of_json
           (set_on "credits" (J.arr [ J.obj [] ]) credits_details)) );
    ( "workspace messages missing valid",
      X.workspace_messages_response_of_json (J.obj []) = Ok [] );
    ( "workspace messages null rejected",
      err
        (X.workspace_messages_response_of_json
           (J.obj [ ("messages", J.null) ])) );
    ( "workspace message unknown type absorbed",
      match
        X.workspace_messages_response_of_json
          (J.obj
             [
               ( "messages",
                 J.arr [ set_on "message_type" (J.str "future") ws_message ] );
             ])
      with
      | Ok [ m ] -> m.X.message_type = X.Unknown_message_type
      | _ -> false );
    ( "workspace message missing body rejected",
      err (X.workspace_message_of_json (drop_on "message_body" ws_message_fields)) );
    ( "workspace message created wrong type rejected",
      err
        (X.workspace_message_of_json
           (set_on "created_at" (J.int 1) ws_message)) );
    ( "workspace message duplicate id rejected",
      err
        (X.workspace_message_of_json
           (add_on "message_id" (J.str "m2") ws_message)) );
    ( "user settings missing disabled",
      X.user_settings_of_json (J.obj []) = Ok false );
    ( "user settings null rejected",
      err
        (X.user_settings_of_json
           (J.obj [ ("commit_attribution_enabled", J.null) ])) );
    ( "user settings duplicate rejected",
      err
        (X.user_settings_of_json
           (J.obj
              [
                ("commit_attribution_enabled", J.bool true);
                ("commit_attribution_enabled", J.bool false);
              ])) );
    ("voice settings valid", ok (X.voice_settings_of_json voice_settings));
    ( "voice optionals missing valid",
      ok
        (X.voice_settings_of_json
           (J.obj
              [
                ("selected", J.str "v1");
                ("voices", J.arr [ J.obj [ ("voice", J.str "v1") ] ]);
              ])) );
    ( "voice selected missing rejected",
      err
        (X.voice_settings_of_json
           (drop_on "selected"
              [ ("selected", J.str "v1"); ("voices", J.arr []) ])) );
    ( "voice name wrong type rejected",
      err
        (X.voice_option_of_json (set_on "name" (J.int 1) voice_option)) );
    ( "consume reset kept",
      X.consume_response_of_json
        (J.obj [ ("code", J.str "reset"); ("windows_reset", J.int 2) ])
      = Ok (X.Reset, 2L) );
    ( "consume windows missing defaults zero",
      X.consume_response_of_json (J.obj [ ("code", J.str "no_credit") ])
      = Ok (X.No_credit, 0L) );
    ( "consume unknown code rejected",
      err
        (X.consume_response_of_json (J.obj [ ("code", J.str "future") ])) );
    ( "consume windows null rejected",
      err
        (X.consume_response_of_json
           (J.obj [ ("code", J.str "reset"); ("windows_reset", J.null) ])) );
    ( "consume duplicate code rejected",
      err
        (X.consume_response_of_json
           (J.obj [ ("code", J.str "reset"); ("code", J.str "no_credit") ])) );
    ( "account id only valid",
      ok (X.account_entry_of_json (J.obj [ ("id", J.str "a1") ])) );
    ( "account missing id rejected",
      err (X.account_entry_of_json (drop_on "id" account_fields)) );
    ( "account alias switching kept",
      match
        X.account_entry_of_json
          (J.obj [ ("id", J.str "a1"); ("enableAccountSwitching", J.bool true) ])
      with
      | Ok e -> e.X.enable_account_switching = Some true
      | Error _ -> false );
    ( "account alias canonical duplicate rejected",
      err
        (X.account_entry_of_json
           (J.obj
              [
                ("id", J.str "a1");
                ("enable_account_switching", J.bool true);
                ("enableAccountSwitching", J.bool false);
              ])) );
    ( "account can access missing none",
      match X.account_entry_of_json (J.obj [ ("id", J.str "a1") ]) with
      | Ok e -> e.X.can_access_with_session = None
      | Error _ -> false );
    ( "account can access wrong type rejected",
      err
        (X.account_entry_of_json
           (set_on "can_access_with_session" (J.str "yes") account)) );
    ( "account plan unknown arm kept",
      account_plan (set_on "plan_type" (J.str "bogus") account)
      = Some "bogus" );
    ( "account plan hc canonicalized",
      account_plan (set_on "plan_type" (J.str "hc") account)
      = Some "enterprise" );
    ( "account plan education canonicalized",
      account_plan (set_on "plan_type" (J.str "education") account)
      = Some "edu" );
    ( "account plan promax kept",
      account_plan (set_on "plan_type" (J.str "promax") account)
      = Some "promax" );
    ( "account plan uppercase unknown raw kept",
      account_plan (set_on "plan_type" (J.str "PLUS") account)
      = Some "PLUS" );
    ( "account plan number absorbed none",
      account_plan (set_on "plan_type" (J.int 1) account) = None );
    ( "account plan null absorbed none",
      account_plan (set_on "plan_type" J.null account) = None );
    ( "account structure missing empty",
      match X.account_entry_of_json (J.obj [ ("id", J.str "a1") ]) with
      | Ok e -> e.X.structure = ""
      | Error _ -> false );
    ( "account structure number rejected",
      err
        (X.account_entry_of_json
           (add_on "structure" (J.int 1) account)) );
    ( "account deactivated string rejected",
      err
        (X.account_entry_of_json
           (add_on "is_deactivated" (J.str "yes") account)) );
    ( "account duplicate id rejected",
      err (X.account_entry_of_json (add_on "id" (J.str "a2") account)) );
    ( "accounts check empty inventory complete",
      match X.accounts_check_of_json (J.obj []) with
      | Ok c -> c.X.inventory_complete && c.X.accounts = []
      | Error _ -> false );
    ( "accounts check list valid",
      match
        X.accounts_check_of_json
          (J.obj [ ("accounts", J.arr [ account ]) ])
      with
      | Ok c -> c.X.inventory_complete && List.length c.X.accounts = 1
      | Error _ -> false );
    ( "accounts check list malformed rejected",
      err
        (X.accounts_check_of_json
           (J.obj [ ("accounts", J.arr [ J.obj [] ]) ])) );
    ( "accounts check accounts null rejected",
      err (X.accounts_check_of_json (J.obj [ ("accounts", J.null) ])) );
    ( "accounts check ordering null rejected",
      err
        (X.accounts_check_of_json (J.obj [ ("account_ordering", J.null) ])) );
    ( "accounts check duplicate accounts rejected",
      err
        (X.accounts_check_of_json
           (J.obj [ ("accounts", J.arr []); ("accounts", J.arr []) ])) );
    ( "accounts map valid inventory",
      match
        X.accounts_check_of_json
          (accounts_map [ ("a1", map_entry "a1" "One") ] [ "a1" ])
      with
      | Ok c -> c.X.inventory_complete && List.length c.X.accounts = 1
      | Error _ -> false );
    ( "accounts map omitted member incomplete",
      match
        X.accounts_check_of_json
          (accounts_map
             [ ("a1", map_entry "a1" "One"); ("a2", map_entry "a2" "Two") ]
             [ "a1" ])
      with
      | Ok c -> not c.X.inventory_complete
      | Error _ -> false );
    ( "accounts map missing account id incomplete not error",
      match
        X.accounts_check_of_json
          (accounts_map
             [
               ( "a1",
                 J.obj
                   [
                     ("account", J.obj []);
                     ("can_access_with_session", J.bool true);
                   ] );
             ]
             [ "a1" ])
      with
      | Ok c -> not c.X.inventory_complete && c.X.accounts = []
      | Error _ -> false );
    ( "accounts map duplicate key last wins",
      match
        X.accounts_check_of_json
          (accounts_map
             [ ("a1", map_entry "a1" "First"); ("a1", map_entry "a1" "Last") ]
             [ "a1" ])
      with
      | Ok c -> (
          match c.X.accounts with
          | [ e ] -> e.X.account_name = Some "Last"
          | _ -> false)
      | Error _ -> false );
    ( "accounts map duplicate key malformed first rejected",
      err
        (X.accounts_check_of_json
           (accounts_map
              [ ("a1", J.obj []); ("a1", map_entry "a1" "Last") ]
              [ "a1" ])) );
    ( "accounts map ordering duplicate incomplete",
      match
        X.accounts_check_of_json
          (accounts_map [ ("a1", map_entry "a1" "One") ] [ "a1"; "a1" ])
      with
      | Ok c -> not c.X.inventory_complete
      | Error _ -> false );
    ( "accounts map missing account rejected",
      err
        (X.accounts_check_of_json
           (accounts_map [ ("a1", J.obj []) ] [ "a1" ])) );
    ( "accounts map inner duplicate account id rejected",
      err
        (X.accounts_check_of_json
           (accounts_map
              [
                ( "a1",
                  J.obj
                    [
                      ( "account",
                        J.obj
                          [
                            ("account_id", J.str "a1");
                            ("account_id", J.str "a1");
                          ] );
                    ] );
              ]
              [ "a1" ])) );
    ( "token profile empty stats valid",
      ok
        (X.token_usage_profile_of_json
           (J.obj [ ("stats", J.obj []) ])) );
    ( "token profile missing stats rejected",
      err (X.token_usage_profile_of_json (J.obj [])) );
    ( "token stats duplicate lifetime rejected",
      err
        (X.token_usage_profile_of_json
           (J.obj
              [
                ( "stats",
                  add_on "lifetime_tokens" (J.int 1) stats );
              ])) );
    ( "token bucket missing tokens rejected",
      err
        (X.token_usage_profile_of_json
           (J.obj
              [
                ( "stats",
                  J.obj
                    [
                      ( "daily_usage_buckets",
                        J.arr
                          [ J.obj [ ("start_date", J.str "2026-01-01") ] ] );
                    ] );
              ])) );
    ( "token lifetime hex rejected",
      err
        (X.token_usage_profile_of_json
           (J.obj
              [
                ( "stats",
                  set_on "lifetime_tokens" (J.Num "0x10") stats );
              ])) );
    ("profile valid", ok (X.account_profile_of_json profile));
    ( "profile identity missing valid",
      match
        X.account_profile_of_json (J.obj [ ("stats", J.obj []) ])
      with
      | Ok p -> p.X.profile_identity = None && p.X.profile_metadata = None
      | Error _ -> false );
    ( "profile identity duplicate rejected",
      err
        (X.account_profile_of_json
           (J.obj
              [
                ( "profile",
                  J.obj
                    [
                      ("display_name", J.str "A");
                      ("display_name", J.str "B");
                    ] );
                ("stats", J.obj []);
              ])) );
    ( "profile stats duplicate total threads rejected",
      err
        (X.account_profile_of_json
           (J.obj
              [
                ( "stats",
                  J.obj
                    [
                      ("total_threads", J.int 1);
                      ("total_threads", J.int 2);
                    ] );
              ])) );
    ( "profile percentage inf spelling rejected",
      err
        (X.account_profile_of_json
           (J.obj
              [
                ( "stats",
                  J.obj
                    [ ("fast_mode_usage_percentage", J.Num "inf") ] );
              ])) );
    ( "profile unique skills negative rejected",
      err
        (X.account_profile_of_json
           (J.obj
              [
                ( "stats",
                  J.obj [ ("unique_skills_used", J.int (-1)) ] );
              ])) );
    ( "profile invocation unknown kind absorbed",
      ok
        (X.profile_invocation_of_json
           (J.obj [ ("type", J.str "future") ])) );
    ( "profile invocation duplicate type rejected",
      err
        (X.profile_invocation_of_json
           (J.obj [ ("type", J.str "plugin"); ("type", J.str "skill") ])) );
    ( "plan history minimal approximate true",
      match X.plan_limit_history_of_json plan_history with
      | Ok h -> h.X.approximate && h.X.data_as_of = None
      | Error _ -> false );
    ( "plan history approximate null rejected",
      err
        (X.plan_limit_history_of_json
           (add_on "approximate" J.null plan_history)) );
    ( "plan history coverage missing rejected",
      err
        (X.plan_limit_history_of_json
           (J.obj [ ("periods", J.arr []) ])) );
    ( "plan history boundary overflow rejected",
      err
        (X.plan_limit_history_of_json
           (add_on "boundary_tolerance_seconds" (J.Num "4294967296")
              plan_history)) );
    ( "plan period duplicate id rejected",
      err
        (X.plan_limit_history_of_json
           (set_on "periods"
              (J.arr [ add_on "id" (J.str "p2") plan_period ])
              plan_history)) );
    ( "plan period used basis missing valid",
      ok
        (X.plan_limit_history_of_json
           (set_on "periods"
              (J.arr [ drop_on "used_basis_points" plan_period_fields ])
              plan_history)) );
    ( "plan breakdown unknown dimension absorbed",
      ok
        (X.plan_limit_history_of_json
           (set_on "periods"
              (J.arr
                 [
                   set_on "breakdowns"
                     (J.arr
                        [
                          J.obj
                            [
                              ("dimension", J.str "future");
                              ("rows", J.arr []);
                            ];
                        ])
                     plan_period;
                 ])
              plan_history)) );
    ( "plan breakdown duplicate dimension rejected",
      err
        (X.plan_limit_history_of_json
           (set_on "periods"
              (J.arr
                 [
                   set_on "breakdowns"
                     (J.arr
                        [
                          J.obj
                            [
                              ("dimension", J.str "model");
                              ("dimension", J.str "surface");
                              ("rows", J.arr []);
                            ];
                        ])
                     plan_period;
                 ])
              plan_history)) );
    ( "plan row duplicate key rejected",
      err
        (X.plan_limit_history_of_json
           (set_on "periods"
              (J.arr
                 [
                   set_on "breakdowns"
                     (J.arr
                        [
                          J.obj
                            [
                              ("dimension", J.str "model");
                              ( "rows",
                                J.arr
                                  [
                                    J.obj
                                      [
                                        ("key", J.str "a");
                                        ("key", J.str "b");
                                        ("basis_points", J.int 1);
                                      ];
                                  ] );
                            ];
                        ])
                     plan_period;
                 ])
              plan_history)) );
    ("gateway valid", ok (X.gateway_messages_of_json gateway));
    ( "gateway archived missing valid",
      ok
        (X.gateway_messages_of_json
           (set_on "messages"
              (J.arr [ drop_on "archived_at" gateway_message_fields ])
              gateway)) );
    ( "gateway message duplicate created rejected",
      err
        (X.gateway_messages_of_json
           (set_on "messages"
              (J.arr
                 [
                   add_on "created_at" (J.int 124)
                     (J.obj gateway_message_fields);
                 ])
              gateway)) );
    ( "statsig payload duplicate rejected",
      err
        (X.statsig_payload_of_json
           (J.obj
              [ ("statsigPayload", J.str "a"); ("statsigPayload", J.str "b") ])) );
    ( "turn cost id only legacy native",
      match
        X.chatgpt_turn_cost_of_json (J.obj [ ("turn_id", J.str "t1") ])
      with
      | Ok c ->
          c.X.native_usage_usd_micros = Some 0L
          && c.X.cost_model = None
          && X.visible_total_usd_micros c = None
      | Error _ -> false );
    ( "turn cost explicit null native kept",
      match
        X.chatgpt_turn_cost_of_json
          (set_on "native_usage_usd_micros" J.null turn_cost)
      with
      | Ok c -> c.X.native_usage_usd_micros = None
      | Error _ -> false );
    ( "turn cost estimated hex rejected",
      err
        (X.chatgpt_turn_cost_of_json
           (set_on "estimated_usage_usd_micros" (J.Num "0x5") turn_cost)) );
    ( "turn cost settled non string rejected",
      err
        (X.chatgpt_turn_cost_of_json
           (set_on "settled_response_ids" (J.arr [ J.int 1 ]) turn_cost)) );
    ( "turn cost duplicate turn rejected",
      err
        (X.chatgpt_turn_cost_of_json
           (add_on "turn_id" (J.str "t2") turn_cost)) );
    ( "turn costs response valid",
      ok
        (X.turn_costs_response_of_json
           (J.obj
              [
                ( "threads",
                  J.arr
                    [
                      J.obj
                        [
                          ("thread_id", J.str "a");
                          ("turns", J.arr [ turn_cost ]);
                        ];
                    ] );
              ])) );
    ( "turn costs response missing threads rejected",
      err (X.turn_costs_response_of_json (J.obj [])) );
    ( "turn costs response duplicate threads rejected",
      err
        (X.turn_costs_response_of_json
           (J.obj [ ("threads", J.arr []); ("threads", J.arr []) ])) );
    ( "turn costs thread duplicate id rejected",
      err
        (X.turn_costs_response_of_json
           (J.obj
              [
                ( "threads",
                  J.arr
                    [
                      J.obj
                        [
                          ("thread_id", J.str "a");
                          ("thread_id", J.str "b");
                          ("turns", J.arr []);
                        ];
                    ] );
              ])) );
    ( "task usage minimal thread valid",
      ok
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [
                J.obj
                  [
                    ("thread_id", J.str "a");
                    ("data_status", J.str "partial");
                    ("usage_source", J.str "backend");
                    ("groups", J.arr []);
                  ];
              ])) );
    ( "task usage duplicate data as of rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (J.obj
              [
                ("data_as_of", J.str "x"); ("data_as_of", J.str "y");
                ("threads", J.arr [ task_thread ]);
              ])) );
    ( "task usage thread duplicate id rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response [ add_on "thread_id" (J.str "a") task_thread ])) );
    ( "task usage flattened duplicate balance rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [ add_on "balance_usage_credits" (J.str "2") task_thread ])) );
    ( "task usage balance invalid decimal rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [ set_on "balance_usage_credits" (J.str "1.2.3") task_thread ])) );
    ( "task credits exponent i32 overflow rejected",
      not (X.task_credits_valid "1e3000000000") );
    ( "task credits exponent underscore rejected",
      not (X.task_credits_valid "1e1_0") );
    ( "task credits exponent hex rejected",
      not (X.task_credits_valid "1e0x10") );
    ( "task usage percentage string rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [
                set_on "five_hour_limit_percent" (J.str "12") task_thread;
              ])) );
    ( "task usage percentage inf spelling rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [
                set_on "five_hour_limit_percent" (J.Num "inf") task_thread;
              ])) );
    ( "task usage group duplicate model rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [
                set_on "groups"
                  (J.arr
                     [
                       J.obj
                         [
                           ("model", J.str "a"); ("model", J.str "b");
                         ];
                     ])
                  task_thread;
              ])) );
    ( "task usage status unknown rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response
              [ set_on "data_status" (J.str "future") task_thread ])) );
    ( "task usage groups missing rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "a" ]
           (task_response [ drop_on "groups" task_thread_fields ])) );
    ( "task usage unexpected root rejected",
      err
        (X.task_usage_response_of_json ~requested_roots:[ "b" ]
           (task_response [ task_thread ])) );
    ( "thread usage row minimal valid",
      ok
        (X.thread_usage_response_of_json ~requested:[ "a" ]
           (J.obj [ ("threads", J.arr [ thread_row ]) ])) );
    ( "thread usage credits null filtered",
      match
        X.thread_usage_response_of_json ~requested:[ "a" ]
          (J.obj
             [
               ( "threads",
                 J.arr
                   [
                     set_on "estimated_usage_credits_micros" J.null
                       thread_row;
                   ] );
             ])
      with
      | Ok [] -> true
      | _ -> false );
    ( "thread usage duplicate threads rejected",
      err
        (X.thread_usage_response_of_json ~requested:[ "a" ]
           (J.obj [ ("threads", J.arr []); ("threads", J.arr []) ])) );
    ( "thread usage row duplicate id rejected",
      err
        (X.thread_usage_response_of_json ~requested:[ "a" ]
           (J.obj
              [
                ( "threads",
                  J.arr [ add_on "thread_id" (J.str "a") thread_row ] );
              ])) );
    ( "thread usage group duplicate model rejected",
      err
        (X.thread_usage_group_of_json
           (J.obj
              [
                ("model", J.str "a"); ("model", J.str "b");
                ("estimated_usage_credits_micros", J.int 1);
              ])) );
    ( "thread usage group credits missing rejected",
      err
        (X.thread_usage_group_of_json
           (J.obj [ ("model", J.str "gpt-x") ])) );
    ( "api key cost minimal valid",
      ok
        (X.api_key_turn_cost_of_json
           (J.obj [ ("turn_id", J.str "t1"); ("status", J.str "pending") ])) );
    ( "api key status unknown rejected",
      err
        (X.api_key_turn_cost_of_json
           (set_on "status" (J.str "future") api_cost)) );
    ( "api key status uppercase rejected",
      err
        (X.api_key_turn_cost_of_json
           (set_on "status" (J.str "PRICED") api_cost)) );
    ( "api key event count negative rejected",
      err
        (X.api_key_turn_cost_of_json
           (set_on "event_count" (J.int (-1)) api_cost)) );
    ( "api key event count leading zero rejected",
      err
        (X.api_key_turn_cost_of_json
           (set_on "event_count" (J.Num "02") api_cost)) );
    ( "api key response duplicate id rejected",
      err
        (X.api_key_turn_cost_of_json
           (set_on "responses"
              (J.arr
                 [
                   J.obj
                     [
                       ("response_id", J.str "r1");
                       ("response_id", J.str "r2");
                       ("total_usd", J.str "0.01");
                     ];
                 ])
              api_cost)) );
    ( "api key duplicate status rejected",
      err
        (X.api_key_turn_cost_of_json
           (add_on "status" (J.str "pending") api_cost)) );
    ( "api key response wrapper valid",
      ok
        (X.api_key_turn_costs_response_of_json
           (J.obj [ ("turns", J.arr [ api_cost ]) ])) );
    ( "api key response wrapper missing turns rejected",
      err (X.api_key_turn_costs_response_of_json (J.obj [])) );
    ( "status wrapper full valid",
      ok (X.rate_limit_status_with_reset_credits_of_json status) );
    ( "status wrapper plan only valid",
      ok
        (X.rate_limit_status_with_reset_credits_of_json
           (J.obj [ ("plan_type", J.str "plus") ])) );
    ( "status wrapper missing plan rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (drop_on "plan_type" status_fields)) );
    ( "status wrapper duplicate plan rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (add_on "plan_type" (J.str "free") status)) );
    ( "status wrapper duplicate account rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (add_on "account_id" (J.str "a2") status)) );
    ( "status wrapper slug missing valid",
      ok
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "additional_rate_limits"
              (J.arr [ drop_on "normal_model_slug" additional_fields ])
              status)) );
    ( "status wrapper slug wrong type rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "additional_rate_limits"
              (J.arr
                 [ set_on "normal_model_slug" (J.int 1) (J.obj additional_fields) ])
              status)) );
    ( "status wrapper additional malformed rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "additional_rate_limits"
              (J.arr [ J.obj [ ("normal_model_slug", J.str "gpt-x") ] ])
              status)) );
    ( "status wrapper additional duplicate slug rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "additional_rate_limits"
              (J.arr
                 [
                   add_on "normal_model_slug" (J.str "other")
                     (J.obj additional_fields);
                 ])
              status)) );
    ( "status wrapper additional null valid",
      ok
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "additional_rate_limits" J.null status)) );
    ( "status wrapper summary malformed rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "rate_limit_reset_credits" (J.int 1) status)) );
    ( "status wrapper upsell raw kept",
      match X.rate_limit_status_with_reset_credits_of_json status with
      | Ok s -> Option.is_some s.X.status_rate_limit_upsell
      | Error _ -> false );
    ( "status wrapper account wrong type rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "account_id" (J.int 1) status)) );
    ( "status wrapper ordinary allowed read",
      match X.rate_limit_status_with_reset_credits_of_json status with
      | Ok s -> X.status_ordinary_usage_allowed s = Some true
      | Error _ -> false );
    ( "status wrapper ordinary absent none",
      match
        X.rate_limit_status_with_reset_credits_of_json
          (J.obj [ ("plan_type", J.str "plus") ])
      with
      | Ok s -> X.status_ordinary_usage_allowed s = None
      | Error _ -> false );
    ( "status wrapper rate limit malformed rejected",
      err
        (X.rate_limit_status_with_reset_credits_of_json
           (set_on "rate_limit" (J.str "x") status)) );
  ]

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
