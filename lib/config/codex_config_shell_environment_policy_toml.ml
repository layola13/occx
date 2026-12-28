(* Typed shell-environment-policy TOML
   (config/src/shell_environment_policy.rs, round 65).

   The decode/validate/From bodies live in
   Codex_config_path_and_shell_env (round 55) and the ConfigToml
   nested decode in Codex_config_toml_types; this module carries
   the remaining typed surface that had no bodies: the derived
   Serialize and Debug spellings, Default, and the enum
   spellings, plus re-exports so the whole surface pins through
   one module.

   Serde shape:
   - ShellEnvironmentPolicyTomlRaw (inherit /
     ignore_default_excludes / exclude / set / include_only /
     filters / experimental_use_profile, all Option, no
     deny_unknown_fields -- the schemars attribute on the
     public struct does not affect serde) decodes in document
     order; the custom Deserialize then rejects filters mixed
     with either legacy array (Some even when empty) and
     filter patterns repeating ignoring Unicode case
     (BTreeMap key order reports the later key).
   - inherit (ShellEnvironmentPolicyInherit, kebab-case
     core/all/none) and filter values
     (ShellEnvironmentPolicyFilter, lowercase include/exclude)
     are derive enums in protocol config_types.rs: a
     non-string is "invalid type: ..., expected enum <Name>".
   - filters is a BTreeMap and set a HashMap: every sighting
     of a duplicated key decodes, the last sighting wins.
     filters keeps sorted order; set iteration is unspecified
     upstream, canonicalized sorted here.
   - Serialize is derived with no skip attributes; None
     fields are omitted by the TOML serializer (the round-64
     convention), present fields encode in declaration order,
     empty arrays/maps materialize, and Serialize does not
     re-run the mix/duplicate validation.
   - validate_shell_environment_policy_filter_config extracts
     only exclude/include_only/filters (fixed order) from a
     raw overlay table; a non-table policy passes.
   - From<ShellEnvironmentPolicyToml> defaults inherit to
     All, ignore_default_excludes to true, use_profile to
     false; filters fold in BTreeMap order.

   Reuse note: ococ has no shell-environment policy surface
   (registration only, no linking). *)

module T = Codex_toml
module LT = Codex_config_path_and_shell_env

type inherit_ = LT.shell_environment_policy_inherit =
  | Inherit_core
  | Inherit_all
  | Inherit_none

type filter = LT.shell_environment_policy_filter =
  | Filter_include
  | Filter_exclude

type toml = LT.shell_environment_policy_toml = {
  inherit_ : inherit_ option;
  ignore_default_excludes : bool option;
  exclude : string list option;
  set : (string * string) list option;
  include_only : string list option;
  filters : (string * filter) list option;
  experimental_use_profile : bool option;
}

type policy = LT.shell_environment_policy

let default_toml : toml =
  {
    inherit_ = None;
    ignore_default_excludes = None;
    exclude = None;
    set = None;
    include_only = None;
    filters = None;
    experimental_use_profile = None;
  }

let decode = LT.shell_environment_policy_toml_of_value
let validate = LT.validate_shell_environment_policy_toml
let validate_filter_config =
  LT.validate_shell_environment_policy_filter_config

let to_policy = LT.shell_environment_policy_of_toml
let default_policy = LT.default_shell_environment_policy

let inherit_to_string = function
  | Inherit_core -> "core"
  | Inherit_all -> "all"
  | Inherit_none -> "none"

let inherit_of_string = function
  | "core" -> Some Inherit_core
  | "all" -> Some Inherit_all
  | "none" -> Some Inherit_none
  | _ -> None

let filter_to_string = function
  | Filter_include -> "include"
  | Filter_exclude -> "exclude"

let filter_of_string = function
  | "include" -> Some Filter_include
  | "exclude" -> Some Filter_exclude
  | _ -> None

(* Derived Serialize: declaration order, None omitted, filters
   in BTreeMap order, set in canonical sorted order. *)
let encode (toml : toml) =
  let opt name encode_value = function
    | None -> []
    | Some value -> [ (name, encode_value value) ]
  in
  let string_list xs = T.Array (List.map (fun s -> T.String s) xs) in
  let sorted entries =
    List.sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  T.Table
    (opt "inherit"
       (fun inherit_ -> T.String (inherit_to_string inherit_))
       toml.inherit_
    @ opt "ignore_default_excludes"
        (fun b -> T.Boolean b)
        toml.ignore_default_excludes
    @ opt "exclude" string_list toml.exclude
    @ opt "set"
        (fun entries ->
          T.Table
            (List.map (fun (k, v) -> (k, T.String v)) (sorted entries)))
        toml.set
    @ opt "include_only" string_list toml.include_only
    @ opt "filters"
        (fun entries ->
          T.Table
            (List.map
               (fun (pattern, filter) ->
                 (pattern, T.String (filter_to_string filter)))
               (sorted entries)))
        toml.filters
    @ opt "experimental_use_profile"
        (fun b -> T.Boolean b)
        toml.experimental_use_profile)

(* Derived Debug spellings. *)
let inherit_debug = function
  | Inherit_core -> "Core"
  | Inherit_all -> "All"
  | Inherit_none -> "None"

let filter_debug = function
  | Filter_include -> "Include"
  | Filter_exclude -> "Exclude"

let debug_string = T.rust_debug_string

let debug_opt debug = function
  | None -> "None"
  | Some value -> "Some(" ^ debug value ^ ")"

let debug_list debug xs =
  "[" ^ String.concat ", " (List.map debug xs) ^ "]"

let debug_map debug_value entries =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (key, value) -> debug_string key ^ ": " ^ debug_value value)
         entries)
  ^ "}"

let sorted_entries entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

let debug_toml (toml : toml) =
  Printf.sprintf
    "ShellEnvironmentPolicyToml { inherit: %s, \
     ignore_default_excludes: %s, exclude: %s, set: %s, \
     include_only: %s, filters: %s, experimental_use_profile: %s }"
    (debug_opt inherit_debug toml.inherit_)
    (debug_opt string_of_bool toml.ignore_default_excludes)
    (debug_opt (debug_list debug_string) toml.exclude)
    (debug_opt
       (fun entries -> debug_map debug_string (sorted_entries entries))
       toml.set)
    (debug_opt (debug_list debug_string) toml.include_only)
    (debug_opt
       (fun entries -> debug_map filter_debug (sorted_entries entries))
       toml.filters)
    (debug_opt string_of_bool toml.experimental_use_profile)
