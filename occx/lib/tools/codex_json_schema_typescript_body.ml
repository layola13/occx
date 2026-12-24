(* JSON-schema to TypeScript type rendering for code-mode
   declarations.  Upstream: code-mode-protocol/src/
   json_schema_types.rs + json_schema_types/type_expression.rs
   (render_json_schema_to_typescript{,_with_budget},
   SchemaComposition, ref-expansion and render-work budgets),
   description.rs normalize_code_mode_identifier.
   Semantic 1:1 transcription; completeness round
   (2026-12-24).  ococ reuse: none (no code-mode schema
   renderer in ococ). *)

module Json = Codex_json

let default_input_schema_max_bytes = 16_000
let max_local_ref_expansions_per_path = 2
let max_total_local_ref_expansions = 32
let render_work_multiplier = 4

type schema_composition = Legacy | Intersect_siblings

(* normalize_code_mode_identifier (description.rs): chars are
   Unicode scalar positions; only ASCII alphanumerics, [_$]
   survive, everything else becomes [_]; empty becomes [_]. *)
let normalize_code_mode_identifier name =
  let buf = Buffer.create (String.length name) in
  let index = ref 0 in
  let i = ref 0 in
  while !i < String.length name do
    let byte = Char.code name.[!i] in
    let width =
      if byte < 0x80 then 1
      else if byte land 0xE0 = 0xC0 then 2
      else if byte land 0xF0 = 0xE0 then 3
      else if byte land 0xF8 = 0xF0 then 4
      else 1
    in
    let valid =
      width = 1
      &&
      let c = name.[!i] in
      c = '_' || c = '$'
      || (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (!index > 0 && c >= '0' && c <= '9')
    in
    Buffer.add_char buf (if valid then name.[!i] else '_');
    i := !i + width;
    incr index
  done;
  let identifier = Buffer.contents buf in
  if identifier = "" then "_" else identifier

(* ---- TypeExpression (type_expression.rs) ---- *)

type type_expression =
  | Atom of string
  | Annotated_atom of { ty : string; annotation : string }
  | Union of type_expression list
  | Intersection of type_expression list

let atom source = Atom source
let unknown = Atom "unknown"
let is_unknown = function Atom "unknown" -> true | _ -> false

let includes term base =
  match (term, base) with
  | Annotated_atom { ty; _ }, Atom base -> ty = base
  | _ -> term = base

let union = function [ single ] -> single | terms -> Union terms

let intersection = function
  | [ single ] -> single
  | terms -> Intersection terms

let rec type_expression_to_string = function
  | Atom source -> source
  | Annotated_atom { ty; annotation } ->
      Printf.sprintf "%s /* %s */" ty annotation
  | Union terms ->
      String.concat " | " (List.map type_expression_to_string terms)
  | Intersection terms ->
      String.concat " & "
        (List.map
           (function
             | Union _ as term ->
                 "(" ^ type_expression_to_string term ^ ")"
             | term -> type_expression_to_string term)
           terms)

let rendered_len expression =
  String.length (type_expression_to_string expression)

(* ---- renderer state ---- *)

type schema_context =
  | Standalone
  | Composition
  | Typed_composition of string

type renderer = {
  root : Json.t;
  composition : schema_composition;
  mutable nested_schema_resource_depth : int;
  mutable active_local_ref_expansions : (string * int) list;
  mutable remaining_local_ref_expansions : int;
  mutable remaining_render_work_bytes : int;
  mutable render_work_budget_exhausted : bool;
  mutable show_numeric_bounds : bool;
}

let make_renderer root max_bytes composition =
  {
    root;
    composition;
    nested_schema_resource_depth = 0;
    active_local_ref_expansions = [];
    remaining_local_ref_expansions = max_total_local_ref_expansions;
    remaining_render_work_bytes = max_bytes * render_work_multiplier;
    render_work_budget_exhausted = false;
    show_numeric_bounds = false;
  }

let consume_render_work renderer rendered_bytes =
  if rendered_bytes > renderer.remaining_render_work_bytes then begin
    renderer.render_work_budget_exhausted <- true;
    false
  end
  else begin
    renderer.remaining_render_work_bytes <-
      renderer.remaining_render_work_bytes - rendered_bytes;
    true
  end

let finish_render renderer rendered =
  if consume_render_work renderer (rendered_len rendered) then rendered
  else unknown

let push_render_line renderer lines line =
  if consume_render_work renderer (String.length line) then begin
    lines := !lines @ [ line ];
    true
  end
  else false

let member name = function
  | Json.Object fields -> List.assoc_opt name fields
  | _ -> None

let as_object = function Json.Object fields -> Some fields | _ -> None
let as_array = function Json.Array items -> Some items | _ -> None
let as_string = function Json.String s -> Some s | _ -> None

let number_to_string = function
  | Json.Int i -> Some (string_of_int i)
  | Json.Float f -> Some (Json.to_string (Json.Float f))
  | Json.Raw_number text -> Some text
  | _ -> None

let rec json_literal_serialization_upper_bound = function
  | Json.Null -> 4
  | Json.Bool false -> 5
  | Json.Bool true -> 4
  | Json.Int i -> String.length (string_of_int i)
  | Json.Float f -> String.length (Json.to_string (Json.Float f))
  | Json.Raw_number text -> String.length text
  | Json.String s -> (String.length s * 6) + 2
  | Json.Array values ->
      List.fold_left
        (fun size value ->
          size + 1 + json_literal_serialization_upper_bound value)
        2 values
  | Json.Object fields ->
      List.fold_left
        (fun size (key, value) ->
          size + 4 + (String.length key * 6)
          + json_literal_serialization_upper_bound value)
        2 fields

let render_literal renderer value =
  if
    json_literal_serialization_upper_bound value
    > renderer.remaining_render_work_bytes
  then begin
    renderer.render_work_budget_exhausted <- true;
    "unknown"
  end
  else Json.to_string value

let is_plain_schema_type schema =
  match as_object schema with
  | None -> false
  | Some fields ->
      List.for_all
        (fun (key, value) ->
          key = "type"
          || (key = "properties"
              &&
              match as_object value with
              | Some [] -> true
              | _ -> false))
        fields

let legacy_all_of parts =
  let parts =
    List.map
      (fun part ->
        let source = type_expression_to_string part in
        let rec contains i =
          i + 3 <= String.length source
          && (String.sub source i 3 = " | " || contains (i + 1))
        in
        if contains 0 then "(" ^ source ^ ")" else source)
      parts
  in
  atom (String.concat " & " parts)

let decode_hex_digit = function
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
  | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
  | _ -> None

let percent_decode_uri_fragment fragment =
  let buf = Buffer.create (String.length fragment) in
  let rec go i =
    if i >= String.length fragment then Some (Buffer.contents buf)
    else if fragment.[i] = '%' then
      if i + 2 >= String.length fragment then None
      else
        match
          (decode_hex_digit fragment.[i + 1], decode_hex_digit fragment.[i + 2])
        with
        | Some high, Some low ->
            Buffer.add_char buf (Char.chr ((high lsl 4) lor low));
            go (i + 3)
        | _ -> None
    else begin
      Buffer.add_char buf fragment.[i];
      go (i + 1)
    end
  in
  (* String::from_utf8 validation *)
  match go 0 with
  | None -> None
  | Some decoded ->
      let rec valid i =
        if i >= String.length decoded then true
        else
          let byte = Char.code decoded.[i] in
          let width =
            if byte < 0x80 then 1
            else if byte land 0xE0 = 0xC0 then 2
            else if byte land 0xF0 = 0xE0 then 3
            else if byte land 0xF8 = 0xF0 then 4
            else 0
          in
          width > 0
          && i + width <= String.length decoded
          &&
          let rec cont j =
            j >= width
            || (Char.code decoded.[i + j] land 0xC0 = 0x80 && cont (j + 1))
          in
          cont 1 && valid (i + width)
      in
      if valid 0 then Some decoded else None

let local_json_pointer reference =
  if String.length reference > 0 && reference.[0] = '#' then
    let fragment =
      String.sub reference 1 (String.length reference - 1)
    in
    match percent_decode_uri_fragment fragment with
    | Some pointer when pointer = "" || pointer.[0] = '/' -> Some pointer
    | _ -> None
  else None

(* serde_json Value::pointer: /a/0/b with ~1 -> /, ~0 -> ~ *)
let json_pointer root pointer =
  if pointer = "" then Some root
  else
    let unescape token =
      let buf = Buffer.create (String.length token) in
      let rec go i =
        if i < String.length token then
          if
            token.[i] = '~' && i + 1 < String.length token
            && token.[i + 1] = '1'
          then begin
            Buffer.add_char buf '/';
            go (i + 2)
          end
          else if
            token.[i] = '~' && i + 1 < String.length token
            && token.[i + 1] = '0'
          then begin
            Buffer.add_char buf '~';
            go (i + 2)
          end
          else begin
            Buffer.add_char buf token.[i];
            go (i + 1)
          end
      in
      go 0;
      Buffer.contents buf
    in
    let tokens =
      String.split_on_char '/' pointer |> List.tl |> List.map unescape
    in
    List.fold_left
      (fun current token ->
        match current with
        | None -> None
        | Some (Json.Object fields) -> List.assoc_opt token fields
        | Some (Json.Array items) -> (
            match int_of_string_opt token with
            | Some index when index >= 0 -> List.nth_opt items index
            | _ -> None)
        | Some _ -> None)
      (Some root) tokens

let has_renderable_schema_keywords fields =
  List.exists
    (fun key -> List.mem_assoc key fields)
    [
      "const"; "enum"; "anyOf"; "oneOf"; "allOf"; "type"; "properties";
      "additionalProperties"; "required"; "items"; "prefixItems";
    ]

let has_property_description value =
  match member "description" value with
  | Some (Json.String description) -> description <> ""
  | _ -> false

let render_property_name name =
  if normalize_code_mode_identifier name = name then name
  else Json.to_string (Json.String name)

let rec render renderer schema =
  render_in_context renderer schema Standalone

and render_in_context renderer schema context =
  if renderer.render_work_budget_exhausted then unknown
  else
    let enters_nested =
      schema != renderer.root
      &&
      match as_object schema with
      | Some fields -> List.mem_assoc "$id" fields
      | None -> false
    in
    if enters_nested then
      renderer.nested_schema_resource_depth <-
        renderer.nested_schema_resource_depth + 1;
    let rendered =
      match schema with
      | Json.Bool true -> unknown
      | Json.Bool false -> atom "never"
      | Json.Object fields -> render_map renderer fields context
      | _ -> unknown
    in
    if enters_nested then
      renderer.nested_schema_resource_depth <-
        renderer.nested_schema_resource_depth - 1;
    finish_render renderer rendered

and render_map renderer fields context =
  if renderer.render_work_budget_exhausted then unknown
  else if List.mem_assoc "$ref" fields then
    render_ref renderer fields context
  else
    match List.assoc_opt "const" fields with
    | Some value -> atom (render_literal renderer value)
    | None -> (
        let enum_rendered =
          match List.assoc_opt "enum" fields with
          | Some (Json.Array values) ->
              let rec go acc = function
                | [] -> Some (List.rev acc)
                | value :: rest ->
                    let literal = render_literal renderer value in
                    if renderer.render_work_budget_exhausted then None
                    else if not (consume_render_work renderer (String.length literal))
                    then None
                    else go (atom literal :: acc) rest
              in
              go [] values
          | _ -> None
        in
        match enum_rendered with
        | Some (_ :: _ as rendered) -> union rendered
        | _ ->
            if renderer.render_work_budget_exhausted then unknown
            else
              let distributed =
                if
                  renderer.composition = Intersect_siblings
                  && not (List.mem_assoc "type" fields)
                  &&
                  match context with
                  | Typed_composition _ -> false
                  | _ -> true
                then
                  let rec try_keys = function
                    | [] -> None
                    | key :: rest -> (
                        match List.assoc_opt key fields with
                        | Some (Json.Array variants)
                          when variants <> []
                               && List.for_all
                                    (fun variant ->
                                      match member "type" variant with
                                      | Some (Json.String _) -> true
                                      | _ -> false)
                                    variants ->
                            let rec go parts = function
                              | [] -> Some (union (List.rev parts))
                              | variant :: tl ->
                                  if renderer.render_work_budget_exhausted
                                  then None
                                  else
                                    match member "type" variant with
                                    | Some (Json.String ty) ->
                                        let part =
                                          render_composition renderer fields
                                            (Typed_composition ty)
                                            (Some (key, variant))
                                        in
                                        go
                                          (finish_render renderer part
                                           :: parts)
                                          tl
                                    | _ -> go parts tl
                            in
                            go [] variants
                        | _ -> try_keys rest)
                  in
                  try_keys [ "anyOf"; "oneOf" ]
                else None
              in
              match distributed with
              | Some rendered -> rendered
              | None -> render_composition renderer fields context None)

and render_composition renderer fields context distributed_union =
  let branch_context =
    match renderer.composition with
    | Legacy -> Standalone
    | Intersect_siblings -> (
        match List.assoc_opt "type" fields with
        | Some (Json.String ty) -> Typed_composition ty
        | _ -> (
            match context with
            | Standalone -> Composition
            | other -> other))
  in
  let rec loop intersections = function
    | [] -> `Intersections intersections
    | key :: rest -> (
        let variants =
          match distributed_union with
          | Some (distributed_key, variant) when distributed_key = key ->
              if is_plain_schema_type variant then None else Some [ variant ]
          | _ -> (
              match List.assoc_opt key fields with
              | Some (Json.Array variants) -> Some variants
              | _ -> None)
        in
        match variants with
        | None | Some [] -> loop intersections rest
        | Some variants ->
            let rec go parts = function
              | [] -> Some (List.rev parts)
              | variant :: tl ->
                  if renderer.render_work_budget_exhausted then None
                  else
                    go
                      (render_in_context renderer variant branch_context
                       :: parts)
                      tl
            in
            match go [] variants with
            | None -> `Exhausted
            | Some parts ->
                if branch_context = Standalone then
                  `Done
                    (if key = "allOf" then legacy_all_of parts
                     else union parts)
                else if key = "allOf" then
                  loop (intersections @ parts) rest
                else loop (intersections @ [ union parts ]) rest)
  in
  match loop [] [ "anyOf"; "oneOf"; "allOf" ] with
  | `Exhausted -> unknown
  | `Done rendered -> rendered
  | `Intersections [] -> render_base_type renderer fields context
  | `Intersections intersections ->
      let deduped =
        let rec go acc = function
          | [] -> List.rev acc
          | x :: rest ->
              if List.mem x acc then go acc rest else go (x :: acc) rest
        in
        (* Vec::dedup removes consecutive duplicates only *)
        let rec consec acc = function
          | [] -> List.rev acc
          | x :: rest -> (
              match acc with
              | previous :: _ when previous = x -> consec acc rest
              | _ -> consec (x :: acc) rest)
        in
        ignore go;
        consec [] intersections
      in
      let base = render_base_type renderer fields branch_context in
      let intersections =
        if
          (not (is_unknown base))
          && not (List.exists (fun term -> includes term base) deduped)
        then base :: deduped
        else deduped
      in
      intersection intersections

and render_base_type renderer fields context =
  let by_type =
    match List.assoc_opt "type" fields with
    | Some (Json.Array types) ->
        let rendered =
          List.filter_map
            (fun ty ->
              match ty with
              | Json.String ty ->
                  if renderer.render_work_budget_exhausted then None
                  else Some (render_type_keyword renderer fields ty context)
              | _ -> None)
            types
        in
        if rendered = [] then None else Some (union rendered)
    | Some (Json.String ty) ->
        Some (render_type_keyword renderer fields ty context)
    | _ -> None
  in
  match by_type with
  | Some rendered -> rendered
  | None -> (
      match context with
      | Typed_composition ty -> render_type_keyword renderer fields ty context
      | _ ->
          let is_object =
            List.exists
              (fun key -> List.mem_assoc key fields)
              [ "properties"; "additionalProperties"; "required" ]
          in
          let array =
            List.mem_assoc "items" fields
            || List.mem_assoc "prefixItems" fields
          in
          if (is_object || array) && context = Composition then
            let object_type = render_object renderer fields context in
            let array_type = render_array renderer fields in
            union
              (List.map atom [ "null"; "boolean"; "number"; "string" ]
              @ [ array_type; object_type ])
          else if is_object then render_object renderer fields context
          else if array then render_array renderer fields
          else unknown)

and render_ref renderer fields context =
  let referenced =
    if renderer.nested_schema_resource_depth > 0 then None
    else
      match List.assoc_opt "$ref" fields with
      | Some (Json.String reference) -> (
          match local_json_pointer reference with
          | None -> None
          | Some pointer ->
              let active =
                List.assoc_opt pointer renderer.active_local_ref_expansions
                |> Option.value ~default:0
              in
              if active >= max_local_ref_expansions_per_path then Some unknown
              else if renderer.remaining_local_ref_expansions = 0 then
                Some unknown
              else
                match json_pointer renderer.root pointer with
                | None -> None
                | Some target ->
                    renderer.remaining_local_ref_expansions <-
                      renderer.remaining_local_ref_expansions - 1;
                    renderer.active_local_ref_expansions <-
                      (pointer, active + 1)
                      :: List.remove_assoc pointer
                           renderer.active_local_ref_expansions;
                    let rendered = render_in_context renderer target context in
                    renderer.active_local_ref_expansions <-
                      if active = 0 then
                        List.remove_assoc pointer
                          renderer.active_local_ref_expansions
                      else
                        (pointer, active)
                        :: List.remove_assoc pointer
                             renderer.active_local_ref_expansions;
                    Some rendered)
      | _ -> None
  in
  let referenced_type = Option.value referenced ~default:unknown in
  if renderer.render_work_budget_exhausted then unknown
  else
    let siblings =
      List.filter
        (fun (key, _) ->
          key <> "$ref" && key <> "$defs" && key <> "definitions")
        fields
    in
    if not (has_renderable_schema_keywords siblings) then referenced_type
    else
      let sibling_type = render_map renderer siblings context in
      if is_unknown referenced_type then sibling_type
      else if is_unknown sibling_type then referenced_type
      else if renderer.composition = Legacy then
        atom
          (Printf.sprintf "(%s) & (%s)"
             (type_expression_to_string referenced_type)
             (type_expression_to_string sibling_type))
      else intersection [ referenced_type; sibling_type ]

and render_type_keyword renderer fields schema_type context =
  match schema_type with
  | "string" -> atom "string"
  | ("number" | "integer") when renderer.show_numeric_bounds -> (
      let minimum =
        Option.bind (List.assoc_opt "minimum" fields) number_to_string
      in
      let maximum =
        Option.bind (List.assoc_opt "maximum" fields) number_to_string
      in
      match (minimum, maximum) with
      | Some min, Some max ->
          Annotated_atom
            { ty = "number"; annotation = Printf.sprintf "minimum: %s, maximum: %s" min max }
      | Some min, None ->
          Annotated_atom
            { ty = "number"; annotation = "minimum: " ^ min }
      | None, Some max ->
          Annotated_atom
            { ty = "number"; annotation = "maximum: " ^ max }
      | None, None -> atom "number")
  | "number" | "integer" -> atom "number"
  | "boolean" -> atom "boolean"
  | "null" -> atom "null"
  | "array" -> render_array renderer fields
  | "object" -> render_object renderer fields context
  | _ -> unknown

and render_array renderer fields =
  match List.assoc_opt "items" fields with
  | Some items ->
      let item_type = render renderer items in
      if renderer.render_work_budget_exhausted then unknown
      else atom (Printf.sprintf "Array<%s>" (type_expression_to_string item_type))
  | None -> (
      match List.assoc_opt "prefixItems" fields with
      | Some (Json.Array items) ->
          let rec go acc = function
            | [] -> Some (List.rev acc)
            | item :: rest ->
                if renderer.render_work_budget_exhausted then None
                else
                  go
                    (type_expression_to_string (render renderer item) :: acc)
                    rest
          in
          (match go [] items with
           | Some (_ :: _ as item_types) ->
               atom ("[" ^ String.concat ", " item_types ^ "]")
           | _ -> atom "unknown[]")
      | _ -> atom "unknown[]")

and append_additional_properties_line renderer lines fields properties
    line_prefix =
  match List.assoc_opt "additionalProperties" fields with
  | Some (Json.Bool true) ->
      push_render_line renderer lines
        (line_prefix ^ "[key: string]: unknown;")
  | Some (Json.Bool false) -> true
  | Some value ->
      let property_type = render renderer value in
      push_render_line renderer lines
        (Printf.sprintf "%s[key: string]: %s;" line_prefix
           (type_expression_to_string property_type))
  | None ->
      if properties = [] then
        push_render_line renderer lines
          (line_prefix ^ "[key: string]: unknown;")
      else true

and render_object_property renderer name value required =
  if String.length name > renderer.remaining_render_work_bytes then begin
    renderer.render_work_budget_exhausted <- true;
    "unknown"
  end
  else
    let optional = if List.mem name required then "" else "?" in
    let property_name = render_property_name name in
    let property_type = render renderer value in
    if renderer.render_work_budget_exhausted then "unknown"
    else
      Printf.sprintf "%s%s: %s;" property_name optional
        (type_expression_to_string property_type)

and render_object renderer fields context =
  let required =
    match List.assoc_opt "required" fields with
    | Some (Json.Array items) -> List.filter_map as_string items
    | _ -> []
  in
  let properties =
    match List.assoc_opt "properties" fields with
    | Some (Json.Object props) -> props
    | _ -> []
  in
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) properties
  in
  let sorted =
    if renderer.composition = Intersect_siblings then
      let additional =
        match List.assoc_opt "additionalProperties" fields with
        | Some (Json.Object _ as schema) -> schema
        | _ -> Json.Bool true
      in
      let merged =
        List.fold_left
          (fun acc name ->
            if List.mem_assoc name acc then acc else (name, additional) :: acc)
          sorted required
      in
      List.sort (fun (a, _) (b, _) -> String.compare a b) merged
    else sorted
  in
  if List.exists (fun (_, value) -> has_property_description value) sorted
  then
    let lines = ref [] in
    if not (push_render_line renderer lines "{") then unknown
    else
      let rec go = function
        | [] -> true
        | (name, value) :: rest ->
            let description_lines =
              match member "description" value with
              | Some (Json.String description) ->
                  String.split_on_char '\n' description
                  |> List.map String.trim
                  |> List.filter (fun line -> line <> "")
              | _ -> []
            in
            let rec push_descriptions = function
              | [] -> true
              | line :: tl ->
                  if
                    String.length line + 5
                    > renderer.remaining_render_work_bytes
                    || not
                         (push_render_line renderer lines ("  // " ^ line))
                  then false
                  else push_descriptions tl
            in
            if not (push_descriptions description_lines) then false
            else
              let property =
                render_object_property renderer name value required
              in
              if
                renderer.render_work_budget_exhausted
                || not (push_render_line renderer lines ("  " ^ property))
              then false
              else go rest
      in
      if
        (not (go sorted))
        || not
             (append_additional_properties_line renderer lines fields
                properties "  ")
        || not (push_render_line renderer lines "}")
      then unknown
      else atom (String.concat "\n" !lines)
  else
    let lines = ref [] in
    let rec go = function
      | [] -> true
      | (name, value) :: rest ->
          let property = render_object_property renderer name value required in
          if
            renderer.render_work_budget_exhausted
            || not (push_render_line renderer lines property)
          then false
          else go rest
    in
    if not (go sorted) then unknown
    else if
      context <> Standalone && properties = []
      &&
      match List.assoc_opt "additionalProperties" fields with
      | None -> true
      | Some (Json.Bool true) -> true
      | _ -> false
    then
      let open_object =
        union
          [
            atom "{ [key: string]: unknown }";
            intersection
              [ atom "object"; atom "{ [Symbol.iterator]?: never }" ];
          ]
      in
      if !lines = [] then open_object
      else
        let props = atom ("{ " ^ String.concat " " !lines ^ " }") in
        intersection [ props; open_object ]
    else if
      not
        (append_additional_properties_line renderer lines fields properties "")
    then unknown
    else if !lines = [] then
      atom
        (if
           context <> Standalone
           && List.assoc_opt "additionalProperties" fields
              = Some (Json.Bool false)
           && not (List.mem_assoc "patternProperties" fields)
         then "Record<string, never>"
         else "{}")
    else atom ("{ " ^ String.concat " " !lines ^ " }")

let render_json_schema_to_typescript_with_budget schema max_bytes composition
    ~show_numeric_bounds =
  let renderer = make_renderer schema max_bytes composition in
  renderer.show_numeric_bounds <- show_numeric_bounds;
  let rendered = render renderer schema in
  if rendered_len rendered > max_bytes then "unknown"
  else type_expression_to_string rendered

let render_json_schema_to_typescript schema =
  render_json_schema_to_typescript_with_budget schema
    default_input_schema_max_bytes Legacy ~show_numeric_bounds:false
