(* Exec/tool-call cell rendering + live output truncation.
   Upstream: codex-rs/tui/src/exec_cell/render.rs
   (TOOL_CALL_MAX_LINES=5, USER_SHELL_TOOL_CALL_MAX_LINES=50,
   MAX_INTERACTION_PREVIEW_CHARS=80), exec_cell/live_output.rs
   (LIVE_COMMAND_OUTPUT_MAX_BYTES=1MiB, MAX_LINES=50),
   history_cell/exec.rs, tool_output.rs.
   ococ reuse: lib/mini.ml tool entry rendering is the
   opencode surface; truncation constants/labels here are
   codex. *)

let tool_call_max_lines = 5
let user_shell_tool_call_max_lines = 50
let max_interaction_preview_chars = 80
let live_command_output_max_bytes = 1024 * 1024
let live_command_output_max_lines = 50

type status = Running | Completed of int | Failed of int

let status_label = function
  | Running -> "Running"
  | Completed 0 -> "Completed"
  | Completed code -> Printf.sprintf "Completed (exit %d)" code
  | Failed code -> Printf.sprintf "Failed (exit %d)" code

(* Truncate output to max_lines rows keeping head+tail
   with an elision row inside the budget
   (truncate_lines_middle; alpha oracle user-shell
   seq 1 60: 24 head + "… +11 lines (^t to view
   transcript)" + 25 tail = 50 rows). *)
let truncate_output ?(max_lines = tool_call_max_lines) output =
  let output =
    if String.length output > 0
       && output.[String.length output - 1] = '\n'
    then String.sub output 0 (String.length output - 1)
    else output
  in
  let lines = String.split_on_char '\n' output in
  let n = List.length lines in
  if n <= max_lines then lines
  else
    let head = (max_lines - 1) / 2 in
    let tail = max_lines - 1 - head in
    let omitted = n - head - tail in
    let head_lines = List.filteri (fun i _ -> i < head) lines in
    let tail_lines = List.filteri (fun i _ -> i >= n - tail) lines in
    head_lines
    @ [ Printf.sprintf
          "\xe2\x80\xa6 +%d line%s (^t to view transcript)"
          omitted
          (if omitted = 1 then "" else "s") ]
    @ tail_lines

let truncate_live_output output =
  let s =
    if String.length output > live_command_output_max_bytes then
      String.sub output
        (String.length output - live_command_output_max_bytes)
        live_command_output_max_bytes
    else output
  in
  truncate_output ~max_lines:live_command_output_max_lines s

let interaction_preview text =
  Codex_text.truncate_to_width
    (String.concat " " (String.split_on_char '\n' text))
    max_interaction_preview_chars

(* Tool-call output preview (alpha oracle PTY fix round
   twelve, seq 1 20): last DETAIL_PREVIEW_LINES=3 output
   lines, then "    + N lines (^t to expand)" when lines
   were omitted (history_cell/activity_preview.rs +
   tool_output.rs PREVIEW_LINES=3; alpha wording uses
   the caret form). *)
let detail_preview_lines = 3

let preview_output output =
  let output =
    if String.length output > 0
       && output.[String.length output - 1] = '\n'
    then String.sub output 0 (String.length output - 1)
    else output
  in
  let lines = String.split_on_char '\n' output in
  let n = List.length lines in
  if n <= detail_preview_lines then lines
  else
    let omitted = n - detail_preview_lines in
    List.filteri (fun i _ -> i >= omitted) lines
    @ [ Printf.sprintf "    + %d line%s (^t to expand)"
          omitted
          (if omitted = 1 then "" else "s") ]

(* Cell lines: upstream exec_cell/render.rs command_display
   header "• Running|Ran|You ran <command>", indented
   output (oracle turn-tool frame: "• Ran touch ...").
   Failed tool exec header is "• Exited (status N) <cmd>"
   (alpha oracle PTY, exit 3 frame). *)
let render ~command ~output ~status ~user_shell =
  let title =
    match status with
    | Running -> "Running"
    | Failed code when not user_shell ->
        Printf.sprintf "Exited (status %d)" code
    | _ -> if user_shell then "You ran" else "Ran"
  in
  let header = "\xe2\x80\xa2 " ^ title ^ " " ^ command in
  header
  :: (if output = "" then [ "  \xe2\x94\x94 (no output)" ]
      else if user_shell then
        let truncated =
          List.length (String.split_on_char '\n' output)
          > user_shell_tool_call_max_lines + 1
        in
        (truncate_output
           ~max_lines:user_shell_tool_call_max_lines output
         |> List.mapi (fun i l ->
                if i = 0 then "  \xe2\x94\x94 " ^ l
                else "    " ^ l))
        @ (if truncated then [ "    + Show details" ] else [])
      else
        preview_output output
        |> List.mapi (fun i l ->
               if i = 0 then "  \xe2\x94\x94 " ^ l
               else if String.length l >= 4
                       && String.sub l 0 4 = "    "
               then l
               else "    " ^ l))

(* Exploration parsing (parse_command.rs ParsedCommand):
   read/list/search commands group under Explored;
   anything else is a Ran cell. Returns (label, value). *)
let parsed_label command =
  let words =
    String.split_on_char ' ' (String.trim command)
    |> List.filter (fun w -> w <> "")
  in
  match words with
  | [] -> None
  | prog :: args ->
      let base =
        match String.rindex_opt prog '/' with
        | Some i ->
            String.sub prog (i + 1) (String.length prog - i - 1)
        | None -> prog
      in
      let positional =
        List.filter
          (fun a -> a = "" || a.[0] <> '-')
          args
      in
      (match base with
       | "ls" | "tree" | "find" | "fd" ->
           Some
             ( "List",
               match positional with
               | path :: _ -> path
               | [] -> command )
       | "cat" | "head" | "tail" | "less" | "more" | "bat" -> (
           match positional with
           | path :: _ ->
               let name =
                 match String.rindex_opt path '/' with
                 | Some i ->
                     String.sub path (i + 1)
                       (String.length path - i - 1)
                 | None -> path
               in
               Some ("Read", name)
           | [] -> None)
       | "grep" | "rg" | "ag" | "ack" -> (
           match positional with
           | query :: path :: _ ->
               Some ("Search", query ^ " in " ^ path)
           | [ query ] -> Some ("Search", query)
           | [] -> None)
       | _ -> None)

let is_exploring command = parsed_label command <> None

(* Explored group lines (exec_cell/render.rs
   exploring_display_lines): dim bullet, bold title,
   connector rows, "+ Show details" affordance. *)
let group_lines calls =
  let active =
    List.exists (fun (_, _, status) -> status = Running) calls
  in
  ("• " ^ if active then "Exploring" else "Explored")
  :: (calls
      |> List.mapi (fun i (label, value, _status) ->
             (if i = 0 then "  └ " else "    ")
             ^ label ^ " " ^ value))
  @ [ "    + Show details" ]
