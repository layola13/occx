(* par379: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs ui/select.rs, dialogs/model.rs,
   dialogs/integration/{mod,form}.rs, ui/form.rs, read as text
   only; palette rescanned against par375 and earlier).

   Gaps fixed:
   - Connect manage-accounts: the rename footer's hidden_when
     reads the highlighted row (dialogs/integration build_manage
     + ui/select.rs render_footer), which opens on the sorted
     first account -- not the first credential in member order,
     whose identity used to hide rename for a highlighted
     identity-free row (and vice versa).
   - Model picker: search runs over the catalog rows
     (dialogs/model.rs Catalog::search), so a provider literally
     named "Favorites"/"Recent" still searches; only the pinned
     Favorites/Recent copies are excluded. The paid/free
     partition reads the category, so a provider named "Free"
     joins the Free group at the end.
   - Connect form: an empty form list still answers
     (dialogs/integration with_form: Some(fields) even when
     empty), so the connect request carries an empty answer
     object instead of none.
   - Connect form selects are DialogSelects (ui/select.rs
     filter_changed): typing a filter with no match leaves the
     selected index standing, backspace on an empty filter
     changes nothing, and clearing the filter reconciles the
     index against the enabled rows (disabled multiselect
     Continue / external "I finished" do not count).
   - Connect form titles: ui/form.rs label is the title even
     when empty, and dialogs/integration/form.rs ask falls back
     to the method title for an empty label, never to the key. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par379: " ^ name)

let values items = List.map (fun (i : Tui_dialog.item) -> i.value) items

(* --- connect manage-accounts footer follows the highlight --- *)

let credential id label identity =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status = None; identity }

let accounts_dialog connections =
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic"
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = None };
        ]
      ~connections ()
  in
  let members = [ integration ] in
  Connect.accounts_dialog ~new_designs:true members (Connect.choices members)

let has_action dialog title =
  List.exists (fun (name, _) -> name = title) dialog.Tui_dialog.footer_actions

let () =
  (* member-order first has an identity, highlighted apple does not *)
  let dialog =
    accounts_dialog
      [
        credential "cred-z" "zebra" (Some "team@example.com");
        credential "cred-a" "apple" None;
      ]
  in
  check "accounts highlight sorted first"
    (match Tui_dialog.selected_option dialog with
     | Some item -> item.value = "cred-a"
     | None -> false);
  check "accounts rename shown for highlighted row" (has_action dialog "rename");
  check "accounts remove shown" (has_action dialog "remove account");
  (* highlighted apple has an identity, member-order second does not *)
  let dialog =
    accounts_dialog
      [
        credential "cred-z" "zebra" None;
        credential "cred-a" "apple" (Some "team@example.com");
      ]
  in
  check "accounts rename hidden for highlighted identity"
    (not (has_action dialog "rename"));
  check "accounts remove still shown" (has_action dialog "remove account")

(* --- model picker: Favorites/Free provider names --- *)

let model ?(favorite = false) ?favorite_rank ?(free = false) provider_id
    provider_name model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank = None;
    favorite_rank;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let () =
  let dialog =
    Tui_dialog.model_dialog
      [
        model ~favorite:true ~favorite_rank:0 "favprov" "Favorites" "alpha"
          "Alpha";
        model "other" "Other" "beta" "Beta";
      ]
  in
  let dialog = { dialog with Tui_dialog.filter = "alpha" } in
  check "provider named Favorites searches once"
    (values (Tui_dialog.visible_options dialog) = [ "favprov/alpha" ]);
  let dialog =
    Tui_dialog.model_dialog
      [
        model "zebra" "Zebra" "z1" "Zed";
        model "freeprov" "Free" "f1" "Eff";
        model ~free:true "opencode" "OpenCode" "ember" "Ember";
        model "aardvark" "Aardvark" "a1" "Aye";
      ]
  in
  check "provider named Free joins Free group last"
    (values (Tui_dialog.visible_options dialog)
    = [ "aardvark/a1"; "zebra/z1"; "opencode/ember"; "freeprov/f1" ])

(* --- connect form state --- *)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let state = Tui_app.create ~width:80 ~height:40 tui

let form_of ?(selected = 0) ?(filter = "") ?(multi = []) ?(opened = false)
    field : Tui_app.connect_form =
  {
    cf_integration = "anthropic";
    cf_method = "browser";
    cf_title = "Sign in";
    cf_fields = [ field ];
    cf_answers = [];
    cf_done = [];
    cf_selected = selected;
    cf_editing = false;
    cf_text = "";
    cf_cursor = 0;
    cf_error = None;
    cf_opened = opened;
    cf_opening = false;
    cf_multi = multi;
    cf_filter = filter;
    cf_scroll = None;
  }

let step_form form key =
  let state =
    { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }
  in
  let state, _ = Tui_app.step_connect_form state form key in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_form form) -> form
  | _ -> failwith "par379: expected connect form"

let type_text form text =
  let rec go form index =
    if index >= String.length text then form
    else
      go
        (step_form form (Tui_dialog.Char (String.sub text index 1)))
        (index + 1)
  in
  go form 0

(* --- empty form list still answers --- *)

let () =
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic" ~methods:[]
      ~connections:[] ()
  in
  let choice method_ : Connect.choice = { integration; method_ } in
  let _, action =
    Tui_app.open_connect_method state
      (choice
         (Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = Some [] }))
  in
  check "empty oauth form answers empty"
    (action = Tui_app.Connect_form_answer ("anthropic", "browser", []));
  let _, action =
    Tui_app.open_connect_method state
      (choice
         (Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = None }))
  in
  check "no oauth form starts directly"
    (action = Tui_app.Connect_method_selected ("anthropic", "browser"));
  let state, action =
    Tui_app.open_connect_method state
      (choice (Auth_login.Key_method { label = None; form = Some [] }))
  in
  check "empty key form answers empty"
    (action = Tui_app.Connect_form_answer ("anthropic", "key", []));
  check "empty key form opens key prompt"
    (match state.Tui_app.connect_view with
     | Some (Tui_app.Connect_key _) -> true
     | _ -> false)

(* --- form select filter: no match leaves the selection --- *)

let () =
  let field =
    Auth_login.form_field ~required:true ~title:"Sure" ~key:"sure" "boolean"
  in
  let form = type_text (form_of ~selected:1 field) "zzz" in
  check "boolean no-match filter stands"
    (form.cf_filter = "zzz" && form.cf_selected = 1);
  let form =
    form |> fun form ->
    step_form (step_form (step_form form Tui_dialog.Backspace) Tui_dialog.Backspace)
      Tui_dialog.Backspace
  in
  check "boolean clearing filter reconciles"
    (form.cf_filter = "" && form.cf_selected = 1);
  let form = step_form (form_of ~selected:1 field) Tui_dialog.Backspace in
  check "boolean backspace on empty filter stands"
    (form.cf_filter = "" && form.cf_selected = 1);
  (* string default is current, but backspace on an empty filter
     is no change at all, so it does not reselect the default *)
  let field =
    Auth_login.form_field ~required:true ~title:"Deployment"
      ~default:(Json.String "v12")
      ~options:
        (List.init 15 (fun i ->
             (Printf.sprintf "v%02d" i, Printf.sprintf "Value %02d" i)))
      ~key:"deployment" "string"
  in
  let form = step_form (form_of ~selected:3 field) Tui_dialog.Backspace in
  check "string backspace on empty filter stands" (form.cf_selected = 3);
  let form = type_text (form_of ~selected:3 field) "zzz" in
  check "string no-match filter stands" (form.cf_selected = 3);
  (* multiselect: clearing clamps against enabled rows only --
     Continue is disabled while the required selection is empty *)
  let field =
    Auth_login.form_field ~required:true ~title:"Tags"
      ~options:[ ("a", "Alpha"); ("b", "Beta"); ("c", "Gamma") ] ~key:"tags"
      "multiselect"
  in
  let form =
    step_form (form_of ~selected:3 ~filter:"zzz" field) Tui_dialog.Ctrl_c
  in
  check "multiselect clear clamps to enabled rows"
    (form.cf_filter = "" && form.cf_selected = 2);
  (* external: "I finished" is disabled before opening *)
  let field =
    Auth_login.form_field ~title:"Link" ~url:"https://example.com" ~key:"link"
      "external"
  in
  let form =
    step_form (form_of ~selected:1 ~filter:"zzz" field) Tui_dialog.Ctrl_c
  in
  check "external clear clamps to enabled rows"
    (form.cf_filter = "" && form.cf_selected = 0)

(* --- form titles: empty label falls back to the method title --- *)

let () =
  let dialog_title field =
    match Tui_app.connect_form_dialog state (form_of field) field with
    | Some dialog -> dialog.Tui_dialog.title
    | None -> failwith "par379: expected form dialog"
  in
  let field =
    Auth_login.form_field ~title:"" ~options:[ ("a", "Alpha") ]
      ~key:"deployment" "string"
  in
  check "empty field title uses method title" (dialog_title field = "Sign in");
  let field =
    Auth_login.form_field ~options:[ ("a", "Alpha") ] ~key:"deployment"
      "string"
  in
  check "untitled field uses key" (dialog_title field = "deployment");
  let field =
    Auth_login.form_field ~url:"https://example.com" ~key:"link" "external"
  in
  check "untitled external uses url"
    (dialog_title field = "https://example.com");
  let field =
    Auth_login.form_field ~title:"" ~options:[ ("a", "Alpha") ] ~key:"tags"
      "multiselect"
  in
  check "empty multiselect title uses method title"
    (dialog_title field = "Sign in")

let () = print_endline "par379 ok"
