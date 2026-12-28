(* par376: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   util/tool-display.ts; original read as text only, markdown
   follows the CommonMark/GFM engine OpenTUI ships).

   Gaps fixed:
   - A spaced thematic break ("- - -" / "* * *") followed by a
     paragraph line rendered as a list item swallowing that line
     ("- - - more"); the thematic break wins over the list
     reading of the same line, as it already did standalone and
     in list_block_content.
   - Generic/execute expanded details: a multiline value (pretty
     JSON, a string with newlines) lost the value-column indent
     on every line after the first, because wrap_styled treats
     '\n' as a word character.  The original value <text> sits in
     the column right of "key: ", so all its lines align there.
   - Execute row color: metadata.error with a completed call
     showed the "✗" icon in muted; Execute passes
     color=error.base whenever hasRuntimeError, so the row (and
     its spinner while loading) is error-colored.
   - TurnTokenUsage expanded table: column padding measured
     bytes, so the "—" cache-hit cell (3 bytes, 1 cell) was not
     padded to the Hit column width and the Total column shifted.
   - ATX heading in markdown source mode was reconstructed as
     "# " ^ trimmed heading, dropping the indent, extra spaces
     and the closing sequence; conceal=false shows the source
     line verbatim. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par376: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"

let md ?(width = 80) ?(mode = Tui_message.Rendered) text =
  Tui_message.markdown_lines ~color:false ~width ~mode text

let str k v = (k, Message.String v)
let bool k v = (k, Message.Bool v)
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

let running ?(metadata = []) input =
  Message.Running { input; metadata; data = None }

let render ?(color = false) ?(width = 60) ?(expanded = []) part =
  Tui_message.tool_part_lines ~color ~width ~animations:false
    ~expanded_keys:expanded part

(* --- spaced thematic break wins over list reading --- *)
let () =
  let rule = String.concat "" (List.init 80 (fun _ -> "─")) in
  check "dash rule after para"
    (md "para\n- - -\nmore" = [ "para"; rule; "more" ]);
  check "star rule after para"
    (md "para\n* * *\nmore" = [ "para"; rule; "more" ]);
  check "dash rule standalone with following para"
    (md "- - -\nmore" = [ rule; "more" ]);
  check "star rule standalone with following para"
    (md "* * *\nmore" = [ rule; "more" ]);
  check "plain list item unchanged"
    (md "- a\nmore" = [ "- a more" ]);
  check "nested dash item unchanged"
    (md "- - a\nmore" = [ "- - a more" ])

(* --- generic/execute detail multiline indent --- *)
let () =
  let lines =
    render ~expanded:[ "details tool-1" ]
      (tool "mytool"
         (completed
            [
              str "a" "line1\nline2";
              arr "d" [ Message.Int 1; Message.Int 2 ];
            ]
            ~content:[ Message.ToolText { text = "out1\nout2" } ]))
  in
  check "generic detail string lines align"
    (List.mem "     a: line1" lines && List.mem "        line2" lines);
  check "generic detail json lines align"
    (List.mem "     d: [" lines
    && List.mem "          1," lines
    && List.mem "          2" lines
    && List.mem "        ]" lines);
  check "generic detail output lines align"
    (List.mem "     output: out1" lines
    && List.mem "             out2" lines);
  let lines =
    render ~expanded:[ "execute tool-1 0" ]
      (tool "execute"
         (completed []
            ~metadata:
              (Some
                 [
                   arr "toolCalls"
                     [
                       obj
                         [
                           str "tool" "read";
                           str "status" "completed";
                           ( "input",
                             obj
                               [
                                 str "path" "a.ml";
                                 arr "range" [ Message.Int 1 ];
                               ] );
                         ];
                     ];
                 ])))
  in
  check "execute detail json lines align"
    (List.exists (fun l -> contains l "┃ range: [") lines
    && List.exists (fun l -> contains l "┃          1") lines
    && List.exists (fun l -> contains l "┃        ]") lines)

(* --- execute row error color from metadata --- *)
let () =
  let theme = Tui_theme.default in
  let error_fg = theme.Tui_theme.text_feedback_error.base in
  let muted = theme.Tui_theme.text_muted in
  let styled fg text =
    Tui_theme.style ~enabled:true ~fg text
  in
  let lines =
    render ~color:true
      (tool "execute"
         (completed [] ~metadata:(Some [ bool "error" true ])))
    |> join
  in
  check "execute metadata error icon error-colored"
    (contains lines (styled error_fg "✗"));
  check "execute metadata error label error-colored"
    (contains lines (styled error_fg "execute"));
  check "execute metadata error not muted"
    (not (contains lines (styled muted "execute")));
  let lines =
    render ~color:true
      (tool "execute" (running [] ~metadata:[ bool "error" true ]))
    |> join
  in
  check "execute running metadata error spinner error-colored"
    (contains lines (styled error_fg "⋯ execute"));
  let lines = render ~color:true (tool "execute" (completed [])) |> join in
  check "execute completed stays muted"
    (contains lines (styled muted "✓")
    && contains lines (styled muted "execute"))

(* --- turn usage table em-dash padding --- *)
let () =
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let tokens =
    {
      Message.input = 0.;
      output = 5.;
      reasoning = 0.;
      cache_read = 0.;
      cache_write = 0.;
    }
  in
  let step =
    Message.assistant ~agent:"build" ~model ~tokens ~finish:"stop" []
  in
  let lines =
    Tui_message.turn_usage_lines ~color:false ~width:100 ~expanded:true
      ~steps:[ step ] ~previous_cache:None ()
  in
  (* Hit column is max("Hit", "—") = 3 cells; the dash pads to 3 *)
  check "turn usage dash padded to hit column"
    (List.exists (fun l -> contains l "  —  ") lines);
  check "turn usage header aligned"
    (List.exists (fun l -> contains l "Hit") lines)

(* --- ATX heading source verbatim --- *)
let () =
  check "source heading closing sequence kept"
    (md ~mode:Tui_message.Source "# Head ##" = [ "# Head ##" ]);
  check "source heading indent and spaces kept"
    (md ~mode:Tui_message.Source "   ##   Head   "
     = [ "   ##   Head   " ]);
  check "rendered heading unchanged"
    (md "# Head ##" = [ "Head" ]);
  check "source setext unchanged"
    (md ~mode:Tui_message.Source "Head\n===" = [ "Head"; "===" ])

let () = print_endline "test_par376 ok"
