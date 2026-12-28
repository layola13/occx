(* Upstream unit-test surface, twelfth round (tools
   line): codex-mcp/src/pagination_tests.rs (all 9 named
   cases) and core/src/tools/hosted_spec_tests.rs (both
   named cases) truly run semantic 1:1 against the
   production bodies in codex_mcp_pagination.ml and
   codex_tool_spec.ml create_web_search_tool.  Lion
   classification per cluster is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md.  Assertions are
   upstream-verbatim; a failure means the production
   body deviates, not the assertion.  The page fetch and
   the paused tokio clock enter through seams (mock IO):
   fetch sees exactly the cursor upstream sends and
   advances the fake clock by the sleep upstream writes,
   so the single overall deadline is exercised, never a
   per-page one. *)

module Pg = Codex_tools.Codex_mcp_pagination
module Spec = Codex_tools.Codex_tool_spec

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

(* Paused-clock seam: starts at 0, fetch sleeps advance
   it exactly as tokio::time::sleep under start_paused. *)
let make_clock () =
  let t = ref 0.0 in
  ((fun () -> !t), fun secs -> t := !t +. secs)

let collect method_name timeout now fetch =
  Pg.collect_paginated ~method_name ~overall_timeout_secs:timeout ~now
    fetch

(* pagination_tests.rs
   collects_all_pages_including_an_empty_cursor *)
let () =
  let now, _sleep = make_clock () in
  let requests = ref [] in
  let pages =
    collect "tools/list" None now (fun params ->
        let cursor = params in
        requests := !requests @ [ cursor ];
        match cursor with
        | None -> Ok ([ "first" ], Some "")
        | Some "" -> Ok ([ "second" ], Some "last")
        | Some "last" -> Ok ([ "third" ], None)
        | Some cursor -> Error ("unexpected cursor: " ^ cursor))
  in
  check "collects_all_pages_including_an_empty_cursor pages"
    (pages = Ok [ "first"; "second"; "third" ]);
  check "collects_all_pages_including_an_empty_cursor requests"
    (!requests = [ None; Some ""; Some "last" ])

(* rejects_nonconsecutive_repeated_cursors *)
let () =
  let now, _sleep = make_clock () in
  let error =
    collect "resources/list" None now (fun params ->
        match params with
        | None -> Ok ([], Some "first")
        | Some "first" -> Ok ([], Some "second")
        | Some "second" -> Ok ([], Some "first")
        | Some cursor -> Error ("unexpected cursor: " ^ cursor))
  in
  check "rejects_nonconsecutive_repeated_cursors"
    (error
     = Error "resources/list returned a repeated pagination cursor")

(* rejects_excessive_pagination_before_fetching_another_page *)
let () =
  let now, _sleep = make_clock () in
  let requests = ref 0 in
  let error =
    collect "tools/list" None now (fun _params ->
        let page = !requests in
        incr requests;
        Ok ([], Some (string_of_int page)))
  in
  check "rejects_excessive_pagination error"
    (error
     = Error
         (Printf.sprintf
            "tools/list exceeded the pagination limit of %d pages"
            Pg.max_mcp_catalog_pages));
  check "rejects_excessive_pagination requests"
    (!requests = Pg.max_mcp_catalog_pages)

(* rejects_a_page_exceeding_the_catalog_item_limit *)
let () =
  let now, _sleep = make_clock () in
  let error =
    collect "tools/list" None now (fun _params ->
        Ok (List.init (Pg.max_mcp_catalog_items + 1) (fun _ -> ()), None))
  in
  check "rejects_a_page_exceeding_the_catalog_item_limit"
    (error
     = Error
         (Printf.sprintf
            "tools/list exceeded the catalog limit of %d items"
            Pg.max_mcp_catalog_items))

(* rejects_a_catalog_exceeding_the_item_limit_across_pages *)
let () =
  let now, _sleep = make_clock () in
  let error =
    collect "tools/list" None now (fun params ->
        match params with
        | None ->
            Ok
              ( List.init Pg.max_mcp_catalog_items (fun _ -> ()),
                Some "last" )
        | Some "last" -> Ok ([ () ], None)
        | Some cursor -> Error ("unexpected cursor: " ^ cursor))
  in
  check "rejects_a_catalog_exceeding_the_item_limit_across_pages"
    (error
     = Error
         (Printf.sprintf
            "tools/list exceeded the catalog limit of %d items"
            Pg.max_mcp_catalog_items))

(* rejects_oversized_pagination_cursors_before_following_them *)
let () =
  let now, _sleep = make_clock () in
  let requests = ref 0 in
  let error =
    collect "resources/list" None now (fun _params ->
        incr requests;
        Ok
          ( [],
            Some
              (String.make
                 (Pg.max_mcp_pagination_cursor_bytes + 1)
                 'x') ))
  in
  check "rejects_oversized_pagination_cursors error"
    (error
     = Error
         (Printf.sprintf
            "resources/list returned a pagination cursor exceeding \
             %d bytes"
            Pg.max_mcp_pagination_cursor_bytes));
  check "rejects_oversized_pagination_cursors requests" (!requests = 1)

(* forwards_page_failures *)
let () =
  let now, _sleep = make_clock () in
  let error =
    collect "resources/templates/list" None now (fun _params ->
        Error "page failed")
  in
  check "forwards_page_failures" (error = Error "page failed")

(* applies_a_default_timeout_when_no_timeout_is_configured *)
let () =
  let now, sleep = make_clock () in
  let error =
    collect "resources/list" None now (fun _params ->
        sleep 31.0;
        Ok ([], None))
  in
  check "applies_a_default_timeout_when_no_timeout_is_configured"
    (error = Error "resources/list pagination timed out after 30s")

(* applies_one_timeout_across_individually_timely_pages *)
let () =
  let now, sleep = make_clock () in
  let requests = ref [] in
  let error =
    collect "tools/list" (Some 5.0) now (fun params ->
        requests := !requests @ [ params ];
        sleep 2.0;
        match params with
        | None -> Ok ([ "first" ], Some "second")
        | Some "second" -> Ok ([ "second" ], Some "third")
        | Some "third" -> Ok ([ "third" ], None)
        | Some cursor -> Error ("unexpected cursor: " ^ cursor))
  in
  check "applies_one_timeout_across_individually_timely_pages error"
    (error = Error "tools/list pagination timed out after 5s");
  check "applies_one_timeout_across_individually_timely_pages requests"
    (!requests = [ None; Some "second"; Some "third" ])

(* hosted_spec_tests.rs
   web_search_tool_preserves_configured_options *)
let () =
  let tool =
    Spec.create_web_search_tool
      {
        Spec.options_web_search_mode = Some Spec.Ws_live;
        options_web_search_config =
          Some
            {
              Spec.config_filters =
                Some { Spec.allowed_domains = Some [ "example.com" ] };
              config_user_location =
                Some
                  {
                    Spec.location_type = "approximate";
                    country = Some "US";
                    region = None;
                    city = None;
                    timezone = Some "America/Los_Angeles";
                  };
              config_search_context_size = Some Spec.Ws_low;
            };
        options_web_search_tool_type = Spec.Ws_text_and_image;
      }
  in
  check "web_search_tool_preserves_configured_options"
    (tool
     = Some
         (Spec.Web_search
            {
              external_web_access = Some true;
              indexed_web_access = None;
              filters =
                Some { Spec.allowed_domains = Some [ "example.com" ] };
              user_location =
                Some
                  {
                    Spec.location_type = "approximate";
                    country = Some "US";
                    region = None;
                    city = None;
                    timezone = Some "America/Los_Angeles";
                  };
              search_context_size = Some "low";
              search_content_types = Some [ "text"; "image" ];
            }))

(* web_search_tool_is_absent_when_disabled *)
let () =
  let tool =
    Spec.create_web_search_tool
      {
        Spec.options_web_search_mode = Some Spec.Ws_disabled;
        options_web_search_config = None;
        options_web_search_tool_type = Spec.Ws_text;
      }
  in
  check "web_search_tool_is_absent_when_disabled" (tool = None)

(* Resident negative probes (constraint surface,
   fail-closed): boundaries at the limit pass, one past
   it is rejected before any further fetch; a repeated
   consecutive cursor, a mid-stream page failure and an
   already-expired deadline never deliver partial
   catalogs; Disabled/None web search never fabricates
   a hosted tool and Cached never grants external
   access. *)
let () =
  let now, _sleep = make_clock () in
  let at_item_limit =
    collect "tools/list" None now (fun _ ->
        Ok (List.init Pg.max_mcp_catalog_items (fun i -> i), None))
  in
  check "probe exactly catalog item limit passes"
    (match at_item_limit with
    | Ok items -> List.length items = Pg.max_mcp_catalog_items
    | Error _ -> false);
  let now, _sleep = make_clock () in
  let at_cursor_limit =
    collect "tools/list" None now (fun params ->
        match params with
        | None ->
            Ok
              ( [ "a" ],
                Some (String.make Pg.max_mcp_pagination_cursor_bytes 'x')
              )
        | Some _ -> Ok ([ "b" ], None))
  in
  check "probe exactly cursor byte limit passes"
    (at_cursor_limit = Ok [ "a"; "b" ]);
  let now, _sleep = make_clock () in
  let requests = ref 0 in
  let hundred_pages =
    collect "tools/list" None now (fun _ ->
        incr requests;
        if !requests = Pg.max_mcp_catalog_pages then Ok ([ 1 ], None)
        else Ok ([ 1 ], Some (string_of_int !requests)))
  in
  check "probe exactly page limit ending passes"
    (match hundred_pages with
    | Ok items ->
        List.length items = Pg.max_mcp_catalog_pages
        && !requests = Pg.max_mcp_catalog_pages
    | Error _ -> false);
  let now, _sleep = make_clock () in
  let consecutive_repeat =
    collect "tools/list" None now (fun params ->
        match params with
        | None -> Ok ([], Some "same")
        | Some "same" -> Ok ([], Some "same")
        | Some cursor -> Error ("unexpected cursor: " ^ cursor))
  in
  check "probe consecutive repeated cursor rejected"
    (consecutive_repeat
     = Error "tools/list returned a repeated pagination cursor");
  let now, _sleep = make_clock () in
  let mid_stream_failure =
    collect "tools/list" None now (fun params ->
        match params with
        | None -> Ok ([ "first" ], Some "next")
        | Some _ -> Error "page failed")
  in
  check "probe mid-stream failure delivers no partial catalog"
    (mid_stream_failure = Error "page failed");
  let now, sleep = make_clock () in
  let late_error =
    collect "tools/list" (Some 5.0) now (fun _ ->
        sleep 6.0;
        Error "page failed")
  in
  check "probe deadline beats late page error"
    (late_error = Error "tools/list pagination timed out after 5s");
  let now, _sleep = make_clock () in
  let codex_apps_limit =
    Pg.collect_paginated_with_limit ~method_name:"tools/list"
      ~overall_timeout_secs:None
      ~max_items:Pg.max_codex_apps_tool_catalog_items ~now (fun _ ->
        Ok
          ( List.init (Pg.max_codex_apps_tool_catalog_items + 1)
              (fun _ -> ()),
            None ))
  in
  check "probe codex apps catalog limit wording"
    (codex_apps_limit
     = Error "tools/list exceeded the catalog limit of 8192 items");
  check "probe duration debug sub-second"
    (Pg.format_duration_debug 0.5 = "500ms"
    && Pg.format_duration_debug 1.5 = "1.5s"
    && Pg.format_duration_debug 30.0 = "30s");
  let hosted mode tool_type =
    Spec.create_web_search_tool
      {
        Spec.options_web_search_mode = mode;
        options_web_search_config = None;
        options_web_search_tool_type = tool_type;
      }
  in
  check "probe web search absent when mode none"
    (hosted None Spec.Ws_text_and_image = None);
  check "probe web search cached grants no external access"
    (match hosted (Some Spec.Ws_cached) Spec.Ws_text with
    | Some
        (Spec.Web_search
           {
             external_web_access = Some false;
             indexed_web_access = None;
             search_content_types = None;
             filters = None;
             user_location = None;
             search_context_size = None;
           }) ->
        true
    | _ -> false);
  check "probe web search indexed marks indexed access"
    (match hosted (Some Spec.Ws_indexed) Spec.Ws_text with
    | Some
        (Spec.Web_search
           {
             external_web_access = Some true;
             indexed_web_access = Some true;
             _;
           }) ->
        true
    | _ -> false)

(* Equivalent-deduction spot check (assert family):
   sampled bodied assertion-step bodies exist and are
   reachable from a selftest, with upstream argument
   text intact. *)
let () =
  let module Goal = Codex_tools.Codex_goal_extension_test_semantics in
  let scenario =
    Goal.ExtGoalTestsAccounting
    .goal_accounting_uses_turn_start_baseline_for_exact_deltas ()
  in
  check "probe assert-step body reachable goal accounting"
    (List.mem
       (Goal.Assert_eq, "28, recorded.turn_delta")
       scenario.Goal.steps
    && Goal.bodied_occurrences = 57)

let () =
  Printf.printf
    "codex_mcp_pagination_upstream_unit_test_selftest %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
