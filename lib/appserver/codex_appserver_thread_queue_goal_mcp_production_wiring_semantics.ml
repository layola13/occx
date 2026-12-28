(* Completeness deepening round 78 (appserver line, dispatch
   round 77): blocked-arm re-audit plus thread queue/goal/name
   and MCP resource/event production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive backend/mod.rs cfg(windows) mod windows ->
   windows.rs cfg(test) path windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows in prepare_install.rs -> prepare_install_windows.rs
   cfg(test) path prepare_install_windows_tests.rs, junction
   test repeats cfg(windows)), process-exec console exit (1,
   cfg(windows) on the test), managed preferences (1,
   cfg(target_os = "macos") on test and loader), feedback
   sandbox log (1, cfg(target_os = "windows") on test and
   helper), permission validation before provisioning (5,
   cfg(target_os = "windows") on the fn).  All fourteen stay
   Blocked (13 windows / 1 macOS); none is fake-converted and
   the rescan criteria in the verdict registry are unchanged.

   Wiring layer: the thread/queue/*, thread/goal/*,
   thread/name/set, mcpServer/resource/read and
   mcpServer/event/stream/start production arms were fail-open
   at decode (serde derive in app-server-protocol
   v2/{thread,mcp,turn}.rs runs before any processor body
   upstream):
   - queue/add defaulted a missing/wrong-typed input to []
     and clientUserMessageId to "", then enqueued an empty
     submission upstream rejects ("only user input can be
     added to the user-message queue"); unknown UserInput
     variants and wrong-typed variant fields were stored
     verbatim, remote image URLs were not rejected before
     the thread lookup, and the 1<<20 text-char cap was not
     enforced.  responsesapiClientMetadata entries were
     silently dropped and never echoed on the submission.
   - queue/update defaulted queuedSubmissionId to "" and a
     missing input to "keep", queue/delete answered
     deleted=false for a missing id instead of rejecting,
     queue/reorder filter_map-dropped non-string ids and
     silently kept unlisted items (upstream requires every
     queued submission exactly once), queue/list read a
     wrong-typed cursor as offset 0 and a wrong-typed or
     negative limit as the default, and queue/start ignored
     queuedSubmissionId entirely, starting the head even
     when the client selected another (or an unknown) item.
   - goal/set accepted any status string, read wrong-typed
     objective/status/origin as absent, read a wrong-typed
     tokenBudget as an explicit clear, accepted non-positive
     budgets, and created an empty-objective goal when no
     goal existed and no objective was supplied (upstream:
     "cannot update goal for thread ..: no goal exists").
   - name/set read a missing/wrong-typed name as "" and
     looked the thread up before the id parse and the
     empty-name check (upstream parses, then normalizes,
     then loads).
   - mcpServer/resource/read read wrong-typed
     threadId/originCallId/environmentId/connectorId/target
     as absent, and loaded the thread before the
     originCallId/environmentId gate, the reserved _meta
     check and the target validation (upstream order is the
     reverse; a blank target connector/link is rejected,
     not forwarded).
   - mcpServer/event/stream/start defaulted a missing server
     to "" (hosted-apps error instead of a decode error),
     never read the required name/arguments, and checked
     thread existence before the duplicate/limit gates
     (upstream: hosted gate, thread-id parse, duplicate,
     limit, then load/subscription).
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml, negative probes resident in
   codex_selftest.ml.  Live queue persistence/attachment
   staging, goal runtime effects and max-budget config,
   hosted-apps resource routing and event forwarding stay
   behind these decisions (registered, not fake-wired).
   ococ overlap: none beyond generic JSON shapes; registered,
   no code copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/mcp.rs", 0);
    ("app-server-protocol/src/protocol/v2/turn.rs", 0);
    ("app-server/src/request_processors/thread_queue_processor.rs", 0);
    ("app-server/src/request_processors/thread_goal_processor.rs", 0);
    ("app-server/src/request_processors/mcp_processor.rs", 0);
    ("app-server/src/request_processors/mcp_event_stream.rs", 0);
    ("ext/queue/src/service.rs", 0);
    ("ext/goal/src/api.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

(* ---- shared strict decode primitives ---- *)

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* Option<HashMap<String, String>>: absent/null is None, a
   present map rejects on any non-string value instead of
   dropping the entry. *)
let optional_string_map params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Object fields) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | (key, J.String value) :: rest -> go ((key, value) :: acc) rest
        | (key, _) :: _ ->
            Error
              (Printf.sprintf
                 "invalid type for `%s.%s`: expected a string" name key)
      in
      go [] fields
  | Some _ -> Error (type_error name "a map")

let ( let* ) result f =
  match result with Ok value -> f value | Error _ as error -> error

(* ---- UserInput (v2/turn.rs, tag = "type", camelCase) ---- *)

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL instead"

let is_remote_image_url url =
  match String.index_opt url ':' with
  | None -> false
  | Some i ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 i)
      in
      scheme = "http" || scheme = "https"

let max_user_input_text_chars = 1 lsl 20

let invalid_input_error =
  "only user input can be added to the user-message queue"

let detail_of_item item =
  match J.find "detail" item with
  | None | Some J.Null -> Ok ()
  | Some (J.String ("auto" | "low" | "high" | "original")) -> Ok ()
  | Some (J.String other) ->
      Error (Printf.sprintf "unknown variant `%s` for `detail`" other)
  | Some _ -> Error (type_error "detail" "a string")

let usize_field item name =
  match J.find name item with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some n when n >= 0 -> Ok n
      | _ -> Error (type_error name "usize"))
  | Some _ -> Error (type_error name "usize")

let text_elements_of_item item =
  match J.find "text_elements" item with
  | None -> Ok ()
  | Some (J.Array elements) ->
      let rec go = function
        | [] -> Ok ()
        | J.Object _ as element :: rest ->
            let* () =
              match J.find "byteRange" element with
              | Some (J.Object _ as range) ->
                  let* _ = usize_field range "start" in
                  let* _ = usize_field range "end" in
                  Ok ()
              | Some _ -> Error (type_error "byteRange" "a map")
              | None -> Error "missing field `byteRange`"
            in
            let* () =
              match J.find "placeholder" element with
              | Some J.Null | Some (J.String _) -> Ok ()
              | Some _ -> Error (type_error "placeholder" "a string")
              | None -> Error "missing field `placeholder`"
            in
            go rest
        | _ :: _ -> Error (type_error "text_elements" "a list of maps")
      in
      go elements
  | Some _ -> Error (type_error "text_elements" "a list")

(* Untagged ImageReference/AudioReference: exactly the inline
   url or the fileId shape; both absent rejects. *)
let reference_of_item item =
  match (J.find "url" item, J.find "fileId" item) with
  | Some (J.String url), _ -> Ok (Some url)
  | Some _, _ -> Error (type_error "url" "a string")
  | None, Some (J.String _) -> Ok None
  | None, Some _ -> Error (type_error "fileId" "a string")
  | None, None -> Error "missing field `url`/`fileId`"

(* Validate one UserInput item; returns its text-char count.
   Remote image URLs reject here, matching
   validate_user_input_image_urls running before the thread
   lookup in queue add/update. *)
let validate_user_input_item item =
  match item with
  | J.Object _ -> (
      match J.find "type" item with
      | None -> Error "missing field `type`"
      | Some (J.String "text") ->
          let* text = required_string item "text" in
          let* () = text_elements_of_item item in
          let chars = ref 0 in
          String.iter
            (fun c ->
              if Char.code c land 0xC0 <> 0x80 then incr chars)
            text;
          Ok !chars
      | Some (J.String "image") ->
          let* url = reference_of_item item in
          let* () = detail_of_item item in
          (match url with
           | Some url when is_remote_image_url url ->
               Error remote_image_url_error
           | _ -> Ok 0)
      | Some (J.String "localImage") ->
          let* _ = required_string item "path" in
          let* () = detail_of_item item in
          Ok 0
      | Some (J.String "audio") ->
          let* _ = reference_of_item item in
          Ok 0
      | Some (J.String "localAudio") ->
          let* _ = required_string item "path" in
          Ok 0
      | Some (J.String ("skill" | "mention")) ->
          let* _ = required_string item "name" in
          let* _ = required_string item "path" in
          Ok 0
      | Some (J.String other) ->
          Error (Printf.sprintf "unknown variant `%s` for `type`" other)
      | Some _ -> Error (type_error "type" "a string"))
  | _ -> Error (type_error "input" "a list of maps")

(* Vec<UserInput> decode: required, an array, every item a
   valid variant.  Returns (input json, total text chars). *)
let user_input_of_params params =
  match J.find "input" params with
  | None -> Error "missing field `input`"
  | Some (J.Array items) ->
      let rec go chars = function
        | [] -> Ok (J.Array items, chars)
        | item :: rest ->
            let* n = validate_user_input_item item in
            go (chars + n) rest
      in
      go 0 items
  | Some _ -> Error (type_error "input" "a list")

(* prepare_queued_user_input content gates, applied after the
   thread lookup upstream: empty content and the text cap. *)
let validate_queue_content ~item_count ~text_chars =
  if item_count = 0 then Error invalid_input_error
  else if text_chars > max_user_input_text_chars then
    Error
      (Printf.sprintf
         "queued user input exceeds the maximum length of %d \
          characters (%d provided)"
         max_user_input_text_chars text_chars)
  else Ok ()

(* ---- thread/queue/* params ---- *)

type queue_add = {
  add_thread_id : string;
  add_input : J.t;
  add_item_count : int;
  add_text_chars : int;
  add_client_user_message_id : string;
  add_metadata : (string * string) list option;
}

let queue_add_of_params params =
  let* add_thread_id = required_string params "threadId" in
  let* add_input, add_text_chars = user_input_of_params params in
  let* add_client_user_message_id =
    required_string params "clientUserMessageId"
  in
  let* add_metadata =
    optional_string_map params "responsesapiClientMetadata"
  in
  let add_item_count =
    match add_input with J.Array items -> List.length items | _ -> 0
  in
  Ok
    {
      add_thread_id;
      add_input;
      add_item_count;
      add_text_chars;
      add_client_user_message_id;
      add_metadata;
    }

type queue_update = {
  update_thread_id : string;
  update_queued_submission_id : string;
  update_input : J.t;
  update_item_count : int;
  update_text_chars : int;
  update_metadata : (string * string) list option;
}

let queue_update_of_params params =
  let* update_thread_id = required_string params "threadId" in
  let* update_queued_submission_id =
    required_string params "queuedSubmissionId"
  in
  let* update_input, update_text_chars = user_input_of_params params in
  let* update_metadata =
    optional_string_map params "responsesapiClientMetadata"
  in
  let update_item_count =
    match update_input with J.Array items -> List.length items | _ -> 0
  in
  Ok
    {
      update_thread_id;
      update_queued_submission_id;
      update_input;
      update_item_count;
      update_text_chars;
      update_metadata;
    }

(* update_with_metadata: a non-empty supplied map replaces,
   omission/null/empty preserves the previous attribution. *)
let merged_queue_metadata ~previous supplied =
  match supplied with
  | Some (_ :: _ as entries) -> Some entries
  | _ -> previous

type queue_list = {
  list_thread_id : string;
  list_cursor : string option;
  list_limit : int option;
}

let queue_list_of_params params =
  let* list_thread_id = required_string params "threadId" in
  let* list_cursor = optional_string params "cursor" in
  let* list_limit =
    match J.find "limit" params with
    | None | Some J.Null -> Ok None
    | Some (J.Number text) -> (
        match int_of_string_opt text with
        | Some n when n >= 0 -> Ok (Some n)
        | _ -> Error (type_error "limit" "u32"))
    | Some _ -> Error (type_error "limit" "u32")
  in
  Ok { list_thread_id; list_cursor; list_limit }

let queue_delete_of_params params =
  let* thread_id = required_string params "threadId" in
  let* queued_submission_id =
    required_string params "queuedSubmissionId"
  in
  Ok (thread_id, queued_submission_id)

let queue_reorder_of_params params =
  let* thread_id = required_string params "threadId" in
  let* ids =
    match J.find "queuedSubmissionIds" params with
    | None -> Error "missing field `queuedSubmissionIds`"
    | Some (J.Array items) ->
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | J.String value :: rest -> go (value :: acc) rest
          | _ :: _ ->
              Error (type_error "queuedSubmissionIds" "a list of strings")
        in
        go [] items
    | Some _ -> Error (type_error "queuedSubmissionIds" "a list")
  in
  Ok (thread_id, ids)

(* state queued_items reorder: the requested ids must be the
   current queue exactly once each (sorted comparison). *)
let validate_queue_reorder ~current_ids ~requested_ids =
  let sort = List.sort String.compare in
  if sort current_ids = sort requested_ids then Ok ()
  else
    Error "queue reorder must include every queued submission exactly once"

let queue_start_of_params params =
  let* thread_id = required_string params "threadId" in
  let* queued_submission_id =
    optional_string params "queuedSubmissionId"
  in
  Ok (thread_id, queued_submission_id)

(* ext/queue start selection: no id picks the head, an id
   picks that item; empty queue / unknown id wording. *)
let queue_start_selection ~current_ids selected =
  match (current_ids, selected) with
  | [], None -> Error "queue is empty"
  | _, Some id when not (List.mem id current_ids) ->
      Error (Printf.sprintf "queued submission not found: %s" id)
  | head :: _, None -> Ok head
  | _, Some id -> Ok id

(* ---- thread/goal/* + thread/name/set ---- *)

let goal_statuses =
  [
    "active"; "paused"; "blocked"; "usageLimited"; "budgetLimited";
    "complete";
  ]

type goal_set = {
  goal_thread_id : string;
  goal_origin : string option;
  goal_objective : string option;
  goal_status : string option;
  (* double-option: None keeps, Some None clears (subject to
     the max-budget config behind this decision), Some (Some
     n) sets. *)
  goal_token_budget : int option option;
}

let goal_set_of_params params =
  let* goal_thread_id = required_string params "threadId" in
  let* goal_origin =
    match optional_string params "origin" with
    | Ok (Some ("user" | "automatic" as origin)) -> Ok (Some origin)
    | Ok (Some other) ->
        Error (Printf.sprintf "unknown variant `%s` for `origin`" other)
    | other -> other
  in
  let* goal_objective = optional_string params "objective" in
  let* goal_status =
    match optional_string params "status" with
    | Ok (Some status) when List.mem status goal_statuses ->
        Ok (Some status)
    | Ok (Some other) ->
        Error (Printf.sprintf "unknown variant `%s` for `status`" other)
    | other -> other
  in
  let* goal_token_budget =
    match J.find "tokenBudget" params with
    | None -> Ok None
    | Some J.Null -> Ok (Some None)
    | Some (J.Number text) -> (
        match int_of_string_opt text with
        | Some n -> Ok (Some (Some n))
        | None -> Error (type_error "tokenBudget" "i64"))
    | Some _ -> Error (type_error "tokenBudget" "i64")
  in
  Ok
    {
      goal_thread_id;
      goal_origin;
      goal_objective;
      goal_status;
      goal_token_budget;
    }

let goal_clear_of_params params =
  let* thread_id = required_string params "threadId" in
  let* _origin =
    match optional_string params "origin" with
    | Ok (Some ("user" | "automatic" as origin)) -> Ok (Some origin)
    | Ok (Some other) ->
        Error (Printf.sprintf "unknown variant `%s` for `origin`" other)
    | other -> other
  in
  Ok thread_id

(* validate_goal_budget without a configured maximum (the
   config layer stays behind this decision): a supplied
   budget must be positive.  Applied when an objective or a
   budget update is present, in that order after the
   objective validation. *)
let validate_goal_budget = function
  | Some value when value <= 0 ->
      Error "goal budgets must be positive when provided"
  | _ -> Ok ()

let no_goal_error thread_id =
  Printf.sprintf "cannot update goal for thread %s: no goal exists"
    thread_id

(* normalize_thread_name: trim, empty rejects (unit round
   27: Unicode White_Space trim, Rust str::trim). *)
let normalize_thread_name name =
  let trimmed =
    Codex_appserver_unit_name_trim_value_semantics.trim name
  in
  if trimmed = "" then Error "thread name must not be empty"
  else Ok trimmed

let name_set_of_params params =
  let* thread_id = required_string params "threadId" in
  let* name = required_string params "name" in
  Ok (thread_id, name)

(* ---- mcpServer/resource/read + event stream ---- *)

type resource_read = {
  resource_thread_id : string option;
  resource_origin_call_id : string option;
  resource_server : string;
  resource_environment_id : string option;
  resource_uri : string;
  resource_connector_id : string option;
  resource_target : (string * string option) option;
}

let resource_read_of_params params =
  let* () =
    match J.find "_meta" params with
    | None | Some J.Null | Some (J.Object _) -> Ok ()
    | Some _ -> Error "invalid type for `_meta`: expected a map"
  in
  let* resource_thread_id = optional_string params "threadId" in
  let* resource_origin_call_id =
    optional_string params "originCallId"
  in
  let* resource_server = required_string params "server" in
  let* resource_environment_id =
    optional_string params "environmentId"
  in
  let* resource_uri = required_string params "uri" in
  let* resource_connector_id = optional_string params "connectorId" in
  let* resource_target =
    match J.find "target" params with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as target) ->
        let* connector_id = required_string target "connectorId" in
        let* link_id =
          match J.find "linkId" target with
          | None -> Error "missing field `linkId`"
          | Some J.Null -> Ok None
          | Some (J.String value) -> Ok (Some value)
          | Some _ -> Error (type_error "linkId" "a string")
        in
        Ok (Some (connector_id, link_id))
    | Some _ -> Error (type_error "target" "a map")
  in
  Ok
    {
      resource_thread_id;
      resource_origin_call_id;
      resource_server;
      resource_environment_id;
      resource_uri;
      resource_connector_id;
      resource_target;
    }

let codex_apps_server_name = "codex_apps"

(* read_mcp_resource gates before the thread load, in upstream
   order: originCallId/environmentId exclusivity on
   codex_apps, then (reserved _meta is checked by the caller
   between these two), then target validation, which only
   applies when no origin call is present. *)
let validate_resource_origin_environment read =
  if
    read.resource_server = codex_apps_server_name
    && read.resource_origin_call_id <> None
    && read.resource_environment_id <> None
  then
    Error "originCallId requires the unscoped codex_apps registration"
  else Ok ()

let validate_resource_target read =
  match (read.resource_origin_call_id, read.resource_target) with
  | Some _, _ | _, None -> Ok ()
  | None, Some (connector_id, link_id) ->
      let blank value = String.trim value = "" in
      if
        read.resource_server <> codex_apps_server_name
        || read.resource_environment_id <> None
        || blank connector_id
        || (match link_id with Some id -> blank id | None -> false)
      then
        Error
          "target requires unscoped codex_apps, a connectorId, and a \
           nonblank linkId or null"
      else Ok ()

type event_stream_start = {
  stream_thread_id : string;
  stream_server : string;
  stream_subscription_id : string;
  stream_name : string;
}

let event_stream_start_of_params params =
  let* stream_thread_id = required_string params "threadId" in
  let* stream_server = required_string params "server" in
  let* stream_subscription_id =
    required_string params "subscriptionId"
  in
  let* stream_name = required_string params "name" in
  let* () =
    match J.find "arguments" params with
    | None -> Error "missing field `arguments`"
    | Some _ -> Ok ()
  in
  Ok
    {
      stream_thread_id;
      stream_server;
      stream_subscription_id;
      stream_name;
    }
