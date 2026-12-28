(* Completeness deepening round 74 (2026-12-26):
   codex-api files/search/images serde strictness execution
   本体, semantic 1:1 at 52baeae.  Upstream shape:
   codex-api/src/files.rs (CreateFileResponse,
   DownloadLinkResponse), search.rs (SearchCommands and every
   operation, SearchSettings/filters/image-settings/location,
   ExternalWebAccess untagged, SearchResponse), images.rs
   (GifOptions, ImageResponse/ImageData with the independent
   image_metadata deserialize_with).  Earlier rounds left
   SearchResponse requiring the encrypted_output key serde
   derive defaults to None, u64 fields accepting OCaml number
   spellings (hex, underscore, leading zero, leading plus) in
   the search operations/settings, download file_size_bytes
   and image created, image_metadata duplicate keys kept
   instead of serde_json Map last-wins, and GifOptions with
   no decoder at all.  All fixed in
   Codex_provider_api_files_media_execution_semantics,
   Codex_files_upload and Codex_api_endpoints; this module
   executes them with negative probes.  Upstream leniency is
   preserved where it exists: unknown fields are ignored,
   missing Options default to None, upload_headers duplicate
   keys are HashMap last-wins, malformed image_metadata
   collapses to an empty map instead of failing the image,
   and SearchResponse results stay opaque.  Overlap
   registered only: the search shaping copies in the
   memories/search/safety and guardian/timing/headers
   execution semantics modules (the memories SearchResponse
   copy already defaults a missing encrypted_output);
   nothing replaced.  DEMO web_search/default tool supply
   and the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module X = Codex_provider_api_files_media_execution_semantics
module F = Codex_files_upload
module AE = Codex_api_endpoints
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
let num s = J.Num s

(* ---------- files.rs ---------- *)

let create_fields =
  [
    ("file_id", J.str "f1");
    ("upload_url", J.str "https://example.invalid/up");
    ("upload_headers", J.obj [ ("x-a", J.str "1") ]);
    ("pdf_c2pa_reservation", J.bool true);
  ]

let create = J.obj create_fields

let download_fields =
  [
    ("status", J.str "ready");
    ("download_url", J.str "https://example.invalid/dl");
    ("file_name", J.str "a.pdf");
    ("mime_type", J.str "application/pdf");
    ("error_message", J.null);
    ("file_size_bytes", J.int 42);
  ]

let download = J.obj download_fields

(* ---------- search.rs ---------- *)

let query_fields =
  [
    ("q", J.str "rust");
    ("recency", J.int 7);
    ("domains", J.arr [ J.str "example.com" ]);
  ]

let query = J.obj query_fields
let open_op = J.obj [ ("ref_id", J.str "r1"); ("lineno", J.int 3) ]
let click_op = J.obj [ ("ref_id", J.str "r1"); ("id", J.int 2) ]
let find_op = J.obj [ ("ref_id", J.str "r1"); ("pattern", J.str "x") ]
let shot_op = J.obj [ ("ref_id", J.str "r1"); ("pageno", J.int 0) ]

let finance_op =
  J.obj
    [
      ("ticker", J.str "AAPL");
      ("type", J.str "equity");
      ("market", J.str "USA");
    ]

let weather_op =
  J.obj
    [
      ("location", J.str "US, CA, SF");
      ("start", J.str "2026-01-01");
      ("duration", J.int 3);
    ]

let sports_op =
  J.obj
    [
      ("tool", J.str "sports");
      ("fn", J.str "schedule");
      ("league", J.str "nba");
      ("team", J.str "LAL");
      ("num_games", J.int 5);
    ]

let time_op = J.obj [ ("utc_offset", J.str "+03:00") ]

let commands =
  J.obj
    [
      ("search_query", J.arr [ query ]);
      ("open", J.arr [ open_op ]);
      ("response_length", J.str "short");
    ]

let location =
  J.obj
    [
      ("type", J.str "approximate");
      ("country", J.str "US");
      ("city", J.null);
    ]

let settings =
  J.obj
    [
      ("user_location", location);
      ("search_context_size", J.str "low");
      ( "filters",
        J.obj [ ("allowed_domains", J.arr [ J.str "example.com" ]) ] );
      ( "image_settings",
        J.obj [ ("max_results", J.int 4); ("caption", J.bool true) ] );
      ("allowed_callers", J.arr [ J.str "direct"; J.str "code_interpreter" ]);
      ("external_web_access", J.str "cached");
    ]

let search_resp_fields =
  [
    ("encrypted_output", J.str "enc");
    ("output", J.str "out");
    ("results", J.arr [ J.obj [ ("any", J.int 1) ] ]);
  ]

let search_resp = J.obj search_resp_fields

(* ---------- images.rs ---------- *)

let image_data_fields =
  [
    ("b64_json", J.str "aGk=");
    ("generation_id", J.str "g1");
    ("image_metadata", J.obj [ ("w", J.int 10) ]);
  ]

let image_resp_fields =
  [
    ("created", J.int 1700000000);
    ("data", J.arr [ J.obj image_data_fields ]);
    ("background", J.str "transparent");
    ("size", J.str "1024x1024");
  ]

let image_resp = J.obj image_resp_fields

let probes =
  [
    (* CreateFileResponse *)
    ( "create valid",
      match X.create_file_response_of_json create with
      | Ok r ->
          r.F.create_file_id = "f1" && r.F.create_pdf_c2pa_reservation
          && r.F.create_upload_headers = [ ("x-a", "1") ]
      | Error () -> false );
    ( "create missing file_id rejected",
      err (X.create_file_response_of_json (drop_on "file_id" create_fields)) );
    ( "create missing upload_url rejected",
      err
        (X.create_file_response_of_json (drop_on "upload_url" create_fields))
    );
    ( "create missing headers defaults empty",
      match
        X.create_file_response_of_json (drop_on "upload_headers" create_fields)
      with
      | Ok r -> r.F.create_upload_headers = []
      | Error () -> false );
    ( "create null headers defaults empty",
      match
        X.create_file_response_of_json (set_on "upload_headers" J.null create)
      with
      | Ok r -> r.F.create_upload_headers = []
      | Error () -> false );
    ( "create missing pdf defaults false",
      match
        X.create_file_response_of_json
          (drop_on "pdf_c2pa_reservation" create_fields)
      with
      | Ok r -> not r.F.create_pdf_c2pa_reservation
      | Error () -> false );
    ( "create null pdf rejected",
      err
        (X.create_file_response_of_json
           (set_on "pdf_c2pa_reservation" J.null create)) );
    ( "create pdf wrong type rejected",
      err
        (X.create_file_response_of_json
           (set_on "pdf_c2pa_reservation" (J.str "yes") create)) );
    ( "create duplicate file_id rejected",
      err (X.create_file_response_of_json (add_on "file_id" (J.str "f2") create))
    );
    ( "create duplicate pdf rejected",
      err
        (X.create_file_response_of_json
           (add_on "pdf_c2pa_reservation" (J.bool false) create)) );
    ( "create headers non-string value rejected",
      err
        (X.create_file_response_of_json
           (set_on "upload_headers" (J.obj [ ("x-a", J.int 1) ]) create)) );
    ( "create headers array rejected",
      err
        (X.create_file_response_of_json
           (set_on "upload_headers" (J.arr []) create)) );
    ( "create headers duplicate key last wins",
      match
        X.create_file_response_of_json
          (set_on "upload_headers"
             (J.obj [ ("x-a", J.str "1"); ("x-a", J.str "2") ])
             create)
      with
      | Ok r -> r.F.create_upload_headers = [ ("x-a", "2") ]
      | Error () -> false );
    ( "create unknown field ignored",
      ok (X.create_file_response_of_json (add_on "extra" (J.int 1) create)) );
    ( "create non-object rejected",
      err (X.create_file_response_of_json (J.arr [])) );
    ( "create file_id wrong type rejected",
      err (X.create_file_response_of_json (set_on "file_id" (J.int 1) create))
    );
    (* DownloadLinkResponse *)
    ( "download valid",
      match X.download_link_response_of_json download with
      | Ok r ->
          r.F.download_status = "ready"
          && r.F.download_file_size_bytes = Some 42L
          && r.F.download_error_message = None
      | Error () -> false );
    ( "download missing status rejected",
      err
        (X.download_link_response_of_json (drop_on "status" download_fields))
    );
    ( "download missing options default none",
      match
        X.download_link_response_of_json
          (J.obj [ ("status", J.str "retry") ])
      with
      | Ok r ->
          r.F.download_url = None && r.F.download_file_size_bytes = None
      | Error () -> false );
    ( "download duplicate status rejected",
      err
        (X.download_link_response_of_json
           (add_on "status" (J.str "retry") download)) );
    ( "download size hex spelling rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "0x2a") download)) );
    ( "download size underscore spelling rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "4_2") download)) );
    ( "download size leading zero rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "042") download)) );
    ( "download size leading plus rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "+42") download)) );
    ( "download size negative rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "-1") download)) );
    ( "download size fraction rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "42.0") download)) );
    ( "download size exponent rejected",
      err
        (X.download_link_response_of_json
           (set_on "file_size_bytes" (num "4e1") download)) );
    ( "download size zero valid",
      match
        X.download_link_response_of_json
          (set_on "file_size_bytes" (num "0") download)
      with
      | Ok r -> r.F.download_file_size_bytes = Some 0L
      | Error () -> false );
    ( "download url wrong type rejected",
      err
        (X.download_link_response_of_json
           (set_on "download_url" (J.int 1) download)) );
    ( "download unknown field ignored",
      ok (X.download_link_response_of_json (add_on "extra" J.null download)) );
    (* SearchQuery + operations *)
    ( "query valid",
      match X.search_query_of_json query with
      | Ok q -> q.X.q = "rust" && q.X.recency = Some 7L
      | Error () -> false );
    ( "query missing q rejected",
      err (X.search_query_of_json (drop_on "q" query_fields)) );
    ( "query missing options default none",
      match X.search_query_of_json (J.obj [ ("q", J.str "x") ]) with
      | Ok q -> q.X.recency = None && q.X.domains = None
      | Error () -> false );
    ( "query duplicate q rejected",
      err (X.search_query_of_json (add_on "q" (J.str "y") query)) );
    ( "query recency hex rejected",
      err (X.search_query_of_json (set_on "recency" (num "0x7") query)) );
    ( "query recency negative rejected",
      err (X.search_query_of_json (set_on "recency" (num "-1") query)) );
    ( "query domains non-string rejected",
      err
        (X.search_query_of_json
           (set_on "domains" (J.arr [ J.int 1 ]) query)) );
    ( "query domains string rejected",
      err (X.search_query_of_json (set_on "domains" (J.str "x") query)) );
    ( "query unknown field ignored",
      ok (X.search_query_of_json (add_on "extra" (J.int 1) query)) );
    ( "open valid",
      match X.open_operation_of_json open_op with
      | Ok o -> o.X.open_ref_id = "r1" && o.X.lineno = Some 3L
      | Error () -> false );
    ( "open missing ref_id rejected",
      err (X.open_operation_of_json (J.obj [ ("lineno", J.int 1) ])) );
    ( "open lineno underscore rejected",
      err (X.open_operation_of_json (set_on "lineno" (num "1_0") open_op)) );
    ( "open duplicate ref_id rejected",
      err (X.open_operation_of_json (add_on "ref_id" (J.str "r2") open_op)) );
    ( "click valid",
      match X.click_operation_of_json click_op with
      | Ok o -> o.X.click_id = 2L
      | Error () -> false );
    ( "click missing id rejected",
      err (X.click_operation_of_json (J.obj [ ("ref_id", J.str "r1") ])) );
    ( "click null id rejected",
      err (X.click_operation_of_json (set_on "id" J.null click_op)) );
    ( "click id leading zero rejected",
      err (X.click_operation_of_json (set_on "id" (num "02") click_op)) );
    ( "find valid", ok (X.find_operation_of_json find_op) );
    ( "find missing pattern rejected",
      err (X.find_operation_of_json (J.obj [ ("ref_id", J.str "r1") ])) );
    ( "find pattern wrong type rejected",
      err (X.find_operation_of_json (set_on "pattern" (J.int 1) find_op)) );
    ( "screenshot valid",
      match X.screenshot_operation_of_json shot_op with
      | Ok o -> o.X.pageno = 0L
      | Error () -> false );
    ( "screenshot missing pageno rejected",
      err (X.screenshot_operation_of_json (J.obj [ ("ref_id", J.str "r1") ]))
    );
    ( "screenshot pageno plus rejected",
      err (X.screenshot_operation_of_json (set_on "pageno" (num "+1") shot_op))
    );
    ( "finance valid",
      match X.finance_operation_of_json finance_op with
      | Ok o -> o.X.finance_type = X.Equity && o.X.market = Some "USA"
      | Error () -> false );
    ( "finance missing type rejected",
      err
        (X.finance_operation_of_json (J.obj [ ("ticker", J.str "AAPL") ])) );
    ( "finance type case spelling rejected",
      err
        (X.finance_operation_of_json
           (set_on "type" (J.str "Equity") finance_op)) );
    ( "finance type unknown rejected",
      err
        (X.finance_operation_of_json
           (set_on "type" (J.str "bond") finance_op)) );
    ( "finance crypto empty market valid",
      match
        X.finance_operation_of_json
          (J.obj
             [
               ("ticker", J.str "BTC");
               ("type", J.str "crypto");
               ("market", J.str "");
             ])
      with
      | Ok o -> o.X.finance_type = X.Crypto && o.X.market = Some ""
      | Error () -> false );
    ( "finance duplicate ticker rejected",
      err
        (X.finance_operation_of_json
           (add_on "ticker" (J.str "MSFT") finance_op)) );
    ( "weather valid",
      match X.weather_operation_of_json weather_op with
      | Ok o -> o.X.duration = Some 3L
      | Error () -> false );
    ( "weather missing location rejected",
      err (X.weather_operation_of_json (J.obj [ ("duration", J.int 1) ])) );
    ( "weather duration hex rejected",
      err
        (X.weather_operation_of_json
           (set_on "duration" (num "0x3") weather_op)) );
    ( "sports valid",
      match X.sports_operation_of_json sports_op with
      | Ok o ->
          o.X.tool = Some X.Sports_tool && o.X.sports_fn = X.Schedule
          && o.X.league = X.Nba && o.X.num_games = Some 5L
      | Error () -> false );
    ( "sports missing tool defaults none",
      match
        X.sports_operation_of_json
          (J.obj [ ("fn", J.str "standings"); ("league", J.str "epl") ])
      with
      | Ok o -> o.X.tool = None && o.X.league = X.Epl
      | Error () -> false );
    ( "sports tool unknown rejected",
      err
        (X.sports_operation_of_json (set_on "tool" (J.str "sport") sports_op))
    );
    ( "sports fn case spelling rejected",
      err
        (X.sports_operation_of_json
           (set_on "fn" (J.str "Schedule") sports_op)) );
    ( "sports league unknown rejected",
      err
        (X.sports_operation_of_json
           (set_on "league" (J.str "ncaa") sports_op)) );
    ( "sports league case spelling rejected",
      err
        (X.sports_operation_of_json (set_on "league" (J.str "NBA") sports_op))
    );
    ( "sports missing fn rejected",
      err
        (X.sports_operation_of_json (J.obj [ ("league", J.str "nba") ])) );
    ( "sports num_games underscore rejected",
      err
        (X.sports_operation_of_json
           (set_on "num_games" (num "1_0") sports_op)) );
    ( "sports duplicate league rejected",
      err
        (X.sports_operation_of_json
           (add_on "league" (J.str "nfl") sports_op)) );
    ( "time valid",
      match X.time_operation_of_json time_op with
      | Ok o -> o.X.utc_offset = "+03:00"
      | Error () -> false );
    ( "time missing utc_offset rejected",
      err (X.time_operation_of_json (J.obj [])) );
    ( "time duplicate utc_offset rejected",
      err
        (X.time_operation_of_json
           (add_on "utc_offset" (J.str "-05:00") time_op)) );
    (* SearchCommands *)
    ( "commands valid",
      match X.search_commands_of_json commands with
      | Ok c ->
          Option.is_some c.X.search_query && Option.is_some c.X.open_ops
          && c.X.response_length = Some X.Short
      | Error () -> false );
    ( "commands empty defaults all none",
      match X.search_commands_of_json (J.obj []) with
      | Ok c -> c = X.default_search_commands
      | Error () -> false );
    ( "commands null arms default none",
      match
        X.search_commands_of_json
          (J.obj [ ("search_query", J.null); ("sports", J.null) ])
      with
      | Ok c -> c.X.search_query = None && c.X.sports_ops = None
      | Error () -> false );
    ( "commands duplicate arm rejected",
      err
        (X.search_commands_of_json
           (add_on "search_query" (J.arr []) commands)) );
    ( "commands arm non-array rejected",
      err
        (X.search_commands_of_json
           (set_on "search_query" (J.obj []) commands)) );
    ( "commands malformed nested query rejected",
      err
        (X.search_commands_of_json
           (set_on "search_query" (J.arr [ J.obj [] ]) commands)) );
    ( "commands response_length unknown rejected",
      err
        (X.search_commands_of_json
           (set_on "response_length" (J.str "huge") commands)) );
    ( "commands response_length case rejected",
      err
        (X.search_commands_of_json
           (set_on "response_length" (J.str "Short") commands)) );
    ( "commands unknown field ignored",
      ok (X.search_commands_of_json (add_on "extra" (J.int 1) commands)) );
    ( "commands non-object rejected",
      err (X.search_commands_of_json (J.str "x")) );
    (* SearchSettings and friends *)
    ( "settings valid",
      match X.search_settings_of_json settings with
      | Ok s ->
          s.X.search_context_size = Some X.Context_low
          && s.X.allowed_callers
             = Some [ X.Caller_direct; X.Caller_code_interpreter ]
          && s.X.external_web_access = Some (X.Access_mode X.Access_cached)
      | Error () -> false );
    ( "settings empty defaults all none",
      match X.search_settings_of_json (J.obj []) with
      | Ok s -> s = X.default_search_settings
      | Error () -> false );
    ( "settings duplicate filters rejected",
      err
        (X.search_settings_of_json
           (add_on "filters" (J.obj []) settings)) );
    ( "settings context size unknown rejected",
      err
        (X.search_settings_of_json
           (set_on "search_context_size" (J.str "xhigh") settings)) );
    ( "settings allowed caller unknown rejected",
      err
        (X.search_settings_of_json
           (set_on "allowed_callers" (J.arr [ J.str "api" ]) settings)) );
    ( "settings allowed caller snake spelling pinned",
      err
        (X.search_settings_of_json
           (set_on "allowed_callers" (J.arr [ J.str "codeInterpreter" ])
              settings)) );
    ( "settings external access unknown rejected",
      err
        (X.search_settings_of_json
           (set_on "external_web_access" (J.str "always") settings)) );
    ( "settings malformed filters rejected",
      err
        (X.search_settings_of_json
           (set_on "filters"
              (J.obj [ ("allowed_domains", J.str "x") ])
              settings)) );
    ( "location valid",
      match X.approximate_location_of_json location with
      | Ok l -> l.X.country = Some "US" && l.X.city = None
      | Error () -> false );
    ( "location missing type rejected",
      err (X.approximate_location_of_json (J.obj [ ("country", J.str "US") ]))
    );
    ( "location type unknown rejected",
      err
        (X.approximate_location_of_json
           (set_on "type" (J.str "precise") location)) );
    ( "location duplicate type rejected",
      err
        (X.approximate_location_of_json
           (add_on "type" (J.str "approximate") location)) );
    ( "filters empty defaults none",
      match X.search_filters_of_json (J.obj []) with
      | Ok f -> f = X.default_search_filters
      | Error () -> false );
    ( "filters duplicate arm rejected",
      err
        (X.search_filters_of_json
           (J.obj
              [
                ("allowed_domains", J.arr []);
                ("allowed_domains", J.arr []);
              ])) );
    ( "image settings valid",
      match
        X.search_image_settings_of_json
          (J.obj [ ("max_results", J.int 4); ("caption", J.bool false) ])
      with
      | Ok s -> s.X.max_results = Some 4L && s.X.caption = Some false
      | Error () -> false );
    ( "image settings max_results hex rejected",
      err
        (X.search_image_settings_of_json
           (J.obj [ ("max_results", num "0x4") ])) );
    ( "image settings caption wrong type rejected",
      err
        (X.search_image_settings_of_json
           (J.obj [ ("caption", J.str "yes") ])) );
    ( "external access bool valid",
      X.external_web_access_of_json (J.bool true)
      = Ok (X.Access_boolean true) );
    ( "external access indexed valid",
      X.external_web_access_of_json (J.str "indexed")
      = Ok (X.Access_mode X.Access_indexed) );
    ( "external access number rejected",
      err (X.external_web_access_of_json (J.int 1)) );
    ( "external access null rejected",
      err (X.external_web_access_of_json J.null) );
    (* SearchResponse *)
    ( "search response valid",
      match X.search_response_of_json search_resp with
      | Ok r ->
          r.X.encrypted_output = Some "enc" && r.X.output = "out"
          && Option.is_some r.X.results
      | Error () -> false );
    ( "search response missing encrypted defaults none",
      match
        X.search_response_of_json (drop_on "encrypted_output" search_resp_fields)
      with
      | Ok r -> r.X.encrypted_output = None
      | Error () -> false );
    ( "search response null encrypted none",
      match
        X.search_response_of_json
          (set_on "encrypted_output" J.null search_resp)
      with
      | Ok r -> r.X.encrypted_output = None
      | Error () -> false );
    ( "search response missing output rejected",
      err
        (X.search_response_of_json (drop_on "output" search_resp_fields)) );
    ( "search response missing results defaults none",
      match
        X.search_response_of_json (drop_on "results" search_resp_fields)
      with
      | Ok r -> r.X.results = None
      | Error () -> false );
    ( "search response results non-array rejected",
      err
        (X.search_response_of_json (set_on "results" (J.obj []) search_resp))
    );
    ( "search response results opaque kept",
      match
        X.search_response_of_json
          (set_on "results" (J.arr [ J.int 1; J.str "x"; J.null ]) search_resp)
      with
      | Ok r -> r.X.results = Some [ J.int 1; J.str "x"; J.null ]
      | Error () -> false );
    ( "search response duplicate output rejected",
      err
        (X.search_response_of_json (add_on "output" (J.str "y") search_resp))
    );
    ( "search response encrypted wrong type rejected",
      err
        (X.search_response_of_json
           (set_on "encrypted_output" (J.int 1) search_resp)) );
    ( "search response unknown field ignored",
      ok (X.search_response_of_json (add_on "extra" (J.int 1) search_resp)) );
    (* ImageResponse / ImageData / metadata *)
    ( "image response valid",
      match X.image_response_of_json image_resp with
      | Ok r ->
          r.X.created = 1700000000L
          && r.X.background = Some AE.Transparent
          && List.length r.X.data = 1
      | Error _ -> false );
    ( "image response missing background size default none",
      match
        X.image_response_of_json
          (J.obj [ ("created", J.int 1); ("data", J.arr []) ])
      with
      | Ok r -> r.X.background = None && r.X.size = None
      | Error _ -> false );
    ( "image response missing created rejected",
      err
        (X.image_response_of_json (drop_on "created" image_resp_fields)) );
    ( "image response missing data rejected",
      err (X.image_response_of_json (drop_on "data" image_resp_fields)) );
    ( "image response created hex rejected",
      err
        (X.image_response_of_json (set_on "created" (num "0x10") image_resp))
    );
    ( "image response created leading zero rejected",
      err
        (X.image_response_of_json (set_on "created" (num "01") image_resp)) );
    ( "image response created negative rejected",
      err
        (X.image_response_of_json (set_on "created" (num "-1") image_resp)) );
    ( "image response background unknown rejected",
      err
        (X.image_response_of_json
           (set_on "background" (J.str "white") image_resp)) );
    ( "image response background case rejected",
      err
        (X.image_response_of_json
           (set_on "background" (J.str "Transparent") image_resp)) );
    ( "image response duplicate created rejected",
      err
        (X.image_response_of_json (add_on "created" (J.int 2) image_resp)) );
    ( "image data missing b64 rejected",
      err
        (X.image_response_of_json
           (set_on "data"
              (J.arr [ drop_on "b64_json" image_data_fields ])
              image_resp)) );
    ( "image data duplicate b64 rejected",
      err
        (X.image_response_of_json
           (set_on "data"
              (J.arr [ add_on "b64_json" (J.str "eA==") (J.obj image_data_fields) ])
              image_resp)) );
    ( "image data missing generation defaults none",
      match
        X.image_response_of_json
          (set_on "data"
             (J.arr [ drop_on "generation_id" image_data_fields ])
             image_resp)
      with
      | Ok r -> (List.hd r.X.data).X.generation_id = None
      | Error _ -> false );
    ( "image data generation wrong type rejected",
      err
        (X.image_response_of_json
           (set_on "data"
              (J.arr
                 [
                   set_on "generation_id" (J.int 1) (J.obj image_data_fields);
                 ])
              image_resp)) );
    ( "image metadata non-object collapses empty",
      match
        X.image_response_of_json
          (set_on "data"
             (J.arr
                [
                  set_on "image_metadata" (J.str "x")
                    (J.obj image_data_fields);
                ])
             image_resp)
      with
      | Ok r -> (List.hd r.X.data).X.image_metadata = []
      | Error _ -> false );
    ( "image metadata null collapses empty",
      match
        X.image_response_of_json
          (set_on "data"
             (J.arr
                [
                  set_on "image_metadata" J.null (J.obj image_data_fields);
                ])
             image_resp)
      with
      | Ok r -> (List.hd r.X.data).X.image_metadata = []
      | Error _ -> false );
    ( "image metadata duplicate key last wins",
      X.image_metadata_of_raw "{\"w\":1,\"w\":2}" = [ ("w", J.int 2) ] );
    ( "image metadata garbage collapses empty",
      X.image_metadata_of_raw "not json" = [] );
    ( "image response unknown field ignored",
      ok (X.image_response_of_json (add_on "extra" (J.int 1) image_resp)) );
    (* GifOptions *)
    ( "gif valid",
      match
        X.gif_options_of_json
          (J.obj [ ("frame_count", J.int 9); ("frame_duration_ms", J.int 200) ])
      with
      | Ok g -> g.X.frame_count = Some 9 && g.X.frame_duration_ms = Some 200
      | Error () -> false );
    ( "gif empty defaults none",
      match X.gif_options_of_json (J.obj []) with
      | Ok g -> g.X.frame_count = None && g.X.frame_duration_ms = None
      | Error () -> false );
    ( "gif null arms none",
      match
        X.gif_options_of_json
          (J.obj [ ("frame_count", J.null); ("frame_duration_ms", J.null) ])
      with
      | Ok g -> g.X.frame_count = None
      | Error () -> false );
    ( "gif duplicate frame_count rejected",
      err
        (X.gif_options_of_json
           (J.obj [ ("frame_count", J.int 9); ("frame_count", J.int 10) ])) );
    ( "gif frame_count negative rejected",
      err (X.gif_options_of_json (J.obj [ ("frame_count", num "-1") ])) );
    ( "gif frame_count above u32 rejected",
      err
        (X.gif_options_of_json (J.obj [ ("frame_count", num "4294967296") ]))
    );
    ( "gif frame_count u32 max valid",
      match
        X.gif_options_of_json (J.obj [ ("frame_count", num "4294967295") ])
      with
      | Ok g -> g.X.frame_count = Some 4294967295
      | Error () -> false );
    ( "gif frame_count hex rejected",
      err (X.gif_options_of_json (J.obj [ ("frame_count", num "0x9") ])) );
    ( "gif frame_count fraction rejected",
      err (X.gif_options_of_json (J.obj [ ("frame_count", num "9.0") ])) );
    ( "gif frame_duration wrong type rejected",
      err
        (X.gif_options_of_json
           (J.obj [ ("frame_duration_ms", J.str "200") ])) );
    ( "gif unknown field ignored",
      ok (X.gif_options_of_json (J.obj [ ("extra", J.int 1) ])) );
    ( "gif non-object rejected", err (X.gif_options_of_json (J.arr [])) );
  ]

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
