(* par355: dialogs/palette/connect/model picker rescan vs
   opencode v2.6.6 (cli-rs dialogs/model.rs, free_models.rs,
   integration/mod.rs, ui/select.rs, read as text only).

   Gaps fixed:
   - The favorite marker is footer_fg = text.formfield.selected
     (dialogs/model.rs marked, free_models.rs), kept on the
     highlighted row (ui/select.rs option_row); the replica drew
     it muted / secondary-focused like a plain footer. The
     automations right-cell tone is footer_fg too.
   - A description span's own color stays on the highlighted
     row (ui/select.rs option_row); the replica dropped it to
     the secondary color there.
   - The connect list's connected check gutter ignores the row
     color and is always feedback success
     (dialogs/integration/mod.rs list_options); the replica
     drew it formfield.selected / the row color.
   - A deprecated favorite/recent has no catalog row, so
     dialogs/model.rs pinned() adds no facts detail to it; the
     replica showed its facts line.
   - Favorites/Recent rows carry no search description/footer
     (dialogs/model.rs section()), so a whitespace query's
     flattened rows fall back to the provider description and
     the "Favorites"/"Recent" category footer; the replica
     showed the marker / nothing there. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par355: " ^ name)

let contains text needle =
  let n = String.length needle and len = String.length text in
  let rec go i = i + n <= len && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let fg_seq (c : Tui_theme.color) =
  Printf.sprintf "38;2;%d;%d;%d" c.r c.g c.b

let model ?(favorite = false) ?recent_rank ?favorite_rank ?(free = false)
    ?(deprecated = false) ?(facts = "") provider_id model_id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name = provider_id;
    model_id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family = None;
    variants = [];
    facts_text = facts;
    deprecated;
  }

let marker = Tui_theme.default.text_formfield.selected

(* --- favorite marker footer_fg, connected + free dialogs --- *)

let () =
  let dialog =
    Tui_dialog.model_dialog
      [
        model ~favorite:true ~favorite_rank:0 "p1" "alpha" "Alpha";
        model "p1" "beta" "Beta";
      ]
  in
  let favorites =
    List.filter
      (fun (item : Tui_dialog.item) -> item.footer = Some "*")
      dialog.options
  in
  check "favorite rows exist" (List.length favorites = 2);
  List.iter
    (fun (item : Tui_dialog.item) ->
      check "favorite marker footer_fg" (item.footer_fg = Some marker))
    favorites;
  List.iter
    (fun (item : Tui_dialog.item) ->
      if item.footer = None then
        check "plain row no footer_fg" (item.footer_fg = None))
    dialog.options;
  (* highlighted favorite row keeps the marker color *)
  let dialog = { dialog with selected = 0 } in
  let rendered =
    Tui_dialog.render ~color:true ~width:100 ~height:40 dialog
  in
  check "active marker color rendered"
    (contains rendered (fg_seq marker));
  let free_dialog =
    Tui_dialog.model_dialog ~connected:false
      [ model ~favorite:true ~free:true "opencode" "ember" "Ember" ]
  in
  (match free_dialog.options with
   | [ item ] ->
       check "free favorite footer_fg" (item.footer_fg = Some marker)
   | _ -> check "free options" false)

(* --- deprecated favorite/recent: no facts detail --- *)

let () =
  let dialog =
    Tui_dialog.model_dialog
      [
        model ~favorite:true ~favorite_rank:0 ~deprecated:true
          ~facts:"128K context" "p1" "old" "Old";
        model ~recent_rank:0 ~deprecated:true ~facts:"64K context" "p1"
          "older" "Older";
        model ~facts:"200K context" "p1" "new" "New";
      ]
  in
  let by_category category =
    List.find_opt
      (fun (item : Tui_dialog.item) -> item.category = Some category)
      dialog.options
  in
  (match by_category "Favorites" with
   | Some item -> check "deprecated favorite no detail" (item.detail = None)
   | None -> check "favorites row" false);
  (match by_category "Recent" with
   | Some item -> check "deprecated recent no detail" (item.detail = None)
   | None -> check "recent row" false);
  (match by_category "p1" with
   | Some item ->
       check "catalog row keeps facts" (item.detail = Some "200K context")
   | None -> check "catalog row" false)

(* --- whitespace query: pinned rows fall back to category footer --- *)

let () =
  let dialog =
    Tui_dialog.model_dialog
      [
        model ~favorite:true ~favorite_rank:0 "p1" "alpha" "Alpha";
        model ~recent_rank:0 "p1" "beta" "Beta";
        model "p1" "gamma" "Gamma";
      ]
  in
  let dialog = { dialog with filter = " " } in
  let visible = Tui_dialog.visible_options dialog in
  let footers =
    List.map
      (fun (item : Tui_dialog.item) ->
        (item.title, item.category, Tui_dialog.option_footer dialog item))
      visible
  in
  check "whitespace favorites footer"
    (List.mem ("Alpha", Some "Favorites", Some "Favorites") footers);
  check "whitespace recent footer"
    (List.mem ("Beta", Some "Recent", Some "Recent") footers);
  check "whitespace catalog favorite marker"
    (List.mem ("Alpha", Some "p1", Some "*") footers);
  check "whitespace catalog plain no footer"
    (List.mem ("Gamma", Some "p1", None) footers);
  (* descriptions name the provider on pinned and catalog rows *)
  List.iter
    (fun (item : Tui_dialog.item) ->
      check "whitespace description provider"
        (Tui_dialog.option_description dialog item = Some "p1"))
    visible

(* --- description span color stays on the highlighted row --- *)

let () =
  let span_color = Tui_theme.rgb 1 2 3 in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search"
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha"
          ~description:"span"
          ~description_spans:[ ("span", Some span_color) ] ();
      ]
  in
  let rendered =
    Tui_dialog.render ~color:true ~width:80 ~height:30 dialog
  in
  check "active span keeps color" (contains rendered (fg_seq span_color))

(* --- connect check gutter is always feedback success --- *)

let () =
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic" ~methods:[]
      ~connections:
        [
          Auth_models.Credential_connection
            {
              id = "c1";
              label = "me";
              method_name = "oauth";
              status = None;
              identity = None;
            };
        ]
      ()
  in
  let dialog = Connect.dialog [ integration ] in
  (match dialog.options with
   | [ item ] -> check "check gutter" (item.gutter = Some "\u{2713}")
   | _ -> check "connect options" false);
  let success = Tui_theme.default.text_feedback_success.base in
  let rendered =
    Tui_dialog.render ~color:true ~width:80 ~height:30 dialog
  in
  check "check gutter success color" (contains rendered (fg_seq success));
  check "check glyph rendered" (contains rendered "\u{2713}")
