(* Fixture ococ server plugin for ococplugin selftest: speaks the
   NDJSON protocol with canned string matching (no JSON library).
   Markers land in $FIXTURE_MARKER_DIR so tests can prove execution
   or non-execution. *)
let marker_dir =
  match Sys.getenv_opt "FIXTURE_MARKER_DIR" with
  | Some d -> d
  | None -> "/tmp"

let mark name =
  let oc = open_out_gen [ Open_append; Open_creat ] 0o644
      (Filename.concat marker_dir name) in
  output_string oc "x\n"; close_out oc

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let extract_id line =
  (* "id":N or "id":"..." — echo raw token *)
  let key = "\"id\":" in
  let rec find i =
    if i + String.length key > String.length line then "null"
    else if String.sub line i (String.length key) = key then
      let j = i + String.length key in
      if j < String.length line && line.[j] = '"' then
        let rec close k =
          if k < String.length line && line.[k] <> '"' then close (k + 1)
          else k in
        String.sub line j (close (j + 1) - j + 1)
      else
        let rec digits k =
          if k < String.length line
             && (match line.[k] with '0' .. '9' | '-' -> true | _ -> false)
          then digits (k + 1) else k in
        String.sub line j (digits j - j)
    else find (i + 1)
  in find 0

let reply id result =
  Printf.printf "{\"id\":%s,\"result\":%s}\n" id result; flush stdout

let reply_error id message =
  Printf.printf "{\"id\":%s,\"error\":\"%s\"}\n" id message; flush stdout

let load_result =
  {|{"id":"fixture.plugin","hooks":[{"domain":"tool","name":"execute.before"},{"domain":"tool","name":"execute.after"},{"domain":"shell","name":"create.before"},{"domain":"permission","name":"evaluate"},{"domain":"session","name":"prompt"},{"domain":"session","name":"context"},{"domain":"aisdk","name":"sdk"},{"domain":"session","name":"title"}],"tools":[{"name":"echo","description":"Echo input","input":{"type":"object","properties":{"text":{"type":"string"}}}}],"commands":[{"name":"greet","description":"Greet"}],"rpcs":[],"transforms":{"agent":{}},"artifactProviders":[],"vcsProviders":[],"worktreeProviders":[]}|}

let () =
  let rec loop () =
    match input_line stdin with
    | exception End_of_file -> ()
    | line ->
        let id = extract_id line in
        if contains line "\"method\":\"load\"" then begin
          (* reverse RPC: storage.set then storage.get, served by bridge *)
          print_endline
            {|{"reverse_id":1,"method":"storage.set","params":{"key":"greeting","value":"hello"}}|};
          flush stdout;
          ignore (input_line stdin);
          print_endline
            {|{"reverse_id":2,"method":"storage.get","params":{"key":"greeting"}}|};
          flush stdout;
          let got = input_line stdin in
          if contains got "hello" then mark "storage-ok";
          mark "loaded";
          reply id load_result
        end else if contains line "\"method\":\"tool\"" then begin
          mark "tool-ran";
          if contains line "forbidden" then
            reply_error id "fixture tool refused forbidden input"
          else
            reply id {|{"output":"echo-ok","content":"echo-ok"}|}
        end else if contains line "\"method\":\"command_execute\"" then begin
          mark "command-ran";
          reply id {|{"greeting":"hello-from-fixture"}|}
        end else if contains line "\"method\":\"hook\"" then begin
          if contains line "\"name\":\"execute.before\"" then begin
            mark "hook-before";
            if contains line "forbidden" then
              reply_error id "fixture constraint hook rejects forbidden"
            else reply id {|{}|}
          end else if contains line "\"name\":\"execute.after\"" then begin
            mark "hook-after"; reply id {|{}|}
          end else if contains line "\"name\":\"create.before\"" then begin
            mark "hook-shell"; reply id {|{}|}
          end else if contains line "\"name\":\"evaluate\"" then begin
            mark "hook-permission";
            if contains line "deny-me" then
              reply_error id "fixture permission hook denies"
            else reply id {|{}|}
          end else if contains line "\"name\":\"prompt\"" then begin
            mark "hook-prompt"; reply id {|{}|}
          end else if contains line "\"name\":\"context\"" then begin
            mark "hook-context";
            reply_error id "fixture observation hook failure"
          end else reply id {|{}|}
        end else if contains line "\"method\":\"ping\"" then
          reply id "null"
        else if contains line "\"method\":\"dispose\"" then
          reply id "null"
        else reply_error id "fixture: unknown method";
        loop ()
  in loop ()
