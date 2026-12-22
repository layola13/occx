(* par305: transcript/markdown/tool-rows/reasoning/subagent/todo/jobs
   rescan vs opencode v2.6.6 TS TUI (packages/tui/src/routes/session/
   {index,message-parts}.tsx, util/{todo,tool-display}.ts,
   feature-plugins/sidebar/todo.tsx, composer/{jobs,subagents}-tab.tsx;
   read as text only). TS is the shipped surface
   (docs/UPSTREAM-2.6.4.md), so where cli-rs deviates the TS layout
   wins (par296 precedent). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par305: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"
let str k v = (k, Message.String v)

let tool ?(id = "tool-1") name state =
  Message.Tool
    {
      id;
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let completed ?metadata ?(content = []) input =
  Message.Completed { input; content; metadata }

let errored ?metadata ?content input message =
  Message.Error
    {
      input;
      error =
        {
          Message.type_ = "unknown";
          message;
          status = None;
          retryAfterMs = None;
          response_body = None;
        };
      content;
      metadata;
    }

let lines part = Tui_message.tool_part_lines ~color:false ~width:40 part

(* --- util/todo.ts sessionTodos: the latest completed todowrite
   before the boundary supplies the list through parseTodos, so a
   call whose input has no "todos" key parses undefined to [] and
   clears the sidebar list (cli-rs sidebar_todo.rs skips it; TS
   wins). --- *)
let () =
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let todo_input contents =
    [
      ( "todos",
        Message.Array
          (List.map
             (fun content ->
               Message.Object
                 [ str "content" content; str "status" "pending" ])
             contents) );
    ]
  in
  let session_with parts_list =
    let session = Session.create_new () in
    List.iter
      (fun parts ->
        ignore
          (Session.add_message session
             (Message.assistant ~agent:"build" ~model parts)))
      parts_list;
    session
  in
  let cleared =
    session_with
      [
        [ tool "todowrite" (completed (todo_input [ "first" ])) ];
        [ tool "todowrite" (completed []) ];
      ]
  in
  check "todowrite without todos key clears list"
    (Tui_wiring.todos_of_session cleared = [])

(* --- routes/session InlineTool: error is stripAnsi(message)
   before the denied/failed checks, so ANSI codes splitting
   "rejected permission" still read as denied (strikethrough, not
   failed) and an ANSI-only error is not a failure at all. --- *)
let () =
  let denied =
    lines
      (tool "read"
         (errored [ str "path" "a.txt" ]
            "\027[31mrejected \027[0mpermission"))
    |> join
  in
  check "ansi-split denied still shows label" (contains denied "Read");
  let ansi_only =
    Tui_message.tool_part_lines ~color:true ~width:40
      (tool "read" (errored [ str "path" "a.txt" ] "\027[31m\027[0m"))
    |> join
  in
  (* failed rows paint the error color; a non-failure stays muted.
     With color on, the error fg SGR must be absent. *)
  let error_fg =
    Tui_theme.default.Tui_theme.text_feedback_error.base
  in
  let error_sgr =
    Printf.sprintf "\027[38;2;%d;%d;%dm" error_fg.r error_fg.g error_fg.b
  in
  check "ansi-only error is not failed" (not (contains ansi_only error_sgr))

(* --- routes/session Read loaded rows: box paddingLeft 3 with a
   plain <text>, so a long loaded path word-wraps in the column
   right of the padding instead of running off the row. --- *)
let () =
  let metadata =
    [
      ( "loaded",
        Message.Array
          [ Message.String "docs/a/very/long/instruction/file/name.md" ] );
    ]
  in
  let rows =
    lines (tool "read" (completed ~metadata [ str "path" "a.txt" ]))
  in
  check "loaded row wraps"
    (List.length rows >= 3
    && List.for_all
         (fun row -> Tui.text_width row <= 40)
         rows
    && contains (join rows) "e.md")

(* --- routes/session ShellDisplay + BlockTool error: the output
   and error <text> wrap at the block inner width (width - 5); a
   single long line must not overflow the block. --- *)
let () =
  let output = String.concat " " (List.init 20 (fun _ -> "word")) in
  let rows =
    lines
      (tool "shell"
         (completed
            ~content:[ Message.ToolText { text = output } ]
            [ str "command" "echo hi" ]))
  in
  check "shell output wraps"
    (List.for_all (fun row -> Tui.text_width row <= 40) rows
    && contains (join rows) "word");
  let rows =
    lines
      (tool "edit"
         (errored [ str "path" "a.txt" ]
            (String.concat " " (List.init 20 (fun _ -> "boom")))))
  in
  check "block error wraps"
    (List.for_all (fun row -> Tui.text_width row <= 40) rows
    && contains (join rows) "boom")

(* --- routes/session Subagent + subagents-tab: cost shows when
   cost > 0, and Intl USD formats infinity as $∞; the finite
   guard hid it. --- *)
let () =
  let rows =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~subagent_costs:[ ("child-1", Float.infinity) ]
      (tool "subagent"
         (completed ~metadata:[ str "sessionID" "child-1" ]
            [ str "description" "look"; str "agent" "explore" ]))
    |> join
  in
  check "subagent infinite cost shows" (contains rows "$\u{221e}")

(* --- routes/session UserMessage: the box shows when text trims
   empty but files/skills exist, and FindText still renders the
   whitespace text rows above the chips. --- *)
let () =
  let message =
    Message.user ~files:[ Message.Object [ str "mime" "text/plain";
                                            str "name" "a.txt" ] ]
      "\n"
  in
  let rows = Tui_message.user_lines ~color:false ~width:40 message in
  (* blank pad, two whitespace text rows, chip gap, chip, blank pad *)
  check "whitespace user text keeps its rows" (List.length rows >= 6)

let () = print_endline "par305 ok"
