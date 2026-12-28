(* par387: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs ui/select.rs, ui/form.rs,
   dialogs/integration/form.rs, dialogs/model.rs, read as text
   only; palette rescanned against par375/379/383).

   Gaps fixed:
   - Connect subview wheel: ui/select.rs renders the rows in a
     scroll box, so the wheel scrolls the view and the selection
     stands (onMove does not fire). The accounts/methods select
     and the form select moved the selection instead, clearing
     the delete confirm and following the footer.
   - Remembered selection: ui/select.rs State.selection keeps
     the last landed row by value/category. A filter with no
     match leaves it standing, so clearing the filter keeps that
     row under preserveSelection / a focus target; the replica
     derived the preserved row from the (empty) filtered list
     and clamped the index instead.
   - Model picker integration filter: dialogs/model.rs serves()
     matches a provider by its integration_id as well as its id
     (one integration can serve several providers); the replica
     only matched the provider id (plus the opencode-go special
     case), so a gateway provider discovered under another id
     never listed. The discovery-expiry reopen is a fresh dialog
     with the filter re-applied (set_filter), selecting the
     first match; the replica restored the filter text onto the
     fresh selection.
   - String form field options=[]: ui/form.rs distinguishes
     options None (text prompt) from Some [] (a select with only
     Skip, or nothing when required; validation rejects every
     value without custom, and with custom it is the
     string-choice view). The replica collapsed both to an
     empty list and showed a text prompt. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par387: " ^ name)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let state = Tui_app.create ~width:80 ~height:40 tui

let selected_value dialog =
  match Tui_dialog.selected_option dialog with
  | Some item -> item.Tui_dialog.value
  | None -> ""

(* --- remembered selection survives a no-match filter --- *)

let () =
  let item ?category value title =
    Tui_dialog.make_item ?category ~value ~title ()
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Accounts"
      ~title_placeholder:"Search" ~focus_current:false
      ~preserve_selection:true
      [
        item "add" "Add account";
        item "cred-alice" "alice@example.com";
        item "cred-bob" "bob@example.com";
        item "cred-carol" "carol@example.com";
      ]
  in
  let dialog = Tui_dialog.with_filter dialog "bob" in
  check "filter selects bob" (selected_value dialog = "cred-bob");
  let dialog = Tui_dialog.with_filter dialog "bobzzz" in
  check "no-match filter shows nothing"
    (Tui_dialog.visible_options dialog = []);
  let dialog = Tui_dialog.with_filter dialog "" in
  check "clearing keeps the remembered row"
    (selected_value dialog = "cred-bob");
  (* the remembered copy keeps its category *)
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Model ~title:"Models"
      ~title_placeholder:"Search" ~focus_current:false
      ~preserve_selection:true
      [
        item ~category:"Favorites" "m1" "Model One fav";
        item ~category:"Provider" "m1" "Model One provider";
        item ~category:"Provider" "m2" "Model Two";
      ]
  in
  let dialog = Tui_dialog.move dialog 1 in
  check "moved to provider copy" (dialog.Tui_dialog.selected = 1);
  let dialog = Tui_dialog.with_filter dialog "zzz" in
  let dialog = Tui_dialog.with_filter dialog "" in
  check "clearing keeps the remembered category copy"
    (dialog.Tui_dialog.selected = 1)

(* --- connect accounts wheel scrolls the view only --- *)

let credential id label =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status = None; identity = None }

let enter = `Key (`ASCII 'M', [ `Ctrl ])
let down = `Key (`Arrow `Down, [])
let ctrl_d = `Key (`ASCII 'd', [ `Ctrl ])

let step state event = fst (Tui_app.step_term_event state event)

let () =
  let connections =
    List.init 30 (fun i ->
        credential
          (Printf.sprintf "cred-%02d" i)
          (Printf.sprintf "user%02d@example.com" i))
  in
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic"
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = None };
        ]
      ~connections ()
  in
  let state =
    Tui_app.create ~width:80 ~height:24 ~integrations:[ integration ] tui
  in
  let state, _ = Tui_app.dispatch_command state "provider.connect" in
  let state = step state enter in
  let accounts state =
    match state.Tui_app.connect_view with
    | Some (Tui_app.Connect_accounts { dialog; deleting; _ }) ->
        (dialog, deleting)
    | _ -> failwith "par387: expected accounts view"
  in
  let state = step state down in
  let dialog, _ = accounts state in
  let armed = selected_value dialog in
  let state = step state ctrl_d in
  let dialog, deleting = accounts state in
  check "delete armed" (deleting = Some armed);
  check "footer shown" (dialog.Tui_dialog.footer_actions <> []);
  let state =
    step state (`Mouse (`Press (`Scroll `Down), (40, 12), []))
  in
  let dialog, deleting = accounts state in
  check "wheel keeps selection" (selected_value dialog = armed);
  check "wheel keeps delete confirm" (deleting = Some armed);
  check "wheel keeps footer" (dialog.Tui_dialog.footer_actions <> []);
  check "wheel scrolled the view" (dialog.Tui_dialog.scroll_offset > 0)

(* --- connect form scaffolding --- *)

let form_of ?(selected = 0) ?(editing = false) ?(text = "") fields :
    Tui_app.connect_form =
  {
    cf_integration = "anthropic";
    cf_method = "browser";
    cf_title = "Sign in";
    cf_fields = fields;
    cf_answers = [];
    cf_done = [];
    cf_selected = selected;
    cf_editing = editing;
    cf_text = text;
    cf_cursor = String.length text;
    cf_error = None;
    cf_opened = false;
    cf_opening = false;
    cf_multi = [];
    cf_filter = "";
    cf_scroll = None;
  }

let step_form form key =
  let state =
    { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }
  in
  Tui_app.step_connect_form state form key

let form_after form key =
  let state, _ = step_form form key in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_form form) -> form
  | _ -> failwith "par387: expected connect form"

(* --- connect form select wheel scrolls the view only --- *)

let () =
  let field =
    Auth_login.form_field ~required:true ~title:"Deployment"
      ~options:
        (List.init 30 (fun i ->
             (Printf.sprintf "v%02d" i, Printf.sprintf "Value %02d" i)))
      ~key:"deployment" "string"
  in
  let form = form_of [ field ] in
  let state =
    Tui_app.create ~width:80 ~height:24 tui
    |> fun state ->
    { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }
  in
  let state =
    step state (`Mouse (`Press (`Scroll `Down), (40, 12), []))
  in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_form form) ->
      check "form wheel keeps selection" (form.cf_selected = 0);
      check "form wheel scrolled the view"
        (match form.cf_scroll with
         | Some (_, _, _, _, offset) -> offset > 0
         | None -> false);
      (* keyboard movement drops the wheel scroll *)
      let form = form_after form Tui_dialog.Down in
      check "form down moves" (form.cf_selected = 1)
  | _ -> failwith "par387: expected connect form"

(* --- model picker: provider integration_id serves --- *)

let model provider_id provider_name model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite = false;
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
  let models =
    [
      model "litellm-gw" "LiteLLM" "g1" "Gateway One";
      model "other" "Other" "o1" "Other One";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state =
    Tui_app.set_provider_integrations state [ ("litellm-gw", "litellm") ]
  in
  let state = { state with Tui_app.model_integration = Some "litellm" } in
  let state = Tui_app.open_dialog state Tui_app.Models in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "gateway provider lists under its integration"
        (List.map
           (fun (item : Tui_dialog.item) -> item.value)
           (Tui_dialog.visible_options dialog)
        = [ "litellm-gw/g1" ])
  | _ -> failwith "par387: expected models dialog"

(* --- discovery expiry: fresh dialog, filter re-applied --- *)

let () =
  let models =
    [
      model "aaa" "Aaa" "alpha" "Alpha";
      model "zzz" "Zzz" "zeta" "Zeta";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state =
    {
      state with
      Tui_app.model_integration = Some "litellm";
      model_discover_until = Some 1000.0;
    }
  in
  let state = Tui_app.open_dialog state Tui_app.Models in
  let state =
    match state.Tui_app.dialog with
    | Some (Tui_app.Models, dialog) ->
        {
          state with
          Tui_app.dialog =
            Some (Tui_app.Models, { dialog with Tui_dialog.filter = "zeta" });
        }
    | _ -> failwith "par387: expected models dialog"
  in
  let state = Tui_app.tick ~now:2000.0 state in
  check "discovery expiry clears integration"
    (state.Tui_app.model_integration = None);
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "discovery expiry keeps filter" (dialog.Tui_dialog.filter = "zeta");
      check "discovery expiry selects first match"
        (selected_value dialog = "zzz/zeta")
  | _ -> failwith "par387: expected models dialog"

(* --- string field options=[] presence --- *)

let () =
  (* optional, no custom: a select with only Skip *)
  let field =
    Auth_login.form_field ~title:"Deployment" ~has_options:true ~options:[]
      ~key:"deployment" "string"
  in
  (match Tui_app.connect_form_dialog state (form_of [ field ]) field with
   | Some dialog ->
       check "options=[] optional is Skip-only select"
         (List.map
            (fun (item : Tui_dialog.item) -> item.title)
            (Tui_dialog.visible_options dialog)
         = [ Connect.skip_title ])
   | None -> failwith "par387: expected form dialog");
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic"
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = None };
        ]
      ~connections:[] ()
  in
  let state =
    Tui_app.create ~width:80 ~height:40 ~integrations:[ integration ] tui
  in
  let form = form_of [ field ] in
  let state =
    { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }
  in
  let _, action = Tui_app.step_connect_form state form Tui_dialog.Enter in
  check "options=[] optional enter skips"
    (action = Tui_app.Connect_form_answer ("anthropic", "browser", []));
  (* required, no custom: nothing selectable, validation rejects *)
  let field =
    Auth_login.form_field ~required:true ~title:"Deployment"
      ~has_options:true ~options:[] ~key:"deployment" "string"
  in
  (match Tui_app.connect_form_dialog state (form_of [ field ]) field with
   | Some dialog ->
       check "options=[] required has no rows"
         (Tui_dialog.visible_options dialog = [])
   | None -> failwith "par387: expected form dialog");
  let form = form_after (form_of [ field ]) Tui_dialog.Enter in
  check "options=[] required enter stays" (form.cf_selected = 0);
  check "options=[] validation rejects any value"
    (Connect.form_validate_value field (Some (Json.String "anything"))
    = Some "Select an available option");
  (* custom: the string-choice view, typed answer validates *)
  let field =
    Auth_login.form_field ~title:"Deployment" ~has_options:true ~options:[]
      ~custom:true ~default:(Json.String "mine") ~key:"deployment" "string"
  in
  check "options=[] custom has no select dialog"
    (Tui_app.connect_form_dialog state (form_of [ field ]) field = None);
  check "options=[] custom initial is the default"
    (Connect.form_custom_initial field = "mine");
  check "options=[] custom validation accepts typed value"
    (Connect.form_validate_value field (Some (Json.String "anything")) = None);
  (* no options at all, custom set: still a text prompt *)
  let field =
    Auth_login.form_field ~title:"Deployment" ~custom:true
      ~key:"deployment" "string"
  in
  check "no options custom is a text prompt"
    (Tui_app.connect_form_dialog state (form_of [ field ]) field = None);
  let form = form_after (form_of [ field ]) (Tui_dialog.Char "x") in
  check "no options custom types text" (form.cf_text = "x")

let () = print_endline "par387 ok"
