(* par278: markdown / tool-display / transcript rendering rescan
   against v2.6.6 (packages/tui TS, read as text only). Gaps fixed:
   - inline markdown: a trailing "***"/"___" read one byte past
     the end of the text (the i+3 bound check came after the
     is_space probe), crashing the transcript render.
   - generic/execute summaries + shell-completion description:
     JS replace(/\s+/g," ") collapses the full Unicode \s set
     (VT/FF/NBSP/U+2000-200A/LS/PS/ideographic/BOM), not just
     space/tab/LF/CR.
   - fitExecuteCallSummary: URL.parse rejects a non-numeric or
     >65535 port, so such a value is never URL-shortened.
   - model-switched row: util/model.ts switchLabel with the
     catalog display name (variant parenthesised, "default" and
     "" suppressed), not always provider/id/variant.
   - user message chips: flexWrap row with gap 1 and paddingTop 1
     above each skill/file group, chips packing side by side. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par278: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let join lines = String.concat "\n" lines
let md ?(width = 60) t = join (Tui_message.markdown_lines ~color:false ~width t)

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

let str k v = (k, Message.String v)

let () =
  (* --- trailing *** / ___ must not crash or vanish --- *)
  check "trailing stars" (contains (md "done ***") "***");
  check "heading stars" (contains (md "# ***") "***");
  check "trailing underscores" (contains (md "done ___") "___");
  check "list stars" (contains (md "- ***") "***");
  check "strong emphasis still renders"
    (contains (md "***bold*** and **b**") "bold");

  (* --- JS \s collapse in generic summary --- *)
  let render part =
    join (Tui_message.tool_part_lines ~color:false ~width:80 part)
  in
  let text =
    render
      (tool "plugin_tool"
         (completed [ str "q" "a\011b\012c\u{00a0}d\u{3000}e" ]))
  in
  check "generic summary collapses JS whitespace"
    (contains text "[q=a b c d e]");
  let text =
    render
      (tool "plugin_tool" (completed [ str "q" "\u{feff}x\u{2028}" ]))
  in
  check "generic summary lead/trail space kept"
    (contains text "[q= x ]");

  (* --- execute summary: invalid port is not a URL --- *)
  let execute_with_url url =
    let calls =
      Message.Array
        [
          Message.Object
            [
              str "tool" "fetch";
              str "status" "completed";
              ( "input",
                Message.Object [ str "url" url ] );
            ];
        ]
    in
    render
      (tool "execute"
         (completed ~metadata:(Some [ ("toolCalls", calls) ]) []))
  in
  let bad = "https://example.com:99999/a/b/c/report.json" in
  check "bad port not shortened" (contains (execute_with_url bad) bad);
  let bad2 = "https://example.com:abc/a/b/c/report.json" in
  check "non-numeric port not shortened"
    (contains (execute_with_url bad2) bad2);
  let good = "https://example.com:8443/a/b/c/report.json" in
  check "good port still shortened at narrow width"
    (contains
       (join
          (Tui_message.tool_part_lines ~color:false ~width:50
             (tool "execute"
                (completed
                   ~metadata:
                     (Some
                        [
                          ( "toolCalls",
                            Message.Array
                              [
                                Message.Object
                                  [
                                    str "tool" "fetch";
                                    str "status" "completed";
                                    ( "input",
                                      Message.Object [ str "url" good ] );
                                  ];
                              ] );
                        ])
                   []))))
       "example.com:8443");

  (* --- model-switched switchLabel --- *)
  let names = [ ("anthropic", "sonnet", "Claude Sonnet") ] in
  let switched ?previous model =
    join
      (Tui_message.message_lines ~color:false ~width:80 ~model_names:names
         (Message.model_selected ?previous model))
  in
  let model variant : Message.model_ref =
    { id = "sonnet"; providerID = "anthropic"; variant }
  in
  check "catalog name"
    (contains (switched (model None)) "Switched model to Claude Sonnet");
  check "catalog name + variant"
    (contains (switched (model (Some "high")))
       "Switched model to Claude Sonnet (high)");
  check "default variant suppressed"
    (contains (switched (model (Some "default")))
       "Switched model to Claude Sonnet"
    && not (contains (switched (model (Some "default"))) "(default)"));
  check "empty variant suppressed"
    (not (contains (switched (model (Some ""))) "()"));
  check "unknown model reference"
    (contains
       (switched
          ({ id = "gone"; providerID = "removed"; variant = Some "high" }
            : Message.model_ref))
       "Switched model to removed/gone/high");
  check "variant switch"
    (contains
       (switched ~previous:(model None) (model (Some "high")))
       "Switched variant to high");

  (* --- user chips pack in a row, blank above the group --- *)
  let user =
    Message.user
      ~skills:
        [
          Message.Object [ str "name" "review" ];
          Message.Object [ str "name" "test" ];
        ]
      ~files:
        [
          Message.Object
            [ str "mime" "text/plain"; str "name" "a.txt" ];
          Message.Object
            [ str "mime" "application/x-directory"; str "name" "src" ];
        ]
      "hello"
  in
  let lines = Tui_message.message_lines ~color:false ~width:80 user in
  let text = join lines in
  check "skill chips share a row"
    (contains text " skill  review   skill  test ");
  check "file chips share a row"
    (contains text " file  a.txt   dir  src ");
  (* blank, text, blank, skills, blank, files, blank *)
  check "chip groups have paddingTop blank" (List.length lines = 7);
  (* narrow width wraps chips onto separate rows *)
  let narrow = Tui_message.message_lines ~color:false ~width:24 user in
  check "chips wrap when narrow" (List.length narrow > 7);
  print_endline "par278 ok"
