(* Default exec tool-set supply at the provider boundary.

   The root/tools assembly hands assemble_exec_request a
   simplified tool array (pass 12 mock: 6 tools vs oracle 9;
   multi_agent_v1 subtool specs abbreviated, goals namespace
   order create/get/update, no request_user_input on the
   non-interactive exec surface). Upstream spec_plan.rs
   registers, for the default exec turn:

   - request_user_input whenever
     config.experimental_request_user_input_enabled (default
     true; [tools.experimental_request_user_input] enabled =
     false disables), wrapped in the message_user namespace
     (handlers/request_user_input_spec.rs
     create_request_user_input_tool; oracle 0.164.0-alpha.9
     predates the namespace wrap and sends it flat, and the
     goals tools flat likewise -- source spelling kept per
     CONTRACT, registered as version drift);
   - multi_agent_v1 close/resume/send_input/spawn/wait with
     the full handlers/multi_agents_spec.rs v1 specs
     (spawn_agent description carries the picker-visible
     available-model overrides from the bundled catalog,
     priority order; agent_type exposed only when agent
     roles are configured, spec_plan expose_agent_type,
     its description carrying the role listing,
     agent/role.rs spawn_tool_spec::build);
   - goals get/create/update registration order
     (ext/goal extension).

   This module completes the caller-supplied array in place:
   it only acts on the exec default surface (an exec_command
   function tool present), only inserts request_user_input
   when absent (flat or namespaced) and not config-disabled,
   only rewrites multi_agent_v1 subtools it knows, and only
   reorders the goals namespace. Explicit root supply
   through assemble_exec_request_supplied is untouched.
   Overlap registered: tools track carries spec_plan /
   multi_agents / request_user_input transcriptions
   (abbreviated specs); nothing replaced there.

   Fix round 13 (pass 14 mock): config gates the root
   assembly does not resolve -- [features] multi_agent /
   goals / view_image = false and [agents] enabled = false
   drop their tools, web_search = disabled drops the
   hosted tool and live/indexed flip external_web_access
   (hosted_spec.rs), and a catalog model advertising
   apply_patch freeform / supports_search_tool /
   text_and_image web search gains apply_patch after
   request_user_input, tool_search ahead of web_search,
   and search_content_types (oracle known-slug capture;
   the oracle catalog's multi-agent version for that slug
   is older than source, registered drift). *)

module J = Codex_json
module M = Codex_models

(* ---------- JSON schema helpers (codex_tools::JsonSchema
   serialization: type, description, then shape fields;
   object properties are a BTreeMap, so alphabetical) ----- *)

let schema_string description =
  J.obj
    ([ ("type", J.str "string") ]
    @
    match description with
    | Some text -> [ ("description", J.str text) ]
    | None -> [])

let schema_boolean description =
  J.obj
    ([ ("type", J.str "boolean") ]
    @
    match description with
    | Some text -> [ ("description", J.str text) ]
    | None -> [])

let schema_number description =
  J.obj
    ([ ("type", J.str "number") ]
    @
    match description with
    | Some text -> [ ("description", J.str text) ]
    | None -> [])

let schema_array items description =
  J.obj
    ([ ("type", J.str "array") ]
    @ (match description with
      | Some text -> [ ("description", J.str text) ]
      | None -> [])
    @ [ ("items", items) ])

let schema_object properties required =
  let properties =
    List.sort (fun (a, _) (b, _) -> String.compare a b) properties
  in
  J.obj
    ([ ("type", J.str "object");
       ("properties", J.obj properties) ]
    @ (match required with
      | Some names ->
          [ ("required", J.arr (List.map J.str names)) ]
      | None -> [])
    @ [ ("additionalProperties", J.bool false) ])

let function_tool ~name ~description ~parameters =
  J.obj
    [ ("type", J.str "function");
      ("name", J.str name);
      ("description", J.str description);
      ("strict", J.bool false);
      ("parameters", parameters) ]

let namespace_tool ~name ~description ~tools =
  J.obj
    [ ("type", J.str "namespace");
      ("name", J.str name);
      ("description", J.str description);
      ("tools", J.arr tools) ]

(* ---------- request_user_input
   (handlers/request_user_input_spec.rs) ------------------- *)

let request_user_input_description () =
  (* request_user_input_available_modes: Plan always, Default
     only with the default_mode_request_user_input feature
     (default off); format_allowed_modes order is the
     TUI_VISIBLE_COLLABORATION_MODES order Default, Plan. *)
  let allowed =
    if
      Codex_user_config_defaults
      .default_mode_request_user_input_enabled ()
    then "Default or Plan mode"
    else "Plan mode"
  in
  Printf.sprintf
    "Request user input for one to three short questions and \
     wait for the response. This tool is only available in %s."
    allowed

let request_user_input_tool () =
  let options_schema =
    schema_array
      (schema_object
         [ ( "label",
             schema_string
               (Some "User-facing label (1-5 words).") );
           ( "description",
             schema_string
               (Some
                  "One short sentence explaining \
                   impact/tradeoff if selected.") ) ]
         (Some [ "label"; "description" ]))
      (Some
         "Provide 2-3 mutually exclusive choices. Put the \
          recommended option first and suffix its label with \
          \"(Recommended)\". Do not include an \"Other\" option \
          in this list; the client will add a free-form \
          \"Other\" option automatically.")
  in
  let questions_schema =
    schema_array
      (schema_object
         [ ( "id",
             schema_string
               (Some
                  "Stable identifier for mapping answers \
                   (snake_case).") );
           ( "header",
             schema_string
               (Some
                  "Short header label shown in the UI (12 or \
                   fewer chars).") );
           ( "question",
             schema_string
               (Some "Single-sentence prompt shown to the user.") );
           ("options", options_schema) ]
         (Some [ "id"; "header"; "question"; "options" ]))
      (Some
         "Questions to show the user. Prefer 1 and do not \
          exceed 3")
  in
  namespace_tool ~name:"message_user"
    ~description:"Ask the user questions."
    ~tools:
      [ function_tool ~name:"request_user_input"
          ~description:(request_user_input_description ())
          ~parameters:
            (schema_object
               [ ("questions", questions_schema) ]
               (Some [ "questions" ])) ]

(* ---------- multi_agent_v1 (handlers/multi_agents_spec.rs
   v1 specs; output_schema is not serialized on the wire) -- *)

let collab_input_items_schema =
  schema_array
    (schema_object
       [ ( "type",
           schema_string
             (Some
                "Input item type: text, image, local_image, \
                 audio, local_audio, skill, or mention.") );
         ( "text",
           schema_string
             (Some "Text content when type is text.") );
         ( "image_url",
           schema_string
             (Some "Image URL when type is image.") );
         ( "audio_url",
           schema_string
             (Some "Audio data URL when type is audio.") );
         ( "path",
           schema_string
             (Some
                "Path when type is local_image/local_audio/skill, \
                 or structured mention target such as \
                 app://<connector-id> or \
                 plugin://<plugin-name>@<marketplace-name> when \
                 type is mention.") );
         ( "name",
           schema_string
             (Some
                "Display name when type is skill or mention.") )
       ]
       None)
    (Some
       "Structured input items. Use this to pass explicit \
        mentions (for example app:// connector paths).")

(* spawn_agent_models_description: picker-visible bundled
   models in priority order (models-manager list_models),
   capped at MAX_SPAWN_AGENT_MODEL_OVERRIDES = 16; the v1
   backend filter passes every model. *)
let spawn_agent_models_description () =
  match M.bundled_models () with
  | Error _ -> "No picker-visible model overrides are currently loaded."
  | Ok models ->
      let visible =
        models
        |> List.filter (fun (model : M.model_info) ->
               model.visibility = M.List)
        |> List.sort (fun (a : M.model_info) (b : M.model_info) ->
               compare a.priority b.priority)
        |> List.filteri (fun i _ -> i < 16)
      in
      if visible = [] then
        "No picker-visible model overrides are currently loaded."
      else
        let descriptions =
          List.map
            (fun (model : M.model_info) ->
              let efforts =
                model.supported_reasoning_levels
                |> List.map (fun (preset : M.reasoning_effort_preset) ->
                       let effort =
                         M.reasoning_effort_to_string preset.effort
                       in
                       if
                         Some preset.effort
                         = model.default_reasoning_level
                       then effort ^ " (default)"
                       else effort)
                |> String.concat ", "
              in
              let efforts_suffix =
                if efforts = "" then ""
                else
                  Printf.sprintf " Reasoning efforts: %s." efforts
              in
              let tiers =
                model.service_tiers
                |> List.map (fun (tier : M.model_service_tier) ->
                       tier.id)
                |> String.concat ", "
              in
              let tiers_suffix =
                if tiers = "" then ""
                else Printf.sprintf " Service tiers: %s." tiers
              in
              Printf.sprintf "- `%s`: %s%s%s" model.slug
                (Option.value model.description ~default:"")
                efforts_suffix tiers_suffix)
            visible
        in
        "Available model overrides (optional; inherited parent \
         model is preferred):\n"
        ^ String.concat "\n" descriptions

(* spawn_agent_tool_description (v1, no usage hint, model
   catalog not in context): the raw-string template keeps
   its leading newline + indent. *)
let spawn_agent_description () =
  Printf.sprintf
    "\n        \n        %s\n        Spawn a sub-agent for a \
     well-scoped task. Returns the spawned agent id plus the \
     user-facing nickname when available. Spawned agents \
     inherit your current model by default. Omit `model` to \
     use that preferred default; set `model` only when an \
     explicit override is needed.\nThis spawn_agent tool \
     provides you access to sub-agents that inherit your \
     current model by default. Do not set the `model` field \
     unless the user explicitly asks for a different model. \
     You should follow the rules and guidelines below to use \
     this tool.\n\nDo not spawn sub-agents unless the user or \
     applicable AGENTS.md/skill instructions explicitly ask \
     for sub-agents, delegation, or parallel agent work.\n\
     Requests for depth, thoroughness, research, \
     investigation, or detailed codebase analysis do not \
     count as permission to spawn.\nAgent-role guidance below \
     only helps choose which agent to use after spawning is \
     already authorized; it never authorizes spawning by \
     itself.\n\n### When to delegate vs. do the subtask \
     yourself\n- First, quickly analyze the overall user task \
     and form a succinct high-level plan. Identify which \
     tasks are immediate blockers on the critical path, and \
     which tasks are sidecar tasks that are needed but can \
     run in parallel without blocking the next local step. As \
     part of that plan, explicitly decide what immediate task \
     you should do locally right now. Do this planning step \
     before delegating to agents so you do not hand off the \
     immediate blocking task to a submodel and then waste \
     time waiting on it.\n- Use a subagent when a subtask is \
     easy enough for it to handle and can run in parallel \
     with your local work. Prefer delegating concrete, \
     bounded sidecar tasks that materially advance the main \
     task without blocking your immediate next local step.\n\
     - Do not delegate urgent blocking work when your \
     immediate next step depends on that result. If the very \
     next action is blocked on that task, the main rollout \
     should usually do it locally to keep the critical path \
     moving.\n- Keep work local when the subtask is too \
     difficult to delegate well and when it is tightly \
     coupled, urgent, or likely to block your immediate next \
     step.\n\n### Designing delegated subtasks\n- Subtasks \
     must be concrete, well-defined, and self-contained.\n\
     - Delegated subtasks must materially advance the main \
     task.\n- Do not duplicate work between the main rollout \
     and delegated subtasks.\n- Avoid issuing multiple \
     delegate calls on the same unresolved thread unless the \
     new delegated task is genuinely different and necessary.\n\
     - Narrow the delegated ask to the concrete output you \
     need next.\n- For coding tasks, prefer delegating \
     concrete code-change worker subtasks over read-only \
     explorer analysis when the subagent can make a bounded \
     patch in a clear write scope.\n- When delegating coding \
     work, instruct the submodel to edit files directly in \
     its forked workspace and list the file paths it changed \
     in the final answer.\n- For code-edit subtasks, decompose \
     work so each delegated task has a disjoint write set.\n\n\
     ### After you delegate\n- Call wait_agent very sparingly. \
     Only call wait_agent when you need the result immediately \
     for the next critical-path step and you are blocked until \
     it returns.\n- Do not redo delegated subagent tasks \
     yourself; focus on integrating results or tackling \
     non-overlapping work.\n- While the subagent is running in \
     the background, do meaningful non-overlapping work \
     immediately.\n- Do not repeatedly wait by reflex.\n- When \
     a delegated coding task returns, quickly review the \
     uploaded changes, then integrate or refine them.\n\n### \
     Parallel delegation patterns\n- Run multiple independent \
     information-seeking subtasks in parallel when you have \
     distinct questions that can be answered independently.\n\
     - Split implementation into disjoint codebase slices and \
     spawn multiple agents for them in parallel when the \
     write scopes do not overlap.\n- Delegate verification \
     only when it can run in parallel with ongoing \
     implementation and is likely to catch a concrete risk \
     before final integration.\n- The key is to find \
     opportunities to spawn multiple independent subtasks in \
     parallel within the same round, while ensuring each \
     subtask is well-defined, self-contained, and materially \
     advances the main task."
    (spawn_agent_models_description ())

(* agent/role.rs spawn_tool_spec::build: user-defined roles
   first (BTreeMap name order), then built-ins not shadowed
   by a user role; each "name: {\n<description><locked
   note>\n}", or "name: no description". The locked note
   reads model / model_reasoning_effort from the role's
   config_file (built-in explorer.toml is empty, so no
   note); an unreadable or unparseable file yields no note,
   as upstream. *)
let builtin_agent_roles =
  [
    ("default", "Default agent.");
    ( "explorer",
      "Use `explorer` for specific codebase questions.\n\
       Explorers are fast and authoritative.\n\
       They must be used to ask specific, well-scoped questions \
       on the codebase.\n\
       Rules:\n\
       - In order to avoid redundant work, you should avoid \
       exploring the same problem that explorers have already \
       covered. Typically, you should trust the explorer results \
       without additional verification. You are still allowed to \
       inspect the code yourself to gain the needed context!\n\
       - You are encouraged to spawn up multiple explorers in \
       parallel when you have multiple distinct questions to ask \
       about the codebase that can be answered independently. \
       This allows you to get more information faster without \
       waiting for one question to finish before asking the \
       next. While waiting for the explorer results, you can \
       continue working on other local tasks that do not depend \
       on those results. This parallelism is a key advantage of \
       delegation, so use it whenever you have multiple \
       questions to ask.\n\
       - Reuse existing explorers for related questions." );
    ( "worker",
      "Use for execution and production work.\n\
       Typical tasks:\n\
       - Implement part of a feature\n\
       - Fix tests or bugs\n\
       - Split large refactors into independent chunks\n\
       Rules:\n\
       - Explicitly assign **ownership** of the task (files / \
       responsibility). When the subtask involves code changes, \
       you should clearly specify which files or modules the \
       worker is responsible for. This helps avoid merge \
       conflicts and ensures accountability. For example, you \
       can say \"Worker 1 is responsible for updating the \
       authentication module, while Worker 2 will handle the \
       database layer.\" By defining clear ownership, you can \
       delegate more effectively and reduce coordination \
       overhead.\n\
       - Always tell workers they are **not alone in the \
       codebase**, and they should not revert the edits made by \
       others, and they should adjust their implementation to \
       accommodate the changes made by others. This is important \
       because there may be multiple workers making changes in \
       parallel, and they need to be aware of each other's work \
       to avoid conflicts and ensure a cohesive final product." );
  ]

let role_locked_settings_note config_file =
  let read path =
    try
      let ic = open_in_bin path in
      let contents = really_input_string ic (in_channel_length ic) in
      close_in ic;
      Some contents
    with _ -> None
  in
  let contents =
    match read config_file with
    | Some _ as found -> found
    | None -> (
        match Codex_user_config_defaults.codex_home () with
        | Some home -> read (Filename.concat home config_file)
        | None -> None)
  in
  match contents with
  | None -> ""
  | Some contents ->
      let top_string key =
        let section = ref "" in
        let found = ref None in
        List.iter
          (fun raw ->
            let line = String.trim raw in
            if String.length line >= 1 && line.[0] = '[' then
              section := line
            else if !section = "" then
              match String.index_opt line '=' with
              | Some i
                when String.trim (String.sub line 0 i) = key ->
                  let value =
                    String.trim
                      (String.sub line (i + 1)
                         (String.length line - i - 1))
                  in
                  let len = String.length value in
                  if
                    len >= 2 && value.[0] = '"'
                    && value.[len - 1] = '"'
                  then
                    found := Some (String.sub value 1 (len - 2))
              | _ -> ())
          (String.split_on_char '\n' contents);
        !found
      in
      (match (top_string "model", top_string "model_reasoning_effort") with
       | Some model, Some effort ->
           Printf.sprintf
             "\n\
              - This role's model is set to `%s` and its reasoning \
              effort is set to `%s`. These settings cannot be \
              changed."
             model effort
       | Some model, None ->
           Printf.sprintf
             "\n- This role's model is set to `%s` and cannot be changed."
             model
       | None, Some effort ->
           Printf.sprintf
             "\n\
              - This role's reasoning effort is set to `%s` and \
              cannot be changed."
             effort
       | None, None -> "")

let agent_type_description () =
  let user_roles = Codex_user_config_defaults.agent_roles () in
  let seen = List.map (fun role -> role.Codex_user_config_defaults.role_name) user_roles in
  let format_user role =
    let module C = Codex_user_config_defaults in
    match role.C.role_description with
    | Some description ->
        let note =
          match role.C.role_config_file with
          | Some config_file -> role_locked_settings_note config_file
          | None -> ""
        in
        Printf.sprintf "%s: {\n%s%s\n}" role.C.role_name description
          note
    | None -> Printf.sprintf "%s: no description" role.C.role_name
  in
  let formatted =
    List.map format_user user_roles
    @ List.filter_map
        (fun (name, description) ->
          if List.mem name seen then None
          else Some (Printf.sprintf "%s: {\n%s\n}" name description))
        builtin_agent_roles
  in
  "Available roles:\n" ^ String.concat "\n" formatted

let spawn_agent_tool () =
  let properties =
    [ ( "message",
        schema_string
          (Some
             "Initial plain-text task for the new agent. Use \
              either message or items.") );
      ("items", collab_input_items_schema);
      ( "fork_context",
        schema_boolean
          (Some
             "True forks the current thread history into the \
              new agent; false or omitted starts with only the \
              initial prompt.") );
      ( "model",
        schema_string
          (Some
             "Model override for the new agent. Omit unless an \
              explicit override is needed.") );
      ( "reasoning_effort",
        schema_string
          (Some
             "Reasoning effort override for the new agent. Omit \
              to inherit the parent effort.") ) ]
  in
  let properties =
    if Codex_user_config_defaults.agent_roles_configured () then
      ( "agent_type",
        schema_string
          (Some
             ("Agent type override for the new agent. Omit to \
               inherit the parent agent type with a \
               full-history fork; otherwise, `default` is used.\n"
             ^ agent_type_description ())) )
      :: properties
    else properties
  in
  function_tool ~name:"spawn_agent"
    ~description:(spawn_agent_description ())
    ~parameters:(schema_object properties None)

let send_input_tool () =
  function_tool ~name:"send_input"
    ~description:
      "Send a message to an existing agent. Use interrupt=true \
       to redirect work immediately. You should reuse the agent \
       by send_input if you believe your assigned task is \
       highly dependent on the context of a previous task."
    ~parameters:
      (schema_object
         [ ( "target",
             schema_string
               (Some "Agent id to message (from spawn_agent).") );
           ( "message",
             schema_string
               (Some
                  "Legacy plain-text message to send to the \
                   agent. Use either message or items.") );
           ("items", collab_input_items_schema);
           ( "interrupt",
             schema_boolean
               (Some
                  "True interrupts the current task and handles \
                   this message immediately; false or omitted \
                   queues it.") ) ]
         (Some [ "target" ]))

let resume_agent_tool () =
  function_tool ~name:"resume_agent"
    ~description:
      "Resume a previously closed agent by id so it can receive \
       send_input and wait_agent calls."
    ~parameters:
      (schema_object
         [ ( "id",
             schema_string (Some "Agent id to resume.") ) ]
         (Some [ "id" ]))

let wait_agent_tool () =
  function_tool ~name:"wait_agent"
    ~description:
      "Wait for agents to reach a final status. Completed \
       statuses may include the agent's final message. Returns \
       empty status when timed out. Once the agent reaches a \
       final status, a notification message will be received \
       containing the same completed status."
    ~parameters:
      (schema_object
         [ ( "targets",
             schema_array (schema_string None)
               (Some
                  "Agent ids to wait on. Pass multiple ids to \
                   wait for whichever finishes first.") );
           ( "timeout_ms",
             schema_number
               (Some
                  "Timeout in milliseconds. Defaults to 30000, \
                   min 10000, max 3600000. Prefer longer waits \
                   (minutes) to avoid busy polling.") ) ]
         (Some [ "targets" ]))

let close_agent_tool () =
  function_tool ~name:"close_agent"
    ~description:
      "Close an agent and any open descendants when they are \
       no longer needed, and return the target agent's \
       previous status before shutdown was requested. Completed \
       agents remain open and count toward the concurrency \
       limit until closed. Don't keep agents open for too long \
       if they are not needed anymore."
    ~parameters:
      (schema_object
         [ ( "target",
             schema_string
               (Some "Agent id to close (from spawn_agent).") )
         ]
         (Some [ "target" ]))

let multi_agent_v1_tool name =
  match name with
  | "spawn_agent" -> Some (spawn_agent_tool ())
  | "send_input" -> Some (send_input_tool ())
  | "resume_agent" -> Some (resume_agent_tool ())
  | "wait_agent" -> Some (wait_agent_tool ())
  | "close_agent" -> Some (close_agent_tool ())
  | _ -> None

(* ---------- apply_patch / tool_search
   (handlers/apply_patch_spec.rs + assets/tools/
   apply_patch.lark; handlers/tool_search_spec.rs with the
   multi-agent source listing the exec surface registers;
   MCP/plugin sources remain root supply) ------------------ *)

let apply_patch_tool () =
  J.obj
    [ ("type", J.str "custom");
      ("name", J.str "apply_patch");
      ( "description",
        J.str
          "The `apply_patch` tool can be used to edit files. \
           This is a FREEFORM tool, so do not wrap the patch \
           in JSON." );
      ( "format",
        J.obj
          [ ("type", J.str "grammar");
            ("syntax", J.str "lark");
            ( "definition",
              J.str
                "start: begin_patch hunk+ end_patch\n\
                 begin_patch: \"*** Begin Patch\" LF\n\
                 end_patch: \"*** End Patch\" LF?\n\n\
                 hunk: add_hunk | delete_hunk | update_hunk\n\
                 add_hunk: \"*** Add File: \" filename LF add_line+\n\
                 delete_hunk: \"*** Delete File: \" filename LF\n\
                 update_hunk: \"*** Update File: \" filename LF \
                 change_move? change?\n\n\
                 filename: /(.+)/\n\
                 add_line: \"+\" /(.*)/ LF -> line\n\n\
                 change_move: \"*** Move to: \" filename LF\n\
                 change: (change_context | change_line)+ eof_line?\n\
                 change_context: (\"@@\" | \"@@ \" /(.+)/) LF\n\
                 change_line: (\"+\" | \"-\" | \" \") /(.*)/ LF\n\
                 eof_line: \"*** End of File\" LF\n\n\
                 %import common.LF\n" ) ] ) ]

let tool_search_tool () =
  J.obj
    [ ("type", J.str "tool_search");
      ("execution", J.str "client");
      ( "description",
        J.str
          "# Tool discovery\n\n\
           Searches over deferred tool metadata with BM25 and \
           exposes matching tools for the next model call.\n\n\
           You have access to tools from the following sources:\n\
           - Multi-agent tools: Spawn and manage sub-agents.\n\
           Some of the tools may not have been provided to you \
           upfront, and you should use this tool (`tool_search`) \
           to search for the required tools. For MCP tool \
           discovery, always use `tool_search` instead of \
           `list_mcp_resources` or \
           `list_mcp_resource_templates`." );
      ( "parameters",
        schema_object
          [ ( "limit",
              schema_number
                (Some
                   "Maximum number of tools to return. \
                    Defaults to 8.") );
            ( "query",
              schema_string
                (Some "Search query for deferred tools.") ) ]
          (Some [ "query" ])) ]

let catalog_model slug =
  match M.bundled_models () with
  | Ok models -> M.find_model models slug
  | Error _ -> None

(* ---------- completion ------------------------------------ *)

let tool_name tool = J.get_string "name" tool
let tool_type tool = J.get_string "type" tool

let is_function_named name tool =
  tool_type tool = Some "function" && tool_name tool = Some name

let namespace_subtools tool =
  match J.get_list "tools" tool with Some tools -> tools | None -> []

let has_request_user_input tools =
  List.exists
    (fun tool ->
      is_function_named "request_user_input" tool
      || (tool_type tool = Some "namespace"
         && List.exists
              (is_function_named "request_user_input")
              (namespace_subtools tool)))
    tools

let rewrite_namespace tool =
  match (tool_type tool, tool_name tool) with
  | Some "namespace", Some "multi_agent_v1" ->
      let subtools =
        List.map
          (fun subtool ->
            match tool_name subtool with
            | Some name -> (
                match multi_agent_v1_tool name with
                | Some full -> full
                | None -> subtool)
            | None -> subtool)
          (namespace_subtools tool)
      in
      namespace_tool ~name:"multi_agent_v1"
        ~description:
          (Option.value (J.get_string "description" tool)
             ~default:"Tools for spawning and managing sub-agents.")
        ~tools:subtools
  | Some "namespace", Some "goals" ->
      (* ext/goal registration order: get, create, update;
         unknown subtools keep their relative place after. *)
      let subtools = namespace_subtools tool in
      let rank subtool =
        match tool_name subtool with
        | Some "get_goal" -> 0
        | Some "create_goal" -> 1
        | Some "update_goal" -> 2
        | _ -> 3
      in
      let indexed = List.mapi (fun i t -> (rank t, i, t)) subtools in
      let sorted =
        List.sort
          (fun (r1, i1, _) (r2, i2, _) -> compare (r1, i1) (r2, i2))
          indexed
      in
      namespace_tool ~name:"goals"
        ~description:
          (Option.value (J.get_string "description" tool)
             ~default:"")
        ~tools:(List.map (fun (_, _, t) -> t) sorted)
  | _ -> tool

let insert_after anchor_names new_tool items =
  let rec go = function
    | [] -> [ new_tool ]
    | tool :: rest
      when List.exists
             (fun name -> is_function_named name tool)
             anchor_names
           || (tool_type tool = Some "namespace"
              && List.mem (Option.value (tool_name tool) ~default:"")
                   anchor_names) ->
        tool :: new_tool :: rest
    | tool :: rest -> tool :: go rest
  in
  go items

let insert_before_web_search new_tool items =
  let rec go = function
    | [] -> [ new_tool ]
    | tool :: rest when tool_type tool = Some "web_search" ->
        new_tool :: tool :: rest
    | tool :: rest -> tool :: go rest
  in
  go items

(* Complete the default exec tool array. Anything that is
   not the exec default surface (no exec_command function)
   passes through verbatim. *)
let complete_default_tools ~model tools =
  match tools with
  | Some (J.Arr items)
    when List.exists (is_function_named "exec_command") items ->
      let module Cfg = Codex_user_config_defaults in
      let info = catalog_model model in
      (* Config gates (pass 14): feature/agent/web-search
         opt-outs drop their tools from the default set. *)
      let multi_agent_enabled =
        Cfg.feature_enabled ~key:"multi_agent" ~default:true
        && Cfg.agents_enabled ()
      in
      let goals_enabled =
        Cfg.feature_enabled ~key:"goals" ~default:true
      in
      let view_image_enabled =
        Cfg.feature_enabled ~key:"view_image" ~default:true
      in
      let web_search_mode =
        Option.value (Cfg.web_search_mode ()) ~default:"cached"
      in
      let dropped tool =
        (not multi_agent_enabled
        && tool_type tool = Some "namespace"
        && tool_name tool = Some "multi_agent_v1")
        || (not goals_enabled
           && ((tool_type tool = Some "namespace"
               && tool_name tool = Some "goals")
              || List.exists
                   (fun name -> is_function_named name tool)
                   [ "get_goal"; "create_goal"; "update_goal" ]))
        || (not view_image_enabled
           && is_function_named "view_image" tool)
        || (web_search_mode = "disabled"
           && tool_type tool = Some "web_search")
      in
      let items = List.filter (fun tool -> not (dropped tool)) items in
      (* Hosted web search shape (hosted_spec.rs): live and
         indexed are external, indexed also stamps
         indexed_web_access, text_and_image catalog models
         carry search_content_types. *)
      let rewrite_web_search tool =
        if tool_type tool <> Some "web_search" then tool
        else
          let external_access = web_search_mode <> "cached" in
          J.obj
            ([ ("type", J.str "web_search");
               ("external_web_access", J.bool external_access) ]
            @ (if web_search_mode = "indexed" then
                 [ ("indexed_web_access", J.bool true) ]
               else [])
            @
            match info with
            | Some info
              when info.M.web_search_tool_type
                   = M.Web_search_text_and_image ->
                [ ( "search_content_types",
                    J.arr [ J.str "text"; J.str "image" ] ) ]
            | _ -> [])
      in
      let items = List.map rewrite_web_search items in
      let items = List.map rewrite_namespace items in
      let items =
        if
          has_request_user_input items
          || not (Cfg.experimental_request_user_input_enabled ())
        then items
        else
          (* spec_plan order on the exec surface: after
             write_stdin, ahead of view_image (pass 12 oracle
             capture); fall back to after exec_command. *)
          let anchor =
            if List.exists (is_function_named "write_stdin") items
            then "write_stdin"
            else "exec_command"
          in
          insert_after [ anchor ] (request_user_input_tool ()) items
      in
      (* Catalog-advertised tools the root assembly does not
         supply (pass 14 known-slug capture): apply_patch
         freeform after request_user_input, tool_search
         ahead of web_search. *)
      let items =
        match info with
        | Some info
          when info.M.apply_patch_tool_type = Some M.Freeform
               && not
                    (List.exists
                       (fun tool -> tool_name tool = Some "apply_patch")
                       items) ->
            let anchor =
              List.find_opt
                (fun name ->
                  List.exists
                    (fun tool -> tool_name tool = Some name)
                    items)
                [ "message_user"; "request_user_input";
                  "write_stdin" ]
            in
            insert_after
              (Option.to_list anchor)
              (apply_patch_tool ()) items
        | _ -> items
      in
      let items =
        match info with
        | Some info
          when info.M.supports_search_tool
               && not
                    (List.exists
                       (fun tool -> tool_type tool = Some "tool_search")
                       items) ->
            insert_before_web_search (tool_search_tool ()) items
        | _ -> items
      in
      Some (J.Arr items)
  | other -> other
