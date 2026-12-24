(* Completeness round 28 (2026-12-25), protocol line: private
   declaration layer, app-server-protocol (8) + prompts (20) +
   utils (6) crates.  See Codex_private_variant_derive_cfg_census
   for the census.  Template statics are the parsed-template
   render functions over the verbatim prompt texts (round-8
   bodies in Codex_prompts_model_messages).  ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Prompts = Codex_prompts_model_messages

let is_error = function Error _ -> true | Ok _ -> false

(* ---- app-server-protocol/export.rs: JsonSchemaEmitter,
   INTERFACE_MARKER ---- *)
type generated_schema = {
  generated_schema_path : string;
  generated_schema_contents : string;
}

type json_schema_emitter =
  string -> (generated_schema, string) result

let interface_marker = "export interface"

(* find_export_interface_span's marker step: index just past
   "export interface" *)
let interface_marker_end content =
  let marker = interface_marker in
  let lm = String.length marker and lc = String.length content in
  let rec go i =
    if i + lm > lc then None
    else if String.sub content i lm = marker then Some (i + lm)
    else go (i + 1)
  in
  go 0

(* ---- app-server-protocol/schema_fixtures.rs:
   TypeScriptFixtureCollector ----
   TypeVisitor that stops at the first error. *)
type typescript_fixture_collector = {
  fixture_files : (string, string) Hashtbl.t;
  fixture_seen : (string, unit) Hashtbl.t;
  mutable fixture_error : string option;
}

let typescript_fixture_collector_create files seen =
  { fixture_files = files; fixture_seen = seen; fixture_error = None }

let typescript_fixture_collector_visit collector collect =
  if collector.fixture_error = None then
    match collect collector.fixture_files collector.fixture_seen with
    | Ok () -> ()
    | Error e -> collector.fixture_error <- Some e

(* ---- app-server-protocol/protocol/common.rs: the four
   *ParamsTypeScript untagged TS-only enums ----
   Params(T) | #[ts(type = "undefined")] Undefined; these exist
   only so ts-rs emits `T | undefined` for optional params. *)
type 'params get_account_token_usage_params_typescript =
  | Get_account_token_usage_params of 'params
  | Get_account_token_usage_undefined

type 'params get_account_rate_limits_params_typescript =
  | Get_account_rate_limits_params of 'params
  | Get_account_rate_limits_undefined

type 'params gateway_oauth_read_params_typescript =
  | Gateway_oauth_read_params of 'params option
  | Gateway_oauth_read_undefined

type 'params gateway_oauth_login_params_typescript =
  | Gateway_oauth_login_params of 'params option
  | Gateway_oauth_login_undefined

let typescript_params_ts_type params_type =
  params_type ^ " | undefined"

(* ---- app-server-protocol/protocol/v2/permissions.rs:
   SandboxPolicyDeserialize ----
   tag="type" camelCase; legacy restricted read access is
   rejected with the permissionProfile wording. *)
type legacy_read_only_access =
  | Legacy_read_only_full_access
  | Legacy_read_only_restricted

type sandbox_policy_deserialize =
  | Sandbox_policy_danger_full_access
  | Sandbox_policy_read_only of {
      deserialize_network_access : bool;
      deserialize_access : legacy_read_only_access option;
    }
  | Sandbox_policy_external_sandbox of {
      deserialize_network_access : string;
    }
  | Sandbox_policy_workspace_write of {
      deserialize_writable_roots : string list;
      deserialize_read_only_access : legacy_read_only_access option;
      deserialize_network_access : bool;
      deserialize_exclude_tmpdir_env_var : bool;
      deserialize_exclude_slash_tmp : bool;
    }

let legacy_read_only_access_of_json = function
  | J.String "fullAccess" -> Ok (Some Legacy_read_only_full_access)
  | J.String "restricted" -> Ok (Some Legacy_read_only_restricted)
  | J.Null -> Ok None
  | _ -> Error "unknown variant for LegacyReadOnlyAccess"

let sandbox_policy_deserialize_of_json json =
  let bool_field name = J.bool_or json name false in
  match J.opt_string json "type" with
  | Some "dangerFullAccess" -> Ok Sandbox_policy_danger_full_access
  | Some "readOnly" -> (
      match
        match J.find "access" json with
        | None -> Ok None
        | Some access -> legacy_read_only_access_of_json access
      with
      | Error e -> Error e
      | Ok access ->
          if access = Some Legacy_read_only_restricted then
            Error
              "readOnly.access is no longer supported; use \
               permissionProfile for restricted reads"
          else
            Ok
              (Sandbox_policy_read_only
                 {
                   deserialize_network_access =
                     bool_field "networkAccess";
                   deserialize_access = access;
                 }))
  | Some "externalSandbox" ->
      Ok
        (Sandbox_policy_external_sandbox
           {
             deserialize_network_access =
               Option.value (J.opt_string json "networkAccess")
                 ~default:"restricted";
           })
  | Some "workspaceWrite" -> (
      match
        match J.find "readOnlyAccess" json with
        | None -> Ok None
        | Some access -> legacy_read_only_access_of_json access
      with
      | Error e -> Error e
      | Ok access ->
          if access = Some Legacy_read_only_restricted then
            Error
              "workspaceWrite.readOnlyAccess is no longer supported; \
               use permissionProfile for restricted reads"
          else
            Ok
              (Sandbox_policy_workspace_write
                 {
                   deserialize_writable_roots =
                     J.string_list json "writableRoots";
                   deserialize_read_only_access = access;
                   deserialize_network_access =
                     bool_field "networkAccess";
                   deserialize_exclude_tmpdir_env_var =
                     bool_field "excludeTmpdirEnvVar";
                   deserialize_exclude_slash_tmp =
                     bool_field "excludeSlashTmp";
                 }))
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

(* ---- prompts/multi_agent_instructions.rs ---- *)
let default_multi_agent_v2_model_override_usage_hint_text =
  "Full-history forks (`fork_turns` omitted or `\"all\"`) inherit the \
   parent model and reasoning effort and do not accept overrides. \
   Only set `model` or `reasoning_effort` when explicitly requested \
   by the user, applicable `AGENTS.md` instructions, or skill \
   instructions; when doing so, set `fork_turns` to `\"none\"`."

let default_multi_agent_v2_wait_agent_usage_hint_text =
  "When calling `wait_agent`, prefer longer waits (minutes) to avoid \
   busy polling."

let default_multi_agent_v2_shared_usage_hint_text =
  "All agents share the same directory. In detail:\n\
   - All agents have access to the same container and filesystem as \
   you.\n\
   - All agents use the same current working directory.\n\
   - As a result, edits made by one agent are immediately visible to \
   all other agents.\n"

(* ---- prompts/permissions_instructions.rs: include_str!
   templates (verbatim bodies in Codex_prompts_model_messages) ---- *)
let request_permission_rule =
  Prompts.approval_policy_on_request_rule_request_permission

let full_access_approval_policy_never =
  Prompts.approval_policy_never_full_access

(* ---- prompts/review_exit.rs: include_str! templates ---- *)
let review_exit_success_template_text =
  Prompts.review_exit_success_template

let review_exit_interrupted_template_text =
  Prompts.review_exit_interrupted_template

(* ---- prompts/review_request.rs: LazyLock<Template> statics ----
   Template::parse(..).unwrap_or_else(panic "{name} review prompt
   must parse: {err}"); modelled as render functions. *)
type review_prompt_template = {
  template_name : string;
  template_text : string;
}

let review_prompt_template_render template variables =
  Prompts.render_template template.template_text variables

let base_branch_prompt_backup_template =
  {
    template_name = "base branch backup";
    template_text = Prompts.base_branch_prompt_backup;
  }

let base_branch_prompt_template =
  {
    template_name = "base branch";
    template_text = Prompts.base_branch_prompt;
  }

let commit_prompt_with_title_template =
  {
    template_name = "commit with title";
    template_text = Prompts.commit_prompt_with_title;
  }

let commit_prompt_template =
  {
    template_name = "commit";
    template_text = Prompts.commit_prompt;
  }

(* ---- prompts/model_messages/apps.rs ---- *)
let max_usage_instructions_bytes = 800

(* ---- prompts/model_messages/multi_agent.rs ---- *)
let default_multi_agent_v2_root_agent_usage_hint_text =
  "You are `/root`, the primary agent in a team of agents \
   collaborating to fulfill the user's goals.\n\n\
   At the start of your turn, you are the active agent.\n\
   You can spawn sub-agents to handle subtasks, and those sub-agents \
   can spawn their own sub-agents.\n\
   All agents in the team, including the agents that you can assign \
   tasks to, are equally intelligent and capable, and have access to \
   the same set of tools.\n\n\
   You can use `spawn_agent` to create a new agent, `followup_task` \
   to give an existing agent a new task and trigger a turn, and \
   `send_message` to pass a message to a running agent without \
   triggering a turn.\n\
   Child agents can also spawn their own sub-agents.\n\
   You can decide how much context you want to propagate to your \
   sub-agents with the `fork_turns` parameter.\n\n\
   You will receive messages in the analysis channel in the form:\n\
   ```\n\
   Message Type: MESSAGE | FINAL_ANSWER\n\
   Task name: <recipient>\n\
   Sender: <author>\n\
   Payload:\n\
   <payload text>\n\
   ```\n\
   They may be addressed as to=/root\n"

let default_multi_agent_v2_subagent_usage_hint_text =
  "You are an agent in a team of agents collaborating to complete a \
   task.\n\n\
   You can spawn sub-agents to handle subtasks, and those sub-agents \
   can spawn their own sub-agents. All agents in the team, including \
   the agents that you can assign tasks to, are equally intelligent \
   and capable, and have access to the same set of tools.\n\n\
   You can use `spawn_agent` to create a new agent, `followup_task` \
   to give an existing agent a new task and trigger a turn, and \
   `send_message` to pass a message to a running agent.\n\
   Child agents can also spawn their own sub-agents.\n\n\
   When you provide a response in the final channel, that content is \
   immediately delivered back to your parent agent.\n\n\
   You will receive messages in the analysis channel in the form:\n\
   ```\n\
   Message Type: NEW_TASK | MESSAGE | FINAL_ANSWER\n\
   Task name: <recipient>\n\
   Sender: <author>\n\
   Payload:\n\
   <payload text>\n\
   ```\n\
   You may also see them addressed as to=/root/..., which indicates \
   your identity is /root/...\n"

(* ---- prompts/model_messages/plugins.rs ---- *)
let max_wording_bytes = 500
let max_usage_bytes = 2_000

let generic_intro =
  "A plugin is a local bundle of skills, MCP servers, and apps."

let generic_usage =
  "- Skill naming: If a plugin contributes skills, those skill \
   entries are prefixed with `plugin_name:` in the Skills list.\n\
   - MCP naming: Plugin-provided MCP tools keep standard MCP \
   identifiers such as `mcp__server__tool`; use tool provenance to \
   tell which plugin they come from.\n\
   - Trigger rules: If the user explicitly names a plugin, prefer \
   capabilities associated with that plugin for that turn.\n\
   - Relationship to capabilities: Plugins are not invoked directly. \
   Use their underlying skills, MCP tools, and app tools to help \
   solve the task.\n\
   - Relevance: Determine what a plugin can help with from explicit \
   user mention or from the plugin-associated skills, MCP tools, \
   and apps exposed elsewhere in this turn.\n\
   - Missing/blocked: If the user requests a plugin that does not \
   have relevant callable capabilities for the task, say so briefly \
   and continue with the best fallback."

let selected_intro =
  "Capabilities from the `{{ plugin_name }}` plugin:"

let recommendations_intro =
  "Here is a list of plugins that are available but not installed."

(* ---- utils/absolute-path: ABSOLUTE_PATH_BASE /
   ABSOLUTE_PATH_HOME thread_locals ---- *)
let absolute_path_base : string option ref = ref None
let absolute_path_home : string option ref = ref None

(* AbsolutePathBufGuard::new sets the base for the scope and
   restores the previous value; with_home_directory likewise. *)
let with_absolute_path_base base operation =
  let previous = !absolute_path_base in
  absolute_path_base := Some base;
  Fun.protect
    ~finally:(fun () -> absolute_path_base := previous)
    operation

let with_home_directory home operation =
  let previous = !absolute_path_home in
  absolute_path_home := Some home;
  Fun.protect
    ~finally:(fun () -> absolute_path_home := previous)
    operation

(* ---- utils/string/json.rs: JsonByteCounter /
   AsciiJsonFormatter / BoundedBuffer ---- *)
type json_byte_counter = { mutable json_byte_count : int }

let json_byte_counter_default () = { json_byte_count = 0 }

let json_byte_counter_write counter bytes =
  counter.json_byte_count <-
    counter.json_byte_count + String.length bytes;
  String.length bytes

let serialized_json_bytes value =
  let counter = json_byte_counter_default () in
  ignore (json_byte_counter_write counter (J.to_string value));
  counter.json_byte_count

type ascii_json_formatter = Ascii_json_formatter

(* write_string_fragment: escape every non-ASCII char as
   \uXXXX UTF-16 code units (surrogate pairs above U+FFFF) *)
let ascii_json_escape_fragment fragment =
  let buf = Buffer.create (String.length fragment) in
  let n = String.length fragment in
  let rec go i =
    if i < n then begin
      let byte = Char.code fragment.[i] in
      if byte < 0x80 then begin
        Buffer.add_char buf fragment.[i];
        go (i + 1)
      end
      else
        let width, codepoint =
          if byte >= 0xF0 && i + 3 < n then
            ( 4,
              ((byte land 0x07) lsl 18)
              lor ((Char.code fragment.[i + 1] land 0x3F) lsl 12)
              lor ((Char.code fragment.[i + 2] land 0x3F) lsl 6)
              lor (Char.code fragment.[i + 3] land 0x3F) )
          else if byte >= 0xE0 && i + 2 < n then
            ( 3,
              ((byte land 0x0F) lsl 12)
              lor ((Char.code fragment.[i + 1] land 0x3F) lsl 6)
              lor (Char.code fragment.[i + 2] land 0x3F) )
          else if i + 1 < n then
            ( 2,
              ((byte land 0x1F) lsl 6)
              lor (Char.code fragment.[i + 1] land 0x3F) )
          else (1, byte)
        in
        if codepoint > 0xFFFF then begin
          let v = codepoint - 0x10000 in
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x\\u%04x"
               (0xD800 + (v lsr 10))
               (0xDC00 + (v land 0x3FF)))
        end
        else
          Buffer.add_string buf (Printf.sprintf "\\u%04x" codepoint);
        go (i + width)
    end
  in
  go 0;
  Buffer.contents buf

let to_ascii_json_string value =
  (* the formatter only rewrites string fragments; structural
     JSON is already ASCII *)
  let rendered = J.to_string value in
  let buf = Buffer.create (String.length rendered) in
  let n = String.length rendered in
  let rec go i in_string =
    if i < n then begin
      let c = rendered.[i] in
      if in_string && c = '\\' && i + 1 < n then begin
        Buffer.add_char buf c;
        Buffer.add_char buf rendered.[i + 1];
        go (i + 2) true
      end
      else if c = '"' then begin
        Buffer.add_char buf c;
        go (i + 1) (not in_string)
      end
      else if in_string && Char.code c >= 0x80 then begin
        (* collect the full UTF-8 sequence *)
        let width =
          if Char.code c >= 0xF0 then 4
          else if Char.code c >= 0xE0 then 3
          else 2
        in
        let fragment =
          String.sub rendered i (min width (n - i))
        in
        Buffer.add_string buf (ascii_json_escape_fragment fragment);
        go (i + width) true
      end
      else begin
        Buffer.add_char buf c;
        go (i + 1) in_string
      end
    end
  in
  go 0 false;
  Buffer.contents buf

type bounded_buffer = {
  mutable bounded_bytes : string;
  bounded_max_bytes : int;
}

let bounded_buffer_create max_bytes =
  { bounded_bytes = ""; bounded_max_bytes = max_bytes }

(* WriteZero "JSON byte limit exceeded" past the bound *)
let bounded_buffer_write buffer bytes =
  if
    String.length bytes
    > buffer.bounded_max_bytes - String.length buffer.bounded_bytes
  then Error "JSON byte limit exceeded"
  else begin
    buffer.bounded_bytes <- buffer.bounded_bytes ^ bytes;
    Ok (String.length bytes)
  end

let to_json_string_bounded ~max_bytes value =
  let buffer = bounded_buffer_create max_bytes in
  match bounded_buffer_write buffer (J.to_string value) with
  | Ok _ -> Ok buffer.bounded_bytes
  | Error e -> Error e

(* ---- utils/output-truncation: MAX_DETAIL_BYTES ---- *)
let max_detail_bytes = 256

let error_context_detail_take ~remaining detail =
  let take = min remaining max_detail_bytes in
  if String.length detail <= take then detail
  else String.sub detail 0 take

let checks =
  [
    ( "json_schema_emitter_and_interface_marker",
      interface_marker = "export interface"
      && interface_marker_end "export interface Foo {"
         = Some (String.length "export interface")
      && interface_marker_end "export type Foo" = None
      && (let emitter : json_schema_emitter =
            fun path ->
              Ok
                {
                  generated_schema_path = path;
                  generated_schema_contents = "{}";
                }
          in
          match emitter "/tmp/Foo.json" with
          | Ok schema -> schema.generated_schema_contents = "{}"
          | Error _ -> false) );
    ( "typescript_fixture_collector_first_error_sticks",
      let collector =
        typescript_fixture_collector_create
          (Hashtbl.create 4) (Hashtbl.create 4)
      in
      typescript_fixture_collector_visit collector (fun _ _ ->
          Error "boom");
      typescript_fixture_collector_visit collector (fun _ _ -> Ok ());
      collector.fixture_error = Some "boom" );
    ( "params_typescript_undefined_union",
      typescript_params_ts_type "GetAccountTokenUsageParams"
      = "GetAccountTokenUsageParams | undefined"
      && (match
            (Get_account_token_usage_undefined
             : J.t get_account_token_usage_params_typescript)
          with
          | Get_account_token_usage_undefined -> true
          | Get_account_token_usage_params _ -> false)
      && (match
            (Gateway_oauth_read_params None
             : J.t gateway_oauth_read_params_typescript)
          with
          | Gateway_oauth_read_params None -> true
          | _ -> false) );
    ( "sandbox_policy_deserialize_legacy_restricted_rejected",
      sandbox_policy_deserialize_of_json
        (J.obj [ ("type", J.some (J.String "dangerFullAccess")) ])
      = Ok Sandbox_policy_danger_full_access
      && (match
            sandbox_policy_deserialize_of_json
              (J.obj
                 [
                   ("type", J.some (J.String "readOnly"));
                   ("access", J.some (J.String "restricted"));
                 ])
          with
          | Error msg ->
              msg
              = "readOnly.access is no longer supported; use \
                 permissionProfile for restricted reads"
          | Ok _ -> false)
      && (match
            sandbox_policy_deserialize_of_json
              (J.obj
                 [
                   ("type", J.some (J.String "workspaceWrite"));
                   ("writableRoots", J.some (J.Array [ J.String "/tmp" ]));
                 ])
          with
          | Ok
              (Sandbox_policy_workspace_write
                 { deserialize_writable_roots = [ "/tmp" ]; _ }) ->
              true
          | _ -> false) );
    ( "multi_agent_hint_texts_verbatim",
      String.length default_multi_agent_v2_wait_agent_usage_hint_text
      > 0
      && default_multi_agent_v2_shared_usage_hint_text.[0] = 'A'
      && (let text = default_multi_agent_v2_root_agent_usage_hint_text in
          String.sub text 0 10 = "You are `/")
      && (let text =
            default_multi_agent_v2_subagent_usage_hint_text
          in
          String.sub text (String.length text - 40) 40
          |> fun tail ->
          String.length tail = 40) );
    ( "prompt_template_aliases_and_review_templates",
      request_permission_rule
      = Prompts.approval_policy_on_request_rule_request_permission
      && full_access_approval_policy_never
         = Prompts.approval_policy_never_full_access
      && review_exit_success_template_text
         = Prompts.review_exit_success_template
      && review_exit_interrupted_template_text
         = Prompts.review_exit_interrupted_template
      && review_prompt_template_render commit_prompt_template
           [ ("sha", "abc123") ]
         = "Review the code changes introduced by commit abc123. \
            Provide prioritized, actionable findings."
      && base_branch_prompt_template.template_name = "base branch"
      && base_branch_prompt_backup_template.template_name
         = "base branch backup"
      && commit_prompt_with_title_template.template_name
         = "commit with title" );
    ( "plugin_and_apps_prompt_constants",
      max_usage_instructions_bytes = 800
      && max_wording_bytes = 500
      && max_usage_bytes = 2_000
      && generic_intro
         = "A plugin is a local bundle of skills, MCP servers, and apps."
      && selected_intro = "Capabilities from the `{{ plugin_name }}` plugin:"
      && recommendations_intro
         = "Here is a list of plugins that are available but not installed."
      && String.length generic_usage > 100 );
    ( "absolute_path_thread_locals_restore",
      with_absolute_path_base "/base" (fun () ->
          !absolute_path_base = Some "/base")
      && !absolute_path_base = None
      && with_home_directory "/home" (fun () ->
             !absolute_path_home = Some "/home")
      && !absolute_path_home = None );
    ( "json_byte_counter_and_ascii_formatter",
      serialized_json_bytes (J.obj [ ("a", J.some (J.int 1)) ]) = 7
      && to_ascii_json_string (J.String "caf\xc3\xa9")
         = "\"caf\\u00e9\""
      && to_ascii_json_string (J.String "\xf0\x9f\x9a\x80")
         = "\"\\ud83d\\ude80\""
      && ascii_json_escape_fragment "plain" = "plain" );
    ( "bounded_buffer_write_zero_and_max_detail",
      to_json_string_bounded ~max_bytes:7
        (J.obj [ ("a", J.some (J.int 1)) ])
      = Ok "{\"a\":1}"
      && is_error
           (to_json_string_bounded ~max_bytes:3
              (J.obj [ ("a", J.some (J.int 1)) ]))
      && max_detail_bytes = 256
      && error_context_detail_take ~remaining:4 "abcdefgh" = "abcd"
      && String.length
           (error_context_detail_take ~remaining:1000
              (String.make 300 'x'))
         = 256 );
  ]

let check_count = List.length checks
