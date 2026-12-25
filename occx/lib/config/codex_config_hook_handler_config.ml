(* Hook handler configuration (config/src/hook_config.rs +
   protocol/src/hooks.rs HookEventsToml/MatcherGroup/
   HookHandlerConfig, baseline 52baeae), completeness round 6.

   Typed decode for both spellings that reach config: TOML tables
   (requirements / config layers) and hooks.json JSON values.
   JSON null inside an mcp_tool input is rejected because it cannot
   be represented in TOML for trust hashing; u64 values above
   i64::MAX are rejected for the same reason. *)

module T = Codex_toml
module Ext = Codex_config_extensions

let ( let* ) = Result.bind
let entries_of = function T.Table entries -> entries | _ -> []

type json_value =
  | Json_null
  | Json_bool of bool
  | Json_int of int64
  | Json_uint of int64 (* u64 bit pattern; > i64::MAX is unrepresentable *)
  | Json_float of float
  | Json_string of string
  | Json_array of json_value list
  | Json_object of (string * json_value) list

type hook_failure_policy = Continue | Block

type hook_handler_config =
  | Command of {
      command : string;
      command_windows : string option;
      timeout_sec : int64 option;
      async_ : bool;
      status_message : string option;
      on_failure : hook_failure_policy option;
      include_workspace_roots : bool;
      additional_context_limit : int option;
    }
  | Mcp_tool of {
      server : string;
      tool : string;
      input : (string * json_value) list;
      timeout_sec : int64 option;
      status_message : string option;
      on_failure : hook_failure_policy option;
      include_workspace_roots : bool;
      additional_context_limit : int option;
    }
  | Prompt
  | Agent

type matcher_group = {
  matcher : string option;
  hooks : hook_handler_config list;
}

(* HookEventsToml: the 14 events in upstream declaration order. *)
let hook_event_names = Ext.hook_event_names

type hook_events = (string * matcher_group list) list

type hooks_file = { description : string option; hooks : hook_events }

type managed_hooks_requirements = {
  managed_dir : string option;
  windows_managed_dir : string option;
  hooks : hook_events;
}

let max_mcp_hook_context_tokens = 10_000

let failure_policy_of_string = function
  | "continue" -> Some Continue
  | "block" -> Some Block
  | _ -> None

let failure_policy_to_string = function
  | Continue -> "continue"
  | Block -> "block"

let rec json_representable_in_toml = function
  | Json_null -> false
  | Json_uint bits -> bits >= 0L
  | Json_array items -> List.for_all json_representable_in_toml items
  | Json_object entries ->
      List.for_all (fun (_, v) -> json_representable_in_toml v) entries
  | Json_bool _ | Json_int _ | Json_float _ | Json_string _ -> true

let rec json_of_toml = function
  | T.String s -> Json_string s
  | T.Integer i -> Json_int i
  | T.Float f -> Json_float f
  | T.Boolean b -> Json_bool b
  | T.Array items -> Json_array (List.map json_of_toml items)
  | T.Table entries ->
      Json_object (List.map (fun (k, v) -> (k, json_of_toml v)) entries)
  | T.Datetime (s, _) -> Json_string s

(* ---------- generic field extraction over a lookup ---------- *)

type lookup = string -> json_value option

(* Round 35: serde Unexpected value spelling (JSON null is the
   unit value; a u64 above i64::MAX spells its unsigned value). *)
let json_unexpected = function
  | Json_null -> "unit value"
  | Json_bool b -> Printf.sprintf "boolean `%b`" b
  | Json_int i -> Printf.sprintf "integer `%Ld`" i
  | Json_uint bits -> Printf.sprintf "integer `%Lu`" bits
  | Json_float f ->
      Printf.sprintf "floating point `%s`" (T.rust_float_display f)
  | Json_string s -> "string " ^ T.rust_debug_string s
  | Json_array _ -> "sequence"
  | Json_object _ -> "map"

let invalid_key value key expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s for key `%s`"
       (json_unexpected value) expected key)

let lookup_of_json entries key = List.assoc_opt key entries

let lookup_of_toml raw key =
  Option.map json_of_toml (T.get key raw)

let opt_string lookup key =
  match lookup key with
  | None | Some Json_null -> Ok None
  | Some (Json_string s) -> Ok (Some s)
  | Some value -> invalid_key value key "a string"

let req_string lookup key =
  (* required String: absent is missing-field, JSON null is a type
     error (only Option fields accept null) *)
  match lookup key with
  | None -> Error (Printf.sprintf "missing field `%s`" key)
  | Some (Json_string s) -> Ok s
  | Some value -> invalid_key value key "a string"

let bool_or_false lookup key =
  (* plain bool with #[serde(default)]: absent defaults, JSON null
     is a type error, unlike the Option fields *)
  match lookup key with
  | None -> Ok false
  | Some (Json_bool b) -> Ok b
  | Some value -> invalid_key value key "a boolean"

let opt_u64 lookup key =
  match lookup key with
  | None | Some Json_null -> Ok None
  | Some (Json_int i) when i >= 0L -> Ok (Some i)
  | Some (Json_uint bits) when bits >= 0L -> Ok (Some bits)
  | Some value -> invalid_key value key "u64"

let opt_usize lookup key =
  match opt_u64 lookup key with
  | Ok (Some i) -> Ok (Some (Int64.to_int i))
  | Ok None -> Ok None
  | Error e -> Error e

let opt_failure_policy lookup =
  match lookup "onFailure" with
  | None | Some Json_null -> Ok None
  | Some (Json_string s) -> (
      match failure_policy_of_string s with
      | Some p -> Ok (Some p)
      | None -> Error (Printf.sprintf "unknown variant `%s`" s))
  | Some value -> invalid_key value "onFailure" "enum HookFailurePolicy"

let decode_handler lookup =
  match lookup "type" with
  | Some (Json_string "command") ->
      let* command = req_string lookup "command" in
      let* command_windows =
        (* commandWindows + its command_windows alias together are
           a serde duplicate-field error, even when one is null *)
        if
          lookup "commandWindows" <> None
          && lookup "command_windows" <> None
        then Error "duplicate field `commandWindows`"
        else
          match opt_string lookup "commandWindows" with
          | Ok (Some _ as hit) -> Ok hit
          | Ok None -> opt_string lookup "command_windows"
          | Error e -> Error e
      in
      let* timeout_sec = opt_u64 lookup "timeout" in
      let* async_ = bool_or_false lookup "async" in
      let* status_message = opt_string lookup "statusMessage" in
      let* on_failure = opt_failure_policy lookup in
      let* include_workspace_roots =
        bool_or_false lookup "includeWorkspaceRoots"
      in
      let* additional_context_limit =
        opt_usize lookup "additionalContextLimit"
      in
      Ok
        (Command
           {
             command;
             command_windows;
             timeout_sec;
             async_;
             status_message;
             on_failure;
             include_workspace_roots;
             additional_context_limit;
           })
  | Some (Json_string "mcp_tool") ->
      let* server = req_string lookup "server" in
      let* tool = req_string lookup "tool" in
      let* input =
        match lookup "input" with
        | None -> Ok []
        | Some (Json_object entries) ->
            if
              List.for_all
                (fun (_, v) -> json_representable_in_toml v)
                entries
            then Ok entries
            else Error "MCP hook input must be representable as TOML"
        | Some value -> invalid_key value "input" "a map"
      in
      let* timeout_sec = opt_u64 lookup "timeout" in
      let* status_message = opt_string lookup "statusMessage" in
      let* on_failure = opt_failure_policy lookup in
      let* include_workspace_roots =
        bool_or_false lookup "includeWorkspaceRoots"
      in
      let* additional_context_limit =
        opt_usize lookup "additionalContextLimit"
      in
      Ok
        (Mcp_tool
           {
             server;
             tool;
             input;
             timeout_sec;
             status_message;
             on_failure;
             include_workspace_roots;
             additional_context_limit;
           })
  | Some (Json_string "prompt") -> Ok Prompt
  | Some (Json_string "agent") -> Ok Agent
  | Some (Json_string other) ->
      Error (Printf.sprintf "unknown variant `%s`" other)
  | None -> Error "missing field `type`"
  | Some value -> invalid_key value "type" "a string"

let decode_handler_toml raw = decode_handler (lookup_of_toml raw)
let decode_handler_json entries = decode_handler (lookup_of_json entries)

let decode_group lookup =
  let* matcher = opt_string lookup "matcher" in
  let* hooks =
    match lookup "hooks" with
    | None -> Ok []
    | Some (Json_array items) ->
        List.fold_left
          (fun acc item ->
            let* acc = acc in
            match item with
            | Json_object entries ->
                Result.map (fun h -> acc @ [ h ]) (decode_handler_json entries)
            | value ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a map for hook handler"
                     (json_unexpected value)))
          (Ok []) items
    | Some value -> invalid_key value "hooks" "a sequence"
  in
  Ok { matcher; hooks }

(* Events decode in declaration order; unknown event keys are
   ignored by the flatten struct (serde flatten drops them), each
   known event defaults to no groups. *)
let decode_events lookup =
  List.fold_left
    (fun acc event ->
      let* acc = acc in
      match lookup event with
      | None -> Ok (acc @ [ (event, []) ])
      | Some (Json_array groups) ->
          let* groups =
            List.fold_left
              (fun acc group ->
                let* acc = acc in
                match group with
                | Json_object entries ->
                    Result.map
                      (fun g -> acc @ [ g ])
                      (decode_group (lookup_of_json entries))
                | value ->
                    Error
                      (Printf.sprintf
                         "invalid type: %s, expected struct MatcherGroup"
                         (json_unexpected value)))
              (Ok []) groups
          in
          Ok (acc @ [ (event, groups) ])
      | Some value -> invalid_key value event "a sequence")
    (Ok []) hook_event_names

let decode_events_toml raw = decode_events (lookup_of_toml raw)
let decode_events_json entries = decode_events (lookup_of_json entries)

let groups_for (events : hook_events) event =
  Option.value (List.assoc_opt event events) ~default:[]

let handler_count (events : hook_events) =
  List.fold_left
    (fun acc (_, groups) ->
      acc
      + List.fold_left
          (fun acc (group : matcher_group) -> acc + List.length group.hooks)
          0 groups)
    0 events

let events_is_empty (events : hook_events) = handler_count events = 0
  && List.for_all (fun (_, groups) -> groups = []) events

(* HooksFile deny_unknown_fields: only description + hooks. *)
let decode_hooks_file_json entries =
  match
    List.find_opt
      (fun (k, _) -> not (List.mem k [ "description"; "hooks" ]))
      entries
  with
  | Some (k, _) -> Error (Printf.sprintf "unknown field `%s`" k)
  | None ->
      let lookup = lookup_of_json entries in
      let* description = opt_string lookup "description" in
      let* hooks =
        match lookup "hooks" with
        | None -> decode_events_json []
        | Some (Json_object event_entries) -> decode_events_json event_entries
        | Some value -> invalid_key value "hooks" "struct HookEventsToml"
      in
      Ok { description; hooks }

let decode_hooks_file_toml raw =
  decode_hooks_file_json
    (List.map (fun (k, v) -> (k, json_of_toml v)) (entries_of raw))

(* ManagedHooksRequirementsToml: managed_dir/windows_managed_dir
   plus the flattened HookEventsToml at the same level. *)
let decode_managed_hooks_requirements_toml raw =
  let lookup = lookup_of_toml raw in
  let* managed_dir = opt_string lookup "managed_dir" in
  let* windows_managed_dir = opt_string lookup "windows_managed_dir" in
  let* hooks = decode_events_toml raw in
  Ok { managed_dir; windows_managed_dir; hooks }

let managed_hooks_is_empty (m : managed_hooks_requirements) =
  m.managed_dir = None && m.windows_managed_dir = None
  && events_is_empty m.hooks

let managed_dir_for_platform ~windows (m : managed_hooks_requirements) =
  if windows then m.windows_managed_dir else m.managed_dir


(* HookHandlerConfig Serialize (protocol/hooks.rs): commandWindows,
   timeout and statusMessage serialize as null when unset, async is
   always present, includeWorkspaceRoots is skipped when false, and
   onFailure / additionalContextLimit are skipped when unset. *)
let handler_to_json = function
  | Command
      {
        command;
        command_windows;
        timeout_sec;
        async_;
        status_message;
        on_failure;
        include_workspace_roots;
        additional_context_limit;
      } ->
      Json_object
        ([
           ("type", Json_string "command");
           ("command", Json_string command);
           ( "commandWindows",
             match command_windows with
             | Some value -> Json_string value
             | None -> Json_null );
           ( "timeout",
             match timeout_sec with
             | Some value -> Json_uint value
             | None -> Json_null );
           ("async", Json_bool async_);
           ( "statusMessage",
             match status_message with
             | Some value -> Json_string value
             | None -> Json_null );
         ]
        @ (match on_failure with
           | Some policy ->
               [ ("onFailure", Json_string (failure_policy_to_string policy)) ]
           | None -> [])
        @ (if include_workspace_roots then
             [ ("includeWorkspaceRoots", Json_bool true) ]
           else [])
        @
        match additional_context_limit with
        | Some limit ->
            [ ("additionalContextLimit", Json_int (Int64.of_int limit)) ]
        | None -> [])
  | Mcp_tool
      {
        server;
        tool;
        input;
        timeout_sec;
        status_message;
        on_failure;
        include_workspace_roots;
        additional_context_limit;
      } ->
      Json_object
        ([
           ("type", Json_string "mcp_tool");
           ("server", Json_string server);
           ("tool", Json_string tool);
           ("input", Json_object input);
           ( "timeout",
             match timeout_sec with
             | Some value -> Json_uint value
             | None -> Json_null );
           ( "statusMessage",
             match status_message with
             | Some value -> Json_string value
             | None -> Json_null );
         ]
        @ (match on_failure with
           | Some policy ->
               [ ("onFailure", Json_string (failure_policy_to_string policy)) ]
           | None -> [])
        @ (if include_workspace_roots then
             [ ("includeWorkspaceRoots", Json_bool true) ]
           else [])
        @
        match additional_context_limit with
        | Some limit ->
            [ ("additionalContextLimit", Json_int (Int64.of_int limit)) ]
        | None -> [])
  | Prompt -> Json_object [ ("type", Json_string "prompt") ]
  | Agent -> Json_object [ ("type", Json_string "agent") ]

(* ---------- derived Debug exactness (round 39) ----------

   HookEventsToml / MatcherGroup / HookHandlerConfig /
   HookFailurePolicy all derive Debug upstream
   (protocol/src/hooks.rs), as does ManagedHooksRequirementsToml
   (config/src/hook_config.rs, hooks: Box<HookEventsToml> -- Box
   Debug forwards to the inner value).  Field order is the
   declaration order, serde renames do not apply, and the
   mcp_tool input is a serde_json::Map<String, Value>: Value
   derives Debug (Null / Bool(..) / Number(..) / String(..) /
   Array([..]) / Object({..})), Map Debug is the debug_map
   spelling, and Number Debug is its Display (ryu spelling for
   f64, via the round-15 ryu_format_finite).  preserve_order is
   unified on workspace-wide (tui enables it), so Map keeps
   insertion order. *)

let opt_debug render = function
  | Some value -> "Some(" ^ render value ^ ")"
  | None -> "None"

let rec json_value_debug = function
  | Json_null -> "Null"
  | Json_bool b -> Printf.sprintf "Bool(%b)" b
  | Json_int i -> Printf.sprintf "Number(%Ld)" i
  | Json_uint bits -> Printf.sprintf "Number(%Lu)" bits
  | Json_float f ->
      let text =
        match
          Codex_config_ecma_regexp_json_rendering.ryu_format_finite f
        with
        | Some text -> text
        | None -> T.rust_float_display f
      in
      "Number(" ^ text ^ ")"
  | Json_string s -> "String(" ^ T.rust_debug_string s ^ ")"
  | Json_array items ->
      "Array([" ^ String.concat ", " (List.map json_value_debug items)
      ^ "])"
  | Json_object entries -> "Object(" ^ json_map_debug entries ^ ")"

and json_map_debug entries =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (k, v) ->
           T.rust_debug_string k ^ ": " ^ json_value_debug v)
         entries)
  ^ "}"

let failure_policy_debug = function Continue -> "Continue" | Block -> "Block"

let handler_debug = function
  | Command c ->
      Printf.sprintf
        "Command { command: %s, command_windows: %s, timeout_sec: %s, \
         async: %b, status_message: %s, on_failure: %s, \
         include_workspace_roots: %b, additional_context_limit: %s }"
        (T.rust_debug_string c.command)
        (opt_debug T.rust_debug_string c.command_windows)
        (opt_debug (Printf.sprintf "%Ld") c.timeout_sec)
        c.async_
        (opt_debug T.rust_debug_string c.status_message)
        (opt_debug failure_policy_debug c.on_failure)
        c.include_workspace_roots
        (opt_debug string_of_int c.additional_context_limit)
  | Mcp_tool m ->
      Printf.sprintf
        "McpTool { server: %s, tool: %s, input: %s, timeout_sec: %s, \
         status_message: %s, on_failure: %s, \
         include_workspace_roots: %b, additional_context_limit: %s }"
        (T.rust_debug_string m.server) (T.rust_debug_string m.tool)
        (json_map_debug m.input)
        (opt_debug (Printf.sprintf "%Ld") m.timeout_sec)
        (opt_debug T.rust_debug_string m.status_message)
        (opt_debug failure_policy_debug m.on_failure)
        m.include_workspace_roots
        (opt_debug string_of_int m.additional_context_limit)
  | Prompt -> "Prompt"
  | Agent -> "Agent"

let matcher_group_debug (group : matcher_group) =
  Printf.sprintf "MatcherGroup { matcher: %s, hooks: [%s] }"
    (opt_debug T.rust_debug_string group.matcher)
    (String.concat ", " (List.map handler_debug group.hooks))

(* Rust field names in declaration order, paired with the serde
   event names hook_events is keyed by. *)
let hook_event_debug_fields =
  [
    ("PreModelRequest", "pre_model_request");
    ("PostModelRequest", "post_model_request");
    ("PreToolUse", "pre_tool_use");
    ("PermissionRequest", "permission_request");
    ("PostToolUse", "post_tool_use");
    ("PreCompact", "pre_compact");
    ("PostCompact", "post_compact");
    ("SessionStart", "session_start");
    ("SessionEnd", "session_end");
    ("UserPromptSubmit", "user_prompt_submit");
    ("SubagentStart", "subagent_start");
    ("SubagentStop", "subagent_stop");
    ("Stop", "stop");
    ("Interrupt", "interrupt");
  ]

let hook_events_debug (events : hook_events) =
  "HookEventsToml { "
  ^ String.concat ", "
      (List.map
         (fun (event, field) ->
           field ^ ": ["
           ^ String.concat ", "
               (List.map matcher_group_debug (groups_for events event))
           ^ "]")
         hook_event_debug_fields)
  ^ " }"

let managed_hooks_debug (m : managed_hooks_requirements) =
  Printf.sprintf
    "ManagedHooksRequirementsToml { managed_dir: %s, \
     windows_managed_dir: %s, hooks: %s }"
    (opt_debug T.rust_debug_string m.managed_dir)
    (opt_debug T.rust_debug_string m.windows_managed_dir)
    (hook_events_debug m.hooks)
