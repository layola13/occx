(* Guardian policy refresh semantics (completeness round 4).

   Upstream correspondence (baseline 52baeae):
   - config/src/guardian_policy.rs: GuardianPolicySnapshot,
     GuardianFallbackLayer::{new,project}, copy_guardian_requirements
     field set.
   - config/src/state.rs: ConfigLayerStack::{apply_guardian_policy,
     guardian_policy_binding, retain_guardian_policy_from,
     retain_guardian_threshold_inputs_from,
     loaded_model_catalog_is_pinned, guardian_fallback_layers,
     has_managed_guardian_fallback, resolve_managed_guardian_fallback,
     guardian_config, refresh_mcp_requirements} and the
     is_user_or_session_layer / is_managed_guardian_layer predicates.
   - config/src/loader/managed_requirements.rs:
     load_guardian_policy_snapshot pure core (enterprise fragments
     lowest-first, legacy auto_review projection + approvals_reviewer
     narrowing, requirements-layer key retention, config-server
     required-vs-applied gate).  Filesystem reads, the cloud bundle
     fetch and legacy layer loading stay with the loader caller, as
     upstream keeps them in layer_io / the bundle loader.

   Requirements travel as raw TOML tables (the occx representation);
   the guardian-projected fields are allowed_approvals_reviewers,
   auto_review, guardian_policy_config and guardian_extra_policy,
   plus model_catalog_json for the loaded-catalog pin. *)

module T = Codex_toml
module LS = Codex_config_layer_source
module Merge = Codex_config_merge
module Req = Codex_config_requirements

let entries_of = function T.Table entries -> entries | _ -> []

let retain_keys keys value =
  match value with
  | T.Table entries ->
      T.Table (List.filter (fun (k, _) -> List.mem k keys) entries)
  | other -> other

let remove_key key value =
  match value with
  | T.Table entries -> T.Table (List.filter (fun (k, _) -> k <> key) entries)
  | other -> other

let set_key key value table =
  match table with
  | T.Table entries ->
      let entries = List.filter (fun (k, _) -> k <> key) entries in
      T.Table
        (match value with None -> entries | Some v -> entries @ [ (key, v) ])
  | other -> other

(* ---------- guardian_policy.rs ---------- *)

type fallback_layer = { source : LS.config_layer_source; value : T.value }

(* GuardianFallbackLayer::new: a table value keeps only [policy]. *)
let fallback_layer_new source value =
  { source; value = retain_keys [ "policy" ] value }

(* GuardianFallbackLayer::project: an omitted auto_review section
   contributes nothing; a table (even empty) keeps only its policy
   entry; a surviving scalar is kept whole and fails validation in
   guardian_config after merging. *)
let fallback_layer_project (layer : LS.config_layer) =
  match T.get "auto_review" layer.config with
  | None -> None
  | Some (T.Table table) ->
      let value =
        match List.assoc_opt "policy" table with
        | Some policy -> T.Table [ ("policy", policy) ]
        | None -> T.Table []
      in
      Some { source = layer.name; value }
  | Some value -> Some { source = layer.name; value }

let is_user_or_session_layer = function
  | LS.User _ | LS.Session_flags -> true
  | _ -> false

let is_managed_guardian_layer = function
  | LS.Enterprise_managed _ | LS.Legacy_managed_config_toml_from_file _
  | LS.Legacy_managed_config_toml_from_mdm ->
      true
  | _ -> false

(* copy_guardian_requirements field set, raw-TOML form: reviewer
   allowlist, auto_review requirements and both guardian policy
   texts travel together; every other field is untouched. *)
let guardian_requirement_keys =
  [
    "allowed_approvals_reviewers";
    "auto_review";
    "guardian_policy_config";
    "guardian_extra_policy";
  ]

let copy_guardian_requirements ~target ~source =
  List.fold_left
    (fun acc key -> set_key key (T.get key source) acc)
    target guardian_requirement_keys

type snapshot = {
  revision : int64;
  binding : string option;
  requirements : T.value; (* narrowed, composed requirements TOML *)
  managed_config : fallback_layer list;
}

(* GuardianPolicySnapshot::from_requirements: parsed requirements
   must validate (try_into) before publication. *)
let snapshot_from_requirements ~revision ~binding ~requirements
    ~managed_config =
  match Req.decode_requirements ~source:Req.Unknown requirements with
  | Error message -> Error message
  | Ok req -> (
      match Req.constrained_requirements_of req with
      | Error error -> Error (Req.constraint_error_to_string error)
      | Ok _ -> Ok { revision; binding; requirements; managed_config })

(* ---------- state.rs stack guardian state ---------- *)

type stack = {
  layers : LS.config_layer list; (* low to high precedence *)
  requirements : T.value;
  guardian_config : fallback_layer list option;
  managed_guardian_fallback : bool;
  guardian_binding : string option;
  cloud_config_binding : string option;
  loaded_model_catalog_pin : string option;
}

let layers_low_to_high stack = stack.layers

let guardian_fallback_layers stack =
  let retained =
    Option.value stack.guardian_config ~default:[]
  in
  let from_layers =
    stack.layers
    |> List.filter (fun layer ->
           stack.guardian_config = None
           || is_user_or_session_layer layer.LS.name)
    |> List.filter_map fallback_layer_project
  in
  List.stable_sort
    (fun a b -> compare (LS.precedence a.source) (LS.precedence b.source))
    (retained @ from_layers)

let resolve_managed_guardian_fallback stack =
  guardian_fallback_layers stack |> List.rev
  |> List.find_map (fun layer ->
         match T.get "policy" layer.value with
         | Some (T.String policy) ->
             Some
               (is_managed_guardian_layer layer.source
               && String.trim policy <> "")
         | _ -> None)
  |> Option.value ~default:false

let make_stack ~layers ~requirements =
  let pin =
    match T.get "model_catalog_json" requirements with
    | Some (T.String path) -> Some path
    | _ -> None
  in
  let stack =
    {
      layers;
      requirements;
      guardian_config = None;
      managed_guardian_fallback = false;
      guardian_binding = None;
      cloud_config_binding = None;
      loaded_model_catalog_pin = pin;
    }
  in
  { stack with managed_guardian_fallback = resolve_managed_guardian_fallback stack }

let has_managed_guardian_fallback stack = stack.managed_guardian_fallback

let loaded_model_catalog_is_pinned stack =
  match stack.loaded_model_catalog_pin with
  | Some pin -> T.get "model_catalog_json" stack.requirements = Some (T.String pin)
  | None -> false

(* apply_guardian_policy: replaces only guardian requirements,
   managed fallbacks and source validity.  A refresh can revoke
   trust in the loaded catalog but cannot load a new one. *)
let apply_guardian_policy stack (snapshot : snapshot) =
  let snapshot_pin =
    match T.get "model_catalog_json" snapshot.requirements with
    | Some (T.String path) -> Some path
    | _ -> None
  in
  let loaded_model_catalog_pin =
    if stack.loaded_model_catalog_pin <> snapshot_pin then None
    else stack.loaded_model_catalog_pin
  in
  let requirements =
    copy_guardian_requirements ~target:stack.requirements
      ~source:snapshot.requirements
  in
  let fallbacks =
    match stack.guardian_config with
    | Some fallbacks ->
        List.filter
          (fun layer -> not (is_managed_guardian_layer layer.source))
          fallbacks
    | None ->
        stack.layers
        |> List.filter (fun layer ->
               (not (is_user_or_session_layer layer.LS.name))
               && not (is_managed_guardian_layer layer.LS.name))
        |> List.filter_map fallback_layer_project
  in
  let stack =
    {
      stack with
      requirements;
      guardian_config = Some (fallbacks @ snapshot.managed_config);
      guardian_binding = snapshot.binding;
      loaded_model_catalog_pin;
    }
  in
  {
    stack with
    managed_guardian_fallback = resolve_managed_guardian_fallback stack;
  }

let guardian_policy_binding stack =
  if stack.guardian_config <> None then stack.guardian_binding
  else stack.cloud_config_binding

let retain_guardian_threshold_inputs_from stack current =
  {
    stack with
    managed_guardian_fallback = current.managed_guardian_fallback;
    loaded_model_catalog_pin = current.loaded_model_catalog_pin;
  }

(* retain_guardian_policy_from: a rebuilt stack keeps the current
   guardian policy; without a prior publication the current stack's
   non-user/session layers are projected. *)
let retain_guardian_policy_from stack current =
  let requirements =
    copy_guardian_requirements ~target:stack.requirements
      ~source:current.requirements
  in
  let guardian_config =
    match current.guardian_config with
    | Some _ as kept -> kept
    | None ->
        Some
          (current.layers
          |> List.filter (fun layer ->
                 not (is_user_or_session_layer layer.LS.name))
          |> List.filter_map fallback_layer_project)
  in
  let stack = { stack with requirements; guardian_config } in
  let stack = retain_guardian_threshold_inputs_from stack current in
  { stack with guardian_binding = guardian_policy_binding current }

(* guardian_config: merge fallback layers in precedence order and
   decode AutoReviewToml; a surviving scalar or a non-string policy
   is the InvalidData error upstream surfaces. *)
let guardian_config stack =
  let merged =
    List.fold_left
      (fun acc layer -> Merge.merge_toml_values acc layer.value)
      (T.Table []) (guardian_fallback_layers stack)
  in
  match merged with
  | T.Table entries -> (
      match List.assoc_opt "policy" entries with
      | None -> Ok None
      | Some (T.String policy) -> Ok (Some policy)
      | Some v ->
          Error
            (Printf.sprintf
               "invalid type: %s, expected a string for `auto_review.policy`"
               (T.unexpected v)))
  | v ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected a table for `auto_review`"
           (T.unexpected v))

(* refresh_mcp_requirements: MCP, plugin and feature restrictions
   update on the retained stack without touching guardian policy. *)
let refresh_mcp_requirements stack incoming =
  let requirements =
    List.fold_left
      (fun acc key -> set_key key (T.get key incoming.requirements) acc)
      stack.requirements
      [ "mcp_servers"; "plugins"; "feature_requirements" ]
  in
  { stack with requirements }

(* with_session_config guardian view: session flags replace the
   session layer; user/session projections are read live, so a
   local auto_review.policy wins over retained fallbacks. *)
let with_session_config stack config =
  let layers =
    List.filter
      (fun layer -> layer.LS.name <> LS.Session_flags)
      stack.layers
    @ [ LS.make_layer LS.Session_flags config ]
  in
  { stack with layers }

(* ---------- loader/managed_requirements.rs snapshot load ---------- *)

(* Requirements layers keep only the guardian-relevant keys before
   composition; config_server/gateway stay so the required-server
   gate and gateway enrollment see them. *)
let guardian_requirements_layer_keys =
  [
    "allowed_approvals_reviewers";
    "auto_review";
    "guardian_policy_config";
    "guardian_extra_policy";
    "model_catalog_json";
    "config_server";
    "gateway";
  ]

type load_inputs = {
  enterprise_fragments : (string * string * string) list;
      (* id, name, contents; highest priority first *)
  legacy_managed_file : (string * T.value) option; (* file, config *)
  legacy_managed_mdm : T.value option;
  requirements_layers : Req.requirements_layer_entry list;
  applied_config_server : T.value option;
      (* configured config_server table, when a bundle was applied *)
  binding : string option;
  revision : int64;
  ignore_managed_requirements : bool;
}

(* load_guardian_policy_snapshot pure core.  Legacy configs are
   narrowed in place upstream: auto_review moves to the fallback
   list and only approvals_reviewer remains for the legacy
   requirements conversion the caller already performed; here the
   caller supplies the composed requirements layers, so only the
   fallback projection is reproduced. *)
let load_guardian_policy_snapshot inputs =
  if inputs.ignore_managed_requirements then
    snapshot_from_requirements ~revision:inputs.revision ~binding:None
      ~requirements:(T.Table []) ~managed_config:[]
  else
    let enterprise =
      inputs.enterprise_fragments |> List.rev
      |> List.fold_left
           (fun acc (id, name, contents) ->
             match acc with
             | Error _ as e -> e
             | Ok layers -> (
                 match T.parse contents with
                 | Error e -> Error e.T.message
                 | Ok table -> (
                     match T.get "auto_review" table with
                     | None -> Ok layers
                     | Some value ->
                         Ok
                           (layers
                           @ [
                               fallback_layer_new
                                 (LS.Enterprise_managed { id; name })
                                 value;
                             ]))))
           (Ok [])
    in
    match enterprise with
    | Error _ as e -> e
    | Ok managed_config ->
        let managed_config =
          match inputs.legacy_managed_file with
          | Some (file, config) -> (
              match T.get "auto_review" config with
              | Some value ->
                  managed_config
                  @ [
                      fallback_layer_new
                        (LS.Legacy_managed_config_toml_from_file { file })
                        value;
                    ]
              | None -> managed_config)
          | None -> managed_config
        in
        let managed_config =
          match inputs.legacy_managed_mdm with
          | Some config -> (
              match T.get "auto_review" config with
              | Some value ->
                  managed_config
                  @ [
                      fallback_layer_new
                        LS.Legacy_managed_config_toml_from_mdm value;
                    ]
              | None -> managed_config)
          | None -> managed_config
        in
        let narrowed_layers =
          List.map
            (fun (layer : Req.requirements_layer_entry) ->
              match T.parse layer.contents with
              | Ok value ->
                  {
                    layer with
                    contents =
                      T.to_string
                        (retain_keys guardian_requirements_layer_keys value);
                  }
              | Error _ -> layer)
            inputs.requirements_layers
        in
        (match Req.compose_requirements ~hostname:None narrowed_layers with
        | Error error -> Error (Req.composition_error_to_string error)
        | Ok composed ->
            let requirements =
              match composed with
              | Some req -> req.Req.raw
              | None -> T.Table []
            in
            let required = T.get "config_server" requirements in
            if required <> inputs.applied_config_server then
              Error "Required managed configuration has not been loaded"
            else
              snapshot_from_requirements ~revision:inputs.revision
                ~binding:inputs.binding
                ~requirements:(remove_key "config_server" requirements)
                ~managed_config)
