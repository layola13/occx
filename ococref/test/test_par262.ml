(* par262: connect/auth/onboarding TUI 对版 (upstream v2.6.6
   component/dialog-integration.tsx, dialog-mcp.tsx,
   feature-plugins/sidebar/footer.tsx, ui/dialog.tsx,
   ui/dialog-select.tsx).
   - manageConnections is a preserveSelection DialogSelect: typing
     keeps the filter (and the search actually filters), clearing
     it keeps the selected account by value, mouse moves
     clear the delete confirm (the wheel only scrolls the view) and refresh rename/delete footer
     visibility (onMove), activate/delete keep selection+filter
     (clamped when the row is gone) while rename reopens fresh.
   - connect subview dialogs (accounts/methods/form selects)
     honor new-designs=false like every other DialogSelect.
   - ui/dialog.tsx ctrl+c clears the focused editor (filter or
     prompt text) before closing, in every connect subview.
   - dialog-mcp sign-in returns to DialogMcp initialServer: the
     Mcp_sign_in action carries the server name and the return
     focuses it. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par262: " ^ name)

let credential id label =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status = None; identity = None }

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
    ~color_enabled:false session

let enter = `Key (`ASCII 'M', [ `Ctrl ])
let down = `Key (`Arrow `Down, [])
let ctrl_c = `Key (`ASCII 'c', [ `Ctrl ])
let ctrl_d = `Key (`ASCII 'd', [ `Ctrl ])
let backspace = `Key (`Backspace, [])

let step state event = fst (Tui_app.step_term_event state event)

let type_text state text =
  let state = ref state in
  String.iter
    (fun c -> state := step !state (`Key (`ASCII c, [])))
    text;
  !state

let anthropic =
  Connect.integration ~id:"anthropic" ~name:"Anthropic"
    ~methods:
      [
        Auth_login.OAuth_method
          { id = "browser"; label = "Sign in"; form = None };
        Auth_login.Key_method { label = None; form = None };
      ]
    ~connections:
      [
        credential "cred-alice" "alice@example.com";
        credential "cred-bob" "bob@example.com";
        credential "cred-carol" "carol@example.com";
      ]
    ()

let accounts_dialog_of state =
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_accounts { dialog; deleting; _ }) ->
      (dialog, deleting)
  | _ -> failwith "par262: expected accounts view"

let selected_value dialog =
  match Tui_dialog.selected_option dialog with
  | Some item -> item.Tui_dialog.value
  | None -> ""

let open_accounts ?screens integrations =
  let state =
    Tui_app.create ~width:80 ~height:40 ?screens ~integrations tui
  in
  let state, _ = Tui_app.dispatch_command state "provider.connect" in
  step state enter

(* --- accounts search filter survives typing/moving/clearing --- *)
let () =
  let state = open_accounts [ anthropic ] in
  let dialog, _ = accounts_dialog_of state in
  check "accounts starts on add" (selected_value dialog = "add");
  check "add hides footer actions" (dialog.footer_actions = []);
  let state = type_text state "bob" in
  let dialog, _ = accounts_dialog_of state in
  check "filter kept while typing" (dialog.filter = "bob");
  check "filter selects first match"
    (selected_value dialog = "cred-bob");
  check "filter hides non-matches"
    (List.length (Tui_dialog.visible_options dialog) = 1);
  check "footer follows filtered row"
    (List.map fst dialog.footer_actions = [ "rename"; "remove account" ]);
  (* backspace to empty: selection stays on bob by value *)
  let state = step (step (step state backspace) backspace) backspace in
  let dialog, _ = accounts_dialog_of state in
  check "filter cleared" (dialog.filter = "");
  check "selection preserved by value"
    (selected_value dialog = "cred-bob");
  (* ctrl+c clears a live filter instead of closing *)
  let state = type_text state "carol" in
  let state = step state ctrl_c in
  let dialog, _ = accounts_dialog_of state in
  check "ctrl+c cleared filter" (dialog.filter = "");
  check "ctrl+c kept selection" (selected_value dialog = "cred-carol");
  (* ctrl+c with no filter closes *)
  let state = step state ctrl_c in
  check "ctrl+c empty closes" (state.Tui_app.connect_view = None)

(* --- mouse move clears delete confirm + refreshes footer --- *)
let () =
  let state = open_accounts [ anthropic ] in
  let state = step state down in
  let dialog, _ = accounts_dialog_of state in
  check "down to alice" (selected_value dialog = "cred-alice");
  let state = step state ctrl_d in
  let dialog, deleting = accounts_dialog_of state in
  check "delete armed" (deleting = Some "cred-alice");
  check "confirm title"
    (match Tui_dialog.selected_option dialog with
     | Some item ->
         let needle = "again to confirm" in
         let rec go i =
           i + String.length needle <= String.length item.title
           && (String.sub item.title i (String.length needle) = needle
              || go (i + 1))
         in
         go 0
     | None -> false);
  (* hover the Add row: onMove clears deleting, footer hides *)
  let lay = Tui_dialog.layout ~width:80 ~height:40 dialog in
  let state =
    step state (`Mouse (`Drag, (lay.box_x + 5, lay.list_y), []))
  in
  let dialog, deleting = accounts_dialog_of state in
  check "hover moved to add" (selected_value dialog = "add");
  check "hover cleared deleting" (deleting = None);
  check "hover hid footer actions" (dialog.footer_actions = []);
  (* wheel scrolls the view only (ui/select.rs scroll box): the
     selection stands and onMove does not fire *)
  let state =
    step state (`Mouse (`Press (`Scroll `Down), (40, 20), []))
  in
  let dialog, _ = accounts_dialog_of state in
  check "wheel keeps selection" (selected_value dialog = "add");
  check "wheel keeps footer" (dialog.footer_actions = [])

(* --- new-designs=false reaches connect subview dialogs --- *)
let () =
  let screens =
    {
      Tui_screens.default_data with
      Tui_screens.experiments_config = [ ("new-designs", false) ];
    }
  in
  let state = open_accounts ~screens [ anthropic ] in
  let dialog, _ = accounts_dialog_of state in
  check "accounts legacy designs" (not dialog.new_designs);
  check "accounts legacy delete wording"
    (let state = step state down in
     let dialog, _ = accounts_dialog_of state in
     List.map fst dialog.footer_actions = [ "rename"; "delete" ]);
  (* method select: legacy filter + legacy designs, ctrl+c clears *)
  let no_creds = { anthropic with Connect.connections = [] } in
  let state = open_accounts ~screens [ no_creds ] in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_methods { dialog; _ }) ->
       check "methods legacy designs" (not dialog.new_designs);
       check "methods legacy filter" dialog.render_filter
   | _ -> failwith "par262: expected methods view");
  let state = type_text state "api" in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_methods { dialog; _ }) ->
       check "methods filter kept" (dialog.filter = "api")
   | _ -> failwith "par262: expected methods view");
  let state = step state ctrl_c in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_methods { dialog; _ }) ->
       check "methods ctrl+c cleared filter" (dialog.filter = "")
   | _ -> failwith "par262: methods ctrl+c closed instead of clearing");
  (* form select dialog legacy designs *)
  let field =
    Auth_login.form_field ~required:true ~title:"Deployment"
      ~options:[ ("a", "A"); ("b", "B") ] ~key:"deployment" "string"
  in
  let form : Tui_app.connect_form =
    {
      cf_integration = "anthropic";
      cf_method = "browser";
      cf_title = "Sign in";
      cf_fields = [ field ];
      cf_answers = [];
      cf_done = [];
      cf_selected = 0;
      cf_editing = false;
      cf_text = "";
      cf_cursor = 0;
      cf_error = None;
      cf_opened = false;
      cf_opening = false;
      cf_multi = [];
      cf_filter = "";
      cf_scroll = None;
    }
  in
  (match Tui_app.connect_form_dialog state form field with
   | Some dialog -> check "form legacy designs" (not dialog.new_designs)
   | None -> failwith "par262: expected form dialog")

(* --- ctrl+c clears prompt text before closing (key/rename) --- *)
let () =
  let key_only =
    Connect.integration ~id:"openai" ~name:"OpenAI"
      ~methods:[ Auth_login.Key_method { label = None; form = None } ]
      ~connections:[] ()
  in
  let state = open_accounts [ key_only ] in
  let state = type_text state "sk-123" in
  let state = step state ctrl_c in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_key prompt) ->
       check "key ctrl+c cleared text" (prompt.cp_text = "")
   | _ -> failwith "par262: key ctrl+c closed instead of clearing");
  let state = step state ctrl_c in
  check "key ctrl+c empty closes" (state.Tui_app.connect_view = None);
  (* rename prompt prefilled: ctrl+c clears, then closes *)
  let state = open_accounts [ anthropic ] in
  let state = step state down in
  let state = step state (`Key (`ASCII 'r', [ `Ctrl ])) in
  let state = step state ctrl_c in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_rename_account rename) ->
       check "rename ctrl+c cleared text" (rename.text = "")
   | _ -> failwith "par262: rename ctrl+c closed instead of clearing")

(* --- executor preserveSelection: activate/delete vs rename --- *)
let () =
  let integrations = ref [ anthropic ] in
  let client : Auth_login.client =
    {
      load_integrations =
        (fun () ->
          Ok (List.map Connect.to_auth_login !integrations));
      wellknown_add = (fun _ -> Ok ());
      connect_key = (fun ~integration_id:_ ~key:_ ~answer:_ -> Ok ());
      connect_external =
        (fun ~integration_id:_ ~method_id:_ ~answer:_ -> Ok ());
      oauth_connect =
        (fun ~integration_id:_ ~method_id:_ ~answer:_ ~label:_ ->
          Error "unused");
      oauth_status = (fun ~integration_id:_ ~attempt_id:_ -> Error "unused");
      oauth_complete =
        (fun ~integration_id:_ ~attempt_id:_ ~code:_ -> Ok ());
      oauth_cancel = (fun ~integration_id:_ ~attempt_id:_ -> ());
      command_connect =
        (fun ~integration_id:_ ~method_id:_ -> Error "unused");
      command_status =
        (fun ~integration_id:_ ~attempt_id:_ -> Error "unused");
      command_cancel = (fun ~integration_id:_ ~attempt_id:_ -> ());
      select_integration = (fun _ -> Error "unused");
      select_method = (fun _ -> Error "unused");
      prompt_secret = (fun _ -> Error "unused");
      prompt_code = (fun _ -> Error "unused");
      prompt_field = (fun _ -> Error "unused");
      sleep_ms = (fun _ -> ());
      emit = (fun _ -> ());
    }
  in
  let executor =
    Connect_exec.create
      {
        Connect_exec.client;
        integrations = (fun () -> !integrations);
        open_url = (fun _ -> Ok ());
        copy = (fun _ -> true);
        rename_credential =
          (fun id label ->
            integrations :=
              List.map
                (fun item ->
                  {
                    item with
                    Connect.connections =
                      List.map
                        (function
                          | Auth_models.Credential_connection c
                            when c.id = id ->
                              Auth_models.Credential_connection
                                { c with label }
                          | other -> other)
                        item.Connect.connections;
                  })
                !integrations;
            Ok ());
        remove_credential =
          (fun id ->
            integrations :=
              List.map
                (fun item ->
                  {
                    item with
                    Connect.connections =
                      List.filter
                        (function
                          | Auth_models.Credential_connection c ->
                              c.id <> id
                          | _ -> true)
                        item.Connect.connections;
                  })
                !integrations;
            Ok ());
        activate_credential =
          (fun id ->
            integrations :=
              List.map
                (fun item ->
                  let mine, rest =
                    List.partition
                      (function
                        | Auth_models.Credential_connection c -> c.id = id
                        | _ -> false)
                      item.Connect.connections
                  in
                  { item with Connect.connections = mine @ rest })
                !integrations;
            Ok ());
        on_connected = None;
        now_ms = (fun () -> 0);
      }
  in
  let state = open_accounts [ anthropic ] in
  (* filter to carol, activate: filter + selection preserved *)
  let state = type_text state "carol" in
  let state =
    Connect_exec.handle executor state
      (Tui_app.Connect_account_activate "cred-carol")
  in
  let dialog, _ = accounts_dialog_of state in
  check "activate kept filter" (dialog.filter = "carol");
  check "activate kept selection"
    (selected_value dialog = "cred-carol");
  (* clear filter, select bob, delete bob: clamped to carol row *)
  let state = step state ctrl_c in
  let state = type_text state "bob" in
  let state = step state ctrl_c in
  let dialog, _ = accounts_dialog_of state in
  check "bob selected before delete"
    (selected_value dialog = "cred-bob");
  let index_before = dialog.selected in
  let state =
    Connect_exec.handle executor state
      (Tui_app.Connect_account_delete "cred-bob")
  in
  let dialog, _ = accounts_dialog_of state in
  check "delete clamped selection index"
    (dialog.selected = min index_before
         (List.length (Tui_dialog.visible_options dialog) - 1));
  check "delete selection is a remaining row"
    (selected_value dialog = "cred-carol"
    || selected_value dialog = "cred-alice");
  (* rename reopens fresh on add *)
  let state =
    Connect_exec.handle executor state
      (Tui_app.Connect_account_rename ("cred-alice", "Alice"))
  in
  let dialog, _ = accounts_dialog_of state in
  check "rename reopened on add" (selected_value dialog = "add");
  check "rename cleared filter" (dialog.filter = "")

(* --- MCP sign-in carries server, return focuses it --- *)
let () =
  let servers : Tui_dialogs.mcp_server list =
    [
      {
        name = "alpha";
        status = "connected";
        error = None;
        integration_id = None;
      };
      {
        name = "linear";
        status = "needs_auth";
        error = Some "sign in";
        integration_id = Some "linear";
      };
      {
        name = "zeta";
        status = "disabled";
        error = None;
        integration_id = None;
      };
    ]
  in
  let state =
    Tui_app.create ~width:80 ~height:40 ~mcp_servers:servers tui
  in
  let state, action =
    Tui_app.select_dialog state Tui_app.Mcps "linear"
  in
  check "mcp sign-in action carries server"
    (action = Tui_app.Mcp_sign_in ("linear", "linear"));
  let state = Tui_app.open_mcp_focused state "linear" in
  (match state.Tui_app.dialog with
   | Some (Tui_app.Mcps, dialog) ->
       check "mcp return focuses server"
         (selected_value dialog = "linear");
       check "mcp return footer sign in"
         (List.map fst dialog.footer_actions = [ "sign in" ])
   | _ -> failwith "par262: expected Mcps dialog")

(* --- dialog.integration.* keybinds follow config --- *)
let () =
  let screens =
    {
      Tui_screens.default_data with
      Tui_screens.keybinds =
        Tui_keybind.resolve
          (Json.Object
             [
               ( "keybinds",
                 Json.Object
                   [
                     ("dialog.integration.rename", Json.String "ctrl+e");
                     ("dialog.integration.delete", Json.String "none");
                   ] );
             ]);
    }
  in
  let state = open_accounts ~screens [ anthropic ] in
  let state = step state down in
  let dialog, _ = accounts_dialog_of state in
  check "footer rename label rebound"
    (dialog.footer_actions = [ ("rename", "ctrl+e") ]);
  (* default ctrl+d no longer arms delete; ctrl+r no longer renames *)
  let state = step state ctrl_d in
  let _, deleting = accounts_dialog_of state in
  check "rebound delete inert" (deleting = None);
  let state = step state (`Key (`ASCII 'r', [ `Ctrl ])) in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_accounts _) -> ()
   | _ -> failwith "par262: default rename still active after rebind");
  (* ctrl+e renames *)
  let state = step state (`Key (`ASCII 'e', [ `Ctrl ])) in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_rename_account rename) ->
       check "rebound rename opens" (rename.credential_id = "cred-alice")
   | _ -> failwith "par262: rebound rename did not open")

(* --- localeCompare ordering (integration list, accounts, orgs) --- *)
let () =
  let mk id name =
    Connect.integration ~id ~name ~methods:[] ~connections:[] ()
  in
  let ordered = Connect.options [ mk "banana" "Banana"; mk "apple" "apple" ] in
  check "integration name locale order"
    (List.map (fun item -> item.Connect.id) ordered = [ "apple"; "banana" ]);
  let members =
    [
      Connect.integration ~id:"x" ~name:"X" ~methods:[]
        ~connections:
          [ credential "cred-2" "Bob"; credential "cred-1" "alice" ]
        ();
    ]
  in
  check "account label locale order"
    (List.map
       (fun account -> account.Connect.credential_id)
       (Connect.sorted_accounts members)
     = [ "cred-1"; "cred-2" ]);
  (match
     Connect.console_choose_org ~org_id:None
       [ ("org-b", "Banana"); ("org-a", "apple") ]
   with
   | Ok (Some ("org-a", _)) -> ()
   | _ -> failwith "par262: org locale order")

let () = print_endline "par262 ok"

