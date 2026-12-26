(* Hook discovery + trust state core (sandbox line, unit-test
   round 18).

   Registered residual advanced: hook engine wiring.  The engine
   host (async runner, dispatcher, plugin fingerprinting) lives
   outside this library, so this module is the synchronous
   discovery/trust landing point inside the sandbox partition,
   transcribed from upstream hooks/src/engine/discovery.rs and
   hooks/src/config_rules.rs:

   - hook state is read only from user and session-flag layers
     (project/managed/plugin layers discover hooks but never
     write user hook state), merged field-by-field low to high,
     malformed entries and blank keys skipped;
   - trust status: builtin is Trusted, managed is Managed,
     otherwise exact trusted-hash equality is Trusted, a
     different recorded hash is Modified, none is Untrusted;
   - a handler is admitted for execution only when enabled and
     (trust bypassed, or a plugin trust record exists with no
     content hash yet, or status is Managed/Trusted); disabled
     handlers are listed but never admitted, bypass included;
   - normalization: empty commands, empty MCP server/tool,
     SessionEnd MCP, prompt/agent handlers, and onFailure:block
     where blocking cannot be enforced are skipped with a
     visible warning (recorded as a load failure for required
     sources); SessionEnd/Interrupt timeouts default 1s and
     clamp to 3s, others default 600s with floor 1s; async
     SessionEnd runs synchronously with a warning;
     additionalContextLimit is ignored with a warning on events
     that cannot emit it and clamped to 10000 for MCP hooks;
   - the declaration trust hash is sha256 over the sorted-key
     JSON of the normalized identity (event key label plus the
     matcher group holding only the normalized handler), so
     equivalent TOML/JSON hooks converge and any normalized
     field change (failure policy, workspace-roots opt-in,
     effective context limit) changes the hash; an explicit
     default context limit hashes like an absent one.

   Fail-closed notes: an untrusted or modified hook is listed
   with its status but not admitted; a plugin fingerprint or
   trust-migration error skips the hook with a warning unless
   builtin or trust is bypassed (upstream order).  Matcher
   regex validation here is a conservative structural check
   (balance, escapes, repetition atoms); full regex compilation
   stays with the engine host, and a pattern this check cannot
   validate is rejected with the upstream invalid-matcher
   warning rather than admitted.

   ococ overlap registered only: ococ has no hook engine.
   platform_verified = false: the windows command-override arm
   is modelled by parameter, not executed on Windows. *)

let platform_verified = false

type event =
  | Pre_tool_use
  | Permission_request
  | Post_tool_use
  | Pre_compact
  | Post_compact
  | Pre_model_request
  | Post_model_request
  | Session_start
  | Session_end
  | User_prompt_submit
  | Subagent_start
  | Subagent_stop
  | Stop
  | Interrupt

let event_label = function
  | Pre_tool_use -> "PreToolUse"
  | Permission_request -> "PermissionRequest"
  | Post_tool_use -> "PostToolUse"
  | Pre_compact -> "PreCompact"
  | Post_compact -> "PostCompact"
  | Pre_model_request -> "PreModelRequest"
  | Post_model_request -> "PostModelRequest"
  | Session_start -> "SessionStart"
  | Session_end -> "SessionEnd"
  | User_prompt_submit -> "UserPromptSubmit"
  | Subagent_start -> "SubagentStart"
  | Subagent_stop -> "SubagentStop"
  | Stop -> "Stop"
  | Interrupt -> "Interrupt"

let event_key_label = function
  | Pre_tool_use -> "pre_tool_use"
  | Permission_request -> "permission_request"
  | Post_tool_use -> "post_tool_use"
  | Pre_compact -> "pre_compact"
  | Post_compact -> "post_compact"
  | Pre_model_request -> "pre_model_request"
  | Post_model_request -> "post_model_request"
  | Session_start -> "session_start"
  | Session_end -> "session_end"
  | User_prompt_submit -> "user_prompt_submit"
  | Subagent_start -> "subagent_start"
  | Subagent_stop -> "subagent_stop"
  | Stop -> "stop"
  | Interrupt -> "interrupt"

let hook_key ~key_source event ~group_index ~handler_index =
  Printf.sprintf "%s:%s:%d:%d" key_source (event_key_label event)
    group_index handler_index

(* events/common.rs matcher_pattern_for_event *)
let matcher_pattern_for_event event matcher =
  match event with
  | Pre_tool_use | Permission_request | Post_tool_use | Session_start
  | Session_end | Subagent_start | Subagent_stop | Pre_compact
  | Post_compact ->
      matcher
  | Pre_model_request | Post_model_request | User_prompt_submit | Stop
  | Interrupt ->
      None

type hook_state = {
  enabled : bool option;
  trusted_hash : string option;
  trusted_content_hash : string option;
}

let empty_state =
  { enabled = None; trusted_hash = None; trusted_content_hash = None }

type layer_source =
  | Packaged_defaults
  | System_layer
  | User_layer
  | Project_layer
  | Mdm_layer
  | Enterprise_managed_layer
  | Session_flags_layer
  | Legacy_managed_file_layer
  | Legacy_managed_mdm_layer

type hook_source =
  | Source_unknown
  | Source_system
  | Source_user
  | Source_project
  | Source_mdm
  | Source_cloud_managed_config
  | Source_session_flags
  | Source_legacy_managed_config_file
  | Source_legacy_managed_config_mdm
  | Source_plugin
  | Source_cloud_requirements

let hook_metadata_for_config_layer_source = function
  | Packaged_defaults -> (Source_unknown, false)
  | System_layer -> (Source_system, true)
  | User_layer -> (Source_user, false)
  | Project_layer -> (Source_project, false)
  | Mdm_layer -> (Source_mdm, true)
  | Enterprise_managed_layer -> (Source_cloud_managed_config, true)
  | Session_flags_layer -> (Source_session_flags, false)
  | Legacy_managed_file_layer ->
      (Source_legacy_managed_config_file, true)
  | Legacy_managed_mdm_layer -> (Source_legacy_managed_config_mdm, true)

type requirement_source =
  | Req_mdm of string * string (* domain, key *)
  | Req_system_file of string
  | Req_legacy_file of string
  | Req_composite of requirement_source list
  | Req_enterprise of string * string (* id, name *)
  | Req_legacy_mdm
  | Req_unknown

let rec hook_source_for_requirement_source = function
  | Some (Req_mdm _) -> Source_mdm
  | Some (Req_system_file _) -> Source_system
  | Some (Req_legacy_file _) -> Source_legacy_managed_config_file
  | Some Req_legacy_mdm -> Source_legacy_managed_config_mdm
  | Some (Req_composite sources) ->
      hook_source_for_requirement_source
        (match sources with [] -> None | first :: _ -> Some first)
  | Some (Req_enterprise _) -> Source_cloud_requirements
  | Some Req_unknown | None -> Source_unknown

let escape_xml_text value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun ch ->
      match ch with
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | '"' -> Buffer.add_string buf "&quot;"
      | '\'' -> Buffer.add_string buf "&apos;"
      | _ -> Buffer.add_char buf ch)
    value;
  Buffer.contents buf

(* Synthetic layer paths resolve against "/" off Windows. *)
let synthetic_layer_path path = "/" ^ path

let fallback_managed_hooks_source_path = function
  | Some (Req_system_file file) | Some (Req_legacy_file file) -> file
  | Some (Req_mdm (domain, key)) ->
      synthetic_layer_path
        (Printf.sprintf "<mdm:%s:%s>/requirements.toml" domain key)
  | Some (Req_composite _) ->
      synthetic_layer_path "<requirements-composition>/requirements.toml"
  | Some (Req_enterprise (id, name)) ->
      synthetic_layer_path
        (Printf.sprintf "<enterprise-managed:%s:%s>/requirements.toml"
           (escape_xml_text name) (escape_xml_text id))
  | Some Req_legacy_mdm ->
      synthetic_layer_path
        "<legacy-managed-config.toml-mdm>/managed_config.toml"
  | Some Req_unknown | None ->
      synthetic_layer_path "<managed-requirements>/requirements.toml"

let trim s =
  let n = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let lo = ref 0 in
  while !lo < n && is_space s.[!lo] do
    incr lo
  done;
  let hi = ref (n - 1) in
  while !hi >= !lo && is_space s.[!hi] do
    decr hi
  done;
  if !hi < !lo then "" else String.sub s !lo (!hi - !lo + 1)

(* config_rules.rs hook_states_from_stack.  Each layer carries its
   raw state entries; a malformed entry is [None] and is skipped,
   as are layers that may not write user hook state.  A layer
   whose hooks table is malformed still contributes its state:
   only hooks.state is read. *)
let hook_states_from_stack layers =
  let states = ref [] in
  let merge key state =
    let current =
      match List.assoc_opt key !states with
      | Some existing -> existing
      | None -> empty_state
    in
    let merged =
      { enabled =
          (match state.enabled with
           | Some _ as v -> v
           | None -> current.enabled);
        trusted_hash =
          (match state.trusted_hash with
           | Some _ as v -> v
           | None -> current.trusted_hash);
        trusted_content_hash =
          (match state.trusted_content_hash with
           | Some _ as v -> v
           | None -> current.trusted_content_hash) }
    in
    states :=
      (key, merged) :: List.remove_assoc key !states
  in
  List.iter
    (fun (source, entries) ->
      match source with
      | User_layer | Session_flags_layer ->
          List.iter
            (fun (key, state) ->
              match state with
              | None -> ()
              | Some state ->
                  let key = trim key in
                  if key <> "" then merge key state)
            entries
      | _ -> ())
    layers;
  List.rev !states

type trust_status = Trusted | Managed | Modified | Untrusted

let hook_trust_status ~is_managed ~is_builtin ~current_hash ~trusted_hash =
  if is_builtin then Trusted
  else if is_managed then Managed
  else
    match trusted_hash with
    | Some hash when hash = current_hash -> Trusted
    | Some _ -> Modified
    | None -> Untrusted

let hook_enabled ~is_managed ~is_builtin state =
  is_builtin || is_managed
  || (match state with
      | Some { enabled = Some false; _ } -> false
      | _ -> true)

let hook_trusted_hash ~is_managed state =
  if is_managed then None
  else match state with Some s -> s.trusted_hash | None -> None

let ensure_required_hooks_loaded errors =
  match errors with
  | [] -> Ok ()
  | _ ->
      Error
        ("failed to load required managed hooks: "
        ^ String.concat "; " errors)

type discovery_mode = Runtime | Managed_only | Listing

(* ManagedOnly discovery drops plugin load warnings. *)
let initial_warnings mode plugin_warnings =
  match mode with Managed_only -> [] | Runtime | Listing -> plugin_warnings

let policy_allows ~allow_managed_hooks_only ~is_managed =
  (not allow_managed_hooks_only) || is_managed

let session_end_default_timeout_sec = 1
let session_end_max_timeout_sec = 3
let default_hook_output_token_limit = 2500
let max_mcp_hook_context_tokens = 10000

let normalize_command_hook event timeout_sec ~path =
  match event with
  | Session_end | Interrupt ->
      let warnings =
        match timeout_sec with
        | Some t when t > session_end_max_timeout_sec ->
            [ Printf.sprintf "clamping %s hook timeout to %ds in %s"
                (event_label event) session_end_max_timeout_sec path ]
        | _ -> []
      in
      let t =
        match timeout_sec with
        | Some t -> t
        | None -> session_end_default_timeout_sec
      in
      (max 1 (min session_end_max_timeout_sec t), warnings)
  | _ ->
      let t = match timeout_sec with Some t -> t | None -> 600 in
      (max 1 t, [])

type handler_type = Command_type | Mcp_tool_type | Prompt_type | Agent_type

let normalize_additional_context_limit event handler_type limit ~path =
  match limit with
  | None -> (None, [])
  | Some limit -> (
      match event with
      | Pre_tool_use | Post_tool_use | Session_start | User_prompt_submit
      | Subagent_start ->
          if
            handler_type = Mcp_tool_type
            && not (limit >= 1 && limit <= max_mcp_hook_context_tokens)
          then
            ( Some max_mcp_hook_context_tokens,
              [ Printf.sprintf
                  "clamping additionalContextLimit from %d to %d for MCP \
                   hook in %s"
                  limit max_mcp_hook_context_tokens path ] )
          else (Some limit, [])
      | _ ->
          ( None,
            [ Printf.sprintf
                "ignoring additionalContextLimit for %s hook in %s: this \
                 event cannot emit additionalContext"
                (event_label event) path ] ))

(* AdditionalContextLimit::from_config *)
let additional_context_token_limit = function
  | Some limit -> limit
  | None -> default_hook_output_token_limit

type failure_policy = Continue | Block

type handler_config =
  | Command_handler of {
      command : string;
      command_windows : string option;
      timeout_sec : int option;
      async_ : bool;
      status_message : string option;
      on_failure : failure_policy option;
      include_workspace_roots : bool;
      additional_context_limit : int option;
    }
  | Mcp_tool_handler of {
      server : string;
      tool : string;
      input : (string * string) list;
      timeout_sec : int option;
      status_message : string option;
      on_failure : failure_policy option;
      include_workspace_roots : bool;
      additional_context_limit : int option;
    }
  | Prompt_handler
  | Agent_handler

let handler_type_of = function
  | Command_handler _ -> Command_type
  | Mcp_tool_handler _ -> Mcp_tool_type
  | Prompt_handler -> Prompt_type
  | Agent_handler -> Agent_type

let on_failure_of = function
  | Command_handler h -> h.on_failure
  | Mcp_tool_handler h -> h.on_failure
  | Prompt_handler | Agent_handler -> None

let include_workspace_roots_of = function
  | Command_handler h -> h.include_workspace_roots
  | Mcp_tool_handler h -> h.include_workspace_roots
  | Prompt_handler | Agent_handler -> false

(* Sorted-key JSON identity, mirroring version_for_toml over the
   normalized hook identity: optional fields that serde skips
   (onFailure, includeWorkspaceRoots=false, additionalContextLimit
   after the default filter) are absent, not null. *)
let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun ch ->
      match ch with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | ch when Char.code ch < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code ch))
      | ch -> Buffer.add_char buf ch)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, json_escape value) ]

let normalized_handler_json = function
  | Command_handler h ->
      let fields =
        [ ("async", if h.async_ then "true" else "false");
          ("command", json_escape h.command);
          ("commandWindows",
           match h.command_windows with
           | None -> "null"
           | Some c -> json_escape c);
          ("statusMessage",
           match h.status_message with
           | None -> "null"
           | Some m -> json_escape m);
          ("timeout",
           match h.timeout_sec with
           | None -> "null"
           | Some t -> string_of_int t);
          ("type", json_escape "command") ]
        @ (match h.additional_context_limit with
           | None -> []
           | Some limit ->
               [ ("additionalContextLimit", string_of_int limit) ])
        @ (if h.include_workspace_roots then
             [ ("includeWorkspaceRoots", "true") ]
           else [])
        @ (match h.on_failure with
           | None -> []
           | Some Continue -> [ ("onFailure", json_escape "continue") ]
           | Some Block -> [ ("onFailure", json_escape "block") ])
      in
      let fields =
        List.sort (fun (a, _) (b, _) -> String.compare a b) fields
      in
      "{"
      ^ String.concat ","
          (List.map (fun (k, v) -> json_escape k ^ ":" ^ v) fields)
      ^ "}"
  | Mcp_tool_handler h ->
      let input =
        let entries =
          List.sort (fun (a, _) (b, _) -> String.compare a b) h.input
        in
        "{"
        ^ String.concat ","
            (List.map
               (fun (k, v) -> json_escape k ^ ":" ^ json_escape v)
               entries)
        ^ "}"
      in
      let fields =
        [ ("input", input);
          ("server", json_escape h.server);
          ("statusMessage",
           match h.status_message with
           | None -> "null"
           | Some m -> json_escape m);
          ("timeout",
           match h.timeout_sec with
           | None -> "null"
           | Some t -> string_of_int t);
          ("tool", json_escape h.tool);
          ("type", json_escape "mcp_tool") ]
        @ (match h.additional_context_limit with
           | None -> []
           | Some limit ->
               [ ("additionalContextLimit", string_of_int limit) ])
        @ (if h.include_workspace_roots then
             [ ("includeWorkspaceRoots", "true") ]
           else [])
        @ (match h.on_failure with
           | None -> []
           | Some Continue -> [ ("onFailure", json_escape "continue") ]
           | Some Block -> [ ("onFailure", json_escape "block") ])
      in
      let fields =
        List.sort (fun (a, _) (b, _) -> String.compare a b) fields
      in
      "{"
      ^ String.concat ","
          (List.map (fun (k, v) -> json_escape k ^ ":" ^ v) fields)
      ^ "}"
  | Prompt_handler -> "{\"type\":\"prompt\"}"
  | Agent_handler -> "{\"type\":\"agent\"}"

let normalized_identity_json event matcher normalized_handler =
  let fields =
    [ ("event_name", json_escape (event_key_label event));
      ("hooks", "[" ^ normalized_handler_json normalized_handler ^ "]");
      ("matcher",
       match matcher with None -> "null" | Some m -> json_escape m) ]
  in
  let fields = List.sort (fun (a, _) (b, _) -> String.compare a b) fields in
  "{"
  ^ String.concat ","
      (List.map (fun (k, v) -> json_escape k ^ ":" ^ v) fields)
  ^ "}"

let declaration_hash event matcher normalized_handler =
  "sha256:"
  ^ Codex_linux_helper_mounts.sha256_hex
      (normalized_identity_json event matcher normalized_handler)

let current_hash ~declaration_hash ~plugin_content_hash =
  match plugin_content_hash with
  | None -> declaration_hash
  | Some hash -> declaration_hash ^ "/" ^ hash

(* Conservative structural matcher validation (see header). *)
let matcher_valid pattern =
  if pattern = "" || pattern = "*" then true
  else if
    String.for_all
      (fun ch ->
        (ch >= 'a' && ch <= 'z')
        || (ch >= 'A' && ch <= 'Z')
        || (ch >= '0' && ch <= '9')
        || ch = '_' || ch = '|')
      pattern
  then true
  else
    let n = String.length pattern in
    let rec scan i depth in_class prev_atom =
      if i >= n then depth = 0 && not in_class
      else
        match pattern.[i] with
        | '\\' -> i + 1 < n && scan (i + 2) depth in_class true
        | '[' when not in_class ->
            (* empty class [] or [^] is invalid upstream *)
            let j = if i + 1 < n && pattern.[i + 1] = '^' then i + 2 else i + 1 in
            j < n && pattern.[j] <> ']' && scan (i + 1) depth true true
        | ']' when in_class -> scan (i + 1) depth false true
        | '(' when not in_class -> scan (i + 1) (depth + 1) in_class false
        | ')' when not in_class ->
            depth > 0 && scan (i + 1) (depth - 1) in_class true
        | ('*' | '+' | '?') when not in_class ->
            prev_atom && scan (i + 1) depth in_class true
        | '|' when not in_class -> scan (i + 1) depth in_class false
        | _ -> scan (i + 1) depth in_class true
    in
    scan 0 0 false false

type source_context = {
  path : string;
  key_source : string;
  source : hook_source;
  is_managed : bool;
  required : bool;
  bypass_hook_trust : bool;
  hook_states : (string * hook_state) list;
  env : (string * string) list;
  plugin_id : string option;
  plugin_content_hash : (string, string) result option;
  plugin_root : string option;
  is_windows : bool;
  builtin : bool;
}

type discovered_handler = {
  event : event;
  matcher : string option;
  timeout_sec : int;
  status_message : string option;
  on_failure : failure_policy;
  include_workspace_roots : bool;
  additional_context_limit : int option;
  kind : handler_config;
  display_order : int;
}

type hook_entry = {
  key : string;
  event : event;
  entry_handler : handler_config;
  matcher : string option;
  timeout_sec : int;
  status_message : string option;
  additional_context_limit : int option;
  source_path : string;
  source : hook_source;
  plugin_id : string option;
  display_order : int;
  enabled : bool;
  is_managed : bool;
  current_hash : string;
  trust_status : trust_status;
}

type discovery = {
  handlers : discovered_handler list;
  entries : hook_entry list;
  warnings : string list;
  required_load_errors : string list;
}

let substitute_env env command =
  List.fold_left
    (fun command (key, value) ->
      let needle = "${" ^ key ^ "}" in
      let nlen = String.length needle in
      let clen = String.length command in
      let buf = Buffer.create clen in
      let rec go i =
        if i >= clen then ()
        else if i + nlen <= clen && String.sub command i nlen = needle then begin
          Buffer.add_string buf value;
          go (i + nlen)
        end
        else begin
          Buffer.add_char buf command.[i];
          go (i + 1)
        end
      in
      go 0;
      Buffer.contents buf)
    command env

(* append_matcher_groups, synchronous core.  [groups] is a list of
   (matcher, handlers); display order starts at [display_order]. *)
let discover_matcher_groups context event groups ~display_order =
  let handlers = ref [] in
  let entries = ref [] in
  let warnings = ref [] in
  let required_errors = ref [] in
  let order = ref display_order in
  let record_load_failure warning =
    if context.required then required_errors := warning :: !required_errors;
    warnings := warning :: !warnings
  in
  List.iteri
    (fun group_index (group_matcher, group_handlers) ->
      let matcher = matcher_pattern_for_event event group_matcher in
      let matcher_ok =
        match matcher with None -> true | Some m -> matcher_valid m
      in
      if not matcher_ok then begin
        let m = match matcher with Some m -> m | None -> "" in
        let warning =
          Printf.sprintf "invalid matcher %S in %s: %s" m context.path
            "regex parse error"
        in
        if group_handlers = [] then warnings := warning :: !warnings
        else record_load_failure warning
      end
      else
        List.iteri
          (fun handler_index handler ->
            let blocked_failure =
              on_failure_of handler = Some Block
              && (match event with
                  | Session_end | Pre_model_request | Post_model_request ->
                      true
                  | _ -> false)
              || (match handler with
                  | Command_handler h -> h.async_
                  | _ -> false)
                 && on_failure_of handler = Some Block
            in
            if blocked_failure then
              record_load_failure
                (Printf.sprintf
                   "onFailure:block requires a synchronous hook that \
                    supports blocking in %s"
                   context.path)
            else
              let normalized =
                match handler with
                | Command_handler h ->
                    let command =
                      if context.is_windows then
                        match h.command_windows with
                        | Some windows -> windows
                        | None -> h.command
                      else h.command
                    in
                    if trim command = "" then
                      Error
                        (Printf.sprintf "skipping empty hook command in %s"
                           context.path)
                    else
                      let timeout_sec, tw =
                        normalize_command_hook event h.timeout_sec
                          ~path:context.path
                      in
                      warnings := List.rev_append tw !warnings;
                      let runs_async =
                        h.async_ && event <> Session_end
                      in
                      if h.async_ && not runs_async then
                        warnings :=
                          Printf.sprintf
                            "running async %s hook synchronously in %s"
                            (event_label event) context.path
                          :: !warnings;
                      let limit, lw =
                        normalize_additional_context_limit event
                          Command_type h.additional_context_limit
                          ~path:context.path
                      in
                      warnings := List.rev_append lw !warnings;
                      let config =
                        Command_handler
                          { h with
                            command;
                            command_windows = None;
                            timeout_sec = Some timeout_sec;
                            additional_context_limit =
                              (match limit with
                               | Some l
                                 when l = default_hook_output_token_limit ->
                                   None
                               | other -> other) }
                      in
                      let kind =
                        Command_handler
                          { h with
                            command = substitute_env context.env command;
                            command_windows = None;
                            timeout_sec = Some timeout_sec;
                            async_ = runs_async;
                            additional_context_limit = limit }
                      in
                      Ok (config, kind, timeout_sec, h.status_message, limit)
                | Mcp_tool_handler h ->
                    if event = Session_end then
                      Error
                        (Printf.sprintf
                           "skipping MCP tool hook in %s: %s MCP hooks are \
                            not supported"
                           context.path (event_label event))
                    else if trim h.server = "" || trim h.tool = "" then
                      Error
                        (Printf.sprintf
                           "skipping MCP tool hook in %s: server and tool \
                            must not be empty"
                           context.path)
                    else
                      let timeout_sec, tw =
                        normalize_command_hook event h.timeout_sec
                          ~path:context.path
                      in
                      warnings := List.rev_append tw !warnings;
                      let limit, lw =
                        normalize_additional_context_limit event
                          Mcp_tool_type h.additional_context_limit
                          ~path:context.path
                      in
                      warnings := List.rev_append lw !warnings;
                      let config =
                        Mcp_tool_handler
                          { h with
                            timeout_sec = Some timeout_sec;
                            additional_context_limit =
                              (match limit with
                               | Some l
                                 when l = default_hook_output_token_limit ->
                                   None
                               | other -> other) }
                      in
                      Ok
                        ( config,
                          config,
                          timeout_sec,
                          h.status_message,
                          limit )
                | Prompt_handler ->
                    Error
                      (Printf.sprintf
                         "skipping prompt hook in %s: prompt hooks are not \
                          supported yet"
                         context.path)
                | Agent_handler ->
                    Error
                      (Printf.sprintf
                         "skipping agent hook in %s: agent hooks are not \
                          supported yet"
                         context.path)
              in
              match normalized with
              | Error warning -> record_load_failure warning
              | Ok (config, kind, timeout_sec, status_message, limit) ->
                  let key =
                    hook_key ~key_source:context.key_source event
                      ~group_index ~handler_index
                  in
                  let state = List.assoc_opt key context.hook_states in
                  let builtin = context.builtin in
                  let plugin_content_hash =
                    match context.plugin_content_hash with
                    | Some (Ok hash) -> Some hash
                    | Some (Error err)
                      when (not builtin)
                           && not context.bypass_hook_trust ->
                        record_load_failure
                          (Printf.sprintf
                             "skipping plugin hook in %s: failed to \
                              fingerprint plugin contents: %s"
                             context.path err);
                        None
                    | Some (Error _) | None -> None
                  in
                  let skipped_for_fingerprint =
                    match context.plugin_content_hash with
                    | Some (Error _)
                      when (not builtin)
                           && not context.bypass_hook_trust ->
                        true
                    | _ -> false
                  in
                  if not skipped_for_fingerprint then begin
                    let declaration =
                      declaration_hash event matcher config
                    in
                    let current =
                      current_hash ~declaration_hash:declaration
                        ~plugin_content_hash
                    in
                    let enabled =
                      hook_enabled ~is_managed:context.is_managed
                        ~is_builtin:builtin state
                    in
                    let trusted =
                      hook_trusted_hash ~is_managed:context.is_managed
                        state
                    in
                    let plugin_trust_present =
                      (not builtin)
                      && ((not context.bypass_hook_trust)
                          || context.plugin_content_hash <> None)
                      && context.plugin_root <> None
                      && context.plugin_id <> None
                      && trusted <> None
                    in
                    let status =
                      hook_trust_status ~is_managed:context.is_managed
                        ~is_builtin:builtin ~current_hash:current
                        ~trusted_hash:trusted
                    in
                    entries :=
                      { key;
                        event;
                        entry_handler = kind;
                        matcher;
                        timeout_sec;
                        status_message;
                        additional_context_limit = limit;
                        source_path = context.path;
                        source = context.source;
                        plugin_id = context.plugin_id;
                        display_order = !order;
                        enabled;
                        is_managed = context.is_managed;
                        current_hash = current;
                        trust_status = status }
                      :: !entries;
                    let admitted =
                      enabled
                      && (context.bypass_hook_trust
                          || (context.plugin_content_hash = None
                              && plugin_trust_present)
                          || status = Managed || status = Trusted)
                    in
                    if admitted then
                      handlers :=
                        { event;
                          matcher;
                          timeout_sec;
                          status_message;
                          on_failure =
                            (match on_failure_of handler with
                             | Some policy -> policy
                             | None -> Continue);
                          include_workspace_roots =
                            include_workspace_roots_of handler;
                          additional_context_limit = limit;
                          kind;
                          display_order = !order }
                        :: !handlers;
                    incr order
                  end)
          group_handlers)
    groups;
  { handlers = List.rev !handlers;
    entries = List.rev !entries;
    warnings = List.rev !warnings;
    required_load_errors = List.rev !required_errors }
