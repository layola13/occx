(* par503: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: cli-rs dialogs/{palette,model,
   free_models,agent,variant,theme_list,skill,stash,rename,
   highlights,worktree_name,working_directory,message,
   pending_steer,queued,fork,update}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,select,
   form}.rs, local.rs cycle/cycle_favorite/move_agent/
   set_agent/toggle_favorite, local model_pref.rs; tui
   component/command-palette.tsx).

   No provable semantic difference found in this pass: the
   areas above were rechecked against the Rust dialogs (the
   replica's reference where TS and Rust differ) and matched,
   including palette session-id lookup and Suggested rows,
   model search tiers/slash and variant search, collapsed
   version groups, free-models ordering, connect list
   sorting/rows/choices, form field activation and answers,
   and model/agent/variant cycling. Zero library changes;
   the probes below pin edge semantics verified during the
   rescan so a later line does not regress them. Avoids
   par475 dialogs probes, par491 go-upsell, par495
   model.json patch sanitization, and par499 mcp/status/
   shell/execute/error-details probes. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par503: " ^ name)

(* --- dialogs/integration/mod.rs sorted(): listed-under and
   the OpenCode Go gate read the credential connections --- *)

let credential id label : Auth_models.connection =
  Auth_models.Credential_connection
    { id; label; method_name = "key"; status = None; identity = None }

let env name : Auth_models.connection =
  Auth_models.Env_connection { name; status = None }

let integration ?metadata_source ?experimental_status ~id ~name
    ?(methods = []) ?(connections = []) () =
  Connect.integration ?metadata_source ?experimental_status ~id ~name
    ~methods ~connections ()

let ids list = List.map (fun (item : Connect.integration) -> item.id) list

let () =
  let anthropic = integration ~id:"anthropic" ~name:"Anthropic" () in
  let claude = integration ~id:"claude-agent" ~name:"Claude Agent" () in
  check "claude-agent hidden under anthropic"
    (ids (Connect.options [ claude; anthropic ]) = [ "anthropic" ]);
  check "claude-agent listed without anthropic"
    (ids (Connect.options [ claude ]) = [ "claude-agent" ]);
  let go_env =
    integration ~id:"opencode-go" ~name:"OpenCode Go"
      ~connections:[ env "OPENCODE_API_KEY" ] ()
  in
  let go_key =
    integration ~id:"opencode-go" ~name:"OpenCode Go"
      ~connections:[ credential "go" "Go" ] ()
  in
  let zen = integration ~id:"opencode" ~name:"OpenCode Zen" () in
  check "opencode-go env only is hidden"
    (ids (Connect.options [ go_env; zen ]) = [ "opencode" ]);
  check "opencode-go with a saved key lists after opencode"
    (ids (Connect.options [ go_key; zen ]) = [ "opencode"; "opencode-go" ]);
  (* listed(): an explicit id still goes through sorted(), so a
     listed-under or gated row stays hidden; the plain list
     leaves MCP-sourced integrations to the MCP dialog *)
  check "explicit listed-under id stays hidden"
    (Connect.visible ~integration_id:"claude-agent" [ claude; anthropic ]
    = []);
  let mcp =
    integration ~id:"srv" ~name:"Server" ~metadata_source:"mcp" ()
  in
  check "mcp source hidden from the plain list, shown by id"
    (ids (Connect.visible [ mcp; zen ]) = [ "opencode" ]
    && ids (Connect.visible ~integration_id:"srv" [ mcp; zen ]) = [ "srv" ])

(* --- dialogs/integration/mod.rs list_options row: summary,
   status, disabled, gutter --- *)

let () =
  let status : Auth_models.status = { message = "needs_auth"; url = None } in
  (* experimental status shows even when the first connection
     carries none; the summary gives way to Sign in required *)
  let item =
    integration ~id:"x" ~name:"X" ~experimental_status:status
      ~connections:[ env "X_KEY" ] ()
  in
  let row = Connect.row_of [ item ] item in
  check "experimental status footer"
    (row.footer = Some Connect.sign_in_required && row.footer_warning
   && not row.gutter_check);
  check "env-only row is disabled with the environment note"
    (row.disabled && row.description = Some Connect.environment_only);
  (* two connections across members read as a count, and a
     credential keeps the row enabled with the check gutter *)
  let anthropic =
    integration ~id:"anthropic" ~name:"Anthropic"
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "oauth"; label = "Claude"; form = None };
        ]
      ~connections:[ credential "a" "Work" ] ()
  in
  let claude =
    integration ~id:"claude-agent" ~name:"Claude Agent"
      ~connections:[ env "CLAUDE_KEY" ] ()
  in
  let row = Connect.row_of [ anthropic; claude ] anthropic in
  check "member connections count in the summary"
    (row.footer = Some "2 connections" && row.gutter_check
   && not row.disabled && row.action = `Manage);
  check "search text names the listed-under member"
    (row.search_text = "anthropic claude-agent Claude Agent");
  (* a lone env connection summarizes as $NAME *)
  let item =
    integration ~id:"y" ~name:"Y"
      ~methods:
        [ Auth_login.Key_method { label = None; form = None } ]
      ~connections:[ env "Y_KEY" ] ()
  in
  let row = Connect.row_of [ item ] item in
  check "lone env summary" (row.footer = Some "$Y_KEY" && row.gutter_check)

(* --- dialogs/integration/mod.rs connect_choices: API keys
   last across members, env methods dropped, stable --- *)

let () =
  let key label =
    Auth_login.Key_method { label = Some label; form = None }
  in
  let oauth id label =
    Auth_login.OAuth_method { id; label; form = None }
  in
  let env_method = Auth_login.Env_method { names = [ "A_KEY" ] } in
  let first =
    integration ~id:"a" ~name:"A"
      ~methods:[ key "A key"; env_method; oauth "a-oauth" "A oauth" ]
      ()
  in
  let second =
    integration ~id:"b" ~name:"B"
      ~methods:[ oauth "b-oauth" "B oauth"; key "B key" ] ()
  in
  let titles =
    Connect.choices [ first; second ]
    |> List.map (fun (choice : Connect.choice) ->
           Connect.method_title choice.method_)
  in
  check "choices put every key last, stable"
    (titles = [ "A oauth"; "B oauth"; "A key"; "B key" ])

(* --- dialogs/palette.rs session_id / parse_id --- *)

let () =
  let raw = "ses_" ^ String.make 26 'a' in
  check "raw session id parses"
    (Tui_dialog.parse_session_id raw = Some raw);
  check "mention session id parses to the raw id"
    (Tui_dialog.parse_session_id ("@session:" ^ raw) = Some raw);
  check "mention with a short id does not parse"
    (Tui_dialog.parse_session_id "@session:ses_short" = None);
  check "raw id must pass twenty utf16 units"
    (Tui_dialog.parse_session_id "ses_1234567890123456" = None
    && Tui_dialog.parse_session_id "ses_12345678901234567"
       = Some "ses_12345678901234567");
  check "raw id with inner whitespace does not parse"
    (Tui_dialog.parse_session_id "ses_1234567890 1234567890" = None);
  (* Rust trim: U+0085 goes, U+FEFF stays and blocks the prefix *)
  check "palette id rust trim"
    (Tui_dialog.parse_session_id ("\u{85}" ^ raw ^ "\u{85}") = Some raw
    && Tui_dialog.parse_session_id ("\u{feff}" ^ raw) = None)

(* --- dialogs/model.rs collapsed(): kept rows and the
   provider literally named Free --- *)

let model ?(favorite = false) ?favorite_rank ?recent_rank ?family
    ?(free = false) provider_id provider_name model_id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let titles dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.title)
    (Tui_dialog.visible_options dialog)

let () =
  (* GPT-6.2/6.1/6.0 Sol share family + unversioned title: the
     newest shows, a favorite older one stays, the rest fold
     into one +1 more row at the group end *)
  let models =
    [
      model ~family:"gpt" "openai" "OpenAI" "gpt-6.2" "GPT-6.2 Sol";
      model ~family:"gpt" ~favorite:true ~favorite_rank:0 "openai"
        "OpenAI" "gpt-6.1" "GPT-6.1 Sol";
      model ~family:"gpt" "openai" "OpenAI" "gpt-6.0" "GPT-6.0 Sol";
    ]
  in
  let dialog = Tui_dialog.model_dialog models in
  check "collapsed group keeps favorite, folds the rest"
    (titles dialog
    = [ "GPT-6.1 Sol"; "GPT-6.2 Sol"; "GPT-6.1 Sol"; "+1 more" ]);
  (* a provider named Free joins the Free group at the end,
     behind every paid provider group *)
  let models =
    [
      model "zzz" "Free" "a" "Alpha";
      model "aaa" "Aaa" "b" "Beta";
    ]
  in
  let dialog = Tui_dialog.model_dialog models in
  check "provider named Free sorts with the free group"
    (titles dialog = [ "Beta"; "Alpha" ]);
  (* a whitespace-only query lists the sections flattened in
     list order, not regrouped *)
  let dialog = Tui_dialog.with_filter dialog " " in
  check "whitespace query keeps list order" (titles dialog = [ "Beta"; "Alpha" ])

let () = print_endline "test_par503 ok"
