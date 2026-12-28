(* par296: transcript/markdown/tool rendering rescan vs opencode
   v2.6.6 TS TUI (packages/tui/src/routes/session/{index,
   message-parts,group-view}.tsx, util/{tool-display,
   collapse-tool-output}.ts; read as text only). TS is the shipped
   surface (docs/UPSTREAM-2.6.4.md), so where cli-rs deviates the
   TS layout wins. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par296: " ^ name)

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

let render ?(width = 80) part =
  Tui_message.tool_part_lines ~color:false ~width part

let () =
  (* --- InlineToolRow label wraps right of the icon column --- *)
  let lines =
    render ~width:30
      (tool "read"
         (completed [ str "path" "some/very/long/path/to/a/file.ml" ]))
  in
  check "inline wrap rows" (List.length lines >= 2);
  check "inline wrap first" (contains (List.hd lines) "   → Read");
  check "inline wrap continuation indent"
    (List.for_all
       (fun l -> String.length l < 5 || String.sub l 0 5 = "     ")
       (List.tl lines));
  check "inline wrap width"
    (List.for_all (fun l -> Tui.text_width l <= 30) lines);
  (* expanded error wraps in the same column *)
  let lines =
    Tui_message.tool_part_lines ~color:false ~width:30
      ~error_expanded:true
      (tool "read"
         (errored [ str "path" "a.ml" ]
            "a very long error message that must wrap somewhere"))
  in
  check "error wrap rows" (List.length lines >= 3);
  check "error wrap indent"
    (contains (join lines) "\n     ");

  (* --- Read loaded rows at paddingLeft 3 --- *)
  let text =
    join
      (render
         (tool "read"
            (completed
               ~metadata:
                 [ ("loaded", Message.Array [ Message.String "AGENTS.md" ]) ]
               [ str "path" "a.ml" ])))
  in
  check "read loaded indent" (contains text "\n   ↳ Loaded AGENTS.md");
  check "read loaded not 6" (not (contains text "\n      ↳ Loaded"));

  (* --- BlockTool gap=1: header, blank, body; diagnostics gap --- *)
  let lines =
    render
      (tool "write"
         (completed
            ~metadata:
              [
                ( "diagnostics",
                  Message.Object
                    [
                      ( "a.ml",
                        Message.Array
                          [
                            Message.Object
                              [
                                ("severity", Message.Int 1);
                                ( "range",
                                  Message.Object
                                    [
                                      ( "start",
                                        Message.Object
                                          [
                                            ("line", Message.Int 0);
                                            ("character", Message.Int 2);
                                          ] );
                                    ] );
                                ("message", Message.String "bad thing");
                              ];
                          ] );
                    ] );
              ]
            [ str "path" "a.ml"; str "content" "let x = 1" ]))
  in
  let text = join lines in
  check "write header" (contains text "# Wrote a.ml");
  check "write header gap"
    (contains text "# Wrote a.ml" && contains text "let x = 1");
  let idx needle =
    let rec go i = function
      | [] -> -1
      | l :: rest -> if contains l needle then i else go (i + 1) rest
    in
    go 0 lines
  in
  check "write gap after header" (idx "let x = 1" = idx "# Wrote" + 2);
  check "write diagnostics gap"
    (idx "Error [1:3] bad thing" = idx "let x = 1" + 2);

  (* --- BlockTool path header truncates as FilePath --- *)
  let text =
    join
      (render ~width:40
         (tool "write"
            (completed
               [
                 str "path" "src/deeply/nested/directory/structure/module.ml";
                 str "content" "x";
               ])))
  in
  check "write path ellipsis" (contains text "…");
  check "write path basename kept" (contains text "module.ml");

  (* --- Edit/Patch preparing headers spin, "# " stripped --- *)
  let text =
    join
      (render
         (tool "edit" (Message.Streaming { input = "{\"path\"" })))
  in
  check "edit preparing spinner"
    (contains text "Preparing edit…" && not (contains text "# Preparing"));
  let text =
    join
      (render
         (tool "apply_patch"
            (Message.Running
               {
                 input = [ str "patchText" "*** Update File: src/a.ml\n" ];
                 metadata = [];
                 data = None;
               })))
  in
  check "patching spinner row" (contains text "Patching src/a.ml");

  (* --- Question block: muted header via BlockTool, gap, wrap --- *)
  let lines =
    render ~width:40
      (tool "question"
         (completed
            ~metadata:
              [
                ( "answers",
                  Message.Array
                    [ Message.Array [ Message.String "a long answer here" ] ] );
              ]
            [
              ( "questions",
                Message.Array
                  [
                    Message.Object
                      [ str "question" "which option should we pick today?" ];
                  ] );
            ]))
  in
  check "question header gap"
    (contains (join lines) "# Questions"
    && List.length lines >= 6);

  (* --- reasoning header colors: collapsed full, open dim --- *)
  let reasoning =
    Message.Reasoning
      {
        text = "**Plan**\n\nbody";
        native = None;
        time_created = Some 1000L;
        time_completed = Some 2000L;
      }
  in
  let theme = Tui_theme.default in
  let warning = theme.Tui_theme.text_feedback_warning.base in
  let dim = Tui_theme.tint theme.Tui_theme.background_base warning 0.6 in
  let collapsed =
    join
      (Tui_message.reasoning_part_lines ~color:true ~thinking:Hide
         ~width:80 reasoning)
  in
  check "reasoning collapsed full warning"
    (contains collapsed
       (Tui_theme.style ~enabled:true ~fg:warning "+ Thought: Plan · 1.0s"));
  let open_ =
    join
      (Tui_message.reasoning_part_lines ~color:true ~thinking:Hide
         ~expanded:true ~width:80 reasoning)
  in
  check "reasoning open dim"
    (contains open_
       (Tui_theme.style ~enabled:true ~fg:dim "- Thought: 1.0s"));

  (* --- shell command char-wraps when collapsed --- *)
  let lines =
    render ~width:30
      (tool "bash"
         (completed
            [ str "command" "echo aaaa bbbb cccc dddd eeee ffff gggg" ]))
  in
  check "shell char wrap fills"
    (List.exists (fun l -> contains l "bbbb cccc") lines
    || List.exists (fun l -> Tui.text_width l >= 28) lines);

  (* --- shell message: empty command, spinner first line only --- *)
  let shell_msg command status =
    Message.Shell
      {
        base = Message.base ~id:"msg-shell" ~time_created:0L ();
        shellID = "sh1";
        command;
        status;
        exit = None;
        output = None;
        time_completed = None;
      }
  in
  let text =
    join
      (Tui_message.message_lines ~color:false ~width:80
         (shell_msg "" "killed"))
  in
  check "shell empty writing" (contains text "Writing command…");
  check "shell empty cancelled" (contains text "Command cancelled");
  let lines =
    Tui_message.message_lines ~color:false ~width:30
      (shell_msg "echo aaaa bbbb cccc dddd eeee" "running")
  in
  let spinner_rows =
    List.filter (fun l -> contains l "echo" || contains l "cccc") lines
  in
  check "shell running rows" (List.length spinner_rows >= 1);

  (* --- footer error wraps --- *)
  let assistant =
    Message.assistant ~agent:"build" ~finish:"stop"
      ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
      ~error:
        {
          Message.type_ = "unknown";
          message = "a very long provider error that should wrap nicely";
          status = None;
          retryAfterMs = None;
          response_body = None;
        }
      [ Message.Text { text = "hi"; native = None } ]
  in
  let lines = Tui_message.message_lines ~color:false ~width:30 assistant in
  check "footer error wrap"
    (List.for_all (fun l -> Tui.text_width l <= 30) lines
    && contains (join lines) "Error: a very long");

  (* --- NBSP-only text/reasoning/synthetic vanish (JS trim) --- *)
  let nbsp = "\u{00a0}\u{2003}" in
  let assistant =
    Message.assistant ~agent:"build" ~finish:"stop"
      ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
      [ Message.Text { text = nbsp; native = None } ]
  in
  let text =
    join (Tui_message.render_messages ~color:false ~width:80 [ assistant ])
  in
  check "nbsp text no body" (not (contains text nbsp));
  let synthetic =
    Message.synthetic ~description:nbsp "ignored"
  in
  let text =
    join (Tui_message.render_messages ~color:false ~width:80 [ synthetic ])
  in
  check "nbsp synthetic dropped" (not (contains text "◈"));

  print_endline "par296 ok"
