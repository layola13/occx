(* Completeness round 33 (2026-12-25), protocol line: derive-set
   census + registry agreement.  Method in
   codex_derive_set_surface.ml.  Reconciliation: 1,934 type
   declarations = 1,840 with derive + 94 without; lexical
   derive attrs 1,826 = 1,824 directly-attributed types + 1
   second attr (app-server SessionSource derive(Default)) + 1
   macro template (v2_enum_from_core, 21 instantiations whose
   expanded sets are in the registry); lexical trait
   occurrences 12,499, per-type memberships 12,679 (macro
   expansion adds 21*9 - 9 = 180).  ococ overlap registered
   only; nothing reused. *)

module Surface = Codex_derive_set_surface

let all_entries =
  Codex_derive_set_registry_core.entries
  @ Codex_derive_set_registry_app_server.entries

type crate_census = {
  dc_crate : string;
  dc_types : int;
  dc_with_derive : int;
  dc_memberships : int;
}

let crate_censuses =
  [
    { dc_crate = "protocol"; dc_types = 615; dc_with_derive = 600; dc_memberships = 4106 };
    { dc_crate = "history"; dc_types = 50; dc_with_derive = 45; dc_memberships = 231 };
    { dc_crate = "rollout"; dc_types = 84; dc_with_derive = 49; dc_memberships = 149 };
    { dc_crate = "state"; dc_types = 103; dc_with_derive = 82; dc_memberships = 297 };
    { dc_crate = "app-server-protocol"; dc_types = 1031; dc_with_derive = 1022; dc_memberships = 7703 };
    { dc_crate = "prompts"; dc_types = 20; dc_with_derive = 19; dc_memberships = 64 };
    { dc_crate = "utils/absolute-path"; dc_types = 3; dc_with_derive = 1; dc_memberships = 10 };
    { dc_crate = "utils/string"; dc_types = 4; dc_with_derive = 1; dc_memberships = 1 };
    { dc_crate = "utils/output-truncation"; dc_types = 2; dc_with_derive = 1; dc_memberships = 5 };
    { dc_crate = "utils/json-equality"; dc_types = 3; dc_with_derive = 1; dc_memberships = 1 };
    { dc_crate = "utils/path-uri"; dc_types = 9; dc_with_derive = 9; dc_memberships = 54 };
    { dc_crate = "utils/model-facing-id"; dc_types = 8; dc_with_derive = 8; dc_memberships = 46 };
    { dc_crate = "utils/redacted-string"; dc_types = 2; dc_with_derive = 2; dc_memberships = 12 };
  ]

type layer_census = {
  dl_types : int;
  dl_structs : int;
  dl_enums : int;
  dl_with_derive : int;
  dl_without_derive : int;
  dl_derive_attrs_lexical : int;
  dl_trait_occurrences_lexical : int;
  dl_memberships : int;
  dl_distinct_sets : int;
  dl_macro_instantiations : int;
  dl_cfg_attr : int;
}

let layer_census =
  {
    dl_types = 1934;
    dl_structs = 1395;
    dl_enums = 539;
    dl_with_derive = 1840;
    dl_without_derive = 94;
    dl_derive_attrs_lexical = 1826;
    dl_trait_occurrences_lexical = 12499;
    dl_memberships = 12679;
    dl_distinct_sets = 144;
    dl_macro_instantiations = 21;
    dl_cfg_attr = 1;
  }

(* Per-type trait membership counts (macro-expanded). *)
let trait_census =
  [
    ("Clone", 1734); ("Debug", 1719); ("PartialEq", 1604);
    ("Deserialize", 1533); ("Serialize", 1514); ("JsonSchema", 1457);
    ("TS", 1414); ("Eq", 955); ("Copy", 336); ("Default", 233);
    ("Hash", 52); ("ExperimentalApi", 44); ("Display", 33);
    ("Error", 12); ("Ord", 12); ("PartialOrd", 12);
    ("IntoStaticStr", 5); ("EnumIter", 5); ("FromRow", 2);
    ("EnumDiscriminants", 1); ("AsRefStr", 1); ("EnumString", 1);
  ]

(* The 144 distinct derive sets with type counts, descending. *)
let distinct_sets : (int * string) list =
  [
    (524, "Clone Debug Deserialize JsonSchema PartialEq Serialize TS");
    (391, "Clone Debug Deserialize Eq JsonSchema PartialEq Serialize TS");
    (161, "Clone Copy Debug Deserialize Eq JsonSchema PartialEq Serialize TS");
    (68, "Clone Debug Default Deserialize Eq JsonSchema PartialEq Serialize TS");
    (61, "Clone Debug Eq PartialEq");
    (59, "Clone Debug Deserialize JsonSchema Serialize TS");
    (36, "Clone Copy Debug Eq PartialEq");
    (36, "Clone Debug Default Deserialize JsonSchema PartialEq Serialize TS");
    (27, "Clone Debug Deserialize ExperimentalApi JsonSchema PartialEq Serialize TS");
    (26, "Deserialize");
    (25, "Clone Copy Debug Default Deserialize Eq JsonSchema PartialEq Serialize TS");
    (15, "Clone Debug PartialEq");
    (14, "Clone Copy");
    (14, "Clone Copy Debug");
    (14, "Clone Debug");
    (14, "Debug");
    (14, "Default");
    (13, "Clone Debug Deserialize Eq JsonSchema PartialEq Serialize");
    (12, "Clone Debug Deserialize Eq PartialEq Serialize");
    (11, "Clone");
    (10, "Clone Deserialize Eq JsonSchema PartialEq Serialize TS");
    (10, "Debug Eq PartialEq");
    (9, "Clone Debug Deserialize Eq Hash JsonSchema PartialEq Serialize TS");
    (8, "Clone Copy Debug Default Deserialize Display Eq JsonSchema PartialEq Serialize TS");
    (7, "Clone Debug Default");
    (7, "Clone Debug Default Deserialize ExperimentalApi JsonSchema PartialEq Serialize TS");
    (7, "Clone Debug Default Eq PartialEq");
    (7, "Clone Debug Deserialize Eq ExperimentalApi JsonSchema PartialEq Serialize TS");
    (7, "Clone Debug Deserialize Eq PartialEq");
    (7, "Clone Debug Deserialize JsonSchema PartialEq Serialize");
    (6, "Clone Copy Debug Deserialize Display Eq JsonSchema PartialEq Serialize TS");
    (6, "Deserialize JsonSchema Serialize");
    (5, "Clone Copy Debug Default Deserialize Eq JsonSchema PartialEq Serialize");
    (5, "Clone Copy Debug Default Eq PartialEq");
    (5, "Clone Copy Debug Deserialize Eq Hash JsonSchema PartialEq Serialize TS");
    (5, "Clone Copy Eq PartialEq");
    (5, "Clone Debug Default Deserialize Eq JsonSchema PartialEq Serialize");
    (5, "Clone Debug Deserialize Serialize");
    (5, "Deserialize Serialize");
    (5, "Serialize");
    (4, "Clone Copy Debug Default Deserialize Display Eq Hash JsonSchema PartialEq Serialize TS");
    (4, "Clone Copy Debug Default Deserialize Eq Hash JsonSchema PartialEq Serialize TS");
    (4, "Clone Copy Debug Deserialize Eq PartialEq Serialize");
    (4, "Clone Debug Default Deserialize Eq PartialEq Serialize");
    (4, "Clone Debug Deserialize PartialEq Serialize");
    (4, "Clone Debug Eq JsonSchema PartialEq Serialize TS");
    (4, "Clone Deserialize JsonSchema PartialEq Serialize TS");
    (4, "Debug Default");
    (4, "Debug Eq Error PartialEq");
    (4, "TS");
    (3, "Clone Copy Debug Default Deserialize Eq PartialEq Serialize");
    (3, "Clone Copy Debug Eq PartialEq Serialize");
    (3, "Clone Debug Default PartialEq");
    (3, "Clone Debug Deserialize");
    (3, "Clone Debug Deserialize Eq Hash JsonSchema Ord PartialEq PartialOrd Serialize TS");
    (3, "Clone Debug Eq Hash PartialEq");
    (3, "Clone Debug JsonSchema PartialEq Serialize TS");
    (3, "Clone Debug Serialize");
    (3, "Clone Deserialize JsonSchema PartialEq Serialize");
    (3, "Clone PartialEq");
    (3, "Debug Deserialize");
    (3, "Debug Error");
    (2, "Clone Copy Debug Deserialize Display EnumIter Eq Hash JsonSchema PartialEq Serialize TS");
    (2, "Clone Copy Debug Deserialize Eq JsonSchema PartialEq Serialize");
    (2, "Clone Copy Debug Deserialize Eq PartialEq Serialize TS");
    (2, "Clone Copy Debug Deserialize JsonSchema PartialEq Serialize TS");
    (2, "Clone Copy Debug Eq Hash PartialEq TS");
    (2, "Clone Debug Default Deserialize Eq Hash JsonSchema PartialEq Serialize TS");
    (2, "Clone Debug Default Deserialize Eq Hash PartialEq Serialize");
    (2, "Clone Debug Deserialize Display Eq JsonSchema PartialEq Serialize TS");
    (2, "Clone Debug Deserialize Display JsonSchema Serialize TS");
    (2, "Clone Debug Deserialize Eq Hash JsonSchema PartialEq Serialize");
    (2, "Clone Debug Deserialize JsonSchema Serialize");
    (2, "Clone Debug Eq Error PartialEq");
    (2, "Clone Deserialize Eq JsonSchema PartialEq Serialize");
    (2, "Clone Eq PartialEq");
    (2, "Debug Default Eq PartialEq");
    (2, "Debug Default PartialEq");
    (1, "AsRefStr Clone Copy Debug Display EnumString Eq PartialEq");
    (1, "Clone Copy Debug Default");
    (1, "Clone Copy Debug Default Deserialize Display Eq PartialEq Serialize TS");
    (1, "Clone Copy Debug Default Deserialize Display JsonSchema PartialEq Serialize TS");
    (1, "Clone Copy Debug Deserialize Display EnumIter Eq JsonSchema Ord PartialEq PartialOrd Serialize TS");
    (1, "Clone Copy Debug Deserialize Display EnumIter Eq JsonSchema PartialEq Serialize TS");
    (1, "Clone Copy Debug Deserialize Display Eq Hash JsonSchema Ord PartialEq PartialOrd Serialize TS");
    (1, "Clone Copy Debug Deserialize Display Eq PartialEq Serialize");
    (1, "Clone Copy Debug Deserialize EnumIter Eq JsonSchema PartialEq Serialize TS");
    (1, "Clone Copy Debug Deserialize Eq ExperimentalApi JsonSchema PartialEq Serialize TS");
    (1, "Clone Copy Debug Deserialize Eq Hash JsonSchema Ord PartialEq PartialOrd Serialize TS");
    (1, "Clone Copy Debug Deserialize Eq Hash JsonSchema PartialEq Serialize");
    (1, "Clone Copy Debug Deserialize Eq Hash Ord PartialEq PartialOrd Serialize");
    (1, "Clone Copy Debug Deserialize Eq Hash PartialEq Serialize");
    (1, "Clone Copy Debug Deserialize Eq IntoStaticStr JsonSchema PartialEq Serialize TS");
    (1, "Clone Copy Debug Deserialize Eq JsonSchema Ord PartialEq PartialOrd Serialize TS");
    (1, "Clone Copy Debug Deserialize Eq PartialEq");
    (1, "Clone Copy Debug Deserialize JsonSchema PartialEq Serialize");
    (1, "Clone Copy Debug Eq Error PartialEq");
    (1, "Clone Copy Debug Eq Hash PartialEq");
    (1, "Clone Copy Debug Eq IntoStaticStr PartialEq");
    (1, "Clone Copy Debug PartialEq");
    (1, "Clone Copy Debug Serialize");
    (1, "Clone Copy PartialEq");
    (1, "Clone Debug Default Deserialize");
    (1, "Clone Debug Default Deserialize Display Eq JsonSchema PartialEq Serialize TS");
    (1, "Clone Debug Default Deserialize Eq IntoStaticStr JsonSchema PartialEq Serialize TS");
    (1, "Clone Debug Default Deserialize Eq PartialEq");
    (1, "Clone Debug Default Deserialize JsonSchema PartialEq Serialize");
    (1, "Clone Debug Default Deserialize JsonSchema Serialize TS");
    (1, "Clone Debug Default Deserialize Serialize");
    (1, "Clone Debug Default Eq Hash JsonSchema PartialEq TS");
    (1, "Clone Debug Default Eq Hash PartialEq TS");
    (1, "Clone Debug Default Eq PartialEq Serialize");
    (1, "Clone Debug Default JsonSchema PartialEq TS");
    (1, "Clone Debug Deserialize Display ExperimentalApi JsonSchema Serialize TS");
    (1, "Clone Debug Deserialize Eq Hash JsonSchema Ord PartialEq PartialOrd Serialize");
    (1, "Clone Debug Deserialize Eq Hash JsonSchema PartialEq TS");
    (1, "Clone Debug Deserialize Eq Hash Ord PartialEq PartialOrd Serialize");
    (1, "Clone Debug Deserialize Eq Hash PartialEq Serialize");
    (1, "Clone Debug Deserialize Eq Hash PartialEq TS");
    (1, "Clone Debug Deserialize Eq PartialEq Serialize TS");
    (1, "Clone Debug Deserialize Error JsonSchema PartialEq Serialize TS");
    (1, "Clone Debug Deserialize IntoStaticStr JsonSchema PartialEq Serialize TS");
    (1, "Clone Debug Deserialize Serialize TS");
    (1, "Clone Debug Eq");
    (1, "Clone Debug Eq Hash JsonSchema Ord PartialEq PartialOrd Serialize TS");
    (1, "Clone Debug Eq IntoStaticStr JsonSchema PartialEq TS");
    (1, "Clone Debug Eq JsonSchema PartialEq");
    (1, "Clone Debug Eq JsonSchema PartialEq TS");
    (1, "Clone Debug Eq Ord PartialEq PartialOrd");
    (1, "Clone Debug Eq PartialEq Serialize");
    (1, "Clone Debug ExperimentalApi JsonSchema PartialEq Serialize TS");
    (1, "Clone Debug FromRow");
    (1, "Clone Debug JsonSchema PartialEq");
    (1, "Clone Debug JsonSchema Serialize");
    (1, "Clone Debug JsonSchema Serialize TS");
    (1, "Clone Debug TS");
    (1, "Clone Default Deserialize Eq JsonSchema PartialEq Serialize");
    (1, "Clone Default Deserialize Eq JsonSchema PartialEq Serialize TS");
    (1, "Clone Deserialize JsonSchema Serialize TS");
    (1, "Clone JsonSchema Serialize");
    (1, "Debug Deserialize Serialize");
    (1, "Debug EnumDiscriminants Error");
    (1, "Deserialize JsonSchema");
    (1, "FromRow");
  ]

let traits_of_entry (_, _, _, _, set) =
  if set = "" then [] else String.split_on_char ' ' set

let count_where pred = List.length (List.filter pred all_entries)

let checks =
  [
    ( "registry totals",
      List.length all_entries = layer_census.dl_types
      && count_where (fun (_, _, _, kind, _) -> kind = "struct")
         = layer_census.dl_structs
      && count_where (fun (_, _, _, kind, _) -> kind = "enum")
         = layer_census.dl_enums
      && count_where (fun e -> traits_of_entry e <> [])
         = layer_census.dl_with_derive
      && count_where (fun e -> traits_of_entry e = [])
         = layer_census.dl_without_derive );
    ( "membership total",
      List.fold_left
        (fun acc e -> acc + List.length (traits_of_entry e))
        0 all_entries
      = layer_census.dl_memberships );
    ( "per-crate census agrees with registry",
      List.for_all
        (fun c ->
          let mine =
            List.filter (fun (crate, _, _, _, _) -> crate = c.dc_crate)
              all_entries
          in
          List.length mine = c.dc_types
          && List.length
               (List.filter (fun e -> traits_of_entry e <> []) mine)
             = c.dc_with_derive
          && List.fold_left
               (fun acc e -> acc + List.length (traits_of_entry e))
               0 mine
             = c.dc_memberships)
        crate_censuses );
    ( "trait census agrees with registry",
      List.for_all
        (fun (trait, expected) ->
          count_where (fun e -> List.mem trait (traits_of_entry e))
          = expected)
        trait_census
      && List.length trait_census = 22 );
    ( "distinct sets agree with registry",
      List.length distinct_sets = layer_census.dl_distinct_sets
      && List.fold_left (fun acc (n, _) -> acc + n) 0 distinct_sets
         = layer_census.dl_with_derive
      && List.for_all
           (fun (n, set) ->
             count_where (fun (_, _, _, _, s) -> s = set) = n)
           distinct_sets );
    ( "only ProfileWorkspaceRoot breaks a derive law (manual PartialEq)",
      let violators =
        List.filter_map
          (fun ((_, _, name, _, _) as e) ->
            match Surface.derive_set_violations (traits_of_entry e) with
            | [] -> None
            | laws -> Some (name, laws))
          all_entries
      in
      violators = [ ("ProfileWorkspaceRoot", [ "eq_implies_partial_eq" ]) ] );
    ( "rare trait homes are in the registry",
      count_where (fun e -> List.mem "Display" (traits_of_entry e)) = 33
      && count_where (fun e -> List.mem "Ord" (traits_of_entry e)) = 12
      && count_where (fun e -> List.mem "Hash" (traits_of_entry e)) = 52
      && count_where (fun e -> List.mem "FromRow" (traits_of_entry e)) = 2 );
  ]

let check_count = List.length checks
