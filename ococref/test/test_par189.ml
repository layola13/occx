(* par189: prompt/command/shell dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 127.0.0.1 probes; 106-case decode/
   lifecycle matrix + stateful inbox/message round + synthetic/
   compact/interrupt/encoding round):
   - Already matched: prompt/command/shell decode, delivery,
     resume, id reuse, model/agent/variant/metadata/files/
     agents/skills fields, methods, auth, location query,
     origin, file/data/https attachments, archived session,
     shell exit/stderr, BOM/charset/content-type forms.
   - Diffs fixed:
     * Payload bodies are strict JSON (JSON.parse): comments
       and trailing commas in prompt/command/shell bodies are
       400 "Expected a valid JSON body"; ours used the JSONC
       parser and admitted them. All payload parse_body sites
       (server_handlers/server_gap/server_media/worktree_wire)
       now parse_strict.
     * Verbatim numbers print as JS doubles: prompt metadata
       1e3/1.50/-0/9007199254740993 echo 1000/1.5/0/
       9007199254740992 like JSON.parse+stringify; ours kept
       source text. Json.parse_strict normalizes finite
       numbers (non-finite text kept for schema checks).
     * session.compact wake is async in the original (response
       returns with the item still in the inbox) and the drain
       settles with an idle succeeded marker; ours drained
       synchronously inside the request and recorded no idle
       marker. Serve compaction_wake now spawns a thread and
       Compaction_exec.drain records idle succeeded when the
       inbox empties.
   - Residuals: compact drain timing granularity (original
     settles later, so an immediate interrupt can still catch
     it running there); cold command-list activation timing;
     legacy Web bundle fidelity. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par189: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  (* strict JSON: comments / trailing commas rejected *)
  check "comment rejected"
    (match Json.parse_strict "{\"a\":1 /*x*/}" with Error _ -> true | Ok _ -> false);
  check "trailing comma rejected"
    (match Json.parse_strict "{\"a\":1,}" with Error _ -> true | Ok _ -> false);
  check "jsonc still lenient"
    (match Json.parse "{\"a\":1,}" with Ok _ -> true | Error _ -> false);
  (* JS double normalization *)
  let printed =
    match
      Json.parse_strict
        "{\"a\":1e3,\"b\":1.50,\"c\":-0,\"d\":9007199254740993,\"e\":1e21,\"f\":1e-7,\"g\":[2.500]}"
    with
    | Ok value -> Json.to_string value
    | Error _ -> failwith "par189: parse"
  in
  check "js doubles"
    (printed
    = "{\"a\":1000,\"b\":1.5,\"c\":0,\"d\":9007199254740992,\"e\":1e+21,\"f\":1e-7,\"g\":[2.5]}");
  (* non-finite kept for schema finite checks *)
  check "non-finite kept"
    (match Json.parse_strict "{\"a\":1e400}" with
     | Ok value -> Json.to_string value = "{\"a\":1e400}"
     | Error _ -> false);
  (* handler: prompt metadata echo + strict body *)
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par189-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  Server_gap.default_state.Server_gap.directory <- base;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:base ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let call ?(body = "") method_ path =
    let request : Http_server.request =
      {
        method_;
        path;
        query = [];
        headers = [ ("content-type", "application/json") ];
        body;
      }
    in
    let bus = Server_sse.create_bus () in
    let producer = Server_events.of_context ctx bus in
    let response =
      Http_server.handle ~handler:(Server_events.handler ctx producer) request
    in
    (response.Http_server.status, response.body)
  in
  let status, _ =
    call ~body:"{\"id\":\"ses_par189\"}" "POST" "/api/session"
  in
  check "create" (status < 300);
  let prompt_path = "/api/session/ses_par189/prompt" in
  let status, body =
    call
      ~body:
        "{\"text\":\"n\",\"resume\":false,\"metadata\":{\"a\":1e3,\"d\":9007199254740993}}"
      "POST" prompt_path
  in
  check "prompt ok" (status = 200);
  check "metadata normalized"
    (contains body "\"a\":1000" && contains body "\"d\":9007199254740992");
  let status, body =
    call ~body:"{\"text\":\"c\",\"resume\":false /*x*/}" "POST" prompt_path
  in
  check "comment 400" (status = 400);
  check "comment wording" (contains body "Expected a valid JSON body");
  let status, _ =
    call ~body:"{\"command\":\"echo x\",}" "POST"
      "/api/session/ses_par189/shell"
  in
  check "shell trailing 400" (status = 400);
  print_endline "test_par189 ok"
