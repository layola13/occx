(* par360: transcript/markdown/tool rescan vs opencode v2.6.6
   (cli-rs routes/session/tools/{generic,shell}.rs, read as text
   only; markdown rescanned, no further gap found there).

   Gaps fixed:
   - Generic tool details clickability (the toggle span) used
     the JS trim set while the details paint Rust-trims the
     output (par356): a U+FEFF-only output painted in the
     details but had no span to open them, and a U+0085-only
     output had a span opening details with no output row.
     generic.rs clickable is !shown_output(output).is_empty()
     over the same Rust-trimmed text.
   - A background shell call (completed, metadata status still
     running) with a shell ID showed its collapsed output;
     shell.rs output_text hides it until expanded.  Without a
     shell ID the printed output still shows.
   - The shell toggle span measured overflow over the call's
     content, but a stopped call's collapsed output comes from
     its error message ahead of the notice (shell.rs stopped),
     so a long stopped output collapsed with no span to expand
     it; and an empty shell ID still counts as a shell
     (clickable is shell.is_some()). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par360: " ^ name)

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

let text_content t = [ Message.ToolText { text = t } ]

let lines ?(expanded_keys = []) part =
  join
    (Tui_message.tool_part_lines ~color:false ~width:80 ~expanded_keys
       part)

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let span_keys part =
  let message =
    Message.assistant ~agent:"build" ~model ~time_completed:1L [ part ]
  in
  Tui_message.group_summary_spans ~color:false ~verbosity:Tui_message.High ~width:80 [ message ]
  |> List.map (fun (span : Tui_message.summary_span) -> span.span_key)

(* --- background shell output hidden while collapsed --- *)
let () =
  let bg metadata =
    tool "bash"
      (completed ~metadata:(Some metadata)
         ~content:(text_content "partial output")
         [ str "command" "sleep 100" ])
  in
  let with_id = bg [ str "status" "running"; str "shellID" "sh1" ] in
  check "bg collapsed hides output"
    (not (contains (lines with_id) "partial output"));
  check "bg collapsed keeps badge"
    (contains (lines with_id) "Background");
  check "bg expanded shows output"
    (contains
       (lines ~expanded_keys:[ "shell tool-1" ] with_id)
       "partial output");
  let no_id = bg [ str "status" "running" ] in
  check "bg without shell id shows output"
    (contains (lines no_id) "partial output");
  let done_shell =
    tool "bash"
      (completed
         ~metadata:(Some [ str "shellID" "sh1" ])
         ~content:(text_content "final output")
         [ str "command" "echo hi" ])
  in
  check "finished shell shows output"
    (contains (lines done_shell) "final output")

(* --- generic details span: Rust trim, as painted --- *)
let () =
  let nel = "\194\133" (* U+0085 *) in
  let bom = "\239\187\191" (* U+FEFF *) in
  let generic output =
    tool "custom_tool"
      (completed ~content:(text_content output) [])
  in
  check "generic bom-only output clickable"
    (List.mem "details tool-1" (span_keys (generic bom)));
  check "generic nel-only output not clickable"
    (not (List.mem "details tool-1" (span_keys (generic nel))));
  check "generic plain output clickable"
    (List.mem "details tool-1" (span_keys (generic "hello")));
  check "generic empty output not clickable"
    (not (List.mem "details tool-1" (span_keys (generic ""))));
  check "generic input still clickable"
    (List.mem "details tool-1"
       (span_keys
          (tool "custom_tool"
             (completed ~content:(text_content nel)
                [ str "arg" "v" ]))))

(* --- shell toggle span: stopped output, empty shell id --- *)
let () =
  let stopped output =
    tool "bash"
      (Message.Error
         {
           input = [ str "command" "seq 100" ];
           error =
             {
               Message.type_ = "x";
               message = output ^ "\nCommand cancelled";
               status = None;
               retryAfterMs = None;
               response_body = None;
             };
           content = None;
           metadata =
             Some
               [
                 ("interrupted", Message.Bool true);
                 str "notice" "Command cancelled";
               ];
         })
  in
  let long =
    String.concat "\n"
      (List.init 20 (fun i -> "line" ^ string_of_int i))
  in
  check "stopped long output collapses in paint"
    (contains (lines (stopped long)) "earlier lines");
  check "stopped long output has toggle span"
    (List.mem "shell tool-1" (span_keys (stopped long)));
  check "stopped short output has no toggle span"
    (not (List.mem "shell tool-1" (span_keys (stopped "one line"))));
  let empty_id =
    tool "bash"
      (completed
         ~metadata:(Some [ str "shellID" "" ])
         ~content:(text_content "out")
         [ str "command" "echo hi" ])
  in
  check "empty shell id still clickable"
    (List.mem "shell tool-1" (span_keys empty_id));
  let no_id =
    tool "bash"
      (completed ~content:(text_content "out")
         [ str "command" "echo hi" ])
  in
  check "short shell without id not clickable"
    (not (List.mem "shell tool-1" (span_keys no_id)))

(* --- markdown sanity: unchanged rendering --- *)
let () =
  let md text = Tui_message.markdown_lines ~color:false ~width:80 text in
  check "md list" (md "- a\n  - b\n- c" = [ "- a"; "  - b"; "- c" ]);
  check "md link" (md "[docs](/url)" = [ "docs (/url)" ]);
  check "md heading" (md "# Title" = [ "Title" ]);
  print_endline "test_par360 ok"
