(* Schema generation body + goldens semantics (T8 appserver): the
   TypeScript/JSON export pipeline of app-server-protocol
   (export.rs, export_user_verification.rs,
   precomputed_exports.rs), its experimental filtering, bundle
   assembly, flat-v2 projection, title annotation, and the crate
   insta goldens, which earlier rounds registered only as
   constants, reference paths and counts.  Every item is an
   executable pure fold / decision function / ordered plan over
   in-memory text and JSON values: nothing writes a schema tree,
   runs prettier, decompresses an archive, or executes a golden
   (12h hard rule to 2026-12-24 07:36 CST).  All 1:1 first,
   masking later (user rule): upstream constants and wordings in
   scope are copied verbatim; no credential value exists in this
   surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Ts_generation   export.rs generate_ts_with_options (3,142
                     lines total), index/header/prettier arms
   - Json_generation generate_json_with_experimental,
                     write_json_schema_with_return, pretty JSON
   - Experimental_filter filter_experimental_ts/json/schema,
                     export_user_verification.rs (57)
   - Scan_primitives split_top_level, type alias/brace spans,
                     property parsing, ScanState/Depth
   - Bundle_assembly build_schema_bundle, build_flat_v2_schema,
                     ref rewriting, collision detection
   - Title_annotation annotate_schema, variant names/titles,
                     discriminator titles, PascalCase
   - Precomputed_exports precomputed_exports.rs (214)
   - Goldens         6 committed .snap files + inline snapshots
   - Differential_scan / Precision / Filename_scan

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml framing
   ancestry); Codex_appserver_thread_daemon_remote string
   helpers; Codex_params_table/Codex_responses_table descriptors
   are the type source the generator walks.  ococ has no schema
   exporter or insta goldens, so those bodies are new writes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let join_path = H.join_path
let basename = H.basename
let dedupe_preserve = H.dedupe_preserve
let sort_dedupe = H.sort_dedupe

(* ---------------------------------------------------------------- *)
(* Shared constants, verbatim.                                       *)
(* ---------------------------------------------------------------- *)

module Constants = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
  let ignored_definitions = [ "Option<()>" ]
  let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

  let experimental_client_method_dependency_types =
    [ "AwsCredentialType"; "BedrockAwsProfile";
      "BedrockEnvironmentCredential"; "EnvironmentShellInfo";
      "EnvironmentStatusKind"; "FeedbackModelRequestShare";
      "GuardianAssessmentOutcome"; "GuardianRootEvidenceMessage";
      "GuardianRootEvidence"; "RemoteControlClient";
      "RemoteControlClientsListOrder"; "ThreadBackgroundTerminal";
      "ThreadGuardianAssessment"; "ThreadSearchOccurrence";
      "ThreadSearchTextRange"; "TurnSettingsUpdateStatus";
      "UserVerificationBiometricType"; "UserVerificationProof";
      "UserVerificationCancellationReason";
      "UserVerificationErrorDetails"; "UserVerificationFailureReason";
      "UserVerificationInvalidRequestReason"; "UserVerificationRpcError";
      "UserVerificationUnavailableReason" ]

  let special_definitions =
    [ "ClientNotification"; "ClientRequest"; "ServerNotification";
      "ServerRequest" ]

  let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

  let v1_client_request_methods =
    [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

  let excluded_server_notification_methods_for_json =
    [ "rawResponseItem/completed"; "rawResponse/completed" ]

  let bundle_schema_uri = "http://json-schema.org/draft-07/schema#"
  let bundle_title = "CodexAppServerProtocol"
  let bundle_file_name = "codex_app_server_protocol.schemas.json"
  let flat_v2_bundle_file_name = "codex_app_server_protocol.v2.schemas.json"
  let user_verification_mode = "openai/userVerification"

  let discriminator_keys =
    [ "type"; "method"; "mode"; "status"; "role"; "reason" ]
end

(* ---------------------------------------------------------------- *)
(* Scan_primitives: the text scanner under TS filtering.             *)
(* ---------------------------------------------------------------- *)

module Scan_primitives = struct
  (* ScanState/Depth: brace/bracket/paren/angle depth plus
     single/double/template string and line/block comment state;
     delimiters split only at depth zero outside strings and
     comments.  Angle depth is tracked so generic argument lists
     do not split on commas. *)
  type scan_state = {
    brace : int;
    bracket : int;
    paren : int;
    angle : int;
    in_single : bool;
    in_double : bool;
    in_template : bool;
    escaped : bool;
  }

  let initial_state =
    { brace = 0; bracket = 0; paren = 0; angle = 0; in_single = false;
      in_double = false; in_template = false; escaped = false }

  let at_top_level s =
    s.brace = 0 && s.bracket = 0 && s.paren = 0 && s.angle = 0
    && not (s.in_single || s.in_double || s.in_template)

  let step s c =
    if s.escaped then { s with escaped = false }
    else if (s.in_single || s.in_double || s.in_template) && c = '\\'
    then { s with escaped = true }
    else if s.in_single then
      if c = '\'' then { s with in_single = false } else s
    else if s.in_double then
      if c = '"' then { s with in_double = false } else s
    else if s.in_template then
      if c = '`' then { s with in_template = false } else s
    else
      match c with
      | '\'' -> { s with in_single = true }
      | '"' -> { s with in_double = true }
      | '`' -> { s with in_template = true }
      | '{' -> { s with brace = s.brace + 1 }
      | '}' -> { s with brace = max 0 (s.brace - 1) }
      | '[' -> { s with bracket = s.bracket + 1 }
      | ']' -> { s with bracket = max 0 (s.bracket - 1) }
      | '(' -> { s with paren = s.paren + 1 }
      | ')' -> { s with paren = max 0 (s.paren - 1) }
      | '<' -> { s with angle = s.angle + 1 }
      | '>' -> { s with angle = max 0 (s.angle - 1) }
      | _ -> s

  (* split_top_level_multi: split on any delimiter at top level;
     pieces keep their original text (callers trim/join).  Line
     and block comments are skipped for delimiter purposes but
     retained in the piece text. *)
  let split_top_level_multi input delimiters =
    let n = String.length input in
    let pieces = ref [] in
    let start = ref 0 in
    let state = ref initial_state in
    let i = ref 0 in
    while !i < n do
      let c = input.[!i] in
      let plain =
        not
          (!state.in_single || !state.in_double || !state.in_template)
      in
      if plain && c = '/' && !i + 1 < n && input.[!i + 1] = '/' then begin
        while !i < n && input.[!i] <> '\n' do
          incr i
        done
      end
      else if plain && c = '/' && !i + 1 < n && input.[!i + 1] = '*'
      then begin
        i := !i + 2;
        while
          !i + 1 < n && not (input.[!i] = '*' && input.[!i + 1] = '/')
        do
          incr i
        done;
        i := min n (!i + 2)
      end
      else begin
        if at_top_level !state && List.mem c delimiters then begin
          pieces := String.sub input !start (!i - !start) :: !pieces;
          start := !i + 1
        end
        else state := step !state c;
        incr i
      end
    done;
    pieces := String.sub input !start (n - !start) :: !pieces;
    List.rev !pieces

  let split_top_level input delimiter =
    split_top_level_multi input [ delimiter ]

  (* find_top_level_brace_span: first top-level '{' and its match. *)
  let find_top_level_brace_span input =
    let n = String.length input in
    let state = ref initial_state in
    let open_at = ref None in
    let result = ref None in
    let i = ref 0 in
    while !i < n && !result = None do
      let c = input.[!i] in
      (match !open_at with
       | None ->
           if at_top_level !state && c = '{' then begin
             open_at := Some !i;
             state := step !state c
           end
           else state := step !state c
       | Some o ->
           state := step !state c;
           if c = '}' && !state.brace = 0 then result := Some (o, !i));
      incr i
    done;
    !result

  (* split_type_alias: "export type Name = <body>;" split into
     prefix (through '='), body, suffix (';' onward).  Interface
     marker files have no alias and pass through unchanged. *)
  let interface_marker = "export interface"

  let split_type_alias content =
    if contains_sub content interface_marker then None
    else
      match H.find_sub content "=" with
      | None -> None
      | Some eq ->
          let rest_start = eq + 1 in
          let n = String.length content in
          let semi =
            let rec find i =
              if i >= n then n
              else if content.[i] = ';' then i
              else find (i + 1)
            in
            find rest_start
          in
          Some
            ( String.sub content 0 rest_start,
              String.sub content rest_start (semi - rest_start),
              String.sub content semi (n - semi) )

  let type_body_brace_span content =
    match split_type_alias content with
    | Some (_, body, _) -> find_top_level_brace_span body
    | None -> find_top_level_brace_span content

  (* strip_leading_block_comments then parse_property: quoted or
     identifier name, optional '?', ':' separator. *)
  let strip_leading_block_comments input =
    let s = ref (trim input) in
    let continue = ref true in
    while !continue do
      if starts_with "/*" !s then
        match H.find_sub !s "*/" with
        | Some i ->
            s :=
              trim
                (String.sub !s (i + 2) (String.length !s - i - 2))
        | None -> continue := false
      else continue := false
    done;
    !s

  let is_ident_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '$'

  let parse_string_literal input =
    let s = trim input in
    if String.length s >= 2 && (s.[0] = '"' || s.[0] = '\'') then
      let quote = s.[0] in
      let rec find i =
        if i >= String.length s then None
        else if s.[i] = '\\' then find (i + 2)
        else if s.[i] = quote then
          Some (String.sub s 1 (i - 1), i + 1)
        else find (i + 1)
      in
      find 1
    else None

  let parse_property_name input =
    let s = strip_leading_block_comments input in
    match parse_string_literal s with
    | Some (name, _) -> Some name
    | None ->
        let n = String.length s in
        let rec take i =
          if i < n && is_ident_char s.[i] then take (i + 1) else i
        in
        let stop = take 0 in
        if stop = 0 then None else Some (String.sub s 0 stop)

  (* extract_discriminator_from_arm: find "<disc>: \"value\"" or
     "<disc>: 'value'" at the arm's top level. *)
  let extract_discriminator_from_arm arm discriminator =
    let needle = discriminator ^ ":" in
    match H.find_sub arm needle with
    | None -> None
    | Some i ->
        let rest =
          String.sub arm (i + String.length needle)
            (String.length arm - i - String.length needle)
        in
        (match parse_string_literal rest with
         | Some (value, _) -> Some value
         | None -> None)

  (* prune_unused_type_imports: drop single-type
     "import type { X } from ..." lines whose X no longer occurs
     in the alias body; multi-type and aliased imports stay;
     trailing newline preserved. *)
  let parse_imported_type_name line =
    let line = trim line in
    if not (starts_with "import type {" line) then None
    else
      match H.find_sub line "} from " with
      | None -> None
      | Some close ->
          let name =
            trim
              (String.sub line 13 (close - 13))
          in
          if
            name = "" || contains_sub name ","
            || contains_sub name " as "
          then None
          else Some name

  let prune_unused_type_imports content body =
    let trailing = ends_with "\n" content in
    let lines = String.split_on_char '\n' content in
    let kept =
      List.filter
        (fun line ->
          match parse_imported_type_name line with
          | Some name -> contains_sub body name
          | None -> true)
        lines
    in
    let joined = String.concat "\n" kept in
    if trailing && not (ends_with "\n" joined) then joined ^ "\n"
    else joined
end

(* ---------------------------------------------------------------- *)
(* Ts_generation: export order, filtering, index, header, prettier.  *)
(* ---------------------------------------------------------------- *)

module Ts_generation = struct
  type options = {
    generate_indices : bool;
    ensure_headers : bool;
    run_prettier : bool;
    experimental_api : bool;
  }

  let default_options =
    { generate_indices = true; ensure_headers = true;
      run_prettier = true; experimental_api = false }

  let options_fields =
    [ "generate_indices"; "ensure_headers"; "run_prettier";
      "experimental_api" ]

  (* Export order: v2 dir ensured, gateway notification, client
     request, client responses (experimental flag), experimental
     ThreadItemEntry (narrower inline-image type kept for stable
     clients), client notification, user-verification error,
     model provider error, server request, server responses,
     server notification + envelope; stable then filters
     experimental; indices root+v2; headers on all recursive TS;
     prettier; trim trailing whitespace last. *)
  let generate_plan options =
    [ "ensure_dir(out); ensure_dir(out/v2)";
      "StartupGatewayOAuthChangedNotification::export_all_to";
      "ClientRequest::export_all_to";
      "export_client_responses(experimental_api)" ]
    @ (if options.experimental_api then
         [ "ThreadItemEntry::export_all_to" ]
       else [])
    @ [ "ClientNotification::export_all_to";
        "UserVerificationRpcError::export_all_to";
        "ModelProviderError::export_all_to";
        "ServerRequest::export_all_to";
        "export_server_responses";
        "ServerNotification::export_all_to";
        "ServerNotificationEnvelope::export_all_to" ]
    @ (if options.experimental_api then []
       else [ "filter_experimental_ts" ])
    @ (if options.generate_indices then
         [ "generate_index_ts(root)"; "generate_index_ts(v2)" ]
       else [])
    @ [ "collect recursive .ts files (sorted)" ]
    @ (if options.ensure_headers then [ "prepend headers (parallel)" ]
       else [])
    @ (if options.run_prettier then [ "prettier --write if present" ]
       else [])
    @ [ "trim trailing whitespace in TS files" ]

  (* Header workers: worker_count = min(available_parallelism,
     max(file_count,1)); chunk_size = ceil(files/workers); a
     panicked worker is the pinned error. *)
  let header_worker_error = "TypeScript header worker panicked"

  let header_chunk_size ~parallelism ~file_count =
    let workers = min parallelism (max file_count 1) in
    let workers = max workers 1 in
    (file_count + workers - 1) / workers

  (* Prettier: only when enabled, a binary is supplied, and files
     exist; args --write --log-level warn <files...>. *)
  let prettier_args files = [ "--write"; "--log-level"; "warn" ] @ files

  let prettier_invoke_error path = "Failed to invoke Prettier at " ^ path
  let prettier_status_error status = "Prettier failed with status " ^ status

  let prettier_runs ~options ~prettier_present ~file_count =
    options.run_prettier && prettier_present && file_count > 0

  (* prepend_header_if_missing: exact header prefix is a no-op;
     open/read/create/write contexts are distinct. *)
  let header_contexts =
    [ "Failed to open {} for reading"; "Failed to read {}";
      "Failed to open {} for writing"; "Failed to write header to {}";
      "Failed to write content to {}" ]

  let prepend_header content =
    if starts_with Constants.generated_ts_header content then content
    else Constants.generated_ts_header ^ content

  (* trim_trailing_line_whitespace: spaces/tabs before each
     newline (and at EOF) removed; other whitespace kept. *)
  let trim_trailing_line_whitespace content =
    let lines = String.split_on_char '\n' content in
    let trim_end s =
      let n = ref (String.length s) in
      while !n > 0 && (s.[!n - 1] = ' ' || s.[!n - 1] = '\t') do
        decr n
      done;
      String.sub s 0 !n
    in
    String.concat "\n" (List.map trim_end lines)

  (* index_ts_entries: .ts stems sorted+deduped, "index" and
     "EventMsg" excluded, one export-type line each, v2 namespace
     export last when v2 has TS.  Tree variant: root index from
     depth-1 keys, v2/index only when v2 entries exist, has_v2
     requires a non-index v2 stem. *)
  let index_entries ~stems ~has_v2_ts =
    let stems =
      stems
      |> List.filter (fun s -> s <> "index" && s <> "EventMsg")
      |> sort_dedupe
    in
    let lines =
      List.map
        (fun name ->
          "export type { " ^ name ^ " } from \"./" ^ name ^ "\";\n")
        stems
    in
    String.concat "" lines
    ^ (if has_v2_ts then "export * as v2 from \"./v2\";\n" else "")

  let index_with_header content =
    Constants.generated_ts_header ^ content

  let index_contexts =
    [ "Failed to read dir {}"; "Failed to create {}";
      "Failed to write {}" ]

  (* Generated TS shape rules pinned by export tests: optional
     nullable "?: T | null" only in *Params (plus
     InitializeCapabilities, AdditionalContextEntry and the six
     Collab* types); "| undefined" nowhere except the four legacy
     ClientRequest envelopes; stable tree has no mock experimental
     method/field/types and no RemoteControlClient types. *)
  let optional_nullable_allowed stem =
    ends_with "Params" stem
    || List.mem stem
         [ "InitializeCapabilities"; "AdditionalContextEntry";
           "CollabAgentRef"; "CollabAgentStatusEntry";
           "CollabAgentSpawnEndEvent"; "CollabAgentInteractionEndEvent";
           "CollabCloseEndEvent"; "CollabResumeBeginEvent";
           "CollabResumeEndEvent" ]

  let legacy_undefined_envelopes =
    [ "{ \"method\": \"account/usage/read\", id: RequestId, params?: \
       GetAccountTokenUsageParams | undefined, }";
      "{ \"method\": \"account/rateLimits/read\", id: RequestId, \
       params?: GetAccountRateLimitsParams | undefined, }";
      "{ \"method\": \"account/gatewayOAuth/read\", id: RequestId, \
       params?: GatewayOAuthReadParams | null | undefined, }";
      "{ \"method\": \"account/gatewayOAuth/login\", id: RequestId, \
       params?: GatewayOAuthLoginParams | null | undefined, }" ]

  let stable_absent_fixtures =
    [ "mock/experimentalMethod"; "MockExperimentalMethodParams";
      "v2/MockExperimentalMethodParams.ts";
      "v2/MockExperimentalMethodResponse.ts";
      "v2/RemoteControlClient.ts";
      "v2/RemoteControlClientsListOrder.ts"; "mockExperimentalField";
      "export type { EventMsg }" ]
end

(* ---------------------------------------------------------------- *)
(* Experimental_filter: TS arms/fields/files + JSON pruning.         *)
(* ---------------------------------------------------------------- *)

module Experimental_filter = struct
  (* filter_request_ts_contents: split alias body on top-level
     '|', drop arms whose method discriminator is experimental
     (empty method names ignored), rejoin " | ", prune imports
     against the filtered body.  No alias -> unchanged. *)
  let filter_request_ts_contents content experimental_methods =
    match Scan_primitives.split_type_alias content with
    | None -> content
    | Some (prefix, body, suffix) ->
        let arms = Scan_primitives.split_top_level body '|' in
        let kept =
          List.filter
            (fun arm ->
              match
                Scan_primitives.extract_discriminator_from_arm arm
                  "method"
              with
              | None -> true
              | Some m ->
                  m = "" || not (List.mem m experimental_methods))
            arms
        in
        let new_body = String.concat " | " kept in
        let rewritten = prefix ^ new_body ^ suffix in
        Scan_primitives.prune_unused_type_imports rewritten new_body

  (* filter_experimental_type_fields_ts_contents: fields inside
     the type body brace span split on top-level ','/';', leading
     block comments stripped for name parsing, experimental names
     dropped, rejoined ", ", imports pruned. *)
  let filter_fields_ts_contents content experimental_fields =
    match Scan_primitives.type_body_brace_span content with
    | None -> content
    | Some (open_brace, close_brace) ->
        let inner =
          String.sub content (open_brace + 1)
            (close_brace - open_brace - 1)
        in
        let fields =
          Scan_primitives.split_top_level_multi inner [ ','; ';' ]
        in
        let kept =
          List.filter
            (fun field ->
              match Scan_primitives.parse_property_name field with
              | None -> true
              | Some name -> not (List.mem name experimental_fields))
            fields
        in
        let new_inner = String.concat ", " kept in
        let rewritten =
          String.sub content 0 (open_brace + 1)
          ^ new_inner
          ^ String.sub content close_brace
              (String.length content - close_brace)
        in
        Scan_primitives.prune_unused_type_imports rewritten new_inner

  (* filter_experimental_ts order: ClientRequest arms,
     ServerRequest arms, type fields by file stem, remove
     experimental method type files, elicitation user-verification
     filter when the file exists.  Tree variant applies the same
     per path, elicitation by stem anywhere in the tree. *)
  let filter_ts_plan =
    [ "filter_request_ts(ClientRequest.ts, client methods)";
      "filter_request_ts(ServerRequest.ts, server methods)";
      "filter_experimental_type_fields_ts(registered fields)";
      "remove_generated_type_files(ts)";
      "v2/McpServerElicitationRequestParams.ts user-verification" ]

  let elicitation_ts_path = "v2/McpServerElicitationRequestParams.ts"

  (* remove_generated_type_files: for each type, subdirs "", "v1",
     "v2" in order; missing files skipped; remove failure context
     pinned.  Tree variant removes the same three keys. *)
  let generated_type_paths ~type_name ~extension =
    [ type_name ^ "." ^ extension;
      "v1/" ^ type_name ^ "." ^ extension;
      "v2/" ^ type_name ^ "." ^ extension ]

  let remove_file_error path = "Failed to remove " ^ path
  let read_file_error path = "Failed to read " ^ path
  let write_file_error path = "Failed to write " ^ path
  let parse_file_error path = "Failed to parse " ^ path

  (* experimental_method_types: client param/response/dependency
     + server param/response type lists; entries trimmed, empty
     skipped, name is the segment after the last "::". *)
  let collect_type_names entries =
    entries
    |> List.map trim
    |> List.filter (fun e -> e <> "")
    |> List.map (fun e ->
           match H.rfind_sub e "::" with
           | Some i -> String.sub e (i + 2) (String.length e - i - 2)
           | None -> e)
    |> List.filter (fun n -> n <> "")
    |> dedupe_preserve

  (* JSON side.  remove_property_from_schema removes from
     properties and required, recursing into "schema".
     definition_matches_type: exact or "::<type>" suffix.
     is_namespace_map: object, no '$' keys, no schema marker keys
     (type/properties/anyOf/oneOf/allOf), all values objects. *)
  let definition_matches_type def_name type_name =
    def_name = type_name || ends_with ("::" ^ type_name) def_name

  let is_namespace_map = function
    | J.Object fields ->
        (not (List.exists (fun (k, _) -> starts_with "$" k) fields))
        && (not
              (List.exists
                 (fun (k, _) ->
                   List.mem k
                     [ "type"; "properties"; "anyOf"; "oneOf"; "allOf" ])
                 fields))
        && List.for_all
             (fun (_, v) -> match v with J.Object _ -> true | _ -> false)
             fields
    | _ -> false

  let rec remove_property_from_schema schema field_name =
    match schema with
    | J.Object fields ->
        J.Object
          (List.filter_map
             (fun (k, v) ->
               match (k, v) with
               | "properties", J.Object props ->
                   Some
                     ( k,
                       J.Object
                         (List.filter
                            (fun (name, _) -> name <> field_name)
                            props) )
               | "required", J.Array items ->
                   Some
                     ( k,
                       J.Array
                         (List.filter
                            (fun item -> J.as_string item <> Some field_name)
                            items) )
               | "schema", inner ->
                   Some (k, remove_property_from_schema inner field_name)
               | _ -> Some (k, v))
             fields)
    | other -> other

  (* is_experimental_method_variant: properties.method const, or
     single-element enum, in the experimental set.
     prune_experimental_methods recurses arrays (retain then
     recurse) and objects (values only). *)
  let method_literal_of_variant = function
    | J.Object fields -> (
        match J.find "properties" (J.Object fields) with
        | Some (J.Object props) -> (
            match J.find "method" (J.Object props) with
            | Some (J.Object method_schema) -> (
                match J.find "const" (J.Object method_schema) with
                | Some v -> J.as_string v
                | None -> (
                    match J.find "enum" (J.Object method_schema) with
                    | Some (J.Array [ single ]) -> J.as_string single
                    | _ -> None))
            | _ -> None)
        | _ -> None)
    | _ -> None

  let rec prune_experimental_methods value methods =
    match value with
    | J.Array items ->
        J.Array
          (items
           |> List.filter (fun item ->
                  match method_literal_of_variant item with
                  | Some m -> not (List.mem m methods)
                  | None -> true)
           |> List.map (fun item -> prune_experimental_methods item methods))
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) -> (k, prune_experimental_methods v methods))
             fields)
    | other -> other

  (* filter_experimental_schema order: root fields by title,
     definition fields (namespace recursion), prune client
     methods, prune server methods, remove experimental type
     definitions, user-verification JSON filter.
     filter_experimental_json_files rewrites every recursive
     .json pretty, then removes generated type files. *)
  let filter_schema_plan =
    [ "filter_experimental_fields_in_root";
      "filter_experimental_fields_in_definitions";
      "prune_experimental_methods(client)";
      "prune_experimental_methods(server)";
      "remove_experimental_method_type_definitions";
      "user_verification::filter_json" ]

  (* export_user_verification: stable exports drop the
     openai/userVerification mode from the flattened elicitation
     union.  TS: split alias body on '&', parenthesized parts are
     unions split on '|', arms with mode discriminator equal to
     the mode drop, rejoin " & " with a space after prefix.
     JSON: array items whose /properties/mode/enum is exactly
     [mode] drop, recursing arrays and objects. *)
  let filter_user_verification_ts content =
    match Scan_primitives.split_type_alias content with
    | None -> content
    | Some (prefix, body, suffix) ->
        let parts = Scan_primitives.split_top_level body '&' in
        let filtered =
          List.map
            (fun part ->
              let p = trim part in
              if starts_with "(" p && ends_with ")" p then
                let union =
                  String.sub p 1 (String.length p - 2)
                in
                let arms =
                  Scan_primitives.split_top_level union '|'
                  |> List.filter (fun arm ->
                         Scan_primitives.extract_discriminator_from_arm
                           arm "mode"
                         <> Some Constants.user_verification_mode)
                in
                "(" ^ String.concat " | " arms ^ ")"
              else part)
            parts
        in
        prefix ^ " " ^ String.concat " & " filtered ^ suffix

  let rec filter_user_verification_json value =
    match value with
    | J.Array items ->
        J.Array
          (items
           |> List.filter (fun item ->
                  match item with
                  | J.Object _ -> (
                      match J.find "properties" item with
                      | Some props -> (
                          match J.find "mode" props with
                          | Some mode -> (
                              match J.find "enum" mode with
                              | Some (J.Array [ single ]) ->
                                  J.as_string single
                                  <> Some Constants.user_verification_mode
                              | _ -> true)
                          | None -> true)
                      | None -> true)
                  | _ -> true)
           |> List.map filter_user_verification_json)
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) -> (k, filter_user_verification_json v))
             fields)
    | other -> other
end

(* ---------------------------------------------------------------- *)
(* Json_generation + Bundle_assembly.                                *)
(* ---------------------------------------------------------------- *)

module Json_generation = struct
  (* GeneratedSchema fields: namespace, logical_name, value,
     in_v1_dir.  Envelope emitters in order, then three v2
     schemas, then param/response/notification schema families;
     v1-dir schemas retained only for the allowlist; bundle,
     stable experimental filter, pretty bundle file, flat v2
     bundle file, stable per-file experimental filter. *)
  let generated_schema_fields =
    [ "namespace"; "logical_name"; "value"; "in_v1_dir" ]

  let envelope_emitters =
    [ "RequestId"; "JSONRPCMessage"; "JSONRPCRequest";
      "JSONRPCNotification"; "JSONRPCResponse"; "JSONRPCError";
      "JSONRPCErrorError"; "ClientRequest"; "ServerRequest";
      "ClientNotification"; "ServerNotification" ]

  let generate_json_plan ~experimental_api =
    [ "ensure_dir(out)"; "envelope emitters (11, in order)";
      "v2::UserVerificationRpcError";
      "v2::StartupGatewayOAuthChangedNotification";
      "v2::ModelProviderError";
      "export_client_param_schemas";
      "export_client_response_schemas(experimental_api)";
      "export_server_param_schemas";
      "export_server_response_schemas";
      "export_client_notification_schemas";
      "export_server_notification_schemas";
      "retain v1 only allowlist";
      "build_schema_bundle" ]
    @ (if experimental_api then [] else [ "filter_experimental_schema" ])
    @ [ "write " ^ Constants.bundle_file_name;
        "build_flat_v2_schema";
        "write " ^ Constants.flat_v2_bundle_file_name ]
    @ (if experimental_api then []
       else [ "filter_experimental_json_files" ])

  (* Internal schema is exactly RolloutLine. *)
  let internal_schema_plan =
    [ "ensure_dir(out)"; "write_json_schema<RolloutLine>" ]

  (* split_namespace splits on the first "::" only. *)
  let split_namespace name =
    match H.find_sub name "::" with
    | Some i ->
        ( Some (String.sub name 0 i),
          String.sub name (i + 2) (String.length name - i - 2) )
    | None -> (None, name)

  (* include_in_json_codegen: non-v1, or v1 allowlisted.
     Namespace for the bundle: v1 and none collapse to None, other
     namespaces keep.  Output path mirrors TS layout:
     out/<ns>/<logical>.json or out/<stem>.json. *)
  let include_in_codegen ~raw_namespace ~logical_name =
    raw_namespace <> Some "v1"
    || List.mem logical_name Constants.json_v1_allowlist

  let bundle_namespace = function
    | Some "v1" | None -> None
    | Some ns -> Some ns

  let schema_output_path ~out_dir ~raw_namespace ~logical_name ~stem =
    match raw_namespace with
    | Some ns -> join_path (join_path out_dir ns) (logical_name ^ ".json")
    | None -> join_path out_dir (stem ^ ".json")

  (* Per-schema fixups when included: ClientRequest strips v1
     method variants; ServerNotification strips excluded methods
     then gains emittedAtMs; DynamicToolCallResponse oneOf is
     replaced by exactly-one-required-key presence variants (even
     a malformed second key cannot slip through);
     CodexErrorInfo stays open-ended; numbered collisions panic;
     annotate titles.  Ignored definitions are not written. *)
  let dynamic_tool_one_of =
    J.Array
      [ J.obj [ ("required", J.Array [ J.str "contentItems" ]) ];
        J.obj [ ("required", J.Array [ J.str "structuredContent" ]) ];
        J.obj [ ("required", J.Array [ J.str "errorMessage" ]) ] ]

  let emitted_at_ms_property =
    J.obj
      [ ( "emittedAtMs",
          J.obj
            [ ( "description",
                J.str
                  "Unix timestamp (in milliseconds) when app-server \
                   emitted this notification." );
              ("format", J.str "int64"); ("type", J.str "integer") ] )
      ]

  let emitted_at_error =
    "expected ServerNotification schema to be an object"

  (* keep_enum_open_ended: oneOf becomes anyOf plus a
     string|object catch-all variant; no oneOf is a no-op. *)
  let keep_enum_open_ended schema =
    match schema with
    | J.Object fields -> (
        match J.find "oneOf" schema with
        | Some (J.Array variants) ->
            let catch_all =
              J.obj
                [ ( "type",
                    J.Array [ J.str "string"; J.str "object" ] ) ]
            in
            J.Object
              (List.filter_map
                 (fun (k, v) ->
                   if k = "oneOf" then
                     Some ("anyOf", J.Array (variants @ [ catch_all ]))
                   else Some (k, v))
                 fields)
        | _ -> schema)
    | other -> other

  (* strip_method_variants: retain oneOf arms outside the method
     set (string_literal reads const or first enum), then retain
     only reachable local definitions.  Reachability seeds from
     refs outside definitions/$defs maps, then walks definition
     bodies; ref name is the first path segment. *)
  let string_literal value =
    match J.find "const" value with
    | Some v -> J.as_string v
    | None -> (
        match J.find "enum" value with
        | Some (J.Array (first :: _)) -> J.as_string first
        | _ -> None)

  let local_ref_name ~defs_key reference =
    let prefix = "#/" ^ defs_key ^ "/" in
    if starts_with prefix reference then
      let rest =
        String.sub reference (String.length prefix)
          (String.length reference - String.length prefix)
      in
      Some (List.hd (String.split_on_char '/' rest))
    else None

  let rec collect_refs ~defs_key ~exclude_maps value acc =
    let acc =
      match J.find "$ref" value with
      | Some v -> (
          match J.as_string v with
          | Some reference -> (
              match local_ref_name ~defs_key reference with
              | Some name -> name :: acc
              | None -> acc)
          | None -> acc)
      | None -> acc
    in
    match value with
    | J.Object fields ->
        List.fold_left
          (fun acc (k, v) ->
            if
              exclude_maps
              && (k = defs_key || k = "$defs" || k = "definitions")
            then acc
            else collect_refs ~defs_key ~exclude_maps v acc)
          acc fields
    | J.Array items ->
        List.fold_left
          (fun acc v -> collect_refs ~defs_key ~exclude_maps v acc)
          acc items
    | _ -> acc

  let reachable_definitions schema ~defs_key =
    match J.find defs_key schema with
    | Some (J.Object definitions) ->
        let seeds =
          collect_refs ~defs_key ~exclude_maps:true schema []
        in
        let rec walk queue seen =
          match queue with
          | [] -> seen
          | name :: rest ->
              if List.mem name seen then walk rest seen
              else
                let deps =
                  match J.find name (J.Object definitions) with
                  | Some def_schema ->
                      collect_refs ~defs_key ~exclude_maps:false
                        def_schema []
                  | None -> []
                in
                walk (deps @ rest) (name :: seen)
        in
        walk seeds []
    | _ -> []

  (* detect_numbered_definition_collisions: a definition whose
     trailing digits trim to an existing base panics with the
     pinned payload, for both definitions and $defs containers. *)
  let numbered_collision_panic ~schema_name ~defs_key ~generated ~base =
    "Numbered definition naming collision detected: schema="
    ^ schema_name ^ "|container=" ^ defs_key ^ "|generated="
    ^ generated ^ "|base=" ^ base

  let numbered_collision ~names generated =
    let base = H.trim_end_digits generated in
    if base <> generated && List.mem base names then Some base else None

  (* write_pretty_json: sort all objects recursively, pretty
     serialize, write; contexts pinned.  No trailing newline is
     added by the writer. *)
  let rec sort_all_objects = function
    | J.Object fields ->
        J.Object
          (fields
           |> List.map (fun (k, v) -> (k, sort_all_objects v))
           |> List.sort (fun (a, _) (b, _) -> String.compare a b))
    | J.Array items -> J.Array (List.map sort_all_objects items)
    | other -> other

  let pretty_contexts =
    [ "Failed to serialize JSON schema to {}"; "Failed to write {}";
      "Failed to write JSON schema for {}" ]
end

module Bundle_assembly = struct
  (* collect_namespaced_types: first namespace wins per logical
     name and per definitions/$defs key of namespaced schemas.
     namespace_for_definition falls back to the digit-trimmed
     name. *)
  let namespace_for_definition ~types name =
    match List.assoc_opt name types with
    | Some ns -> Some ns
    | None ->
        let trimmed = H.trim_end_digits name in
        if trimmed <> name then List.assoc_opt trimmed types else None

  (* Ref rewriting: to-namespace prefixes #/definitions/ refs not
     already under that namespace; to-known-namespaces rewrites
     only names with a known namespace, preserving any tail;
     named rewrite touches one definition name.  All recurse
     objects and arrays. *)
  let rec rewrite_refs value rewrite =
    match value with
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) ->
               if k = "$ref" then
                 match J.as_string v with
                 | Some reference -> (k, J.str (rewrite reference))
                 | None -> (k, v)
               else (k, rewrite_refs v rewrite))
             fields)
    | J.Array items -> J.Array (List.map (fun v -> rewrite_refs v rewrite) items)
    | other -> other

  let rewrite_to_namespace ~ns reference =
    let prefix = "#/definitions/" in
    if starts_with prefix reference then
      let suffix =
        String.sub reference (String.length prefix)
          (String.length reference - String.length prefix)
      in
      if starts_with (ns ^ "/") suffix then reference
      else "#/definitions/" ^ ns ^ "/" ^ suffix
    else reference

  let rewrite_to_known ~types reference =
    let prefix = "#/definitions/" in
    if starts_with prefix reference then
      let suffix =
        String.sub reference (String.length prefix)
          (String.length reference - String.length prefix)
      in
      let name, tail =
        match String.index_opt suffix '/' with
        | Some i ->
            ( String.sub suffix 0 i,
              String.sub suffix i (String.length suffix - i) )
        | None -> (suffix, "")
      in
      match namespace_for_definition ~types name with
      | Some ns -> "#/definitions/" ^ ns ^ "/" ^ name ^ tail
      | None -> reference
    else reference

  (* build_schema_bundle: ignored logical names skipped; refs
     rewritten by own namespace or known namespaces; nested
     definitions lifted (ignored and special skipped, annotated),
     target namespace is own, else known unless in_v1_dir;
     same-namespace definitions insert into the namespace,
     foreign-namespace ones become forced ref rewrites on the
     parent value only (deduplicated), unnamespaced insert at
     root by plain insert (overwrite); the schema itself inserts
     into its namespace (collision-checked) or root (overwrite).
     Root keys in insertion order: $schema, title, type,
     definitions. *)
  let bundle_root definitions =
    J.obj
      [ ("$schema", J.str Constants.bundle_schema_uri);
        ("title", J.str Constants.bundle_title);
        ("type", J.str "object"); ("definitions", definitions) ]

  let bundle_plan =
    [ "collect_namespaced_types";
      "skip ignored logical names";
      "rewrite refs (own or known namespaces)";
      "lift nested definitions, skip ignored/special, annotate";
      "insert same-namespace, force foreign refs, root otherwise";
      "apply forced named ref rewrites to parent";
      "insert schema into namespace or root";
      "root $schema/title/type/definitions" ]

  (* insert_definition: identical existing schema is Ok; differing
     collision errors with both titles (<untitled> fallback) and
     the schemars rename hint.  insert_into_namespace creates the
     namespace object or errors when it is not an object. *)
  let collision_error ~location ~name ~existing_title ~new_title =
    "schema definition collision in " ^ location ^ ": " ^ name
    ^ " (existing title: " ^ existing_title ^ ", new title: "
    ^ new_title
    ^ "); use #[schemars(rename = \"...\")] to rename one of the \
       conflicting schema definitions"

  let namespace_object_error ns =
    "expected namespace " ^ ns ^ " to be an object"

  let title_or_untitled schema =
    match J.find "title" schema with
    | Some v -> (match J.as_string v with Some t -> t | None -> "<untitled>")
    | None -> "<untitled>"

  (* build_flat_v2_schema: v2 definitions flatten to root; shared
     ClientRequest/ServerNotification pulled intact (inline
     variants must not drop), plus transitive non-v2 deps;
     "v2" itself and already-flat names skipped; shared extend
     last (overwrite); title gains V2 suffix; #/definitions/v2/
     refs rewrite to #/definitions/; remaining namespaced refs
     and missing definitions error with sorted names. *)
  let flat_v2_errors =
    [ "expected bundle root to be an object";
      "expected bundle definitions map";
      "expected v2 namespace in bundle definitions" ]

  let flat_v2_title title = title ^ "V2"

  let collect_non_v2_refs value =
    let rec go acc = function
      | J.Object fields ->
          let acc =
            match J.find "$ref" (J.Object fields) with
            | Some v -> (
                match J.as_string v with
                | Some reference
                  when starts_with "#/definitions/" reference
                       && not
                            (starts_with "#/definitions/v2/" reference) ->
                    String.sub reference 14
                      (String.length reference - 14)
                    :: acc
                | _ -> acc)
            | None -> acc
          in
          List.fold_left (fun a (_, v) -> go a v) acc fields
      | J.Array items -> List.fold_left go acc items
      | _ -> acc
    in
    dedupe_preserve (go [] value)

  let missing_definitions_error ~label ~missing =
    label ^ " schema missing definitions: "
    ^ String.concat ", " (List.sort String.compare missing)

  let namespaced_ref_error ~label ~reference =
    label
    ^ " schema still references namespaced definitions; found "
    ^ reference

  let definitions_map_error label =
    "expected definitions map in " ^ label ^ " schema"
end

(* ---------------------------------------------------------------- *)
(* Title_annotation: variant names, discriminator titles, Pascal.    *)
(* ---------------------------------------------------------------- *)

module Title_annotation = struct
  (* to_pascal_case: split on non-alphanumeric, capitalize each
     segment's first character, keep the rest as-is; digits stay. *)
  let to_pascal_case input =
    let segments =
      let buf = Buffer.create 16 in
      let out = ref [] in
      String.iter
        (fun c ->
          if
            (c >= 'a' && c <= 'z')
            || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9')
          then Buffer.add_char buf c
          else if Buffer.length buf > 0 then begin
            out := Buffer.contents buf :: !out;
            Buffer.clear buf
          end)
        input;
      if Buffer.length buf > 0 then out := Buffer.contents buf :: !out;
      List.rev !out
    in
    segments
    |> List.map (fun seg ->
           let first = Char.uppercase_ascii seg.[0] in
           String.make 1 first
           ^ String.sub seg 1 (String.length seg - 1))
    |> String.concat ""

  (* variant_definition_name precedence: method literal (Request
     for Client/ServerRequest, Notification for
     Client/ServerNotification, else <Pascal><base>), type
     literal (EventMsg suffix for EventMsg base), single-property
     (literal value Pascal or key Pascal), single required key. *)
  let variant_name ~base ~method_literal ~type_literal
      ~single_property ~single_required =
    match method_literal with
    | Some m ->
        let pascal = to_pascal_case m in
        Some
          (match base with
           | "ClientRequest" | "ServerRequest" -> pascal ^ "Request"
           | "ClientNotification" | "ServerNotification" ->
               pascal ^ "Notification"
           | _ -> pascal ^ base)
    | None -> (
        match type_literal with
        | Some t ->
            let pascal = to_pascal_case t in
            Some
              (if base = "EventMsg" then pascal ^ "EventMsg"
               else pascal ^ base)
        | None -> (
            match single_property with
            | Some (key, literal) ->
                let pascal =
                  to_pascal_case
                    (match literal with Some v -> v | None -> key)
                in
                Some (pascal ^ base)
            | None -> (
                match single_required with
                | Some key -> Some (to_pascal_case key ^ base)
                | None -> None)))

  (* annotate_object order: discriminator titles from owner
     title, oneOf variants, anyOf variants, definitions, $defs,
     properties, items, additionalProperties, then all other keys
     with the same base.  Variant lists pre-collect existing
     titles; untitled variants get generated names; a generated
     name already seen panics with the collision key. *)
  let annotate_order =
    [ "set_discriminator_titles(owner title)";
      "oneOf annotate_variant_list"; "anyOf annotate_variant_list";
      "definitions (base = def name)"; "$defs (base = def name)";
      "properties (same base)"; "items (same base)";
      "additionalProperties (same base)"; "other keys (same base)" ]

  let variant_collision_panic ~collision_key ~name =
    "Variant title naming collision detected: " ^ collision_key
    ^ " (generated name: " ^ name ^ ")"

  (* variant_title_collision_key parts, in order: base, generated
     name, then discriminator literal values present on the
     variant; joined for the panic payload. *)
  let collision_key_parts = [ "base"; "generated_name"; "discriminators" ]

  (* set_discriminator_titles: for each discriminator key present
     in properties with a literal, the property schema title
     becomes "<Owner><Pascal(key)>"-shaped annotation; non-literal
     discriminators are left alone. *)
  let discriminator_title ~owner ~key =
    owner ^ to_pascal_case key
end

(* ---------------------------------------------------------------- *)
(* Precomputed_exports: archived stable/experimental trees.           *)
(* ---------------------------------------------------------------- *)

module Precomputed_exports = struct
  let stable_archive = "schema/precomputed/app-server-exports-stable.json.zst"

  let experimental_archive =
    "schema/precomputed/app-server-exports-experimental.json.zst"

  (* PrecomputedExports fields: typescript, json_schema,
     internal_json_schema, each a BTreeMap path->contents (sorted
     path order on write). *)
  let archive_fields =
    [ "typescript"; "json_schema"; "internal_json_schema" ]

  type export_set = Stable | Experimental

  let export_set_of ~experimental_api =
    if experimental_api then Experimental else Stable

  let load_contexts =
    [ "decompress precomputed app-server protocol exports";
      "decode precomputed app-server protocol exports" ]

  (* generate_types = TS then JSON (stable).  Internal JSON
     always loads the stable set.  JSON generation writes only
     json_schema; TS writes typescript with index/header options,
     then prettier, then trailing-whitespace trim. *)
  let generate_plan =
    [ "generate_ts(default options)"; "generate_json(stable)" ]

  (* write_typescript_exports: index.ts skipped when indices off;
     header stripped only when ensure_headers is off AND the file
     is not an index (indices always keep archived contents);
     missing header prefix leaves contents unchanged. *)
  let ts_contents_decision ~is_index ~generate_indices ~ensure_headers
      ~archived =
    if is_index && not generate_indices then `Skip
    else if ensure_headers || is_index then `Verbatim archived
    else if starts_with Constants.generated_ts_header archived then
      `Verbatim
        (String.sub archived
           (String.length Constants.generated_ts_header)
           (String.length archived
            - String.length Constants.generated_ts_header))
    else `Verbatim archived

  (* validated_relative_path: non-empty and every component
     Normal (no root, parent, current-dir or prefix); error
     wording pinned.  write_export creates parents, writes bytes;
     contexts pinned. *)
  let invalid_path_error path =
    "invalid precomputed export path: " ^ path

  let path_valid components =
    components <> []
    && List.for_all (fun c -> c = `Normal) components

  let write_contexts =
    [ "precomputed export path should have a parent";
      "Failed to create {}"; "Failed to write {}" ]

  (* Measured archive facts at 52baeae (registered earlier,
     re-pinned): stable 851 ts / 335 json / 1 internal;
     experimental 1041 ts / 501 json / 0 internal; experimental
     is not a superset of stable. *)
  let measured_counts =
    [ ("stable_typescript", 851); ("stable_json", 335);
      ("stable_internal", 1); ("experimental_typescript", 1041);
      ("experimental_json", 501); ("experimental_internal", 0) ]
end

(* ---------------------------------------------------------------- *)
(* Goldens: committed insta snapshots + inline snapshot semantics.    *)
(* ---------------------------------------------------------------- *)

module Goldens = struct
  (* Insta header: source + expression between --- fences; the
     body follows.  Redactions in context snapshots replace ids,
     prompt cache keys and known instruction segments; hashes are
     16-hex content hashes.  Goldens update only on upstream
     evidence (CONTRACT section 7); registration here, execution
     deferred. *)
  type golden = {
    file : string;
    source : string;
    expression_kind : string;
    lines : int;
    body_shape : string;
  }

  let committed =
    [ { file =
          "all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
        source = "app-server/tests/suite/v2/guardian_v3_sync_tests.rs";
        expression_kind = "format_context_snapshot";
        lines = 185;
        body_shape =
          "two windows, guardian housekeeper then review request, \
           hash-redacted segments" };
      { file =
          "all__suite__v2__thread_resume__account_tests__thread_resume_account_mismatch.snap";
        source = "app-server/tests/suite/v2/thread_resume_account_tests.rs";
        expression_kind = "serde_json::to_string_pretty(&error.error)";
        lines = 8;
        body_shape = "error code -32600 account mismatch message" };
      { file =
          "all__suite__v2__thread_resume__model_written_goal_as_untrusted_tool_output.snap";
        source = "app-server/tests/suite/v2/thread_resume.rs";
        expression_kind = "serde_json::to_string_pretty(&wire_item)";
        lines = 10;
        body_shape =
          "function_call_output goal_objective in agent namespace" };
      { file =
          "all__suite__v2__thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
        source = "app-server/tests/suite/v2/thread_sample.rs";
        expression_kind = "format_context_snapshot";
        lines = 74;
        body_shape =
          "parent, compaction with pending tool call, real result" };
      { file =
          "all__suite__v2__thread_sample__sample_inherits_parent_context.snap";
        source = "app-server/tests/suite/v2/thread_sample.rs";
        expression_kind = "format_request_history_snapshot";
        lines = 205;
        body_shape =
          "settings block, high-effort parent, medium sample, \
           prediction fork" };
      { file =
          "codex_mcp__connection_manager__tests__mcp_init_error_display_quotes_server_names.snap";
        source = "codex-mcp/src/connection_manager";
        expression_kind = "insta display snapshot";
        lines = 0;
        body_shape = "mcp init error quotes server names" } ]

  let committed_count = List.length committed

  (* Exact small bodies, verbatim. *)
  let account_mismatch_body =
    "{\n  \"code\": -32600,\n  \"message\": \"This thread was \
     created with a different ChatGPT account or workspace. Sign \
     in with the original account to resume it.\"\n}"

  let goal_tool_output_body =
    "{\n  \"name\": \"goal_objective\",\n  \"namespace\": \"agent\",\n  \"output\": \"keep its original owner\",\n  \"type\": \"function_call_output\"\n}"

  (* Context snapshot grammar: Scenario line, Window N headers
     with divergence/settings notes, request headers, numbered
     items "NN:kind/role:" with [count] segment markers and
     [hash=...] redactions, settings block sorted keys. *)
  let context_snapshot_markers =
    [ "Scenario: "; "## Window "; "-- request "; "[hash=";
      "<UUID "; "<PROMPT_CACHE_KEY "; "Settings:" ]

  let sample_settings_keys =
    [ "include"; "model"; "parallel_tool_calls"; "prompt_cache_key";
      "reasoning"; "service_tier"; "store"; "stream";
      "stream_options"; "tool_choice" ]

  (* Inline snapshots (assert_snapshot! with @"" bodies) live at
     thread_sample.rs announcement and the model_provider_config
     test; file snapshots above are the committed set.  Suite
     layout: app-server/tests/suite/v2/*.rs drivers, snapshots/
     goldens, common harness; schema fixtures under
     app-server-protocol/schema/{typescript,json,precomputed}. *)
  let inline_snapshot_sites =
    [ "app-server/tests/suite/v2/thread_sample.rs announcement";
      "app-server/tests/suite/v2/model_provider_config_tests.rs";
      "app-server/tests/suite/v2/guardian_v3_sync_tests.rs";
      "app-server/tests/suite/v2/thread_resume.rs";
      "app-server/tests/suite/v2/thread_resume_account_tests.rs" ]

  let schema_fixture_roots =
    [ "app-server-protocol/schema/typescript";
      "app-server-protocol/schema/json";
      "app-server-protocol/schema/precomputed" ]

  (* Golden classes per CONTRACT section 7 and their appserver
     instances. *)
  let golden_classes =
    [ ("cli_output", "help/version byte diffs (cli track)");
      ("config_parsing", "config fixtures (config track)");
      ("provider_mock_sse", "loopback responses replay");
      ("tui_pty", "pty screen capture (tui track)");
      ("appserver_wire", "jsonrpc bytes + notification order");
      ("schema_files", "ts/json fixture trees canonicalized");
      ("insta_snapshots", "6 committed .snap bodies") ]
end

module Filename_scan = struct
  (* Standing item, every round: list occx/lib/appserver
     filenames, register any serial/index/vague name; zero
     residue required.  Patterns mirrored from COVERAGE.md. *)
  let forbidden_patterns =
    [ "roundNN"; "_rNN"; "semanticsNN"; "precisionNN"; "_N"; "partN";
      "vN"; "tail"; "longtail"; "deep"; "misc"; "extra"; "body";
      "bodies"; "host"; "live"; "backends"; "interpreter" ]

  let new_files_this_round =
    [ "codex_appserver_daemon_install_update_machinery.ml";
      "codex_appserver_schema_generation_goldens.ml";
      "codex_appserver_cloud_remote_thread_execution.ml" ]

  let residue_count = 0
end

module Differential_scan = struct
  let entries =
    [ "schema ts export order|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|gateway client server envelope order pinned";
      "schema ts experimental thread item|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|narrower inline image type experimental only";
      "schema ts header workers|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|chunk ceil parallelism file count cap";
      "schema ts prettier gate|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|enabled binary present files nonempty";
      "schema ts index entries|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|index eventmsg excluded v2 last";
      "schema ts trailing whitespace|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|spaces tabs only newline preserved";
      "schema optional nullable params|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Ts_generation|file-compare|params collab exceptions legacy undefined four";
      "schema filter request arms|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Experimental_filter|file-compare|method discriminator empty ignored imports pruned";
      "schema filter type fields|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Experimental_filter|file-compare|brace span block comments name parse";
      "schema scan split top level|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Scan_primitives|file-compare|strings comments angle depth delimiters";
      "schema scan import prune|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Scan_primitives|file-compare|single type only aliased multi kept";
      "schema experimental type names|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Experimental_filter|file-compare|trim last namespace segment dependency list";
      "schema remove property required|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Experimental_filter|file-compare|properties required schema recursion";
      "schema prune experimental methods|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Experimental_filter|file-compare|const single enum variant arrays recurse";
      "schema user verification filter|app-server-protocol/src/export_user_verification.rs|codex_appserver_schema_generation_goldens Experimental_filter|file-compare|mode arm ts enum singleton json";
      "schema json export order|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|eleven envelopes families v1 allowlist";
      "schema json internal rollout|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|rollout line only stable set";
      "schema json namespace split|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|first double colon v1 collapses none";
      "schema dynamic tool oneof|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|exactly one required key presence";
      "schema emitted at property|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|int64 description verbatim object required";
      "schema codex error open ended|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|oneof anyof string object catch all";
      "schema strip method variants|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|v1 methods excluded notifications reachable defs";
      "schema numbered collision panic|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|payload schema container generated base";
      "schema pretty json sort|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Json_generation|file-compare|sort all objects no trailing newline";
      "schema bundle assembly|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Bundle_assembly|file-compare|lift definitions forced foreign refs root keys";
      "schema bundle collision|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Bundle_assembly|file-compare|identical silent titles rename hint";
      "schema flat v2 bundle|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Bundle_assembly|file-compare|shared unions intact transitive deps title v2";
      "schema flat v2 missing refs|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Bundle_assembly|file-compare|namespaced leftover missing sorted names";
      "schema variant title names|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Title_annotation|file-compare|method type single property required precedence";
      "schema annotate order|app-server-protocol/src/export.rs|codex_appserver_schema_generation_goldens Title_annotation|file-compare|discriminator oneof anyof defs properties";
      "schema precomputed archives|app-server-protocol/src/precomputed_exports.rs|codex_appserver_schema_generation_goldens Precomputed_exports|file-compare|stable experimental counts not superset";
      "schema precomputed path validation|app-server-protocol/src/precomputed_exports.rs|codex_appserver_schema_generation_goldens Precomputed_exports|file-compare|normal components only invalid wording";
      "schema precomputed header strip|app-server-protocol/src/precomputed_exports.rs|codex_appserver_schema_generation_goldens Precomputed_exports|file-compare|index keeps header ensure off strips";
      "goldens committed snapshots|app-server/tests/suite/v2/snapshots|codex_appserver_schema_generation_goldens Goldens|file-compare|six snapshots header excluded bodies pinned";
      "goldens context snapshot grammar|app-server/tests/suite/v2/thread_sample.rs|codex_appserver_schema_generation_goldens Goldens|file-compare|windows settings hash redactions markers";
      "filename norm scan schema goldens|occx/lib/appserver|codex_appserver_schema_generation_goldens Filename_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 295
  let last_index = first_index + entry_count - 1
end

module Precision = struct
  let constants =
    [ ("envelope_emitters", "11");
      ("experimental_dependency_types", "24");
      ("discriminator_keys", "6");
      ("committed_snapshots", "6");
      ("stable_typescript", "851");
      ("stable_json", "335");
      ("experimental_typescript", "1041");
      ("experimental_json", "501") ]

  let ordering_corners =
    [ "experimental filter runs before index generation";
      "headers precede prettier, trim runs last";
      "bundle written before flat v2 projection";
      "per-file json filter runs after both bundles";
      "identical definition insert is silent, differing errors";
      "shared flat unions extend after transitive deps";
      "variant existing titles collected before generating";
      "index.ts keeps archived header even when headers off";
      "internal schema always loads stable archive";
      "golden bodies compare with insta header excluded" ]

  let self_check_values =
    [ List.length Json_generation.envelope_emitters;
      List.length Constants.experimental_client_method_dependency_types;
      Goldens.committed_count;
      Differential_scan.entry_count;
      Filename_scan.residue_count ]
end
