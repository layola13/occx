(* Completeness deepening round 22 (appserver line): executable
   ExperimentalApi derive semantics for
   app-server-protocol/src/experimental_api.rs (openai/codex
   52baeae), the 5 derive_* census entries that stayed Blocked on
   untranscribed macro expansion.

   Mirrored rules: experimental_reason returns the first reason
   found.  An enum variant annotated #[experimental("...")] yields
   its reason for every variant shape (unit, tuple, named); an
   unannotated variant is stable (None).  A struct field annotated
   #[experimental(nested)] delegates to the field value: Option
   delegates when Some, Vec yields the first experimental element,
   maps yield the first experimental value (HashMap order is
   unspecified upstream; BTreeMap is key-ordered).  A field
   annotated #[experimental("...")] on an Option marks the field
   whenever it is Some, even Some of an empty collection, and is
   stable when None.  The gate message is
   "<reason> requires experimentalApi capability".
   Live dispatch enforcement stays pending per COVERAGE.md.
   ococ overlap registered only. *)

let transcribed_modules =
  [ ("app-server-protocol/src/experimental_api.rs", 195) ]

let experimental_required_message reason =
  reason ^ " requires experimentalApi capability"

(* ---------- generic combinators (trait impls) ---------- *)

let reason_of_option = function None -> None | Some reason -> reason

let reason_of_list reasons =
  List.find_map (fun reason -> reason) reasons

(* HashMap: values scanned in unspecified order, first hit wins;
   BTreeMap: values scanned in key order.  Both are modelled by
   scanning the association list as given; callers pass BTreeMap
   entries pre-sorted by key. *)
let reason_of_map entries =
  List.find_map (fun (_key, reason) -> reason) entries

let reason_of_btree_map entries =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  reason_of_map sorted

(* ---------- derive shapes ---------- *)

type enum_variant_shape =
  | Unit
  | Tuple of int
  | Named of { value : int }
  | Stable_tuple of int

let enum_variant_reason = function
  | Unit -> Some "enum/unit"
  | Tuple _ -> Some "enum/tuple"
  | Named _ -> Some "enum/named"
  | Stable_tuple _ -> None

type nested_field_shape = { inner : enum_variant_shape option }

let nested_field_reason shape =
  reason_of_option (Option.map enum_variant_reason shape.inner)

type nested_collection_shape = { inners : enum_variant_shape list }

let nested_collection_reason shape =
  reason_of_list (List.map enum_variant_reason shape.inners)

type nested_map_shape = { inners : (string * enum_variant_shape) list }

let nested_map_reason shape =
  reason_of_map
    (List.map (fun (k, v) -> (k, enum_variant_reason v)) shape.inners)

type experimental_field_shape = {
  optional_collection : enum_variant_shape list option;
}

(* #[experimental("field/optionalCollection")] on an Option field:
   Some (even of an empty Vec) marks it; None is stable.  The
   collection contents are not consulted. *)
let experimental_field_reason shape =
  match shape.optional_collection with
  | Some _ -> Some "field/optionalCollection"
  | None -> None

(* Generic derive model: a struct's reason is the first field, in
   declaration order, whose annotation fires -- a direct reason
   fires when the field is present (Some for Option fields, always
   for plain fields), a nested annotation delegates. *)
type field_annotation =
  | Direct of string
  | Nested

type field_value =
  | Present of string option (* nested reason of the value *)
  | Absent (* Option field is None *)

let field_reason annotation value =
  match (annotation, value) with
  | Direct reason, Present _ -> Some reason
  | Direct _, Absent -> None
  | Nested, Present nested_reason -> nested_reason
  | Nested, Absent -> None

let struct_reason fields =
  List.find_map (fun (annotation, value) -> field_reason annotation value)
    fields

(* ExperimentalField registry entry shape (inventory-collected
   upstream): type name, field name, reason identifier following
   the <method> or <method>.<field> convention. *)
type experimental_field = {
  type_name : string;
  field_name : string;
  reason : string;
}

let reason_follows_convention field =
  field.reason <> ""
  && not (String.contains field.reason ' ')
