(* par351: dialogs/palette/connect/model picker rescan vs
   opencode v2.6.6 (cli-rs dialogs/integration/{mod,form}.rs,
   dialogs/model.rs, dialogs/worktrees.rs, ui/{select,palette}.rs
   + TS component/dialog-{integration,model,workspaces}.tsx,
   read as text only).

   Gaps fixed:
   - Connect form text answers trim with Rust whitespace, an
     empty required number/integer is 0, and numeric answers are
     stored canonically (the replica ASCII-trimmed, rejected the
     empty number, and emitted the typed spelling "+1"/".5"/
     "01" as raw JSON). Rust f64 grammar: hex/underscores do not
     parse, inf/nan fail validation as non-finite.
   - Model dialog footer actions carry the keymap labels of
     model.dialog.provider / model.dialog.favorite and hide when
     unbound; the favorite title flips with the ctrl+f toggle
     itself, not on the next move.
   - Rename account keeps the prompt open until the update
     settles: an error toasts over the entered text/cursor
     instead of reopening with the trimmed label.
   - Worktree path titles truncate from the left to the xlarge
     dialog content width, not right at 61 characters. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par351: " ^ name)

(* --- connect form text value --- *)

let field ?(required = false) ?minimum ?maximum kind =
  Auth_login.form_field ~key:"k" ~required ?minimum ?maximum kind

let value_text = function
  | Some (Json.String s) -> "s:" ^ s
  | Some (Json.Number n) -> "n:" ^ n
  | Some _ -> "other"
  | None -> "none"

let () =
  let v f input = value_text (Connect.form_text_value f input) in
  let valid f input =
    Connect.form_validate_value f (Connect.form_text_value f input)
  in
  (* Rust whitespace trim: NBSP, EM SPACE, IDEOGRAPHIC SPACE *)
  check "unicode trim"
    (v (field "string") "\u{00a0}\u{2003}hello\u{3000}" = "s:hello");
  check "unicode-only optional skips"
    (v (field "string") "\u{00a0}\u{2003}" = "none");
  check "unicode-only required string"
    (valid (field ~required:true "string") "\u{3000}"
     = Some "Answer required");
  (* empty required number/integer is 0 *)
  check "empty required number"
    (v (field ~required:true "number") "  " = "n:0");
  check "empty required number valid"
    (valid (field ~required:true "number") "" = None);
  check "empty required integer valid"
    (valid (field ~required:true "integer") "" = None);
  check "empty required number min"
    (valid (field ~required:true ~minimum:1. "number") ""
     = Some "Must be at least 1");
  check "empty optional number skips" (v (field "number") "" = "none");
  (* canonical numeric spelling *)
  check "plus canonical" (v (field "number") "+1" = "n:1");
  check "leading dot canonical" (v (field "number") ".5" = "n:0.5");
  check "trailing dot canonical" (v (field "number") "5." = "n:5");
  check "leading zero canonical" (v (field "number") "01" = "n:1");
  check "exponent canonical" (v (field "number") "1e2" = "n:100");
  check "dot exponent parses" (v (field "number") "5.e3" = "n:5000");
  check "trimmed number" (v (field "number") "\u{2003}2.5\u{00a0}" = "n:2.5");
  (* Rust f64 grammar rejects OCaml-isms *)
  List.iter
    (fun input ->
      check ("rejects " ^ input)
        (valid (field ~required:true "number") input
         = Some "Expected a number"))
    [ "0x1p3"; "1_0"; "0x10"; "+"; "."; "1e"; "1e+"; "1.2.3"; "abc" ];
  (* inf/nan parse but fail finite validation *)
  List.iter
    (fun input ->
      check ("non-finite " ^ input)
        (valid (field ~required:true "number") input
         = Some "Expected a number"))
    [ "inf"; "-infinity"; "NaN"; "+INF" ];
  check "integer fraction"
    (valid (field ~required:true "integer") "1.5"
     = Some "Expected an integer");
  check "integer exponent whole"
    (valid (field ~required:true "integer") "1e2" = None)

(* --- model dialog footer keybinds + favorite title --- *)

let model provider_id model_id name favorite : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name = provider_id;
    model_id;
    name;
    favorite;
    free = false;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let () =
  let models = [ model "p1" "alpha" "Alpha" false ] in
  let dialog =
    Tui_dialog.model_dialog ~provider_key:(Some "ctrl+p")
      ~favorite_key:(Some "ctrl+g") models
  in
  check "footer uses bound keys"
    (dialog.footer_actions
     = [ ("connect integration", "ctrl+p"); ("favorite", "ctrl+g") ]);
  check "footer secondary with provider" (dialog.footer_secondary = 1);
  let dialog =
    Tui_dialog.model_dialog ~provider_key:None
      ~favorite_key:(Some "ctrl+g") models
  in
  check "unbound provider hidden"
    (dialog.footer_actions = [ ("favorite", "ctrl+g") ]);
  check "footer secondary without provider"
    (dialog.footer_secondary = 0);
  let dialog =
    Tui_dialog.model_dialog ~provider_key:None ~favorite_key:None models
  in
  check "both unbound hidden" (dialog.footer_actions = []);
  (* free-models dialog follows the same labels *)
  let free = { (model "opencode" "ember" "Ember" false) with free = true } in
  let dialog =
    Tui_dialog.model_dialog ~connected:false ~provider_key:None
      ~favorite_key:(Some "ctrl+g") [ free ]
  in
  check "free dialog footer keys"
    (dialog.footer_actions = [ ("favorite", "ctrl+g") ])

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
    ~color_enabled:false session

let () =
  let models =
    [ model "p1" "alpha" "Alpha" false; model "p1" "beta" "Beta" false ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state, _ = Tui_app.dispatch_command state "model.list" in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "par351: no model dialog"
  in
  check "favorite title before toggle"
    (List.mem ("favorite", "ctrl+f") dialog.footer_actions);
  (* focused row is alpha; toggling it flips the title at once *)
  let selected =
    match Tui_dialog.selected_option dialog with
    | Some item -> item.value
    | None -> failwith "par351: no selection"
  in
  let state = Tui_app.model_favorite_toggled state selected true in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "par351: dialog closed on toggle"
  in
  check "favorite title flips on toggle"
    (List.mem ("unfavorite", "ctrl+f") dialog.footer_actions);
  let state = Tui_app.model_favorite_toggled state selected false in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "par351: dialog closed on untoggle"
  in
  check "favorite title flips back"
    (List.mem ("favorite", "ctrl+f") dialog.footer_actions)

(* --- rename account: prompt survives submit + error --- *)

let credential id label =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status = None; identity = None }

let anthropic =
  Connect.integration ~id:"anthropic" ~name:"Anthropic"
    ~methods:
      [
        Auth_login.OAuth_method
          { id = "browser"; label = "Sign in"; form = None };
        Auth_login.Key_method { label = None; form = None };
      ]
    ~connections:[ credential "cred-alice" "alice@example.com" ]
    ()

let enter = `Key (`ASCII 'M', [ `Ctrl ])
let down = `Key (`Arrow `Down, [])
let step state event = fst (Tui_app.step_term_event state event)

let () =
  let state =
    Tui_app.create ~width:80 ~height:40 ~integrations:[ anthropic ] tui
  in
  let state, _ = Tui_app.dispatch_command state "provider.connect" in
  let state = step state enter in
  let state = step state down in
  let state = step state (`Key (`ASCII 'r', [ `Ctrl ])) in
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_rename_account _) -> ()
   | _ -> failwith "par351: rename prompt did not open");
  (* entered text with padding, cursor mid-text *)
  let state =
    Tui_app.set_connect_view state
      (Some
         (Tui_app.Connect_rename_account
            {
              integration_id = "anthropic";
              credential_id = "cred-alice";
              text = " Alice ";
              cursor = 3;
            }))
  in
  let state, action = Tui_app.step_term_event state enter in
  check "rename action label trimmed"
    (action = Tui_app.Connect_account_rename ("cred-alice", "Alice"));
  (match state.Tui_app.connect_view with
   | Some (Tui_app.Connect_rename_account rename) ->
       check "rename prompt stays open on submit"
         (rename.text = " Alice " && rename.cursor = 3)
   | _ -> failwith "par351: rename prompt closed on submit");
  (* executor error: toast over the untouched prompt *)
  let client : Auth_login.client =
    {
      load_integrations = (fun () -> Ok []);
      wellknown_add = (fun _ -> Ok ());
      connect_key =
        (fun ~integration_id:_ ~key:_ ~answer:_ -> Ok ());
      connect_external =
        (fun ~integration_id:_ ~method_id:_ ~answer:_ -> Ok ());
      oauth_connect =
        (fun ~integration_id:_ ~method_id:_ ~answer:_ ~label:_ ->
          Error "unused");
      oauth_status =
        (fun ~integration_id:_ ~attempt_id:_ -> Error "unused");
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
        integrations = (fun () -> [ anthropic ]);
        open_url = (fun _ -> Ok ());
        copy = (fun _ -> true);
        rename_credential = (fun _ _ -> Error "rename failed");
        remove_credential = (fun _ -> Ok ());
        activate_credential = (fun _ -> Ok ());
        on_connected = None;
        now_ms = (fun () -> 0);
      }
  in
  let state = Connect_exec.handle executor state action in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_rename_account rename) ->
      check "rename error keeps text and cursor"
        (rename.text = " Alice " && rename.cursor = 3)
  | _ -> failwith "par351: rename prompt lost on error"

(* --- worktree titles truncate from the left --- *)

let () =
  let long =
    "/home/u/projects/very/long/path/that/keeps/going/and/going/further/worktree-name"
  in
  let roots : Worktree.directory_entry list =
    [ { directory = long; strategy = None } ]
  in
  let dialog =
    Tui_screens.workspaces_dialog ~color_enabled:false ~terminal_width:80
      ~roots ~current_directory:None ~sessions:[] ~project_id:"p"
      ~home:"/home/u" ~to_delete:None ~removing:None ()
  in
  let item =
    match dialog.options with
    | item :: _ -> item
    | [] -> failwith "par351: no worktree rows"
  in
  (* width 80: content width min(78,116)-12 = 66 *)
  check "worktree title width" (item.title_width = Some 66);
  check "worktree truncate left" item.truncate_left;
  let shown = Tui_dialog.shown_title item in
  check "worktree shown keeps tail"
    (String.length shown > 0
    && String.sub shown (String.length shown - 13) 13 = "worktree-name");
  check "worktree shown marks cut"
    (String.length shown >= 3 && String.sub shown 0 3 = "\u{2026}");
  (* wide terminal: xlarge content width 116-12 = 104 *)
  let dialog =
    Tui_screens.workspaces_dialog ~color_enabled:false
      ~terminal_width:200 ~roots ~current_directory:None ~sessions:[]
      ~project_id:"p" ~home:"/home/u" ~to_delete:None ~removing:None ()
  in
  (match dialog.options with
   | item :: _ -> check "worktree title width wide" (item.title_width = Some 104)
   | [] -> failwith "par351: no worktree rows wide");
  (* generic shown_title still cuts right at 61 *)
  let item =
    Tui_dialog.make_item ~value:"v" ~title:(String.make 70 'x') ()
  in
  check "default shown title 61"
    (Tui_dialog.shown_title item = String.make 60 'x' ^ "\u{2026}")

let () = print_endline "par351 ok"
