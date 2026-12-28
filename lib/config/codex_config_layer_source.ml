(* Config layer sources and the layer stack for occx (OCCX-006).

   Upstream correspondence (baseline 52baeae):
   - ConfigLayerSource / precedence / format_config_layer_source:
     codex-rs/config/src/config_layer_source.rs (transcribed verbatim,
     including precedence numbers)
   - Layer assembly order comment + PROJECT_LOCAL_CONFIG_DENYLIST:
     codex-rs/config/src/loader/mod.rs
   - ConfigLayerStack effective-config fold: codex-rs/config/src/state.rs
     (core semantics only; versioning/fingerprinting not transcribed)

   Precedence (higher wins): packaged defaults -10, MDM 0, system 10,
   enterprise-managed 15, user 20, user+profile 21, project 25,
   session flags 30, legacy managed_config.toml file 40, legacy MDM 50. *)

module T = Codex_toml

let config_toml_file = "config.toml"

type config_layer_source =
  | Packaged_defaults of { file : string }
  | Mdm of { domain : string; key : string }
  | System of { file : string }
  | Enterprise_managed of { id : string; name : string }
  | User of { file : string; profile : string option }
  | Project of { dot_codex_folder : string }
  | Session_flags
  | Legacy_managed_config_toml_from_file of { file : string }
  | Legacy_managed_config_toml_from_mdm

let precedence = function
  | Packaged_defaults _ -> -10
  | Mdm _ -> 0
  | System _ -> 10
  | Enterprise_managed _ -> 15
  | User { profile; _ } -> if profile <> None then 21 else 20
  | Project _ -> 25
  | Session_flags -> 30
  | Legacy_managed_config_toml_from_file _ -> 40
  | Legacy_managed_config_toml_from_mdm -> 50

let format_config_layer_source source config_toml_file =
  match source with
  | Packaged_defaults { file } ->
      Printf.sprintf "packaged defaults (%s)" file
  | Mdm { domain; key } -> Printf.sprintf "MDM (%s:%s)" domain key
  | System { file } -> Printf.sprintf "system (%s)" file
  | Enterprise_managed { id; name } ->
      Printf.sprintf "enterprise-managed (%s, %s)" name id
  | User { file; _ } -> Printf.sprintf "user (%s)" file
  | Project { dot_codex_folder } ->
      Printf.sprintf "project (%s/%s)" dot_codex_folder config_toml_file
  | Session_flags -> "session-flags"
  | Legacy_managed_config_toml_from_file { file } ->
      Printf.sprintf "legacy managed_config.toml (%s)" file
  | Legacy_managed_config_toml_from_mdm -> "legacy managed_config.toml (MDM)"

let allows_status_line_provider = function
  | Packaged_defaults _ | Project _ -> false
  | User _ | Session_flags | System _ | Enterprise_managed _ | Mdm _
  | Legacy_managed_config_toml_from_file _
  | Legacy_managed_config_toml_from_mdm ->
      true

(* A materialized configuration layer and its provenance.  [raw_toml] is
   the layer's original text when it came from a file/string, retained
   for diagnostics (upstream state.rs ConfigLayerEntry). *)
type config_layer = {
  name : config_layer_source;
  version : string;
  config : T.value;
  disabled_reason : string option;
  raw_toml : string option;
  (* state.rs ConfigLayerEntry.hooks_config_folder_override:
     linked-worktree project layers read hooks from the main
     checkout's matching .codex folder. *)
  hooks_config_folder_override : string option;
}

let make_layer ?(version = "") ?disabled_reason ?raw_toml
    ?hooks_config_folder_override name config =
  {
    name;
    version;
    config;
    disabled_reason;
    raw_toml;
    hooks_config_folder_override;
  }

(* hooks_config_folder (state.rs): the override when set, else
   the project layer's own .codex folder. *)
let hooks_config_folder layer =
  match layer.hooks_config_folder_override with
  | Some _ as override -> override
  | None -> (
      match layer.name with
      | Project { dot_codex_folder } -> Some dot_codex_folder
      | _ -> None)

let is_disabled layer = layer.disabled_reason <> None

(* config_folder (state.rs ConfigLayerEntry): the folder whose
   rules/*.rules files join exec-policy loading.  Packaged
   defaults, MDM, enterprise-managed, session flags and legacy
   managed layers contribute none. *)
let config_folder layer =
  match layer.name with
  | Packaged_defaults _ | Mdm _ | Enterprise_managed _ | Session_flags
  | Legacy_managed_config_toml_from_file _
  | Legacy_managed_config_toml_from_mdm ->
      None
  | System { file } | User { file; _ } ->
      let parent = Filename.dirname file in
      if parent = file then None else Some parent
  | Project { dot_codex_folder } -> Some dot_codex_folder

(* Insert keeping ascending precedence order (loader/mod.rs
   insert_layer_by_precedence). *)
let insert_layer_by_precedence layers layer =
  let rec go acc = function
    | [] -> List.rev (layer :: acc)
    | existing :: rest ->
        if precedence existing.name > precedence layer.name then
          List.rev_append acc (layer :: existing :: rest)
        else go (existing :: acc) rest
  in
  go [] layers

let sort_layers layers =
  List.stable_sort
    (fun a b -> compare (precedence a.name) (precedence b.name))
    layers

(* Effective config: fold enabled layers low-to-high with merge_toml_values.
   Upstream effective_values (config_layer_source.rs): strip
   tui.status_line_provider from packaged/project layers; in allowed
   layers rewrite an invalid selection to "default".
   StatusLineSelection (types.rs): "default" or {server, tool}. *)
let status_line_provider_is_valid config =
  match T.get_path [ "tui"; "status_line_provider" ] config with
  | None -> None
  | Some (T.String "default") -> Some true
  | Some (T.Table fields) ->
      Some
        (List.length fields = 2
        && (match List.assoc_opt "server" fields with
          | Some (T.String _) -> true
          | _ -> false)
        && match List.assoc_opt "tool" fields with
          | Some (T.String _) -> true
          | _ -> false)
  | Some _ -> Some false

let effective_values layer =
  if allows_status_line_provider layer.name then
    if status_line_provider_is_valid layer.config = Some false then
      match layer.config with
      | T.Table entries ->
          T.Table
            (List.map
               (fun (k, v) ->
                 if k = "tui" then
                   match v with
                   | T.Table tui ->
                       (* toml preserve_order: assigning an existing
                          key keeps its position (round 50). *)
                       ( k,
                         T.Table
                           (List.map
                              (fun (tk, tv) ->
                                if tk = "status_line_provider" then
                                  (tk, T.String "default")
                                else (tk, tv))
                              tui) )
                   | other -> (k, other)
                 else (k, v))
               entries)
      | v -> v
    else layer.config
  else
    match layer.config with
    | T.Table entries -> (
        match List.assoc_opt "tui" entries with
        | Some (T.Table tui) when List.mem_assoc "status_line_provider" tui ->
            let tui =
              List.filter (fun (k, _) -> k <> "status_line_provider") tui
            in
            if tui = [] then
              T.Table (List.filter (fun (k, _) -> k <> "tui") entries)
            else
              T.Table
                (List.map
                   (fun (k, v) -> if k = "tui" then (k, T.Table tui) else (k, v))
                   entries)
        | _ -> layer.config)
    | v -> v

let effective_config layers =
  layers |> sort_layers
  |> List.filter (fun layer -> not (is_disabled layer))
  |> List.fold_left
       (fun acc layer ->
         Codex_config_merge.merge_toml_values acc (effective_values layer))
       (T.Table [])

(* Origin lookup: highest-precedence enabled layer that sets [path]
   (upstream state.rs origins; simplified to whole-path presence). *)
let origin_of_path layers path =
  layers |> sort_layers |> List.rev
  |> List.find_opt (fun layer ->
         (not (is_disabled layer))
         && T.get_path path (effective_values layer) <> None)
  |> Option.map (fun layer -> layer.name)

(* Project-local config comes from repository contents, so it should not
   get to choose where a user's credentials are sent or which local
   commands are run.  (loader/mod.rs PROJECT_LOCAL_CONFIG_DENYLIST,
   verbatim.) *)
let project_local_config_denylist =
  [
    "openai_base_url";
    "chatgpt_base_url";
    "apps_mcp_product_sku";
    "responses_api_metadata";
    "model_provider";
    "model_providers";
    "notify";
    "profile";
    "profiles";
    "experimental_realtime_webrtc_call_base_url";
    "experimental_realtime_ws_base_url";
    "otel";
  ]

let strip_project_local_denylist = function
  | T.Table entries ->
      T.Table
        (List.filter
           (fun (k, _) -> not (List.mem k project_local_config_denylist))
           entries)
  | v -> v
