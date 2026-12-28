(* par287: settings/theme/status/LSP/MCP dialog rescan against
   v2.6.6 (cli-rs dialogs/{settings,theme_list,status,mcp}.rs +
   packages/tui dialog-{config,theme-list,status,mcp}.tsx; no
   LSP dialog exists upstream or here -- LSP surfaces only as a
   tool/diagnostics row). Gaps fixed:
   - MCP toggle settled immediately in the wiring while the
     connect/disconnect thread was still running: the loading
     mark (Connecting …, toggle no-op) cleared at once and a
     second toggle spawned a racing call, and a failed call
     never toasted. The hook now reports completion; the
     loading mark clears on settle (finally), the open list
     refreshes in place, and errors toast (catch(toast.error)).
   - Theme names sorted localeCompare-base; theme_list.rs and
     settings.rs values() sort_by_key(lowercase), stable, so
     "a-b" precedes "a_b" and equal-fold names keep order.
   - Mcps/Themes dialogs opened with new_designs defaulting
     true, ignoring the legacy experiment setting that
     Settings/Status already honor. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par287: " ^ name)

let server name status ?error ?integration_id () : Tui_dialogs.mcp_server =
  { name; status; error; integration_id }

let session = Session.create_new ~title:"par287" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
    ~color_enabled:false session

let space = `Key (`ASCII ' ', [])
let char c = `Key (`ASCII c, [])
let step state event = Tui_app.step_term_event state event

let dialog_of state =
  match state.Tui_app.dialog with
  | Some (_, dialog) -> dialog
  | None -> failwith "par287: expected dialog"

let footer_of state value =
  match
    List.find_opt
      (fun (i : Tui_dialog.item) -> i.value = value)
      (dialog_of state).Tui_dialog.options
  with
  | Some item -> item.footer
  | None -> None

let () =
  (* --- theme sort: sort_by_key(lowercase), stable --- *)
  check "lowercase sort punctuation"
    (Fuzzy.sort_lowercase [ "a_b"; "a-b"; "B"; "a" ]
     = [ "a"; "a-b"; "a_b"; "B" ]);
  check "lowercase sort stable on equal fold"
    (Fuzzy.sort_lowercase [ "Beta"; "beta"; "alpha" ]
     = [ "alpha"; "Beta"; "beta" ]);
  check "lowercase sort accents not folded"
    (Fuzzy.sort_lowercase [ "\xc3\x89clair"; "eclair" ]
     = [ "eclair"; "\xc3\x89clair" ]);
  let registry =
    {
      Tui_themes.empty_registry with
      Tui_themes.custom =
        [ ("a_b", Json.Object []); ("a-b", Json.Object []) ];
    }
  in
  let names = Tui_themes.theme_list registry in
  let pos name =
    let rec go i = function
      | [] -> -1
      | x :: rest -> if x = name then i else go (i + 1) rest
    in
    go 0 names
  in
  check "theme list a-b before a_b" (pos "a-b" < pos "a_b");
  (* settings theme cycling uses the same order *)
  let theme_setting = List.hd Tui_dialogs.settings in
  check "theme setting first"
    (Tui_dialogs.setting_id theme_setting = "theme.name");
  check "settings count matches rust table"
    (List.length Tui_dialogs.settings = 38);
  check "theme cycle lowercase order"
    (Tui_dialogs.setting_change
       ~theme_names:[ "x_y"; "x-y"; "x0"; "xa" ]
       (Some (Tui_dialogs.SString "x0")) theme_setting 1
     = Some (Tui_dialogs.SString "x_y"));

  (* --- status: server order kept, pending by name --- *)
  let lines =
    Tui_dialogs.status_lines
      [ server "beta" "pending" (); server "alpha" "connected" () ]
  in
  check "status order and pending"
    (lines
     = [ "2 MCP servers"; "\xe2\x80\xa2 beta pending";
         "\xe2\x80\xa2 alpha Connected" ]);
  check "status empty" (Tui_dialogs.status_lines [] = [ "No MCP servers" ]);

  (* --- MCP toggle loading lifecycle --- *)
  let servers =
    [ server "alpha" "connected" (); server "beta" "disabled" () ]
  in
  let make ?screens () =
    Tui_app.create ~width:120 ~height:40 ?screens ~mcp_servers:servers
      tui
  in
  let state, _ = Tui_app.dispatch_command (make ()) "mcp.list" in
  let state =
    String.fold_left (fun s c -> fst (step s (char c))) state "alp"
  in
  check "filter selects alpha"
    ((dialog_of state).Tui_dialog.filter = "alp"
     && footer_of state "alpha" = Some "Connected \xe2\x9c\x93");
  let state, action = step state space in
  check "toggle action" (action = Tui_app.Mcp_toggle "alpha");
  check "toggle shows connecting"
    (footer_of state "alpha" = Some "Connecting \xe2\x80\xa6");
  check "loading mark held" (state.Tui_app.mcp_loading = [ "alpha" ]);
  (* a second toggle while in flight is a no-op *)
  let state, action = step state space in
  check "toggle while loading no-op" (action = Tui_app.Continue);
  check "still connecting"
    (footer_of state "alpha" = Some "Connecting \xe2\x80\xa6");
  (* settle: mark clears, footer back, filter/selection kept *)
  let state = Tui_app.mcp_settled state "alpha" in
  check "settled clears loading" (state.Tui_app.mcp_loading = []);
  check "settled footer restored"
    (footer_of state "alpha" = Some "Connected \xe2\x9c\x93");
  check "settled keeps filter"
    ((dialog_of state).Tui_dialog.filter = "alp");
  let _state, action = step state space in
  check "toggle again after settle" (action = Tui_app.Mcp_toggle "alpha");

  (* --- legacy designs reach Mcps/Themes dialogs --- *)
  let screens =
    {
      Tui_screens.default_data with
      Tui_screens.experiments_config = [ ("new-designs", false) ];
    }
  in
  let state, _ =
    Tui_app.dispatch_command (make ~screens ()) "mcp.list"
  in
  check "mcp dialog legacy"
    (not (dialog_of state).Tui_dialog.new_designs);
  let state, _ =
    Tui_app.dispatch_command (make ~screens ()) "theme.switch"
  in
  check "themes dialog legacy"
    (not (dialog_of state).Tui_dialog.new_designs);
  let state, _ = Tui_app.dispatch_command (make ()) "theme.switch" in
  check "themes dialog modern by default"
    (dialog_of state).Tui_dialog.new_designs
