(* Typed memories-config TOML (config/src/types.rs MemoriesToml /
   MemoriesConfig plus protocol/src/memory_version.rs
   MemoryVersion, round 71).

   The config.toml shape check lived in the generic field-check
   table in Codex_config_toml_types (FTable "MemoriesToml"), but
   its version field used the custom string-only "unit variant"
   wording (FEnum) instead of the derive-enum wording, so a
   non-string version and a datetime spelling reported the wrong
   error.  That is fixed in the table this round (FDeriveEnum
   "MemoryVersion"); this module carries the typed serde surface
   that had no exact bodies: MemoriesToml decode, encode and
   Debug, MemoryVersion, and the MemoriesConfig effective
   defaults, clamps and service-tier normalization (From
   MemoriesToml), its Serialize body and Debug.

   Serde shape:
   - MemoriesToml carries only
     #[schemars(deny_unknown_fields)]: unknown keys are ignored
     by serde even repeated or ill-typed, and their values never
     decode.  The schemars range annotations (1..=4096,
     1..=128, 0..=100) are schema-only: serde accepts any
     in-type value and the effective conversion clamps.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes, and an
     ill-typed first sighting errors first.  No field is
     required: every field is Option and defaults to None
     (MemoriesToml derives Default upstream).
   - disable_on_external_context carries
     #[serde(alias = "no_memories_if_mcp_or_web_search")]: the
     alias decodes into the canonical field, alias + canonical
     (in either order) or the alias twice is a duplicate-field
     error naming the canonical field, before the second value
     decodes.  Encode always writes the canonical key.
   - MemoryVersion is a derive enum with
     rename_all = "lowercase" (v1 / v2, default V1): a
     non-string is "invalid type: ..., expected enum
     MemoryVersion", an unknown string is "unknown variant
     `x`, expected `v1` or `v2`".  String fields and the
     version accept a TOML datetime as its string spelling (so
     a datetime version is an unknown variant, not a type
     error).
   - usize fields reject a negative integer as "invalid value:
     integer `-1`, expected usize" and any other shape as
     "invalid type: ..., expected usize"; i64 fields accept the
     full TOML integer range and report "expected i64" for
     other shapes (a float is not coerced).
   - Serialize (MemoriesToml): Option fields skip when None
     (the toml serializer drops None table values), present
     fields encode in declaration order, unknown keys drop,
     encode does not re-validate (an out-of-clamp-range value
     encodes as-is; clamping happens only in the effective
     conversion).
   - MemoriesConfig is Serialize-only upstream (no Deserialize
     derive): version, the six booleans, the six numbers and
     consolidation_service_tier always materialize in
     declaration order; extract_model / consolidation_model
     skip when None.
   - Effective conversion (From<MemoriesToml>): defaults
     version V1, dual_write false, disable_on_external_context
     false, generate_memories true, use_memories true,
     dedicated_tools false, max_raw_memories_for_consolidation
     256 clamped to 1..=4096, max_unused_days 30 clamped to
     0..=365, max_rollout_age_days 10 clamped to 0..=90,
     max_rollouts_per_startup 2 clamped to 1..=128,
     min_rollout_idle_hours 6 clamped to 1..=48,
     min_rate_limit_remaining_percent 25 clamped to 0..=100,
     extract/consolidation models pass through, and
     consolidation_service_tier defaults to "default" with
     ServiceTier request-value normalization ("fast" and
     "priority" both become "priority", "flex" stays "flex",
     anything else -- including "default" and case variants --
     passes through unchanged).
   - Debug is derived for both structs and MemoryVersion
     (V1 / V2).

   Reuse note: ococ has no memories-config surface
   (registration only, no linking). *)

module T = Codex_toml
module Apps = Codex_config_apps_config_toml

(* protocol config_types.rs SERVICE_TIER_DEFAULT_REQUEST_VALUE *)
let service_tier_default_request_value = "default"

(* types.rs DEFAULT_MEMORIES_* *)
let default_max_rollouts_per_startup = 2L
let default_max_rollout_age_days = 10L
let default_min_rollout_idle_hours = 6L
let default_min_rate_limit_remaining_percent = 25L
let default_max_raw_memories_for_consolidation = 256L
let default_max_unused_days = 30L

type memory_version = V1 | V2

(* MemoryVersion derives Default upstream (V1). *)
let default_memory_version = V1

let memory_version_to_string = function V1 -> "v1" | V2 -> "v2"

let memory_version_of_string = function
  | "v1" -> Some V1
  | "v2" -> Some V2
  | _ -> None

let memory_version_debug = function V1 -> "V1" | V2 -> "V2"

(* MemoryVersion::directory_name *)
let memory_version_directory_name = function
  | V1 -> "memories"
  | V2 -> "memories_v2"

type memories_toml = {
  mt_version : memory_version option;
  mt_dual_write : bool option;
  mt_disable_on_external_context : bool option;
  mt_generate_memories : bool option;
  mt_use_memories : bool option;
  mt_dedicated_tools : bool option;
  mt_max_raw_memories_for_consolidation : int64 option;
  mt_max_unused_days : int64 option;
  mt_max_rollout_age_days : int64 option;
  mt_max_rollouts_per_startup : int64 option;
  mt_min_rollout_idle_hours : int64 option;
  mt_min_rate_limit_remaining_percent : int64 option;
  mt_extract_model : string option;
  mt_consolidation_model : string option;
  mt_consolidation_service_tier : string option;
}

(* MemoriesToml derives Default upstream: every field None. *)
let default_memories_toml =
  {
    mt_version = None;
    mt_dual_write = None;
    mt_disable_on_external_context = None;
    mt_generate_memories = None;
    mt_use_memories = None;
    mt_dedicated_tools = None;
    mt_max_raw_memories_for_consolidation = None;
    mt_max_unused_days = None;
    mt_max_rollout_age_days = None;
    mt_max_rollouts_per_startup = None;
    mt_min_rollout_idle_hours = None;
    mt_min_rate_limit_remaining_percent = None;
    mt_extract_model = None;
    mt_consolidation_model = None;
    mt_consolidation_service_tier = None;
  }

type memories_config = {
  mc_version : memory_version;
  mc_dual_write : bool;
  mc_disable_on_external_context : bool;
  mc_generate_memories : bool;
  mc_use_memories : bool;
  mc_dedicated_tools : bool;
  mc_max_raw_memories_for_consolidation : int64;
  mc_max_unused_days : int64;
  mc_max_rollout_age_days : int64;
  mc_max_rollouts_per_startup : int64;
  mc_min_rollout_idle_hours : int64;
  mc_min_rate_limit_remaining_percent : int64;
  mc_extract_model : string option;
  mc_consolidation_model : string option;
  mc_consolidation_service_tier : string;
}

(* MemoriesConfig::default upstream. *)
let default_memories_config =
  {
    mc_version = V1;
    mc_dual_write = false;
    mc_disable_on_external_context = false;
    mc_generate_memories = true;
    mc_use_memories = true;
    mc_dedicated_tools = false;
    mc_max_raw_memories_for_consolidation =
      default_max_raw_memories_for_consolidation;
    mc_max_unused_days = default_max_unused_days;
    mc_max_rollout_age_days = default_max_rollout_age_days;
    mc_max_rollouts_per_startup = default_max_rollouts_per_startup;
    mc_min_rollout_idle_hours = default_min_rollout_idle_hours;
    mc_min_rate_limit_remaining_percent =
      default_min_rate_limit_remaining_percent;
    mc_extract_model = None;
    mc_consolidation_model = None;
    mc_consolidation_service_tier = service_tier_default_request_value;
  }

(* ---------- decode ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_memory_version =
  Apps.decode_derive_enum "MemoryVersion" [ "v1"; "v2" ]
    memory_version_of_string

let decode_usize value =
  match value with
  | T.Integer i when i >= 0L -> Ok i
  | T.Integer i ->
      Error
        (Printf.sprintf "invalid value: integer `%Ld`, expected usize" i)
  | _ -> Apps.invalid_type value "usize"

let decode_i64 value =
  match value with
  | T.Integer i -> Ok i
  | _ -> Apps.invalid_type value "i64"

(* Struct walk with the one serde alias: the alias spelling
   resolves to its canonical handler, and duplicate detection
   (and its error) names the canonical field.  Unknown keys are
   ignored without decoding their values. *)
let decode value =
  match value with
  | T.Table entries ->
      let handlers =
        [
          ( "version",
            Apps.opt_field decode_memory_version (fun acc v ->
                { acc with mt_version = v }) );
          ( "dual_write",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with mt_dual_write = b }) );
          ( "disable_on_external_context",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with mt_disable_on_external_context = b }) );
          ( "generate_memories",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with mt_generate_memories = b }) );
          ( "use_memories",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with mt_use_memories = b }) );
          ( "dedicated_tools",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with mt_dedicated_tools = b }) );
          ( "max_raw_memories_for_consolidation",
            Apps.opt_field decode_usize (fun acc n ->
                { acc with mt_max_raw_memories_for_consolidation = n })
          );
          ( "max_unused_days",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with mt_max_unused_days = n }) );
          ( "max_rollout_age_days",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with mt_max_rollout_age_days = n }) );
          ( "max_rollouts_per_startup",
            Apps.opt_field decode_usize (fun acc n ->
                { acc with mt_max_rollouts_per_startup = n }) );
          ( "min_rollout_idle_hours",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with mt_min_rollout_idle_hours = n }) );
          ( "min_rate_limit_remaining_percent",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with mt_min_rate_limit_remaining_percent = n }) );
          ( "extract_model",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mt_extract_model = s }) );
          ( "consolidation_model",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mt_consolidation_model = s }) );
          ( "consolidation_service_tier",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mt_consolidation_service_tier = s }) );
        ]
      in
      let canonical key =
        if key = "no_memories_if_mcp_or_web_search" then
          "disable_on_external_context"
        else key
      in
      let rec go seen acc = function
        | [] -> Ok acc
        | (k, v) :: rest -> (
            let name = canonical k in
            match List.assoc_opt name handlers with
            | None -> go seen acc rest
            | Some handler ->
                if List.mem name seen then Apps.duplicate_field name
                else (
                  match handler acc v with
                  | Ok acc -> go (name :: seen) acc rest
                  | Error _ as e -> e))
      in
      go [] default_memories_toml entries
  | _ -> Apps.invalid_type value "struct MemoriesToml"

(* ---------- effective conversion (From<MemoriesToml>) ---------- *)

let clamp lo hi value = max lo (min hi value)

let value_or default = function Some value -> value | None -> default

(* ServiceTier::from_request_value then request_value:
   "fast" / "priority" normalize to "priority", "flex" to
   "flex", anything else passes through unchanged. *)
let normalize_consolidation_service_tier tier =
  match tier with
  | "fast" | "priority" -> "priority"
  | "flex" -> "flex"
  | other -> other

let effective_of_toml toml =
  let defaults = default_memories_config in
  {
    mc_version = value_or defaults.mc_version toml.mt_version;
    mc_dual_write = value_or defaults.mc_dual_write toml.mt_dual_write;
    mc_disable_on_external_context =
      value_or defaults.mc_disable_on_external_context
        toml.mt_disable_on_external_context;
    mc_generate_memories =
      value_or defaults.mc_generate_memories toml.mt_generate_memories;
    mc_use_memories =
      value_or defaults.mc_use_memories toml.mt_use_memories;
    mc_dedicated_tools =
      value_or defaults.mc_dedicated_tools toml.mt_dedicated_tools;
    mc_max_raw_memories_for_consolidation =
      clamp 1L 4096L
        (value_or defaults.mc_max_raw_memories_for_consolidation
           toml.mt_max_raw_memories_for_consolidation);
    mc_max_unused_days =
      clamp 0L 365L
        (value_or defaults.mc_max_unused_days toml.mt_max_unused_days);
    mc_max_rollout_age_days =
      clamp 0L 90L
        (value_or defaults.mc_max_rollout_age_days
           toml.mt_max_rollout_age_days);
    mc_max_rollouts_per_startup =
      clamp 1L 128L
        (value_or defaults.mc_max_rollouts_per_startup
           toml.mt_max_rollouts_per_startup);
    mc_min_rollout_idle_hours =
      clamp 1L 48L
        (value_or defaults.mc_min_rollout_idle_hours
           toml.mt_min_rollout_idle_hours);
    mc_min_rate_limit_remaining_percent =
      clamp 0L 100L
        (value_or defaults.mc_min_rate_limit_remaining_percent
           toml.mt_min_rate_limit_remaining_percent);
    mc_extract_model = toml.mt_extract_model;
    mc_consolidation_model = toml.mt_consolidation_model;
    mc_consolidation_service_tier =
      (match toml.mt_consolidation_service_tier with
      | Some tier -> normalize_consolidation_service_tier tier
      | None -> defaults.mc_consolidation_service_tier);
  }

(* ---------- encode (derived Serialize) ---------- *)

let encode toml =
  T.Table
    (Apps.opt_entry "version"
       (fun v -> T.String (memory_version_to_string v))
       toml.mt_version
    @ Apps.opt_entry "dual_write" (fun b -> T.Boolean b) toml.mt_dual_write
    @ Apps.opt_entry "disable_on_external_context"
        (fun b -> T.Boolean b)
        toml.mt_disable_on_external_context
    @ Apps.opt_entry "generate_memories" (fun b -> T.Boolean b)
        toml.mt_generate_memories
    @ Apps.opt_entry "use_memories" (fun b -> T.Boolean b)
        toml.mt_use_memories
    @ Apps.opt_entry "dedicated_tools" (fun b -> T.Boolean b)
        toml.mt_dedicated_tools
    @ Apps.opt_entry "max_raw_memories_for_consolidation"
        (fun n -> T.Integer n)
        toml.mt_max_raw_memories_for_consolidation
    @ Apps.opt_entry "max_unused_days" (fun n -> T.Integer n)
        toml.mt_max_unused_days
    @ Apps.opt_entry "max_rollout_age_days" (fun n -> T.Integer n)
        toml.mt_max_rollout_age_days
    @ Apps.opt_entry "max_rollouts_per_startup" (fun n -> T.Integer n)
        toml.mt_max_rollouts_per_startup
    @ Apps.opt_entry "min_rollout_idle_hours" (fun n -> T.Integer n)
        toml.mt_min_rollout_idle_hours
    @ Apps.opt_entry "min_rate_limit_remaining_percent"
        (fun n -> T.Integer n)
        toml.mt_min_rate_limit_remaining_percent
    @ Apps.opt_entry "extract_model" (fun s -> T.String s)
        toml.mt_extract_model
    @ Apps.opt_entry "consolidation_model" (fun s -> T.String s)
        toml.mt_consolidation_model
    @ Apps.opt_entry "consolidation_service_tier"
        (fun s -> T.String s)
        toml.mt_consolidation_service_tier)

(* MemoriesConfig derives Serialize only upstream. *)
let encode_config config =
  T.Table
    ([ ("version", T.String (memory_version_to_string config.mc_version));
       ("dual_write", T.Boolean config.mc_dual_write);
       ( "disable_on_external_context",
         T.Boolean config.mc_disable_on_external_context );
       ("generate_memories", T.Boolean config.mc_generate_memories);
       ("use_memories", T.Boolean config.mc_use_memories);
       ("dedicated_tools", T.Boolean config.mc_dedicated_tools);
       ( "max_raw_memories_for_consolidation",
         T.Integer config.mc_max_raw_memories_for_consolidation );
       ("max_unused_days", T.Integer config.mc_max_unused_days);
       ("max_rollout_age_days", T.Integer config.mc_max_rollout_age_days);
       ( "max_rollouts_per_startup",
         T.Integer config.mc_max_rollouts_per_startup );
       ("min_rollout_idle_hours", T.Integer config.mc_min_rollout_idle_hours);
       ( "min_rate_limit_remaining_percent",
         T.Integer config.mc_min_rate_limit_remaining_percent ) ]
    @ Apps.opt_entry "extract_model" (fun s -> T.String s)
        config.mc_extract_model
    @ Apps.opt_entry "consolidation_model" (fun s -> T.String s)
        config.mc_consolidation_model
    @ [ ( "consolidation_service_tier",
          T.String config.mc_consolidation_service_tier ) ])

(* ---------- Debug (derived) ---------- *)

let debug toml =
  Printf.sprintf
    "MemoriesToml { version: %s, dual_write: %s, \
     disable_on_external_context: %s, generate_memories: %s, \
     use_memories: %s, dedicated_tools: %s, \
     max_raw_memories_for_consolidation: %s, max_unused_days: %s, \
     max_rollout_age_days: %s, max_rollouts_per_startup: %s, \
     min_rollout_idle_hours: %s, \
     min_rate_limit_remaining_percent: %s, extract_model: %s, \
     consolidation_model: %s, consolidation_service_tier: %s }"
    (Apps.debug_opt memory_version_debug toml.mt_version)
    (Apps.debug_opt string_of_bool toml.mt_dual_write)
    (Apps.debug_opt string_of_bool toml.mt_disable_on_external_context)
    (Apps.debug_opt string_of_bool toml.mt_generate_memories)
    (Apps.debug_opt string_of_bool toml.mt_use_memories)
    (Apps.debug_opt string_of_bool toml.mt_dedicated_tools)
    (Apps.debug_opt Int64.to_string
       toml.mt_max_raw_memories_for_consolidation)
    (Apps.debug_opt Int64.to_string toml.mt_max_unused_days)
    (Apps.debug_opt Int64.to_string toml.mt_max_rollout_age_days)
    (Apps.debug_opt Int64.to_string toml.mt_max_rollouts_per_startup)
    (Apps.debug_opt Int64.to_string toml.mt_min_rollout_idle_hours)
    (Apps.debug_opt Int64.to_string
       toml.mt_min_rate_limit_remaining_percent)
    (Apps.debug_opt T.rust_debug_string toml.mt_extract_model)
    (Apps.debug_opt T.rust_debug_string toml.mt_consolidation_model)
    (Apps.debug_opt T.rust_debug_string
       toml.mt_consolidation_service_tier)

let debug_config config =
  Printf.sprintf
    "MemoriesConfig { version: %s, dual_write: %b, \
     disable_on_external_context: %b, generate_memories: %b, \
     use_memories: %b, dedicated_tools: %b, \
     max_raw_memories_for_consolidation: %Ld, max_unused_days: %Ld, \
     max_rollout_age_days: %Ld, max_rollouts_per_startup: %Ld, \
     min_rollout_idle_hours: %Ld, \
     min_rate_limit_remaining_percent: %Ld, extract_model: %s, \
     consolidation_model: %s, consolidation_service_tier: %s }"
    (memory_version_debug config.mc_version)
    config.mc_dual_write config.mc_disable_on_external_context
    config.mc_generate_memories config.mc_use_memories
    config.mc_dedicated_tools
    config.mc_max_raw_memories_for_consolidation config.mc_max_unused_days
    config.mc_max_rollout_age_days config.mc_max_rollouts_per_startup
    config.mc_min_rollout_idle_hours
    config.mc_min_rate_limit_remaining_percent
    (Apps.debug_opt T.rust_debug_string config.mc_extract_model)
    (Apps.debug_opt T.rust_debug_string config.mc_consolidation_model)
    (T.rust_debug_string config.mc_consolidation_service_tier)
