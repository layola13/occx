(* Generic codex hook command runner (live trigger seam).

   The tool registry assembly already computes PreToolUse/PostToolUse
   payloads and applies block/rewrite outcomes; it needs a host hook
   runner. This module is that runner: it reads
   $CODEX_HOME/hooks.json ({hooks:{<Event>:[{matcher,hooks:[{type:
   "command",command,timeout}]}]}}), runs matching command handlers
   with the hook payload JSON on stdin, and interprets the codex
   decision surface: exit 2 blocks (stderr is the reason), stdout
   JSON {decision:"block",reason} blocks, hookSpecificOutput
   permissionDecision "deny" blocks, updatedInput rewrites the tool
   input. Any other nonzero exit on PreToolUse fails closed.

   Trust: arbitrary hook commands are code execution. Until the
   full upstream trust-hash state is wired, only handlers installed
   by ococplugin (command contains "ococplugin ... hook ...", whose
   own trust model pins plugin binaries) run by default; other
   handlers are skipped with a visible stderr notice, never
   silently. OCCX_HOOKS_TRUSTED=1 opts into running all handlers. *)

module Json = Codex_tools.Codex_json

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let read_file_opt p =
  try
    let ic = open_in_bin p in
    let n = in_channel_length ic in
    let s = really_input_string ic n in
    close_in ic; Some s
  with _ -> None

type handler = { command : string; timeout_sec : float }

let handlers_for ~codex_home ~event ~matcher_name =
  let path = Filename.concat codex_home "hooks.json" in
  match read_file_opt path with
  | None -> []
  | Some text ->
      (match Json.of_string text with
       | Error _ ->
           prerr_endline
             ("occx hooks: " ^ path
              ^ " is not valid JSON; no hooks run (visible, not silent)");
           []
       | Ok root ->
           let groups =
             match Json.member "hooks" root with
             | Some hooks ->
                 (match Json.member event hooks with
                  | Some (Json.Array gs) -> gs
                  | _ -> [])
             | None -> [] in
           let matcher_matches group =
             match Json.member "matcher" group with
             | None | Some (Json.String ("*" | "")) -> true
             | Some (Json.String matcher) ->
                 List.exists
                   (fun alt ->
                     let alt = String.trim alt in
                     alt = "*" || alt = matcher_name
                     || contains_sub matcher_name alt)
                   (String.split_on_char '|' matcher)
             | Some _ -> false in
           List.concat_map
             (fun group ->
               if not (matcher_matches group) then []
               else
                 match Json.member "hooks" group with
                 | Some (Json.Array hs) ->
                     List.filter_map
                       (fun h ->
                         match Json.member "command" h with
                         | Some (Json.String command) ->
                             let timeout_sec =
                               match Json.member "timeout" h with
                               | Some v ->
                                   Option.value (Json.to_float_opt v)
                                     ~default:30.
                               | None -> 30. in
                             Some { command; timeout_sec }
                         | _ -> None)
                       hs
                 | _ -> [])
             groups)

let is_ococplugin_handler command =
  contains_sub command "ococplugin" && contains_sub command " hook "

let trusted_handlers handlers =
  if Sys.getenv_opt "OCCX_HOOKS_TRUSTED" = Some "1" then handlers
  else
    List.filter
      (fun h ->
        if is_ococplugin_handler h.command then true
        else begin
          prerr_endline
            ("occx hooks: skipping untrusted hook command (not \
              installed by ococplugin; set OCCX_HOOKS_TRUSTED=1 to \
              run all hooks.json handlers): " ^ h.command);
          false
        end)
      handlers

let installed ~codex_home =
  handlers_for ~codex_home ~event:"PreToolUse" ~matcher_name:"*"
  @ handlers_for ~codex_home ~event:"PostToolUse" ~matcher_name:"*"
  |> List.exists (fun h -> is_ococplugin_handler h.command)

(* Run one handler: payload on stdin, capture stdout/stderr,
   deadline kill. Returns (exit_code, stdout, stderr). *)
let run_handler handler payload =
  let in_r, in_w = Unix.pipe () in
  let out_r, out_w = Unix.pipe () in
  let err_r, err_w = Unix.pipe () in
  (* close-on-exec on every end: otherwise the child inherits the
     stdin write end and a handler reading stdin never sees EOF *)
  List.iter Unix.set_close_on_exec [ in_r; in_w; out_r; out_w; err_r; err_w ];
  let pid =
    Unix.create_process "/bin/sh" [| "/bin/sh"; "-c"; handler.command |]
      in_r out_w err_w in
  Unix.close in_r; Unix.close out_w; Unix.close err_w;
  (try
     let text = Json.to_string payload in
     ignore (Unix.write in_w (Bytes.of_string text) 0 (String.length text))
   with Unix.Unix_error _ -> ());
  Unix.close in_w;
  Unix.set_nonblock out_r;
  Unix.set_nonblock err_r;
  let out_buf = Buffer.create 4096 and err_buf = Buffer.create 1024 in
  let deadline = Unix.gettimeofday () +. handler.timeout_sec in
  let open_fds = ref [ out_r; err_r ] in
  while !open_fds <> [] && Unix.gettimeofday () < deadline do
    match Unix.select !open_fds [] [] 0.2 with
    | exception Unix.Unix_error _ -> open_fds := []
    | [], _, _ -> ()
    | ready, _, _ ->
        List.iter
          (fun fd ->
            let chunk = Bytes.create 8192 in
            match Unix.read fd chunk 0 8192 with
            | 0 -> open_fds := List.filter (fun f -> f <> fd) !open_fds
            | k ->
                Buffer.add_subbytes
                  (if fd = out_r then out_buf else err_buf)
                  chunk 0 k
            | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ())
          ready
  done;
  let timed_out = Unix.gettimeofday () >= deadline && !open_fds <> [] in
  if timed_out then (try Unix.kill pid Sys.sigkill with _ -> ());
  Unix.close out_r; Unix.close err_r;
  let _, status = Unix.waitpid [] pid in
  let code =
    match status with
    | Unix.WEXITED c -> c
    | Unix.WSIGNALED s -> 128 + s
    | Unix.WSTOPPED s -> 128 + s in
  ((if timed_out then 124 else code),
   Buffer.contents out_buf, Buffer.contents err_buf)

type outcome =
  | Continue of Json.t option
  | Blocked of string

let decision_of_stdout stdout =
  let lines =
    String.split_on_char '\n' stdout
    |> List.filter (fun l -> String.trim l <> "") in
  List.fold_left
    (fun acc line ->
      match Json.of_string line with
      | Ok (Json.Object _ as j) -> Some j
      | _ -> acc)
    None lines

let run_event ~codex_home ~event ~matcher_name ~payload =
  let handlers =
    trusted_handlers
      (handlers_for ~codex_home ~event ~matcher_name) in
  let rec go updated = function
    | [] -> Continue updated
    | handler :: rest ->
        let code, stdout, stderr = run_handler handler payload in
        let stderr = String.trim stderr in
        if stderr <> "" then
          prerr_endline ("occx hooks [" ^ event ^ "]: " ^ stderr);
        let decision = decision_of_stdout stdout in
        let blocked_reason =
          match decision with
          | Some j ->
              (match Json.member "decision" j with
               | Some (Json.String "block") ->
                   Some (match Json.member "reason" j with
                         | Some (Json.String r) -> r
                         | _ -> "blocked by hook")
               | _ ->
                   (match Json.member "hookSpecificOutput" j with
                    | Some specific ->
                        (match Json.member "permissionDecision" specific with
                         | Some (Json.String "deny") ->
                             Some
                               (match
                                  Json.member
                                    "permissionDecisionReason" specific
                                with
                                | Some (Json.String r) -> r
                                | _ -> "denied by hook")
                         | _ -> None)
                    | None -> None))
          | None -> None in
        (match blocked_reason with
         | Some reason -> Blocked reason
         | None ->
             if code = 2 then
               Blocked (if stderr <> "" then stderr
                        else "blocked by hook (exit 2)")
             else if code <> 0 && event = "PreToolUse" then
               (* constraint surface: hook failure fails closed *)
               Blocked
                 (Printf.sprintf
                    "PreToolUse hook failed (exit %d)%s; failing closed"
                    code
                    (if stderr <> "" then ": " ^ stderr else ""))
             else
               let updated =
                 match decision with
                 | Some j ->
                     (match Json.member "hookSpecificOutput" j with
                      | Some specific ->
                          (match Json.member "updatedInput" specific with
                           | Some v -> Some v
                           | None -> updated)
                      | None -> updated)
                 | None -> updated in
               go updated rest)
  in go None handlers

let pre_tool_use ~codex_home ~tool_name ~hook_name ~input ~cwd =
  let payload =
    Json.Object
      [ ("hook_event_name", Json.String "PreToolUse");
        ("tool_name", Json.String hook_name);
        ("occx_tool_name", Json.String tool_name);
        ("tool_input", input);
        ("cwd", Json.String (Option.value cwd ~default:(Sys.getcwd ()))) ]
  in
  run_event ~codex_home ~event:"PreToolUse" ~matcher_name:hook_name
    ~payload

let post_tool_use ~codex_home ~cwd ~tool_name ~tool_use_id
    ~parent_tool_use_id ~input ~response =
  let payload =
    Json.Object
      ([ ("hook_event_name", Json.String "PostToolUse");
         ("tool_name", Json.String tool_name);
         ("tool_use_id", Json.String tool_use_id);
         ("tool_input", input);
         ("tool_response", response);
         ("cwd", Json.String (Option.value cwd ~default:(Sys.getcwd ()))) ]
       @ (match parent_tool_use_id with
          | Some id -> [ ("parent_tool_use_id", Json.String id) ]
          | None -> []))
  in
  match run_event ~codex_home ~event:"PostToolUse"
          ~matcher_name:tool_name ~payload with
  | Continue _ -> None
  | Blocked reason -> Some reason
