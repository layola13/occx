(* Completeness round 35 (2026-12-25), protocol line: generator
   attribute census + registry agreement.  Method and semantics
   in codex_generator_attr_surface.ml.  Layer: 2,493 attribute
   occurrences = 2,295 #[ts(...)] + 140 #[schemars(...)] + 51
   #[strum(...)] + 7 #[strum_discriminants(...)]; 2,772 key
   occurrences (ts 2,560 / 14 keys, schemars 154 / 10, strum
   51 / 2, strum_discriminants 7 / 5); 281 distinct normalized
   inner forms; 4 macro templates ($wire in app-server
   common.rs).  ococ overlap registered only; nothing reused. *)

module Surface = Codex_generator_attr_surface

let all_entries =
  Codex_generator_attr_registry_core.entries
  @ Codex_generator_attr_registry_app_server.entries

type crate_census = { gc_crate : string; gc_attrs : int }

let crate_censuses =
  [ { gc_crate = "protocol"; gc_attrs = 610 };
    { gc_crate = "history"; gc_attrs = 3 };
    { gc_crate = "rollout"; gc_attrs = 0 };
    { gc_crate = "state"; gc_attrs = 1 };
    { gc_crate = "app-server-protocol"; gc_attrs = 1872 };
    { gc_crate = "prompts"; gc_attrs = 0 };
    { gc_crate = "utils/absolute-path"; gc_attrs = 0 };
    { gc_crate = "utils/string"; gc_attrs = 0 };
    { gc_crate = "utils/output-truncation"; gc_attrs = 0 };
    { gc_crate = "utils/json-equality"; gc_attrs = 0 };
    { gc_crate = "utils/path-uri"; gc_attrs = 7 };
    { gc_crate = "utils/model-facing-id"; gc_attrs = 0 };
    { gc_crate = "utils/redacted-string"; gc_attrs = 0 } ]

type layer_census = {
  gl_attrs : int;
  gl_ts : int;
  gl_schemars : int;
  gl_strum : int;
  gl_strum_discriminants : int;
  gl_key_occurrences : int;
  gl_distinct_inners : int;
  gl_macro_templates : int;
}

let layer_census =
  { gl_attrs = 2493;
    gl_ts = 2295;
    gl_schemars = 140;
    gl_strum = 51;
    gl_strum_discriminants = 7;
    gl_key_occurrences = 2772;
    gl_distinct_inners = 281;
    gl_macro_templates = 4 }

(* Per-family key occurrences across the registered entries. *)
let ts_key_census =
  [ ("export_to", 944); ("optional", 806); ("rename_all", 222);
    ("type", 200); ("rename", 183); ("as", 71); ("tag", 61);
    ("skip", 34); ("untagged", 13); ("optional_fields", 10);
    ("concrete", 6); ("rename_all_fields", 5); ("inline", 4);
    ("flatten", 1) ]

let schemars_key_census =
  [ ("with", 49); ("skip", 35); ("rename", 23);
    ("rename_all", 15); ("skip_serializing_if", 9);
    ("schema_with", 7); ("deny_unknown_fields", 7);
    ("required", 6); ("title", 2); ("range", 1) ]

let strum_key_census =
  [ ("serialize_all", 34); ("serialize", 17) ]

let discriminant_key_census =
  [ ("strum", 2); ("serde", 2); ("name", 1); ("derive", 1);
    ("doc", 1) ]

let count_where pred entries =
  List.fold_left
    (fun acc e -> if pred e then acc + 1 else acc)
    0 entries

let keys_of (_, _, _, _, inner) = Surface.parse_attr inner

let key_census_agrees family census =
  List.for_all
    (fun (key, n) ->
      List.fold_left
        (fun acc ((_, _, _, fam, _) as e) ->
          if fam <> family then acc
          else
            acc
            + List.length
                (List.filter (fun (k, _) -> k = key) (keys_of e)))
        0 all_entries
      = n)
    census

let distinct_inners =
  let seen = Hashtbl.create 512 in
  List.iter
    (fun (_, _, _, fam, inner) ->
      Hashtbl.replace seen (fam, inner) ())
    all_entries;
  Hashtbl.length seen

let checks =
  [ ( "registry size and split",
      List.length all_entries = layer_census.gl_attrs
      && List.length Codex_generator_attr_registry_core.entries
         = 621
      && List.length
           Codex_generator_attr_registry_app_server.entries
         = 1872 );
    ( "family census",
      count_where (fun (_, _, _, f, _) -> f = "ts") all_entries
      = layer_census.gl_ts
      && count_where
           (fun (_, _, _, f, _) -> f = "schemars")
           all_entries
         = layer_census.gl_schemars
      && count_where (fun (_, _, _, f, _) -> f = "strum") all_entries
         = layer_census.gl_strum
      && count_where
           (fun (_, _, _, f, _) -> f = "strum_discriminants")
           all_entries
         = layer_census.gl_strum_discriminants );
    ( "per-crate census",
      List.for_all
        (fun c ->
          count_where
            (fun (crate, _, _, _, _) -> crate = c.gc_crate)
            all_entries
          = c.gc_attrs)
        crate_censuses
      && List.fold_left (fun acc c -> acc + c.gc_attrs) 0
           crate_censuses
         = layer_census.gl_attrs );
    ( "ts key census",
      key_census_agrees "ts" ts_key_census
      && List.fold_left (fun acc (_, n) -> acc + n) 0
           ts_key_census
         = 2560
      && List.length ts_key_census
         = List.length Surface.known_ts_keys );
    ( "schemars key census",
      key_census_agrees "schemars" schemars_key_census
      && List.fold_left (fun acc (_, n) -> acc + n) 0
           schemars_key_census
         = 154
      && List.length schemars_key_census
         = List.length Surface.known_schemars_keys );
    ( "strum key census",
      key_census_agrees "strum" strum_key_census
      && key_census_agrees "strum_discriminants"
           discriminant_key_census
      && List.fold_left (fun acc (_, n) -> acc + n) 0
           strum_key_census
         = 51
      && List.fold_left (fun acc (_, n) -> acc + n) 0
           discriminant_key_census
         = 7 );
    ( "key occurrences and distinct inners",
      List.fold_left
        (fun acc e -> acc + List.length (keys_of e))
        0 all_entries
      = layer_census.gl_key_occurrences
      && distinct_inners = layer_census.gl_distinct_inners );
    ( "macro templates and rare keys",
      count_where
        (fun (_, _, _, _, inner) ->
          inner = "rename = $wire" || inner = "serialize = $wire")
        all_entries
      = layer_census.gl_macro_templates
      && count_where
           (fun e -> Surface.has_key (keys_of e) "flatten")
           all_entries
         = 1
      && count_where
           (fun e -> Surface.has_key (keys_of e) "range")
           all_entries
         = 1
      && count_where
           (fun e -> Surface.has_key (keys_of e) "schema_with")
           all_entries
         = 7 );
    ( "export dirs and optional forms",
      count_where
        (fun e ->
          Surface.key_value (keys_of e) "export_to"
          = Some (Some "v2/"))
        all_entries
      = 940
      && count_where
           (fun e ->
             Surface.key_value (keys_of e) "export_to"
             = Some (Some "protocol/"))
           all_entries
         = 4
      && count_where
           (fun e ->
             Surface.ts_optional_kind_of_keys (keys_of e)
             = Surface.Ts_optional_nullable)
           all_entries
         = 390
      && count_where
           (fun e ->
             Surface.ts_optional_kind_of_keys (keys_of e)
             = Surface.Ts_optional)
           all_entries
         = 416 );
  ]

let check_count = List.length checks
