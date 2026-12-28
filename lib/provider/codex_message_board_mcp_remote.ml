(* Provider message board mcp remote semantics.
   Scope: message-board-mcp crate bodies (lib/http/local/
   app_server/persisted/main) and app-server-remote-client
   shared bodies (lib/event_queue/websocket_compression/
   remote_websocket). The board semantics behind the MCP
   adapter are message_board; the remote worker is remote_home.
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json wire shapes and Codex_encoding_utilities helpers executed,
   not re-derived; message_board tool catalog (DISCUSSION order, spec
   table, notification_text) executed. rmcp/axum/tokio/zstd
   engines stay behind verdict records; every limit, wording,
   ordering and state transition below is transcribed 1:1.
   Embedded upstream constants copied 1:1 (values live in
   code only). Transcription only: no network/login/dialogue
   verification. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Message_board = Codex_message_board

(* ================================================================== *)
(* 0. URL decomposition shared by the loopback/auth gates below.     *)
(*    Mirrors the url crate fields the upstream gates read: scheme,  *)
(*    host kind, username, password presence, query, fragment.       *)
(* ================================================================== *)
type url_host =
  | Host_domain of string
  | Host_ipv4 of int * int * int * int
  | Host_ipv6 of string
  | Host_none

type parsed_url = {
  pu_scheme : string;
  pu_host : url_host;
  pu_username : string;
  pu_password : string option;
  pu_port : int option;
  pu_path : string;
  pu_query : string option;
  pu_fragment : string option;
}

let split_once s sep =
  match U.contains_substring s sep with
  | false -> None
  | true ->
      let rec find i =
        if i + String.length sep > String.length s then None
        else if String.sub s i (String.length sep) = sep then Some i
        else find (i + 1)
      in
      (match find 0 with
       | Some i ->
           Some
             ( String.sub s 0 i,
               String.sub s (i + String.length sep)
                 (String.length s - i - String.length sep) )
       | None -> None)

let parse_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] -> (
      let part x =
        if x = "" then None
        else
          let rec digits i =
            i = String.length x
            || (x.[i] >= '0' && x.[i] <= '9' && digits (i + 1))
          in
          if digits 0 then
            match int_of_string_opt x with
            | Some v when v <= 255 -> Some v
            | _ -> None
          else None
      in
      match (part a, part b, part c, part d) with
      | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
      | _ -> None)
  | _ -> None

let ipv4_is_loopback (a, _, _, _) = a = 127

(* url-crate IPv4 parser: 1-4 numeric parts, decimal / octal
   (leading 0) / hex (0x) radices, optional trailing dot;
   non-last parts <= 255, last part fills the remaining
   bytes.  127.1, 0x7f000001 and 2130706433 are 127.0.0.1. *)
let parse_url_ipv4 host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when rest <> [] -> List.rev rest
    | _ -> parts
  in
  let count = List.length parts in
  if count < 1 || count > 4 then None
  else
    let parse_part part =
      if part = "" then None
      else
        let radix, digits =
          if
            String.length part >= 2
            && part.[0] = '0'
            && (part.[1] = 'x' || part.[1] = 'X')
          then (16, String.sub part 2 (String.length part - 2))
          else if String.length part >= 2 && part.[0] = '0' then
            (8, String.sub part 1 (String.length part - 1))
          else (10, part)
        in
        if digits = "" then Some 0L
        else
          let digit_value c =
            if c >= '0' && c <= '9' then Char.code c - Char.code '0'
            else if c >= 'a' && c <= 'f' then
              Char.code c - Char.code 'a' + 10
            else if c >= 'A' && c <= 'F' then
              Char.code c - Char.code 'A' + 10
            else -1
          in
          let rec go i acc =
            if i = String.length digits then Some acc
            else
              let v = digit_value digits.[i] in
              if v < 0 || v >= radix then None
              else
                let acc =
                  Int64.add
                    (Int64.mul acc (Int64.of_int radix))
                    (Int64.of_int v)
                in
                if acc > 4294967295L then None else go (i + 1) acc
          in
          go 0 0L
    in
    let values = List.map parse_part parts in
    if List.exists (fun v -> v = None) values then None
    else
      let values = List.map Option.get values in
      let rec split_last = function
        | [ last ] -> ([], last)
        | head :: rest ->
            let heads, last = split_last rest in
            (head :: heads, last)
        | [] -> ([], 0L)
      in
      let heads, last = split_last values in
      let last_limit =
        Int64.shift_left 1L (8 * (5 - count))
      in
      if
        List.exists (fun v -> v > 255L) heads || last >= last_limit
      then None
      else
        let addr =
          List.fold_left
            (fun acc v -> Int64.add (Int64.shift_left acc 8) v)
            0L heads
        in
        let addr =
          Int64.add
            (Int64.shift_left addr (8 * (4 - List.length heads)))
            last
        in
        let byte shift =
          Int64.to_int
            (Int64.logand (Int64.shift_right_logical addr shift) 255L)
        in
        Some (byte 24, byte 16, byte 8, byte 0)

(* IPv6 group expansion for the loopback test: any spelling
   of ::1 (compressed or full, zero-padded groups) counts;
   v4-mapped forms do not. *)
let ipv6_groups s =
  let hex_group g =
    if g = "" || String.length g > 4 then None
    else
      let rec go i acc =
        if i = String.length g then Some acc
        else
          let c = g.[i] in
          let v =
            if c >= '0' && c <= '9' then Char.code c - Char.code '0'
            else if c >= 'a' && c <= 'f' then
              Char.code c - Char.code 'a' + 10
            else if c >= 'A' && c <= 'F' then
              Char.code c - Char.code 'A' + 10
            else -1
          in
          if v < 0 then None else go (i + 1) ((acc * 16) + v)
      in
      go 0 0
  in
  let parse_side side =
    if side = "" then Some []
    else
      let groups = String.split_on_char ':' side in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] when String.contains last '.' -> (
            match parse_ipv4 last with
            | Some (a, b, c, d) ->
                Some (List.rev (((a * 256) + b) :: ((c * 256) + d) :: acc))
            | None -> None)
        | g :: rest -> (
            match hex_group g with
            | Some v -> go (v :: acc) rest
            | None -> None)
      in
      go [] groups
  in
  match split_once s "::" with
  | Some (left, right) -> (
      (* a second "::" is invalid *)
      if U.contains_substring right "::" then None
      else
        match (parse_side left, parse_side right) with
        | Some l, Some r ->
            let total = List.length l + List.length r in
            if total > 7 then None
            else
              Some
                (l @ List.init (8 - total) (fun _ -> 0) @ r)
        | _ -> None)
  | None -> (
      match parse_side s with
      | Some groups when List.length groups = 8 -> Some groups
      | _ -> None)

let ipv6_is_loopback s =
  ipv6_groups s = Some [ 0; 0; 0; 0; 0; 0; 0; 1 ]

(* uuid crate parse_str: hyphenated, simple, braced and
   urn:uuid: forms; normalized to lowercase hyphenated. *)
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

(* url::Url::parse subset: scheme "://" authority path [?query]
   [#fragment]; authority is [userinfo@]host[:port] with bracketed
   IPv6. The url crate lowercases scheme and domain host. *)
let parse_url s =
  match split_once s "://" with
  | None -> None
  | Some (scheme, rest) ->
      if scheme = "" then None
      else
        let scheme = String.lowercase_ascii scheme in
        let rest, fragment =
          match String.index_opt rest '#' with
          | Some i ->
              ( String.sub rest 0 i,
                Some (String.sub rest (i + 1) (String.length rest - i - 1)) )
          | None -> (rest, None)
        in
        let rest, query =
          match String.index_opt rest '?' with
          | Some i ->
              ( String.sub rest 0 i,
                Some (String.sub rest (i + 1) (String.length rest - i - 1)) )
          | None -> (rest, None)
        in
        let authority, path =
          match String.index_opt rest '/' with
          | Some i ->
              ( String.sub rest 0 i,
                String.sub rest i (String.length rest - i) )
          | None -> (rest, "")
        in
        let username, password, hostport =
          match String.rindex_opt authority '@' with
          | Some i ->
              let userinfo = String.sub authority 0 i in
              let hp =
                String.sub authority (i + 1)
                  (String.length authority - i - 1)
              in
              (match String.index_opt userinfo ':' with
               | Some j ->
                   ( String.sub userinfo 0 j,
                     Some
                       (String.sub userinfo (j + 1)
                          (String.length userinfo - j - 1)),
                     hp )
               | None -> (userinfo, None, hp))
          | None -> ("", None, authority)
        in
        let host, port =
          if String.length hostport > 0 && hostport.[0] = '[' then
            match String.index_opt hostport ']' with
            | Some i ->
                let inside = String.sub hostport 1 (i - 1) in
                let after =
                  String.sub hostport (i + 1)
                    (String.length hostport - i - 1)
                in
                let port =
                  if after = "" then None
                  else if after.[0] = ':' then
                    int_of_string_opt
                      (String.sub after 1 (String.length after - 1))
                  else None
                in
                (Host_ipv6 (String.lowercase_ascii inside), port)
            | None -> (Host_none, None)
          else
            match String.rindex_opt hostport ':' with
            | Some i ->
                let h = String.sub hostport 0 i in
                let p =
                  int_of_string_opt
                    (String.sub hostport (i + 1)
                       (String.length hostport - i - 1))
                in
                let host =
                  match parse_url_ipv4 h with
                  | Some (a, b, c, d) -> Host_ipv4 (a, b, c, d)
                  | None ->
                      if h = "" then Host_none
                      else Host_domain (String.lowercase_ascii h)
                in
                (host, p)
            | None ->
                let host =
                  match parse_url_ipv4 hostport with
                  | Some (a, b, c, d) -> Host_ipv4 (a, b, c, d)
                  | None ->
                      if hostport = "" then Host_none
                      else Host_domain (String.lowercase_ascii hostport)
                in
                (host, None)
        in
        Some
          { pu_scheme = scheme;
            pu_host = host;
            pu_username = username;
            pu_password = password;
            pu_port = port;
            pu_path = path;
            pu_query = query;
            pu_fragment = fragment }

(* ================================================================== *)
(* 1. message-board-mcp lib.rs: caller-bound MCP adapter.            *)
(* ================================================================== *)
let mbmcp_server_name = "codex-message-board"
(* env!("CARGO_PKG_VERSION") at workspace version 0.0.0. *)
let mbmcp_server_version = "0.0.0"
let mbmcp_unknown_tool_message = "Unknown message-board tool"
let mbmcp_invalid_request_id_message = "Invalid MCP request ID"
let mbmcp_tool_failed_message = "Message-board tool failed"
let mbmcp_pagination_message =
  "Message-board tools do not use pagination cursors"
let mbmcp_not_function_message = "Message-board tool is not a function"
let mbmcp_invalid_schema_message = "Invalid message-board schema"

type mbmcp_error_kind = Mbmcp_invalid_params | Mbmcp_internal_error

type mbmcp_error = { mbmcp_kind : mbmcp_error_kind; mbmcp_message : string }

let mbmcp_invalid_params message =
  { mbmcp_kind = Mbmcp_invalid_params; mbmcp_message = message }

let mbmcp_internal_error message =
  { mbmcp_kind = Mbmcp_internal_error; mbmcp_message = message }

(* server_info: tools capability only, Implementation name/version. *)
let mbmcp_server_info_json =
  J.obj
    [ ("capabilities", J.obj [ ("tools", J.obj []) ]);
      ( "serverInfo",
        J.obj
          [ ("name", J.str mbmcp_server_name);
            ("version", J.str mbmcp_server_version) ] ) ]

(* One bound adapter per MCP session; identity is host-supplied and
   never selected by request arguments or metadata. The invocation
   scope is a fresh UUIDv7 string per adapter (connection-local
   JSON-RPC ids are scoped by it). *)
type mbmcp_server = {
  mbmcp_tools : Message_board.mb_tool list;
  mbmcp_invocation_scope : string;
}

let mbmcp_server_new tools invocation_scope =
  { mbmcp_tools = tools; mbmcp_invocation_scope = invocation_scope }

(* list_tools_result: any pagination cursor is invalid_params;
   every spec must be a function spec with a schema that round-
   trips through JSON; result carries all items, no next cursor. *)
type mbmcp_tool_listing = {
  mbmcp_listing_name : string;
  mbmcp_listing_description : string;
  mbmcp_listing_fields : string list;
  mbmcp_listing_required : string list;
}

let mbmcp_list_tools ~cursor tools =
  match cursor with
  | Some _ -> Error (mbmcp_invalid_params mbmcp_pagination_message)
  | None ->
      Ok
        (List.map
           (fun tool ->
             let description, fields, required =
               Message_board.mb_tool_spec_table tool
             in
             { mbmcp_listing_name = Message_board.mb_tool_name tool;
               mbmcp_listing_description = description;
               mbmcp_listing_fields = fields;
               mbmcp_listing_required = required })
           tools)

(* call_tool dispatch plan: executor lookup by exact tool name;
   call_id is the JSON serialization of the JSON-RPC id (numeric
   and string ids stay distinct); arguments default to the empty
   object and are re-serialized as the function payload; the
   shared handler imposes its own response budget
   (TruncationPolicy::Bytes(usize::MAX) here), source Direct,
   model empty, ephemeral false, no environments. *)
type mbmcp_call_plan = {
  mbmcp_plan_tool : Message_board.mb_tool;
  mbmcp_plan_turn_id : string;
  mbmcp_plan_call_id : string;
  mbmcp_plan_arguments : string;
  mbmcp_plan_truncation_bytes : int option; (* None = usize::MAX *)
  mbmcp_plan_source : string;
  mbmcp_plan_model : string;
  mbmcp_plan_ephemeral : bool;
}

let mbmcp_call_plan server ~name ~request_id_json ~arguments =
  match
    List.find_opt (fun tool -> Message_board.mb_tool_name tool = name)
      server.mbmcp_tools
  with
  | None -> Error (mbmcp_invalid_params mbmcp_unknown_tool_message)
  | Some tool ->
      let arguments =
        match arguments with Some (J.Obj _ as obj) -> obj | _ -> J.obj []
      in
      Ok
        { mbmcp_plan_tool = tool;
          mbmcp_plan_turn_id = server.mbmcp_invocation_scope;
          mbmcp_plan_call_id = J.to_string request_id_json;
          mbmcp_plan_arguments = J.to_string arguments;
          mbmcp_plan_truncation_bytes = None;
          mbmcp_plan_source = "direct";
          mbmcp_plan_model = "";
          mbmcp_plan_ephemeral = false }

(* Result shaping: object results are structured content; any
   other JSON value (upsert returns null) is legacy text content
   holding its JSON spelling. is_error = not success_for_logging.
   RespondToModel/FailedBeforeExecution/Blocked become error
   text results; Fatal becomes an internal error with the fixed
   message (the fatal detail is dropped). *)
type mbmcp_call_outcome =
  | Mbmcp_structured of J.t * bool (* value, is_error *)
  | Mbmcp_text of string * bool
  | Mbmcp_error_text of string
  | Mbmcp_fatal

let mbmcp_shape_result = function
  | Ok (value, success_for_logging) ->
      let is_error = not success_for_logging in
      (match value with
       | J.Obj _ -> Ok (Mbmcp_structured (value, is_error))
       | _ -> Ok (Mbmcp_text (J.to_string value, is_error)))
  | Error (`Respond_to_model message | `Failed_before_execution message
          | `Blocked message) ->
      Ok (Mbmcp_error_text message)
  | Error (`Fatal _) ->
      Error (mbmcp_internal_error mbmcp_tool_failed_message)

(* ================================================================== *)
(* 2. message-board-mcp http.rs: streamable HTTP + trusted host.     *)
(* ================================================================== *)
let mbmcp_http_path = "/mcp"
let mbmcp_empty_token_message = "MCP bearer token must not be empty"
let mbmcp_caller_metadata_message =
  "Calls require threadId and sessionId metadata"
let mbmcp_shutting_down_message = "Message-board server is shutting down"
let mbmcp_unknown_session_message = "Unknown board session"

(* serve_http admission: token must be non-empty; the expected
   Authorization header value is "Bearer {token}", marked
   sensitive; a request whose Authorization header differs (or
   is absent) is 401 before routing. *)
let mbmcp_authorization_value token = "Bearer " ^ token

let mbmcp_serve_admission token =
  if token = "" then Error mbmcp_empty_token_message
  else if
    not
      (String.for_all
         (fun c ->
           let code = Char.code c in
           code = 9 || (code >= 32 && code <= 126) || code >= 128)
         (mbmcp_authorization_value token))
  then Error "failed to parse header value"
  else Ok ()

let mbmcp_http_authorized ~token ~authorization_header =
  match authorization_header with
  | Some value -> value = mbmcp_authorization_value token
  | None -> false

(* Caller metadata: camelCase threadId/sessionId, both required
   and string-typed (ThreadId/SessionId deserialize); any shape
   failure collapses to the one invalid_params message. Extra
   metadata keys are ignored (no deny-unknown-fields). *)
let mbmcp_parse_caller meta =
  match (J.get_string "threadId" meta, J.get_string "sessionId" meta) with
  | Some thread_id, Some session_id -> (
      match (uuid_normalize thread_id, uuid_normalize session_id) with
      | Some thread_id, Some session_id -> Ok (thread_id, session_id)
      | _ -> Error (mbmcp_invalid_params mbmcp_caller_metadata_message))
  | _ -> Error (mbmcp_invalid_params mbmcp_caller_metadata_message)

(* Per-call binding: cancellation wins the biased select before
   the bind future is polled; a bind error propagates unchanged;
   on success the adapter scope becomes "{session_scope}:{caller}"
   so retry identity is preserved across calls in the session,
   scoped to the caller. list_tools over HTTP always lists the
   DISCUSSION set without binding. *)
type mbmcp_bind_verdict =
  | Mbmcp_bind_cancelled
  | Mbmcp_bind_failed of mbmcp_error
  | Mbmcp_bind_ready of string (* rewritten invocation scope *)

let mbmcp_bind_verdict ~cancelled ~session_scope ~caller_thread_id
    bind_result =
  if cancelled then
    Mbmcp_bind_failed (mbmcp_internal_error mbmcp_shutting_down_message)
  else
    match bind_result with
    | Error e -> Mbmcp_bind_failed e
    | Ok () ->
        Mbmcp_bind_ready (session_scope ^ ":" ^ caller_thread_id)

let mbmcp_http_list_tools ~cursor =
  mbmcp_list_tools ~cursor Message_board.mb_tools_discussion

(* Shutdown ordering: cancel token -> HTTP graceful drain ->
   cancel again -> take all sessions and close each (close
   errors ignored: worker already terminated) -> close handler
   tracker -> wait for factory/services/outstanding calls to
   drop bindings -> surface the HTTP serve result. *)
let mbmcp_shutdown_sequence =
  [ "cancel_cancellation_token";
    "await_http_graceful_shutdown";
    "cancel_cancellation_token_again";
    "take_and_close_all_sessions";
    "close_handler_tracker";
    "wait_handler_tracker";
    "surface_serve_result" ]

(* ================================================================== *)
(* 3. message-board-mcp local.rs: runner-owned in-memory endpoint.   *)
(* ================================================================== *)
let mbmcp_board_registered_message = "board session already registered"
let mbmcp_tree_host_message = "board session already has a tree-wide host"

(* Registry keyed by (session, caller option). add_board claims
   the tree-wide slot and refuses if any key for the session
   exists; bind_agent claims a per-caller slot and refuses only
   when a tree-wide host exists (re-binding the same caller
   replaces). Lookup prefers the per-caller binding, then the
   tree-wide one; unknown session is invalid_params, host
   agent_path failure is invalid_params with its Display. *)
type mbmcp_registry = {
  mutable mbmcp_bindings : (string * string option * string) list;
  (* (session_id, caller option, binding label) *)
}

let mbmcp_registry_create () = { mbmcp_bindings = [] }

let mbmcp_add_board registry ~session_id ~label =
  if
    List.exists
      (fun (tree, _, _) -> tree = session_id)
      registry.mbmcp_bindings
  then Error mbmcp_board_registered_message
  else begin
    registry.mbmcp_bindings <-
      (session_id, None, label) :: registry.mbmcp_bindings;
    Ok ()
  end

let mbmcp_bind_agent registry ~session_id ~caller ~label =
  if
    List.exists
      (fun (tree, owner, _) -> tree = session_id && owner = None)
      registry.mbmcp_bindings
  then Error mbmcp_tree_host_message
  else begin
    registry.mbmcp_bindings <-
      (session_id, Some caller, label)
      :: List.filter
           (fun (tree, owner, _) ->
             not (tree = session_id && owner = Some caller))
           registry.mbmcp_bindings;
    Ok ()
  end

let mbmcp_lookup registry ~session_id ~caller =
  let find owner =
    List.find_opt
      (fun (tree, o, _) -> tree = session_id && o = owner)
      registry.mbmcp_bindings
  in
  match find (Some caller) with
  | Some (_, _, label) -> Some label
  | None -> (
      match find None with Some (_, _, label) -> Some label | None -> None)

let mbmcp_bind_call registry ~session_id ~caller ~agent_path =
  match mbmcp_lookup registry ~session_id ~caller with
  | None -> Error (mbmcp_invalid_params mbmcp_unknown_session_message)
  | Some label -> (
      match agent_path with
      | Ok path -> Ok (label, path)
      | Error message -> Error (mbmcp_invalid_params message))

(* LocalHost wrapping: agent_path/resolve_agent delegate to
   membership; current_time validates membership then uses the
   system clock (not the agent clock); notify delegates to
   membership when no app-server is configured, otherwise a
   ThreadNotFound membership answer becomes SkippedInactive,
   other membership errors propagate, and delivery goes through
   the app-server with the resolved path. *)
type mbmcp_notify_route =
  | Mbmcp_notify_membership
  | Mbmcp_notify_skipped_inactive
  | Mbmcp_notify_app_server of string (* recipient path *)
  | Mbmcp_notify_error of string

let mbmcp_local_notify_route ~has_app_server agent_path_result =
  if not has_app_server then Mbmcp_notify_membership
  else
    match agent_path_result with
    | Ok path -> Mbmcp_notify_app_server path
    | Error `Thread_not_found -> Mbmcp_notify_skipped_inactive
    | Error (`Other message) -> Mbmcp_notify_error message

(* launch: bind 127.0.0.1:0, url http://{addr}/mcp, token is a
   fresh UUIDv4 string, authorization header sensitive. Drop
   cancels; shutdown cancels then joins the serving task and
   surfaces its result (join error first, then serve error). *)
let mbmcp_local_url local_addr = "http://" ^ local_addr ^ "/mcp"
let mbmcp_local_bind_host = "127.0.0.1"

(* ================================================================== *)
(* 4. message-board-mcp app_server.rs: notification delivery.        *)
(* ================================================================== *)
let mbmcp_request_timeout_secs = 10
let mbmcp_notice_budget_bytes = 1024
let mbmcp_loopback_url_message =
  "--app-server requires a loopback ws:// URL without credentials"
let mbmcp_init_timeout_message = "app-server initialization timed out"
let mbmcp_notice_budget_message =
  "remote board notice exceeds the context budget"
let mbmcp_connection_failed_message =
  "app-server notification connection failed"
let mbmcp_notify_timeout_message = "app-server notification timed out"
let mbmcp_connect_failed_message =
  "failed to connect to the local app-server"
let mbmcp_client_name = "codex_message_board"

(* connect gate: scheme ws, loopback host (IPv4/IPv6 loopback or
   the literal domain "localhost"), empty username, no password,
   no query, no fragment. Path and port are unrestricted. *)
let mbmcp_app_server_url_ok url =
  match parse_url url with
  | None -> false
  | Some u ->
      u.pu_scheme = "ws"
      && (match u.pu_host with
          | Host_ipv4 (a, b, c, d) -> ipv4_is_loopback (a, b, c, d)
          | Host_ipv6 ip -> ipv6_is_loopback ip
          | Host_domain host -> host = "localhost"
          | Host_none -> false)
      && u.pu_username = "" && u.pu_password = None && u.pu_query = None
      && u.pu_fragment = None

(* Notice budget: content + author path + recipient path byte
   lengths <= 1024, checked before any connection work; the
   notice itself is InterAgentCommunication with empty
   encrypted_content and trigger_turn=false. *)
let mbmcp_notice_within_budget ~content ~author ~recipient =
  String.length content + String.length author
  + String.length recipient
  <= mbmcp_notice_budget_bytes

(* inject request: thread/inject_items with a fresh UUIDv4
   string request id, thread_id recipient, one item = the
   notice model input item. A matched JSON-RPC error reply
   leaves the transport usable and surfaces only its code;
   a transport failure marks the connection closed (drop
   guard) so the next notice reconnects; notices are never
   replayed. The whole inject (reconnect + request) is bounded
   by the 10s timeout. *)
let mbmcp_inject_request_json ~request_id ~recipient ~item =
  J.obj
    [ ("id", J.str request_id);
      ("method", J.str "thread/inject_items");
      ( "params",
        J.obj
          [ ("threadId", J.str recipient); ("items", J.arr [ item ]) ] )
    ]

type mbmcp_inject_outcome =
  | Mbmcp_inject_accepted
  | Mbmcp_inject_rejected of int (* JSON-RPC error code *)
  | Mbmcp_inject_connection_failed
  | Mbmcp_inject_timed_out
  | Mbmcp_inject_over_budget

let mbmcp_inject_message = function
  | Mbmcp_inject_accepted -> None
  | Mbmcp_inject_rejected code ->
      Some (Printf.sprintf "app-server rejected request (code %d)" code)
  | Mbmcp_inject_connection_failed ->
      Some mbmcp_connection_failed_message
  | Mbmcp_inject_timed_out -> Some mbmcp_notify_timeout_message
  | Mbmcp_inject_over_budget -> Some mbmcp_notice_budget_message

(* Connection slot machine: a closed connection is replaced by a
   fresh empty cell under the lock; reconnects coalesce through
   the cell without serializing requests on a healthy client.
   The event drain breaks on Disconnected or any ServerRequest,
   then cancels closed and shuts the client down. *)
type mbmcp_slot_state =
  | Mbmcp_slot_empty
  | Mbmcp_slot_connecting
  | Mbmcp_slot_ready
  | Mbmcp_slot_closed

let mbmcp_slot_on_inject = function
  | Mbmcp_slot_closed -> (Mbmcp_slot_connecting, true)
  | Mbmcp_slot_empty -> (Mbmcp_slot_connecting, true)
  | (Mbmcp_slot_connecting | Mbmcp_slot_ready) as state -> (state, false)

let mbmcp_event_breaks_drain = function
  | `Disconnected | `Server_request -> true
  | `Notification | `Lagged | `Cloud_inventory_changed
  | `Thread_stream_disconnected | `Thread_stream_reconnected ->
      false

(* connect args for the shared client: no human approval, no
   auth token, experimental API on, no form elicitation, no
   opt-outs, channel capacity 1. *)
let mbmcp_connect_args ~url ~client_version =
  [ ("required_human_approval", "false");
    ("endpoint", "websocket:" ^ url);
    ("auth_token", "none");
    ("client_name", mbmcp_client_name);
    ("client_version", client_version);
    ("experimental_api", "true");
    ("mcp_server_openai_form_elicitation", "false");
    ("opt_out_notification_methods", "[]");
    ("channel_capacity", "1") ]

(* ================================================================== *)
(* 5. message-board-mcp persisted.rs: registry-backed host.          *)
(* ================================================================== *)
let mbmcp_agent_path_sql = "SELECT agent_path FROM threads WHERE id = ?"

let mbmcp_resolve_sql =
  "\nWITH RECURSIVE tree(id) AS (\n    SELECT id FROM threads WHERE id = ?\n    UNION\n    SELECT child_thread_id FROM thread_spawn_edges JOIN tree ON parent_thread_id = tree.id\n)\nSELECT threads.id FROM tree JOIN threads ON threads.id = tree.id\nWHERE (threads.id = ? AND ? = '/root' AND (agent_path IS NULL OR agent_path = '/root'))\n   OR (threads.id != ? AND agent_path = ?)\nLIMIT 2\n"

let mbmcp_no_persisted_path_message = "caller has no persisted agent path"
let mbmcp_not_in_board_message = "caller does not belong to this board"
let mbmcp_unknown_path_message =
  "unknown or ambiguous agent path in this board"
let mbmcp_root_path = "/root"

(* agent_path verdicts over the stored row: missing row ->
   ThreadNotFound(caller); stored path parses or InvalidRequest
   with the parse error; NULL path is root only for the root
   caller, else the fixed message; finally the resolved owner
   of the path must be the caller. Storage errors wrap as Io. *)
type mbmcp_persisted_verdict =
  | Mbmcp_persisted_ok of string
  | Mbmcp_persisted_thread_not_found
  | Mbmcp_persisted_invalid of string
  | Mbmcp_persisted_io of string

(* AgentPath::from_string validation, upstream wordings. *)
let mbmcp_agent_name_error name =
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

let mbmcp_agent_path_validate path =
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
                match mbmcp_agent_name_error segment with
                | Some message -> Error message
                | None -> check rest)
          in
          check segments

let mbmcp_persisted_agent_path ~caller ~root ~stored ~resolved_owner =
  match stored with
  | Error storage -> Mbmcp_persisted_io storage
  | Ok None -> Mbmcp_persisted_thread_not_found
  | Ok (Some None) ->
      if caller <> root then
        Mbmcp_persisted_invalid mbmcp_no_persisted_path_message
      else if resolved_owner <> Some caller then
        Mbmcp_persisted_invalid mbmcp_not_in_board_message
      else Mbmcp_persisted_ok mbmcp_root_path
  | Ok (Some (Some path)) -> (
      match mbmcp_agent_path_validate path with
      | Error message -> Mbmcp_persisted_invalid message
      | Ok _ ->
          if resolved_owner <> Some caller then
            Mbmcp_persisted_invalid mbmcp_not_in_board_message
          else Mbmcp_persisted_ok path)

(* resolve_agent: exactly one row wins; zero or two (LIMIT 2)
   rows are the fixed unknown/ambiguous message; a malformed
   stored id is InvalidRequest with its parse error. *)
let mbmcp_persisted_resolve ids =
  match ids with
  | [ id ] -> Ok id
  | _ -> Error mbmcp_unknown_path_message

(* current_time validates membership, then system time. notify
   without an app-server is SkippedInactive; with one, the
   recipient path is validated first, then delivered. *)
let mbmcp_persisted_notify_route ~has_app_server =
  if has_app_server then `Validate_then_deliver else `Skipped_inactive

(* ================================================================== *)
(* 6. message-board-mcp main.rs: detached HTTP entry point.          *)
(* ================================================================== *)
let mbmcp_default_listen = "127.0.0.1:7777"
let mbmcp_default_token_env = "CODEX_MESSAGE_BOARD_TOKEN"
let mbmcp_token_env_message =
  "MCP bearer token environment variable is missing or invalid"

type mbmcp_main_args = {
  mbmcp_sqlite_home : string;
  mbmcp_listen : string;
  mbmcp_allowed_hosts : string list;
  mbmcp_bearer_token_env : string;
  mbmcp_app_server_url : string option;
}

let mbmcp_main_defaults sqlite_home =
  { mbmcp_sqlite_home = sqlite_home;
    mbmcp_listen = mbmcp_default_listen;
    mbmcp_allowed_hosts = [];
    mbmcp_bearer_token_env = mbmcp_default_token_env;
    mbmcp_app_server_url = None }

(* Startup order: parse args -> read token env (missing/invalid
   UTF-8 collapses to the fixed message) -> sqlite config with
   NFS delete enforcement off -> open read-only state pool ->
   connect app-server if given -> bind listener -> print
   {"url":"http://{addr}/mcp"} -> serve with allowed hosts
   extended onto the defaults (loopback stays allowed) ->
   Ctrl-C cancels and the serve result surfaces either way.
   Bindings open the local board per call (DISCUSSION tools),
   retain it in the pool owner, map agent_path failure to
   invalid_params and board-open failure to internal_error. *)
let mbmcp_main_startup_sequence =
  [ "parse_args";
    "read_bearer_token_env";
    "sqlite_config_no_nfs_enforcement";
    "open_read_only_state_pool";
    "connect_app_server_if_given";
    "bind_listener";
    "print_url_json";
    "serve_http";
    "ctrl_c_cancels" ]

let mbmcp_main_url_json local_addr =
  J.to_string (J.obj [ ("url", J.str (mbmcp_local_url local_addr)) ])

(* ================================================================== *)
(* 7. app-server-remote-client lib.rs: events and typed errors.      *)
(* ================================================================== *)
let rc_shutdown_timeout_secs = 5

type rc_event =
  | Rc_lagged of int
  | Rc_server_notification of J.t
  | Rc_server_request of J.t
  | Rc_cloud_inventory_changed of J.t option
  | Rc_thread_stream_disconnected of J.t
  | Rc_thread_stream_reconnected of string
  | Rc_disconnected of string

type rc_in_process_event =
  | Rc_ip_lagged of int
  | Rc_ip_server_notification of J.t
  | Rc_ip_server_request of J.t

let rc_event_of_in_process = function
  | Rc_ip_lagged skipped -> Rc_lagged skipped
  | Rc_ip_server_notification n -> Rc_server_notification n
  | Rc_ip_server_request r -> Rc_server_request r

(* TypedRequestError Display, verbatim; source() is present for
   Transport and Deserialize, absent for Server. *)
type rc_typed_error =
  | Rc_transport_error of string * string (* method, io message *)
  | Rc_server_error of string * int * string * J.t option
  | Rc_deserialize_error of string * string

let rc_typed_error_display = function
  | Rc_transport_error (method_, source) ->
      Printf.sprintf "%s transport error: %s" method_ source
  | Rc_server_error (method_, code, message, data) ->
      let base = Printf.sprintf "%s failed: %s (code %d)" method_ message code in
      (match data with
       | Some value -> base ^ ", data: " ^ J.to_string value
       | None -> base)
  | Rc_deserialize_error (method_, source) ->
      Printf.sprintf "%s response decode error: %s" method_ source

let rc_typed_error_has_source = function
  | Rc_transport_error _ | Rc_deserialize_error _ -> true
  | Rc_server_error _ -> false

(* decode_typed_response layering: transport Io error first,
   then JSON-RPC error, then decode of the result value. *)
let rc_decode_typed ~method_ response decode =
  match response with
  | Error io_message -> Error (Rc_transport_error (method_, io_message))
  | Ok (Error (code, message, data)) ->
      Error (Rc_server_error (method_, code, message, data))
  | Ok (Ok value) -> (
      match decode value with
      | Ok decoded -> Ok decoded
      | Error decode_message ->
          Error (Rc_deserialize_error (method_, decode_message)))

(* ================================================================== *)
(* 8. app-server-remote-client event_queue.rs: progress coalescing.  *)
(* ================================================================== *)
(* Only McpToolCallProgress notifications coalesce, keyed by
   (thread_id, turn_id, item_id). The first update reserves a
   queue position with its message moved into the pending map
   (the queued event carries an empty message until recv
   restores the latest); later updates replace the pending
   message in place and enqueue nothing. When the pending map
   is at capacity, a progress update for a new key is dropped
   silently (send still succeeds); updates to a pending key
   always land. All other events pass through unchanged and
   are never bounded. *)
type rc_queue_event =
  | Rc_q_progress of string * string * string * string
  | Rc_q_other of rc_event

type rc_event_queue = {
  mutable rc_q_pending : ((string * string * string) * string) list;
  mutable rc_q_items : rc_queue_event list;
  rc_q_capacity : int;
}

let rc_queue_create capacity =
  { rc_q_pending = []; rc_q_items = []; rc_q_capacity = capacity }

let rc_queue_send queue event =
  match event with
  | Rc_q_progress (thread_id, turn_id, item_id, message) ->
      let key = (thread_id, turn_id, item_id) in
      if
        List.length queue.rc_q_pending >= queue.rc_q_capacity
        && not (List.mem_assoc key queue.rc_q_pending)
      then ()
      else if List.mem_assoc key queue.rc_q_pending then
        queue.rc_q_pending <-
          List.map
            (fun (k, v) -> if k = key then (k, message) else (k, v))
            queue.rc_q_pending
      else begin
        queue.rc_q_pending <- (key, message) :: queue.rc_q_pending;
        queue.rc_q_items <-
          queue.rc_q_items
          @ [ Rc_q_progress (thread_id, turn_id, item_id, "") ]
      end
  | Rc_q_other _ -> queue.rc_q_items <- queue.rc_q_items @ [ event ]

let rc_queue_recv queue =
  match queue.rc_q_items with
  | [] -> None
  | Rc_q_progress (thread_id, turn_id, item_id, _) :: rest ->
      queue.rc_q_items <- rest;
      let key = (thread_id, turn_id, item_id) in
      let message =
        match List.assoc_opt key queue.rc_q_pending with
        | Some message -> message
        | None -> ""
      in
      queue.rc_q_pending <-
        List.filter (fun (k, _) -> k <> key) queue.rc_q_pending;
      Some (Rc_q_progress (thread_id, turn_id, item_id, message))
  | event :: rest ->
      queue.rc_q_items <- rest;
      Some event

(* ================================================================== *)
(* 9. websocket_compression.rs: negotiated zstd stream protocol.     *)
(* ================================================================== *)
let rc_compression_header = "x-codex-app-server-compression"
let rc_zstd_stream_protocol = "zstd-stream-v1"
let rc_compression_level = -7
let rc_window_log = 20
let rc_compression_buffer_size = 32 * 1024
let rc_stats_interval_secs = 60
let rc_unsupported_compression_message =
  "unsupported app-server WebSocket compression protocol"
let rc_decompressed_too_large_message =
  "decompressed app-server WebSocket message exceeds size limit"
let rc_invalid_compressed_message =
  "invalid app-server WebSocket compressed message"
let rc_expected_binary_message =
  "expected compressed binary app-server message"

type rc_compression = Rc_plain | Rc_zstd

(* Missing echo selects plain text (older peers); the exact
   protocol string selects zstd; anything else is InvalidData. *)
let rc_compression_of_response_header = function
  | None -> Ok Rc_plain
  | Some value when value = rc_zstd_stream_protocol -> Ok Rc_zstd
  | Some _ -> Error rc_unsupported_compression_message

(* Cumulative per-connection/direction stats: record adds
   uncompressed/compressed/messages, reports "periodic" when
   the 60s interval has elapsed (and restarts it), "final" on
   drop. saved_percent is None until any uncompressed bytes. *)
type rc_compression_stats = {
  rc_stats_connection_id : int64;
  rc_stats_connection_kind : string;
  rc_stats_direction : string;
  mutable rc_stats_uncompressed : int64;
  mutable rc_stats_compressed : int64;
  mutable rc_stats_messages : int64;
}

let rc_stats_create ~connection_id ~connection_kind ~direction =
  { rc_stats_connection_id = connection_id;
    rc_stats_connection_kind = connection_kind;
    rc_stats_direction = direction;
    rc_stats_uncompressed = 0L;
    rc_stats_compressed = 0L;
    rc_stats_messages = 0L }

let rc_stats_record stats ~uncompressed ~compressed ~elapsed_secs =
  stats.rc_stats_uncompressed <-
    Int64.add stats.rc_stats_uncompressed (Int64.of_int uncompressed);
  stats.rc_stats_compressed <-
    Int64.add stats.rc_stats_compressed (Int64.of_int compressed);
  stats.rc_stats_messages <- Int64.succ stats.rc_stats_messages;
  if elapsed_secs >= rc_stats_interval_secs then Some "periodic"
  else None

let rc_stats_saved_percent stats =
  if stats.rc_stats_uncompressed = 0L then None
  else
    Some
      (100.0
      *. (1.0
         -. Int64.to_float stats.rc_stats_compressed
            /. Int64.to_float stats.rc_stats_uncompressed))

let rc_stats_report_message = "app-server WebSocket compression payload totals"

(* Native client connection ids count up from 1; listener ids
   are supplied. TX stats count encoded payloads even when the
   socket write later fails; RX counts decoded text length
   against compressed input length. *)
let rc_next_native_connection_id = ref 1L

let rc_codec_pair_ids = function
  | `Listener connection_id -> (connection_id, "listener")
  | `Native_client ->
      let id = !rc_next_native_connection_id in
      rc_next_native_connection_id := Int64.succ id;
      (id, "native_client")

(* ZstdEncoder (fix round 4): one persistent stream per
   direction over Codex_zstd_fse's streaming encoder (level
   -7 class, windowLog 20, flush per message, frame never
   finished between messages, fresh on reconnect). TX stats
   record encoded payloads even if the socket write later
   fails. The decoder half stays engine-bound (no zstd
   decoder in this partition); its bound verdicts are below. *)
type rc_zstd_encoder = {
  rc_encoder_stream : Codex_zstd_fse.zstd_stream_encoder;
  rc_encoder_stats : rc_compression_stats option;
}

let rc_zstd_encoder_create ?stats () =
  {
    rc_encoder_stream = Codex_zstd_fse.zstd_stream_encoder_create ();
    rc_encoder_stats = stats;
  }

let rc_zstd_encode encoder text =
  let encoded =
    Codex_zstd_fse.zstd_stream_encode encoder.rc_encoder_stream text
  in
  (match encoder.rc_encoder_stats with
   | Some stats ->
       ignore
         (rc_stats_record stats
            ~uncompressed:(String.length text)
            ~compressed:(String.length encoded) ~elapsed_secs:0)
   | None -> ());
  encoded

(* Decoder bound verdicts over the engine's per-step status:
   a step writing past the remaining budget is the size-limit
   error; a zero-progress step with input left is the invalid
   message error; zero progress with input exhausted ends the
   message; decoded bytes must be UTF-8. Any error invalidates
   the stream and the caller closes the connection. *)
type rc_decode_step = {
  rc_step_read : int;
  rc_step_written : int;
}

let rc_decode_verdict ~max_message_size steps ~input_len =
  let rec go decoded consumed = function
    | [] -> if consumed < input_len then Error rc_invalid_compressed_message else Ok decoded
    | step :: rest ->
        if step.rc_step_written > max_message_size - decoded then
          Error rc_decompressed_too_large_message
        else if step.rc_step_read = 0 && step.rc_step_written = 0 then
          if consumed < input_len then Error rc_invalid_compressed_message
          else Ok decoded
        else
          go (decoded + step.rc_step_written)
            (consumed + step.rc_step_read) rest
  in
  go 0 0 steps

(* ================================================================== *)
(* 10. remote_websocket.rs: negotiated compression framing.          *)
(* ================================================================== *)
let rc_default_max_frame_bytes = 16 lsl 20
let rc_max_unfragmented_header =
  "x-codex-websocket-max-unfragmented-message-bytes"

(* Advertised cap: parse as usize, keep only positive values,
   default 16MiB, and never exceed 16MiB. An unparseable or
   non-UTF8 value falls back to the default. *)
let rc_max_frame_bytes header_value =
  let parsed =
    match header_value with
    | Some value -> int_of_string_opt value
    | None -> None
  in
  let value =
    match parsed with
    | Some v when v > 0 -> v
    | _ -> rc_default_max_frame_bytes
  in
  min value rc_default_max_frame_bytes

(* Inbound: with a codec, binary frames decode to text and a
   text frame is InvalidData with the fixed message; without
   a codec everything passes through. A prior write failure
   makes next() report BrokenPipe immediately. *)
type rc_inbound =
  | Rc_in_text of string
  | Rc_in_binary of string
  | Rc_in_other

type rc_inbound_verdict =
  | Rc_in_deliver_text of string
  | Rc_in_decode_binary of string
  | Rc_in_passthrough
  | Rc_in_invalid_data of string
  | Rc_in_broken_pipe

let rc_inbound_verdict ~write_failed ~has_codec = function
  | _ when write_failed -> Rc_in_broken_pipe
  | Rc_in_binary bytes when has_codec -> Rc_in_decode_binary bytes
  | Rc_in_text _ when has_codec ->
      Rc_in_invalid_data rc_expected_binary_message
  | Rc_in_text text -> Rc_in_deliver_text text
  | Rc_in_binary _ | Rc_in_other -> Rc_in_passthrough

(* Outbound: plain sends one text frame. Compressed sends one
   binary frame when the encoded bytes fit the frame cap,
   otherwise fragments into cap-sized frames (first Binary,
   rest Continue, fin on the last) then flushes. Any write
   error latches write_failed: the compression history may be
   ahead of the receiver, so later sends fail BrokenPipe. *)
type rc_send_plan =
  | Rc_send_text_frame
  | Rc_send_binary_frame
  | Rc_send_fragments of int list (* chunk sizes in order *)
  | Rc_send_broken_pipe

let rc_send_plan ~write_failed ~has_codec ~encoded_len ~max_frame_bytes =
  if write_failed then Rc_send_broken_pipe
  else if not has_codec then Rc_send_text_frame
  else if encoded_len <= max_frame_bytes then Rc_send_binary_frame
  else
    let rec chunks remaining acc =
      if remaining <= 0 then List.rev acc
      else
        let chunk = min remaining max_frame_bytes in
        chunks (remaining - chunk) (chunk :: acc)
    in
    Rc_send_fragments (chunks encoded_len [])

let rc_fragment_opcodes count =
  List.init count (fun i -> if i = 0 then "binary" else "continue")

(* Stack aggregate for the root adoption trace. *)
let board_mcp_stack =
  [ "message_board_mcp_adapter";
    "message_board_mcp_http";
    "message_board_mcp_local";
    "message_board_mcp_app_server_notifications";
    "message_board_mcp_persisted_host";
    "message_board_mcp_main";
    "remote_client_events";
    "remote_client_event_queue";
    "remote_client_websocket_compression";
    "remote_client_remote_websocket" ]
