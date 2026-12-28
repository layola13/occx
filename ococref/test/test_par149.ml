(* par149: event/subscribe dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 57-case matrix + live filter cases,
   127.0.0.1 probes only):
   - Already matched: types parsing (empty/dup/comma/plus/space/
     rpc../unicode/bad pct/bad utf8/no-eq/semicolon/bracket/
     case key), unknown/location/directory query ignored,
     auth_token ok/bad/empty, trailing/double slash, origin
     allowed/evil/null, accept json, last-event-id, HEAD ok,
     noauth/wrong/bearer 401, gzip stream uncompressed,
     live filtered/unfiltered/rpc session.created delivery.
     Remaining diffs are known: legacy Web bundle fidelity,
     Node bare-404/OPTIONS framing (chunked vs content-length),
     brotli and gzip byte-level compression differences.
   - Diff fixed: with two or more types values the invalid-types
     400 message renders "... (1521 more chars)" instead of the
     single-value "(4061 more chars)" (array element decode).
   - Diff fixed: the invalid-types 400 bypassed the compression
     middleware on the direct stream paths, and HEAD skipped
     compression entirely; the original answers gzip with the
     compressed content-length in both cases. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par149: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path headers =
  match
    Http_server.parse_request
      (Printf.sprintf "%s %s HTTP/1.1\r\nhost: localhost\r\n%s\r\n"
         method_ path headers)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  check "single count"
    (contains (Protocol.event_types_expected_message_for 1)
       "(4061 more chars)");
  check "multi count"
    (contains (Protocol.event_types_expected_message_for 2)
       "(1521 more chars)");
  check "multi prefix same"
    (String.sub (Protocol.event_types_expected_message_for 3) 0 100
    = String.sub Protocol.event_types_expected_message 0 100);
  let multi =
    Server_sse.invalid_types_response
      (request_of "GET" "/api/event?types=bogus&types=session.created"
         "")
  in
  check "multi status" (multi.status = 400);
  check "multi body count" (contains multi.body "(1521 more chars)");
  let single =
    Server_sse.invalid_types_response
      (request_of "GET" "/api/event?types=bogus" "")
  in
  check "single body count" (contains single.body "(4061 more chars)");
  let gzipped =
    Server_sse.invalid_types_response
      (request_of "GET" "/api/event?types=bogus"
         "accept-encoding: gzip\r\n")
  in
  check "gzip encoding header"
    (List.assoc_opt "content-encoding" gzipped.headers = Some "gzip");
  check "gzip body compressed"
    (String.length gzipped.body < String.length single.body
    && not (contains gzipped.body "InvalidRequestError"));
  let handler _ _ _ = None in
  let head =
    Http_server.handle ~handler
      (request_of "HEAD" "/api/event?types=bogus"
         "accept-encoding: gzip\r\n")
  in
  check "head gzip status" (head.status = 400);
  check "head gzip encoding"
    (List.assoc_opt "content-encoding" head.headers = Some "gzip");
  check "head body stripped" (head.body = "");
  check "head compressed length"
    (match List.assoc_opt "content-length" head.headers with
     | Some value ->
         int_of_string value < String.length single.body
     | None -> false);
  print_endline "par149 ok"
