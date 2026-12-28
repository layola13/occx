(* Completeness round 34 (2026-12-25), protocol line: serde
   attribute census + registry agreement.  Method and semantics
   in codex_serde_attr_surface.ml.  Layer: 2,869 attribute
   occurrences = 2,846 #[serde(...)] + 11
   #[serde_with::skip_serializing_none] + 11 #[serde_as(...)] +
   1 #[serde_with::serde_as]; 3,958 serde key occurrences over
   24 keys; 293 distinct normalized serde inner forms; 5 macro
   templates (rename = $wire in app-server common.rs).
   ococ overlap registered only; nothing reused. *)

module Surface = Codex_serde_attr_surface

let all_entries =
  Codex_serde_attr_registry_core.entries
  @ Codex_serde_attr_registry_app_server.entries

type crate_census = { sc_crate : string; sc_attrs : int }

let crate_censuses =
  [
    { sc_crate = "protocol"; sc_attrs = 1165 };
    { sc_crate = "history"; sc_attrs = 90 };
    { sc_crate = "rollout"; sc_attrs = 10 };
    { sc_crate = "state"; sc_attrs = 5 };
    { sc_crate = "app-server-protocol"; sc_attrs = 1591 };
    { sc_crate = "prompts"; sc_attrs = 0 };
    { sc_crate = "utils/absolute-path"; sc_attrs = 0 };
    { sc_crate = "utils/string"; sc_attrs = 0 };
    { sc_crate = "utils/output-truncation"; sc_attrs = 0 };
    { sc_crate = "utils/json-equality"; sc_attrs = 1 };
    { sc_crate = "utils/path-uri"; sc_attrs = 3 };
    { sc_crate = "utils/model-facing-id"; sc_attrs = 2 };
    { sc_crate = "utils/redacted-string"; sc_attrs = 2 };
  ]

type layer_census = {
  sl_attrs : int;
  sl_serde : int;
  sl_skip_serializing_none : int;
  sl_serde_as : int;
  sl_serde_with_serde_as : int;
  sl_key_occurrences : int;
  sl_distinct_keys : int;
  sl_distinct_forms : int;
  sl_macro_templates : int;
}

let layer_census =
  {
    sl_attrs = 2869;
    sl_serde = 2846;
    sl_skip_serializing_none = 11;
    sl_serde_as = 11;
    sl_serde_with_serde_as = 1;
    sl_key_occurrences = 3958;
    sl_distinct_keys = 24;
    sl_distinct_forms = 293;
    sl_macro_templates = 5;
  }

(* Per-key occurrences across the #[serde(...)] entries. *)
let key_census =
  [
    ("rename_all", 1214); ("default", 1127);
    ("skip_serializing_if", 862); ("rename", 286); ("tag", 96);
    ("deserialize_with", 53); ("flatten", 48); ("alias", 46);
    ("deny_unknown_fields", 43); ("untagged", 36); ("skip", 29);
    ("serialize_with", 28); ("with", 19); ("other", 17);
    ("transparent", 10); ("rename_all_fields", 9);
    ("skip_deserializing", 7); ("try_from", 6); ("into", 6);
    ("from", 5); ("content", 4); ("skip_serializing", 3);
    ("borrow", 3); ("remote", 1);
  ]

let count_where pred entries =
  List.fold_left (fun acc e -> if pred e then acc + 1 else acc) 0 entries

let serde_keys_of (_, _, _, family, inner) =
  if family = "serde" then Surface.parse_attr inner else []

let checks =
  [
    ( "registry size and split",
      List.length all_entries = layer_census.sl_attrs
      && List.length Codex_serde_attr_registry_core.entries = 1278
      && List.length Codex_serde_attr_registry_app_server.entries = 1591 );
    ( "family census",
      count_where (fun (_, _, _, f, _) -> f = "serde") all_entries
      = layer_census.sl_serde
      && count_where
           (fun (_, _, _, f, _) -> f = "serde_with::skip_serializing_none")
           all_entries
         = layer_census.sl_skip_serializing_none
      && count_where (fun (_, _, _, f, _) -> f = "serde_as") all_entries
         = layer_census.sl_serde_as
      && count_where
           (fun (_, _, _, f, _) -> f = "serde_with::serde_as")
           all_entries
         = layer_census.sl_serde_with_serde_as );
    ( "per-crate census",
      List.for_all
        (fun c ->
          count_where (fun (crate, _, _, _, _) -> crate = c.sc_crate)
            all_entries
          = c.sc_attrs)
        crate_censuses
      && List.fold_left (fun acc c -> acc + c.sc_attrs) 0 crate_censuses
         = layer_census.sl_attrs );
    ( "key census",
      List.for_all
        (fun (key, n) ->
          List.fold_left
            (fun acc e ->
              acc
              + List.length
                  (List.filter (fun (k, _) -> k = key) (serde_keys_of e)))
            0 all_entries
          = n)
        key_census
      && List.fold_left (fun acc (_, n) -> acc + n) 0 key_census
         = layer_census.sl_key_occurrences
      && List.length key_census = layer_census.sl_distinct_keys );
    ( "every key known and every form distinct-counted",
      List.for_all
        (fun e ->
          List.for_all
            (fun (k, _) -> List.mem k Surface.known_keys)
            (serde_keys_of e))
        all_entries
      && (let forms =
            List.sort_uniq String.compare
              (List.filter_map
                 (fun (_, _, _, f, inner) ->
                   if f = "serde" then Some inner else None)
                 all_entries)
          in
          List.length forms = layer_census.sl_distinct_forms) );
    ( "macro templates and tag values",
      count_where
        (fun (_, _, _, _, inner) -> inner = "rename = $wire")
        all_entries
      = layer_census.sl_macro_templates
      && List.for_all
           (fun e ->
             match Surface.key_value (serde_keys_of e) "tag" with
             | None -> true
             | Some tag -> List.mem tag Surface.occurring_tags)
           all_entries );
    ( "rename rules, predicates and default fns all homed",
      List.for_all
        (fun e ->
          let keys = serde_keys_of e in
          (match Surface.key_value keys "rename_all" with
           | None -> true
           | Some rule -> List.mem rule Surface.occurring_rules)
          && (match Surface.key_value keys "skip_serializing_if" with
              | None -> true
              | Some pred ->
                  List.mem_assoc pred
                    Surface.skip_serializing_if_predicates)
          && (match
                List.find_opt (fun (k, _) -> k = "default") keys
              with
              | Some (_, Some fn) ->
                  List.mem_assoc fn Surface.default_fn_values
              | _ -> true))
        all_entries );
    ( "representation arms occur as censused",
      count_where
        (fun e ->
          Surface.representation_of_attrs (serde_keys_of e)
          = Surface.Transparent)
        all_entries
      = 10
      && count_where
           (fun e ->
             Surface.representation_of_attrs (serde_keys_of e)
             = Surface.Untagged)
           all_entries
         = 36
      && count_where
           (fun e ->
             match Surface.representation_of_attrs (serde_keys_of e) with
             | Surface.Adjacently_tagged _ -> true
             | _ -> false)
           all_entries
         = 4
      && count_where
           (fun e ->
             match Surface.representation_of_attrs (serde_keys_of e) with
             | Surface.Internally_tagged _ -> true
             | _ -> false)
           all_entries
         = 92 );
  ]

let check_count = List.length checks
