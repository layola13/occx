(* par301: mini slash/@ completion, ctrl+p command palette,
   epilogue exit banner, update Install/Restart state machine
   (upstream v2.6.6 packages/tui/src/mini/footer.prompt.tsx,
   footer.command.tsx, footer.menu.tsx, util/presentation.ts,
   context/update-notification.tsx). *)

open Ocaml_opencode_lib
module S = Mini_service

let check name cond = if not cond then failwith ("par301: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if text.[!i] = '\027' then begin
      while !i < String.length text && text.[!i] <> 'm' do
        incr i
      done;
      incr i
    end
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let agent id mode hidden =
  {
    Agent.id;
    name = id;
    model = None;
    request = Agent.empty_request;
    system = None;
    instructions = None;
    description = Some ("the " ^ id ^ " agent");
    mode;
    hidden;
    color = None;
    steps = None;
    permissions = [];
  }

let () =
  (* ---- slash trigger (prompt/display.ts slashTriggerIndex) ---- *)
  check "slash at start" (S.slash_query "/mod" 4 = Some (0, "mod"));
  check "slash after space" (S.slash_query "hi /mod" 7 = Some (3, "mod"));
  check "slash mid-word no menu" (S.slash_query "a/b" 3 = None);
  check "slash query with space no menu"
    (S.slash_query "/mod x" 6 = None);
  check "second slash no menu" (S.slash_query "/a/b" 4 = None);
  check "mention trigger" (S.mention_query "hi @src/ma" 10 = Some (3, "src/ma"));
  check "mention mid-word no menu" (S.mention_query "hi@src" 6 = None);

  (* ---- slash options: builtins + server, shadowed, mcp, sorted ---- *)
  let commands =
    [
      { S.name = "review"; description = Some "review changes"; source = None };
      { S.name = "new"; description = Some "shadowed"; source = None };
      { S.name = "prompt"; description = None; source = Some "mcp" };
    ]
  in
  let options = S.slash_options (Some commands) in
  let displays = List.map S.completion_display options in
  check "builtins present"
    (List.for_all
       (fun name -> List.mem name displays)
       [ "/editor"; "/settings"; "/new"; "/compact"; "/exit"; "/quit"; "/q" ]);
  check "server command present" (List.mem "/review" displays);
  check "mcp suffix" (List.mem "/prompt:mcp" displays);
  check "shadowed builtin once"
    (List.length (List.filter (fun d -> d = "/new") displays) = 1);
  check "sorted by display" (displays = List.sort String.compare displays);
  check "loading commands builtins only"
    (List.length (S.slash_options None) = 7);
  let filtered = S.slash_candidates ~query:"rev" (Some commands) in
  check "slash fuzzy filter"
    (List.map S.completion_display filtered = [ "/review" ]);
  let filtered = S.slash_candidates ~query:"compact" (Some commands) in
  check "compact builtin filter"
    (List.map S.completion_display filtered = [ "/compact" ]);

  (* ---- mention options order + filtering ---- *)
  let agents =
    [
      agent "build" Agent.Primary false;
      agent "explore" Agent.Subagent false;
      agent "hidden-one" Agent.Subagent true;
    ]
  in
  let references =
    [
      {
        S.name = "docs";
        description = None;
        source = "https://docs.invalid";
        path = "/docs";
      };
    ]
  in
  let mentions =
    S.mention_options ~width:80 ~query:"" ~agents
      ~files:[ "src/main.ml"; "src/" ] ~references
  in
  check "mention order agents files references"
    (List.map S.completion_display mentions
    = [ "@explore"; "@src/main.ml"; "@src/"; "@docs" ]);
  let mentions =
    S.mention_options ~width:80 ~query:"exp" ~agents
      ~files:[ "src/main.ml" ] ~references
  in
  check "mention query keeps files unfiltered"
    (List.map S.completion_display mentions
    = [ "@explore"; "@src/main.ml" ]);

  (* ---- menu margin offset (ui/select-controller.ts) ---- *)
  let menu = S.menu_create ~limit:8 () in
  let menu =
    List.fold_left (fun state _ -> S.menu_move state 20 1) menu
      (List.init 16 (fun i -> i))
  in
  check "menu margin offset" (menu.selected = 16 && menu.offset = 11);
  let menu =
    List.fold_left (fun state _ -> S.menu_move state 20 1) menu
      (List.init 10 (fun i -> i))
  in
  check "menu clamp no wrap" (menu.selected = 19 && menu.offset = 12);

  (* ---- footer layout ---- *)
  let padding, textarea, rows =
    S.footer_prompt_layout ~height:24 ~lines:1 ~options:5 ~status_rows:1
  in
  check "layout padding" (padding = 1);
  check "layout textarea" (textarea >= 1);
  check "layout menu rows" (rows = 5);
  let _, _, rows =
    S.footer_prompt_layout ~height:24 ~lines:1 ~options:0 ~status_rows:1
  in
  check "layout no menu" (rows = 0);

  (* ---- menu lines: grouped headers, empty, description column ---- *)
  let entries =
    S.command_panel_entries ~subagents:None ~queued_count:0
      ~queued_keywords:"" ~variants:[] ~variant_cycle:"ctrl+t"
      ~clear_shortcut:(Some "ctrl+l")
  in
  let titles = List.map (fun e -> e.S.item.display) entries in
  check "palette entries"
    (titles
    = [
        "Open editor"; "Show status"; "Compact session"; "New session";
        "Switch agent"; "Switch model"; "Variant cycle"; "Clear screen";
        "Settings"; "Exit";
      ]);
  let categories = List.map (fun e -> e.S.item.category) entries in
  check "palette groups"
    (categories
    = [
        "Session"; "Session"; "Session"; "Session"; "Agent"; "Agent";
        "Agent"; "System"; "System"; "System";
      ]);
  let lines, limit, _ =
    S.panel_lines ~width:60 ~height:24 ~mono:false ~title:"Commands"
      ~count_visible:false ~query:"" ~count:(List.length entries)
      ~total:(List.length entries) ~placeholder:"Search" ~hint:None
      ~grouped:true ~empty:"No results found" ~selected:0 ~offset:0
      ~limit:10 ~rows:10 entries
  in
  check "panel limit" (limit = 10);
  let text = String.concat "\n" (List.map snd lines) in
  check "panel title" (contains text "Commands");
  check "panel search placeholder" (contains text "Search");
  check "panel group header" (contains text "Session");
  check "panel footer slash" (contains text "/editor");
  let matched = S.match_panel "model" entries in
  check "panel fuzzy"
    (List.exists
       (fun e -> e.S.item.display = "Switch model")
       matched);

  (* ---- verbosity + settings ---- *)
  let options = Mini.default_options in
  check "verbosity default" (S.match_verbosity options = S.Default_verbosity);
  let quiet = S.apply_verbosity options S.Quiet in
  check "verbosity quiet knobs"
    (not quiet.Mini.thinking_show && not quiet.Mini.footer_show
   && not quiet.Mini.turn_summary_show);
  check "verbosity cycle down"
    (S.verbosity_change options (-1) = Some S.Quiet);
  check "verbosity cycle up"
    (S.verbosity_change options 1 = Some S.Everything);
  let settings = S.settings_panel_entries options in
  check "settings rows" (List.length settings = 9);
  let toggled = S.apply_setting options "mono" 1 in
  check "setting mono toggle" toggled.Mini.mono;
  let spinner = S.apply_setting options "work_spinner" 1 in
  check "setting spinner cycles"
    (spinner.Mini.work_spinner = "block-soft-sweep");
  let spinner = S.apply_setting options "work_spinner" (-1) in
  check "setting spinner wraps" (spinner.Mini.work_spinner = "seed");

  (* ---- queued panel entries ---- *)
  let queued =
    S.queued_panel_entries
      [
        {
          S.message_id = "q1";
          text = "first\nline";
          delivery = S.Queue;
          admitted_at = 0L;
          files = [];
          mentions = [];
        };
      ]
  in
  check "queued entry"
    (match queued with
     | [ entry ] ->
         entry.S.item.display = "first line"
         && entry.S.item.footer = Some "queued"
     | _ -> false);

  (* ---- Mini_live integration: catalog, completion, palette ---- *)
  let catalog =
    {
      Mini_live.commands = Some commands;
      agents;
      references;
      providers =
        Some
          [
            {
              S.id = "opencode";
              name = "OpenCode";
              models =
                [
                  {
                    S.id = "free-1";
                    name = "Free One";
                    cost_input = Some 0.0;
                    status = "active";
                    variants = [ "high" ];
                  };
                ];
            };
          ];
      variants = [ "high" ];
      find_files = (fun _ -> [ "src/main.ml"; "src/" ]);
    }
  in
  Mini_live.set_catalog_hook (fun _ -> catalog);
  Mini_live.set_completion_enabled true;
  let session = Session.create_new ~title:"t" () in
  let state = Mini_live.create session in
  let type_text state text =
    String.fold_left
      (fun state c -> fst (Mini_live.step_key state (Mini.Char (String.make 1 c))))
      state text
  in
  (* slash menu opens and filters *)
  let state = type_text state "/rev" in
  check "slash menu open" (state.Mini_live.completion <> None);
  let footer =
    Mini_live.footer_lines ~width:80 ~height:24 state |> String.concat "\n"
  in
  check "slash menu paints review" (contains (strip_ansi footer) "/review");
  (* enter selects and submits the catalog command *)
  let state, action = Mini_live.step_key state Mini.Enter in
  check "slash select submits"
    (match action with
     | Mini_live.Submit _ | Mini_live.Enqueued | Mini_live.Queued _ -> true
     | _ -> state.Mini_live.mini.Mini.input = "");
  check "slash select clears draft" (state.Mini_live.mini.Mini.input = "");
  (* escape cancels completion and deletes the span *)
  let state = Mini_live.create session in
  let state = type_text state "/rev" in
  let state, _ = Mini_live.step_key state Mini.Escape in
  check "esc cancels span" (state.Mini_live.mini.Mini.input = "");
  check "esc hides menu" (state.Mini_live.completion = None);
  (* mention select inserts text + mention part *)
  let state = Mini_live.create session in
  let state = type_text state "see @exp" in
  check "mention menu open" (state.Mini_live.completion <> None);
  let state, _ = Mini_live.step_key state Mini.Tab in
  check "mention inserted"
    (contains state.Mini_live.mini.Mini.input "@explore ");
  check "mention part recorded" (List.length state.Mini_live.mentions = 1);
  (* ctrl+p palette opens, search filters, esc closes *)
  let state = Mini_live.create session in
  let state, action = Mini_live.step_key state Mini.Ctrl_p in
  check "palette action" (action = Mini_live.Command_palette);
  check "palette open" (state.Mini_live.panel <> None);
  let footer =
    Mini_live.footer_lines ~width:80 ~height:24 state |> String.concat "\n"
  in
  let footer = strip_ansi footer in
  check "palette paints" (contains footer "Commands" && contains footer "Open editor");
  let state = type_text state "model" in
  let footer =
    Mini_live.footer_lines ~width:80 ~height:24 state |> String.concat "\n"
  in
  check "palette search filters"
    (contains (strip_ansi footer) "Switch model");
  let state, _ = Mini_live.step_key state Mini.Escape in
  check "palette esc closes" (state.Mini_live.panel = None);
  (* settings panel via /settings, toggle mono *)
  let state = Mini_live.create session in
  let state, action = Mini_live.submit_text state "/settings" in
  check "settings action" (action = Mini_live.Settings);
  check "settings panel open" (state.Mini_live.panel <> None);
  let footer =
    Mini_live.footer_lines ~width:80 ~height:24 state |> String.concat "\n"
  in
  check "settings paints" (contains (strip_ansi footer) "Verbosity");
  (* variant cycle ctrl+t *)
  let state = Mini_live.create session in
  let _state, action = Mini_live.step_key state Mini.Ctrl_t in
  check "variant cycle action"
    (match action with Mini_live.Variant_select _ -> true | _ -> false);
  (* loading commands guard *)
  Mini_live.set_catalog_hook (fun _ ->
      { catalog with Mini_live.commands = None });
  let state = Mini_live.create session in
  let state, _ = Mini_live.submit_text state "/review now" in
  check "loading commands notice"
    (state.Mini_live.mini.Mini.notice = "loading commands");
  check "loading commands keeps draft"
    (state.Mini_live.mini.Mini.input = "/review now");
  Mini_live.set_catalog_hook (fun _ -> Mini_live.empty_catalog);

  (* ---- epilogue (util/presentation.ts) ---- *)
  check "epilogue none" (Tui.epilogue_text () = None);
  let text =
    Option.get
      (Tui.epilogue_text ~session:("A session", "ses_123")
         ~updated_version:"2.0.0" ())
  in
  let plain = strip_ansi text in
  check "epilogue session row" (contains plain " Session   A session");
  check "epilogue continue row"
    (contains plain " Continue  opencode -s ses_123");
  check "epilogue run row" (contains plain " Run opencode to use 2.0.0");
  let text =
    Option.get (Tui.epilogue_text ~session:("A session", "ses_123") ())
  in
  check "epilogue session only"
    (not (contains (strip_ansi text) "Run opencode"));

  (* ---- update state machine ---- *)
  let open Tui_screens in
  let available = Update_available_version "2.0.0" in
  check "install starts from available"
    (update_install_start available
    = Some (Update_installing "2.0.0"));
  check "install only from available"
    (update_install_start Update_current = None);
  check "install done" (update_install_done "2.0.0" = Update_installed_version "2.0.0");
  check "install failed"
    (update_install_failed "boom" = Update_failed "boom");
  check "restart only installed"
    (update_restart (Update_installed_version "2.0.0")
    && not (update_restart available));
  print_endline "par301 ok"
