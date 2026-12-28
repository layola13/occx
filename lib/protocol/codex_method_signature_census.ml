(* Completeness round 37 (2026-12-25), protocol line: method
   signature census + registry agreement.  Method and
   semantics in codex_method_signature_surface.ml.  Layer:
   1,985 depth-1 methods in the 840 manual impl blocks =
   1,458 inherent + 527 trait, correcting round 36's 1,913
   (19 const fn + 19 PathUri methods after a raw-string
   literal + 3 ordinary methods missed, 31 macro-generated
   CodexErr constructors not expanded; the round-36 files
   are left as the historical record and this census
   carries the corrected denominator).  The absent cluster
   is the 36 pub inherent methods whose names occurred in
   occx only as registry classifications, homed in the
   surface module and registered below.  ococ overlap
   registered only; nothing reused. *)

module Surface = Codex_method_signature_surface

let all_entries =
  Codex_method_signature_registry_core.entries
  @ Codex_method_signature_registry_app_server.entries

type crate_census = {
  mc_crate : string;
  mc_methods : int;
  mc_inherent : int;
  mc_trait : int;
}

let crate_censuses =
  [ { mc_crate = "protocol"; mc_methods = 764; mc_inherent = 566; mc_trait = 198 };
    { mc_crate = "history"; mc_methods = 131; mc_inherent = 92; mc_trait = 39 };
    { mc_crate = "rollout"; mc_methods = 189; mc_inherent = 151; mc_trait = 38 };
    { mc_crate = "state"; mc_methods = 334; mc_inherent = 294; mc_trait = 40 };
    { mc_crate = "app-server-protocol"; mc_methods = 344; mc_inherent = 185; mc_trait = 159 };
    { mc_crate = "prompts"; mc_methods = 82; mc_inherent = 60; mc_trait = 22 };
    { mc_crate = "utils/absolute-path"; mc_methods = 17; mc_inherent = 17; mc_trait = 0 };
    { mc_crate = "utils/string"; mc_methods = 6; mc_inherent = 1; mc_trait = 5 };
    { mc_crate = "utils/output-truncation"; mc_methods = 2; mc_inherent = 1; mc_trait = 1 };
    { mc_crate = "utils/json-equality"; mc_methods = 5; mc_inherent = 5; mc_trait = 0 };
    { mc_crate = "utils/path-uri"; mc_methods = 79; mc_inherent = 66; mc_trait = 13 };
    { mc_crate = "utils/model-facing-id"; mc_methods = 24; mc_inherent = 19; mc_trait = 5 };
    { mc_crate = "utils/redacted-string"; mc_methods = 8; mc_inherent = 1; mc_trait = 7 } ]

type layer_census = {
  ml_methods : int;
  ml_inherent : int;
  ml_trait : int;
  ml_round36_registered : int;
  ml_missed_const_fn : int;
  ml_missed_path_uri : int;
  ml_missed_ordinary : int;
  ml_macro_generated : int;
  ml_pub : int;
  ml_pub_crate : int;
  ml_pub_super : int;
  ml_private : int;
  ml_async : int;
  ml_const : int;
  ml_generic : int;
  ml_where : int;
  ml_impl_trait_param : int;
  ml_dyn : int;
  ml_with_attrs : int;
  ml_distinct_names : int;
  ml_distinct_signatures : int;
  ml_absent_cluster : int;
}

let layer_census =
  { ml_methods = 1985;
    ml_inherent = 1458;
    ml_trait = 527;
    ml_round36_registered = 1913;
    ml_missed_const_fn = 19;
    ml_missed_path_uri = 19;
    ml_missed_ordinary = 3;
    ml_macro_generated = 31;
    ml_pub = 1082;
    ml_pub_crate = 78;
    ml_pub_super = 41;
    ml_private = 784;
    ml_async = 231;
    (* 19 const fn + 14 associated consts (round 38
       correction of the CodexErr unit constructors). *)
    ml_const = 33;
    ml_generic = 78;
    ml_where = 34;
    ml_impl_trait_param = 48;
    ml_dyn = 23;
    ml_with_attrs = 46;
    ml_distinct_names = 1262;
    ml_distinct_signatures = 1671;
    ml_absent_cluster = 36 }

(* Receiver census over the 1,985 methods. *)
let receiver_census =
  [ ("&self", 911);
    ("&mut self", 229);
    ("self", 121);
    ("mut self", 59);
    ("self: &Arc<Self>", 4);
    ("none", 661) ]

(* Return-shape census. *)
let return_shape_census =
  [ ("Self", 518);
    ("Result", 517);
    ("Option", 209);
    ("unit", 182);
    ("reference", 115);
    ("impl Trait", 16);
    ("other", 428) ]

(* Argument-count census, receiver excluded. *)
let arg_count_census =
  [ (0, 707); (1, 937); (2, 223); (3, 68); (4, 29); (5, 11);
    (6, 3); (8, 2); (9, 1); (11, 1); (12, 2); (14, 1) ]

(* The 36 absent-cluster methods with their surface home:
   crate, file, line, self type, name, home. *)
type absent_method_home = string * string * int * string * string * string

let absent_method_homes : absent_method_home list =
  [ ("protocol", "src/tool_name.rs", 39, "ToolName", "with_default_namespace", "tool_name_with_default_namespace");
    ("protocol", "src/turn_input.rs", 213, "TurnInputRequest<I>", "with_thread_settings", "turn_input_apply_setter");
    ("protocol", "src/turn_input.rs", 226, "TurnInputRequest<I>", "with_additional_context", "turn_input_apply_setter");
    ("protocol", "src/turn_input.rs", 235, "TurnInputRequest<I>", "with_responses_metadata", "turn_input_apply_setter");
    ("protocol", "src/turn_input.rs", 244, "TurnInputRequest<I>", "with_responses_metadata_patch", "turn_input_apply_setter");
    ("protocol", "src/turn_input.rs", 253, "TurnInputRequest<I>", "with_trace", "turn_input_apply_setter");
    ("protocol", "src/user_input.rs", 98, "TextElement", "set_placeholder", "text_element_set_placeholder");
    ("app-server-protocol", "src/protocol/v2/turn.rs", 439, "TextElement", "set_placeholder", "text_element_set_placeholder");
    ("utils/absolute-path", "src/lib.rs", 131, "AbsolutePathBuf", "as_path", "absolute_path_buf_as_path");
    ("utils/path-uri", "src/api_path_string.rs", 233, "LegacyAppPathString", "as_path", "legacy_app_path_string_as_path");
    ("rollout", "src/recorder.rs", 221, "RolloutRecorderParams", "with_attached_thread", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 271, "RolloutRecorderParams", "with_git_info", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 282, "RolloutRecorderParams", "with_creator", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 302, "RolloutRecorderParams", "with_session_id", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 312, "RolloutRecorderParams", "with_rollout_id", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 323, "RolloutRecorderParams", "with_selected_capability_roots", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 337, "RolloutRecorderParams", "with_runtime_workspace_roots", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 351, "RolloutRecorderParams", "with_multi_agent_version", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 365, "RolloutRecorderParams", "with_history_mode", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 375, "RolloutRecorderParams", "with_history_base", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 386, "RolloutRecorderParams", "with_forked_from_ordinal_exclusive", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 397, "RolloutRecorderParams", "with_subagent_history_start_ordinal", "recorder_apply_setter");
    ("rollout", "src/recorder.rs", 411, "RolloutRecorderParams", "with_initial_window_id", "recorder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 76, "ThreadMetadataBuilder", "with_creator_user_id", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 81, "ThreadMetadataBuilder", "with_creator_account_id", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 86, "ThreadMetadataBuilder", "with_history_mode", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 91, "ThreadMetadataBuilder", "with_thread_source", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 96, "ThreadMetadataBuilder", "with_agent_nickname", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 101, "ThreadMetadataBuilder", "with_agent_role", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 106, "ThreadMetadataBuilder", "with_agent_path", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 111, "ThreadMetadataBuilder", "with_model_provider", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 121, "ThreadMetadataBuilder", "with_cli_version", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 126, "ThreadMetadataBuilder", "with_archived_at", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 131, "ThreadMetadataBuilder", "with_git_sha", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 136, "ThreadMetadataBuilder", "with_git_branch", "thread_metadata_builder_apply_setter");
    ("state", "src/model/thread_metadata_builder.rs", 141, "ThreadMetadataBuilder", "with_git_origin_url", "thread_metadata_builder_apply_setter") ]

let count_where pred entries =
  List.fold_left (fun acc e -> if pred e then acc + 1 else acc) 0 entries

let parsed_entries =
  List.map
    (fun (crate, file, line, impl_line, kind, head, self_type, name, sig_text, attrs) ->
      ( crate, file, line, impl_line, kind, head, self_type, name,
        sig_text, attrs, Surface.parse_signature sig_text ))
    all_entries

let distinct_count values =
  let sorted = List.sort String.compare values in
  let rec go acc = function
    | [] -> acc
    | [ _ ] -> acc + 1
    | a :: (b :: _ as rest) -> go (if a = b then acc else acc + 1) rest
  in
  go 0 sorted

let receiver_label = function
  | Surface.Recv_ref -> "&self"
  | Surface.Recv_ref_mut -> "&mut self"
  | Surface.Recv_value -> "self"
  | Surface.Recv_value_mut -> "mut self"
  | Surface.Recv_typed t -> "self: " ^ t
  | Surface.Recv_none -> "none"

let return_shape_label ms =
  match Surface.return_shape ms with
  | Surface.Ret_self -> "Self"
  | Surface.Ret_result -> "Result"
  | Surface.Ret_option -> "Option"
  | Surface.Ret_unit -> "unit"
  | Surface.Ret_reference -> "reference"
  | Surface.Ret_impl_trait -> "impl Trait"
  | Surface.Ret_other -> "other"

let checks =
  [ ( "registry total",
      List.length all_entries = layer_census.ml_methods
      && List.length Codex_method_signature_registry_core.entries = 1641
      && List.length Codex_method_signature_registry_app_server.entries
         = 344 );
    ( "denominator correction",
      layer_census.ml_round36_registered
      + layer_census.ml_missed_const_fn
      + layer_census.ml_missed_path_uri
      + layer_census.ml_missed_ordinary
      + layer_census.ml_macro_generated
      = layer_census.ml_methods
      && layer_census.ml_inherent + layer_census.ml_trait
         = layer_census.ml_methods );
    ( "kind split",
      count_where
        (fun (_, _, _, _, kind, _, _, _, _, _) -> kind = "inherent")
        all_entries
      = layer_census.ml_inherent
      && count_where
           (fun (_, _, _, _, kind, _, _, _, _, _) -> kind = "trait")
           all_entries
         = layer_census.ml_trait );
    ( "per-crate census",
      List.for_all
        (fun c ->
          let sub =
            List.filter
              (fun (crate, _, _, _, _, _, _, _, _, _) -> crate = c.mc_crate)
              all_entries
          in
          List.length sub = c.mc_methods
          && count_where
               (fun (_, _, _, _, kind, _, _, _, _, _) -> kind = "inherent")
               sub
             = c.mc_inherent
          && count_where
               (fun (_, _, _, _, kind, _, _, _, _, _) -> kind = "trait")
               sub
             = c.mc_trait)
        crate_censuses );
    ( "parser agreement on all signatures",
      List.for_all
        (fun (_, _, _, _, _, _, _, name, _, _, ms) ->
          ms.Surface.ms_name = name
          && Surface.qualifiers_well_formed ms
          && not ms.Surface.ms_is_unsafe)
        parsed_entries );
    ( "visibility census",
      count_where
        (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
          ms.Surface.ms_visibility = Surface.Vis_pub)
        parsed_entries
      = layer_census.ml_pub
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
             ms.Surface.ms_visibility = Surface.Vis_pub_crate)
           parsed_entries
         = layer_census.ml_pub_crate
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
             ms.Surface.ms_visibility = Surface.Vis_pub_super)
           parsed_entries
         = layer_census.ml_pub_super
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
             ms.Surface.ms_visibility = Surface.Vis_private)
           parsed_entries
         = layer_census.ml_private
      && List.for_all
           (fun (_, _, _, _, kind, _, _, _, _, _, ms) ->
             kind = "inherent"
             || ms.Surface.ms_visibility = Surface.Vis_private)
           parsed_entries );
    ( "qualifier census",
      count_where
        (fun (_, _, _, _, _, _, _, _, _, _, ms) -> ms.Surface.ms_is_async)
        parsed_entries
      = layer_census.ml_async
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) -> ms.Surface.ms_is_const)
           parsed_entries
         = layer_census.ml_const
      && List.for_all
           (fun (crate, _, _, _, _, _, _, _, _, _, ms) ->
             (not ms.Surface.ms_is_async)
             || crate = "state" || crate = "rollout")
           parsed_entries );
    ( "receiver census",
      List.fold_left (fun acc (_, n) -> acc + n) 0 receiver_census
      = layer_census.ml_methods
      && List.for_all
           (fun (label, n) ->
             count_where
               (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
                 receiver_label ms.Surface.ms_receiver = label)
               parsed_entries
             = n)
           receiver_census );
    ( "return shape census",
      List.fold_left (fun acc (_, n) -> acc + n) 0 return_shape_census
      = layer_census.ml_methods
      && List.for_all
           (fun (label, n) ->
             count_where
               (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
                 return_shape_label ms = label)
               parsed_entries
             = n)
           return_shape_census );
    ( "arg count census",
      List.fold_left (fun acc (_, n) -> acc + n) 0 arg_count_census
      = layer_census.ml_methods
      && List.for_all
           (fun (argc, n) ->
             count_where
               (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
                 List.length ms.Surface.ms_args = argc)
               parsed_entries
             = n)
           arg_count_census );
    ( "generic where impl dyn attrs",
      count_where
        (fun (_, _, _, _, _, _, _, _, _, _, ms) -> ms.Surface.ms_generics <> "")
        parsed_entries
      = layer_census.ml_generic
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) -> ms.Surface.ms_where <> "")
           parsed_entries
         = layer_census.ml_where
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
             Surface.signature_has_impl_trait_param ms)
           parsed_entries
         = layer_census.ml_impl_trait_param
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, _, ms) ->
             Surface.signature_has_dyn ms)
           parsed_entries
         = layer_census.ml_dyn
      && count_where
           (fun (_, _, _, _, _, _, _, _, _, attrs, _) -> attrs <> "")
           parsed_entries
         = layer_census.ml_with_attrs );
    ( "distinct names and signatures",
      distinct_count
        (List.map (fun (_, _, _, _, _, _, _, name, _, _) -> name) all_entries)
      = layer_census.ml_distinct_names
      && distinct_count
           (List.map
              (fun (_, _, _, _, _, _, _, _, sig_text, _) -> sig_text)
              all_entries)
         = layer_census.ml_distinct_signatures );
    ( "absent cluster registry",
      List.length absent_method_homes = layer_census.ml_absent_cluster
      && List.for_all
           (fun (crate, file, line, self_type, name, home) ->
             home <> ""
             && List.exists
                  (fun (crate', file', line', _, kind, _, self_type', name', _, _) ->
                    crate' = crate && file' = file && line' = line
                    && self_type' = self_type && name' = name
                    && kind = "inherent")
                  all_entries)
           absent_method_homes ) ]

let check_count = List.length checks
