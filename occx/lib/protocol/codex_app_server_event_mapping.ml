(* Protocol round 21, part 2: app-server event_mapping.rs
   + ThreadItemPayload::from(TurnItem) (T2 protocol,
   2026-12-23; transcription only, hard rule until
   2026-12-24 07:36 CST).

   Upstream: codex-rs/app-server-protocol/src/protocol/
   event_mapping.rs (761 lines incl. tests) --
   item_event_to_server_notification, every arm:
   DynamicToolCallResponse, CollabAgent{Spawn,
   Interaction,Waiting,Close,Resume}{Begin,End},
   SubAgentActivity, AgentMessageContentDelta,
   PlanDelta, Reasoning{Content,RawContent}Delta,
   AgentReasoningSectionBreak, Item{Started,Completed},
   PatchApplyUpdated, ExecCommand{Begin,OutputDelta,
   End}, McpToolCallProgress, TerminalInteraction, and
   the unreachable!() tail. Plus v2/item.rs
   From<CoreTurnItem> for ThreadItemPayload, From<
   CoreAgentStatus> for CollabAgentState, ThreadItem::
   {new,completed} timestamp rules, and Item{Started,
   Completed}Notification::new, which the mapping
   inlines.

   Representation: EventMsg wire JSON (snake_case type
   tag, Codex_protocol_types shape) in, (method,
   params) ServerNotification JSON (camelCase) out.
   TurnItem -> ThreadItemPayload is field-level:
   snake_case keys camelize, type tags map per the
   From impl, and the arms with real projection logic
   (AgentMessage source text, Reasoning summary/
   content rename, CommandExecution presentation +
   empty-output filter + duration_ms, FileChange
   convert_patch_changes + status default, review
   mode text, ImageGeneration inline ref) are
   transcribed explicitly; remaining arms carry their
   fields through the camelizer (modelled delta:
   nested enum renames beyond the named ones).

   Reuse (iron rule): part 1 builders (presentation,
   convert_patch_changes, review_output_text),
   Codex_json (ococ lib/json.ml shape),
   Codex_event_payloads base64 (chunk is Vec<u8>).
   ococ has no app-server event mapping; no dune
   dependency on the ococ library. *)

module J = Codex_json
module P = Codex_event_payloads
module B = Codex_app_server_item_builders

exception Unsupported_item_event of string

let str_field j key = Option.value (J.opt_string j key) ~default:""
let i64_field j key = J.int64_or j key 0L
let opt_json = function None -> J.Null | Some v -> v

(* ---------- snake_case -> camelCase (serde rename_all) ---------- *)

let camelize s =
  let buf = Buffer.create (String.length s) in
  let upper_next = ref false in
  String.iter
    (fun c ->
      if c = '_' then upper_next := true
      else if !upper_next then begin
        Buffer.add_char buf (Char.uppercase_ascii c);
        upper_next := false
      end
      else Buffer.add_char buf c)
    s;
  Buffer.contents buf

let rec camelize_json = function
  | J.Object fields ->
      J.Object
        (List.map (fun (k, v) -> (camelize k, camelize_json v)) fields)
  | J.Array xs -> J.Array (List.map camelize_json xs)
  | other -> other

let set_field j key value =
  match j with
  | J.Object fields ->
      if List.mem_assoc key fields then
        J.Object
          (List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fields)
      else J.Object (fields @ [ (key, value) ])
  | other -> other

let remove_field j key =
  match j with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

(* Duration JSON {secs,nanos} -> as_millis, i64::try_from:
   None on overflow (unlike part 1's unwrap_or(MAX)). *)
let duration_ms_opt j key =
  match J.find key j with
  | None | Some J.Null -> None
  | Some d ->
      let secs = J.int64_or d "secs" 0L in
      let nanos = J.int64_or d "nanos" 0L in
      if secs > Int64.div Int64.max_int 1000L || secs < 0L then None
      else
        Some
          (Int64.add (Int64.mul secs 1000L)
             (Int64.div nanos 1_000_000L))

(* ---------- CollabAgentState::from(AgentStatus) ---------- *)

(* Core wire: "pending_init"|"running"|"interrupted"|
   {"completed":msg?}|{"errored":msg}|"shutdown"|"not_found".
   completed keeps its optional message, errored wraps Some. *)
let collab_agent_state_of_core status =
  let make s message =
    J.obj
      [ ("status", J.some (J.String s));
        ("message", J.some message) ]
  in
  match status with
  | J.String "pending_init" -> make "pendingInit" J.Null
  | J.String "running" -> make "running" J.Null
  | J.String "interrupted" -> make "interrupted" J.Null
  | J.String "shutdown" -> make "shutdown" J.Null
  | J.String "not_found" -> make "notFound" J.Null
  | J.Object [ ("completed", message) ] -> make "completed" message
  | J.Object [ ("errored", message) ] -> make "errored" message
  | _ -> make "notFound" J.Null

let agent_status_is_failed status =
  match status with
  | J.String "not_found" -> true
  | J.Object fields -> List.mem_assoc "errored" fields
  | _ -> false

(* ---------- ThreadItemPayload::from(TurnItem) ---------- *)

(* TurnItem wire tags are the PascalCase variant names
   (#[serde(tag = "type")] with no rename_all, items.rs);
   ThreadItemPayload tags are camelCase (v2/item.rs).
   Unknown tags are a typed-decode rejection upstream, so
   they raise here instead of passing through camelized
   (fix round 5, finding #342). *)
let turn_item_type_to_payload_type = function
  | "UserMessage" -> "userMessage"
  | "HookPrompt" -> "hookPrompt"
  | "AgentMessage" -> "agentMessage"
  | "FunctionCallOutput" -> "functionCallOutput"
  | "Plan" -> "plan"
  | "Reasoning" -> "reasoning"
  | "CommandExecution" -> "commandExecution"
  | "FileChange" -> "fileChange"
  | "McpToolCall" -> "mcpToolCall"
  | "DynamicToolCall" -> "dynamicToolCall"
  | "CollabAgentToolCall" -> "collabAgentToolCall"
  | "SubAgentActivity" -> "subAgentActivity"
  | "WebSearch" -> "webSearch"
  | "ImageView" -> "imageView"
  | "Extension" -> "extension"
  | "ImageGeneration" -> "imageGeneration"
  | "EnteredReviewMode" -> "enteredReviewMode"
  | "ExitedReviewMode" -> "exitedReviewMode"
  | "ContextCompaction" -> "contextCompaction"
  | other -> raise (Unsupported_item_event other)

(* AgentMessageItem::source_text: joined Text parts. *)
let agent_message_source_text item =
  J.array_or item "content"
  |> List.filter_map (fun part ->
         match J.opt_string part "type" with
         | Some ("text" | "Text") -> J.opt_string part "text"
         | _ -> None)
  |> String.concat ""

(* ImageGenerationItem serde skips: savedPath/savedPathDisplay
   when None, inputImages/imageMetadata when empty,
   imagegenRequestId always (serde skip). *)
let normalize_image_generation_payload payload =
  payload
  |> (fun j -> remove_field j "imagegenRequestId")
  |> (fun j ->
       match J.find "savedPath" j with
       | None | Some J.Null -> remove_field j "savedPath"
       | Some _ -> j)
  |> (fun j ->
       match J.find "savedPathDisplay" j with
       | None | Some J.Null -> remove_field j "savedPathDisplay"
       | Some _ -> j)
  |> (fun j ->
       match J.find "inputImages" j with
       | None | Some (J.Array []) -> remove_field j "inputImages"
       | Some _ -> j)
  |> fun j ->
  match J.find "imageMetadata" j with
  | None | Some (J.Object []) -> remove_field j "imageMetadata"
  | Some _ -> j

(* ThreadItemPayload::image_view: LegacyAppPathString::
   with_file_reference over the PathUri + owner environment. *)
let image_view_payload id path environment_id =
  let label, link =
    match Codex_path_uri.path_uri_parse path with
    | Ok uri ->
        let label, link =
          Codex_path_uri.legacy_app_path_string_with_file_reference uri
            environment_id
        in
        ( Codex_path_uri.legacy_app_path_string_into_string label,
          Option.map Codex_path_uri.environment_path_uri_to_string link )
    | Error _ -> (path, None)
  in
  J.obj
    [ ("type", J.some (J.String "imageView"));
      ("id", J.some (J.String id));
      ("path", J.some (J.String label));
      ( "pathUri",
        J.some
          (match link with None -> J.Null | Some uri -> J.String uri) ) ]


(* ---------- v2 UserInput <-> core UserInput (turn.rs) ---------- *)

let image_detail_variants = [ "auto"; "low"; "high"; "original" ]

let user_input_detail json =
  match J.find "detail" json with
  | None | Some J.Null -> Ok J.Null
  | Some (J.String value) when List.mem value image_detail_variants ->
      Ok (J.String value)
  | Some _ -> Error "unknown variant for ImageDetail"

let text_element_of_json json =
  match J.find "byteRange" json with
  | Some range ->
      Ok
        (J.obj
           [ ( "byteRange",
               J.some
                 (J.obj
                    [ ("start", J.some (opt_json (J.find "start" range)));
                      ("end", J.some (opt_json (J.find "end" range))) ]) );
             ("placeholder", J.some (opt_json (J.find "placeholder" json))) ])
  | None -> Error "missing field `byteRange`"

let core_text_element_of_json json =
  match J.find "byte_range" json with
  | Some range ->
      Ok
        (J.obj
           [ ( "byte_range",
               J.some
                 (J.obj
                    [ ("start", J.some (opt_json (J.find "start" range)));
                      ("end", J.some (opt_json (J.find "end" range))) ]) );
             ("placeholder", J.some (opt_json (J.find "placeholder" json))) ])
  | None -> Error "missing field `byte_range`"

let map_result f items =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | item :: rest -> (
        match f item with
        | Ok value -> go (value :: acc) rest
        | Error e -> Error e)
  in
  go [] items

(* v2 UserInput wire decode/encode: detail renders null
   (serde default without skip), textElements default []. *)
let user_input_of_json json =
  match J.opt_string json "type" with
  | Some "text" -> (
      match J.opt_string json "text" with
      | None -> Error "missing field `text`"
      | Some text ->
          let elements =
            match J.find "textElements" json with
            | Some (J.Array items) -> items
            | _ -> []
          in
          match map_result text_element_of_json elements with
          | Error e -> Error e
          | Ok elements ->
              Ok
                (J.obj
                   [ ("type", J.some (J.String "text"));
                     ("text", J.some (J.String text));
                     ("textElements", J.some (J.Array elements)) ]))
  | Some "image" -> (
      match user_input_detail json with
      | Error e -> Error e
      | Ok detail -> (
          match (J.opt_string json "url", J.opt_string json "fileId") with
          | Some url, _ ->
              Ok
                (J.obj
                   [ ("type", J.some (J.String "image"));
                     ("url", J.some (J.String url));
                     ("detail", J.some detail) ])
          | None, Some file_id ->
              Ok
                (J.obj
                   [ ("type", J.some (J.String "image"));
                     ("fileId", J.some (J.String file_id));
                     ("detail", J.some detail) ])
          | None, None -> Error "missing field `url`"))
  | Some "localImage" -> (
      match (J.opt_string json "path", user_input_detail json) with
      | Some path, Ok detail ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "localImage"));
                 ("detail", J.some detail);
                 ("path", J.some (J.String path)) ])
      | None, _ -> Error "missing field `path`"
      | _, Error e -> Error e)
  | Some "audio" -> (
      match (J.opt_string json "url", J.opt_string json "fileId") with
      | Some url, _ ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "audio"));
                 ("url", J.some (J.String url)) ])
      | None, Some file_id ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "audio"));
                 ("fileId", J.some (J.String file_id)) ])
      | None, None -> Error "missing field `url`")
  | Some "localAudio" -> (
      match J.opt_string json "path" with
      | Some path ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "localAudio"));
                 ("path", J.some (J.String path)) ])
      | None -> Error "missing field `path`")
  | Some ("skill" | "mention" as kind) -> (
      match (J.opt_string json "name", J.opt_string json "path") with
      | Some name, Some path ->
          Ok
            (J.obj
               [ ("type", J.some (J.String kind));
                 ("name", J.some (J.String name));
                 ("path", J.some (J.String path)) ])
      | _ -> Error "missing field `name`")
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

let detail_field_skip detail =
  match detail with J.Null -> [] | value -> [ ("detail", J.some value) ]

(* UserInput::into_core: snake_case tags/fields, detail
   skips when None on the core side. *)
let user_input_into_core json =
  match user_input_of_json json with
  | Error e -> Error e
  | Ok input -> (
      match J.opt_string input "type" with
      | Some "text" ->
          let elements =
            match J.find "textElements" input with
            | Some (J.Array items) ->
                List.map
                  (fun element ->
                    let range =
                      match J.find "byteRange" element with
                      | Some range -> range
                      | None -> J.Null
                    in
                    J.obj
                      [ ( "byte_range",
                          J.some
                            (J.obj
                               [ ( "start",
                                   J.some (opt_json (J.find "start" range)) );
                                 ( "end",
                                   J.some (opt_json (J.find "end" range)) ) ])
                        );
                        ( "placeholder",
                          J.some (opt_json (J.find "placeholder" element)) )
                      ])
                  items
            | _ -> []
          in
          Ok
            (J.obj
               [ ("type", J.some (J.String "text"));
                 ("text", J.some (opt_json (J.find "text" input)));
                 ("text_elements", J.some (J.Array elements)) ])
      | Some "image" ->
          let reference =
            match J.opt_string input "url" with
            | Some url -> [ ("image_url", J.some (J.String url)) ]
            | None ->
                [ ( "file_id",
                    J.some (opt_json (J.find "fileId" input)) ) ]
          in
          Ok
            (J.obj
               ([ ("type", J.some (J.String "image")) ] @ reference
               @ detail_field_skip (opt_json (J.find "detail" input))))
      | Some "localImage" ->
          Ok
            (J.obj
               ([ ("type", J.some (J.String "local_image"));
                  ("path", J.some (opt_json (J.find "path" input))) ]
               @ detail_field_skip (opt_json (J.find "detail" input))))
      | Some "audio" ->
          let reference =
            match J.opt_string input "url" with
            | Some url -> [ ("audio_url", J.some (J.String url)) ]
            | None ->
                [ ( "file_id",
                    J.some (opt_json (J.find "fileId" input)) ) ]
          in
          Ok (J.obj ([ ("type", J.some (J.String "audio")) ] @ reference))
      | Some "localAudio" ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "local_audio"));
                 ("path", J.some (opt_json (J.find "path" input))) ])
      | Some ("skill" | "mention" as kind) ->
          Ok
            (J.obj
               [ ("type", J.some (J.String kind));
                 ("name", J.some (opt_json (J.find "name" input)));
                 ("path", J.some (opt_json (J.find "path" input))) ])
      | _ -> Error "unknown variant for UserInput")

(* UserInput::from(core). *)
let user_input_of_core json =
  match J.opt_string json "type" with
  | Some "text" ->
      let elements =
        match J.find "text_elements" json with
        | Some (J.Array items) -> items
        | _ -> []
      in
      let elements =
        List.map
          (fun element ->
            let range =
              match J.find "byte_range" element with
              | Some range -> range
              | None -> J.Null
            in
            J.obj
              [ ( "byteRange",
                  J.some
                    (J.obj
                       [ ("start", J.some (opt_json (J.find "start" range)));
                         ("end", J.some (opt_json (J.find "end" range))) ]) );
                ( "placeholder",
                  J.some (opt_json (J.find "placeholder" element)) ) ])
          elements
      in
      Ok
        (J.obj
           [ ("type", J.some (J.String "text"));
             ("text", J.some (opt_json (J.find "text" json)));
             ("textElements", J.some (J.Array elements)) ])
  | Some "image" -> (
      match user_input_detail json with
      | Error e -> Error e
      | Ok detail -> (
          match
            (J.opt_string json "image_url", J.opt_string json "file_id")
          with
          | Some url, _ ->
              Ok
                (J.obj
                   [ ("type", J.some (J.String "image"));
                     ("url", J.some (J.String url));
                     ("detail", J.some detail) ])
          | None, Some file_id ->
              Ok
                (J.obj
                   [ ("type", J.some (J.String "image"));
                     ("fileId", J.some (J.String file_id));
                     ("detail", J.some detail) ])
          | None, None -> Error "missing field `image_url`"))
  | Some "local_image" -> (
      match user_input_detail json with
      | Error e -> Error e
      | Ok detail ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "localImage"));
                 ("detail", J.some detail);
                 ("path", J.some (opt_json (J.find "path" json))) ]))
  | Some "audio" -> (
      match
        (J.opt_string json "audio_url", J.opt_string json "file_id")
      with
      | Some url, _ ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "audio"));
                 ("url", J.some (J.String url)) ])
      | None, Some file_id ->
          Ok
            (J.obj
               [ ("type", J.some (J.String "audio"));
                 ("fileId", J.some (J.String file_id)) ])
      | None, None -> Error "missing field `audio_url`")
  | Some "local_audio" ->
      Ok
        (J.obj
           [ ("type", J.some (J.String "localAudio"));
             ("path", J.some (opt_json (J.find "path" json))) ])
  | Some ("skill" | "mention" as kind) ->
      Ok
        (J.obj
           [ ("type", J.some (J.String kind));
             ("name", J.some (opt_json (J.find "name" json)));
             ("path", J.some (opt_json (J.find "path" json))) ])
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

(* Core TurnItem serialization: CommandExecutionItem's
   sandbox_type/executor_environment_id/model_context are
   serde(skip) and never reach the wire. *)
let core_turn_item_to_json item =
  match J.opt_string item "type" with
  | Some "CommandExecution" ->
      item
      |> (fun j -> remove_field j "sandbox_type")
      |> (fun j -> remove_field j "executor_environment_id")
      |> fun j -> remove_field j "model_context"
  | _ -> item

let thread_item_payload_of_turn_item item =
  let ty =
    match str_field item "type" with
    | "" -> (
        match J.opt_string item "kind" with
        | Some ("image_gen.generation" | "clock.sleep" | "web.search") ->
            "Extension"
        | _ -> "")
    | ty -> ty
  in
  let base = camelize_json item in
  let base =
    set_field base "type"
      (J.String (turn_item_type_to_payload_type ty))
  in
  match ty with
  | "UserMessage" ->
      (* content converts through v2 UserInput::from(core);
         clientId renders null when the core side skipped it *)
      let content =
        match J.find "content" item with
        | Some (J.Array items) ->
            J.Array
              (List.map
                 (fun input ->
                   match user_input_of_core input with
                   | Ok converted -> converted
                   | Error _ -> camelize_json input)
                 items)
        | _ -> J.Array []
      in
      base
      |> (fun j ->
           set_field j "clientId" (opt_json (J.find "client_id" item)))
      |> fun j -> set_field j "content" content
  | "AgentMessage" ->
      (* moderation renders the app-server shape (nulls for
         skipped core fields), memoryCitation rolloutIds
         become threadIds, absent Option fields render null,
         intelligentUi is serde(skip) *)
      let moderation =
        match J.find "moderation" item with
        | None | Some J.Null -> J.Null
        | Some moderation ->
            J.obj
              [ ( "promptWellbeingResults",
                  J.some
                    (opt_json
                       (J.find "promptWellbeingResults" moderation)) );
                ( "moderated",
                  J.some (opt_json (J.find "moderated" moderation)) );
                ("display", J.some (opt_json (J.find "display" moderation)))
              ]
      in
      let memory_citation =
        match J.find "memory_citation" item with
        | None | Some J.Null -> J.Null
        | Some citation ->
            let entries =
              match J.find "entries" citation with
              | Some (J.Array entries) ->
                  J.Array (List.map camelize_json entries)
              | _ -> J.Array []
            in
            J.obj
              [ ("entries", J.some entries);
                ( "threadIds",
                  J.some (opt_json (J.find "rollout_ids" citation)) ) ]
      in
      let file_environment =
        match J.find "file_environment" item with
        | None | Some J.Null -> J.Null
        | Some environment ->
            J.obj
              [ ( "environmentId",
                  J.some
                    (opt_json (J.find "environment_id" environment)) );
                ("cwd", J.some (opt_json (J.find "cwd" environment)));
                ( "workspaceRoots",
                  J.some
                    (opt_json (J.find "workspace_roots" environment)) ) ]
      in
      base
      |> (fun j -> remove_field j "content")
      |> (fun j -> remove_field j "contentFormat")
      |> (fun j -> remove_field j "rendering")
      |> (fun j -> remove_field j "intelligentUi")
      |> (fun j -> set_field j "moderation" moderation)
      |> (fun j -> set_field j "phase" (opt_json (J.find "phase" item)))
      |> (fun j -> set_field j "memoryCitation" memory_citation)
      |> (fun j -> set_field j "delivery" (opt_json (J.find "delivery" item)))
      |> (fun j ->
           set_field j "questions" (opt_json (J.find "questions" item)))
      |> (fun j -> set_field j "fileEnvironment" file_environment)
      |> fun j ->
      set_field j "text" (J.String (agent_message_source_text item))
  | "Reasoning" ->
      base
      |> (fun j -> remove_field j "summaryText")
      |> (fun j -> remove_field j "rawContent")
      |> (fun j ->
           set_field j "summary"
             (opt_json (J.find "summary_text" item)))
      |> fun j ->
      set_field j "content" (opt_json (J.find "raw_content" item))
  | "CommandExecution" ->
      let presentation = B.presentation_of_payload item in
      let cwd =
        match Codex_path_uri.path_uri_parse (str_field item "cwd") with
        | Ok uri ->
            Codex_path_uri.legacy_app_path_string_into_string
              (Codex_path_uri.legacy_app_path_string_of_path_uri uri)
        | Error _ -> str_field item "cwd"
      in
      base
      |> (fun j -> remove_field j "sandboxType")
      |> (fun j -> remove_field j "executorEnvironmentId")
      |> (fun j -> remove_field j "modelContext")
      |> (fun j -> remove_field j "interactionInput")
      |> (fun j -> set_field j "cwd" (J.String cwd))
      |> (fun j ->
           set_field j "pluginId" (opt_json (J.find "plugin_id" item)))
      |> (fun j ->
           set_field j "scriptPath" (opt_json (J.find "script_path" item)))
      |> (fun j ->
           set_field j "processId" (opt_json (J.find "process_id" item)))
      |> (fun j ->
           set_field j "exitCode" (opt_json (J.find "exit_code" item)))
      |> (fun j -> remove_field j "parsedCmd")
      |> (fun j -> remove_field j "duration")
      |> (fun j ->
           set_field j "command"
             (J.String presentation.B.cep_command))
      |> (fun j ->
           set_field j "commandActions"
             (J.Array presentation.B.cep_command_actions))
      |> (fun j ->
           set_field j "source"
             (J.String
                (B.command_execution_source_of_core
                   (Option.value (J.opt_string item "source")
                      ~default:"agent"))))
      |> (fun j ->
           set_field j "status"
             (J.String
                (B.command_execution_status_of_core
                   (str_field item "status"))))
      |> (fun j ->
           (* aggregated_output.filter(|o| !o.is_empty()) *)
           set_field j "aggregatedOutput"
             (match J.opt_string item "aggregated_output" with
              | Some "" | None -> J.Null
              | Some s -> J.String s))
      |> fun j ->
      set_field j "durationMs"
        (match duration_ms_opt item "duration" with
         | None -> J.Null
         | Some ms -> J.int64 ms)
  | "DynamicToolCall" ->
      base
      |> (fun j ->
           set_field j "namespace" (opt_json (J.find "namespace" item)))
      |> (fun j ->
           set_field j "contentItems"
             (match J.find "content_items" item with
              | Some (J.Array items) ->
                  J.Array
                    (List.map
                       (fun entry ->
                         entry
                         |> (fun e ->
                              match J.find "image_url" e with
                              | Some v ->
                                  set_field
                                    (remove_field e "image_url")
                                    "imageUrl" v
                              | None -> e)
                         |> fun e ->
                         match J.find "audio_url" e with
                         | Some v ->
                             set_field (remove_field e "audio_url")
                               "audioUrl" v
                         | None -> e)
                       items)
              | other -> opt_json other))
      |> (fun j -> set_field j "success" (opt_json (J.find "success" item)))
      |> (fun j -> remove_field j "duration")
      |> fun j ->
      set_field j "durationMs"
        (match duration_ms_opt item "duration" with
         | None -> J.Null
         | Some ms -> J.int64 ms)
  | "CollabAgentToolCall" ->
      let base =
        base |> (fun j -> remove_field j "receiverAgents")
        |> (fun j ->
             set_field j "tool"
               (J.String (camelize (str_field item "tool"))))
        |> (fun j ->
             set_field j "status"
               (J.String (camelize (str_field item "status"))))
        |> (fun j ->
             set_field j "prompt"
               (opt_json (J.find "prompt" item)))
        |> (fun j ->
             set_field j "model" (opt_json (J.find "model" item)))
        |> fun j ->
        set_field j "reasoningEffort"
          (opt_json (J.find "reasoning_effort" item))
      in
      let states =
        match J.find "agents_states" item with
        | Some (J.Object pairs) ->
            J.Object
              (List.map
                 (fun (k, v) -> (k, collab_agent_state_of_core v))
                 pairs)
        | _ -> J.Object []
      in
      set_field base "agentsStates" states
  | "FileChange" ->
      base
      |> (fun j -> remove_field j "environmentCwd")
      |> (fun j -> remove_field j "autoApproved")
      |> (fun j -> remove_field j "stdout")
      |> (fun j -> remove_field j "stderr")
      |> (fun j ->
           set_field j "changes"
             (J.Array
                (B.convert_patch_changes
                   (Option.value (J.find "changes" item)
                      ~default:(J.Object []))
                   (J.find "environment_cwd" item))))
      |> fun j ->
      set_field j "status"
        (J.String
           (match J.opt_string item "status" with
            | Some s -> B.patch_apply_status_of_core s
            | None -> "inProgress"))
  | "McpToolCall" ->
      (* From<CoreTurnItem>: connector/link/app fields fold into
         appContext, mcpAppResourceUri skips when None, result
         drops is_error. *)
      let app_context =
        match J.opt_string item "connector_id" with
        | None -> J.Null
        | Some connector_id ->
            J.obj
              [ ("connectorId", J.some (J.String connector_id));
                ("linkId", J.some (opt_json (J.find "link_id" item)));
                ( "resourceUri",
                  J.some
                    (opt_json (J.find "mcp_app_resource_uri" item)) );
                ("appName", J.some (opt_json (J.find "app_name" item)));
                ( "actionName",
                  J.some (opt_json (J.find "action_name" item)) ) ]
      in
      let result =
        match J.find "result" item with
        | None | Some J.Null -> J.Null
        | Some result ->
            J.obj
              [ ("content", J.some (opt_json (J.find "content" result)));
                ( "structuredContent",
                  J.some
                    (opt_json (J.find "structured_content" result)) );
                ("meta", J.some (opt_json (J.find "meta" result))) ]
      in
      base
      |> (fun j -> remove_field j "duration")
      |> (fun j -> remove_field j "connectorId")
      |> (fun j -> remove_field j "linkId")
      |> (fun j -> remove_field j "appName")
      |> (fun j -> remove_field j "actionName")
      |> (fun j ->
           set_field j "status"
             (J.String (camelize (str_field item "status"))))
      |> (fun j -> set_field j "appContext" app_context)
      |> (fun j ->
           match J.find "mcp_app_resource_uri" item with
           | None | Some J.Null -> remove_field j "mcpAppResourceUri"
           | Some _ -> j)
      |> (fun j ->
           set_field j "environmentId"
             (opt_json (J.find "environment_id" item)))
      |> (fun j ->
           set_field j "mcpAppUi"
             (match J.find "mcp_app_ui" item with
              | None | Some J.Null -> J.Null
              | Some ui -> camelize_json ui))
      |> (fun j ->
           set_field j "pluginId" (opt_json (J.find "plugin_id" item)))
      |> (fun j ->
           set_field j "readOnlyHint"
             (opt_json (J.find "read_only_hint" item)))
      |> (fun j -> set_field j "result" result)
      |> (fun j -> set_field j "error" (opt_json (J.find "error" item)))
      |> fun j ->
      set_field j "durationMs"
        (match duration_ms_opt item "duration" with
         | None -> J.Null
         | Some ms -> J.int64 ms)
  | "SubAgentActivity" ->
      base
      |> (fun j -> set_field j "model" (opt_json (J.find "model" item)))
      |> (fun j ->
           set_field j "reasoningEffort"
             (opt_json (J.find "reasoning_effort" item)))
      |> fun j ->
      set_field j "kind" (J.String (camelize (str_field item "kind")))
  | "WebSearch" ->
      (* results are opaque JSON and pass through verbatim;
         action Option fields render null *)
      let action =
        match J.find "action" item with
        | None | Some J.Null -> J.Null
        | Some action ->
            let kind = str_field action "type" in
            let fields =
              match kind with
              | "search" ->
                  [ ("query", opt_json (J.find "query" action));
                    ("queries", opt_json (J.find "queries" action)) ]
              | "open_page" ->
                  [ ("url", opt_json (J.find "url" action)) ]
              | "find_in_page" ->
                  [ ("url", opt_json (J.find "url" action));
                    ("pattern", opt_json (J.find "pattern" action)) ]
              | _ -> []
            in
            J.Object (("type", J.String (camelize kind)) :: fields)
      in
      base
      |> (fun j -> set_field j "action" action)
      |> fun j ->
      set_field j "results" (opt_json (J.find "results" item))
  | "EnteredReviewMode" ->
      base
      |> (fun j -> remove_field j "userFacingHint")
      |> fun j ->
      set_field j "review" (J.String (str_field item "user_facing_hint"))
  | "ExitedReviewMode" ->
      base
      |> (fun j -> remove_field j "reviewOutput")
      |> fun j ->
      set_field j "review"
        (J.String
           (B.review_output_text
              (match J.find "review_output" item with
               | None | Some J.Null -> None
               | Some o -> (
                   match P.review_output_event_of_json o with
                   | Ok ev -> Some ev
                   | Error _ -> None))))
  | "ImageGeneration" ->
      (* GeneratedImageRef is flattened untagged: Inline is the
         bare result field; savedPath/savedPathDisplay/
         inputImages/imageMetadata skip when absent/empty and
         imagegenRequestId is serde(skip). *)
      base
      |> (fun j -> remove_field j "imagegenRequestId")
      |> (fun j ->
           match J.find "savedPath" j with
           | None | Some J.Null -> remove_field j "savedPath"
           | Some _ -> j)
      |> (fun j ->
           match J.find "savedPathDisplay" j with
           | None | Some J.Null -> remove_field j "savedPathDisplay"
           | Some _ -> j)
      |> (fun j ->
           match J.find "inputImages" j with
           | None | Some (J.Array []) -> remove_field j "inputImages"
           | Some _ -> j)
      |> fun j ->
      (match J.find "imageMetadata" j with
       | None | Some (J.Object []) -> remove_field j "imageMetadata"
       | Some _ -> j)
  | "ImageView" ->
      image_view_payload (str_field item "id") (str_field item "path")
        (J.opt_string item "environment_id")
  | "Extension" -> (
      (* ExtensionItem::{ImageGeneration,Sleep,WebSearch}
         unwrap to the inner payload. The canonical wire form is
         the flattened kind-tagged envelope
         ({"kind":"image_gen.generation",...}); the payload type
         is the app-server wrapper variant. *)
      match J.find "item" item with
      | Some inner -> camelize_json inner
      | None -> (
          match J.opt_string item "kind" with
          | Some kind ->
              let payload_type =
                match kind with
                | "image_gen.generation" -> "imageGeneration"
                | "clock.sleep" -> "sleep"
                | "web.search" -> "webSearch"
                | other -> raise (Unsupported_item_event other)
              in
              let payload =
                base |> (fun j -> remove_field j "kind")
                |> fun j -> set_field j "type" (J.String payload_type)
              in
              if payload_type = "imageGeneration" then
                normalize_image_generation_payload payload
              else if payload_type = "webSearch" then
                set_field payload "results"
                  (opt_json (J.find "results" item))
              else payload
          | None -> base))
  | _ -> base

(* ThreadItem::new/completed: payload flat on the wire;
   completed_at_ms 0 means unrecorded -> null. ThreadItem::new
   also prepares an ImageGeneration payload for clients: a
   savedPath that is not an absolute path in the native (POSIX)
   convention is foreign, so it leaves the legacy field and is
   kept for display only when no savedPathUri identifies it. *)
let thread_item_json payload started_at_ms completed_at_ms =
  let payload =
    if str_field payload "type" <> "imageGeneration" then payload
    else
      match J.opt_string payload "savedPath" with
      | None -> payload
      | Some path ->
          let foreign =
            match
              Codex_path_uri
              .legacy_app_path_string_infer_absolute_path_convention
                (Codex_path_uri.legacy_app_path_string_from_string
                   path)
            with
            | Some Codex_path_uri.Posix -> false
            | Some Codex_path_uri.Windows | None -> true
          in
          if not foreign then payload
          else
            let payload = remove_field payload "savedPath" in
            (match J.find "savedPathUri" payload with
             | None | Some J.Null ->
                 set_field payload "savedPathDisplay" (J.String path)
             | Some _ -> payload)
  in
  let with_started =
    set_field payload "startedAtMs"
      (match started_at_ms with
       | None -> J.Null
       | Some ms -> J.int64 ms)
  in
  set_field with_started "completedAtMs"
    (match completed_at_ms with
     | None -> J.Null
     | Some ms -> J.int64 ms)

let item_started_notification thread_id turn_id payload started_at_ms =
  ( "item/started",
    J.obj
      [ ( "item",
          J.some
            (thread_item_json payload (Some started_at_ms) None) );
        ("threadId", J.some (J.String thread_id));
        ("turnId", J.some (J.String turn_id));
        ("startedAtMs", J.some (J.int64 started_at_ms)) ] )

let item_completed_notification thread_id turn_id payload
    started_at_ms completed_at_ms =
  let completed =
    if completed_at_ms = 0L then None else Some completed_at_ms
  in
  ( "item/completed",
    J.obj
      [ ( "item",
          J.some
            (thread_item_json payload started_at_ms completed) );
        ("threadId", J.some (J.String thread_id));
        ("turnId", J.some (J.String turn_id));
        ("contentTokenCount", J.some J.Null);
        ("completedAtMs", J.some (J.int64 completed_at_ms)) ] )

(* ---------- collab item helper ---------- *)

let collab_item ev tool status receiver_thread_ids prompt model
    reasoning_effort agents_states =
  J.obj
    [ ("type", J.some (J.String "collabAgentToolCall"));
      ("id", J.some (J.String (str_field ev "call_id")));
      ("tool", J.some (J.String tool));
      ("status", J.some (J.String status));
      ( "senderThreadId",
        J.some (J.String (str_field ev "sender_thread_id")) );
      ( "receiverThreadIds",
        J.some
          (J.Array (List.map (fun s -> J.String s) receiver_thread_ids))
      );
      ("prompt", J.some (opt_json prompt));
      ("model", J.some (opt_json model));
      ("reasoningEffort", J.some (opt_json reasoning_effort));
      ("agentsStates", J.some agents_states) ]

let collab_end_status ev =
  if agent_status_is_failed (opt_json (J.find "status" ev)) then
    "failed"
  else "completed"

let single_agent_state receiver_id ev =
  J.Object
    [ ( receiver_id,
        collab_agent_state_of_core
          (opt_json (J.find "status" ev)) ) ]

(* ---------- item_event_to_server_notification ---------- *)

let item_event_to_server_notification msg thread_id turn_id =
  let ty = str_field msg "type" in
  match ty with
  | "dynamic_tool_call_response" ->
      let success =
        match J.find "success" msg with
        | Some (J.Bool b) -> b
        | _ -> false
      in
      let content_items =
        J.array_or msg "content_items"
        |> List.map (fun item ->
               (* core -> v2 DynamicToolCallOutputContentItem:
                  same variants, camelCase tags *)
               let base = camelize_json item in
               set_field base "type"
                 (J.String
                    (camelize (str_field item "type"))))
      in
      let item =
        J.obj
          [ ("type", J.some (J.String "dynamicToolCall"));
            ("id", J.some (J.String (str_field msg "call_id")));
            ("namespace", J.some (opt_json (J.find "namespace" msg)));
            ("tool", J.some (J.String (str_field msg "tool")));
            ("arguments", J.some (opt_json (J.find "arguments" msg)));
            ( "status",
              J.some
                (J.String (if success then "completed" else "failed"))
            );
            ("contentItems", J.some (J.Array content_items));
            ("success", J.some (J.Bool success));
            ( "durationMs",
              J.some
                (match duration_ms_opt msg "duration" with
                 | None -> J.Null
                 | Some ms -> J.int64 ms) ) ]
      in
      (* response.turn_id, not the caller's turn_id *)
      item_completed_notification thread_id
        (str_field msg "turn_id") item None
        (i64_field msg "completed_at_ms")
  | "collab_agent_spawn_begin" ->
      item_started_notification thread_id turn_id
        (collab_item msg "spawnAgent" "inProgress" []
           (J.find "prompt" msg) (J.find "model" msg)
           (J.find "reasoning_effort" msg) (J.Object []))
        (i64_field msg "started_at_ms")
  | "collab_agent_spawn_end" ->
      let receiver = J.opt_string msg "new_thread_id" in
      let status =
        if agent_status_is_failed (opt_json (J.find "status" msg))
        then "failed"
        else if receiver <> None then "completed"
        else "failed"
      in
      let receiver_ids, states =
        match receiver with
        | Some id -> ([ id ], single_agent_state id msg)
        | None -> ([], J.Object [])
      in
      item_completed_notification thread_id turn_id
        (collab_item msg "spawnAgent" status receiver_ids
           (J.find "prompt" msg) (J.find "model" msg)
           (J.find "reasoning_effort" msg) states)
        None
        (i64_field msg "completed_at_ms")
  | "collab_agent_interaction_begin" ->
      item_started_notification thread_id turn_id
        (collab_item msg "sendInput" "inProgress"
           [ str_field msg "receiver_thread_id" ]
           (J.find "prompt" msg) None None (J.Object []))
        (i64_field msg "started_at_ms")
  | "collab_agent_interaction_end" ->
      let receiver = str_field msg "receiver_thread_id" in
      item_completed_notification thread_id turn_id
        (collab_item msg "sendInput" (collab_end_status msg)
           [ receiver ] (J.find "prompt" msg) None None
           (single_agent_state receiver msg))
        None
        (i64_field msg "completed_at_ms")
  | "sub_agent_activity" ->
      let item =
        J.obj
          [ ("type", J.some (J.String "subAgentActivity"));
            ("model", J.some (opt_json (J.find "model" msg)));
            ( "reasoningEffort",
              J.some (opt_json (J.find "reasoning_effort" msg)) );
            ("id", J.some (J.String (str_field msg "event_id")));
            ( "kind",
              J.some
                (J.String (camelize (str_field msg "kind"))) );
            ( "agentThreadId",
              J.some (J.String (str_field msg "agent_thread_id")) );
            ( "agentPath",
              J.some (J.String (str_field msg "agent_path")) ) ]
      in
      item_completed_notification thread_id turn_id item None
        (i64_field msg "occurred_at_ms")
  | "collab_waiting_begin" ->
      item_started_notification thread_id turn_id
        (collab_item msg "wait" "inProgress"
           (J.string_list msg "receiver_thread_ids")
           None None None (J.Object []))
        (i64_field msg "started_at_ms")
  | "collab_waiting_end" ->
      let statuses =
        match J.find "statuses" msg with
        | Some (J.Object pairs) -> pairs
        | _ -> []
      in
      let status =
        if List.exists (fun (_, s) -> agent_status_is_failed s) statuses
        then "failed"
        else "completed"
      in
      let states =
        J.Object
          (List.map
             (fun (id, s) -> (id, collab_agent_state_of_core s))
             statuses)
      in
      item_completed_notification thread_id turn_id
        (collab_item msg "wait" status (List.map fst statuses) None
           None None states)
        None
        (i64_field msg "completed_at_ms")
  | "collab_close_begin" ->
      item_started_notification thread_id turn_id
        (collab_item msg "closeAgent" "inProgress"
           [ str_field msg "receiver_thread_id" ]
           None None None (J.Object []))
        (i64_field msg "started_at_ms")
  | "collab_close_end" ->
      let receiver = str_field msg "receiver_thread_id" in
      item_completed_notification thread_id turn_id
        (collab_item msg "closeAgent" (collab_end_status msg)
           [ receiver ] None None None
           (single_agent_state receiver msg))
        None
        (i64_field msg "completed_at_ms")
  | "collab_resume_begin" ->
      item_started_notification thread_id turn_id
        (collab_item msg "resumeAgent" "inProgress"
           [ str_field msg "receiver_thread_id" ]
           None None None (J.Object []))
        (i64_field msg "started_at_ms")
  | "collab_resume_end" ->
      let receiver = str_field msg "receiver_thread_id" in
      item_completed_notification thread_id turn_id
        (collab_item msg "resumeAgent" (collab_end_status msg)
           [ receiver ] None None None
           (single_agent_state receiver msg))
        None
        (i64_field msg "completed_at_ms")
  | "agent_message_content_delta" ->
      ( "item/agentMessage/delta",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "item_id")));
            ("delta", J.some (J.String (str_field msg "delta"))) ] )
  | "plan_delta" ->
      ( "item/plan/delta",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "item_id")));
            ("delta", J.some (J.String (str_field msg "delta"))) ] )
  | "reasoning_content_delta" ->
      ( "item/reasoning/summaryTextDelta",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "item_id")));
            ("delta", J.some (J.String (str_field msg "delta")));
            ( "summaryIndex",
              J.some (J.int64 (i64_field msg "summary_index")) ) ] )
  | "reasoning_raw_content_delta" ->
      ( "item/reasoning/textDelta",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "item_id")));
            ("delta", J.some (J.String (str_field msg "delta")));
            ( "contentIndex",
              J.some (J.int64 (i64_field msg "content_index")) ) ] )
  | "agent_reasoning_section_break" ->
      ( "item/reasoning/summaryPartAdded",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "item_id")));
            ( "summaryIndex",
              J.some (J.int64 (i64_field msg "summary_index")) ) ] )
  | "item_started" ->
      let item =
        Option.value (J.find "item" msg) ~default:(J.Object [])
      in
      (* Starts can include the whole source: an AgentMessage
         with content_format is cleared until a rendered
         update arrives. *)
      let item =
        if
          str_field item "type" = "AgentMessage"
          && (match J.find "content_format" item with
              | None | Some J.Null -> false
              | Some _ -> true)
        then
          item
          |> (fun j -> set_field j "content" (J.Array []))
          |> fun j -> remove_field j "content_format"
        else item
      in
      item_started_notification thread_id turn_id
        (thread_item_payload_of_turn_item item)
        (i64_field msg "started_at_ms")
  | "item_completed" ->
      let item =
        Option.value (J.find "item" msg) ~default:(J.Object [])
      in
      let method_, params =
        item_completed_notification thread_id turn_id
          (thread_item_payload_of_turn_item item)
          (J.opt_int64 msg "started_at_ms")
          (i64_field msg "completed_at_ms")
      in
      ( method_,
        set_field params "contentTokenCount"
          (opt_json (J.find "content_token_count" msg)) )
  | "patch_apply_updated" ->
      ( "item/fileChange/patchUpdated",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "call_id")));
            ( "changes",
              J.some
                (J.Array
                   (B.convert_patch_changes
                      (Option.value (J.find "changes" msg)
                         ~default:(J.Object []))
                      (J.find "environment_cwd" msg))) ) ] )
  | "exec_command_begin" ->
      item_started_notification thread_id turn_id
        (B.build_command_execution_begin_item msg)
        (i64_field msg "started_at_ms")
  | "mcp_tool_call_progress" ->
      (* progress.turn_id: the originating turn wins *)
      ( "item/mcpToolCall/progress",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String (str_field msg "turn_id")));
            ("itemId", J.some (J.String (str_field msg "call_id")));
            ("message", J.some (J.String (str_field msg "message")))
          ] )
  | "exec_command_output_delta" ->
      let chunk =
        match J.opt_string msg "chunk" with
        | Some encoded -> (
            match P.base64_decode encoded with
            | Ok bytes -> bytes
            | Error _ -> "")
        | None -> ""
      in
      ( "item/commandExecution/outputDelta",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "call_id")));
            (* String::from_utf8_lossy, exact maximal-subpart
               replacement (fix round 3). *)
            ("delta", J.some (J.String (J.utf8_lossy chunk))) ] )
  | "terminal_interaction" ->
      ( "item/commandExecution/terminalInteraction",
        J.obj
          [ ("threadId", J.some (J.String thread_id));
            ("turnId", J.some (J.String turn_id));
            ("itemId", J.some (J.String (str_field msg "call_id")));
            ( "processId",
              J.some (J.String (str_field msg "process_id")) );
            ("stdin", J.some (J.String (str_field msg "stdin"))) ] )
  | "exec_command_end" ->
      item_completed_notification thread_id turn_id
        (B.build_command_execution_end_item msg)
        None
        (i64_field msg "completed_at_ms")
  | other -> raise (Unsupported_item_event other)
