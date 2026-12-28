(* par364: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts}.tsx, the shipped
   surface, cross-checked against cli-rs routes/session/tools;
   read as text only).  Where TS and cli-rs deviate (read loaded
   indent, synthetic subagent heading, JS vs Rust trim) the TS
   behavior already in place stands.

   Gaps fixed, all span-vs-paint or container-opener mismatches:
   - The tool toggle span's failed check read the raw error
     while the paint ANSI-strips it first (InlineTool): an
     ANSI-only error had an error span on a row that is not
     failed, and a denied phrase split by ANSI codes had one
     on a denied (struck-through) row.
   - The shell toggle span measured collapse overflow over the
     raw workdir, but the painted prefix formats it (relative
     to the session directory): a long absolute workdir under
     the session directory collapsed in the span only.
   - The shell toggle span required a non-empty command, but
     ShellDisplay collapses the output with input "" then, so
     a long output alone is expandable.
   - A subagent call whose child still runs hides its error in
     the paint, but still carried an error span; the span
     cache key also ignored the running set.
   - A thematic break opening a list item ("- ***", "- ___",
     "1. ***") rendered as literal marker text instead of a
     rule in the item column, like a heading/quote opener. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par364: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"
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

let completed ?(metadata = None) ?(content = []) input =
  Message.Completed { input; content; metadata }

let errored ?(metadata = None) ?(content = None) input message =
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
      content;
      metadata;
    }

let text_content t = [ Message.ToolText { text = t } ]

let lines ?(expanded_keys = []) ?directory part =
  join
    (Tui_message.tool_part_lines ~color:false ~width:80 ~expanded_keys
       ?directory part)

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let span_keys ?directory ?(subagent_running = []) part =
  let message =
    Message.assistant ~agent:"build" ~model ~time_completed:1L [ part ]
  in
  Tui_message.group_summary_spans ~color:false
    ~verbosity:Tui_message.High ~width:80 ?directory ~subagent_running
    [ message ]
  |> List.map (fun (span : Tui_message.summary_span) -> span.span_key)

(* --- error span: ANSI-stripped, as painted --- *)
let () =
  let esc = "\027[31m" and reset = "\027[0m" in
  let read_error message =
    tool "read" (errored [ str "path" "a.ml" ] message)
  in
  check "ansi-only error has no error span"
    (not
       (List.mem "error tool-1"
          (span_keys (read_error (esc ^ reset)))));
  check "ansi-split denied has no error span"
    (not
       (List.mem "error tool-1"
          (span_keys
             (read_error ("rejected " ^ esc ^ "permission" ^ reset)))));
  check "plain error keeps error span"
    (List.mem "error tool-1" (span_keys (read_error "boom")));
  check "ansi-wrapped error keeps error span"
    (List.mem "error tool-1"
       (span_keys (read_error (esc ^ "boom" ^ reset))));
  check "denied error has no error span"
    (not
       (List.mem "error tool-1"
          (span_keys (read_error "user dismissed the question"))))

(* --- shell span: formatted workdir, empty command --- *)
let () =
  let long_dir = "/tmp/" ^ String.make 160 'd' in
  let shell input content =
    tool "bash" (completed ~content input)
  in
  let in_dir =
    shell
      [ str "command" "echo hi"; str "workdir" (long_dir ^ "/sub") ]
      (text_content "out")
  in
  check "painted workdir is relative"
    (contains (lines ~directory:long_dir in_dir) "$ cd sub && echo hi");
  check "formatted workdir does not overflow the span"
    (not
       (List.mem "shell tool-1"
          (span_keys ~directory:long_dir in_dir)));
  let long_command =
    shell
      [
        str "command" (String.make 200 'x');
        str "workdir" (long_dir ^ "/sub");
      ]
      (text_content "out")
  in
  check "long command still has toggle span"
    (List.mem "shell tool-1"
       (span_keys ~directory:long_dir long_command));
  let long_output =
    join (List.init 20 (fun i -> "line" ^ string_of_int i))
  in
  let no_command =
    shell [] (text_content long_output)
  in
  check "empty command paints writing"
    (contains (lines no_command) "Writing command");
  check "empty command long output has toggle span"
    (List.mem "shell tool-1" (span_keys no_command));
  let empty_command =
    shell [ str "command" "" ] (text_content long_output)
  in
  check "blank command long output has toggle span"
    (List.mem "shell tool-1" (span_keys empty_command));
  let short_no_command = shell [] (text_content "out") in
  check "empty command short output has no toggle span"
    (not (List.mem "shell tool-1" (span_keys short_no_command)))

(* --- subagent span: error hidden while the child runs --- *)
let () =
  let subagent =
    tool "task"
      (errored
         ~metadata:(Some [ str "sessionID" "ses_child" ])
         [ str "description" "find it" ] "child failed")
  in
  check "failed subagent has error span"
    (List.mem "error tool-1" (span_keys subagent));
  check "running child suppresses the error span"
    (not
       (List.mem "error tool-1"
          (span_keys ~subagent_running:[ "ses_child" ] subagent)));
  check "other running child keeps the error span"
    (List.mem "error tool-1"
       (span_keys ~subagent_running:[ "ses_other" ] subagent))

(* --- markdown: thematic break opening a list item --- *)
let () =
  let md text = Tui_message.markdown_lines ~color:false ~width:80 text in
  let rule width = String.concat "" (List.init width (fun _ -> "─")) in
  check "list hr stars"
    (md "- ***\n- b" = [ "- " ^ rule 78; "- b" ]);
  check "list hr underscores"
    (md "- ___\n- b" = [ "- " ^ rule 78; "- b" ]);
  check "ordered hr"
    (md "1. ***\n2. b" = [ "1. " ^ rule 77; "2. b" ]);
  check "list hr dashes is a whole-line rule"
    (md "- ---\n- b" = [ rule 80; "- b" ]);
  check "quote hr unchanged"
    (md "> ***" = [ "│ " ^ rule 78 ]);
  check "plain item unchanged" (md "- a\n- b" = [ "- a"; "- b" ]);
  print_endline "test_par364 ok"
