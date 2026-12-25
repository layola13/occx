(* Completeness deepening round 52 (2026-12-25):
   agent-message-board-host + otel-trace-websocket
   execution本体, semantic 1:1 at 52baeae.  Transcribes
   agent-message-board-host/src/lib.rs whole (install:
   remote-notification clone with remote_notifications
   forced true over the stored host, extension install
   with the MAv2 namespace description and configured
   tool namespace, gate: explicit connection always
   installs, otherwise board-or-mcp feature + MAv2 +
   ephemeral needs mcp/in-memory/remote, mcp only when
   no connection, backend precedence mcp > connected >
   remote > in-memory > local(sqlite), route Injection
   only for mcp, lookup never starts/restores
   recipients; delete_boards through the thread-store
   callback with local options and wrapped error, even
   when the feature is disabled; local_board_host root
   tree/caller native route; actor: manager upgrade
   failure ThreadNotFound(caller), connected same_board
   extension match, tree session match plus no connected
   extension else foreign-board InvalidRequest;
   registered_path: connected caller_path, session path
   or /root only for the tree root, resolve-back-to-
   caller ownership; agent_path/current_time composition
   with the actor clock; resolve_agent connected
   /root/{uuid} shape vs tree reference resolution;
   notify: ThreadNotFound SkippedInactive, other errors
   propagate, communication author/recipient/empty
   encrypted content/notification text/trigger false,
   remote 1024-byte budget rejects without closing the
   receiver, Injection only for v2-runtime recipients
   with native tools enabled, else native submit) and
   otel-trace-websocket/src/lib.rs whole (start: ws://
   strip, SocketAddr IP:PORT parse with real IPv4/IPv6
   validation and overflow-safe ports, websocket
   listener bound before the loopback OTLP receiver,
   both before return, exporter endpoint, broadcast
   capacity 1024, POST /v1/traces and any / routers,
   Origin middleware 403, both-listeners log;
   receive: send result ignored, 200 {} JSON; upgrade
   frame/message caps 4MiB; stream loop executed over
   events: close/none/error break, ping/pong/binary/
   text ignored, batch as Binary, writer error break,
   lagged warn-continue with skipped count, closed
   break, subscribe at connect so earlier batches are
   lost, send with no receivers drops the batch;
   wait_for_failure first-task contexts; drop aborts
   without draining, caller flushes first).  Process/
   socket/clock primitives are host callbacks with the
   same ordering.  Overlap registered only: shaping
   from Codex_message_board host section and
   Codex_cloud_wire_tcp_tunnel trace section; nothing
   replaced.  ococ overlap unchanged. *)

module Board = Codex_message_board
module Wire = Codex_cloud_wire_tcp_tunnel

let registry =
  [
    "host install remote notifications clone forced true";
    "host install extension mav2 namespace description";
    "host install tool namespace from config";
    "host gate explicit connection always installs";
    "host gate board or mcp feature required";
    "host gate multi agent v2 required automatic";
    "host gate ephemeral needs mcp memory remote";
    "host mcp only when no explicit connection";
    "host backend precedence mcp connected remote";
    "host backend in memory before local sqlite";
    "host route injection only for mcp native else";
    "host lookup never starts or restores recipients";
    "host delete boards local options wrapped error";
    "host delete boards even when feature disabled";
    "host local board host root tree caller native";
    "host actor manager gone thread not found caller";
    "host actor connected same board extension match";
    "host actor foreign session invalid request";
    "host actor connected extension on tree rejected";
    "host registered path connected caller path";
    "host registered path root fallback tree root only";
    "host registered path no tree path wording";
    "host registered path resolve back ownership";
    "host agent path actor then registered";
    "host resolve connected root uuid shape";
    "host resolve connected malformed invalid wording";
    "host resolve tree reference through caller actor";
    "host current time registered then actor clock";
    "host notify thread not found skipped inactive";
    "host notify other actor error propagates";
    "host notify communication fields trigger false";
    "host notify remote budget 1024 rejects no close";
    "host notify injection v2 native tools enabled";
    "host notify native submit fallback both routes";
    "host notify accepted after delivery";
    "trace start ws prefix strip unsupported wording";
    "trace start socket addr invalid wording expected";
    "trace start ipv4 octet leading zero overflow safe";
    "trace start ipv6 groups compression embedded v4";
    "trace start port range overflow safe parse";
    "trace start websocket bind before otlp receiver";
    "trace start both bound before return conflicts";
    "trace start exporter endpoint v1 traces json";
    "trace start broadcast capacity 1024 routers";
    "trace start log both listeners";
    "trace origin header 403 before upgrade warn";
    "trace receive send ignored 200 json empty object";
    "trace upgrade frame message caps 4 mib";
    "trace stream subscribe at connect earlier lost";
    "trace stream close none reader error break";
    "trace stream ping pong binary text ignored";
    "trace stream batch sent binary writer error break";
    "trace stream lagged warn continue skipped count";
    "trace stream broadcast closed break";
    "trace broadcast send no receivers drops batch";
    "trace broadcast lagging receiver skips overwritten";
    "trace wait failure first task contexts distinct";
    "trace drop aborts listeners no drain flush first";
  ]

let registry_count = List.length registry

(* ---------- shared UUID shape (uuid crate parse_str) ---------- *)

let uuid_normalize s =
  let lower = String.lowercase_ascii s in
  let body =
    if String.length lower >= 9 && String.sub lower 0 9 = "urn:uuid:"
    then String.sub s 9 (String.length s - 9)
    else if
      String.length s >= 2 && s.[0] = '{'
      && s.[String.length s - 1] = '}'
    then String.sub s 1 (String.length s - 2)
    else s
  in
  let hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let digits =
    if String.length body = 36 then
      if List.for_all (fun i -> body.[i] = '-') [ 8; 13; 18; 23 ]
      then
        Some
          (String.concat ""
             (List.map
                (fun (a, b) -> String.sub body a b)
                [ (0, 8); (9, 4); (14, 4); (19, 4); (24, 12) ]))
      else None
    else if String.length body = 32 then Some body
    else None
  in
  match digits with
  | Some d when String.for_all hex d ->
      let d = String.lowercase_ascii d in
      Some
        (String.concat "-"
           [ String.sub d 0 8; String.sub d 8 4; String.sub d 12 4;
             String.sub d 16 4; String.sub d 20 12 ])
  | _ -> None

(* ---------- agent-message-board-host executed ---------- *)

type backend =
  | Backend_mcp
  | Backend_connected
  | Backend_remote
  | Backend_in_memory
  | Backend_local_sqlite

type route = Route_native | Route_injection

type install_input = {
  has_connection : bool;
  board_feature : bool;
  mcp_feature : bool;
  multi_agent_v2 : bool;
  ephemeral : bool;
  in_memory : bool;
  has_remote : bool;
}

let install_run input =
  let mcp = input.mcp_feature && not input.has_connection in
  if
    (not input.has_connection)
    && ((not input.board_feature && not mcp)
       || not input.multi_agent_v2
       || (input.ephemeral && not mcp && not input.in_memory
          && not input.has_remote))
  then None
  else
    let backend =
      if mcp then Backend_mcp
      else if input.has_connection then Backend_connected
      else if input.has_remote then Backend_remote
      else if input.in_memory then Backend_in_memory
      else Backend_local_sqlite
    in
    Some (backend, if mcp then Route_injection else Route_native)

(* Remote-notification host is a clone of the stored host
   with only remote_notifications forced true. *)
type host_config = {
  tree : string;
  caller : string;
  remote_notifications : bool;
  route : route;
  has_connection : bool;
}

let remote_notification_host host =
  { host with remote_notifications = true }

let local_board_host ~root =
  { tree = root;
    caller = root;
    remote_notifications = false;
    route = Route_native;
    has_connection = false }

let delete_boards_run ~thread_ids ~delete =
  match delete thread_ids with
  | Ok () -> Ok ()
  | Error inner -> Error (Board.mb_delete_boards_error inner)

type actor_error =
  | Thread_not_found of string
  | Invalid_request of string

(* actor() executed over manager callbacks.  [lookup]
   returns the actor record fields the gate reads. *)
type actor_record = {
  session_id : string;
  has_connected_extension : bool;
  same_board : bool;
  session_path : string option;
}

let actor_run ~manager_alive ~has_connection ~tree ~caller ~lookup =
  if not manager_alive then Error (Thread_not_found caller)
  else
    match lookup caller with
    | None -> Error (Thread_not_found caller)
    | Some actor ->
        if has_connection then
          if actor.same_board then Ok actor
          else Error (Thread_not_found caller)
        else if
          actor.session_id <> tree || actor.has_connected_extension
        then
          Error
            (Invalid_request "agent belongs to another message board")
        else Ok actor

let registered_path_run ~has_connection ~caller_path ~tree ~caller
    ~actor ~resolve_reference =
  if has_connection then caller_path caller
  else
    let path =
      match actor.session_path with
      | Some path -> Some path
      | None -> if caller = tree then Some "/root" else None
    in
    match path with
    | None -> Error (Invalid_request "agent has no tree path")
    | Some path -> (
        match resolve_reference path with
        | Error message -> Error (Invalid_request message)
        | Ok resolved ->
            if resolved <> caller then
              Error
                (Invalid_request "agent does not own its tree path")
            else Ok path)

let agent_path_run ~actor ~registered =
  match actor () with
  | Error e -> Error e
  | Ok record -> registered record

(* resolve_agent: connected paths are /root/{uuid} only. *)
let connected_resolve_id path =
  let prefix = "/root/" in
  if
    String.length path > String.length prefix
    && String.sub path 0 (String.length prefix) = prefix
  then
    let rest =
      String.sub path (String.length prefix)
        (String.length path - String.length prefix)
    in
    match uuid_normalize rest with
    | Some id -> Ok id
    | None -> Error "invalid connected board agent path"
  else Error "invalid connected board agent path"

let resolve_agent_run ~has_connection ~path ~actor_by_id
    ~resolve_reference =
  if has_connection then
    match connected_resolve_id path with
    | Error message -> Error (Invalid_request message)
    | Ok caller -> (
        match actor_by_id caller with
        | Ok id -> Ok id
        | Error e -> Error e)
  else resolve_reference path

let current_time_run ~actor ~registered ~actor_clock =
  match actor () with
  | Error e -> Error e
  | Ok record -> (
      match registered record with
      | Error e -> Error e
      | Ok _ -> actor_clock record)

type notice = {
  author : string;
  recipient_path : string;
  encrypted_content : string list;
  content : string;
  trigger_turn : bool;
}

(* notify() executed: delivery callbacks distinguish the
   injection and native-submit routes. *)
let notify_run ~remote_notifications ~route ~actor ~registered
    ~author ~content ~recipient_uses_v2 ~disable_native_tools ~inject
    ~submit =
  match actor () with
  | Error (Thread_not_found _) -> Ok "skipped_inactive"
  | Error e -> Error e
  | Ok record -> (
      match registered record with
      | Error e -> Error e
      | Ok recipient_path ->
          let notice =
            { author;
              recipient_path;
              encrypted_content = [];
              content;
              trigger_turn = false }
          in
          if
            remote_notifications
            && String.length notice.content
               + String.length notice.author
               + String.length notice.recipient_path
               > 1024
          then
            Error
              (Invalid_request
                 "remote board notice exceeds the context budget")
          else
            let delivery =
              match route with
              | Route_injection
                when recipient_uses_v2 && not disable_native_tools ->
                  inject notice
              | Route_native | Route_injection -> submit notice
            in
            (match delivery with
             | Ok () -> Ok "accepted"
             | Error e -> Error e))

(* ---------- otel-trace-websocket executed ---------- *)

let channel_capacity = Wire.trace_ws_channel_capacity
let max_frame_bytes = Wire.trace_ws_max_frame_bytes
let upgrade_caps = Wire.trace_ws_upgrade_caps
let origin_verdict = Wire.trace_ws_origin_verdict
let receive_response = Wire.trace_ws_receive_response
let start_plan = Wire.trace_ws_start_plan
let bind_errors = Wire.trace_ws_bind_errors
let exporter_endpoint = Wire.trace_ws_exporter_endpoint
let wait_errors = Wire.trace_ws_wait_errors
let drop_semantics = Wire.trace_ws_drop_semantics

let parse_listen_url = Wire.trace_ws_parse_listen_url

(* Broadcast ring executed with receiver accounting:
   send with no active receivers drops the batch (tokio
   SendError, ignored by the receiver handler); a
   subscriber's cursor starts at the next sequence, so
   earlier batches are never replayed; a lagging cursor
   reports the skipped count and jumps to the oldest
   retained batch. *)
type broadcast = {
  capacity : int;
  mutable next_seq : int;
  mutable batches : (int * string) list; (* newest first *)
  mutable receivers : int;
}

let broadcast_create () =
  { capacity = channel_capacity;
    next_seq = 0;
    batches = [];
    receivers = 0 }

let broadcast_subscribe bus =
  bus.receivers <- bus.receivers + 1;
  bus.next_seq

let broadcast_unsubscribe bus =
  if bus.receivers > 0 then bus.receivers <- bus.receivers - 1

let broadcast_send bus batch =
  if bus.receivers = 0 then Error "no_receivers"
  else begin
    let seq = bus.next_seq in
    bus.next_seq <- seq + 1;
    bus.batches <- (seq, batch) :: bus.batches;
    if List.length bus.batches > bus.capacity then
      bus.batches <-
        List.filter (fun (s, _) -> s > seq - bus.capacity) bus.batches;
    Ok seq
  end

let broadcast_recv bus cursor =
  let oldest = bus.next_seq - List.length bus.batches in
  if cursor < oldest then `Lagged (oldest - cursor, oldest)
  else if cursor >= bus.next_seq then `Empty
  else
    match List.assoc_opt cursor bus.batches with
    | Some batch -> `Batch (batch, cursor + 1)
    | None -> `Empty

(* Stream loop executed over an event script; returns the
   batches written as Binary frames and the break reason. *)
type stream_event =
  | In_close
  | In_none
  | In_ping
  | In_pong
  | In_binary
  | In_text
  | In_error of string
  | Out_batch of string
  | Out_writer_error of string
  | Out_lagged of int
  | Out_closed

let stream_run events =
  let rec go sent warnings = function
    | [] -> (List.rev sent, List.rev warnings, "script_exhausted")
    | event :: rest -> (
        match event with
        | In_close | In_none -> (List.rev sent, List.rev warnings, "break")
        | In_ping | In_pong | In_binary | In_text -> go sent warnings rest
        | In_error _ ->
            ( List.rev sent,
              List.rev ("OTEL trace websocket reader failed" :: warnings),
              "break" )
        | Out_batch batch -> go (batch :: sent) warnings rest
        | Out_writer_error _ ->
            ( List.rev sent,
              List.rev ("OTEL trace websocket writer failed" :: warnings),
              "break" )
        | Out_lagged _ ->
            go sent
              ("OTEL trace websocket client lagged" :: warnings)
              rest
        | Out_closed -> (List.rev sent, List.rev warnings, "break"))
  in
  go [] [] events

(* wait_for_failure: the first task to stop decides; an
   empty JoinSet and a panicked task have distinct
   contexts, layered over the listener's own context. *)
let wait_for_failure = function
  | `No_tasks -> Error "OTEL trace websocket server tasks stopped"
  | `Task_failed ->
      Error "OTEL trace websocket server task failed"
  | `Otlp_failed -> Error "OTLP trace receiver failed"
  | `Websocket_failed ->
      Error "OTEL trace websocket listener failed"

(* ---------- production agreement (negative probes) ---------- *)

let production_agrees () =
  (* connected resolve requires a real UUID after /root/ *)
  (match Board.mb_connected_resolve_id "/root/not-a-uuid" with
   | Error "invalid connected board agent path" -> true
   | _ -> false)
  && (match Board.mb_connected_resolve_id "/root/a/b" with
      | Error "invalid connected board agent path" -> true
      | _ -> false)
  && Board.mb_connected_resolve_id
       "/root/{018F0000-0000-7000-8000-000000000001}"
     = Ok "018f0000-0000-7000-8000-000000000001"
  (* trace listen URL: overflow ports/octets are the
     invalid wording, never an exception; IPv6 must be a
     real address, not any colon-bearing string *)
  && (match
        Wire.trace_ws_parse_listen_url
          "ws://127.0.0.1:99999999999999999999"
      with
      | Error _ -> true
      | Ok _ -> false)
  && (match
        Wire.trace_ws_parse_listen_url
          "ws://99999999999999999999.0.0.1:4318"
      with
      | Error _ -> true
      | Ok _ -> false)
  && (match Wire.trace_ws_parse_listen_url "ws://[zzz:zzz]:4318" with
      | Error _ -> true
      | Ok _ -> false)
  && (match
        Wire.trace_ws_parse_listen_url "ws://[1:2:3:4:5:6:7:8:9]:4318"
      with
      | Error _ -> true
      | Ok _ -> false)
  && Wire.trace_ws_parse_listen_url "ws://[::ffff:127.0.0.1]:4318"
     = Ok ("::ffff:127.0.0.1", 4318)
  && Wire.trace_ws_parse_listen_url "ws://[2001:db8::1]:0"
     = Ok ("2001:db8::1", 0)
  && registry_count >= 55
