(* Managed-preferences composition + project discovery semantics,
   deepening round 3 (2026-12-24).

   Upstream sources (52baeae):
   - config/src/loader/macos.rs + managed_preferences_tests.rs:
     the MDM managed-preferences config layer
     (LegacyManagedConfigTomlFromMdm, precedence 50) is the highest
     config layer -- above the legacy managed_config.toml file layer
     (40) and session flags (30) -- and its raw TOML (comments
     included) is preserved on the layer.  The MDM requirements
     layer (requirements_toml_base64) composes above cloud/enterprise
     and legacy-file requirements, and its relative path fields
     (sqlite_home / log_dir / model_catalog_json) resolve against
     codex_home (log_dir "~/.codex/logs" expands through HOME, the
     AbsolutePathBuf::resolve_path_against_base behaviour).
   - config/src/loader/project_discovery.rs +
     projectless_directory_tests.rs +
     managed_project_discovery_tests.rs: a directory is projectless
     only when discovery actually ran (cwd present, project config
     not ignored), no project-root marker is found walking up from
     cwd, and no local .codex layer exists between cwd and the
     boundary.  An incomplete nested .git directory (no HEAD) is not
     a marker; a .git file (gitdir pointer, even a broken one)
     bounds discovery.  The user codex_home itself is never a
     project layer.  Managed (MDM) project_root_markers override
     file/user markers, including the empty list. *)

module T = Codex_toml
module LS = Codex_config_layer_source
module State = Codex_config_layer_stack_state
module Req = Codex_config_requirements
module Merge = Codex_config_merge

(* ---------- managed preferences: config layer ---------- *)

type managed_config_application = {
  effective : T.value;
  (* raw MDM TOML exactly as decoded, comments preserved *)
  mdm_raw_toml : string option;
  (* highest layer source present after composition *)
  highest_source : LS.config_layer_source option;
}

(* Apply the legacy managed_config.toml file value (precedence 40)
   and then the MDM managed-preferences base64 override (50) on top
   of [effective] (which already carries system/enterprise/user/
   project/session layers).  An absent/blank override is no layer;
   a malformed override is an error, never a silent skip. *)
let apply_managed_config_layers ~effective ~legacy_file_config
    ~managed_preferences_base64 =
  let effective, highest =
    match legacy_file_config with
    | Some legacy ->
        ( Merge.merge_toml_values effective legacy,
          Some (LS.Legacy_managed_config_toml_from_file { file = "" }) )
    | None -> (effective, None)
  in
  match
    State.load_managed_admin_config_layer_override
      managed_preferences_base64
  with
  | Error e -> Error e
  | Ok None -> Ok { effective; mdm_raw_toml = None; highest_source = highest }
  | Ok (Some layer) ->
      Ok
        {
          effective = Merge.merge_toml_values effective layer.State.config;
          mdm_raw_toml = Some layer.State.raw_toml;
          highest_source = Some LS.Legacy_managed_config_toml_from_mdm;
        }

(* ---------- managed preferences: requirements layer ---------- *)

(* Compose [lower_layers] (system / cloud enterprise / legacy file,
   lowest first) with the MDM requirements override on top.  The
   MDM layer's base_dir is codex_home so relative path requirements
   resolve there; the constraint source stays the MDM domain/key so
   ConstraintError attribution names managed preferences. *)
let compose_with_managed_requirements ~codex_home ~lower_layers
    ~macos_managed_requirements_base64 =
  match
    State.load_managed_admin_requirements_layer_override ~codex_home
      macos_managed_requirements_base64
  with
  | Error e -> Error e
  | Ok None ->
      Result.map_error Req.composition_error_to_string
        (Req.compose_requirements ~hostname:None lower_layers)
  | Ok (Some mdm_layer) ->
      Result.map_error Req.composition_error_to_string
        (Req.compose_requirements ~hostname:None
           (lower_layers @ [ mdm_layer ]))

(* ---------- project discovery ---------- *)

let path_exists path = Sys.file_exists path

let is_directory path =
  try Sys.is_directory path with Sys_error _ -> false

let read_first_line path =
  try
    let ic = open_in_bin path in
    let line = (try input_line ic with End_of_file -> "") in
    close_in ic;
    Some line
  with Sys_error _ -> None

let starts_with hay needle =
  let n = String.length hay and m = String.length needle in
  n >= m && String.sub hay 0 m = needle

(* A marker entry counts only when it is a real checkout boundary:
   - ".git" as a directory needs a HEAD file (an incomplete nested
     .git directory is ignored, discovery continues upward);
   - ".git" as a file must be a gitdir pointer (a broken pointer
     still bounds trust/discovery);
   - any other marker counts by existence. *)
let marker_present dir marker =
  let path = dir ^ "/" ^ marker in
  if marker = ".git" then
    if is_directory path then path_exists (path ^ "/HEAD")
    else
      match read_first_line path with
      | Some line -> starts_with (String.trim line) "gitdir:"
      | None -> false
  else path_exists path

let parent_dir dir =
  match String.rindex_opt dir '/' with
  | None | Some 0 -> None
  | Some i -> Some (String.sub dir 0 i)

(* Closest ancestor of [cwd] (inclusive) carrying any marker. *)
let find_project_root ~cwd ~markers =
  let rec go dir =
    if List.exists (marker_present dir) markers then Some dir
    else match parent_dir dir with Some parent -> go parent | None -> None
  in
  if markers = [] then None else go cwd

(* discover_project_root preserves absence; find_project_root
   (loader/mod.rs) falls back to cwd itself, including when the
   marker list is empty. *)
let discover_project_root = find_project_root

let find_project_root_or_cwd ~cwd ~markers =
  Option.value (find_project_root ~cwd ~markers) ~default:cwd

(* A local .codex folder between cwd and [boundary] (inclusive of
   cwd, exclusive above boundary) is a project layer -- except the
   user codex_home itself, which is never a project layer. *)
let has_local_codex_layer ~cwd ~codex_home ~boundary =
  (* project layers span cwd..project_root; with no root only cwd
     itself can carry a local layer *)
  let rec go dir =
    let dot_codex = dir ^ "/.codex" in
    if is_directory dot_codex && dot_codex <> codex_home then true
    else
      match boundary with
      | None -> false
      | Some root ->
          if dir = root then false
          else
            match parent_dir dir with
            | Some parent -> go parent
            | None -> false
  in
  go cwd

(* is_projectless (loader/mod.rs): only a completed discovery with
   no marker root and no local .codex layer claims projectless.
   Skipped discovery (no cwd, or project config ignored) never
   claims it, and saved trust alone does not change the answer --
   trust is deliberately not an input. *)
(* Git checkout root, independent of the configured markers:
   upstream is_projectless also requires checkout_root.is_none(),
   so a .git checkout above cwd defeats projectless even when
   project_root_markers = []. *)
let find_checkout_root ~cwd = find_project_root ~cwd ~markers:[ ".git" ]

let is_projectless ~cwd ~codex_home ~markers ~ignore_project_config =
  match cwd with
  | None -> false
  | Some cwd ->
      if ignore_project_config then false
      else
        let root = find_project_root ~cwd ~markers in
        root = None
        && find_checkout_root ~cwd = None
        && not
             (has_local_codex_layer ~cwd ~codex_home ~boundary:root)

(* Marker selection: the highest layer that sets
   project_root_markers wins as a unit (MDM over legacy file over
   user), including an explicitly empty list; no layer setting it
   means the default [".git"].  [layers_high_to_low] carries each
   layer's parsed config. *)
let project_root_markers_of_layers layers_high_to_low =
  let rec go = function
    | [] -> State.default_project_root_markers
    | config :: rest -> (
        match T.get "project_root_markers" config with
        | Some (T.Array xs) ->
            List.filter_map
              (function T.String s -> Some s | _ -> None)
              xs
        | Some _ -> go rest
        | None -> go rest)
  in
  go layers_high_to_low
