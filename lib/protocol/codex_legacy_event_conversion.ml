(* Protocol round 20, part 2: legacy_events.rs live
   bodies (T2 protocol, 2026-12-23; transcription only,
   hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/protocol/src/legacy_events.rs --
   HasLegacyEvent conversions from canonical TurnItem
   lifecycle events back into the legacy raw EventMsg
   stream, plus the UserMessageItem accessors it relies
   on (items.rs message/text_elements/image_urls/
   image_details/local_image_*/audio_*/local_audio_paths
   and trim_trailing_default_image_details).

   Earlier rounds registered only the legacy event type
   NAME table (codex_protocol_auxiliary_types); the conversion
   bodies were unnamed in this track (round-20 pub-fn
   census). Representation: wire JSON (Codex_json),
   because TurnItem/EventMsg are serde internally
   tagged enums (TurnItem tag = variant name verbatim,
   EventMsg tag = snake_case variant). Field presence
   follows each event struct's skip_serializing_if
   rules as read in protocol.rs; unknown/absent item
   fields degrade to the upstream Default/unwrap_or
   values noted per conversion.

   Reuse (iron rule): Codex_json (ococ lib/json.ml
   shape); ococ has no TurnItem->legacy-event fanout
   with codex semantics; no dune dependency on the ococ
   library. Tag/field names verbatim (copy-first). *)

module J = Codex_json

(* ---------- JSON field helpers ---------- *)

let get j k = J.find k j
let get_or j k default = Option.value (J.find k j) ~default
(* std::time::Duration serde shape {secs, nanos};
   Option<Duration>::unwrap_or_default is zero. *)
let duration_or_zero item =
  match J.find "duration" item with
  | Some (J.Object _ as duration) -> duration
  | _ -> J.Object [ ("secs", J.int64 0L); ("nanos", J.int64 0L) ]
let str_or j k default =
  Option.value (J.opt_string j k) ~default
let arr_or j k = J.array_or j k

(* Build an event object: type tag first, then fields
   in upstream struct-declaration order, dropping
   None (skip_serializing_if = Option::is_none). *)
let event tag fields =
  J.obj (("type", Some (J.String tag)) :: fields)

let some v = Some v
let opt_field j k = J.find k j

(* Option field that is present-but-null upstream
   serializes as null (no skip rule): phase,
   memory_citation, namespace, error, review_output,
   model/reasoning_effort on SubAgentActivityEvent. *)
let null_field j k = Some (get_or j k J.Null)

(* Vec field with skip_serializing_if = Vec::is_empty. *)
let vec_skip_empty xs =
  if xs = [] then None else Some (J.Array xs)

(* unwrap_or_default for String / Vec / number fields. *)
let string_default j k = J.String (str_or j k "")
let array_default j k = J.Array (arr_or j k)
let int_default j k = J.int64 (J.int64_or j k 0L)

(* ReasoningEffort::default is Medium ("medium"). *)
let reasoning_effort_default j k =
  match get j k with
  | Some (J.String _ as v) -> v
  | _ -> J.String "medium"

(* ---------- items.rs UserMessageItem accessors ---------- *)

let trim_trailing_default_image_details details =
  let rec drop = function
    | [] -> []
    | J.Null :: rest -> drop rest
    | xs -> xs
  in
  List.rev (drop (List.rev details))

let user_inputs item = arr_or item "content"

let input_type input = J.opt_string input "type"

(* message(): text inputs concatenated, others empty. *)
let user_message_message item =
  user_inputs item
  |> List.map (fun input ->
         if input_type input = Some "text" then
           str_or input "text" ""
         else "")
  |> String.concat ""

(* text_elements(): per-chunk ranges rebased onto the
   concatenated message; placeholder falls back to the
   sliced chunk text when absent (TextElement::
   placeholder), and out-of-range slices decline to
   None exactly like str::get. *)
let user_message_text_elements item =
  let offset = ref 0 in
  let out = ref [] in
  List.iter
    (fun input ->
      if input_type input = Some "text" then begin
        let text = str_or input "text" "" in
        List.iter
          (fun elem ->
            let range = get_or elem "byte_range" (J.Object []) in
            let start =
              Int64.to_int (J.int64_or range "start" 0L)
            in
            let stop =
              Int64.to_int (J.int64_or range "end" 0L)
            in
            let placeholder =
              match J.opt_string elem "placeholder" with
              | Some _ as p -> p
              | None ->
                  if
                    start >= 0 && stop >= start
                    && stop <= String.length text
                  then
                    Some
                      (String.sub text start (stop - start))
                  else None
            in
            out :=
              J.obj
                [ ( "byte_range",
                    some
                      (J.Object
                         [ ("start", J.int (!offset + start));
                           ("end", J.int (!offset + stop)) ])
                  );
                  ( "placeholder",
                    J.opt J.str placeholder ) ]
              :: !out)
          (arr_or input "text_elements");
        offset := !offset + String.length text
      end)
    (user_inputs item);
  List.rev !out

(* ImageReference is untagged: {image_url} = Inline,
   {file_id} = File, flattened into the image input. *)
let image_kind input =
  if Option.is_some (J.opt_string input "image_url") then
    Some "inline"
  else if Option.is_some (J.opt_string input "file_id")
  then Some "file"
  else None

let audio_kind input =
  if Option.is_some (J.opt_string input "audio_url") then
    Some "inline"
  else if Option.is_some (J.opt_string input "file_id")
  then Some "file"
  else None

let detail_of input = get_or input "detail" J.Null

let user_message_image_urls item =
  user_inputs item
  |> List.filter_map (fun input ->
         if input_type input = Some "image"
            && image_kind input = Some "inline"
         then J.opt_string input "image_url"
         else None)

let user_message_image_details item =
  user_inputs item
  |> List.filter_map (fun input ->
         if input_type input = Some "image"
            && image_kind input = Some "inline"
         then Some (detail_of input)
         else None)
  |> trim_trailing_default_image_details

let user_message_local_image_paths item =
  user_inputs item
  |> List.filter_map (fun input ->
         if input_type input = Some "local_image" then
           J.opt_string input "path"
         else None)

let user_message_local_image_details item =
  user_inputs item
  |> List.filter_map (fun input ->
         if input_type input = Some "local_image" then
           Some (detail_of input)
         else None)
  |> trim_trailing_default_image_details

let user_message_audio_urls item =
  user_inputs item
  |> List.filter_map (fun input ->
         if input_type input = Some "audio"
            && audio_kind input = Some "inline"
         then J.opt_string input "audio_url"
         else None)

(* audio_references(): file-backed refs only, None when
   none; inline payloads stay in the audio field. *)
let user_message_audio_references item =
  let refs =
    user_inputs item
    |> List.filter_map (fun input ->
           if input_type input = Some "audio"
              && audio_kind input = Some "file"
           then
             Some
               (J.Object
                  [ ( "file_id",
                      J.String
                        (str_or input "file_id" "") ) ])
           else None)
  in
  if refs = [] then None else Some refs

(* audio_order(): empty unless an uploaded (file) audio
   is present, then inline/file in original order. *)
let user_message_audio_order item =
  let inputs = user_inputs item in
  let has_file =
    List.exists
      (fun input ->
        input_type input = Some "audio"
        && audio_kind input = Some "file")
      inputs
  in
  if not has_file then []
  else
    List.filter_map
      (fun input ->
        if input_type input = Some "audio" then
          Option.map J.str (audio_kind input)
        else None)
      inputs

let user_message_local_audio_paths item =
  user_inputs item
  |> List.filter_map (fun input ->
         if input_type input = Some "local_audio" then
           J.opt_string input "path"
         else None)

(* ---------- per-item legacy conversions ---------- *)

let context_compaction_as_legacy_event _item =
  event "context_compacted" []

(* as_legacy_user_message_event: flatten text, collect
   file ids + order, trim trailing default details. *)
let user_message_as_legacy_event item =
  let file_ids = ref [] in
  let file_id_details = ref [] in
  let image_order = ref [] in
  List.iter
    (fun input ->
      if input_type input = Some "image" then
        match image_kind input with
        | Some "inline" ->
            image_order := J.String "inline" :: !image_order
        | Some "file" ->
            image_order := J.String "file" :: !image_order;
            file_ids :=
              J.String (str_or input "file_id" "")
              :: !file_ids;
            file_id_details :=
              detail_of input :: !file_id_details
        | _ -> ())
    (user_inputs item);
  let file_ids = List.rev !file_ids in
  let file_id_details =
    trim_trailing_default_image_details
      (List.rev !file_id_details)
  in
  event "user_message"
    [ ("client_id", opt_field item "client_id");
      ("message", some (J.String (user_message_message item)));
      (* images/audio are Some(vec) upstream: present
         even when empty. *)
      ( "images",
        some
          (J.Array
             (List.map J.str (user_message_image_urls item)))
      );
      ( "image_details",
        vec_skip_empty (user_message_image_details item) );
      ( "file_ids",
        if file_ids = [] then None
        else Some (J.Array file_ids) );
      ("file_id_details", vec_skip_empty file_id_details);
      ( "image_order",
        vec_skip_empty (List.rev !image_order) );
      ( "local_images",
        some
          (J.Array
             (List.map J.str
                (user_message_local_image_paths item))) );
      ( "local_image_details",
        vec_skip_empty
          (user_message_local_image_details item) );
      ( "audio",
        some
          (J.Array
             (List.map J.str (user_message_audio_urls item)))
      );
      ( "audio_references",
        Option.map
          (fun refs -> J.Array refs)
          (user_message_audio_references item) );
      ( "audio_order",
        vec_skip_empty (user_message_audio_order item) );
      ( "local_audio",
        some
          (J.Array
             (List.map J.str
                (user_message_local_audio_paths item))) );
      ( "text_elements",
        some (J.Array (user_message_text_elements item)) )
    ]

(* AgentMessageItem: one event per text part, unless
   moderated -- then a single event with all texts
   concatenated and the targeted moderation record. *)
let agent_message_as_legacy_events item =
  let texts =
    arr_or item "content"
    |> List.filter_map (fun part ->
           if J.opt_string part "type" = Some "text" then
             Some (str_or part "text" "")
           else None)
  in
  let make message moderation =
    event "agent_message"
      [ ("moderation", moderation);
        ("message", some (J.String message));
        ("phase", null_field item "phase");
        ("memory_citation", null_field item "memory_citation");
        ("delivery", opt_field item "delivery");
        ("questions", opt_field item "questions");
        ("file_environment", opt_field item "file_environment")
      ]
  in
  match get item "moderation" with
  | Some (J.Object _ as decision) ->
      [ make (String.concat "" texts)
          (Some
             (J.obj
                [ ( "item_id",
                    some (string_default item "id") );
                  ( "promptWellbeingResults",
                    match get decision "promptWellbeingResults" with
                    | Some (J.Array _ as results) -> Some results
                    | _ -> None );
                  ( "moderated",
                    some
                      (J.Bool
                         (J.bool_or decision "moderated"
                            false)) );
                  ( "display",
                    match get decision "display" with
                    | Some J.Null | None -> None
                    | Some display -> Some display )
                ])) ]
  | _ -> List.map (fun text -> make text None) texts

let entered_review_mode_as_legacy_event item turn_id =
  event "entered_review_mode"
    [ ("target", some (get_or item "target" J.Null));
      ( "user_facing_hint",
        some (string_default item "user_facing_hint") );
      ("turn_id", some (J.String turn_id));
      ("item_id", some (string_default item "id")) ]

let exited_review_mode_as_legacy_event item turn_id =
  event "exited_review_mode"
    [ ("turn_id", some (J.String turn_id));
      ("item_id", some (string_default item "id"));
      ("review_output", null_field item "review_output") ]

(* ReasoningItem: summary entries always, raw entries
   only when show_raw_agent_reasoning. *)
let reasoning_as_legacy_events item show_raw =
  let summaries =
    List.map
      (fun text ->
        event "agent_reasoning" [ ("text", some text) ])
      (arr_or item "summary_text")
  in
  if not show_raw then summaries
  else
    summaries
    @ List.map
        (fun text ->
          event "agent_reasoning_raw_content"
            [ ("text", some text) ])
        (arr_or item "raw_content")

let command_execution_as_legacy_begin_event item turn_id
    started_at_ms =
  event "exec_command_begin"
    [ ("call_id", some (string_default item "id"));
      ("plugin_id", opt_field item "plugin_id");
      ("script_path", opt_field item "script_path");
      ("process_id", opt_field item "process_id");
      ("turn_id", some (J.String turn_id));
      ("started_at_ms", some (J.int64 started_at_ms));
      ("command", some (array_default item "command"));
      ("cwd", some (get_or item "cwd" J.Null));
      ("parsed_cmd", some (array_default item "parsed_cmd"));
      ( "source",
        some (get_or item "source" (J.String "agent")) );
      ("interaction_input", opt_field item "interaction_input")
    ]

(* End event declines while in_progress; aggregated
   output / exit code / duration unwrap_or_default. *)
let command_execution_as_legacy_end_event item turn_id
    completed_at_ms =
  match J.opt_string item "status" with
  | Some ("completed" | "failed" | "declined" as status) ->
      Some
        (event "exec_command_end"
           [ ("call_id", some (string_default item "id"));
             ("plugin_id", opt_field item "plugin_id");
             ("script_path", opt_field item "script_path");
             ("process_id", opt_field item "process_id");
             ("turn_id", some (J.String turn_id));
             ( "completed_at_ms",
               some (J.int64 completed_at_ms) );
             ("command", some (array_default item "command"));
             ("cwd", some (get_or item "cwd" J.Null));
             ( "parsed_cmd",
               some (array_default item "parsed_cmd") );
             ( "source",
               some (get_or item "source" (J.String "agent"))
             );
             ( "interaction_input",
               opt_field item "interaction_input" );
             ( "aggregated_output",
               some (string_default item "aggregated_output")
             );
             ("exit_code", some (int_default item "exit_code"));
             ( "duration",
               some (duration_or_zero item) );
             ("status", some (J.String status)) ])
  | _ -> None

let dynamic_tool_call_as_legacy_request_event item turn_id
    started_at_ms =
  event "dynamic_tool_call_request"
    [ ("call_id", some (string_default item "id"));
      ("turn_id", some (J.String turn_id));
      ("started_at_ms", some (J.int64 started_at_ms));
      ("namespace", null_field item "namespace");
      ("tool", some (string_default item "tool"));
      ("arguments", some (get_or item "arguments" J.Null)) ]

let dynamic_tool_call_as_legacy_response_event item turn_id
    completed_at_ms =
  match J.opt_string item "status" with
  | Some ("completed" | "failed") ->
    Some
      (event "dynamic_tool_call_response"
         [ ("call_id", some (string_default item "id"));
           ("turn_id", some (J.String turn_id));
           ("completed_at_ms", some (J.int64 completed_at_ms));
           ("namespace", null_field item "namespace");
           ("tool", some (string_default item "tool"));
           ( "arguments",
             some (get_or item "arguments" J.Null) );
           ( "content_items",
             some (array_default item "content_items") );
           ( "success",
             some (J.Bool (J.bool_or item "success" false)) );
           ("error", null_field item "error");
           ( "duration",
             some (duration_or_zero item) )
         ])
  | _ -> None

(* Collab: v2-private tools (send_message/followup_task/
   interrupt_agent/list_agents) never emit legacy
   events; receiver-scoped tools decline without a
   first receiver. *)
let collab_receiver_thread_id item =
  match arr_or item "receiver_thread_ids" with
  | first :: _ -> Some first
  | [] -> None

let collab_receiver_agent_identity item thread_id =
  let agent =
    List.find_opt
      (fun a -> get a "thread_id" = Some thread_id)
      (arr_or item "receiver_agents")
  in
  match agent with
  | None -> (None, None)
  | Some a ->
      (J.opt_string a "agent_nickname",
       J.opt_string a "agent_role")

let collab_agent_status item thread_id =
  match get item "agents_states" with
  | Some (J.Object fields) -> (
      match thread_id with
      | J.String key -> (
          match List.assoc_opt key fields with
          | Some status -> status
          | None -> J.String "not_found")
      | _ -> J.String "not_found")
  | _ -> J.String "not_found"

let collab_private_tool = function
  | Some
      ("send_message" | "followup_task" | "interrupt_agent"
      | "list_agents") -> true
  | _ -> false

let collab_as_legacy_begin_event item started_at_ms =
  let tool = J.opt_string item "tool" in
  if collab_private_tool tool then None
  else
    let receiver = collab_receiver_thread_id item in
    match tool with
    | Some "spawn_agent" ->
        Some
          (event "collab_agent_spawn_begin"
             [ ("call_id", some (string_default item "id"));
               ( "started_at_ms",
                 some (J.int64 started_at_ms) );
               ( "sender_thread_id",
                 some (get_or item "sender_thread_id" J.Null)
               );
               ("prompt", some (string_default item "prompt"));
               ("model", some (string_default item "model"));
               ( "reasoning_effort",
                 some
                   (reasoning_effort_default item
                      "reasoning_effort") ) ])
    | Some "send_input" ->
        Option.map
          (fun receiver_thread_id ->
            event "collab_agent_interaction_begin"
              [ ("call_id", some (string_default item "id"));
                ( "started_at_ms",
                  some (J.int64 started_at_ms) );
                ( "sender_thread_id",
                  some
                    (get_or item "sender_thread_id" J.Null) );
                ("receiver_thread_id", some receiver_thread_id);
                ( "prompt",
                  some (string_default item "prompt") ) ])
          receiver
    | Some "resume_agent" ->
        Option.map
          (fun receiver_thread_id ->
            let nickname, role =
              collab_receiver_agent_identity item
                receiver_thread_id
            in
            event "collab_resume_begin"
              [ ("call_id", some (string_default item "id"));
                ( "started_at_ms",
                  some (J.int64 started_at_ms) );
                ( "sender_thread_id",
                  some
                    (get_or item "sender_thread_id" J.Null) );
                ("receiver_thread_id", some receiver_thread_id);
                ( "receiver_agent_nickname",
                  J.opt J.str nickname );
                ("receiver_agent_role", J.opt J.str role) ])
          receiver
    | Some "wait" ->
        Some
          (event "collab_waiting_begin"
             [ ("started_at_ms", some (J.int64 started_at_ms));
               ( "sender_thread_id",
                 some (get_or item "sender_thread_id" J.Null)
               );
               ( "receiver_thread_ids",
                 some (array_default item "receiver_thread_ids")
               );
               ( "receiver_agents",
                 vec_skip_empty
                   (arr_or item "receiver_agents") );
               ("call_id", some (string_default item "id")) ])
    | Some "close_agent" ->
        Option.map
          (fun receiver_thread_id ->
            event "collab_close_begin"
              [ ("call_id", some (string_default item "id"));
                ( "started_at_ms",
                  some (J.int64 started_at_ms) );
                ( "sender_thread_id",
                  some
                    (get_or item "sender_thread_id" J.Null) );
                ("receiver_thread_id", some receiver_thread_id)
              ])
          receiver
    | _ -> None

let collab_as_legacy_end_event item completed_at_ms =
  match J.opt_string item "status" with
  | Some ("completed" | "failed" | "interrupted") -> (
    let tool = J.opt_string item "tool" in
    if collab_private_tool tool then None
    else
      let receiver = collab_receiver_thread_id item in
      let identity_fields receiver_thread_id =
        let nickname, role =
          collab_receiver_agent_identity item
            receiver_thread_id
        in
        [ ("receiver_agent_nickname", J.opt J.str nickname);
          ("receiver_agent_role", J.opt J.str role) ]
      in
      match tool with
      | Some "spawn_agent" ->
          let nickname, role =
            match receiver with
            | Some tid ->
                collab_receiver_agent_identity item tid
            | None -> (None, None)
          in
          Some
            (event "collab_agent_spawn_end"
               [ ("call_id", some (string_default item "id"));
                 ( "completed_at_ms",
                   some (J.int64 completed_at_ms) );
                 ( "sender_thread_id",
                   some
                     (get_or item "sender_thread_id" J.Null) );
                 ( "new_thread_id",
                   some (Option.value receiver ~default:J.Null)
                 );
                 ( "new_agent_nickname",
                   J.opt J.str nickname );
                 ("new_agent_role", J.opt J.str role);
                 ( "prompt",
                   some (string_default item "prompt") );
                 ("model", some (string_default item "model"));
                 ( "reasoning_effort",
                   some
                     (reasoning_effort_default item
                        "reasoning_effort") );
                 ( "status",
                   some
                     (match receiver with
                      | Some tid ->
                          collab_agent_status item tid
                      | None -> J.String "not_found") ) ])
      | Some "send_input" ->
          Option.map
            (fun receiver_thread_id ->
              event "collab_agent_interaction_end"
                ([ ("call_id",
                     some (string_default item "id") );
                   ( "completed_at_ms",
                     some (J.int64 completed_at_ms) );
                   ( "sender_thread_id",
                     some
                       (get_or item "sender_thread_id" J.Null)
                   );
                   ( "receiver_thread_id",
                     some receiver_thread_id ) ]
                 @ identity_fields receiver_thread_id
                 @ [ ( "prompt",
                       some (string_default item "prompt") );
                     ( "status",
                       some
                         (collab_agent_status item
                            receiver_thread_id) ) ]))
            receiver
      | Some "resume_agent" ->
          Option.map
            (fun receiver_thread_id ->
              event "collab_resume_end"
                ([ ("call_id",
                     some (string_default item "id") );
                   ( "completed_at_ms",
                     some (J.int64 completed_at_ms) );
                   ( "sender_thread_id",
                     some
                       (get_or item "sender_thread_id" J.Null)
                   );
                   ( "receiver_thread_id",
                     some receiver_thread_id ) ]
                 @ identity_fields receiver_thread_id
                 @ [ ( "status",
                       some
                         (collab_agent_status item
                            receiver_thread_id) ) ]))
            receiver
      | Some "wait" ->
          let agent_statuses =
            arr_or item "receiver_agents"
            |> List.map (fun agent ->
                   let tid =
                     get_or agent "thread_id" J.Null
                   in
                   J.obj
                     [ ("thread_id", some tid);
                       ( "agent_nickname",
                         opt_field agent "agent_nickname" );
                       ( "agent_role",
                         opt_field agent "agent_role" );
                       ( "status",
                         some (collab_agent_status item tid) )
                     ])
          in
          Some
            (event "collab_waiting_end"
               [ ( "sender_thread_id",
                   some
                     (get_or item "sender_thread_id" J.Null) );
                 ("call_id", some (string_default item "id"));
                 ( "completed_at_ms",
                   some (J.int64 completed_at_ms) );
                 ( "agent_statuses",
                   vec_skip_empty agent_statuses );
                 ( "statuses",
                   some
                     (get_or item "agents_states"
                        (J.Object [])) ) ])
      | Some "close_agent" ->
          Option.map
            (fun receiver_thread_id ->
              event "collab_close_end"
                ([ ("call_id",
                     some (string_default item "id") );
                   ( "completed_at_ms",
                     some (J.int64 completed_at_ms) );
                   ( "sender_thread_id",
                     some
                       (get_or item "sender_thread_id" J.Null)
                   );
                   ( "receiver_thread_id",
                     some receiver_thread_id ) ]
                 @ identity_fields receiver_thread_id
                 @ [ ( "status",
                       some
                         (collab_agent_status item
                            receiver_thread_id) ) ]))
            receiver
      | _ -> None)
  | _ -> None

let sub_agent_activity_as_legacy_event item occurred_at_ms =
  event "sub_agent_activity"
    [ ("model", null_field item "model");
      ("reasoning_effort", null_field item "reasoning_effort");
      ("event_id", some (string_default item "id"));
      ("occurred_at_ms", some (J.int64 occurred_at_ms));
      ( "agent_thread_id",
        some (get_or item "agent_thread_id" J.Null) );
      ("agent_path", some (get_or item "agent_path" J.Null));
      ("kind", some (get_or item "kind" J.Null)) ]

let web_search_as_legacy_event item =
  event "web_search_end"
    [ ("call_id", some (string_default item "id"));
      ("query", some (string_default item "query"));
      ("action", some (get_or item "action" J.Null));
      ("results", opt_field item "results") ]

(* ImageGenerationEnd: inline result flattened,
   transparent_background/failure/generation_id None,
   input_images empty, metadata empty -- all skipped. *)
let image_generation_as_legacy_event item =
  event "image_generation_end"
    [ ("call_id", some (string_default item "id"));
      ("status", some (string_default item "status"));
      ("revised_prompt", opt_field item "revised_prompt");
      ("result", some (string_default item "result"));
      ("saved_path", opt_field item "saved_path") ]

let file_change_as_legacy_begin_event item turn_id =
  event "patch_apply_begin"
    [ ("environment_cwd", opt_field item "environment_cwd");
      ("call_id", some (string_default item "id"));
      ("turn_id", some (J.String turn_id));
      ( "auto_approved",
        some (J.Bool (J.bool_or item "auto_approved" false)) );
      ("changes", some (get_or item "changes" (J.Object [])))
    ]

(* End declines until status present; success is exactly
   status == completed. *)
let file_change_as_legacy_end_event item turn_id =
  match J.opt_string item "status" with
  | Some ("completed" | "failed" | "declined" as status) ->
      Some
        (event "patch_apply_end"
           [ ( "environment_cwd",
               opt_field item "environment_cwd" );
             ("call_id", some (string_default item "id"));
             ("turn_id", some (J.String turn_id));
             ("stdout", some (string_default item "stdout"));
             ("stderr", some (string_default item "stderr"));
             ( "success",
               some (J.Bool (status = "completed")) );
             ( "changes",
               some (get_or item "changes" (J.Object [])) );
             ("status", some (J.String status)) ])
  | _ -> None

(* McpInvocation.arguments is None iff arguments is
   JSON null. *)
let mcp_invocation item =
  let arguments = get_or item "arguments" J.Null in
  J.obj
    [ ("server", some (string_default item "server"));
      ("environment_id", opt_field item "environment_id");
      ("tool", some (string_default item "tool"));
      ( "arguments",
        if arguments = J.Null then None else Some arguments )
    ]

let mcp_as_legacy_begin_event item turn_id =
  event "mcp_tool_call_begin"
    [ ("call_id", some (string_default item "id"));
      ("turn_id", some (J.String turn_id));
      ("invocation", some (mcp_invocation item));
      ("connector_id", opt_field item "connector_id");
      ( "mcp_app_resource_uri",
        opt_field item "mcp_app_resource_uri" );
      ("mcp_app_ui", opt_field item "mcp_app_ui");
      ("link_id", opt_field item "link_id");
      ("app_name", opt_field item "app_name");
      ("action_name", opt_field item "action_name");
      ("plugin_id", opt_field item "plugin_id");
      ("read_only_hint", opt_field item "read_only_hint") ]

(* End: result wins over error; neither, or missing
   duration, declines. Result is serde Result shape:
   {"Ok": ...} / {"Err": message}. *)
let mcp_as_legacy_end_event item turn_id =
  let result =
    match (get item "result", get item "error") with
    | Some (J.Object _ as r), _ ->
        Some (J.Object [ ("Ok", r) ])
    | Some r, _ when r <> J.Null ->
        Some (J.Object [ ("Ok", r) ])
    | _, Some (J.Object _ as error) ->
        Some
          (J.Object
             [ ( "Err",
                 J.String (str_or error "message" "") ) ])
    | _ -> None
  in
  match (result, get item "duration") with
  | Some result, Some duration when duration <> J.Null ->
      Some
        (event "mcp_tool_call_end"
           [ ("call_id", some (string_default item "id"));
             ("turn_id", some (J.String turn_id));
             ("invocation", some (mcp_invocation item));
             ( "mcp_app_resource_uri",
               opt_field item "mcp_app_resource_uri" );
             ("mcp_app_ui", opt_field item "mcp_app_ui");
             ("connector_id", opt_field item "connector_id");
             ("link_id", opt_field item "link_id");
             ("app_name", opt_field item "app_name");
             ("action_name", opt_field item "action_name");
             ("plugin_id", opt_field item "plugin_id");
             ("read_only_hint", opt_field item "read_only_hint");
             ("duration", some duration);
             ("result", some result) ])
  | _ -> None

(* ---------- TurnItem / lifecycle dispatch ---------- *)

let turn_item_type item = J.opt_string item "type"

(* TurnItem::as_legacy_events: lifecycle-owned items
   (command/dynamic/collab/sub-agent/review) and
   function-call-output/hook-prompt/plan/extension emit
   nothing here; file-change/MCP ends use empty turn_id. *)
let turn_item_as_legacy_events item show_raw =
  match turn_item_type item with
  | Some "UserMessage" -> [ user_message_as_legacy_event item ]
  | Some "AgentMessage" -> agent_message_as_legacy_events item
  | Some "WebSearch" -> [ web_search_as_legacy_event item ]
  | Some "ImageView" ->
      [ event "view_image_tool_call"
          [ ("environment_id", opt_field item "environment_id");
            ("call_id", some (string_default item "id"));
            ("path", some (get_or item "path" J.Null)) ] ]
  | Some "ImageGeneration" ->
      [ image_generation_as_legacy_event item ]
  | Some "FileChange" ->
      Option.to_list (file_change_as_legacy_end_event item "")
  | Some "McpToolCall" ->
      Option.to_list (mcp_as_legacy_end_event item "")
  | Some "Reasoning" ->
      reasoning_as_legacy_events item show_raw
  | Some "ContextCompaction" ->
      [ context_compaction_as_legacy_event item ]
  | _ -> []

(* ItemStartedEvent fanout. *)
let item_started_as_legacy_events started =
  let item = get_or started "item" (J.Object []) in
  let turn_id = str_or started "turn_id" "" in
  let started_at_ms = J.int64_or started "started_at_ms" 0L in
  match turn_item_type item with
  | Some "WebSearch" ->
      [ event "web_search_begin"
          [ ("call_id", some (string_default item "id")) ] ]
  | Some "ImageGeneration" ->
      [ event "image_generation_begin"
          [ ("call_id", some (string_default item "id")) ] ]
  | Some "FileChange" ->
      [ file_change_as_legacy_begin_event item turn_id ]
  | Some "McpToolCall" ->
      [ mcp_as_legacy_begin_event item turn_id ]
  | Some "CommandExecution" ->
      [ command_execution_as_legacy_begin_event item turn_id
          started_at_ms ]
  | Some "DynamicToolCall" ->
      [ dynamic_tool_call_as_legacy_request_event item turn_id
          started_at_ms ]
  | Some "CollabAgentToolCall" ->
      Option.to_list
        (collab_as_legacy_begin_event item started_at_ms)
  | _ -> []

(* ItemCompletedEvent fanout; everything else falls
   through to TurnItem::as_legacy_events. *)
let item_completed_as_legacy_events completed show_raw =
  let item = get_or completed "item" (J.Object []) in
  let turn_id = str_or completed "turn_id" "" in
  let completed_at_ms =
    J.int64_or completed "completed_at_ms" 0L
  in
  match turn_item_type item with
  | Some "McpToolCall" ->
      Option.to_list (mcp_as_legacy_end_event item turn_id)
  | Some "FileChange" ->
      Option.to_list
        (file_change_as_legacy_end_event item turn_id)
  | Some "CommandExecution" ->
      Option.to_list
        (command_execution_as_legacy_end_event item turn_id
           completed_at_ms)
  | Some "DynamicToolCall" ->
      Option.to_list
        (dynamic_tool_call_as_legacy_response_event item
           turn_id completed_at_ms)
  | Some "CollabAgentToolCall" ->
      Option.to_list
        (collab_as_legacy_end_event item completed_at_ms)
  | Some "SubAgentActivity" ->
      [ sub_agent_activity_as_legacy_event item
          completed_at_ms ]
  | Some "EnteredReviewMode" ->
      [ entered_review_mode_as_legacy_event item turn_id ]
  | Some "ExitedReviewMode" ->
      [ exited_review_mode_as_legacy_event item turn_id ]
  | _ -> turn_item_as_legacy_events item show_raw

(* EventMsg::as_legacy_events: only item lifecycle and
   delta events participate; deltas emit nothing, and
   every other EventMsg variant emits nothing. *)
let event_msg_as_legacy_events ev show_raw =
  match J.opt_string ev "type" with
  | Some "item_started" -> item_started_as_legacy_events ev
  | Some "item_completed" ->
      item_completed_as_legacy_events ev show_raw
  | Some
      ("agent_message_content_delta" | "reasoning_content_delta"
      | "reasoning_raw_content_delta") -> []
  | _ -> []
