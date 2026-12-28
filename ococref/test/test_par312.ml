(* par312: transcript/tool/markdown rescan vs opencode v2.6.6 TS TUI
   (packages/tui/src/routes/session/{index,message-parts,rows}.tsx,
   util/tool-display.ts; read as text only). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par312: " ^ name)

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

let model : Message.model_ref = { providerID = "p"; id = "m"; variant = None }

(* --- routes/session/index.tsx SessionSwitchMessageV2: the previous
   agent shows only when truthy, so previous="" reads as no previous
   ("Switched agent to X", never "from  to X"). --- *)
let () =
  let lines =
    Tui_message.message_lines_flat ~color:false ~width:60
      (Message.AgentSelected
         { base = Message.base (); agent = "plan"; previous = Some "" })
    |> join
  in
  check "empty previous agent is no previous"
    (contains lines "Switched agent to Plan"
    && not (contains lines "Switched agent from"));
  let lines =
    Tui_message.message_lines_flat ~color:false ~width:60
      (Message.AgentSelected
         { base = Message.base (); agent = "plan"; previous = Some "build" })
    |> join
  in
  check "named previous agent still shows"
    (contains lines "Switched agent from Build to Plan")

(* --- routes/session/rows.ts reduceSessionRows: terminal is
   (finish && finish not in tool-calls/unknown) || error, so an
   empty finish is falsy and gets no assistant footer. --- *)
let () =
  let text_part = Message.Text { text = "hello"; native = None } in
  let lines finish =
    Tui_message.message_lines_flat ~color:false ~width:60
      (Message.assistant ~agent:"build" ~model ?finish [ text_part ])
    |> join
  in
  check "empty finish has no footer" (not (contains (lines (Some "")) "Build"));
  check "stop finish has footer" (contains (lines (Some "stop")) "Build");
  check "tool-calls finish has no footer"
    (not (contains (lines (Some "tool-calls")) "Build"))

(* --- routes/session/index.tsx Read: the range end prints only
   when input.limit is truthy; NaN (like 0/-0) is falsy, so
   limit=NaN shows ":1-" with no end line. --- *)
let () =
  let read input =
    Tui_message.tool_part_lines ~color:false ~width:60
      (tool "read" (completed input))
    |> join
  in
  let nan =
    read [ str "path" "a.txt"; ("limit", Message.Float Float.nan) ]
  in
  check "read NaN limit has no end" (contains nan ":1-" && not (contains nan ":1-0"));
  let neg_zero =
    read [ str "path" "a.txt"; ("limit", Message.Float (-0.)) ]
  in
  check "read -0 limit has no end" (contains neg_zero ":1-");
  let ten =
    read
      [
        str "path" "a.txt";
        ("offset", Message.Int 5);
        ("limit", Message.Int 10);
      ]
  in
  check "read range end" (contains ten ":5-14")

(* --- CommonMark HTML block: at most 3 spaces of indent. A
   4-indented <div> after a blank line is indented code (the
   4-space indent is stripped), and after a paragraph it is a lazy
   continuation, not a verbatim HTML block. --- *)
let () =
  let lines =
    Tui_message.markdown_lines ~color:false ~width:60
      "intro\n\n    <div>code</div>\n"
    |> join
  in
  check "4-indent html is indented code"
    (contains lines "<div>code</div>"
    && not (contains lines "    <div>code</div>"));
  let lines =
    Tui_message.markdown_lines ~color:false ~width:60
      "   <div>html</div>\nnext\n"
    |> join
  in
  check "3-indent html stays html block" (contains lines "<div>html</div>")

(* --- routes/session/index.tsx UserMessage: every skill/file entry
   chips; a missing skill name or a uri source without a uri renders
   an empty chip value instead of dropping the chip. --- *)
let () =
  let message =
    Message.user ~skills:[ Message.Object [] ]
      ~files:
        [
          Message.Object
            [
              str "mime" "text/plain";
              ( "source",
                Message.Object [ str "type" "uri" ] );
            ];
        ]
      "hi"
  in
  let lines = Tui_message.user_lines ~color:false ~width:60 message |> join in
  check "nameless skill still chips" (contains lines " skill ");
  check "uri-less file still chips" (contains lines " file ")
