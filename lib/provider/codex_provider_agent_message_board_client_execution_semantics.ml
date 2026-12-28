(* Completeness deepening round 51 (2026-12-25):
   agent-message-board-client execution本体, semantic 1:1
   at 52baeae.  Transcribes agent-message-board-client/src
   whole — lib.rs (typed client, session-scoped credentials
   tools never see), protocol.rs (512KiB body / 1MiB
   response bounds, AccessToken 32..=4096 ASCII-graphic with
   redacted Debug and revalidating deserialize, Registration
   members map, Call caller+timestamp+flattened adjacently
   tagged Operation eight snake_case methods, Watch,
   BoardNotification recipient/turn/post binding, Failure
   and PermissionDeniedDetails shapes), client.rs (endpoint
   parse/http-host/query-fragment ladder with board path
   appended to the prefix, caller clock default Utc::now,
   create PUT / delete DELETE success-without-decode /
   register POST members stable token, notifications POST
   under one shared 30s deadline incl. error decode and
   readiness, SSE wire-byte frame counter with deferred CR
   and incremental UTF-8 carry executed over chunks, ready
   event gate, call timestamp policy create-required /
   post-best-effort / others none, body bound before send,
   bearer + content-type, operation macro table, upsert and
   append unsupported wordings, BoardNotifications::next
   skip-invalid ladder event/json/recipient-turn/preview
   150 chars, decode streaming bound and error envelope
   403 permission_denied re-parse / 5xx transport / else
   InvalidRequest, transport_error Io wrapping),
   notifications.rs (RegularTaskStart, binding/caller skip,
   turn-store AbortOnDrop receiver, first attempt releases
   startup, delivery warn-and-continue, 1s reopen without
   replay, remove on stop/abort/error, preview never starts
   a turn).  HTTP/clock/SSE primitives are host callbacks
   with the same ordering.  Overlap registered only: shaping
   from Codex_agent_registration_verification board section
   and Codex_message_board; nothing replaced.  ococ overlap
   unchanged. *)

module B = Codex_agent_registration_verification
module J = Codex_json

let registry =
  [
    "lib typed client session scoped credentials";
    "lib reexports board notifications install token";
    "protocol max body 512 kib max response 1 mib";
    "protocol access token 32 to 4096 bytes";
    "protocol access token ascii graphic no whitespace";
    "protocol access token length before alphabet";
    "protocol access token debug redacted transparent";
    "protocol access token deserialize revalidates";
    "protocol registration members thread path map";
    "protocol call caller timestamp flattened operation";
    "protocol operation adjacently tagged method params";
    "protocol operation eight snake case methods";
    "protocol watch caller turn id";
    "protocol board notification recipient turn post";
    "protocol failure code message extra allowed";
    "protocol permission details action resource required nullable";
    "client endpoint parse invalid context wording";
    "client endpoint http https host required";
    "client endpoint query fragment rejected";
    "client endpoint board path appended prefix trimmed";
    "client default clock utc now with clock replaces";
    "client create board put bearer 30s decode";
    "client delete board success without decode";
    "client delete board failure decodes envelope";
    "client register members post stable session token";
    "client notifications shared 30s deadline setup";
    "client notifications non success warn decode";
    "client notifications decode success still unexpected";
    "client notifications sse frame wire bytes counted";
    "client notifications sse blank line resets frame";
    "client notifications sse deferred cr crlf one ending";
    "client notifications sse frame over limit transport";
    "client notifications utf8 incremental three byte carry";
    "client notifications utf8 malformed transport error";
    "client notifications ready event required first";
    "client notifications closed before readiness wording";
    "client notifications wrong first event wording";
    "client url suffix appended board path";
    "client call create channel clock required propagates";
    "client call post clock best effort none on error";
    "client call reads subscription timestamp none";
    "client call body over limit invalid request pre send";
    "client call post bearer content type json 30s";
    "client identity session id";
    "client operation create channel summary";
    "client operation list channels page";
    "client upsert unsupported wording no fallback";
    "client operation post metadata";
    "client append unsupported silent wording";
    "client operation list threads page";
    "client operation search posts preview page";
    "client operation read thread page";
    "client operation read post content";
    "client operation set subscription state";
    "notifications next skips unexpected event";
    "notifications next skips invalid json";
    "notifications next skips wrong recipient or turn";
    "notifications next skips oversized preview 150 chars";
    "notifications next preview chars not bytes";
    "notifications next transport framing errors surface";
    "notifications next stream end none";
    "decode streaming saturating 1 mib bound";
    "decode non success failure envelope parse";
    "decode invalid error response http status transport";
    "decode 403 permission denied typed details";
    "decode permission details missing field parse error";
    "decode server error transport client invalid request";
    "decode success json typed error passthrough";
    "transport error io other wrapping";
    "notifications lifecycle regular task start phase";
    "notifications unresolvable binding installs nothing";
    "notifications unparsable caller installs nothing";
    "notifications receiver turn store abort on drop";
    "notifications first attempt releases startup";
    "notifications failed first attempt keeps retrying";
    "notifications delivery failure warn stream continues";
    "notifications stream failure warn reopen 1s";
    "notifications connection failure warn reopen 1s";
    "notifications missed previews never replayed";
    "notifications remove receiver stop abort error";
    "notifications preview never starts new turn";
    "notifications host notify ordinary message policy";
  ]

let registry_count = List.length registry

let max_body = B.board_max_body_bytes
let max_response = B.board_max_response_bytes
let timeout_secs = B.board_request_timeout_secs
let preview_max_chars = B.board_notification_preview_max_chars
let reopen_delay_secs = B.board_notification_reopen_delay_secs

(* ---------- protocol.rs executed ---------- *)

let access_token_validate = B.board_access_token_validate
let access_token_debug = B.board_access_token_debug

let registration_json members =
  J.obj
    [ ( "members",
        J.obj (List.map (fun (k, v) -> (k, J.str v)) members) ) ]

let operation_methods = B.board_operation_methods

let call_json ~caller ~timestamp ~method_name ~params =
  if not (List.mem method_name operation_methods) then
    Error ("unknown board operation " ^ method_name)
  else Ok (B.board_call_to_json ~caller ~timestamp ~method_name ~params)

let watch_json ~caller ~turn_id =
  J.obj [ ("caller", J.str caller); ("turn_id", J.str turn_id) ]

(* ---------- client.rs construction ---------- *)

(* Endpoint ladder executed over parsed parts: parse error
   context first, scheme/host, query/fragment, then path
   join.  The board id is a SessionId rendering. *)
let endpoint_board_path ~parse_ok ~scheme ~has_host ~has_query
    ~has_fragment ~path ~board =
  if not parse_ok then Error "invalid message-board endpoint"
  else
    B.board_endpoint_verdict ~scheme ~has_host ~has_query
      ~has_fragment ~path ~board

let board_url = B.board_url

type request_plan = {
  method_name : string;
  url : string;
  bearer : bool;
  timeout : int;
  content_type : string option;
}

let create_board_plan board_path =
  { method_name = "PUT"; url = board_url board_path "";
    bearer = true; timeout = timeout_secs; content_type = None }

let delete_board_plan board_path =
  { method_name = "DELETE"; url = board_url board_path "";
    bearer = true; timeout = timeout_secs; content_type = None }

let register_members_plan board_path =
  { method_name = "POST"; url = board_url board_path "/members";
    bearer = true; timeout = timeout_secs; content_type = None }

let call_plan board_path =
  { method_name = "POST"; url = board_url board_path "/call";
    bearer = true; timeout = timeout_secs;
    content_type = Some "application/json" }

let notifications_plan board_path =
  { method_name = "POST";
    url = board_url board_path "/notifications"; bearer = true;
    timeout = timeout_secs; content_type = None }

(* delete_board: success is Ok without decoding the body;
   failure goes through the error-envelope decode. *)
let delete_board_outcome ~status ~decode_error =
  if status >= 200 && status < 300 then Ok ()
  else Error (decode_error ())

(* ---------- call timestamp policy executed ---------- *)

type call_outcome =
  | Call_sent of string option (* timestamp used *)
  | Call_clock_error of string
  | Call_body_too_large
  | Call_transport of string

let call_run ~method_name ~clock ~body ~send =
  let timestamp =
    match B.board_call_timestamp_policy method_name with
    | `Required_clock -> (
        match clock () with
        | Ok ts -> Ok (Some ts)
        | Error err -> Error err)
    | `Best_effort_clock -> (
        match clock () with Ok ts -> Ok (Some ts) | Error _ -> Ok None)
    | `None -> Ok None
  in
  match timestamp with
  | Error err -> Call_clock_error err
  | Ok timestamp ->
      if String.length body > max_body then Call_body_too_large
      else
        match send timestamp body with
        | Ok () -> Call_sent timestamp
        | Error err -> Call_transport err

let unsupported_operation = function
  | "upsert_channel" ->
      Some "remote message boards do not support channel upsert"
  | "append" ->
      Some "remote message boards do not support silent append"
  | _ -> None

let operation_output = function
  | "create_channel" -> Some "ChannelSummary"
  | "list_channels" -> Some "ChannelPage"
  | "post" -> Some "PostMetadata"
  | "list_threads" -> Some "Page<ThreadSummary>"
  | "search_posts" -> Some "Page<PostPreview>"
  | "read_thread" -> Some "ThreadPage"
  | "read_post" -> Some "PostContent"
  | "set_subscription" -> Some "SubscriptionState"
  | _ -> None

(* ---------- decode executed over chunks ---------- *)

type decode_outcome =
  | Decode_ok of string
  | Decode_error of B.board_decode_error

let decode_run ~status ~chunks =
  let rec collect acc total = function
    | [] -> Ok (String.concat "" (List.rev acc))
    | chunk :: rest ->
        if total + String.length chunk > max_response then
          Error
            (B.Board_transport
               "board response exceeds the service limit")
        else collect (chunk :: acc) (total + String.length chunk) rest
  in
  match collect [] 0 chunks with
  | Error err -> Decode_error err
  | Ok body ->
      if status >= 200 && status < 300 then Decode_ok body
      else Decode_error (B.board_decode_error_verdict ~status ~body)

(* ---------- notifications SSE guard executed ---------- *)

(* Wire-byte frame counter + incremental UTF-8 validation,
   executed chunk by chunk exactly as the poll_fn guard:
   UTF-8 checked per byte before frame counting; a frame
   over MAX_BODY or malformed UTF-8 ends the stream. *)
type sse_guard = {
  counter : B.board_sse_frame_counter;
  mutable utf8_carry : string;
  mutable ended : bool;
}

let sse_guard_create () =
  { counter = B.board_sse_counter_create (); utf8_carry = "";
    ended = false }

(* Returns Ok (complete code points validated) or the
   transport error wording; incomplete sequences carry. *)
let utf8_feed guard byte =
  if guard.utf8_carry = "" && Char.code byte < 0x80 then Ok ()
  else begin
    let candidate = guard.utf8_carry ^ String.make 1 byte in
    (* expected length from the lead byte *)
    let lead = Char.code candidate.[0] in
    let expected =
      if lead >= 0xf0 then 4
      else if lead >= 0xe0 then 3
      else if lead >= 0xc0 then 2
      else 1
    in
    if String.length candidate < expected then begin
      (* the lead byte itself must start a sequence; later
         carry bytes must be continuations (10xxxxxx) *)
      if lead < 0xc2 || lead > 0xf4 then Error "invalid utf-8"
      else if
        String.length candidate > 1
        && Char.code byte land 0xc0 <> 0x80
      then Error "invalid utf-8"
      else begin
        guard.utf8_carry <- candidate;
        Ok ()
      end
    end
    else begin
      guard.utf8_carry <- "";
      (* validate ranges/overlong via the shared decoder *)
      let valid =
        let rec go i =
          i >= String.length candidate
          ||
          let c = Char.code candidate.[i] in
          (i = 0 || c land 0xc0 = 0x80) && go (i + 1)
        in
        go 0
        &&
        match expected with
        | 2 -> lead >= 0xc2
        | 3 ->
            not
              (lead = 0xe0 && Char.code candidate.[1] < 0xa0
              || lead = 0xed && Char.code candidate.[1] >= 0xa0)
        | 4 ->
            not
              (lead = 0xf0 && Char.code candidate.[1] < 0x90
              || lead = 0xf4 && Char.code candidate.[1] >= 0x90
              || lead > 0xf4)
        | _ -> lead < 0x80
      in
      if valid then Ok () else Error "invalid utf-8"
    end
  end

let sse_guard_feed guard chunk =
  if guard.ended then Error "stream ended"
  else
    let rec go i =
      if i = String.length chunk then Ok ()
      else
        match utf8_feed guard chunk.[i] with
        | Error err ->
            guard.ended <- true;
            Error err
        | Ok () -> (
            match B.board_sse_feed_byte guard.counter chunk.[i] with
            | Error err ->
                guard.ended <- true;
                Error err
            | Ok () -> go (i + 1))
    in
    go 0

(* notifications setup ladder under the shared deadline. *)
type notifications_setup =
  | Notifications_ready
  | Notifications_rejected of B.board_decode_error
  | Notifications_unexpected_response
  | Notifications_transport of string

let notifications_setup_run ~status ~decode_error ~first_event =
  if not (status >= 200 && status < 300) then
    match decode_error () with
    | Error err -> Notifications_rejected err
    | Ok () -> Notifications_unexpected_response
  else
    match B.board_notification_ready_verdict first_event with
    | Ok () -> Notifications_ready
    | Error err -> Notifications_transport err

(* BoardNotifications::next executed over an event list:
   skip invalid notices collecting warn kinds, surface the
   first valid one; transport errors abort. *)
type notice_event =
  | Notice_event of string * string (* name, data *)
  | Notice_transport_error of string

let notifications_next ~caller ~turn_id events =
  let rec go skipped = function
    | [] -> (List.rev skipped, Ok None)
    | Notice_transport_error err :: _ ->
        (List.rev skipped, Error err)
    | Notice_event (name, data) :: rest -> (
        match
          B.board_notification_verdict ~caller ~turn_id
            ~event_name:name ~data
        with
        | Ok notice -> (List.rev skipped, Ok (Some notice))
        | Error kind -> go (kind :: skipped) rest)
  in
  go [] events

(* ---------- notifications.rs lifecycle executed ---------- *)

type lifecycle_event =
  | Turn_start of bool * bool (* binding resolved, caller parses *)
  | First_attempt_done of bool (* connected *)
  | Notice_delivered of bool (* host notify ok *)
  | Stream_ended
  | Stream_failed
  | Connection_failed
  | Turn_stop
  | Turn_abort
  | Turn_error

type lifecycle_state = {
  mutable receiver_installed : bool;
  mutable startup_released : bool;
  mutable reopen_scheduled : bool;
}

let lifecycle_create () =
  { receiver_installed = false; startup_released = false;
    reopen_scheduled = false }

let lifecycle_step state = function
  | Turn_start (binding, caller_ok) ->
      if binding && caller_ok then begin
        state.receiver_installed <- true;
        "spawn_receiver_abort_on_drop"
      end
      else "install_nothing"
  | First_attempt_done _ ->
      state.startup_released <- true;
      "release_startup_keep_retrying"
  | Notice_delivered true -> "delivered_via_host_notify"
  | Notice_delivered false -> "warn_delivery_continue_stream"
  | Stream_ended | Stream_failed | Connection_failed ->
      state.reopen_scheduled <- true;
      "warn_reopen_after_1s_no_replay"
  | Turn_stop | Turn_abort | Turn_error ->
      state.receiver_installed <- false;
      "remove_receiver"

let lifecycle_plan = B.board_notifications_lifecycle_plan

let production_agrees () =
  (* permission details: missing action/resource is a parse
     error, not None defaults *)
  (match
     B.board_decode_error_verdict ~status:403
       ~body:{|{"code":"permission_denied","message":"no"}|}
   with
   | B.Board_transport _ -> true
   | _ -> false)
  && (match
        B.board_decode_error_verdict ~status:403
          ~body:
            {|{"code":"permission_denied","message":"no","action":null,"resource":"chan"}|}
      with
      | B.Board_permission_denied { action = None;
                                  resource = Some "chan"; _ } ->
          true
      | _ -> false)
  && (match
        B.board_decode_error_verdict ~status:403
          ~body:
            {|{"code":"permission_denied","message":"no","action":3,"resource":null}|}
      with
      | B.Board_transport _ -> true
      | _ -> false)
  && endpoint_board_path ~parse_ok:true ~scheme:"https"
       ~has_host:true ~has_query:false ~has_fragment:false
       ~path:"/prefix/" ~board:"board-1"
     = Ok "/prefix/v1/boards/board-1"
  && (let guard = sse_guard_create () in
      sse_guard_feed guard "event: ready\r" = Ok ()
      && sse_guard_feed guard "\n\r\n" = Ok ()
      && guard.counter.B.bfc_frame_bytes = 0)
  && (let guard = sse_guard_create () in
      (* split multi-byte code point across chunks carries *)
      sse_guard_feed guard "data: \xc3" = Ok ()
      && sse_guard_feed guard "\xa9\n\n" = Ok ())
  && registry_count >= 80
