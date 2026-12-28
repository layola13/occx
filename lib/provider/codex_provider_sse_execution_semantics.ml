(* Completeness deepening round 61 (2026-12-26):
   SSE wire framing execution本体, semantic 1:1 at 52baeae.
   Upstream process_sse_with_treatment (codex-api/src/sse/
   responses.rs) drives the eventsource-stream 0.2.3 parser
   over the response body and polls it with the idle timeout
   per dispatched event: comment and event/id/retry-only
   blocks dispatch nothing and do not reset the deadline,
   unparseable and [DONE] payloads dispatch and are skipped,
   a Completed event or a terminal error ends the loop.
   Earlier rounds transcribed Codex_sse event shaping over
   whole blocks; this module executes the framing layer the
   way the crate drives it: LF/CRLF/CR line endings with a
   held trailing CR, one leading BOM stripped even split
   across chunks, field parsing (bare field names, one
   leading space), multi-data joining, and every two-chunk
   split of a mixed-ending stream yielding identical events
   and dispatch counts.  Overlap registered only: shaping
   from Codex_sse and Codex_json; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module S = Codex_sse

let registry =
  [
    "lf framing created delta completed";
    "crlf framing identical events";
    "cr only framing identical events";
    "mixed line endings one stream";
    "trailing cr held for next chunk";
    "bom stripped whole";
    "bom stripped split across chunks";
    "partial bom prefix not data";
    "comment lines ignored";
    "comment only block dispatches nothing";
    "event id retry only block dispatches nothing";
    "bare data line empty payload dispatched";
    "empty data value dispatched";
    "multi data lines joined with lf";
    "one leading space stripped only";
    "data without space accepted";
    "field name case sensitive";
    "unknown fields ignored beside data";
    "done payload dispatched and skipped";
    "unparseable payload dispatched and skipped";
    "wrong typed event skipped";
    "unknown event kind skipped";
    "completed stops later blocks same chunk";
    "feed after completed ignored";
    "failed error stops later blocks same chunk";
    "server model dedup across events";
    "server model change reemitted";
    "metadata order model before main";
    "every two chunk split identical";
    "byte by byte feeding identical";
    "partial line held until blank line";
    "blank lines without data between events";
    "usage carried on completed";
    "delta text carried verbatim";
    "stream closed and idle wording";
  ]

let registry_count = List.length registry

let created =
  "{\"type\":\"response.created\",\"response\":{\"id\":\"resp_1\"}}"

let delta text =
  Printf.sprintf
    "{\"type\":\"response.output_text.delta\",\"delta\":%S}" text

let completed =
  "{\"type\":\"response.completed\",\"response\":{\"id\":\"resp_1\",\
   \"usage\":{\"input_tokens\":10,\"input_tokens_details\":\
   {\"cached_tokens\":4},\"output_tokens\":5,\
   \"output_tokens_details\":{\"reasoning_tokens\":2},\
   \"total_tokens\":15},\"end_turn\":true}}"

let failed =
  "{\"type\":\"response.failed\",\"response\":{\"error\":\
   {\"code\":\"context_length_exceeded\",\"message\":\"too long\"}}}"

let names results =
  List.map
    (function
      | Ok e -> S.event_name e
      | Error e -> "error:" ^ Codex_api_error.to_string e)
    results

let feed_all chunks =
  let decoder = S.create_decoder () in
  let results, consumed =
    List.fold_left
      (fun (acc, total) chunk ->
        let events, n = S.feed_counted decoder chunk in
        (acc @ events, total + n))
      ([], 0) chunks
  in
  (names results, consumed)

let block payload = "data: " ^ payload ^ "\n\n"

let production_agrees () =
  registry_count = 35
  && feed_all [ block created ^ block (delta "Hel") ^ block completed ]
     = ([ "created"; "output_text_delta"; "completed" ], 3)
  && feed_all
       [
         "data: " ^ created ^ "\r\n\r\n" ^ "data: " ^ delta "Hel"
         ^ "\r\n\r\n" ^ "data: " ^ completed ^ "\r\n\r\n";
       ]
     = ([ "created"; "output_text_delta"; "completed" ], 3)
  && feed_all
       [
         "data: " ^ created ^ "\r\r" ^ "data: " ^ delta "Hel" ^ "\r\r"
         ^ "data: " ^ completed ^ "\r\r: end\n";
       ]
     = ([ "created"; "output_text_delta"; "completed" ], 3)
  && feed_all
       [
         "event: response.created\r\ndata: " ^ created ^ "\n\r\n"
         ^ "data: " ^ delta "x" ^ "\r\n\n" ^ "data: " ^ completed
         ^ "\n\n";
       ]
     = ([ "created"; "output_text_delta"; "completed" ], 3)
  (* a trailing CR is held: it may be half of a CRLF *)
  && feed_all [ "data: " ^ created ^ "\r"; "\r\n" ]
     = ([ "created" ], 1)
  && feed_all [ "\xEF\xBB\xBF" ^ block created ] = ([ "created" ], 1)
  && feed_all [ "\xEF"; "\xBB"; "\xBF" ^ block created ]
     = ([ "created" ], 1)
  && feed_all [ "\xEF\xBB"; "x\n\n" ] = ([], 0)
  (* comments and non-data fields dispatch nothing, so they
     do not reset the idle deadline upstream *)
  && feed_all [ ": keepalive\n\n" ^ block created ] = ([ "created" ], 1)
  && feed_all [ ": keepalive\n\n: another\n\n" ] = ([], 0)
  && feed_all [ "event: ping\nid: 7\nretry: 1000\n\n" ] = ([], 0)
  (* bare field name = empty value; empty payload still
     dispatches (and is then skipped as unparseable) *)
  && feed_all [ "data\n\n" ] = ([], 1)
  && feed_all [ "data:\n\n" ] = ([], 1)
  && feed_all [ "data: \n\n" ] = ([], 1)
  (* multi-data join: JSON split across data lines *)
  && feed_all
       [
         "data: {\"type\":\"response.output_text.delta\",\n\
          data: \"delta\":\"joined\"}\n\n";
       ]
     = ([ "output_text_delta" ], 1)
  && (match
        S.parse_sse_text
          "data:  {\"type\":\"response.output_text.delta\",\
           \"delta\":\"sp\"}\n\n"
      with
     | [ Ok (S.Output_text_delta "sp") ] -> true
     | _ -> false)
  && feed_all [ "data:" ^ created ^ "\n\n" ] = ([ "created" ], 1)
  && feed_all [ "Data: " ^ created ^ "\n\n" ] = ([], 0)
  && feed_all [ "foo: bar\ndata: " ^ created ^ "\n\n" ]
     = ([ "created" ], 1)
  (* [DONE] and garbage dispatch, then are skipped; the
     stream continues past them *)
  && feed_all [ block "[DONE]" ^ block (delta "after") ]
     = ([ "output_text_delta" ], 2)
  && feed_all [ block "not json" ^ block (delta "after") ]
     = ([ "output_text_delta" ], 2)
  && feed_all
       [
         block "{\"type\":\"response.output_text.delta\",\"delta\":3}"
         ^ block (delta "after");
       ]
     = ([ "output_text_delta" ], 2)
  && feed_all [ block "{\"type\":\"response.unknown\"}" ] = ([], 1)
  (* terminal conditions *)
  && feed_all [ block completed ^ block (delta "late") ]
     = ([ "completed" ], 1)
  && (let decoder = S.create_decoder () in
      let first = S.feed decoder (block completed) in
      List.length first = 1
      && S.feed_counted decoder (block (delta "late")) = ([], 0))
  && (match feed_all [ block failed ^ block (delta "late") ] with
     | [ name ], 1 -> String.length name > 6
     | _ -> false)
  (* server model: deduped, re-emitted on change, ordered
     before the main event *)
  && (let with_model model =
        Printf.sprintf
          "{\"type\":\"response.created\",\"response\":{\"id\":\"r\",\
           \"headers\":{\"openai-model\":%S}}}"
          model
      in
      feed_all
        [
          block (with_model "gpt-a") ^ block (with_model "gpt-a")
          ^ block (with_model "gpt-b");
        ]
      = ([
           "server_model"; "created"; "created"; "server_model";
           "created";
         ], 3))
  (* every two-chunk split of a mixed stream is identical *)
  && (let stream =
        ": hi\r\n" ^ "event: response.created\ndata: " ^ created
        ^ "\r\n\r\n" ^ "data: " ^ delta "Hel" ^ "\n\n" ^ "data: "
        ^ delta "lo" ^ "\r\r" ^ "data: " ^ completed ^ "\n\n"
      in
      let whole = feed_all [ stream ] in
      whole
      = ([
           "created"; "output_text_delta"; "output_text_delta";
           "completed";
         ], 4)
      && List.for_all
           (fun i ->
             feed_all
               [
                 String.sub stream 0 i;
                 String.sub stream i (String.length stream - i);
               ]
             = whole)
           (List.init (String.length stream + 1) (fun i -> i))
      && feed_all
           (List.init (String.length stream) (fun i ->
                String.make 1 stream.[i]))
         = whole)
  && feed_all [ "data: " ^ created ^ "\n" ] = ([], 0)
  && feed_all [ "\n\n\n" ^ block created ^ "\n\n" ] = ([ "created" ], 1)
  && (match S.parse_sse_text (block completed) with
     | [ Ok (S.Completed { token_usage = Some u; _ }) ] ->
         u.input_tokens = 10L && u.cached_input_tokens = 4L
         && u.reasoning_output_tokens = 2L && u.total_tokens = 15L
     | _ -> false)
  && (match S.parse_sse_text (block (delta "a\nb")) with
     | [ Ok (S.Output_text_delta text) ] -> text = "a\nb"
     | _ -> false)
  && Codex_api_error.to_string S.stream_closed_error
     = "stream error: stream closed before response.completed"
  && Codex_api_error.to_string S.idle_timeout_error
     = "stream error: idle timeout waiting for SSE"
