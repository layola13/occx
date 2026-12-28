(* Engine capability session executor (provider partition).

   The four additive engine capabilities (timeout_ms,
   ws_proxy_head, client_identity, h2_alpn) were transcribed
   as contracts + admission decisions (Codex_engine_acceptance,
   Codex_engine_capability_frames) with pure parent-side
   state machines, because the sqrequest engine process does
   not speak them. The native engine now executes all four
   in-process (Codex_native_http idle deadline + openssl
   mTLS/ALPN h2, Codex_websocket_client proxy CONNECT +
   accept-head validation, Codex_http2_engine), so this
   module binds the session: a real deadline wheel driven by
   a monotonic clock and an expiry thread, frame admission
   against the native capability set, and frame execution
   through the native transport with the timeout armed on
   the wheel. A frame that exercises a capability the native
   engine cannot express for its route (https proxy,
   credentialled wss proxy, identity on plain http) is
   refused with the acceptance layer's wording, never
   silently degraded. *)

module F = Codex_engine_capability_frames
module E = Codex_engine_acceptance
module J = Codex_json

(* Monotonic milliseconds from /proc/uptime (the wheel must
   not jump with wall-clock adjustments); wall clock only as
   a fallback where /proc is absent. *)
let monotonic_ms () =
  try
    let channel = open_in "/proc/uptime" in
    let line = input_line channel in
    close_in channel;
    let seconds =
      float_of_string (List.hd (String.split_on_char ' ' line))
    in
    Int64.of_float (seconds *. 1000.0)
  with _ -> Int64.of_float (Unix.gettimeofday () *. 1000.0)

(* ---------- deadline wheel executor ---------- *)

type wheel_executor = {
  mutex : Mutex.t;
  condition : Condition.t;
  mutable wheel : F.deadline_wheel;
  mutable stopped : bool;
  on_expire : F.deadline_entry -> unit;
}

let wheel_executor_create ~on_expire =
  let executor =
    {
      mutex = Mutex.create ();
      condition = Condition.create ();
      wheel = F.empty_wheel;
      stopped = false;
      on_expire;
    }
  in
  let rec run () =
    Mutex.lock executor.mutex;
    let expired =
      if executor.stopped then []
      else begin
        let now = monotonic_ms () in
        let due =
          List.filter
            (fun entry -> entry.F.deadline_at_ms <= now)
            executor.wheel.F.wheel_entries
        in
        let wheel, _actions =
          F.wheel_expire executor.wheel ~now_ms:now ~host_mode:true
        in
        executor.wheel <- wheel;
        due
      end
    in
    let wait_s =
      match F.wheel_next_deadline executor.wheel with
      | None -> None
      | Some deadline ->
          let remaining =
            Int64.to_float (Int64.sub deadline (monotonic_ms ()))
            /. 1000.0
          in
          Some (max 0.0 remaining)
    in
    let stopped = executor.stopped in
    Mutex.unlock executor.mutex;
    List.iter executor.on_expire expired;
    if not stopped then begin
      (match wait_s with
      | None ->
          Mutex.lock executor.mutex;
          if not executor.stopped then
            Condition.wait executor.condition executor.mutex;
          Mutex.unlock executor.mutex
      | Some seconds ->
          (* Condition has no timed wait in stdlib; poll at
             most every 10ms while a deadline is armed, which
             bounds expiry lateness to that quantum *)
          Thread.delay (min seconds 0.01));
      run ()
    end
  in
  let _thread = Thread.create run () in
  executor

let wheel_arm_in executor ~id ~delay_ms ~shape =
  Mutex.lock executor.mutex;
  executor.wheel <-
    F.wheel_arm executor.wheel
      {
        F.deadline_id = id;
        deadline_at_ms =
          Int64.add (monotonic_ms ()) (Int64.of_int delay_ms);
        deadline_shape = shape;
      };
  Condition.signal executor.condition;
  Mutex.unlock executor.mutex

let wheel_disarm executor id =
  Mutex.lock executor.mutex;
  executor.wheel <- F.wheel_disarm executor.wheel id;
  Condition.signal executor.condition;
  Mutex.unlock executor.mutex

let wheel_executor_stop executor =
  Mutex.lock executor.mutex;
  executor.stopped <- true;
  Condition.signal executor.condition;
  Mutex.unlock executor.mutex

let wheel_pending executor =
  Mutex.lock executor.mutex;
  let count = List.length executor.wheel.F.wheel_entries in
  Mutex.unlock executor.mutex;
  count

(* ---------- native capability set + frame execution ---------- *)

(* The native engine advertises all four capabilities; route
   expressibility is decided per frame below. *)
let native_capabilities =
  {
    E.cap_engine_version = Some "native";
    cap_features = E.all_engine_features;
    cap_unknown_features = [];
  }

type frame_outcome =
  | Frame_response of {
      status : int;
      headers : (string * string) list;
      body : string;
    }
  | Frame_timeout
  | Frame_error of string
  | Frame_refused of string

let scheme_of url =
  match Codex_http_client.parse_url url with
  | Some parts -> parts.Codex_http_client.scheme
  | None -> ""

(* Execute one capability frame through the native engine.
   Admission first (acceptance wording on refusal); the
   frame timeout is both the transport idle deadline and a
   wheel entry, so expiry is observable even if the send
   path is blocked elsewhere. [body] travels out of band,
   as in the sqrequest meta-line contract. *)
let execute_frame ?wheel frame ~body =
  let scheme = scheme_of frame.F.frame_url in
  match F.frame_admission native_capabilities frame ~scheme with
  | F.Frame_refused message -> Frame_refused message
  | F.Frame_admitted | F.Frame_admitted_parent_enforced _ -> (
      let identity =
        Option.map
          (fun identity ->
            ( identity.F.identity_certificate_path,
              identity.F.identity_private_key_path ))
          frame.F.frame_client_identity
      in
      if identity <> None && scheme <> "https" then
        Frame_refused
          Codex_root_wiring.client_cert_inexpressible_error
      else
        let timeout_ms =
          Option.value frame.F.frame_timeout_ms ~default:0
        in
        let expired = ref false in
        (match (wheel, frame.F.frame_timeout_ms) with
        | Some executor, Some delay ->
            wheel_arm_in executor ~id:frame.F.frame_id
              ~delay_ms:delay
              ~shape:Codex_root_wiring.Timeout_request_head
        | _ -> ());
        let activity = ref (Unix.gettimeofday ()) in
        let body_buf = Buffer.create 4096 in
        let fallback _next =
          Error
            (Codex_native_http.Transport_error
               "engine frame route is not natively expressible")
        in
        let result =
          Codex_native_http.send_streaming_idle
            ~idle_timeout_ms:timeout_ms
            ~activity:(fun () -> !activity) ~fallback
            {
              Codex_native_http.meth = frame.F.frame_method;
              url = frame.F.frame_url;
              headers = frame.F.frame_headers;
              body;
              client_identity = identity;
            }
            ~on_head:(fun _ _ -> activity := Unix.gettimeofday ())
            (fun chunk ->
              activity := Unix.gettimeofday ();
              Buffer.add_string body_buf chunk)
        in
        (match wheel with
        | Some executor -> wheel_disarm executor frame.F.frame_id
        | None -> ());
        match result with
        | None ->
            Frame_refused
              "engine frame route is not natively expressible"
        | Some (Ok (status, headers)) ->
            Frame_response
              { status; headers; body = Buffer.contents body_buf }
        | Some (Error Codex_native_http.Idle_timeout) ->
            expired := true;
            ignore !expired;
            Frame_timeout
        | Some (Error (Codex_native_http.Connection_failed msg)) ->
            Frame_error msg
        | Some (Error (Codex_native_http.Transport_error msg)) ->
            Frame_error msg
        | Some (Error Codex_native_http.Deadline_timeout) -> Frame_timeout
        | Some (Error (Codex_native_http.Response_too_large max_bytes)) ->
            Frame_error
              (Printf.sprintf "response body exceeds the %d byte limit"
                 max_bytes)
        | Some (Error (Codex_native_http.Policy_denied denied)) ->
            Frame_error
              (Codex_http_client.network_policy_denied_to_string denied))

(* Response frame line in the engine NDJSON shape: status,
   headers, body for a response; the synthesized timeout
   error line (Codex_engine_capability_frames.timeout_error_line)
   on expiry; error_kind for refusals/failures. *)
let outcome_to_line frame = function
  | Frame_timeout -> F.timeout_error_line frame.F.frame_id
  | Frame_response { status; headers; body } ->
      J.to_string
        (J.obj
           [
             ("id", J.int frame.F.frame_id);
             ("status", J.int status);
             ( "headers",
               J.obj
                 (List.map
                    (fun (name, value) -> (name, J.str value))
                    headers) );
             ("body", J.str body);
           ])
  | Frame_error message | Frame_refused message ->
      J.to_string
        (J.obj
           [
             ("id", J.int frame.F.frame_id);
             ("error", J.str message);
             ("error_kind", J.str "policy");
           ])
