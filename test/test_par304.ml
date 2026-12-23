(* par304: dialogs/command-palette/settings/theme/status/MCP/
   connect-auth rescan vs opencode v2.6.6
   (component/{command-palette,dialog-config,dialog-theme-list,
   dialog-status,dialog-mcp,dialog-integration,dialog-open,
   dialog-error-details}.tsx, dialogs/{palette,settings,
   theme_list,status,mcp,integration}.rs, util/{session-mention,
   error-details,locale}.ts, core plugin/provider/opencode.ts
   normalizeServer + device verification URL).

   Gaps fixed:
   - settings numeric change (dialogs/settings.rs): a non-number
     or NaN stored value steps to the range minimum (Rust
     f64::max/min drop NaN) instead of doing nothing / NaN.
   - MCP footer (dialogs/mcp.rs): no focused row reads
     "connect" with no view-error hint; opening the dialog
     focuses the first sorted server for the footer.
   - JS trim (U+3000/U+FEFF/...): palette session-id filter and
     search text, session rename, account rename, OAuth paste,
     open-dialog parseSessionID/filter.
   - connect accounts: empty identity/status url are falsy
     (adding offered, rename shown, reconnect not open-url,
     plain confirm/disconnect wording).
   - error details: empty context/diagnosticRef/source omitted.
   - LinkRows: display-width one-row check, second row is
     Locale.truncateWidth with ellipsis.
   - normalizeServer WHATWG: scheme/host lowercase, userinfo,
     query and fragment dropped, default port dropped,
     backslashes, dot segments, path percent-encoding.
   - device verification URL: base is server + "/", so relative
     references resolve under the server path; href normalized
     with query/fragment kept. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par304: " ^ name)

let server name status ?error ?integration_id () : Tui_dialogs.mcp_server =
  { name; status; error; integration_id }

let setting id =
  List.find
    (fun (s : Tui_dialogs.setting) -> Tui_dialogs.setting_id s = id)
    Tui_dialogs.settings

let () =
  (* --- settings numeric change --- *)
  let scroll = setting "scroll.speed" in
  check "scroll speed non-number stored steps to min"
    (Tui_dialogs.setting_change
       (Some (Tui_dialogs.SString "fast")) scroll 1
     = Some (Tui_dialogs.SNumber 0.25));
  check "scroll speed bool stored steps to min"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SBool true)) scroll (-1)
     = Some (Tui_dialogs.SNumber 0.25));
  check "scroll speed NaN stored steps to min"
    (Tui_dialogs.setting_change
       (Some (Tui_dialogs.SNumber Float.nan)) scroll 1
     = Some (Tui_dialogs.SNumber 0.25));
  check "volume NaN stored steps to min"
    (Tui_dialogs.setting_change
       (Some (Tui_dialogs.SNumber Float.nan)) (setting "attention.volume") 1
     = Some (Tui_dialogs.SNumber 0.0));
  check "leader timeout string stored steps to min"
    (Tui_dialogs.setting_change
       (Some (Tui_dialogs.SString "2000")) (setting "leader.timeout") 1
     = Some (Tui_dialogs.SNumber 250.0));
  check "scroll speed at max is a no-op"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SNumber 10.0)) scroll 1
     = None);
  check "scroll speed infinity clamps to max"
    (Tui_dialogs.setting_change
       (Some (Tui_dialogs.SNumber Float.infinity)) scroll (-1)
     = Some (Tui_dialogs.SNumber 10.0));

  (* --- MCP footer focus --- *)
  let failed = server "f" "failed" ~error:"boom" () in
  check "mcp no focus: connect only"
    (Tui_dialogs.mcp_footer_actions [ failed ] None
     = [ ("connect", "space") ]);
  check "mcp no servers: connect only"
    (Tui_dialogs.mcp_footer_actions [] None = [ ("connect", "space") ]);
  let dialog =
    Tui_dialogs.mcp_dialog
      [ server "zeta" "connected" (); server "alpha" "failed" ~error:"x" () ]
  in
  check "mcp open footer follows first sorted server"
    (dialog.Tui_dialog.footer_actions
     = [ ("retry", "space"); ("view error", "enter") ]);
  let dialog = Tui_dialogs.mcp_dialog [] in
  check "mcp empty dialog footer"
    (dialog.Tui_dialog.footer_actions = [ ("connect", "space") ]);

  (* --- Rust trim: palette / rename / paste / open (par315:
     dialogs/*.rs str::trim, not JS whitespace) --- *)
  let id = "ses_12345678901234567890" in
  let session =
    Tui_dialog.make_session_entry ~directory:"/tmp/proj" ~id ~title:"Fix it" ()
  in
  let dialog =
    Tui_dialog.command_palette ~sessions:[ session ]
      ~filter:("\u{3000}" ^ id ^ "\u{a0}") ()
  in
  (match Tui_dialog.visible_options dialog with
   | item :: _ ->
       check "palette session row with Rust-space padding"
         (item.Tui_dialog.value = "session:" ^ id
         && item.Tui_dialog.search_text = id)
   | [] -> check "palette session row with Rust-space padding" false);
  (* U+FEFF is JS whitespace but not Rust whitespace: it stays
     part of the filter, so no session row matches *)
  let dialog =
    Tui_dialog.command_palette ~sessions:[ session ]
      ~filter:(id ^ "\u{feff}") ()
  in
  check "palette FEFF suffix is not trimmed"
    (not
       (List.exists
          (fun (item : Tui_dialog.item) ->
            item.Tui_dialog.value = "session:" ^ id)
          (Tui_dialog.visible_options dialog)));
  check "rename confirm Rust trim"
    (Tui_dialogs.rename_confirm "\u{3000}New name\u{a0}" = Some "New name");
  check "rename confirm FEFF is not Rust space"
    (Tui_dialogs.rename_confirm "\u{3000}\u{feff}" = Some "\u{feff}");
  check "account rename Rust trim"
    (Connect.rename_label "\u{202f}Work\u{3000}" = Some "Work");
  check "paste Rust-space only opens link"
    (Connect.paste_submit "\u{3000}" = `Open);
  check "open parse Rust-space padded id"
    (Tui_screens.open_parse_session_id ("\u{3000}" ^ id ^ "\u{a0}")
     = Some id);
  check "open parse Rust space inside id rejected"
    (Tui_screens.open_parse_session_id
       "ses_1234567890\u{3000}abcdefghi"
     = None);

  (* --- connect accounts: empty identity / url still count
     (par315: dialogs/integration reads Option presence, not
     JS truthiness) --- *)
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
  check "empty status url still opens"
    (Connect.account_select account = Connect.Open_status_url "");
  check "empty identity rename hidden"
    (Connect.rename_hidden ~selected:"cred_1" ~identity:(Some ""));
  check "empty identity confirm wording"
    (Connect.confirm_delete_title ~delete_shortcut:"ctrl+d" account
     = "Press ctrl+d again to sign out of ");
  check "empty identity disconnect wording"
    (Connect.disconnected_toast ~integration_name:"Anthropic"
       ~identity:(Some "")
     = "Signed out of  everywhere");
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic" ~methods:[]
      ~connections:
        [
          Auth_models.Credential_connection
            {
              id = "cred_1";
              label = "Work";
              method_name = "oauth";
              status = None;
              identity = Some "";
            };
        ]
      ()
  in
  let choices =
    Connect.choices
      [
        Connect.integration ~id:"anthropic" ~name:"Anthropic"
          ~methods:
            [ Auth_login.Key_method { label = None; form = None } ]
          ~connections:[] ();
      ]
  in
  check "empty identity hides add account"
    (not (Connect.adding_account [ integration ] choices));

  (* --- error details: empty fields stand (par523: the Rust
     dialogs/error_details.rs Option reading supersedes the
     TS falsy omission pinned here originally) --- *)
  let details : Tui_screens.error_details =
    {
      error_title = "MCP server: x";
      source = Some "";
      error = "boom";
      context = Some "";
      diagnostic_ref = Some "";
    }
  in
  check "error details text keeps empty context/ref"
    (Tui_screens.error_details_text details
     = "MCP server: x\n\nError: boom\nReference: ");
  check "error details prompt keeps empty ref"
    (String.split_on_char '\n' (Tui_screens.error_details_prompt details)
     |> List.exists (fun line ->
            String.length line >= 4 && String.sub line 0 4 = "Find"));

  (* --- LinkRows --- *)
  let url = "https://example.com/" ^ String.make 80 'a' in
  (match Connect.link_rows ~terminal_width:80 url with
   | [ _; second ] ->
       check "link second row ellipsis"
         (String.ends_with ~suffix:"\u{2026}" second
         && Tui.text_width second <= 54)
   | _ -> check "link second row ellipsis" false);
  check "link short url one row"
    (Connect.link_rows ~terminal_width:80 "https://example.com/x"
     = [ "https://example.com/x" ]);
  (* dialogs/integration link_text counts characters, not
     display width: 50 chars fit the 54-char row even though
     the 30 CJK chars display 60 cells (par319) *)
  let wide = "https://example.com/" ^ String.concat "" (List.init 30 (fun _ -> "\u{4e2d}")) in
  check "link wide url one row by chars"
    (Connect.link_rows ~terminal_width:80 wide = [ wide ]);

  (* --- normalizeServer WHATWG --- *)
  let norm input =
    match Connect.normalize_server input with
    | Ok value -> value
    | Error message -> "ERROR: " ^ message
  in
  check "normalize case/default port/query/fragment"
    (norm "HTTPS://Example.COM:443/console/?x=1#frag"
     = "https://example.com/console");
  check "normalize userinfo dropped, port kept"
    (norm "http://user:pass@example.com:8080/a/b/"
     = "http://example.com:8080/a/b");
  check "normalize default http port"
    (norm "http://example.com:80" = "http://example.com");
  check "normalize backslashes and dot segments"
    (norm "https:\\\\example.com\\a\\..\\b\\.\\c"
     = "https://example.com/b/c");
  check "normalize path percent-encoding"
    (norm "https://example.com/a b/\u{4e2d}"
     = "https://example.com/a%20b/%E4%B8%AD");
  check "normalize no slashes"
    (norm "https:example.com/console" = "https://example.com/console");
  check "normalize ftp expected HTTP(S)"
    (norm "ftp://example.com"
     = "ERROR: Invalid OpenCode server URL: expected HTTP(S)");
  check "normalize garbage invalid"
    (norm "not a url" = "ERROR: Invalid OpenCode server URL: Invalid URL");
  check "normalize bad port invalid"
    (norm "https://example.com:99999"
     = "ERROR: Invalid OpenCode server URL: Invalid URL");
  check "normalize extra slashes: host is console"
    (norm "https:///console" = "https://console");
  check "normalize empty host invalid"
    (norm "https://"
     = "ERROR: Invalid OpenCode server URL: Invalid URL");

  (* --- device verification URL --- *)
  let verify server reference =
    match Connect.console_verification_url ~server reference with
    | Ok value -> value
    | Error message -> "ERROR: " ^ message
  in
  check "verify relative under server path"
    (verify "https://opencode.ai/console" "device?user_code=X"
     = "https://opencode.ai/console/device?user_code=X");
  check "verify absolute path replaces"
    (verify "https://opencode.ai/console" "/device?user_code=X"
     = "https://opencode.ai/device?user_code=X");
  check "verify query only keeps server path"
    (verify "https://opencode.ai/console" "?user_code=X"
     = "https://opencode.ai/console/?user_code=X");
  check "verify empty is base href"
    (verify "https://opencode.ai/console" "" = "https://opencode.ai/console/");
  check "verify absolute normalized href"
    (verify "https://opencode.ai/console" "HTTPS://Example.COM:443/d?x=1"
     = "https://example.com/d?x=1");
  check "verify dot segments"
    (verify "https://opencode.ai/console" "../device"
     = "https://opencode.ai/device");
  check "verify non-http rejected"
    (verify "https://opencode.ai/console" "ftp://example.com/d"
     = "ERROR: Invalid device verification URL: expected HTTP(S)");
  check "verify invalid rejected"
    (verify "https://opencode.ai/console" "https://"
     = "ERROR: Invalid device verification URL: Invalid URL");

  print_endline "par304 ok"
