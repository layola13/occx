(* par519: dialogs/connect/model/palette rescan vs opencode
   v2.6.6 (packages/cli-rs/crates/ui/src/select.rs,
   packages/core/src/console-access.ts, and the WHATWG URL
   parsing behind normalizeServer, read as text only).

   No provable divergence found in this lane on this pass
   (palette/model/connect/form/select semantics re-checked
   against dialogs/{palette,model}.rs, dialogs/integration/,
   ui/{palette,select,fuzzy}.rs); zero library change. These
   probes pin edge semantics that were verified but not yet
   pinned:

   - select.rs detail rows: content_width is
     min(dialog, terminal) saturating-sub 12, and the row
     renders truncate_middle(detail, width.max(1)), so a
     terminal at or under 13 columns still cuts details to
     one cell (the ellipsis), never to zero.
   - console-access.ts server(): the retired
     console.opencode.ai host rewrites only when followed by
     "/" or end-of-string (regex lookahead (?=/|$)); a port,
     query, or longer domain stands unchanged.
   - normalizeServer path: %2e spellings are dot segments,
     a leading ".." cannot escape the root, and empty
     segments (double slashes) survive. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par519: " ^ name)

let () =
  (* --- select.rs details width floor --- *)
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~color_enabled:false
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha"
          ~details:[ String.make 50 'd' ] ();
      ]
  in
  check "details width zero terminal"
    (Tui_dialog.details_width ~width:0 dialog = 1);
  check "details width at inset total"
    (Tui_dialog.details_width ~width:12 dialog = 1);
  check "details width one past inset total"
    (Tui_dialog.details_width ~width:13 dialog = 1);
  check "details width two past inset total"
    (Tui_dialog.details_width ~width:14 dialog = 2);
  check "narrow detail cuts to ellipsis"
    (Tui_dialog.truncate_middle_chars
       (Tui_dialog.details_width ~width:12 dialog)
       (String.make 50 'd')
     = "\u{2026}");
  (* --- console-access.ts server() lookahead --- *)
  let server value =
    Connect.console_server [ ("server", Json.String value) ]
  in
  check "legacy host exact rewrites"
    (server "https://console.opencode.ai"
     = Connect.console_default_server);
  check "legacy host slash rewrites path-for-path"
    (server "https://console.opencode.ai/"
     = Connect.console_default_server ^ "/");
  check "legacy host with port stands"
    (server "https://console.opencode.ai:443/console"
     = "https://console.opencode.ai:443/console");
  check "legacy host with query stands"
    (server "https://console.opencode.ai?x=1"
     = "https://console.opencode.ai?x=1");
  check "longer domain stands"
    (server "https://console.opencode.ai.evil/console"
     = "https://console.opencode.ai.evil/console");
  check "uppercase legacy host stands"
    (server "https://CONSOLE.opencode.ai/console"
     = "https://CONSOLE.opencode.ai/console");
  check "non-string server falls back"
    (Connect.console_server [ ("server", Json.Number "1") ]
     = Connect.console_default_server);
  (* --- normalizeServer dot segments --- *)
  let norm input =
    match Connect.normalize_server input with
    | Ok value -> value
    | Error message -> "ERROR: " ^ message
  in
  check "percent dotdot pops a segment"
    (norm "https://example.com/a/%2e%2e/b" = "https://example.com/b");
  check "mixed dotdot pops a segment"
    (norm "https://example.com/a/.%2e/b" = "https://example.com/b");
  check "percent dot is a dot segment"
    (norm "https://example.com/a/%2e" = "https://example.com/a");
  check "leading dotdot stays at root"
    (norm "https://example.com/../a" = "https://example.com/a");
  check "double slash segment survives"
    (norm "https://example.com/a//b" = "https://example.com/a//b");
  check "trailing dot segment strips with slash"
    (norm "https://example.com/a/." = "https://example.com/a");
  print_endline "par519 ok"
