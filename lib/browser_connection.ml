(* Browser plugin server-side connection registry: a 1:1 semantic port of
   opencode v2.6.6 packages/plugin-browser/src/{machine,connection,tunnel,
   tunnel-machine}.ts (control/state/command/outcome shapes from rpc.ts).

   The desktop app holds CDP; this side owns, per session, one attachment
   (attaching -> attached -> revoking), its tab inventory, pending commands
   dispatched to the desktop over the [control] event channel, and the
   legacy per-attachment TCP tunnel pool.

   This module deliberately does not depend on the (not yet written)
   browser_rpc.ml: actions, state, commands and outcomes travel as
   [Json.t], schema validation is injected as callbacks to [make], and
   control events leave through the injected [publish] callback.

   Threading model: one registry [Mutex] guards all attachment state
   (the original serializes machine transitions + effects with a
   semaphore). Control events are additionally serialized through a
   publish mutex so [attached] always precedes any [command] of that
   attachment, as in the original. Permission grant/revoke callbacks are
   serialized through a sync mutex, mirroring the original's one
   permission sync in flight per session (here: globally, see notes).
   Callbacks ([publish], [grant], [revoke], validators) must not reenter
   [attach]/[detach]/[request] on the same registry. *)

(* --- constants (machine.ts / tunnel-machine.ts / rpc.ts) --- *)

let protocol_version = 4
let request_timeout_ms = 60_000
let permission_sync_timeout_ms = 10_000
let max_tunnels = 64
let tunnel_chunk_bytes = 64 * 1024
let tunnel_connect_timeout_s = 10.0

(* --- errors --- *)

(** [code] is the machine-readable code the original puts in tool-error
    metadata / message prefix ([browser.<code>] ...), or ["unavailable"]
    for the RPC-layer errors of rpc.ts's [errors] map. [message] is the
    full original wording. *)
type error = { code : string; message : string }

let unavailable message = { code = "unavailable"; message }

let not_attached_error =
  {
    code = "not_attached";
    message =
      "[browser.not_attached] No browser is attached to this session. It \
       attaches when the session is open in the OpenCode desktop app. No \
       action ran. Continue without the browser; retry only after it \
       attaches.";
  }

let still_connecting_error =
  {
    code = "not_attached";
    message =
      "[browser.not_attached] The desktop browser is still connecting to \
       this session. No action ran. Retry only after it attaches.";
  }

let disconnected_before_dispatch_error =
  {
    code = "disconnected";
    message =
      "[browser.disconnected] The desktop app disconnected before this \
       action was sent; no action ran. Call browser.tabs.list({}) to check \
       whether it has reconnected before you try again.";
  }

let disconnected_after_dispatch_error =
  {
    code = "disconnected";
    message =
      "[browser.disconnected] The desktop app disconnected while this \
       action ran; the action may already have run. Once \
       browser.tabs.list({}) succeeds again, inspect the tab with \
       browser.snapshot({tabID}) before you repeat a click, submission, \
       upload, or evaluation.";
  }

let dispatch_failed_error action_type =
  {
    code = "dispatch_failed";
    message =
      Printf.sprintf
        "Could not dispatch browser.%s. Check the desktop connection and \
         call browser.tabs.list({}) before deciding whether to retry."
        action_type;
  }

let timed_out_error action_type timeout_ms =
  let seconds =
    if timeout_ms mod 1000 = 0 then string_of_int (timeout_ms / 1000)
    else Printf.sprintf "%g" (float_of_int timeout_ms /. 1000.)
  in
  {
    code = "timeout";
    message =
      Printf.sprintf
        "[browser.timeout] browser.%s did not finish within %s seconds; \
         its outcome is unknown. Check the desktop connection, call \
         browser.tabs.list({}), and inspect the tab or \
         browser.files.list({tabID}) for completed work. Do not blindly \
         repeat a mutating action or start another recording."
        action_type seconds;
  }

(* --- small local helpers (no shared uuid/base64 module exists in lib/;
   each module carries its own copy, cf. claude_agent_proc.ml,
   catalog_fetch.ml) --- *)

let uuid_counter = ref 0
let uuid_mutex = Mutex.create ()

let uuid () =
  let bytes = Bytes.create 16 in
  let filled =
    try
      let ic = open_in_bin "/dev/urandom" in
      (try really_input ic bytes 0 16 with End_of_file -> ());
      close_in_noerr ic;
      true
    with Sys_error _ -> false
  in
  if not filled then begin
    Mutex.lock uuid_mutex;
    incr uuid_counter;
    let seed =
      (Unix.getpid () lsl 20)
      lxor int_of_float (Unix.gettimeofday () *. 1_000_000.)
      lxor (!uuid_counter * 0x9e3779b9)
    in
    Mutex.unlock uuid_mutex;
    let state = ref seed in
    for i = 0 to 15 do
      state := (!state * 1103515245) + 12345;
      Bytes.set bytes i (Char.chr ((!state lsr 16) land 0xff))
    done
  end;
  Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x40));
  Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  let hex i = Printf.sprintf "%02x" (Char.code (Bytes.get bytes i)) in
  String.concat ""
    [
      hex 0; hex 1; hex 2; hex 3; "-"; hex 4; hex 5; "-"; hex 6; hex 7; "-";
      hex 8; hex 9; "-"; hex 10; hex 11; hex 12; hex 13; hex 14; hex 15;
    ]

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode text =
  let length = String.length text in
  let buf = Buffer.create ((length + 2) / 3 * 4) in
  let rec loop i =
    if i < length then begin
      let a = Char.code text.[i] in
      let b = if i + 1 < length then Char.code text.[i + 1] else 0 in
      let c = if i + 2 < length then Char.code text.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < length then
           base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < length then base64_alphabet.[c land 63] else '=');
      loop (i + 3)
    end
  in
  loop 0;
  Buffer.contents buf

let base64_decode text =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | '=' -> -1
    | _ -> -2
  in
  (* Whitespace is skipped, as Node's Buffer base64 decoding does. *)
  let clean = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      match c with ' ' | '\t' | '\n' | '\r' -> () | _ -> Buffer.add_char clean c)
    text;
  let text = Buffer.contents clean in
  let length = String.length text in
  if length mod 4 <> 0 then None
  else
    let buf = Buffer.create (length / 4 * 3) in
    let rec loop i =
      if i >= length then Some (Buffer.contents buf)
      else
        let a = value text.[i] and b = value text.[i + 1] in
        let c = value text.[i + 2] and d = value text.[i + 3] in
        if a < 0 || b < 0 || c = -2 || d = -2 then None
        else if c = -1 && d <> -1 then None
        else if (c = -1 || d = -1) && i + 4 <> length then None
        else begin
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          if c >= 0 then
            Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if c >= 0 && d >= 0 then
            Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
          loop (i + 4)
        end
    in
    loop 0

let with_lock mutex f =
  Mutex.lock mutex;
  match f () with
  | result ->
      Mutex.unlock mutex;
      result
  | exception exn ->
      Mutex.unlock mutex;
      raise exn

let json_string_field name json =
  match Json.find name json with Some value -> Json.as_string value | None -> None

(* --- registry state (machine.ts SessionState) --- *)

type status = Attaching | Attached | Revoking

(** The [attach] call's handle: the original's [closed] Deferred. The
    caller blocks in [wait_attach] until the attachment ends. *)
type handle = {
  handle_session_id : string;
  handle_connection_id : string;
  mutable handle_attempt : int;
  handle_mutex : Mutex.t;
  handle_condition : Condition.t;
  mutable handle_outcome : [ `Closed | `Replaced ] option;
}

type pending = {
  request_id : string;
  command : Json.t;
  action_type : string;
  mutable settlement : (Json.t, error) result option;
  mutable cancelled : bool;
  mutable waiter_done : bool;
  wake_r : Unix.file_descr;
  wake_w : Unix.file_descr;
}

type tunnel_status = Tunnel_connecting | Tunnel_open

type tunnel = {
  tunnel_id : string;
  mutable tunnel_status : tunnel_status;
  mutable fd : Unix.file_descr option;
  mutable reading : bool;
  mutable writing : bool;
  mutable read_ended : bool;
  mutable write_ended : bool;
  mutable socket_error : string option;
  (* Evicted from the pool; the fd is shut down at once and closed once
     no read/write is in flight on it (closing under a blocked reader
     would risk fd-reuse aliasing). *)
  mutable evicted : bool;
  mutable active_ops : int;
  read_buffer : Bytes.t;
}

type attachment = {
  session_id : string;
  connection_id : string;
  mutable attempt : int;
  mutable status : status;
  mutable browser_state : Json.t;
  pending : (string, pending) Hashtbl.t;
  tunnels : (string, tunnel) Hashtbl.t;
  mutable tunnels_disposed : bool;
  mutable grant_in_flight : bool;
  mutable deleted : bool;
  handle : handle;
}

type t = {
  mutex : Mutex.t;
  publish_mutex : Mutex.t;
  sync_mutex : Mutex.t;
  publish : session_id:string -> Json.t -> unit;
  validate_state : Json.t -> bool;
  validate_action : Json.t -> bool;
  grant : session_id:string -> connection_id:string -> bool;
  revoke : session_id:string -> connection_id:string -> unit;
  sessions : (string, attachment) Hashtbl.t;
  mutable next_attempt : int;
  mutable disposed : bool;
}

let empty_browser_state =
  Json.Object [ ("tabs", Json.Array []); ("focusedTabID", Json.Null) ]

let default_validate_state json =
  match (Json.find "tabs" json, Json.find "focusedTabID" json) with
  | Some (Json.Array _), Some (Json.Null | Json.String _) -> true
  | _ -> false

let default_validate_action json =
  match json_string_field "type" json with Some _ -> true | None -> false

let make ~publish ?validate_state ?validate_action ?grant ?revoke () =
  {
    mutex = Mutex.create ();
    publish_mutex = Mutex.create ();
    sync_mutex = Mutex.create ();
    publish;
    validate_state = Option.value validate_state ~default:default_validate_state;
    validate_action =
      Option.value validate_action ~default:default_validate_action;
    grant = Option.value grant ~default:(fun ~session_id:_ ~connection_id:_ -> true);
    revoke =
      Option.value revoke ~default:(fun ~session_id:_ ~connection_id:_ -> ());
    sessions = Hashtbl.create 16;
    next_attempt = 1;
    disposed = false;
  }

(* --- control events (rpc.ts Control) --- *)

let control_attached connection_id =
  Json.Object
    [
      ("type", Json.String "attached");
      ("connectionID", Json.String connection_id);
      ("version", Json.Number (string_of_int protocol_version));
    ]

let control_command connection_id request_id =
  Json.Object
    [
      ("type", Json.String "command");
      ("connectionID", Json.String connection_id);
      ("requestID", Json.String request_id);
    ]

let control_cancel connection_id request_id =
  Json.Object
    [
      ("type", Json.String "cancel");
      ("connectionID", Json.String connection_id);
      ("requestID", Json.String request_id);
    ]

(** Emit one control event, serialized against every other. A raising
    [publish] is reported to the caller: the original turns a failed
    [command] dispatch into a request settlement and only logs failures
    of [attached]/[cancel]. *)
let publish_control t ~session_id control =
  with_lock t.publish_mutex (fun () ->
      try
        t.publish ~session_id control;
        Ok ()
      with exn -> Error exn)

let publish_control_ignore t ~session_id control =
  ignore (publish_control t ~session_id control)

(* --- internal effect helpers; [*_locked] need [t.mutex] held --- *)

let settle_locked (pending : pending) settlement =
  if pending.settlement = None && not pending.cancelled then begin
    pending.settlement <- Some settlement;
    if not pending.waiter_done then
      try ignore (Unix.write pending.wake_w (Bytes.of_string "!") 0 1)
      with Unix.Unix_error _ -> ()
  end

(** machine.ts failPending: every pending request of a closing attachment
    settles disconnected-after-dispatch. *)
let fail_pending_locked att =
  Hashtbl.iter
    (fun _ pending ->
      settle_locked pending (Error disconnected_after_dispatch_error))
    att.pending;
  Hashtbl.clear att.pending

let close_handle handle outcome =
  with_lock handle.handle_mutex (fun () ->
      if handle.handle_outcome = None then begin
        handle.handle_outcome <- Some outcome;
        Condition.broadcast handle.handle_condition
      end)

(** Evict one tunnel (tunnel-machine.ts): shut its socket down now so a
    blocked reader/writer wakes; close the fd once no op is in flight.
    Returns fds to shut down / close after unlocking. *)
let evict_tunnel_locked att tunnel =
  Hashtbl.remove att.tunnels tunnel.tunnel_id;
  if tunnel.evicted then ([], [])
  else begin
    tunnel.evicted <- true;
    match tunnel.fd with
    | None -> ([], [])
    | Some fd ->
        if tunnel.active_ops = 0 then begin
          tunnel.fd <- None;
          ([ fd ], [ fd ])
        end
        else ([ fd ], [])
  end

let dispose_tunnels_locked att =
  att.tunnels_disposed <- true;
  let shutdowns = ref [] and closes = ref [] in
  let tunnels = Hashtbl.fold (fun _ tunnel acc -> tunnel :: acc) att.tunnels [] in
  List.iter
    (fun tunnel ->
      let s, c = evict_tunnel_locked att tunnel in
      shutdowns := s @ !shutdowns;
      closes := c @ !closes)
    tunnels;
  Hashtbl.clear att.tunnels;
  (!shutdowns, !closes)

let run_fd_effects (shutdowns, closes) =
  List.iter
    (fun fd -> try Unix.shutdown fd Unix.SHUTDOWN_ALL with Unix.Unix_error _ -> ())
    shutdowns;
  List.iter (fun fd -> try Unix.close fd with Unix.Unix_error _ -> ()) closes

(** End an op on a tunnel; closes the fd if the tunnel was evicted while
    the op ran. Returns fd effects to run after unlocking. *)
let tunnel_op_done_locked tunnel =
  tunnel.active_ops <- tunnel.active_ops - 1;
  if tunnel.evicted && tunnel.active_ops = 0 then
    match tunnel.fd with
    | Some fd ->
        tunnel.fd <- None;
        ([], [ fd ])
    | None -> ([], [])
  else ([], [])

let run_revoke t att =
  with_lock t.sync_mutex (fun () ->
      try t.revoke ~session_id:att.session_id ~connection_id:att.connection_id
      with _ -> ())

let remove_if_current t att =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions att.session_id with
      | Some current when current == att ->
          Hashtbl.remove t.sessions att.session_id
      | _ -> ())

(* --- attach / detach --- *)

let make_handle ~session_id ~connection_id =
  {
    handle_session_id = session_id;
    handle_connection_id = connection_id;
    handle_attempt = 0;
    handle_mutex = Mutex.create ();
    handle_condition = Condition.create ();
    handle_outcome = None;
  }

let handle_attempt handle = handle.handle_attempt
let handle_session_id handle = handle.handle_session_id
let handle_connection_id handle = handle.handle_connection_id

(** Block until this attachment ends: [`Closed] when the desktop
    detached / the session moved or was deleted / the registry was
    disposed, [`Replaced] when a newer attach preempted it. *)
let wait_attach handle =
  with_lock handle.handle_mutex (fun () ->
      let rec loop () =
        match handle.handle_outcome with
        | Some outcome -> outcome
        | None ->
            Condition.wait handle.handle_condition handle.handle_mutex;
            loop ()
      in
      loop ())

(** machine.ts attach.started + permissions sync + attached handshake.
    A new attach preempts the session's previous attachment whatever its
    status: its pending requests fail disconnected and its [wait_attach]
    returns [`Replaced]. The grant callback runs (serialized) while the
    attachment is [Attaching]; on success the attachment becomes
    [Attached] and the [attached] control event is published. A failed
    grant revokes and returns [Error unavailable] ("Browser permissions
    could not be granted."). If this attach was itself preempted or
    detached while the grant ran, [Ok handle] is returned and
    [wait_attach] reports how it ended. *)
let attach t ~session_id ~connection_id ~version =
  if version <> protocol_version then
    (* rpc.ts pins attach input version to the literal 4; the rejection
       happens at the schema layer, so this wording is ours. *)
    Error (unavailable "Unsupported browser protocol version.")
  else
    let handle = make_handle ~session_id ~connection_id in
    let att =
      {
        session_id;
        connection_id;
        attempt = 0;
        status = Attaching;
        browser_state = empty_browser_state;
        pending = Hashtbl.create 8;
        tunnels = Hashtbl.create 8;
        tunnels_disposed = false;
        grant_in_flight = true;
        deleted = false;
        handle;
      }
    in
    let registered =
      with_lock t.mutex (fun () ->
          if t.disposed then None
          else begin
            att.attempt <- t.next_attempt;
            handle.handle_attempt <- t.next_attempt;
            t.next_attempt <- t.next_attempt + 1;
            let old = Hashtbl.find_opt t.sessions session_id in
            Hashtbl.replace t.sessions session_id att;
            let effects =
              match old with
              | None -> None
              | Some old ->
                  fail_pending_locked old;
                  Some (old, dispose_tunnels_locked old)
            in
            Some effects
          end)
    in
    match registered with
    | None -> Error (unavailable "Browser is unavailable.")
    | Some old_effects ->
        (match old_effects with
        | Some (old, fd_effects) ->
            run_fd_effects fd_effects;
            close_handle old.handle `Replaced
        | None -> ());
        let granted =
          with_lock t.sync_mutex (fun () ->
              try t.grant ~session_id ~connection_id with _ -> false)
        in
        let outcome =
          if granted then
            (* Flip to Attached and publish the handshake under the
               publish mutex, so no command of this attachment can
               overtake its [attached] event (the original's transition
               lock gives the same order). *)
            with_lock t.publish_mutex (fun () ->
                let flipped =
                  with_lock t.mutex (fun () ->
                      att.grant_in_flight <- false;
                      let current =
                        match Hashtbl.find_opt t.sessions session_id with
                        | Some current -> current == att
                        | None -> false
                      in
                      if current && att.status = Attaching then begin
                        att.status <- Attached;
                        `Attached
                      end
                      else if current && att.status = Revoking then
                        `Revoke_after_grant
                      else `Superseded)
                in
                (match flipped with
                | `Attached ->
                    (try t.publish ~session_id (control_attached connection_id)
                     with _ -> ())
                | `Revoke_after_grant | `Superseded -> ());
                flipped)
          else
            with_lock t.mutex (fun () ->
                att.grant_in_flight <- false;
                let current =
                  match Hashtbl.find_opt t.sessions session_id with
                  | Some current -> current == att
                  | None -> false
                in
                if current && att.status = Attaching then begin
                  att.status <- Revoking;
                  `Grant_failed (dispose_tunnels_locked att)
                end
                else if current && att.status = Revoking then
                  `Revoke_after_grant
                else `Superseded)
        in
        (match outcome with
        | `Attached -> Ok handle
        | `Grant_failed fd_effects ->
            run_fd_effects fd_effects;
            close_handle handle `Closed;
            if not att.deleted then run_revoke t att;
            remove_if_current t att;
            Error (unavailable "Browser permissions could not be granted.")
        | `Revoke_after_grant ->
            if not att.deleted then run_revoke t att;
            remove_if_current t att;
            Ok handle
        | `Superseded -> Ok handle)

(** Shared close path for detach / session.moved: pending requests fail
    disconnected, tunnels are destroyed, [wait_attach] returns [`Closed],
    then the grant is revoked. If the grant is still in flight the
    revoking entry stays until it settles and the attach thread revokes.
    Returns whether a live attachment was closed. *)
let close_attachment_internal t att =
  let fd_effects, grant_in_flight =
    with_lock t.mutex (fun () ->
        att.status <- Revoking;
        fail_pending_locked att;
        (dispose_tunnels_locked att, att.grant_in_flight))
  in
  run_fd_effects fd_effects;
  close_handle att.handle `Closed;
  if not grant_in_flight then begin
    if not att.deleted then run_revoke t att;
    remove_if_current t att
  end

let detach t ~session_id ~connection_id =
  let att =
    with_lock t.mutex (fun () ->
        match Hashtbl.find_opt t.sessions session_id with
        | Some att
          when att.connection_id = connection_id && att.status <> Revoking ->
            Some att
        | _ -> None)
  in
  match att with
  | None -> false
  | Some att ->
      close_attachment_internal t att;
      true

let close_attachment = detach

let session_moved t ~session_id =
  let att =
    with_lock t.mutex (fun () ->
        match Hashtbl.find_opt t.sessions session_id with
        | Some att when att.status <> Revoking -> Some att
        | _ -> None)
  in
  match att with None -> () | Some att -> close_attachment_internal t att

let session_deleted t ~session_id =
  let action =
    with_lock t.mutex (fun () ->
        match Hashtbl.find_opt t.sessions session_id with
        | None -> None
        | Some att ->
            att.deleted <- true;
            if att.status = Attached then begin
              (* The grant went with the session: no revoke. *)
              Hashtbl.remove t.sessions session_id;
              fail_pending_locked att;
              Some (att, dispose_tunnels_locked att)
            end
            else if att.status = Attaching then begin
              att.status <- Revoking;
              fail_pending_locked att;
              Some (att, dispose_tunnels_locked att)
            end
            else None)
  in
  match action with
  | None -> ()
  | Some (att, fd_effects) ->
      run_fd_effects fd_effects;
      close_handle att.handle `Closed
(* An attaching session's grant thread observes [deleted] and removes
   the revoking entry without revoking. *)

(** machine.ts disposed: every attachment closes; attached ones revoke.
    Attaching ones finish through their grant thread. Later attaches are
    refused. Unlike the original this does not wait for revokes to drain. *)
let dispose t =
  let closing =
    with_lock t.mutex (fun () ->
        if t.disposed then []
        else begin
          t.disposed <- true;
          Hashtbl.fold
            (fun _ att acc ->
              if att.status = Revoking then acc
              else begin
                let was_attached = att.status = Attached in
                att.status <- Revoking;
                fail_pending_locked att;
                (att, was_attached, dispose_tunnels_locked att) :: acc
              end)
            t.sessions []
        end)
  in
  List.iter
    (fun (att, was_attached, fd_effects) ->
      run_fd_effects fd_effects;
      close_handle att.handle `Closed;
      if was_attached && not att.grant_in_flight then begin
        run_revoke t att;
        remove_if_current t att
      end)
    closing

(* --- tab inventory (rpc.ts state) --- *)

(** connection.ts state RPC: only the current attached connection may
    publish; anything else is [unavailable] "Browser is unavailable.".
    Returns the ack. *)
let publish_state t ~session_id ~connection_id state_json =
  if not (t.validate_state state_json) then
    Error (unavailable "Invalid browser state.")
  else
    with_lock t.mutex (fun () ->
        match Hashtbl.find_opt t.sessions session_id with
        | Some att when att.status = Attached && att.connection_id = connection_id
          ->
            att.browser_state <- state_json;
            Ok ()
        | _ -> Error (unavailable "Browser is unavailable."))

let tabs_of t ~session_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att when att.status = Attached -> (
          match Json.find "tabs" att.browser_state with
          | Some (Json.Array tabs) -> tabs
          | _ -> [])
      | _ -> [])

let focused t ~session_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att when att.status = Attached ->
          json_string_field "focusedTabID" att.browser_state
      | _ -> None)

let state_of t ~session_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att when att.status = Attached -> Some att.browser_state
      | _ -> None)

let status_of t ~session_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att -> Some att.status
      | None -> None)

let is_attached t ~session_id =
  match status_of t ~session_id with Some Attached -> true | _ -> false

(** machine.ts selectConnection: the attached connection and its tabs, or
    the error a tool call returns while it has none. *)
let select_connection t ~session_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att when att.status = Attached ->
          let tabs =
            match Json.find "tabs" att.browser_state with
            | Some (Json.Array tabs) -> tabs
            | _ -> []
          in
          Ok (att.connection_id, tabs)
      | Some att when att.status = Attaching -> Error still_connecting_error
      | _ -> Error not_attached_error)

let tab_unavailable_error tab_id tabs =
  let listed =
    tabs
    |> List.filteri (fun i _ -> i < 10)
    |> List.map (fun tab ->
           let id = Option.value (json_string_field "id" tab) ~default:"" in
           let url = Option.value (json_string_field "url" tab) ~default:"" in
           let url =
             if String.length url > 100 then String.sub url 0 100 ^ "…" else url
           in
           Printf.sprintf "%s (%s)" id url)
  in
  let more =
    if List.length tabs > List.length listed then
      Printf.sprintf ", and %d more from browser.tabs.list({})"
        (List.length tabs - List.length listed)
    else ""
  in
  {
    code = "tab_unavailable";
    message =
      Printf.sprintf
        "[browser.tab_unavailable] No open tab in this session has the ID \
         %s; it was closed or came from another session. %s%s. Never use a \
         request ID, file ID, or element ref as a tabID."
        tab_id
        (if listed = [] then
           "This session has no open tabs. Open one with \
            browser.tabs.open({ url })"
         else
           Printf.sprintf "Open tabs: %s%s. Use one of these IDs"
             (String.concat ", " listed) more)
        "";
  }

(** machine.ts selectTarget: the attachment and tab an action targets. *)
let select_target t ~session_id ~action_json =
  match select_connection t ~session_id with
  | Error _ as error -> error
  | Ok (connection_id, tabs) -> (
      match json_string_field "tabID" action_json with
      | None -> Ok (connection_id, None)
      | Some tab_id -> (
          match
            List.find_opt
              (fun tab -> json_string_field "id" tab = Some tab_id)
              tabs
          with
          | Some tab -> Ok (connection_id, Some tab)
          | None -> Error (tab_unavailable_error tab_id tabs)))

(* --- commands (connection.ts request / command / result RPCs) --- *)

let build_command ~action_json ~generation ~files ~inspect ~target =
  let fields = [ ("action", action_json) ] in
  let fields =
    match generation with
    | Some generation ->
        fields @ [ ("generation", Json.Number (string_of_int generation)) ]
    | None -> fields
  in
  let fields = fields @ [ ("files", files) ] in
  let fields =
    if inspect then fields @ [ ("inspect", Json.Bool true) ] else fields
  in
  let fields =
    match target with Some target -> fields @ [ ("target", target) ] | None -> fields
  in
  Json.Object fields

(** Dispatch one action to the session's attached desktop and block for
    its result. [connection_id], when given, pins the request to the
    attachment the caller selected (machine.ts selectTarget): if it has
    since closed or been replaced, nothing runs and the error is
    disconnected-before-dispatch. Without it the current attachment is
    used; no attachment is [not_attached], a still-attaching one is the
    still-connecting error. On timeout (default 60 s) a [cancel] control
    is published and the timeout error returns. *)
let request t ~session_id ?connection_id ~action_json ?generation
    ?(files = Json.Array []) ?(inspect = false) ?target
    ?(timeout_ms = request_timeout_ms) () =
  if not (t.validate_action action_json) then
    Error (unavailable "Invalid browser action.")
  else
    let action_type =
      Option.value (json_string_field "type" action_json) ~default:""
    in
    let started =
      with_lock t.mutex (fun () ->
          match Hashtbl.find_opt t.sessions session_id with
          | Some att when att.status = Attached ->
              if
                match connection_id with
                | Some pinned -> pinned <> att.connection_id
                | None -> false
              then Error disconnected_before_dispatch_error
              else begin
                let request_id = uuid () in
                let wake_r, wake_w = Unix.pipe () in
                Unix.set_close_on_exec wake_r;
                Unix.set_close_on_exec wake_w;
                Unix.set_nonblock wake_w;
                let pending =
                  {
                    request_id;
                    command =
                      build_command ~action_json ~generation ~files ~inspect
                        ~target;
                    action_type;
                    settlement = None;
                    cancelled = false;
                    waiter_done = false;
                    wake_r;
                    wake_w;
                  }
                in
                Hashtbl.replace att.pending request_id pending;
                Ok (att, pending)
              end
          | Some att when att.status = Attaching -> Error still_connecting_error
          | _ -> Error not_attached_error)
    in
    match started with
    | Error _ as error -> error
    | Ok (att, pending) ->
        let finish settlement =
          with_lock t.mutex (fun () -> pending.waiter_done <- true);
          (try Unix.close pending.wake_r with Unix.Unix_error _ -> ());
          (try Unix.close pending.wake_w with Unix.Unix_error _ -> ());
          settlement
        in
        (match
           publish_control t ~session_id
             (control_command att.connection_id pending.request_id)
         with
        | Error _ ->
            (* request.dispatch-failed, unless a result raced in first. *)
            let settlement =
              with_lock t.mutex (fun () ->
                  Hashtbl.remove att.pending pending.request_id;
                  match pending.settlement with
                  | Some settlement -> settlement
                  | None -> Error (dispatch_failed_error action_type))
            in
            finish settlement
        | Ok () ->
            let deadline =
              Unix.gettimeofday () +. (float_of_int timeout_ms /. 1000.)
            in
            let rec wait () =
              let settled =
                with_lock t.mutex (fun () -> pending.settlement)
              in
              match settled with
              | Some settlement -> finish settlement
              | None ->
                  let remaining = deadline -. Unix.gettimeofday () in
                  if remaining <= 0. then begin
                    (* request.timed-out: settle first, then cancel. A
                       request already cancelled by [cancel_request] is
                       gone from pending and gets no second cancel; its
                       waiter still ends here, at the deadline. *)
                    let settlement, publish_cancel =
                      with_lock t.mutex (fun () ->
                          match pending.settlement with
                          | Some settlement -> (settlement, false)
                          | None ->
                              Hashtbl.remove att.pending pending.request_id;
                              ( Error (timed_out_error action_type timeout_ms),
                                not pending.cancelled ))
                    in
                    if publish_cancel then
                      publish_control_ignore t ~session_id
                        (control_cancel att.connection_id pending.request_id);
                    finish settlement
                  end
                  else begin
                    (try
                       ignore (Unix.select [ pending.wake_r ] [] [] remaining)
                     with Unix.Unix_error (Unix.EINTR, _, _) -> ());
                    wait ()
                  end
            in
            wait ())

(** machine.ts request.cancelled: the interrupted caller no longer
    waits; only the desktop needs to stop. The pending entry is removed
    (a late result is ignored) and a [cancel] control is published, but
    the blocked [request] waiter is not settled: it ends at its own
    deadline with the timeout error and no second cancel. Returns
    whether a pending request was cancelled. *)
let cancel_request t ~session_id ~request_id =
  let cancelled =
    with_lock t.mutex (fun () ->
        match Hashtbl.find_opt t.sessions session_id with
        | Some att -> (
            match Hashtbl.find_opt att.pending request_id with
            | Some pending ->
                Hashtbl.remove att.pending request_id;
                pending.cancelled <- true;
                Some att.connection_id
            | None -> None)
        | None -> None)
  in
  match cancelled with
  | None -> false
  | Some connection_id ->
      publish_control_ignore t ~session_id
        (control_cancel connection_id request_id);
      true

(** connection.ts command RPC: the desktop pulls the dispatched command
    ({action, generation?, files, inspect?, target?}). [None] is the
    original's unavailable "Browser request is no longer available.". *)
let pull_command t ~session_id ~connection_id ~request_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att when att.status = Attached && att.connection_id = connection_id
        -> (
          match Hashtbl.find_opt att.pending request_id with
          | Some pending -> Some pending.command
          | None -> None)
      | _ -> None)

(** connection.ts result RPC: settle a pending request from the desktop's
    outcome ({type:"success",result} | {type:"failure",code,message}).
    Unknown, expired or malformed outcomes are ignored ([false]). *)
let submit_result t ~session_id ~connection_id ~request_id outcome_json =
  let settlement =
    match json_string_field "type" outcome_json with
    | Some "success" -> (
        match Json.find "result" outcome_json with
        | Some result -> Some (Ok result)
        | None -> None)
    | Some "failure" -> (
        match
          ( json_string_field "code" outcome_json,
            json_string_field "message" outcome_json )
        with
        | Some code, Some message ->
            Some
              (Error
                 {
                   code;
                   message = Printf.sprintf "[browser.%s] %s" code message;
                 })
        | _ -> None)
    | _ -> None
  in
  match settlement with
  | None -> false
  | Some settlement ->
      with_lock t.mutex (fun () ->
          match Hashtbl.find_opt t.sessions session_id with
          | Some att
            when att.status = Attached && att.connection_id = connection_id -> (
              match Hashtbl.find_opt att.pending request_id with
              | Some pending ->
                  Hashtbl.remove att.pending request_id;
                  settle_locked pending settlement;
                  true
              | None -> false)
          | _ -> false)

(* --- legacy tunnels (tunnel.ts / tunnel-machine.ts) --- *)

(** connection.ts liveAttachment: tunnels belong to the current
    attachment, attaching or attached. *)
let live_attachment t ~session_id ~connection_id =
  with_lock t.mutex (fun () ->
      match Hashtbl.find_opt t.sessions session_id with
      | Some att
        when att.connection_id = connection_id && att.status <> Revoking
             && not att.tunnels_disposed ->
          Ok att
      | _ ->
          Error
            (unavailable
               "Browser attachment is unavailable; its network connections \
                were closed."))

let valid_tunnel_host host =
  let length = String.length host in
  length >= 1 && length <= 253
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '.' || c = '_' || c = ':' || c = '%' || c = '-')
       host

let connect_with_timeout sockaddr deadline =
  let fd =
    Unix.socket (Unix.domain_of_sockaddr sockaddr) Unix.SOCK_STREAM 0
  in
  Unix.set_close_on_exec fd;
  let fail exn =
    (try Unix.close fd with Unix.Unix_error _ -> ());
    raise exn
  in
  try
    Unix.set_nonblock fd;
    (try Unix.connect fd sockaddr
     with Unix.Unix_error (Unix.EINPROGRESS, _, _) ->
       let remaining = deadline -. Unix.gettimeofday () in
       if remaining <= 0. then
         raise (Unix.Unix_error (Unix.ETIMEDOUT, "connect", ""));
       let _, writable, _ = Unix.select [] [ fd ] [] remaining in
       if writable = [] then
         raise (Unix.Unix_error (Unix.ETIMEDOUT, "connect", ""));
       match Unix.getsockopt_error fd with
       | Some error -> raise (Unix.Unix_error (error, "connect", ""))
       | None -> ());
    Unix.clear_nonblock fd;
    (try Unix.setsockopt fd Unix.TCP_NODELAY true with Unix.Unix_error _ -> ());
    fd
  with exn -> fail exn

(** tunnel.ts open: claim one of the attachment's 64 slots before any
    await, then connect (10 s budget, TCP_NODELAY, half-open: a read EOF
    never shuts down the write side). Returns the tunnel id. *)
let tunnel_open t ~session_id ~connection_id ~host ~port =
  if (not (valid_tunnel_host host)) || port < 1 || port > 65_535 then
    Error (unavailable "Invalid browser tunnel target.")
  else
    match live_attachment t ~session_id ~connection_id with
    | Error _ as error -> error
    | Ok att ->
        let tunnel_id = uuid () in
        let tunnel =
          {
            tunnel_id;
            tunnel_status = Tunnel_connecting;
            fd = None;
            reading = false;
            writing = false;
            read_ended = false;
            write_ended = false;
            socket_error = None;
            evicted = false;
            active_ops = 0;
            read_buffer = Bytes.create tunnel_chunk_bytes;
          }
        in
        let claimed =
          with_lock t.mutex (fun () ->
              if att.tunnels_disposed then
                Error (unavailable "Browser attachment is closed.")
              else if Hashtbl.length att.tunnels >= max_tunnels then
                Error
                  (unavailable
                     (Printf.sprintf
                        "Browser attachment has reached its %d-connection \
                         limit."
                        max_tunnels))
              else begin
                Hashtbl.replace att.tunnels tunnel_id tunnel;
                Ok ()
              end)
        in
        (match claimed with
        | Error _ as error -> error
        | Ok () ->
            let deadline = Unix.gettimeofday () +. tunnel_connect_timeout_s in
            let connected =
              try
                let addresses =
                  Unix.getaddrinfo host (string_of_int port)
                    [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
                in
                let rec try_each = function
                  | [] ->
                      Error
                        (unavailable
                           (Printf.sprintf "getaddrinfo ENOTFOUND %s" host))
                  | info :: rest -> (
                      try Ok (connect_with_timeout info.Unix.ai_addr deadline)
                      with Unix.Unix_error (error, _, _) ->
                        if error = Unix.ETIMEDOUT then
                          Error
                            (unavailable
                               "Browser tunnel target connection timed out.")
                        else if rest = [] then
                          Error
                            (unavailable
                               (Printf.sprintf "connect %s %s:%d"
                                  (Unix.error_message error) host port))
                        else try_each rest)
                in
                try_each addresses
              with
              | Unix.Unix_error (error, _, _) ->
                  Error
                    (unavailable
                       (Printf.sprintf "getaddrinfo %s %s"
                          (Unix.error_message error) host))
              | Not_found ->
                  Error
                    (unavailable (Printf.sprintf "getaddrinfo ENOTFOUND %s" host))
            in
            (match connected with
            | Error _ as error ->
                with_lock t.mutex (fun () ->
                    Hashtbl.remove att.tunnels tunnel_id);
                error
            | Ok fd ->
                (* Disposal or close can win the race with the connect. *)
                let accepted =
                  with_lock t.mutex (fun () ->
                      if
                        (not att.tunnels_disposed) && (not tunnel.evicted)
                        && Hashtbl.mem att.tunnels tunnel_id
                      then begin
                        tunnel.tunnel_status <- Tunnel_open;
                        tunnel.fd <- Some fd;
                        true
                      end
                      else begin
                        Hashtbl.remove att.tunnels tunnel_id;
                        false
                      end)
                in
                if accepted then Ok tunnel_id
                else begin
                  (try Unix.close fd with Unix.Unix_error _ -> ());
                  Error (unavailable "Browser attachment is closed.")
                end))

let find_tunnel t ~session_id ~connection_id ~tunnel_id =
  match live_attachment t ~session_id ~connection_id with
  | Error _ as error -> error
  | Ok att ->
      with_lock t.mutex (fun () ->
          match Hashtbl.find_opt att.tunnels tunnel_id with
          | Some tunnel -> Ok (att, tunnel)
          | None -> Error (unavailable "Browser tunnel is closed or unknown."))

(** tunnel.ts read: one pending read per tunnel, chunks capped at
    64 KiB; returns the TunnelRead wire shape {data: base64, eof}. A
    recorded socket error is reported (and evicts the tunnel) before
    buffered data, as in the original. *)
let tunnel_read t ~session_id ~connection_id ~tunnel_id =
  match find_tunnel t ~session_id ~connection_id ~tunnel_id with
  | Error _ as error -> error
  | Ok (att, tunnel) ->
      let started =
        with_lock t.mutex (fun () ->
            if tunnel.tunnel_status <> Tunnel_open || tunnel.evicted then
              Error (`Plain (unavailable "Browser tunnel is closed or unknown."))
            else if tunnel.reading then
              Error
                (`Plain
                   (unavailable
                      "Only one read may be pending per browser tunnel."))
            else
              match tunnel.socket_error with
              | Some message ->
                  let fd_effects = evict_tunnel_locked att tunnel in
                  Error (`Recorded (message, fd_effects))
              | None -> (
                  match tunnel.fd with
                  | None ->
                      Error
                        (`Plain
                           (unavailable "Browser tunnel is closed or unknown."))
                  | Some fd ->
                      tunnel.reading <- true;
                      tunnel.active_ops <- tunnel.active_ops + 1;
                      Ok fd))
      in
      (match started with
      | Error (`Recorded (message, fd_effects)) ->
          run_fd_effects fd_effects;
          Error (unavailable message)
      | Error (`Plain error) -> Error error
      | Ok fd ->
          let outcome =
            try
              let count =
                Unix.read fd tunnel.read_buffer 0 tunnel_chunk_bytes
              in
              if count = 0 then `Eof
              else `Chunk (Bytes.sub_string tunnel.read_buffer 0 count)
            with Unix.Unix_error (error, _, _) ->
              `Failed (Unix.error_message error)
          in
          let fd_effects =
            with_lock t.mutex (fun () ->
                tunnel.reading <- false;
                let effects = ref ([], []) in
                (match outcome with
                | `Chunk _ -> ()
                | `Eof ->
                    tunnel.read_ended <- true;
                    if tunnel.write_ended && not tunnel.evicted then
                      effects := evict_tunnel_locked att tunnel
                | `Failed message ->
                    if tunnel.socket_error = None then
                      tunnel.socket_error <- Some message;
                    if not tunnel.evicted then
                      effects := evict_tunnel_locked att tunnel);
                let s1, c1 = !effects in
                let s2, c2 = tunnel_op_done_locked tunnel in
                (s1 @ s2, c1 @ c2))
          in
          run_fd_effects fd_effects;
          (match outcome with
          | `Chunk data ->
              Ok
                (Json.Object
                   [
                     ("data", Json.String (base64_encode data));
                     ("eof", Json.Bool false);
                   ])
          | `Eof ->
              Ok
                (Json.Object
                   [ ("data", Json.String ""); ("eof", Json.Bool true) ])
          | `Failed message -> Error (unavailable message)))

(** tunnel.ts write: one pending write per tunnel; [data] is base64 on
    the wire (rpc.ts bytes, at most 64 KiB decoded); [end_] half-closes
    the write side after flushing. *)
let tunnel_write t ~session_id ~connection_id ~tunnel_id ~data ~end_ =
  match base64_decode data with
  | None -> Error (unavailable "Invalid browser tunnel data.")
  | Some data when String.length data > tunnel_chunk_bytes ->
      Error (unavailable "Invalid browser tunnel data.")
  | Some data -> (
      match find_tunnel t ~session_id ~connection_id ~tunnel_id with
      | Error _ as error -> error
      | Ok (att, tunnel) ->
          let started =
            with_lock t.mutex (fun () ->
                if
                  tunnel.tunnel_status <> Tunnel_open || tunnel.evicted
                  || tunnel.write_ended
                then Error (unavailable "Browser tunnel is not writable.")
                else
                  match tunnel.socket_error with
                  | Some message -> Error (unavailable message)
                  | None ->
                      if tunnel.writing then
                        Error
                          (unavailable
                             "Only one write may be pending per browser \
                              tunnel.")
                      else
                        match tunnel.fd with
                        | None ->
                            Error (unavailable "Browser tunnel is not writable.")
                        | Some fd ->
                            tunnel.writing <- true;
                            tunnel.active_ops <- tunnel.active_ops + 1;
                            Ok fd)
          in
          (match started with
          | Error _ as error -> error
          | Ok fd ->
              let outcome =
                try
                  let bytes = Bytes.of_string data in
                  let rec write_all offset =
                    if offset < Bytes.length bytes then
                      let written =
                        Unix.write fd bytes offset (Bytes.length bytes - offset)
                      in
                      if written = 0 then
                        raise
                          (Unix.Unix_error (Unix.EPIPE, "write", ""))
                      else write_all (offset + written)
                  in
                  write_all 0;
                  if end_ then
                    (try Unix.shutdown fd Unix.SHUTDOWN_SEND
                     with Unix.Unix_error _ -> ());
                  `Ok
                with Unix.Unix_error (error, _, _) ->
                  `Failed (Unix.error_message error)
              in
              let fd_effects =
                with_lock t.mutex (fun () ->
                    tunnel.writing <- false;
                    let effects = ref ([], []) in
                    (match outcome with
                    | `Ok ->
                        if end_ then tunnel.write_ended <- true;
                        if
                          tunnel.read_ended
                          && (tunnel.write_ended || tunnel.evicted)
                          && not tunnel.evicted
                        then effects := evict_tunnel_locked att tunnel
                    | `Failed message ->
                        if tunnel.socket_error = None then
                          tunnel.socket_error <- Some message;
                        if tunnel.read_ended && not tunnel.evicted then
                          effects := evict_tunnel_locked att tunnel);
                    let s1, c1 = !effects in
                    let s2, c2 = tunnel_op_done_locked tunnel in
                    (s1 @ s2, c1 @ c2))
              in
              run_fd_effects fd_effects;
              (match outcome with
              | `Ok -> Ok ()
              | `Failed message -> Error (unavailable message))))

(** tunnel.ts close: destroying an unknown tunnel is a no-op, as long as
    the attachment itself is live. *)
let tunnel_close t ~session_id ~connection_id ~tunnel_id =
  match live_attachment t ~session_id ~connection_id with
  | Error _ as error -> error
  | Ok att ->
      let fd_effects =
        with_lock t.mutex (fun () ->
            match Hashtbl.find_opt att.tunnels tunnel_id with
            | Some tunnel -> evict_tunnel_locked att tunnel
            | None -> ([], []))
      in
      run_fd_effects fd_effects;
      Ok ()
