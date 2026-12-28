(* par392: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/index.tsx tool rows stripAnsi from
   strip-ansi/ansi-regex, util/string-width; original read as
   text only).

   Gap fixed:
   - strip_ansi only dropped CSI and OSC sequences.  The bare
     escapes ansi-regex also matches -- a charset designate
     (ESC ( B), keypad mode (ESC = / ESC >), save/restore
     cursor (ESC 7 / ESC 8), reset (ESC c), alignment test
     (ESC # 8) -- painted their ESC and final byte into shell
     output, generic output and error rows, and string_width
     counted the final byte as a cell.  The C1 CSI (U+009B)
     form was likewise kept whole.  Both now strip (and
     measure) as upstream; a bare ESC with no ansi-regex final
     (ESC Q, ESC \, a trailing ESC or ESC () still stays.

   Rescanned without further provable gap: markdown blocks and
   inline forms (tabs, headings, fences, emphasis, links and
   references, entities, autolinks, lists, quotes, tables,
   footnotes, source mode, narrow widths), tool rows for every
   display kind with edge metadata (read ranges, counts,
   provider names, empty questions/todos/skills, patch targets,
   execute calls), activity/exploration summaries, notice and
   footer rows, and diff hunks.  Left as known gap:
   ui/session-link.ts session mentions in assistant markdown,
   as recorded in par384. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par392: " ^ name)
let join = String.concat "\n"
let esc = "\027"

(* --- strip_ansi: bare escapes and C1 CSI --- *)
let () =
  let strip = Tui_util.strip_ansi in
  check "csi" (strip (esc ^ "[31mred" ^ esc ^ "[0m") = "red");
  check "csi private" (strip (esc ^ "[?25lhide") = "hide");
  check "osc bel" (strip (esc ^ "]0;title\007hello") = "hello");
  check "osc8" (strip (esc ^ "]8;;http://x\007link" ^ esc ^ "]8;;\007") = "link");
  check "charset designate" (strip (esc ^ "(Bhello") = "hello");
  check "charset g1" (strip (esc ^ ")0hello") = "hello");
  check "alignment test" (strip (esc ^ "#8hello") = "hello");
  check "keypad application" (strip (esc ^ "=hello") = "hello");
  check "keypad numeric" (strip (esc ^ ">hello") = "hello");
  check "reset" (strip (esc ^ "chello") = "hello");
  check "save cursor" (strip (esc ^ "7hello") = "hello");
  check "restore cursor" (strip (esc ^ "8hello") = "hello");
  check "c1 csi" (strip "\194\15531mred" = "red");
  check "mixed" (strip (esc ^ "(B" ^ esc ^ "[1mhi" ^ esc ^ "= there") = "hi there");
  (* no ansi-regex final: the ESC stays, as upstream *)
  check "esc q stays" (strip (esc ^ "Qhello") = esc ^ "Qhello");
  check "esc backslash stays" (strip (esc ^ "\\hello") = esc ^ "\\hello");
  check "trailing esc stays" (strip ("hi" ^ esc) = "hi" ^ esc);
  check "esc paren alone stays" (strip (esc ^ "(") = esc ^ "(");
  check "plain" (strip "hello" = "hello")

(* --- string_width agrees with the strip --- *)
let () =
  let width = Tui_util.string_width in
  check "width charset" (width (esc ^ "(Bhello") = 5);
  check "width keypad" (width (esc ^ "=hello") = 5);
  check "width c1 csi" (width "\194\15531mred" = 3);
  check "width csi" (width (esc ^ "[31mred" ^ esc ^ "[0m") = 3);
  check "width esc q" (width (esc ^ "Qhello") = 6)

(* --- tool rows: shell/generic/error output --- *)
let str k v = (k, Message.String v)

let tool name state =
  Message.Tool
    {
      id = "tool-1";
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let completed ?(content = []) input =
  Message.Completed { input; content; metadata = None }

let text t = [ Message.ToolText { text = t } ]

let render ?(expanded_keys = []) ?(error_expanded = false) part =
  Tui_message.tool_part_lines ~color:false ~width:60 ~expanded_keys
    ~error_expanded part

let () =
  let shell =
    render
      (tool "bash"
         (completed
            ~content:(text (esc ^ "(B" ^ esc ^ "=done" ^ esc ^ ">"))
            [ str "command" "make" ]))
  in
  check "shell output bare escapes stripped"
    (not (String.contains (join shell) '\027')
    && Tui_message.contains (join shell) "done");
  let generic =
    render ~expanded_keys:[ "details tool-1" ]
      (tool "custom"
         (completed ~content:(text (esc ^ "7result" ^ esc ^ "8")) []))
  in
  check "generic row no esc"
    (not (String.contains (join generic) '\027')
    && Tui_message.contains (join generic) "result");
  let errored =
    render ~error_expanded:true
      (tool "custom"
         (Message.Error
            {
              input = [];
              error =
                {
                  Message.type_ = "x";
                  message = esc ^ "cboom";
                  status = None;
                  retryAfterMs = None;
                  response_body = None;
                };
              content = None;
              metadata = None;
            }))
  in
  check "error row no esc"
    (not (String.contains (join errored) '\027')
    && Tui_message.contains (join errored) "boom")
