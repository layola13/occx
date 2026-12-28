(* Shallow-pin deepening round 11 (2026-12-24), protocol line:
   executable semantic 1:1 pins for 47 Registered_semantics cases
   of the app-server-protocol crate: turn_metadata_extractors/
   mcp_tests.rs 23, protocol/common_tests.rs 5, experimental_api.rs
   5, protocol/v2/user_verification_tests.rs 4,
   protocol/v2/remote_control_tests.rs 3, protocol/v2/
   config_tests.rs 2, protocol/voice_backend_contract_tests.rs 2,
   protocol/v2/model_provider_error_tests.rs 1,
   export_user_verification_tests.rs 2. Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against the production bodies: extract dispatch in
   Codex_turn_metadata_extractors_mcp + record wire rendering in
   Codex_turn_metadata_records, wire codecs in
   Codex_app_server_wire_codecs, and filter_ts/filter_json in
   Codex_regexp_pydantic_interpreter.
   Modelled deltas pinned at their observable surface, as in prior
   rounds: items are fed as the camelCase ThreadItemPayload wire
   JSON upstream deserializes from, records compared through
   their serde wire rendering, JSON equality canonical (object
   field order is not observable in serde_json::Value); the
   generated elicitation TS/JSON fed to the export filters is the
   upstream generated shape (verification arm first, then the
   stable fixture arms); the non-UTF8 PathBuf is carried as raw
   bytes where upstream serialization fails.
   ococ overlap (registered only, per standing rule): ococ has no
   codex app-server MCP/wire surface; nothing reused. *)

module J = Codex_json
module Records = Codex_turn_metadata_records
module Extractors = Codex_turn_metadata_extractors_mcp
module Wire = Codex_app_server_wire_codecs
module Export_filter = Codex_regexp_pydantic_interpreter

let all cases = List.for_all (fun ok -> ok) cases

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (key, value) -> (key, canonical value)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let has_field json key = J.find key json <> None

let index json i =
  match json with
  | J.Array values -> (try List.nth values i with _ -> J.Null)
  | _ -> J.Null

let length = function J.Array values -> List.length values | _ -> -1

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

(* Immutable field set / nested set, mirroring upstream's
   item["a"]["b"] = json!(...) mutations. *)
let set_field json key value =
  match json with
  | J.Object fields ->
      J.Object
        (if List.mem_assoc key fields then
           List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fields
         else fields @ [ (key, value) ])
  | _ -> J.Object [ (key, value) ]

let rec set_path json path value =
  match path with
  | [] -> value
  | key :: rest -> set_field json key (set_path (field json key) rest value)

let resource_activities = "openai/resourceActivities"

let call id server tool result =
  J.obj
    [ ("type", J.some (J.String "mcpToolCall"));
      ("id", J.some (J.String id));
      ("server", J.some (J.String server));
      ("tool", J.some (J.String tool));
      ("status", J.some (J.String "completed"));
      ( "arguments",
        J.some (parse {|{"privateBody":"the original item retains this"}|}) );
      ("result", J.some result) ]

(* facts(): extract each item; None if any item declines. *)
let facts items =
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | item :: rest -> (
        match Extractors.extract item false with
        | None -> None
        | Some records ->
            go
              (List.rev_append (List.map Records.record_to_json records) acc)
              rest)
  in
  go [] items

let facts_exn items = match facts items with Some rows -> rows | None -> []

let hosted tool result =
  call "hosted" "codex_apps" tool
    (J.obj
       [ ("content", J.some (J.Array []));
         ("structuredContent", J.some result) ])

let receipt item =
  match facts [ item ] with
  | Some [ record ] ->
      if field record "type" = J.String "mcpToolCall" then
        Some (field record "card")
      else None
  | _ -> None

let json_string value = J.String (J.to_string value)

(* ---- turn_metadata_extractors/mcp_tests.rs ---- *)

let checks_mcp =
  [ ( "a_call_keeps_all_resource_occurrences_in_source_order",
      let resources =
        J.Array
          (List.init 300 (fun i ->
               J.obj
                 [ ("id", J.some (J.String "page-a"));
                   ("url", J.some (J.String "https://example.com/page-a"));
                   ( "title",
                     J.some (J.String ("Edit " ^ string_of_int i)) );
                   ( "activities",
                     J.some
                       (J.Array
                          [ J.String "updated"; J.String "read";
                            J.String "updated" ]) );
                   ("mimeType", J.some (J.String "text/plain")) ]))
      in
      let result =
        J.obj
          [ ("content", J.some (J.Array []));
            ( "_meta",
              J.some
                (J.obj
                   [ ( resource_activities,
                       J.some
                         (J.obj
                            [ ("version", J.some (J.int 1));
                              ("resources", J.some resources) ]) ) ]) ) ]
      in
      match facts [ call "edit" "docs" "edit" result ] with
      | Some [ record ] ->
          let rows = field record "resources" in
          length rows = 300
          && List.for_all
               (fun i ->
                 json_eq (index rows i)
                   (J.obj
                      [ ("id", J.some (J.String "page-a"));
                        ( "url",
                          J.some (J.String "https://example.com/page-a") );
                        ( "title",
                          J.some (J.String ("Edit " ^ string_of_int i)) );
                        ("mimeType", J.some (J.String "text/plain"));
                        ( "activities",
                          J.some
                            (J.Array [ J.String "read"; J.String "updated" ])
                        ) ]))
               (List.init 300 (fun i -> i))
      | _ -> false );
    ( "observed_notion_fetch_result_supplies_the_page_read",
      let page =
        parse
          {|{"id":"page-a","url":"https://app.notion.com/p/page-a","title":"Recorded page","text":"Private page body","metadata":{"type":"page"}}|}
      in
      let result =
        J.obj
          [ ( "content",
              J.some
                (J.Array
                   [ J.obj
                       [ ("type", J.some (J.String "text"));
                         ("text", J.some (json_string page)) ] ]) );
            ("structuredContent", J.some page) ]
      in
      let bare = facts_exn [ call "fetch" "notion" "fetch" result ] in
      let records =
        facts_exn [ call "fetch" "notion" "notion-fetch" result ]
      in
      let empty =
        set_path result [ "_meta"; resource_activities ]
          (parse {|{"version":1,"resources":[]}|})
      in
      let empty_records =
        facts_exn [ call "fetch" "notion" "notion-fetch" empty ]
      in
      let invalid =
        set_path result [ "_meta"; resource_activities ]
          (parse {|{"version":2,"resources":[]}|})
      in
      all
        [ json_eq (field (index (J.Array bare) 0) "resources") (J.Array []);
          json_eq (index (J.Array records) 0)
            (parse
               {|{"type":"mcpToolCall","server":"notion","tool":"notion-fetch","pluginId":null,"appContext":null,"resourceUri":null,"providers":null,"hasExplicitResourceActivities":false,"resources":[{"id":"page-a","url":"https://app.notion.com/p/page-a","title":"Recorded page","activities":["read"]}]}|});
          field (index (J.Array empty_records) 0)
            "hasExplicitResourceActivities"
          = J.Bool true;
          json_eq
            (field (index (J.Array empty_records) 0) "resources")
            (J.Array []);
          facts [ call "fetch" "notion" "fetch" invalid ] = None ] );
    ( "widgets_and_errors_keep_the_call_listable_but_require_the_original_item",
      let widget =
        set_field
          (call "widget" "docs" "view" (parse {|{"content":[]}|}))
          "mcpAppUi"
          (parse
             {|{"resourceUri":"ui://docs/view","preferredModelDisplayMode":"inline"}|})
      in
      let session =
        call "session" "docs" "view"
          (parse
             {|{"content":[],"_meta":{"openai/widgetSessionId":"private"}}|})
      in
      let sources =
        parse
          {|{"version":1,"resources":[{"id":"guide","url":"https://example.org/guide","activities":["read"]}]}|}
      in
      let failed =
        call "failed" "docs" "view" J.Null
        |> (fun item -> set_field item "status" (J.String "failed"))
        |> fun item ->
        set_field item "result"
          (J.obj
             [ ("content", J.some (J.Array []));
               ( "_meta",
                 J.some (J.obj [ (resource_activities, J.some sources) ]) )
             ])
      in
      let proxy =
        call "proxy" "codex_apps" "view"
          (parse
             {|{"content":[],"structuredContent":{"content":[],"isError":true,"meta":{},"structuredContent":null}}|})
        |> (fun item ->
             set_field item "appContext" (parse {|{"connectorId":"guide"}|}))
        |> (fun item ->
             set_path item
               [ "result"; "structuredContent"; "meta"; "openai/toolSource" ]
               (parse {|{"version":2}|}))
        |> fun item ->
        set_path item [ "result"; "_meta" ]
          (J.obj [ (resource_activities, J.some sources) ])
      in
      let legacy =
        set_field
          (call "legacy" "docs" "view" (parse {|{"content":[]}|}))
          "mcpAppResourceUri" (J.String "ui://docs/legacy")
      in
      let route = set_field legacy "mcpAppResourceUri" (J.String "/guide/lookup") in
      let routing = facts_exn [ route ] in
      let route =
        set_path route [ "result"; "_meta" ]
          (parse {|{"openai/outputTemplate":"app://docs/template"}|})
      in
      let records = facts_exn [ widget; session; failed; proxy; legacy; route ] in
      let at i = index (J.Array records) i in
      all
        [ field (index (J.Array routing) 0) "resourceUri"
          = J.String "/guide/lookup";
          not (has_field (index (J.Array routing) 0) "requiresFullItem");
          List.length records = 6;
          field (at 0) "resourceUri" = J.String "ui://docs/view";
          json_eq (field (at 2) "providers") (J.Array []);
          json_eq (field (at 3) "providers") (J.Array []);
          json_eq (field (at 2) "resources") (J.Array []);
          field (index (field (at 3) "resources") 0) "url"
          = J.String "https://example.org/guide";
          List.for_all
            (fun record ->
              field record "type" = J.String "mcpToolCall"
              && field record "requiresFullItem" = J.Bool true)
            records ] );
    ( "proxy_widgets_prefer_outer_metadata_and_keep_inner_provider_credits",
      let item =
        call "proxy" "codex_apps" "lookup"
          (parse
             {|{"content":[],"_meta":{"openai/outputTemplate":"ui://outer"},"structuredContent":{"content":[],"isError":false,"meta":{},"structuredContent":null}}|})
        |> fun item ->
        set_field item "appContext" (parse {|{"connectorId":"guide"}|})
      in
      let plain = item in
      let providers = parse {|[{"id":"news","title":"News"}]|} in
      let item =
        set_path item [ "result"; "structuredContent"; "meta" ]
          (J.obj
             [ ("ui", J.some (parse {|{"resourceUri":"ui://inner"}|}));
               ( "openai/toolSource",
                 J.some
                   (J.obj
                      [ ("version", J.some (J.int 1));
                        ("providers", J.some providers) ]) ) ])
      in
      let records = facts_exn [ plain; item ] in
      all
        [ json_eq (field (index (J.Array records) 1) "providers") providers;
          List.for_all
            (fun record ->
              field record "resourceUri" = J.String "ui://outer"
              && field record "requiresFullItem" = J.Bool true)
            records ] );
    ( "provider_declarations_outside_apps_with_context_do_not_hide_resources",
      let rows =
        parse {|[{"id":"a","url":"https://example.org/a","activities":["read"]}]|}
      in
      let result =
        J.obj
          [ ("content", J.some (J.Array []));
            ( "_meta",
              J.some
                (J.obj
                   [ ("openai/toolSource", J.some (parse {|{"version":2}|}));
                     ( resource_activities,
                       J.some
                         (J.obj
                            [ ("version", J.some (J.int 1));
                              ("resources", J.some rows) ]) ) ]) ) ]
      in
      let other =
        set_field (call "other" "docs" "lookup" result) "appContext"
          (parse {|{"connectorId":"docs"}|})
      in
      let no_context = call "lookup" "codex_apps" "lookup" result in
      List.for_all
        (fun record ->
          has_field record "providers"
          && field record "providers" = J.Null
          && json_eq (field record "resources") rows)
        (facts_exn [ other; no_context ]) );
    ( "unsafe_urls_and_missing_activities_decline_the_item",
      List.for_all
        (fun resource ->
          let result =
            J.obj
              [ ("content", J.some (J.Array []));
                ( "_meta",
                  J.some
                    (J.obj
                       [ ( resource_activities,
                           J.some
                             (J.obj
                                [ ("version", J.some (J.int 1));
                                  ( "resources",
                                    J.some (J.Array [ parse resource ]) ) ]) )
                       ]) ) ]
          in
          facts [ call "fetch" "docs" "fetch" result ] = None)
        [ {|{"id":"a","url":"https://user@example.com","activities":["read"]}|};
          {|{"id":"a","url":"https://example.com","actions":["read"]}|};
          {|{"id":"a","url":"https://example.com","title":null,"activities":["read"]}|}
        ] );
    ( "provider_credits_preserve_defaults_explicit_empty_and_source_order",
      let credits id providers =
        set_field
          (call id "codex_apps" "lookup"
             (J.obj
                [ ("content", J.some (J.Array []));
                  ( "structuredContent",
                    J.some
                      (J.obj
                         [ ("content", J.some (J.Array []));
                           ("isError", J.some (J.Bool false));
                           ( "structuredContent",
                             J.some (parse {|{"body":"private"}|}) );
                           ( "meta",
                             J.some
                               (J.obj
                                  [ ( "openai/toolSource",
                                      J.some
                                        (J.obj
                                           [ ("version", J.some (J.int 1));
                                             ( "providers",
                                               J.some providers ) ]) ) ]) )
                         ]) ) ]))
          "appContext" (parse {|{"connectorId":"lookup"}|})
      in
      let sparse =
        parse
          {|[{"id":"news","title":"News","icons":[{"src":"https://example.org/icon"}]},{"id":"maps","title":"Maps","icons":[{"src":"https://user@example.org"}]},{"id":"docs","title":"Docs","icons":[{"src":false}]},{"id":"books","title":"Books","icons":[{"src":"https://example.org","theme":null}]}]|}
      in
      let sparse_records = facts_exn [ credits "sparse" sparse ] in
      let providers =
        J.Array
          (List.init 32 (fun i ->
               J.obj
                 [ ("id", J.some (J.String ("news-" ^ string_of_int i)));
                   ("title", J.some (J.String "News"));
                   ("icons", J.some (J.Array []));
                   ("accessMode", J.some (J.String "web"));
                   ("delayMinutes", J.some (J.int 10)) ]))
      in
      let records =
        facts_exn
          [ call "default" "docs" "fetch" (parse {|{"content":[]}|});
            credits "empty" (J.Array []);
            credits "attributed" providers ]
      in
      let at i = index (J.Array records) i in
      all
        [ json_eq
            (field (index (J.Array sparse_records) 0) "providers")
            (parse
               {|[{"id":"news","title":"News","icons":[{"src":"https://example.org/icon"}]},{"id":"maps","title":"Maps"},{"id":"docs","title":"Docs"},{"id":"books","title":"Books"}]|});
          facts
            [ credits "invalid"
                (parse {|[{"id":"news","title":"News","delayMinutes":null}]|}) ]
          = None;
          List.length records = 3;
          has_field (at 0) "providers" && field (at 0) "providers" = J.Null;
          json_eq (field (at 1) "providers") (J.Array []);
          json_eq (field (at 2) "providers") providers;
          not (contains (J.to_string (J.Array records)) "private") ] );
    ( "hosted_task_stays_listable_but_needs_the_original_assignment",
      let item =
        set_field
          (call "task" "cloud_asb_thread_management" "create_thread"
             (parse
                {|{"content":[],"structuredContent":{"threadId":"child","turnId":"first"}}|}))
          "arguments" (parse {|{"assignment":"Inspect the patch"}|})
      in
      let plugin = set_field item "pluginId" (J.String "other") in
      let app =
        set_field item "appContext" (parse {|{"connectorId":"other"}|})
      in
      let records = facts_exn [ item; plugin; app ] in
      all
        [ field (index (J.Array records) 0) "requiresFullItem" = J.Bool true;
          not (has_field (index (J.Array records) 0) "card");
          List.for_all
            (fun record -> not (has_field record "requiresFullItem"))
            (match records with _ :: rest -> rest | [] -> []) ] );
    ( "connector_sources_use_outer_activities_and_require_only_missing_details",
      let rows =
        parse
          {|{"version":1,"resources":[{"id":"a","url":"https://example.org/a","activities":["read"]}]}|}
      in
      let item =
        call "lookup" "codex_apps" "lookup"
          (J.obj
             [ ("content", J.some (J.Array []));
               ( "structuredContent",
                 J.some
                   (J.obj
                      [ ("content", J.some (J.Array []));
                        ("isError", J.some (J.Bool false));
                        ("structuredContent", J.some J.Null);
                        ( "meta",
                          J.some
                            (J.obj [ (resource_activities, J.some rows) ]) )
                      ]) ) ])
      in
      let nested = facts_exn [ item ] in
      let item =
        item
        |> (fun item ->
             set_field item "appContext"
               (parse
                  {|{"connectorId":"connector_openai_findata","resourceUri":"/findata/lookup"}|}))
        |> fun item ->
        set_path item [ "result"; "_meta" ]
          (J.obj [ (resource_activities, J.some rows) ])
      in
      let plain = facts_exn [ item ] in
      let citation =
        set_path item [ "result"; "_meta"; "openai/inline-resources" ]
          (parse
             {|{"ref":{"mimeType":"application/vnd.openai.citation+json","value":{"url":"https://example.org/a"}}}|})
      in
      let item =
        set_path item [ "result"; "structuredContent" ]
          (parse {|{"company_pages":[{"id":"company"}]}|})
      in
      let plain0 = index (J.Array plain) 0 in
      all
        [ field (index (J.Array nested) 0) "hasExplicitResourceActivities"
          = J.Bool false;
          json_eq (field (index (J.Array nested) 0) "resources") (J.Array []);
          json_eq (field plain0 "resources") (field rows "resources");
          field plain0 "resourceUri" = J.Null;
          field (field plain0 "appContext") "resourceUri"
          = J.String "/findata/lookup";
          not (has_field plain0 "requiresFullItem");
          List.for_all
            (fun record -> field record "requiresFullItem" = J.Bool true)
            (facts_exn [ citation; item ]) ] );
    ( "environment_is_one_card_without_secret_values",
      let setup =
        set_field
          (call "env" "codex_app" "finalize_environment"
             (parse {|{"content":[]}|}))
          "arguments"
          (parse
             {|{"name":"build","access":"private","networkEnabled":true,"repositories":["api","web","worker"],"secretNames":["TOKEN","KEY","USER","PASSWORD"]}|})
      in
      let card =
        field setup "arguments"
        |> (fun card -> set_field card "type" (J.String "environmentSetup"))
        |> fun card -> set_field card "success" (J.Bool true)
      in
      let setup =
        set_path setup [ "arguments"; "secretValues" ]
          (parse {|{"TOKEN":"sensitive"}|})
      in
      let domains =
        J.Array
          (List.map
             (fun c -> J.String (String.make 1 c ^ ".example.org"))
             [ 'a'; 'b'; 'c'; 'd'; 'e'; 'f'; 'g'; 'h'; 'i' ])
      in
      let variants_ok =
        List.for_all
          (fun list ->
            let setup =
              if list = J.Null then setup
              else set_path setup [ "arguments"; "networkDomains" ] list
            in
            let card = set_field card "networkDomains" list in
            match facts [ setup ] with
            | Some [ record ] -> json_eq (field record "card") card
            | _ -> false)
          [ J.Null; J.Array []; domains ]
      in
      variants_ok
      && facts [ set_path setup [ "arguments"; "networkDomains" ] J.Null ]
         = None );
    ( "created_task_uses_only_the_first_text_block",
      let task first =
        let content =
          J.Array
            [ first;
              parse
                {|{"type":"text","text":"{\"threadId\":\" child \",\"hostId\":\" remote \",\"clientThreadId\":\"client-new-thread:pending\"}"}|}
            ]
        in
        call "task" "codex_app" "create_thread"
          (J.obj [ ("content", J.some content) ])
      in
      let records =
        facts_exn [ task (parse {|{"type":"image","data":"preview"}|}) ]
      in
      let variants_ok =
        List.for_all
          (fun (kind, id, host, expected) ->
            let text =
              J.obj
                [ ("kind", J.some (J.String kind));
                  ("threadId", J.some (J.String " "));
                  ("clientThreadId", J.some (J.String id));
                  ("hostId", J.some host) ]
            in
            let rows =
              facts_exn
                [ task
                    (J.obj
                       [ ("type", J.some (J.String "text"));
                         ("text", J.some (json_string text)) ]) ]
            in
            json_eq
              (field (index (J.Array rows) 0) "card")
              (J.obj
                 [ ("type", J.some (J.String "createdTask"));
                   ("kind", J.some (J.String kind));
                   ("threadId", J.some J.Null);
                   ("clientThreadId", J.some (J.String expected));
                   ("hostId", J.some host);
                   ("target", J.some J.Null) ]))
          [ ("codex", "client-new-thread:pending ", J.String "remote",
             "client-new-thread:pending ");
            ("chatgpt", " pending ", J.Null, "pending") ]
      in
      let declines_ok =
        List.for_all
          (fun text ->
            facts
              [ task
                  (J.obj
                     [ ("type", J.some (J.String "text"));
                       ("text", J.some (J.String text)) ]) ]
            = None)
          [ "Starting";
            {|{"threadId":"other","hostId":" "}|};
            {|{"clientThreadId":" client-new-thread:pending"}|};
            {|{"kind":"chatgpt","clientThreadId":" "}|};
            {|{"threadId":"other","kind":null}|};
            {|{"threadId":"other","hostId":null}|} ]
      in
      all
        [ json_eq
            (field (index (J.Array records) 0) "card")
            (parse
               {|{"type":"createdTask","kind":"codex","threadId":"child","clientThreadId":null,"hostId":"remote","target":null}|});
          variants_ok; declines_ok ] );
    ( "automation_accepts_a_status_line_but_not_competing_results",
      let result =
        parse
          {|{"mode":"delete","automationId":"job","deleteStatus":"deleted","snapshot":{"kind":"cron","name":"Digest","rrule":"FREQ=DAILY","prompt":"private"}}|}
      in
      let automation intro =
        J.obj
          [ ("type", J.some (J.String "dynamicToolCall"));
            ("id", J.some (J.String "auto"));
            ("namespace", J.some (J.String "codex_app"));
            ("tool", J.some (J.String "automation_update"));
            ("status", J.some (J.String "completed"));
            ("success", J.some (J.Bool true));
            ( "arguments",
              J.some (parse {|{"mode":"delete","id":"requested"}|}) );
            ( "contentItems",
              J.some
                (J.Array
                   [ J.obj
                       [ ("type", J.some (J.String "inputText"));
                         ("text", J.some (J.String intro)) ];
                     J.obj
                       [ ("type", J.some (J.String "inputText"));
                         ("text", J.some (json_string result)) ] ]) ) ]
      in
      let set_second_text item text =
        set_field item "contentItems"
          (J.Array
             [ index (field item "contentItems") 0;
               J.obj
                 [ ("type", J.some (J.String "inputText"));
                   ("text", J.some (J.String text)) ] ])
      in
      let records = facts_exn [ automation "Deleted automation in the app." ] in
      let missing =
        set_second_text (automation "")
          {|{"mode":"delete","automationId":"job","deleteStatus":"not_found"}|}
      in
      let invalid_id =
        set_path (automation "") [ "arguments"; "id" ] (J.String " ")
      in
      let invalid_snapshot =
        set_second_text (automation "")
          {|{"mode":"delete","automationId":"job","deleteStatus":"deleted","snapshot":{"name":"Digest"}}|}
      in
      all
        [ json_eq
            (field (index (J.Array records) 0) "card")
            (parse
               {|{"type":"automationDelete","automationId":"job","status":"deleted","snapshot":{"kind":"cron","name":"Digest","rrule":"FREQ=DAILY"}}|});
          json_eq
            (field (index (J.Array (facts_exn [ missing ])) 0) "card")
            (parse
               {|{"type":"automationDelete","automationId":"job","status":"not_found","snapshot":null}|});
          facts [ automation {|{"deleteStatus":"not_found"}|} ] = None;
          facts [ invalid_id ] = None;
          facts [ invalid_snapshot ] = None ] );
    ( "automation_view_keeps_its_requested_id_and_declines_unrelated_results",
      let view =
        parse
          {|{"type":"dynamicToolCall","id":"view","namespace":"codex_app","tool":"automation_update","status":"completed","success":true,"arguments":{"mode":"view","id":"wanted"},"contentItems":[{"type":"inputText","text":"Rendered automation card in the app."}]}|}
      in
      let extra = set_path view [ "arguments"; "name" ] (J.String "other") in
      let unrelated =
        set_field view "contentItems"
          (J.Array
             [ parse
                 {|{"type":"inputText","text":"{\"automationId\":\"other\",\"mode\":\"bogus\"}"}|}
             ])
      in
      all
        [ json_eq
            (field (index (J.Array (facts_exn [ view ])) 0) "card")
            (parse {|{"type":"automationView","automationId":"wanted"}|});
          facts [ extra ] = None;
          facts [ unrelated ] = None ] );
    ( "unnamespaced_review_preserves_disclosure_but_cannot_create_a_task",
      let item =
        parse
          {|{"type":"dynamicToolCall","id":"review","tool":"request_environment_input","status":"completed","success":true,"arguments":{"mode":"review"},"contentItems":[{"type":"inputText","text":"{\"threadId\":\"other\"}"}]}|}
      in
      (match facts [ item ] with
       | Some [ record ] ->
           json_eq record
             (parse {|{"type":"toolCard","card":{"type":"environmentReview"}}|})
       | _ -> false)
      && facts [ set_field item "tool" (J.String "create_thread") ] = None ) ]

let checks_mcp_hosted =
  [ ( "sites_use_the_invocation_uri_without_matching_sharepoint_content",
      let result =
        parse
          {|{"project_id":"web","id":"d1","version_id":"v1","status":"pending","is_async_publication":true}|}
      in
      let item =
        hosted "deploy_private_site_version" result
        |> fun item ->
        set_path item
          [ "result"; "structuredContent"; "schedule_suggestion" ]
          (parse {|{"title":"Digest","prompt":" "}|})
      in
      let prefixes_ok =
        List.for_all
          (fun prefix ->
            let item =
              set_field item "mcpAppResourceUri"
                (J.String (prefix ^ "deploy_private_site_version"))
            in
            match receipt item with
            | Some card ->
                json_eq card
                  (J.obj
                     [ ("type", J.some (J.String "site"));
                       ("receipt", J.some result) ])
            | None -> false)
          [ "/sites/";
            "/connector_20205bf7d4e99a89d7154bb849718324/implicit_link::connector_20205bf7d4e99a89d7154bb849718324/"
          ]
      in
      let drive_item =
        set_field item "mcpAppResourceUri"
          (J.String
             "/connector_20205bf7d4e99a89d7154bb849718324/implicit_link::connector_20205bf7d4e99a89d7154bb849718324/deploy_private_site_version")
        |> (fun item -> set_field item "tool" (J.String "google.drive.fetch"))
        |> fun item ->
        set_path item [ "result"; "structuredContent"; "url" ]
          (J.String "https://docs.google.com/document/d/report")
      in
      let other =
        hosted "sharepoint.fetch" (J.obj [])
        |> fun item ->
        set_path item [ "result"; "content" ]
          (parse
             {|[{"type":"resource_link","uri":"https://example.sharepoint.com/sites/team"}]|})
      in
      all
        [ prefixes_ok; facts [ drive_item ] = None;
          receipt other = Some J.Null ] );
    ( "sites_keep_only_publication_and_schedule_display_fields",
      (* receipt() plus the cached-card round trip: the card wire
         re-decodes through the record layer unchanged (modelled by
         canonical re-render equality). *)
      let receipt_cached item =
        match receipt item with
        | Some card ->
            if json_eq (parse (J.to_string card)) card then Some card
            else None
        | None -> None
      in
      let published_ok =
        List.for_all
          (fun current ->
            let published =
              J.obj
                [ ("project_id", J.some (J.String "web"));
                  ("id", J.some (J.String "d2"));
                  ("kind", J.some (J.String "publish"));
                  ("status", J.some (J.String "succeeded"));
                  ("is_current", J.some (J.Bool current));
                  ( "url",
                    J.some (J.String "https://Example.org:443/Live?ref=%2f") )
                ]
            in
            let item =
              hosted "sites.republish_site"
                (J.obj [ ("result", J.some published) ])
              |> (fun item ->
                   set_path item
                     [ "result"; "structuredContent"; "result"; "source" ]
                     (J.String "private"))
              |> fun item ->
              set_field item "arguments"
                (parse
                   {|{"project_id":"web","archive":"private","archive_path":"private"}|})
            in
            match receipt_cached item with
            | Some card ->
                json_eq card
                  (J.obj
                     [ ("type", J.some (J.String "site"));
                       ("receipt", J.some published) ])
            | None -> false)
          [ true; false ]
      in
      let deployment =
        parse
          {|{"project_id":"web","id":"d1","version_id":"v1","status":"pending","is_async_publication":true}|}
      in
      let basic =
        J.obj
          [ ("id", J.some (J.String "web"));
            ("deployment", J.some deployment);
            ("has_mcp", J.some J.Null);
            ("schedule_suggestion", J.some J.Null);
            ("error", J.some (parse {|{"message":"private"}|})) ]
        |> fun basic ->
        set_path basic [ "deployment"; "archive_path" ] (J.String "private")
      in
      let basic_ok =
        match receipt_cached (hosted "sites.create_and_deploy_basic_site" basic) with
        | Some card ->
            json_eq (field card "receipt")
              (J.obj
                 [ ("id", J.some (J.String "web"));
                   ("deployment", J.some deployment);
                   ("error", J.some (J.Bool true));
                   ("has_mcp", J.some J.Null);
                   ("schedule_suggestion", J.some J.Null) ])
        | None -> false
      in
      let suggestion prompt schedule =
        receipt_cached
          (hosted "sites.validate_suggested_schedule"
             (J.obj
                [ ("project_id", J.some (J.String "web"));
                  ( "mcp_connection",
                    J.some (parse {|{"plugin_id":"private"}|}) );
                  ( "schedule_suggestion",
                    J.some
                      (J.obj
                         [ ("title", J.some (J.String "Digest"));
                           ("prompt", J.some (J.String prompt));
                           ("schedule", J.some schedule) ]) ) ]))
      in
      let suggestion_ok =
        List.for_all
          (fun schedule ->
            match suggestion "private" schedule with
            | Some card ->
                json_eq (field card "receipt")
                  (J.obj
                     [ ("project_id", J.some (J.String "web"));
                       ("mcp_connection", J.some (J.obj []));
                       ( "schedule_suggestion",
                         J.some
                           (J.obj
                              [ ("title", J.some (J.String "Digest"));
                                ("schedule", J.some schedule) ]) ) ])
            | None -> false)
          [ J.String "FREQ=DAILY"; J.Null ]
        &&
        match suggestion "private" (J.int 42) with
        | Some card ->
            json_eq (field card "receipt")
              (parse {|{"project_id":"web","mcp_connection":{}}|})
        | None -> false
      in
      all
        [ published_ok;
          facts
            [ hosted "sites.publish"
                (parse
                   {|{"structuredContent":false,"structured_content":{"project_id":"web"}}|})
            ]
          = None;
          basic_ok; suggestion_ok ] );
    ( "browser_preserves_call_order_and_session_identity_without_private_details",
      let surface =
        parse
          {|{"kind":"browserUse","backend":"chrome","browserFamily":"edge","extensionInstanceId":"ext","sessionEnded":true,"openTabs":[],"browserId":"b1","history":{"provider":"edge","browser_id":"b1"}}|}
      in
      let item =
        call "browser" "cua_repl" "js"
          (J.obj
             [ ("content", J.some (J.Array []));
               ( "_meta",
                 J.some
                   (J.obj
                      [ ( "browser_use",
                          J.some (parse {|{"url":"https://example.org"}|}) );
                        ("codex/toolSurface", J.some surface) ]) ) ])
        |> (fun item ->
             set_path item [ "arguments"; "title" ]
               (J.String " Read guide "))
        |> (fun item ->
             set_path item
               [ "result"; "_meta"; "codex/toolSurface"; "screenshot" ]
               (parse
                  {|{"url":"private","pageUrl":"https://example.org/old"}|}))
        |> fun item ->
        set_path item
          [ "result"; "_meta"; "codex/toolSurface"; "webMcpCalls" ]
          (parse
             {|[{"kind":"listTools","name":"webmcp_list_tools"},{"kind":"invokeTool","name":"status"},{"kind":"invokeTool","name":"query","title":"Check conditions","sourceHostname":"example.org","inputJson":"private","outputJson":"private"}]|})
      in
      let expected =
        set_field surface "webMcpCalls"
          (parse
             {|[{"kind":"listTools","name":"webmcp_list_tools"},{"kind":"invokeTool","name":"status"},{"kind":"invokeTool","name":"query","title":"Check conditions","sourceHostname":"example.org","hasDetails":true}]|})
      in
      let malformed =
        set_path item
          [ "result"; "_meta"; "codex/toolSurface"; "webMcpCalls" ]
          (J.Array
             [ parse {|{"kind":"listTools","name":"webmcp_list_tools"}|};
               parse
                 {|{"kind":"invokeTool","name":"status","readOnlyHint":"yes"}|};
               parse
                 {|{"kind":"invokeTool","name":"query","title":"Check conditions","sourceHostname":"example.org","inputJson":"private","outputJson":"private"}|}
             ])
      in
      let leaking =
        item
        |> (fun item ->
             set_path item
               [ "result"; "_meta"; "codex/toolSurface"; "history";
                 "screenshot" ]
               (J.Bool true))
        |> fun item ->
        set_path item
          [ "result"; "_meta"; "codex/toolSurface"; "screenshot";
            "canPersist" ]
          (J.Bool true)
      in
      all
        [ (match receipt item with
           | Some card ->
               json_eq card
                 (J.obj
                    [ ("type", J.some (J.String "browserTool"));
                      ( "pageUrl",
                        J.some (J.String "https://example.org") );
                      ("title", J.some (J.String "Read guide"));
                      ("computerUseChrome", J.some (J.Bool false));
                      ("surface", J.some expected) ])
           | None -> false);
          (match receipt malformed with
           | Some card -> not (has_field (field card "surface") "webMcpCalls")
           | None -> false);
          facts [ leaking ] = None ] );
    ( "computer_use_preserves_only_native_app_identity_and_chrome_usage",
      let item =
        call "native" "node_repl" "js"
          (parse
             {|{"content":[],"_meta":{"codex/computerUseChrome":true,"codex/toolSurface":{"kind":"computerUse","app":{"kind":"appId","appId":"com.example.App","title":"private"}}}}|})
      in
      match receipt item with
      | Some card ->
          json_eq card
            (parse
               {|{"type":"browserTool","pageUrl":null,"title":null,"computerUseChrome":true,"surface":{"kind":"computerUse","app":{"kind":"appId","appId":"com.example.App"}}}|})
      | None -> false );
    ( "page_titles_follow_confirmed_operations_in_request_order",
      let patch tool status =
        let item =
          hosted tool
            (J.obj
               [ ( "result",
                   J.some
                     (J.obj
                        [ ( "operation_results",
                            J.some
                              (J.Array
                                 [ parse
                                     {|{"operation_index":1,"status":"applied"}|};
                                   parse {|{"operation_index":0}|};
                                   J.obj
                                     [ ( "operation_index",
                                         J.some (J.int 2) );
                                       ( "status",
                                         J.some (J.String status) ) ] ]) )
                        ]) ) ])
          |> fun item ->
          set_field item "arguments"
            (parse
               {|{"page_id":"p","operations":[{"op":"set_title","title":"Before"},{"op":"set_title","title":"Current"},{"op":"set_title","title":"Unconfirmed"}]}|})
        in
        receipt item
      in
      let patch_ok =
        List.for_all
          (fun tool ->
            (match patch tool "rejected" with
             | Some card ->
                 json_eq card
                   (parse
                      {|{"type":"page","pageId":"p","title":"Current","activity":"updated"}|})
             | None -> false)
            && patch tool "deferred" = None)
          [ "pages_patch_page"; "pages_edit_page" ]
      in
      let structured =
        parse {|{"page_id":"p","title":"Current","through_sequence":5}|}
      in
      let read =
        hosted "pages_read_page_changes" structured
        |> (fun item ->
             set_field item "arguments" (parse {|{"page_id":"p"}|}))
        |> (fun item ->
             set_path item [ "result"; "content" ]
               (J.Array
                  [ J.obj
                      [ ("type", J.some (J.String "text"));
                        ("text", J.some (json_string structured)) ] ]))
        |> (fun item ->
             set_path item
               [ "result"; "structuredContent"; "truncated" ]
               (J.String "yes"))
        |> fun item ->
        set_path item [ "result"; "structuredContent"; "title" ]
          (J.String "Wrong")
      in
      patch_ok
      &&
      match receipt read with
      | Some card ->
          json_eq card
            (parse
               {|{"type":"page","pageId":"p","title":"Current","activity":"read"}|})
      | None -> false );
    ( "drive_keeps_distinct_aliases_even_with_explicitly_empty_resources",
      let first = "https://Docs.google.com:443/document/d/abc?tab=%2f" in
      let second = "https://drive.google.com/file/d/def" in
      let item =
        hosted "google_drive.fetch"
          (J.obj
             [ ("document_url", J.some (J.String first));
               ("url", J.some (J.String second));
               ("webViewLink", J.some (J.String second));
               ("document", J.some (J.String "private"));
               ("properties", J.some (parse {|{"title":" Brief "}|}));
               ("mime_type", J.some (J.String "text/plain")) ])
      in
      let implicit = facts_exn [ item ] in
      let aliases_ok =
        List.for_all
          (fun alias ->
            match receipt (set_field item "tool" (J.String alias)) with
            | Some card ->
                json_eq card (field (index (J.Array implicit) 0) "card")
            | None -> false)
          [ "google.drive.fetch"; "google__drive.fetch" ]
      in
      let explicit_item =
        set_path
          (set_field item "tool" (J.String "google__drive.fetch"))
          [ "result"; "_meta"; resource_activities ]
          (parse {|{"version":1,"resources":[]}|})
      in
      let explicit = facts_exn [ explicit_item ] in
      all
        [ aliases_ok;
          field (index (J.Array implicit) 0) "hasExplicitResourceActivities"
          = J.Bool false;
          field (index (J.Array explicit) 0) "hasExplicitResourceActivities"
          = J.Bool true;
          json_eq
            (field (index (J.Array implicit) 0) "card")
            (field (index (J.Array explicit) 0) "card");
          List.length explicit = 1;
          json_eq
            (field (index (J.Array explicit) 0) "card")
            (J.obj
               [ ("type", J.some (J.String "drive"));
                 ( "urls",
                   J.some (J.Array [ J.String first; J.String second ]) );
                 ("title", J.some (J.String "Brief"));
                 ("mimeType", J.some (J.String "text/plain")) ]) ] );
    ( "drive_uses_outer_proxy_metadata_only",
      let item =
        hosted "google_drive.fetch"
          (parse
             {|{"content":[],"meta":null,"isError":false,"structuredContent":{"url":"https://example.org/nested","title":"Nested"}}|})
      in
      receipt item = Some J.Null
      &&
      match
        receipt
          (set_path item [ "result"; "structuredContent"; "url" ]
             (J.String "https://example.org/outer"))
      with
      | Some card ->
          json_eq card
            (parse
               {|{"type":"drive","urls":["https://example.org/outer"],"title":null,"mimeType":null}|})
      | None -> false );
    ( "unsupported_hosted_urls_decline_the_item_instead_of_changing_its_links",
      let url = "https://user@example.org/file" in
      let drive =
        J.obj
          [ ("documentUrl", J.some (J.String url));
            ( "webViewLink",
              J.some (J.String "https://drive.google.com/file/d/abc") ) ]
      in
      facts [ hosted "google_drive.fetch" drive ] = None
      && List.for_all
           (fun site -> facts [ hosted "sites.publish" site ] = None)
           [ parse {|{"current_live_url":"data:text/plain,body"}|};
             J.obj
               [ ( "deployment",
                   J.some (J.obj [ ("url", J.some (J.String url)) ]) ) ] ] );
    ( "created_site_schedules_keep_display_fields_and_validate_all_run_times",
      let time = "2026-12-10T17:00:00Z" in
      let automation =
        parse
          {|{"id":"a","title":"Daily","schedule":"FREQ=DAILY","is_enabled":true,"display_schedule":"Daily at 9","next_run_times":["2026-12-10T17:00:00Z"]}|}
      in
      let expected =
        J.obj
          [ ("type", J.some (J.String "siteSchedule"));
            ("automation", J.some automation) ]
      in
      let automation =
        automation
        |> (fun a -> set_field a "prompt" (J.String "private"))
        |> fun a ->
        set_field a "next_run_times"
          (J.Array [ J.String time; J.String "2026-12-11T17:00:00Z" ])
      in
      let item =
        call "s" "sites" "sites_create_schedule"
          (J.obj
             [ ("content", J.some (J.Array []));
               ( "structuredContent",
                 J.some
                   (J.obj
                      [ ("success", J.some (J.Bool true));
                        ("automation", J.some automation) ]) ) ])
        |> fun item ->
        set_field item "pluginId" (J.String "sites@openai-curated-remote")
      in
      let card_of item =
        match facts [ item ] with
        | Some [ record ] -> Some (field record "card")
        | _ -> None
      in
      let aliased =
        item
        |> (fun item -> set_field item "server" (J.String "codex_apps"))
        |> (fun item -> set_field item "tool" (J.String "alias"))
        |> fun item ->
        set_field item "appContext"
          (parse
             {|{"connectorId":"connector_20205bf7d4e99a89d7154bb849718324","actionName":"create_schedule"}|})
      in
      let invalid =
        set_path aliased
          [ "result"; "structuredContent"; "automation"; "next_run_times" ]
          (J.Array [ J.String time; J.String "invalid" ])
      in
      all
        [ (match card_of item with
           | Some card -> json_eq card expected
           | None -> false);
          (match card_of aliased with
           | Some card -> json_eq card expected
           | None -> false);
          facts [ invalid ] = None ] ) ]

(* ---- protocol/common_tests.rs ---- *)

let checks_common =
  [ ( "client_response_payload_serializes_without_an_intermediate_json_value",
      (match Wire.client_response_payload_to_json Wire.Thread_archive with
       | Ok json -> J.to_string json = "{}"
       | Error _ -> false)
      &&
      match
        Wire.client_response_payload_into_client_response Wire.Thread_archive
          (Wire.Integer_id 7)
      with
      | Some response ->
          response.Wire.cres_variant = "ThreadArchive"
          && response.Wire.cres_request_id = Wire.Integer_id 7
      | None -> false );
    ( "interrupt_conversation_payload_stays_jsonrpc_only",
      let payload = Wire.Interrupt_conversation "interrupted" in
      (match Wire.client_response_payload_to_json payload with
       | Ok json -> json_eq json (parse {|{"abortReason":"interrupted"}|})
       | Error _ -> false)
      && Wire.client_response_payload_into_client_response payload
           (Wire.Integer_id 8)
         = None );
    ( "client_response_jsonrpc_parts_preserve_payloads_and_request_ids",
      let payloads =
        [ ( Wire.Fs_read_file_bytes [ 0; 255 ],
            parse {|{"dataBase64":"AP8="}|} );
          ( Wire.Get_auth_status
              { auth_method = Some "chatgpt";
                auth_token = None;
                requires_openai_auth = Some true },
            parse
              {|{"authMethod":"chatgpt","authToken":null,"requiresOpenaiAuth":true}|}
          );
          ( Wire.Get_account
              { user_id = None;
                account = Some (parse {|{"type":"apiKey"}|});
                requires_openai_auth = false;
                workspace_routing = None },
            parse
              {|{"account":{"type":"apiKey"},"userId":null,"requiresOpenaiAuth":false,"workspaceRouting":null}|}
          ) ]
      in
      List.for_all
        (fun (payload, expected_result) ->
          List.for_all
            (fun request_id ->
              let parts_ok = function
                | Ok (id, result) ->
                    id = request_id && json_eq result expected_result
                | Error _ -> false
              in
              (match
                 Wire.client_response_payload_into_client_response payload
                   request_id
               with
               | Some response ->
                   parts_ok (Wire.client_response_into_jsonrpc_parts response)
               | None -> false)
              && parts_ok
                   (Wire.client_response_payload_to_jsonrpc_parts payload
                      request_id)
              && parts_ok
                   (Wire.client_response_payload_into_jsonrpc_parts payload
                      request_id))
            [ Wire.Integer_id 7; Wire.String_id "request-7" ])
        payloads );
    ( "client_response_jsonrpc_parts_preserve_legacy_interrupt",
      let request_id = Wire.String_id "interrupt-7" in
      let payload = Wire.Interrupt_conversation "interrupted" in
      let expected = parse {|{"abortReason":"interrupted"}|} in
      let parts_ok = function
        | Ok (id, result) -> id = request_id && json_eq result expected
        | Error _ -> false
      in
      Wire.client_response_payload_into_client_response payload request_id
      = None
      && parts_ok
           (Wire.client_response_payload_to_jsonrpc_parts payload request_id)
      && parts_ok
           (Wire.client_response_payload_into_jsonrpc_parts payload request_id)
    );
    ( "client_response_jsonrpc_parts_preserve_serialization_errors",
      let request_id = Wire.Integer_id 7 in
      let payload =
        Wire.Get_conversation_summary { summary_path_bytes = [ 0xff ] }
      in
      let describe = function
        | Ok _ -> None
        | Error (classify, message) -> Some (classify, message)
      in
      let expected =
        describe (Wire.client_response_payload_to_json payload)
      in
      let typed =
        { Wire.cres_request_id = request_id;
          cres_variant = "GetConversationSummary";
          cres_payload = payload }
      in
      expected <> None
      && describe (Wire.client_response_into_jsonrpc_parts typed) = expected
      && describe
           (Wire.client_response_payload_to_jsonrpc_parts payload request_id)
         = expected
      && describe
           (Wire.client_response_payload_into_jsonrpc_parts payload request_id)
         = expected ) ]

(* ---- experimental_api.rs ---- *)

let checks_experimental =
  [ ( "derive_supports_all_enum_variant_shapes",
      all
        [ Wire.experimental_enum_reason Wire.Exp_unit = Some "enum/unit";
          Wire.experimental_enum_reason (Wire.Exp_tuple 1)
          = Some "enum/tuple";
          Wire.experimental_enum_reason (Wire.Exp_named 1)
          = Some "enum/named";
          Wire.experimental_enum_reason (Wire.Exp_stable_tuple 1) = None ] );
    ( "derive_supports_nested_experimental_fields",
      Wire.experimental_nested_option_reason (Some (Wire.Exp_named 1))
      = Some "enum/named"
      && Wire.experimental_nested_option_reason None = None );
    ( "derive_supports_nested_collections",
      Wire.experimental_nested_vec_reason
        [ Wire.Exp_stable_tuple 1; Wire.Exp_tuple 2 ]
      = Some "enum/tuple"
      && Wire.experimental_nested_vec_reason [] = None );
    ( "derive_supports_nested_maps",
      Wire.experimental_nested_map_reason
        [ ("default", Wire.Exp_named 1) ]
      = Some "enum/named"
      && Wire.experimental_nested_map_reason [] = None );
    ( "derive_marks_optional_experimental_fields_when_some",
      Wire.experimental_optional_collection_reason (Some [])
      = Some "field/optionalCollection"
      && Wire.experimental_optional_collection_reason None = None ) ]

(* ---- protocol/v2/user_verification_tests.rs ---- *)

let checks_user_verification =
  [ ( "verification_response_accepts_older_servers_without_biometric_method",
      match
        Wire.user_verification_verify_response_of_json
          (parse
             {|{"proof":{"credentialId":"credential","signature":"signature"}}|})
      with
      | Ok response ->
          response
          = { Wire.uvv_proof =
                { Wire.uvp_credential_id = "credential";
                  uvp_signature = "signature" };
              uvv_biometric_type = None }
      | Error _ -> false );
    ( "enrollment_response_accepts_older_servers_without_public_metadata",
      let expected =
        { Wire.uve_credential_id = "credential";
          uve_algorithm = None;
          uve_public_key = None }
      in
      List.for_all
        (fun wire ->
          Wire.user_verification_enroll_response_of_json (parse wire)
          = Ok expected)
        [ {|{"credentialId":"credential"}|};
          {|{"credentialId":"credential","algorithm":null,"publicKey":null}|}
        ]
      &&
      let response =
        { Wire.uve_credential_id = "credential";
          uve_algorithm = Some "ecdsaP256Sha256X962";
          uve_public_key = Some "public-key" }
      in
      Wire.user_verification_enroll_response_of_json
        (Wire.user_verification_enroll_response_to_json response)
      = Ok response );
    ( "local_readiness_retains_credential_during_biometric_unavailability",
      let status =
        { Wire.uvs_credential_id = Some "credential";
          uvs_unavailable_reason = Some Wire.Biometrics_unavailable;
          uvs_unavailable_message = Some "Unlock biometrics to continue." }
      in
      json_eq
        (Wire.user_verification_status_response_to_json status)
        (parse
           {|{"credentialId":"credential","unavailableReason":"biometricsUnavailable","unavailableMessage":"Unlock biometrics to continue."}|})
      && Wire.user_verification_status_response_of_json
           (Wire.user_verification_status_response_to_json status)
         = Ok status );
    ( "error_details_reject_cross_category_reasons_and_native_payloads",
      json_eq
        (Wire.user_verification_error_details_to_json
           (Wire.Cancelled "userCancelled"))
        (parse {|{"type":"cancelled","reason":"userCancelled"}|})
      && List.for_all
           (fun wire ->
             match
               Wire.user_verification_error_details_of_json (parse wire)
             with
             | Error _ -> true
             | Ok _ -> false)
           [ {|{"type":"failed","reason":"userCancelled"}|};
             {|{"type":"unavailable","reason":"providerUnavailable","nativeError":{"code":1}}|}
           ] ) ]

(* ---- protocol/v2/remote_control_tests.rs ---- *)

let checks_remote_control =
  [ ( "remote_control_clients_list_params_serialize_nullable_optional_fields",
      json_eq
        (Wire.remote_control_clients_list_params_to_json
           { Wire.rc_environment_id = "env-123";
             rc_cursor = None;
             rc_limit = None;
             rc_order = None })
        (parse
           {|{"environmentId":"env-123","cursor":null,"limit":null,"order":null}|})
    );
    ( "remote_control_clients_list_params_deserialize_camel_case_fields",
      Wire.remote_control_clients_list_params_of_json
        (parse
           {|{"environmentId":"env-123","cursor":"cursor-123","limit":10,"order":"asc"}|})
      = Ok
          { Wire.rc_environment_id = "env-123";
            rc_cursor = Some "cursor-123";
            rc_limit = Some 10;
            rc_order = Some Wire.Asc } );
    ( "remote_control_clients_revoke_response_serializes_as_empty_object",
      json_eq
        (Wire.remote_control_clients_revoke_response_to_json ())
        (J.obj []) ) ]

(* ---- protocol/v2/config_tests.rs ---- *)

let checks_config =
  [ ( "config_read_accepts_null_origins_option_from_python",
      match
        ( Wire.config_read_params_of_json
            (parse {|{"cwd":null,"includeLayers":true,"excludeOrigins":null}|}),
          Wire.config_read_params_of_json (parse {|{"includeLayers":true}|}) )
      with
      | Ok params, Ok omitted -> params = omitted
      | _ -> false );
    ( "request_header_debug_redacts_values_without_changing_serialization",
      let wire = parse {|{"name":"x-company-token","value":"private-header-token"}|} in
      match Wire.request_header_of_json wire with
      | Error _ -> false
      | Ok header ->
          json_eq (Wire.request_header_to_json header) wire
          && Wire.request_header_debug header
             = "RequestHeader { name: \"x-company-token\", value: \
                \"[REDACTED]\" }"
          &&
          (match
             Wire.browser_use_requirements_of_json
               (J.obj
                  [ ( "extension",
                      J.some
                        (J.obj
                           [ ( "requestHeaders",
                               J.some (J.Array [ wire ]) ) ]) ) ])
           with
           | Error _ -> false
           | Ok requirements ->
               List.for_all
                 (fun debug ->
                   (not (contains debug "private-header-token"))
                   && contains debug "x-company-token"
                   && contains debug "[REDACTED]")
                 [ Wire.browser_use_requirements_debug ~alternate:false
                     requirements;
                   Wire.browser_use_requirements_debug ~alternate:true
                     requirements ]
               && json_eq
                    (field
                       (field
                          (Wire.browser_use_requirements_to_json requirements)
                          "extension")
                       "requestHeaders")
                    (J.Array [ wire ])) ) ]

(* ---- protocol/voice_backend_contract_tests.rs ---- *)

let checks_voice =
  [ ( "voice_backend_start_preserves_the_start_payload_and_serializes_with_its_thread",
      let wire =
        parse
          {|{"id":41,"method":"thread/realtime/start","params":{"threadId":"thread-voice","outputModality":"audio","backendReasoningStatus":true,"voiceSessionId":"voice-session","version":"v3","transport":{"type":"existingCall","callId":"live_voice","useVoiceBackendObserver":true}}}|}
      in
      match Wire.client_request_of_json wire with
      | Error _ -> false
      | Ok request ->
          Wire.client_request_serialization_scope request
          = Some (Wire.Thread_scope "thread-voice")
          &&
          let encoded = Wire.client_request_to_json request in
          (match Wire.client_request_of_json encoded with
           | Ok decoded ->
               json_eq (Wire.client_request_to_json decoded) encoded
           | Error _ -> false)
          && json_eq
               (field (field encoded "params") "transport")
               (parse
                  {|{"type":"existingCall","callId":"live_voice","useVoiceBackendObserver":true}|})
          && field (field encoded "params") "backendReasoningStatus"
             = J.Bool true );
    ( "existing_call_uses_the_default_observer_for_omitted_or_false",
      let ordinary = parse {|{"type":"existingCall","callId":"rtc_ordinary"}|} in
      let explicit_false =
        set_field ordinary "useVoiceBackendObserver" (J.Bool false)
      in
      List.for_all
        (fun wire ->
          match Wire.thread_realtime_start_transport_of_json wire with
          | Ok transport ->
              transport
              = Wire.Existing_call
                  { call_id = "rtc_ordinary";
                    use_voice_backend_observer = false }
              && json_eq
                   (Wire.thread_realtime_start_transport_to_json transport)
                   ordinary
          | Error _ -> false)
        [ ordinary; explicit_false ] ) ]

(* ---- protocol/v2/model_provider_error_tests.rs ---- *)

let checks_model_provider_error =
  [ ( "provider_error_schema_matches_wire_fields",
      let schema = Wire.model_provider_error_schema in
      let variants =
        match field schema "oneOf" with J.Array rows -> rows | _ -> []
      in
      let keys_of json =
        List.sort String.compare (List.map fst (match json with J.Object f -> f | _ -> []))
      in
      List.for_all
        (fun error ->
          let wire = Wire.model_provider_error_to_json error in
          let variant =
            List.find_opt
              (fun variant ->
                field (field (field variant "properties") "type") "enum"
                = J.Array [ field wire "type" ])
              variants
          in
          match variant with
          | None -> false
          | Some variant ->
              let wire_fields = keys_of wire in
              let schema_fields = keys_of (field variant "properties") in
              let required_fields =
                match field variant "required" with
                | J.Array rows ->
                    List.sort String.compare
                      (List.filter_map
                         (function J.String s -> Some s | _ -> None)
                         rows)
                | _ -> []
              in
              schema_fields = wire_fields
              && required_fields = wire_fields
              && Wire.model_provider_error_of_json wire = Ok error)
        [ Wire.Model_provider_mismatch
            { model_provider = "old-provider";
              current_model_provider = "current-provider" };
          Wire.Model_provider_not_configured
            { model_provider = "old-provider" };
          Wire.Model_provider_policy_conflict
            { model_provider = "old-provider";
              required_model_provider = "required-provider" } ] ) ]

(* ---- export_user_verification_tests.rs ---- *)

let elicitation_ts_generated =
  "export type McpServerElicitationRequestParams = { threadId: string, \
   turnId: string | null, serverName: string, environmentId: string | \
   null, } & ({ \"mode\": \"openai/userVerification\", _meta: JsonValue | \
   null, title: string, description: string, challenge: string, } | { \
   \"mode\": \"form\", _meta: JsonValue | null, message: string, \
   requestedSchema: McpElicitationSchema, } | { \"mode\": \
   \"openai/form\", _meta: JsonValue | null, message: string, \
   requestedSchema: JsonValue, } | { \"mode\": \"openaiForm\", _meta: \
   JsonValue | null, message: string, requestedSchema: JsonValue, } | { \
   \"mode\": \"url\", _meta: JsonValue | null, message: string, url: \
   string, elicitationId: string, });"

let elicitation_json_generated =
  parse
    {|{"oneOf":[{"properties":{"mode":{"enum":["openai/userVerification"]},"title":{"type":"string"}}},{"properties":{"mode":{"enum":["form"]}}},{"properties":{"mode":{"enum":["openai/form"]}}},{"properties":{"mode":{"enum":["openaiForm"]}}},{"properties":{"mode":{"enum":["url"]}}}]}|}

let checks_export_user_verification =
  [ ( "verification_mode_is_removed_from_flattened_typescript_only_for_stable_exports",
      let generated = elicitation_ts_generated in
      let filtered = Export_filter.filter_ts generated in
      contains generated Export_filter.verification_mode
      && (not (contains filtered Export_filter.verification_mode))
      && Export_filter.filter_ts filtered = filtered
      && List.for_all
           (fun mode -> contains filtered ("\"mode\": \"" ^ mode ^ "\""))
           [ "form"; "openai/form"; "openaiForm"; "url" ]
      && contains filtered "threadId: string"
      && contains filtered "requestedSchema: McpElicitationSchema" );
    ( "verification_mode_is_removed_from_inline_json_without_changing_other_modes",
      let generated = elicitation_json_generated in
      let modes =
        match field generated "oneOf" with J.Array rows -> rows | _ -> []
      in
      match modes with
      | verification :: rest ->
          contains (J.to_string generated) Export_filter.verification_mode
          && field (field (field verification "properties") "mode") "enum"
             = J.Array [ J.String Export_filter.verification_mode ]
          && json_eq
               (Export_filter.filter_json generated)
               (J.obj [ ("oneOf", J.some (J.Array rest)) ])
      | [] -> false ) ]

let checks =
  checks_mcp @ checks_mcp_hosted @ checks_common @ checks_experimental
  @ checks_user_verification @ checks_remote_control @ checks_config
  @ checks_voice @ checks_model_provider_error
  @ checks_export_user_verification

let check_count = List.length checks
