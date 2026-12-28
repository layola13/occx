(* Code-mode exec/wait tool specs and the internal test-sync tool.
   Upstream: core/src/tools/code_mode/{execute_spec,wait_spec}.rs,
   code-mode-protocol/src/lib.rs (PUBLIC_TOOL_NAME = "exec",
   WAIT_TOOL_NAME = "wait"), handlers/test_sync_spec.rs,
   tools/src/code_mode.rs (code_mode_name_for_tool_name).
   ococ reuse: none for the surface (ococ code mode is a JS host,
   legacy per AGENTS.md); execution of JS cells belongs to the
   code-mode runtime line. Specs here; output header, response
   adapter and telemetry shapes in codex_tool_lifecycle_analytics_surface.ml. *)

module Spec = Codex_tool_spec

let public_tool_name = "exec"
let wait_tool_name = "wait"

(* CODE_MODE_FREEFORM_GRAMMAR, verbatim *)
let code_mode_freeform_grammar =
  "start: pragma_source | plain_source\n\
   pragma_source: PRAGMA_LINE NEWLINE SOURCE\n\
   plain_source: SOURCE\n\n\
   PRAGMA_LINE: /[ \\t]*\\/\\/ @exec:[^\\r\\n]*/\n\
   NEWLINE: /\\r?\\n/\n\
   SOURCE: /[\\s\\S]+/\n"

let create_code_mode_tool description =
  Spec.Freeform
    {
      Spec.name = public_tool_name;
      description;
      defer_loading = None;
      format =
        {
          Spec.format_type = "grammar";
          syntax = "lark";
          definition = code_mode_freeform_grammar;
        };
    }

let create_wait_tool ?description_override () =
  let properties =
    [
      ( "cell_id",
        Spec.schema_string (Some "Identifier of the running exec cell.") );
      ( "yield_time_ms",
        Spec.schema_number
          (Some "Wait before yielding more output. Defaults to 10000 ms.") );
      ( "max_tokens",
        Spec.schema_number
          (Some
             "Output token budget for this wait call. Defaults to 10000 \
              tokens.") );
      ( "terminate",
        Spec.schema_boolean
          (Some
             "True stops the running exec cell; false or omitted waits for \
              output.") );
    ]
  in
  Spec.Function
    {
      Spec.name = wait_tool_name;
      description =
        (match description_override with
         | Some description -> description
         | None ->
             Printf.sprintf
               "Waits on a yielded `%s` cell and returns new output or \
                completion."
               public_tool_name);
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object properties (Some [ "cell_id" ])
          (Some (Spec.Additional_bool false));
      output_schema = None;
    }

(* code_mode_name_for_tool_name (tools/src/code_mode.rs): nested
   tools are addressed as namespace__name, default namespace
   collapses to the bare name. *)
let code_mode_name_for_tool_name (tool_name : Spec.tool_name) =
  match tool_name.Spec.namespace with
  | None -> tool_name.Spec.name
  | Some ns when ns = Spec.default_function_namespace -> tool_name.Spec.name
  | Some ns ->
      (* tools/src/code_mode.rs: a namespace already ending in
         [_] or a name starting with [_] joins directly *)
      if
        (String.length ns > 0 && ns.[String.length ns - 1] = '_')
        || (String.length tool_name.Spec.name > 0
            && tool_name.Spec.name.[0] = '_')
      then ns ^ tool_name.Spec.name
      else ns ^ "__" ^ tool_name.Spec.name

(* test_sync_spec.rs *)
let create_test_sync_tool () =
  let barrier_properties =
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
  in
  let properties =
    [
      ( "sleep_before_ms",
        Spec.schema_number
          (Some "Delay before any other action. Defaults to no delay.") );
      ( "sleep_after_ms",
        Spec.schema_number
          (Some "Delay after completing the barrier. Defaults to no delay.") );
      ( "barrier",
        Spec.schema_object barrier_properties
          (Some [ "id"; "participants" ])
          (Some (Spec.Additional_bool false)) );
      ( "wait_for_git_enrichment",
        Spec.schema_boolean
          (Some
             "Wait for Git enrichment for the current turn to finish, subject to a timeout.")
      );
    ]
  in
  Spec.Function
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
    }
