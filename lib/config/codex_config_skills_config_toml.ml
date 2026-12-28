(* Typed skills-config TOML (config/src/skills_config.rs,
   round 66).

   The selector/rules bodies and the layer-stack consumers live
   in Codex_config_extensions / Codex_config_loader_state_surface
   (round 55); this module carries the typed serde surface that
   had no exact bodies: SkillsConfig / SkillConfig /
   BundledSkillsConfig / ScopedSkillsConfig decode, encode and
   Debug, plus the SkillCatalogLayout enum
   (protocol openai_models.rs).

   Serde shape:
   - SkillsConfig / SkillConfig / BundledSkillsConfig carry
     only #[schemars(deny_unknown_fields)]: unknown keys are
     ignored by serde even repeated or ill-typed, and their
     values never decode.  ScopedSkillsConfig is the one type
     with serde #[serde(deny_unknown_fields)]: an unknown key
     errors in document order, interleaved with present-field
     errors.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes, and an
     ill-typed first sighting errors first.  SkillConfig.enabled
     is required: missing-field is reported at the end of the
     entry, after every present-field error, and before the
     next config element decodes.  BundledSkillsConfig.enabled
     defaults to true; every other SkillsConfig field defaults
     to None / [].
   - catalog_layout is the derive enum SkillCatalogLayout
     (snake_case legacy/descriptions/descriptions_and_names):
     an unknown string is the unknown-variant wording, a
     non-string is "invalid type: ..., expected enum
     SkillCatalogLayout" (not the unit-variant wording custom
     string-only enums use).  A TOML datetime deserializes as
     its string spelling, here and in the String fields.
   - max_context_tokens is NonZeroUsize: zero/negative is
     "invalid value: integer `N`, expected a nonzero usize",
     any other type is the invalid-type form of the same
     expectation.
   - SkillConfig.path is AbsolutePathBuf: the string spelling
     is absolutize-normalized (dot segments resolved, repeated
     separators collapse).  Without a deserialization base
     (the TryFrom<toml::Value> path bundled/rules use) a
     relative spelling -- including "~" and "~/..." -- fails
     with "AbsolutePathBuf deserialized without a base path"
     before any home expansion; with a base (the ConfigToml
     guard) relative spellings resolve against it and "~" /
     "~/..." expand against the guard home.  "~user" never
     expands.
   - Serialize skips None fields and empty config/required
     vecs (skip_serializing_if), encodes present fields in
     declaration order, and always materializes
     BundledSkillsConfig.enabled and SkillConfig.enabled.
     Unknown keys drop on encode; encode does not re-validate
     (a relative path spelling encodes verbatim).
   - Debug is derived: AbsolutePathBuf is a tuple struct over
     PathBuf, NonZeroUsize prints its inner number.

   Reuse note: ococ has no skills-config surface (registration
   only, no linking).  Path expansion/normalization reuses
   Codex_config_home_directory (round 43) copy-style. *)

module T = Codex_toml
module Home = Codex_config_home_directory

type catalog_layout = Legacy | Descriptions | Descriptions_and_names

type skill_config = {
  path : string option;
  name : string option;
  enabled : bool;
}

type bundled = { bundled_enabled : bool }

type skills_config = {
  catalog_layout : catalog_layout option;
  bundled : bundled option;
  include_instructions : bool option;
  max_context_tokens : int64 option;
  config : skill_config list;
}

type scoped = { required : string list }

let default_skills_config =
  {
    catalog_layout = None;
    bundled = None;
    include_instructions = None;
    max_context_tokens = None;
    config = [];
  }

let default_bundled = { bundled_enabled = true }
let default_scoped = { required = [] }
let default_catalog_layout = Legacy

let catalog_layout_is_grouped = function Legacy -> false | _ -> true

let catalog_layout_to_string = function
  | Legacy -> "legacy"
  | Descriptions -> "descriptions"
  | Descriptions_and_names -> "descriptions_and_names"

let catalog_layout_of_string = function
  | "legacy" -> Some Legacy
  | "descriptions" -> Some Descriptions
  | "descriptions_and_names" -> Some Descriptions_and_names
  | _ -> None

(* bundled_skills_enabled_from_stack tail: absent bundled
   defaults to enabled. *)
let bundled_enabled_of = function
  | None -> true
  | Some bundled -> bundled.bundled_enabled

(* ---------- decode helpers ---------- *)

let invalid_type value expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected value)
       expected)

let duplicate_field key =
  Error (Printf.sprintf "duplicate field `%s`" key)

(* toml Datetime deserializes into a String field upstream. *)
let string_of_value = function
  | T.String s -> Some s
  | T.Datetime (s, _) -> Some s
  | _ -> None

let decode_string value =
  match string_of_value value with
  | Some s -> Ok s
  | None -> invalid_type value "a string"

let decode_bool value =
  match value with
  | T.Boolean b -> Ok b
  | _ -> invalid_type value "a boolean"

let decode_catalog_layout value =
  match string_of_value value with
  | Some s -> (
      match catalog_layout_of_string s with
      | Some layout -> Ok layout
      | None ->
          Error
            (Printf.sprintf
               "unknown variant `%s`, expected one of `legacy`, \
                `descriptions`, `descriptions_and_names`"
               s))
  | None -> invalid_type value "enum SkillCatalogLayout"

let decode_nonzero_usize value =
  match value with
  | T.Integer i ->
      if i <= 0L then
        Error
          (Printf.sprintf
             "invalid value: integer `%Ld`, expected a nonzero usize" i)
      else Ok i
  | _ -> invalid_type value "a nonzero usize"

(* AbsolutePathBuf deserialize: PathBuf string spelling first
   ("path string" expectation), then the guard gate, then
   expansion + absolutize normalization. *)
let decode_absolute_path ?base ?home value =
  match string_of_value value with
  | None -> invalid_type value "path string"
  | Some raw -> (
      match base with
      | None ->
          if Home.is_absolute_spelling raw then
            Ok (Home.normalize_absolute_path raw)
          else
            Error "AbsolutePathBuf deserialized without a base path"
      | Some base ->
          let expanded =
            Home.expand_home_directory ~guard_home:home raw
          in
          if Home.is_absolute_spelling expanded then
            Ok (Home.normalize_absolute_path expanded)
          else if expanded = "" then
            Ok (Home.normalize_absolute_path base)
          else
            Ok (Home.normalize_absolute_path (base ^ "/" ^ expanded)))

let decode_string_list value =
  match value with
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match decode_string x with
            | Ok s -> go (s :: acc) rest
            | Error _ as e -> e)
      in
      go [] xs
  | _ -> invalid_type value "a sequence"

(* ---------- struct decoders (document order) ---------- *)

let decode_bundled value =
  match value with
  | T.Table entries ->
      let rec go seen enabled = function
        | [] -> Ok { bundled_enabled = Option.value enabled ~default:true }
        | (k, v) :: rest -> (
            match k with
            | "enabled" ->
                if List.mem k seen then duplicate_field k
                else (
                  match decode_bool v with
                  | Ok b -> go (k :: seen) (Some b) rest
                  | Error _ as e -> e)
            | _ -> go seen enabled rest)
      in
      go [] None entries
  | _ -> invalid_type value "struct BundledSkillsConfig"

let decode_skill_config ?base ?home value =
  match value with
  | T.Table entries ->
      let rec go seen path name enabled = function
        | [] -> (
            match enabled with
            | Some enabled -> Ok { path; name; enabled }
            | None -> Error "missing field `enabled`")
        | (k, v) :: rest -> (
            match k with
            | "path" ->
                if List.mem k seen then duplicate_field k
                else (
                  match decode_absolute_path ?base ?home v with
                  | Ok p -> go (k :: seen) (Some p) name enabled rest
                  | Error _ as e -> e)
            | "name" ->
                if List.mem k seen then duplicate_field k
                else (
                  match decode_string v with
                  | Ok s -> go (k :: seen) path (Some s) enabled rest
                  | Error _ as e -> e)
            | "enabled" ->
                if List.mem k seen then duplicate_field k
                else (
                  match decode_bool v with
                  | Ok b -> go (k :: seen) path name (Some b) rest
                  | Error _ as e -> e)
            | _ -> go seen path name enabled rest)
      in
      go [] None None None entries
  | _ -> invalid_type value "struct SkillConfig"

let decode_config_list ?base ?home value =
  match value with
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match decode_skill_config ?base ?home x with
            | Ok entry -> go (entry :: acc) rest
            | Error _ as e -> e)
      in
      go [] xs
  | _ -> invalid_type value "a sequence"

let decode ?base ?home value =
  match value with
  | T.Table entries ->
      let rec go seen acc = function
        | [] -> Ok acc
        | (k, v) :: rest -> (
            let fresh decode_value apply =
              if List.mem k seen then duplicate_field k
              else
                match decode_value v with
                | Ok decoded -> go (k :: seen) (apply acc decoded) rest
                | Error _ as e -> e
            in
            match k with
            | "catalog_layout" ->
                fresh decode_catalog_layout (fun acc layout ->
                    { acc with catalog_layout = Some layout })
            | "bundled" ->
                fresh decode_bundled (fun acc bundled ->
                    { acc with bundled = Some bundled })
            | "include_instructions" ->
                fresh decode_bool (fun acc b ->
                    { acc with include_instructions = Some b })
            | "max_context_tokens" ->
                fresh decode_nonzero_usize (fun acc n ->
                    { acc with max_context_tokens = Some n })
            | "config" ->
                fresh
                  (decode_config_list ?base ?home)
                  (fun acc config -> { acc with config })
            | _ -> go seen acc rest)
      in
      go [] default_skills_config entries
  | _ -> invalid_type value "struct SkillsConfig"

let decode_scoped value =
  match value with
  | T.Table entries ->
      let rec go seen required = function
        | [] -> Ok { required = Option.value required ~default:[] }
        | (k, v) :: rest -> (
            match k with
            | "required" ->
                if List.mem k seen then duplicate_field k
                else (
                  match decode_string_list v with
                  | Ok xs -> go (k :: seen) (Some xs) rest
                  | Error _ as e -> e)
            | _ ->
                Error
                  (Printf.sprintf
                     "unknown field `%s`, expected `required`" k))
      in
      go [] None entries
  | _ -> invalid_type value "struct ScopedSkillsConfig"

(* ---------- encode (derived Serialize) ---------- *)

let encode_skill_config entry =
  let opt name = function
    | None -> []
    | Some s -> [ (name, T.String s) ]
  in
  T.Table
    (opt "path" entry.path @ opt "name" entry.name
    @ [ ("enabled", T.Boolean entry.enabled) ])

let encode_bundled bundled =
  T.Table [ ("enabled", T.Boolean bundled.bundled_enabled) ]

let encode config =
  let opt name encode_value = function
    | None -> []
    | Some value -> [ (name, encode_value value) ]
  in
  T.Table
    (opt "catalog_layout"
       (fun layout -> T.String (catalog_layout_to_string layout))
       config.catalog_layout
    @ opt "bundled" encode_bundled config.bundled
    @ opt "include_instructions"
        (fun b -> T.Boolean b)
        config.include_instructions
    @ opt "max_context_tokens"
        (fun n -> T.Integer n)
        config.max_context_tokens
    @
    if config.config = [] then []
    else
      [
        ( "config",
          T.Array (List.map encode_skill_config config.config) );
      ])

let encode_scoped scoped =
  if scoped.required = [] then T.Table []
  else
    T.Table
      [
        ( "required",
          T.Array (List.map (fun s -> T.String s) scoped.required) );
      ]

(* ---------- Debug (derived) ---------- *)

let catalog_layout_debug = function
  | Legacy -> "Legacy"
  | Descriptions -> "Descriptions"
  | Descriptions_and_names -> "DescriptionsAndNames"

let debug_opt debug = function
  | None -> "None"
  | Some value -> "Some(" ^ debug value ^ ")"

let debug_skill_config entry =
  Printf.sprintf "SkillConfig { path: %s, name: %s, enabled: %b }"
    (debug_opt
       (fun path ->
         "AbsolutePathBuf(" ^ T.rust_debug_string path ^ ")")
       entry.path)
    (debug_opt T.rust_debug_string entry.name)
    entry.enabled

let debug_bundled bundled =
  Printf.sprintf "BundledSkillsConfig { enabled: %b }"
    bundled.bundled_enabled

let debug config =
  Printf.sprintf
    "SkillsConfig { catalog_layout: %s, bundled: %s, \
     include_instructions: %s, max_context_tokens: %s, config: [%s] }"
    (debug_opt catalog_layout_debug config.catalog_layout)
    (debug_opt debug_bundled config.bundled)
    (debug_opt string_of_bool config.include_instructions)
    (debug_opt (Printf.sprintf "%Ld") config.max_context_tokens)
    (String.concat ", " (List.map debug_skill_config config.config))

let debug_scoped scoped =
  Printf.sprintf "ScopedSkillsConfig { required: [%s] }"
    (String.concat ", " (List.map T.rust_debug_string scoped.required))
