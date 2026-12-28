(* par327: dialogs/palette/connect/model-picker rescan vs
   opencode v2.6.6 (packages/cli-rs/crates/tui/src/dialogs/
   {free_models,mcp,usage}.rs, dialogs/integration/form.rs,
   crates/ui/src/form.rs; read as text only). Avoids the
   par315/par319/par323 items.

   Gaps fixed:
   - free-models rows carry no search description, so filtering
     does not name the provider beside the title
     (dialogs/free_models.rs options).
   - connect form `when` numbers compare as f64, so an answer
     spelled 1.0/1e2 meets a `when` value of 1/100
     (ui/form.rs equal_when).
   - MCP enter/footer view-error follows the failed/needs_auth
     status itself, not the presence of error text
     (dialogs/mcp.rs status_error/focused_error).
   - usage model rows sort by localeCompare on the name, not
     byte order (dialogs/usage.rs rows). *)

open Ocaml_opencode_lib

let usage_catalog models =
  let model_json (id, name) =
    Printf.sprintf
      {|"%s": {"id": "%s", "type": "chat", "name": "%s",
        "release_date": "2026-01-01",
        "modalities": {"input": ["text/plain"], "output": ["text/plain"]},
        "capabilities": {"tools": {"supported": true},
          "reasoning": {"supported": false}},
        "limit": {"context": 200000, "output": 32000},
        "cost": {"text": {"input": {"price": 2, "cache": {"read": 0}},
          "output": {"price": 8}}},
        "api": {"chat-completions":
          {"base_url": "https://example.invalid/v1",
           "sdk": {"aisdk": "@ai-sdk/openai-compatible"}}}}|}
      id id name
  in
  let text =
    Printf.sprintf
      {|{"p": {"id": "p", "name": "P", "env": [], "models": {%s}}}|}
      (String.concat ", " (List.map model_json models))
  in
  match Models_catalog.decode_catalog_text text with
  | Ok catalog -> Models_catalog.prepare catalog
  | Error error -> failwith (Json.error_to_string error)

let check name cond = if not cond then failwith ("par327: " ^ name)

let entry ?(provider_id = "openai") ?(provider_name = "OpenAI")
    ?(favorite = false) ?(free = false) id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id = id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank = None;
    favorite_rank = (if favorite then Some 0 else None);
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let () =
  (* --- free models: no provider beside the title while filtering --- *)
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      [ entry ~free:true "a" "Alpha One"; entry ~free:true "b" "Beta Two" ]
  in
  let filtered = Tui_dialog.with_filter dialog "alpha" in
  check "free search row has no description"
    (match Tui_dialog.visible_options filtered with
     | [ item ] -> Tui_dialog.option_description filtered item = None
     | _ -> false);
  let whitespace = Tui_dialog.with_filter dialog " " in
  check "free whitespace row has no description"
    (List.for_all
       (fun item -> Tui_dialog.option_description whitespace item = None)
       (Tui_dialog.visible_options whitespace));
  (* the connected search still names the provider inline *)
  let connected =
    Tui_dialog.model_dialog ~connected:true
      [ entry "a" "Alpha One"; entry "b" "Beta Two" ]
  in
  let filtered = Tui_dialog.with_filter connected "alpha" in
  check "connected search row names provider"
    (match Tui_dialog.visible_options filtered with
     | [ item ] ->
         Tui_dialog.option_description filtered item = Some "OpenAI"
     | _ -> false);

  (* --- connect form when: numbers compare as f64 --- *)
  let gated op want =
    Auth_login.form_field
      ~when_:[ ("mode", op, Json.Number want) ]
      ~key:"extra" "string"
  in
  check "when number spelling"
    (Connect.form_field_active (gated "eq" "1")
       [ ("mode", Json.Number "1.0") ]
    && Connect.form_field_active (gated "eq" "100")
         [ ("mode", Json.Number "1e2") ]
    && not
         (Connect.form_field_active (gated "eq" "1")
            [ ("mode", Json.Number "2") ]));
  check "when number neq"
    (Connect.form_field_active (gated "neq" "1")
       [ ("mode", Json.Number "2.0") ]
    && not
         (Connect.form_field_active (gated "neq" "1")
            [ ("mode", Json.Number "1.00") ]));
  check "when number vs string never matches"
    (not
       (Connect.form_field_active (gated "eq" "1")
          [ ("mode", Json.String "1") ]));

  (* --- MCP: view error follows the status, not the error text --- *)
  let server status ?error ?integration_id name : Tui_dialogs.mcp_server =
    { name; status; error; integration_id }
  in
  let failed = server "failed" "broken" in
  let auth = server "needs_auth" "gated" in
  let auth_integration =
    server "needs_auth" ~integration_id:"anthropic" "linked"
  in
  check "mcp failed without error text opens detail"
    (match Tui_dialogs.mcp_select [ failed ] "broken" with
     | Tui_dialogs.Mcp_detail _ -> true
     | _ -> false);
  check "mcp needs_auth without error text opens detail"
    (match Tui_dialogs.mcp_select [ auth ] "gated" with
     | Tui_dialogs.Mcp_detail _ -> true
     | _ -> false);
  check "mcp needs_auth with integration signs in"
    (Tui_dialogs.mcp_select [ auth_integration ] "linked"
    = Tui_dialogs.Mcp_sign_in "anthropic");
  let footer servers focused =
    Tui_dialogs.mcp_footer_actions servers (Some focused)
  in
  check "mcp footer view error without error text"
    (List.mem ("view error", "enter") (footer [ failed ] "broken")
    && List.mem ("view error", "enter") (footer [ auth ] "gated")
    && not
         (List.mem ("view error", "enter")
            (footer [ auth_integration ] "linked")));

  (* --- usage rows: localeCompare order --- *)
  let json =
    match
      Json.parse
        {|{"workspace":{"id":"wrk_1","name":"ws",
             "usageURL":"https://opencode.ai/console/wrk_1/activity/overview"},
           "budgets":[{"id":"b1","limit":10,"spent":5,"scope":"each",
             "per":"model","coverage":"models",
             "models":[
               {"providerID":"p","modelID":"z","name":"Zebra","spent":5},
               {"providerID":"p","modelID":"a","name":"apple","spent":5},
               {"providerID":"p","modelID":"b","name":"Banana","spent":5}],
             "vendors":[],"picked":true,"shared":false,
             "resetsAt":1798761600000}]}|}
    with
    | Ok json -> json
    | Error error -> failwith (Json.error_to_string error)
  in
  let titles =
    match
      Tui_data.usage_view_of_json
        ~catalog:
          (usage_catalog [ ("z", "Zebra"); ("a", "apple"); ("b", "Banana") ])
        json
    with
    | Tui_dialogs.Usage_limits_view { rows; _ } ->
        List.map (fun (row : Tui_dialogs.usage_row) -> row.usage_title) rows
    | _ -> failwith "par327: usage view shape"
  in
  check "usage rows locale order" (titles = [ "apple"; "Banana"; "Zebra" ]);
  print_endline "par327 ok"
