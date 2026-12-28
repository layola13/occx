(* par560: transcript/message rendering rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   routes/session/{index,message-parts,group-view,rows,
   activity-summary,message-navigation,anchors,
   mount-budget,render-context}.tsx/ts,
   grouping/session.ts, util/{collapse-tool-output,
   tool-display,locale}.ts).

   Provable gap found and fixed: AssistantFooter gates its
   model segment on ctx.terminal.width >= 28 and its duration
   segment on duration && (terminal.width < 28 ||
   terminal.width >= 36) (index.tsx), where ctx.terminal is
   the terminal size and ctx.width is the content width
   (render-context.tsx: "terminal width minus vertical tabs,
   sidebar, and padding").  The replica gated both on the
   content width it wraps at, so with the sidebar open on a
   wide terminal (content column in [28, 36)) the duration
   vanished, and a narrow content column on a >= 28 terminal
   dropped the model.  terminal_width now threads from the
   app (state width) through tui_live transcript
   lines/total/body-window and the row-geometry queries into
   the render context and assistant_footer_lines, and joins
   the chunk/span/anchor cache keys (footer height depends
   on it).  Callers that pass no terminal width keep the old
   content-width behavior. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par560: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

let model : Message.model_ref = { providerID = "p"; id = "m"; variant = None }

let assistant =
  Message.assistant ~agent:"build" ~model ~finish:"stop" ~time_created:0L
    ~time_completed:2500L
    [ Message.Text { text = "hi"; native = None } ]

(* --- footer gates read the terminal width, wrap reads the
       content width --- *)

let () =
  let footer ~width ~terminal_width =
    Tui_message.assistant_footer_lines ~color:false ~duration:2500 ~width
      ~terminal_width assistant
  in
  (* sidebar open: content 32 in [28,36), terminal 80 *)
  check "wide terminal shows model and duration"
    (any_line "Build \u{b7} p/m \u{b7} 2.5s"
       (footer ~width:32 ~terminal_width:80));
  (* content 20 < 28 but terminal 80: model still shows *)
  check "narrow content wide terminal shows model"
    (any_line "p/m" (footer ~width:20 ~terminal_width:80));
  (* terminal 27: no model, duration shows, even at content 80 *)
  let lines = footer ~width:80 ~terminal_width:27 in
  check "terminal 27 duration no model"
    (any_line "Build \u{b7} 2.5s" lines && not (any_line "p/m" lines));
  (* terminal 28 and 35: model, no duration *)
  check "terminal 28 model no duration"
    (let lines = footer ~width:80 ~terminal_width:28 in
     any_line "p/m" lines && not (any_line "2.5s" lines));
  check "terminal 35 model no duration"
    (let lines = footer ~width:80 ~terminal_width:35 in
     any_line "p/m" lines && not (any_line "2.5s" lines));
  (* terminal 36: both *)
  check "terminal 36 both"
    (any_line "Build \u{b7} p/m \u{b7} 2.5s"
       (footer ~width:80 ~terminal_width:36));
  (* no terminal width passed: content width decides (legacy) *)
  check "default terminal is content width"
    (let lines =
       Tui_message.assistant_footer_lines ~color:false ~duration:2500
         ~width:32 assistant
     in
     any_line "p/m" lines && not (any_line "2.5s" lines))

(* --- the plumbing reaches the projection, and the chunk
       cache does not serve a footer rendered for another
       terminal width --- *)

let () =
  let render terminal_width =
    Tui_message.render_messages ~color:false ~width:32 ~terminal_width
      [ assistant ]
  in
  check "projection wide terminal duration"
    (any_line "2.5s" (render 80));
  check "projection narrow terminal no duration"
    (not (any_line "2.5s" (render 32)));
  check "projection back to wide terminal"
    (any_line "2.5s" (render 80));
  (* row geometry agrees with the painted height *)
  let starts terminal_width =
    Tui_message.message_row_starts ~color:false ~width:20 ~terminal_width
      [ assistant ]
  in
  check "row starts terminal width"
    (match (starts 80, starts 20) with
     | [ (_, 0, wide) ], [ (_, 0, narrow) ] -> wide > narrow
     | _ -> false)

(* --- collapse edges rechecked in this lane
       (util/collapse-tool-output.ts): a newline past the
       command line budget overflows without dropping a
       grapheme when the line is not full; collapseTail at
       maxLines 1 is the label alone; collapseShellOutput
       with no input keeps the tail under the label --- *)

let () =
  let output, overflow, lines =
    Tui_util.collapse_shell_command "ab\ncd" 1 10
  in
  check "shell command newline overflow"
    (output = "ab\u{2026}" && overflow && lines = 1);
  let output, overflow, _ =
    Tui_util.collapse_shell_command "abcdefghij" 1 5
  in
  check "shell command full line drops last grapheme"
    (output = "abcd\u{2026}" && overflow);
  check "collapse tail one line label"
    (Tui_util.collapse_tail "a\nb\nc" 1 100 = "(3 earlier lines)");
  check "collapse tail singular"
    (Tui_util.collapse_tail "a\nb" 1 100 = "(2 earlier lines)"
     && Tui_util.collapse_tail "only" 1 3 = "(1 earlier line)");
  let input, output, overflow =
    Tui_util.collapse_shell_output "" "l1\nl2\nl3\nl4" 2 100
  in
  check "shell output no input keeps tail"
    (input = "" && overflow && output = "(3 earlier lines)\nl4")

let () = print_endline "test_par560 ok"
