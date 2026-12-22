(* par315: dialogs/palette/settings/theme/MCP/connect/model-picker
   rescan vs opencode v2.6.6 (packages/cli-rs/crates/tui/src/
   dialogs/{palette,settings,theme_list,mcp,model,free_models,
   variant,rename}.rs, dialogs/integration/{mod,form}.rs,
   features/session_links.rs parse_id; read as text only).

   Gaps fixed:
   - connect accounts: an empty identity/url still counts
     (Option presence, not JS truthiness) for adding, the
     delete-confirm wording, the disconnect toast, rename
     hiding and opening a status url.
   - connect accounts: sorted_credentials ties break on the
     credential id's plain string compare, and the manage list
     opens on the first sorted account (not member order) when
     "Add account" does not show.
   - connect form: unknown field types are skipped, a hidden
     external field contributes no answer, and `when` gates
     external fields too (form.rs Run::next / active).
   - Rust str::trim (U+0085 yes, U+FEFF no) for the palette
     session id, session search, session/account rename and
     the oauth paste prompt, instead of JS whitespace.
   - MCP dialog footer follows the first sorted server when
     the focused/initial name is no longer listed.
   - model/free-models favorite footer title reads the row
     selected on open, not the current model. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par315: " ^ name)

let cred ?identity ?status id label =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status; identity }

let integration id name methods connections =
  Connect.integration ~id ~name ~methods ~connections ()

let key_choice =
  Connect.choices
    [ integration "anthropic" "Anthropic"
        [ Auth_login.Key_method { label = None; form = None } ] [] ]

let () =
  (* --- empty identity / url still count --- *)
  let account : Connect.account =
    {
      member_id = "anthropic";
      credential_id = "cred_1";
      label = "Work";
      identity = Some "";
      status = Some { Auth_models.message = "needs_auth"; url = Some "" };
      active = false;
    }
  in
  check "empty status url opens"
    (Connect.account_select account = Connect.Open_status_url "");
  check "empty identity confirm wording"
    (Connect.confirm_delete_title ~delete_shortcut:"ctrl+d" account
     = "Press ctrl+d again to sign out of ");
  check "empty identity disconnect toast"
    (Connect.disconnected_toast ~integration_name:"Anthropic"
       ~identity:(Some "")
     = "Signed out of  everywhere");
  let members =
    [ integration "anthropic" "Anthropic" []
        [ cred ~identity:"" "cred_1" "Work" ] ]
  in
  check "empty identity hides add account"
    (not (Connect.adding_account members key_choice));

  (* --- sorted accounts: id tie-break is a plain compare, and
     the manage list opens on the first sorted row --- *)
  (* localeCompare would order "a" before "B"; String.compare
     (Rust id.0.cmp) orders "B" before "a" *)
  let members =
    [ integration "anthropic" "Anthropic" []
        [ cred "a" "Same"; cred "B" "Same" ] ]
  in
  check "sorted accounts id plain compare"
    (List.map
       (fun (a : Connect.account) -> a.credential_id)
       (Connect.sorted_accounts members)
     = [ "B"; "a" ]);
  (* no choices: "Add account" hides, member order is Zed then
     Alpha but the sorted first row (Alpha) is selected *)
  let members =
    [ integration "anthropic" "Anthropic" []
        [ cred "cred_z" "Zed"; cred "cred_a" "Alpha" ] ]
  in
  let dialog =
    Connect.accounts_dialog ~new_designs:true members []
  in
  (match Tui_dialog.selected_option dialog with
   | Some item ->
       check "accounts open on first sorted row"
         (item.Tui_dialog.value = "cred_a")
   | None -> check "accounts open on first sorted row" false);
  (* with choices and no identity, "add" is the focus *)
  let dialog =
    Connect.accounts_dialog ~new_designs:true members key_choice
  in
  (match Tui_dialog.selected_option dialog with
   | Some item ->
       check "accounts open on add while adding"
         (item.Tui_dialog.value = "add")
   | None -> check "accounts open on add while adding" false);

  (* --- connect form plan --- *)
  let field ?hidden ?when_ ?default ?url key field_type =
    Auth_login.form_field ?hidden ?when_ ?default ?url ~key field_type
  in
  let plan_keys fields answer =
    Connect.form_plan fields answer
    |> List.map (function
         | `Ask (f : Auth_login.form_field) -> "ask:" ^ f.key
         | `Default (f : Auth_login.form_field) -> "default:" ^ f.key)
  in
  check "unknown field type skipped"
    (plan_keys [ field "x" "mystery"; field "y" "string" ] []
     = [ "ask:y" ]);
  check "hidden external contributes nothing"
    (plan_keys
       [ field ~hidden:true ~url:"https://example.com" "link" "external";
         field "y" "string" ]
       []
     = [ "ask:y" ]);
  check "hidden string takes default"
    (plan_keys
       [ field ~hidden:true ~default:(Json.String "srv") "server" "string" ]
       []
     = [ "default:server" ]);
  check "when gates external fields"
    (plan_keys
       [ field ~when_:[ ("mode", "eq", Json.String "oauth") ]
           ~url:"https://example.com" "link" "external" ]
       []
     = []
     && plan_keys
          [ field ~when_:[ ("mode", "eq", Json.String "oauth") ]
              ~url:"https://example.com" "link" "external" ]
          [ ("mode", Json.String "oauth") ]
        = [ "ask:link" ]);

  (* --- Rust trim --- *)
  let id = "ses_12345678901234567890" in
  check "palette id U+0085 padding trims"
    (Tui_dialog.parse_session_id ("\u{85}" ^ id ^ "\u{85}") = Some id);
  check "palette id U+FEFF padding does not trim"
    (Tui_dialog.parse_session_id ("\u{feff}" ^ id) = None);
  check "palette id U+0085 inside rejected"
    (Tui_dialog.parse_session_id "ses_1234567890\u{85}abcdefghi" = None);
  check "session rename FEFF kept"
    (Tui_dialogs.rename_confirm "\u{3000}\u{feff}" = Some "\u{feff}");
  check "account rename U+0085 trims"
    (Connect.rename_label "\u{85}Work\u{85}" = Some "Work");
  check "paste U+0085 only opens link"
    (Connect.paste_submit "\u{85}" = `Open);
  check "paste U+FEFF only completes"
    (Connect.paste_submit "\u{feff}" = `Complete "\u{feff}");

  (* --- MCP footer with a stale focused name --- *)
  let server name status ?error () : Tui_dialogs.mcp_server =
    { name; status; error; integration_id = None }
  in
  let servers =
    [ server "zeta" "connected" (); server "alpha" "failed" ~error:"x" () ]
  in
  check "mcp footer stale focus follows first sorted"
    (Tui_dialogs.mcp_footer_actions servers (Some "gone")
     = [ ("retry", "space"); ("view error", "enter") ]);
  let dialog = Tui_dialogs.mcp_dialog ~initial:"gone" servers in
  check "mcp dialog stale initial footer"
    (dialog.Tui_dialog.footer_actions
     = [ ("retry", "space"); ("view error", "enter") ]);
  check "mcp footer no selection still connect"
    (Tui_dialogs.mcp_footer_actions servers None
     = [ ("connect", "space") ]);

  (* --- model favorite footer follows the selected row --- *)
  let entry id name ?(favorite = false) ?(free = false) ()
      : Tui_dialog.model_entry =
    {
      provider_id = "openai";
      provider_name = "OpenAI";
      model_id = id;
      name;
      favorite;
      free;
      detail_text = None;
      recent_rank = None;
      favorite_rank = (if favorite then Some 0 else None);
      family = None;
      variants = [];
      facts_text = "";
      deprecated = false;
    }
  in
  let favorite_title dialog =
    List.assoc_opt "ctrl+f"
      (List.map (fun (title, key) -> (key, title))
         dialog.Tui_dialog.footer_actions)
  in
  (* no current model: the Favorites row is selected on open *)
  let dialog =
    Tui_dialog.model_dialog ~connected:true
      [ entry "a" "A" ~favorite:true (); entry "b" "B" () ]
  in
  check "model footer unfavorite for selected favorite"
    (favorite_title dialog = Some "unfavorite");
  (* current model not listed: selection falls to the first row *)
  let dialog =
    Tui_dialog.model_dialog ~connected:true ~current:"openai/gone"
      [ entry "a" "A" ~favorite:true (); entry "b" "B" () ]
  in
  check "model footer follows first row when current absent"
    (favorite_title dialog = Some "unfavorite");
  (* current listed and not favorite, though a favorite exists *)
  let dialog =
    Tui_dialog.model_dialog ~connected:true ~current:"openai/b"
      [ entry "a" "A" ~favorite:true (); entry "b" "B" () ]
  in
  check "model footer favorite for selected plain row"
    (favorite_title dialog = Some "favorite");
  (* free models picker, same rule *)
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      [ entry "a" "A" ~favorite:true ~free:true ();
        entry "b" "B" ~free:true () ]
  in
  check "free models footer unfavorite for selected favorite"
    (favorite_title dialog = Some "unfavorite");
  print_endline "par315 ok"
