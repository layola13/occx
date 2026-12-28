(* Completeness deepening round 82 (2026-12-26): remote-control
   wire serde strictness execution本体, semantic 1:1 at 52baeae.
   Upstream shapes (app-server-transport remote_control
   protocol.rs): ClientEnvelope is a #[serde(flatten)]
   internally-tagged ClientEvent (client_message /
   client_message_chunk / ack / ping / client_closed) plus
   required client_id and Option stream_id / seq_id (u64) /
   cursor; chunk fields are usize/usize/usize/String, ack
   segment_id is Option<usize>; EnrollRemoteServerResponse,
   StartRemoteControlPairingResponse (manual_pairing_code
   Option<String>) and RemoteControlPairingStatusResponse
   (claimed bool) are plain derive structs.
   Earlier rounds left these decodes fail-open through the
   last-wins J.get helpers: a duplicated client_id / seq_id /
   segment_id / remote_control_token / pairing_code / claimed
   picked the later value (so a refresh whose duplicated
   server_id ended on the expected id passed the mismatch
   check, and claimed false-then-true read as claimed); a
   wrong-typed Option field (stream_id, seq_id, cursor, ack
   segment_id, manual_pairing_code) was silently masked as
   absent; negative / fractional seq_id and chunk counters were
   carried through OCaml integer spelling.  All fixed in
   Codex_remote_control with strict wire field helpers.
   Upstream leniency is preserved where it exists: unknown
   fields (duplicated or not) and fields belonging to another
   envelope variant are ignored, Option fields may be absent
   or null, empty strings are accepted, and chunk counters of
   zero decode (the reassembler drops them later).
   Overlap registered only: the appserver partition copies of
   the enroll/pairing field lists; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module R = Codex_remote_control
module J = Codex_json
module T = Codex_transport

let env text =
  match J.of_string text with
  | Ok json -> R.client_envelope_of_json json
  | Error _ -> None

let kind text =
  match env text with
  | None -> "none"
  | Some e -> (
      match e.R.event with
      | R.Client_message _ -> "message"
      | R.Client_message_chunk _ -> "chunk"
      | R.Client_ack _ -> "ack"
      | R.Client_ping -> "ping"
      | R.Client_closed -> "closed")

let outer text =
  Option.map
    (fun e -> (e.R.client_id, e.R.stream_id, e.R.seq_id, e.R.cursor))
    (env text)

let ack_segment text =
  match env text with
  | Some { R.event = R.Client_ack { segment_id }; _ } -> Some segment_id
  | _ -> None

let chunk_fields text =
  match env text with
  | Some
      {
        R.event =
          R.Client_message_chunk
            { segment_id; segment_count; message_size_bytes; _ };
        _;
      } ->
      Some (segment_id, segment_count, message_size_bytes)
  | _ -> None

let ping extra = "{\"type\":\"ping\",\"client_id\":\"c1\"" ^ extra ^ "}"

let chunk extra =
  "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
   \"segment_id\":0,\"segment_count\":2,\"message_size_bytes\":10,\
   \"message_chunk_base64\":\"AA==\"" ^ extra ^ "}"

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

(* ---------- A: envelope gate, tag, client_id ---------- *)

let gate_probes =
  [
    ("ping bare", kind (ping "") = "ping");
    ("closed bare", kind "{\"type\":\"client_closed\",\"client_id\":\"c1\"}" = "closed");
    ("client id first order", kind "{\"client_id\":\"c1\",\"type\":\"ping\"}" = "ping");
    ("empty client id accepted", outer "{\"type\":\"ping\",\"client_id\":\"\"}" = Some ("", None, None, None));
    ("array payload rejected", kind "[{\"type\":\"ping\"}]" = "none");
    ("string payload rejected", kind "\"ping\"" = "none");
    ("number payload rejected", kind "42" = "none");
    ("null payload rejected", kind "null" = "none");
    ("bool payload rejected", kind "true" = "none");
    ("invalid json rejected", kind "not json" = "none");
    ("trailing characters rejected", kind (ping "" ^ " x") = "none");
    ("missing type rejected", kind "{\"client_id\":\"c1\"}" = "none");
    ("null type rejected", kind "{\"type\":null,\"client_id\":\"c1\"}" = "none");
    ("numeric type rejected", kind "{\"type\":1,\"client_id\":\"c1\"}" = "none");
    ("object type rejected", kind "{\"type\":{},\"client_id\":\"c1\"}" = "none");
    ("unknown type rejected", kind "{\"type\":\"pong\",\"client_id\":\"c1\"}" = "none");
    ("capitalized type rejected", kind "{\"type\":\"Ping\",\"client_id\":\"c1\"}" = "none");
    ("hyphen type rejected", kind "{\"type\":\"client-message\",\"client_id\":\"c1\"}" = "none");
    ("empty type rejected", kind "{\"type\":\"\",\"client_id\":\"c1\"}" = "none");
    ( "duplicate type rejected",
      kind "{\"type\":\"client_closed\",\"type\":\"ping\",\"client_id\":\"c1\"}"
      = "none" );
    ( "duplicate type same rejected",
      kind "{\"type\":\"ping\",\"type\":\"ping\",\"client_id\":\"c1\"}" = "none" );
    ("missing client id rejected", kind "{\"type\":\"ping\"}" = "none");
    ("null client id rejected", kind "{\"type\":\"ping\",\"client_id\":null}" = "none");
    ("numeric client id rejected", kind "{\"type\":\"ping\",\"client_id\":7}" = "none");
    ( "duplicate client id rejected",
      kind "{\"type\":\"ping\",\"client_id\":\"a\",\"client_id\":\"b\"}" = "none" );
    ( "duplicate client id same rejected",
      kind "{\"type\":\"ping\",\"client_id\":\"a\",\"client_id\":\"a\"}" = "none" );
    ( "escaped duplicate client id rejected",
      kind "{\"type\":\"ping\",\"client_id\":\"a\",\"\\u0063lient_id\":\"b\"}"
      = "none" );
    ("unknown field ignored", kind (ping ",\"extra\":1") = "ping");
    ("duplicate unknown ignored", kind (ping ",\"extra\":1,\"extra\":2") = "ping");
    ("other variant field ignored", kind (ping ",\"segment_id\":\"bad\"") = "ping");
    ( "duplicate other variant field ignored",
      kind (ping ",\"message\":1,\"message\":2") = "ping" );
  ]

(* ---------- B: Option outer fields ---------- *)

let outer_probes =
  [
    ( "stream and cursor carried",
      outer (ping ",\"stream_id\":\"s1\",\"cursor\":\"cur\"")
      = Some ("c1", Some "s1", None, Some "cur") );
    ( "stream null absent",
      outer (ping ",\"stream_id\":null") = Some ("c1", None, None, None) );
    ("stream numeric rejected", kind (ping ",\"stream_id\":7") = "none");
    ("stream bool rejected", kind (ping ",\"stream_id\":true") = "none");
    ("stream object rejected", kind (ping ",\"stream_id\":{}") = "none");
    ( "duplicate stream rejected",
      kind (ping ",\"stream_id\":\"a\",\"stream_id\":\"b\"") = "none" );
    ( "cursor null absent",
      outer (ping ",\"cursor\":null") = Some ("c1", None, None, None) );
    ("cursor numeric rejected", kind (ping ",\"cursor\":7") = "none");
    ( "duplicate cursor rejected",
      kind (ping ",\"cursor\":\"a\",\"cursor\":\"b\"") = "none" );
    ( "seq carried",
      outer (ping ",\"seq_id\":42") = Some ("c1", None, Some 42L, None) );
    ( "seq zero carried",
      outer (ping ",\"seq_id\":0") = Some ("c1", None, Some 0L, None) );
    ( "seq minus zero is zero",
      outer (ping ",\"seq_id\":-0") = Some ("c1", None, Some 0L, None) );
    ( "seq null absent",
      outer (ping ",\"seq_id\":null") = Some ("c1", None, None, None) );
    ("seq negative rejected", kind (ping ",\"seq_id\":-1") = "none");
    ("seq fraction rejected", kind (ping ",\"seq_id\":1.0") = "none");
    ("seq exponent rejected", kind (ping ",\"seq_id\":1e3") = "none");
    ("seq string rejected", kind (ping ",\"seq_id\":\"42\"") = "none");
    ("seq bool rejected", kind (ping ",\"seq_id\":true") = "none");
    ( "duplicate seq rejected",
      kind (ping ",\"seq_id\":1,\"seq_id\":2") = "none" );
    ( "escaped duplicate seq rejected",
      kind (ping ",\"seq_id\":1,\"\\u0073eq_id\":2") = "none" );
    ( "seq i64 max carried",
      outer (ping ",\"seq_id\":9223372036854775807")
      = Some ("c1", None, Some Int64.max_int, None) );
    ( "seq above i64 saturates",
      outer (ping ",\"seq_id\":9223372036854775808")
      = Some ("c1", None, Some Int64.max_int, None) );
    ( "seq u64 max saturates",
      outer (ping ",\"seq_id\":18446744073709551615")
      = Some ("c1", None, Some Int64.max_int, None) );
    ("seq above u64 rejected", kind (ping ",\"seq_id\":18446744073709551616") = "none");
    ( "seq before type order",
      outer "{\"seq_id\":9,\"client_id\":\"c1\",\"type\":\"ping\"}"
      = Some ("c1", None, Some 9L, None) );
  ]

(* ---------- C: client_message variant ---------- *)

let message_probes =
  let msg extra =
    "{\"type\":\"client_message\",\"client_id\":\"c1\",\"message\":"
    ^ extra ^ "}"
  in
  [
    ("message object carried", kind (msg "{\"method\":\"x\"}") = "message");
    ("message null carried", kind (msg "null") = "message");
    ("message number carried", kind (msg "42") = "message");
    ("message array carried", kind (msg "[1,2]") = "message");
    ( "message missing rejected",
      kind "{\"type\":\"client_message\",\"client_id\":\"c1\"}" = "none" );
    ( "duplicate message rejected",
      kind
        "{\"type\":\"client_message\",\"client_id\":\"c1\",\
         \"message\":1,\"message\":2}"
      = "none" );
    ( "message chunk fields ignored",
      kind (msg "{\"method\":\"x\"},\"segment_id\":\"bad\"") = "message" );
    ( "message outer seq strict",
      kind (msg "{\"method\":\"x\"},\"seq_id\":-1") = "none" );
    ( "message value preserved",
      match env (msg "{\"id\":3,\"method\":\"m\"}") with
      | Some { R.event = R.Client_message value; _ } ->
          J.get_string "method" value = Some "m"
      | _ -> false );
  ]

(* ---------- D: chunk variant ---------- *)

let chunk_probes =
  [
    ("chunk bare", kind (chunk "") = "chunk");
    ("chunk fields carried", chunk_fields (chunk "") = Some (0, 2, 10));
    ( "chunk zero counters decode",
      chunk_fields
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":0,\"message_size_bytes\":0,\
         \"message_chunk_base64\":\"\"}"
      = Some (0, 0, 0) );
    ( "chunk minus zero segment",
      chunk_fields
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":-0,\"segment_count\":1,\"message_size_bytes\":1,\
         \"message_chunk_base64\":\"AA==\"}"
      = Some (0, 1, 1) );
    ( "chunk missing segment id",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_count\":2,\"message_size_bytes\":10,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk missing segment count",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"message_size_bytes\":10,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk missing size",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":2,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk missing base64",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":2,\"message_size_bytes\":10}"
      = "none" );
    ( "chunk null base64 rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":2,\"message_size_bytes\":10,\
         \"message_chunk_base64\":null}"
      = "none" );
    ( "chunk numeric base64 rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":2,\"message_size_bytes\":10,\
         \"message_chunk_base64\":7}"
      = "none" );
    ( "chunk negative segment rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":-1,\"segment_count\":2,\"message_size_bytes\":10,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk fractional count rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":2.0,\"message_size_bytes\":10,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk exponent size rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":0,\"segment_count\":2,\"message_size_bytes\":1e1,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk string segment rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":\"0\",\"segment_count\":2,\"message_size_bytes\":10,\
         \"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ( "chunk duplicate segment rejected",
      kind (chunk ",\"segment_id\":1") = "none" );
    ( "chunk duplicate count rejected",
      kind (chunk ",\"segment_count\":3") = "none" );
    ( "chunk duplicate size rejected",
      kind (chunk ",\"message_size_bytes\":11") = "none" );
    ( "chunk duplicate base64 rejected",
      kind (chunk ",\"message_chunk_base64\":\"AQ==\"") = "none" );
    ( "chunk huge segment saturates",
      chunk_fields
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":18446744073709551615,\"segment_count\":2,\
         \"message_size_bytes\":10,\"message_chunk_base64\":\"AA==\"}"
      = Some (max_int, 2, 10) );
    ( "chunk above u64 rejected",
      kind
        "{\"type\":\"client_message_chunk\",\"client_id\":\"c1\",\
         \"segment_id\":18446744073709551616,\"segment_count\":2,\
         \"message_size_bytes\":10,\"message_chunk_base64\":\"AA==\"}"
      = "none" );
    ("chunk unknown field ignored", kind (chunk ",\"extra\":[1]") = "chunk");
    ( "chunk message field ignored",
      kind (chunk ",\"message\":\"bad\"") = "chunk" );
    ( "chunk outer cursor strict",
      kind (chunk ",\"cursor\":7") = "none" );
  ]

(* ---------- E: ack / round-trip / server serialize ---------- *)

let ack_probes =
  let ack extra =
    "{\"type\":\"ack\",\"client_id\":\"c1\"" ^ extra ^ "}"
  in
  [
    ("ack bare segment absent", ack_segment (ack "") = Some None);
    ("ack segment carried", ack_segment (ack ",\"segment_id\":5") = Some (Some 5));
    ("ack segment null absent", ack_segment (ack ",\"segment_id\":null") = Some None);
    ( "ack segment minus zero",
      ack_segment (ack ",\"segment_id\":-0") = Some (Some 0) );
    ("ack segment negative rejected", kind (ack ",\"segment_id\":-1") = "none");
    ("ack segment fraction rejected", kind (ack ",\"segment_id\":1.5") = "none");
    ("ack segment string rejected", kind (ack ",\"segment_id\":\"5\"") = "none");
    ("ack segment bool rejected", kind (ack ",\"segment_id\":true") = "none");
    ( "ack duplicate segment rejected",
      kind (ack ",\"segment_id\":1,\"segment_id\":2") = "none" );
    ( "ack huge segment saturates",
      ack_segment (ack ",\"segment_id\":18446744073709551615")
      = Some (Some max_int) );
    ("ack above u64 rejected", kind (ack ",\"segment_id\":18446744073709551616") = "none");
    ( "ack seq carried as cursor",
      outer (ack ",\"seq_id\":8,\"stream_id\":\"s\"")
      = Some ("c1", Some "s", Some 8L, None) );
    ( "roundtrip ping outer fields",
      let e =
        {
          R.event = R.Client_ping;
          client_id = "c9";
          stream_id = Some "s9";
          seq_id = Some 9L;
          cursor = Some "cur9";
        }
      in
      R.client_envelope_of_json (R.client_envelope_to_json e) = Some e );
    ( "roundtrip ack without segment",
      let e =
        {
          R.event = R.Client_ack { segment_id = None };
          client_id = "c9";
          stream_id = None;
          seq_id = None;
          cursor = None;
        }
      in
      R.client_envelope_of_json (R.client_envelope_to_json e) = Some e );
    ( "roundtrip chunk",
      let e =
        {
          R.event =
            R.Client_message_chunk
              {
                segment_id = 1;
                segment_count = 3;
                message_size_bytes = 12;
                message_chunk_base64 = "AA==";
              };
          client_id = "c9";
          stream_id = Some "s9";
          seq_id = Some 4L;
          cursor = None;
        }
      in
      R.client_envelope_of_json (R.client_envelope_to_json e) = Some e );
    ( "server pong serialize",
      J.to_string
        (R.server_envelope_to_json
           {
             R.s_event = R.Server_pong R.Pong_active;
             s_client_id = "c1";
             s_stream_id = "s1";
             s_seq_id = 3L;
           })
      = "{\"type\":\"pong\",\"status\":\"active\",\"client_id\":\"c1\",\
         \"stream_id\":\"s1\",\"seq_id\":3}" );
    ( "server pong unknown serialize",
      contains
        (J.to_string
           (R.server_envelope_to_json
              {
                R.s_event = R.Server_pong R.Pong_unknown;
                s_client_id = "c1";
                s_stream_id = "s1";
                s_seq_id = 3L;
              }))
        "\"status\":\"unknown\"" );
    ( "server ack serialize",
      contains
        (J.to_string
           (R.server_envelope_to_json
              {
                R.s_event = R.Server_ack;
                s_client_id = "c1";
                s_stream_id = "s1";
                s_seq_id = 0L;
              }))
        "\"type\":\"ack\"" );
  ]

(* ---------- F: enroll / refresh responses ---------- *)

let target =
  match R.normalize_remote_control_url "https://chatgpt.com/backend-api" with
  | Ok target -> target
  | Error _ -> failwith "target"

let respond body _req =
  R.Responded { status = 200; headers = []; body }

let enroll_body extra =
  "{\"server_id\":\"srv1\",\"environment_id\":\"env1\",\
   \"remote_control_token\":\"tok1\",\
   \"expires_at\":\"2030-01-01T00:00:00Z\"" ^ extra ^ "}"

let enroll_fields text =
  match J.of_string text with
  | Ok json -> R.enroll_response_fields json
  | Error _ -> None

let enroll_with body =
  R.enroll_server ~send:(respond body) ~now:(fun () -> 1000.0)
    ~jitter_ms:(fun () -> 0) ~target ~auth_headers:[]
    ~account_id:"acct" ~installation_id:"inst" ~server_name:"srv"
    ~os:"linux" ~arch:"x86_64" ~app_server_version:"1"

let fresh_enrollment () =
  {
    R.target;
    account_id = "acct";
    environment_id = "env1";
    server_id = "srv1";
    server_name = "srv";
    remote_control_token = None;
    expires_at = None;
    next_refresh_at = None;
  }

let refresh_with enrollment body =
  R.refresh_server ~send:(respond body) ~now:(fun () -> 1000.0)
    ~jitter_ms:(fun () -> 0) ~backoff_secs:(fun () -> 30)
    ~auth_headers:[] ~installation_id:"inst" enrollment

let enroll_probes =
  [
    ( "enroll fields carried",
      enroll_fields (enroll_body "")
      = Some ("srv1", "env1", "tok1", "2030-01-01T00:00:00Z") );
    ("enroll unknown ignored", enroll_fields (enroll_body ",\"extra\":1") <> None);
    ( "enroll duplicate unknown ignored",
      enroll_fields (enroll_body ",\"extra\":1,\"extra\":2") <> None );
    ("enroll non-object rejected", enroll_fields "[1]" = None);
    ( "enroll missing server rejected",
      enroll_fields
        "{\"environment_id\":\"e\",\"remote_control_token\":\"t\",\
         \"expires_at\":\"x\"}"
      = None );
    ( "enroll missing environment rejected",
      enroll_fields
        "{\"server_id\":\"s\",\"remote_control_token\":\"t\",\
         \"expires_at\":\"x\"}"
      = None );
    ( "enroll missing token rejected",
      enroll_fields
        "{\"server_id\":\"s\",\"environment_id\":\"e\",\"expires_at\":\"x\"}"
      = None );
    ( "enroll missing expiry rejected",
      enroll_fields
        "{\"server_id\":\"s\",\"environment_id\":\"e\",\
         \"remote_control_token\":\"t\"}"
      = None );
    ( "enroll null token rejected",
      enroll_fields
        "{\"server_id\":\"s\",\"environment_id\":\"e\",\
         \"remote_control_token\":null,\"expires_at\":\"x\"}"
      = None );
    ( "enroll numeric server rejected",
      enroll_fields
        "{\"server_id\":7,\"environment_id\":\"e\",\
         \"remote_control_token\":\"t\",\"expires_at\":\"x\"}"
      = None );
    ( "enroll duplicate server rejected",
      enroll_fields (enroll_body ",\"server_id\":\"srv2\"") = None );
    ( "enroll duplicate environment rejected",
      enroll_fields (enroll_body ",\"environment_id\":\"env2\"") = None );
    ( "enroll duplicate token rejected",
      enroll_fields (enroll_body ",\"remote_control_token\":\"tok2\"") = None );
    ( "enroll duplicate expiry rejected",
      enroll_fields (enroll_body ",\"expires_at\":\"2031-01-01T00:00:00Z\"")
      = None );
    ( "enroll escaped duplicate token rejected",
      enroll_fields (enroll_body ",\"remote_control_\\u0074oken\":\"tok2\"")
      = None );
    ( "enroll empty strings decode",
      enroll_fields
        "{\"server_id\":\"\",\"environment_id\":\"\",\
         \"remote_control_token\":\"\",\"expires_at\":\"\"}"
      = Some ("", "", "", "") );
    ( "enroll server stores token",
      match enroll_with (enroll_body "") with
      | Ok e ->
          e.R.server_id = "srv1" && e.R.environment_id = "env1"
          && e.R.remote_control_token = Some "tok1"
          && e.R.expires_at <> None
      | Error _ -> false );
    ( "enroll server duplicate token fails",
      match enroll_with (enroll_body ",\"remote_control_token\":\"tok2\"") with
      | Error _ -> true
      | Ok _ -> false );
    ( "enroll server missing field fails",
      match enroll_with "{\"server_id\":\"srv1\"}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "refresh stores new token",
      let e = fresh_enrollment () in
      match refresh_with e (enroll_body "") with
      | Ok () -> e.R.remote_control_token = Some "tok1"
      | Error _ -> false );
    ( "refresh duplicate token fails closed",
      let e = fresh_enrollment () in
      match
        refresh_with e (enroll_body ",\"remote_control_token\":\"tok2\"")
      with
      | Error _ -> e.R.remote_control_token = None
      | Ok () -> false );
    ( "refresh duplicate server last match fails",
      let e = fresh_enrollment () in
      match
        refresh_with e
          "{\"server_id\":\"other\",\"server_id\":\"srv1\",\
           \"environment_id\":\"env1\",\"remote_control_token\":\"tok1\",\
           \"expires_at\":\"2030-01-01T00:00:00Z\"}"
      with
      | Error _ -> e.R.remote_control_token = None
      | Ok () -> false );
    ( "refresh mismatched server fails",
      let e = fresh_enrollment () in
      match
        refresh_with e
          "{\"server_id\":\"other\",\"environment_id\":\"env1\",\
           \"remote_control_token\":\"tok1\",\
           \"expires_at\":\"2030-01-01T00:00:00Z\"}"
      with
      | Error _ -> e.R.remote_control_token = None
      | Ok () -> false );
  ]

(* ---------- G: pairing start / status ---------- *)

let paired_enrollment () =
  let e = fresh_enrollment () in
  e.R.remote_control_token <- Some "tok1";
  e.R.expires_at <- Some 4_000_000_000.0;
  e

let pair_body extra =
  "{\"pairing_code\":\"pair1\",\"server_id\":\"srv1\",\
   \"environment_id\":\"env1\",\"expires_at\":\"2030-01-01T00:00:00Z\""
  ^ extra ^ "}"

let pair_with body =
  R.start_pairing ~send:(respond body) ~now:(fun () -> 1000.0)
    ~jitter_ms:(fun () -> 0) (paired_enrollment ()) ~manual_code:true

let status_with body =
  R.pairing_status ~send:(respond body) ~now:(fun () -> 1000.0)
    ~jitter_ms:(fun () -> 0) (paired_enrollment ())
    (R.Pairing_code "pair1")

let pair_ok body = match pair_with body with Ok _ -> true | Error _ -> false

let pairing_probes =
  [
    ( "pairing carried",
      match pair_with (pair_body "") with
      | Ok p ->
          p.R.pairing_code = "pair1" && p.R.manual_pairing_code = None
          && p.R.environment_id = "env1" && p.R.expires_at > 0L
      | Error _ -> false );
    ( "pairing manual carried",
      match pair_with (pair_body ",\"manual_pairing_code\":\"ABCD-EFGH\"") with
      | Ok p -> p.R.manual_pairing_code = Some "ABCD-EFGH"
      | Error _ -> false );
    ( "pairing manual null absent",
      match pair_with (pair_body ",\"manual_pairing_code\":null") with
      | Ok p -> p.R.manual_pairing_code = None
      | Error _ -> false );
    ( "pairing manual numeric fails",
      not (pair_ok (pair_body ",\"manual_pairing_code\":7")) );
    ( "pairing manual bool fails",
      not (pair_ok (pair_body ",\"manual_pairing_code\":true")) );
    ( "pairing duplicate manual fails",
      not
        (pair_ok
           (pair_body
              ",\"manual_pairing_code\":\"AAAA\",\"manual_pairing_code\":\"BBBB\""))
    );
    ( "pairing duplicate code fails",
      not (pair_ok (pair_body ",\"pairing_code\":\"pair2\"")) );
    ( "pairing duplicate server last match fails",
      not
        (pair_ok
           "{\"pairing_code\":\"pair1\",\"server_id\":\"other\",\
            \"server_id\":\"srv1\",\"environment_id\":\"env1\",\
            \"expires_at\":\"2030-01-01T00:00:00Z\"}") );
    ( "pairing duplicate environment fails",
      not (pair_ok (pair_body ",\"environment_id\":\"env2\"")) );
    ( "pairing duplicate expiry fails",
      not (pair_ok (pair_body ",\"expires_at\":\"2031-01-01T00:00:00Z\"")) );
    ( "pairing missing code fails",
      not
        (pair_ok
           "{\"server_id\":\"srv1\",\"environment_id\":\"env1\",\
            \"expires_at\":\"2030-01-01T00:00:00Z\"}") );
    ( "pairing numeric code fails",
      not
        (pair_ok
           "{\"pairing_code\":7,\"server_id\":\"srv1\",\
            \"environment_id\":\"env1\",\
            \"expires_at\":\"2030-01-01T00:00:00Z\"}") );
    ( "pairing unknown ignored", pair_ok (pair_body ",\"extra\":1") );
    ("pairing non-object fails", not (pair_ok "[1]"));
    ("pairing invalid json fails", not (pair_ok "not json"));
    ( "pairing request manual flag",
      let captured = ref "" in
      let send (req : T.http_request) =
        captured := Option.value req.T.body ~default:"";
        respond (pair_body "") req
      in
      match
        R.start_pairing ~send ~now:(fun () -> 1000.0)
          ~jitter_ms:(fun () -> 0) (paired_enrollment ()) ~manual_code:false
      with
      | Ok _ -> !captured = "{\"manual_code\":false}"
      | Error _ -> false );
    ("status claimed true", status_with "{\"claimed\":true}" = Ok true);
    ("status claimed false", status_with "{\"claimed\":false}" = Ok false);
    ( "status unknown ignored",
      status_with "{\"claimed\":true,\"extra\":1}" = Ok true );
    ( "status duplicate claimed false true fails",
      match status_with "{\"claimed\":false,\"claimed\":true}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "status duplicate claimed true false fails",
      match status_with "{\"claimed\":true,\"claimed\":false}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "status missing claimed fails",
      match status_with "{}" with Error _ -> true | Ok _ -> false );
    ( "status string claimed fails",
      match status_with "{\"claimed\":\"true\"}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "status numeric claimed fails",
      match status_with "{\"claimed\":1}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "status null claimed fails",
      match status_with "{\"claimed\":null}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "status non-object fails",
      match status_with "true" with Error _ -> true | Ok _ -> false );
    ( "status request pairing code",
      J.to_string (R.pairing_status_request_json (R.Pairing_code "p1"))
      = "{\"pairing_code\":\"p1\"}" );
    ( "status request manual code",
      J.to_string
        (R.pairing_status_request_json (R.Manual_pairing_code "ABCD"))
      = "{\"manual_pairing_code\":\"ABCD\"}" );
    ( "preview redacts duplicate tokens",
      let preview =
        R.preview_response_body
          "{\"remote_control_token\":\"secret1\",\
           \"remote_control_token\":\"secret2\",\"pairing_code\":\"pair1\"}"
      in
      (not (contains preview "secret1"))
      && (not (contains preview "secret2"))
      && not (contains preview "pair1") );
    ( "preview redacts manual code",
      not
        (contains
           (R.preview_response_body "{\"manual_pairing_code\":\"ABCD-EFGH\"}")
           "ABCD-EFGH") );
    ("preview empty body", R.preview_response_body "  " = "<empty>");
  ]

let probes =
  gate_probes @ outer_probes @ message_probes @ chunk_probes @ ack_probes
  @ enroll_probes @ pairing_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
