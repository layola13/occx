(* par335: dialogs/palette/model-picker/connect/usage-limit label
   data layer rescan vs opencode v2.6.6 (component/usage.tsx,
   component/prompt/{index,metadata}.tsx, util/usage-limits.ts,
   schema/usage-limits.ts, server handlers/usage.ts; read as text
   only).

   Gaps fixed:
   - The usage-limit label was not carried at all (metadata.tsx
     limit): limitLabel now flows Info -> usage rows -> prompt
     metadata row (kept through candidate shedding and model
     truncation, two spaces, danger color), and DialogUsageModel
     detail comes from the selected row instead of a stale/empty
     placeholder.
   - The data layer under it was dead: fetch_limits always
     returned None, signed_in read the free-provider connection,
     the TUI parsed an invented {go:{fiveHour},limits:[...]}
     shape, and experimental.usage.limits always answered null.
     Now the real Info shape is decoded, rows are computed from
     budgets over the catalog (modelUsage/usageLevel), the TUI
     fetches through Usage_limits with the active Console
     credential, and the server route serves the same Info. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par335: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let catalog_of provider_id integration_id models =
  let model_json (id, name, input) =
    Printf.sprintf
      {|"%s": {"id": "%s", "type": "chat", "name": "%s",
        "release_date": "2026-01-01",
        "modalities": {"input": ["text/plain"], "output": ["text/plain"]},
        "capabilities": {"tools": {"supported": true},
          "reasoning": {"supported": false}},
        "limit": {"context": 1000000, "output": 32000},
        "cost": {"text": {"input": {"price": %s, "cache": {"read": 0}},
          "output": {"price": 8}}},
        "api": {"chat-completions":
          {"base_url": "https://example.invalid/v1",
           "sdk": {"aisdk": "@ai-sdk/openai-compatible"}}}}|}
      id id name input
  in
  let text =
    Printf.sprintf
      {|{"%s": {"id": "%s", "name": "P", "env": [], "models": {%s}}}|}
      provider_id provider_id
      (String.concat ", " (List.map model_json models))
  in
  match Models_catalog.decode_catalog_text text with
  | Ok catalog ->
      Models_catalog.prepare catalog
      |> List.map (fun (snapshot : Models_catalog.snapshot) ->
             {
               snapshot with
               Models_catalog.provider =
                 {
                   snapshot.provider with
                   Models_catalog.integration_id = integration_id;
                 };
             })
  | Error error -> failwith (Json.error_to_string error)

let info_json =
  {|{"workspace":{"id":"wrk_1","name":"Acme",
       "usageURL":"https://opencode.ai/console/wrk_1/activity/overview"},
     "go":{"rolling":{"percent":100,"limited":true,"resetsAt":1798761600000},
           "weekly":{"percent":42.4,"limited":false,"resetsAt":1798761600000},
           "monthly":{"percent":5,"limited":false,"resetsAt":1798761600000}},
     "budgets":[
       {"id":"b1","limit":10,"spent":9.5,"scope":"each","per":"model",
        "coverage":"models",
        "models":[{"providerID":"opencode","modelID":"paid","name":"Paid","spent":9.5},
                  {"providerID":"opencode","modelID":"free","name":"Free","spent":9.5}],
        "vendors":[],"picked":true,"shared":false,"resetsAt":1798761600000},
       {"id":"b2","limit":100,"spent":10,"scope":"combined","per":"set",
        "coverage":"all","models":[],"vendors":["Anthropic"],
        "inputPriceAtLeast":3,"picked":false,"shared":true,
        "resetsAt":1798761600000}]}|}

let () =
  (* --- Info wire codec --- *)
  let info =
    match Json.parse info_json with
    | Ok json -> (
        match Usage_limits.info_of_json json with
        | Some info -> info
        | None -> failwith "par335: info decode")
    | Error error -> failwith (Json.error_to_string error)
  in
  check "workspace" (info.workspace_id = "wrk_1" && info.workspace_name = Some "Acme");
  let roundtrip = Usage_limits.info_to_json info in
  check "roundtrip"
    (match Usage_limits.info_of_json roundtrip with
     | Some again -> again = info
     | None -> false);
  check "vendors are names"
    (contains (Json.to_string roundtrip) {|"vendors":["Anthropic"]|});
  check "percent over 100 rejected"
    (Usage_limits.info_of_json
       (Result.get_ok
          (Json.parse
             {|{"workspace":{"id":"w","usageURL":"u"},
                "go":{"rolling":{"percent":101,"limited":false,"resetsAt":1},
                      "weekly":{"percent":1,"limited":false,"resetsAt":1},
                      "monthly":{"percent":1,"limited":false,"resetsAt":1}},
                "budgets":[]}|}))
    = None);
  let bare : Usage_limits.info =
    {
      workspace_id = "wrk_2";
      workspace_name = None;
      usage_url = "https://opencode.ai/console/wrk_2/activity/overview";
      go = None;
      budgets = [];
    }
  in
  let bare_text = Json.to_string (Usage_limits.info_to_json bare) in
  check "optionals omitted"
    (not (contains bare_text "\"go\"") && not (contains bare_text "\"name\""));

  (* --- signed-in gate --- *)
  check "no credential signed out" (not (Usage_limits.signed_in None));
  check "external signed out"
    (not
       (Usage_limits.signed_in
          (Some
             (Credential.External
                {
                  method_id = "m";
                  metadata = Some [ ("orgID", Json.String "wrk_1") ];
                }))));
  check "key without org signed out"
    (not
       (Usage_limits.signed_in
          (Some (Credential.Key { key = "k"; metadata = None }))));
  check "key with org signed in"
    (Usage_limits.signed_in
       (Some
          (Credential.Key
             {
               key = "k";
               metadata = Some [ ("orgID", Json.String "wrk_1") ];
             })));

  (* --- rows from budgets over the catalog --- *)
  let catalog =
    catalog_of "opencode" (Some "opencode")
      [ ("paid", "Paid", "2"); ("free", "Free", "0"); ("rich", "Rich", "2") ]
  in
  let view =
    Tui_data.usage_view_of_json ~catalog
      ~now_ms:1798000000000. (Result.get_ok (Json.parse info_json))
  in
  let description, rows =
    match view with
    | Tui_dialogs.Usage_limits_view { description; rows } ->
        (description, rows)
    | _ -> failwith "par335: usage view shape"
  in
  check "description workspace and resets"
    (contains description "Workspace: Acme"
    && contains description "Console limits reset");
  let titles =
    List.map (fun (row : Tui_dialogs.usage_row) -> row.usage_title) rows
  in
  (* Go windows first; free model excluded; Rich only under the
     coverage=all budget, Paid under both (binding = $0.50) *)
  check "row order" (titles = [ "5-hour"; "Weekly"; "Monthly"; "Paid"; "Rich" ]);
  let row value =
    List.find
      (fun (row : Tui_dialogs.usage_row) -> row.usage_value = value)
      rows
  in
  let rolling = row "go:rolling" in
  check "go footer and danger"
    (rolling.usage_footer = Some "100% used" && rolling.usage_footer_danger);
  check "go description resets"
    (match rolling.usage_description with
     | Some text -> contains text "resets "
     | None -> false);
  let paid = row "opencode/paid" in
  check "paid left is binding budget" (paid.usage_left = Some 0.5);
  check "paid footer" (paid.usage_footer = Some "$0.50 left");
  (* context 1M at $2/1M: one full request is $2, $0.50 left is out *)
  check "paid label out danger" (paid.usage_label = Some ("$0.50 left", true));
  check "paid category" (paid.usage_category = Some "Console limits");
  let rich = row "opencode/rich" in
  check "rich left from all budget" (rich.usage_left = Some 90.);
  check "rich plenty has no label" (rich.usage_label = None);
  (match paid.usage_detail with
   | Some detail ->
       check "detail left" (detail.left = Some "$0.50");
       check "detail short" detail.short;
       check "detail limits binding first"
         (match detail.limits with
          | (spent, budget, scope) :: _ ->
              spent = "$9.50" && budget = "$10" && scope = "Only you"
          | [] -> false);
       check "detail all-budget scope"
         (List.exists
            (fun (_, _, scope) ->
              scope = "Everyone in Acme \u{00b7} All models")
            detail.limits)
   | None -> failwith "par335: paid detail missing");
  check "label lookup"
    (Tui_wiring.limit_label_of_usage view "opencode" "paid"
    = Some ("$0.50 left", true));
  check "label lookup plenty"
    (Tui_wiring.limit_label_of_usage view "opencode" "rich" = None);

  (* Go provider is not served by Console for coverage=all *)
  let go_catalog =
    catalog_of "opencode-go" (Some "opencode") [ ("rich", "Rich", "2") ]
  in
  (match
     Tui_data.usage_view_of_json ~catalog:go_catalog
       (Result.get_ok (Json.parse info_json))
   with
   | Tui_dialogs.Usage_limits_view { rows; _ } ->
       check "go provider no model rows"
         (List.for_all
            (fun (row : Tui_dialogs.usage_row) ->
              String.length row.usage_value >= 3
              && String.sub row.usage_value 0 3 = "go:")
            rows)
   | _ -> failwith "par335: go view shape");

  (* --- loading / signed-out states --- *)
  check "signed out view"
    (Tui_data.usage_view_of ~signed_in:false
       ~fetch_limits:(fun () -> None) ~tokens:None ~cost:0.
       ~model_name:None ()
    = Tui_dialogs.Usage_signed_out_view);
  check "loading view"
    (Tui_data.usage_view_of ~signed_in:true
       ~fetch_limits:(fun () -> None) ~tokens:None ~cost:0.
       ~model_name:None ()
    = Tui_dialogs.Usage_loading_view);
  check "null is signed out"
    (Tui_data.usage_view_of_json Json.Null
    = Tui_dialogs.Usage_signed_out_view);

  (* --- prompt metadata label --- *)
  let session = Session.create_new ~title:"t" () in
  let tui =
    Tui.create ~agent:"build" ~model:"paid" ~provider:"opencode"
      ~model_label:"Paid" ~provider_label:"OpenCode" ~variant:"high"
      ~limit_label:("$0.50 left", true) ~color_enabled:false session
  in
  check "metadata line carries label"
    (Tui.metadata_line tui = "Build \u{00b7} Paid OpenCode \u{00b7} high  $0.50 left");
  let layout =
    Tui.metadata_layout ~width:80 ~terminal_width:80 tui
  in
  check "layout text label"
    (Tui.metadata_layout_text layout
    = "Build \u{00b7} Paid OpenCode \u{00b7} high  $0.50 left");
  (* shedding auto/provider keeps variant and label *)
  let narrow =
    Tui.metadata_layout ~width:30 ~terminal_width:80
      { tui with Tui.auto = true }
  in
  check "shed keeps label"
    (contains (Tui.metadata_layout_text narrow) "$0.50 left"
    && not (contains (Tui.metadata_layout_text narrow) "OpenCode"));
  (* truncation keeps the label in the suffix, model shrinks *)
  let tiny = Tui.metadata_layout ~width:24 ~terminal_width:80 tui in
  check "truncate keeps label"
    (contains (Tui.metadata_layout_text tiny) "  $0.50 left");
  (* shell mode and no model: no label *)
  check "shell no label"
    (Tui.metadata_line { tui with Tui.mode = Tui.Shell } = "Shell");
  check "no model no label"
    (not
       (contains
          (Tui.metadata_line { tui with Tui.model = "" })
          "$0.50 left"));
  check "segments carry label"
    (contains (Tui.metadata_segments tui) "$0.50 left");

  (* --- server route: signed out answers null, not a stub error --- *)
  let dir = Filename.temp_file ~temp_dir:"/tmp" "par335" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let state = Server_gap.make_state ~directory:dir () in
  let request =
    match
      Http_server.parse_request
        "GET /api/experimental/usage/limits HTTP/1.1\r\nhost: localhost\r\ncontent-length: 0\r\n\r\n"
    with
    | Ok request -> request
    | Error message -> failwith message
  in
  let response =
    Http_server.handle ~handler:(Server_gap.handler state) request
  in
  check "server usage status" (response.status = 200);
  (match Json.parse response.body with
   | Ok json ->
       check "server usage null data" (Json.find "data" json = Some Json.Null)
   | Error error -> failwith (Json.error_to_string error));
  print_endline "par335 ok"
