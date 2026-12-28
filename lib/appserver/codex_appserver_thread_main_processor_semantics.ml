(* Completeness deepening round 8 (appserver line): behavioral 1:1
   transcription of generic-note Partial module
   app-server/src/request_processors/thread_processor.rs
   (openai/codex 52baeae, 7,333 lines).  Validation order, error
   wording, pagination/cursor rules, archive ordering, resume
   override mismatch/merge decisions, dynamic-tool validation and
   store/core error mapping; live core thread manager, thread store
   (sqlite/rollout), watch/listener tasks stay in COVERAGE.md.
   Overlap note (ococ reuse registry only): thread lifecycle shapes
   overlap codex_thread_store.ml/codex_processors.ml already in this
   dir; no ococ library code linked. *)

let transcribed_modules =
  [ ("app-server/src/request_processors/thread_processor.rs", 7333) ]

(* ---------- constants ---------- *)
let thread_list_default_limit = 25
let thread_list_max_limit = 100
let thread_list_max_filter_ids = 100
let max_stream_search_term_bytes = 64 * 1024
let thread_turns_default_limit = 25
let thread_turns_max_limit = 100
let thread_items_default_limit = 25
let thread_items_max_limit = 100
let thread_search_occurrences_default_limit = 50
let thread_search_occurrences_max_limit = 250

let paginated_full_history_deprecation_summary =
  "Full-history hydration is deprecated for paginated threads; use \
   `excludeTurns: true`, then page with `thread/turns/list` and \
   `thread/items/list`."

let paginated_thread_read_deprecation_summary =
  "Full-history hydration is deprecated for paginated threads; omit \
   `includeTurns` or set it to `false`, then page with \
   `thread/turns/list` and `thread/items/list`."

let clamp_page_size ~default ~max_ = function
  | None -> default
  | Some n -> max 1 (min max_ n)

let thread_list_page_size limit =
  clamp_page_size ~default:thread_list_default_limit
    ~max_:thread_list_max_limit limit

let thread_turns_page_size limit =
  clamp_page_size ~default:thread_turns_default_limit
    ~max_:thread_turns_max_limit limit

let thread_items_page_size limit =
  clamp_page_size ~default:thread_items_default_limit
    ~max_:thread_items_max_limit limit

let thread_timeline_page_size = thread_items_page_size

let thread_search_occurrences_page_size limit =
  clamp_page_size ~default:thread_search_occurrences_default_limit
    ~max_:thread_search_occurrences_max_limit limit

(* ---------- public dispatch table ---------- *)
(* (method, inner, response-then-notification ordering).  Methods
   returning None send their response through outgoing themselves
   (start/resume/fork/revert/archive/setName/sectionMove/unarchive);
   the rest return Some(payload). *)
let dispatch_table =
  [
    ("thread/start", "thread_start_inner", "outgoing");
    ("thread/unsubscribe", "thread_unsubscribe_response_inner", "payload");
    ("thread/resume", "thread_resume_inner", "outgoing-retry-loop");
    ("thread/fork", "thread_fork_inner", "outgoing");
    ("thread/sample", "generate_sample", "payload");
    ("thread/revert", "thread_revert_response", "response-then-thread/reverted");
    ("thread/archive", "thread_archive_response", "response-then-thread/archived*");
    ("thread/incrementElicitation", "thread_increment_elicitation_inner", "payload");
    ("thread/decrementElicitation", "thread_decrement_elicitation_inner", "payload");
    ("thread/name/set", "thread_set_name_response_inner", "response-then-thread/name/updated?");
    ("thread/metadata/update", "thread_metadata_update_response_inner", "payload");
    ("thread/section/move", "move_thread_to_section", "response-then-thread/section/changed");
    ("thread/memoryMode/set", "thread_memory_mode_set_response_inner", "payload");
    ("memory/reset", "memory_reset_response_inner", "payload");
    ("thread/unarchive", "thread_unarchive_response", "response-then-thread/unarchived*");
    ("thread/compact/start", "thread_compact_start_inner", "payload");
    ("thread/backgroundTerminals/clean", "thread_background_terminals_clean_inner", "payload");
    ("thread/backgroundTerminals/list", "thread_background_terminals_list_inner", "payload");
    ("thread/backgroundTerminals/terminate", "thread_background_terminals_terminate_inner", "payload");
    ("thread/list", "thread_list_response_inner", "payload");
    ("thread/search", "thread_search_response_inner", "payload");
    ("thread/search/occurrences", "thread_search_occurrences_response_inner", "payload");
    ("thread/loaded/list", "thread_loaded_list_response_inner", "payload");
    ("thread/read", "thread_read_response_inner", "payload-then-deprecation?");
    ("thread/turns/list", "thread_turns_list_response_inner", "payload");
    ("thread/metadata/list", "turn_cache.list", "payload");
    ("thread/items/list", "thread_items_list_response_inner", "payload");
    ("thread/items/read", "read_thread_items", "payload");
    ("thread/image/read", "read_stored_items", "payload");
    ("thread/timeline/list", "thread_store.list_timeline", "payload");
    ("thread/shellCommand", "thread_shell_command_inner", "payload");
    ("thread/approveGuardianDeniedAction", "thread_approve_guardian_denied_action_inner", "payload");
    ("getConversationSummary", "get_thread_summary_response_inner", "payload");
  ]

(* thread/read deprecation: only includeTurns + paginated history. *)
let thread_read_deprecation ~include_turns ~history_mode =
  include_turns && history_mode = "paginated"

(* ---------- staged pending metadata ---------- *)
(* Empty patch stages nothing (no reserved id).  Store errors:
   Unsupported -> method_not_found "{op} is unavailable without
   sqlite state"; InvalidRequest passes through; else internal
   "failed to stage {op} metadata: {err}".  Removal failure only
   warns. *)
let stage_pending_decision ~patch_empty = not patch_empty

let stage_pending_error ~operation = function
  | "unsupported" -> ("method_not_found", operation ^ " is unavailable without sqlite state")
  | "invalid_request" -> ("invalid_request", "")
  | _ -> ("internal_error", "failed to stage " ^ operation ^ " metadata: ")

(* ---------- runtime workspace roots ---------- *)
let validate_runtime_workspace_roots roots =
  let rec go = function
    | [] -> Ok ()
    | root :: rest ->
        if String.length root = 0 || root.[0] <> '/' then
          Error
            ("invalid runtimeWorkspaceRoots: path is not absolute: " ^ root)
        else go rest
  in
  go roots

(* ---------- resume override mismatches (running thread) ---------- *)
type resume_override_request = {
  model : string option;
  model_provider : string option;
  service_tier : string option option;
  cwd : string option;
  approval_policy : string option;
  approvals_reviewer : string option;
  sandbox : string option;
  permissions_present : bool;
  personality : string option;
  config_present : bool;
  base_instructions_present : bool;
  developer_instructions_present : bool;
}

type resume_active_snapshot = {
  active_model : string;
  active_model_provider : string;
  active_service_tier : string option;
  selected_service_tier : string option;
  active_cwd : string;
  active_approval_policy : string;
  active_approvals_reviewer : string;
  active_sandbox_label : string;
  active_permission_profile : string;
  active_personality : string option;
}

let sandbox_label_matches requested label =
  match requested with
  | "read-only" -> label = "read-only"
  | "workspace-write" -> label = "workspace-write"
  | "danger-full-access" ->
      label = "danger-full-access" || label = "external-sandbox"
  | _ -> false

(* Order is upstream order; runtime_workspace_roots mismatch is
   validated separately (native roots) between cwd and approval. *)
let collect_resume_override_mismatches req snap =
  let acc = ref [] in
  let push s = acc := s :: !acc in
  (match req.model with
   | Some m when m <> snap.active_model ->
       push (Printf.sprintf "model requested=%s active=%s" m snap.active_model)
   | _ -> ());
  (match req.model_provider with
   | Some p when p <> snap.active_model_provider ->
       push
         (Printf.sprintf "model_provider requested=%s active=%s" p
            snap.active_model_provider)
   | _ -> ());
  (match req.service_tier with
   | Some tier ->
       let requested = Option.value tier ~default:"default" in
       if Some requested <> snap.selected_service_tier then
         push
           (Printf.sprintf "service_tier requested=%s active=%s"
              (match tier with None -> "None" | Some t -> "Some(\"" ^ t ^ "\")")
              (match snap.active_service_tier with
               | None -> "None"
               | Some t -> "Some(\"" ^ t ^ "\")"))
   | None -> ());
  (match req.cwd with
   | Some c when c <> snap.active_cwd ->
       push (Printf.sprintf "cwd requested=%s active=%s" c snap.active_cwd)
   | _ -> ());
  (match req.approval_policy with
   | Some a when a <> snap.active_approval_policy ->
       push
         (Printf.sprintf "approval_policy requested=%s active=%s" a
            snap.active_approval_policy)
   | _ -> ());
  (match req.approvals_reviewer with
   | Some a when a <> snap.active_approvals_reviewer ->
       push
         (Printf.sprintf "approvals_reviewer requested=%s active=%s" a
            snap.active_approvals_reviewer)
   | _ -> ());
  (match req.sandbox with
   | Some s when not (sandbox_label_matches s snap.active_sandbox_label) ->
       push
         (Printf.sprintf "sandbox requested=%s active=%s" s
            snap.active_sandbox_label)
   | _ -> ());
  if req.permissions_present then
    push
      ("permissions override was provided and ignored while running; active="
      ^ snap.active_permission_profile);
  (match req.personality with
   | Some p when snap.active_personality <> Some p ->
       push "personality mismatch"
   | _ -> ());
  if req.config_present then
    push "config overrides were provided and ignored while running";
  if req.base_instructions_present then
    push "baseInstructions override was provided and ignored while running";
  if req.developer_instructions_present then
    push
      "developerInstructions override was provided and ignored while running";
  List.rev !acc

(* ---------- persisted resume merge ---------- *)
let has_model_resume_override ~typesafe_model ~typesafe_provider
    ~request_keys =
  typesafe_model || typesafe_provider
  || List.mem "model" request_keys
  || List.mem "model_provider" request_keys
  || List.mem "model_reasoning_effort" request_keys

let has_permission_override ~typesafe_sandbox ~typesafe_profile
    ~typesafe_default_permissions ~request_keys =
  typesafe_sandbox || typesafe_profile || typesafe_default_permissions
  || List.mem "sandbox_mode" request_keys
  || List.mem "default_permissions" request_keys

(* Provider is restored unless explicitly overridden, even when a
   model override exists; model+reasoning only without any model
   override.  Returns (restore_provider, restore_model_and_effort). *)
let merge_persisted_resume_decision ~typesafe_provider ~request_keys
    ~has_model_override =
  let restore_provider =
    (not typesafe_provider) && not (List.mem "model_provider" request_keys)
  in
  (restore_provider, not has_model_override)

(* Persisted permission profile: skipped entirely on any permission
   override; unnamed profile also skipped when sandbox_workspace_write
   (or a dotted subkey) is overridden. *)
let apply_persisted_permission_decision ~has_permission_override
    ~request_keys =
  if has_permission_override then (false, false)
  else
    let workspace_write_override =
      List.exists
        (fun k ->
          k = "sandbox_workspace_write"
          || (String.length k > 24
              && String.sub k 0 24 = "sandbox_workspace_write."))
        request_keys
    in
    (true, not workspace_write_override)

(* ---------- dynamic tool validation ---------- *)
let dynamic_tool_name_max_len = 128
let dynamic_tool_namespace_max_len = 64
let dynamic_tool_namespace_description_max_len = 1024
let dynamic_tool_identifier_pattern = "^[a-zA-Z0-9_-]+$"

let reserved_responses_namespaces =
  [
    "api_tool"; "browser"; "computer"; "container"; "file_search";
    "functions"; "image_gen"; "multi_tool_use"; "python";
    "python_user_visible"; "submodel_delegator"; "terminal"; "tool_search";
    "web";
  ]

let trim = String.trim

let escape_identifier_for_error value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if c >= ' ' && c <= '~' && c <> '\\' && c <> '\'' && c <> '"' then
        Buffer.add_char buf c
      else Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c)))
    value;
  Buffer.contents buf

let validate_dynamic_tool_identifier ~value ~label ~max_len =
  let ok_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  in
  if not (String.for_all ok_char value) then
    Error
      (Printf.sprintf "%s must match %s to match Responses API: %s" label
         dynamic_tool_identifier_pattern (escape_identifier_for_error value))
  else if String.length value > max_len then
    Error
      (Printf.sprintf
         "%s must be at most %d characters to match Responses API: %s" label
         max_len (escape_identifier_for_error value))
  else Ok ()

type dynamic_tool = {
  tool_name : string;
  defer_loading : bool;
  input_schema_ok : bool;
}

type dynamic_tool_spec =
  | Function_tool of dynamic_tool
  | Namespace_tool of {
      namespace_name : string;
      namespace_description : string;
      namespace_tools : dynamic_tool list;
    }

let validate_dynamic_tools specs =
  let seen_tools = Hashtbl.create 16 in
  let seen_namespaces = Hashtbl.create 8 in
  let validate_tool ~namespace tool =
    let name = trim tool.tool_name in
    if name = "" then Error "dynamic tool name must not be empty"
    else if name <> tool.tool_name then
      Error
        ("dynamic tool name has leading/trailing whitespace: "
        ^ escape_identifier_for_error tool.tool_name)
    else
      match
        validate_dynamic_tool_identifier ~value:name
          ~label:"dynamic tool name" ~max_len:dynamic_tool_name_max_len
      with
      | Error e -> Error e
      | Ok () ->
          if name = "mcp" || String.starts_with ~prefix:"mcp__" name then
            Error ("dynamic tool name is reserved: " ^ name)
          else
            let seen =
              match namespace with
              | None -> seen_tools
              | Some _ -> Hashtbl.create 8
            in
            (* namespace-local dup check handled by caller set below *)
            ignore seen;
            if tool.defer_loading && namespace = None then
              Error ("deferred dynamic tool must include a namespace: " ^ name)
            else if not tool.input_schema_ok then
              Error ("dynamic tool input schema is not supported for " ^ name)
            else Ok name
  in
  let rec go = function
    | [] -> Ok ()
    | Function_tool tool :: rest -> (
        match validate_tool ~namespace:None tool with
        | Error e -> Error e
        | Ok name ->
            if Hashtbl.mem seen_tools name then
              Error ("duplicate dynamic tool name: " ^ name)
            else (
              Hashtbl.add seen_tools name ();
              go rest))
    | Namespace_tool ns :: rest -> (
        let name = trim ns.namespace_name in
        if name = "" then Error "dynamic tool namespace must not be empty"
        else if name <> ns.namespace_name then
          Error
            ("dynamic tool namespace has leading/trailing whitespace: "
            ^ escape_identifier_for_error ns.namespace_name)
        else
          match
            validate_dynamic_tool_identifier ~value:name
              ~label:"dynamic tool namespace"
              ~max_len:dynamic_tool_namespace_max_len
          with
          | Error e -> Error e
          | Ok () ->
              if
                String.length ns.namespace_description
                > dynamic_tool_namespace_description_max_len
              then
                Error
                  (Printf.sprintf
                     "dynamic tool namespace description must be at most %d \
                      characters"
                     dynamic_tool_namespace_description_max_len)
              else if name = "mcp" || String.starts_with ~prefix:"mcp__" name
              then Error ("dynamic tool namespace is reserved: " ^ name)
              else if List.mem name reserved_responses_namespaces then
                Error
                  ("dynamic tool namespace collides with a reserved \
                    Responses API namespace: " ^ name)
              else if Hashtbl.mem seen_namespaces name then
                Error ("duplicate dynamic tool namespace: " ^ name)
              else if ns.namespace_tools = [] then
                Error
                  ("dynamic tool namespace must contain at least one tool: "
                  ^ name)
              else (
                Hashtbl.add seen_namespaces name ();
                let local = Hashtbl.create 8 in
                let rec go_tools = function
                  | [] -> go rest
                  | tool :: trest -> (
                      match validate_tool ~namespace:(Some name) tool with
                      | Error e -> Error e
                      | Ok tname ->
                          if Hashtbl.mem local tname then
                            Error
                              (Printf.sprintf
                                 "duplicate dynamic tool name in namespace %s: %s"
                                 name tname)
                          else (
                            Hashtbl.add local tname ();
                            go_tools trest))
                in
                go_tools ns.namespace_tools))
  in
  go specs

(* ---------- thread/start gates (order) ---------- *)
let thread_start_gate ~isolated_dynamic_tools ~has_base ~has_developer
    ~paginated_requested ~supports_paginated ~sandbox_present
    ~permissions_present ~project_id =
  if isolated_dynamic_tools && not (has_base && has_developer) then
    Error
      "isolated dynamic tools require explicit baseInstructions and \
       developerInstructions"
  else if paginated_requested && not supports_paginated then
    Error "paginated threads require thread/turns/list and thread/items/list support"
  else if sandbox_present && permissions_present then
    Error "`permissions` cannot be combined with `sandbox`"
  else if project_id = Some "" then Error "projectId must not be empty"
  else Ok ()

let thread_start_task_gate ~ephemeral ~daybreak_present
    ~disable_implicit_project_trust ~would_implicitly_trust =
  if ephemeral && daybreak_present then
    Error "daybreakEnabled is not supported for ephemeral threads"
  else if would_implicitly_trust && disable_implicit_project_trust then
    Error "thread start would implicitly trust the project"
  else Ok ()

(* Default history mode: paginated only for non-ephemeral threads
   when the store supports paginated history lists. *)
let default_history_mode ~ephemeral ~supports_paginated =
  if (not ephemeral) && supports_paginated then "paginated" else "legacy"

(* ---------- archive / unarchive ordering ---------- *)
(* Root first, then unarchived descendants; archive list reverses
   descendants (root stays first), prepare runs root then
   descendants in reverse subtree order.  Empty archive list is a
   no-op success with no notifications.  Descendant read errors only
   warn; root read error fails. *)
let archive_order root descendants_unarchived =
  match root :: descendants_unarchived with
  | [] -> []
  | r :: rest -> r :: List.rev rest

let archive_prepare_order subtree =
  match subtree with [] -> [] | root :: rest -> root :: List.rev rest

(* Unarchive: subtree lookup failure falls back to [root] alone. *)
let unarchive_subtree_fallback root = [ root ]

(* ---------- elicitation counter ---------- *)
let elicitation_response count = (count, count > 0)

(* ---------- set name / memory mode / memory reset ---------- *)
let normalize_thread_name name =
  let n = trim name in
  if n = "" then Error "thread name must not be empty" else Ok n

let memory_reset_gate ~has_state_db =
  if has_state_db then Ok ()
  else Error "sqlite state db unavailable for memory reset"

(* ---------- metadata update ---------- *)
(* Project existence is checked before the at-least-one-field gate;
   empty projectId clears (Some None) and skips existence check. *)
let metadata_update_gate ~project_id ~git_info_present ~daybreak_present =
  if (not git_info_present) && project_id = None && not daybreak_present then
    Error "thread metadata update must include at least one field"
  else Ok ()

let metadata_project_update = function
  | None -> None
  | Some "" -> Some None
  | Some id -> Some (Some id)

let normalize_git_field ~name = function
  | None -> Ok None
  | Some None -> Ok (Some None)
  | Some (Some value) ->
      let v = trim value in
      if v = "" then Error (name ^ " must not be empty")
      else Ok (Some (Some v))

let git_info_gate ~sha ~branch ~origin_url =
  if sha = None && branch = None && origin_url = None then
    Error "gitInfo must include at least one field"
  else Ok ()

(* ThreadProjectUpdated only when the project actually changed. *)
let project_updated_notification ~previous ~updated =
  match updated with
  | None -> false
  | Some p -> previous <> Some p

(* ---------- section move ---------- *)
let section_move_gate ~section_id ~before_thread_id_present =
  match section_id with
  | Some s when trim s = "" -> Error "sectionId must not be empty"
  | None when before_thread_id_present ->
      Error "beforeThreadId requires a non-null sectionId"
  | _ -> Ok ()

(* ---------- revert gates ---------- *)
let thread_revert_gate ~ephemeral ~history_mode =
  if ephemeral then Error "ephemeral threads do not support thread/revert"
  else if history_mode <> "paginated" then
    Error "thread/revert only supports paginated threads"
  else Ok ()

(* ---------- shell / guardian / compact / terminals ---------- *)
(* Command is trimmed first; timeoutMs must be non-negative
   (invalid_params), checked before loading the thread. *)
let shell_command_gate command =
  if trim command = "" then Error "command must not be empty" else Ok ()

let shell_timeout_gate = function
  | None -> Ok None
  | Some n when n < 0 ->
      Error
        (Printf.sprintf
           "thread/shellCommand timeoutMs must be non-negative, got %d" n)
  | Some n -> Ok (Some n)

let background_terminal_terminate_error process_id =
  "invalid background terminal process id: " ^ process_id

(* paginate_background_terminals: cursor is an i32 process id; page
   starts at first id > cursor; limit defaults to all, min 1;
   next_cursor is last returned id iff more remain. *)
let paginate_background_terminals ids ~cursor ~limit =
  let parse s = int_of_string_opt s in
  match cursor with
  | Some c when parse c = None -> Error ("invalid cursor: " ^ c)
  | _ ->
      let start =
        match cursor with
        | None -> 0
        | Some c ->
            let cv = Option.get (parse c) in
            let rec find i = function
              | [] -> List.length ids
              | id :: rest ->
                  (match parse id with
                   | Some v when v > cv -> i
                   | _ -> find (i + 1) rest)
            in
            find 0 ids
      in
      let effective = max 1 (Option.value limit ~default:(List.length ids)) in
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      let rec drop n = function
        | [] -> []
        | _ :: xs as l -> if n <= 0 then l else drop (n - 1) xs
      in
      let page = take effective (drop start ids) in
      let next =
        if start + List.length page < List.length ids then
          match List.rev page with last :: _ -> Some last | [] -> None
        else None
      in
      Ok (page, next)

(* ---------- thread/list validation ---------- *)
let parse_thread_list_ids_gate ~kind count =
  if count > thread_list_max_filter_ids then
    Error
      (Printf.sprintf "%sThreadIds accepts at most %d entries" kind
         thread_list_max_filter_ids)
  else Ok ()

let thread_list_gate ~originators_nonempty ~project_present
    ~supports_projects ~project_id ~include_attached ~search_term =
  if originators_nonempty then
    Error "originator filtering is not supported by the local app-server"
  else if project_present && not supports_projects then
    Error "projects is not supported yet"
  else if project_id = Some (Some "") then
    Error "projectId must not be empty"
  else if
    include_attached
    && (match search_term with
        | None -> true
        | Some t -> trim t = "")
  then Error "includeAttachedThreads requires a non-empty searchTerm"
  else Ok ()

type relation_filter =
  | Relation_none
  | Direct_children
  | Descendants
  | Attached_threads
  | Include_attached

let relation_filter_decision ~parent ~ancestor ~attached
    ~attached_supported ~include_attached =
  match (parent, ancestor, attached) with
  | true, true, false ->
      Error "parentThreadId and ancestorThreadId are mutually exclusive"
  | true, false, false -> Ok Direct_children
  | false, true, false -> Ok Descendants
  | false, false, true ->
      if attached_supported then Ok Attached_threads
      else Error "attached threads is not supported yet"
  | _, _, true ->
      Error
        "attachedToThreadId cannot be combined with parentThreadId or \
         ancestorThreadId"
  | false, false, false ->
      Ok (if include_attached then Include_attached else Relation_none)

let default_sort_direction sort_key =
  match sort_key with "sectionPosition" -> "asc" | _ -> "desc"

let default_sort_key = function None -> "createdAt" | Some k -> k

(* Backwards cursor: section position +-1 as "{position}|{threadId}";
   timestamps offset by 1ms toward the page (asc +1, desc -1) so the
   opposite-direction query includes the anchor. *)
let backwards_cursor_section ~position ~direction ~thread_id =
  match position with
  | None -> None
  | Some p ->
      let p' = if direction = "asc" then p + 1 else p - 1 in
      if direction = "desc" && p = 0 then None
      else Some (Printf.sprintf "%d|%s" p' thread_id)

let backwards_cursor_timestamp_ms ~timestamp_ms ~direction =
  if direction = "asc" then timestamp_ms + 1 else timestamp_ms - 1

(* Repeated list cursor is an internal error, never a silent loop. *)
let list_cursor_repeated_error = "thread listing returned a repeated cursor"

(* ---------- thread/search ---------- *)
let thread_search_term ~streaming term =
  let t = trim term in
  if t = "" then Error "thread/search requires a non-empty searchTerm"
  else if streaming && String.length t > max_stream_search_term_bytes then
    Error
      (Printf.sprintf
         "thread/search/stream searchTerm exceeds %d UTF-8 bytes"
         max_stream_search_term_bytes)
  else Ok t

let thread_search_cancelled_error = "thread search cancelled"

(* ---------- loaded list ---------- *)
(* Sorted ids, cursor is a decimal offset; invalid cursor wording,
   limit defaults to total, min 1. *)
let loaded_list_page ids ~cursor ~limit =
  let sorted = List.sort String.compare ids in
  match cursor with
  | Some c when int_of_string_opt c = None -> Error ("invalid cursor: " ^ c)
  | _ ->
      let start =
        match cursor with None -> 0 | Some c -> Option.get (int_of_string_opt c)
      in
      let effective = max 1 (Option.value limit ~default:(List.length sorted)) in
      let rec drop n = function
        | [] -> []
        | _ :: xs as l -> if n <= 0 then l else drop (n - 1) xs
      in
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      Ok (take effective (drop start sorted))

(* ---------- items read / image ---------- *)
let thread_items_read_gate count =
  if count < 1 || count > 100 then Error "itemIds must contain 1 to 100 IDs"
  else Ok ()

let image_unavailable_error = "image is unavailable"

(* Deferred images only when sqlite is known non-NFS. *)
let can_defer_images ~is_nfs = is_nfs = Some false

let defer_images_effective ~requested ~is_nfs =
  requested && can_defer_images ~is_nfs

(* ---------- turns pagination ---------- *)
type turns_page = {
  page_turn_ids : string list;
  next_cursor : string option;
  backwards_cursor : string option;
}

let serialize_turns_cursor turn_id include_anchor =
  Printf.sprintf "{\"turnId\":%S,\"includeAnchor\":%b}" turn_id include_anchor

(* paginate_thread_turns over turn ids in stored (asc) order. *)
let paginate_thread_turns turn_ids ~anchor ~limit ~direction =
  if turn_ids = [] then
    Ok { page_turn_ids = []; next_cursor = None; backwards_cursor = None }
  else
    let page_size = thread_turns_page_size limit in
    let indexed = List.mapi (fun i id -> (i, id)) turn_ids in
    let anchor_index =
      match anchor with
      | None -> None
      | Some (anchor_id, _) ->
          List.find_map
            (fun (i, id) -> if id = anchor_id then Some i else None)
            indexed
    in
    if anchor <> None && anchor_index = None then
      Error "invalid cursor: anchor turn is no longer present"
    else
      let keyed =
        match direction with
        | "desc" ->
            let rev = List.rev indexed in
            (match (anchor, anchor_index) with
             | Some (_, include_anchor), Some ai ->
                 List.filter
                   (fun (i, _) -> if include_anchor then i <= ai else i < ai)
                   rev
             | _ -> rev)
        | _ -> (
            match (anchor, anchor_index) with
            | Some (_, include_anchor), Some ai ->
                List.filter
                  (fun (i, _) -> if include_anchor then i >= ai else i > ai)
                  indexed
            | _ -> indexed)
      in
      let more = List.length keyed > page_size in
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      let page = take page_size keyed in
      let backwards =
        match page with
        | (_, first) :: _ -> Some (serialize_turns_cursor first true)
        | [] -> None
      in
      let next =
        if more then
          match List.rev page with
          | (_, last) :: _ -> Some (serialize_turns_cursor last false)
          | [] -> None
        else None
      in
      Ok
        {
          page_turn_ids = List.map snd page;
          next_cursor = next;
          backwards_cursor = backwards;
        }

let parse_turns_cursor_error cursor = "invalid cursor: " ^ cursor

(* Resume initial page defaults: desc + summary items view. *)
let resume_initial_page_defaults = ("desc", "summary")

(* apply_thread_turns_items_view: Full never projects; otherwise
   project only turns whose view differs, then stamp the view. *)
let items_view_projection_decision ~requested ~current =
  requested <> "full" && current <> requested

(* normalize_thread_turns_status: active status leaves turns alone;
   otherwise inProgress turns become interrupted. *)
let normalize_turn_status ~thread_active ~turn_status =
  if thread_active then turn_status
  else if turn_status = "inProgress" then "interrupted"
  else turn_status

(* ---------- defer item output ---------- *)
let defer_command_output ~enabled ~status ~exit_code ~output =
  enabled && status = "completed" && exit_code = Some 0
  && (match output with Some o -> o <> "" | None -> false)

let defer_mcp_result ~enabled ~server ~status ~has_result ~has_error
    ~app_resource_uri ~mcp_app_resource_uri ~mcp_app_ui ~structured ~meta
    ~content_texts =
  enabled && server <> "codex_app" && status = "completed" && has_result
  && not has_error
  && app_resource_uri = None
  && mcp_app_resource_uri = None && mcp_app_ui = None
  && (not structured) && not meta
  && List.for_all (fun t -> t <> None) content_texts
  && List.exists (fun t -> t <> Some "") content_texts

(* Output deferral only for completed items. *)
let output_deferred_decision ~completed_at_ms ~deferral_applies =
  completed_at_ms <> None && deferral_applies

(* ---------- error mapping ---------- *)
let unsupported_thread_store_operation operation =
  ("method_not_found", operation ^ " is not supported yet")

(* ThreadStoreError -> JSONRPC, per call site family. *)
let store_error_mapping ~family ~operation = function
  | "invalid_request" -> ("invalid_request", "")
  | "unsupported" -> unsupported_thread_store_operation operation
  | "thread_not_found" when family = "list" || family = "resume_read"
                           || family = "paginated_list" ->
      ("invalid_request", "no rollout found for thread id ")
  | "conflict" when family = "mutation" -> ("invalid_request", "")
  | _ ->
      let verb =
        match family with
        | "list" -> "failed to list threads: "
        | "resume_read" -> "failed to read thread: "
        | "paginated_list" -> "failed to list thread history: "
        | "mutation" -> "failed to " ^ operation ^ " session: "
        | _ -> "failed to " ^ operation ^ ": "
      in
      ("internal_error", verb)

let core_thread_write_error ~operation = function
  | "thread_not_found" -> ("invalid_request", "thread not found: ")
  | "invalid_request" -> ("invalid_request", "")
  | "unsupported_operation" -> ("method_not_found", "")
  | _ -> ("internal_error", "failed to " ^ operation ^ ": ")

(* Not-materialized wording differs by surface. *)
let not_materialized_error ~surface thread_id =
  match surface with
  | "turns_list" ->
      Printf.sprintf
        "thread %s is not materialized yet; thread/turns/list is \
         unavailable before first user message"
        thread_id
  | _ ->
      Printf.sprintf
        "thread %s is not materialized yet; includeTurns is unavailable \
         before first user message"
        thread_id

let conversation_summary_not_found conversation_id =
  "no rollout found for conversation id " ^ conversation_id

(* ---------- stored -> api thread defaults ---------- *)
let stored_thread_defaults =
  [
    ("ephemeral", "false"); ("status", "notLoaded"); ("turns", "[]");
    ("environments", "null"); ("extra", "null");
    ("canAcceptDirectInput", "null");
    ("daybreakProgramPropagationEnrolled", "null");
    ("sessionId", "threadId");
  ]

let model_provider_fallback ~stored ~fallback =
  if stored = "" then fallback else stored

(* display_thread_title: legacy preview-equal titles are not
   promoted; paginated titles always show when non-empty. *)
let display_thread_title ~mode ~preview ~stored =
  match stored with
  | None -> None
  | Some title ->
      let t = trim title in
      if t = "" then None
      else if mode = "paginated" || t <> trim preview then Some t
      else None

let set_thread_name_from_title_decision ~preview ~title =
  trim title <> "" && trim preview <> trim title

(* preview_from_rollout_items: first user message preview, else
   first delivered-prompt function-call output, else "". *)
let preview_source_order = [ "userMessage"; "deliveredPromptOutput"; "empty" ]

(* Loaded snapshot thread: preview empty, name/git/section/project
   null, originator only when non-empty, canAcceptDirectInput set. *)
let loaded_snapshot_defaults =
  [
    ("preview", ""); ("name", "null"); ("gitInfo", "null");
    ("section", "null"); ("projectId", "null"); ("turns", "[]");
    ("status", "notLoaded"); ("forkedFromId", "null");
  ]

let originator_of_snapshot originator =
  if originator = "" then None else Some originator

(* ---------- resume/fork/sample gates ---------- *)
let thread_sample_gate ~loaded = 
  if loaded then Ok () else Error "thread/sample requires a loaded source"

let resume_history_gate ~empty =
  if empty then Error "history must not be empty" else Ok ()

let fork_prediction_gate ~loaded_parent =
  if loaded_parent then Ok ()
  else Error "`experimentalPredictionMode` requires a loaded parent"

let thread_unload_delay_gate = function
  | None -> Ok ()
  | Some n when n < 0 ->
      Error "`thread_unload_delay_secs` must be a non-negative integer"
  | Some _ -> Ok ()

(* Running-thread resume outcomes. *)
let running_resume_outcomes = [ "handled"; "notRunning"; "needsExclusive" ]

(* Resume retry: upgrading forces exclusive and holds the permit. *)
let resume_retry_upgrade ~force_exclusive:_ = true
