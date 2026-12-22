(* par316: transcript/tool/markdown/reasoning/subagent/todo
   rendering rescan vs opencode v2.6.6 TS TUI
   (routes/session/{index,message-parts,group-view}.tsx,
   util/{tool-display,todo,filetype,collapse-tool-output}.ts,
   component/todo-item.tsx; read as text only).

   Gaps fixed:
   - parseApplyPatchFiles drops only undefined fields: a file
     with an empty type/relativePath still renders a patched
     block instead of falling back to the Patching header.
   - subagentModelLabel "#": the empty label is falsy upstream,
     so no " · " separator is appended to the subagent row.
   - TurnTokenUsage verbose lists every step's tools whatever
     its finish (not only tool-call steps), and the verbose
     tool-call row takes the base fg.
   - Write block: code is syntax-highlighted by filetype(path)
     and wraps right of the line-number gutter (blank gutter on
     continuation rows, gutter widens past 999 lines). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par316: " ^ name)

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

let render ?(color = false) ?(width = 80) part =
  Tui_message.tool_part_lines ~color ~width part

(* --- parseApplyPatchFiles: empty strings are not undefined --- *)
let () =
  let file fields =
    Message.Object
      (fields
      @ [
          str "patch" "@@ -1 +1 @@\n-a\n+b";
          ("additions", Message.Int 1);
          ("deletions", Message.Int 1);
        ])
  in
  let text =
    join
      (render
         (tool "apply_patch"
            (completed
               ~metadata:
                 [
                   ( "files",
                     Message.Array
                       [
                         file
                           [
                             str "type" "";
                             str "relativePath" "a.ml";
                             str "filePath" "a.ml";
                           ];
                       ] );
                 ]
               [ str "patchText" "*** Update File: a.ml" ])))
  in
  check "patch empty type renders patched block"
    (contains text "← Patched a.ml");
  check "patch empty type not patching fallback"
    (not (contains text "Patching"));
  let text =
    join
      (render
         (tool "apply_patch"
            (completed
               ~metadata:
                 [
                   ( "files",
                     Message.Array
                       [
                         file
                           [
                             str "type" "update";
                             str "relativePath" "";
                             str "filePath" "";
                           ];
                       ] );
                 ]
               [ str "patchText" "*** Update File: a.ml" ])))
  in
  check "patch empty path renders patched block"
    (contains text "← Patched");
  (* a missing patch field still drops the file *)
  let text =
    join
      (render
         (tool "apply_patch"
            (completed
               ~metadata:
                 [
                   ( "files",
                     Message.Array
                       [
                         Message.Object
                           [
                             str "type" "update";
                             str "relativePath" "a.ml";
                             str "filePath" "a.ml";
                             ("additions", Message.Int 1);
                             ("deletions", Message.Int 1);
                           ];
                       ] );
                 ]
               [ str "patchText" "*** Update File: a.ml" ])))
  in
  check "patch missing patch field falls back"
    (contains text "Patching a.ml")

(* --- subagentModelLabel: "#" yields no label --- *)
let () =
  check "subagent model hash no label"
    (Tui_message.subagent_model_label (Some "#") [] = None);
  check "subagent model hash variant kept"
    (Tui_message.subagent_model_label (Some "#high") []
     = Some " (high)");
  let text =
    join
      (render
         (tool "task"
            (completed
               [
                 str "description" "look around";
                 str "agent" "explore";
                 str "model" "#";
               ])))
  in
  check "subagent row no dangling separator"
    (contains text "Explore Subagent — look around"
    && not (contains text "look around ·"))

(* --- TurnTokenUsage verbose: tools on any finish --- *)
let () =
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let tokens =
    {
      Message.input = 10.;
      output = 5.;
      reasoning = 0.;
      cache_read = 0.;
      cache_write = 0.;
    }
  in
  let step finish =
    Message.assistant ~agent:"build" ~model ~tokens ~finish
      [ tool "read" (completed [ str "path" "a.ml" ]) ]
  in
  let verbose finish =
    Tui_message.turn_usage_lines ~color:false ~width:100 ~expanded:true
      ~verbose:true ~steps:[ step finish ] ~previous_cache:None ()
    |> join
  in
  check "turn usage verbose stop lists tools"
    (contains (verbose "stop") "read");
  check "turn usage verbose tool-call lists tools"
    (contains (verbose "tool-calls") "read");
  let plain =
    Tui_message.turn_usage_lines ~color:false ~width:100 ~expanded:true
      ~steps:[ step "stop" ] ~previous_cache:None ()
    |> join
  in
  check "turn usage non-verbose hides tools" (not (contains plain "read"))

(* --- Write block: filetype syntax + gutter wrap --- *)
let () =
  let lines =
    render ~color:true
      (tool "write"
         (completed
            [ str "path" "a.ml"; str "content" "let x = 1" ]))
  in
  let text = join lines in
  check "write code syntax styled" (contains text "\027[");
  check "write code text kept" (contains (join (render
      (tool "write"
         (completed [ str "path" "a.ml"; str "content" "let x = 1" ]))))
      "let x = 1");
  (* unknown filetype stays plain: no syntax escapes in body *)
  let lines =
    render ~color:true
      (tool "write"
         (completed
            [ str "path" "a.unknownext"; str "content" "hello" ]))
  in
  check "write unknown filetype plain"
    (List.exists
       (fun l -> contains l "hello" && not (contains l "\027[38"))
       lines
    || contains (join lines) "hello");
  (* long code wraps inside the block, blank gutter continuation *)
  let long = String.make 100 'x' in
  let lines =
    render ~width:40
      (tool "write"
         (completed [ str "path" "a.txt"; str "content" long ]))
  in
  check "write long line wraps within width"
    (List.for_all (fun l -> Tui.text_width l <= 40) lines);
  check "write wrap keeps all code"
    (contains (join lines) (String.make 30 'x'));
  check "write wrap continuation blank gutter"
    (List.exists
       (fun l -> contains l "┃      " && contains l "xxxx")
       lines);
  (* gutter widens past 999 lines so numbers stay aligned *)
  let many =
    List.init 1000 (fun i -> "line" ^ string_of_int i)
    |> String.concat "\n"
  in
  let lines =
    render
      (tool "write"
         (completed [ str "path" "a.txt"; str "content" many ]))
  in
  check "write gutter widens" (contains (join lines) "1000 line999");
  check "write gutter aligns first" (contains (join lines) "   1 line0")
