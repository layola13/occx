(* par129: session prompt/command/shell dual-serve vs v2.5.1.
   Diffs fixed:
   - prompt/command files were stored as raw {uri}; the original
     materializes attachments at admission ({data,mime,source,
     name?,description?,mention?}), reading file: URIs (directory
     listing, ?start/?end line slice), decoding data: URLs
     (canonical base64, percent payload), sniffing mime with
     declared/extension fallback, normalizing resizable images,
     and failing unreadable/unsupported/invalid attachments with
     InvalidRequestError field "files" (command: the same message
     as CommandExecutionError).
   - shell reusing a durable message id answered 204 and ran
     again; the original fails the insert: 500 UnknownError.
   - prompt reusing a shell (non-user) message id admitted a new
     item; the original 409 ConflictError. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par129: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path ?(body = "") () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par129" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let attach = Filename.concat dir "attach.txt" in
  let oc = open_out attach in
  output_string oc "line1\nline2\n";
  close_out oc;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?(body = "") () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ~body ())
  in
  let sid = "ses_par129" in
  let created =
    call "POST" "/api/session"
      ~body:(Printf.sprintf "{\"id\":%S}" sid) ()
  in
  check "create" (created.Http_server.status < 300);
  let prompt body =
    call "POST" ("/api/session/" ^ sid ^ "/prompt") ~body ()
  in
  let r =
    prompt
      "{\"text\":\"f\",\"resume\":false,\"files\":[{\"uri\":\"data:text/plain;base64,aGVsbG8=\",\"name\":\"a.txt\"}]}"
  in
  check "data file status" (r.Http_server.status = 200);
  check "data file shape"
    (contains r.Http_server.body
       "\"files\":[{\"data\":\"aGVsbG8=\",\"mime\":\"text/plain\",\"source\":{\"type\":\"inline\"},\"name\":\"a.txt\"}]");
  let r =
    prompt
      (Printf.sprintf
         "{\"text\":\"f\",\"resume\":false,\"files\":[{\"uri\":\"file://%s?start=2&end=2\"}]}"
         attach)
  in
  check "file lines"
    (r.Http_server.status = 200
    && contains r.Http_server.body "\"data\":\"bGluZTI=\"");
  let r =
    prompt
      "{\"text\":\"f\",\"resume\":false,\"files\":[{\"uri\":\"file:///nope-par129.txt\"}]}"
  in
  check "file missing"
    (r.Http_server.status = 400
    && contains r.Http_server.body
         "\"message\":\"Unable to read attachment: file:///nope-par129.txt\",\"field\":\"files\"");
  let r =
    prompt
      "{\"text\":\"f\",\"resume\":false,\"files\":[{\"uri\":\"https://example.com/x\"}]}"
  in
  check "unsupported uri"
    (r.Http_server.status = 400
    && contains r.Http_server.body "Unsupported attachment URI:");
  let r =
    prompt
      "{\"text\":\"f\",\"resume\":false,\"files\":[{\"uri\":\"data:text/plain;base64,!!!\"}]}"
  in
  check "bad data url"
    (r.Http_server.status = 400
    && contains r.Http_server.body
         "Invalid attachment data URL: inline attachment");
  let r =
    prompt
      "{\"text\":\"f\",\"resume\":false,\"files\":[{\"uri\":\"data:image/png;base64,iVBORw0KGgo=\"}]}"
  in
  check "bad image"
    (r.Http_server.status = 400
    && contains r.Http_server.body
         "Image could not be decoded: inline attachment");
  (* shell id reuse + prompt after shell id *)
  let shell body =
    call "POST" ("/api/session/" ^ sid ^ "/shell") ~body ()
  in
  let id = "msg_par129shell000000000000001" in
  let r =
    shell
      (Printf.sprintf "{\"command\":\"echo one\",\"id\":%S}" id)
  in
  check "shell first" (r.Http_server.status = 204);
  let r =
    shell
      (Printf.sprintf "{\"command\":\"echo two\",\"id\":%S}" id)
  in
  check "shell id reuse 500"
    (r.Http_server.status = 500
    && contains r.Http_server.body
         "\"_tag\":\"UnknownError\",\"message\":\"Server failed to handle the request.");
  let r =
    prompt
      (Printf.sprintf "{\"text\":\"after\",\"resume\":false,\"id\":%S}" id)
  in
  check "prompt after shell 409"
    (r.Http_server.status = 409
    && contains r.Http_server.body "\"_tag\":\"ConflictError\"");
  print_endline "par129 ok"
