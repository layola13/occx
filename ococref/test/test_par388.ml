(* par388: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   util/{tool-display,collapse-tool-output,diff}.ts,
   component/patch-diff.tsx; original read as text only,
   markdown follows the CommonMark/GFM engine OpenTUI ships).

   Gaps fixed:
   - Plain transcript text kept embedded carriage returns:
     markdown already reads \r\n and a lone \r as line endings
     (par348) and the shell-output dialog normalizes them
     (shell_text, par367), but shell command/output, write code,
     diff hunks, generic details/output and expanded errors,
     the execute error preview, question/todo rows, user prompts
     and notice rows painted the \r into the row (and collapse
     line counts never saw CR-separated lines).  Plain-text
     entries now normalize line endings once, so CRLF/CR input
     renders exactly like the LF form.
   - A markdown table with a header and no body rows lost the
     grid separator under the header; the separator shows even
     when no body row follows it.

   Rescanned without further provable gap: tool rows for every
   display kind across streaming/running/completed/error with
   edge inputs (read ranges, glob/grep counts, websearch
   provider, skill name, question answers, todo statuses,
   subagent agent/model label, generic primitives, write/edit/
   patch headers and counts, diagnostics), tool click spans,
   shell/execute collapse, activity/exploration summaries,
   notice/compaction/footer rows at narrow widths, diff hunks
   (split pairing, wrap modes, no-newline marker, headers),
   and a ~150-case markdown probe (inline emphasis/links/
   images/entities/autolinks, blocks, tables, source mode).
   Left as known gap: ui/session-link.ts session mentions in
   assistant markdown, as recorded in par384. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par388: " ^ name)
let join = String.concat "\n"
let str k v = (k, Message.String v)
let arr k v = (k, Message.Array v)
let obj fields = Message.Object fields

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

let completed ?(metadata = None) ?(content = []) input =
  Message.Completed { input; content; metadata }

let errored ?(metadata = None) input message =
  Message.Error
    {
      input;
      error =
        {
          Message.type_ = "x";
          message;
          status = None;
          retryAfterMs = None;
          response_body = None;
        };
      content = None;
      metadata;
    }

let text t = [ Message.ToolText { text = t } ]

let render ?(width = 60) ?(expanded_keys = []) part =
  Tui_message.tool_part_lines ~color:false ~width ~expanded_keys part

let no_cr name lines =
  check name (not (String.contains (join lines) '\r'))

(* --- shell command/output CR line endings --- *)
let () =
  let crlf =
    render
      (tool "bash"
         (completed ~content:(text "out1\r\nout2\r\n")
            [ str "command" "echo one\r\necho two" ]))
  in
  let lf =
    render
      (tool "bash"
         (completed ~content:(text "out1\nout2\n")
            [ str "command" "echo one\necho two" ]))
  in
  check "shell crlf = lf" (crlf = lf);
  no_cr "shell crlf no cr" crlf;
  let cr_only =
    render
      (tool "bash" (completed ~content:(text "a\rb\rc") [ str "command" "ls" ]))
  in
  check "shell cr-only lines"
    (cr_only
     = render
         (tool "bash"
            (completed ~content:(text "a\nb\nc") [ str "command" "ls" ])));
  (* collapse counts CR-separated lines: 20 CR lines tail-collapse
     like 20 LF lines *)
  let many sep =
    String.concat sep (List.init 20 (fun i -> "line" ^ string_of_int (i + 1)))
  in
  check "shell cr collapse = lf"
    (render (tool "bash" (completed ~content:(text (many "\r")) [ str "command" "ls" ]))
     = render
         (tool "bash" (completed ~content:(text (many "\n")) [ str "command" "ls" ])))

(* --- write code / diff CR line endings --- *)
let () =
  check "write crlf = lf"
    (render
       (tool "write"
          (completed [ str "path" "a.ml"; str "content" "x\r\ny\r\n" ]))
     = render
         (tool "write"
            (completed [ str "path" "a.ml"; str "content" "x\ny\n" ])));
  let patch sep =
    String.concat sep
      [ "@@ -1,2 +1,2 @@"; " ctx"; "-old"; "+new"; "" ]
  in
  check "diff crlf = lf"
    (Tui_message.diff_lines ~color:false ~width:60
       ~view:Tui_message.Unified (patch "\r\n")
     = Tui_message.diff_lines ~color:false ~width:60
         ~view:Tui_message.Unified (patch "\n"));
  check "diff cr = lf split"
    (Tui_message.diff_lines ~color:false ~width:60
       ~view:Tui_message.Split (patch "\r")
     = Tui_message.diff_lines ~color:false ~width:60
         ~view:Tui_message.Split (patch "\n"))

(* --- generic details/output/error, execute preview --- *)
let () =
  let detail sep =
    render ~expanded_keys:[ "details tool-1" ]
      (tool "mcp"
         (completed
            ~content:(text ("out1" ^ sep ^ "out2"))
            [ str "a" ("v1" ^ sep ^ "v2") ]))
  in
  check "generic detail crlf = lf" (detail "\r\n" = detail "\n");
  no_cr "generic detail no cr" (detail "\r");
  let err sep =
    render ~expanded_keys:[ "error tool-1" ]
      (tool "mcp" (errored [ str "a" "x" ] ("boom" ^ sep ^ "more")))
  in
  check "generic error crlf = lf" (err "\r\n" = err "\n");
  let preview sep =
    render
      (tool "execute"
         (completed
            ~metadata:(Some [ ("error", Message.Bool true) ])
            ~content:
              (text
                 (String.concat sep [ "e1"; "e2"; "e3"; "e4"; "e5"; "e6" ]))
            [ str "code" "x" ]))
  in
  check "execute preview crlf = lf" (preview "\r\n" = preview "\n");
  check "execute preview cr collapse = lf" (preview "\r" = preview "\n")

(* --- question / todo / user / notice rows --- *)
let () =
  let question sep =
    render
      (tool "question"
         (completed
            ~metadata:
              (Some
                 [
                   arr "answers"
                     [ Message.Array [ Message.String ("yes" ^ sep ^ "no") ] ];
                 ])
            [ arr "questions" [ obj [ str "question" ("Q1" ^ sep ^ "Q2?") ] ] ]))
  in
  check "question crlf = lf" (question "\r\n" = question "\n");
  let todo sep =
    render
      (tool "todowrite"
         (completed
            [
              arr "todos"
                [
                  obj
                    [
                      str "content" ("do" ^ sep ^ "it");
                      str "status" "pending";
                    ];
                ];
            ]))
  in
  check "todo crlf = lf" (todo "\r\n" = todo "\n");
  let user sep =
    Tui_message.message_lines ~color:false ~width:60
      (Message.user ("line1" ^ sep ^ "line2"))
  in
  check "user crlf = lf" (user "\r\n" = user "\n");
  check "user cr = lf" (user "\r" = user "\n");
  let notice sep =
    Tui_message.message_lines ~color:false ~width:60
      (Message.synthetic ~description:("note" ^ sep ^ "more") "raw")
  in
  check "notice crlf = lf" (notice "\r\n" = notice "\n");
  let shell_msg sep =
    Tui_message.message_lines ~color:false ~width:60
      (Message.shell ~shellID:"sh1"
         ~command:("echo one" ^ sep ^ "echo two") ~status:"exited" ~exit:0.
         ~output:
           {
             Message.output = "out1" ^ sep ^ "out2";
             cursor = 0;
             size = 0;
             truncated = false;
           }
         ())
  in
  check "shell message crlf = lf" (shell_msg "\r\n" = shell_msg "\n")

(* --- table header-only separator --- *)
let () =
  let md text = Tui_message.markdown_lines ~color:false ~width:40 text in
  let lines = md "| a | b |\n| - | - |" in
  check "table header-only rows" (List.length lines = 4);
  check "table header-only separator"
    (List.nth lines 2
     = "├" ^ String.concat "" (List.init 19 (fun _ -> "─")) ^ "┼"
       ^ String.concat "" (List.init 18 (fun _ -> "─")) ^ "┤");
  check "table with body unchanged"
    (List.length (md "| a | b |\n| - | - |\n| 1 | 2 |") = 5);
  check "table header-only source separator"
    (List.length
       (Tui_message.markdown_lines ~color:false ~width:40
          ~mode:Tui_message.Source "| a |\n| - |")
     = 4)

let () = print_endline "test_par388 ok"
