(* par535: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,select,
   fuzzy}.rs, features/session_links.rs parse_id;
   tui util/{model,connected-provider}.ts).

   No provable semantic difference found in this pass: the
   palette Suggested/settings/session lookup, model catalog
   and free-model search, connect list/manage/method/form
   decisions were rechecked against the Rust dialogs (the
   replica's reference where TS and Rust differ) and matched.
   Zero library changes; the probes below pin edge semantics
   verified during the rescan that earlier lines
   (par515/519/523/527/531) did not pin. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par535: " ^ name)

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

let feff = "\xef\xbb\xbf"
let nel = "\xc2\x85"
let nbsp = "\xc2\xa0"

(* --- whitespace sets differ per dialog: model/free trim the
   query with Rust whitespace (NEL/NBSP go, FEFF stays and then
   the fuzzy search's JS trim empties it, matching nothing),
   while the palette filter is not Rust-trimmed at all, so a
   NEL-only filter searches for the NEL character itself and a
   NBSP/FEFF-only filter fuzzy-matches nothing --- *)

let entry ?(free = false) provider_id provider_name model_id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite = false;
    free;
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
      entry ~free:true "opencode" "OpenCode" "ember" "Ember Free";
      entry ~free:true "opencode" "OpenCode" "iceman" "Iceman Free";
      entry "anthropic" "Anthropic" "claude" "Claude Paid";
    ]
  in
  let connected =
    Tui_dialog.model_dialog ~connected:true ~color_enabled:false models
  in
  check "model feff-only search matches nothing"
    (values (Tui_dialog.with_filter connected feff) = []);
  check "model nel-only query lists the sections"
    (values (Tui_dialog.with_filter connected nel)
    = [ "anthropic/claude"; "opencode/ember"; "opencode/iceman" ]);
  check "model nbsp-only query lists the sections"
    (values (Tui_dialog.with_filter connected nbsp)
    = [ "anthropic/claude"; "opencode/ember"; "opencode/iceman" ]);
  let free_dialog =
    Tui_dialog.model_dialog ~connected:false ~color_enabled:false models
  in
  check "free feff-only search matches nothing"
    (values (Tui_dialog.with_filter free_dialog feff) = []);
  check "free nel-only query lists the free models"
    (values (Tui_dialog.with_filter free_dialog nel)
    = [ "opencode/ember"; "opencode/iceman" ]);
  let palette filter = Tui_dialog.command_palette ~filter () in
  check "palette feff-only filter matches nothing"
    (values (palette feff) = []);
  check "palette nbsp-only filter matches nothing"
    (values (palette nbsp) = []);
  check "palette nel-only filter searches for nel"
    (values (palette nel) = [])

(* --- dialogs/palette.rs session_id / session_links parse_id:
   the @session: form needs the exact 30-char id, a raw ses_
   id only needs length over 20 with no Rust whitespace, and
   the trim is Rust whitespace (NEL goes, FEFF stays) --- *)

let () =
  let raw = "ses_12345678901234567" in
  check "palette raw id over 20"
    (Tui_dialog.parse_session_id raw = Some raw);
  check "palette at-session short id rejected"
    (Tui_dialog.parse_session_id ("@session:" ^ raw) = None);
  check "palette raw id with a dash still parses"
    (Tui_dialog.parse_session_id "ses_12345678901234567890-"
    = Some "ses_12345678901234567890-");
  check "palette nel around a raw id trims"
    (Tui_dialog.parse_session_id (nel ^ raw ^ nel) = Some raw);
  check "palette feff before a raw id does not trim"
    (Tui_dialog.parse_session_id (feff ^ raw) = None)

(* --- dialogs/integration/mod.rs list_options: the sign-in
   status reads each member's FIRST connection (or its
   experimental status), never a later connection; the
   summary, gutter and disabled read every connection --- *)

let status : Auth_models.status = { message = "expired"; url = None }

let credential ?status id label : Auth_models.connection =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status; identity = None }

let key_method =
  Auth_login.Key_method { label = None; form = None }

let integration ~id ~name ?(methods = [ key_method ])
    ?(connections = []) ?experimental_status () =
  Connect.integration ~id ~name ~methods ~connections
    ?experimental_status ()

let () =
  let second_signed_out =
    integration ~id:"acme" ~name:"Acme"
      ~connections:
        [ credential "old" "Old Org"; credential ~status "new" "New Org" ]
      ()
  in
  let row = Connect.row_of [ second_signed_out ] second_signed_out in
  check "connect second connection status does not warn"
    (row.footer = Some "2 connections" && not row.footer_warning
    && row.gutter_check && not row.disabled && row.action = `Manage);
  let first_signed_out =
    integration ~id:"acme" ~name:"Acme"
      ~connections:
        [ credential ~status "old" "Old Org"; credential "new" "New Org" ]
      ()
  in
  let row = Connect.row_of [ first_signed_out ] first_signed_out in
  check "connect first connection status warns"
    (row.footer = Some Connect.sign_in_required && row.footer_warning
    && not row.gutter_check);
  (* a listed-under member's experimental status warns on the
     row that lists it, and its id/name join the search text *)
  let anthropic = integration ~id:"anthropic" ~name:"Anthropic" () in
  let claude =
    integration ~id:"claude-agent" ~name:"Claude Agent"
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "claude"; label = "Claude"; form = None };
        ]
      ~experimental_status:status ()
  in
  let rows = Connect.rows [ anthropic; claude ] in
  check "connect listed-under member hides under its row"
    (List.map (fun (row : Connect.row) -> row.value) rows
    = [ "anthropic" ]);
  let row = List.hd rows in
  check "connect member experimental status warns"
    (row.footer = Some Connect.sign_in_required && row.footer_warning
    && not row.gutter_check && row.action = `Select_method
    && row.search_text = "anthropic claude-agent Claude Agent");
  check "connect listed-under alone shows"
    (List.map
       (fun (row : Connect.row) -> row.value)
       (Connect.rows [ claude ])
    = [ "claude-agent" ]);
  (* opencode-go lists only with a saved credential: an env
     connection alone does not list it *)
  let go_env =
    integration ~id:"opencode-go" ~name:"OpenCode Go"
      ~connections:
        [ Auth_models.Env_connection { name = "GO_KEY"; status = None } ]
      ()
  in
  let openai = integration ~id:"openai" ~name:"OpenAI" () in
  check "connect go with env only stays hidden"
    (List.map
       (fun (row : Connect.row) -> row.value)
       (Connect.rows [ go_env; openai ])
    = [ "openai" ]);
  let go_key =
    integration ~id:"opencode-go" ~name:"OpenCode Go"
      ~connections:[ credential "go" "Go Org" ] ()
  in
  check "connect go with a credential lists first"
    (List.map
       (fun (row : Connect.row) -> row.value)
       (Connect.rows [ openai; go_key ])
    = [ "opencode-go"; "openai" ]);
  (* a single env connection summarizes as $NAME; with no
     pickable method and no credential the row is disabled
     and reads Environment only, yet the gutter still checks *)
  let env_only =
    integration ~id:"acme" ~name:"Acme"
      ~methods:[ Auth_login.Env_method { names = [ "ACME_KEY" ] } ]
      ~connections:
        [ Auth_models.Env_connection { name = "ACME_KEY"; status = None } ]
      ()
  in
  let row = Connect.row_of [ env_only ] env_only in
  check "connect env-only row"
    (row.footer = Some "$ACME_KEY"
    && row.description = Some Connect.environment_only && row.disabled
    && row.gutter_check);
  (* a single credential with an empty label summarizes to
     the empty string, so no footer shows at all *)
  let empty_label =
    integration ~id:"acme" ~name:"Acme"
      ~connections:[ credential "only" "" ] ()
  in
  let row = Connect.row_of [ empty_label ] empty_label in
  check "connect empty label summary hides the footer"
    (row.footer = None && row.gutter_check && row.action = `Manage)

(* --- dialogs/model.rs build: an empty integration name
   falls back to the plain title, and the provider footer
   action reads by the connected state --- *)

let () =
  let models = [ entry "acme" "Acme" "m1" "Model One" ] in
  let empty_name =
    Tui_dialog.model_dialog ~connected:true ~color_enabled:false
      ~integration_id:"acme" ~integration_name:"" models
  in
  check "model empty integration name titles plainly"
    (empty_name.title = "Select model"
    && List.hd empty_name.footer_actions
       = ("connect integration", "ctrl+a"));
  let named =
    Tui_dialog.model_dialog ~connected:false ~color_enabled:false
      ~integration_id:"acme" ~integration_name:"Acme" models
  in
  check "model named integration titles and views all"
    (named.title = "Acme"
    && List.hd named.footer_actions
       = ("view all integrations", "ctrl+a"))

(* --- util/model.ts switchLabel: an empty variant and an
   empty display name are present values, not absent ones --- *)

let () =
  let model variant : Tui_util.model_ref =
    { provider_id = "p"; model_id = "m"; variant }
  in
  check "switchLabel same model empty variant"
    (Tui_util.switch_label
       ~previous:(model (Some "low"))
       (model (Some ""))
    = "Switched variant to ");
  let models = [ ("p", "m", "") ] in
  check "switchLabel empty display name with variant"
    (Tui_util.switch_label ~models (model (Some "high"))
    = "Switched model to  (high)");
  check "switchLabel empty display name plain"
    (Tui_util.switch_label ~models (model None) = "Switched model to ")

(* --- dialogs/integration/form.rs text answers: the Rust
   f64 grammar accepts 5.e3 and signed inf/nan spellings,
   and rejects a bare fraction point before the exponent --- *)

let () =
  let field =
    Auth_login.form_field ~required:true ~key:"k" "number"
  in
  check "form number trailing dot exponent parses"
    (Connect.form_text_value field "5.e3" = Some (Json.Number "5000"));
  check "form number bare dot exponent does not parse"
    (Connect.form_text_value field ".e3" = Some (Json.String ".e3"));
  check "form number signed nan parses and fails validation"
    (Connect.form_text_value field "-nan" = Some (Json.Number "nan")
    && Connect.form_validate_value field
         (Connect.form_text_value field "-nan")
       = Some "Expected a number");
  check "form number signed infinity parses"
    (Connect.form_text_value field "+infinity"
    = Some (Json.Number "inf"))

let () = print_endline "par535 ok"
