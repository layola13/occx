(* MCP elicitation client service + resource client/origin
   bodies (tools side).  Transcription only, no server is
   contacted and no credential value is represented
   (hard rule to 2026-12-24 07:36 CST).

   Upstream, by section:
   1. rmcp-client/src/elicitation_client_service.rs --
      capability projection from client extensions,
      request dispatch order (typed elicitation, custom
      elicitation/create, user-verification mode, legacy
      openai/form, openai elicitation form, invalid mode,
      logging fallback), early-cancellation retention with
      saturation, create_elicitation cancellation races,
      restore_context_meta, custom/openai form parsing,
      legacy vs modern (2026-07-28) result rendering.
   2. rmcp-client/src/logging_client_handler.rs --
      notification log lines and logging-level routing.
   3. codex-mcp/src/resource_client.rs -- resource page /
      read / event catalog shapes, event stream open/recv/
      cancel state machine, cache-key identities,
      codex-apps resource listing routing, conversion
      error wordings.
   4. codex-mcp/src/resource_origin.rs -- bounded widget/
      link provenance (64 origins, 1024 bytes), checkpoint
      validation, event observation, rollback, link
      annotation anti-spoofing, read-for-origin gates and
      metadata injection order.
   5. codex-mcp/src/event_stream.rs -- opener access-change
      race, auth identity matching, decline elicitation
      for event clients, startup timeout selection.

   ococ reuse (copy-style, unchanged): Codex_json value /
   member / rendering for params, meta and content blocks;
   Codex_mcp_rmcp capability constants are mirrored where
   upstream names coincide.  ococ lib/mcp*.ml carry
   opencode MCP semantics and are not reused; no
   ocaml_opencode_lib link. *)

module Json = Codex_json

(* ---------- small string helpers (local, semantic) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 in
  let b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let is_blank s = trim s = ""

let json_string = function Json.String s -> Some s | _ -> None

let json_object_fields = function
  | Json.Object fields -> Some fields
  | _ -> None

let assoc_replace key value fields =
  (* serde_json Map insert: existing key keeps its slot. *)
  if List.mem_assoc key fields then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields
  else fields @ [ (key, value) ]

let assoc_remove key fields =
  List.filter (fun (k, _) -> k <> key) fields

(* ============================================================ *)
(* 1. elicitation_client_service.rs                             *)
(* ============================================================ *)

let mcp_progress_token_meta_key = "progressToken"
let mcp_elicitation_create_method = "elicitation/create"
let openai_form_method = "openai/form"
let openai_elicitation_method = "openai/elicitation/create"
let openai_elicitation_extension_id = "openai/elicitation"
let modern_protocol_version = "2026-07-28"
let max_early_cancellations = 1024
let max_early_cancellation_id_bytes = 1024

(* Extension settings are the client capability map:
   extension id -> settings value.  Support flags are
   derived exactly as upstream derives them in new(). *)
type elicitation_capabilities = {
  supports_openai_form : bool;
  supports_openai_elicitation_form : bool;
  supports_user_verification : bool;
}

let extension_setting extensions id key =
  match List.assoc_opt id extensions with
  | Some settings -> Json.member key settings
  | None -> None

let setting_is_object extensions id key =
  match extension_setting extensions id key with
  | Some (Json.Object _) -> true
  | _ -> false

let elicitation_capabilities_of_extensions extensions =
  {
    supports_openai_form =
      List.mem_assoc openai_form_method extensions;
    supports_openai_elicitation_form =
      setting_is_object extensions openai_elicitation_extension_id
        "form";
    supports_user_verification =
      setting_is_object extensions openai_elicitation_extension_id
        "userVerification";
  }

(* Request ids keep the rmcp two-shape identity. *)
type request_id = Request_id_number of int | Request_id_string of string

let request_id_equal a b = a = b

let request_id_render = function
  | Request_id_number n -> string_of_int n
  | Request_id_string s -> s

(* Elicitation variants carried to the host callback.  The
   Mcp variant keeps its params as JSON (typed upstream);
   form variants split meta/message/requestedSchema. *)
type elicitation =
  | Elicitation_mcp of Json.t
  | Elicitation_openai_form of {
      meta : Json.t option;
      message : string;
      requested_schema : Json.t;
    }
  | Elicitation_openai_elicitation_form of {
      meta : Json.t option;
      message : string;
      requested_schema : Json.t;
    }
  | Elicitation_user_verification of {
      meta : Json.t option;
      params : Json.t;
    }

let elicitation_is_user_verification = function
  | Elicitation_user_verification _ -> true
  | _ -> false

type elicitation_action = Action_accept | Action_decline | Action_cancel

let elicitation_action_name = function
  | Action_accept -> "accept"
  | Action_decline -> "decline"
  | Action_cancel -> "cancel"

type elicitation_response = {
  action : elicitation_action;
  content : Json.t option;
  meta : Json.t option;
}

(* UserVerificationReason meta rendering is owned by the
   user_verification module upstream; only the two reasons
   this service itself produces are named here. *)
type verification_cancel_reason =
  | Reason_interrupted
  | Reason_approval_unavailable

let verification_reason_name = function
  | Reason_interrupted -> "interrupted"
  | Reason_approval_unavailable -> "approvalUnavailable"

let cancelled_response ~user_verification reason =
  {
    action = Action_cancel;
    content = None;
    meta =
      (if user_verification then
         Some
           (Json.Object
              [ ("openai/userVerificationReason",
                 Json.String (verification_reason_name reason)) ])
       else None);
  }

(* ---- verification cancellations: pending + early + saturated ---- *)

type verification_cancellations = {
  mutable pending : request_id list;
  mutable early : request_id list;
  mutable saturated : bool;
}

let verification_cancellations_create () =
  { pending = []; early = []; saturated = false }

(* Admission at create_elicitation entry.  A saturated set
   or a retained early cancellation cancels immediately,
   before the pause state is entered; saturation reports
   ApprovalUnavailable, an early hit reports Interrupted.
   Otherwise the id is registered pending (the returned
   guard removes it on drop, modelled by
   verification_pending_drop). *)
type elicitation_admission =
  | Admission_cancelled of elicitation_response
  | Admission_pending

let elicitation_admit cancellations id ~user_verification =
  if cancellations.saturated then
    Admission_cancelled
      (cancelled_response ~user_verification Reason_approval_unavailable)
  else if List.exists (request_id_equal id) cancellations.early then (
    cancellations.early <-
      List.filter
        (fun early -> not (request_id_equal early id))
        cancellations.early;
    Admission_cancelled
      (cancelled_response ~user_verification Reason_interrupted))
  else (
    cancellations.pending <- id :: cancellations.pending;
    Admission_pending)

let verification_pending_drop cancellations id =
  cancellations.pending <-
    List.filter (fun p -> not (request_id_equal p id)) cancellations.pending

(* CancelledNotification handling.  A pending id is woken
   and removed.  An unknown id is retained early, bounded
   in count (1024) and in string-id size (>1024 bytes):
   hitting either bound saturates the connection and
   clears the early set; early entries are never evicted
   individually.  Duplicate early ids are ignored, and a
   saturated set records nothing further.  Returns true
   when a pending waiter was woken. *)
let verification_note_cancelled cancellations id =
  if List.exists (request_id_equal id) cancellations.pending then (
    verification_pending_drop cancellations id;
    true)
  else if
    (not cancellations.saturated)
    && not (List.exists (request_id_equal id) cancellations.early)
  then (
    let oversized =
      match id with
      | Request_id_string s ->
          String.length s > max_early_cancellation_id_bytes
      | Request_id_number _ -> false
    in
    if List.length cancellations.early = max_early_cancellations
       || oversized
    then (
      cancellations.saturated <- true;
      cancellations.early <- [])
    else cancellations.early <- id :: cancellations.early;
    false)
  else false

(* create_elicitation race: biased select over the request
   cancellation token, the verification cancel channel and
   the host callback, in that priority order.  A host
   error becomes an internal error carrying its wording;
   a user-verification response is validated afterwards,
   other responses pass through untouched. *)
type elicitation_race_outcome =
  | Race_context_cancelled
  | Race_verification_cancelled
  | Race_host_responded of elicitation_response
  | Race_host_failed of string

type elicitation_create_result =
  | Create_responded of elicitation_response
  | Create_internal_error of string

let elicitation_create_finish ~user_verification ~validate outcome =
  match outcome with
  | Race_context_cancelled | Race_verification_cancelled ->
      Create_responded
        (cancelled_response ~user_verification Reason_interrupted)
  | Race_host_failed message -> Create_internal_error message
  | Race_host_responded response ->
      Create_responded
        (if user_verification then validate response else response)

(* ---- restore_context_meta ---- *)

(* RMCP lifts JSON-RPC _meta into the request context.
   progressToken is removed; an empty remainder leaves the
   request untouched.  Mcp params get-or-insert their meta
   object and extend it (context wins per key); form and
   verification variants get-or-insert a JSON object meta
   and extend only when the existing meta is an object --
   a non-object meta silently drops the context meta. *)
let restore_context_meta request context_meta =
  let context_meta =
    assoc_remove mcp_progress_token_meta_key context_meta
  in
  if context_meta = [] then request
  else
    let extend fields =
      List.fold_left
        (fun acc (k, v) -> assoc_replace k v acc)
        fields context_meta
    in
    match request with
    | Elicitation_mcp params -> (
        match json_object_fields params with
        | None -> request
        | Some fields ->
            let meta_fields =
              match List.assoc_opt "_meta" fields with
              | Some (Json.Object meta) -> meta
              | _ -> []
            in
            Elicitation_mcp
              (Json.Object
                 (assoc_replace "_meta"
                    (Json.Object (extend meta_fields))
                    fields)))
    | Elicitation_openai_form form ->
        let meta =
          match form.meta with
          | None -> Some (Json.Object (extend []))
          | Some (Json.Object fields) -> Some (Json.Object (extend fields))
          | Some other -> Some other
        in
        Elicitation_openai_form { form with meta }
    | Elicitation_openai_elicitation_form form ->
        let meta =
          match form.meta with
          | None -> Some (Json.Object (extend []))
          | Some (Json.Object fields) -> Some (Json.Object (extend fields))
          | Some other -> Some other
        in
        Elicitation_openai_elicitation_form { form with meta }
    | Elicitation_user_verification verification ->
        let meta =
          match verification.meta with
          | None -> Some (Json.Object (extend []))
          | Some (Json.Object fields) -> Some (Json.Object (extend fields))
          | Some other -> Some other
        in
        Elicitation_user_verification { verification with meta }

(* ---- request parsing ---- *)

type elicitation_parse_error =
  | Parse_missing_params
  | Parse_invalid_params of string

let elicitation_parse_error_wording = function
  | Parse_missing_params -> "missing params"
  | Parse_invalid_params message -> message

(* custom_mcp_elicitation: params required, then typed
   ElicitRequestParams deserialization; a legacy form
   without mode defaults to form upstream and schema
   defaults are preserved verbatim in the params value. *)
let custom_mcp_elicitation params =
  match params with
  | None -> Error Parse_missing_params
  | Some (Json.Object _ as value) -> Ok (Elicitation_mcp value)
  | Some _ ->
      Error
        (Parse_invalid_params "invalid type: expected elicitation params")

(* OpenAiFormRequestParams: _meta optional, message and
   requestedSchema required (camelCase on the wire). *)
let parse_openai_form_params params =
  match params with
  | None -> Error Parse_missing_params
  | Some value -> (
      match
        ( Json.member "message" value |> Option.map json_string,
          Json.member "requestedSchema" value )
      with
      | Some (Some message), Some requested_schema ->
          Ok (Json.member "_meta" value, message, requested_schema)
      | _ ->
          Error
            (Parse_invalid_params
               "missing field `message` or `requestedSchema`"))

let openai_form_elicitation params =
  match parse_openai_form_params params with
  | Error e -> Error e
  | Ok (meta, message, requested_schema) ->
      Ok (Elicitation_openai_form { meta; message; requested_schema })

(* OpenAiElicitationRequestParams is internally tagged by
   mode; only "form" exists, anything else fails the tag. *)
let openai_elicitation_form params =
  match params with
  | None -> Error Parse_missing_params
  | Some value -> (
      match Json.member "mode" value with
      | Some (Json.String "form") -> (
          match parse_openai_form_params params with
          | Error e -> Error e
          | Ok (meta, message, requested_schema) ->
              Ok
                (Elicitation_openai_elicitation_form
                   { meta; message; requested_schema }))
      | Some (Json.String other) ->
          Error
            (Parse_invalid_params
               ("unknown variant `" ^ other ^ "`, expected `form`"))
      | _ -> Error (Parse_invalid_params "missing field `mode`"))

(* ---- dispatch order ---- *)

(* handle_request match order, transcribed: typed
   ElicitRequest first; custom elicitation/create; custom
   openai/elicitation/create in user-verification mode
   (only when supported); custom openai/form (only when
   supported); custom openai/elicitation/create form
   (only when supported); openai/elicitation/create with
   verification support but an unmatched mode is
   invalid_params "invalid elicitation mode"; everything
   else falls through to the logging handler. *)
type server_request_kind =
  | Request_typed_elicit
  | Request_custom of { method_ : string; mode : string option }
  | Request_other

type elicitation_dispatch =
  | Dispatch_mcp_typed
  | Dispatch_mcp_custom
  | Dispatch_user_verification
  | Dispatch_openai_form
  | Dispatch_openai_elicitation_form
  | Dispatch_invalid_mode
  | Dispatch_logging_fallback

let elicitation_dispatch capabilities ~user_verification_mode request =
  match request with
  | Request_typed_elicit -> Dispatch_mcp_typed
  | Request_custom { method_; _ }
    when method_ = mcp_elicitation_create_method ->
      Dispatch_mcp_custom
  | Request_custom { method_; mode }
    when method_ = openai_elicitation_method
         && capabilities.supports_user_verification
         && mode = Some user_verification_mode ->
      Dispatch_user_verification
  | Request_custom { method_; _ }
    when method_ = openai_form_method
         && capabilities.supports_openai_form ->
      Dispatch_openai_form
  | Request_custom { method_; _ }
    when method_ = openai_elicitation_method
         && capabilities.supports_openai_elicitation_form ->
      Dispatch_openai_elicitation_form
  | Request_custom { method_; _ }
    when method_ = openai_elicitation_method
         && capabilities.supports_user_verification ->
      Dispatch_invalid_mode
  | Request_custom _ | Request_other -> Dispatch_logging_fallback

let invalid_elicitation_mode_wording = "invalid elicitation mode"

(* Modern sessions (peer protocol >= 2026-07-28) receive
   the typed ElicitResult; older sessions receive the
   custom result object.  Only the typed/custom MCP paths
   branch on this; openai paths always render custom. *)
let modern_session peer_protocol_version =
  match peer_protocol_version with
  | Some version -> version >= modern_protocol_version
  | None -> false

(* CreateElicitationResultWithMeta: action always, content
   and _meta skipped when absent. *)
let elicitation_response_result response =
  let fields = [ ("action", Json.String (elicitation_action_name response.action)) ] in
  let fields =
    match response.content with
    | Some content -> fields @ [ ("content", content) ]
    | None -> fields
  in
  let fields =
    match response.meta with
    | Some meta -> fields @ [ ("_meta", meta) ]
    | None -> fields
  in
  Json.Object fields

(* typed_elicitation_result: same fields, but a non-object
   meta is invalid_params with the value rendered inline. *)
let typed_elicitation_result response =
  match response.meta with
  | None | Some (Json.Object _) -> Ok (elicitation_response_result response)
  | Some meta ->
      Error
        ("MCP elicitation response _meta must be an object, got "
        ^ Json.to_string meta)

let elicitation_result_for_session ~modern response =
  if modern then typed_elicitation_result response
  else Ok (elicitation_response_result response)

(* for_request: the per-request service clone replaces
   only the send callback and pause state; capabilities,
   handler info and the shared cancellation registry are
   retained, so early cancellations survive isolation. *)
type elicitation_service = {
  capabilities : elicitation_capabilities;
  cancellations : verification_cancellations;
  pause_depth : int ref;
}

let elicitation_service_create extensions =
  {
    capabilities = elicitation_capabilities_of_extensions extensions;
    cancellations = verification_cancellations_create ();
    pause_depth = ref 0;
  }

let elicitation_service_for_request service =
  { service with pause_depth = ref 0 }

(* ElicitationPauseState enter/drop pairing, modelled as a
   depth counter the host brackets around the callback. *)
let elicitation_pause_enter service = incr service.pause_depth

let elicitation_pause_exit service =
  if !(service.pause_depth) > 0 then decr service.pause_depth

(* ============================================================ *)
(* 2. logging_client_handler.rs                                 *)
(* ============================================================ *)

type logging_level =
  | Level_emergency
  | Level_alert
  | Level_critical
  | Level_error
  | Level_warning
  | Level_notice
  | Level_info
  | Level_debug

let logging_level_name = function
  | Level_emergency -> "Emergency"
  | Level_alert -> "Alert"
  | Level_critical -> "Critical"
  | Level_error -> "Error"
  | Level_warning -> "Warning"
  | Level_notice -> "Notice"
  | Level_info -> "Info"
  | Level_debug -> "Debug"

type log_severity = Severity_error | Severity_warn | Severity_info
  | Severity_debug

let logging_severity = function
  | Level_emergency | Level_alert | Level_critical | Level_error ->
      Severity_error
  | Level_warning -> Severity_warn
  | Level_notice | Level_info -> Severity_info
  | Level_debug -> Severity_debug

let opt_debug = function None -> "None" | Some s -> "Some(\"" ^ s ^ "\")"

let log_cancelled request_id reason =
  Printf.sprintf "MCP server cancelled request (request_id: %s, reason: %s)"
    (opt_debug (Option.map request_id_render request_id))
    (opt_debug reason)

let log_progress token progress total message =
  Printf.sprintf
    "MCP server progress notification (token: %s, progress: %g, total: %s, \
     message: %s)"
    token progress
    (match total with None -> "None" | Some t -> Printf.sprintf "Some(%g)" t)
    (opt_debug message)

let log_resource_updated uri =
  "MCP server resource updated (uri: " ^ uri ^ ")"

let log_resource_list_changed = "MCP server resource list changed"
let log_tool_list_changed = "MCP server tool list changed"
let log_prompt_list_changed = "MCP server prompt list changed"

let log_logging_message level logger data =
  ( logging_severity level,
    Printf.sprintf "MCP server log message (level: %s, logger: %s, data: %s)"
      (logging_level_name level) (opt_debug logger)
      (Json.to_string data) )

(* The logging handler's own create_elicitation forwards
   typed params to the same host callback and converts
   the response Into ElicitResult; host failure is an
   internal error with the host wording. *)
let logging_create_elicitation outcome =
  match outcome with
  | Race_host_responded response -> Ok response
  | Race_host_failed message -> Error message
  | Race_context_cancelled | Race_verification_cancelled ->
      Ok (cancelled_response ~user_verification:false Reason_interrupted)

(* ============================================================ *)
(* 3. resource_client.rs                                        *)
(* ============================================================ *)

let codex_apps_server_name = "codex_apps"
let event_stream_cancel_timeout_secs = 30
let event_stream_cancel_reason = "event subscription closed"

type resource_page = {
  resources : Json.t list;
  next_cursor : string option;
}

(* CodexAppsResourceListParams: cursor skipped when absent,
   mimeType always present; the filter applies per page,
   so continuations must repeat it. *)
let codex_apps_resource_list_params cursor mime_type =
  let fields =
    match cursor with
    | Some cursor -> [ ("cursor", Json.String cursor) ]
    | None -> []
  in
  Json.Object (fields @ [ ("mimeType", Json.String mime_type) ])

let codex_apps_catalog_mime_type mime_type =
  mime_type = "mcp/plugin" || mime_type = "mcp/skill"

type event_definition = {
  event_name : string;
  event_description : string;
  event_delivery : string list;
  event_input_schema : Json.t;
  event_payload_schema : Json.t;
}

let event_definition_of_json value =
  match
    ( Json.member "name" value,
      Json.member "description" value,
      Json.member "delivery" value,
      Json.member "inputSchema" value,
      Json.member "payloadSchema" value )
  with
  | ( Some (Json.String name),
      Some (Json.String description),
      Some (Json.Array delivery),
      Some input_schema,
      Some payload_schema ) ->
      let delivery =
        List.filter_map json_string delivery
      in
      if List.length delivery
         <> (match Json.member "delivery" value with
             | Some (Json.Array items) -> List.length items
             | _ -> 0)
      then None
      else
        Some
          {
            event_name = name;
            event_description = description;
            event_delivery = delivery;
            event_input_schema = input_schema;
            event_payload_schema = payload_schema;
          }
  | _ -> None

type event_notification = {
  notification_method : string;
  notification_params : Json.t option;
}

(* Event stream params: name + arguments, _meta inserted
   only when request meta is supplied. *)
let event_stream_params event_name arguments request_meta =
  let fields =
    [ ("name", Json.String event_name); ("arguments", arguments) ]
  in
  let fields =
    match request_meta with
    | Some meta -> fields @ [ ("_meta", Json.Object meta) ]
    | None -> fields
  in
  Json.Object fields

let event_stream_open_error_context = "events/stream request failed"

(* recv() biased select: server removal first (cancel +
   error), then a queued notification, then request
   completion.  Notification metadata is folded back into
   params._meta, creating the params object when absent;
   empty metadata leaves params untouched.  Completion
   mapping: Ok, Cancelled, TransportClosed and a dropped
   handle all end the stream as None; any other service
   error propagates.  Either completion branch clears
   request and client. *)
type event_stream_state = {
  mutable stream_open : bool;
  mutable stream_client_held : bool;
}

type event_stream_recv =
  | Recv_server_removed
  | Recv_notification of event_notification
  | Recv_ended
  | Recv_failed of string

let event_notification_with_meta method_ params metadata =
  let params =
    if metadata = [] then params
    else
      let fields =
        match params with
        | Some (Json.Object fields) -> fields
        | _ -> []
      in
      Some
        (Json.Object
           (assoc_replace "_meta" (Json.Object metadata) fields))
  in
  { notification_method = method_; notification_params = params }

type event_stream_completion =
  | Completion_ok
  | Completion_cancelled
  | Completion_transport_closed
  | Completion_handle_dropped
  | Completion_service_error of string

let event_stream_recv_completion state completion =
  state.stream_open <- false;
  state.stream_client_held <- false;
  match completion with
  | Completion_ok | Completion_cancelled | Completion_transport_closed
  | Completion_handle_dropped ->
      Recv_ended
  | Completion_service_error message -> Recv_failed message

let event_stream_server_removed state =
  (* cancel() runs before the error is returned. *)
  state.stream_open <- false;
  state.stream_client_held <- false;
  Recv_server_removed

let hosted_event_server_removed_wording =
  "hosted MCP event server was removed"

(* cancel(): take the request once, drop the notification
   receiver first, then spawn a bounded (30s) cancel with
   the fixed reason, dropping the client afterwards.
   Drop of the stream is exactly cancel(); a second
   cancel is a no-op.  Steps are returned for the host. *)
type event_stream_cancel_step =
  | Cancel_drop_notifications
  | Cancel_spawn_bounded of { timeout_secs : int; reason : string }
  | Cancel_drop_client

let event_stream_cancel_steps state =
  if not state.stream_open then []
  else (
    state.stream_open <- false;
    state.stream_client_held <- false;
    [
      Cancel_drop_notifications;
      Cancel_spawn_bounded
        {
          timeout_secs = event_stream_cancel_timeout_secs;
          reason = event_stream_cancel_reason;
        };
      Cancel_drop_client;
    ])

(* Cache-key identities: pointer equality, never content.
   Ids here stand for allocation identity. *)
type resource_client_cache_key = { connection_set_id : int }

let resource_client_cache_key_equal a b =
  a.connection_set_id = b.connection_set_id

type resource_server_cache_key = {
  connection_id : int;
  generation : int;
}

let resource_server_cache_key_equal a b =
  a.connection_id = b.connection_id && a.generation = b.generation

type resource_client_auth_key = {
  auth_generation_id : int;
  auth_server : string;
  auth_available : bool;
}

let resource_client_auth_key_equal a b =
  a.auth_generation_id = b.auth_generation_id
  && a.auth_server = b.auth_server
  && a.auth_available = b.auth_available

let resource_client_debug = "McpResourceClient { .. }"

(* list_resources: cursor presence alone decides whether
   paginated params are sent; unknown server wording is
   exact; conversion failures carry their contexts. *)
let unknown_mcp_server_wording server =
  "unknown MCP server '" ^ server ^ "'"

let list_resources_params cursor =
  Option.map (fun cursor -> Json.Object [ ("cursor", Json.String cursor) ])
    cursor

let resource_serialize_context = "failed to serialize MCP resource"
let resource_convert_context = "failed to convert MCP resource"

let resource_content_serialize_context =
  "failed to serialize MCP resource content"

let resource_content_convert_context =
  "failed to convert MCP resource content"

(* list_codex_apps_resources routing: catalog mime types
   may use the early-discovery connection when present;
   everything else waits for the managed client.  Result
   shapes: typed ListResourcesResult, custom result
   re-parsed, anything else is the unexpected wording. *)
type codex_apps_list_route = Route_early_discovery | Route_managed_client

let codex_apps_list_route mime_type ~early_available =
  if codex_apps_catalog_mime_type mime_type && early_available then
    Route_early_discovery
  else Route_managed_client

let codex_apps_params_serialize_context =
  "failed to serialize Codex Apps resource params"

let codex_apps_list_failed_context =
  "resources/list failed for `codex_apps`"

let codex_apps_list_invalid_context =
  "resources/list returned invalid resources"

let codex_apps_list_unexpected_wording =
  "resources/list returned an unexpected MCP result"

type server_result_kind =
  | Result_list_resources
  | Result_custom
  | Result_other

let codex_apps_list_result_accepted = function
  | Result_list_resources | Result_custom -> true
  | Result_other -> false

(* list_events / open_event_stream always address the
   codex_apps event server; events/list sends no params
   and requires a custom result. *)
let events_list_method = "events/list"
let events_stream_method = "events/stream"
let events_list_failed_context = "events/list request failed"

let events_list_unexpected_wording =
  "events/list returned an unexpected MCP result"

let events_list_invalid_context =
  "events/list returned invalid event definitions"

let events_list_result_accepted = function
  | Result_custom -> true
  | Result_list_resources | Result_other -> false

(* read_resource builds params from the uri alone and
   reads through the latest runtime with no environment
   override. *)
let read_resource_params uri = Json.Object [ ("uri", Json.String uri) ]

(* ============================================================ *)
(* 4. resource_origin.rs                                        *)
(* ============================================================ *)

let max_origins = 64
let max_origin_bytes = 1024

type resource_origin = {
  origin_call_id : string;
  origin_turn_id : string option;
  origin_tool : string;
  origin_connector_id : string;
  origin_link_id : string option;
  origin_uri : string;
  origin_ambiguous_account : bool;
}

let origin_bytes origin =
  String.length origin.origin_call_id
  + (match origin.origin_turn_id with None -> 0 | Some t -> String.length t)
  + String.length origin.origin_tool
  + String.length origin.origin_connector_id
  + (match origin.origin_link_id with None -> 0 | Some l -> String.length l)
  + String.length origin.origin_uri

type resource_origins = {
  mutable widgets : resource_origin list;
  mutable links : resource_origin list;
  mutable turns : string list;
  mutable current_turn_id : string option;
}

let resource_origins_create () =
  { widgets = []; links = []; turns = []; current_turn_id = None }

let resource_origins_reset origins =
  origins.widgets <- [];
  origins.links <- [];
  origins.turns <- [];
  origins.current_turn_id <- None

(* set_resource_target: connector_id and link_id meta are
   always inserted, link_id as JSON null when absent. *)
let set_resource_target meta connector_id link_id =
  let meta = assoc_replace "connector_id" (Json.String connector_id) meta in
  assoc_replace "link_id"
    (match link_id with Some id -> Json.String id | None -> Json.Null)
    meta

type origin_checkpoint = {
  checkpoint_origins : resource_origin list;
  checkpoint_turns : string list;
  checkpoint_current_turn_id : string option;
}

(* checkpoint exists only when widgets are non-empty;
   links are never checkpointed. *)
let origins_checkpoint origins =
  if origins.widgets = [] then None
  else
    Some
      {
        checkpoint_origins = origins.widgets;
        checkpoint_turns = origins.turns;
        checkpoint_current_turn_id = origins.current_turn_id;
      }

(* restore validates every bound before installing; any
   violation resets to empty rather than partially
   restoring.  Links restart empty. *)
let origins_restore_checkpoint origins checkpoint =
  let invalid =
    List.length checkpoint.checkpoint_origins > max_origins
    || List.exists
         (fun origin ->
           origin_bytes origin > max_origin_bytes
           || is_blank origin.origin_connector_id)
         checkpoint.checkpoint_origins
    || List.length checkpoint.checkpoint_turns > max_origins
    || List.exists
         (fun turn -> String.length turn > max_origin_bytes)
         checkpoint.checkpoint_turns
    || (match checkpoint.checkpoint_current_turn_id with
        | Some turn -> String.length turn > max_origin_bytes
        | None -> false)
  in
  if invalid then resource_origins_reset origins
  else (
    origins.widgets <- checkpoint.checkpoint_origins;
    origins.links <- [];
    origins.turns <- checkpoint.checkpoint_turns;
    origins.current_turn_id <- checkpoint.checkpoint_current_turn_id)

(* insert: oversized origins are dropped; an existing
   (call_id, uri) pair is replaced in place at the back;
   capacity evicts from the front before pushing. *)
let origins_insert queue origin =
  if origin_bytes origin > max_origin_bytes then queue
  else
    let kept =
      List.filter
        (fun existing ->
          existing.origin_call_id <> origin.origin_call_id
          || existing.origin_uri <> origin.origin_uri)
        queue
    in
    let kept =
      if List.length kept >= max_origins then
        match kept with _ :: rest -> rest | [] -> []
      else kept
    in
    kept @ [ origin ]

(* URI scheme extraction for the plugin/skill exclusion;
   unparseable URIs are not remembered as links.  Scheme
   comparison is on the parsed (lowercased) scheme. *)
let uri_scheme uri =
  let n = String.length uri in
  let rec scan i =
    if i >= n then None
    else
      let c = uri.[i] in
      if c = ':' then
        if i = 0 then None
        else Some (String.lowercase_ascii (String.sub uri 0 i))
      else if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9' && i > 0)
        || ((c = '+' || c = '-' || c = '.') && i > 0)
      then scan (i + 1)
      else None
  in
  scan 0

let link_uri_remembered uri =
  match uri_scheme uri with
  | Some ("plugin" | "skill") -> false
  | Some _ -> true
  | None -> false

(* remember(): only codex_apps calls with a non-blank
   connector are retained.  A blank link id becomes None.
   Ambiguity: a non-blank arguments.link_id differing
   from the retained link id.  Widgets key on the app
   resource uri; links additionally require a link id, a
   non-error result, resource_link blocks with a uri, and
   a non-plugin/skill scheme. *)
let origins_remember origins ~call_id ~turn_id ~server ~tool ~arguments
    ~connector_id ~link_id ~uri ~result_is_error ~result_content =
  if server <> codex_apps_server_name then ()
  else
    match connector_id with
    | None -> ()
    | Some connector when is_blank connector -> ()
    | Some connector ->
        let link_id =
          match link_id with
          | Some id when not (is_blank id) -> Some id
          | _ -> None
        in
        let ambiguous_account =
          match Json.member "link_id" arguments with
          | Some (Json.String argument_link)
            when not (is_blank argument_link) ->
              Some argument_link <> link_id
          | _ -> false
        in
        let origin uri =
          {
            origin_call_id = call_id;
            origin_turn_id = turn_id;
            origin_tool = tool;
            origin_connector_id = connector;
            origin_link_id = link_id;
            origin_uri = uri;
            origin_ambiguous_account = ambiguous_account;
          }
        in
        (match uri with
         | Some uri -> origins.widgets <- origins_insert origins.widgets (origin uri)
         | None -> ());
        if link_id <> None && result_is_error <> Some true then
          List.iter
            (fun block ->
              match
                (Json.member "type" block, Json.member "uri" block)
              with
              | Some (Json.String "resource_link"), Some (Json.String uri)
                when link_uri_remembered uri ->
                  origins.links <- origins_insert origins.links (origin uri)
              | _ -> ())
            result_content

(* observe(): turn starts are length-gated and deduped
   against the back of the turn queue (capacity evicts
   front); completed MCP items remember under their own
   turn; successful legacy call ends remember under the
   current turn with null arguments when absent; rollback
   pops turns and retains only origins of other known
   turns, resetting entirely when turns run out. *)
type origin_event =
  | Event_turn_started of string
  | Event_item_completed of {
      item_turn_id : string;
      item_call_id : string;
      item_completed : bool;
      item_server : string;
      item_tool : string;
      item_arguments : Json.t;
      item_connector_id : string option;
      item_link_id : string option;
      item_uri : string option;
      item_result_is_error : bool option;
      item_result_content : Json.t list;
    }
  | Event_tool_call_end of {
      end_call_id : string;
      end_success : bool;
      end_server : string;
      end_tool : string;
      end_arguments : Json.t option;
      end_connector_id : string option;
      end_link_id : string option;
      end_uri : string option;
      end_result_is_error : bool option;
      end_result_content : Json.t list;
    }
  | Event_thread_rolled_back of int
  | Event_other

let origins_observe origins event =
  match event with
  | Event_turn_started turn_id
    when String.length turn_id <= max_origin_bytes ->
      origins.current_turn_id <- Some turn_id;
      let back =
        match List.rev origins.turns with
        | last :: _ -> Some last
        | [] -> None
      in
      if back <> Some turn_id then (
        origins.turns <- origins.turns @ [ turn_id ];
        if List.length origins.turns > max_origins then
          origins.turns <-
            (match origins.turns with _ :: rest -> rest | [] -> []))
  | Event_turn_started _ -> ()
  | Event_item_completed item ->
      if item.item_completed then
        origins_remember origins ~call_id:item.item_call_id
          ~turn_id:(Some item.item_turn_id) ~server:item.item_server
          ~tool:item.item_tool ~arguments:item.item_arguments
          ~connector_id:item.item_connector_id ~link_id:item.item_link_id
          ~uri:item.item_uri ~result_is_error:item.item_result_is_error
          ~result_content:item.item_result_content
  | Event_tool_call_end ending ->
      if ending.end_success then
        origins_remember origins ~call_id:ending.end_call_id
          ~turn_id:origins.current_turn_id ~server:ending.end_server
          ~tool:ending.end_tool
          ~arguments:
            (match ending.end_arguments with
             | Some arguments -> arguments
             | None -> Json.Null)
          ~connector_id:ending.end_connector_id
          ~link_id:ending.end_link_id ~uri:ending.end_uri
          ~result_is_error:ending.end_result_is_error
          ~result_content:ending.end_result_content
  | Event_thread_rolled_back num_turns ->
      let rec rollback remaining =
        if remaining <= 0 then
          origins.current_turn_id <-
            (match List.rev origins.turns with
             | last :: _ -> Some last
             | [] -> None)
        else
          match List.rev origins.turns with
          | [] -> resource_origins_reset origins
          | turn_id :: rest_rev ->
              origins.turns <- List.rev rest_rev;
              let retain queue =
                List.filter
                  (fun origin ->
                    origin.origin_turn_id <> None
                    && origin.origin_turn_id <> Some turn_id)
                  queue
              in
              origins.widgets <- retain origins.widgets;
              origins.links <- retain origins.links;
              rollback (remaining - 1)
      in
      rollback num_turns
  | Event_other -> ()

(* find_widget searches newest first; find_link searches
   oldest first.  Wordings are exact. *)
let find_widget origins call_id =
  match
    List.find_opt
      (fun origin -> origin.origin_call_id = call_id)
      (List.rev origins.widgets)
  with
  | Some origin -> Ok origin
  | None ->
      Error
        "originating MCP tool call was not found or did not complete \
         successfully"

let find_link origins call_id uri =
  match
    List.find_opt
      (fun origin ->
        origin.origin_call_id = call_id && origin.origin_uri = uri)
      origins.links
  with
  | Some origin -> Ok origin
  | None ->
      Error "resource link expired or does not match the originating call"

(* annotate_links: only resource_link blocks; any
   provider-supplied origin_call_id is stripped first,
   then reinserted only when the harness retained a
   matching link for this call and uri. *)
let annotate_links origins call_id content =
  List.map
    (fun block ->
      match Json.member "type" block with
      | Some (Json.String "resource_link") -> (
          match json_object_fields block with
          | None -> block
          | Some fields ->
              let fields = assoc_remove "origin_call_id" fields in
              let fields =
                match List.assoc_opt "uri" fields with
                | Some (Json.String uri)
                  when Result.is_ok (find_link origins call_id uri) ->
                    assoc_replace "origin_call_id" (Json.String call_id)
                      fields
                | _ -> fields
              in
              Json.Object fields)
      | _ -> block)
    content

(* read_for_origin gate order: uri match, ambiguity, tool
   availability, connector match, link allowance, app
   policy enabled; then threadId meta, then either the
   exact resource target (link present) or the legacy
   selected-connector turn metadata (link absent -- an
   absent link cannot authorize no-auth). *)
type origin_read_gate =
  | Gate_uri_mismatch
  | Gate_ambiguous_account
  | Gate_tool_unavailable
  | Gate_connector_mismatch
  | Gate_link_mismatch
  | Gate_tool_disabled
  | Gate_allowed

let origin_read_gate_wording = function
  | Gate_uri_mismatch ->
      "originating MCP tool call does not match the requested resource"
  | Gate_ambiguous_account ->
      "originating MCP tool call has ambiguous account selection"
  | Gate_tool_unavailable -> "originating MCP tool is unavailable"
  | Gate_connector_mismatch ->
      "originating MCP tool connector does not match its app context"
  | Gate_link_mismatch ->
      "originating MCP tool link does not match its app context"
  | Gate_tool_disabled ->
      "originating MCP tool is disabled by app configuration"
  | Gate_allowed -> ""

let origin_read_gate origin ~requested_uri ~tool_available
    ~tool_connector_id ~allows_link ~policy_enabled =
  if origin.origin_uri <> requested_uri then Gate_uri_mismatch
  else if origin.origin_ambiguous_account then Gate_ambiguous_account
  else if not tool_available then Gate_tool_unavailable
  else if tool_connector_id <> Some origin.origin_connector_id then
    Gate_connector_mismatch
  else if not allows_link then Gate_link_mismatch
  else if not policy_enabled then Gate_tool_disabled
  else Gate_allowed

let origin_read_meta origin ~thread_id meta =
  let meta = assoc_replace "threadId" (Json.String thread_id) meta in
  match origin.origin_link_id with
  | Some link_id ->
      set_resource_target meta origin.origin_connector_id (Some link_id)
  | None ->
      assoc_replace "x-codex-turn-metadata"
        (Json.Object
           [
             ( "mcp_request_meta",
               Json.Object
                 [
                   ( "selected_connector_ids",
                     Json.Array [ Json.String origin.origin_connector_id ] );
                 ] );
           ])
        meta

(* ============================================================ *)
(* 5. event_stream.rs opener                                    *)
(* ============================================================ *)

(* matches_auth: agent-identity records compare by record
   and never match other kinds; other auth compares
   account id, chatgpt user id, workspace and fedramp
   flags, with full equality required when no account id
   is present; None matches only None.  Identity values
   are presence/shape only here. *)
type auth_identity =
  | Auth_none
  | Auth_agent_identity of string
  | Auth_account of {
      account_id : string option;
      chatgpt_user_id : string option;
      workspace_account : bool;
      fedramp_account : bool;
      full_identity : string;
    }

let matches_auth expected current =
  match (expected, current) with
  | Auth_agent_identity a, Auth_agent_identity b -> a = b
  | Auth_agent_identity _, _ | _, Auth_agent_identity _ -> false
  | ( Auth_account expected,
      Auth_account current ) ->
      expected.account_id = current.account_id
      && expected.chatgpt_user_id = current.chatgpt_user_id
      && expected.workspace_account = current.workspace_account
      && expected.fedramp_account = current.fedramp_account
      && (expected.account_id <> None
          || expected.full_identity = current.full_identity)
  | Auth_none, Auth_none -> true
  | _ -> false

let event_opener_access_changed_wording =
  "event subscription access changed"

let event_opener_account_changed_wording =
  "event subscription account changed"

(* open() biased race: access change wins over the open
   attempt; inside the attempt the account is rechecked
   before client construction, the startup timeout wraps
   client creation only, initialize reuses the same
   timeout, and elicitation is answered Decline with no
   content or meta. *)
type event_opener_step =
  | Opener_wait_access_change
  | Opener_recheck_account
  | Opener_make_client_bounded of int
  | Opener_initialize_bounded of int
  | Opener_open_stream

let event_opener_steps ~configured_startup_timeout_secs
    ~default_startup_timeout_secs ~has_auth_manager =
  let timeout =
    match configured_startup_timeout_secs with
    | Some secs -> secs
    | None -> default_startup_timeout_secs
  in
  [ Opener_wait_access_change ]
  @ (if has_auth_manager then [ Opener_recheck_account ] else [])
  @ [
      Opener_make_client_bounded timeout;
      Opener_initialize_bounded timeout;
      Opener_open_stream;
    ]

let event_client_elicitation_response =
  { action = Action_decline; content = None; meta = None }

(* wait_for_access_change: cancellation receiver or auth
   change, whichever first; with no auth manager the auth
   branch pends forever; a closed auth-change channel
   also ends the wait. *)
type access_change_source =
  | Access_cancelled
  | Access_auth_changed
  | Access_auth_channel_closed

let access_change_ends_wait = function
  | Access_cancelled | Access_auth_changed | Access_auth_channel_closed ->
      true
