(* par178: prompt/command/shell dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, custom command config, ~70-case
   prompt/command/shell matrix + shell-template/file-uri rounds,
   127.0.0.1 probes only):
   - Already matched: prompt resume/queue/steer/id-reuse/metadata,
     skills/files mention, synthetic, shell echo/exit/cd/env/
     empty/unicode/big, archived prompt/command/shell, inbox
     update/cancel, command args/agent/model/subtask/file
     template/unknown/case/slash, hidden/subagent-mode agent.
   - Diff fixed: Prompt.AgentAttachment mention was dropped by
     the par167 normalization; {name, mention:{start,end,text}}
     is kept, other keys (including inside mention) dropped.
   - Diff fixed: command template shell interpolation discarded
     stderr, trimmed output, and failed the command on a
     non-zero exit; the original merges stderr, substitutes the
     output verbatim, and ignores the exit code (a missing
     command substitutes the shell's error line).
   - Diff fixed: a config command naming an unknown agent was
     admitted (and set as the session agent); the original
     fails 500 CommandExecutionError "Agent not found: <id>".
     An unknown model is still admitted on both sides.
   - Diff fixed: file attachment URIs - a non-local host now
     reports "Invalid file URI: <uri>", and relative forms
     (file:, file:., file:.., file:./, file:file.txt) resolve
     against the root per WHATWG instead of failing to read;
     the root directory's attachment name is "".
   - Diff fixed: directory attachment listings sort entries
     localeCompare within the dirs-first groups, not byte
     order (adir/ before SubDir/, a.txt before B.txt).
   Residuals: command admission delivery timing (original
   delivers synchronously and ignores resume:false; ours wakes
   asynchronously), provider error shape, legacy Web bundle. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par178: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path body =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error _ -> failwith "json parse"

let () =
  (* Template shell output is substituted verbatim. *)
  let evaluated =
    Server_seed.evaluate_template
      ~run_shell:(fun _ -> Ok "out\nerr\n")
      "X=!`echo out; echo err >&2` Y" ""
  in
  check "template verbatim" (evaluated = Ok "X=out\nerr\n Y");
  let dir = Filename.temp_file "par178" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let listdir = Filename.concat dir "listdir" in
  Unix.mkdir listdir 0o755;
  List.iter
    (fun name ->
      let oc = open_out (Filename.concat listdir name) in
      output_string oc "x";
      close_out oc)
    [ "B.txt"; "a.txt"; ".hidden"; "10.txt"; "2.txt"; "Z.txt" ];
  Unix.mkdir (Filename.concat listdir "SubDir") 0o755;
  Unix.mkdir (Filename.concat listdir "adir") 0o755;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path body =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path body)
  in
  let created = call "POST" "/api/session" "{}" in
  check "create session" (created.status = 200);
  let session_id =
    match Json.parse created.body with
    | Ok value -> (
        match Json.find "data" value with
        | Some data -> (
            match Json.find "id" data with
            | Some (Json.String id) -> id
            | _ -> failwith "no session id")
        | None -> failwith "no data")
    | Error _ -> failwith "json parse"
  in
  let prompt body =
    call "POST" ("/api/session/" ^ session_id ^ "/prompt") body
  in
  let mention =
    prompt
      {|{"text":"@plan do","resume":false,"agents":[{"name":"plan","source":"x","mention":{"start":0,"end":5,"text":"@plan","extra":9}}]}|}
  in
  check "agent mention kept"
    (mention.status = 200
     && contains mention.body
          {|"agents":[{"name":"plan","mention":{"start":0,"end":5,"text":"@plan"}}]|}
     && not (contains mention.body "extra"));
  let bad_host =
    prompt
      {|{"text":"x","resume":false,"files":[{"uri":"file://example.invalid/etc/hostname"}]}|}
  in
  check "bad host invalid uri"
    (bad_host.status = 400
     && contains bad_host.body
          "Invalid file URI: file://example.invalid/etc/hostname");
  let root =
    prompt {|{"text":"x","resume":false,"files":[{"uri":"file:./"}]}|}
  in
  check "relative file uri is root"
    (root.status = 200
     && contains root.body {|"mime":"application/x-directory"|}
     && contains root.body {|"name":""|});
  let listing =
    prompt
      (Printf.sprintf
         {|{"text":"x","resume":false,"files":[{"uri":"file://%s"}]}|}
         listdir)
  in
  check "directory listing locale order"
    (listing.status = 200
     && contains listing.body
          (Image_resize.base64_encode
             "adir/\nSubDir/\n.hidden\n10.txt\n2.txt\na.txt\nB.txt\nZ.txt"));
  print_endline "par178 ok"
