(* Typed ConfigProfile / ProfileTui (config/src/profile_toml.rs,
   round 63).

   The profile table previously had only the field-name list plus
   the scalar field-check table in codex_config_toml_types, and
   that table was missing the [tools] field entirely, so a
   profile's ToolsToml sub-table was never shape-checked
   (fail-open).  ConfigProfile and ProfileTui carry no serde
   deny_unknown_fields (only schemars), so serde ignores unknown
   keys (repeated and ill-typed included), reports the first
   present-field error in document order, and rejects a
   duplicated known field before decoding its second value.
   Every field is Option (tui/windows/features also
   #[serde(default)]), so there is no missing-field arm.
   ApprovalsReviewer accepts the guardian_subagent alias for
   auto_review, but serde's unknown-variant wording lists only
   the canonical `user` or `auto_review`.  ReasoningEffort is
   open-ended: any non-empty string decodes, unknown spellings
   as Custom.  AbsolutePathBuf fields resolve against the
   deserialization base guard (supplied here as [base], with
   [home] for the "~" expansion), exactly as the loader sets
   it.  ToolsToml.web_search is the untagged bool-or-config
   input: a bool decodes to None, a table to the config, and
   anything else (including a table whose known fields are
   ill-typed) is the untagged-enum wording.  The tool
   sub-structs materialize their serde defaults
   (experimental_request_user_input.enabled = true,
   update_plan.enabled = false, image_generation.storage =
   codex_home).  FeaturesToml validation reuses the top-level
   decoder in codex_config_toml_types; the decoded value keeps
   the raw entries (its structured-field Debug/Serialize order
   stays a registered long tail).

   Reuse note: ococ has no ConfigProfile surface (registration
   only, no linking). *)

module T = Codex_toml
module Ty = Codex_config_toml_types
module Ext = Codex_config_extensions
module Home = Codex_config_home_directory

let ( let* ) = Result.bind

(* ---------- scalar decoders (serde wording) ---------- *)

let decode_string = function
  | T.String s -> Ok s
  | T.Datetime (s, _) -> Ok s
  | v -> Ext.bc_invalid v "a string"

let decode_bool = Ext.bc_bool

(* AbsolutePathBuf: PathBuf deserialize ("path string"), then
   resolve against the guard base with "~" expansion. *)
let decode_path ~base ~home = function
  | T.String s ->
      let expanded = Home.expand_home_directory ~guard_home:home s in
      if Home.is_absolute_spelling expanded then
        Ok (Home.normalize_absolute_path expanded)
      else Ok (Home.normalize_absolute_path (base ^ "/" ^ expanded))
  | v -> Ext.bc_invalid v "path string"

let decode_path_list ~base ~home = function
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest ->
            let* p = decode_path ~base ~home x in
            go (p :: acc) rest
      in
      go [] xs
  | v -> Ext.bc_invalid v "a sequence"

let decode_string_list = function
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest ->
            let* s = decode_string x in
            go (s :: acc) rest
      in
      go [] xs
  | v -> Ext.bc_invalid v "a sequence"

(* Plain serde enum: unknown-variant lists the canonical
   variants only (aliases accepted by [of_string] are not
   listed); a non-string is the unit-variant wording.
   ApprovalsReviewer is a derive enum and carries the derive
   "expected enum ApprovalsReviewer" wording instead
   (round 67); round 74 moved SandboxMode / ReasoningSummary /
   Verbosity / Personality / WebSearchMode to decode_derive_enum
   below, the remaining decode_enum callers (web-search context
   size, notes recent, image-generation storage) keep their
   wording pending their own pins. *)
let decode_enum variants of_string = function
  | T.String s -> (
      match of_string s with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf "unknown variant `%s`, expected %s" s
               (match variants with
               | [ one ] -> Printf.sprintf "`%s`" one
               | [ first; second ] ->
                   Printf.sprintf "`%s` or `%s`" first second
               | many ->
                   "one of "
                   ^ String.concat ", "
                       (List.map (Printf.sprintf "`%s`") many))))
  | _ -> Error "invalid type: unit variant, expected string only"

(* Derive enums (round 73): SessionPickerViewMode and
   WindowsSandboxModeToml carry the derive "expected enum
   <Name>" wording and accept a datetime spelling as an
   unknown variant, unlike decode_enum above. *)
let decode_derive_enum name variants of_string = function
  | T.String s | T.Datetime (s, _) -> (
      match of_string s with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf "unknown variant `%s`, expected %s" s
               (match variants with
               | [ one ] -> Printf.sprintf "`%s`" one
               | [ first; second ] ->
                   Printf.sprintf "`%s` or `%s`" first second
               | many ->
                   "one of "
                   ^ String.concat ", "
                       (List.map (Printf.sprintf "`%s`") many))))
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum %s" (T.unexpected v)
           name)

let decode_approvals_reviewer = function
  | T.String s | T.Datetime (s, _) -> (
      match Ty.approvals_reviewer_of_string s with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf
               "unknown variant `%s`, expected `user` or `auto_review`" s))
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum ApprovalsReviewer"
           (T.unexpected v))

let opt decode value =
  let* v = decode value in
  Ok (Some v)

(* ---------- nested enum / struct types ---------- *)

type session_picker_view = Comfortable | Dense

let session_picker_view_of_string = function
  | "comfortable" -> Some Comfortable
  | "dense" -> Some Dense
  | _ -> None

let session_picker_view_to_string = function
  | Comfortable -> "comfortable"
  | Dense -> "dense"

let session_picker_view_debug = function
  | Comfortable -> "Comfortable"
  | Dense -> "Dense"

type profile_tui = {
  tui_session_picker_view : session_picker_view option;
}

let default_profile_tui = { tui_session_picker_view = None }

let decode_profile_tui value =
  Ext.bc_struct "ProfileTui"
    [
      ( "session_picker_view",
        fun _acc v ->
          let* decoded =
            opt
              (decode_derive_enum "SessionPickerViewMode"
                 [ "comfortable"; "dense" ] session_picker_view_of_string)
              v
          in
          Ok { tui_session_picker_view = decoded } );
    ]
    default_profile_tui value

let profile_tui_to_value (t : profile_tui) =
  T.Table
    (Ext.bc_encode_opt "session_picker_view"
       (fun v -> T.String (session_picker_view_to_string v))
       t.tui_session_picker_view)

let profile_tui_debug (t : profile_tui) =
  Printf.sprintf "ProfileTui { session_picker_view: %s }"
    (Ext.bc_debug_opt session_picker_view_debug
       t.tui_session_picker_view)

type analytics_config = { analytics_enabled : bool option }

let default_analytics_config = { analytics_enabled = None }

let decode_analytics_config value =
  Ext.bc_struct "AnalyticsConfigToml"
    [
      ( "enabled",
        fun _acc v ->
          let* decoded = opt decode_bool v in
          Ok { analytics_enabled = decoded } );
    ]
    default_analytics_config value

let analytics_config_to_value (a : analytics_config) =
  T.Table
    (Ext.bc_encode_opt "enabled" (fun b -> T.Boolean b)
       a.analytics_enabled)

let analytics_config_debug (a : analytics_config) =
  Printf.sprintf "AnalyticsConfigToml { enabled: %s }"
    (Ext.bc_debug_opt string_of_bool a.analytics_enabled)

type windows_sandbox_mode = Elevated | Unelevated | Mxc

let windows_sandbox_mode_of_string = function
  | "elevated" -> Some Elevated
  | "unelevated" -> Some Unelevated
  | "mxc" -> Some Mxc
  | _ -> None

let windows_sandbox_mode_to_string = function
  | Elevated -> "elevated"
  | Unelevated -> "unelevated"
  | Mxc -> "mxc"

let windows_sandbox_mode_debug = function
  | Elevated -> "Elevated"
  | Unelevated -> "Unelevated"
  | Mxc -> "Mxc"

type windows_config = {
  windows_sandbox : windows_sandbox_mode option;
  windows_allow_mxc : bool option;
}

let default_windows_config =
  { windows_sandbox = None; windows_allow_mxc = None }

let decode_windows_config value =
  Ext.bc_struct "WindowsToml"
    [
      ( "sandbox",
        fun acc v ->
          let* decoded =
            opt
              (decode_derive_enum "WindowsSandboxModeToml"
                 [ "elevated"; "unelevated"; "mxc" ]
                 windows_sandbox_mode_of_string)
              v
          in
          Ok { acc with windows_sandbox = decoded } );
      ( "allow_mxc",
        fun acc v ->
          let* decoded = opt decode_bool v in
          Ok { acc with windows_allow_mxc = decoded } );
    ]
    default_windows_config value

let windows_config_to_value (w : windows_config) =
  T.Table
    (Ext.bc_encode_opt "sandbox"
       (fun v -> T.String (windows_sandbox_mode_to_string v))
       w.windows_sandbox
    @ Ext.bc_encode_opt "allow_mxc" (fun b -> T.Boolean b)
        w.windows_allow_mxc)

let windows_config_debug (w : windows_config) =
  Printf.sprintf "WindowsToml { sandbox: %s, allow_mxc: %s }"
    (Ext.bc_debug_opt windows_sandbox_mode_debug w.windows_sandbox)
    (Ext.bc_debug_opt string_of_bool w.windows_allow_mxc)

(* ---------- ToolsToml (config_toml.rs) ---------- *)

type web_search_context_size = Context_low | Context_medium | Context_high

let web_search_context_size_of_string = function
  | "low" -> Some Context_low
  | "medium" -> Some Context_medium
  | "high" -> Some Context_high
  | _ -> None

let web_search_context_size_to_string = function
  | Context_low -> "low"
  | Context_medium -> "medium"
  | Context_high -> "high"

let web_search_context_size_debug = function
  | Context_low -> "Low"
  | Context_medium -> "Medium"
  | Context_high -> "High"

type web_search_location = {
  location_country : string option;
  location_region : string option;
  location_city : string option;
  location_timezone : string option;
}

let default_web_search_location =
  {
    location_country = None;
    location_region = None;
    location_city = None;
    location_timezone = None;
  }

let decode_web_search_location value =
  let field set =
    fun acc v ->
      let* decoded = opt decode_string v in
      Ok (set acc decoded)
  in
  Ext.bc_struct "WebSearchLocation"
    [
      ("country", field (fun a v -> { a with location_country = v }));
      ("region", field (fun a v -> { a with location_region = v }));
      ("city", field (fun a v -> { a with location_city = v }));
      ("timezone", field (fun a v -> { a with location_timezone = v }));
    ]
    default_web_search_location value

let web_search_location_to_value (l : web_search_location) =
  T.Table
    (Ext.bc_encode_opt "country" (fun s -> T.String s) l.location_country
    @ Ext.bc_encode_opt "region" (fun s -> T.String s) l.location_region
    @ Ext.bc_encode_opt "city" (fun s -> T.String s) l.location_city
    @ Ext.bc_encode_opt "timezone" (fun s -> T.String s)
        l.location_timezone)

let web_search_location_debug (l : web_search_location) =
  Printf.sprintf
    "WebSearchLocation { country: %s, region: %s, city: %s, timezone: \
     %s }"
    (Ext.bc_debug_opt T.rust_debug_string l.location_country)
    (Ext.bc_debug_opt T.rust_debug_string l.location_region)
    (Ext.bc_debug_opt T.rust_debug_string l.location_city)
    (Ext.bc_debug_opt T.rust_debug_string l.location_timezone)

type web_search_tool = {
  ws_context_size : web_search_context_size option;
  ws_allowed_domains : string list option;
  ws_location : web_search_location option;
}

let default_web_search_tool =
  { ws_context_size = None; ws_allowed_domains = None; ws_location = None }

(* Untagged WebSearchToolConfigInput: bool -> None, table ->
   config; a table failing the config decode and every other
   shape is the untagged-enum wording. *)
let decode_web_search_tool value =
  match value with
  | T.Boolean _ -> Ok None
  | T.Table _ -> (
      let decoded =
        Ext.bc_struct "WebSearchToolConfig"
          [
            ( "context_size",
              fun acc v ->
                let* decoded =
                  opt
                    (decode_enum [ "low"; "medium"; "high" ]
                       web_search_context_size_of_string)
                    v
                in
                Ok { acc with ws_context_size = decoded } );
            ( "allowed_domains",
              fun acc v ->
                let* decoded = opt decode_string_list v in
                Ok { acc with ws_allowed_domains = decoded } );
            ( "location",
              fun acc v ->
                let* decoded = opt decode_web_search_location v in
                Ok { acc with ws_location = decoded } );
          ]
          default_web_search_tool value
      in
      match decoded with
      | Ok tool -> Ok (Some tool)
      | Error _ ->
          Error
            "data did not match any variant of untagged enum \
             WebSearchToolConfigInput")
  | _ ->
      Error
        "data did not match any variant of untagged enum \
         WebSearchToolConfigInput"

let web_search_tool_to_value (tool : web_search_tool) =
  T.Table
    (Ext.bc_encode_opt "context_size"
       (fun v -> T.String (web_search_context_size_to_string v))
       tool.ws_context_size
    @ Ext.bc_encode_opt "allowed_domains"
        (fun xs -> T.Array (List.map (fun s -> T.String s) xs))
        tool.ws_allowed_domains
    @ Ext.bc_encode_opt "location" web_search_location_to_value
        tool.ws_location)

let web_search_tool_debug (tool : web_search_tool) =
  Printf.sprintf
    "WebSearchToolConfig { context_size: %s, allowed_domains: %s, \
     location: %s }"
    (Ext.bc_debug_opt web_search_context_size_debug tool.ws_context_size)
    (Ext.bc_debug_opt
       (fun xs ->
         "["
         ^ String.concat ", " (List.map T.rust_debug_string xs)
         ^ "]")
       tool.ws_allowed_domains)
    (Ext.bc_debug_opt web_search_location_debug tool.ws_location)

type image_generation_storage = Storage_codex_home | Storage_workspace

let image_generation_storage_of_string = function
  | "codex_home" -> Some Storage_codex_home
  | "workspace" -> Some Storage_workspace
  | _ -> None

let image_generation_storage_to_string = function
  | Storage_codex_home -> "codex_home"
  | Storage_workspace -> "workspace"

let image_generation_storage_debug = function
  | Storage_codex_home -> "CodexHome"
  | Storage_workspace -> "Workspace"

type recent_notes = Recent_none | Recent_names | Recent_content

let recent_notes_of_string = function
  | "none" -> Some Recent_none
  | "names" -> Some Recent_names
  | "content" -> Some Recent_content
  | _ -> None

let recent_notes_to_string = function
  | Recent_none -> "none"
  | Recent_names -> "names"
  | Recent_content -> "content"

let recent_notes_debug = function
  | Recent_none -> "None"
  | Recent_names -> "Names"
  | Recent_content -> "Content"

type notes_tool = {
  notes_enabled : bool option;
  notes_recent : recent_notes option;
}

let default_notes_tool = { notes_enabled = None; notes_recent = None }

let decode_notes_tool value =
  Ext.bc_struct "NotesToolConfig"
    [
      ( "enabled",
        fun acc v ->
          let* decoded = opt decode_bool v in
          Ok { acc with notes_enabled = decoded } );
      ( "recent",
        fun acc v ->
          let* decoded =
            opt
              (decode_enum [ "none"; "names"; "content" ]
                 recent_notes_of_string)
              v
          in
          Ok { acc with notes_recent = decoded } );
    ]
    default_notes_tool value

let notes_tool_to_value (n : notes_tool) =
  T.Table
    (Ext.bc_encode_opt "enabled" (fun b -> T.Boolean b) n.notes_enabled
    @ Ext.bc_encode_opt "recent"
        (fun v -> T.String (recent_notes_to_string v))
        n.notes_recent)

let notes_tool_debug (n : notes_tool) =
  Printf.sprintf "NotesToolConfig { enabled: %s, recent: %s }"
    (Ext.bc_debug_opt string_of_bool n.notes_enabled)
    (Ext.bc_debug_opt recent_notes_debug n.notes_recent)

type tools_config = {
  tools_web_search : web_search_tool option;
  tools_experimental_request_user_input : bool option;
  tools_update_plan : bool option;
  tools_image_generation : image_generation_storage option;
  tools_history : bool option;
  tools_notes : notes_tool option;
}

let default_tools_config =
  {
    tools_web_search = None;
    tools_experimental_request_user_input = None;
    tools_update_plan = None;
    tools_image_generation = None;
    tools_history = None;
    tools_notes = None;
  }

(* The bool-carrying sub-structs keep only their materialized
   [enabled] / [storage] value: present-but-empty decodes to
   the serde default, absent stays None at the ToolsToml
   level. *)
let decode_enabled_struct name default_enabled value =
  Ext.bc_struct name
    [
      ( "enabled",
        fun _acc v ->
          let* decoded = decode_bool v in
          Ok decoded );
    ]
    default_enabled value

let decode_image_generation value =
  Ext.bc_struct "ImageGenerationToolConfig"
    [
      ( "storage",
        fun _acc v ->
          decode_enum [ "codex_home"; "workspace" ]
            image_generation_storage_of_string v );
    ]
    Storage_codex_home value

let decode_tools_config value =
  Ext.bc_struct "ToolsToml"
    [
      ( "web_search",
        fun acc v ->
          let* decoded = decode_web_search_tool v in
          Ok { acc with tools_web_search = decoded } );
      ( "experimental_request_user_input",
        fun acc v ->
          let* decoded =
            opt
              (decode_enabled_struct "ExperimentalRequestUserInput" true)
              v
          in
          Ok { acc with tools_experimental_request_user_input = decoded } );
      ( "update_plan",
        fun acc v ->
          let* decoded =
            opt (decode_enabled_struct "UpdatePlanToolConfig" false) v
          in
          Ok { acc with tools_update_plan = decoded } );
      ( "image_generation",
        fun acc v ->
          let* decoded = opt decode_image_generation v in
          Ok { acc with tools_image_generation = decoded } );
      ( "history",
        fun acc v ->
          let* decoded = opt decode_bool v in
          Ok { acc with tools_history = decoded } );
      ( "notes",
        fun acc v ->
          let* decoded = opt decode_notes_tool v in
          Ok { acc with tools_notes = decoded } );
    ]
    default_tools_config value

let tools_config_to_value (tools : tools_config) =
  T.Table
    (Ext.bc_encode_opt "web_search" web_search_tool_to_value
       tools.tools_web_search
    @ Ext.bc_encode_opt "experimental_request_user_input"
        (fun enabled -> T.Table [ ("enabled", T.Boolean enabled) ])
        tools.tools_experimental_request_user_input
    @ Ext.bc_encode_opt "update_plan"
        (fun enabled -> T.Table [ ("enabled", T.Boolean enabled) ])
        tools.tools_update_plan
    @ Ext.bc_encode_opt "image_generation"
        (fun storage ->
          T.Table
            [
              ( "storage",
                T.String (image_generation_storage_to_string storage) );
            ])
        tools.tools_image_generation
    @ Ext.bc_encode_opt "history" (fun b -> T.Boolean b) tools.tools_history
    @ Ext.bc_encode_opt "notes" notes_tool_to_value tools.tools_notes)

let tools_config_debug (tools : tools_config) =
  Printf.sprintf
    "ToolsToml { web_search: %s, experimental_request_user_input: %s, \
     update_plan: %s, image_generation: %s, history: %s, notes: %s }"
    (Ext.bc_debug_opt web_search_tool_debug tools.tools_web_search)
    (Ext.bc_debug_opt
       (fun enabled ->
         Printf.sprintf "ExperimentalRequestUserInput { enabled: %s }"
           (string_of_bool enabled))
       tools.tools_experimental_request_user_input)
    (Ext.bc_debug_opt
       (fun enabled ->
         Printf.sprintf "UpdatePlanToolConfig { enabled: %s }"
           (string_of_bool enabled))
       tools.tools_update_plan)
    (Ext.bc_debug_opt
       (fun storage ->
         Printf.sprintf "ImageGenerationToolConfig { storage: %s }"
           (image_generation_storage_debug storage))
       tools.tools_image_generation)
    (Ext.bc_debug_opt string_of_bool tools.tools_history)
    (Ext.bc_debug_opt notes_tool_debug tools.tools_notes)

(* ---------- ConfigProfile ---------- *)

type config_profile = {
  model : string option;
  service_tier : string option;
  model_provider : string option;
  approval_policy : Ty.ask_for_approval option;
  approvals_reviewer : Ty.approvals_reviewer option;
  sandbox_mode : Ty.sandbox_mode option;
  model_reasoning_effort : Ty.reasoning_effort option;
  plan_mode_reasoning_effort : Ty.reasoning_effort option;
  model_reasoning_summary : Ty.reasoning_summary option;
  model_verbosity : Ty.verbosity option;
  model_catalog_json : string option;
  personality : Ty.personality option;
  chatgpt_base_url : string option;
  model_instructions_file : string option;
  js_repl_node_path : string option;
  js_repl_node_module_dirs : string list option;
  experimental_compact_prompt_file : string option;
  include_permissions_instructions : bool option;
  include_apps_instructions : bool option;
  include_collaboration_mode_instructions : bool option;
  include_environment_context : bool option;
  include_environment_context_time : bool option;
  experimental_use_unified_exec_tool : bool option;
  tools : tools_config option;
  web_search : Ty.web_search_mode option;
  analytics : analytics_config option;
  tui : profile_tui option;
  windows : windows_config option;
  features : (string * T.value) list option;
  oss_provider : string option;
}

let default_config_profile =
  {
    model = None;
    service_tier = None;
    model_provider = None;
    approval_policy = None;
    approvals_reviewer = None;
    sandbox_mode = None;
    model_reasoning_effort = None;
    plan_mode_reasoning_effort = None;
    model_reasoning_summary = None;
    model_verbosity = None;
    model_catalog_json = None;
    personality = None;
    chatgpt_base_url = None;
    model_instructions_file = None;
    js_repl_node_path = None;
    js_repl_node_module_dirs = None;
    experimental_compact_prompt_file = None;
    include_permissions_instructions = None;
    include_apps_instructions = None;
    include_collaboration_mode_instructions = None;
    include_environment_context = None;
    include_environment_context_time = None;
    experimental_use_unified_exec_tool = None;
    tools = None;
    web_search = None;
    analytics = None;
    tui = None;
    windows = None;
    features = None;
    oss_provider = None;
  }

let decode_approval value =
  match Ty.decode_approval_value [] value with
  | Ok policy -> Ok policy
  | Error e -> Error e.Ty.message

let decode_reasoning_effort = function
  | T.String "" -> Error "reasoning_effort must not be empty"
  | T.String s -> Ok (Ty.reasoning_effort_of_string s)
  | T.Datetime (s, _) -> Ok (Ty.reasoning_effort_of_string s)
  | v -> Ext.bc_invalid v "a string"

let decode_features value =
  match Ty.decode_features (T.Table [ ("features", value) ]) with
  | Ok _ -> (
      match value with
      | T.Table entries -> Ok entries
      | _ -> Ok [])
  | Error e -> Error e.Ty.message

let decode_config_profile ~base ~home value =
  let string_field set =
    fun acc v ->
      let* decoded = opt decode_string v in
      Ok (set acc decoded)
  in
  let bool_field set =
    fun acc v ->
      let* decoded = opt decode_bool v in
      Ok (set acc decoded)
  in
  let path_field set =
    fun acc v ->
      let* decoded = opt (decode_path ~base ~home) v in
      Ok (set acc decoded)
  in
  Ext.bc_struct "ConfigProfile"
    [
      ("model", string_field (fun a v -> { a with model = v }));
      ( "service_tier",
        string_field (fun a v -> { a with service_tier = v }) );
      ( "model_provider",
        string_field (fun a v -> { a with model_provider = v }) );
      ( "approval_policy",
        fun acc v ->
          let* decoded = opt decode_approval v in
          Ok { acc with approval_policy = decoded } );
      ( "approvals_reviewer",
        fun acc v ->
          let* decoded = opt decode_approvals_reviewer v in
          Ok { acc with approvals_reviewer = decoded } );
      ( "sandbox_mode",
        fun acc v ->
          let* decoded =
            opt
              (decode_derive_enum "SandboxMode"
                 [ "read-only"; "workspace-write"; "danger-full-access" ]
                 Ty.sandbox_mode_of_string)
              v
          in
          Ok { acc with sandbox_mode = decoded } );
      ( "model_reasoning_effort",
        fun acc v ->
          let* decoded = opt decode_reasoning_effort v in
          Ok { acc with model_reasoning_effort = decoded } );
      ( "plan_mode_reasoning_effort",
        fun acc v ->
          let* decoded = opt decode_reasoning_effort v in
          Ok { acc with plan_mode_reasoning_effort = decoded } );
      ( "model_reasoning_summary",
        fun acc v ->
          let* decoded =
            opt
              (decode_derive_enum "ReasoningSummary"
                 [ "auto"; "concise"; "detailed"; "none" ]
                 Ty.reasoning_summary_of_string)
              v
          in
          Ok { acc with model_reasoning_summary = decoded } );
      ( "model_verbosity",
        fun acc v ->
          let* decoded =
            opt
              (decode_derive_enum "Verbosity" [ "low"; "medium"; "high" ]
                 Ty.verbosity_of_string)
              v
          in
          Ok { acc with model_verbosity = decoded } );
      ( "model_catalog_json",
        path_field (fun a v -> { a with model_catalog_json = v }) );
      ( "personality",
        fun acc v ->
          let* decoded =
            opt
              (decode_derive_enum "Personality"
                 [ "none"; "friendly"; "pragmatic" ]
                 Ty.personality_of_string)
              v
          in
          Ok { acc with personality = decoded } );
      ( "chatgpt_base_url",
        string_field (fun a v -> { a with chatgpt_base_url = v }) );
      ( "model_instructions_file",
        path_field (fun a v -> { a with model_instructions_file = v }) );
      ( "js_repl_node_path",
        path_field (fun a v -> { a with js_repl_node_path = v }) );
      ( "js_repl_node_module_dirs",
        fun acc v ->
          let* decoded = opt (decode_path_list ~base ~home) v in
          Ok { acc with js_repl_node_module_dirs = decoded } );
      ( "experimental_compact_prompt_file",
        path_field (fun a v ->
            { a with experimental_compact_prompt_file = v }) );
      ( "include_permissions_instructions",
        bool_field (fun a v ->
            { a with include_permissions_instructions = v }) );
      ( "include_apps_instructions",
        bool_field (fun a v -> { a with include_apps_instructions = v }) );
      ( "include_collaboration_mode_instructions",
        bool_field (fun a v ->
            { a with include_collaboration_mode_instructions = v }) );
      ( "include_environment_context",
        bool_field (fun a v -> { a with include_environment_context = v }) );
      ( "include_environment_context_time",
        bool_field (fun a v ->
            { a with include_environment_context_time = v }) );
      ( "experimental_use_unified_exec_tool",
        bool_field (fun a v ->
            { a with experimental_use_unified_exec_tool = v }) );
      ( "tools",
        fun acc v ->
          let* decoded = opt decode_tools_config v in
          Ok { acc with tools = decoded } );
      ( "web_search",
        fun acc v ->
          let* decoded =
            opt
              (decode_derive_enum "WebSearchMode"
                 [ "disabled"; "cached"; "indexed"; "live" ]
                 Ty.web_search_mode_of_string)
              v
          in
          Ok { acc with web_search = decoded } );
      ( "analytics",
        fun acc v ->
          let* decoded = opt decode_analytics_config v in
          Ok { acc with analytics = decoded } );
      ( "tui",
        fun acc v ->
          let* decoded = opt decode_profile_tui v in
          Ok { acc with tui = decoded } );
      ( "windows",
        fun acc v ->
          let* decoded = opt decode_windows_config v in
          Ok { acc with windows = decoded } );
      ( "features",
        fun acc v ->
          let* decoded = opt decode_features v in
          Ok { acc with features = decoded } );
      ("oss_provider", string_field (fun a v -> { a with oss_provider = v }));
    ]
    default_config_profile value

(* Serialize arm: declaration order, None omitted (toml
   serializer), canonical enum spellings (the guardian_subagent
   and on-failure aliases serialize as auto_review / on-request,
   granular as the externally-tagged table). *)
let approval_to_value = function
  | Ty.Unless_trusted -> T.String "untrusted"
  | Ty.On_request -> T.String "on-request"
  | Ty.Never -> T.String "never"
  | Ty.Granular g ->
      T.Table
        [
          ( "granular",
            T.Table
              [
                ("sandbox_approval", T.Boolean g.Ty.sandbox_approval);
                ("rules", T.Boolean g.Ty.rules);
                ("skill_approval", T.Boolean g.Ty.skill_approval);
                ( "request_permissions",
                  T.Boolean g.Ty.request_permissions );
                ("mcp_elicitations", T.Boolean g.Ty.mcp_elicitations);
              ] );
        ]

let approvals_reviewer_to_string = function
  | Ty.User -> "user"
  | Ty.Auto_review -> "auto_review"

let reasoning_summary_to_string = function
  | Ty.Summary_auto -> "auto"
  | Ty.Concise -> "concise"
  | Ty.Detailed -> "detailed"
  | Ty.Summary_none -> "none"

let verbosity_to_string = function
  | Ty.Verbosity_low -> "low"
  | Ty.Verbosity_medium -> "medium"
  | Ty.Verbosity_high -> "high"

let personality_to_string = function
  | Ty.Personality_none -> "none"
  | Ty.Friendly -> "friendly"
  | Ty.Pragmatic -> "pragmatic"

let config_profile_to_value (p : config_profile) =
  let str key = Ext.bc_encode_opt key (fun s -> T.String s) in
  let boolean key = Ext.bc_encode_opt key (fun b -> T.Boolean b) in
  T.Table
    (str "model" p.model
    @ str "service_tier" p.service_tier
    @ str "model_provider" p.model_provider
    @ Ext.bc_encode_opt "approval_policy" approval_to_value
        p.approval_policy
    @ Ext.bc_encode_opt "approvals_reviewer"
        (fun v -> T.String (approvals_reviewer_to_string v))
        p.approvals_reviewer
    @ Ext.bc_encode_opt "sandbox_mode"
        (fun v -> T.String (Ty.sandbox_mode_to_string v))
        p.sandbox_mode
    @ Ext.bc_encode_opt "model_reasoning_effort"
        (fun v -> T.String (Ty.reasoning_effort_to_string v))
        p.model_reasoning_effort
    @ Ext.bc_encode_opt "plan_mode_reasoning_effort"
        (fun v -> T.String (Ty.reasoning_effort_to_string v))
        p.plan_mode_reasoning_effort
    @ Ext.bc_encode_opt "model_reasoning_summary"
        (fun v -> T.String (reasoning_summary_to_string v))
        p.model_reasoning_summary
    @ Ext.bc_encode_opt "model_verbosity"
        (fun v -> T.String (verbosity_to_string v))
        p.model_verbosity
    @ str "model_catalog_json" p.model_catalog_json
    @ Ext.bc_encode_opt "personality"
        (fun v -> T.String (personality_to_string v))
        p.personality
    @ str "chatgpt_base_url" p.chatgpt_base_url
    @ str "model_instructions_file" p.model_instructions_file
    @ str "js_repl_node_path" p.js_repl_node_path
    @ Ext.bc_encode_opt "js_repl_node_module_dirs"
        (fun xs -> T.Array (List.map (fun s -> T.String s) xs))
        p.js_repl_node_module_dirs
    @ str "experimental_compact_prompt_file"
        p.experimental_compact_prompt_file
    @ boolean "include_permissions_instructions"
        p.include_permissions_instructions
    @ boolean "include_apps_instructions" p.include_apps_instructions
    @ boolean "include_collaboration_mode_instructions"
        p.include_collaboration_mode_instructions
    @ boolean "include_environment_context" p.include_environment_context
    @ boolean "include_environment_context_time"
        p.include_environment_context_time
    @ boolean "experimental_use_unified_exec_tool"
        p.experimental_use_unified_exec_tool
    @ Ext.bc_encode_opt "tools" tools_config_to_value p.tools
    @ Ext.bc_encode_opt "web_search"
        (fun v -> T.String (Ty.web_search_mode_to_string v))
        p.web_search
    @ Ext.bc_encode_opt "analytics" analytics_config_to_value p.analytics
    @ Ext.bc_encode_opt "tui" profile_tui_to_value p.tui
    @ Ext.bc_encode_opt "windows" windows_config_to_value p.windows
    @ Ext.bc_encode_opt "features" (fun entries -> T.Table entries)
        p.features
    @ str "oss_provider" p.oss_provider)
