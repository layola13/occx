(* Shallow-pin deepening round 18 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the remaining 17
   Registered_semantics cases of app-server-protocol
   (export.rs 9, schema_fixtures.rs 2,
   schema_fixtures_tests.rs 6), which completes that crate.
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against the production
   bodies in Codex_app_server_export_generator,
   Codex_export_goldens_number_rendering,
   Codex_precomputed_payload and the embedded precomputed
   archives via Codex_binary_protocol_entry. Modelled deltas
   pinned at their observable surface, as in prior rounds:
   export.rs generation is cfg(test)-only upstream and the
   runtime path is the precomputed archive, so generated
   trees are the archive trees cross-checked against the
   independent fixture registry (paths + byte lengths) and
   the generated JSON schema documents (canonical JSON
   equality); the ignored env-driven fixture writer is pinned
   at its env contract, never executed against a real schema
   root. Deviations found by these pins are fixed in the
   production bodies, not in the pins (see COVERAGE.md
   round 18). ococ overlap (registered only, per standing
   rule): ococ has no codex app-server export surface;
   nothing reused. *)

module J = Codex_json
module Entry = Codex_binary_protocol_entry
module Gen = Codex_app_server_export_generator
module Goldens = Codex_export_goldens_number_rendering
module Payload = Codex_precomputed_payload
module Regexp = Codex_regexp_pydantic_interpreter

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let contains haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    i + n <= m && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let ok_exports experimental =
  match Entry.precomputed_exports_entry ~experimental with
  | Ok exports -> exports
  | Error _ ->
      {
        Entry.exports_typescript = [];
        exports_json_schema = [];
        exports_internal_json_schema = [];
      }

let stable = lazy (ok_exports false)
let experimental = lazy (ok_exports true)
let stable_ts () = (Lazy.force stable).Entry.exports_typescript
let stable_json () = (Lazy.force stable).Entry.exports_json_schema
let experimental_ts () = (Lazy.force experimental).Entry.exports_typescript
let experimental_json () =
  (Lazy.force experimental).Entry.exports_json_schema

let get tree path = Option.value (List.assoc_opt path tree) ~default:""
let sorted_paths tree =
  List.sort String.compare (List.map fst tree)

(* assert_json_export_trees_match: same keys, canonical JSON
   equality per file (schema_fixtures canonicalize_json). *)
let json_trees_match expected actual =
  sorted_paths expected = sorted_paths actual
  && List.for_all
       (fun (path, contents) ->
         match List.assoc_opt path actual with
         | Some other ->
             Payload.canonicalize_json (parse contents)
             = Payload.canonicalize_json (parse other)
         | None -> false)
       expected

let generated_schema namespace logical_name json =
  {
    Gen.gs_namespace = namespace;
    Gen.gs_logical_name = logical_name;
    Gen.gs_value = parse json;
    Gen.gs_in_v1_dir = false;
  }

let checks =
  [
    ( "generated_ts_optional_nullable_fields_only_in_params",
      Goldens.golden_optional_nullable_verdict (stable_ts ()) = Ok () );
    ( "generate_ts_with_experimental_api_retains_experimental_entries",
      let tree = experimental_ts () in
      Goldens.golden_experimental_retained_verdict
        ~client_request_ts:(get tree "ClientRequest.ts")
        ~mock_params_ts:(get tree "v2/MockExperimentalMethodParams.ts")
        ~mock_response_ts:
          (get tree "v2/MockExperimentalMethodResponse.ts")
        ~thread_start_ts:(get tree "v2/ThreadStartParams.ts")
        ~command_approval_ts:
          (get tree "v2/CommandExecutionRequestApprovalParams.ts")
      = Ok () );
    ( "build_schema_bundle_rewrites_root_helper_refs_to_namespaced_defs",
      match
        Gen.build_schema_bundle
          [
            generated_schema None "LegacyEnvelope"
              {|{"title":"LegacyEnvelope","type":"object","properties":{"current_thread":{"$ref":"#/definitions/ThreadId"},"turn_item":{"$ref":"#/definitions/TurnItem"}},"definitions":{"TurnItem":{"type":"object","properties":{"thread_id":{"$ref":"#/definitions/ThreadId"},"phase":{"$ref":"#/definitions/MessagePhase"},"content":{"type":"array","items":{"$ref":"#/definitions/UserInput"}}}}}}|};
            generated_schema (Some "v2") "ThreadId"
              {|{"title":"ThreadId","type":"string"}|};
            generated_schema (Some "v2") "MessagePhase"
              {|{"title":"MessagePhase","type":"string"}|};
            generated_schema (Some "v2") "UserInput"
              {|{"title":"UserInput","type":"string"}|};
          ]
      with
      | Ok bundle -> Goldens.golden_bundle_refs_verdict bundle = Ok ()
      | Error _ -> false );
    ( "build_flat_v2_schema_keeps_shared_root_schemas_and_dependencies",
      let bundle =
        parse
          {|{"$schema":"http://json-schema.org/draft-07/schema#","title":"CodexAppServerProtocol","type":"object","definitions":{"ClientRequest":{"oneOf":[{"title":"StartRequest","type":"object","properties":{"params":{"$ref":"#/definitions/v2/ThreadStartParams"},"shared":{"$ref":"#/definitions/SharedHelper"}}},{"title":"InitializeRequest","type":"object","properties":{"params":{"$ref":"#/definitions/InitializeParams"}}},{"title":"LogoutRequest","type":"object","properties":{"params":{"type":"null"}}}]},"EventMsg":{"oneOf":[{"$ref":"#/definitions/v2/ThreadStartedEventMsg"},{"title":"WarningEventMsg","type":"object","properties":{"message":{"type":"string"},"type":{"enum":["warning"],"type":"string"}},"required":["message","type"]}]},"ServerNotification":{"oneOf":[{"$ref":"#/definitions/v2/ThreadStartedNotification"},{"title":"ServerRequestResolvedNotification","type":"object","properties":{"params":{"$ref":"#/definitions/ServerRequestResolvedNotificationPayload"}}}]},"SharedHelper":{"type":"object","properties":{"leaf":{"$ref":"#/definitions/SharedLeaf"}}},"SharedLeaf":{"title":"SharedLeaf","type":"string"},"InitializeParams":{"title":"InitializeParams","type":"string"},"ServerRequestResolvedNotificationPayload":{"title":"ServerRequestResolvedNotificationPayload","type":"string"},"v2":{"ThreadStartParams":{"title":"ThreadStartParams","type":"object","properties":{"cwd":{"type":"string"}}},"ThreadStartResponse":{"title":"ThreadStartResponse","type":"object","properties":{"ok":{"type":"boolean"}}},"ThreadStartedEventMsg":{"title":"ThreadStartedEventMsg","type":"object","properties":{"thread_id":{"type":"string"}}},"ThreadStartedNotification":{"title":"ThreadStartedNotification","type":"object","properties":{"thread_id":{"type":"string"}}}}}}|}
      in
      match Gen.build_flat_v2_schema bundle with
      | Ok flat -> Goldens.golden_flat_v2_verdict flat = Ok ()
      | Error _ -> false );
    ( "experimental_type_fields_ts_filter_handles_interface_shape",
      Goldens.golden_ts_field_filter_verdict
        ~content:
          "export interface CustomParams {\n  stableField: string | \
           null;\n  unstableField: string | null;\n  \
           otherStableField: boolean;\n}\n"
        ~field_names:[ "unstableField" ]
        ~must_contain:[ "stableField"; "otherStableField" ]
        ~must_not_contain:[ "unstableField" ]
      = Ok () );
    ( "experimental_type_fields_ts_filter_keeps_imports_used_in_intersection_suffix",
      Goldens.golden_ts_field_filter_verdict
        ~content:
          "import type { JsonValue } from \"../serde_json/JsonValue\";\n\
           import type { Keep } from \"./Keep\";\n\n\
           export type Config = { stableField: Keep, unstableField: \
           string | null } & ({ [key in string]?: number | string | \
           boolean | Array<JsonValue> | { [key in string]?: JsonValue \
           } | null });\n"
        ~field_names:[ "unstableField" ]
        ~must_contain:
          [
            "import type { JsonValue } from \"../serde_json/JsonValue\";";
            "import type { Keep } from \"./Keep\";";
          ]
        ~must_not_contain:[ "unstableField" ]
      = Ok () );
    ( "experimental_type_fields_ts_filter_handles_generated_command_params_shape",
      Goldens.golden_ts_field_filter_verdict
        ~content:
          "import type { CommandExecTerminalSize } from \
           \"./CommandExecTerminalSize\";\n\
           import type { SandboxPolicy } from \"./SandboxPolicy\";\n\n\
           export type CommandExecParams = {/**\n\
           \ * Command argv vector. Empty arrays are rejected.\n\
           \ */\n\
           command: Array<string>, /**\n\
           \ * Optional environment overrides merged into the \
           server-computed\n\
           \ * environment.\n\
           \ */\n\
           env?: { [key in string]?: string | null } | null, /**\n\
           \ * Optional initial PTY size in character cells. Only \
           valid when `tty` is\n\
           \ * true.\n\
           \ */\n\
           size?: CommandExecTerminalSize | null, /**\n\
           \ * Optional sandbox policy for this command.\n\
           \ *\n\
           \ * Uses the same shape as thread/turn execution sandbox \
           configuration and\n\
           \ * defaults to the user's configured policy when omitted. \
           Cannot be\n\
           \ * combined with `permissionProfile`.\n\
           \ */\n\
           sandboxPolicy?: SandboxPolicy | null,\n\
           /**\n\
           \ * Optional active permissions profile id for this \
           command.\n\
           \ *\n\
           \ * Defaults to the user's configured permissions when \
           omitted. Cannot be\n\
           \ * combined with `sandboxPolicy`.\n\
           \ */\n\
           permissionProfile?: string | null};\n"
        ~field_names:[ "permissionProfile" ]
        ~must_contain:
          [
            "sandboxPolicy?: SandboxPolicy";
            "import type { SandboxPolicy } from \"./SandboxPolicy\";";
          ]
        ~must_not_contain:[ "permissionProfile?: string" ]
      = Ok () );
    ( "generate_json_filters_experimental_fields_and_methods",
      Goldens.golden_generate_json_stable_verdict (stable_json ())
      = Ok () );
    ( "generate_json_includes_remote_control_methods_with_experimental_api",
      Goldens.golden_generate_json_experimental_verdict
        (experimental_json ())
      = Ok () );
    ( "canonicalize_json_sorts_string_arrays",
      Payload.canonicalize_json (parse {|["b","a"]|})
      = parse {|["a","b"]|}
      (* unsortable arrays keep order; object keys sort *)
      && Payload.canonicalize_json (parse {|{"b":[[2],[1]],"a":1}|})
         = parse {|{"a":1,"b":[[2],[1]]}|} );
    ( "canonicalize_json_sorts_schema_ref_arrays",
      Payload.canonicalize_json
        (parse
           {|[{"$ref":"#/definitions/B"},{"$ref":"#/definitions/A"}]|})
      = parse
          {|[{"$ref":"#/definitions/A"},{"$ref":"#/definitions/B"}]|} );
    ( "typescript_schema_fixtures_match_generated",
      let tree = stable_ts () in
      sorted_paths tree
      = List.sort String.compare Payload.expected_stable_typescript_paths
      && List.for_all
           (fun (row : Payload.tree_file) ->
             match List.assoc_opt row.tf_path tree with
             | Some contents -> String.length contents = row.tf_bytes
             | None -> false)
           (Payload.tree_files_of "typescript")
      &&
      let config_requirements = get tree "v2/ConfigRequirements.ts" in
      config_requirements <> ""
      && ((not (contains config_requirements "../PathUri"))
          || List.mem_assoc "PathUri.ts" tree) );
    ( "json_schema_fixtures_match_generated",
      let generated = Entry.stable_json_schema_tree_entry () in
      sorted_paths generated
      = List.sort String.compare Payload.expected_stable_json_paths
      && json_trees_match (stable_json ()) generated );
    ( "stable_precomputed_exports_match_schema_fixtures",
      let exports = Lazy.force stable in
      sorted_paths exports.Entry.exports_typescript
      = List.sort String.compare Payload.expected_stable_typescript_paths
      && sorted_paths exports.Entry.exports_json_schema
         = List.sort String.compare Payload.expected_stable_json_paths
      && json_trees_match exports.Entry.exports_json_schema
           (Entry.stable_json_schema_tree_entry ())
      && List.length exports.Entry.exports_internal_json_schema = 1
      && json_trees_match exports.Entry.exports_internal_json_schema
           (match Entry.internal_json_schema_tree_entry () with
            | Ok tree -> tree
            | Error _ -> []) );
    ( "experimental_precomputed_exports_match_generated",
      let exports = Lazy.force experimental in
      List.length exports.Entry.exports_typescript = 1041
      && List.length exports.Entry.exports_json_schema = 501
      && exports.Entry.exports_internal_json_schema = []
      && sorted_paths exports.Entry.exports_typescript
         = sorted_paths (experimental_ts ())
      && json_trees_match exports.Entry.exports_json_schema
           (experimental_json ()) );
    ( "bundled_dynamic_tool_response_resolves_content_items_branch",
      List.for_all
        (fun tree ->
          let bundle = parse (get tree "codex_app_server_protocol.schemas.json") in
          let definitions =
            match J.find "definitions" bundle with
            | Some value -> value
            | None -> J.Null
          in
          let response =
            match J.find "DynamicToolCallResponse" definitions with
            | Some value -> value
            | None -> J.Null
          in
          let first_branch =
            match J.find "anyOf" response with
            | Some (J.Array (first :: _)) -> first
            | _ -> J.Null
          in
          let resolved =
            match J.opt_string first_branch "$ref" with
            | Some reference ->
                (* "#/definitions/<name>" local pointer *)
                let prefix = "#/definitions/" in
                if
                  String.length reference > String.length prefix
                  && String.sub reference 0 (String.length prefix)
                     = prefix
                then
                  let name =
                    String.sub reference (String.length prefix)
                      (String.length reference - String.length prefix)
                  in
                  Option.value (J.find name definitions) ~default:J.Null
                else J.Null
            | None -> first_branch
          in
          J.find "required" resolved
          = Some (J.Array [ J.String "contentItems"; J.String "success" ]))
        [ stable_json (); experimental_json () ] );
    ( "write_schema_fixtures_from_env",
      Regexp.golden_write_env_verdict ~root:None
        ~experimental:(Some "0")
      = Error "CODEX_APP_SERVER_SCHEMA_ROOT must be set"
      && Regexp.golden_write_env_verdict ~root:(Some "/schema")
           ~experimental:None
         = Error "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be set"
      && Regexp.golden_write_env_verdict ~root:(Some "/schema")
           ~experimental:(Some "0")
         = Ok false
      && Regexp.golden_write_env_verdict ~root:(Some "/schema")
           ~experimental:(Some "1")
         = Ok true
      && Regexp.golden_write_env_verdict ~root:(Some "/schema")
           ~experimental:(Some "yes")
         = Error
             "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be 0 or 1, got \
              \"yes\"" );
  ]

let check_count = List.length checks
