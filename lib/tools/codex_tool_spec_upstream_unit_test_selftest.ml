(* Upstream unit-test surface, nineteenth round (tools
   line): core/src/tools/handlers/shell_spec_tests.rs (all
   4 named cases), request_user_input_spec_tests.rs (all 5),
   apply_patch_spec_tests.rs (all 2) and
   test_sync_spec_tests.rs (the 1 named case) truly run
   semantic 1:1 against Codex_exec (shell_spec.rs),
   Codex_plan_view_image_context_tools
   (request_user_input_spec.rs), Codex_apply_patch
   (apply_patch_spec.rs) and Codex_code_mode_tools
   (test_sync_spec.rs).  Assertions are upstream-verbatim;
   a failure means the production body deviates, not the
   assertion.  Lion classification is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md. *)

module Spec = Codex_tools.Codex_tool_spec
module Exec = Codex_tools.Codex_exec
module Extra = Codex_tools.Codex_plan_view_image_context_tools
module Patch = Codex_tools.Codex_apply_patch
module Code_mode = Codex_tools.Codex_code_mode_tools
module Spec_plan = Codex_tools.Codex_spec_plan
module RUI = Codex_tools.Codex_request_user_input

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let hlen = String.length haystack and nlen = String.length needle in
  let rec go i =
    i + nlen <= hlen
    && (String.sub haystack i nlen = needle || go (i + 1))
  in
  nlen = 0 || go 0

let function_tool = function
  | Spec.Function tool -> Some tool
  | _ -> None

let property name (tool : Spec.responses_api_tool) =
  match tool.parameters.properties with
  | Some props -> List.assoc_opt name props
  | None -> None

let description_of (schema : Spec.json_schema option) =
  match schema with Some s -> s.description | None -> None

(* exec_command_tool_matches_expected_spec: non-Windows host
   shape (cfg!(windows) false, default shell not
   PowerShell on this host class); the Windows branches are
   pinned by resident probes below. *)
let () =
  let tool =
    Exec.create_exec_command_tool Exec.default_exec_command_options
      Exec.Direct
  in
  let properties =
    [
      ("cmd", Spec.schema_string (Some "Shell command to execute."));
      ( "workdir",
        Spec.schema_string
          (Some "Working directory for the command. Defaults to the turn cwd.")
      );
      ( "shell",
        Spec.schema_string
          (Some "Shell binary to launch. Defaults to the user's default shell.")
      );
      ( "tty",
        Spec.schema_boolean
          (Some
             "True allocates a PTY for the command; false or omitted uses plain pipes.")
      );
      ( "yield_time_ms",
        Spec.schema_number
          (Some
             "Wait before yielding output. Defaults to 10000 ms; effective range is 250-30000 ms.")
      );
      ( "max_output_tokens",
        Spec.schema_number
          (Some
             "Output token budget. Defaults to 10000 tokens; larger requests may be capped by policy.")
      );
      ( "login",
        Spec.schema_boolean
          (Some "Request login-shell startup. Omit to inherit.") );
    ]
    @ Exec.create_approval_parameters false
  in
  check "exec_command_tool_matches_expected_spec"
    (tool
    = Spec.Function
        {
          Spec.name = "exec_command";
          description =
            "Runs a command in a PTY, returning output or a session ID for ongoing interaction.";
          strict = false;
          defer_loading = None;
          parameters =
            Spec.schema_object properties (Some [ "cmd" ])
              (Some (Spec.Additional_bool false));
          output_schema = Some Exec.unified_exec_output_schema;
        })

(* login_description_follows_the_reported_shell *)
let () =
  List.iter
    (fun (has_powershell, expected) ->
      let tool =
        function_tool
          (Exec.create_exec_command_tool
             { Exec.default_exec_command_options with has_powershell }
             Exec.Direct)
      in
      check "login_description_follows_the_reported_shell"
        (match tool with
        | Some tool ->
            description_of (property "login" tool) = Some expected
        | None -> false))
    [
      (false, "Request login-shell startup. Omit to inherit.");
      ( true,
        "Login-shell startup. In PowerShell, false skips profiles. Keep them enabled for profile-defined commands, even unattended. Omit to inherit."
      );
    ]

(* write_stdin_tool_matches_expected_spec *)
let () =
  let properties =
    [
      ( "session_id",
        Spec.schema_number
          (Some "Identifier of the running unified exec session.") );
      ( "chars",
        Spec.schema_string
          (Some
             "Bytes to write to stdin. Defaults to empty, which polls without writing.")
      );
      ( "yield_time_ms",
        Spec.schema_number
          (Some
             "Wait before yielding output. Non-empty writes default to 250 ms and cap at 30000 ms; empty polls wait 5000-300000 ms by default.")
      );
      ( "max_output_tokens",
        Spec.schema_number
          (Some
             "Output token budget. Defaults to 10000 tokens; larger requests may be capped by policy.")
      );
    ]
  in
  check "write_stdin_tool_matches_expected_spec"
    (Exec.create_write_stdin_tool Exec.Direct
    = Spec.Function
        {
          Spec.name = "write_stdin";
          description =
            "Writes characters to an existing unified exec session and returns recent output.";
          strict = false;
          defer_loading = None;
          parameters =
            Spec.schema_object properties (Some [ "session_id" ])
              (Some (Spec.Additional_bool false));
          output_schema = Some Exec.unified_exec_output_schema;
        })

(* request_permissions_tool_includes_full_permission_schema *)
let () =
  let properties =
    [
      ( "reason",
        Spec.schema_string
          (Some
             "Optional short explanation for why additional permissions are needed.")
      );
      ( "environment_id",
        Spec.schema_string
          (Some
             "ID from <environment_context>. Required when more than one environment is attached.")
      );
      ("permissions", Exec.permission_profile_schema);
    ]
  in
  check "request_permissions_tool_includes_full_permission_schema"
    (match Exec.create_request_permissions_tool true with
    | Spec.Namespace namespace ->
        namespace.tools
        = [
            Spec.Namespace_function
              {
                Spec.name = "request_permissions";
                description =
                  "Request additional filesystem or network permissions from the user and wait for the client to grant a subset of the requested permission profile. `environment_id` is required when more than one environment is attached. Relative filesystem paths resolve against the selected environment cwd. Granted permissions apply automatically to later shell-like commands in the current turn, or for the rest of the session if the client approves them at session scope.";
                strict = false;
                defer_loading = None;
                parameters =
                  Spec.schema_object properties (Some [ "permissions" ])
                    (Some (Spec.Additional_bool false));
                output_schema = None;
              };
          ]
    | _ -> false)

(* request_user_input_tool_includes_questions_schema *)
let () =
  let option_schema =
    Spec.schema_object
      [
        ( "description",
          Spec.schema_string
            (Some "One short sentence explaining impact/tradeoff if selected.")
        );
        ( "label",
          Spec.schema_string (Some "User-facing label (1-5 words).") );
      ]
      (Some [ "label"; "description" ])
      (Some (Spec.Additional_bool false))
  in
  let question_schema =
    Spec.schema_object
      [
        ( "header",
          Spec.schema_string
            (Some "Short header label shown in the UI (12 or fewer chars).") );
        ( "id",
          Spec.schema_string
            (Some "Stable identifier for mapping answers (snake_case).") );
        ( "options",
          Spec.schema_array option_schema
            (Some
               "Provide 2-3 mutually exclusive choices. Put the recommended option first and suffix its label with \"(Recommended)\". Do not include an \"Other\" option in this list; the client will add a free-form \"Other\" option automatically.")
        );
        ( "question",
          Spec.schema_string
            (Some "Single-sentence prompt shown to the user.") );
      ]
      (Some [ "id"; "header"; "question"; "options" ])
      (Some (Spec.Additional_bool false))
  in
  let parameters =
    Spec.schema_object
      [
        ( "questions",
          Spec.schema_array question_schema
            (Some "Questions to show the user. Prefer 1 and do not exceed 3")
        );
      ]
      (Some [ "questions" ])
      (Some (Spec.Additional_bool false))
  in
  check "request_user_input_tool_includes_questions_schema"
    (match Extra.create_request_user_input_tool "Ask the user to choose." with
    | Spec.Namespace namespace -> (
        match namespace.tools with
        | [ Spec.Namespace_function tool ] ->
            tool
            = {
                Spec.name = "request_user_input";
                description = "Ask the user to choose.";
                strict = false;
                defer_loading = None;
                parameters;
                output_schema = None;
              }
        | _ -> false)
    | _ -> false)

let question options : Extra.request_user_input_question =
  {
    Extra.id = "confirm";
    header = "Confirm";
    question = "Proceed?";
    is_other = false;
    is_secret = false;
    options;
  }

(* normalize_request_user_input_tool_args_sets_other_on_every_question *)
let () =
  let args : Extra.request_user_input_args =
    {
      Extra.questions =
        [
          question
            (Some
               [
                 {
                   Extra.label = "Yes (Recommended)";
                   description = "Continue.";
                 };
               ]);
        ];
      is_blocking = true;
    }
  in
  check "normalize_request_user_input_tool_args_sets_other_on_every_question"
    (Extra.normalize_request_user_input_args args
    = Ok
        {
          args with
          Extra.questions =
            List.map
              (fun q -> { q with Extra.is_other = true })
              args.questions;
        })

(* normalize_request_user_input_tool_args_rejects_missing_options *)
let () =
  let args : Extra.request_user_input_args =
    { Extra.questions = [ question None ]; is_blocking = true }
  in
  check "normalize_request_user_input_tool_args_rejects_missing_options"
    (Extra.normalize_request_user_input_args args
    = Error "request_user_input requires non-empty options for every question")

let default_available_modes =
  RUI.available_modes ~default_mode_request_user_input_feature:false

let default_mode_enabled_available_modes =
  RUI.available_modes ~default_mode_request_user_input_feature:true

(* request_user_input_unavailable_messages_respect_default_mode_feature_flag *)
let () =
  check
    "request_user_input_unavailable_messages_respect_default_mode_feature_flag"
    (Extra.request_user_input_unavailable_message Extra.Plan_mode
       default_available_modes
     = None
    && Extra.request_user_input_unavailable_message Extra.Default_mode
         default_available_modes
       = Some "request_user_input is unavailable in Default mode"
    && Extra.request_user_input_unavailable_message Extra.Default_mode
         default_mode_enabled_available_modes
       = None)

(* request_user_input_tool_description_mentions_available_modes *)
let () =
  check "request_user_input_tool_description_mentions_available_modes"
    (Extra.request_user_input_tool_description default_available_modes
     = "Request user input for one to three short questions and wait for the response. This tool is only available in Plan mode."
    && Extra.request_user_input_tool_description
         default_mode_enabled_available_modes
       = "Request user input for one to three short questions and wait for the response. This tool is only available in Default or Plan mode."
    && Extra.request_user_input_tool_description [ Extra.Default_mode ]
       = "Request user input for one to three short questions and wait for the response. This tool is only available in Default mode.")

(* create_apply_patch_freeform_tool_matches_expected_spec *)
let () =
  check "create_apply_patch_freeform_tool_matches_expected_spec"
    (Patch.create_apply_patch_freeform_tool false
    = Spec.Freeform
        {
          Spec.name = "apply_patch";
          description =
            "The `apply_patch` tool can be used to edit files. This is a FREEFORM tool, so do not wrap the patch in JSON.";
          defer_loading = None;
          format =
            {
              Spec.format_type = "grammar";
              syntax = "lark";
              definition = Patch.apply_patch_lark_grammar;
            };
        })

(* create_apply_patch_freeform_tool_includes_environment_id_when_requested *)
let () =
  check "create_apply_patch_freeform_tool_includes_environment_id_when_requested"
    (match Patch.create_apply_patch_freeform_tool true with
    | Spec.Freeform tool ->
        contains tool.format.definition "environment_id?"
        && contains tool.format.definition
             "\"*** Environment ID: \" filename LF"
    | _ -> false)

(* test_sync_tool_matches_expected_spec *)
let () =
  let barrier =
    Spec.schema_object
      [
        ( "id",
          Spec.schema_string
            (Some "Identifier shared by concurrent calls that should rendezvous")
        );
        ( "participants",
          Spec.schema_number
            (Some "Number of tool calls that must arrive before the barrier opens")
        );
        ( "timeout_ms",
          Spec.schema_number
            (Some "Maximum barrier wait in milliseconds. Defaults to 1000.") );
      ]
      (Some [ "id"; "participants" ])
      (Some (Spec.Additional_bool false))
  in
  let properties =
    [
      ("barrier", barrier);
      ( "sleep_after_ms",
        Spec.schema_number
          (Some "Delay after completing the barrier. Defaults to no delay.") );
      ( "sleep_before_ms",
        Spec.schema_number
          (Some "Delay before any other action. Defaults to no delay.") );
      ( "wait_for_git_enrichment",
        Spec.schema_boolean
          (Some
             "Wait for Git enrichment for the current turn to finish, subject to a timeout.")
      );
    ]
  in
  check "test_sync_tool_matches_expected_spec"
    (Code_mode.create_test_sync_tool ()
    = Spec.Function
        {
          Spec.name = "test_sync_tool";
          description =
            "Internal synchronization helper used by Codex integration tests.";
          strict = false;
          defer_loading = None;
          parameters =
            Spec.schema_object properties None
              (Some (Spec.Additional_bool false));
          output_schema = None;
        })

(* ---- resident negative probes ---- *)

(* Approval parameters: with_additional_permissions and the
   additional_permissions property exist only when exec
   permission approvals are enabled; require_escalated is
   always offered, use_default always first. *)
let () =
  let names enabled =
    List.map fst (Exec.create_approval_parameters enabled)
  in
  let enum_values enabled =
    match List.assoc_opt "sandbox_permissions"
            (Exec.create_approval_parameters enabled) with
    | Some schema -> schema.Spec.enum_values
    | None -> None
  in
  check "probe approval parameters gate additional permissions"
    (names false = [ "sandbox_permissions"; "justification"; "prefix_rule" ]
    && names true
       = [
           "sandbox_permissions";
           "justification";
           "prefix_rule";
           "additional_permissions";
         ]
    && enum_values false
       = Some
           [ Codex_tools.Codex_json.String "use_default";
             Codex_tools.Codex_json.String "require_escalated" ]
    && enum_values true
       = Some
           [ Codex_tools.Codex_json.String "use_default";
             Codex_tools.Codex_json.String "with_additional_permissions";
             Codex_tools.Codex_json.String "require_escalated" ])

(* Windows branches: guidance appended only when requested,
   yield description follows cfg_windows. *)
let () =
  let windows_tool =
    function_tool
      (Exec.create_exec_command_tool
         {
           Exec.default_exec_command_options with
           include_windows_shell_guidance = true;
           cfg_windows = true;
         }
         Exec.Direct)
  in
  check "probe windows guidance and yield description"
    (match windows_tool with
    | Some tool ->
        contains tool.description "\n\nWindows safety rules:"
        && description_of (property "yield_time_ms" tool)
           = Some
               "Maximum time to wait before returning a session ID for a still-running command. Commands that finish sooner return immediately. For ordinary commands, omit this parameter to use the 10000 ms default. Effective range on Windows is 10000-30000 ms."
    | None -> false)

(* Code-mode context changes only the max_output_tokens
   description, on both shell tools. *)
let () =
  let exec_tool =
    function_tool
      (Exec.create_exec_command_tool Exec.default_exec_command_options
         Exec.Code_mode)
  in
  let stdin_tool = function_tool (Exec.create_write_stdin_tool Exec.Code_mode) in
  let expected =
    Some
      "Output token budget. If omitted, return all captured output up to policy limits."
  in
  check "probe code-mode max_output_tokens description"
    (match (exec_tool, stdin_tool) with
    | Some a, Some b ->
        description_of (property "max_output_tokens" a) = expected
        && description_of (property "max_output_tokens" b) = expected
    | _ -> false)

(* environment_id property appears only with a description,
   carrying it verbatim. *)
let () =
  let with_env =
    function_tool
      (Exec.create_exec_command_tool
         {
           Exec.default_exec_command_options with
           environment_id_description = Some Exec.environment_id_description;
         }
         Exec.Direct)
  in
  let without =
    function_tool
      (Exec.create_exec_command_tool Exec.default_exec_command_options
         Exec.Direct)
  in
  check "probe exec environment_id property gating"
    (match (with_env, without) with
    | Some a, Some b ->
        description_of (property "environment_id" a)
        = Some
            "ID from <environment_context>. Required when more than one environment is attached."
        && property "environment_id" b = None
    | _ -> false)

(* Legacy request_permissions targeting wording. *)
let () =
  check "probe request_permissions legacy targeting"
    (match Exec.create_request_permissions_tool false with
    | Spec.Namespace namespace -> (
        match namespace.tools with
        | [ Spec.Namespace_function tool ] ->
            contains tool.description
              "Use environment_id to target a specific attached environment; omit it to use the primary environment."
            && description_of (property "environment_id" tool)
               = Some
                   "Environment id from <environment_context>. Omit to use the primary environment."
        | _ -> false)
    | _ -> false)

(* spec_plan executor environment descriptions are the real
   upstream strings, never placeholders. *)
let () =
  check "probe spec_plan environment descriptions are upstream strings"
    (Spec_plan.environment_id_description
     = "ID from <environment_context>. Required when more than one environment is attached."
    && Spec_plan.legacy_environment_id_description
       = "Environment id from <environment_context>. Omit to use the primary environment.")

(* normalize rejects an empty options list, not only None;
   is_other is set on every question. *)
let () =
  let empty : Extra.request_user_input_args =
    { Extra.questions = [ question (Some []) ]; is_blocking = false }
  in
  let two : Extra.request_user_input_args =
    {
      Extra.questions =
        [
          question
            (Some [ { Extra.label = "A"; description = "a." } ]);
          {
            (question
               (Some [ { Extra.label = "B"; description = "b." } ]))
            with
            Extra.id = "second";
          };
        ];
      is_blocking = false;
    }
  in
  check "probe normalize empty options and every question"
    (Extra.normalize_request_user_input_args empty
     = Error "request_user_input requires non-empty options for every question"
    &&
    match Extra.normalize_request_user_input_args two with
    | Ok normalized ->
        List.for_all (fun q -> q.Extra.is_other) normalized.questions
    | Error _ -> false)

(* No available modes: description and unavailable message
   stay fail-closed. *)
let () =
  check "probe request_user_input no modes"
    (Extra.request_user_input_tool_description []
     = "Request user input for one to three short questions and wait for the response. This tool is only available in no modes."
    && Extra.request_user_input_unavailable_message Extra.Plan_mode []
       = Some "request_user_input is unavailable in Plan mode")

(* apply_patch grammar without environment_id carries no
   environment line. *)
let () =
  check "probe apply_patch grammar without environment_id"
    (match Patch.create_apply_patch_freeform_tool false with
    | Spec.Freeform tool ->
        not (contains tool.format.definition "environment_id")
    | _ -> false)

let () =
  Printf.printf "%d/%d checks passed\n%!" (!total - !failures) !total;
  if !failures > 0 then exit 1
