(* Completeness deepening round 77 (2026-12-26): codex-api
   realtime_websocket protocol_common/protocol_v1/protocol_v2/
   protocol_frameless_bidi wire strictness execution本体,
   semantic 1:1 at 52baeae.  Upstream shape: payloads decode
   as serde_json::Value (duplicate keys collapse last-wins, a
   missing/non-string "type" drops the event), audio fields go
   through Value::as_u64 then u32/u16 try_from (v1 requires
   sample_rate/channels, v2 defaults 24000/1, a present-but-
   invalid "channels" never falls back to "num_channels"),
   string fields are as_str-gated with the documented fallback
   chains (delta/data, call_id/id, response.id/response_id,
   message/error.message/error Value Display), and
   extract_input_transcript trims with Rust Unicode trim.
   Earlier rounds left Codex_realtime fail-open: its int_field
   accepted negative and over-width sample_rate/channels/
   samples_per_channel and fell back from an invalid
   "channels" to "num_channels", the error fallback printed
   the raw JSON (insertion order, duplicate keys, unnormalized
   floats) instead of serde Value Display (BTreeMap sorted
   keys, duplicates collapsed, ryu float respelling), and
   transcript extraction trimmed ASCII only; the backend-
   identity copy shared the error-Display gap and read u64
   fields with OCaml spellings.  All fixed in Codex_realtime,
   Codex_json (as_u64/value_display) and the backend copy;
   this module executes them with negative probes.  Upstream
   leniency is preserved where it exists: unknown event types
   and missing optional strings drop or default exactly as
   upstream, item.added carries any JSON value including
   null, and speech_started/response lifecycle events fire
   with a missing id.  Overlap registered only: the two
   realtime parse copies above; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module R = Codex_realtime
module B = Codex_provider_backend_identity_realtime_protocol_root_semantics
module J = Codex_json

let v1 payload = R.parse_event_v1 payload
let v2 payload = R.parse_event_v2 payload
let frameless payload = R.parse_frameless_event payload

let audio_v1 extra =
  v1
    ("{\"type\":\"conversation.output_audio.delta\",\"delta\":\"AA==\""
   ^ extra)

let audio_v1_ok extra =
  match audio_v1 extra with Some (R.Audio_out _) -> true | _ -> false

let audio_v1_field extra pick =
  match audio_v1 extra with Some (R.Audio_out f) -> pick f | _ -> None

let audio_v2 extra =
  v2 ("{\"type\":\"response.output_audio.delta\",\"delta\":\"AA==\"" ^ extra)

let audio_v2_field extra pick =
  match audio_v2 extra with Some (R.Audio_out f) -> pick f | _ -> None

let err parser payload =
  match parser payload with Some (R.Error_event m) -> Some m | _ -> None

(* ---------- A: payload gate ---------- *)

let gate_probes =
  [
    ("invalid json dropped", v1 "not json" = None);
    ("empty payload dropped", v2 "" = None);
    ("trailing characters dropped", v1 "{\"type\":\"error\"} x" = None);
    ("array payload dropped", v1 "[{\"type\":\"error\"}]" = None);
    ("string payload dropped", frameless "\"error\"" = None);
    ("number payload dropped", v2 "42" = None);
    ("null payload dropped", v1 "null" = None);
    ("missing type dropped", v1 "{\"delta\":\"x\"}" = None);
    ("numeric type dropped", v1 "{\"type\":1}" = None);
    ("null type dropped", v2 "{\"type\":null}" = None);
    ("object type dropped", frameless "{\"type\":{}}" = None);
    ( "duplicate type last wins",
      err v1 "{\"type\":\"unknown\",\"type\":\"error\",\"message\":\"m\"}"
      = Some "m" );
    ( "duplicate type last wins drops",
      v1 "{\"type\":\"error\",\"type\":\"unknown\",\"message\":\"m\"}" = None );
    ("unknown v1 type dropped", v1 "{\"type\":\"session.started\"}" = None);
    ("unknown v2 type dropped", v2 "{\"type\":\"turn.done\"}" = None);
    ( "unknown frameless type dropped",
      frameless "{\"type\":\"response.done\"}" = None );
    ( "leading zeros number dropped",
      audio_v1 ",\"sample_rate\":024000,\"channels\":1}" = None );
    ( "hex number dropped",
      audio_v1 ",\"sample_rate\":0x5dc0,\"channels\":1}" = None );
  ]

(* ---------- B: v1 audio as_u64 + width ---------- *)

let v1_audio_probes =
  let base = ",\"sample_rate\":24000,\"channels\":2}" in
  [
    ("v1 audio base accepted", audio_v1_ok base);
    ( "v1 sample rate carried",
      audio_v1_field base (fun f -> Some f.R.sample_rate) = Some 24000 );
    ( "v1 channels carried",
      audio_v1_field base (fun f -> Some f.R.num_channels) = Some 2 );
    ("v1 sample rate zero accepted", audio_v1_ok ",\"sample_rate\":0,\"channels\":1}");
    ( "v1 sample rate u32 max accepted",
      audio_v1_field ",\"sample_rate\":4294967295,\"channels\":1}"
        (fun f -> Some f.R.sample_rate)
      = Some 4294967295 );
    ( "v1 sample rate above u32 rejected",
      audio_v1 ",\"sample_rate\":4294967296,\"channels\":1}" = None );
    ( "v1 sample rate u64 max rejected",
      audio_v1 ",\"sample_rate\":18446744073709551615,\"channels\":1}" = None );
    ( "v1 sample rate above u64 rejected",
      audio_v1 ",\"sample_rate\":18446744073709551616,\"channels\":1}" = None );
    ("v1 sample rate negative rejected", audio_v1 ",\"sample_rate\":-1,\"channels\":1}" = None);
    ( "v1 sample rate minus zero is zero",
      audio_v1_field ",\"sample_rate\":-0,\"channels\":1}"
        (fun f -> Some f.R.sample_rate)
      = Some 0 );
    ("v1 sample rate float rejected", audio_v1 ",\"sample_rate\":24000.0,\"channels\":1}" = None);
    ("v1 sample rate exponent rejected", audio_v1 ",\"sample_rate\":2.4e4,\"channels\":1}" = None);
    ("v1 sample rate string rejected", audio_v1 ",\"sample_rate\":\"24000\",\"channels\":1}" = None);
    ("v1 sample rate null rejected", audio_v1 ",\"sample_rate\":null,\"channels\":1}" = None);
    ("v1 sample rate missing rejected", audio_v1 ",\"channels\":1}" = None);
    ("v1 channels zero accepted", audio_v1_ok ",\"sample_rate\":24000,\"channels\":0}");
    ( "v1 channels u16 max accepted",
      audio_v1_field ",\"sample_rate\":24000,\"channels\":65535}"
        (fun f -> Some f.R.num_channels)
      = Some 65535 );
    ("v1 channels above u16 rejected", audio_v1 ",\"sample_rate\":24000,\"channels\":65536}" = None);
    ("v1 channels negative rejected", audio_v1 ",\"sample_rate\":24000,\"channels\":-1}" = None);
    ("v1 channels float rejected", audio_v1 ",\"sample_rate\":24000,\"channels\":1.0}" = None);
    ( "v1 num channels fallback used",
      audio_v1_field ",\"sample_rate\":24000,\"num_channels\":3}"
        (fun f -> Some f.R.num_channels)
      = Some 3 );
    ( "v1 invalid channels no fallback",
      audio_v1 ",\"sample_rate\":24000,\"channels\":\"bad\",\"num_channels\":1}"
      = None );
    ( "v1 over-width channels no fallback",
      audio_v1 ",\"sample_rate\":24000,\"channels\":65536,\"num_channels\":1}"
      = None );
    ( "v1 null channels no fallback",
      audio_v1 ",\"sample_rate\":24000,\"channels\":null,\"num_channels\":1}"
      = None );
    ("v1 channels both missing rejected", audio_v1 ",\"sample_rate\":24000}" = None);
    ( "v1 samples per channel carried",
      audio_v1_field
        ",\"sample_rate\":24000,\"channels\":1,\"samples_per_channel\":480}"
        (fun f -> f.R.samples_per_channel)
      = Some 480 );
    ( "v1 samples above u32 absent",
      audio_v1_field
        ",\"sample_rate\":24000,\"channels\":1,\"samples_per_channel\":4294967296}"
        (fun f -> Some f.R.samples_per_channel)
      = Some None );
    ( "v1 samples negative absent",
      audio_v1_field
        ",\"sample_rate\":24000,\"channels\":1,\"samples_per_channel\":-5}"
        (fun f -> Some f.R.samples_per_channel)
      = Some None );
    ( "v1 samples float absent",
      audio_v1_field
        ",\"sample_rate\":24000,\"channels\":1,\"samples_per_channel\":48.0}"
        (fun f -> Some f.R.samples_per_channel)
      = Some None );
    ( "v1 item id always absent",
      audio_v1_field ",\"sample_rate\":24000,\"channels\":1,\"item_id\":\"i1\"}"
        (fun f -> Some f.R.item_id)
      = Some None );
    ( "v1 data fallback when delta missing",
      (match
         v1
           "{\"type\":\"conversation.output_audio.delta\",\"data\":\"BB==\",\"sample_rate\":24000,\"channels\":1}"
       with
       | Some (R.Audio_out f) -> f.R.data = "BB=="
       | _ -> false) );
    ( "v1 data fallback when delta non-string",
      (match
         v1
           "{\"type\":\"conversation.output_audio.delta\",\"delta\":1,\"data\":\"BB==\",\"sample_rate\":24000,\"channels\":1}"
       with
       | Some (R.Audio_out f) -> f.R.data = "BB=="
       | _ -> false) );
    ( "v1 delta preferred over data",
      audio_v1_field ",\"data\":\"BB==\",\"sample_rate\":24000,\"channels\":1}"
        (fun f -> Some f.R.data)
      = Some "AA==" );
    ( "v1 audio data both missing rejected",
      v1 "{\"type\":\"conversation.output_audio.delta\",\"sample_rate\":24000,\"channels\":1}"
      = None );
  ]

(* ---------- C: v2 audio defaults ---------- *)

let v2_audio_probes =
  [
    ( "v2 audio defaults",
      audio_v2_field "}" (fun f -> Some (f.R.sample_rate, f.R.num_channels))
      = Some (24000, 1) );
    ( "v2 sample rate carried",
      audio_v2_field ",\"sample_rate\":16000}" (fun f -> Some f.R.sample_rate)
      = Some 16000 );
    ( "v2 sample rate above u32 defaults",
      audio_v2_field ",\"sample_rate\":4294967296}"
        (fun f -> Some f.R.sample_rate)
      = Some 24000 );
    ( "v2 sample rate negative defaults",
      audio_v2_field ",\"sample_rate\":-1}" (fun f -> Some f.R.sample_rate)
      = Some 24000 );
    ( "v2 sample rate float defaults",
      audio_v2_field ",\"sample_rate\":24000.0}"
        (fun f -> Some f.R.sample_rate)
      = Some 24000 );
    ( "v2 sample rate string defaults",
      audio_v2_field ",\"sample_rate\":\"16000\"}"
        (fun f -> Some f.R.sample_rate)
      = Some 24000 );
    ( "v2 channels carried",
      audio_v2_field ",\"channels\":2}" (fun f -> Some f.R.num_channels)
      = Some 2 );
    ( "v2 num channels fallback used",
      audio_v2_field ",\"num_channels\":4}" (fun f -> Some f.R.num_channels)
      = Some 4 );
    ( "v2 invalid channels defaults not fallback",
      audio_v2_field ",\"channels\":\"bad\",\"num_channels\":4}"
        (fun f -> Some f.R.num_channels)
      = Some 1 );
    ( "v2 over-width channels defaults",
      audio_v2_field ",\"channels\":65536}" (fun f -> Some f.R.num_channels)
      = Some 1 );
    ( "v2 samples invalid absent",
      audio_v2_field ",\"samples_per_channel\":-1}"
        (fun f -> Some f.R.samples_per_channel)
      = Some None );
    ( "v2 item id carried",
      audio_v2_field ",\"item_id\":\"i9\"}" (fun f -> f.R.item_id) = Some "i9" );
    ( "v2 item id non-string absent",
      audio_v2_field ",\"item_id\":9}" (fun f -> Some f.R.item_id) = Some None );
    ( "v2 audio delta missing rejected",
      v2 "{\"type\":\"response.output_audio.delta\",\"data\":\"BB==\"}" = None );
    ( "v2 audio alias accepted",
      match
        v2 "{\"type\":\"response.audio.delta\",\"delta\":\"AA==\"}"
      with
      | Some (R.Audio_out _) -> true
      | _ -> false );
  ]

(* ---------- D: session + error common ---------- *)

let common_probes =
  [
    ( "session updated carried",
      match
        v1
          "{\"type\":\"session.updated\",\"session\":{\"id\":\"s1\",\"instructions\":\"go\"}}"
      with
      | Some (R.Session_updated { realtime_session_id; instructions }) ->
          realtime_session_id = "s1" && instructions = Some "go"
      | _ -> false );
    ( "session instructions non-string absent",
      match
        v1 "{\"type\":\"session.updated\",\"session\":{\"id\":\"s1\",\"instructions\":1}}"
      with
      | Some (R.Session_updated { instructions; _ }) -> instructions = None
      | _ -> false );
    ( "session id missing dropped",
      v1 "{\"type\":\"session.updated\",\"session\":{\"instructions\":\"go\"}}"
      = None );
    ( "session id non-string dropped",
      v1 "{\"type\":\"session.updated\",\"session\":{\"id\":1}}" = None );
    ( "session non-object dropped",
      v1 "{\"type\":\"session.updated\",\"session\":\"s1\"}" = None );
    ( "session missing dropped", v2 "{\"type\":\"session.updated\"}" = None );
    ( "frameless session started accepted",
      match
        frameless "{\"type\":\"session.started\",\"session\":{\"id\":\"s2\"}}"
      with
      | Some (R.Session_updated { realtime_session_id; _ }) ->
          realtime_session_id = "s2"
      | _ -> false );
    ( "error message carried",
      err v1 "{\"type\":\"error\",\"message\":\"boom\"}" = Some "boom" );
    ( "error empty message kept",
      err v1 "{\"type\":\"error\",\"message\":\"\"}" = Some "" );
    ( "error message precedence over error object",
      err v1
        "{\"type\":\"error\",\"message\":\"top\",\"error\":{\"message\":\"inner\"}}"
      = Some "top" );
    ( "error inner message carried",
      err v2 "{\"type\":\"error\",\"error\":{\"message\":\"inner\"}}"
      = Some "inner" );
    ( "error non-string message falls through",
      err v1 "{\"type\":\"error\",\"message\":1,\"error\":{\"message\":\"inner\"}}"
      = Some "inner" );
    ( "error string value display quoted",
      err v1 "{\"type\":\"error\",\"error\":\"boom\"}" = Some "\"boom\"" );
    ( "error number value display respelled",
      err v1 "{\"type\":\"error\",\"error\":1e2}" = Some "100.0" );
    ( "error float value display respelled",
      err v1 "{\"type\":\"error\",\"error\":1.50}" = Some "1.5" );
    ( "error null value display",
      err v1 "{\"type\":\"error\",\"error\":null}" = Some "null" );
    ( "error bool value display",
      err frameless "{\"type\":\"error\",\"error\":true}" = Some "true" );
    ( "error object display sorted keys",
      err v1 "{\"type\":\"error\",\"error\":{\"z\":1,\"a\":2}}"
      = Some "{\"a\":2,\"z\":1}" );
    ( "error object display duplicate collapsed",
      err v1 "{\"type\":\"error\",\"error\":{\"a\":1,\"a\":2}}"
      = Some "{\"a\":2}" );
    ( "error object display nested sorted",
      err v1 "{\"type\":\"error\",\"error\":{\"b\":{\"y\":1,\"x\":2},\"a\":[3,1e1]}}"
      = Some "{\"a\":[3,10.0],\"b\":{\"x\":2,\"y\":1}}" );
    ( "error object non-string message display whole",
      err v1 "{\"type\":\"error\",\"error\":{\"message\":1,\"code\":\"x\"}}"
      = Some "{\"code\":\"x\",\"message\":1}" );
    ("error missing dropped", v1 "{\"type\":\"error\"}" = None);
    ( "error duplicate message last wins",
      err v1 "{\"type\":\"error\",\"message\":\"old\",\"message\":\"new\"}"
      = Some "new" );
  ]

(* ---------- E: transcript + handoff routing ---------- *)

let routing_probes =
  [
    ( "v1 input delta",
      v1 "{\"type\":\"conversation.input_transcript.delta\",\"delta\":\"hi\"}"
      = Some (R.Input_transcript_delta "hi") );
    ( "v1 input delta alias",
      v1
        "{\"type\":\"conversation.item.input_audio_transcription.delta\",\"delta\":\"hi\"}"
      = Some (R.Input_transcript_delta "hi") );
    ( "v1 input delta non-string dropped",
      v1 "{\"type\":\"conversation.input_transcript.delta\",\"delta\":1}" = None );
    ( "v1 input done turn marked",
      v1 "{\"type\":\"conversation.input_transcript.turn_marked\",\"transcript\":\"hi\"}"
      = Some (R.Input_transcript_done "hi") );
    ( "v1 input done completed alias",
      v1
        "{\"type\":\"conversation.item.input_audio_transcription.completed\",\"transcript\":\"hi\"}"
      = Some (R.Input_transcript_done "hi") );
    ( "v1 output delta aliases",
      v1 "{\"type\":\"response.output_text.delta\",\"delta\":\"hi\"}"
      = Some (R.Output_transcript_delta "hi")
      && v1 "{\"type\":\"response.output_audio_transcript.delta\",\"delta\":\"hi\"}"
         = Some (R.Output_transcript_delta "hi") );
    ( "v1 output done transcript field",
      v1 "{\"type\":\"response.output_audio_transcript.done\",\"transcript\":\"hi\"}"
      = Some (R.Output_transcript_done "hi") );
    ( "v1 output done text field dropped",
      v1 "{\"type\":\"response.output_audio_transcript.done\",\"text\":\"hi\"}"
      = None );
    ( "v2 output done text field",
      v2 "{\"type\":\"response.output_text.done\",\"text\":\"hi\"}"
      = Some (R.Output_transcript_done "hi") );
    ( "v2 output done transcript field dropped",
      v2 "{\"type\":\"response.output_text.done\",\"transcript\":\"hi\"}" = None );
    ( "v1 item added any value",
      v1 "{\"type\":\"conversation.item.added\",\"item\":null}"
      = Some (R.Conversation_item_added J.Null) );
    ( "v1 item added missing dropped",
      v1 "{\"type\":\"conversation.item.added\"}" = None );
    ( "v1 item done id",
      v1 "{\"type\":\"conversation.item.done\",\"item\":{\"id\":\"i1\"}}"
      = Some (R.Conversation_item_done "i1") );
    ( "v1 item done non-object dropped",
      v1 "{\"type\":\"conversation.item.done\",\"item\":\"i1\"}" = None );
    ( "v1 item done id non-string dropped",
      v1 "{\"type\":\"conversation.item.done\",\"item\":{\"id\":1}}" = None );
    ( "v1 handoff requested",
      match
        v1
          "{\"type\":\"conversation.handoff.requested\",\"handoff_id\":\"h1\",\"item_id\":\"i1\",\"input_transcript\":\"go\"}"
      with
      | Some (R.Handoff_requested h) ->
          h.R.handoff_id = "h1" && h.R.input_transcript = "go"
          && h.R.active_transcript = []
      | _ -> false );
    ( "v1 handoff missing transcript dropped",
      v1
        "{\"type\":\"conversation.handoff.requested\",\"handoff_id\":\"h1\",\"item_id\":\"i1\"}"
      = None );
    ( "v2 speech started with id",
      v2 "{\"type\":\"input_audio_buffer.speech_started\",\"item_id\":\"i1\"}"
      = Some (R.Input_audio_speech_started (Some "i1")) );
    ( "v2 speech started without id fires",
      v2 "{\"type\":\"input_audio_buffer.speech_started\",\"item_id\":1}"
      = Some (R.Input_audio_speech_started None) );
    ( "v2 response created id from response",
      v2 "{\"type\":\"response.created\",\"response\":{\"id\":\"r1\"},\"response_id\":\"r2\"}"
      = Some (R.Response_created (Some "r1")) );
    ( "v2 response id fallback field",
      v2 "{\"type\":\"response.done\",\"response\":{\"id\":1},\"response_id\":\"r2\"}"
      = Some (R.Response_done (Some "r2")) );
    ( "v2 response non-object fallback field",
      v2 "{\"type\":\"response.cancelled\",\"response\":\"r1\",\"response_id\":\"r2\"}"
      = Some (R.Response_cancelled (Some "r2")) );
    ( "v2 response lifecycle missing id fires",
      v2 "{\"type\":\"response.done\"}" = Some (R.Response_done None) );
    ( "v2 item created alias",
      v2 "{\"type\":\"conversation.item.created\",\"item\":{\"id\":\"i1\"}}"
      <> None );
  ]

(* ---------- F: v2 item done handoff/noop + extract ---------- *)

let item_done item =
  v2 ("{\"type\":\"conversation.item.done\",\"item\":" ^ item ^ "}")

let handoff_transcript item =
  match item_done item with
  | Some (R.Handoff_requested h) -> Some (h.R.handoff_id, h.R.handoff_item_id, h.R.input_transcript)
  | _ -> None

let extract_probes =
  [
    ( "background agent handoff",
      handoff_transcript
        "{\"type\":\"function_call\",\"name\":\"background_agent\",\"call_id\":\"c1\",\"id\":\"i1\",\"arguments\":\"{\\\"input_transcript\\\":\\\"go\\\"}\"}"
      = Some ("c1", "i1", "go") );
    ( "background agent call id fallback to id",
      handoff_transcript
        "{\"type\":\"function_call\",\"name\":\"background_agent\",\"id\":\"i1\",\"arguments\":\"{}\"}"
      = Some ("i1", "i1", "{}") );
    ( "background agent non-string call id fallback",
      handoff_transcript
        "{\"type\":\"function_call\",\"name\":\"background_agent\",\"call_id\":1,\"id\":\"i1\",\"arguments\":\"{}\"}"
      = Some ("i1", "i1", "{}") );
    ( "background agent missing ids dropped",
      item_done
        "{\"type\":\"function_call\",\"name\":\"background_agent\",\"arguments\":\"{}\"}"
      = None );
    ( "silence noop",
      item_done
        "{\"type\":\"function_call\",\"name\":\"remain_silent\",\"call_id\":\"c1\",\"id\":\"i1\"}"
      = Some (R.Noop_requested { call_id = "c1"; item_id = "i1" }) );
    ( "other function call plain done",
      item_done
        "{\"type\":\"function_call\",\"name\":\"other\",\"call_id\":\"c1\",\"id\":\"i1\"}"
      = Some (R.Conversation_item_done "i1") );
    ( "non function call background name plain done",
      item_done "{\"type\":\"message\",\"name\":\"background_agent\",\"id\":\"i1\"}"
      = Some (R.Conversation_item_done "i1") );
    ( "v2 item done non-object dropped", item_done "\"i1\"" = None );
    ("extract empty arguments", R.extract_input_transcript "" = "");
    ( "extract key priority",
      R.extract_input_transcript "{\"query\":\"q\",\"input\":\"i\"}" = "i" );
    ( "extract input transcript first",
      R.extract_input_transcript "{\"input\":\"i\",\"input_transcript\":\"t\"}"
      = "t" );
    ( "extract trims ascii",
      R.extract_input_transcript "{\"text\":\"  go  \"}" = "go" );
    ( "extract trims unicode nbsp",
      R.extract_input_transcript "{\"text\":\"\xc2\xa0go\xc2\xa0\"}" = "go" );
    ( "extract trims ideographic space",
      R.extract_input_transcript "{\"text\":\"\xe3\x80\x80go\xe3\x80\x80\"}"
      = "go" );
    ( "extract whitespace only falls through",
      R.extract_input_transcript "{\"input\":\" \xc2\xa0 \",\"text\":\"go\"}"
      = "go" );
    ( "extract non-string value skipped",
      R.extract_input_transcript "{\"input\":1,\"text\":\"go\"}" = "go" );
    ( "extract duplicate key last wins",
      R.extract_input_transcript "{\"text\":\"old\",\"text\":\"new\"}" = "new" );
    ( "extract non-object raw",
      R.extract_input_transcript "[\"go\"]" = "[\"go\"]" );
    ( "extract invalid json raw",
      R.extract_input_transcript "go now" = "go now" );
    ( "extract no known key raw",
      R.extract_input_transcript "{\"other\":\"go\"}"
      = "{\"other\":\"go\"}" );
    ( "extract trailing garbage raw",
      R.extract_input_transcript "{\"text\":\"go\"} x"
      = "{\"text\":\"go\"} x" );
  ]

(* ---------- G: frameless bidi ---------- *)

let frameless_probes =
  [
    ( "frameless audio fixed format",
      match frameless "{\"type\":\"output_audio.delta\",\"audio\":\"AA==\"}" with
      | Some (R.Audio_out f) ->
          f.R.sample_rate = 24000 && f.R.num_channels = 1
          && f.R.samples_per_channel = None && f.R.item_id = None
      | _ -> false );
    ( "frameless audio non-string dropped",
      frameless "{\"type\":\"output_audio.delta\",\"audio\":1}" = None );
    ( "frameless audio delta field dropped",
      frameless "{\"type\":\"output_audio.delta\",\"delta\":\"AA==\"}" = None );
    ( "frameless input transcript item",
      frameless "{\"type\":\"input_transcript.added\",\"item\":{\"text\":\"hi\"}}"
      = Some (R.Input_transcript_delta "hi") );
    ( "frameless output transcript item",
      frameless "{\"type\":\"output_transcript.added\",\"item\":{\"text\":\"hi\"}}"
      = Some (R.Output_transcript_delta "hi") );
    ( "frameless transcript item non-object dropped",
      frameless "{\"type\":\"input_transcript.added\",\"item\":\"hi\"}" = None );
    ( "frameless turn done user",
      frameless "{\"type\":\"turn.done\",\"turn\":{\"role\":\"user\",\"transcript\":\"hi\"}}"
      = Some (R.Input_transcript_done "hi") );
    ( "frameless turn done assistant",
      frameless
        "{\"type\":\"turn.done\",\"turn\":{\"role\":\"assistant\",\"transcript\":\"hi\"}}"
      = Some (R.Output_transcript_done "hi") );
    ( "frameless turn done other role dropped",
      frameless
        "{\"type\":\"turn.done\",\"turn\":{\"role\":\"system\",\"transcript\":\"hi\"}}"
      = None );
    ( "frameless turn non-object dropped",
      frameless "{\"type\":\"turn.done\",\"turn\":\"user\"}" = None );
    ( "frameless delegation concatenated",
      match
        frameless
          "{\"type\":\"delegation.created\",\"item\":{\"type\":\"delegation\",\"target\":\"client\",\"id\":\"d1\",\"content\":[{\"type\":\"input_text\",\"text\":\"go \"},{\"type\":\"output_text\",\"text\":\"no\"},{\"type\":\"input_text\",\"text\":\"now\"}]}}"
      with
      | Some (R.Handoff_requested h) ->
          h.R.handoff_id = "d1" && h.R.input_transcript = "go now"
      | _ -> false );
    ( "frameless delegation wrong target dropped",
      frameless
        "{\"type\":\"delegation.created\",\"item\":{\"type\":\"delegation\",\"target\":\"server\",\"id\":\"d1\",\"content\":[]}}"
      = None );
    ( "frameless delegation content non-array dropped",
      frameless
        "{\"type\":\"delegation.created\",\"item\":{\"type\":\"delegation\",\"target\":\"client\",\"id\":\"d1\",\"content\":\"go\"}}"
      = None );
    ( "frameless delegation non-object content skipped",
      match
        frameless
          "{\"type\":\"delegation.created\",\"item\":{\"type\":\"delegation\",\"target\":\"client\",\"id\":\"d1\",\"content\":[\"x\",{\"type\":\"input_text\",\"text\":1},{\"type\":\"input_text\",\"text\":\"go\"}]}}"
      with
      | Some (R.Handoff_requested h) -> h.R.input_transcript = "go"
      | _ -> false );
    ( "frameless delegation empty content accepted",
      match
        frameless
          "{\"type\":\"delegation.created\",\"item\":{\"type\":\"delegation\",\"target\":\"client\",\"id\":\"d1\",\"content\":[]}}"
      with
      | Some (R.Handoff_requested h) -> h.R.input_transcript = ""
      | _ -> false );
  ]

(* ---------- H: backend-identity copy agrees ---------- *)

let copy_probes =
  let bv1 payload = B.parse_realtime_event_v1_json ~payload:(J.str payload) in
  let bv2 payload = B.parse_realtime_event_v2_json ~payload:(J.str payload) in
  let bframe payload =
    B.parse_frameless_bidi_event_json ~payload:(J.str payload)
  in
  [
    ( "copy v1 over-width sample rate dropped",
      bv1
        "{\"type\":\"conversation.output_audio.delta\",\"delta\":\"AA==\",\"sample_rate\":4294967296,\"channels\":1}"
      = J.Null );
    ( "copy v1 negative channels dropped",
      bv1
        "{\"type\":\"conversation.output_audio.delta\",\"delta\":\"AA==\",\"sample_rate\":24000,\"channels\":-1}"
      = J.Null );
    ( "copy v1 invalid channels no fallback",
      bv1
        "{\"type\":\"conversation.output_audio.delta\",\"delta\":\"AA==\",\"sample_rate\":24000,\"channels\":\"bad\",\"num_channels\":1}"
      = J.Null );
    ( "copy v2 invalid channels defaults",
      J.get_int "num_channels"
        (bv2
           "{\"type\":\"response.output_audio.delta\",\"delta\":\"AA==\",\"channels\":\"bad\",\"num_channels\":4}")
      = Some 1 );
    ( "copy v2 float sample rate defaults",
      J.get_int "sample_rate"
        (bv2
           "{\"type\":\"response.output_audio.delta\",\"delta\":\"AA==\",\"sample_rate\":24000.0}")
      = Some 24000 );
    ( "copy error display sorted keys",
      J.get_string "message"
        (bv1 "{\"type\":\"error\",\"error\":{\"z\":1,\"a\":1e2}}")
      = Some "{\"a\":100.0,\"z\":1}" );
    ( "copy error string display quoted",
      J.get_string "message" (bv2 "{\"type\":\"error\",\"error\":\"boom\"}")
      = Some "\"boom\"" );
    ( "copy frameless delegation",
      J.get_string "input_transcript"
        (bframe
           "{\"type\":\"delegation.created\",\"item\":{\"type\":\"delegation\",\"target\":\"client\",\"id\":\"d1\",\"content\":[{\"type\":\"input_text\",\"text\":\"go\"}]}}")
      = Some "go" );
    ( "copy extract unicode trim",
      B.extract_input_transcript "{\"text\":\"\xc2\xa0go\xc2\xa0\"}" = "go" );
    ( "as u64 spelling strict",
      J.as_u64 (J.Num "0x10") = None && J.as_u64 (J.Num "1_000") = None
      && J.as_u64 (J.Num "+7") = None && J.as_u64 (J.Num "007") = None
      && J.as_u64 (J.Num "-0") = Some 0L
      && J.as_u64 (J.Num "18446744073709551615") = Some (-1L)
      && J.as_u64 (J.Num "18446744073709551616") = None );
  ]

let probes =
  gate_probes @ v1_audio_probes @ v2_audio_probes @ common_probes
  @ routing_probes @ extract_probes @ frameless_probes @ copy_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
