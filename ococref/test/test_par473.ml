(* par473: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui mini/footer.prompt.tsx options and
   slashOptions memos, feature-plugins/system/diff-viewer.tsx
   openSwitchDiffDialog, cli-rs mini prompt/complete.rs and
   plugins/diffs/sources.rs, sidebar_{context,limit,mcp,todo,
   footer}.rs, routes/session/{sidebar,form}.rs rescanned).

   Gaps fixed:
   - mini mention completion: the options memo strips the
     #line-range from the query before fuzzysort.go over agents
     and references (stripFileLineRange(query)); ococ fed the
     raw query, so "@explore#12" matched no agent (the #12 had
     to fuzzy-match too) while files already searched stripped.
   - mini slash completion: slashOptions sorts by
     display.localeCompare; ococ sorted bytewise, so a server
     command "/Zebra" preceded "/apple" instead of following it.
   - diff source dialog: openSwitchDiffDialog is skipFilter +
     renderFilter={false} (sources.rs .filterless()); ococ
     rendered a search-in-title filter, so typing narrowed the
     five source rows. *)

open Ocaml_opencode_lib
module S = Mini_service

let check name cond = if not cond then failwith ("par473: " ^ name)

let agent id mode =
  {
    Agent.id;
    name = id;
    model = None;
    request = Agent.empty_request;
    system = None;
    instructions = None;
    description = Some ("the " ^ id ^ " agent");
    mode;
    hidden = false;
    color = None;
    steps = None;
    permissions = [];
  }

(* mention query: #line-range stripped for agents/references,
   files stay unfiltered either way *)
let () =
  let agents = [ agent "explore" Agent.Subagent ] in
  let references =
    [
      {
        S.name = "docs";
        description = None;
        source = "/docs";
        path = "/docs";
      };
    ]
  in
  let displays query =
    S.mention_options ~width:80 ~query ~agents
      ~files:[ "src/main.ml" ] ~references
    |> List.map S.completion_display
  in
  check "agent matches past line range"
    (displays "explore#12-20" = [ "@explore"; "@src/main.ml" ]);
  check "reference matches past line range"
    (displays "docs#3" = [ "@src/main.ml"; "@docs" ]);
  check "open-ended range stripped"
    (displays "explore#7-" = [ "@explore"; "@src/main.ml" ]);
  (* a non-range # tail is not stripped: it must fuzzy-match *)
  check "non-range hash not stripped"
    (displays "explore#x" = [ "@src/main.ml" ]);
  check "plain query unchanged"
    (displays "exp" = [ "@explore"; "@src/main.ml" ])

(* slash options: localeCompare order, not byte order *)
let () =
  let commands =
    [
      { S.name = "Zebra"; description = None; source = None };
      { S.name = "apple"; description = None; source = None };
      { S.name = "Banana"; description = None; source = None };
    ]
  in
  let displays =
    List.map S.completion_display (S.slash_options (Some commands))
  in
  let rec before a b = function
    | [] -> false
    | x :: rest -> if x = a then List.mem b rest else before a b rest
  in
  check "apple before Zebra" (before "/apple" "/Zebra" displays);
  check "apple before Banana" (before "/apple" "/Banana" displays);
  check "Banana before Zebra" (before "/Banana" "/Zebra" displays);
  check "builtins still present"
    (List.for_all
       (fun name -> List.mem name displays)
       [ "/editor"; "/settings"; "/new"; "/compact"; "/exit"; "/quit"; "/q" ])

(* diff source dialog: no filter renders, typing is inert,
   every source row stays visible *)
let () =
  let session = Session.create_new ~title:"Root" () in
  Session.add_user session "hi";
  let tui = Tui.create ~color_enabled:false session in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state = Tui_app.open_dialog state Tui_app.Diff_source in
  match state.Tui_app.dialog with
  | Some (Tui_app.Diff_source, dialog) ->
      check "diff source render_filter off"
        (not dialog.Tui_dialog.render_filter);
      check "diff source skip_filter on" dialog.Tui_dialog.skip_filter;
      let values =
        List.map
          (fun (i : Tui_dialog.item) -> i.value)
          (Tui_dialog.visible_options dialog)
      in
      check "all source rows visible"
        (values = [ "branch"; "committed"; "working"; "turn"; "base" ]);
      let dialog, _ =
        Tui_dialog.step_bound [] (Some "w") dialog (Tui_dialog.Char "w")
      in
      check "typing does not filter" (dialog.Tui_dialog.filter = "");
      check "typing keeps selection"
        (List.map
           (fun (i : Tui_dialog.item) -> i.value)
           (Tui_dialog.visible_options dialog)
        = values)
  | _ -> check "diff source dialog opens" false
