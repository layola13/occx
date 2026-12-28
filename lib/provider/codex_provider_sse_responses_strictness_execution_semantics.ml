(* Completeness deepening round 76 (2026-12-26): codex-api
   sse/responses.rs serde strictness execution本体, semantic
   1:1 at 52baeae.  Upstream shape: ResponsesStreamEvent
   decoded from_str (duplicate known field fails the event,
   unknown fields ignored, Option<String>/Option<i64> reject
   wrong types, deserialize_present_value keeps present null
   for response/response_id/daybreak_recovery/safety_buffering
   while plain Option<Value> collapses null to None),
   ResponseCompleted/ResponseCompletedUsage decoded from_value
   (duplicate keys already collapsed last-wins in the Value
   map; id required, usage/end_turn/usage_metadata.amount
   shapes gate the whole Completed decode as a Stream error,
   a present details object requires cached_tokens /
   reasoning_tokens, cache_write_tokens defaults only when
   absent, codex_rollout_budget_units must be a JSON number),
   and engine_timing.rs u32/f64 measurement spelling.
   Earlier rounds left Codex_sse fail-open: duplicate known
   stream fields read last-wins, summary/content index and
   usage counters accepted OCaml number spellings (hex,
   underscore, plus, leading zeros), usage details masked
   missing/wrong counters to 0, a bad usage/usage_metadata/
   end_turn shape still emitted Completed with the field
   dropped, and a non-object non-null response was silently
   ignored; the responses-stream usage copy shared the
   spelling and budget-units gaps, and engine timing accepted
   hex/underscore u32 and hex-float/underscore measurements.
   All fixed in Codex_sse and
   Codex_provider_responses_stream_execution_semantics; this
   module executes them with negative probes.  Upstream
   leniency is preserved where it exists: unknown fields are
   ignored, missing Options default to None, missing/null
   response is ignored, incomplete token usage collapses to
   None on a bad usage shape, and reasoning_removals stay
   diagnostic-only.  Overlap registered only: the two usage
   copies above and the bridge Completed shaping; nothing
   replaced.  DEMO web_search/default tool supply and the
   permissions bridge are untouched.  ococ overlap unchanged. *)

module S = Codex_sse
module RS = Codex_provider_responses_stream_execution_semantics
module J = Codex_json

let ev fields = S.stream_event_of_json (J.obj fields)
let typed extra = ev (("type", J.str "response.output_text.delta") :: extra)

let usage fields = S.usage_of_json (J.obj fields)

let base_usage =
  [
    ("input_tokens", J.Num "10");
    ("output_tokens", J.Num "5");
    ("total_tokens", J.Num "15");
  ]

let with_usage extra =
  usage (base_usage @ extra)

let completed response_fields =
  match
    ev
      [
        ("type", J.str "response.completed");
        ("response", J.obj response_fields);
      ]
  with
  | Some event -> S.process_event event
  | None -> Error Codex_api_error.Content_filter

let completed_ok response_fields =
  match completed response_fields with
  | Ok (Some (S.Completed _)) -> true
  | _ -> false

let completed_err response_fields =
  match completed response_fields with Error _ -> true | _ -> false

let completed_field response_fields pick =
  match completed response_fields with
  | Ok
      (Some
         (S.Completed
            { token_usage; usage_metadata; end_turn; response_id; _ })) ->
      pick (token_usage, usage_metadata, end_turn, response_id)
  | _ -> None

(* ---------- A: duplicate known stream fields ---------- *)

let known_fields =
  [
    "type"; "headers"; "metadata"; "timing_metrics"; "response";
    "response_id"; "daybreak_recovery"; "error"; "item"; "item_id";
    "call_id"; "delta"; "text"; "summary_index"; "content_index";
    "safety_buffering";
  ]

let dup_probes =
  List.map
    (fun name ->
      ( "duplicate known field " ^ name ^ " rejected",
        ev
          [
            ("type", J.str "x"); (name, J.str "a"); (name, J.str "b");
          ]
        = None ))
    known_fields
  @ [
      ( "duplicate unknown field ignored",
        typed [ ("zzz", J.int 1); ("zzz", J.int 2) ] <> None );
      ( "duplicate unknown beside known accepted",
        typed [ ("delta", J.str "d"); ("zzz", J.int 1); ("zzz", J.int 2) ]
        <> None );
      ("missing type rejected", ev [ ("delta", J.str "d") ] = None);
      ("numeric type rejected", ev [ ("type", J.int 1) ] = None);
      ("null type rejected", ev [ ("type", J.null) ] = None);
      ("non-object event rejected", S.stream_event_of_json (J.arr []) = None);
      ("string event rejected", S.stream_event_of_json (J.str "x") = None);
      ("unknown fields ignored", typed [ ("future", J.obj []) ] <> None);
    ]

(* ---------- B: i64 index spelling ---------- *)

let index_probes field get =
  let probe spelling =
    match typed [ (field, J.Num spelling) ] with
    | Some event -> get event
    | None -> None
  in
  let accepted =
    [
      ("0", 0L); ("-0", 0L); ("7", 7L); ("-5", -5L);
      ("9223372036854775807", Int64.max_int);
      ("-9223372036854775808", Int64.min_int);
    ]
  in
  let rejected =
    [
      "0x10"; "1_000"; "+7"; "007"; "01"; "1.0"; "1e2"; "-"; "";
      "9223372036854775808"; "-9223372036854775809"; " 7"; "7 ";
    ]
  in
  List.map
    (fun (spelling, value) ->
      (field ^ " spelling " ^ spelling ^ " accepted", probe spelling = Some value))
    accepted
  @ List.map
      (fun spelling ->
        ( field ^ " spelling " ^ spelling ^ " rejected",
          typed [ (field, J.Num spelling) ] = None ))
      rejected
  @ [
      (field ^ " string rejected", typed [ (field, J.str "7") ] = None);
      (field ^ " bool rejected", typed [ (field, J.bool true) ] = None);
      (field ^ " array rejected", typed [ (field, J.arr []) ] = None);
      (field ^ " object rejected", typed [ (field, J.obj []) ] = None);
      ( field ^ " null defaults none",
        match typed [ (field, J.null) ] with
        | Some event -> get event = None
        | None -> false );
      ( field ^ " missing defaults none",
        match typed [] with Some event -> get event = None | None -> false );
    ]

(* ---------- C: Option<String> strictness ---------- *)

let string_probes =
  List.concat_map
    (fun field ->
      [
        (field ^ " number rejected", typed [ (field, J.int 1) ] = None);
        (field ^ " bool rejected", typed [ (field, J.bool false) ] = None);
        (field ^ " object rejected", typed [ (field, J.obj []) ] = None);
        (field ^ " array rejected", typed [ (field, J.arr []) ] = None);
        (field ^ " null accepted", typed [ (field, J.null) ] <> None);
        (field ^ " string accepted", typed [ (field, J.str "v") ] <> None);
      ])
    [ "item_id"; "call_id"; "delta"; "text" ]

(* ---------- D: present-value vs plain Option<Value> ---------- *)

let present_probes =
  let present name get =
    ( name ^ " present null stays present",
      match typed [ (name, J.null) ] with
      | Some event -> get event = Some J.Null
      | None -> false )
  in
  let collapses name get =
    ( name ^ " null collapses to none",
      match typed [ (name, J.null) ] with
      | Some event -> get event = None
      | None -> false )
  in
  [
    present "response" (fun e -> e.S.response);
    present "response_id" (fun e -> e.S.response_id);
    present "daybreak_recovery" (fun e -> e.S.daybreak_recovery);
    present "safety_buffering" (fun e -> e.S.safety_buffering);
    collapses "headers" (fun e -> e.S.headers);
    collapses "metadata" (fun e -> e.S.metadata);
    collapses "error" (fun e -> e.S.error);
    collapses "item" (fun e -> e.S.item);
    collapses "timing_metrics" (fun e -> e.S.timing_metrics);
    ( "missing response is none",
      match typed [] with Some e -> e.S.response = None | None -> false );
    ( "present response value kept",
      match typed [ ("response", J.obj [ ("id", J.str "r") ]) ] with
      | Some e -> e.S.response <> None
      | None -> false );
  ]

(* ---------- E: usage strictness ---------- *)

let usage_probes =
  let details name fields = (name, J.obj fields) in
  [
    ("usage base accepted", with_usage [] <> None);
    ( "usage counters carried",
      match with_usage [] with
      | Some u -> u.S.input_tokens = 10L && u.S.total_tokens = 15L
      | None -> false );
    ("usage missing input rejected", usage (List.tl base_usage) = None);
    ( "usage string counter rejected",
      usage
        [
          ("input_tokens", J.str "10"); ("output_tokens", J.Num "5");
          ("total_tokens", J.Num "15");
        ]
      = None );
    ( "usage hex counter rejected",
      usage
        [
          ("input_tokens", J.Num "0xa"); ("output_tokens", J.Num "5");
          ("total_tokens", J.Num "15");
        ]
      = None );
    ( "usage underscore counter rejected",
      usage
        [
          ("input_tokens", J.Num "1_0"); ("output_tokens", J.Num "5");
          ("total_tokens", J.Num "15");
        ]
      = None );
    ( "usage float counter rejected",
      usage
        [
          ("input_tokens", J.Num "10.0"); ("output_tokens", J.Num "5");
          ("total_tokens", J.Num "15");
        ]
      = None );
    ( "usage negative counter accepted",
      usage
        [
          ("input_tokens", J.Num "-1"); ("output_tokens", J.Num "5");
          ("total_tokens", J.Num "15");
        ]
      <> None );
    ("usage non-object rejected", S.usage_of_json (J.arr []) = None);
    ("usage null rejected as value", S.usage_of_json J.null = None);
    ( "usage unknown field ignored",
      with_usage [ ("future", J.bool true) ] <> None );
    ( "usage duplicate counter last wins",
      match
        usage (base_usage @ [ ("input_tokens", J.Num "99") ])
      with
      | Some u -> u.S.input_tokens = 99L
      | None -> false );
    ( "input details null defaults zero",
      match with_usage [ ("input_tokens_details", J.null) ] with
      | Some u -> u.S.cached_input_tokens = 0L
      | None -> false );
    ( "input details cached carried",
      match
        with_usage
          [ details "input_tokens_details" [ ("cached_tokens", J.Num "4") ] ]
      with
      | Some u ->
          u.S.cached_input_tokens = 4L && u.S.cache_write_input_tokens = 0L
      | None -> false );
    ( "input details missing cached rejected",
      with_usage [ details "input_tokens_details" [] ] = None );
    ( "input details cached string rejected",
      with_usage
        [
          details "input_tokens_details"
            [ ("cached_tokens", J.str "4") ];
        ]
      = None );
    ( "cache write carried",
      match
        with_usage
          [
            details "input_tokens_details"
              [
                ("cached_tokens", J.Num "4");
                ("cache_write_tokens", J.Num "2");
              ];
          ]
      with
      | Some u -> u.S.cache_write_input_tokens = 2L
      | None -> false );
    ( "cache write null rejected",
      with_usage
        [
          details "input_tokens_details"
            [ ("cached_tokens", J.Num "4"); ("cache_write_tokens", J.null) ];
        ]
      = None );
    ( "cache write hex rejected",
      with_usage
        [
          details "input_tokens_details"
            [
              ("cached_tokens", J.Num "4");
              ("cache_write_tokens", J.Num "0x2");
            ];
        ]
      = None );
    ( "input details non-object rejected",
      with_usage [ ("input_tokens_details", J.str "x") ] = None );
    ( "input details array rejected",
      with_usage [ ("input_tokens_details", J.arr []) ] = None );
    ( "output details reasoning carried",
      match
        with_usage
          [
            details "output_tokens_details"
              [ ("reasoning_tokens", J.Num "3") ];
          ]
      with
      | Some u -> u.S.reasoning_output_tokens = 3L
      | None -> false );
    ( "output details missing reasoning rejected",
      with_usage [ details "output_tokens_details" [] ] = None );
    ( "output details reasoning bool rejected",
      with_usage
        [
          details "output_tokens_details"
            [ ("reasoning_tokens", J.bool true) ];
        ]
      = None );
    ( "output details non-object rejected",
      with_usage [ ("output_tokens_details", J.Num "3") ] = None );
    ( "budget units integer accepted",
      with_usage [ ("codex_rollout_budget_units", J.Num "3") ] <> None );
    ( "budget units float accepted",
      with_usage [ ("codex_rollout_budget_units", J.Num "2.5") ] <> None );
    ( "budget units exponent accepted",
      with_usage [ ("codex_rollout_budget_units", J.Num "1e3") ] <> None );
    ( "budget units null accepted",
      with_usage [ ("codex_rollout_budget_units", J.null) ] <> None );
    ( "budget units string rejected",
      with_usage [ ("codex_rollout_budget_units", J.str "3") ] = None );
    ( "budget units bool rejected",
      with_usage [ ("codex_rollout_budget_units", J.bool true) ] = None );
    ( "budget units object rejected",
      with_usage [ ("codex_rollout_budget_units", J.obj []) ] = None );
    ( "budget units hex spelling rejected",
      with_usage [ ("codex_rollout_budget_units", J.Num "0x3") ] = None );
    ( "details unknown field ignored",
      with_usage
        [
          details "input_tokens_details"
            [ ("cached_tokens", J.Num "4"); ("future", J.int 1) ];
        ]
      <> None );
  ]

(* ---------- F: ResponseCompleted gate ---------- *)

let completed_probes =
  let id = ("id", J.str "resp-1") in
  let good_usage = ("usage", J.obj base_usage) in
  [
    ("completed base accepted", completed_ok [ id ]);
    ("completed with usage accepted", completed_ok [ id; good_usage ]);
    ( "completed usage null accepted",
      completed_ok [ id; ("usage", J.null) ] );
    ( "completed token usage carried",
      completed_field [ id; good_usage ] (fun (token_usage, _, _, _) ->
          Option.map (fun u -> u.S.input_tokens) token_usage)
      = Some 10L );
    ( "completed bad usage shape errors",
      completed_err [ id; ("usage", J.obj [ ("input_tokens", J.str "x") ]) ] );
    ( "completed usage string errors",
      completed_err [ id; ("usage", J.str "x") ] );
    ( "completed usage details missing cached errors",
      completed_err
        [
          id;
          ( "usage",
            J.obj
              (base_usage
              @ [ ("input_tokens_details", J.obj []) ]) );
        ] );
    ("completed missing id errors", completed_err [ good_usage ]);
    ("completed numeric id errors", completed_err [ ("id", J.int 1) ]);
    ("completed null id errors", completed_err [ ("id", J.null) ]);
    ( "completed end turn bool carried",
      completed_field [ id; ("end_turn", J.bool true) ] (fun (_, _, end_turn, _) -> end_turn)
      = Some true );
    ( "completed end turn null accepted",
      completed_ok [ id; ("end_turn", J.null) ] );
    ( "completed end turn string errors",
      completed_err [ id; ("end_turn", J.str "yes") ] );
    ( "completed end turn number errors",
      completed_err [ id; ("end_turn", J.int 1) ] );
    ( "completed usage metadata amount carried",
      completed_field
        [
          id;
          ( "usage_metadata",
            J.obj [ ("amount", J.str "1.00"); ("future", J.int 9) ] );
        ]
        (fun (_, usage_metadata, _, _) ->
          Option.bind usage_metadata (J.get_string "amount"))
      = Some "1.00" );
    ( "completed usage metadata unknown dropped",
      completed_field
        [
          id;
          ( "usage_metadata",
            J.obj [ ("amount", J.str "1.00"); ("future", J.int 9) ] );
        ]
        (fun (_, usage_metadata, _, _) ->
          Option.bind usage_metadata (J.get "future"))
      = None );
    ( "completed usage metadata amount number errors",
      completed_err
        [ id; ("usage_metadata", J.obj [ ("amount", J.int 1) ]) ] );
    ( "completed usage metadata string errors",
      completed_err [ id; ("usage_metadata", J.str "x") ] );
    ( "completed usage metadata null accepted",
      completed_ok [ id; ("usage_metadata", J.null) ] );
    ( "completed raw usage injected as metadata",
      completed_field [ id; good_usage ]
        (fun (_, usage_metadata, _, _) ->
          Option.bind usage_metadata (J.get "metadata"))
      = Some (J.obj base_usage) );
    ( "completed unknown response field ignored",
      completed_ok [ id; ("future", J.obj []) ] );
    ( "completed duplicate id last wins",
      completed_field [ ("id", J.str "old"); id ]
        (fun (_, _, _, response_id) -> Some response_id)
      = Some "resp-1" );
  ]
  @ List.map
      (fun (label, response) ->
        ( "completed non-object response " ^ label ^ " errors",
          match
            ev [ ("type", J.str "response.completed"); ("response", response) ]
          with
          | Some event -> (
              match S.process_event event with Error _ -> true | _ -> false)
          | None -> false ))
      [
        ("string", J.str "x"); ("array", J.arr []); ("number", J.int 1);
        ("bool", J.bool true);
      ]
  @ [
      ( "completed missing response ignored",
        match ev [ ("type", J.str "response.completed") ] with
        | Some event -> S.process_event event = Ok None
        | None -> false );
      ( "completed null response ignored",
        match
          ev
            [
              ("type", J.str "response.completed");
              ("response", J.null);
            ]
        with
        | Some event -> S.process_event event = Ok None
        | None -> false );
      ( "incomplete interrupted end turn forced false",
        match
          ev
            [
              ("type", J.str "response.incomplete");
              ( "response",
                J.obj
                  [
                    id; ("end_turn", J.bool true);
                    ( "incomplete_details",
                      J.obj [ ("reason", J.str "interrupted") ] );
                  ] );
            ]
        with
        | Some event -> (
            match S.process_event event with
            | Ok (Some (S.Completed { interrupted; end_turn; _ })) ->
                interrupted && end_turn = Some false
            | _ -> false)
        | None -> false );
      ( "incomplete interrupted bad usage errors",
        match
          ev
            [
              ("type", J.str "response.incomplete");
              ( "response",
                J.obj
                  [
                    id; ("usage", J.str "x");
                    ( "incomplete_details",
                      J.obj [ ("reason", J.str "interrupted") ] );
                  ] );
            ]
        with
        | Some event -> (
            match S.process_event event with Error _ -> true | _ -> false)
        | None -> false );
    ]

(* ---------- G: engine timing spelling ---------- *)

let timing_probes =
  let pre_visible overrides =
    let base =
      [
        ("version", J.Num "1"); ("complete", J.bool true);
        ("boundary", J.str "response_end");
        ("numEngineCalls", J.Num "2");
        ("engineServiceTtftMs", J.Num "12.5");
        ("engineServiceSamplingMs", J.Num "30");
      ]
    in
    let fields =
      List.fold_left
        (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
        base overrides
    in
    S.parse_engine_pre_visible (J.obj fields)
  in
  [
    ("engine timing base accepted", pre_visible [] <> None);
    ("engine version hex rejected", pre_visible [ ("version", J.Num "0x1") ] = None);
    ( "engine version leading zero rejected",
      pre_visible [ ("version", J.Num "01") ] = None );
    ( "engine calls underscore rejected",
      pre_visible [ ("numEngineCalls", J.Num "1_0") ] = None );
    ( "engine calls plus rejected",
      pre_visible [ ("numEngineCalls", J.Num "+2") ] = None );
    ( "engine ttft hex float rejected",
      pre_visible [ ("engineServiceTtftMs", J.Num "0x1p4") ] = None );
    ( "engine ttft underscore rejected",
      pre_visible [ ("engineServiceTtftMs", J.Num "1_2.5") ] = None );
    ( "engine ttft nan spelling rejected",
      pre_visible [ ("engineServiceTtftMs", J.Num "nan") ] = None );
    ( "engine ttft exponent accepted",
      pre_visible [ ("engineServiceTtftMs", J.Num "1.25e1") ] <> None );
    ( "engine duplicate alias rejected",
      S.parse_engine_pre_visible
        (J.obj
           [
             ("version", J.Num "1"); ("complete", J.bool true);
             ("boundary", J.str "response_end");
             ("numEngineCalls", J.Num "2");
             ("num_engine_calls", J.Num "2");
             ("engineServiceTtftMs", J.Num "12.5");
             ("engineServiceSamplingMs", J.Num "30");
           ])
      = None );
    ( "engine completed path hex calls rejected",
      S.parse_engine_completed
        (J.obj
           [
             ("scope", J.str "response");
             ("num_engine_calls", J.Num "0x1");
             ("engine_iapi_total_ms", J.Num "30");
             ("sampling_and_stream_total_ms", J.Num "20");
           ])
      = None );
    ( "engine completed path accepted",
      S.parse_engine_completed
        (J.obj
           [
             ("scope", J.str "response");
             ("num_engine_calls", J.Num "1");
             ("engine_iapi_total_ms", J.Num "30");
             ("sampling_and_stream_total_ms", J.Num "20");
           ])
      <> None );
  ]

(* ---------- H: responses-stream usage copy agrees ---------- *)

let copy_probes =
  let strict fields = RS.usage_of_json_strict (J.obj fields) in
  [
    ("stream copy base accepted", strict base_usage <> None);
    ( "stream copy hex counter rejected",
      strict
        [
          ("input_tokens", J.Num "0xa"); ("output_tokens", J.Num "5");
          ("total_tokens", J.Num "15");
        ]
      = None );
    ( "stream copy missing cached rejected",
      strict (base_usage @ [ ("input_tokens_details", J.obj []) ]) = None );
    ( "stream copy cache write null rejected",
      strict
        (base_usage
        @ [
            ( "input_tokens_details",
              J.obj
                [
                  ("cached_tokens", J.Num "4");
                  ("cache_write_tokens", J.null);
                ] );
          ])
      = None );
    ( "stream copy budget string rejected",
      strict (base_usage @ [ ("codex_rollout_budget_units", J.str "3") ])
      = None );
    ( "stream copy budget float accepted",
      strict (base_usage @ [ ("codex_rollout_budget_units", J.Num "2.5") ])
      <> None );
    ( "stream copy details non-object rejected",
      strict (base_usage @ [ ("output_tokens_details", J.str "x") ]) = None );
    ( "stream copy duplicate counter last wins",
      match strict (base_usage @ [ ("total_tokens", J.Num "20") ]) with
      | Some u -> u.S.total_tokens = 20L
      | None -> false );
  ]

let probes =
  dup_probes
  @ index_probes "summary_index" (fun e -> e.S.summary_index)
  @ index_probes "content_index" (fun e -> e.S.content_index)
  @ string_probes @ present_probes @ usage_probes @ completed_probes
  @ timing_probes @ copy_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
