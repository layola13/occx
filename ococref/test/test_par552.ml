(* par552: transcript rescan vs opencode v2.6.6 (source read as
   text only, never compiled or run: TS TUI
   component/media/{tile,seek-bar}.tsx, context/thinking.ts,
   routes/session/{index,message-parts}.tsx,
   util/tool-display.ts).

   No provable gap found; the edges probed are pinned below:
   - media formatDuration rounds half up before clamping at 0
     (59.5 -> "1:00", 3599.5 -> "1:00:00", hour form pads the
     minutes:seconds clock to 5), formatTimecode floors first,
     posterTime is 0 under 3s then 10% capped at 30s.
   - reasoningContent strips only the first [REDACTED];
     reasoningSummary's title block may stand alone at end of
     text, a whitespace-only title trims to "" (falsy in the
     header, so no title shows, but the block still drops), and
     CRLF blank lines close it.
   - Glob's count 0 is falsy under <Show when={finiteNumber}>,
     so no "(0 matches)" (the trailing space after the pattern
     stays); count 1 reads "(1 match)" after the in-path.
   - Read range: offset 0 falls back to 1 (|| 1), a missing or
     0 limit leaves the end open ("5-", "1-").
   - Skill name prefers metadata.name over input.id; Question
     with metadata.answers = [] still takes the "# Questions"
     block branch (an empty array is truthy) with "(no answer)".
   - subagentModelLabel splits on "#" and keeps only the first
     variant segment ("p/m#v#extra" -> "p/m (v)").
   - GenericTool summary keeps primitive entries only and
     collapses whitespace runs.
   - Markdown: grid table honors column alignment, task items
     normalize [X] to [x], ATX closing hashes conceal, single
     tilde strikes, www/email autolinks keep their text, an
     image shows its alt, a link title drops in rendered mode.
   - AssistantFooter: model shows from terminal width 28,
     duration shows below 28 or from 36 (so 28..35 is
     model-only). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par552: " ^ name)

let str k v = (k, Message.String v)

let tool name state =
  Message.Tool
    { id = "t"; name; executed = None; native = None; state;
      time_created = 0L; time_ran = None; time_completed = None }

let completed ?metadata input =
  Message.Completed { input; content = []; metadata }

let tool_lines part = Tui_message.tool_part_lines ~color:false ~width:80 part

let trimmed lines = List.map String.trim lines

(* --- media pure functions --- *)

let () =
  let fmt = Tui_screens.media_format_duration in
  check "duration 0" (fmt 0. = "0:00");
  check "duration rounds down" (fmt 0.4 = "0:00");
  check "duration rounds half up" (fmt 0.5 = "0:01");
  check "duration 59.5 carries" (fmt 59.5 = "1:00");
  check "duration 60" (fmt 60. = "1:00");
  check "duration 3599.5 carries to hour" (fmt 3599.5 = "1:00:00");
  check "duration hour pads clock" (fmt 3661. = "1:01:01");
  check "duration 10h" (fmt 36000. = "10:00:00");
  check "duration negative clamps" (fmt (-5.) = "0:00");
  let tc = Tui_screens.media_format_timecode in
  check "timecode floors" (tc 59.9 = "0:59");
  check "timecode hour" (tc 3600.9 = "1:00:00");
  check "timecode negative clamps" (tc (-1.) = "0:00");
  let poster = Tui_screens.media_poster_time in
  check "poster under 3s" (poster 2.99 = 0.);
  check "poster at 3s" (abs_float (poster 3. -. 0.3) < 1e-9);
  check "poster 10 percent" (poster 100. = 10.);
  check "poster cap at 300s" (poster 300. = 30.);
  check "poster cap beyond" (poster 1000. = 30.)

(* --- reasoning --- *)

let () =
  check "only first redacted stripped"
    (Tui_message.reasoning_content "[REDACTED] x [REDACTED] y"
     = "x [REDACTED] y");
  check "summary title only"
    (Tui_message.reasoning_summary "**T**" = (Some "T", ""));
  check "summary whitespace title drops block, no title"
    (Tui_message.reasoning_summary "**  **\n\nbody" = (None, "body"));
  check "summary crlf blank line"
    (Tui_message.reasoning_summary "**T**\r\n\r\nbody  \n"
     = (Some "T", "body"))

(* --- tool rows --- *)

let () =
  check "glob count 0 hidden, trailing space stays"
    (tool_lines
       (tool "glob"
          (completed ~metadata:[ ("count", Message.Int 0) ]
             [ str "pattern" "*.ml" ]))
     = [ "   \u{2731} Glob \"*.ml\" " ]);
  check "glob count 1 with path"
    (tool_lines
       (tool "glob"
          (completed ~metadata:[ ("count", Message.Int 1) ]
             [ str "pattern" "*.ml"; str "path" "src" ]))
     = [ "   \u{2731} Glob \"*.ml\" in src (1 match)" ]);
  check "read offset 0 limit 10"
    (tool_lines
       (tool "read"
          (completed
             [ str "path" "a.txt"; ("offset", Message.Int 0);
               ("limit", Message.Int 10) ]))
     = [ "   \u{2192} Read a.txt:1-10" ]);
  check "read offset only, open end"
    (tool_lines
       (tool "read"
          (completed [ str "path" "a.txt"; ("offset", Message.Int 5) ]))
     = [ "   \u{2192} Read a.txt:5-" ]);
  check "read limit 0, open end from 1"
    (tool_lines
       (tool "read"
          (completed [ str "path" "a.txt"; ("limit", Message.Int 0) ]))
     = [ "   \u{2192} Read a.txt:1-" ]);
  check "skill metadata name wins"
    (tool_lines
       (tool "skill"
          (completed ~metadata:[ str "name" "meta-name" ]
             [ str "id" "input-id" ]))
     = [ "   \u{2192} Skill \"meta-name\"" ]);
  check "question empty answers still block"
    (trimmed
       (tool_lines
          (tool "question"
             (completed ~metadata:[ ("answers", Message.Array []) ]
                [ ( "questions",
                    Message.Array
                      [ Message.Object [ str "question" "Q1?" ] ] ) ])))
     = [ "\u{2503}"; "\u{2503}  # Questions"; "\u{2503}";
         "\u{2503}  Q1?"; "\u{2503}  (no answer)"; "\u{2503}" ]);
  check "subagent label first variant segment"
    (Tui_message.subagent_model_label (Some "p/m#v#extra") []
     = Some "p/m (v)");
  check "generic summary primitives only, whitespace collapsed"
    (tool_lines
       (tool "frobnicate"
          (completed
             [ str "a" "x  y"; ("b", Message.Int 3);
               ("c", Message.Bool true);
               ("d", Message.Object [ str "e" "f" ]) ]))
     = [ "   \u{2713} frobnicate [a=x y, b=3, c=true]" ])

(* --- markdown --- *)

let md text =
  trimmed
    (Tui_message.text_part_lines ~color:false ~width:80 ~message_id:"m"
       ~part_id:"text:0" text)

let () =
  let table = md "| a | b |\n| :- | -: |\n| 1 | 22 |" in
  check "table grid rows" (List.length table = 5);
  check "table header/body alignment"
    (match table with
     | _ :: header :: _ :: body :: _ ->
         let starts s prefix =
           String.length s >= String.length prefix
           && String.sub s 0 (String.length prefix) = prefix
         in
         let ends s suffix =
           String.length s >= String.length suffix
           && String.sub s
                (String.length s - String.length suffix)
                (String.length suffix)
              = suffix
         in
         starts header "\u{2502} a" && ends header "b \u{2502}"
         && starts body "\u{2502} 1" && ends body "22 \u{2502}"
     | _ -> false);
  check "task items normalize X"
    (md "- [ ] todo\n- [x] done\n- [X] Done2"
     = [ "- [ ] todo"; "- [x] done"; "- [x] Done2" ]);
  check "heading closing hashes conceal"
    (md "## Title ##\n\ntext" = [ "Title"; ""; "text" ]);
  check "single and double tilde strike"
    (md "a ~one~ b ~~two~~ c" = [ "a one b two c" ]);
  check "www and email autolink text intact"
    (md "see www.example.com/x and a@b.co"
     = [ "see www.example.com/x and a@b.co" ]);
  check "image alt only" (md "![alt text](/img.png) end" = [ "alt text end" ]);
  check "link title dropped rendered"
    (md "[label](/url \"the title\") end" = [ "label (/url) end" ])

(* --- assistant footer widths --- *)

let () =
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let assistant =
    Message.assistant ~agent:"build" ~model ~finish:"stop"
      ~time_created:0L ~time_completed:2500L
      [ Message.Text { text = "hi"; native = None } ]
  in
  let footer width =
    trimmed
      (Tui_message.assistant_footer_lines ~color:false ~width
         ~duration:2500 assistant)
  in
  check "footer w27 duration, no model" (footer 27 = [ "Build \u{b7} 2.5s" ]);
  check "footer w28 model, no duration" (footer 28 = [ "Build \u{b7} p/m" ]);
  check "footer w35 model, no duration" (footer 35 = [ "Build \u{b7} p/m" ]);
  check "footer w36 model and duration"
    (footer 36 = [ "Build \u{b7} p/m \u{b7} 2.5s" ]);
  print_endline "par552 ok"
