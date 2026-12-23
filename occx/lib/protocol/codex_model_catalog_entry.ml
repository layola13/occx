(* Model catalog entry points (T2 protocol, differential fix
   round 4). Pass 4 probe: app-server model/list returned empty
   data because no protocol surface turned the transcribed
   catalog (ModelInfo/ModelPreset in Codex_openai_models,
   From<ModelInfo> + filter_by_auth + mark_default in
   Codex_model_catalog_precision) into the v2 Model wire shape
   or applied the catalog_processor pagination contract; root
   had nothing to call but an empty stub.

   Upstream (52baeae): app-server/src/models.rs
   (supported_models/model_from_preset/
   reasoning_efforts_from_preset), app-server/src/
   request_processors/catalog_processor.rs list_models
   (limit/cursor/include_hidden pagination, invalid-request
   wording), models-manager/src/manager.rs
   build_available_models (stable priority sort, preset
   conversion, auth filter, default marking),
   app-server-protocol/src/protocol/v2/model.rs (Model,
   ModelUpgradeInfo, ModelAvailabilityNux, ModelServiceTier,
   ModelAccessPrograms, DaybreakAvailability,
   MultiAgentVersion wire shapes, all camelCase),
   protocol/src/openai_models.rs ModelPreset (available_
   access_programs + multi_agent_version fields, restored in
   Codex_openai_models this round).

   Root/provider supply the catalog snapshot (bundled or
   refreshed ModelInfo list) and the auth-mode boolean; this
   module owns ordering, filtering, default marking, wire
   shaping and pagination so no protocol rule is re-derived
   outside the protocol library. Refresh/network discovery
   stays with the provider track.

   Reuse (iron rule): preset conversion/filter/default from
   Codex_model_catalog_precision unchanged; RFC3339 parsing
   from Codex_rollout_thread_list; JSON shape from Codex_json
   (ococ lib/json.ml pattern). ococ has no codex model
   catalog. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Openai = Codex_openai_models
module Catalog = Codex_model_catalog_precision

(* ---------- v2 wire conversions (v2/model.rs) ---------- *)

(* MultiAgentVersion: V3 selects different tools on the V2
   runtime and serializes as v2. *)
let multi_agent_version_wire = function
  | Proto.Multi_disabled -> "disabled"
  | Proto.Multi_v1 -> "v1"
  | Proto.Multi_v2 | Proto.Multi_v3 -> "v2"

(* DaybreakAvailability v2 enum (camelCase); unknown core
   values land on the serde(other) Default arm upstream, and
   the core type here is already closed over the same four. *)
let daybreak_availability_wire = function
  | Openai.Daybreak_available -> "available"
  | Openai.Daybreak_enrollment_required -> "enrollmentRequired"
  | Openai.Daybreak_unavailable_for_model -> "unavailableForModel"
  | Openai.Daybreak_default -> "default"

(* CyberAccessProgram v2 enum (camelCase). *)
let cyber_access_program_wire = function
  | Proto.Cyber_standard -> "standard"
  | Proto.Cyber_daybreak_blue -> "daybreakBlue"
  | Proto.Cyber_daybreak_red -> "daybreakRed"

let access_programs_wire (programs : Openai.model_access_programs) =
  J.obj
    [ ( "cyber",
        J.some
          (J.Array
             (List.map
                (fun program -> J.String (cyber_access_program_wire program))
                programs.Openai.cyber_programs)) );
      ( "daybreakAvailability",
        J.some
          (J.String
             (daybreak_availability_wire
                programs.Openai.daybreak_availability)) ) ]

let opt_string_json = function None -> J.Null | Some s -> J.String s

(* ModelUpgradeInfo: retirement_at is the Unix timestamp of
   the catalog RFC3339 instant (chrono DateTime::timestamp). *)
let upgrade_info_wire (upgrade : Openai.model_upgrade) =
  let retirement_at =
    match upgrade.Openai.retirement_at with
    | None -> J.Null
    | Some text -> (
        match Codex_rollout_thread_list.parse_rfc3339 text with
        | Some ts -> J.int64 ts.Codex_rollout_thread_list.ts_secs
        | None -> J.Null)
  in
  J.obj
    [ ("model", J.some (J.String upgrade.Openai.id));
      ("upgradeCopy", J.some (opt_string_json upgrade.Openai.upgrade_copy));
      ("modelLink", J.some (opt_string_json upgrade.Openai.model_link));
      ( "migrationMarkdown",
        J.some (opt_string_json upgrade.Openai.migration_markdown) );
      ("retirementAt", J.some retirement_at) ]

(* model_from_preset (app-server/src/models.rs): field order
   is the v2 Model declaration order; supports_personality is
   always false, hidden is picker invisibility. *)
let model_wire_of_preset (preset : Openai.model_preset) =
  J.obj
    [ ("id", J.some (J.String preset.Openai.id));
      ("model", J.some (J.String preset.Openai.model));
      ( "upgrade",
        J.some
          (opt_string_json
             (Option.map
                (fun (u : Openai.model_upgrade) -> u.Openai.id)
                preset.Openai.upgrade)) );
      ( "upgradeInfo",
        J.some
          (match preset.Openai.upgrade with
           | None -> J.Null
           | Some upgrade -> upgrade_info_wire upgrade) );
      ( "availabilityNux",
        J.some
          (match preset.Openai.availability_nux with
           | None -> J.Null
           | Some message ->
               J.obj [ ("message", J.some (J.String message)) ]) );
      ("displayName", J.some (J.String preset.Openai.display_name));
      ("description", J.some (J.String preset.Openai.description));
      ( "modelSpecialty",
        J.some (opt_string_json preset.Openai.model_specialty) );
      ("hidden", J.some (J.Bool (not preset.Openai.show_in_picker)));
      ( "supportedReasoningEfforts",
        J.some
          (J.Array
             (List.map
                (fun (effort : Openai.reasoning_effort_preset) ->
                  J.obj
                    [ ( "reasoningEffort",
                        J.some
                          (Codex_config_types.reasoning_effort_to_json
                             effort.Openai.effort) );
                      ( "description",
                        J.some (J.String effort.Openai.description) ) ])
                preset.Openai.supported_reasoning_efforts)) );
      ( "defaultReasoningEffort",
        J.some
          (Codex_config_types.reasoning_effort_to_json
             preset.Openai.default_reasoning_effort) );
      ( "inputModalities",
        J.some
          (J.Array
             (List.map
                (fun modality ->
                  J.String (Openai.input_modality_to_string modality))
                preset.Openai.input_modalities)) );
      ("supportsPersonality", J.some (J.Bool false));
      ( "multiAgentVersion",
        J.some
          (match preset.Openai.multi_agent_version with
           | None -> J.Null
           | Some version -> J.String (multi_agent_version_wire version)) );
      ( "additionalSpeedTiers",
        J.some
          (J.Array
             (List.map
                (fun tier -> J.String tier)
                preset.Openai.additional_speed_tiers)) );
      ( "serviceTiers",
        J.some
          (J.Array
             (List.map
                (fun (tier : Openai.model_service_tier) ->
                  J.obj
                    [ ("id", J.some (J.String tier.Openai.id));
                      ("name", J.some (J.String tier.Openai.name));
                      ( "description",
                        J.some (J.String tier.Openai.description) ) ])
                preset.Openai.service_tiers)) );
      ( "defaultServiceTier",
        J.some (opt_string_json preset.Openai.default_service_tier) );
      ( "availableAccessPrograms",
        J.some
          (match preset.Openai.available_access_programs with
           | None -> J.Null
           | Some programs -> access_programs_wire programs) );
      ("isDefault", J.some (J.Bool preset.Openai.is_default)) ]

(* supported_models: picker filter unless include_hidden. *)
let supported_models presets include_hidden =
  presets
  |> List.filter (fun (preset : Openai.model_preset) ->
         include_hidden || preset.Openai.show_in_picker)
  |> List.map model_wire_of_preset

(* ---------- catalog snapshot -> presets ---------- *)

(* build_available_models (models-manager): stable sort by
   priority (Rust sort_by_key is stable), convert, filter by
   auth mode, mark the single default by picker visibility.
   [uses_codex_backend] is AuthManager::
   current_auth_uses_codex_backend, supplied by root/provider.
   The first-party catalog-order override in app-server
   model_catalog.rs re-sorts these presets by provider
   position afterwards; [presets_in_catalog_order] below is
   that step for root to apply when its conditions hold. *)
let presets_of_catalog ~uses_codex_backend models =
  let sorted =
    List.stable_sort
      (fun (a : Openai.model_info) (b : Openai.model_info) ->
        Int64.compare a.Openai.priority b.Openai.priority)
      models
  in
  let presets = List.map Catalog.model_preset_of_model_info sorted in
  let presets =
    Catalog.model_preset_filter_by_auth presets uses_codex_backend
  in
  Catalog.model_preset_mark_default_by_picker_visibility presets

let presets_in_catalog_order positions presets =
  let position_of slug =
    match List.assoc_opt slug positions with
    | Some index -> index
    | None -> List.length positions
  in
  List.stable_sort
    (fun (a : Openai.model_preset) (b : Openai.model_preset) ->
      Int.compare (position_of a.Openai.model) (position_of b.Openai.model))
    presets

(* ---------- model/list response ---------- *)

(* list_models pagination (catalog_processor.rs): limit
   defaults to the total, clamped to [1, total]; cursor is a
   decimal start index; errors are invalid-request wording
   verbatim. Params arrive as the wire object; absent/null
   fields are None (ModelListParams all optional). The
   model_provider param selects the catalog upstream of this
   entry (root/provider), it does not shape the response. *)
let model_list_response_entry ~presets params =
  let include_hidden =
    match J.find "includeHidden" params with
    | Some (J.Bool value) -> value
    | _ -> false
  in
  let models = supported_models presets include_hidden in
  let total = List.length models in
  if total = 0 then
    Ok
      (J.obj
         [ ("data", J.some (J.Array [])); ("nextCursor", J.some J.Null) ])
  else
    let limit =
      match J.find "limit" params with
      | Some value -> (
          match J.as_int64 value with
          | Some n when n >= 0L && n <= 4294967295L -> Some (Int64.to_int n)
          | _ -> None)
      | None -> None
    in
    let effective_limit =
      let requested = Option.value limit ~default:total in
      min (max requested 1) total
    in
    let cursor_result =
      match J.find "cursor" params with
      | None | Some J.Null -> Ok 0
      | Some (J.String cursor) -> (
          (* Rust usize FromStr: optional leading +, digits only *)
          let digits =
            if String.length cursor > 0 && cursor.[0] = '+' then
              String.sub cursor 1 (String.length cursor - 1)
            else cursor
          in
          let valid =
            String.length digits > 0
            && String.for_all
                 (fun c -> c >= '0' && c <= '9')
                 digits
          in
          match if valid then int_of_string_opt digits else None with
          | Some start -> Ok start
          | None -> Error (Printf.sprintf "invalid cursor: %s" cursor))
      | Some _ -> Error "invalid cursor: "
    in
    match cursor_result with
    | Error _ as error -> error
    | Ok start ->
        if start > total then
          Error
            (Printf.sprintf "cursor %d exceeds total models %d" start total)
        else
          let end_index = min (start + effective_limit) total in
          let items =
            models
            |> List.filteri (fun index _ ->
                   index >= start && index < end_index)
          in
          Ok
            (J.obj
               [ ("data", J.some (J.Array items));
                 ( "nextCursor",
                   J.some
                     (if end_index < total then
                        J.String (string_of_int end_index)
                      else J.Null) ) ])
