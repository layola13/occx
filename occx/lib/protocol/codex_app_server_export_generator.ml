(* Protocol round 13, part 2/5: export.rs generator body (T2 protocol, 2026-12-23;
   transcription only; see codex_schema_generator_facade.ml facade
   header for the full round-13 upstream source note).

   Upstream source for this part: app-server-protocol/src/export.rs (cfg(test)
   generation body): experimental TS/JSON filtering,
   schema bundle + flat-v2 bundle construction, ref
   rewriting, variant-title annotation, index.ts
   generation, header/trim rules (sections 2-3 below). *)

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

(* ============================================================
   2. export.rs generator body: constants + TS filtering

   export.rs is cfg(test)-only upstream (lib_tests.rs); the
   runtime path is precomputed_exports.rs. These are the
   pure/tree forms of its functions: file IO becomes
   (path, contents) tree transforms with the same contexts
   recorded where upstream attaches them. *)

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
    "UserVerificationErrorDetails";
    "UserVerificationFailureReason";
    "UserVerificationInvalidRequestReason";
    "UserVerificationRpcError";
    "UserVerificationUnavailableReason" ]

let special_definitions =
  [ "ClientNotification"; "ClientRequest"; "ServerNotification";
    "ServerRequest" ]

let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

let v1_client_request_methods =
  [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

let excluded_server_notification_methods_for_json =
  [ "rawResponseItem/completed"; "rawResponse/completed" ]

type generate_ts_options = {
  gto_generate_indices : bool;
  gto_ensure_headers : bool;
  gto_run_prettier : bool;
  gto_experimental_api : bool;
}

let generate_ts_options_default =
  { gto_generate_indices = true; gto_ensure_headers = true;
    gto_run_prettier = true; gto_experimental_api = false }

(* ScanState/Depth: tracks brace/bracket/paren/angle depth
   outside strings and comments. Angle depth only decrements
   when positive (a stray '>' in a comparison or arrow does
   not drive it negative); brace/bracket/paren clamp at 0
   via max(0). Line comment ends at newline; block comment
   ends at the first "*/" (previous_char reset so "/*/" does
   not self-close). String escapes consume the next char. *)
type scan_state = {
  mutable sc_brace : int;
  mutable sc_bracket : int;
  mutable sc_paren : int;
  mutable sc_angle : int;
  mutable sc_string : char option;
  mutable sc_escape : bool;
  mutable sc_block_comment : bool;
  mutable sc_line_comment : bool;
  mutable sc_previous : char option;
}

let scan_state_new () =
  { sc_brace = 0; sc_bracket = 0; sc_paren = 0; sc_angle = 0;
    sc_string = None; sc_escape = false; sc_block_comment = false;
    sc_line_comment = false; sc_previous = None }

let scan_in_ignored st =
  st.sc_string <> None || st.sc_block_comment || st.sc_line_comment

let scan_top_level st =
  st.sc_brace = 0 && st.sc_bracket = 0 && st.sc_paren = 0
  && st.sc_angle = 0

let scan_observe st ch =
  if st.sc_line_comment then begin
    if ch = '\n' then st.sc_line_comment <- false;
    st.sc_previous <- Some ch
  end
  else if st.sc_block_comment then begin
    if st.sc_previous = Some '*' && ch = '/' then begin
      st.sc_block_comment <- false;
      st.sc_previous <- None
    end
    else st.sc_previous <- Some ch
  end
  else
    match st.sc_string with
    | Some delim ->
        if st.sc_escape then begin
          st.sc_escape <- false;
          st.sc_previous <- Some ch
        end
        else if ch = '\\' then begin
          st.sc_escape <- true;
          st.sc_previous <- Some ch
        end
        else begin
          if ch = delim then st.sc_string <- None;
          st.sc_previous <- Some ch
        end
    | None ->
        if st.sc_previous = Some '/' && ch = '/' then begin
          st.sc_line_comment <- true;
          st.sc_previous <- Some ch
        end
        else if st.sc_previous = Some '/' && ch = '*' then begin
          st.sc_block_comment <- true;
          st.sc_previous <- Some ch
        end
        else begin
          (match ch with
           | '"' | '\'' -> st.sc_string <- Some ch
           | '{' -> st.sc_brace <- st.sc_brace + 1
           | '}' -> st.sc_brace <- max 0 (st.sc_brace - 1)
           | '[' -> st.sc_bracket <- st.sc_bracket + 1
           | ']' -> st.sc_bracket <- max 0 (st.sc_bracket - 1)
           | '(' -> st.sc_paren <- st.sc_paren + 1
           | ')' -> st.sc_paren <- max 0 (st.sc_paren - 1)
           | '<' -> st.sc_angle <- st.sc_angle + 1
           | '>' when st.sc_angle > 0 -> st.sc_angle <- st.sc_angle - 1
           | _ -> ());
          st.sc_previous <- Some ch
        end

(* split_type_alias: first '=' and LAST ';' in the whole
   file; body between them. None when no '=' or the last
   ';' is not after it. (Imports contain no '='; a default
   value would break this upstream too.) *)
let split_type_alias content =
  match (String.index_opt content '=', String.rindex_opt content ';') with
  | Some eq, Some semi when semi > eq ->
      Some
        ( String.sub content 0 (eq + 1),
          String.sub content (eq + 1) (semi - eq - 1),
          String.sub content semi (String.length content - semi) )
  | _ -> None

let find_top_level_brace_span input =
  let st = scan_state_new () in
  let open_index = ref None in
  let result = ref None in
  let i = ref 0 in
  while !result = None && !i < String.length input do
    let ch = input.[!i] in
    if (not (scan_in_ignored st)) && ch = '{' && scan_top_level st then
      open_index := Some !i;
    scan_observe st ch;
    if
      (not (scan_in_ignored st)) && ch = '}' && scan_top_level st
      && !open_index <> None
    then result := Some (Option.get !open_index, !i);
    incr i
  done;
  !result

(* type_body_brace_span: after the first '=' if present,
   else after "export interface". Note the '=' branch wins
   even for interfaces with default type parameters. *)
let type_body_brace_span content =
  match String.index_opt content '=' with
  | Some eq -> (
      let after = String.sub content (eq + 1)
                    (String.length content - eq - 1) in
      match find_top_level_brace_span after with
      | Some (o, c) -> Some (eq + 1 + o, eq + 1 + c)
      | None -> None)
  | None -> (
      let marker = "export interface" in
      match find_sub_from content marker 0 with
      | None -> None
      | Some idx ->
          let start = idx + String.length marker in
          let after =
            String.sub content start (String.length content - start)
          in
          match find_top_level_brace_span after with
          | Some (o, c) -> Some (start + o, start + c)
          | None -> None)

let split_top_level_multi input delimiters =
  let st = scan_state_new () in
  let start = ref 0 in
  let parts = ref [] in
  for i = 0 to String.length input - 1 do
    let ch = input.[i] in
    if
      (not (scan_in_ignored st)) && scan_top_level st
      && List.mem ch delimiters
    then begin
      let part = trim (String.sub input !start (i - !start)) in
      if part <> "" then parts := part :: !parts;
      start := i + 1
    end;
    scan_observe st ch
  done;
  let tail =
    trim (String.sub input !start (String.length input - !start))
  in
  if tail <> "" then parts := tail :: !parts;
  List.rev !parts

let split_top_level input delimiter = split_top_level_multi input [ delimiter ]

(* parse_string_literal: quote-delimited, backslash escapes
   the next char (kept verbatim in the literal -- upstream
   does not unescape), returns (literal, bytes consumed). *)
let parse_string_literal input =
  if input = "" then None
  else
    let quote = input.[0] in
    if quote <> '"' && quote <> '\'' then None
    else
      let rec go i escape =
        if i >= String.length input then None
        else if escape then go (i + 1) false
        else if input.[i] = '\\' then go (i + 1) true
        else if input.[i] = quote then
          Some (String.sub input 1 (i - 1), i + 1)
        else go (i + 1) false
      in
      go 1 false

let is_ident_char ch =
  (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')
  || (ch >= '0' && ch <= '9') || ch = '_'

let strip_leading_block_comments input =
  let rec go rest =
    let rest = trim rest in
    if starts_with "/*" rest then
      match find_sub_from rest "*/" 2 with
      | Some idx ->
          go (String.sub rest (idx + 2) (String.length rest - idx - 2))
      | None -> rest
    else rest
  in
  (* upstream trims only the start; trailing space is kept
     for the property parser, which trims again *)
  go input

(* parse_property_name: string-literal name or identifier,
   optional '?' (only after identifier form), then ':'.
   Anything else is not a property (kept by filters). *)
let parse_property_name input =
  let trimmed = trim input in
  if trimmed = "" then None
  else
    match parse_string_literal trimmed with
    | Some (literal, consumed) ->
        let rest =
          trim (String.sub trimmed consumed
                  (String.length trimmed - consumed))
        in
        if starts_with ":" rest then Some literal else None
    | None ->
        let rec ident_end i =
          if i < String.length trimmed && is_ident_char trimmed.[i]
          then ident_end (i + 1)
          else i
        in
        let e = ident_end 0 in
        if e = 0 then None
        else
          let name = String.sub trimmed 0 e in
          let rest =
            trim (String.sub trimmed e (String.length trimmed - e))
          in
          let rest =
            if starts_with "?" rest then
              trim (String.sub rest 1 (String.length rest - 1))
            else rest
          in
          if starts_with ":" rest then Some name else None

let parse_property input =
  match parse_property_name input with
  | None -> None
  | Some name -> (
      match String.index_opt input ':' with
      | None -> None
      | Some colon ->
          Some
            ( name,
              trim (String.sub input (colon + 1)
                      (String.length input - colon - 1)) ))

(* extract_discriminator_from_arm: first top-level brace
   span of the arm, comma-split fields, property named
   [discriminator] whose value starts with a string literal. *)
let extract_discriminator_from_arm arm discriminator =
  match find_top_level_brace_span arm with
  | None -> None
  | Some (o, c) ->
      let inner = String.sub arm (o + 1) (c - o - 1) in
      List.find_map
        (fun field ->
          match parse_property field with
          | Some (name, value) when name = discriminator -> (
              match parse_string_literal (trim value) with
              | Some (literal, _) -> Some literal
              | None -> None)
          | _ -> None)
        (split_top_level inner ',')

(* parse_imported_type_name: only single-name
   `import type { X } from ...` lines are prunable;
   comma lists and `as` aliases are never pruned. *)
let parse_imported_type_name line =
  let line = trim line in
  if not (starts_with "import type {" line) then None
  else
    let rest =
      String.sub line 13 (String.length line - 13)
    in
    match find_sub_from rest "} from " 0 with
    | None -> None
    | Some idx ->
        let name = trim (String.sub rest 0 idx) in
        if name = "" || contains_sub name "," || contains_sub name " as "
        then None
        else Some name

(* prune_unused_type_imports: substring containment in the
   (filtered) alias body decides usage -- a name appearing
   inside a longer identifier or string still counts. *)
let prune_unused_type_imports content type_alias_body =
  let trailing_newline = ends_with "\n" content in
  let lines =
    List.filter
      (fun line ->
        match parse_imported_type_name line with
        | Some name -> contains_sub type_alias_body name
        | None -> true)
      (split_on_char_keep_empty '\n' content
       |> fun ls ->
       if trailing_newline then
         match List.rev ls with "" :: rest -> List.rev rest | _ -> ls
       else ls)
  in
  String.concat "\n" lines ^ if trailing_newline then "\n" else ""

(* filter_request_ts_contents: drop union arms whose method
   discriminator is experimental (empty method strings in
   the list are ignored first), rejoin with " | ", prune
   imports against the new body. No alias shape = unchanged. *)
let filter_request_ts_contents content experimental_methods =
  match split_type_alias content with
  | None -> content
  | Some (prefix, body, suffix) ->
      let methods =
        List.filter (fun m -> m <> "") experimental_methods
      in
      let arms = split_top_level body '|' in
      let kept =
        List.filter
          (fun arm ->
            match extract_discriminator_from_arm arm "method" with
            | None -> true
            | Some method_ -> not (List.mem method_ methods))
          arms
      in
      let new_body = String.concat " | " kept in
      let content = prefix ^ new_body ^ suffix in
      let scope =
        match split_type_alias content with
        | Some (_, filtered_body, _) -> filtered_body
        | None -> new_body
      in
      prune_unused_type_imports content scope

(* filter_experimental_type_fields_ts_contents: split the
   type body on top-level ',' or ';', drop fields whose
   property name (after leading block comments) is
   experimental, rejoin with ", ", prune imports. Fields
   that do not parse as properties are kept. *)
let filter_experimental_type_fields_ts_contents content field_names =
  match type_body_brace_span content with
  | None -> content
  | Some (o, c) ->
      let inner = String.sub content (o + 1) (c - o - 1) in
      let fields = split_top_level_multi inner [ ','; ';' ] in
      let kept =
        List.filter
          (fun field ->
            match
              parse_property_name (strip_leading_block_comments field)
            with
            | None -> true
            | Some name -> not (List.mem name field_names))
          fields
      in
      let new_inner = String.concat ", " kept in
      let content =
        String.sub content 0 (o + 1) ^ new_inner
        ^ String.sub content c (String.length content - c)
      in
      let scope =
        match split_type_alias content with
        | Some (_, body, _) -> body
        | None -> new_inner
      in
      prune_unused_type_imports content scope

(* experimental_method_types: union of client/server param
   and response type entries plus the dependency table,
   each entry trimmed, empty skipped, name = text after the
   last "::" (stringify! paths like "v2 :: Foo" keep their
   spaces upstream; collect trims the entry only, so the
   extracted name may carry a leading space -- reproduced
   by not trimming the name). *)
let collect_experimental_type_names entries acc =
  List.fold_left
    (fun acc entry ->
      let trimmed = trim entry in
      if trimmed = "" then acc
      else
        let name =
          match find_sub_from trimmed "::" 0 with
          | None -> trimmed
          | Some _ ->
              let rec last i =
                match find_sub_from trimmed "::" (i + 2) with
                | Some j -> last j
                | None -> i
              in
              let i = last 0 in
              String.sub trimmed (i + 2)
                (String.length trimmed - i - 2)
        in
        if name = "" || List.mem name acc then acc else name :: acc)
    acc entries

let experimental_method_types () =
  []
  |> collect_experimental_type_names
       experimental_client_method_param_types
  |> collect_experimental_type_names
       experimental_client_method_response_types
  |> collect_experimental_type_names
       experimental_client_method_dependency_types
  |> collect_experimental_type_names
       experimental_server_method_param_types
  |> collect_experimental_type_names
       experimental_server_method_response_types

(* remove_generated_type_entries: for each type name remove
   <name>.<ext>, v1/<name>.<ext>, v2/<name>.<ext> from the
   tree (file form removes the same paths if they exist,
   context "Failed to remove {path}"). *)
let remove_generated_type_entries tree type_names extension =
  List.filter
    (fun (path, _) ->
      not
        (List.exists
           (fun type_name ->
             path = type_name ^ "." ^ extension
             || path = "v1/" ^ type_name ^ "." ^ extension
             || path = "v2/" ^ type_name ^ "." ^ extension)
           type_names))
    tree

let file_stem path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some i -> String.sub base 0 i
  | None -> base

let file_extension path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some i ->
      Some (String.sub base (i + 1) (String.length base - i - 1))
  | None -> None

(* filter_experimental_ts_tree: request unions first, then
   per-file experimental fields (McpServerElicitation-
   RequestParams also gets the user-verification filter,
   applied before field filtering on the same content),
   then remove experimental type entries. *)
let filter_experimental_ts_tree tree =
  let tree =
    List.map
      (fun (path, content) ->
        if path = "ClientRequest.ts" then
          ( path,
            filter_request_ts_contents content
              experimental_client_methods )
        else if path = "ServerRequest.ts" then
          ( path,
            filter_request_ts_contents content
              experimental_server_methods )
        else (path, content))
      tree
  in
  let fields_by_type =
    List.fold_left
      (fun acc f ->
        let existing =
          match List.assoc_opt f.ef_type_name acc with
          | Some xs -> xs
          | None -> []
        in
        (f.ef_type_name, f.ef_field_name :: existing)
        :: List.remove_assoc f.ef_type_name acc)
      [] experimental_fields_registry
  in
  let tree =
    List.map
      (fun (path, content) ->
        let content =
          if file_stem path = "McpServerElicitationRequestParams"
          then Regexp_pydantic.filter_ts content
          else content
        in
        match List.assoc_opt (file_stem path) fields_by_type with
        | None -> (path, content)
        | Some names ->
            ( path,
              filter_experimental_type_fields_ts_contents content
                names ))
      tree
  in
  remove_generated_type_entries tree (experimental_method_types ()) "ts"

(* trim_trailing_line_whitespace: per line (split_inclusive
   '\n'), strip trailing spaces/tabs only; '\r' is kept. *)
let trim_trailing_line_whitespace content =
  let buf = Buffer.create (String.length content) in
  let rec go i =
    if i < String.length content then
      match String.index_from_opt content i '\n' with
      | Some j ->
          let line = String.sub content i (j - i) in
          Buffer.add_string buf (trim_end_chars [ ' '; '\t' ] line);
          Buffer.add_char buf '\n';
          go (j + 1)
      | None ->
          let line =
            String.sub content i (String.length content - i)
          in
          Buffer.add_string buf (trim_end_chars [ ' '; '\t' ] line)
  in
  go 0;
  Buffer.contents buf

let prepend_header_if_missing content =
  if starts_with generated_ts_header content then content
  else generated_ts_header ^ content

(* index_ts_entries: sorted deduped stems of .ts paths,
   excluding "index" and "EventMsg", one re-export line
   each, plus `export * as v2 from "./v2";` when asked. *)
let index_ts_entries paths has_v2_ts =
  let stems =
    paths
    |> List.filter (fun p -> file_extension p = Some "ts")
    |> List.map file_stem
    |> List.filter (fun stem -> stem <> "index" && stem <> "EventMsg")
    |> dedup_sorted
  in
  let buf = Buffer.create 256 in
  List.iter
    (fun name ->
      Buffer.add_string buf
        (Printf.sprintf "export type { %s } from \"./%s\";\n" name name))
    stems;
  if has_v2_ts then
    Buffer.add_string buf "export * as v2 from \"./v2\";\n";
  Buffer.contents buf

(* generate_index_ts_tree: root index from depth-1 keys,
   has_v2 = any v2/*.ts with stem <> index; v2 index from
   v2/ keys when non-empty. Tree form writes NO header
   (the file form prepends it via generated_index_ts_
   with_header; precomputed write adds headers by option). *)
let generate_index_ts_tree tree =
  let root_entries =
    List.filter_map
      (fun (path, _) ->
        if contains_sub path "/" then None else Some path)
      tree
  in
  let has_v2_ts =
    List.exists
      (fun (path, _) ->
        starts_with "v2/" path
        && (not (contains_sub
                   (String.sub path 3 (String.length path - 3)) "/"))
        && file_extension path = Some "ts"
        && file_stem path <> "index")
      tree
  in
  let tree =
    ("index.ts", index_ts_entries root_entries has_v2_ts)
    :: List.remove_assoc "index.ts" tree
  in
  let v2_entries =
    List.filter_map
      (fun (path, _) ->
        if
          starts_with "v2/" path
          && not
               (contains_sub
                  (String.sub path 3 (String.length path - 3)) "/")
        then Some path
        else None)
      tree
  in
  if v2_entries = [] then tree
  else
    ("v2/index.ts", index_ts_entries v2_entries false)
    :: List.remove_assoc "v2/index.ts" tree


(* ============================================================
   3. export.rs JSON Schema generation body

   GeneratedSchema { namespace, logical_name, value,
   in_v1_dir }; write_json_schema_with_return transforms a
   schemars schema_for!(T) value; build_schema_bundle merges
   them under definitions (+ definitions.v2 namespace map);
   build_flat_v2_schema flattens for Python codegen. *)

type generated_schema = {
  gs_namespace : string option;
  gs_logical_name : string;
  gs_value : J.t;
  gs_in_v1_dir : bool;
}

(* split_namespace: first "::" only; "v2::a::B" -> ("v2",
   "a::B"). *)
let split_namespace name =
  match find_sub_from name "::" 0 with
  | None -> (None, name)
  | Some i ->
      ( Some (String.sub name 0 i),
        String.sub name (i + 2) (String.length name - i - 2) )

let to_pascal_case_export input =
  (* export.rs to_pascal_case: '_'/'-' set capitalize_next
     and are dropped; other chars kept as-is (slashes and
     dots survive -- the Python variant differs). *)
  let buf = Buffer.create (String.length input) in
  let capitalize_next = ref true in
  String.iter
    (fun c ->
      if c = '_' || c = '-' then capitalize_next := true
      else if !capitalize_next then begin
        Buffer.add_string buf
          (String.uppercase_ascii (String.make 1 c));
        capitalize_next := false
      end
      else Buffer.add_char buf c)
    input;
  Buffer.contents buf

let discriminator_keys_export =
  [ "type"; "method"; "mode"; "status"; "role"; "reason" ]

(* string_literal: const string, else FIRST enum entry if
   string (even when enum has several values). *)
let string_literal value =
  match obj_get_string "const" value with
  | Some s -> Some s
  | None -> (
      match obj_get "enum" value with
      | Some (J.Array (J.String s :: _)) -> Some s
      | _ -> None)

let literal_from_property props key =
  match List.assoc_opt key props with
  | Some v -> string_literal v
  | None -> None

(* variant_definition_name (export.rs): method literal
   first (Request/Notification suffix rules), then type
   literal (EventMsg suffix), then single-property shape,
   then single-required shape. *)
let variant_definition_name_export base variant =
  let from_literal literal =
    let pascal = to_pascal_case_export literal in
    match base with
    | "ClientRequest" | "ServerRequest" -> pascal ^ "Request"
    | "ClientNotification" | "ServerNotification" ->
        pascal ^ "Notification"
    | "EventMsg" -> pascal ^ "EventMsg"
    | _ -> pascal ^ base
  in
  match obj_get "properties" variant with
  | Some (J.Object props) -> (
      match literal_from_property props "method" with
      | Some literal -> Some (from_literal literal)
      | None -> (
          match literal_from_property props "type" with
          | Some literal ->
              let pascal = to_pascal_case_export literal in
              Some
                (if base = "EventMsg" then pascal ^ "EventMsg"
                 else pascal ^ base)
          | None ->
              if List.length props = 1 then
                let key, value = List.hd props in
                let pascal =
                  match string_literal value with
                  | Some lit -> to_pascal_case_export lit
                  | None -> to_pascal_case_export key
                in
                Some (pascal ^ base)
              else
                match obj_get "required" variant with
                | Some (J.Array [ J.String key ]) ->
                    Some (to_pascal_case_export key ^ base)
                | _ -> None))
  | _ -> (
      match obj_get "required" variant with
      | Some (J.Array [ J.String key ]) ->
          Some (to_pascal_case_export key ^ base)
      | _ -> None)

let variant_title value = obj_get_string "title" value

(* set_discriminator_titles: for each discriminator key
   whose schema is a string literal and has no title yet,
   title = owner + Pascal(key). Existing titles win. *)
let set_discriminator_titles props owner =
  List.map
    (fun (key, prop_schema) ->
      if
        List.mem key discriminator_keys_export
        && string_literal prop_schema <> None
        && not (obj_has "title" prop_schema)
      then
        ( key,
          obj_set "title"
            (J.String (owner ^ to_pascal_case_export key))
            prop_schema )
      else (key, prop_schema))
    props

let variant_title_collision_key base generated_name variant =
  let parts = ref [ "base=" ^ base; "generated=" ^ generated_name ] in
  (match obj_get "properties" variant with
   | Some (J.Object props) ->
       List.iter
         (fun key ->
           match literal_from_property props key with
           | Some value -> parts := !parts @ [ key ^ "=" ^ value ]
           | None -> ())
         discriminator_keys_export;
       List.iter
         (fun (key, value) ->
           if not (List.mem key discriminator_keys_export) then
             match string_literal value with
             | Some literal ->
                 parts :=
                   !parts @ [ "literal:" ^ key ^ "=" ^ literal ]
             | None -> ())
         props;
       if List.length props = 1 then
         parts := !parts @ [ "only_property=" ^ fst (List.hd props) ]
   | _ -> ());
  (match obj_get "required" variant with
   | Some (J.Array [ J.String key ]) ->
       parts := !parts @ [ "required_only=" ^ key ]
   | _ -> ());
  if List.length !parts = 2 then
    parts := !parts @ [ "variant=" ^ J.to_string variant ];
  String.concat "|" !parts

exception Schema_generation_panic of string

(* annotate_schema / annotate_object / annotate_variant_list:
   - owner title + properties -> discriminator titles;
   - oneOf/anyOf variant lists: untitled variants get a
     generated title from variant_definition_name(base);
     collision with an existing/generated title panics
     "Variant title naming collision detected: {key}
     (generated name: {name})";
   - definitions/$defs recurse with base = definition name;
   - properties/items/additionalProperties recurse with the
     same base; every other key recurses too (so titles
     inside e.g. "not"/"contains" are annotated as well).
   Order: discriminator titles, oneOf, anyOf, definitions,
   $defs, properties, items, additionalProperties, rest. *)
let rec annotate_schema base value =
  match value with
  | J.Object _ -> annotate_object base value
  | J.Array xs -> J.Array (List.map (annotate_schema base) xs)
  | leaf -> leaf

and annotate_object base map =
  let map =
    match (variant_title map, obj_get "properties" map) with
    | Some owner, Some (J.Object props) ->
        obj_set "properties"
          (J.Object (set_discriminator_titles props owner))
          map
    | _ -> map
  in
  let map =
    List.fold_left
      (fun map key ->
        match obj_get key map with
        | Some (J.Array variants) ->
            obj_set key
              (J.Array (annotate_variant_list base variants))
              map
        | _ -> map)
      map [ "oneOf"; "anyOf" ]
  in
  let map =
    List.fold_left
      (fun map key ->
        match obj_get key map with
        | Some (J.Object defs) ->
            obj_set key
              (J.Object
                 (List.map
                    (fun (name, schema) ->
                      (name, annotate_schema (Some name) schema))
                    defs))
              map
        | _ -> map)
      map [ "definitions"; "$defs" ]
  in
  let map =
    match obj_get "properties" map with
    | Some (J.Object props) ->
        obj_set "properties"
          (J.Object
             (List.map
                (fun (k, v) -> (k, annotate_schema base v))
                props))
          map
    | _ -> map
  in
  let map =
    List.fold_left
      (fun map key ->
        match obj_get key map with
        | Some v -> obj_set key (annotate_schema base v) map
        | None -> map)
      map [ "items"; "additionalProperties" ]
  in
  obj_map_values
    (fun key child ->
      if
        List.mem key
          [ "oneOf"; "anyOf"; "definitions"; "$defs"; "properties";
            "items"; "additionalProperties" ]
      then child
      else annotate_schema base child)
    map

and annotate_variant_list base variants =
  let seen =
    ref (List.filter_map variant_title variants)
  in
  List.map
    (fun variant ->
      let variant_name = ref (variant_title variant) in
      let variant =
        if !variant_name = None then
          match base with
          | Some base_name -> (
              match variant_definition_name_export base_name variant with
              | Some name ->
                  if List.mem name !seen then
                    raise
                      (Schema_generation_panic
                         (Printf.sprintf
                            "Variant title naming collision \
                             detected: %s (generated name: %s)"
                            (variant_title_collision_key base_name name
                               variant)
                            name));
                  seen := name :: !seen;
                  variant_name := Some name;
                  obj_set "title" (J.String name) variant
              | None -> variant)
          | None -> variant
        else variant
      in
      let variant =
        match (!variant_name, obj_get "properties" variant) with
        | Some name, Some (J.Object props) ->
            obj_set "properties"
              (J.Object (set_discriminator_titles props name))
              variant
        | _ -> variant
      in
      annotate_schema base variant)
    variants

(* keep_enum_open_ended: oneOf -> anyOf plus a trailing
   {"type":["string","object"]} fallback branch. Only when
   oneOf exists; an existing anyOf is overwritten. *)
let keep_enum_open_ended schema =
  match obj_get "oneOf" schema with
  | Some (J.Array variants) ->
      let fallback =
        J.Object
          [ ("type", J.Array [ J.String "string"; J.String "object" ]) ]
      in
      schema |> obj_remove "oneOf"
      |> obj_set "anyOf" (J.Array (variants @ [ fallback ]))
  | _ -> schema

(* add_server_notification_emitted_at_to_json_schema:
   properties is REPLACED (not merged) with the single
   emittedAtMs property; optional by absence from required.
   Non-object schema errors. *)
let add_server_notification_emitted_at schema =
  match schema with
  | J.Object _ ->
      Ok
        (obj_set "properties"
           (J.Object
              [ ( "emittedAtMs",
                  J.Object
                    [ ( "description",
                        J.String
                          "Unix timestamp (in milliseconds) when \
                           app-server emitted this notification." );
                      ("format", J.String "int64");
                      ("type", J.String "integer") ] ) ])
           schema)
  | _ ->
      Error "expected ServerNotification schema to be an object"

(* detect_numbered_definition_collisions: a definition
   whose name is another definition's name plus trailing
   digits panics (schemars numbered helpers must be
   renamed explicitly). *)
let detect_numbered_definition_collisions schema_name defs_key defs =
  List.iter
    (fun (generated_name, _) ->
      let rec strip i =
        if i > 0 && generated_name.[i - 1] >= '0'
           && generated_name.[i - 1] <= '9'
        then strip (i - 1)
        else i
      in
      let base_name =
        String.sub generated_name 0 (strip (String.length generated_name))
      in
      if base_name <> generated_name && List.mem_assoc base_name defs
      then
        raise
          (Schema_generation_panic
             (Printf.sprintf
                "Numbered definition naming collision detected: \
                 schema=%s|container=%s|generated=%s|base=%s"
                schema_name defs_key generated_name base_name)))
    defs

let enforce_numbered_definition_collision_overrides schema_name schema =
  List.iter
    (fun defs_key ->
      match obj_get defs_key schema with
      | Some (J.Object defs) ->
          detect_numbered_definition_collisions schema_name defs_key defs
      | _ -> ())
    [ "definitions"; "$defs" ]

(* strip_method_variants_from_json_schema: drop oneOf
   variants whose properties.method is a string literal in
   the set, then prune definitions to those reachable from
   outside the definitions map. *)
let is_method_variant_in_set value methods =
  match obj_get "properties" value with
  | Some (J.Object props) -> (
      match List.assoc_opt "method" props with
      | Some method_schema -> (
          match string_literal method_schema with
          | Some m -> List.mem m methods
          | None -> false)
      | None -> false)
  | _ -> false

let collect_local_definition_ref_here defs_key value acc =
  match obj_get_string "$ref" value with
  | Some reference ->
      let prefix = "#/" ^ defs_key ^ "/" in
      if starts_with prefix reference then
        let rest =
          String.sub reference (String.length prefix)
            (String.length reference - String.length prefix)
        in
        let name =
          match String.index_opt rest '/' with
          | Some i -> String.sub rest 0 i
          | None -> rest
        in
        if List.mem name acc then acc else name :: acc
      else acc
  | None -> acc

let rec collect_local_definition_refs defs_key value acc =
  let acc = collect_local_definition_ref_here defs_key value acc in
  match value with
  | J.Object fs ->
      List.fold_left
        (fun acc (_, v) -> collect_local_definition_refs defs_key v acc)
        acc fs
  | J.Array xs ->
      List.fold_left
        (fun acc v -> collect_local_definition_refs defs_key v acc)
        acc xs
  | _ -> acc

let rec collect_refs_excluding_maps defs_key value acc =
  let acc =
    match value with
    | J.Object fs ->
        List.fold_left
          (fun acc (key, child) ->
            if key = defs_key || key = "$defs" || key = "definitions"
            then acc
            else collect_refs_excluding_maps defs_key child acc)
          acc fs
    | J.Array xs ->
        List.fold_left
          (fun acc v -> collect_refs_excluding_maps defs_key v acc)
          acc xs
    | _ -> acc
  in
  collect_local_definition_ref_here defs_key value acc

let reachable_local_definitions schema defs_key =
  match obj_get defs_key schema with
  | Some (J.Object definitions) ->
      let rec expand reachable =
        let grown =
          List.fold_left
            (fun acc name ->
              match List.assoc_opt name definitions with
              | Some def_schema ->
                  collect_local_definition_refs defs_key def_schema acc
              | None -> acc)
            reachable reachable
        in
        if List.length grown = List.length reachable then reachable
        else expand grown
      in
      expand (collect_refs_excluding_maps defs_key schema [])
  | _ -> []

let strip_method_variants_from_json_schema schema methods =
  let schema =
    match obj_get "oneOf" schema with
    | Some (J.Array variants) ->
        obj_set "oneOf"
          (J.Array
             (List.filter
                (fun v -> not (is_method_variant_in_set v methods))
                variants))
          schema
    | _ -> schema
  in
  let reachable = reachable_local_definitions schema "definitions" in
  match obj_get "definitions" schema with
  | Some (J.Object defs) ->
      obj_set "definitions"
        (J.Object
           (List.filter (fun (name, _) -> List.mem name reachable) defs))
        schema
  | _ -> schema

(* write_json_schema_with_return pure transform: given the
   schemars value and the requested name, produce the
   GeneratedSchema plus the optional file write (path +
   pretty text). Special cases by file stem, in order:
   ClientRequest strips v1 methods; ServerNotification
   strips excluded methods then adds emittedAtMs;
   DynamicToolCallResponse oneOf is replaced by the three
   required-key branches; definitions.CodexErrorInfo is
   kept open-ended; numbered collisions panic; annotate
   with base = file stem. v1 names outside the allowlist
   skip all transforms and the file write. IGNORED
   definitions skip the write but still return a schema.
   Namespace "v1"/None -> no namespace; other ns kept. *)
type schema_write = { sw_path : string; sw_text : string }

let transform_generated_schema ~name schema_value =
  let file_stem = trim name in
  let raw_namespace, logical_name = split_namespace file_stem in
  let include_in_json_codegen =
    raw_namespace <> Some "v1"
    || List.mem logical_name json_v1_allowlist
  in
  let value = ref schema_value in
  let error = ref None in
  if include_in_json_codegen then begin
    if file_stem = "ClientRequest" then
      value :=
        strip_method_variants_from_json_schema !value
          v1_client_request_methods
    else if file_stem = "ServerNotification" then begin
      value :=
        strip_method_variants_from_json_schema !value
          excluded_server_notification_methods_for_json;
      match add_server_notification_emitted_at !value with
      | Ok v -> value := v
      | Error e -> error := Some e
    end
    else if file_stem = "DynamicToolCallResponse" then
      value :=
        obj_set "oneOf"
          (J.Array
             (List.map
                (fun key ->
                  J.Object
                    [ ("required", J.Array [ J.String key ]) ])
                [ "contentItems"; "structuredContent";
                  "errorMessage" ]))
          !value;
    (match obj_get "definitions" !value with
     | Some (J.Object defs) -> (
         match List.assoc_opt "CodexErrorInfo" defs with
         | Some error_schema ->
             value :=
               obj_set "definitions"
                 (J.Object
                    (List.map
                       (fun (k, v) ->
                         if k = "CodexErrorInfo" then
                           (k, keep_enum_open_ended error_schema)
                         else (k, v))
                       defs))
                 !value
         | None -> ())
     | _ -> ());
    enforce_numbered_definition_collision_overrides file_stem !value;
    value := annotate_schema (Some file_stem) !value
  end;
  match !error with
  | Some e -> Error e
  | None ->
      let out_path =
        match raw_namespace with
        | Some ns -> ns ^ "/" ^ logical_name ^ ".json"
        | None -> file_stem ^ ".json"
      in
      let write =
        if
          include_in_json_codegen
          && not (List.mem logical_name ignored_definitions)
        then
          Some
            { sw_path = out_path;
              sw_text = write_pretty_json_text !value }
        else None
      in
      let namespace =
        match raw_namespace with
        | Some "v1" | None -> None
        | Some ns -> Some ns
      in
      Ok
        ( { gs_namespace = namespace; gs_logical_name = logical_name;
            gs_value = !value; gs_in_v1_dir = raw_namespace = Some "v1" },
          write )

(* Ref rewriting family. All walk objects/arrays; only the
   "$ref" string value is rewritten, via replace (every
   occurrence) for rewrite_ref_prefix, via prefix rules
   for the namespace forms. *)
let rewrite_ref_value f value =
  map_json
    (fun v ->
      match obj_get_string "$ref" v with
      | Some reference ->
          Some (obj_set "$ref" (J.String (f reference)) v)
      | None -> None)
    value

let rewrite_ref_prefix value prefix replacement =
  rewrite_ref_value
    (fun reference -> replace_all reference prefix replacement)
    value

let rewrite_refs_to_namespace value ns =
  rewrite_ref_value
    (fun reference ->
      let prefix = "#/definitions/" in
      if starts_with prefix reference then
        let suffix =
          String.sub reference (String.length prefix)
            (String.length reference - String.length prefix)
        in
        if starts_with (ns ^ "/") suffix then reference
        else "#/definitions/" ^ ns ^ "/" ^ suffix
      else reference)
    value

let collect_namespaced_types schemas =
  List.fold_left
    (fun acc schema ->
      match schema.gs_namespace with
      | None -> acc
      | Some ns ->
          let add acc name =
            if List.mem_assoc name acc then acc else (name, ns) :: acc
          in
          let acc = add acc schema.gs_logical_name in
          List.fold_left
            (fun acc key ->
              match obj_get key schema.gs_value with
              | Some (J.Object defs) ->
                  List.fold_left
                    (fun acc (name, _) -> add acc name)
                    acc defs
              | _ -> acc)
            acc [ "definitions"; "$defs" ])
    [] schemas

let namespace_for_definition name types =
  match List.assoc_opt name types with
  | Some ns -> Some ns
  | None ->
      let rec strip i =
        if i > 0 && name.[i - 1] >= '0' && name.[i - 1] <= '9'
        then strip (i - 1)
        else i
      in
      let trimmed = String.sub name 0 (strip (String.length name)) in
      if trimmed <> name then List.assoc_opt trimmed types else None

let rewrite_refs_to_known_namespaces value types =
  rewrite_ref_value
    (fun reference ->
      let prefix = "#/definitions/" in
      if not (starts_with prefix reference) then reference
      else
        let suffix =
          String.sub reference (String.length prefix)
            (String.length reference - String.length prefix)
        in
        let name, tail =
          match String.index_opt suffix '/' with
          | Some i ->
              ( String.sub suffix 0 i,
                Some
                  (String.sub suffix i (String.length suffix - i)) )
          | None -> (suffix, None)
        in
        match namespace_for_definition name types with
        | Some ns ->
            "#/definitions/" ^ ns ^ "/" ^ name
            ^ Option.value tail ~default:""
        | None -> reference)
    value

let rewrite_named_ref_to_namespace value ns name =
  let direct = "#/definitions/" ^ name in
  let replacement = "#/definitions/" ^ ns ^ "/" ^ name in
  rewrite_ref_value
    (fun reference ->
      if reference = direct then replacement
      else if starts_with (direct ^ "/") reference then
        replacement
        ^ String.sub reference (String.length direct)
            (String.length reference - String.length direct)
      else reference)
    value

(* insert_definition: identical re-insert is Ok; differing
   schema under the same name errors with both titles. *)
let insert_definition definitions name schema location =
  match List.assoc_opt name definitions with
  | Some existing ->
      if Regexp_pydantic.serde_value_equal existing schema then Ok definitions
      else
        let title_of v =
          Option.value (variant_title v) ~default:"<untitled>"
        in
        Error
          (Printf.sprintf
             "schema definition collision in %s: %s (existing \
              title: %s, new title: %s); use #[schemars(rename = \
              \"...\")] to rename one of the conflicting schema \
              definitions"
             location name (title_of existing) (title_of schema))
  | None -> Ok (definitions @ [ (name, schema) ])

let insert_into_namespace definitions namespace name schema =
  let existing =
    match List.assoc_opt namespace definitions with
    | Some (J.Object map) -> map
    | Some _ ->
        raise
          (Schema_generation_panic
             ("expected namespace " ^ namespace ^ " to be an object"))
    | None -> []
  in
  match
    insert_definition existing name schema
      ("namespace `" ^ namespace ^ "`")
  with
  | Error e -> Error e
  | Ok map ->
      Ok
        (if List.mem_assoc namespace definitions then
           List.map
             (fun (k, v) ->
               if k = namespace then (k, J.Object map) else (k, v))
             definitions
         else definitions @ [ (namespace, J.Object map) ])

(* build_schema_bundle: see header comment in upstream.
   Definitions are extracted from each schema, annotated,
   and routed: same-namespace definitions are rewritten and
   inserted into the namespace; definitions owned by a
   DIFFERENT namespace are dropped from the bundle and the
   schema's refs to them are force-rewritten (forced_
   namespace_refs, deduped); v1-dir schemas never route to
   a namespace. SPECIAL_DEFINITIONS extracted copies are
   skipped (the top-level schema wins). Root schema itself
   is inserted last per schema (namespace or root). *)
let build_schema_bundle schemas =
  let namespaced_types = collect_namespaced_types schemas in
  let definitions = ref [] in
  let error = ref None in
  let insert_ns ns name schema =
    match insert_into_namespace !definitions ns name schema with
    | Ok defs -> definitions := defs
    | Error e -> if !error = None then error := Some e
  in
  List.iter
    (fun schema ->
      if
        !error = None
        && not (List.mem schema.gs_logical_name ignored_definitions)
      then begin
        let value =
          match schema.gs_namespace with
          | Some ns -> rewrite_refs_to_namespace schema.gs_value ns
          | None ->
              rewrite_refs_to_known_namespaces schema.gs_value
                namespaced_types
        in
        let value = ref value in
        let forced = ref [] in
        (match obj_get "definitions" !value with
         | Some (J.Object defs) ->
             value := obj_remove "definitions" !value;
             List.iter
               (fun (def_name, def_schema) ->
                 if
                   (not (List.mem def_name ignored_definitions))
                   && not (List.mem def_name special_definitions)
                 then begin
                   let def_schema =
                     annotate_schema (Some def_name) def_schema
                   in
                   let target_namespace =
                     match schema.gs_namespace with
                     | Some ns -> Some ns
                     | None ->
                         if schema.gs_in_v1_dir then None
                         else
                           namespace_for_definition def_name
                             namespaced_types
                   in
                   match target_namespace with
                   | Some ns when schema.gs_namespace = Some ns ->
                       insert_ns ns def_name
                         (rewrite_refs_to_namespace def_schema ns)
                   | Some ns ->
                       if
                         not
                           (List.exists
                              (fun (n, e) -> n = def_name && e = ns)
                              !forced)
                       then forced := !forced @ [ (def_name, ns) ]
                   | None ->
                       definitions :=
                         (match
                            insert_definition !definitions def_name
                              def_schema "definitions"
                          with
                          | Ok defs -> defs
                          | Error _ ->
                              (* upstream: root insert is a plain
                                 Map::insert -- silent replace *)
                              List.map
                                (fun (k, v) ->
                                  if k = def_name then
                                    (k, def_schema)
                                  else (k, v))
                                !definitions
                              |> fun defs ->
                              if List.mem_assoc def_name defs then defs
                              else defs @ [ (def_name, def_schema) ])
                 end)
               defs
         | _ -> ());
        List.iter
          (fun (name, ns) ->
            value := rewrite_named_ref_to_namespace !value ns name)
          !forced;
        match schema.gs_namespace with
        | Some ns -> insert_ns ns schema.gs_logical_name !value
        | None ->
            definitions :=
              if List.mem_assoc schema.gs_logical_name !definitions
              then
                List.map
                  (fun (k, v) ->
                    if k = schema.gs_logical_name then (k, !value)
                    else (k, v))
                  !definitions
              else !definitions @ [ (schema.gs_logical_name, !value) ]
      end)
    schemas;
  match !error with
  | Some e -> Error e
  | None ->
      Ok
        (J.Object
           [ ("$schema",
              J.String "http://json-schema.org/draft-07/schema#");
             ("title", J.String "CodexAppServerProtocol");
             ("type", J.String "object");
             ("definitions", J.Object !definitions) ])

let collect_non_v2_refs value =
  let rec go value acc =
    let acc =
      match obj_get_string "$ref" value with
      | Some reference ->
          let prefix = "#/definitions/" in
          if
            starts_with prefix reference
            && not (starts_with "#/definitions/v2/" reference)
          then
            let name =
              String.sub reference (String.length prefix)
                (String.length reference - String.length prefix)
            in
            if List.mem name acc then acc else name :: acc
          else acc
      | None -> acc
    in
    match value with
    | J.Object fs -> List.fold_left (fun a (_, v) -> go v a) acc fs
    | J.Array xs -> List.fold_left (fun a v -> go v a) acc xs
    | _ -> acc
  in
  go value []

let collect_definition_dependencies definitions names =
  let rec expand seen =
    let grown =
      List.fold_left
        (fun acc name ->
          match List.assoc_opt name definitions with
          | Some schema ->
              List.fold_left
                (fun acc dep ->
                  if List.mem dep acc then acc else dep :: acc)
                acc (collect_non_v2_refs schema)
          | None -> acc)
        seen seen
    in
    if List.length grown = List.length seen then seen else expand grown
  in
  expand names

let first_ref_with_prefix value prefix =
  let rec go = function
    | J.Object fs as v -> (
        match obj_get_string "$ref" v with
        | Some reference when starts_with prefix reference ->
            Some reference
        | _ -> List.find_map (fun (_, child) -> go child) fs)
    | J.Array xs -> List.find_map go xs
    | _ -> None
  in
  go value

let ensure_no_ref_prefix value prefix label =
  match first_ref_with_prefix value prefix with
  | Some reference ->
      Error
        (Printf.sprintf
           "%s schema still references namespaced definitions; \
            found %s"
           label reference)
  | None -> Ok ()

let collect_missing_definitions value definitions =
  let rec go value acc =
    let acc =
      match obj_get_string "$ref" value with
      | Some reference ->
          let prefix = "#/definitions/" in
          if starts_with prefix reference then
            let rest =
              String.sub reference (String.length prefix)
                (String.length reference - String.length prefix)
            in
            let name =
              match String.index_opt rest '/' with
              | Some i -> String.sub rest 0 i
              | None -> rest
            in
            if List.mem_assoc name definitions || List.mem name acc
            then acc
            else name :: acc
          else acc
      | None -> acc
    in
    match value with
    | J.Object fs -> List.fold_left (fun a (_, v) -> go v a) acc fs
    | J.Array xs -> List.fold_left (fun a v -> go v a) acc xs
    | _ -> acc
  in
  go value []

let ensure_referenced_definitions_present schema label =
  match obj_get "definitions" schema with
  | Some (J.Object definitions) -> (
      match collect_missing_definitions schema definitions with
      | [] -> Ok ()
      | missing ->
          Error
            (Printf.sprintf "%s schema missing definitions: %s" label
               (String.concat ", " (List.sort String.compare missing))))
  | _ -> Error ("expected definitions map in " ^ label ^ " schema")

(* build_flat_v2_schema: flatten definitions.v2, pull shared
   root definitions (ClientRequest/ServerNotification) and
   their non-v2 transitive deps, title += "V2", rewrite
   #/definitions/v2/ refs, then verify no namespaced refs
   remain and every referenced definition exists. Shared
   definitions overwrite same-named flat entries (extend). *)
let build_flat_v2_schema bundle =
  match bundle with
  | J.Object _ -> (
      match obj_get "definitions" bundle with
      | Some (J.Object definitions) -> (
          match List.assoc_opt "v2" definitions with
          | Some (J.Object v2_definitions) ->
              let title =
                Option.value (obj_get_string "title" bundle)
                  ~default:"CodexAppServerProtocol"
              in
              let flat = ref v2_definitions in
              let shared = ref [] in
              let non_v2_refs = ref [] in
              List.iter
                (fun name ->
                  match List.assoc_opt name definitions with
                  | Some schema ->
                      non_v2_refs :=
                        List.fold_left
                          (fun acc r ->
                            if List.mem r acc then acc else r :: acc)
                          !non_v2_refs (collect_non_v2_refs schema);
                      shared := !shared @ [ (name, schema) ]
                  | None -> ())
                flat_v2_shared_definitions;
              List.iter
                (fun name ->
                  if name <> "v2" && not (List.mem_assoc name !flat)
                  then
                    match List.assoc_opt name definitions with
                    | Some schema -> flat := !flat @ [ (name, schema) ]
                    | None -> ())
                (collect_definition_dependencies definitions
                   !non_v2_refs);
              List.iter
                (fun (name, schema) ->
                  flat :=
                    if List.mem_assoc name !flat then
                      List.map
                        (fun (k, v) ->
                          if k = name then (k, schema) else (k, v))
                        !flat
                    else !flat @ [ (name, schema) ])
                !shared;
              let flat_bundle =
                bundle
                |> obj_set "title" (J.String (title ^ "V2"))
                |> obj_set "definitions" (J.Object !flat)
                |> fun b ->
                rewrite_ref_prefix b "#/definitions/v2/"
                  "#/definitions/"
              in
              (match
                 ensure_no_ref_prefix flat_bundle "#/definitions/v2/"
                   "flat v2"
               with
               | Error e -> Error e
               | Ok () -> (
                   match
                     ensure_referenced_definitions_present flat_bundle
                       "flat v2"
                   with
                   | Error e -> Error e
                   | Ok () -> Ok flat_bundle))
          | _ -> Error "expected v2 namespace in bundle definitions")
      | _ -> Error "expected bundle definitions map")
  | _ -> Error "expected bundle root to be an object"

(* Experimental filtering of JSON schemas. *)
let definition_matches_type def_name type_name =
  def_name = type_name || ends_with ("::" ^ type_name) def_name

let is_namespace_map value =
  match value with
  | J.Object map ->
      if List.exists (fun (k, _) -> starts_with "$" k) map then false
      else
        let looks_like_schema =
          List.exists
            (fun k -> List.mem_assoc k map)
            [ "type"; "properties"; "anyOf"; "oneOf"; "allOf" ]
        in
        (not looks_like_schema)
        && List.for_all
             (fun (_, v) -> match v with J.Object _ -> true | _ -> false)
             map
  | _ -> false

let rec remove_property_from_schema schema field_name =
  let schema =
    match obj_get "properties" schema with
    | Some (J.Object props) ->
        obj_set "properties"
          (J.Object
             (List.filter (fun (k, _) -> k <> field_name) props))
          schema
    | _ -> schema
  in
  let schema =
    match obj_get "required" schema with
    | Some (J.Array entries) ->
        obj_set "required"
          (J.Array
             (List.filter
                (fun e -> e <> J.String field_name)
                entries))
          schema
    | _ -> schema
  in
  match obj_get "schema" schema with
  | Some inner ->
      obj_set "schema"
        (remove_property_from_schema inner field_name)
        schema
  | None -> schema

let filter_experimental_fields_in_root schema fields =
  match variant_title schema with
  | None -> schema
  | Some title ->
      List.fold_left
        (fun schema f ->
          if title = f.ef_type_name then
            remove_property_from_schema schema f.ef_field_name
          else schema)
        schema fields

let rec filter_experimental_fields_in_definitions_map definitions fields =
  List.map
    (fun (def_name, def_schema) ->
      if is_namespace_map def_schema then
        match def_schema with
        | J.Object map ->
            ( def_name,
              J.Object
                (filter_experimental_fields_in_definitions_map map
                   fields) )
        | other -> (def_name, other)
      else
        ( def_name,
          List.fold_left
            (fun schema f ->
              if definition_matches_type def_name f.ef_type_name then
                remove_property_from_schema schema f.ef_field_name
              else schema)
            def_schema fields ))
    definitions

let is_experimental_method_variant value methods =
  match obj_get "properties" value with
  | Some (J.Object props) -> (
      match List.assoc_opt "method" props with
      | Some method_schema -> (
          match obj_get_string "const" method_schema with
          | Some m -> List.mem m methods
          | None -> (
              match obj_get "enum" method_schema with
              | Some (J.Array [ J.String m ]) -> List.mem m methods
              | _ -> false))
      | None -> false)
  | _ -> false

let rec prune_experimental_methods_inner methods value =
  match value with
  | J.Array items ->
      J.Array
        (items
         |> List.filter
              (fun item ->
                not (is_experimental_method_variant item methods))
         |> List.map (prune_experimental_methods_inner methods))
  | J.Object map ->
      J.Object
        (List.map
           (fun (k, v) -> (k, prune_experimental_methods_inner methods v))
           map)
  | leaf -> leaf

let prune_experimental_methods bundle methods =
  let methods = List.filter (fun m -> m <> "") methods in
  prune_experimental_methods_inner methods bundle

let rec remove_experimental_definitions_map definitions type_names =
  let kept =
    List.filter
      (fun (def_name, _) ->
        not
          (List.exists
             (fun type_name ->
               definition_matches_type def_name type_name)
             type_names))
      definitions
  in
  List.map
    (fun (name, value) ->
      if is_namespace_map value then
        match value with
        | J.Object map ->
            ( name,
              J.Object
                (remove_experimental_definitions_map map type_names) )
        | other -> (name, other)
      else (name, value))
    kept

(* filter_experimental_schema: root fields, definition
   fields, prune client+server experimental method
   variants everywhere, remove experimental type
   definitions, user-verification filter_json. *)
let filter_experimental_schema bundle =
  let bundle =
    filter_experimental_fields_in_root bundle
      experimental_fields_registry
  in
  let bundle =
    match obj_get "definitions" bundle with
    | Some (J.Object definitions) ->
        obj_set "definitions"
          (J.Object
             (filter_experimental_fields_in_definitions_map definitions
                experimental_fields_registry))
          bundle
    | _ -> bundle
  in
  let bundle =
    prune_experimental_methods bundle experimental_client_methods
  in
  let bundle =
    prune_experimental_methods bundle experimental_server_methods
  in
  let bundle =
    match obj_get "definitions" bundle with
    | Some (J.Object definitions) ->
        obj_set "definitions"
          (J.Object
             (remove_experimental_definitions_map definitions
                (experimental_method_types ())))
          bundle
    | _ -> bundle
  in
  Regexp_pydantic.filter_json bundle

(* generate_json_with_experimental plan shape: envelope
   emitters in order, then v2 extras, then client/server
   param/response/notification schema emitters (macro
   generated, names stringify! of the type), v1 retain,
   bundle, optional experimental filter, write bundle +
   flat v2 bundle, optional per-file experimental filter.
   Recorded as data; execution needs the type registry. *)
let generate_json_envelope_emitters =
  [ "RequestId"; "JSONRPCMessage"; "JSONRPCRequest";
    "JSONRPCNotification"; "JSONRPCResponse"; "JSONRPCError";
    "JSONRPCErrorError"; "ClientRequest"; "ServerRequest";
    "ClientNotification"; "ServerNotification" ]

let generate_json_v2_extra_emitters =
  [ "v2::UserVerificationRpcError";
    "v2::StartupGatewayOAuthChangedNotification";
    "v2::ModelProviderError" ]

let generate_json_bundle_files =
  [ "codex_app_server_protocol.schemas.json";
    "codex_app_server_protocol.v2.schemas.json" ]

let generate_ts_export_order =
  [ "StartupGatewayOAuthChangedNotification"; "ClientRequest";
    "export_client_responses"; "ThreadItemEntry (experimental only)";
    "ClientNotification"; "UserVerificationRpcError";
    "ModelProviderError"; "ServerRequest";
    "export_server_responses"; "ServerNotification";
    "ServerNotificationEnvelope" ]


