(* par367: dialogs/palette/connect rescan vs opencode v2.6.6
   (dialogs/{debug,shell_output,error_details,pair}.rs +
   component/dialog-{debug,shell-output,error-details,pair}.tsx,
   util/system.ts, @opencode/util/text-boundary tail; palette,
   connect/integration and the select family rescanned against
   par347/par351/par355/par359/par363, read as text only).

   Gaps fixed:
   - DialogDebug terminal: an empty TMUX/STY is falsy, so it no
     longer reads "in tmux"/"in screen".
   - DialogShellOutput text strips every ANSI sequence (OSC
     hyperlinks, DCS/APC, C1, charset escapes), not CSI alone;
     its tail budget counts UTF-16 units without splitting a
     character, and the page read drops a character straddling
     the page start whole.
   - DialogErrorDetails source line truncates as a file path
     (segment-aware), as the pixel renderer already did.
   - DialogPair links/hostname normalize as new URL does:
     scheme/host lowercase, percent-decoded ASCII host, IPv4
     shorthand and IPv6 canonical forms, default/empty port
     dropped, other ports without leading zeros -- so a
     LOCALHOST/127.1/[0:0::1] server reads as loopback.
   - Connect manage-accounts: the highlight opens on the first
     sorted row, but the rename/delete footer reads the
     selected signal (first credential in member order) until
     a move reports the highlight -- par315 took the highlight
     for both and broke par260's identity-row footer
     (superseded by par379: build_manage's hidden_when reads
     the highlighted row). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par367: " ^ name)

(* --- DialogDebug describeTerminal --- *)

let () =
  let env pairs name = List.assoc_opt name pairs in
  check "empty tmux"
    (Tui_screens.describe_terminal
       ~env:(env [ ("TERM", "xterm"); ("TMUX", "") ])
     = "xterm");
  check "empty sty"
    (Tui_screens.describe_terminal
       ~env:(env [ ("TERM", "xterm"); ("STY", "") ])
     = "xterm");
  check "empty tmux falls to sty"
    (Tui_screens.describe_terminal
       ~env:(env [ ("TERM", "xterm"); ("TMUX", ""); ("STY", "123.pts") ])
     = "xterm in screen");
  check "tmux still wins"
    (Tui_screens.describe_terminal
       ~env:
         (env
            [
              ("TERM_PROGRAM", "iTerm.app");
              ("TERM_PROGRAM_VERSION", "3.5");
              ("TMUX", "/tmp/tmux-1/default,1,0");
              ("STY", "123.pts");
            ])
     = "iTerm.app 3.5 in tmux")

(* --- DialogShellOutput text/tail --- *)

let () =
  check "osc hyperlink stripped"
    (Tui_screens.shell_text
       "\027]8;;https://example.com\027\\link\027]8;;\027\\ done"
     = "link done");
  check "osc bel stripped"
    (Tui_screens.shell_text "\027]0;title\007body" = "body");
  check "apc stripped"
    (Tui_screens.shell_text "\027_Gi=1;data\027\\body" = "body");
  check "charset escape stripped"
    (Tui_screens.shell_text "\027(Bbody\027=" = "body");
  check "c1 csi stripped"
    (Tui_screens.shell_text "\xc2\x9b31mred\xc2\x9b0m" = "red");
  check "crlf and cr"
    (Tui_screens.shell_text "a\r\nb\rc" = "a\nb\nc");
  (* tail: 40000 two-byte characters are 40000 UTF-16 units, so
     nothing is omitted even though the bytes exceed the page *)
  let text = String.concat "" (List.init 40000 (fun _ -> "é")) in
  let tail, omitted = Tui_screens.shell_tail text in
  check "multibyte tail fits" (tail = text && not omitted);
  (* 70000 of them keep the last 65536 characters whole *)
  let text = String.concat "" (List.init 70000 (fun _ -> "é")) in
  let tail, omitted = Tui_screens.shell_tail text in
  check "multibyte tail cut"
    (omitted && String.length tail = 2 * Tui_screens.shell_page_bytes);
  (* astral characters count two units: 40000 emoji keep 32768 *)
  let text = String.concat "" (List.init 40000 (fun _ -> "😀")) in
  let tail, omitted = Tui_screens.shell_tail text in
  check "astral tail cut"
    (omitted && String.length tail = 4 * 32768);
  let tail, omitted = Tui_screens.shell_tail "short" in
  check "short tail" (tail = "short" && not omitted)

(* --- DialogErrorDetails source FilePath --- *)

let () =
  let details : Tui_screens.error_details =
    {
      error_title = "Plugin failed";
      source = Some "/home/user/projects/very/long/path/plugin.ts";
      error = "boom";
      context = None;
      diagnostic_ref = None;
    }
  in
  let panel =
    Tui_screens.error_panel ~size:Tui_dialog.Medium ~copied:false
      ~width:40 ~offset:0 details
  in
  check "source is file-path truncated"
    (List.hd panel.Tui_dialogs.lines
     = Tui_screens.truncate_file_path 32
         "/home/user/projects/very/long/path/plugin.ts");
  check "source keeps basename"
    (let line = List.hd panel.Tui_dialogs.lines in
     String.length line >= 9
     && String.sub line (String.length line - 9) 9 = "plugin.ts")

(* --- DialogPair URL normalization --- *)

let () =
  let link = Tui_screens.pair_link ~code:"xyz" in
  check "scheme/host lowercase, default port"
    (link "HTTP://LOCALHOST:80/some?x=1#frag"
     = "http://localhost/auth/connect/xyz");
  check "https default port"
    (link "https://Example.COM:443/a"
     = "https://example.com/auth/connect/xyz");
  check "port leading zeros"
    (link "http://example.com:04430/a"
     = "http://example.com:4430/auth/connect/xyz");
  check "empty port"
    (link "http://example.com:/a"
     = "http://example.com/auth/connect/xyz");
  check "userinfo case kept"
    (link "http://User:Pw@EXAMPLE.com:4096/a"
     = "http://User:Pw@example.com:4096/auth/connect/xyz");
  check "percent host decodes"
    (link "http://%65xample.com/a"
     = "http://example.com/auth/connect/xyz");
  check "ipv4 shorthand"
    (link "http://127.1:4096/a"
     = "http://127.0.0.1:4096/auth/connect/xyz");
  check "ipv4 hex"
    (link "http://0x7f.0.0.1:4096/a"
     = "http://127.0.0.1:4096/auth/connect/xyz");
  check "ipv6 canonical"
    (link "http://[0:0:0:0:0:0:0:1]:4096/a"
     = "http://[::1]:4096/auth/connect/xyz");
  check "ipv6 mapped"
    (link "http://[::ffff:127.0.0.1]:4096/a"
     = "http://[::ffff:7f00:1]:4096/auth/connect/xyz");
  let loopback urls =
    (Tui_screens.pair_info_of ~urls ~code:"c" ~expires_in:600)
      .Tui_screens.loopback
  in
  check "LOCALHOST loopback" (loopback [ "http://LOCALHOST:4096" ]);
  check "127.1 loopback" (loopback [ "http://127.1:4096" ]);
  check "percent localhost loopback"
    (loopback [ "http://%6cocalhost:4096" ]);
  check "[0:0::1] loopback" (loopback [ "http://[0:0::1]:4096" ]);
  check "localhost. not loopback"
    (not (loopback [ "http://localhost.:4096" ]));
  check "mapped not loopback"
    (not (loopback [ "http://[::ffff:127.0.0.1]:4096" ]));
  check "lan not loopback" (not (loopback [ "http://192.168.1.5:4096" ]));
  let info =
    Tui_screens.pair_info_of ~urls:[ "HTTP://192.168.1.5:80/path" ]
      ~code:"xyz" ~expires_in:600
  in
  check "localhost link normalized"
    (info.Tui_screens.localhost
     = Some "http://localhost/auth/connect/xyz")

(* --- Connect manage-accounts footer signal --- *)

let () =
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
  let dialog =
    Connect.accounts_dialog ~new_designs:true members choices
  in
  check "accounts highlight first sorted"
    (match Tui_dialog.selected_option dialog with
     | Some item -> item.Tui_dialog.value = "cred-a"
     | None -> false);
  check "accounts rename follows highlighted row"
    (List.exists
       (fun (title, _) -> title = "rename")
       dialog.Tui_dialog.footer_actions);
  check "accounts remove shown"
    (List.exists
       (fun (title, _) -> title = "remove account")
       dialog.Tui_dialog.footer_actions);
  (* after a move the caller passes the highlight: rename shows
     for the identity-free apple row *)
  let dialog =
    Connect.accounts_dialog ~new_designs:true ~selected:"cred-a" members
      choices
  in
  check "accounts rename shown after move"
    (List.exists
       (fun (title, _) -> title = "rename")
       dialog.Tui_dialog.footer_actions);
  print_endline "par367 ok"
