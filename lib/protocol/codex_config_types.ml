(* Semantic config/approval/sandbox types (OCCX-007).
   Upstream: codex-rs/protocol/src/config_types.rs,
             codex-rs/protocol/src/protocol.rs (AskForApproval,
             GranularApprovalConfig, NetworkAccess, SandboxPolicy,
             WritableRoot),
             codex-rs/protocol/src/openai_models.rs (ReasoningEffort).
   Serde names copied verbatim. *)

module J = Codex_json

let unknown ctx v = Error (Printf.sprintf "unknown %s: %s" ctx v)

(* --- ReasoningEffort (openai_models.rs): string, Custom passthrough --- *)
type reasoning_effort =
  | Effort_none
  | Effort_minimal
  | Effort_low
  | Effort_medium (* default *)
  | Effort_high
  | Effort_xhigh
  | Effort_max
  | Effort_ultra
  | Effort_persistent
  | Effort_custom of string

let reasoning_effort_to_string = function
  | Effort_none -> "none"
  | Effort_minimal -> "minimal"
  | Effort_low -> "low"
  | Effort_medium -> "medium"
  | Effort_high -> "high"
  | Effort_xhigh -> "xhigh"
  | Effort_max -> "max"
  | Effort_ultra -> "ultra"
  | Effort_persistent -> "persistent"
  | Effort_custom s -> s

let reasoning_effort_of_string = function
  | "none" -> Ok Effort_none
  | "minimal" -> Ok Effort_minimal
  | "low" -> Ok Effort_low
  | "medium" -> Ok Effort_medium
  | "high" -> Ok Effort_high
  | "xhigh" -> Ok Effort_xhigh
  | "max" -> Ok Effort_max
  | "ultra" -> Ok Effort_ultra
  | "persistent" -> Ok Effort_persistent
  | "" -> Error "reasoning_effort must not be empty"
  | s -> Ok (Effort_custom s)

let reasoning_effort_to_json e = J.String (reasoning_effort_to_string e)

let reasoning_effort_of_json = function
  | J.String s -> reasoning_effort_of_string s
  | _ -> Error "reasoning_effort: expected string"

(* ReasoningEffort JsonSchema (openai_models.rs): an open string,
   not an enum -- custom model-defined values stay valid. *)
let reasoning_effort_schema_name = "ReasoningEffort"

let reasoning_effort_json_schema =
  J.obj
    [ ("type", J.some (J.String "string"));
      ( "description",
        J.some
          (J.String
             "A non-empty reasoning effort value advertised by the model.") );
      ("minLength", J.some (J.int 1)) ]

(* --- ReasoningSummary (config_types.rs, lowercase) --- *)
type reasoning_summary = Summary_auto | Summary_concise | Summary_detailed | Summary_none

let reasoning_summary_to_string = function
  | Summary_auto -> "auto"
  | Summary_concise -> "concise"
  | Summary_detailed -> "detailed"
  | Summary_none -> "none"

let reasoning_summary_of_string = function
  | "auto" -> Ok Summary_auto
  | "concise" -> Ok Summary_concise
  | "detailed" -> Ok Summary_detailed
  | "none" -> Ok Summary_none
  | s -> unknown "reasoning summary" s

(* --- Verbosity (config_types.rs, lowercase, default medium) --- *)
type verbosity = Verbosity_low | Verbosity_medium | Verbosity_high

let verbosity_to_string = function
  | Verbosity_low -> "low"
  | Verbosity_medium -> "medium"
  | Verbosity_high -> "high"

let verbosity_of_string = function
  | "low" -> Ok Verbosity_low
  | "medium" -> Ok Verbosity_medium
  | "high" -> Ok Verbosity_high
  | s -> unknown "verbosity" s

(* --- SandboxMode (config_types.rs, kebab-case, default read-only) --- *)
type sandbox_mode = Sandbox_read_only | Sandbox_workspace_write | Sandbox_danger_full_access

let sandbox_mode_to_string = function
  | Sandbox_read_only -> "read-only"
  | Sandbox_workspace_write -> "workspace-write"
  | Sandbox_danger_full_access -> "danger-full-access"

let sandbox_mode_of_string = function
  | "read-only" -> Ok Sandbox_read_only
  | "workspace-write" -> Ok Sandbox_workspace_write
  | "danger-full-access" -> Ok Sandbox_danger_full_access
  | s -> unknown "sandbox mode" s

(* --- ApprovalsReviewer (config_types.rs; alias guardian_subagent) --- *)
type approvals_reviewer = Reviewer_user | Reviewer_auto_review

let approvals_reviewer_to_string = function
  | Reviewer_user -> "user"
  | Reviewer_auto_review -> "auto_review"

let approvals_reviewer_of_string = function
  | "user" -> Ok Reviewer_user
  | "auto_review" | "guardian_subagent" -> Ok Reviewer_auto_review
  | s -> unknown "approvals reviewer" s

let approvals_reviewer_to_json r = J.String (approvals_reviewer_to_string r)

let approvals_reviewer_of_json = function
  | J.String s -> approvals_reviewer_of_string s
  | _ -> Error "approvals_reviewer: expected string"

(* --- Personality (config_types.rs, lowercase) --- *)
type personality = Personality_none | Personality_friendly | Personality_pragmatic

let personality_to_string = function
  | Personality_none -> "none"
  | Personality_friendly -> "friendly"
  | Personality_pragmatic -> "pragmatic"

let personality_of_string = function
  | "none" -> Ok Personality_none
  | "friendly" -> Ok Personality_friendly
  | "pragmatic" -> Ok Personality_pragmatic
  | s -> unknown "personality" s

(* --- WebSearchMode (config_types.rs, snake_case, default cached) --- *)
type web_search_mode =
  | Web_search_disabled
  | Web_search_cached
  | Web_search_indexed
  | Web_search_live

let web_search_mode_to_string = function
  | Web_search_disabled -> "disabled"
  | Web_search_cached -> "cached"
  | Web_search_indexed -> "indexed"
  | Web_search_live -> "live"

let web_search_mode_of_string = function
  | "disabled" -> Ok Web_search_disabled
  | "cached" -> Ok Web_search_cached
  | "indexed" -> Ok Web_search_indexed
  | "live" -> Ok Web_search_live
  | s -> unknown "web search mode" s

(* upstream WebSearchMode::restrict_to *)
let web_search_restrict_to a b =
  match (a, b) with
  | Web_search_disabled, _ | _, Web_search_disabled -> Web_search_disabled
  | Web_search_cached, _ | _, Web_search_cached -> Web_search_cached
  | Web_search_indexed, _ | _, Web_search_indexed -> Web_search_indexed
  | Web_search_live, Web_search_live -> Web_search_live

(* --- ModeKind (config_types.rs, snake_case, default; aliases on Default) --- *)
type mode_kind = Mode_plan | Mode_default

let mode_kind_to_string = function Mode_plan -> "plan" | Mode_default -> "default"

let mode_kind_of_string = function
  | "plan" -> Ok Mode_plan
  | "default" | "code" | "pair_programming" | "execute" | "custom" -> Ok Mode_default
  | s -> unknown "mode kind" s

let mode_kind_display_name = function Mode_plan -> "Plan" | Mode_default -> "Default"
let mode_kind_allows_request_user_input = function Mode_plan -> true | Mode_default -> false

(* CollaborationMode { mode, settings { model, reasoning_effort,
   developer_instructions } } (config_types.rs Settings) *)
type collaboration_settings = {
  model : string;
  reasoning_effort : reasoning_effort option;
  developer_instructions : string option;
}

type collaboration_mode = { mode : mode_kind; settings : collaboration_settings }

let collaboration_mode_to_json cm =
  J.obj
    [
      ("mode", J.some (J.String (mode_kind_to_string cm.mode)));
      ( "settings",
        J.some
          (J.obj
             [
               ("model", J.some (J.String cm.settings.model));
               ( "reasoning_effort",
                 J.some
                   (match cm.settings.reasoning_effort with
                    | None -> J.Null
                    | Some e -> reasoning_effort_to_json e) );
               ( "developer_instructions",
                 J.some
                   (match cm.settings.developer_instructions with
                    | None -> J.Null
                    | Some s -> J.String s) );
             ]) );
    ]

(* Duplicate known fields are serde derive errors, never
   first-wins; unknown duplicates stay ignored. *)
let duplicate_known_field j names =
  match j with
  | J.Object fields ->
      List.find_opt
        (fun name ->
          List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
        names
  | _ -> None

(* Strict serde form (round 49 negative probes): Settings
   model is a required string; the two Option fields may be
   absent or null but a present wrong-typed value (or an
   unknown reasoning effort) is an error, never silently
   cleared.  Duplicate known fields error (round 7). *)
let collaboration_mode_of_json j =
  match duplicate_known_field j [ "mode"; "settings" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.opt_string j "mode", J.find "settings" j) with
  | Some m, Some (J.Object _ as settings) -> (
      match
        duplicate_known_field settings
          [ "model"; "reasoning_effort"; "developer_instructions" ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None -> (
          match mode_kind_of_string m with
      | Error e -> Error e
      | Ok mode -> (
          let effort =
            match J.find "reasoning_effort" settings with
            | None | Some J.Null -> Ok None
            | Some v -> (
                match reasoning_effort_of_json v with
                | Ok e -> Ok (Some e)
                | Error e -> Error e)
          in
          let instructions =
            match J.find "developer_instructions" settings with
            | None | Some J.Null -> Ok None
            | Some (J.String s) -> Ok (Some s)
            | Some _ ->
                Error
                  "invalid type for `developer_instructions`, expected a                    string"
          in
          match (J.find "model" settings, effort, instructions) with
          | Some (J.String model), Ok reasoning_effort,
            Ok developer_instructions ->
              Ok
                { mode;
                  settings =
                    { model; reasoning_effort; developer_instructions } }
          | _, Error e, _ | _, _, Error e -> Error e
          | None, _, _ -> Error "missing field `model`"
          | Some _, _, _ ->
              Error "invalid type for `model`, expected a string")))
  | Some _, Some _ ->
      Error "invalid type for `settings`, expected a struct"
  | _ -> Error "collaboration_mode: missing mode/settings")

(* --- GranularApprovalConfig + AskForApproval (protocol.rs) ---
   AskForApproval serde: kebab-case; UnlessTrusted renamed "untrusted",
   OnRequest alias "on-failure" (default), Granular is externally tagged:
   {"granular": {...}}, Never = "never". *)
type granular_approval_config = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool; (* serde default *)
  request_permissions : bool; (* serde default *)
  mcp_elicitations : bool;
}

type ask_for_approval =
  | Unless_trusted
  | On_request
  | Granular of granular_approval_config
  | Never

let granular_to_json g =
  J.obj
    [
      ("sandbox_approval", J.some (J.Bool g.sandbox_approval));
      ("rules", J.some (J.Bool g.rules));
      ("skill_approval", J.some (J.Bool g.skill_approval));
      ("request_permissions", J.some (J.Bool g.request_permissions));
      ("mcp_elicitations", J.some (J.Bool g.mcp_elicitations));
    ]

let granular_of_json j =
  {
    sandbox_approval = J.bool_or j "sandbox_approval" false;
    rules = J.bool_or j "rules" false;
    skill_approval = J.bool_or j "skill_approval" false;
    request_permissions = J.bool_or j "request_permissions" false;
    mcp_elicitations = J.bool_or j "mcp_elicitations" false;
  }

(* Sandbox full-logic scan (round 54): serde struct/variant
   decoding reports a duplicated known field instead of
   letting the first spelling win (J.find is first-match);
   duplicated unknown fields stay ignored, as upstream.
   AbsolutePathBuf fields (SandboxPolicy writable_roots)
   deserialize only from an already-absolute path when no
   AbsolutePathBufGuard base is set -- the verbatim upstream
   error -- and normalize "." / ".." / duplicate separators
   (absolutize). No production caller installs a guard
   around this codec, so a relative or home-relative root
   is an error here, never a silently widened writable
   root. *)
let normalize_absolute_path path =
  let components =
    List.fold_left
      (fun acc component ->
        match component with
        | "" | "." -> acc
        | ".." -> ( match acc with _ :: rest -> rest | [] -> [])
        | _ -> component :: acc)
      [] (String.split_on_char '/' path)
  in
  "/" ^ String.concat "/" (List.rev components)

let absolute_path_of_string path =
  if String.length path > 0 && path.[0] = '/' then
    Ok (normalize_absolute_path path)
  else Error "AbsolutePathBuf deserialized without a base path"

(* Strict serde form: sandbox_approval/rules/mcp_elicitations are
   required bools; only skill_approval/request_permissions carry
   #[serde(default)]. *)
let granular_of_json_result j =
  match
    duplicate_known_field j
      [ "sandbox_approval"; "rules"; "skill_approval";
        "request_permissions"; "mcp_elicitations" ]
  with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None ->
  let required name =
    match J.find name j with
    | Some (J.Bool value) -> Ok value
    | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a boolean")
    | None -> Error ("missing field `" ^ name ^ "`")
  in
  let optional name =
    match J.find name j with
    | None -> Ok false
    | Some (J.Bool value) -> Ok value
    | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a boolean")
  in
  match
    ( required "sandbox_approval", required "rules",
      optional "skill_approval", optional "request_permissions",
      required "mcp_elicitations" )
  with
  | Ok sandbox_approval, Ok rules, Ok skill_approval,
    Ok request_permissions, Ok mcp_elicitations ->
      Ok
        { sandbox_approval; rules; skill_approval; request_permissions;
          mcp_elicitations }
  | Error e, _, _, _, _ | _, Error e, _, _, _ | _, _, Error e, _, _
  | _, _, _, Error e, _ | _, _, _, _, Error e ->
      Error e

(* GranularApprovalConfig accessors (protocol.rs): each flag is
   field-driven, no cross-flag implication. *)
let granular_allows_sandbox_approval g = g.sandbox_approval
let granular_allows_rules_approval g = g.rules
let granular_allows_skill_approval g = g.skill_approval
let granular_allows_request_permissions g = g.request_permissions
let granular_allows_mcp_elicitations g = g.mcp_elicitations

let ask_for_approval_to_json = function
  | Unless_trusted -> J.String "untrusted"
  | On_request -> J.String "on-request"
  | Never -> J.String "never"
  | Granular g -> J.obj [ ("granular", J.some (granular_to_json g)) ]

let ask_for_approval_of_json = function
  | J.String "untrusted" -> Ok Unless_trusted
  | J.String ("on-request" | "on-failure") -> Ok On_request
  | J.String "never" -> Ok Never
  | J.Object fields as j -> (
      (* externally tagged: exactly one variant key *)
      match (fields, J.find "granular" j) with
      | [ _ ], Some g ->
          Result.map (fun granular -> Granular granular)
            (granular_of_json_result g)
      | _ -> Error "ask_for_approval: unknown object shape")
  | _ -> Error "ask_for_approval: expected string or {granular:...}"

(* --- NetworkAccess (protocol.rs, kebab-case, default restricted) --- *)
type network_access = Network_restricted | Network_enabled

let network_access_to_string = function
  | Network_restricted -> "restricted"
  | Network_enabled -> "enabled"

let network_access_of_string = function
  | "restricted" -> Ok Network_restricted
  | "enabled" -> Ok Network_enabled
  | s -> unknown "network access" s

(* --- SandboxPolicy (protocol.rs, tag="type", kebab-case) --- *)
type sandbox_policy =
  | Danger_full_access
  | Read_only of { network_access : bool }
  | External_sandbox of { network_access : network_access }
  | Workspace_write of {
      writable_roots : string list;
      network_access : bool;
      exclude_tmpdir_env_var : bool;
      exclude_slash_tmp : bool;
    }

let sandbox_policy_to_json = function
  | Danger_full_access -> J.obj [ ("type", J.some (J.String "danger-full-access")) ]
  | Read_only { network_access } ->
      J.obj
        [
          ("type", J.some (J.String "read-only"));
          (* skip_serializing_if Not::not *)
          ("network_access", if network_access then J.some (J.Bool true) else None);
        ]
  | External_sandbox { network_access } ->
      J.obj
        [
          ("type", J.some (J.String "external-sandbox"));
          ("network_access", J.some (J.String (network_access_to_string network_access)));
        ]
  | Workspace_write { writable_roots; network_access; exclude_tmpdir_env_var; exclude_slash_tmp } ->
      J.obj
        [
          ("type", J.some (J.String "workspace-write"));
          ( "writable_roots",
            if writable_roots = [] then None
            else J.some (J.Array (List.map (fun s -> J.String s) writable_roots)) );
          ("network_access", J.some (J.Bool network_access));
          ("exclude_tmpdir_env_var", J.some (J.Bool exclude_tmpdir_env_var));
          ("exclude_slash_tmp", J.some (J.Bool exclude_slash_tmp));
        ]

(* Strict serde form (round 48 negative probes): defaulted
   fields may be absent, but a present field of the wrong
   type or an unknown NetworkAccess spelling is an error,
   never a silent downgrade. *)
let sandbox_policy_of_json j =
  let bool_field name =
    match J.find name j with
    | None -> Ok false
    | Some (J.Bool value) -> Ok value
    | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a boolean")
  in
  let string_list_field name =
    match J.find name j with
    | None -> Ok []
    | Some (J.Array xs)
      when List.for_all (fun x -> J.as_string x <> None) xs ->
        (* writable_roots are Vec<AbsolutePathBuf> upstream *)
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | x :: rest -> (
              match absolute_path_of_string x with
              | Ok root -> go (root :: acc) rest
              | Error e -> Error e)
        in
        go [] (List.filter_map J.as_string xs)
    | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a sequence")
  in
  let duplicate =
    duplicate_known_field j
      [ "type"; "writable_roots"; "network_access";
        "exclude_tmpdir_env_var"; "exclude_slash_tmp" ]
  in
  match (duplicate, J.opt_string j "type") with
  | Some name, _ -> Error ("duplicate field `" ^ name ^ "`")
  | None, Some "danger-full-access" -> Ok Danger_full_access
  | None, Some "read-only" ->
      Result.map
        (fun network_access -> Read_only { network_access })
        (bool_field "network_access")
  | None, Some "external-sandbox" -> (
      match J.find "network_access" j with
      | None -> Ok (External_sandbox { network_access = Network_restricted })
      | Some (J.String s) ->
          Result.map
            (fun network_access -> External_sandbox { network_access })
            (network_access_of_string s)
      | Some _ ->
          Error "invalid type for `network_access`, expected a string")
  | None, Some "workspace-write" -> (
      match
        ( string_list_field "writable_roots",
          bool_field "network_access",
          bool_field "exclude_tmpdir_env_var",
          bool_field "exclude_slash_tmp" )
      with
      | Ok writable_roots, Ok network_access, Ok exclude_tmpdir_env_var,
        Ok exclude_slash_tmp ->
          Ok
            (Workspace_write
               { writable_roots;
                 network_access;
                 exclude_tmpdir_env_var;
                 exclude_slash_tmp })
      | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
      | _, _, _, Error e ->
          Error e)
  | None, Some other ->
      Error (Printf.sprintf "unknown sandbox policy type: %s" other)
  | None, None -> Error "sandbox_policy: missing type"

(* WritableRoot (protocol.rs): root + read-only subpaths protecting
   .git/.codex etc. Not serde-serialized upstream (runtime type). *)
type writable_root = {
  root : string;
  read_only_subpaths : string list;
  protected_entries : string list;
  protected_metadata_names : string list;
}

(* Rust Path comparison is component-wise: duplicate
   separators, "." components and a trailing separator do
   not change the path, while ".." stays a component (the
   caller absolutizes). A string-prefix transcription let
   "/work/./.git/config" and "/work//.git/config" slip
   past the protected-subpath and metadata-name clauses
   (round 54 sandbox scan). *)
let path_components path =
  ( String.length path > 0 && path.[0] = '/',
    List.filter
      (fun component -> component <> "" && component <> ".")
      (String.split_on_char '/' path) )

let is_path_under ~root path =
  let root_absolute, root_components = path_components root in
  let path_absolute, path_components = path_components path in
  let rec prefix = function
    | [], _ -> true
    | _ :: _, [] -> false
    | r :: rs, p :: ps -> r = p && prefix (rs, ps)
  in
  root_absolute = path_absolute && prefix (root_components, path_components)

(* WritableRoot::is_path_writable (protocol.rs): under the
   root, outside every read-only subpath, not a protected
   entry, and the first relative component is not a
   protected metadata name. Round 48 negative probes found
   this transcription ignored the last two clauses (the
   policy-queries transcription already had them). *)
let writable_root_is_path_writable wr path =
  is_path_under ~root:wr.root path
  && not
       (List.exists
          (fun sub -> is_path_under ~root:sub path)
          wr.read_only_subpaths)
  && not
       (List.exists
          (fun entry -> path_components entry = path_components path)
          wr.protected_entries)
  && not
       (let _, root_components = path_components wr.root in
        let _, components = path_components path in
        let rec drop n = function
          | [] -> []
          | _ :: rest as xs -> if n <= 0 then xs else drop (n - 1) rest
        in
        match drop (List.length root_components) components with
        | first :: _ -> List.mem first wr.protected_metadata_names
        | [] -> false)

(* SandboxPolicy constructors + access flags (protocol.rs).
   has_full_disk_read_access is unconditionally true upstream:
   every legacy policy can read the whole disk. *)
let sandbox_policy_new_read_only_policy () =
  Read_only { network_access = false }

let sandbox_policy_new_workspace_write_policy () =
  Workspace_write
    { writable_roots = [];
      network_access = false;
      exclude_tmpdir_env_var = false;
      exclude_slash_tmp = false }

let sandbox_policy_has_full_disk_read_access _policy = true

let sandbox_policy_has_full_disk_write_access = function
  | Danger_full_access | External_sandbox _ -> true
  | Read_only _ | Workspace_write _ -> false

let sandbox_policy_has_full_network_access = function
  | Danger_full_access -> true
  | External_sandbox { network_access } -> network_access = Network_enabled
  | Read_only { network_access } -> network_access
  | Workspace_write { network_access; _ } -> network_access

(* --- Round 5 deepening: remaining config_types.rs surface ---
   ProfileV2Name, WebSearchContextSize/Location/ToolConfig merge,
   ModeKind TUI visibility, CollaborationModeMask apply_mask /
   with_updates. Transcribed 1:1 from upstream config_types.rs. *)

(* ProfileV2Name: validated plain name for
   $CODEX_HOME/<name>.config.toml; ASCII alphanumeric, '_' or '-'
   only, nonempty. Error carries the rejected value verbatim. *)
type profile_v2_name = string

type profile_v2_name_parse_error = { pvn_value : string }

let profile_v2_name_parse_error_display e =
  Printf.sprintf
    "invalid --profile value `%s`; pass a plain name such as `work`"
    e.pvn_value

let profile_v2_name_of_string value =
  let valid_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  in
  if value = "" || not (String.for_all valid_char value) then
    Error { pvn_value = value }
  else Ok value

let profile_v2_name_as_str (name : profile_v2_name) = name

(* WebSearchContextSize (lowercase) *)
type web_search_context_size =
  | Web_search_context_low
  | Web_search_context_medium
  | Web_search_context_high

let web_search_context_size_to_string = function
  | Web_search_context_low -> "low"
  | Web_search_context_medium -> "medium"
  | Web_search_context_high -> "high"

let web_search_context_size_of_string = function
  | "low" -> Ok Web_search_context_low
  | "medium" -> Ok Web_search_context_medium
  | "high" -> Ok Web_search_context_high
  | s -> unknown "web search context size" s

(* WebSearchLocation: merge prefers overlay (other) values,
   falling back per-field to the base. *)
type web_search_location = {
  wsl_country : string option;
  wsl_region : string option;
  wsl_city : string option;
  wsl_timezone : string option;
}

let web_search_location_default =
  { wsl_country = None; wsl_region = None; wsl_city = None;
    wsl_timezone = None }

let web_search_location_merge base overlay =
  let prefer overlay_value base_value =
    match overlay_value with Some _ -> overlay_value | None -> base_value
  in
  { wsl_country = prefer overlay.wsl_country base.wsl_country;
    wsl_region = prefer overlay.wsl_region base.wsl_region;
    wsl_city = prefer overlay.wsl_city base.wsl_city;
    wsl_timezone = prefer overlay.wsl_timezone base.wsl_timezone }

(* WebSearchToolConfig: merge prefers overlay scalars/domains;
   location merges field-wise when both sides carry one. *)
type web_search_tool_config = {
  wstc_context_size : web_search_context_size option;
  wstc_allowed_domains : string list option;
  wstc_location : web_search_location option;
}

let web_search_tool_config_default =
  { wstc_context_size = None; wstc_allowed_domains = None;
    wstc_location = None }

let web_search_tool_config_merge base overlay =
  let prefer overlay_value base_value =
    match overlay_value with Some _ -> overlay_value | None -> base_value
  in
  { wstc_context_size =
      prefer overlay.wstc_context_size base.wstc_context_size;
    wstc_allowed_domains =
      prefer overlay.wstc_allowed_domains base.wstc_allowed_domains;
    wstc_location =
      (match (base.wstc_location, overlay.wstc_location) with
       | Some location, Some other_location ->
           Some (web_search_location_merge location other_location)
       | Some location, None -> Some location
       | None, Some other_location -> Some other_location
       | None, None -> None) }

(* WebSearchLocation / WebSearchToolConfig serde shape
   (config_types.rs): no skip_serializing_if anywhere, so absent
   options serialize as explicit nulls; missing keys decode as
   None (Option fields), an unknown context_size is an error. *)
let web_search_location_to_json location =
  let opt_string = function None -> J.Null | Some s -> J.String s in
  J.obj
    [
      ("country", J.some (opt_string location.wsl_country));
      ("region", J.some (opt_string location.wsl_region));
      ("city", J.some (opt_string location.wsl_city));
      ("timezone", J.some (opt_string location.wsl_timezone));
    ]

let web_search_location_of_json j =
  {
    wsl_country = J.opt_string j "country";
    wsl_region = J.opt_string j "region";
    wsl_city = J.opt_string j "city";
    wsl_timezone = J.opt_string j "timezone";
  }

(* Strict serde form (unit-test round 7): WebSearchLocation
   fields are Option<String>; absent/null is None, a present
   wrong-typed value or a duplicate known field is an error,
   never silently cleared.  Unknown fields are ignored (the
   schemars deny_unknown_fields does not bind serde). *)
let web_search_location_of_json_result j =
  let ( let* ) = Result.bind in
  match j with
  | J.Object _ -> (
      match
        duplicate_known_field j
          [ "country"; "region"; "city"; "timezone" ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None ->
          let field name =
            match J.find name j with
            | None | Some J.Null -> Ok None
            | Some (J.String v) -> Ok (Some v)
            | Some _ ->
                Error
                  ("invalid type for `" ^ name ^ "`, expected a string")
          in
          let* wsl_country = field "country" in
          let* wsl_region = field "region" in
          let* wsl_city = field "city" in
          let* wsl_timezone = field "timezone" in
          Ok { wsl_country; wsl_region; wsl_city; wsl_timezone })
  | _ -> Error "invalid type for `location`, expected a struct"

let web_search_tool_config_to_json config =
  J.obj
    [
      ( "context_size",
        J.some
          (match config.wstc_context_size with
           | None -> J.Null
           | Some size -> J.String (web_search_context_size_to_string size)) );
      ( "allowed_domains",
        J.some
          (match config.wstc_allowed_domains with
           | None -> J.Null
           | Some domains ->
               J.Array (List.map (fun d -> J.String d) domains)) );
      ( "location",
        J.some
          (match config.wstc_location with
           | None -> J.Null
           | Some location -> web_search_location_to_json location) );
    ]

let web_search_tool_config_of_json j =
  match
    duplicate_known_field j
      [ "context_size"; "allowed_domains"; "location" ]
  with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None ->
  let context_size =
    match J.find "context_size" j with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match web_search_context_size_of_string s with
        | Ok size -> Ok (Some size)
        | Error e -> Error e)
    | Some _ -> Error "context_size: expected string or null"
  in
  (* Strict serde form (round 49): allowed_domains is
     Option<Vec<String>> and location Option<WebSearchLocation>
     with Option<String> fields; a wrong-typed value or a
     non-string element is an error, never dropped. *)
  let allowed_domains =
    match J.find "allowed_domains" j with
    | None | Some J.Null -> Ok None
    | Some (J.Array domains)
      when List.for_all (fun d -> J.as_string d <> None) domains ->
        Ok (Some (List.filter_map J.as_string domains))
    | Some _ ->
        Error "invalid type for `allowed_domains`, expected a sequence"
  in
  let location =
    match J.find "location" j with
    | None | Some J.Null -> Ok None
    | Some loc ->
        Result.map
          (fun location -> Some location)
          (web_search_location_of_json_result loc)
  in
  match (context_size, allowed_domains, location) with
  | Ok wstc_context_size, Ok wstc_allowed_domains, Ok wstc_location ->
      Ok { wstc_context_size; wstc_allowed_domains; wstc_location }
  | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e

(* ModeKind TUI visibility: both kinds are visible, in
   Default-then-Plan order. *)
let tui_visible_collaboration_modes = [ Mode_default; Mode_plan ]

let mode_kind_is_tui_visible = function
  | Mode_plan | Mode_default -> true

(* CollaborationModeMask: partial update; reasoning_effort and
   developer_instructions are double options so Some None clears. *)
type collaboration_mode_mask = {
  cmm_name : string;
  cmm_mode : mode_kind option;
  cmm_model : string option;
  cmm_reasoning_effort : reasoning_effort option option;
  cmm_developer_instructions : string option option;
}

let collaboration_mode_with_updates mode ~model ~effort
    ~developer_instructions =
  { mode = mode.mode;
    settings =
      { model =
          (match model with
           | Some model -> model
           | None -> mode.settings.model);
        reasoning_effort =
          (match effort with
           | Some effort -> effort
           | None -> mode.settings.reasoning_effort);
        developer_instructions =
          (match developer_instructions with
           | Some instructions -> instructions
           | None -> mode.settings.developer_instructions) } }

(* apply_mask: Some mask fields override, None preserves; the
   mask name is metadata and ignored. *)
let collaboration_mode_apply_mask mode mask =
  { mode =
      (match mask.cmm_mode with Some m -> m | None -> mode.mode);
    settings =
      { model =
          (match mask.cmm_model with
           | Some model -> model
           | None -> mode.settings.model);
        reasoning_effort =
          (match mask.cmm_reasoning_effort with
           | Some effort -> effort
           | None -> mode.settings.reasoning_effort);
        developer_instructions =
          (match mask.cmm_developer_instructions with
           | Some instructions -> instructions
           | None -> mode.settings.developer_instructions) } }

(* CollaborationModeMask wire form (config_types.rs, derive
   serde): name is a required string; mode/model are Options
   (absent or null is None); reasoning_effort and
   developer_instructions are double Options, which serde_json
   cannot distinguish absent from null -- both decode as the
   outer None (keep), a present value as Some (Some v), and
   Some None (clear) serializes back to null.  Duplicate
   known fields are errors; unknown fields are ignored (no
   deny_unknown_fields upstream). *)
let collaboration_mode_mask_to_json mask =
  J.obj
    [
      ("name", J.some (J.String mask.cmm_name));
      ( "mode",
        J.some
          (match mask.cmm_mode with
           | None -> J.Null
           | Some mode -> J.String (mode_kind_to_string mode)) );
      ( "model",
        J.some
          (match mask.cmm_model with
           | None -> J.Null
           | Some model -> J.String model) );
      ( "reasoning_effort",
        J.some
          (match mask.cmm_reasoning_effort with
           | Some (Some effort) -> reasoning_effort_to_json effort
           | None | Some None -> J.Null) );
      ( "developer_instructions",
        J.some
          (match mask.cmm_developer_instructions with
           | Some (Some instructions) -> J.String instructions
           | None | Some None -> J.Null) );
    ]

let collaboration_mode_mask_of_json j =
  let ( let* ) = Result.bind in
  match j with
  | J.Object _ -> (
      match
        duplicate_known_field j
          [ "name"; "mode"; "model"; "reasoning_effort";
            "developer_instructions" ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None ->
          let* cmm_name =
            match J.find "name" j with
            | Some (J.String name) -> Ok name
            | None -> Error "missing field `name`"
            | Some _ ->
                Error "invalid type for `name`, expected a string"
          in
          let* cmm_mode =
            match J.find "mode" j with
            | None | Some J.Null -> Ok None
            | Some (J.String s) ->
                Result.map (fun mode -> Some mode) (mode_kind_of_string s)
            | Some _ ->
                Error "invalid type for `mode`, expected a string"
          in
          let* cmm_model =
            match J.find "model" j with
            | None | Some J.Null -> Ok None
            | Some (J.String model) -> Ok (Some model)
            | Some _ ->
                Error "invalid type for `model`, expected a string"
          in
          let* cmm_reasoning_effort =
            match J.find "reasoning_effort" j with
            | None | Some J.Null -> Ok None
            | Some v ->
                Result.map
                  (fun effort -> Some (Some effort))
                  (reasoning_effort_of_json v)
          in
          let* cmm_developer_instructions =
            match J.find "developer_instructions" j with
            | None | Some J.Null -> Ok None
            | Some (J.String instructions) -> Ok (Some (Some instructions))
            | Some _ ->
                Error
                  "invalid type for `developer_instructions`, expected \
                   a string"
          in
          Ok
            { cmm_name; cmm_mode; cmm_model; cmm_reasoning_effort;
              cmm_developer_instructions })
  | _ -> Error "invalid type for `collaboration_mode_mask`, expected a struct"
