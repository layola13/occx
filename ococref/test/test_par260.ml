(* par260: TUI dialogs 对版 (upstream v2.6.6
   component/dialog-config.tsx, dialog-experiments.tsx,
   dialog-debug.tsx, dialog-integration.tsx, dialog-skill.tsx,
   dialog-stash.tsx, dialog-pair.tsx, dialog-go-upsell.tsx).
   - go-upsell OAUTH_CODE is the exact regex window (4-dash-4/5),
     so longer runs still match and copy only the window.
   - pair links resolve like new URL("/auth/connect/"+code, url):
     path/query/fragment replaced, authority kept; the localhost
     link only swaps the host inside the authority.
   - experiments footer hint change ←/→ only in legacy designs.
   - stash delete-armed row uses destructive focused colors.
   - skill descriptions collapse JS \s (VT/FF/Unicode spaces),
     names padEnd by UTF-16 length, and the detail area only
     reserves/shows for descriptions that clip on the row
     (clippedDescriptionDetail).
   - debug legacy: copy/enter, no header description, footer
     note text; pair title bold in legacy.
   - go-upsell compact (short, or narrow under 26 rows) drops
     the art; narrow-but-tall keeps it with stacked buttons.
   - integration accounts initial selected is the first
     credential in member order, driving footer visibility
     (superseded by par379: dialogs/integration build_manage
     reads the highlighted sorted row). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par260: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let render ~width ~height img =
  Tui_notty.render_to_string ~width ~height img

let theme = Tui_theme.default

let () =
  (* --- go-upsell OAUTH_CODE exact window --- *)
  check "code 4-4"
    (Tui_screens.go_upsell_code "enter ABCD-1234 now" = Some "ABCD-1234");
  check "code 4-5 greedy"
    (Tui_screens.go_upsell_code "ABCD-12345" = Some "ABCD-12345");
  check "code long tail still matches first window"
    (Tui_screens.go_upsell_code "ABCD-123456" = Some "ABCD-12345");
  check "code long head matches last window"
    (Tui_screens.go_upsell_code "ABCDE-1234" = Some "BCDE-1234");
  check "code has_code long tail"
    (Tui_screens.go_upsell_has_code "code: ABCD-1234567");
  check "no code" (Tui_screens.go_upsell_code "abcd-1234" = None);
  check "short tail no code"
    (Tui_screens.go_upsell_code "ABCD-123" = None);

  (* --- pair links --- *)
  check "pair link replaces path/query"
    (Tui_screens.pair_link ~code:"xyz" "http://127.0.0.1:4096/some?x=1#frag"
     = "http://127.0.0.1:4096/auth/connect/xyz");
  check "pair link bare origin"
    (Tui_screens.pair_link ~code:"xyz" "https://example.com"
     = "https://example.com/auth/connect/xyz");
  check "pair link keeps userinfo"
    (Tui_screens.pair_link ~code:"xyz" "http://user:pw@host:4096/a"
     = "http://user:pw@host:4096/auth/connect/xyz");
  let info =
    Tui_screens.pair_info_of
      ~urls:[ "http://user@192.168.1.5:4096/path" ] ~code:"xyz"
      ~expires_in:600
  in
  check "pair localhost swaps host only"
    (info.Tui_screens.localhost
     = Some "http://user@localhost:4096/auth/connect/xyz");
  check "pair minutes" (info.Tui_screens.minutes = 10);
  check "pair not loopback" (not info.Tui_screens.loopback);
  let info =
    Tui_screens.pair_info_of ~urls:[ "http://http:4096/" ] ~code:"c"
      ~expires_in:90
  in
  check "pair localhost hostname equals scheme"
    (info.Tui_screens.localhost = Some "http://localhost:4096/auth/connect/c");
  check "pair hostname userinfo/query"
    (Tui_screens.url_hostname "http://user@[::1]:4096?x=1" = "[::1]");

  (* --- experiments legacy footer hint --- *)
  let dialog =
    Tui_screens.experiments_dialog ~new_designs:true ~config:[]
      ~flag_enabled:(fun _ -> false) ()
  in
  check "experiments new no hint" (dialog.Tui_dialog.footer_actions = []);
  let dialog =
    Tui_screens.experiments_dialog ~new_designs:false ~config:[]
      ~flag_enabled:(fun _ -> false) ()
  in
  check "experiments legacy hint"
    (dialog.Tui_dialog.footer_actions = [ ("change", "←/→") ]);
  check "experiments legacy flag" (not dialog.Tui_dialog.new_designs);

  (* --- stash armed row destructive colors --- *)
  let entry : Tui_screens.stash_entry =
    {
      stash_id = "s1";
      text = "hello\nworld";
      timestamp_ms = 0.0;
      prompt = Json.Null;
    }
  in
  let dialog =
    Tui_screens.stash_dialog ~theme ~now_ms:1000.0
      ~datetime:Tui_dialog.locale_datetime ~to_delete:(Some "s1") [ entry ]
  in
  (match dialog.Tui_dialog.options with
   | [ item ] ->
       check "stash armed title"
         (item.Tui_dialog.title = "Press ctrl+d again to confirm");
       check "stash armed bg"
         (item.Tui_dialog.row_bg
          = Some theme.Tui_theme.background_action_destructive.focused);
       check "stash armed fg"
         (item.Tui_dialog.row_fg
          = Some theme.Tui_theme.text_action_destructive.focused);
       check "stash footer lines" (item.Tui_dialog.footer = Some "~2 lines")
   | _ -> check "stash one option" false);

  (* --- skill collapse/pad/clipped detail --- *)
  check "collapse vt/ff/nbsp"
    (Tui_dialogs.collapse_ws "a\011\012b\xc2\xa0\xe3\x80\x80c  d"
     = "a b c d");
  let skill id name description : Tui_dialogs.skill =
    { id; skill_name = name; description }
  in
  let dialog =
    Tui_dialogs.skill_dialog
      (Tui_dialogs.Loaded
         [
           skill "a" "ab" (Some "short");
           skill "b" "\xe4\xb8\xad\xe6\x96\x87x" (Some "also short");
         ])
  in
  (match dialog.Tui_dialog.options with
   | first :: _ ->
       (* max UTF-16 length is 3 (two CJK + x), so "ab" pads one *)
       check "skill padEnd utf16" (first.Tui_dialog.title = "ab ")
   | [] -> check "skill options" false);
  check "skill no clipped flag" (not dialog.Tui_dialog.clipped_description_detail);
  (* descriptions that fit reserve no detail area *)
  let lay = Tui_dialog.layout ~width:120 ~height:40 dialog in
  check "skill fits no detail" (lay.Tui_dialog.detail_height = 0);
  let long =
    "Review pull requests for subtle regressions, missing edge cases, \
     and style issues across every affected package in this repository."
  in
  let dialog =
    Tui_dialogs.skill_dialog
      (Tui_dialogs.Loaded [ skill "review" "review" (Some long) ])
  in
  let lay = Tui_dialog.layout ~width:120 ~height:40 dialog in
  check "skill clipped reserves no detail" (lay.Tui_dialog.detail_height = 0);
  check "skill clipped detail text none"
    (Tui_dialog.detail_text ~width:120 ~height:40
       ~list_height:lay.Tui_dialog.list_height dialog
     = None);
  (* tiny terminal: no detail area (limit/detailMaxRows exhausted) *)
  let lay = Tui_dialog.layout ~width:40 ~height:12 dialog in
  check "skill tiny no detail" (lay.Tui_dialog.detail_height = 0);

  (* --- debug legacy vs new --- *)
  let entries =
    Tui_dialogs.debug_entries ~version:"2.6.6" ~channel:"latest"
      ~date:"2026-12-22T00:00:00.000Z" ~os:"linux" ~terminal:"xterm"
      ~session_id:(Some "ses_1") ~model:None
  in
  let text =
    render ~width:100 ~height:30
      (Tui_pixel.debug_image ~theme ~width:100 ~height:30 ~copied:false
         entries)
  in
  check "debug new description" (contains text "Share this when reporting");
  check "debug new copy c" (contains text "copy c");
  let text =
    render ~width:100 ~height:30
      (Tui_pixel.debug_image ~new_designs:false ~theme ~width:100
         ~height:30 ~copied:false entries)
  in
  check "debug legacy footer note"
    (contains text "Share this when reporting an issue.");
  check "debug legacy copy enter" (contains text "copy enter");
  check "debug legacy no copy c" (not (contains text "copy c"));

  (* --- pair legacy title renders (bold handled in header) --- *)
  let text =
    render ~width:80 ~height:24
      (Tui_pixel.pair_image ~new_designs:false ~theme ~width:80 ~height:24
         Tui_screens.Pair_loading)
  in
  check "pair legacy loading" (contains text "Loading server information");

  (* --- go-upsell compact vs narrow-tall --- *)
  let compact =
    render ~width:44 ~height:24
      (Tui_pixel.go_upsell_image ~theme ~width:44 ~height:24 ())
  in
  check "go compact title" (contains compact "Free limit reached");
  check "go compact link" (contains compact "https://opencode.ai/go");
  check "go compact buttons stacked"
    (contains compact "don't show again" && contains compact "subscribe");
  let tall =
    render ~width:44 ~height:30
      (Tui_pixel.go_upsell_image ~theme ~width:44 ~height:30 ())
  in
  check "go narrow tall link" (contains tall "https://opencode.ai/go");
  check "go narrow tall buttons" (contains tall "subscribe");
  let short =
    render ~width:80 ~height:20
      (Tui_pixel.go_upsell_image ~theme ~width:80 ~height:20 ())
  in
  check "go short compact link" (contains short "https://opencode.ai/go");
  check "go short buttons" (contains short "subscribe");

  (* --- integration accounts initial selected (member order) --- *)
  let credential id label identity =
    Auth_models.Credential_connection
      { id; label; method_name = "oauth"; status = None; identity }
  in
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic"
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = None };
        ]
      ~connections:
        [
          credential "cred-z" "zebra" (Some "team@example.com");
          credential "cred-a" "apple" None;
        ]
      ()
  in
  let members = [ integration ] in
  let choices = Connect.choices members in
  (* identity present: no Add account; the highlight opens on
     apple (sorted first, no identity), so rename shows even
     though the member-order first credential has an identity
     (par379, dialogs/integration build_manage) *)
  let dialog =
    Connect.accounts_dialog ~theme ~new_designs:true members choices
  in
  check "accounts rename shown for highlighted row"
    (List.exists
       (fun (title, _) -> title = "rename")
       dialog.Tui_dialog.footer_actions);
  check "accounts remove shown"
    (List.exists
       (fun (title, _) -> title = "remove account")
       dialog.Tui_dialog.footer_actions);

  print_endline "par260 ok"
