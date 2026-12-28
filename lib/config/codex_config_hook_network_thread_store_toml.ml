(* Typed hook-failure / network-permission / thread-store enum
   TOML surface (protocol/src/hooks.rs HookFailurePolicy,
   config/src/permissions_toml.rs NetworkDomainPermissionToml /
   NetworkUnixSocketPermissionToml, network-proxy/src/config.rs
   NetworkMode, config/src/config_toml.rs ThreadStoreToml,
   round 77).

   These were the last field-check sites still using the custom
   string-only "unit variant" wording (FEnum / FEnumMap in
   codex_config_toml_types: hooks onFailure, permissions network
   mode / domains / unix_sockets, and the thread-store tag), so
   a non-string value reported the wrong error and a TOML
   datetime spelling was not an unknown variant.  The typed
   decoders also mis-worded or dropped arms: the hook handler
   decoder omitted the expected-variant list for onFailure (and
   for the handler tag) and silently kept the first of a
   duplicated onFailure / type (duplicate first-wins), the
   permission-profile derive-enum decoder and the application
   domain decoder rejected a datetime as an invalid type, and
   the thread-store check kept the first duplicated type / id
   and rejected a datetime id.  Those sites now report the
   derive wording (FDeriveEnum / FDeriveEnumMap in the tables);
   this module carries the typed serde surface that had no
   exact bodies: decode, encode, Debug, Default, Display,
   Ord and allows_method, reusing the existing
   Codex_config_hook_handler_config and
   Codex_config_permission_profile_toml types (no duplicate
   variants).  ThreadStoreToml had no typed body at all.

   Serde shape:
   - HookFailurePolicy is rename_all = "camelCase" (continue /
     block, single-word variants), Default Continue, consumed
     as Option<HookFailurePolicy> onFailure (skip_serializing_if
     none) by the command and mcp_tool handler variants.
   - NetworkDomainPermissionToml / NetworkUnixSocketPermissionToml
     are rename_all = "lowercase" (allow / deny) in both
     permissions_toml.rs and config_requirements.rs (the latter
     without JsonSchema); both implement Display as the
     canonical spelling and derive Ord (Allow < Deny, declaration
     order).  Neither derives Default upstream and none is
     invented here.  Their containers are flatten BTreeMaps
     (domains / unix_sockets): every sighting decodes, the map
     keeps the last value, iteration is sorted by key.
   - NetworkMode is rename_all = "lowercase" (limited / full),
     Default Full (not Limited); allows_method is Full = every
     method, Limited = GET / HEAD / OPTIONS only (case-sensitive).
     The permissions_toml NetworkModeSchema is the schemars-only
     mirror and does not rename the derive error.
   - ThreadStoreToml is internally tagged (tag = "type",
     rename_all = "snake_case"): Local {} ignores extra keys,
     InMemory { id: String } requires id and ignores extra
     keys; the tag is validated before the buffered content
     (an unknown / missing / duplicated tag beats a content
     error), a duplicated id is a duplicate-field error after
     the first id decodes, and a datetime id deserializes as
     its string spelling.  Serialize is the table with the tag
     first (type, then id); Debug is Local / InMemory { id: .. }.
     It derives no Default and implements no Display upstream;
     none is invented here.
   - The four unit enums: a string (or a TOML datetime, which
     deserializes as its string spelling) naming a variant
     decodes; any other string is the unknown-variant wording
     listing the canonical spellings in declaration order; any
     non-string shape is "invalid type: ..., expected enum
     <Name>".  Serialize is the bare canonical variant string;
     Debug is the derived variant name.  None of
     HookFailurePolicy / NetworkMode implements Display
     upstream and none is invented here (their to_string is
     the serde spelling only).

   Reuse note: ococ has no hook-failure-policy, network
   permission-profile or thread-store config-enum TOML surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Hooks = Codex_config_hook_handler_config
module Ppt = Codex_config_permission_profile_toml
module T = Codex_toml

(* ---------- HookFailurePolicy ---------- *)
type hook_failure_policy = Hooks.hook_failure_policy = Continue | Block

let default_hook_failure_policy = Continue

let hook_failure_policy_to_string = Hooks.failure_policy_to_string

let hook_failure_policy_of_string = Hooks.failure_policy_of_string

let hook_failure_policy_debug = Hooks.failure_policy_debug

let decode_hook_failure_policy =
  Apps.decode_derive_enum "HookFailurePolicy" [ "continue"; "block" ]
    hook_failure_policy_of_string

let encode_hook_failure_policy v =
  T.String (hook_failure_policy_to_string v)

(* ---------- NetworkDomainPermissionToml ---------- *)
type network_domain_permission = Ppt.domain_permission =
  | Domain_allow
  | Domain_deny

let network_domain_permission_to_string = Ppt.domain_permission_to_string

(* NetworkDomainPermissionToml Display (manual impl) *)
let network_domain_permission_display = network_domain_permission_to_string

let network_domain_permission_of_string = Ppt.domain_permission_of_string

let network_domain_permission_debug = Ppt.domain_permission_debug

(* derived Ord: declaration order, Allow < Deny *)
let network_domain_permission_compare a b =
  compare
    (match a with Domain_allow -> 0 | Domain_deny -> 1)
    (match b with Domain_allow -> 0 | Domain_deny -> 1)

let decode_network_domain_permission =
  Apps.decode_derive_enum "NetworkDomainPermissionToml" [ "allow"; "deny" ]
    network_domain_permission_of_string

let encode_network_domain_permission v =
  T.String (network_domain_permission_to_string v)

(* ---------- NetworkUnixSocketPermissionToml ---------- *)
type network_unix_socket_permission = Ppt.socket_permission =
  | Socket_allow
  | Socket_deny

let network_unix_socket_permission_to_string =
  Ppt.socket_permission_to_string

(* NetworkUnixSocketPermissionToml Display (manual impl) *)
let network_unix_socket_permission_display =
  network_unix_socket_permission_to_string

let network_unix_socket_permission_of_string =
  Ppt.socket_permission_of_string

let network_unix_socket_permission_debug = Ppt.socket_permission_debug

(* derived Ord: declaration order, Allow < Deny *)
let network_unix_socket_permission_compare a b =
  compare
    (match a with Socket_allow -> 0 | Socket_deny -> 1)
    (match b with Socket_allow -> 0 | Socket_deny -> 1)

let decode_network_unix_socket_permission =
  Apps.decode_derive_enum "NetworkUnixSocketPermissionToml"
    [ "allow"; "deny" ] network_unix_socket_permission_of_string

let encode_network_unix_socket_permission v =
  T.String (network_unix_socket_permission_to_string v)

(* ---------- NetworkMode ---------- *)
type network_mode = Ppt.network_mode = Limited | Full

let default_network_mode = Full

let network_mode_to_string = Ppt.network_mode_to_string

let network_mode_of_string = Ppt.network_mode_of_string

let network_mode_debug = Ppt.network_mode_debug

(* NetworkMode::allows_method (network-proxy/src/config.rs) *)
let network_mode_allows_method mode method_ =
  match mode with
  | Full -> true
  | Limited -> List.mem method_ [ "GET"; "HEAD"; "OPTIONS" ]

let decode_network_mode =
  Apps.decode_derive_enum "NetworkMode" [ "limited"; "full" ]
    network_mode_of_string

let encode_network_mode v = T.String (network_mode_to_string v)

(* ---------- ThreadStoreToml ---------- *)
type thread_store = Local | In_memory of { id : string }

let thread_store_tag = function Local -> "local" | In_memory _ -> "in_memory"

let thread_store_debug = function
  | Local -> "Local"
  | In_memory { id } ->
      Printf.sprintf "InMemory { id: %s }" (T.rust_debug_string id)

let encode_thread_store = function
  | Local -> T.Table [ ("type", T.String "local") ]
  | In_memory { id } ->
      T.Table [ ("type", T.String "in_memory"); ("id", T.String id) ]

(* Internally tagged decode: the tag sightings are counted and
   validated before the buffered content, so a missing,
   duplicated or unknown tag beats a content error; within
   InMemory the id sightings decode in document order (an
   ill-typed first id errors before a duplicated second id is
   reported).  Unknown keys are ignored in both variants. *)
let decode_thread_store = function
  | T.Table entries -> (
      let tags =
        List.filter_map
          (fun (k, v) -> if k = "type" then Some v else None)
          entries
      in
      match tags with
      | [] -> Error "missing field `type`"
      | _ :: _ :: _ -> Error "duplicate field `type`"
      | [ T.String "local" ] -> Ok Local
      | [ T.String "in_memory" ] ->
          let rec go seen_id = function
            | [] -> (
                match seen_id with
                | Some id -> Ok (In_memory { id })
                | None -> Error "missing field `id`")
            | ("id", value) :: rest -> (
                match seen_id with
                | Some _ -> Error "duplicate field `id`"
                | None -> (
                    match value with
                    | T.String id | T.Datetime (id, _) -> go (Some id) rest
                    | v -> Apps.invalid_type v "a string"))
            | _ :: rest -> go seen_id rest
          in
          go None entries
      | [ (T.String variant | T.Datetime (variant, _)) ] ->
          Apps.unknown_variant variant [ "local"; "in_memory" ]
      | [ v ] -> Apps.invalid_type v "a string")
  | v -> Apps.invalid_type v "internally tagged enum ThreadStoreToml"
