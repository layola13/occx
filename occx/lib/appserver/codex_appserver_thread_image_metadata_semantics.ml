(* Completeness deepening round 18 (appserver line): behavioral
   1:1 transcription of the last seven backend/long-tail-note
   Partial modules on the app-server/protocol side: thread image
   references, turn-metadata cache staging, thread/delete,
   thread/resume redaction, and protocol v2 environment/hook/
   process wire shapes (openai/codex 52baeae).  Pure decisions,
   gates, error mapping and wire shapes are transcribed; live
   rollout/sqlite stores, backend delete receipts and process
   execution stay in COVERAGE.md.  Overlap registered only; no
   ococ code linked. *)

let transcribed_modules =
  [
    ("app-server/src/thread_image_references.rs", 333);
    ("app-server/src/turn_metadata.rs", 161);
    ("app-server/src/request_processors/thread_delete.rs", 379);
    ("app-server/src/request_processors/thread_resume_redaction.rs", 279);
    ("app-server-protocol/src/protocol/v2/environment.rs", 150);
    ("app-server-protocol/src/protocol/v2/hook.rs", 158);
    ("app-server-protocol/src/protocol/v2/process.rs", 208);
  ]

let invalid_request_code = -32600
let internal_error_code = -32603

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains_char c s =
  let rec loop i = i < String.length s && (s.[i] = c || loop (i + 1)) in
  loop 0

(* ---------- thread_image_references.rs ---------- *)

(* Inline image inputs are the only deferrable user inputs, and
   only when the URL is a private rollout reference or a base64
   data URL with a non-empty body.  [body] is the parsed data-URL
   payload (None when not a base64 data URL). *)
let image_body_present = function Some body -> body <> "" | None -> false

let is_deferrable_image ~kind ~is_rollout_reference ~body =
  kind = `Inline_image && (is_rollout_reference || image_body_present body)

(* Attachment slots count every Image/LocalImage input in order,
   including file-id/path/remote ones that keep their slot; the
   content index is the plain position.  Returns (content_index,
   attachment_index) per input. *)
let attachment_indices kinds =
  let rec loop content attachment acc = function
    | [] -> List.rev acc
    | kind :: rest ->
        let next =
          match kind with
          | `Image | `Local_image -> attachment + 1
          | _ -> attachment
        in
        loop (content + 1) next ((content, attachment) :: acc) rest
  in
  loop 0 0 [] kinds

(* Source key: "<client_id>:<attachment_index>", only for a
   non-empty client id. *)
let image_source_key ~client_id ~attachment_index =
  match client_id with
  | Some id when id <> "" ->
      Some (Printf.sprintf "%s:%d" id attachment_index)
  | _ -> None

(* Generated results may be bare base64: a ':' means the value must
   parse as a data URL, otherwise any non-empty value is the body. *)
let generated_body_present result ~body =
  if contains_char ':' result then image_body_present body
  else result <> ""

(* may_have_deferrable_image: user messages scan inputs; image
   generation only checks non-emptiness (bare-base64 scan is left
   to the worker); everything else is false. *)
let may_have_deferrable_image = function
  | `User_message inputs -> List.exists (fun deferrable -> deferrable) inputs
  | `Image_generation_inline result -> result <> ""
  | `Other -> false

type image_ref = {
  turn_id : string;
  item_id : string;
  index : int;
  width : int option;
  height : int option;
  source_key : string option;
}

(* Only public coordinates and dimensions leave the server: a
   rollout reference takes rollout dimensions, an inline body
   takes encoded dimensions, and no body means no ref at all. *)
let make_image_ref ~turn_id ~item_id ~index ~is_rollout_reference
    ~rollout_dimensions ~body ~encoded_dimensions ~source_key =
  let dimensions =
    if is_rollout_reference then rollout_dimensions
    else
      match body with
      | Some body when body <> "" -> encoded_dimensions
      | _ -> None
  in
  if (not is_rollout_reference) && not (image_body_present body) then None
  else
    Some
      {
        turn_id;
        item_id;
        index;
        width = Option.map fst dimensions;
        height = Option.map snd dimensions;
        source_key;
      }

(* Generated refs always sit at index 0 with no source key. *)
let generated_ref_index = 0
let generated_ref_source_key = None

(* metadata_refs: user messages project every inline image,
   image generation projects its single ref, other payloads none.
   The opening prompt already travels in the summary. *)
let metadata_refs_kind = function
  | `User_message -> `Per_input_refs
  | `Image_generation_inline -> `Single_generated_ref
  | `Other -> `No_refs

(* project_item: a user message with any deferrable image defers
   each projectable inline input (detail preserved) and keeps the
   rest verbatim; image generation defers only when a ref can be
   built, carrying every other field across (imagegen_request_id
   is the one dropped field); anything else stays an item. *)
let project_item_decision ~kind ~any_deferrable ~ref_buildable =
  match kind with
  | `User_message when any_deferrable -> `Deferred_user_message
  | `Image_generation_inline when ref_buildable ->
      `Deferred_image_generation
  | _ -> `Plain_item

let deferred_generation_dropped_fields = [ "imagegenRequestId" ]

(* project_items/project_summaries wrap rows as Projected and
   preserve entry timing, output_deferred, turn metadata and the
   page cursors/items_revision verbatim. *)
let projected_rows_tag = "projected"

(* read_image: user input at [index] must be inline with a body,
   and a supplied key must equal the entry source key; generated
   reads require index 0 and no key. *)
let read_image_admitted ~kind ~index ~key ~entry_source_key
    ~body_present =
  match kind with
  | `User_message ->
      body_present
      && (match key with
          | None -> true
          | Some key -> Some key = entry_source_key)
  | `Image_generation_inline ->
      index = 0 && key = None && body_present
  | `Other -> false

(* ---------- turn_metadata.rs ---------- *)

let turn_metadata_cache_file = "turn_metadata_1.sqlite"

(* Facts stage privately (position -1, never matching a read)
   until the completion transaction publishes the history
   position; equal positions assume the same rollout prefix. *)
let staged_position = -1
let published_position ~completion =
  match completion with Some (position, _) -> position | None -> -1

let published_final_agent_ordinal ~completion =
  match completion with Some (_, answer) -> answer | None -> None

(* The cache is initialized iff PRAGMA user_version equals the
   turn-metadata format; otherwise schema + version are written
   in the writer transaction. *)
let turn_cache_initialized ~user_version ~format = user_version = format

(* First batch = item count covers items + patches; it supersedes
   any abandoned private turn in the rollout.  Later batches only
   publish onto a still-private row, so a discarded prefix never
   publishes its remainder alone. *)
let turn_cache_first_batch ~count ~items ~patches =
  count = items + patches

let turn_cache_write_kind ~first_batch =
  if first_batch then `Insert_after_clearing_private
  else `Update_private_only

(* Patch records join only a completing turn with patches, need
   final file counts, and must fit the source budget once the two
   JSON array brackets are stripped. *)
let patch_records_admitted ~completing ~has_patches = completing && has_patches

let patch_budget_ok ~record_json_length ~budget =
  record_json_length - 2 < budget

let missing_final_file_counts_error = "missing final file counts"
let patch_metadata_exceeds_source_error = "patch metadata exceeds source"

(* Empty fact arrays are skipped; a JSON null records unsupported
   input as one null payload row. *)
let fact_records_written records = records <> "[]"
let unsupported_input_records = "null"

let turn_cache_delete_sql = "DELETE FROM turns WHERE rollout=?"

let turn_cache_clear_private_sql =
  "DELETE FROM turns WHERE rollout=? AND turn_id<>? AND position<0"

(* ---------- request_processors/thread_delete.rs ---------- *)

let thread_delete_metric = "codex.app_server.thread_delete"
let thread_delete_duration_metric = "codex.app_server.thread_delete.duration"
let thread_delete_receipt_timeout_secs = 5

(* Only the bounded category goes to metrics; the RPC error is
   the same safe internal error for every receipt failure. *)
let delete_receipt_failure_kind = function
  | `Auth -> "auth"
  | `Timeout -> "timeout"
  | `Transport -> "transport"
  | `Unexpected_status status when status >= 400 && status < 500 ->
      "http_4xx"
  | `Unexpected_status status when status >= 500 && status < 600 ->
      "http_5xx"
  | `Unexpected_status _ -> "unexpected_status"

let delete_receipt_failure_error =
  ( internal_error_code,
    "Could not record the deletion with ChatGPT. Reconnect and try \
     deleting again." )

let delete_owner_error =
  ( "local",
    ( internal_error_code,
      "Could not verify the local session owner. Try deleting again." ) )

let delete_account_changed_error =
  ( "auth",
    ( invalid_request_code,
      "The ChatGPT account changed. Switch back and try deleting again." )
  )

(* Request metrics record only for a local thread store, tagged
   phase=request with success/error outcome; receipt metrics tag
   phase=receipt with acknowledged/skipped or error+error_kind. *)
let delete_request_metric_tags ~local_store ~succeeded =
  if not local_store then None
  else
    Some
      [
        ("phase", "request");
        ("outcome", if succeeded then "success" else "error");
      ]

let delete_receipt_metric_tags = function
  | Ok outcome -> [ ("phase", "receipt"); ("outcome", outcome) ]
  | Error kind ->
      [ ("phase", "receipt"); ("outcome", "error"); ("error_kind", kind) ]

(* Saved side chats need a local store and must be attached to and
   forked from the root with the TUI side-chat source; their
   subtrees merge without duplicates. *)
let saved_side_chat_admitted ~local_store ~attached_to_root
    ~forked_from_root ~tui_side_chat_source =
  local_store && attached_to_root && forked_from_root
  && tui_side_chat_source

let saved_side_chat_requires_local_store_error =
  (invalid_request_code, "saved side chat deletion requires a local thread store")

let saved_side_chat_outside_sidebar_error ~child ~root =
  ( invalid_request_code,
    Printf.sprintf
      "Thread %s is an attachment outside the TUI sidebar for %s. Remove \
       it before deleting the conversation."
      child root )

let merge_subtree_ids existing additions =
  existing
  @ List.filter (fun id -> not (List.mem id existing)) additions

(* Preflight always runs on a local store; receipts are required
   by saved side chats or the backend-first feature. *)
let delete_preflight_required_receipts ~includes_saved_side_chats
    ~backend_first_feature =
  includes_saved_side_chats || backend_first_feature

(* Delete order: descendants reversed, root last; notifications
   follow in that same order after the response. *)
let delete_order ~root descendants = List.rev descendants @ [ root ]

(* Receipt scope: ChatGPT auth, not FedRAMP, default backend URL
   (trailing slashes ignored), with user and account ids.  No
   scope or no owned threads means the receipt is skipped; one
   acknowledgement covers the whole owned subtree. *)
let delete_request_scope ~chatgpt_auth ~fedramp ~base_url_is_default
    ~user_id ~account_id =
  if (not chatgpt_auth) || fedramp || not base_url_is_default then None
  else
    match (user_id, account_id) with
    | Some user, Some account -> Some (user, account)
    | _ -> None

let trim_trailing_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n

let delete_base_url_is_default ~resolved ~default =
  trim_trailing_slashes resolved = trim_trailing_slashes default

let delete_receipt_outcome ~has_scope ~owned_threads =
  if (not has_scope) || owned_threads = 0 then "skipped"
  else "acknowledged"

(* Owned = creator user/account exactly match the scope; a thread
   missing from both state db and rollout is skipped, any other
   owner lookup failure is the local owner error. *)
let delete_thread_owned ~creator_user ~creator_account ~scope =
  match (creator_user, creator_account) with
  | Some user, Some account -> (user, account) = scope
  | _ -> false

(* Root validation: a loaded non-ephemeral thread deletes; an
   ephemeral one rejects; a missing root still deletes when it
   has descendants, deletion state, or owned images (the side
   chat may be the only remaining evidence). *)
let validate_root_delete ~loaded ~ephemeral ~store_found
    ~not_found_error ~has_descendants ~has_deletion_state
    ~has_owned_images ~thread_id =
  if loaded then
    if ephemeral then
      Error
        ( invalid_request_code,
          Printf.sprintf
            "thread is not persisted and cannot be deleted: %s" thread_id )
    else Ok ()
  else if store_found then Ok ()
  else if
    not_found_error
    && (has_descendants || has_deletion_state || has_owned_images)
  then Ok ()
  else Error (invalid_request_code, "thread not found: " ^ thread_id)

(* Store error mapping: not-found/invalid/conflict are invalid
   requests, unsupported keeps its operation error, the rest are
   internal. *)
let thread_store_delete_error = function
  | `Thread_not_found thread_id ->
      (invalid_request_code, "thread not found: " ^ thread_id)
  | `Invalid_request message | `Conflict message ->
      (invalid_request_code, message)
  | `Unsupported operation ->
      ( invalid_request_code,
        "unsupported thread store operation: " ^ operation )
  | `Other message ->
      (internal_error_code, "failed to delete thread: " ^ message)

(* ---------- request_processors/thread_resume_redaction.rs ---------- *)

(* Response-only bandaid for ChatGPT mobile clients: persisted
   history, model resume history and other APIs stay unchanged. *)
let redacted_payload = "[redacted]"

let is_chatgpt_mobile_client name =
  name = "codex_chatgpt_android_remote"
  || name = "codex_chatgpt_ios_remote"

let should_redact_thread_resume_payloads = function
  | Some name -> is_chatgpt_mobile_client name
  | None -> false

(* MCP calls keep their shape: arguments become the redacted
   string, a present result becomes one redacted text block with
   no structured content/meta, an error message redacts.
   Image-generation items are removed; everything else is kept. *)
let resume_item_disposition = function
  | `Mcp_tool_call -> `Keep_redacted
  | `Image_generation -> `Remove
  | `Other -> `Keep

let redacted_mcp_result_content = [ ("text", redacted_payload) ]
let redacted_mcp_result_structured_content = None
let redacted_mcp_result_meta = None

let redact_mcp_arguments _arguments = redacted_payload

let redact_mcp_result = function
  | Some _ -> Some redacted_mcp_result_content
  | None -> None

let redact_mcp_error_message = function
  | Some _ -> Some redacted_payload
  | None -> None

(* ---------- protocol v2 environment.rs ---------- *)

let thread_environment_fields =
  [ "environmentId"; "cwd"; "runtimeWorkspaceRoots" ]

let environment_add_params_fields =
  [
    "environmentId";
    "execServerUrl";
    "authBearerToken";
    "websocketRequestId";
    "connectTimeoutMs";
    "skills";
  ]

let environment_add_response_fields = []
let environment_skills_params_fields = [ "required" ]

let environment_connection_notification_fields =
  [ "threadId"; "environmentId" ]

let environment_info_params_fields = [ "environmentId" ]
let environment_info_response_fields = [ "shell"; "cwd" ]
let environment_status_params_fields = [ "environmentId" ]
let environment_status_response_fields = [ "status"; "error" ]
let environment_shell_info_fields = [ "name"; "path" ]

(* Status is observed without starting or recovering the
   environment; error detail rides only disconnected/unknown. *)
let environment_status_wire = function
  | `Ready -> "ready"
  | `Pending -> "pending"
  | `Disconnected -> "disconnected"
  | `Unknown -> "unknown"

let environment_status_error_included = function
  | `Disconnected | `Unknown -> true
  | `Ready | `Pending -> false

let environment_status_starts_environment = false

(* Bearer token / websocket request id require a secure transport
   or a loopback destination. *)
let environment_credential_admitted ~secure_transport ~loopback =
  secure_transport || loopback

(* ---------- protocol v2 hook.rs ---------- *)

let hook_event_names =
  [
    "preModelRequest";
    "postModelRequest";
    "preToolUse";
    "permissionRequest";
    "postToolUse";
    "preCompact";
    "postCompact";
    "sessionStart";
    "sessionEnd";
    "userPromptSubmit";
    "subagentStart";
    "subagentStop";
    "stop";
    "interrupt";
  ]

let hook_handler_types = [ "command"; "mcpTool"; "prompt"; "agent" ]
let hook_execution_modes = [ "sync"; "async" ]
let hook_execution_mode_default = "sync"
let hook_scopes = [ "thread"; "turn" ]

let hook_sources =
  [
    "system";
    "user";
    "project";
    "mdm";
    "sessionFlags";
    "plugin";
    "cloudRequirements";
    "cloudManagedConfig";
    "legacyManagedConfigFile";
    "legacyManagedConfigMdm";
    "unknown";
  ]

(* A missing source defaults to unknown. *)
let hook_source_default = "unknown"
let hook_trust_statuses = [ "managed"; "untrusted"; "trusted"; "modified" ]
let hook_run_statuses =
  [ "running"; "completed"; "failed"; "blocked"; "stopped" ]

let hook_output_entry_kinds =
  [ "warning"; "stop"; "feedback"; "context"; "error" ]

let hook_output_entry_fields = [ "kind"; "text" ]

let hook_run_summary_fields =
  [
    "id";
    "eventName";
    "handlerType";
    "executionMode";
    "scope";
    "sourcePath";
    "source";
    "displayOrder";
    "status";
    "statusMessage";
    "startedAt";
    "completedAt";
    "durationMs";
    "entries";
  ]

let hook_notification_fields = [ "threadId"; "turnId"; "run" ]

(* ---------- protocol v2 process.rs ---------- *)

let process_terminal_size_fields = [ "rows"; "cols" ]

let process_spawn_params_fields =
  [
    "command";
    "processHandle";
    "cwd";
    "tty";
    "streamStdin";
    "streamStdoutStderr";
    "outputBytesCap";
    "timeoutMs";
    "env";
    "size";
  ]

let process_spawn_response_fields = []
let process_write_stdin_params_fields =
  [ "processHandle"; "deltaBase64"; "closeStdin" ]

let process_write_stdin_response_fields = []
let process_kill_params_fields = [ "processHandle" ]
let process_kill_response_fields = []
let process_resize_pty_params_fields = [ "processHandle"; "size" ]
let process_resize_pty_response_fields = []

let process_output_streams = [ "stdout"; "stderr" ]

let process_output_delta_fields =
  [ "processHandle"; "stream"; "deltaBase64"; "capReached" ]

let process_exited_fields =
  [
    "processHandle";
    "exitCode";
    "outputDrainTimedOut";
    "stdout";
    "stdoutCapReached";
    "stderr";
    "stderrCapReached";
  ]

(* Spawn gates: empty argv rejects; duplicate active handles on
   one connection reject (reuse after exit is fine); size is only
   valid with tty; tty implies stdin/stdout streaming. *)
let process_spawn_admitted ~command_length ~handle_active ~tty ~has_size =
  command_length > 0 && not handle_active && ((not has_size) || tty)

let process_effective_streaming ~tty ~stream_stdin ~stream_stdout_stderr =
  (tty || stream_stdin, tty || stream_stdout_stderr)

(* Double-option caps/timeouts: omitted = server default, null =
   disabled, value = that cap.  False booleans are skipped on the
   wire. *)
let process_double_option = function
  | `Omitted -> `Server_default
  | `Null -> `Disabled
  | `Value value -> `Cap value

let process_bool_serialized value = value

(* Streamed bytes are not duplicated into the exited
   notification; PTY output multiplexes onto stdout. *)
let process_exited_buffer ~streamed captured =
  if streamed then "" else captured

let process_pty_stream = "stdout"
