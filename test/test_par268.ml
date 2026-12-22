(* par268: transcript/tool rendering deep scan vs opencode v2.6.6
   (routes/session/{messages,tools}, ui/{markdown,locale,tool_info}.rs):
   markdown entities/strikethrough/flanking, reasoning summary +
   header colors, tool folding (error/details/shell/execute-call
   disclosure), path formatting, JS number formatting, block-tool
   error rows, synthetic subagent heading, structured-error text. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par268: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"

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

let completed ?metadata:(metadata : (string * Message.json) list option) ?(content = []) input =
  Message.Completed { input; content; metadata }

let errored ?metadata:(metadata : (string * Message.json) list option) ?content input message =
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

let lines part =
  Tui_message.tool_part_lines ~color:false ~width:80 part |> join

let () =
  (* --- reasoning summary (reasoning.rs summary) --- *)
  let title text = fst (Tui_message.reasoning_summary text) in
  check "summary plain" (title "**Plan**\n\nbody" = Some "Plan");
  check "summary crlf mix" (title "**Plan**\n\r\nbody" = Some "Plan");
  check "summary crlf mix 2" (title "**Plan**\r\n\nbody" = Some "Plan");
  check "summary star in title" (title "**a*b**\n\nbody" = None);
  check "summary no blank" (title "**Plan** body" = None);
  check "summary empty title" (title "****\n\nbody" = None);
  check "summary only title" (title "**Plan**" = Some "Plan");

  (* --- reasoning header colors/duration --- *)
  let reasoning =
    Message.Reasoning
      {
        text = "**Plan**\n\nbody";
        native = None;
        time_created = Some 1000L;
        time_completed = Some 1000L;
      }
  in
  let collapsed =
    Tui_message.reasoning_part_lines ~color:false ~thinking:Hide ~width:80
      reasoning
  in
  check "reasoning collapsed duration 0ms"
    (collapsed = [ "   + Thought: Plan · 0ms" ]);
  let theme = Tui_theme.default in
  let warning = theme.Tui_theme.text_feedback_warning.base in
  let dim = Tui_theme.tint theme.Tui_theme.background_base warning 0.6 in
  let collapsed_color =
    Tui_message.reasoning_part_lines ~color:true ~thinking:Hide ~width:80
      reasoning
    |> join
  in
  (* message-parts.tsx ReasoningHeader: collapsed hide-mode is
     full warning, open is warning at 0.6 (par296) *)
  check "reasoning collapsed warning"
    (contains collapsed_color
       (Tui_theme.style ~enabled:true ~fg:warning "+ Thought: Plan · 0ms"));
  let open_color =
    Tui_message.reasoning_part_lines ~color:true ~thinking:Hide
      ~expanded:true ~width:80 reasoning
    |> join
  in
  check "reasoning open dim"
    (contains open_color
       (Tui_theme.style ~enabled:true ~fg:dim "- Thought: 0ms"));

  (* --- markdown --- *)
  let md text =
    Tui_message.markdown_lines ~color:false ~width:80 text |> join
  in
  check "entity nbsp" (md "a&nbsp;b" = "a\u{00a0}b");
  check "entity numeric" (md "&#169; &#x41; &#0;" = "\u{00a9} A \u{FFFD}");
  check "entity named" (md "&copy;&hellip;" = "\u{00a9}\u{2026}");
  check "entity unknown literal" (md "&nope;" = "&nope;");
  check "intraword __ literal" (md "a__b__c" = "a__b__c");
  check "strong __" (md "__b__" = "b");
  check "heading tab closing" (md "# Title\t#" = "Title");
  check "fence 4-indent no close"
    (md "```\ncode\n    ```\nmore\n```" = "code\n    ```\nmore");
  let strike =
    Tui_message.markdown_lines ~color:true ~width:80 "~~gone~~" |> join
  in
  check "strikethrough attribute" (contains strike "\027[9" || contains strike ";9m" || contains strike "[9m");

  (* --- inline tool failed/pending + error strip --- *)
  let glob_empty_error =
    tool "glob"
      (errored
         [ ("pattern", Message.String "") ]
         "")
  in
  check "empty error not failed"
    (contains (lines glob_empty_error) "Finding files");
  let glob_error =
    tool "glob"
      (errored
         [ ("pattern", Message.String "x") ]
         "\027[31mboom\027[0m")
  in
  let expanded =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~expanded_keys:[ "error tool-1" ] glob_error
    |> join
  in
  check "error expanded stripped"
    (contains expanded "\n     boom" && not (contains expanded "\027"));

  (* --- read: range JS numbers, loaded indent, path format --- *)
  let read =
    tool "read"
      (completed
         ~metadata:
           [ ("loaded", Message.Array [ Message.String "/proj/AGENTS.md" ]) ]
         [
           ("path", Message.String "/proj/src/a.ml");
           ("offset", Message.Float 1.5);
           ("limit", Message.Float 2.5);
         ])
  in
  let read_lines =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~directory:"/proj" read
    |> join
  in
  check "read path+range" (contains read_lines "Read src/a.ml:1.5-3");
  check "read loaded indent"
    (contains read_lines "\n   ↳ Loaded AGENTS.md");

  (* --- glob count JS number + path format --- *)
  let glob =
    tool "glob"
      (completed
         ~metadata:[ ("count", Message.Float 2.5) ]
         [
           ("pattern", Message.String "*.ml");
           ("path", Message.String "/proj/src");
         ])
  in
  check "glob count/path"
    (contains
       (Tui_message.tool_part_lines ~color:false ~width:80
          ~directory:"/proj" glob
       |> join)
       "Glob \"*.ml\" in src (2.5 matches)");

  (* --- change counts JS numbers --- *)
  check "change counts fractional"
    (Tui_message.change_counts 2.5 1. = Some "+2.5 -1 lines");
  check "subagent empty model"
    (Tui_message.subagent_model_label (Some "") [] = None);

  (* --- generic expanded details --- *)
  let generic =
    tool "frobnicate"
      (completed
         ~content:
           [ Message.ToolText { text = "\027[32mout\027[0m" } ]
         [
           ("count", Message.Float 1.50);
           ("opts", Message.Object [ ("a", Message.Int 1) ]);
         ])
  in
  check "generic summary js number"
    (contains (lines generic) "frobnicate [count=1.5]");
  let generic_open =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~expanded_keys:[ "details tool-1" ] generic
    |> join
  in
  check "generic details input"
    (contains generic_open "\n     count: 1.5");
  check "generic details pretty"
    (contains generic_open "opts: {" && contains generic_open "\"a\": 1");
  check "generic details output"
    (contains generic_open "\n     output: out"
    && not (contains generic_open "\027"));

  (* --- shell expanded shows full output --- *)
  let many = List.init 15 (fun i -> "line" ^ string_of_int i) in
  let shell =
    tool "shell"
      (completed
         ~content:
           [ Message.ToolText { text = String.concat "\n" many } ]
         [ ("command", Message.String "seq 15") ])
  in
  check "shell collapsed hides middle"
    (not (contains (lines shell) "line7"));
  let shell_open =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~expanded_keys:[ "shell tool-1" ] shell
    |> join
  in
  check "shell expanded full" (contains shell_open "line7");
  (* shell toggle span exists on overflow *)
  let assistant =
    Message.assistant ~id:"msg-1" ~agent:"build"
      ~model:{ Message.id = "m"; providerID = "p"; variant = None }
      [ shell ]
  in
  let rows =
    Tui_message.group_summary_rows ~color:false ~verbosity:Tui_message.High ~width:80 [ assistant ]
  in
  check "shell toggle rows"
    (List.exists (fun (key, _) -> key = "shell tool-1") rows);

  (* --- execute: error status icon + call details --- *)
  let execute =
    tool "execute"
      (errored
         ~metadata:[
                ( "toolCalls",
                  Message.Array
                    [
                      Message.Object
                        [
                          ("tool", Message.String "read");
                          ("status", Message.String "completed");
                          ( "input",
                            Message.Object
                              [ ("path", Message.String "a.ml") ] );
                        ];
                    ] );
              ]
         [] "")
  in
  check "execute error icon" (contains (lines execute) "✗ execute");
  let execute_open =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~expanded_keys:[ "execute tool-1 0" ] execute
    |> join
  in
  check "execute call expanded"
    (contains execute_open "› read\n"
    && contains execute_open "┃ path: a.ml");

  (* --- block tool error rows --- *)
  let edit =
    tool "edit"
      (errored [ ("path", Message.String "/proj/a.ml") ] "edit blew up")
  in
  check "edit error row"
    (contains
       (Tui_message.tool_part_lines ~color:false ~width:80
          ~directory:"/proj" edit
       |> join)
       "← Edit a.ml"
    && contains (lines edit) "edit blew up");
  let patch =
    tool "patch"
      (errored
         [ ("patchText", Message.String "*** Update File: a.ml\n@@") ]
         "patch blew up")
  in
  check "patch error row"
    (contains (lines patch) "# Patch failed"
    && contains (lines patch) "patch blew up");
  let question =
    tool "question"
      (errored
         ~metadata:[ ("answers", Message.Array []) ]
         [
           ( "questions",
             Message.Array
               [
                 Message.Object
                   [ ("question", Message.String "Which?") ];
               ] );
         ]
         "question blew up")
  in
  check "question error row" (contains (lines question) "question blew up");

  (* --- synthetic subagent heading --- *)
  let synthetic state =
    Message.synthetic
      ~metadata:
        [
          ("source", Message.String "subagent");
          ("state", Message.String state);
          ("agent", Message.String "explore");
        ]
      ~description:"find the bug" "report"
  in
  let synth_lines state =
    Tui_message.message_lines ~color:false ~width:80 (synthetic state)
    |> join
  in
  check "synthetic subagent done"
    (contains (synth_lines "completed") "↳ Explore finished · find the bug");
  check "synthetic subagent error"
    (contains (synth_lines "error") "! Explore failed · find the bug");
  check "synthetic subagent other"
    (contains (synth_lines "cancelled") "! Explore cancelled · find the bug");

  (* --- structured error empty message --- *)
  let idle =
    Message.idle
      ~error:
        {
          Message.type_ = "provider.unknown";
          message = "";
          status = Some 500;
          retryAfterMs = None;
          response_body = None;
        }
      "idle"
  in
  let idle_lines =
    Tui_message.message_lines ~color:false ~width:80 idle |> join
  in
  check "empty error pretty json"
    (contains idle_lines "\"type\": \"provider.unknown\""
    && contains idle_lines "\"status\": 500");

  print_endline "par268 ok"
