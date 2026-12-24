(* Completeness round 29 (2026-12-25), protocol line: private-fn
   layer, app-server-protocol (44) + prompts (9) + utils (16).
   See Codex_private_fn_census.  Export filtering delegates to
   Codex_app_server_export_generator tree bodies over real
   directories; thread-history accumulator delegates to
   Codex_thread_history_builder.  ococ overlap registered only. *)

module J = Codex_json
module Export = Codex_app_server_export_generator
module Registry = Codex_experimental_api_registry
module History = Codex_thread_history_builder
module Prompts = Codex_prompts_model_messages
module Priv_app = Codex_private_decl_app_prompts_utils_surface

let is_error = function Error _ -> true | Ok _ -> false
let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix) = suffix
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0
let replace_all s from to_ =
  let n = String.length s and m = String.length from in
  if m = 0 then s
  else
    let buf = Buffer.create n in
    let rec go i =
      if i + m <= n && String.sub s i m = from then begin
        Buffer.add_string buf to_;
        go (i + m)
      end
      else if i < n then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

let read_file path =
  match
    let ic = open_in_bin path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    text
  with
  | text -> Ok text
  | exception Sys_error msg -> Error msg

let write_file path content =
  match
    let oc = open_out_bin path in
    output_string oc content;
    close_out oc
  with
  | () -> Ok ()
  | exception Sys_error msg -> Error msg

let ensure_dir dir =
  let rec mkdir_p d =
    if d = "/" || d = "." || d = "" || Sys.file_exists d then Ok ()
    else
      match mkdir_p (Filename.dirname d) with
      | Error e -> Error e
      | Ok () -> (
          match Unix.mkdir d 0o755 with
          | () -> Ok ()
          | exception Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
          | exception Unix.Unix_error (err, _, _) ->
              Error
                (Printf.sprintf
                   "Failed to create output directory %s: %s" d
                   (Unix.error_message err)))
  in
  mkdir_p dir

let files_in_recursive dir extension =
  let rec walk acc current =
    match Sys.readdir current with
    | exception Sys_error msg ->
        Error (Printf.sprintf "Failed to read dir %s: %s" current msg)
    | entries ->
        Array.fold_left
          (fun acc name ->
            match acc with
            | Error e -> Error e
            | Ok acc ->
                let path = Filename.concat current name in
                if try Sys.is_directory path with Sys_error _ -> false
                then walk acc path
                else if ends_with path ("." ^ extension) then
                  Ok (path :: acc)
                else Ok acc)
          (Ok acc) entries
  in
  match walk [] dir with
  | Ok files -> Ok (List.sort String.compare files)
  | Error e -> Error e

let json_files_in_recursive dir = files_in_recursive dir "json"
let ts_files_in_recursive dir = files_in_recursive dir "ts"

let ts_files_in dir =
  match Sys.readdir dir with
  | exception Sys_error msg ->
      Error (Printf.sprintf "Failed to read dir %s: %s" dir msg)
  | entries ->
      Ok
        (Array.to_list entries
         |> List.map (Filename.concat dir)
         |> List.filter (fun path ->
                (try not (Sys.is_directory path)
                 with Sys_error _ -> false)
                && ends_with path ".ts")
         |> List.sort String.compare)

let read_json_value path =
  match read_file path with
  | Error _ -> Error ("Failed to read " ^ path)
  | Ok content -> (
      match J.of_string_result content with
      | Ok value -> Ok value
      | Error _ -> Error ("Failed to parse " ^ path))

let remove_generated_type_files out_dir type_names extension =
  let failure = ref None in
  List.iter
    (fun type_name ->
      List.iter
        (fun subdir ->
          let path =
            if subdir = "" then
              Filename.concat out_dir (type_name ^ "." ^ extension)
            else
              Filename.concat
                (Filename.concat out_dir subdir)
                (type_name ^ "." ^ extension)
          in
          if Sys.file_exists path then
            match Sys.remove path with
            | () -> ()
            | exception Sys_error _ ->
                failure := Some ("Failed to remove " ^ path))
        [ ""; "v1"; "v2" ])
    type_names;
  match !failure with Some e -> Error e | None -> Ok ()

let filter_request_ts out_dir file_name experimental_methods =
  let path = Filename.concat out_dir file_name in
  if not (Sys.file_exists path) then Ok ()
  else
    match read_file path with
    | Error _ -> Error ("Failed to read " ^ path)
    | Ok content -> (
        match
          write_file path
            (Export.filter_request_ts_contents content
               experimental_methods)
        with
        | Ok () -> Ok ()
        | Error _ -> Error ("Failed to write " ^ path))

let filter_experimental_fields_in_ts_file path field_names =
  match read_file path with
  | Error _ -> Error ("Failed to read " ^ path)
  | Ok content -> (
      match
        write_file path
          (Export.filter_experimental_type_fields_ts_contents content
             field_names)
      with
      | Ok () -> Ok ()
      | Error _ -> Error ("Failed to write " ^ path))

let filter_experimental_type_fields_ts out_dir experimental_fields =
  let fields_by_type =
    List.fold_left
      (fun acc f ->
        let existing =
          Option.value
            (List.assoc_opt f.Registry.ef_type_name acc)
            ~default:[]
        in
        (f.Registry.ef_type_name, f.Registry.ef_field_name :: existing)
        :: List.remove_assoc f.Registry.ef_type_name acc)
      [] experimental_fields
  in
  if fields_by_type = [] then Ok ()
  else
    match ts_files_in_recursive out_dir with
    | Error e -> Error e
    | Ok paths ->
        List.fold_left
          (fun acc path ->
            match acc with
            | Error e -> Error e
            | Ok () -> (
                match
                  List.assoc_opt (Export.file_stem path) fields_by_type
                with
                | None -> Ok ()
                | Some names ->
                    filter_experimental_fields_in_ts_file path names))
          (Ok ()) paths

let filter_experimental_ts out_dir =
  match
    filter_request_ts out_dir "ClientRequest.ts"
      Registry.experimental_client_methods
  with
  | Error e -> Error e
  | Ok () -> (
      match
        filter_request_ts out_dir "ServerRequest.ts"
          Registry.experimental_server_methods
      with
      | Error e -> Error e
      | Ok () -> (
          match
            filter_experimental_type_fields_ts out_dir
              Registry.experimental_fields_registry
          with
          | Error e -> Error e
          | Ok () -> (
              match
                remove_generated_type_files out_dir
                  (Export.experimental_method_types ()) "ts"
              with
              | Error e -> Error e
              | Ok () ->
                  let elicitation_path =
                    Filename.concat
                      (Filename.concat out_dir "v2")
                      "McpServerElicitationRequestParams.ts"
                  in
                  if not (Sys.file_exists elicitation_path) then Ok ()
                  else
                    match read_file elicitation_path with
                    | Error e -> Error e
                    | Ok content ->
                        write_file elicitation_path
                          (Codex_regexp_pydantic_interpreter.filter_ts
                             content))))

let filter_experimental_fields_in_definitions bundle experimental_fields =
  match J.find "definitions" bundle with
  | Some (J.Object definitions) ->
      J.Object
        (List.map
           (fun (key, value) ->
             if key = "definitions" then
               ( key,
                 J.Object
                   (Export.filter_experimental_fields_in_definitions_map
                      definitions experimental_fields) )
             else (key, value))
           (match bundle with J.Object fields -> fields | _ -> []))
  | _ -> bundle

let filter_experimental_json_files out_dir =
  match json_files_in_recursive out_dir with
  | Error e -> Error e
  | Ok paths ->
      let rec go = function
        | [] ->
            remove_generated_type_files out_dir
              (Export.experimental_method_types ()) "json"
        | path :: rest -> (
            match read_json_value path with
            | Error e -> Error e
            | Ok value -> (
                match
                  write_file path
                    (J.to_string
                       (Export.filter_experimental_schema value)
                     ^ "\n")
                with
                | Error e -> Error e
                | Ok () -> go rest))
      in
      go paths

let remove_experimental_method_type_definitions_map definitions
    type_names =
  Export.remove_experimental_definitions_map definitions type_names

let remove_experimental_method_type_definitions bundle =
  match J.find "definitions" bundle with
  | Some (J.Object definitions) ->
      J.Object
        (List.map
           (fun (key, value) ->
             if key = "definitions" then
               ( key,
                 J.Object
                   (remove_experimental_method_type_definitions_map
                      definitions
                      (Export.experimental_method_types ())) )
             else (key, value))
           (match bundle with J.Object fields -> fields | _ -> []))
  | _ -> bundle

module Scan_state = struct
  type t = Export.scan_state
  let in_ignored_syntax self = Export.scan_in_ignored self
end

module Depth = struct
  type t = Export.scan_state
  let is_top_level self = Export.scan_top_level self
end

let collect_non_v2_refs_inner value refs =
  let rec go value =
    (match J.find "$ref" value with
     | Some (J.String reference)
       when starts_with reference "#/definitions/"
            && not (starts_with reference "#/definitions/v2/") ->
         let name =
           String.sub reference 14 (String.length reference - 14)
         in
         if not (List.mem name !refs) then refs := name :: !refs
     | _ -> ());
    match value with
    | J.Object fields -> List.iter (fun (_, v) -> go v) fields
    | J.Array items -> List.iter go items
    | _ -> ()
  in
  go value

let strip_v1_client_request_variants_from_json_schema schema =
  Export.strip_method_variants_from_json_schema schema
    Export.v1_client_request_methods

let strip_v1_server_notification_variants_from_json_schema schema =
  Export.strip_method_variants_from_json_schema schema
    Export.excluded_server_notification_methods_for_json

let collect_local_definition_refs_excluding_maps value defs_key queue
    reachable =
  let acc = Export.collect_refs_excluding_maps defs_key value !reachable in
  reachable := acc;
  List.iter
    (fun name -> if not (List.mem name !queue) then queue := !queue @ [ name ])
    acc

let generated_index_ts_with_header content =
  Export.generated_ts_header ^ content

let generate_index_ts out_dir =
  match ts_files_in out_dir with
  | Error e -> Error e
  | Ok files ->
      let has_v2 =
        match ts_files_in (Filename.concat out_dir "v2") with
        | Ok v2 -> v2 <> []
        | Error _ -> false
      in
      let content =
        generated_index_ts_with_header
          (Export.index_ts_entries files has_v2)
      in
      let index_path = Filename.concat out_dir "index.ts" in
      (match write_file index_path content with
       | Ok () -> Ok index_path
       | Error _ -> Error ("Failed to write " ^ index_path))

(* ---- schema_fixtures.rs ---- *)
let normalize_relative_fixture_path path =
  String.concat "/"
    (List.filter
       (fun part -> part <> "" && part <> ".")
       (String.split_on_char '/' path))

let collect_typescript_fixture_file files seen type_id output_path
    contents visit_dependencies =
  match output_path with
  | None -> Ok ()
  | Some output_path ->
      if List.mem type_id !seen then Ok ()
      else begin
        seen := type_id :: !seen;
        let normalized = normalize_relative_fixture_path output_path in
        let contents =
          replace_all (replace_all contents "\r\n" "\n") "\r" "\n"
        in
        files :=
          (normalized, contents) :: List.remove_assoc normalized !files;
        visit_dependencies files seen
      end

let visit_typescript_fixture_dependencies files seen visit =
  visit files seen

(* generate/write are the caller's export bodies; the temp tree
   is collected recursively and handed to write_precomputed *)
let write_experimental_precomputed_exports ~generate_ts
    ~generate_json ~collect_recursive ~write_precomputed schema_root
    prettier =
  let temp_dir =
    Filename.temp_file "occx-r29-experimental" ""
  in
  Sys.remove temp_dir;
  match ensure_dir temp_dir with
  | Error e -> Error e
  | Ok () ->
      let typescript_out = Filename.concat temp_dir "typescript" in
      let json_out = Filename.concat temp_dir "json" in
      let result =
        match generate_ts typescript_out prettier with
        | Error e -> Error e
        | Ok () -> (
            match generate_json json_out with
            | Error e -> Error e
            | Ok () -> (
                match
                  ( collect_recursive typescript_out,
                    collect_recursive json_out )
                with
                | Ok typescript, Ok json_schema ->
                    write_precomputed schema_root "experimental"
                      typescript json_schema []
                | Error e, _ | _, Error e -> Error e))
      in
      result

(* ---- protocol/thread_history.rs ---- *)
module Item_times = struct
  let legacy_start = History.item_times_legacy_start
  let legacy_completion = History.item_times_legacy_completion
end

module Thread_history_turn_metadata = struct
  let from_pending_turn = History.turn_metadata_of_pending_turn
end

module Thread_history_change_accumulator = struct
  type t = History.change_accumulator
  let push_item_change = History.accumulator_push_item_change
  let push_turn_change = History.accumulator_push_turn_change
  let push_removed_turn_id = History.accumulator_push_removed_turn_id
end

module Pending_turn = struct
  let with_status = History.pending_turn_with_status
  let with_started_at = History.pending_turn_with_started_at
end

(* ---- protocol/v2/{apps,config,fs,hook,item,mcp,
   model_provider,shared}.rs ---- *)
let non_empty_category category =
  match category with
  | None -> None
  | Some category ->
      let trimmed = J.rust_trim category in
      if trimmed = "" then None else Some trimmed

module Config_layer_source = struct
  let precedence = function
    | "packagedDefaults" -> -10
    | "mdm" -> 0
    | "system" -> 10
    | "enterpriseManaged" -> 15
    | "user" -> 20
    | "userProfile" -> 21
    | "project" -> 25
    | "sessionFlags" -> 30
    | "legacyManagedConfigTomlFromFile" -> 40
    | "legacyManagedConfigTomlFromMdm" -> 50
    | _ -> 0
  let partial_cmp a b = Some (compare (precedence a) (precedence b))
end

let serialize_file_data data =
  J.String
    (Codex_app_server_wire_codecs.base64_encode
       (List.init (String.length data) (fun i -> Char.code data.[i])))

let default_hook_source () = "unknown"

let dynamic_tool_error_success_schema () =
  J.Object [ ("type", J.String "boolean"); ("const", J.Bool false) ]

let serialize_mcp_elicitation_number_schema schema =
  if J.opt_string schema "type" <> Some "integer" then schema
  else
    match schema with
    | J.Object fields ->
        J.Object
          (List.map
             (fun (key, value) ->
               if List.mem key [ "minimum"; "maximum"; "default" ] then
                 match value with
                 | J.Number text -> (
                     match float_of_string_opt text with
                     | Some number
                       when Float.is_integer number
                            && number >= -9223372036854775808.0
                            && number < 9223372036854775808.0 ->
                         (key, J.int64 (Int64.of_float number))
                     | _ -> (key, value))
                 | _ -> (key, value)
               else (key, value))
             fields)
    | other -> other

let deserialize_patch_name json =
  match json with
  | J.String name -> Ok (Some name)
  | _ -> Error "invalid type: expected a string"

let serialize_other_codex_error_info () = J.String "other"

let deserialize_other_codex_error_info json =
  match json with
  | J.String _ | J.Object _ -> Ok ()
  | _ -> Error "expected an error string or object"

let string_enum_schema_with_description values description =
  J.obj
    [ ("type", J.some (J.String "string"));
      ("description", J.some (J.String description));
      ("enum",
       J.some (J.Array (List.map (fun v -> J.String v) values))) ]

(* ---- prompts: guardian / multi-agent / permissions
   ContextualUserFragment content_kind + type_markers,
   render_review_prompt ---- *)
module Guardian_policy_instructions = struct
  let content_kind () = "guardian.policy_instructions"
  let type_markers () = ("", "")
end

module Guardian_classifier_instructions = struct
  let content_kind () = "guardian.classifier_instructions"
  let type_markers () = ("", "")
end

module Multi_agent_role_instructions = struct
  let content_kind () = Prompts.multi_agent_role_instructions_kind
  let type_markers () = ("<multi_agent_role>", "</multi_agent_role>")
end

module Permissions_instructions = struct
  let content_kind () = "permissions.instructions"
  let type_markers () =
    ("<permissions instructions>", "</permissions instructions>")
end

let render_review_prompt template variables =
  match Prompts.render_template template variables with
  | rendered -> rendered
  | exception Failure err ->
      failwith ("review prompt template must render: " ^ err)

(* ---- utils/absolute-path ---- *)
let is_windows_drive_absolute_path path =
  String.length path >= 3
  && ((path.[0] >= 'a' && path.[0] <= 'z')
      || (path.[0] >= 'A' && path.[0] <= 'Z'))
  && path.[1] = ':'
  && (path.[2] = '\\' || path.[2] = '/')

module Absolute_path_buf = struct
  type t = string
  let as_ref (self : t) = self
  let deref (self : t) = self
end

(* ---- utils/string ---- *)
let parse_markdown_hash_location_point point =
  if not (starts_with point "L") then None
  else
    let rest = String.sub point 1 (String.length point - 1) in
    match String.index_opt rest 'C' with
    | Some i ->
        Some
          ( String.sub rest 0 i,
            Some
              (String.sub rest (i + 1)
                 (String.length rest - i - 1)) )
    | None -> Some (rest, None)

(* ---- utils/output-truncation ---- *)
let truncate_output_iter items policy estimate_audio boundaries =
  Codex_output_truncation_utils.truncate_output_items items policy
    estimate_audio boundaries

(* ---- utils/json-equality: Json take_key / take_value over a
   text cursor (spans are the precomputed entry counts) ---- *)
module Json_cursor = struct
  type t = { mutable cursor_text : string; mutable cursor_spans : (int * int) list }
  let create text spans = { cursor_text = text; cursor_spans = spans }
  let trim_ascii_start s =
    let i = ref 0 in
    while
      !i < String.length s
      && List.mem s.[!i] [ ' '; '\t'; '\n'; '\r'; '\x0C' ]
    do
      incr i
    done;
    String.sub s !i (String.length s - !i)
  let take_key self =
    match J.of_string_result self.cursor_text with
    | _ -> (
        (* parse a JSON string at the head, then ':' *)
        let text = self.cursor_text in
        if text = "" || text.[0] <> '"' then None
        else
          let rec scan i escaped =
            if i >= String.length text then None
            else if escaped then scan (i + 1) false
            else if text.[i] = '\\' then scan (i + 1) true
            else if text.[i] = '"' then Some i
            else scan (i + 1) false
          in
          match scan 1 false with
          | None -> None
          | Some close -> (
              match
                J.of_string_result (String.sub text 0 (close + 1))
              with
              | Ok (J.String key) ->
                  let rest =
                    trim_ascii_start
                      (String.sub text (close + 1)
                         (String.length text - close - 1))
                  in
                  if starts_with rest ":" then begin
                    self.cursor_text <-
                      trim_ascii_start
                        (String.sub rest 1 (String.length rest - 1));
                    Some key
                  end
                  else None
              | _ -> None))
  let take_value self =
    let text = self.cursor_text in
    if text = "" then None
    else
      let len_count =
        match text.[0] with
        | '{' | '[' -> (
            (* matching bracket at depth 0 outside strings *)
            let depth = ref 0 in
            let in_string = ref false in
            let escaped = ref false in
            let found = ref None in
            String.iteri
              (fun i c ->
                if !found = None then
                  if !in_string then begin
                    if !escaped then escaped := false
                    else if c = '\\' then escaped := true
                    else if c = '"' then in_string := false
                  end
                  else if c = '"' then in_string := true
                  else if c = '{' || c = '[' then incr depth
                  else if c = '}' || c = ']' then begin
                    decr depth;
                    if !depth = 0 then found := Some (i + 1)
                  end)
              text;
            match !found with
            | Some len -> Some (len, 0)
            | None -> (
                match self.cursor_spans with
                | (bytes, entries) :: _ -> Some (bytes, entries)
                | [] -> None))
        | _ -> (
            (* scalar: up to ',' / '}' / ']' at depth 0 *)
            let rec scan i in_string escaped =
              if i >= String.length text then i
              else if in_string then
                if escaped then scan (i + 1) true false
                else if text.[i] = '\\' then scan (i + 1) true true
                else if text.[i] = '"' then scan (i + 1) false false
                else scan (i + 1) true false
              else if text.[i] = '"' then scan (i + 1) true false
              else if List.mem text.[i] [ ','; '}'; ']' ] then i
              else scan (i + 1) false false
            in
            let len = scan 0 false false in
            if len = 0 then None else Some (len, 0))
      in
      match len_count with
      | None -> None
      | Some (len, count) ->
          if len > String.length text then None
          else
            let value_text = String.sub text 0 len in
            let rest =
              trim_ascii_start
                (String.sub text len (String.length text - len))
            in
            let rest =
              if starts_with rest "," then
                trim_ascii_start
                  (String.sub rest 1 (String.length rest - 1))
              else rest
            in
            let spans, tail =
              let rec split n xs =
                if n = 0 then ([], xs)
                else
                  match xs with
                  | [] -> ([], [])
                  | x :: rest ->
                      let taken, tail = split (n - 1) rest in
                      (x :: taken, tail)
              in
              split count self.cursor_spans
            in
            self.cursor_text <- rest;
            self.cursor_spans <- tail;
            Some { cursor_text = value_text; cursor_spans = spans }
end

(* ---- utils/path-uri ---- *)
let is_windows_separator character =
  character = Char.code '\\' || character = Char.code '/'

let render_opaque_fallback path path_bytes convention =
  match convention with
  | "posix" when starts_with path_bytes "/" ->
      Ok (J.utf8_lossy path_bytes)
  | "windows" ->
      (* render_windows_opaque_fallback: drive/UNC spellings
         pass through lossy, others are opaque *)
      if
        is_windows_drive_absolute_path path_bytes
        || starts_with path_bytes "\\\\"
      then Ok (J.utf8_lossy path_bytes)
      else Error ("opaque fallback: " ^ path)
  | _ -> Error ("opaque fallback: " ^ path)

let incompatible_convention path convention =
  Printf.sprintf "incompatible convention %s for path %s" convention
    path

module Path_uri = struct
  let from_str = Codex_path_uri.path_uri_parse
end

let validate_common_known_uri uri =
  let after_scheme =
    match String.index_opt uri ':' with
    | Some i -> String.sub uri (i + 1) (String.length uri - i - 1)
    | None -> uri
  in
  let authority_and_rest =
    if starts_with after_scheme "//" then
      String.sub after_scheme 2 (String.length after_scheme - 2)
    else after_scheme
  in
  let authority =
    match String.index_opt authority_and_rest '/' with
    | Some i -> String.sub authority_and_rest 0 i
    | None -> authority_and_rest
  in
  if contains_sub authority "@" then Error "credentials not allowed"
  else if
    contains_sub authority ":"
    && not (starts_with authority "[")
  then Error "port not allowed"
  else if contains_sub uri "?" then Error "query not allowed"
  else if contains_sub uri "#" then Error "fragment not allowed"
  else Ok ()

(* ---- utils/model-facing-id ---- *)
module Model_environment_id = struct
  let from_str = Codex_path_uri.model_environment_id_of_string
end

let decimal_width value =
  let digits =
    if value = 0L then 1
    else
      let rec go n acc =
        if n = 0L then acc else go (Int64.div n 10L) (acc + 1)
      in
      go value 0
  in
  ((digits + 2) / 3) * 3

(* ---- utils/redacted-string ---- *)
module Redacted_string = struct
  type t = string ref
  let deref self = !self
  let deref_mut self = self
end

let checks =
  [ ( "export_dir_helpers",
      (let dir = Filename.temp_file "occx-r29-export" "" in
       Sys.remove dir;
       let ensured = ensure_dir (Filename.concat dir "v2") in
       let _ =
         write_file (Filename.concat dir "A.ts") "export type A = 1;\n"
       in
       let _ =
         write_file
           (Filename.concat (Filename.concat dir "v2") "B.ts")
           "export type B = 2;\n"
       in
       let _ =
         write_file (Filename.concat dir "schema.json") {|{"a":1}|}
       in
       let ts = ts_files_in dir in
       let ts_rec = ts_files_in_recursive dir in
       let json_rec = json_files_in_recursive dir in
       let index = generate_index_ts dir in
       let read = read_json_value (Filename.concat dir "schema.json") in
       let removed =
         remove_generated_type_files dir [ "B" ] "ts"
       in
       let b_gone =
         not
           (Sys.file_exists
              (Filename.concat (Filename.concat dir "v2") "B.ts"))
       in
       ensured = Ok ()
       && (match ts with Ok [ _ ] -> true | _ -> false)
       && (match ts_rec with Ok files -> List.length files = 2 | _ -> false)
       && (match json_rec with Ok [ _ ] -> true | _ -> false)
       && (match index with Ok path -> Sys.file_exists path | _ -> false)
       && read = Ok (J.Object [ ("a", J.int 1) ])
       && removed = Ok () && b_gone)
      && generated_index_ts_with_header "x"
         = Export.generated_ts_header ^ "x" );
    ( "export_filter_file_arms",
      filter_request_ts "/nonexistent-xyz-r29" "ClientRequest.ts" [] = Ok ()
      && filter_experimental_type_fields_ts "/nonexistent-xyz-r29" []
         = Ok ()
      && is_error
           (filter_experimental_fields_in_ts_file
              "/nonexistent-xyz-r29/A.ts" [ "x" ])
      && filter_experimental_ts "/nonexistent-r29-export-9f3" |> is_error
      && filter_experimental_json_files "/nonexistent-r29-export-9f3" |> is_error );
    ( "export_definition_filters",
      (let bundle =
         J.Object
           [ ("definitions",
              J.Object
                [ ("Keep", J.Object [ ("type", J.String "string") ]);
                  ("UserVerificationProof",
                   J.Object [ ("type", J.String "string") ]) ]) ]
       in
       let filtered =
         remove_experimental_method_type_definitions_map
           (match J.find "definitions" bundle with
            | Some (J.Object defs) -> defs
            | _ -> [])
           [ "UserVerificationProof" ]
       in
       List.map fst filtered = [ "Keep" ]
       && remove_experimental_method_type_definitions bundle <> bundle
       && filter_experimental_fields_in_definitions bundle [] = bundle)
      && (let refs = ref [] in
          collect_non_v2_refs_inner
            (J.Object
               [ ("$ref", J.String "#/definitions/Foo");
                 ("nested",
                  J.Object
                    [ ("$ref", J.String "#/definitions/v2/Bar") ]) ])
            refs;
          !refs = [ "Foo" ])
      && (let queue = ref [] in
          let reachable = ref [] in
          collect_local_definition_refs_excluding_maps
            (J.Object
               [ ("$ref", J.String "#/definitions/Foo");
                 ("definitions",
                  J.Object
                    [ ("Bar",
                       J.Object
                         [ ("$ref", J.String "#/definitions/Baz") ]) ])
               ])
            "definitions" queue reachable;
          !reachable = [ "Foo" ] && !queue = [ "Foo" ]) );
    ( "strip_v1_variants_and_scan_state",
      (let schema =
         J.Object
           [ ("oneOf",
              J.Array
                [ J.Object
                    [ ("properties",
                       J.Object
                         [ ("method",
                            J.Object
                              [ ("const",
                                 J.String "getConversationSummary") ])
                         ]) ];
                  J.Object
                    [ ("properties",
                       J.Object
                         [ ("method",
                            J.Object
                              [ ("const", J.String "thread/start") ])
                         ]) ] ]) ]
       in
       match
         J.find "oneOf"
           (strip_v1_client_request_variants_from_json_schema schema)
       with
       | Some (J.Array [ _ ]) -> true
       | _ -> false)
      && strip_v1_server_notification_variants_from_json_schema
           (J.Object [])
         = J.Object []
      && (let st = Export.scan_state_new () in
          not (Scan_state.in_ignored_syntax st)
          && Depth.is_top_level st) );
    ( "schema_fixtures_helpers",
      normalize_relative_fixture_path "./v2//Foo.ts" = "v2/Foo.ts"
      && (let files = ref [] in
          let seen = ref [] in
          collect_typescript_fixture_file files seen "T1"
            (Some "v2/Foo.ts") "a\r\nb"
            (fun _ _ -> Ok ())
          = Ok ()
          && !files = [ ("v2/Foo.ts", "a\nb") ]
          && collect_typescript_fixture_file files seen "T1"
               (Some "v2/Foo.ts") "x" (fun _ _ -> Ok ())
             = Ok ()
          && visit_typescript_fixture_dependencies files seen
               (fun _ _ -> Ok ())
             = Ok ())
      && write_experimental_precomputed_exports
           ~generate_ts:(fun _ _ -> Ok ())
           ~generate_json:(fun _ -> Ok ())
           ~collect_recursive:(fun _ -> Ok [])
           ~write_precomputed:(fun _ _ _ _ _ -> Ok ())
           "/schema" None
         = Ok () );
    ( "thread_history_private_ops",
      Item_times.legacy_start 0L = History.item_times_default
      && (Item_times.legacy_completion 5L).History.completed_at_ms
         = Some 5L
      && (let acc = History.change_accumulator_default () in
          Thread_history_change_accumulator.push_turn_change acc
            { History.turn_id = "t1"; root_turn_id = None;
              client_turn_id = None; status = "inProgress";
              error = None; started_at = None; completed_at = None;
              duration_ms = None };
          Thread_history_change_accumulator.push_item_change acc
            { History.change_turn_id = "t1";
              item = J.Object [ ("id", J.String "i1") ] };
          Thread_history_change_accumulator.push_removed_turn_id acc
            "t1";
          let finished = History.accumulator_finish acc in
          finished.History.changed_turns = []
          && finished.History.changed_items = []
          && finished.History.removed_turn_ids = [ "t1" ])
      && (let turn =
            { History.id = "t1"; has_generated_id = false;
              root_turn_id = None; client_turn_id = None; items = [];
              item_index = History.turn_item_index_default ();
              item_times = Hashtbl.create 4; error = None;
              status = "inProgress"; started_at = None;
              completed_at = None; duration_ms = None;
              opened_explicitly = false; saw_compaction = false;
              rollout_start_index = 0 }
          in
          let turn = Pending_turn.with_status turn "completed" in
          let turn = Pending_turn.with_started_at turn (Some 3L) in
          let metadata =
            Thread_history_turn_metadata.from_pending_turn turn
          in
          metadata.History.status = "completed"
          && metadata.History.started_at = Some 3L) );
    ( "v2_small_private_helpers",
      non_empty_category (Some "  tools ") = Some "tools"
      && non_empty_category (Some "  ") = None
      && non_empty_category None = None
      && Config_layer_source.partial_cmp "user" "project" = Some (-1)
      && Config_layer_source.partial_cmp "userProfile" "user"
         = Some 1
      && serialize_file_data "hi" = J.String "aGk="
      && default_hook_source () = "unknown"
      && dynamic_tool_error_success_schema ()
         = J.Object
             [ ("type", J.String "boolean"); ("const", J.Bool false) ]
      && serialize_mcp_elicitation_number_schema
           (J.Object
              [ ("type", J.String "integer");
                ("minimum", J.Number "1.0");
                ("maximum", J.Number "2.5") ])
         = J.Object
             [ ("type", J.String "integer"); ("minimum", J.int64 1L);
               ("maximum", J.Number "2.5") ]
      && deserialize_patch_name (J.String "p") = Ok (Some "p")
      && is_error (deserialize_patch_name J.Null)
      && serialize_other_codex_error_info () = J.String "other"
      && deserialize_other_codex_error_info (J.String "x") = Ok ()
      && deserialize_other_codex_error_info (J.Object []) = Ok ()
      && is_error (deserialize_other_codex_error_info (J.int 1))
      && J.to_string
           (string_enum_schema_with_description [ "a" ] "d")
         = {|{"type":"string","description":"d","enum":["a"]}|} );
    ( "prompts_fragment_kinds_and_markers",
      Guardian_policy_instructions.content_kind ()
      = "guardian.policy_instructions"
      && Guardian_policy_instructions.type_markers () = ("", "")
      && Guardian_classifier_instructions.content_kind ()
         = "guardian.classifier_instructions"
      && Guardian_classifier_instructions.type_markers () = ("", "")
      && Multi_agent_role_instructions.content_kind ()
         = "multi_agent.role_instructions"
      && Multi_agent_role_instructions.type_markers ()
         = ("<multi_agent_role>", "</multi_agent_role>")
      && Permissions_instructions.content_kind ()
         = "permissions.instructions"
      && Permissions_instructions.type_markers ()
         = ("<permissions instructions>", "</permissions instructions>")
      && render_review_prompt "Review {{sha}}" [ ("sha", "abc") ]
         = "Review abc" );
    ( "utils_absolute_string_truncation",
      is_windows_drive_absolute_path "C:\\work"
      && is_windows_drive_absolute_path "c:/work"
      && not (is_windows_drive_absolute_path "C:work")
      && Absolute_path_buf.as_ref "/a" = "/a"
      && Absolute_path_buf.deref "/a" = "/a"
      && parse_markdown_hash_location_point "L12C3"
         = Some ("12", Some "3")
      && parse_markdown_hash_location_point "L12" = Some ("12", None)
      && parse_markdown_hash_location_point "12" = None
      && truncate_output_iter [] 
           (Codex_output_truncation_utils.Truncation_bytes 10)
           (fun _ -> 0) [||]
         = [] );
    ( "json_equality_cursor",
      (let cursor =
         Json_cursor.create {|"name": {"a": 1}, "next": 2|} []
       in
       Json_cursor.take_key cursor = Some "name"
       && (match Json_cursor.take_value cursor with
           | Some value ->
               value.Json_cursor.cursor_text = {|{"a": 1}|}
               && cursor.Json_cursor.cursor_text = {|"next": 2|}
           | None -> false))
      && (let cursor = Json_cursor.create "42, 43" [] in
          match Json_cursor.take_value cursor with
          | Some value ->
              value.Json_cursor.cursor_text = "42"
              && cursor.Json_cursor.cursor_text = "43"
          | None -> false) );
    ( "path_uri_utils",
      is_windows_separator (Char.code '\\')
      && is_windows_separator (Char.code '/')
      && not (is_windows_separator (Char.code 'a'))
      && render_opaque_fallback "file:///a" "/a" "posix" = Ok "/a"
      && is_error (render_opaque_fallback "x" "relative" "posix")
      && render_opaque_fallback "x" "C:\\a" "windows" = Ok "C:\\a"
      && contains_sub
           (incompatible_convention "file:///a" "windows") "windows"
      && not (is_error (Path_uri.from_str "file:///a"))
      && validate_common_known_uri "file:///a" = Ok ()
      && is_error (validate_common_known_uri "file://user@/a")
      && is_error (validate_common_known_uri "file:///a?x=1")
      && is_error (validate_common_known_uri "file:///a#frag") );
    ( "model_facing_id_and_redacted",
      not (is_error (Model_environment_id.from_str "env731"))
      && is_error (Model_environment_id.from_str "env0731")
      && decimal_width 0L = 3
      && decimal_width 999L = 3
      && decimal_width 1000L = 6
      && (let secret = ref "s3cret" in
          Redacted_string.deref secret = "s3cret"
          && (Redacted_string.deref_mut secret := "new";
              Redacted_string.deref secret = "new")) );
  ]

let check_count = List.length checks
