(* par167: prompt/command/shell dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, custom command config, 126-case
   decode/lifecycle matrix + 23-case agents/surrogate/NUL matrix
   + shell/pty spawn matrix, 127.0.0.1 probes only):
   - Already matched: the full prompt/command/shell payload
     decode matrix (text/id/delivery/resume/metadata/files/
     agents/skills, name, command, malformed/array/string/null/
     empty/no body, content-type variants, methods, trailing
     slash, extra/case segments, query/location, noauth,
     missing/bad session), shell echo/exit/stderr/unicode.
   - Diff fixed: Prompt.AgentAttachment decodes to {name} only;
     source and unknown keys (any type) were echoed verbatim in
     the admission payload. Prompt and command payloads now
     normalize agents to {name}.
   - Diff fixed: a lone surrogate \u escape became U+FFFD (and
     swallowed a following non-pair escape); the original JS
     string keeps the lone code unit and JSON.stringify
     re-escapes it. The JSON parser keeps lone surrogates as
     WTF-8, printing escapes them back, and raw invalid UTF-8
     in the body sanitizes to U+FFFD per WHATWG maximal
     subpart, so raw ED A0 BD bytes stay three replacements.
   - Diff fixed: session.shell / shell.create with a NUL in the
     command or cwd ran (truncated); the original fails the
     spawn 503 ServiceUnavailableError "nul byte found in
     provided data". A lone surrogate in the command is 503
     "opencode-pty closed without response". Env/metadata
     values are not validated.
   - Diff fixed: pty.create command with a NUL was a 500
     defect; bun-pty truncates at the first NUL for resolution
     and spawn while info keeps the request value. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par167: " ^ name)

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
  (* JSON lone surrogates round-trip; raw invalid bytes do not
     become surrogates. *)
  let roundtrip input =
    match Json.parse input with
    | Ok value -> Json.to_string value
    | Error _ -> failwith "json parse"
  in
  check "lone high" (roundtrip {|"\ud83d"|} = {|"\ud83d"|});
  check "lone low" (roundtrip {|"\ude00"|} = {|"\ude00"|});
  check "high plus non-pair"
    (roundtrip {|"\ud83d\u0041"|} = {|"\ud83dA"|});
  check "high high low"
    (roundtrip {|"\ud83d\ud83d\ude00"|}
     = "\"\\ud83d\xf0\x9f\x98\x80\"");
  check "reverse pair"
    (roundtrip {|"\ude00\ud83d"|} = {|"\ude00\ud83d"|});
  check "valid pair"
    (roundtrip {|"\ud83d\ude00"|} = "\"\xf0\x9f\x98\x80\"");
  check "raw invalid byte"
    (roundtrip "\"a\xffb\"" = "\"a\xef\xbf\xbdb\"");
  check "raw wtf8 bytes"
    (roundtrip "\"a\xed\xa0\xbdb\""
     = "\"a\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbdb\"");
  check "raw overlong"
    (roundtrip "\"a\xc0\xafb\"" = "\"a\xef\xbf\xbd\xef\xbf\xbdb\"");
  check "raw truncated sequence"
    (roundtrip "\"a\xe2\x82b\"" = "\"a\xef\xbf\xbdb\"");
  check "has_lone_surrogate"
    (match Json.parse {|"echo \ud83d"|} with
     | Ok (Json.String s) -> Json.has_lone_surrogate s
     | _ -> false);
  check "no lone surrogate in emoji"
    (not (Json.has_lone_surrogate "\xf0\x9f\x98\x80"));
  (* Handler level: agents normalize, shell spawn validation. *)
  let dir = Filename.temp_file "par167" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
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
  let prompt =
    call "POST"
      ("/api/session/" ^ session_id ^ "/prompt")
      {|{"text":"x","agents":[{"name":"build","zzz":1,"source":{"value":"@build","start":0,"end":6}}],"resume":false}|}
  in
  check "agents normalized"
    (prompt.status = 200
     && contains prompt.body {|"agents":[{"name":"build"}]|}
     && not (contains prompt.body "zzz"));
  let shell_nul =
    call "POST"
      ("/api/session/" ^ session_id ^ "/shell")
      {|{"command":"echo a\u0000b"}|}
  in
  check "shell nul 503"
    (shell_nul.status = 503
     && contains shell_nul.body "ServiceUnavailableError"
     && contains shell_nul.body "nul byte found in provided data"
     && contains shell_nul.body {|"service":"shell"|});
  let shell_surrogate =
    call "POST"
      ("/api/session/" ^ session_id ^ "/shell")
      {|{"command":"echo \ud83d"}|}
  in
  check "shell surrogate 503"
    (shell_surrogate.status = 503
     && contains shell_surrogate.body
          "opencode-pty closed without response");
  print_endline "par167 ok"
