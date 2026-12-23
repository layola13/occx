(* Protocol round 13, part 5/5: crate goldens + precision corners (T2 protocol, 2026-12-23;
   transcription only; see codex_schema_generator_facade.ml facade
   header for the full round-13 upstream source note).

   Upstream source for this part: export.rs / experimental_api.rs unit tests as
   verdict functions (crate goldens), and precision
   corners: serde_json strict parser/pretty formatter,
   Ryu shortest float rendering, ECMA-262 Number/string
   semantics, zstd frame/window/dictionary/block tables
   (sections 7-8 below). *)

(* File-size split (2026-12-23, user rule: no source file
   over 2000 lines): the original 6,513-line
   codex_schema_generator_facade.ml is split at its section boundaries
   into five codex_schema_generator_*.ml modules, code moved
   verbatim with no semantic change. Later parts [open]
   earlier parts (sequential dependency, as in the original
   single file); codex_schema_generator_facade.ml remains as a facade
   re-exporting all five parts via [include], so existing
   references to Codex_schema_generator_facade are unchanged. *)

open Codex_experimental_api_registry
open Codex_app_server_export_generator
open Codex_python_sdk_artifact_generator
open Codex_schema_codecs_precomputed

(* ============================================================
   7. Crate goldens: export.rs tests + experimental_api tests

   Verdict functions over trees/contents; NOT executed.
   Round 12 registered precomputed/schema-fixtures/
   user-verification goldens; these are the remaining
   app-server-protocol crate tests. *)

type golden_verdict = (unit, string) result

let golden_assert cond message =
  if cond then Ok () else Error message

let golden_assert_eq_string actual expected label =
  if actual = expected then Ok ()
  else
    Error
      (Printf.sprintf "%s: left %S right %S" label actual expected)

(* generated_ts_optional_nullable_fields_only_in_params:
   the full scanner. Legacy envelopes are removed from
   ClientRequest.ts before scanning; "| undefined" anywhere
   else is an offender; "?: T | null" outside *Params (and
   the allowlisted stems / legacy field sites) is an
   offender with path:line: snippet. *)
let legacy_client_request_envelopes =
  [ "{ \"method\": \"account/usage/read\", id: RequestId, \
     params?: GetAccountTokenUsageParams | undefined, }";
    "{ \"method\": \"account/rateLimits/read\", id: RequestId, \
     params?: GetAccountRateLimitsParams | undefined, }";
    "{ \"method\": \"account/gatewayOAuth/read\", id: RequestId, \
     params?: GatewayOAuthReadParams | null | undefined, }";
    "{ \"method\": \"account/gatewayOAuth/login\", id: RequestId, \
     params?: GatewayOAuthLoginParams | null | undefined, }" ]

let optional_nullable_allow_stems =
  [ "InitializeCapabilities"; "AdditionalContextEntry";
    "CollabAgentRef"; "CollabAgentStatusEntry";
    "CollabAgentSpawnEndEvent"; "CollabAgentInteractionEndEvent";
    "CollabCloseEndEvent"; "CollabResumeBeginEvent";
    "CollabResumeEndEvent" ]

let legacy_optional_nullable_sites =
  [ ("v2/FsGetMetadataResponse.ts", "sizeBytes?");
    ("v2/SiteReceipt.ts", "schedule_suggestion?");
    ("v2/SiteReceipt.ts", "has_mcp?");
    ("v2/SitePublication.ts", "has_mcp?");
    ("v2/GetAccountTokenUsageResponse.ts", "threadUsage?");
    ("v2/ThreadUsage.ts", "nativeUsageUsdMicros?");
    ("v2/ThreadItem.ts", "startedAtMs?");
    ("v2/ThreadItem.ts", "completedAtMs?");
    ("v2/ThreadItem.ts", "pathUri?");
    ("ImageGenerationItem.ts", "savedPathUri?");
    ("v2/ThreadTurnMetadataGeneratedImage.ts", "savedPathUri?");
    ("ImageGenerationInputImage.ts", "pathUri?");
    ("v2/ThreadResumeResponse.ts", "itemsRevision?");
    ("v2/ThreadTurnsListResponse.ts", "itemsRevision?");
    ("v2/McpServerOauthLoginCompletedNotification.ts", "loginId?");
    ("v2/McpServerStatusUpdatedNotification.ts", "durationMs?");
    ("v2/FileUpdateChange.ts", "pathUri?");
    ("v2/PatchChangeKind.ts", "movePathUri?");
    ("v2/McpServerStatus.ts", "environmentId?");
    ("v2/McpServerStatus.ts", "httpUrl?");
    ("v2/ProcessExitedNotification.ts", "outputDrainTimedOut?");
    ("v2/MisalignmentErrorDetails.ts", "reviewTarget?");
    ("v2/ItemCompletedNotification.ts", "contentTokenCount?") ]

let scan_optional_nullable_offenders path contents =
  let stem = file_stem path in
  let allow =
    ends_with "Params" stem
    || List.mem stem optional_nullable_allow_stems
  in
  let offenders = ref [] in
  let search_start = ref 0 in
  let rec loop () =
    match find_sub_from contents "| null" !search_start with
    | None -> ()
    | Some abs_idx ->
        let line_start =
          match String.rindex_from_opt contents (abs_idx - 1) '\n' with
          | Some i -> i + 1
          | None -> 0
        in
        let segment_start = ref line_start in
        List.iter
          (fun sep ->
            let rec last_in_line i =
              match String.index_from_opt contents i sep with
              | Some j when j < abs_idx -> last_in_line (j + 1)
              | _ -> i
            in
            (* rfind within [line_start, abs_idx) *)
            let rec rfind j =
              if j < line_start then None
              else if contents.[j] = sep then Some j
              else rfind (j - 1)
            in
            ignore last_in_line;
            match rfind (abs_idx - 1) with
            | Some rel -> segment_start := max !segment_start (rel + 1)
            | None -> ())
          [ ','; '{'; '}' ];
        (* forward scan for the property colon *)
        let level_brace = ref 0 in
        let level_brack = ref 0 in
        let level_paren = ref 0 in
        let in_single = ref false in
        let in_double = ref false in
        let escape = ref false in
        let prop_colon = ref None in
        let i = ref !segment_start in
        while !prop_colon = None && !i < abs_idx do
          let ch = contents.[!i] in
          if !escape then escape := false
          else if ch = '\\' && (!in_single || !in_double) then
            escape := true
          else if ch = '\'' && not !in_double then
            in_single := not !in_single
          else if ch = '"' && not !in_single then
            in_double := not !in_double
          else if not (!in_single || !in_double) then
            (match ch with
             | '{' -> incr level_brace
             | '}' -> decr level_brace
             | '[' -> incr level_brack
             | ']' -> decr level_brack
             | '(' -> incr level_paren
             | ')' -> decr level_paren
             | ':'
               when !level_brace = 0 && !level_brack = 0
                    && !level_paren = 0 ->
                 prop_colon := Some !i
             | _ -> ());
          incr i
        done;
        (match !prop_colon with
         | None -> ()
         | Some colon_idx ->
             let field_prefix =
               trim
                 (String.sub contents !segment_start
                    (colon_idx - !segment_start))
             in
             let field_prefix =
               match find_sub_from field_prefix "*/" 0 with
               | Some idx ->
                   let rec last j =
                     match find_sub_from field_prefix "*/" (j + 2) with
                     | Some k -> last k
                     | None -> j
                   in
                   let idx = last idx in
                   trim
                     (String.sub field_prefix (idx + 2)
                        (String.length field_prefix - idx - 2))
               | None -> field_prefix
             in
             let skip_prefixes =
               [ "const "; "let "; "var "; "export const ";
                 "export let "; "export var " ]
             in
             if
               field_prefix <> ""
               && not
                    (List.exists
                       (fun p -> starts_with p field_prefix)
                       skip_prefixes)
               && not (contains_sub field_prefix "(")
             then begin
               let legacy =
                 List.mem (path, trim field_prefix)
                   legacy_optional_nullable_sites
                 || ((path = "v2/ThreadItem.ts"
                      || path = "v2/TurnToolOutput.ts")
                     && trim field_prefix = "kind?"
                     && starts_with "FunctionCallOutputKind | null"
                          (trim
                             (String.sub contents (colon_idx + 1)
                                (String.length contents - colon_idx
                                 - 1))))
               in
               let last_non_ws =
                 let rec go j =
                   if j < 0 then None
                   else if
                     field_prefix.[j] = ' ' || field_prefix.[j] = '\t'
                   then go (j - 1)
                   else Some field_prefix.[j]
                 in
                 go (String.length field_prefix - 1)
               in
               if last_non_ws = Some '?' && not allow && not legacy
               then begin
                 let line_number =
                   1
                   + count_occurrences
                       (String.sub contents 0 abs_idx) "\n"
                 in
                 let line_end =
                   match String.index_from_opt contents line_start '\n' with
                   | Some i -> i
                   | None -> String.length contents
                 in
                 let snippet =
                   trim
                     (String.sub contents line_start
                        (line_end - line_start))
                 in
                 offenders :=
                   Printf.sprintf "%s:%d: %s" path line_number snippet
                   :: !offenders
               end
             end);
        search_start := abs_idx + 5;
        loop ()
  in
  loop ();
  List.rev !offenders

let golden_optional_nullable_verdict tree =
  let get path =
    match List.assoc_opt path tree with
    | Some contents -> Ok contents
    | None -> Error ("missing " ^ path ^ " fixture")
  in
  let ( let* ) = Result.bind in
  let* client_request = get "ClientRequest.ts" in
  let checks =
    [ ( not (contains_sub client_request "mock/experimentalMethod"),
        "ClientRequest.ts contains mock/experimentalMethod" );
      ( not (contains_sub client_request "MockExperimentalMethodParams"),
        "ClientRequest.ts contains MockExperimentalMethodParams" ) ]
    @ List.map
        (fun envelope ->
          ( contains_sub client_request envelope,
            "ClientRequest.ts missing legacy envelope " ^ envelope ))
        legacy_client_request_envelopes
  in
  let* () =
    List.fold_left
      (fun acc (cond, msg) ->
        Result.bind acc (fun () -> golden_assert cond msg))
      (Ok ()) checks
  in
  let* account_usage = get "v2/GetAccountTokenUsageResponse.ts" in
  let* () =
    golden_assert
      (contains_sub account_usage "threadUsage?: ThreadUsage | null")
      "threadUsage optional-nullable missing"
  in
  let* mcp_login = get "v2/McpServerOauthLoginCompletedNotification.ts" in
  let* () =
    golden_assert (contains_sub mcp_login "loginId?: string | null")
      "loginId optional-nullable missing"
  in
  let* mcp_status = get "v2/McpServerStatusUpdatedNotification.ts" in
  let* () =
    golden_assert (contains_sub mcp_status "durationMs?: number | null")
      "durationMs optional-nullable missing"
  in
  let* index = get "index.ts" in
  let* () =
    golden_assert
      (not (contains_sub index "export type { EventMsg }"))
      "index.ts exports EventMsg"
  in
  let* thread_start = get "v2/ThreadStartParams.ts" in
  let* () =
    golden_assert
      (not (contains_sub thread_start "mockExperimentalField"))
      "ThreadStartParams contains mockExperimentalField"
  in
  let* () =
    List.fold_left
      (fun acc path ->
        Result.bind acc (fun () ->
            golden_assert (not (List.mem_assoc path tree))
              (path ^ " present in stable tree")))
      (Ok ())
      [ "v2/MockExperimentalMethodParams.ts";
        "v2/MockExperimentalMethodResponse.ts";
        "v2/RemoteControlClient.ts";
        "v2/RemoteControlClientsListOrder.ts" ]
  in
  let undefined_offenders = ref [] in
  let optional_offenders = ref [] in
  List.iter
    (fun (path, contents) ->
      if file_extension path = Some "ts" then begin
        let checked =
          if path = "ClientRequest.ts" then
            List.fold_left
              (fun c envelope -> replace_all c envelope "")
              contents legacy_client_request_envelopes
          else contents
        in
        if contains_sub checked "| undefined" then
          undefined_offenders := path :: !undefined_offenders;
        optional_offenders :=
          !optional_offenders
          @ scan_optional_nullable_offenders path checked
      end)
    tree;
  let* () =
    golden_assert (!undefined_offenders = [])
      (Printf.sprintf
         "Generated TypeScript still includes unions with \
          `undefined` in [%s]"
         (String.concat ", " (List.rev !undefined_offenders)))
  in
  golden_assert (!optional_offenders = [])
    (Printf.sprintf
       "Generated TypeScript has optional nullable fields outside \
        *Params types (disallowed '?: T | null'):\n[%s]"
       (String.concat ", " (dedup_sorted !optional_offenders)))

(* generate_ts_with_experimental_api_retains_experimental_
   entries: export_to_string surfaces keep the mock method,
   mock field, and experimental approval fields. *)
let golden_experimental_retained_verdict ~client_request_ts
    ~thread_start_ts ~command_approval_ts =
  let checks =
    [ contains_sub client_request_ts "mock/experimentalMethod";
      contains_sub client_request_ts "MockExperimentalMethodParams";
      contains_sub thread_start_ts "mockExperimentalField";
      contains_sub command_approval_ts "additionalPermissions" ]
  in
  golden_assert (List.for_all (fun c -> c) checks)
    "experimental entries not retained"

(* build_schema_bundle_rewrites_root_helper_refs_to_
   namespaced_defs / build_flat_v2_schema_keeps_shared_root_
   schemas_and_dependencies: verdicts over the constructed
   bundles (construction is section 3). *)
let golden_bundle_refs_verdict bundle =
  match first_ref_with_prefix bundle "#/definitions/ThreadId" with
  | Some _ ->
      Error "root helper ref not rewritten to namespaced definition"
  | None -> Ok ()

let golden_flat_v2_verdict flat_bundle =
  match obj_get "definitions" flat_bundle with
  | Some (J.Object definitions) ->
      let required_present =
        List.for_all
          (fun name -> List.mem_assoc name definitions)
          [ "ThreadStartParams"; "ThreadStartResponse";
            "ThreadStartedNotification"; "SharedHelper";
            "SharedLeaf"; "InitializeParams"; "ClientRequest";
            "ServerNotification" ]
      in
      if not required_present then
        Error "flat v2 bundle missing expected definitions"
      else if List.mem_assoc "v2" definitions then
        Error "flat v2 bundle still has v2 namespace"
      else if first_ref_with_prefix flat_bundle "#/definitions/v2/" <> None
      then Error "flat v2 bundle still references v2 namespace"
      else Ok ()
  | _ -> Error "flat v2 schema should include definitions"

(* experimental_type_fields_ts_filter_* (3 tests): interface
   shape, intersection-suffix import retention, generated
   command params shape. *)
let golden_ts_field_filter_verdict ~content ~field_names
    ~must_contain ~must_not_contain =
  let filtered =
    filter_experimental_type_fields_ts_contents content field_names
  in
  if
    List.for_all (contains_sub filtered) must_contain
    && List.for_all
         (fun s -> not (contains_sub filtered s))
         must_not_contain
  then Ok ()
  else Error ("filtered TS mismatch: " ^ filtered)

(* generate_json_filters_experimental_fields_and_methods /
   generate_json_includes_remote_control_methods_with_
   experimental_api: verdicts over generated file maps. *)
let golden_generate_json_stable_verdict files =
  let get path = List.assoc_opt path files in
  let contains path needle =
    match get path with
    | Some contents -> contains_sub contents needle
    | None -> false
  in
  let checks =
    [ not (contains "v2/ThreadStartParams.json" "mockExperimentalField");
      not (contains "ClientRequest.json" "mock/experimentalMethod");
      get "EventMsg.json" = None;
      not
        (contains "codex_app_server_protocol.schemas.json"
           "mockExperimentalField");
      not
        (contains "codex_app_server_protocol.schemas.json"
           "additionalPermissions");
      not
        (contains "codex_app_server_protocol.schemas.json"
           "MockExperimentalMethodParams");
      not
        (contains "codex_app_server_protocol.v2.schemas.json"
           "RemoteControlClient");
      not
        (contains "codex_app_server_protocol.v2.schemas.json"
           "#/definitions/v2/") ]
  in
  golden_assert (List.for_all (fun c -> c) checks)
    "stable JSON generation leaked experimental surface"

let golden_generate_json_experimental_verdict files =
  let contains path needle =
    match List.assoc_opt path files with
    | Some contents -> contains_sub contents needle
    | None -> false
  in
  let methods =
    [ "remoteControl/pairing/start"; "remoteControl/pairing/status";
      "remoteControl/client/list"; "remoteControl/client/revoke" ]
  in
  golden_assert
    (List.for_all (contains "ClientRequest.json") methods)
    "experimental JSON generation missing remoteControl methods"

let export_crate_goldens =
  [ "generated_ts_optional_nullable_fields_only_in_params";
    "generate_ts_with_experimental_api_retains_experimental_entries";
    "build_schema_bundle_rewrites_root_helper_refs_to_namespaced_defs";
    "build_flat_v2_schema_keeps_shared_root_schemas_and_dependencies";
    "experimental_type_fields_ts_filter_handles_interface_shape";
    "experimental_type_fields_ts_filter_keeps_imports_used_in_intersection_suffix";
    "experimental_type_fields_ts_filter_handles_generated_command_params_shape";
    "generate_json_filters_experimental_fields_and_methods";
    "generate_json_includes_remote_control_methods_with_experimental_api" ]

(* experimental_api derive tests (5): variant shapes,
   nested field, nested collections, nested maps, optional
   collection presence. Verdicts over the check fold. *)
let golden_experimental_derive_verdicts =
  [ ( "derive_supports_all_enum_variant_shapes",
      experimental_reason_of_checks
        [ Check_field ("enum/unit", true) ]
      = Some "enum/unit" );
    ( "derive_supports_nested_experimental_fields",
      experimental_reason_of_checks
        [ Check_nested (Some "enum/named") ]
      = Some "enum/named"
      && experimental_reason_of_checks [ Check_nested None ] = None );
    ( "derive_supports_nested_collections",
      experimental_reason_vec [ None; Some "enum/tuple" ]
      = Some "enum/tuple" );
    ( "derive_supports_nested_maps",
      experimental_reason_vec [ Some "enum/named" ]
      = Some "enum/named" );
    ( "derive_marks_optional_experimental_fields_when_some",
      experimental_presence Presence_collection
        (Some (J.Array []))
      = false
      && experimental_presence Presence_option
           (Some (J.Array []))
         = true ) ]


(* ============================================================
   8. Precision corners: serde / Ryu / ECMA / zstd

   serde_json 1.0.157 (workspace pin), ryu via serde_json
   float serialization, ECMA-262 number/string semantics
   (the TS side of the generated schema), zstd frame
   precision (RFC 8878 + libzstd encoder choices codex
   relies on through the zstd 0.13 crate). *)

(* ---- serde_json strict parser ----

   Value grammar with upstream error wording and
   line/column positions (Position::from_source: line =
   newlines before index + 1, column = index - line start,
   with the error index pointing just past the offending
   byte for peek errors and at EOF for EOF errors).
   Duplicate object keys: last wins (Map insert).
   Numbers classify into i64/u64/f64 storage: integer
   spelling within i64 (negative) or u64 (non-negative);
   overflow integers and any fraction/exponent spelling
   become f64; non-finite f64 result is "number out of
   range". -0 is i64 0. Recursion limit 128 nested
   arrays/objects ("recursion limit exceeded"). *)

type serde_error = {
  se_message : string;
  se_line : int;
  se_column : int;
}

let serde_error_display e =
  Printf.sprintf "%s at line %d column %d" e.se_message e.se_line
    e.se_column

type serde_number_class = SN_i64 | SN_u64 | SN_f64

let serde_number_class_of_text text =
  if contains_sub text "." || contains_sub text "e"
     || contains_sub text "E"
  then SN_f64
  else if starts_with "-" text then
    if int_in_range RT_i64 text then SN_i64 else SN_f64
  else if int_in_range RT_u64 text then SN_u64
  else SN_f64

let serde_parse_strict source =
  let n = String.length source in
  let pos = ref 0 in
  let error_at message index =
    let line = ref 1 in
    let line_start = ref 0 in
    for i = 0 to min index n - 1 do
      if source.[i] = '\n' then begin
        incr line;
        line_start := i + 1
      end
    done;
    let column =
      if index >= n then index - !line_start
      else index - !line_start + 1
    in
    Error { se_message = message; se_line = !line; se_column = column }
  in
  let peek () = if !pos < n then Some source.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (source.[!pos] = ' ' || source.[!pos] = '\t'
          || source.[!pos] = '\n' || source.[!pos] = '\r')
    do
      incr pos
    done
  in
  let rec parse_value depth =
    skip_ws ();
    match peek () with
    | None -> error_at "EOF while parsing a value" !pos
    | Some '{' ->
        if depth >= 128 then
          error_at "recursion limit exceeded" !pos
        else parse_object (depth + 1)
    | Some '[' ->
        if depth >= 128 then
          error_at "recursion limit exceeded" !pos
        else parse_array (depth + 1)
    | Some '"' -> (
        match parse_string () with
        | Ok s -> Ok (J.String s)
        | Error e -> Error e)
    | Some 't' -> parse_ident "true" (J.Bool true)
    | Some 'f' -> parse_ident "false" (J.Bool false)
    | Some 'n' -> parse_ident "null" J.Null
    | Some ('-' | '0' .. '9') -> parse_number ()
    | Some _ -> error_at "expected value" !pos
  and parse_ident word value =
    let len = String.length word in
    if !pos + len > n || String.sub source !pos len <> word then
      error_at "expected ident" (min n (!pos + len))
    else begin
      pos := !pos + len;
      Ok value
    end
  and parse_number () =
    let start = !pos in
    if peek () = Some '-' then incr pos;
    let digits_from () =
      let count = ref 0 in
      while
        !pos < n && source.[!pos] >= '0' && source.[!pos] <= '9'
      do
        incr pos;
        incr count
      done;
      !count
    in
    let int_ok =
      match peek () with
      | Some '0' ->
          incr pos;
          (* leading zero must stand alone *)
          (match peek () with
           | Some ('0' .. '9') -> false
           | _ -> true)
      | Some ('1' .. '9') -> digits_from () > 0
      | _ -> false
    in
    if not int_ok then error_at "invalid number" !pos
    else
      let frac_ok =
        if peek () = Some '.' then begin
          incr pos;
          digits_from () > 0
        end
        else true
      in
      if not frac_ok then error_at "invalid number" !pos
      else
        let exp_ok =
          match peek () with
          | Some ('e' | 'E') ->
              incr pos;
              (match peek () with
               | Some ('+' | '-') -> incr pos
               | _ -> ());
              digits_from () > 0
          | _ -> true
        in
        if not exp_ok then error_at "invalid number" !pos
        else
          let text = String.sub source start (!pos - start) in
          let text = if text = "-0" then "0" else text in
          (match serde_number_class_of_text text with
           | SN_f64 ->
               let f = float_of_string text in
               if Float.is_infinite f then
                 error_at "number out of range" !pos
               else Ok (J.Number text)
           | SN_i64 | SN_u64 -> Ok (J.Number text))
  and parse_string () =
    (* at opening quote *)
    incr pos;
    let buf = Buffer.create 32 in
    let hex4 () =
      if !pos + 4 > n then
        Error ("EOF while parsing a string", !pos)
      else
        let v = ref 0 in
        let ok = ref true in
        for i = 0 to 3 do
          let c = source.[!pos + i] in
          let d =
            match c with
            | '0' .. '9' -> Char.code c - Char.code '0'
            | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
            | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
            | _ ->
                ok := false;
                0
          in
          v := (!v lsl 4) lor d
        done;
        if !ok then begin
          pos := !pos + 4;
          Ok !v
        end
        else Error ("invalid escape", !pos)
    in
    let encode cp =
      (* UTF-8 encode into buf *)
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else if cp < 0x10000 then begin
        Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else begin
        Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
    in
    let rec loop () =
      match peek () with
      | None -> error_at "EOF while parsing a string" !pos
      | Some '"' ->
          incr pos;
          Ok (Buffer.contents buf)
      | Some '\\' -> (
          incr pos;
          match peek () with
          | None -> error_at "EOF while parsing a string" !pos
          | Some esc ->
              incr pos;
              (match esc with
               | '"' -> Buffer.add_char buf '"'; loop ()
               | '\\' -> Buffer.add_char buf '\\'; loop ()
               | '/' -> Buffer.add_char buf '/'; loop ()
               | 'b' -> Buffer.add_char buf '\b'; loop ()
               | 'f' -> Buffer.add_char buf '\012'; loop ()
               | 'n' -> Buffer.add_char buf '\n'; loop ()
               | 'r' -> Buffer.add_char buf '\r'; loop ()
               | 't' -> Buffer.add_char buf '\t'; loop ()
               | 'u' -> (
                   match hex4 () with
                   | Error (msg, at) -> error_at msg at
                   | Ok cp ->
                       if cp >= 0xD800 && cp <= 0xDBFF then
                         (* leading surrogate: \uDC00-\uDFFF must
                            follow *)
                         if
                           !pos + 1 < n && source.[!pos] = '\\'
                           && source.[!pos + 1] = 'u'
                         then begin
                           pos := !pos + 2;
                           match hex4 () with
                           | Error (msg, at) -> error_at msg at
                           | Ok lo ->
                               if lo >= 0xDC00 && lo <= 0xDFFF then begin
                                 encode
                                   (0x10000
                                    + ((cp - 0xD800) lsl 10)
                                    + (lo - 0xDC00));
                                 loop ()
                               end
                               else
                                 error_at
                                   "lone leading surrogate in hex \
                                    escape"
                                   !pos
                         end
                         else
                           error_at
                             "lone leading surrogate in hex escape"
                             !pos
                       else if cp >= 0xDC00 && cp <= 0xDFFF then
                         error_at "invalid unicode code point" !pos
                       else begin
                         encode cp;
                         loop ()
                       end)
               | _ -> error_at "invalid escape" (!pos - 1)))
      | Some c when Char.code c < 0x20 ->
          error_at
            "control character (\\u0000-\\u001F) found while parsing \
             a string"
            !pos
      | Some c ->
          Buffer.add_char buf c;
          incr pos;
          loop ()
    in
    loop ()
  and parse_array depth =
    incr pos;
    skip_ws ();
    match peek () with
    | Some ']' ->
        incr pos;
        Ok (J.Array [])
    | None -> error_at "EOF while parsing a list" !pos
    | _ ->
        let rec items acc =
          match parse_value depth with
          | Error e -> Error e
          | Ok value -> (
              skip_ws ();
              match peek () with
              | Some ',' -> (
                  incr pos;
                  skip_ws ();
                  match peek () with
                  | Some ']' -> error_at "trailing comma" !pos
                  | None -> error_at "EOF while parsing a list" !pos
                  | _ -> items (value :: acc))
              | Some ']' ->
                  incr pos;
                  Ok (J.Array (List.rev (value :: acc)))
              | None -> error_at "EOF while parsing a list" !pos
              | Some _ -> error_at "expected `,` or `]`" !pos)
        in
        items []
  and parse_object depth =
    incr pos;
    skip_ws ();
    match peek () with
    | Some '}' ->
        incr pos;
        Ok (J.Object [])
    | None -> error_at "EOF while parsing an object" !pos
    | _ ->
        let rec fields acc =
          skip_ws ();
          (match peek () with
           | Some '"' -> (
               match parse_string () with
               | Error e -> Error e
               | Ok key -> (
                   skip_ws ();
                   match peek () with
                   | Some ':' -> (
                       incr pos;
                       match parse_value depth with
                       | Error e -> Error e
                       | Ok value -> (
                           skip_ws ();
                           match peek () with
                           | Some ',' -> (
                               incr pos;
                               skip_ws ();
                               match peek () with
                               | Some '}' ->
                                   error_at "trailing comma" !pos
                               | None ->
                                   error_at
                                     "EOF while parsing an object"
                                     !pos
                               | _ -> fields ((key, value) :: acc))
                           | Some '}' ->
                               incr pos;
                               (* duplicate keys: last wins,
                                  BTreeMap position *)
                               let all =
                                 List.rev ((key, value) :: acc)
                               in
                               let dedup =
                                 List.fold_left
                                   (fun acc (k, v) ->
                                     (k, v) :: List.remove_assoc k acc)
                                   [] all
                                 |> List.rev
                               in
                               Ok (J.Object dedup)
                           | None ->
                               error_at "EOF while parsing an object"
                                 !pos
                           | Some _ ->
                               error_at "expected `,` or `}`" !pos))
                   | None ->
                       error_at "EOF while parsing an object" !pos
                   | Some _ -> error_at "expected `:`" !pos))
           | None -> error_at "EOF while parsing an object" !pos
           | Some _ -> error_at "key must be a string" !pos)
        in
        fields []
  in
  match parse_value 0 with
  | Error e -> Error e
  | Ok value -> (
      skip_ws ();
      match peek () with
      | None -> Ok value
      | Some _ -> error_at "trailing characters" !pos)

(* serde_json serializer escape table: only quote, backslash
   and control
   chars escape; \b \f \n \r \t short forms, other controls
   \u00XX lowercase hex; DEL and non-ASCII pass through. *)
let serde_escape_string s =
  let buf = Buffer.create (String.length s + 2) in
  J.escape_into buf s;
  Buffer.contents buf

(* Number accessors: as_i64 only for i64 storage (and u64
   within i64), as_u64 only non-negative integer storage,
   as_f64 always (lossy). is_i64/is_u64/is_f64 report
   storage class, not mathematical value: 1.0 is_f64. *)
let serde_number_is_i64 text =
  serde_number_class_of_text text = SN_i64
  || (serde_number_class_of_text text = SN_u64
      && int_in_range RT_i64 text)

let serde_number_is_u64 text =
  serde_number_class_of_text text = SN_u64

let serde_number_is_f64 text =
  serde_number_class_of_text text = SN_f64

(* ---- Ryu shortest float ----

   Shortest decimal that round-trips (unique digits, ties
   to even last digit -- the %.*e search below finds the
   precision; digit generation by printf rounding matches
   Ryu's correctly-rounded shortest output). Rendering
   (ryu pretty / serde_json): plain decimal when the
   scientific exponent e (value = d.ddd x 10^e) satisfies
   -4 <= e < 16, with ".0" appended to integral plain
   forms; otherwise scientific "d[.ddd]e<e>" with no plus
   sign and no leading zeros in the exponent. NaN/inf are
   not JSON numbers: serde_json writes null. *)

let shortest_digits_f64 f =
  (* returns (digits without dot, scientific exponent) *)
  let rec search prec =
    let rendered = Printf.sprintf "%.*e" prec f in
    if float_of_string rendered = f || prec >= 16 then rendered
    else search (prec + 1)
  in
  let rendered = search 0 in
  (* rendered: [-]d[.ddd]e[+-]XX *)
  let epos = String.index rendered 'e' in
  let mantissa = String.sub rendered 0 epos in
  let exponent =
    int_of_string
      (String.sub rendered (epos + 1)
         (String.length rendered - epos - 1))
  in
  let digits =
    mantissa
    |> String.to_seq
    |> Seq.filter (fun c -> c >= '0' && c <= '9')
    |> String.of_seq
  in
  let rec strip_trailing s =
    if String.length s > 1 && s.[String.length s - 1] = '0' then
      strip_trailing (String.sub s 0 (String.length s - 1))
    else s
  in
  (strip_trailing digits, exponent)

let ryu_render_digits ~negative digits exponent =
  let k = String.length digits in
  let sign = if negative then "-" else "" in
  if exponent >= -4 && exponent < 16 then
    if exponent >= k - 1 then
      (* integral: digits then zeros then .0 *)
      sign ^ digits
      ^ String.make (exponent - (k - 1)) '0'
      ^ ".0"
    else if exponent >= 0 then
      sign
      ^ String.sub digits 0 (exponent + 1)
      ^ "."
      ^ String.sub digits (exponent + 1) (k - exponent - 1)
    else
      sign ^ "0." ^ String.make (-exponent - 1) '0' ^ digits
  else
    sign
    ^ String.sub digits 0 1
    ^ (if k > 1 then "." ^ String.sub digits 1 (k - 1) else "")
    ^ "e" ^ string_of_int exponent

let ryu_format_f64 f =
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    let digits, exponent = shortest_digits_f64 (abs_float f) in
    ryu_render_digits ~negative:(f < 0.0) digits exponent

let serde_json_float f =
  if Float.is_nan f || Float.is_infinite f then "null"
  else ryu_format_f64 f

(* f32 rounding (round-to-nearest-even, 24-bit mantissa)
   simulated on f64, then shortest digits that round-trip
   through f32. *)
let round_to_f32 f =
  if f = 0.0 || Float.is_nan f || Float.is_infinite f then f
  else
    let sign = if f < 0.0 then -1.0 else 1.0 in
    let a = abs_float f in
    let mantissa, exponent = Float.frexp a in
    (* a = mantissa * 2^exponent, mantissa in [0.5, 1);
       f32 mantissa precision 24 bits including implicit *)
    if exponent > 128 then sign *. infinity
    else if exponent < -149 then 0.0
    else
      let scaled = mantissa *. 16777216.0 (* 2^24 *) in
      let floor = Float.floor scaled in
      let frac = scaled -. floor in
      let rounded =
        if frac > 0.5 then floor +. 1.0
        else if frac < 0.5 then floor
        else if mod_float floor 2.0 = 0.0 then floor
        else floor +. 1.0
      in
      sign *. Float.ldexp (rounded /. 16777216.0) exponent

let ryu_format_f32 f =
  let f = round_to_f32 f in
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    let rec search prec =
      let rendered = Printf.sprintf "%.*e" prec (abs_float f) in
      if round_to_f32 (float_of_string rendered) = abs_float f
         || prec >= 8
      then rendered
      else search (prec + 1)
    in
    let rendered = search 0 in
    let epos = String.index rendered 'e' in
    let mantissa = String.sub rendered 0 epos in
    let exponent =
      int_of_string
        (String.sub rendered (epos + 1)
           (String.length rendered - epos - 1))
    in
    let digits =
      mantissa
      |> String.to_seq
      |> Seq.filter (fun c -> c >= '0' && c <= '9')
      |> String.of_seq
    in
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '0' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    ryu_render_digits ~negative:(f < 0.0) (strip digits) exponent

(* ---- ECMA-262 number/string precision ----

   Number::toString (radix 10): shortest digits s (k of
   them) and n with value = s x 10^(n-k):
   - k <= n <= 21: digits + (n-k) zeros
   - 0 < n <= 21: decimal point inside digits
   - -6 < n <= 0: 0.000ddd form
   - otherwise scientific with explicit exponent sign
     (1e+21, 1e-7), mantissa d or d.ddd.
   NaN -> "NaN", infinities -> "Infinity"/"-Infinity",
   both zeros -> "0". Contrast Ryu above: thresholds
   21/-6 vs 16/-4, exponent sign always, no trailing .0. *)
let ecma_number_to_string f =
  if Float.is_nan f then "NaN"
  else if f = infinity then "Infinity"
  else if f = neg_infinity then "-Infinity"
  else if f = 0.0 then "0"
  else
    let digits, exponent = shortest_digits_f64 (abs_float f) in
    let k = String.length digits in
    let n = exponent + 1 in
    let sign = if f < 0.0 then "-" else "" in
    if k <= n && n <= 21 then
      sign ^ digits ^ String.make (n - k) '0'
    else if 0 < n && n <= 21 then
      sign ^ String.sub digits 0 n ^ "."
      ^ String.sub digits n (k - n)
    else if -6 < n && n <= 0 then
      sign ^ "0." ^ String.make (-n) '0' ^ digits
    else
      let mantissa =
        if k = 1 then digits
        else String.sub digits 0 1 ^ "." ^ String.sub digits 1 (k - 1)
      in
      let e = n - 1 in
      sign ^ mantissa ^ "e" ^ (if e >= 0 then "+" else "")
      ^ string_of_int e

(* parseFloat: longest valid StrDecimalLiteral prefix after
   leading StrWhiteSpace; "Infinity" recognized; no valid
   prefix -> NaN. parseInt: radix inference (0x prefix ->
   16 when radix absent/0/16), sign, digit run in radix
   2..36, no digits -> NaN. *)
let ecma_trim_left s =
  let i = ref 0 in
  while
    !i < String.length s
    && List.mem s.[!i] [ ' '; '\t'; '\n'; '\r'; '\011'; '\012' ]
  do
    incr i
  done;
  String.sub s !i (String.length s - !i)

let ecma_parse_float s =
  let s = ecma_trim_left s in
  let sign, rest =
    if starts_with "-" s then
      (-1.0, String.sub s 1 (String.length s - 1))
    else if starts_with "+" s then
      (1.0, String.sub s 1 (String.length s - 1))
    else (1.0, s)
  in
  if starts_with "Infinity" rest then sign *. infinity
  else
    let n = String.length rest in
    let i = ref 0 in
    let digits = ref 0 in
    while !i < n && rest.[!i] >= '0' && rest.[!i] <= '9' do
      incr i;
      incr digits
    done;
    if !i < n && rest.[!i] = '.' then begin
      incr i;
      while !i < n && rest.[!i] >= '0' && rest.[!i] <= '9' do
        incr i;
        incr digits
      done
    end;
    if !digits = 0 then Float.nan
    else begin
      (if !i < n && (rest.[!i] = 'e' || rest.[!i] = 'E') then
         let j = ref (!i + 1) in
         if !j < n && (rest.[!j] = '+' || rest.[!j] = '-') then incr j;
         let exp_digits = ref 0 in
         while !j < n && rest.[!j] >= '0' && rest.[!j] <= '9' do
           incr j;
           incr exp_digits
         done;
         if !exp_digits > 0 then i := !j);
      sign *. float_of_string (String.sub rest 0 !i)
    end

let ecma_parse_int s radix =
  let s = ecma_trim_left s in
  let sign, rest =
    if starts_with "-" s then
      (-1.0, String.sub s 1 (String.length s - 1))
    else if starts_with "+" s then
      (1.0, String.sub s 1 (String.length s - 1))
    else (1.0, s)
  in
  let radix, rest =
    if radix = 0 then
      if starts_with "0x" rest || starts_with "0X" rest then
        (16, String.sub rest 2 (String.length rest - 2))
      else (10, rest)
    else if radix = 16
            && (starts_with "0x" rest || starts_with "0X" rest)
    then (16, String.sub rest 2 (String.length rest - 2))
    else (radix, rest)
  in
  if radix < 2 || radix > 36 then Float.nan
  else
    let digit_value c =
      match c with
      | '0' .. '9' -> Char.code c - Char.code '0'
      | 'a' .. 'z' -> Char.code c - Char.code 'a' + 10
      | 'A' .. 'Z' -> Char.code c - Char.code 'A' + 10
      | _ -> -1
    in
    let value = ref 0.0 in
    let count = ref 0 in
    let i = ref 0 in
    while
      !i < String.length rest
      && digit_value rest.[!i] >= 0
      && digit_value rest.[!i] < radix
    do
      value :=
        (!value *. float_of_int radix)
        +. float_of_int (digit_value rest.[!i]);
      incr i;
      incr count
    done;
    if !count = 0 then Float.nan else sign *. !value

(* UTF-16 string indexing: length and codeUnitAt count
   UTF-16 code units (astral code points = surrogate pair,
   2 units); out-of-range codeUnitAt is undefined (None). *)
let ecma_utf16_units s =
  let cps = Sem.utf8_decode s in
  let units = ref [] in
  Array.iter
    (fun cp ->
      if cp < 0x10000 then units := cp :: !units
      else
        let v = cp - 0x10000 in
        units := (0xDC00 + (v land 0x3FF)) :: !units;
        units := (0xD800 + (v lsr 10)) :: !units)
    cps;
  Array.of_list (List.rev !units)

let ecma_string_length s = Array.length (ecma_utf16_units s)

let ecma_code_unit_at s index =
  let units = ecma_utf16_units s in
  if index < 0 || index >= Array.length units then None
  else Some units.(index)

(* String.prototype.replace $ substitutions in the
   replacement string: $$ -> $, $& -> matched, $` ->
   prefix, $' -> suffix, $n/$nn capture (nn preferred when
   it names an existing group, else n, else literal),
   $<name> named capture (literal when no named groups). *)
let ecma_replace_substitutions ~replacement ~matched ~prefix ~suffix
    ~captures ~named =
  let buf = Buffer.create (String.length replacement) in
  let n = String.length replacement in
  let i = ref 0 in
  while !i < n do
    if replacement.[!i] = '$' && !i + 1 < n then begin
      let next = replacement.[!i + 1] in
      match next with
      | '$' ->
          Buffer.add_char buf '$';
          i := !i + 2
      | '&' ->
          Buffer.add_string buf matched;
          i := !i + 2
      | '`' ->
          Buffer.add_string buf prefix;
          i := !i + 2
      | '\'' ->
          Buffer.add_string buf suffix;
          i := !i + 2
      | '<' when named <> [] -> (
          match String.index_from_opt replacement (!i + 2) '>' with
          | Some close ->
              let name =
                String.sub replacement (!i + 2) (close - !i - 2)
              in
              (match List.assoc_opt name named with
               | Some value -> Buffer.add_string buf value
               | None -> ());
              i := close + 1
          | None ->
              Buffer.add_char buf '$';
              incr i)
      | '0' .. '9' ->
          let two_digit =
            if
              !i + 2 < n
              && replacement.[!i + 2] >= '0'
              && replacement.[!i + 2] <= '9'
            then
              Some
                ((Char.code next - Char.code '0') * 10
                 + (Char.code replacement.[!i + 2] - Char.code '0'))
            else None
          in
          let one_digit = Char.code next - Char.code '0' in
          (match two_digit with
           | Some nn when nn >= 1 && nn <= List.length captures ->
               Buffer.add_string buf (List.nth captures (nn - 1));
               i := !i + 3
           | _ ->
               if one_digit >= 1 && one_digit <= List.length captures
               then begin
                 Buffer.add_string buf
                   (List.nth captures (one_digit - 1));
                 i := !i + 2
               end
               else begin
                 Buffer.add_char buf '$';
                 incr i
               end)
      | _ ->
          Buffer.add_char buf '$';
          incr i
    end
    else begin
      Buffer.add_char buf replacement.[!i];
      incr i
    end
  done;
  Buffer.contents buf

(* RegExp lastIndex semantics: global/sticky exec starts at
   lastIndex (UTF-16 units), advances to match end, resets
   to 0 on failure; empty match advances by one code point
   in matchAll/@@match iteration (AdvanceStringIndex,
   unicode-aware). Non-global non-sticky ignores lastIndex. *)
let ecma_advance_string_index s index unicode =
  if not unicode then index + 1
  else
    let units = ecma_utf16_units s in
    if
      index + 1 < Array.length units
      && units.(index) >= 0xD800 && units.(index) <= 0xDBFF
      && units.(index + 1) >= 0xDC00 && units.(index + 1) <= 0xDFFF
    then index + 2
    else index + 1

(* ---- zstd frame precision ---- *)

let zstd_window_log_min = 10
let zstd_window_log_max = 31 (* 64-bit libzstd *)
let zstd_block_max_size = 128 * 1024
let zstd_fse_max_accuracy_log_ll_ml = 9
let zstd_fse_max_accuracy_log_of = 8
let zstd_huffman_max_table_log = 11

(* Window descriptor: exponent = byte >> 3, mantissa =
   byte & 7; windowLog = 10 + exponent; windowBase =
   1 << windowLog; windowAdd = (windowBase / 8) * mantissa;
   windowSize = windowBase + windowAdd. *)
let zstd_window_size_of_descriptor byte =
  let exponent = byte lsr 3 in
  let mantissa = byte land 7 in
  let window_log = 10 + exponent in
  let window_base = 1 lsl window_log in
  window_base + (window_base / 8) * mantissa

let zstd_window_descriptor_of_log window_log =
  (* smallest descriptor whose window >= 1<<window_log for
     the exact-log case (mantissa 0) *)
  (window_log - 10) lsl 3

(* Frame header descriptor bits: FCS flag 7-6, single
   segment 5, unused 4, reserved 3 (must be 0), content
   checksum 2, dictionary ID flag 1-0. FCS field size:
   flag 0 -> 0 bytes (1 when single-segment), 1 -> 2,
   2 -> 4, 3 -> 8. Stored FCS value: 2-byte form is
   value-256. *)
let zstd_fcs_field_size fcs_flag single_segment =
  match fcs_flag with
  | 0 -> if single_segment then 1 else 0
  | 1 -> 2
  | 2 -> 4
  | _ -> 8

let zstd_dictionary_id_field_size flag =
  match flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4

let zstd_frame_header_encode ~content_size ~checksum
    ~dictionary_id =
  (* libzstd encoder choice: single-segment when content
     size known and window >= content; here the pledged
     form codex produces via the crate: window descriptor
     present, FCS flag by size class, no dictionary unless
     dictionary_id <> 0. *)
  let fcs_flag, fcs_bytes =
    match content_size with
    | None -> (0, "")
    | Some size when size < 256 ->
        (0, String.make 1 (Char.chr size))
    | Some size when size < 65792 ->
        let v = size - 256 in
        ( 1,
          String.init 2 (fun i -> Char.chr ((v lsr (8 * i)) land 0xFF))
        )
    | Some size when size <= 0xFFFFFFFF ->
        ( 2,
          String.init 4 (fun i ->
              Char.chr ((size lsr (8 * i)) land 0xFF)) )
    | Some size ->
        ( 3,
          String.init 8 (fun i ->
              Char.chr ((size lsr (8 * i)) land 0xFF)) )
  in
  let single_segment = content_size <> None && fcs_flag = 0 in
  let dict_flag, dict_bytes =
    if dictionary_id = 0 then (0, "")
    else if dictionary_id < 256 then
      (1, String.make 1 (Char.chr dictionary_id))
    else if dictionary_id < 65536 then
      ( 2,
        String.init 2 (fun i ->
            Char.chr ((dictionary_id lsr (8 * i)) land 0xFF)) )
    else
      ( 3,
        String.init 4 (fun i ->
            Char.chr ((dictionary_id lsr (8 * i)) land 0xFF)) )
  in
  let descriptor =
    (fcs_flag lsl 6)
    lor (if single_segment then 1 lsl 5 else 0)
    lor (if checksum then 1 lsl 2 else 0)
    lor dict_flag
  in
  let magic = "\x28\xb5\x2f\xfd" in
  magic
  ^ String.make 1 (Char.chr descriptor)
  ^ (if single_segment then "" else "\x00" (* window descriptor *))
  ^ dict_bytes ^ fcs_bytes

(* Block header: 3-byte little-endian value =
   last_block | (block_type << 1) | (block_size << 3).
   Types: 0 raw, 1 RLE (1 byte payload, regenerated size
   = block_size), 2 compressed, 3 reserved (error).
   Block maximum size = min(window size, 128 KiB). *)
type zstd_block_type =
  | Zstd_block_raw
  | Zstd_block_rle
  | Zstd_block_compressed
  | Zstd_block_reserved

let zstd_block_header_encode ~last ~block_type ~block_size =
  let type_bits =
    match block_type with
    | Zstd_block_raw -> 0
    | Zstd_block_rle -> 1
    | Zstd_block_compressed -> 2
    | Zstd_block_reserved -> 3
  in
  let value =
    (if last then 1 else 0) lor (type_bits lsl 1) lor (block_size lsl 3)
  in
  String.init 3 (fun i -> Char.chr ((value lsr (8 * i)) land 0xFF))

let zstd_block_header_decode data offset =
  if offset + 3 > String.length data then None
  else
    let value =
      Char.code data.[offset]
      lor (Char.code data.[offset + 1] lsl 8)
      lor (Char.code data.[offset + 2] lsl 16)
    in
    let block_type =
      match (value lsr 1) land 3 with
      | 0 -> Zstd_block_raw
      | 1 -> Zstd_block_rle
      | 2 -> Zstd_block_compressed
      | _ -> Zstd_block_reserved
    in
    Some (value land 1 = 1, block_type, value lsr 3)

(* Skippable frames: magic 0x184D2A50..0x184D2A5F (LE),
   4-byte LE payload size, payload. *)
let zstd_skippable_frame_encode magic_low payload =
  let magic = 0x184D2A50 + (magic_low land 0xF) in
  String.init 4 (fun i -> Char.chr ((magic lsr (8 * i)) land 0xFF))
  ^ String.init 4 (fun i ->
        Char.chr ((String.length payload lsr (8 * i)) land 0xFF))
  ^ payload

let zstd_is_skippable_magic magic =
  magic >= 0x184D2A50 && magic <= 0x184D2A5F

(* Dictionary format: magic 0xEC30A437, dictionary ID
   (LE32, nonzero for trained dictionaries), entropy
   tables (Huffman, offset FSE, match-length FSE,
   literal-length FSE), repeat offsets (3 x LE32, each
   <= content length), content. Raw-content dictionaries
   have no magic and ID 0. Frame dictionary-ID field must
   match the dictionary ID when present. *)
let zstd_dictionary_magic = 0xEC30A437

let zstd_frame_checksum content = ZE.frame_checksum content

(* Repeat offsets initial values and offset-code bounds:
   offset code 0..31, value = (1<<code) + extra(code bits),
   stored value 1..3 are repeat codes, literal offset =
   value - 3, bounded by window size + dictionary. *)
let zstd_repeat_offsets_init = (1, 4, 8)
let zstd_offset_code_max = 31
let zstd_literal_length_code_max = 35
let zstd_match_length_code_max = 52

