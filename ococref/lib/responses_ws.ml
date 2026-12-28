(* Open Responses WebSocket channel (protocols/open-responses-channel.ts
   + open-responses-continuation.ts + route/transport/websocket-pool.ts):
   response.create frames over a per-session socket, continuation
   checkpoints with previous_response_id deltas, rejected-continuation
   retry-full, sticky HTTP fallback on connect failure. The socket
   itself is carried by the sqrequest standalone program in --ws
   mode (OCaml RFC 6455 client, wss via its TLS stack; 0.1.13 no
   Bun); without sqrequest the caller falls back to HTTP, as the
   pool does when no connector is available. *)

let protocol = "open-responses.websocket.v1"

(* openai-responses.ts transport headers: the beta opt-in rides the
   handshake only; an existing openai-beta value is never replaced.
   sqrequest --ws forwards init headers verbatim into the upgrade
   request, so no sqrequest-side change is needed. *)
let websocket_protocol_header = "responses_websockets=2026-02-06"

let with_openai_beta headers =
  if
    List.exists
      (fun (name, _) -> String.lowercase_ascii name = "openai-beta")
      headers
  then headers
  else headers @ [ ("openai-beta", websocket_protocol_header) ]

(* azure.ts channel enabled/url: only the v1 Responses endpoint on an
   Azure OpenAI host upgrades, and api-version drops for the socket.
   Returns the socket URL (still https; caller swaps scheme). *)
let azure_websocket_url url =
  let starts prefix =
    String.length url >= String.length prefix
    && String.sub url 0 (String.length prefix) = prefix
  in
  if not (starts "https://") then None
  else
    let rest = String.sub url 8 (String.length url - 8) in
    match String.index_opt rest '/' with
    | None -> None
    | Some slash ->
        let host = String.sub rest 0 slash in
        let path_query =
          String.sub rest slash (String.length rest - slash)
        in
        let path, query =
          match String.index_opt path_query '?' with
          | Some q ->
              ( String.sub path_query 0 q,
                String.sub path_query (q + 1)
                  (String.length path_query - q - 1) )
          | None -> (path_query, "")
        in
        let params =
          if query = "" then [] else String.split_on_char '&' query
        in
        let ends suffix value =
          String.length value >= String.length suffix
          && String.sub value
               (String.length value - String.length suffix)
               (String.length suffix)
             = suffix
        in
        if
          ends ".openai.azure.com" (String.lowercase_ascii host)
          && ends "/openai/v1/responses" path
          && List.mem "api-version=v1" params
        then
          let kept =
            List.filter
              (fun param ->
                not
                  (String.length param >= 12
                  && String.sub param 0 12 = "api-version="))
              params
          in
          Some
            ("https://" ^ host ^ path
            ^ if kept = [] then "" else "?" ^ String.concat "&" kept)
        else None

let to_websocket_url url =
  let swap prefix replacement =
    if
      String.length url >= String.length prefix
      && String.sub url 0 (String.length prefix) = prefix
    then
      Some
        (replacement
        ^ String.sub url (String.length prefix)
            (String.length url - String.length prefix))
    else None
  in
  match swap "https://" "wss://" with
  | Some _ as value -> value
  | None -> swap "http://" "ws://"

(* channel message(): strip stream/stream_options/background, tag
   response.create. Body must be a JSON object. *)
let channel_message body =
  match Json.parse body with
  | Ok (Json.Object fields) ->
      let fields =
        List.filter
          (fun (name, _) ->
            not (List.mem name [ "stream"; "stream_options"; "background" ]))
          fields
      in
      Ok (Json.Object (("type", Json.String "response.create") :: fields))
  | _ -> Error "Open Responses WebSocket body must be a JSON object"

let field name = function
  | Json.Object fields -> List.assoc_opt name fields
  | _ -> None

let string_field name json =
  match field name json with Some (Json.String value) -> Some value | _ -> None

(* ---- continuation checkpoint ---- *)

type checkpoint = {
  response_id : string;
  request : Json.t; (* channel message *)
  output : Json.t list;
}

let rec canonical = function
  | Json.Object fields ->
      let fields =
        List.sort (fun (a, _) (b, _) -> String.compare a b) fields
      in
      "{"
      ^ String.concat ","
          (List.map
             (fun (name, value) ->
               Json.to_string (Json.String name) ^ ":" ^ canonical value)
             fields)
      ^ "}"
  | Json.Array items ->
      "[" ^ String.concat "," (List.map canonical items) ^ "]"
  | other -> Json.to_string other

let comparable item =
  match (string_field "type" item, string_field "role" item) with
  | Some "message", Some "assistant" ->
      let content =
        match field "content" item with
        | Some (Json.Array parts) ->
            Json.Array
              (List.map
                 (fun part ->
                   if string_field "type" part = Some "output_text" then
                     Json.Object
                       [
                         ("type", Json.String "output_text");
                         ( "text",
                           Option.value (field "text" part) ~default:Json.Null );
                       ]
                   else part)
                 parts)
        | _ -> Option.value (field "content" item) ~default:Json.Null
      in
      Json.Object
        ([ ("role", Json.String "assistant"); ("content", content) ]
        @ (match field "phase" item with
           | Some phase -> [ ("phase", phase) ]
           | None -> []))
  | Some "function_call", _ ->
      let arguments =
        match field "arguments" item with
        | Some (Json.String text) -> (
            match Json.parse text with Ok json -> json | Error _ -> Json.String text)
        | Some other -> other
        | None -> Json.Null
      in
      Json.Object
        [
          ("type", Json.String "function_call");
          ("call_id", Option.value (field "call_id" item) ~default:Json.Null);
          ("name", Option.value (field "name" item) ~default:Json.Null);
          ("arguments", arguments);
        ]
  | Some "custom_tool_call", _ ->
      Json.Object
        [
          ("type", Json.String "custom_tool_call");
          ("call_id", Option.value (field "call_id" item) ~default:Json.Null);
          ("name", Option.value (field "name" item) ~default:Json.Null);
          ("input", Option.value (field "input" item) ~default:Json.Null);
        ]
  | Some "reasoning", _ ->
      Json.Object
        [
          ("type", Json.String "reasoning");
          ("summary", Option.value (field "summary" item) ~default:Json.Null);
          ( "encrypted_content",
            Option.value (field "encrypted_content" item) ~default:Json.Null );
        ]
  | _ -> item

let invariant request =
  match request with
  | Json.Object fields ->
      let has_budget = List.mem_assoc "max_output_tokens" fields in
      let fields =
        List.filter
          (fun (name, _) ->
            not
              (List.mem name
                 [ "type"; "input"; "previous_response_id"; "max_output_tokens" ]))
          fields
      in
      Json.Object
        (fields
        @ if has_budget then [ ("max_output_tokens", Json.Bool true) ] else [])
  | other -> other

let input_items request =
  match field "input" request with
  | Some (Json.Array items) -> Some items
  | _ -> None

let incremental request (checkpoint : checkpoint) =
  match (input_items request, input_items checkpoint.request) with
  | Some input, Some previous_input
    when canonical (invariant request)
         = canonical (invariant checkpoint.request) ->
      let baseline = previous_input @ checkpoint.output in
      if List.length input <= List.length baseline then None
      else
        let rec prefix_matches index = function
          | [] -> true
          | item :: rest ->
              canonical (comparable item)
              = canonical (comparable (List.nth input index))
              && prefix_matches (index + 1) rest
        in
        if prefix_matches 0 baseline then
          Some
            (List.filteri (fun index _ -> index >= List.length baseline) input)
        else None
  | _ -> None

type mode = Full | Incremental

(* open-responses-continuation.ts Shape: fields to send beside
   previous_response_id, or None to send the step in full. *)
type continuation_shape = Json.t -> Json.t option

(* xai-responses.ts continuation: a chain continues only from stored
   responses (store:false, the xAI default, goes full over the reused
   socket) and instructions never ride beside previous_response_id. *)
let xai_continuation_shape : continuation_shape =
 fun request ->
  match request with
  | Json.Object fields ->
      if List.assoc_opt "store" fields = Some (Json.Bool false) then None
      else
        Some
          (Json.Object
             (List.filter (fun (name, _) -> name <> "instructions") fields))
  | _ -> None

let create ?shape ?checkpoint request =
  (* previous_response_id never rides a full send *)
  let request =
    match request with
    | Json.Object fields ->
        Json.Object
          (List.filter (fun (name, _) -> name <> "previous_response_id") fields)
    | other -> other
  in
  match checkpoint with
  | Some checkpoint -> (
      (* Ask the route first: diffing the whole history is wasted
         when it declines the continuation. *)
      let shaped =
        match shape with Some shape -> shape request | None -> Some request
      in
      match shaped with
      | None -> (request, Full)
      | Some shaped -> (
          match incremental request checkpoint with
          | Some delta -> (
              match shaped with
              | Json.Object fields ->
                  let fields =
                    List.filter (fun (name, _) -> name <> "input") fields
                  in
                  ( Json.Object
                      (fields
                      @ [
                          ("input", Json.Array delta);
                          ( "previous_response_id",
                            Json.String checkpoint.response_id );
                        ]),
                    Incremental )
              | _ -> (request, Full))
          | None -> (request, Full)))
  | None -> (request, Full)

(* ---- observer ---- *)

type observation =
  | Frame
  | Completed of checkpoint option
  | Incomplete
  | Provider_failure of Provider_transport.error
  | Rejected of string * Provider_transport.error (* recovery *)

type observer = {
  name : string;
  mutable response_id : string option;
  mutable terminal : bool;
  mutable output : Json.t list;
  request : Json.t;
  mode : mode;
}

let make_observer ~name ~request ~mode =
  { name; response_id = None; terminal = false; output = []; request; mode }

let event_error _observer message frame =
  Provider_transport.make_error ~message ~problem:"invalid-output"
    ~body:frame ()

let provider_failure observer frame event =
  let detail =
    match field "error" event with
    | Some error -> error
    | None -> (
        match field "response" event with
        | Some response -> Option.value (field "error" response) ~default:Json.Null
        | None -> Json.Null)
  in
  let message =
    Option.value (string_field "message" detail)
      ~default:(observer.name ^ " stream error")
  in
  let code = string_field "code" detail in
  ( code,
    Provider_transport.make_error ~message ~problem:"internal" ?code
      ~body:frame () )

let observe observer frame =
  match Json.parse frame with
  | Error _ ->
      Provider_failure
        (event_error observer
           (Printf.sprintf "Invalid %s WebSocket event" observer.name)
           frame)
  | Ok event -> (
      let type_ = Option.value (string_field "type" event) ~default:"" in
      if observer.terminal then
        Provider_failure
          (event_error observer
             (Printf.sprintf "%s emitted %s after a terminal event"
                observer.name type_)
             frame)
      else if type_ = "error" || type_ = "response.failed" then begin
        observer.terminal <- true;
        let response_id =
          match field "response" event with
          | Some response -> string_field "id" response
          | None -> None
        in
        match (observer.response_id, response_id) with
        | Some expected, Some actual when expected <> actual ->
            Provider_failure
              (event_error observer
                 (observer.name ^ " response ID changed during execution")
                 frame)
        | _ ->
            let code, error = provider_failure observer frame event in
            (match code with
             | Some "previous_response_not_found" ->
                 Rejected ("retry-full", error)
             | Some "websocket_connection_limit_reached" ->
                 Rejected ("rotate-and-retry-full", error)
             | _ ->
                 if observer.mode = Incremental then
                   Rejected ("retry-full", error)
                 else Provider_failure error)
      end
      else if type_ = "response.created" then
        let created =
          match field "response" event with
          | Some response -> string_field "id" response
          | None -> None
        in
        if observer.response_id <> None then
          Provider_failure
            (event_error observer
               (observer.name ^ " emitted duplicate response.created")
               frame)
        else
          match created with
          | None | Some "" ->
              Provider_failure
                (event_error observer
                   (observer.name
                  ^ " response.created is missing response.id")
                   frame)
          | Some id ->
              observer.response_id <- Some id;
              Frame
      else if
        not
          (String.length type_ >= 9 && String.sub type_ 0 9 = "response.")
      then Frame
      else if observer.response_id = None then
        Provider_failure
          (event_error observer
             (Printf.sprintf "%s emitted %s before response.created"
                observer.name type_)
             frame)
      else
        let response_id =
          match field "response" event with
          | Some response -> string_field "id" response
          | None -> None
        in
        match (observer.response_id, response_id) with
        | Some expected, Some actual when expected <> actual ->
            Provider_failure
              (event_error observer
                 (observer.name ^ " response ID changed during execution")
                 frame)
        | _ ->
            if type_ = "response.output_item.done" then
              (match field "item" event with
               | Some item -> observer.output <- observer.output @ [ item ]
               | None -> ());
            if type_ = "response.completed" then begin
              observer.terminal <- true;
              let trigger =
                match input_items observer.request with
                | Some items ->
                    List.exists
                      (fun item ->
                        string_field "type" item = Some "compaction_trigger")
                      items
                | None -> false
              in
              if trigger then Completed None
              else
                match response_id with
                | Some id when String.trim id <> "" ->
                    let output =
                      match field "response" event with
                      | Some response -> (
                          match field "output" response with
                          | Some (Json.Array (_ :: _ as items)) -> items
                          | _ -> observer.output)
                      | None -> observer.output
                    in
                    Completed
                      (Some
                         {
                           response_id = id;
                           request = observer.request;
                           output;
                         })
                | _ -> Completed None
            end
            else if type_ = "response.incomplete" then begin
              observer.terminal <- true;
              Incomplete
            end
            else Frame)

(* ---- sqrequest ws host pool ---- *)

type host = {
  pid : int;
  to_host : Unix.file_descr;
  from_host : Unix.file_descr;
  mutable buffer : string;
  mutable pending : string list;
  mutable checkpoint : checkpoint option;
  (* Staged on the completed terminal; promoted by [complete] once
     the caller consumed the frames (websocket-pool.ts pending). *)
  mutable pending_checkpoint : checkpoint option;
  affinity : string;
  opened_at : float;
}

type entry = Host of host | Sticky_fallback

(* websocket-pool.ts Fallback: sticky keeps a failed session on
   HTTP until closed, request falls back once, never fails. *)
type fallback_mode = Sticky | Request | Never

let pool : (string, entry) Hashtbl.t = Hashtbl.create 8
let pool_mutex = Mutex.create ()
let stream_failures : (string, int) Hashtbl.t = Hashtbl.create 8

(* websocket-pool.ts Event/onEvent + counters: connect,
   connect-failure, reuse, rotation, reconnect, send, terminal,
   rejection, cancellation, ambiguous-delivery, protocol-failure,
   fallback, close. *)
type event = {
  type_ : string;
  session : string;
  attributes : (string * string) list;
}

let on_event : (event -> unit) ref = ref (fun _ -> ())
let counters : (string, int) Hashtbl.t = Hashtbl.create 16

let emit session type_ attributes =
  Mutex.lock pool_mutex;
  Hashtbl.replace counters type_
    (Option.value (Hashtbl.find_opt counters type_) ~default:0 + 1);
  Mutex.unlock pool_mutex;
  (try !on_event { type_; session; attributes } with _ -> ())

let metrics () =
  Mutex.lock pool_mutex;
  let items = Hashtbl.fold (fun k v acc -> (k, v) :: acc) counters [] in
  Mutex.unlock pool_mutex;
  List.sort (fun (a, _) (b, _) -> String.compare a b) items

let reset_metrics () =
  Mutex.lock pool_mutex;
  Hashtbl.clear counters;
  Mutex.unlock pool_mutex

let default_rotate_after_ms = 55 * 60 * 1000
let default_connect_timeout_ms = 15 * 1000
let max_stream_failures = 5
let session_locks : (string, Mutex.t) Hashtbl.t = Hashtbl.create 8

let session_lock session =
  Mutex.lock pool_mutex;
  let lock =
    match Hashtbl.find_opt session_locks session with
    | Some lock -> lock
    | None ->
        let lock = Mutex.create () in
        Hashtbl.replace session_locks session lock;
        lock
  in
  Mutex.unlock pool_mutex;
  lock

let write_line fd text =
  let bytes = Bytes.of_string (text ^ "\n") in
  let rec go offset =
    if offset < Bytes.length bytes then
      go (offset + Unix.write fd bytes offset (Bytes.length bytes - offset))
  in
  go 0

let read_line host ~timeout_ms =
  match host.pending with
  | line :: rest ->
      host.pending <- rest;
      Some line
  | [] ->
  let deadline = Unix.gettimeofday () +. (float_of_int timeout_ms /. 1000.) in
  let rec go () =
    match String.index_opt host.buffer '\n' with
    | Some index ->
        let line = String.sub host.buffer 0 index in
        host.buffer <-
          String.sub host.buffer (index + 1)
            (String.length host.buffer - index - 1);
        Some line
    | None ->
        if Provider_transport.interrupted () then
          raise Provider_transport.Interrupted_stream;
        let remaining = deadline -. Unix.gettimeofday () in
        if remaining <= 0. then None
        else
          match
            Platform.Process.select [ host.from_host ] [] [] (min remaining 0.05)
          with
          | [ _ ], _, _ ->
              let chunk = Bytes.create 65536 in
              (match Unix.read host.from_host chunk 0 (Bytes.length chunk) with
               | 0 -> None
               | n ->
                   host.buffer <-
                     host.buffer ^ Bytes.sub_string chunk 0 n;
                   go ()
               | exception Unix.Unix_error _ -> None)
          | _ -> go ()
          | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
          | exception Unix.Unix_error _ -> None
  in
  go ()

let close_host host =
  (try write_line host.to_host "{\"close\":true}" with _ -> ());
  (try Unix.close host.to_host with _ -> ());
  (try Unix.close host.from_host with _ -> ());
  (try ignore (Unix.waitpid [ Unix.WNOHANG ] host.pid) with _ -> ())

let spawn_host ~url ~headers ~affinity =
  match Sqrequest.find () with
  | None -> None
  | Some sqrequest ->
      let to_r, to_w = Unix.pipe ~cloexec:true () in
      let from_r, from_w = Unix.pipe ~cloexec:true () in
      Unix.set_close_on_exec to_w;
      Unix.set_close_on_exec from_r;
      let pid =
        Platform.Process.create_process sqrequest [| sqrequest; "--ws" |] to_r from_w
          Unix.stderr
      in
      Unix.close to_r;
      Unix.close from_w;
      let host =
        {
          pid;
          to_host = to_w;
          from_host = from_r;
          buffer = "";
          pending = [];
          checkpoint = None;
          pending_checkpoint = None;
          affinity;
          opened_at = Unix.gettimeofday ();
        }
      in
      let init =
        Json.Object
          [
            ("init", Json.Bool true);
            ("url", Json.String url);
            ( "headers",
              Json.Object
                (List.map (fun (k, v) -> (k, Json.String v)) headers) );
          ]
      in
      (try write_line host.to_host (Json.to_string init)
       with _ -> ());
      Some host

type outcome =
  | Done
  | Fallback (* sticky HTTP *)
  | Failed of Provider_transport.error

let max_frame_bytes = 16 * 1024 * 1024

(* Connector connect resolves on open (15s default): wait for the
   host ready line before sending; error/close/timeout is a connect
   failure. Non-ready lines queue for the exchange reader. *)
let wait_ready host ~timeout_ms =
  let rec go () =
    match read_line host ~timeout_ms with
    | None -> false
    | Some line -> (
        match Json.parse line with
        | Ok json when field "ready" json <> None -> true
        | Ok json when field "error" json <> None -> false
        | Ok json when field "closed" json <> None -> false
        | _ ->
            host.pending <- host.pending @ [ line ];
            go ())
  in
  go ()

let set_entry session entry =
  Mutex.lock pool_mutex;
  (match entry with
   | Some entry -> Hashtbl.replace pool session entry
   | None -> Hashtbl.remove pool session);
  Mutex.unlock pool_mutex

(* Consecutive socket losses: after 5 a sticky session stays on
   HTTP (websocket-pool.ts streamFailure). Terminal resets. *)
let note_stream_failure ?(fallback_mode = Sticky) session =
  Mutex.lock pool_mutex;
  let count =
    Option.value (Hashtbl.find_opt stream_failures session) ~default:0 + 1
  in
  Hashtbl.replace stream_failures session count;
  Mutex.unlock pool_mutex;
  if count >= max_stream_failures && fallback_mode = Sticky then begin
    set_entry session (Some Sticky_fallback);
    emit session "fallback" [ ("reason", "stream-failures") ]
  end

let reset_stream_failures session =
  Mutex.lock pool_mutex;
  Hashtbl.remove stream_failures session;
  Mutex.unlock pool_mutex

(* Pool.close/closeAll: forget the session, HTTP fallback included. *)
let close session =
  Mutex.lock pool_mutex;
  let entry = Hashtbl.find_opt pool session in
  Hashtbl.remove pool session;
  Hashtbl.remove stream_failures session;
  Mutex.unlock pool_mutex;
  match entry with
  | Some (Host host) ->
      close_host host;
      emit session "close" []
  | _ -> ()

let close_all () =
  Mutex.lock pool_mutex;
  let sessions = Hashtbl.fold (fun k _ acc -> k :: acc) pool [] in
  Mutex.unlock pool_mutex;
  List.iter close sessions

(* Pool scope close: process exit forgets every socket. Writing
   the close line to an already-dead host must not SIGPIPE the
   process on the way out. *)
let () =
  (try Sys.set_signal Sys.sigpipe Sys.Signal_ignore with Invalid_argument _ -> ());
  at_exit close_all

(* Promote the staged checkpoint after the caller consumed a
   completed exchange; a pending checkpoint that is never completed
   is dropped (with the old checkpoint) at the next exchange. *)
let complete session =
  Mutex.lock pool_mutex;
  (match Hashtbl.find_opt pool session with
   | Some (Host host) -> (
       match host.pending_checkpoint with
       | Some checkpoint ->
           host.checkpoint <- Some checkpoint;
           host.pending_checkpoint <- None
       | None -> ())
   | _ -> ());
  Mutex.unlock pool_mutex

let discard_checkpoint session =
  Mutex.lock pool_mutex;
  (match Hashtbl.find_opt pool session with
   | Some (Host host) ->
       host.checkpoint <- None;
       host.pending_checkpoint <- None
   | _ -> ());
  Mutex.unlock pool_mutex

(* Test/observability seam: the promoted checkpoint's response id. *)
let checkpoint_response_id session =
  Mutex.lock pool_mutex;
  let id =
    match Hashtbl.find_opt pool session with
    | Some (Host host) ->
        Option.map (fun (c : checkpoint) -> c.response_id) host.checkpoint
    | _ -> None
  in
  Mutex.unlock pool_mutex;
  id

(* One exchange on the session socket. [on_payload] receives each
   frame (the Responses parser step); rejected continuations retry
   full once, rotating the socket on connection-limit. Sockets
   rotate on affinity change or age (rotateAfterMs: openai/azure
   55m, xai 24m). on_handshake/on_send/on_receive are the pool
   interceptor hooks. *)
let execute_locked ~session ~name ~idle_timeout_ms
    ?(rotate_after_ms = default_rotate_after_ms)
    ?(connect_timeout_ms = default_connect_timeout_ms) ?on_handshake
    ?on_send ?on_receive ?shape ?(fallback_mode = Sticky)
    ?(openai_beta = false) ?url_transform
    (request : Provider_transport.request) ~on_payload =
  match channel_message request.body with
  | Error message ->
      Failed
        (Provider_transport.make_error ~message ~problem:"invalid-request" ())
  | Ok channel -> (
      let request_url =
        match url_transform with
        | Some transform -> transform request.url
        | None -> request.url
      in
      match to_websocket_url request_url with
      | None -> Fallback
      | Some url -> (
          match Provider_transport.auth_headers request with
          | Error error -> Failed error
          | Ok headers ->
              let headers =
                List.filter
                  (fun (name, _) ->
                    String.lowercase_ascii name <> "content-length")
                  headers
              in
              let headers =
                if openai_beta then with_openai_beta headers else headers
              in
              let url, headers =
                match on_handshake with
                | Some hook -> hook (url, headers)
                | None -> (url, headers)
              in
              (* Affinity keys on sorted handshake headers, so header
                 order alone never rotates the socket. *)
              let affinity =
                url ^ "\n"
                ^ String.concat "\n"
                    (headers
                    |> List.sort (fun (a, _) (b, _) -> String.compare a b)
                    |> List.map (fun (k, v) -> k ^ ": " ^ v))
              in
              Mutex.lock pool_mutex;
              let entry = Hashtbl.find_opt pool session in
              Mutex.unlock pool_mutex;
              match entry with
              | Some Sticky_fallback -> Fallback
              | _ ->
                  (* Connect failure: sticky stays on HTTP, request
                     falls back once, never fails (not-sent). No
                     sqrequest at all always falls back. *)
                  let connect_failure = ref false in
                  let spawn () =
                    match spawn_host ~url ~headers ~affinity with
                    | None -> None
                    | Some host ->
                        let ready =
                          try wait_ready host ~timeout_ms:connect_timeout_ms
                          with Provider_transport.Interrupted_stream ->
                            close_host host;
                            emit session "cancellation" [];
                            raise Provider_transport.Interrupted_stream
                        in
                        if ready then begin
                          emit session "connect" [];
                          Some host
                        end
                        else begin
                          close_host host;
                          connect_failure := true;
                          emit session "connect-failure" [];
                          (match fallback_mode with
                           | Sticky ->
                               emit session "fallback" [];
                               set_entry session (Some Sticky_fallback)
                           | Request -> emit session "fallback" []
                           | Never -> ());
                          None
                        end
                  in
                  let spawn_failed_outcome () =
                    if !connect_failure && fallback_mode = Never then
                      Failed
                        (Provider_transport.make_error
                           ~message:"WebSocket connect failed"
                           ~problem:"network" ~retryable:true ())
                    else Fallback
                  in
                  let host =
                    match entry with
                    | Some (Host host) ->
                        let rotation =
                          if host.affinity <> affinity then Some "affinity"
                          else if
                            (Unix.gettimeofday () -. host.opened_at) *. 1000.
                            >= float_of_int rotate_after_ms
                          then Some "age"
                          else None
                        in
                        (match rotation with
                         | Some reason ->
                             emit session "rotation" [ ("reason", reason) ];
                             emit session "reconnect" [];
                             close_host host;
                             emit session "close" [];
                             spawn ()
                         | None ->
                             emit session "reuse" [];
                             Some host)
                    | _ -> spawn ()
                  in
                  (match host with
                   | None -> spawn_failed_outcome ()
                   | Some host ->
                       (* A staged checkpoint nobody completed is
                          dropped with the old one. *)
                       if host.pending_checkpoint <> None then begin
                         host.pending_checkpoint <- None;
                         host.checkpoint <- None
                       end;
                       let current_host = ref host in
                       let rec attempt host retried =
                         current_host := host;
                         let message, mode =
                           create ?shape ?checkpoint:host.checkpoint channel
                         in
                         if mode = Full then host.checkpoint <- None;
                         let observer =
                           make_observer ~name ~request:channel ~mode
                         in
                         let frame = Json.to_string message in
                         let frame =
                           match on_send with
                           | Some hook -> hook frame
                           | None -> frame
                         in
                         let sent =
                           try
                             write_line host.to_host
                               (Json.to_string
                                  (Json.Object
                                     [ ("message", Json.String frame) ]));
                             true
                           with _ -> false
                         in
                         if not sent then begin
                           (* Send not-sent: retire and fall back once
                              for this request; never sticky, never
                              mode fails instead. *)
                           close_host host;
                           set_entry session None;
                           emit session "close" [];
                           match fallback_mode with
                           | Never ->
                               Failed
                                 (Provider_transport.make_error
                                    ~message:"WebSocket send failed"
                                    ~problem:"network" ~retryable:true ())
                           | Sticky | Request ->
                               emit session "fallback" [];
                               Fallback
                         end
                         else begin
                           emit session "send" [];
                           let rec read_loop () =
                             match read_line host ~timeout_ms:idle_timeout_ms with
                             | None ->
                                 close_host host;
                                 set_entry session None;
                                 emit session "protocol-failure" [];
                                 note_stream_failure ~fallback_mode session;
                                 Failed
                                   (Provider_transport.make_error
                                      ~message:"WebSocket idle timeout"
                                      ~problem:"network" ~retryable:true ())
                             | Some line -> (
                                 match Json.parse line with
                                 | Ok json when field "ready" json <> None ->
                                     read_loop ()
                                 | Ok json when field "frame" json <> None ->
                                     let frame =
                                       Option.value
                                         (string_field "frame" json)
                                         ~default:""
                                     in
                                     let frame =
                                       match on_receive with
                                       | Some hook -> hook frame
                                       | None -> frame
                                     in
                                     if String.length frame > max_frame_bytes
                                     then begin
                                       close_host host;
                                       match fallback_mode with
                                       | Never ->
                                           set_entry session None;
                                           Failed
                                             (Provider_transport.make_error
                                                ~message:
                                                  "WebSocket message too large"
                                                ~problem:"network"
                                                ~code:"1009" ())
                                       | Sticky | Request ->
                                           emit session "fallback"
                                             [ ("reason", "message-too-large") ];
                                           set_entry session
                                             (if fallback_mode = Sticky then
                                                Some Sticky_fallback
                                              else None);
                                           Fallback
                                     end
                                     else
                                       let observation =
                                         observe observer frame
                                       in
                                       (match observation with
                                        | Provider_failure _ | Rejected _ ->
                                            ()
                                        | _ -> on_payload frame);
                                       (match observation with
                                        | Frame -> read_loop ()
                                        | Completed checkpoint ->
                                            host.pending_checkpoint <-
                                              checkpoint;
                                            set_entry session (Some (Host host));
                                            reset_stream_failures session;
                                            emit session "terminal"
                                              [ ("type", "completed") ];
                                            Done
                                        | Incomplete ->
                                            host.checkpoint <- None;
                                            host.pending_checkpoint <- None;
                                            set_entry session (Some (Host host));
                                            reset_stream_failures session;
                                            emit session "terminal"
                                              [ ("type", "incomplete") ];
                                            Done
                                        | Provider_failure error ->
                                            reset_stream_failures session;
                                            emit session "terminal"
                                              [ ("type", "provider-failure") ];
                                            close_host host;
                                            set_entry session None;
                                            emit session "close" [];
                                            Failed error
                                        | Rejected (recovery, error) ->
                                            reset_stream_failures session;
                                            emit session "terminal"
                                              [ ("type", "rejected") ];
                                            emit session "rejection"
                                              [ ("recovery", recovery) ];
                                            if retried then Failed error
                                            else if
                                              recovery
                                              = "rotate-and-retry-full"
                                            then begin
                                              emit session "rotation"
                                                [ ("reason", "rejected") ];
                                              emit session "reconnect" [];
                                              close_host host;
                                              emit session "close" [];
                                              match spawn () with
                                              | Some fresh ->
                                                  attempt fresh true
                                              | None -> spawn_failed_outcome ()
                                            end
                                            else begin
                                              host.checkpoint <- None;
                                              attempt host true
                                            end)
                                 | Ok json when field "closed" json <> None ->
                                     close_host host;
                                     let close_code =
                                       match field "closed" json with
                                       | Some (Json.Number n) ->
                                           int_of_string_opt n
                                       | _ -> None
                                     in
                                     if
                                       close_code = Some 1009
                                       && fallback_mode <> Never
                                     then begin
                                       (* Message too large: rejected
                                          delivery, HTTP fallback. *)
                                       emit session "fallback"
                                         [ ("reason", "message-too-large") ];
                                       set_entry session
                                         (if fallback_mode = Sticky then
                                            Some Sticky_fallback
                                          else None);
                                       Fallback
                                     end
                                     else if observer.response_id = None then begin
                                       emit session "connect-failure" [];
                                       match fallback_mode with
                                       | Never ->
                                           set_entry session None;
                                           Failed
                                             (Provider_transport.make_error
                                                ~message:
                                                  "WebSocket closed before a \
                                                   terminal event"
                                                ~problem:"network"
                                                ~retryable:true ())
                                       | Sticky | Request ->
                                           emit session "fallback" [];
                                           set_entry session
                                             (if fallback_mode = Sticky then
                                                Some Sticky_fallback
                                              else None);
                                           Fallback
                                     end
                                     else begin
                                       set_entry session None;
                                       emit session "protocol-failure" [];
                                       note_stream_failure ~fallback_mode session;
                                       Failed
                                         (Provider_transport.make_error
                                            ~message:
                                              "WebSocket closed before a \
                                               terminal event"
                                            ~problem:"network" ~retryable:true
                                            ())
                                     end
                                 | Ok json when field "error" json <> None ->
                                     let message =
                                       Option.value
                                         (string_field "error" json)
                                         ~default:"WebSocket error"
                                     in
                                     close_host host;
                                     if observer.response_id = None then begin
                                       emit session "connect-failure" [];
                                       match fallback_mode with
                                       | Never ->
                                           set_entry session None;
                                           Failed
                                             (Provider_transport.make_error
                                                ~message ~problem:"network"
                                                ~retryable:true ())
                                       | Sticky | Request ->
                                           emit session "fallback" [];
                                           set_entry session
                                             (if fallback_mode = Sticky then
                                                Some Sticky_fallback
                                              else None);
                                           Fallback
                                     end
                                     else begin
                                       set_entry session None;
                                       emit session "protocol-failure" [];
                                       note_stream_failure ~fallback_mode session;
                                       Failed
                                         (Provider_transport.make_error
                                            ~message ~problem:"network"
                                            ~retryable:true ())
                                     end
                                 | _ -> read_loop ())
                           in
                           read_loop ()
                         end
                       in
                       (* Cancellation (interrupt or a raising
                          consumer) retires the socket: it is never
                          left half-used for the next exchange. *)
                       (try attempt host false
                        with exn ->
                          close_host !current_host;
                          set_entry session None;
                          emit session "cancellation" [];
                          emit session "close" [];
                          raise exn))))

(* Concurrent calls on one session serialize; frames never
   interleave (websocket-pool.ts owner queue). *)
let execute ~session ~name ~idle_timeout_ms ?rotate_after_ms
    ?connect_timeout_ms ?on_handshake ?on_send ?on_receive ?shape
    ?fallback_mode ?openai_beta ?url_transform request ~on_payload =
  let lock = session_lock session in
  Mutex.lock lock;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock lock)
    (fun () ->
      execute_locked ~session ~name ~idle_timeout_ms ?rotate_after_ms
        ?connect_timeout_ms ?on_handshake ?on_send ?on_receive ?shape
        ?fallback_mode ?openai_beta ?url_transform request ~on_payload)
