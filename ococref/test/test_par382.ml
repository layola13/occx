(* par382: composer/home rescan vs opencode v2.6.6
   (packages/tui/src/app.tsx terminal-title effect,
   util/renderer.ts setTerminalTitle/destroyRenderer,
   util/session-title-fallback.ts isFallbackTitle, cli-rs
   features/title.rs + ui terminal_title):
   - the window title was never sent: terminal.title (default
     true) and its toggle existed, but no OSC title followed the
     home/session route
   - home and a session without a real title read "OpenCode"; a
     titled session reads "OC | <title>", cut at 40 UTF-16 units
     (slice(0, 37) + "…"); a plugin route reads "OC | <name>"
   - fallback titles ("New|Child session - <ISO8601 ms>") and an
     empty title count as no title; a user title merely starting
     with the prefix is real
   - setTerminalTitle collapses each C0/C1 control run to one
     space; OpenTUI sends ESC ] 0 ; <title> BEL with at most
     4091 title bytes, cut on a character boundary *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par382: " ^ name)

let () =
  (* routes *)
  check "home title" (Tui_screens.window_title `Home = "OpenCode");
  check "plugin title"
    (Tui_screens.window_title (`Plugin "demo") = "OC | demo");
  check "no title" (Tui_screens.window_title (`Session None) = "OpenCode");
  check "empty title"
    (Tui_screens.window_title (`Session (Some "")) = "OpenCode");
  check "titled session"
    (Tui_screens.window_title (`Session (Some "Fix the parser"))
     = "OC | Fix the parser");
  (* fallback titles *)
  check "new fallback"
    (Tui_screens.window_title
       (`Session (Some "New session - 2026-12-23T00:32:00.000Z"))
     = "OpenCode");
  check "child fallback"
    (Tui_screens.window_title
       (`Session (Some "Child session - 2026-12-23T00:32:00.123Z"))
     = "OpenCode");
  check "prefix only is real"
    (Tui_screens.window_title (`Session (Some "New session - soon"))
     = "OC | New session - soon");
  check "fallback shape needs millis"
    (not
       (Tui_screens.is_fallback_title
          (Some "New session - 2026-12-23T00:32:00Z")));
  check "fallback shape needs digits"
    (not
       (Tui_screens.is_fallback_title
          (Some "New session - 2026-12-23T00:32:0a.000Z")));
  check "fallback none" (Tui_screens.is_fallback_title None);
  (* 40 UTF-16 unit cut *)
  let forty = String.make 40 'a' in
  check "forty kept"
    (Tui_screens.window_title (`Session (Some forty)) = "OC | " ^ forty);
  check "forty-one cut"
    (Tui_screens.window_title (`Session (Some (forty ^ "b")))
     = "OC | " ^ String.make 37 'a' ^ "…");
  (* astral characters count two UTF-16 units: 21 emoji = 42 *)
  let emoji = String.concat "" (List.init 21 (fun _ -> "😀")) in
  check "astral cut on units"
    (Tui_screens.window_title (`Session (Some emoji))
     = "OC | "
       ^ String.concat "" (List.init 18 (fun _ -> "😀"))
       ^ "…");
  (* control runs collapse to one space *)
  check "controls collapse"
    (Tui_screens.terminal_title_text "OC | a\r\nb\tc\xc2\x85" = "OC | a b c ");
  check "plain untouched"
    (Tui_screens.terminal_title_text "plain" = "plain");
  check "escape cannot break out"
    (Tui_screens.terminal_title_escape "x\x1b]52;c;evil\x07y"
     = "\x1b]0;x ]52;c;evil y\x07");
  check "clear escape"
    (Tui_screens.terminal_title_escape "" = "\x1b]0;\x07");
  (* 4091-byte cap on a character boundary *)
  check "cap ascii"
    (String.length (Tui_screens.terminal_title_text (String.make 5000 'a'))
     = 4091);
  let accented =
    String.concat "" (List.init 3000 (fun _ -> "é"))
  in
  check "cap boundary"
    (String.length (Tui_screens.terminal_title_text accented) = 4090)
