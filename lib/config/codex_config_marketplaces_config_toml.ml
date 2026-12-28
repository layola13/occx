(* Typed marketplaces-config TOML (config/src/types.rs
   MarketplaceConfig / MarketplaceSourceType, round 69).

   The config.toml shape check lived in the generic field-check
   table in Codex_config_toml_types (FMapOf "MarketplaceConfig"),
   but that table named the Rust field ref_name instead of its
   serde rename "ref", so a marketplace's git ref was never
   shape-checked -- an ill-typed `ref` loaded silently and a
   duplicate `ref` was dropped (fail-open), while the unknown
   key ref_name was wrongly checked.  source_type also used the
   custom string-only "unit variant" wording instead of the
   derive-enum wording.  Both are fixed in the table this round;
   this module carries the typed serde surface that had no exact
   bodies: the HashMap<String, MarketplaceConfig> decode,
   encode and Debug.

   Serde shape:
   - MarketplaceConfig carries only
     #[schemars(deny_unknown_fields)]: unknown keys are ignored
     by serde even repeated or ill-typed, and their values never
     decode.  The Rust field name ref_name is not a serde key
     (renamed to "ref"), so it is an ignored unknown key.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes (duplicate
     `ref` included), and an ill-typed first sighting errors
     first.  No field is required: auto_update defaults to
     false, everything else to None.  MarketplaceConfig derives
     Default upstream; default_marketplace_config is that value
     (and the empty-table decode).
   - MarketplaceSourceType is a derive enum with
     rename_all = "snake_case" (git / local): a non-string is
     "invalid type: ..., expected enum MarketplaceSourceType",
     an unknown string is "unknown variant `x`, expected `git`
     or `local`".  String fields and sparse_paths elements
     accept a TOML datetime as its string spelling (so a
     datetime source_type is an unknown variant, not a type
     error).
   - A duplicate map key (marketplace name) decodes every
     sighting and keeps the last.
   - Serialize: auto_update always materializes (no
     skip_serializing_if); the Option fields skip when None
     (the toml serializer drops None table values), encode in
     declaration order, and ref_name encodes under its renamed
     key "ref".  Unknown keys drop on encode; encode does not
     re-validate.
   - Debug is derived (field name ref_name, not the rename);
     the HashMap prints in canonical sorted key order here
     (upstream iteration order is unspecified).

   Reuse note: ococ has no marketplaces-config surface
   (registration only, no linking). *)

module T = Codex_toml
module Apps = Codex_config_apps_config_toml

type source_type = Git | Local

type marketplace_config = {
  mc_auto_update : bool;
  mc_last_updated : string option;
  mc_last_revision : string option;
  mc_source_type : source_type option;
  mc_source : string option;
  mc_ref_name : string option;
  mc_sparse_paths : string list option;
}

(* MarketplaceConfig derives Default upstream. *)
let default_marketplace_config =
  {
    mc_auto_update = false;
    mc_last_updated = None;
    mc_last_revision = None;
    mc_source_type = None;
    mc_source = None;
    mc_ref_name = None;
    mc_sparse_paths = None;
  }

let source_type_to_string = function Git -> "git" | Local -> "local"

let source_type_of_string = function
  | "git" -> Some Git
  | "local" -> Some Local
  | _ -> None

let source_type_debug = function Git -> "Git" | Local -> "Local"

(* ---------- decode ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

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
  | _ -> Apps.invalid_type value "a sequence"

let decode_source_type =
  Apps.decode_derive_enum "MarketplaceSourceType" [ "git"; "local" ]
    source_type_of_string

let decode_marketplace_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_marketplace_config
        [
          ( "auto_update",
            Apps.field Apps.decode_bool (fun acc b ->
                { acc with mc_auto_update = b }) );
          ( "last_updated",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mc_last_updated = s }) );
          ( "last_revision",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mc_last_revision = s }) );
          ( "source_type",
            Apps.opt_field decode_source_type (fun acc t ->
                { acc with mc_source_type = t }) );
          ( "source",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mc_source = s }) );
          (* serde rename = "ref"; ref_name is an unknown key *)
          ( "ref",
            Apps.opt_field decode_string (fun acc s ->
                { acc with mc_ref_name = s }) );
          ( "sparse_paths",
            Apps.opt_field decode_string_list (fun acc xs ->
                { acc with mc_sparse_paths = xs }) );
        ]
  | _ -> Apps.invalid_type value "struct MarketplaceConfig"

(* ConfigToml.marketplaces: HashMap<String, MarketplaceConfig>,
   #[serde(default)] at the top level. *)
let decode value =
  match value with
  | T.Table entries -> Apps.decode_map entries decode_marketplace_config
  | _ -> Apps.invalid_type value "a map"

(* ---------- encode (derived Serialize) ---------- *)

let encode_marketplace_config config =
  T.Table
    (("auto_update", T.Boolean config.mc_auto_update)
    :: Apps.opt_entry "last_updated" (fun s -> T.String s)
         config.mc_last_updated
    @ Apps.opt_entry "last_revision" (fun s -> T.String s)
        config.mc_last_revision
    @ Apps.opt_entry "source_type"
        (fun t -> T.String (source_type_to_string t))
        config.mc_source_type
    @ Apps.opt_entry "source" (fun s -> T.String s) config.mc_source
    @ Apps.opt_entry "ref" (fun s -> T.String s) config.mc_ref_name
    @ Apps.opt_entry "sparse_paths"
        (fun xs -> T.Array (List.map (fun s -> T.String s) xs))
        config.mc_sparse_paths)

let encode marketplaces =
  T.Table
    (List.map
       (fun (name, config) -> (name, encode_marketplace_config config))
       (Apps.sorted marketplaces))

(* ---------- Debug (derived) ---------- *)

let debug_string_list xs =
  "[" ^ String.concat ", " (List.map T.rust_debug_string xs) ^ "]"

let debug_marketplace_config config =
  Printf.sprintf
    "MarketplaceConfig { auto_update: %b, last_updated: %s, \
     last_revision: %s, source_type: %s, source: %s, ref_name: %s, \
     sparse_paths: %s }"
    config.mc_auto_update
    (Apps.debug_opt T.rust_debug_string config.mc_last_updated)
    (Apps.debug_opt T.rust_debug_string config.mc_last_revision)
    (Apps.debug_opt source_type_debug config.mc_source_type)
    (Apps.debug_opt T.rust_debug_string config.mc_source)
    (Apps.debug_opt T.rust_debug_string config.mc_ref_name)
    (Apps.debug_opt debug_string_list config.mc_sparse_paths)

let debug marketplaces = Apps.debug_map debug_marketplace_config marketplaces
