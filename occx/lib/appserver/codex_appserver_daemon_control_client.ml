(* Daemon control-socket client execution (T8 appserver,
   differential fix round 5): app-server-daemon/src/client.rs
   (probe: websocket over the unix control socket, initialize
   id 1, version from userAgent; request_shutdown ack) and
   remote_control_client.rs (remoteControl/enable|disable
   ephemeral RPC id 2 with legacy invalid-params fallback).
   Split from the lifecycle driver so each module stays
   under the size cap. *)

module J = Codex_json

(* codex_uds connect_stream: ENAMETOOLONG past sun_path
   retries the canonicalized (rendezvous target) path; the
   canonicalize error is reported for a missing socket *)
let connect_unix = Codex_transport.connect_unix

let base64_encode input =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length input + 2) / 3 * 4) in
  let n = String.length input in
  let rec loop i =
    if i < n then begin
      let a = Char.code input.[i] in
      let b = if i + 1 < n then Char.code input.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code input.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then alphabet.[c land 63] else '=');
      loop (i + 3)
    end
  in
  loop 0;
  Buffer.contents buf

let read_exact fd buf offset length =
  let rec loop got =
    if got >= length then true
    else
      match Unix.read fd buf (offset + got) (length - got) with
      | 0 -> false
      | n -> loop (got + n)
      | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> false
      | exception Unix.Unix_error (Unix.EWOULDBLOCK, _, _) -> false
  in
  loop 0

let write_all fd text =
  let bytes = Bytes.of_string text in
  let rec loop sent =
    if sent < Bytes.length bytes then
      let n =
        Unix.write fd bytes sent (Bytes.length bytes - sent)
      in
      loop (sent + n)
  in
  loop 0

(* client frame: FIN + text, masked (RFC 6455 client side) *)
let send_text_frame fd payload =
  let len = String.length payload in
  let mask = Bytes.of_string "\x12\x34\x56\x78" in
  let header =
    if len < 126 then
      Bytes.of_string
        (String.make 1 '\x81' ^ String.make 1 (Char.chr (0x80 lor len)))
    else if len < 65536 then
      let b = Bytes.create 4 in
      Bytes.set b 0 '\x81';
      Bytes.set b 1 '\xfe';
      Bytes.set b 2 (Char.chr (len lsr 8));
      Bytes.set b 3 (Char.chr (len land 0xff));
      b
    else
      let b = Bytes.create 10 in
      Bytes.set b 0 '\x81';
      Bytes.set b 1 '\xff';
      for i = 0 to 7 do
        Bytes.set b (2 + i)
          (Char.chr ((len lsr (8 * (7 - i))) land 0xff))
      done;
      b
  in
  let masked = Bytes.of_string payload in
  Bytes.iteri
    (fun i c ->
      Bytes.set masked i
        (Char.chr
           (Char.code c
           lxor Char.code (Bytes.get mask (i mod 4)))))
    masked;
  ignore (Unix.write fd header 0 (Bytes.length header));
  ignore (Unix.write fd mask 0 4);
  ignore (Unix.write fd masked 0 (Bytes.length masked))

let read_text_frame fd : string option =
  let header = Bytes.create 2 in
  if not (read_exact fd header 0 2) then None
  else
    let opcode = Char.code (Bytes.get header 0) land 0x0f in
    let masked = Char.code (Bytes.get header 1) land 0x80 <> 0 in
    let len0 = Char.code (Bytes.get header 1) land 0x7f in
    let len =
      if len0 < 126 then len0
      else if len0 = 126 then begin
        let ext = Bytes.create 2 in
        if read_exact fd ext 0 2 then
          (Char.code (Bytes.get ext 0) lsl 8)
          lor Char.code (Bytes.get ext 1)
        else -1
      end
      else begin
        let ext = Bytes.create 8 in
        if read_exact fd ext 0 8 then
          let acc = ref 0 in
          Bytes.iter
            (fun c -> acc := (!acc lsl 8) lor Char.code c)
            ext;
          !acc
        else -1
      end
    in
    if len < 0 then None
    else
      let mask =
        if masked then begin
          let m = Bytes.create 4 in
          if read_exact fd m 0 4 then Some m else None
        end
        else Some (Bytes.create 0)
      in
      match mask with
      | None -> None
      | Some mask ->
          let payload = Bytes.create len in
          if len > 0 && not (read_exact fd payload 0 len) then None
          else begin
            if masked then
              Bytes.iteri
                (fun i c ->
                  Bytes.set payload i
                    (Char.chr
                       (Char.code c
                       lxor Char.code (Bytes.get mask (i mod 4)))))
                payload;
            if opcode = 1 || opcode = 2 then
              Some (Bytes.to_string payload)
            else None
          end

type probe_error =
  | Connect_failed of string (* OS error wording *)
  | Probe_failed of string

let os_error_wording = function
  | Unix.ENOENT -> "No such file or directory (os error 2)"
  | Unix.ECONNREFUSED -> "Connection refused (os error 111)"
  | Unix.EACCES -> "Permission denied (os error 13)"
  | Unix.ENAMETOOLONG -> "File name too long (os error 36)"
  | err -> Unix.error_message err

let parse_version_from_user_agent user_agent =
  match String.index_opt user_agent '/' with
  | None -> Error "app-server user-agent omitted version separator"
  | Some i ->
      let rest =
        String.sub user_agent (i + 1)
          (String.length user_agent - i - 1)
      in
      let version =
        match String.index_opt rest ' ' with
        | Some j -> String.sub rest 0 j
        | None -> rest
      in
      if version = "" then
        Error "app-server user-agent omitted version"
      else Ok version

(* client::probe: connect, ws upgrade ws://localhost/,
   initialize id 1, initialized notification, close. *)
let probe ~cli_version socket : (string, probe_error) result =
  let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 2.0;
  Unix.setsockopt_float fd Unix.SO_SNDTIMEO 2.0;
  let finish result =
    (try Unix.close fd with _ -> ());
    result
  in
  match connect_unix fd socket with
  | Error err ->
      finish (Error (Connect_failed (os_error_wording err)))
  | Ok () -> (
      let key =
        base64_encode
          (String.init 16 (fun i -> Char.chr (0x41 + i)))
      in
      write_all fd
        (Printf.sprintf
           "GET / HTTP/1.1\r\nHost: localhost\r\nUpgrade: \
            websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \
            %s\r\nSec-WebSocket-Version: 13\r\n\r\n"
           key);
      (* read upgrade response headers *)
      let buf = Buffer.create 512 in
      let byte = Bytes.create 1 in
      let rec read_headers () =
        let contents = Buffer.contents buf in
        if
          String.length contents >= 4
          && String.sub contents (String.length contents - 4) 4
             = "\r\n\r\n"
        then contents
        else if Buffer.length buf > 16384 then contents
        else
          match Unix.read fd byte 0 1 with
          | 0 -> contents
          | _ ->
              Buffer.add_bytes buf byte;
              read_headers ()
          | exception Unix.Unix_error _ -> contents
      in
      let headers = read_headers () in
      if
        not
          (String.length headers >= 12
          && String.sub headers 9 3 = "101")
      then
        finish
          (Error
             (Probe_failed
                (Printf.sprintf "failed to upgrade %s" socket)))
      else begin
        let initialize =
          J.to_string
            (J.Object
               [
                 ("id", J.int 1);
                 ("method", J.String "initialize");
                 ( "params",
                   J.Object
                     [
                       ( "clientInfo",
                         J.Object
                           [
                             ( "name",
                               J.String "codex_app_server_daemon" );
                             ( "title",
                               J.String "Codex App Server Daemon" );
                             ("version", J.String cli_version);
                           ] );
                     ] );
               ])
        in
        send_text_frame fd initialize;
        let rec await_response () =
          match read_text_frame fd with
          | None ->
              Error
                (Probe_failed
                   "app-server closed the control socket")
          | Some payload -> (
              match J.parse payload with
              | Ok json when J.find "id" json = Some (J.Number "1") -> (
                  match J.find "result" json with
                  | Some result -> (
                      match J.string_field "userAgent" result with
                      | Some user_agent -> (
                          match
                            parse_version_from_user_agent user_agent
                          with
                          | Ok version -> Ok version
                          | Error message ->
                              Error (Probe_failed message))
                      | None ->
                          Error
                            (Probe_failed
                               "failed to parse initialize response"))
                  | None ->
                      Error
                        (Probe_failed
                           "failed to parse initialize response"))
              | _ -> await_response ())
        in
        let result = await_response () in
        (match result with
        | Ok _ ->
            send_text_frame fd
              (J.to_string
                 (J.Object
                    [ ("method", J.String "initialized") ]))
        | Error _ -> ());
        finish result
      end)


(* ---------- control-socket RPC (client.rs, remote_control_client.rs) ---------- *)

(* One websocket session: initialize (id 1, experimentalApi),
   initialized, then [request] (id 2).  Returns the result JSON
   or the JSON-RPC error object.  Legacy fallback: a -32602
   invalid-params reply retries without params. *)
let control_rpc ~cli_version ~wait_connecting socket method_name params =
  let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 10.0;
  Unix.setsockopt_float fd Unix.SO_SNDTIMEO 10.0;
  let finish result =
    (try Unix.close fd with _ -> ());
    result
  in
  match connect_unix fd socket with
  | Error err ->
      finish
        (Error
           (Printf.sprintf "failed to connect to %s\n\nCaused by:\n    %s"
              socket (os_error_wording err)))
  | Ok () -> (
      let key =
        base64_encode
          (String.init 16 (fun i -> Char.chr (0x41 + i)))
      in
      write_all fd
        (Printf.sprintf
           "GET / HTTP/1.1\r\nHost: localhost\r\nUpgrade: \
            websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \
            %s\r\nSec-WebSocket-Version: 13\r\n\r\n"
           key);
      let buf = Buffer.create 512 in
      let byte = Bytes.create 1 in
      let rec read_headers () =
        let contents = Buffer.contents buf in
        if
          String.length contents >= 4
          && String.sub contents (String.length contents - 4) 4
             = "\r\n\r\n"
        then contents
        else if Buffer.length buf > 16384 then contents
        else
          match Unix.read fd byte 0 1 with
          | 0 -> contents
          | _ ->
              Buffer.add_bytes buf byte;
              read_headers ()
          | exception Unix.Unix_error _ -> contents
      in
      let headers = read_headers () in
      if
        not
          (String.length headers >= 12
          && String.sub headers 9 3 = "101")
      then
        finish
          (Error (Printf.sprintf "failed to upgrade %s" socket))
      else begin
        let send_json json = send_text_frame fd (J.to_string json) in
        send_json
          (J.Object
             [
               ("id", J.int 1);
               ("method", J.String "initialize");
               ( "params",
                 J.Object
                   [
                     ( "clientInfo",
                       J.Object
                         [
                           ("name", J.String "codex_app_server_daemon");
                           ("title", J.String "Codex App Server Daemon");
                           ("version", J.String cli_version);
                         ] );
                     ( "capabilities",
                       J.Object
                         [ ("experimentalApi", J.Bool true) ] );
                   ] );
             ]);
        let rec await_id wanted =
          match read_text_frame fd with
          | None -> Error "app-server closed the control socket"
          | Some payload -> (
              match J.parse payload with
              | Ok json
                when J.find "id" json
                     = Some (J.Number (string_of_int wanted)) ->
                  Ok json
              | _ -> await_id wanted)
        in
        match await_id 1 with
        | Error _ as error -> finish error
        | Ok _ -> (
            send_json
              (J.Object [ ("method", J.String "initialized") ]);
            let request params =
              send_json
                (J.Object
                   ([
                      ("id", J.int 2);
                      ("method", J.String method_name);
                    ]
                   @
                   match params with
                   | Some value -> [ ("params", value) ]
                   | None -> []));
              await_id 2
            in
            let error_message error =
              match J.find "message" error with
              | Some (J.String message) -> message
              | _ -> J.to_string error
            in
            let error_code error =
              match J.find "code" error with
              | Some (J.Number n) -> int_of_string_opt n
              | _ -> None
            in
            (* enable: a connecting response waits up to 10s for
               remoteControl/status/changed; timeout returns the
               latest status with timedOut, a read error fails. *)
            let finish_result result =
              let status = J.string_field "status" result in
              if (not wait_connecting) || status <> Some "connecting"
              then finish (Ok result)
              else
                let deadline = Unix.gettimeofday () +. 10.0 in
                let rec wait latest =
                  let remaining = deadline -. Unix.gettimeofday () in
                  if remaining <= 0.0 then
                    finish
                      (Ok
                         (match latest with
                         | J.Object fields ->
                             J.Object
                               (fields
                               @ [ ("timedOut", J.Bool true) ])
                         | other -> other))
                  else begin
                    Unix.setsockopt_float fd Unix.SO_RCVTIMEO
                      remaining;
                    match read_text_frame fd with
                    | None ->
                        if Unix.gettimeofday () >= deadline then
                          wait latest
                        else
                          finish
                            (Error
                               "app-server closed the control socket")
                    | Some payload -> (
                        match J.parse payload with
                        | Ok json
                          when J.find "method" json
                               = Some
                                   (J.String
                                      "remoteControl/status/changed") -> (
                            match J.find "params" json with
                            | Some params ->
                                if
                                  J.string_field "status" params
                                  = Some "connecting"
                                then wait params
                                else finish (Ok params)
                            | None -> wait latest)
                        | _ -> wait latest)
                  end
                in
                wait result
            in
            let handle_response response =
              match J.find "error" response with
              | Some error -> `Error error
              | None -> (
                  match J.find "result" response with
                  | Some result -> `Result result
                  | None -> `Parse_failed)
            in
            match request params with
            | Error _ as error -> finish error
            | Ok response -> (
                match handle_response response with
                | `Result result -> finish_result result
                | `Parse_failed ->
                    finish
                      (Error
                         (Printf.sprintf "failed to parse %s response"
                            method_name))
                | `Error error ->
                    if error_code error = Some (-32602) && params <> None
                    then
                      match request None with
                      | Ok retry -> (
                          match handle_response retry with
                          | `Result result -> finish_result result
                          | `Parse_failed ->
                              finish
                                (Error
                                   (Printf.sprintf
                                      "failed to parse %s response"
                                      method_name))
                          | `Error retry_error ->
                              if error_code retry_error = Some (-32602)
                              then
                                finish
                                  (Error
                                     (Printf.sprintf
                                        "%s rejected legacy params"
                                        method_name))
                              else
                                finish
                                  (Error
                                     (Printf.sprintf "%s failed: %s"
                                        method_name
                                        (error_message retry_error))))
                      | Error _ as error -> finish error
                    else
                      finish
                        (Error
                           (Printf.sprintf "%s failed: %s" method_name
                              (error_message error)))))
      end)

(* remote_control_client enable/disable: ephemeral params;
   enable waits out a connecting status for up to 10s via
   remoteControl/status/changed notifications. *)
let remote_control_rpc ~cli_version socket enable =
  control_rpc ~cli_version ~wait_connecting:enable socket
    (if enable then "remoteControl/enable"
     else "remoteControl/disable")
    (Some (J.Object [ ("ephemeral", J.Bool true) ]))

(* client::request_shutdown (windows shutdown ack; the unix
   driver exposes it for completeness): ws /daemon/shutdown,
   the server replies with its pid, ack must match. *)
let request_shutdown socket pid =
  let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 35.0;
  let finish result =
    (try Unix.close fd with _ -> ());
    result
  in
  match connect_unix fd socket with
  | Error err -> finish (Error (os_error_wording err))
  | Ok () ->
      let key =
        base64_encode
          (String.init 16 (fun i -> Char.chr (0x41 + i)))
      in
      write_all fd
        (Printf.sprintf
           "GET /daemon/shutdown HTTP/1.1\r\nHost: \
            localhost\r\nUpgrade: websocket\r\nConnection: \
            Upgrade\r\nSec-WebSocket-Key: %s\r\n\
            Sec-WebSocket-Version: 13\r\n\r\n"
           key);
      let buf = Buffer.create 512 in
      let byte = Bytes.create 1 in
      let rec read_headers () =
        let contents = Buffer.contents buf in
        if
          String.length contents >= 4
          && String.sub contents (String.length contents - 4) 4
             = "\r\n\r\n"
        then contents
        else if Buffer.length buf > 16384 then contents
        else
          match Unix.read fd byte 0 1 with
          | 0 -> contents
          | _ ->
              Buffer.add_bytes buf byte;
              read_headers ()
          | exception Unix.Unix_error _ -> contents
      in
      let headers = read_headers () in
      if
        not
          (String.length headers >= 12
          && String.sub headers 9 3 = "101")
      then
        finish
          (Error "shutdown socket closed without acknowledgment")
      else
        match read_text_frame fd with
        | None ->
            finish
              (Error
                 "shutdown socket closed without acknowledgment")
        | Some payload ->
            if String.trim payload = string_of_int pid then
              finish (Ok ())
            else
              finish
                (Error
                   (Printf.sprintf
                      "shutdown acknowledgment did not match the \
                       managed process %d"
                      pid))

