(* Completeness deepening round 52 (2026-12-25):
   message-board-mcp execution本体, semantic 1:1 at
   52baeae.  Transcribes message-board-mcp/src whole —
   lib.rs (caller-bound adapter: fresh UUIDv7 invocation
   scope per session, tools built with no namespace, empty
   description, no tool messages; get_info tools-only
   capabilities; list_tools cursor rejection, function-spec
   and schema round-trip gates, all-items result; call_tool
   executor lookup by exact name, call_id = JSON spelling
   of the JSON-RPC id keeping numeric/string distinct,
   arguments default empty object re-serialized, Direct
   source, empty model, Bytes(usize::MAX) truncation,
   ephemeral false, no environments, structured vs legacy
   text result, is_error = not success_for_logging,
   RespondToModel/FailedBeforeExecution/Blocked as error
   text, Fatal as fixed internal error), http.rs
   (serve_http admission: non-empty token then Bearer
   HeaderValue validity marked sensitive, 401 before
   routing on any Authorization mismatch, /mcp nest,
   per-session HttpServer with fresh scope, Caller
   camelCase threadId/sessionId UUID metadata with extra
   keys ignored, biased cancellation before bind, bind
   error passthrough, scope rewrite session:caller,
   list_tools DISCUSSION without binding, shutdown:
   graceful drain, cancel, take+close sessions ignoring
   close errors, tracker close+wait, serve result last),
   local.rs (LocalHost delegation, membership-checked
   system clock, app-server notify ThreadNotFound ->
   SkippedInactive; LocalServer url/authorization,
   add_board tree-wide claim, bind_agent per-caller claim
   with shared tree state opened before the registry
   check, lookup caller-then-tree, unknown session and
   host-path failures as invalid_params, launch loopback
   ephemeral + UUIDv4 token, drop cancels, shutdown
   cancels then joins surfacing join-then-serve errors),
   app_server.rs (loopback ws URL gate incl. url-crate
   IPv4 shorthand and IPv6 forms, 10s connect/inject
   timeouts, 1024-byte notice budget before connection
   work, slot machine: closed cell replaced under lock,
   reconnect coalescing, drop-guard armed until a matched
   reply disarms it so transport failure marks closed and
   rejection keeps the transport, never replayed, event
   drain breaks on Disconnected/ServerRequest then
   cancels closed and shuts down, connect args),
   persisted.rs (agent_path row ladder with real
   AgentPath validation wordings, resolve recursive-tree
   SQL LIMIT 2 exactly-one rule, membership-checked
   system clock, notify skipped without app-server),
   main.rs (args defaults, token env, sqlite NFS-off,
   read-only pool, optional app-server connect, bind,
   url JSON print, allowed-hosts extension, per-call
   binding order path-then-open with pool-owner retain,
   Ctrl-C cancel).  rmcp/axum/tokio/SQLite primitives are
   host callbacks with the same ordering.  Overlap
   registered only: shaping from
   Codex_message_board_mcp_remote and tool catalog from
   Codex_message_board; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module M = Codex_message_board_mcp_remote
module Board = Codex_message_board

let registry =
  [
    "lib reexports app server notifications serve http local";
    "lib adapter one per session identity host supplied";
    "lib tools no namespace empty description no messages";
    "lib invocation scope fresh uuid v7 per adapter";
    "lib get info tools capability only name version";
    "lib list tools cursor invalid params";
    "lib list tools non function spec internal error";
    "lib list tools schema round trip internal error";
    "lib list tools all items no next cursor";
    "lib call unknown tool invalid params";
    "lib call id json spelling numeric string distinct";
    "lib call invalid request id internal error";
    "lib call arguments default empty object reserialized";
    "lib call direct source empty model not ephemeral";
    "lib call truncation bytes max handler budget";
    "lib call no environments noop emitter inline store";
    "lib call object result structured content";
    "lib call non object result legacy text json";
    "lib call is error not success for logging";
    "lib call respond failed blocked error text";
    "lib call fatal fixed internal error detail dropped";
    "http serve empty token rejected first";
    "http serve bearer header value validity sensitive";
    "http authorization mismatch or absent 401 pre routing";
    "http nest mcp path streamable service local sessions";
    "http per session server fresh invocation scope";
    "http list tools discussion set without binding";
    "http caller metadata thread session uuid required";
    "http caller metadata extra keys ignored";
    "http caller metadata failure one invalid params";
    "http bind biased cancellation before bind poll";
    "http bind error propagates unchanged";
    "http scope rewrite session colon caller retry identity";
    "http shutdown graceful drain then cancel again";
    "http shutdown take close sessions errors ignored";
    "http shutdown tracker close wait bindings drop";
    "http shutdown serve result surfaced last";
    "local host agent path resolve delegate membership";
    "local host current time membership then system clock";
    "local host notify membership without app server";
    "local host notify thread not found skipped inactive";
    "local host notify other membership error propagates";
    "local server url authorization accessors no debug creds";
    "local add board tree wide claim any key refuses";
    "local bind agent opens shared state before check";
    "local bind agent tree host refuses caller replaces";
    "local lookup caller binding before tree binding";
    "local bind unknown session invalid params";
    "local bind host path failure invalid params display";
    "local launch loopback ephemeral uuid v4 token";
    "local drop cancels shutdown joins join then serve";
    "app server url ws loopback no credentials query frag";
    "app server url ipv4 shorthand octal hex loopback";
    "app server url ipv6 loopback forms localhost literal";
    "app server connect timeout 10s init wording";
    "app server notice budget 1024 before connection";
    "app server inject thread inject items uuid request id";
    "app server matched rejection code only transport kept";
    "app server transport failure marks closed no replay";
    "app server closed slot replaced reconnect coalesced";
    "app server inject whole operation 10s timeout";
    "app server event drain breaks disconnected server req";
    "app server connect args approval token experimental cap";
    "persisted agent path missing row thread not found";
    "persisted agent path stored parse real validation";
    "persisted agent path null root only for root caller";
    "persisted agent path resolved owner must be caller";
    "persisted resolve recursive tree limit two exactly one";
    "persisted current time membership system clock";
    "persisted notify skipped inactive without app server";
    "main args defaults listen token env allowed hosts";
    "main startup token sqlite pool app server bind print";
    "main binding path then open pool owner retained";
    "main ctrl c cancels serve result surfaces";
  ]

let registry_count = List.length registry

(* ---------- UUID parse (uuid crate parse_str) ---------- *)
(* Accepts hyphenated, simple, braced and urn:uuid: forms;
   returns the lowercase hyphenated Display spelling. *)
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
      if
        List.for_all (fun i -> body.[i] = '-') [ 8; 13; 18; 23 ]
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

let uuid_valid s = uuid_normalize s <> None

(* ---------- lib.rs executed ---------- *)

type adapter = {
  tools : Board.mb_tool list;
  mutable invocation_scope : string;
}

let adapter_new ~tools ~scope = { tools; invocation_scope = scope }

let server_info = M.mbmcp_server_info_json

type spec_kind = Function_spec of J.t | Non_function_spec

(* list_tools_result executed over spec kinds: cursor gate
   first, then per-spec function/schema gates in order. *)
let list_tools_run ~cursor specs =
  match cursor with
  | Some _ -> Error (M.mbmcp_invalid_params M.mbmcp_pagination_message)
  | None ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (name, description, kind) :: rest -> (
            match kind with
            | Non_function_spec ->
                Error
                  (M.mbmcp_internal_error M.mbmcp_not_function_message)
            | Function_spec schema -> (
                (* schema must round-trip Value -> JsonObject *)
                match schema with
                | J.Obj _ -> go ((name, description, schema) :: acc) rest
                | _ ->
                    Error
                      (M.mbmcp_internal_error
                         M.mbmcp_invalid_schema_message)))
      in
      go [] specs

type executor_outcome =
  | Output of J.t * bool (* code-mode value, success_for_logging *)
  | Respond_to_model of string
  | Failed_before_execution of string
  | Blocked of string
  | Fatal of string

type call_record = {
  turn_id : string;
  call_id : string;
  tool_name : string;
  model : string;
  truncation : string;
  source : string;
  ephemeral : bool;
  environments : int;
  arguments : string;
}

(* call_tool executed: lookup, id serialization, payload,
   executor callback, result shaping.  [id_json] is the
   already-parsed JSON-RPC id; a serialization failure is
   modelled by [id_serializable]. *)
let call_tool_run adapter ~name ~id_json ~id_serializable ~arguments
    ~execute =
  match
    List.find_opt
      (fun tool -> Board.mb_tool_name tool = name)
      adapter.tools
  with
  | None -> Error (M.mbmcp_invalid_params M.mbmcp_unknown_tool_message)
  | Some tool ->
      if not id_serializable then
        Error
          (M.mbmcp_internal_error M.mbmcp_invalid_request_id_message)
      else
        let arguments_json =
          match arguments with Some (J.Obj _ as obj) -> obj | _ -> J.obj []
        in
        let record =
          { turn_id = adapter.invocation_scope;
            call_id = J.to_string id_json;
            tool_name = Board.mb_tool_name tool;
            model = "";
            truncation = "bytes:usize_max";
            source = "direct";
            ephemeral = false;
            environments = 0;
            arguments = J.to_string arguments_json }
        in
        let outcome = execute record in
        let shaped =
          match outcome with
          | Output (value, success) ->
              let is_error = not success in
              (match value with
               | J.Obj _ -> Ok (M.Mbmcp_structured (value, is_error))
               | _ -> Ok (M.Mbmcp_text (J.to_string value, is_error)))
          | Respond_to_model message | Failed_before_execution message
          | Blocked message ->
              Ok (M.Mbmcp_error_text message)
          | Fatal _ ->
              Error
                (M.mbmcp_internal_error M.mbmcp_tool_failed_message)
        in
        (match shaped with
         | Ok result -> Ok (record, result)
         | Error e -> Error e)

(* ---------- http.rs executed ---------- *)

let header_value_valid value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <= 126) || code >= 128)
    value

(* serve_http admission order: empty-token ensure first,
   then Bearer HeaderValue construction (sensitive). *)
let serve_admission token =
  if token = "" then Error M.mbmcp_empty_token_message
  else if not (header_value_valid ("Bearer " ^ token)) then
    Error "failed to parse header value"
  else Ok ()

let http_authorized = M.mbmcp_http_authorized

(* Caller metadata: both ids must deserialize as UUIDs. *)
let parse_caller meta =
  match (J.get_string "threadId" meta, J.get_string "sessionId" meta) with
  | Some thread_id, Some session_id -> (
      match (uuid_normalize thread_id, uuid_normalize session_id) with
      | Some thread_id, Some session_id -> Ok (thread_id, session_id)
      | _ ->
          Error (M.mbmcp_invalid_params M.mbmcp_caller_metadata_message))
  | _ -> Error (M.mbmcp_invalid_params M.mbmcp_caller_metadata_message)

(* Per-call bind executed with biased cancellation: when
   cancelled the bind callback is never invoked. *)
let http_call_bind ~cancelled ~session_scope ~caller ~bind =
  if cancelled then
    Error (M.mbmcp_internal_error M.mbmcp_shutting_down_message)
  else
    match bind () with
    | Error e -> Error e
    | Ok adapter ->
        adapter.invocation_scope <- session_scope ^ ":" ^ caller;
        Ok adapter

(* Shutdown executed over the session list: every session
   close is attempted, close errors ignored, tracker
   drained, serve result surfaced last. *)
let serve_shutdown ~sessions ~close_session ~drain_tracker ~serve_result =
  let closed =
    List.map
      (fun session ->
        let _ = close_session session in
        session)
      sessions
  in
  drain_tracker ();
  (closed, serve_result)

let shutdown_sequence = M.mbmcp_shutdown_sequence

(* ---------- local.rs executed ---------- *)

type local_host = {
  agent_path : string -> (string, [ `Thread_not_found | `Other of string ]) result;
  resolve_agent : string -> (string, string) result;
  membership_notify : string -> string -> (string, string) result;
  app_server_notify :
    (string -> string -> string -> (string, string) result) option;
}

let local_current_time host ~caller ~now =
  match host.agent_path caller with
  | Error `Thread_not_found -> Error "thread_not_found"
  | Error (`Other message) -> Error message
  | Ok _ -> Ok (now ())

let local_notify host ~recipient ~post =
  match host.app_server_notify with
  | None -> host.membership_notify recipient post
  | Some deliver -> (
      match host.agent_path recipient with
      | Error `Thread_not_found -> Ok "skipped_inactive"
      | Error (`Other message) -> Error message
      | Ok path -> deliver recipient path post)

(* Registry with real binding values.  add_board refuses
   when any key for the session exists; bind_agent opens
   shared state first (callback order observable), then
   refuses only on a tree-wide host, replacing a same-
   caller binding. *)
type 'a registry_state = {
  mutable bindings : (string * string option * 'a) list;
}

let registry_create () = { bindings = [] }

let add_board state ~session ~binding =
  if List.exists (fun (tree, _, _) -> tree = session) state.bindings
  then Error M.mbmcp_board_registered_message
  else begin
    state.bindings <- (session, None, binding) :: state.bindings;
    Ok ()
  end

let bind_agent state ~session ~caller ~open_state =
  let binding = open_state () in
  if
    List.exists
      (fun (tree, owner, _) -> tree = session && owner = None)
      state.bindings
  then Error M.mbmcp_tree_host_message
  else begin
    state.bindings <-
      (session, Some caller, binding)
      :: List.filter
           (fun (tree, owner, _) ->
             not (tree = session && owner = Some caller))
           state.bindings;
    Ok ()
  end

let lookup_binding state ~session ~caller =
  let find owner =
    List.find_opt
      (fun (tree, o, _) -> tree = session && o = owner)
      state.bindings
  in
  match find (Some caller) with
  | Some (_, _, binding) -> Some binding
  | None -> (
      match find None with
      | Some (_, _, binding) -> Some binding
      | None -> None)

(* launch bind callback: unknown session, then host path. *)
let local_bind_call state ~session ~caller ~agent_path =
  match lookup_binding state ~session ~caller with
  | None -> Error (M.mbmcp_invalid_params M.mbmcp_unknown_session_message)
  | Some binding -> (
      match agent_path binding caller with
      | Ok path -> Ok (binding, path)
      | Error message -> Error (M.mbmcp_invalid_params message))

let local_url = M.mbmcp_local_url

(* shutdown: cancel, join; join error before serve error. *)
let local_shutdown ~cancel ~join =
  cancel ();
  match join () with
  | Error join_error -> Error join_error
  | Ok serve_result -> serve_result

(* ---------- app_server.rs executed ---------- *)

let request_timeout_secs = M.mbmcp_request_timeout_secs
let notice_budget_bytes = M.mbmcp_notice_budget_bytes
let app_server_url_ok = M.mbmcp_app_server_url_ok

let notice_within_budget = M.mbmcp_notice_within_budget

(* Connection slot machine executed.  A closed slot is
   replaced before reconnect; the drop guard stays armed
   across the request and is disarmed only by a matched
   reply (accept or JSON-RPC rejection), so a transport
   failure or timeout leaves the slot closed.  Notices are
   never replayed: one request attempt per inject. *)
type slot = {
  mutable state : [ `Empty | `Ready | `Closed ];
  mutable connect_count : int;
}

let slot_create ~connected =
  { state = (if connected then `Ready else `Empty); connect_count = 0 }

type inject_reply =
  | Reply_accepted
  | Reply_rejected of int
  | Reply_transport_failed
  | Reply_timed_out

let inject_run slot ~content ~author ~recipient ~connect ~request =
  if
    not
      (notice_within_budget ~content ~author ~recipient)
  then Error M.mbmcp_notice_budget_message
  else begin
    let connect_result =
      match slot.state with
      | `Ready -> Ok ()
      | `Empty | `Closed ->
          slot.connect_count <- slot.connect_count + 1;
          (match connect () with
           | Ok () ->
               slot.state <- `Ready;
               Ok ()
           | Error message ->
               slot.state <- `Closed;
               Error message)
    in
    match connect_result with
    | Error message -> Error message
    | Ok () -> (
        match request () with
        | Reply_accepted -> Ok "accepted"
        | Reply_rejected code ->
            Error
              (Printf.sprintf "app-server rejected request (code %d)"
                 code)
        | Reply_transport_failed ->
            slot.state <- `Closed;
            Error M.mbmcp_connection_failed_message
        | Reply_timed_out ->
            slot.state <- `Closed;
            Error M.mbmcp_notify_timeout_message)
  end

let inject_request_json = M.mbmcp_inject_request_json
let connect_args = M.mbmcp_connect_args
let event_breaks_drain = M.mbmcp_event_breaks_drain

(* Event drain executed: consume until Disconnected or a
   ServerRequest, then cancel closed + shutdown client. *)
let drain_run events =
  let rec go consumed = function
    | [] -> (consumed, "stream_ended")
    | event :: rest ->
        if event_breaks_drain event then (consumed + 1, "break")
        else go (consumed + 1) rest
  in
  let consumed, why = go 0 events in
  (consumed, why, [ "cancel_closed"; "shutdown_client" ])

(* ---------- persisted.rs executed ---------- *)

(* AgentPath validation, upstream wordings verbatim. *)
let agent_name_error name =
  if name = "" then Some "agent_name must not be empty"
  else if name = "root" then Some "agent_name `root` is reserved"
  else if name = "." || name = ".." then
    Some (Printf.sprintf "agent_name `%s` is reserved" name)
  else if String.contains name '/' then
    Some "agent_name must not contain `/`"
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
         name)
  then
    Some
      "agent_name must use only lowercase letters, digits, and \
       underscores"
  else None

let agent_path_validate path =
  if path = "/morpheus" then Ok path
  else if path = "" || path.[0] <> '/' then
    Error "absolute agent paths must start with `/root` or be `/morpheus`"
  else
    let stripped = String.sub path 1 (String.length path - 1) in
    match String.split_on_char '/' stripped with
    | [] -> Error "absolute agent path must not be empty"
    | root :: segments ->
        if root <> "root" then
          Error
            "absolute agent paths must start with `/root` or be \
             `/morpheus`"
        else if
          String.length stripped > 0
          && stripped.[String.length stripped - 1] = '/'
        then Error "absolute agent path must not end with `/`"
        else
          let rec check = function
            | [] -> Ok path
            | segment :: rest -> (
                match agent_name_error segment with
                | Some message -> Error message
                | None -> check rest)
          in
          check segments

(* agent_path executed over the stored row + resolver. *)
let persisted_agent_path_run ~caller ~root ~stored ~resolve =
  match stored with
  | Error storage -> M.Mbmcp_persisted_io storage
  | Ok None -> M.Mbmcp_persisted_thread_not_found
  | Ok (Some stored_path) -> (
      let path_result =
        match stored_path with
        | Some path -> agent_path_validate path
        | None ->
            if caller = root then Ok "/root"
            else Error M.mbmcp_no_persisted_path_message
      in
      match path_result with
      | Error message -> M.Mbmcp_persisted_invalid message
      | Ok path ->
          if resolve path = Ok caller then M.Mbmcp_persisted_ok path
          else
            M.Mbmcp_persisted_invalid M.mbmcp_not_in_board_message)

let persisted_resolve = M.mbmcp_persisted_resolve
let resolve_sql = M.mbmcp_resolve_sql
let agent_path_sql = M.mbmcp_agent_path_sql

let persisted_notify_run ~has_app_server ~agent_path ~deliver ~recipient
    ~post =
  if not has_app_server then Ok "skipped_inactive"
  else
    match agent_path recipient with
    | Error message -> Error message
    | Ok path -> deliver recipient path post

(* ---------- main.rs executed ---------- *)

let main_defaults = M.mbmcp_main_defaults
let main_startup_sequence = M.mbmcp_main_startup_sequence
let main_url_json = M.mbmcp_main_url_json

(* Per-call binding: agent_path first (invalid_params),
   then board open (internal_error), pool owner retained
   only after a successful open. *)
let main_bind_run ~agent_path ~open_board ~retain =
  match agent_path () with
  | Error message -> Error (M.mbmcp_invalid_params message)
  | Ok path -> (
      match open_board () with
      | Error message -> Error (M.mbmcp_internal_error message)
      | Ok board ->
          retain board;
          Ok (board, path))

(* ---------- production agreement (negative probes) ---------- *)

let production_agrees () =
  (* caller metadata ids must be UUIDs, not any string *)
  (match
     M.mbmcp_parse_caller
       (J.obj [ ("threadId", J.str "th"); ("sessionId", J.str "se") ])
   with
   | Error e -> e.M.mbmcp_message = M.mbmcp_caller_metadata_message
   | Ok _ -> false)
  && (match
        M.mbmcp_parse_caller
          (J.obj
             [ ( "threadId",
                 J.str "018f0000-0000-7000-8000-000000000001" );
               ( "sessionId",
                 J.str "{018F0000-0000-7000-8000-000000000002}" );
               ("extra", J.int 1) ])
      with
      | Ok (thread_id, session_id) ->
          thread_id = "018f0000-0000-7000-8000-000000000001"
          && session_id = "018f0000-0000-7000-8000-000000000002"
      | Error _ -> false)
  (* serve admission rejects a token that cannot form a
     HeaderValue, after the empty-token check *)
  && M.mbmcp_serve_admission "a\nb"
     = Error "failed to parse header value"
  && M.mbmcp_serve_admission "" = Error M.mbmcp_empty_token_message
  && M.mbmcp_serve_admission "plain" = Ok ()
  (* persisted stored path uses real AgentPath validation *)
  && M.mbmcp_persisted_agent_path ~caller:"kid" ~root:"root"
       ~stored:(Ok (Some (Some "/foo"))) ~resolved_owner:(Some "kid")
     = M.Mbmcp_persisted_invalid
         "absolute agent paths must start with `/root` or be \
          `/morpheus`"
  && M.mbmcp_persisted_agent_path ~caller:"kid" ~root:"root"
       ~stored:(Ok (Some (Some "/root/BadName")))
       ~resolved_owner:(Some "kid")
     = M.Mbmcp_persisted_invalid
         "agent_name must use only lowercase letters, digits, and \
          underscores"
  && M.mbmcp_persisted_agent_path ~caller:"kid" ~root:"root"
       ~stored:(Ok (Some (Some "/root/worker_1")))
       ~resolved_owner:(Some "kid")
     = M.Mbmcp_persisted_ok "/root/worker_1"
  (* app-server URL gate: url-crate IPv4 shorthand and
     IPv6 loopback spellings are loopback *)
  && M.mbmcp_app_server_url_ok "ws://127.1/rpc"
  && M.mbmcp_app_server_url_ok "ws://0x7f000001/rpc"
  && M.mbmcp_app_server_url_ok "ws://[0:0:0:0:0:0:0:01]/rpc"
  && not (M.mbmcp_app_server_url_ok "ws://127.0.0.256/rpc")
  && not (M.mbmcp_app_server_url_ok "ws://[::ffff:127.0.0.1]/rpc")
  && registry_count >= 70
