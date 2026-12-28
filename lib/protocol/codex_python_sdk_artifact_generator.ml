(* Protocol round 13, part 3/5: Python SDK artifact generation (T2 protocol, 2026-12-23;
   transcription only; see codex_schema_generator_facade.ml facade
   header for the full round-13 upstream source note).

   Upstream source for this part: sdk/python/scripts/update_sdk_artifacts.py
   generation body: bundle normalization, datamodel-
   codegen invocation shape, post-passes, notification
   registry generation, public-API field tables
   (section 4 below). *)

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

(* ============================================================
   4. sdk/python/scripts/update_sdk_artifacts.py body

   Pure transforms over the flat v2 bundle and over the
   generated v2_all.py text. File/process steps are plans
   with upstream wording; the datamodel-code-generator
   invocation is data (flags verbatim). *)

(* _flatten_string_enum_one_of: oneOf of single-string-enum
   branches (only type/enum/description/title keys) becomes
   {type:string, enum:[...]} keeping definition-level
   description/title; branch descriptions are dropped. *)
let py_flatten_string_enum_one_of definition =
  match obj_get "oneOf" definition with
  | Some (J.Array (_ :: _ as branches)) ->
      let values =
        List.fold_left
          (fun acc branch ->
            match acc with
            | None -> None
            | Some values -> (
                match branch with
                | J.Object fs ->
                    let extra =
                      List.exists
                        (fun (k, _) ->
                          not
                            (List.mem k
                               [ "type"; "enum"; "description";
                                 "title" ]))
                        fs
                    in
                    if extra then None
                    else if obj_get_string "type" branch <> Some "string"
                    then None
                    else
                      (match obj_get "enum" branch with
                       | Some (J.Array [ J.String v ]) ->
                           Some (values @ [ v ])
                       | _ -> None)
                | _ -> None))
          (Some []) branches
      in
      (match values with
       | None -> (definition, false)
       | Some values ->
           let out =
             J.Object
               [ ("type", J.String "string");
                 ( "enum",
                   J.Array (List.map (fun v -> J.String v) values) ) ]
           in
           let out =
             match obj_get_string "description" definition with
             | Some d -> obj_set "description" (J.String d) out
             | None -> out
           in
           let out =
             match obj_get_string "title" definition with
             | Some t -> obj_set "title" (J.String t) out
             | None -> out
           in
           (out, true))
  | _ -> (definition, false)

(* _normalize_open_ended_enum (CodexErrorInfo): variants =
   pop oneOf else anyOf (default []); keep variants with an
   "enum" key or whose type is neither "string" nor
   ["string","object"]; append {type:object,
   additionalProperties:{}} unless already present (Value
   equality). Result always lands in anyOf. *)
let py_normalize_open_ended_enum definition =
  let variants, definition =
    match obj_get "oneOf" definition with
    | Some (J.Array vs) -> (vs, obj_remove "oneOf" definition)
    | _ -> (
        match obj_get "anyOf" definition with
        | Some (J.Array vs) -> (vs, definition)
        | _ -> ([], definition))
  in
  let kept =
    List.filter
      (fun variant ->
        obj_has "enum" variant
        ||
        match obj_get "type" variant with
        | Some (J.String "string") -> false
        | Some (J.Array [ J.String "string"; J.String "object" ]) ->
            false
        | _ -> true)
      variants
  in
  let fallback =
    J.Object
      [ ("type", J.String "object");
        ("additionalProperties", J.Object []) ]
  in
  let kept =
    if List.exists (Regexp_pydantic.serde_value_equal fallback) kept then kept
    else kept @ [ fallback ]
  in
  obj_set "anyOf" (J.Array kept) definition

let py_discriminator_keys =
  [ "type"; "method"; "mode"; "state"; "status"; "role"; "reason" ]

(* Python _to_pascal_case: split on non-alphanumeric runs,
   upper first char of each part (rest unchanged), join;
   empty result becomes "Value". Differs from export.rs. *)
let py_to_pascal_case value =
  let parts = ref [] in
  let cur = Buffer.create 16 in
  let flush () =
    if Buffer.length cur > 0 then begin
      parts := Buffer.contents cur :: !parts;
      Buffer.clear cur
    end
  in
  String.iter
    (fun c ->
      if is_ident_char c && c <> '_' then Buffer.add_char cur c
      else flush ())
    value;
  flush ();
  let compact =
    String.concat ""
      (List.map
         (fun part ->
           String.uppercase_ascii (String.sub part 0 1)
           ^ String.sub part 1 (String.length part - 1))
         (List.rev !parts))
  in
  if compact = "" then "Value" else compact

(* Python _string_literal: const, else enum of length
   exactly 1 (export.rs takes the first of any length). *)
let py_string_literal value =
  match obj_get_string "const" value with
  | Some s -> Some s
  | None -> (
      match obj_get "enum" value with
      | Some (J.Array [ J.String s ]) -> Some s
      | _ -> None)

let py_enum_literals value =
  match obj_get "enum" value with
  | Some (J.Array (_ :: _ as items)) ->
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | J.String s :: rest -> go (s :: acc) rest
        | _ -> None
      in
      go [] items
  | _ -> None

(* _variant_definition_name (Python): kind-tagged explicit
   title preservation first, then discriminator keys in
   py order with per-base suffixes (ServerRequest ->
   ServerRequest, ClientNotification -> ClientNotification,
   ServerNotification -> ServerNotification, EventMsg ->
   EventMsg, ClientRequest -> Request), single-property,
   single-required, enum-literal shapes. *)
let py_variant_definition_name base variant =
  let suffix literal =
    let pascal = py_to_pascal_case literal in
    match base with
    | "ClientRequest" -> pascal ^ "Request"
    | "ServerRequest" -> pascal ^ "ServerRequest"
    | "ClientNotification" -> pascal ^ "ClientNotification"
    | "ServerNotification" -> pascal ^ "ServerNotification"
    | "EventMsg" -> pascal ^ "EventMsg"
    | _ -> pascal ^ base
  in
  let from_props =
    match obj_get "properties" variant with
    | Some (J.Object props) -> (
        let kind =
          match List.assoc_opt "kind" props with
          | Some v -> py_string_literal v
          | None -> None
        in
        match kind with
        | Some kind
          when variant_title variant
               = Some (py_to_pascal_case kind ^ base) ->
            variant_title variant
        | _ -> (
            match
              List.find_map
                (fun key ->
                  match List.assoc_opt key props with
                  | Some v -> py_string_literal v
                  | None -> None)
                py_discriminator_keys
            with
            | Some literal -> Some (suffix literal)
            | None ->
                if List.length props = 1 then
                  let key, value = List.hd props in
                  let pascal =
                    match py_string_literal value with
                    | Some lit -> py_to_pascal_case lit
                    | None -> py_to_pascal_case key
                  in
                  Some (pascal ^ base)
                else None))
    | _ -> None
  in
  match from_props with
  | Some _ as hit -> hit
  | None -> (
      match obj_get "required" variant with
      | Some (J.Array [ J.String key ]) ->
          Some (py_to_pascal_case key ^ base)
      | _ -> (
          match py_enum_literals variant with
          | Some [ single ] -> Some (py_to_pascal_case single ^ base)
          | Some _ -> Some (base ^ "Value")
          | None -> None))

let py_variant_collision_key base variant generated_name =
  let parts = ref [ "base=" ^ base; "generated=" ^ generated_name ] in
  (match obj_get "properties" variant with
   | Some (J.Object props) ->
       List.iter
         (fun key ->
           match List.assoc_opt key props with
           | Some v -> (
               match py_string_literal v with
               | Some value -> parts := !parts @ [ key ^ "=" ^ value ]
               | None -> ())
           | None -> ())
         py_discriminator_keys;
       if List.length props = 1 then
         parts := !parts @ [ "only_property=" ^ fst (List.hd props) ]
   | _ -> ());
  (match obj_get "required" variant with
   | Some (J.Array [ J.String key ]) ->
       parts := !parts @ [ "required_only=" ^ key ]
   | _ -> ());
  (match py_enum_literals variant with
   | Some literals ->
       parts := !parts @ [ "enum=" ^ String.concat "|" literals ]
   | None -> ());
  String.concat "|" !parts

(* _annotate_variant_list (Python): rewrite a variant title
   when missing, containing '/', or different from the
   generated name; collision raises RuntimeError with the
   collision key. After recursing, a variant that itself
   has oneOf/anyOf or is a string literal loses its title
   (titled inline union becomes a RootModel otherwise). *)
let rec py_annotate_variant_list base variants =
  let seen =
    ref (List.filter_map variant_title variants)
  in
  List.map
    (fun variant ->
      match variant with
      | J.Object _ ->
          let variant_name = variant_title variant in
          let generated_name =
            match base with
            | Some b -> py_variant_definition_name b variant
            | None -> None
          in
          let variant =
            match generated_name with
            | Some generated
              when variant_name = None
                   || (match variant_name with
                       | Some t -> contains_sub t "/"
                       | None -> false)
                   || variant_name <> Some generated ->
                if
                  List.mem generated !seen
                  && variant_name <> Some generated
                then
                  raise
                    (Schema_generation_panic
                       ("Variant title naming collision detected: "
                        ^ py_variant_collision_key
                            (Option.value base ~default:"<root>")
                            variant generated));
                seen := generated :: !seen;
                obj_set "title" (J.String generated) variant
            | _ -> variant
          in
          let variant = py_annotate_schema base variant in
          if
            obj_has "oneOf" variant || obj_has "anyOf" variant
            || py_string_literal variant <> None
          then obj_remove "title" variant
          else variant
      | other -> other)
    variants

(* _annotate_schema (Python): discriminator property titles
   move to x-title (default owner+Pascal(key)); oneOf/anyOf
   variant lists; definitions/$defs recurse with base=name;
   all other keys recurse with same base. *)
and py_annotate_schema base value =
  match value with
  | J.Array xs -> J.Array (List.map (py_annotate_schema base) xs)
  | J.Object _ ->
      let value =
        match (variant_title value, obj_get "properties" value) with
        | Some owner, Some (J.Object props) ->
            let props =
              List.map
                (fun (key, prop) ->
                  if
                    List.mem key py_discriminator_keys
                    && (match prop with
                        | J.Object _ -> true
                        | _ -> false)
                    && py_string_literal prop <> None
                  then
                    let title =
                      match variant_title prop with
                      | Some t -> t
                      | None -> owner ^ py_to_pascal_case key
                    in
                    ( key,
                      prop |> obj_remove "title"
                      |> obj_set "x-title" (J.String title) )
                  else (key, prop))
                props
            in
            obj_set "properties" (J.Object props) value
        | _ -> value
      in
      let value =
        List.fold_left
          (fun value key ->
            match obj_get key value with
            | Some (J.Array variants) ->
                obj_set key
                  (J.Array (py_annotate_variant_list base variants))
                  value
            | _ -> value)
          value [ "oneOf"; "anyOf" ]
      in
      let value =
        List.fold_left
          (fun value key ->
            match obj_get key value with
            | Some (J.Object defs) ->
                obj_set key
                  (J.Object
                     (List.map
                        (fun (name, schema) ->
                          (name, py_annotate_schema (Some name) schema))
                        defs))
                  value
            | _ -> value)
          value [ "definitions"; "$defs" ]
      in
      obj_map_values
        (fun key child ->
          if List.mem key [ "oneOf"; "anyOf"; "definitions"; "$defs" ]
          then child
          else py_annotate_schema base child)
        value
  | leaf -> leaf

(* _make_chatgpt_account_email_nullable: hard errors when
   definitions/Account/chatgpt variant/email are missing;
   email type becomes ["string","null"] (other keys kept). *)
let py_make_chatgpt_account_email_nullable schema =
  match obj_get "definitions" schema with
  | Some (J.Object definitions) -> (
      match List.assoc_opt "Account" definitions with
      | Some account ->
          let variants =
            match obj_get "oneOf" account with
            | Some (J.Array vs) -> vs
            | _ -> []
          in
          let rec go done_ = function
            | [] -> ([], done_)
            | variant :: rest ->
                if done_ then
                  let vs, d = go true rest in
                  (variant :: vs, d)
                else
                  let is_chatgpt =
                    match obj_get "properties" variant with
                    | Some (J.Object props) -> (
                        match List.assoc_opt "type" props with
                        | Some t ->
                            obj_get "enum" t
                            = Some (J.Array [ J.String "chatgpt" ])
                        | None -> false)
                    | _ -> false
                  in
                  if not is_chatgpt then
                    let vs, d = go false rest in
                    (variant :: vs, d)
                  else
                    match obj_get "properties" variant with
                    | Some (J.Object props)
                      when List.mem_assoc "email" props ->
                        let props =
                          List.map
                            (fun (k, v) ->
                              if k = "email" then
                                ( k,
                                  obj_set "type"
                                    (J.Array
                                       [ J.String "string";
                                         J.String "null" ])
                                    v )
                              else (k, v))
                            props
                        in
                        let variant =
                          obj_set "properties" (J.Object props) variant
                        in
                        let vs, d = go true rest in
                        (variant :: vs, d)
                    | _ ->
                        raise
                          (Schema_generation_panic
                             "ChatGPT account schema is missing email")
          in
          let variants, done_ = go false variants in
          if not done_ then
            raise
              (Schema_generation_panic
                 "Schema bundle is missing the ChatGPT account \
                  variant");
          let account = obj_set "oneOf" (J.Array variants) account in
          obj_set "definitions"
            (J.Object
               (List.map
                  (fun (k, v) ->
                    if k = "Account" then (k, account) else (k, v))
                  definitions))
            schema
      | None ->
          raise
            (Schema_generation_panic
               "Schema bundle is missing the Account definition"))
  | _ ->
      raise
        (Schema_generation_panic
           "Schema bundle is missing definitions")

(* _preserve_guardian_approval_path_wrappers: command and
   applyPatch variants get cwd = $ref AbsolutePathBuf;
   applyPatch also files.items. Missing shapes are silently
   skipped (dict.get defaults), except files/items KeyError
   upstream when applyPatch lacks files -- reproduced as
   panic. *)
let py_preserve_guardian_approval_path_wrappers schema =
  match obj_get "definitions" schema with
  | Some (J.Object definitions) -> (
      match List.assoc_opt "GuardianApprovalReviewAction" definitions with
      | Some action ->
          let variants =
            match obj_get "oneOf" action with
            | Some (J.Array vs) -> vs
            | _ -> []
          in
          let abs_ref =
            J.Object
              [ ("$ref", J.String "#/definitions/AbsolutePathBuf") ]
          in
          let variants =
            List.map
              (fun variant ->
                let kind =
                  match obj_get "properties" variant with
                  | Some (J.Object props) -> (
                      match List.assoc_opt "type" props with
                      | Some t -> obj_get "enum" t
                      | None -> None)
                  | _ -> None
                in
                let is_command =
                  kind = Some (J.Array [ J.String "command" ])
                in
                let is_patch =
                  kind = Some (J.Array [ J.String "applyPatch" ])
                in
                if not (is_command || is_patch) then variant
                else
                  match obj_get "properties" variant with
                  | Some (J.Object props) ->
                      let props =
                        if List.mem_assoc "cwd" props then
                          List.map
                            (fun (k, v) ->
                              if k = "cwd" then (k, abs_ref)
                              else (k, v))
                            props
                        else props @ [ ("cwd", abs_ref) ]
                      in
                      let props =
                        if is_patch then
                          match List.assoc_opt "files" props with
                          | Some files ->
                              List.map
                                (fun (k, v) ->
                                  if k = "files" then
                                    (k, obj_set "items" abs_ref files)
                                  else (k, v))
                                props
                          | None ->
                              raise
                                (Schema_generation_panic "KeyError: 'files'")
                        else props
                      in
                      obj_set "properties" (J.Object props) variant
                  | _ -> variant)
              variants
          in
          let action = obj_set "oneOf" (J.Array variants) action in
          obj_set "definitions"
            (J.Object
               (List.map
                  (fun (k, v) ->
                    if k = "GuardianApprovalReviewAction" then
                      (k, action)
                    else (k, v))
                  definitions))
            schema
      | None -> schema)
  | _ -> schema

(* _normalized_schema_bundle_text: email + guardian
   patches, ThreadItem timing properties merged into every
   variant (variant keys win on conflict -- dict.update
   with timing, so TIMING wins: variant["properties"]
   .update(timing)), three required-field relaxations,
   per-definition ReviewDelivery x-enum-field-as-literal,
   CodexErrorInfo open-ended, string-enum flattening, then
   annotate and dump indent=2 sort_keys + "\n".
   json.dumps(indent=2) shape = pretty_json over sorted
   objects except separators: item separator ",\n", key
   separator ": ", empty containers "{}" / "[]", and
   ensure_ascii=True escaping of non-ASCII as \uXXXX --
   the ascii form is py_json_dumps_sorted below. *)
let py_escape_ascii buf s =
  Buffer.add_char buf '"';
  let cps = Sem.utf8_decode s in
  Array.iter
    (fun cp ->
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5C -> Buffer.add_string buf "\\\\"
      | 0x0A -> Buffer.add_string buf "\\n"
      | 0x0D -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | 0x08 -> Buffer.add_string buf "\\b"
      | 0x0C -> Buffer.add_string buf "\\f"
      | cp when cp < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      | cp when cp < 0x7F -> Buffer.add_char buf (Char.chr cp)
      | cp when cp <= 0xFFFF ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      | cp ->
          let v = cp - 0x10000 in
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x\\u%04x"
               (0xD800 + (v lsr 10)) (0xDC00 + (v land 0x3FF))))
    cps;
  Buffer.add_char buf '"'

let py_json_dumps_sorted value =
  let buf = Buffer.create 1024 in
  let indent level =
    Buffer.add_string buf (String.make (level * 2) ' ')
  in
  let rec go level = function
    | J.Object [] -> Buffer.add_string buf "{}"
    | J.Array [] -> Buffer.add_string buf "[]"
    | J.Object fs ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (level + 1);
            py_escape_ascii buf k;
            Buffer.add_string buf ": ";
            go (level + 1) v)
          (List.sort (fun (a, _) (b, _) -> String.compare a b) fs);
        Buffer.add_char buf '\n';
        indent level;
        Buffer.add_char buf '}'
    | J.Array xs ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i v ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (level + 1);
            go (level + 1) v)
          xs;
        Buffer.add_char buf '\n';
        indent level;
        Buffer.add_char buf ']'
    | J.String s -> py_escape_ascii buf s
    | leaf -> J.print_into buf leaf
  in
  go 0 value;
  Buffer.contents buf

let py_normalized_schema_bundle schema =
  let schema = py_make_chatgpt_account_email_nullable schema in
  let schema = py_preserve_guardian_approval_path_wrappers schema in
  let schema =
    match obj_get "definitions" schema with
    | Some (J.Object definitions) ->
        let definitions =
          match List.assoc_opt "ThreadItem" definitions with
          | Some thread_item ->
              let timing =
                match obj_get "properties" thread_item with
                | Some (J.Object props) -> props
                | _ -> []
              in
              let thread_item = obj_remove "properties" thread_item in
              let thread_item =
                match obj_get "oneOf" thread_item with
                | Some (J.Array variants) ->
                    obj_set "oneOf"
                      (J.Array
                         (List.map
                            (fun variant ->
                              let props =
                                match obj_get "properties" variant with
                                | Some (J.Object props) -> props
                                | _ -> []
                              in
                              let merged =
                                List.fold_left
                                  (fun acc (k, v) ->
                                    if List.mem_assoc k acc then
                                      List.map
                                        (fun (k2, v2) ->
                                          if k2 = k then (k2, v)
                                          else (k2, v2))
                                        acc
                                    else acc @ [ (k, v) ])
                                  props timing
                              in
                              obj_set "properties" (J.Object merged)
                                variant)
                            variants))
                      thread_item
                | _ -> thread_item
              in
              List.map
                (fun (k, v) ->
                  if k = "ThreadItem" then (k, thread_item) else (k, v))
                definitions
          | None -> definitions
        in
        let definitions =
          List.fold_left
            (fun definitions (model, field) ->
              List.map
                (fun (k, v) ->
                  if k = model then
                    match obj_get "required" v with
                    | Some (J.Array entries) ->
                        ( k,
                          obj_set "required"
                            (J.Array
                               (List.filter
                                  (fun e -> e <> J.String field)
                                  entries))
                            v )
                    | _ -> (k, v)
                  else (k, v))
                definitions)
            definitions
            [ ("Thread", "projectId");
              ("ThreadProjectUpdatedNotification", "projectId");
              ("ThreadSectionMoveParams", "sectionId") ]
        in
        let definitions =
          List.map
            (fun (name, definition) ->
              match definition with
              | J.Object _ ->
                  let definition =
                    if name = "ReviewDelivery" then
                      obj_set "x-enum-field-as-literal" (J.Bool false)
                        definition
                    else definition
                  in
                  let definition =
                    if name = "CodexErrorInfo" then
                      py_normalize_open_ended_enum definition
                    else definition
                  in
                  let definition, _ =
                    py_flatten_string_enum_one_of definition
                  in
                  (name, definition)
              | other -> (name, other))
            definitions
        in
        obj_set "definitions" (J.Object definitions) schema
    | _ -> schema
  in
  py_annotate_schema None schema

let py_normalized_schema_bundle_text schema =
  py_json_dumps_sorted (py_normalized_schema_bundle schema) ^ "\n"

(* datamodel-code-generator invocation (generate_v2_all):
   flags verbatim; format_output=false writes a temp
   pyproject with formatters=[] and runs in the temp dir,
   otherwise --formatters ruff-format in sdk_root. *)
let py_datamodel_codegen_args ~input ~output ~format_output =
  [ "--input"; input; "--input-file-type"; "jsonschema";
    "--output"; output; "--output-model-type";
    "pydantic_v2.BaseModel"; "--target-python-version"; "3.10";
    "--use-standard-collections"; "--use-tuple-for-fixed-items";
    "--enum-field-as-literal"; "one"; "--field-constraints";
    "--field-extra-keys-without-x-prefix"; "x-title";
    "--use-default-kwarg"; "--snake-case-field";
    "--allow-population-by-field-name"; "--use-title-as-name";
    "--use-annotated"; "--use-union-operator";
    "--disable-timestamp" ]
  @ if format_output then [ "--formatters"; "ruff-format" ] else []

let py_generate_v2_all_post_passes =
  [ "_preserve_inline_media_class_names";
    "_add_legacy_image_generation_thread_item_alias";
    "_preserve_open_enum(CodexErrorInfoValue, allow_empty=True)";
    "_preserve_open_enum(DaybreakAvailability)";
    "_preserve_reasoning_effort_enum";
    "_preserve_thread_source_enum"; "_preserve_open_enum(PlanType)";
    "_normalize_generated_timestamps";
    "_add_answer_display_fallback" ]

(* Post-passes over generated text. Each requires a unique
   class header; failure wording verbatim. *)
let count_occurrences s sub =
  let rec go i acc =
    match find_sub_from s sub i with
    | None -> acc
    | Some j -> go (j + String.length sub) (acc + 1)
  in
  go 0 0

let replace_first s from into =
  match find_sub_from s from 0 with
  | None -> s
  | Some i ->
      String.sub s 0 i ^ into
      ^ String.sub s (i + String.length from)
          (String.length s - i - String.length from)

let word_boundary_replace s from into =
  (* re.sub(rf"\b{from}\b", into): identifier-boundary
     replacement, all occurrences *)
  let buf = Buffer.create (String.length s) in
  let rec go i =
    match find_sub_from s from i with
    | None -> Buffer.add_substring buf s i (String.length s - i)
    | Some j ->
        let before_ok =
          j = 0 || not (is_ident_char s.[j - 1])
        in
        let after = j + String.length from in
        let after_ok =
          after >= String.length s || not (is_ident_char s.[after])
        in
        if before_ok && after_ok then begin
          Buffer.add_substring buf s i (j - i);
          Buffer.add_string buf into;
          go after
        end
        else begin
          Buffer.add_substring buf s i (j + 1 - i);
          go (j + 1)
        end
  in
  go 0;
  Buffer.contents buf

let py_preserve_inline_media_class_names source =
  let stable_names =
    [ ("UrlUserInput", "ImageUserInput");
      ("ImageUrlContentItem", "InputImageContentItem");
      ( "ImageUrlFunctionCallOutputContentItem",
        "InputImageFunctionCallOutputContentItem" );
      ("UrlUserInput1", "AudioUserInput");
      ("AudioUrlContentItem", "InputAudioContentItem");
      ( "AudioUrlFunctionCallOutputContentItem",
        "InputAudioFunctionCallOutputContentItem" ) ]
  in
  List.fold_left
    (fun source (generated_name, stable_name) ->
      if count_occurrences source ("class " ^ generated_name ^ "(") <> 1
      then
        raise
          (Schema_generation_panic
             ("Generated SDK is missing a unique " ^ generated_name
              ^ " class"));
      if
        count_occurrences
          (word_boundary_replace source stable_name "\x00")
          "\x00"
        > 0
      then
        raise
          (Schema_generation_panic
             ("Generated SDK already defines " ^ stable_name));
      word_boundary_replace source generated_name stable_name)
    source stable_names

let py_class_span source header =
  match find_sub_from source header 0 with
  | None -> None
  | Some start ->
      let class_end =
        match find_sub_from source "\n\nclass " start with
        | Some i -> i
        | None -> String.length source
      in
      Some (start, class_end)

let py_add_legacy_image_generation_alias source =
  match py_class_span source "class ResultThreadItem(BaseModel):" with
  | None ->
      raise
        (Schema_generation_panic
           "Generated SDK is missing ResultThreadItem")
  | Some (_, class_end) ->
      if
        count_occurrences
          (word_boundary_replace source "ImageGenerationThreadItem"
             "\x00")
          "\x00"
        > 0
      then
        raise
          (Schema_generation_panic
             "Generated SDK already defines ImageGenerationThreadItem");
      String.sub source 0 class_end
      ^ "\n\nImageGenerationThreadItem = ResultThreadItem\n"
      ^ String.sub source class_end (String.length source - class_end)

let py_open_enum_missing name allow_empty =
  let invalid =
    if allow_empty then "not isinstance(value, str)"
    else "not isinstance(value, str) or not value"
  in
  Printf.sprintf
    "\n\n    @classmethod\n    def _missing_(cls, value: object) -> \
     %s | None:\n        if %s:\n            return None\n        \
     member = str.__new__(cls, value)\n        member._name_ = \
     value\n        member._value_ = value\n        return member\n"
    name invalid

let py_preserve_open_enum source name allow_empty =
  let header = "class " ^ name ^ "(Enum):" in
  match py_class_span source header with
  | None ->
      raise
        (Schema_generation_panic ("Generated SDK is missing " ^ name))
  | Some (start, class_end) ->
      let class_source =
        String.sub source start (class_end - start)
      in
      let class_source =
        replace_first class_source header
          ("class " ^ name ^ "(str, Enum):")
      in
      let class_source = trim_end_chars [ ' '; '\t'; '\n'; '\r' ]
                           class_source in
      String.sub source 0 start ^ class_source
      ^ py_open_enum_missing name allow_empty
      ^ String.sub source class_end (String.length source - class_end)

let py_preserve_reasoning_effort_enum source =
  let header = "class ReasoningEffort(RootModel[str]):" in
  match py_class_span source header with
  | None ->
      raise
        (Schema_generation_panic
           "Generated SDK is missing the open ReasoningEffort model")
  | Some (start, class_end) ->
      let class_source = String.sub source start (class_end - start) in
      if not (contains_sub class_source "min_length=1") then
        raise
          (Schema_generation_panic
             "Generated ReasoningEffort did not preserve the \
              non-empty constraint");
      let open_enum =
        "class ReasoningEffort(str, Enum):\n    none = \"none\"\n    \
         minimal = \"minimal\"\n    low = \"low\"\n    medium = \
         \"medium\"\n    high = \"high\"\n    xhigh = \"xhigh\"\n    \
         max = \"max\"\n    ultra = \"ultra\"\n"
        ^ py_open_enum_missing "ReasoningEffort" false
      in
      String.sub source 0 start ^ open_enum
      ^ String.sub source class_end (String.length source - class_end)

let py_preserve_thread_source_enum source =
  let header = "class ThreadSource(RootModel[str]):" in
  match py_class_span source header with
  | None ->
      raise
        (Schema_generation_panic
           "Generated SDK is missing the open ThreadSource model")
  | Some (start, class_end) ->
      let open_enum =
        "class ThreadSource(str, Enum):\n    user = \"user\"\n    \
         subagent = \"subagent\"\n    memory_consolidation = \
         \"memory_consolidation\"\n"
        ^ py_open_enum_missing "ThreadSource" true
      in
      String.sub source 0 start ^ open_enum
      ^ String.sub source class_end (String.length source - class_end)

let py_add_answer_display_fallback source =
  let header = "class AgentMessageModeration(BaseModel):" in
  if count_occurrences source header <> 1 then
    raise
      (Schema_generation_panic
         "Generated SDK is missing a unique AgentMessageModeration \
          class");
  let source =
    replace_first source "from pydantic import "
      "from pydantic import ValidationError, model_validator, "
  in
  let validator =
    "\n    @model_validator(mode=\"before\")\n    @classmethod\n    \
     def _read_display(cls, data: Any) -> Any:\n        if not \
     isinstance(data, dict) or \"moderated\" not in data or \
     data.get(\"display\") is None:\n            return data\n        \
     try:\n            return {**data, \"display\": \
     AgentMessageDisplay.model_validate(data[\"display\"])}\n        \
     except ValidationError:\n            return {**data, \
     \"moderated\": True, \"display\": None}\n"
  in
  replace_first source header (header ^ "\n" ^ validator)

(* _normalize_generated_timestamps: ^#\s+timestamp:\s+.+$
   per line -> "#   timestamp: <normalized>". *)
let py_normalize_generated_timestamps content =
  split_on_char_keep_empty '\n' content
  |> List.map (fun line ->
         let is_timestamp =
           starts_with "#" line
           &&
           let rest = trim (String.sub line 1 (String.length line - 1)) in
           starts_with "timestamp:" rest
           && trim
                (String.sub rest 10 (String.length rest - 10))
              <> ""
         in
         if is_timestamp then "#   timestamp: <normalized>" else line)
  |> String.concat "\n"

(* Notification registry generation. *)
let py_notification_specs server_notifications generated_source =
  let one_of =
    match obj_get "oneOf" server_notifications with
    | Some (J.Array vs) -> vs
    | _ -> []
  in
  let specs =
    List.filter_map
      (fun variant ->
        match obj_get "properties" variant with
        | Some (J.Object props) -> (
            let methods =
              match List.assoc_opt "method" props with
              | Some m -> obj_get "enum" m
              | None -> None
            in
            match methods with
            | Some (J.Array [ J.String method_ ]) -> (
                let ref =
                  match List.assoc_opt "params" props with
                  | Some p -> obj_get_string "$ref" p
                  | None -> None
                in
                match ref with
                | Some r when starts_with "#/definitions/" r ->
                    let class_name =
                      match String.rindex_opt r '/' with
                      | Some i ->
                          String.sub r (i + 1)
                            (String.length r - i - 1)
                      | None -> r
                    in
                    if
                      contains_sub generated_source
                        ("class " ^ class_name ^ "(")
                      || contains_sub generated_source
                           (class_name ^ " =")
                    then Some (method_, class_name)
                    else None
                | _ -> None)
            | _ -> None)
        | _ -> None)
      one_of
  in
  List.sort
    (fun (a, _) (b, _) -> String.compare a b)
    specs

let py_notification_turn_id_specs server_notifications specs =
  let definitions =
    match obj_get "definitions" server_notifications with
    | Some (J.Object defs) -> defs
    | _ -> []
  in
  let direct = ref [] and nested = ref [] in
  List.iter
    (fun (_, class_name) ->
      match List.assoc_opt class_name definitions with
      | Some definition -> (
          match obj_get "properties" definition with
          | Some (J.Object props) ->
              if List.mem_assoc "turnId" props then
                direct := class_name :: !direct
              else
                (match List.assoc_opt "turn" props with
                 | Some turn
                   when obj_get_string "$ref" turn
                        = Some "#/definitions/Turn" ->
                     nested := class_name :: !nested
                 | _ -> ())
          | _ -> ())
      | None -> ())
    specs;
  (dedup_sorted !direct, dedup_sorted !nested)

let py_type_tuple_source class_names =
  match class_names with
  | [] -> "()"
  | [ single ] -> "(" ^ single ^ ",)"
  | _ ->
      "(\n"
      ^ String.concat ""
          (List.map (fun n -> "    " ^ n ^ ",\n") class_names)
      ^ ")"

let py_generate_notification_registry server_notifications
    generated_source =
  let specs =
    py_notification_specs server_notifications generated_source
  in
  let class_names =
    dedup_sorted (List.map snd specs)
  in
  if class_names = [] then
    raise
      (Schema_generation_panic
         "Schema did not contain any supported notification payloads");
  let direct, nested =
    py_notification_turn_id_specs server_notifications specs
  in
  let lines =
    [ "# Auto-generated by scripts/update_sdk_artifacts.py";
      "# DO NOT EDIT MANUALLY."; ""; "from __future__ import annotations";
      ""; "from typing import TypeAlias"; "";
      "from pydantic import BaseModel"; "" ]
    @ List.map (fun n -> "from .v2_all import " ^ n) class_names
    @ [ ""; "KnownNotificationPayload: TypeAlias = (";
        "    " ^ String.concat "\n    | " class_names; ")"; "";
        "NOTIFICATION_MODELS: dict[str, type[KnownNotificationPayload]] \
         = {" ]
    @ List.map
        (fun (method_, class_name) ->
          Printf.sprintf "    \"%s\": %s," method_ class_name)
        specs
    @ [ "}"; "";
        "DIRECT_TURN_ID_NOTIFICATION_TYPES: tuple[type[BaseModel], \
         ...] = " ^ py_type_tuple_source direct;
        "";
        "NESTED_TURN_NOTIFICATION_TYPES: tuple[type[BaseModel], ...] \
         = " ^ py_type_tuple_source nested;
        ""; ""; "def notification_turn_id(payload: BaseModel) -> str \
         | None:";
        "    \"\"\"Return the turn id carried by generated \
         notification payload metadata.\"\"\"";
        "    if isinstance(payload, \
         DIRECT_TURN_ID_NOTIFICATION_TYPES):";
        "        return payload.turn_id if \
         isinstance(payload.turn_id, str) else None";
        "    if isinstance(payload, NESTED_TURN_NOTIFICATION_TYPES):";
        "        return payload.turn.id";
        "    return None"; "" ]
  in
  String.concat "\n" lines

(* Public API field tables (generate_public_api_flat_methods
   inputs): reviewed wire fields per params model, public
   renames, annotation overrides. *)
let py_field_annotation_overrides =
  [ ("config", "JsonObject"); ("output_schema", "JsonObject");
    ("sandbox", "Sandbox"); ("sandbox_policy", "Sandbox") ]

let py_public_field_names =
  [ ("exclude_turns", "include_turns");
    ("sandbox_policy", "sandbox");
    ("service_tier_for_turn", "turn_service_tier");
    ("turn_trigger", "source") ]

let py_public_method_fields =
  [ ( "ThreadStartParams",
      [ "base_instructions"; "config"; "cwd";
        "developer_instructions"; "ephemeral"; "model";
        "model_provider"; "personality"; "sandbox"; "service_name";
        "service_tier"; "session_start_source"; "thread_source" ] );
    ( "ThreadListParams",
      [ "archived"; "cursor"; "cwd"; "limit"; "model_providers";
        "search_term"; "section_id"; "sort_direction"; "sort_key";
        "source_kinds"; "use_state_db_only" ] );
    ( "ThreadResumeParams",
      [ "base_instructions"; "config"; "cwd";
        "developer_instructions"; "exclude_turns"; "model";
        "model_provider"; "personality"; "sandbox"; "service_tier" ]
    );
    ( "ThreadForkParams",
      [ "base_instructions"; "config"; "cwd";
        "developer_instructions"; "ephemeral"; "exclude_turns";
        "model"; "model_provider"; "sandbox"; "service_tier";
        "thread_source" ] );
    ( "TurnStartParams",
      [ "cwd"; "effort"; "model"; "output_schema"; "personality";
        "sandbox_policy"; "service_tier"; "service_tier_for_turn";
        "summary"; "turn_trigger" ] ) ]

(* _camel_to_snake regex semantics: two substitutions --
   ([A-Z]+)([A-Z][a-z]) -> \1_\2, then ([a-z0-9])([A-Z]) ->
   \1_\2, lowercased. (Recorded in round 8; executable
   form here for the generator body.) *)
let py_camel_to_snake name =
  let is_upper c = c >= 'A' && c <= 'Z' in
  let is_lower c = c >= 'a' && c <= 'z' in
  let is_digit c = c >= '0' && c <= '9' in
  let pass1 =
    let buf = Buffer.create (String.length name + 4) in
    let n = String.length name in
    for i = 0 to n - 1 do
      if
        i > 0 && i + 1 < n && is_upper name.[i - 1] && is_upper name.[i]
        && is_lower name.[i + 1]
      then Buffer.add_char buf '_';
      Buffer.add_char buf name.[i]
    done;
    Buffer.contents buf
  in
  let buf = Buffer.create (String.length pass1 + 4) in
  let n = String.length pass1 in
  for i = 0 to n - 1 do
    if
      i > 0
      && (is_lower pass1.[i - 1] || is_digit pass1.[i - 1])
      && is_upper pass1.[i]
    then Buffer.add_char buf '_';
    Buffer.add_char buf (Char.lowercase_ascii pass1.[i])
  done;
  Buffer.contents buf


