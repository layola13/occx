(* Typed requirements-enum TOML surface
   (config/src/config_requirements.rs MarketplaceAllowedSourceKind /
   WebSearchModeRequirement / WindowsSandboxImplementationToml /
   AppToolResultSourceFormat / SandboxModeRequirement,
   config/src/browser_computer_use_requirements.rs
   BrowserUseAccessApprovalLifetimeToml,
   config/src/requirements_exec_policy.rs
   RequirementsExecPolicyDecisionToml, round 78).

   These enums were only reached through the requirements
   validator's string-list / enum-field helpers in
   Codex_config_requirements, which mis-worded or dropped arms:
   a TOML datetime spelling was an invalid type instead of an
   unknown variant (validate_enum_field / validate_enum_list /
   unknown_variant / the origin-policy fold), validate_enum_list
   reported a later non-string element ahead of an earlier bogus
   variant (string-list pre-scan instead of serde's element
   order), an unknown AppToolResultSourceFormat was rejected
   even though upstream keeps it as Unknown(String) so a
   higher-priority rule still overrides, duplicated cluster
   fields were first-wins silent (origin policy, windows,
   marketplace allowed-source item, rules prefix rule, apps
   tool, analytics_result_source, top-level allowed_*_modes),
   and decode_requirements silently dropped bogus / ill-typed
   allowed_sandbox_modes / allowed_web_search_modes elements.
   Those sites are fixed in Codex_config_requirements; this
   module carries the typed serde surface that had no exact
   bodies, reusing the Codex_config_requirements
   sandbox_mode_requirement and Codex_config_toml_types
   web_search_mode types (no duplicate variants).

   Serde shape:
   - MarketplaceAllowedSourceKind is rename_all = "snake_case"
     (git / host_pattern / local), Deserialize only upstream:
     no Serialize, Default or Display is invented here (the
     to_string below is the serde spelling only).  Its container
     MarketplaceAllowedSourceToml is deny_unknown_fields with
     all-Option fields (source / url / ref / host_pattern /
     path).
   - WebSearchModeRequirement is rename_all = "snake_case"
     (disabled / cached / indexed / live), Deserialize only,
     with Display as the canonical spelling, derived Ord
     (declaration order) and Hash, and From conversions to and
     from WebSearchMode in both directions.  No Default.
   - WindowsSandboxImplementationToml is rename_all =
     "kebab-case" (elevated / unelevated; single-word variants),
     Deserialize only, no Default / Display.  Its container
     field is Option<Vec<..>> allowed_sandbox_implementations.
   - AppToolResultSourceFormat has a manual Deserialize through
     String and an infallible FromStr: only
     detailed_message_search_v1 is a known variant, every other
     string (empty included) is kept verbatim as Unknown, so
     there is no unknown-variant error; a non-string is
     "invalid type: ..., expected a string".  No Serialize /
     Display / Default upstream.  Debug is derived:
     DetailedMessageSearchV1 / Unknown("..").
   - SandboxModeRequirement is Serialize + Deserialize with
     per-variant renames (read-only / workspace-write /
     danger-full-access / external-sandbox); external-sandbox
     is requirements-only (not a SandboxMode).  From<SandboxMode>
     covers the three shared variants.  PartialEq only upstream
     (no Eq / Ord / Hash / Default / Display); encode is the
     bare canonical variant string.
   - BrowserUseAccessApprovalLifetimeToml is rename_all =
     "lowercase" (turn / thread), Deserialize only, no
     Default / Display; consumed as
     Option<..> access_approval_lifetime on the origin policy.
   - RequirementsExecPolicyDecisionToml is rename_all =
     "kebab-case" (allow / prompt / prompt-user / forbidden),
     Deserialize only, no Default / Display; consumed as
     Option<..> decision on a prefix rule (absent decision is a
     to_policy error upstream, not a deserialize error).
   - The six derive enums: a string (or a TOML datetime, which
     deserializes as its string spelling) naming a variant
     decodes; any other string is the unknown-variant wording
     listing the canonical spellings in declaration order; any
     non-string shape is "invalid type: ..., expected enum
     <Name>".  Debug is the derived variant name.

   Reuse note: ococ has no requirements-enum TOML surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Req = Codex_config_requirements
module T = Codex_toml
module Ty = Codex_config_toml_types

(* ---------- MarketplaceAllowedSourceKind ---------- *)

type marketplace_allowed_source_kind =
  | Marketplace_git
  | Marketplace_host_pattern
  | Marketplace_local

let marketplace_allowed_source_kind_to_string = function
  | Marketplace_git -> "git"
  | Marketplace_host_pattern -> "host_pattern"
  | Marketplace_local -> "local"

let marketplace_allowed_source_kind_of_string = function
  | "git" -> Some Marketplace_git
  | "host_pattern" -> Some Marketplace_host_pattern
  | "local" -> Some Marketplace_local
  | _ -> None

let marketplace_allowed_source_kind_debug = function
  | Marketplace_git -> "Git"
  | Marketplace_host_pattern -> "HostPattern"
  | Marketplace_local -> "Local"

let decode_marketplace_allowed_source_kind =
  Apps.decode_derive_enum "MarketplaceAllowedSourceKind"
    [ "git"; "host_pattern"; "local" ]
    marketplace_allowed_source_kind_of_string

(* ---------- WebSearchModeRequirement ---------- *)

type web_search_mode_requirement = Ty.web_search_mode =
  | Disabled
  | Cached
  | Indexed
  | Live

let web_search_mode_requirement_to_string = Ty.web_search_mode_to_string

(* WebSearchModeRequirement Display (manual impl) *)
let web_search_mode_requirement_display =
  web_search_mode_requirement_to_string

let web_search_mode_requirement_of_string = Ty.web_search_mode_of_string

let web_search_mode_requirement_debug = function
  | Disabled -> "Disabled"
  | Cached -> "Cached"
  | Indexed -> "Indexed"
  | Live -> "Live"

(* derived Ord: declaration order *)
let web_search_mode_requirement_compare a b =
  let rank = function
    | Disabled -> 0
    | Cached -> 1
    | Indexed -> 2
    | Live -> 3
  in
  compare (rank a) (rank b)

(* From<WebSearchMode> / From<WebSearchModeRequirement> *)
let web_search_mode_requirement_of_mode (mode : Ty.web_search_mode) :
    web_search_mode_requirement =
  mode

let web_search_mode_of_requirement (mode : web_search_mode_requirement) :
    Ty.web_search_mode =
  mode

let decode_web_search_mode_requirement =
  Apps.decode_derive_enum "WebSearchModeRequirement"
    [ "disabled"; "cached"; "indexed"; "live" ]
    web_search_mode_requirement_of_string

(* ---------- WindowsSandboxImplementationToml ---------- *)

type windows_sandbox_implementation = Elevated | Unelevated

let windows_sandbox_implementation_to_string = function
  | Elevated -> "elevated"
  | Unelevated -> "unelevated"

let windows_sandbox_implementation_of_string = function
  | "elevated" -> Some Elevated
  | "unelevated" -> Some Unelevated
  | _ -> None

let windows_sandbox_implementation_debug = function
  | Elevated -> "Elevated"
  | Unelevated -> "Unelevated"

let decode_windows_sandbox_implementation =
  Apps.decode_derive_enum "WindowsSandboxImplementationToml"
    [ "elevated"; "unelevated" ] windows_sandbox_implementation_of_string

(* ---------- AppToolResultSourceFormat ---------- *)

type app_tool_result_source_format =
  | Detailed_message_search_v1
  | Unknown_format of string

(* FromStr (infallible): unknown formats are kept verbatim *)
let app_tool_result_source_format_of_string = function
  | "detailed_message_search_v1" -> Detailed_message_search_v1
  | other -> Unknown_format other

let app_tool_result_source_format_to_string = function
  | Detailed_message_search_v1 -> "detailed_message_search_v1"
  | Unknown_format other -> other

let app_tool_result_source_format_debug = function
  | Detailed_message_search_v1 -> "DetailedMessageSearchV1"
  | Unknown_format other ->
      Printf.sprintf "Unknown(%s)" (T.rust_debug_string other)

(* Manual Deserialize through String: any string decodes, a
   non-string is the String wording, never unknown-variant. *)
let decode_app_tool_result_source_format = function
  | T.String s | T.Datetime (s, _) ->
      Ok (app_tool_result_source_format_of_string s)
  | v -> Apps.invalid_type v "a string"

(* ---------- SandboxModeRequirement ---------- *)

type sandbox_mode_requirement = Req.sandbox_mode_requirement =
  | Req_read_only
  | Req_workspace_write
  | Req_danger_full_access
  | Req_external_sandbox

let sandbox_mode_requirement_to_string =
  Req.sandbox_mode_requirement_to_string

let sandbox_mode_requirement_of_string =
  Req.sandbox_mode_requirement_of_string

let sandbox_mode_requirement_debug = function
  | Req_read_only -> "ReadOnly"
  | Req_workspace_write -> "WorkspaceWrite"
  | Req_danger_full_access -> "DangerFullAccess"
  | Req_external_sandbox -> "ExternalSandbox"

(* From<SandboxMode>: external-sandbox has no SandboxMode arm *)
let sandbox_mode_requirement_of_mode = Req.sandbox_mode_requirement_of_mode

let decode_sandbox_mode_requirement =
  Apps.decode_derive_enum "SandboxModeRequirement"
    [ "read-only"; "workspace-write"; "danger-full-access"; "external-sandbox" ]
    sandbox_mode_requirement_of_string

(* the one Serialize derive in this cluster *)
let encode_sandbox_mode_requirement v =
  T.String (sandbox_mode_requirement_to_string v)

(* ---------- BrowserUseAccessApprovalLifetimeToml ---------- *)

type browser_use_access_approval_lifetime = Lifetime_turn | Lifetime_thread

let browser_use_access_approval_lifetime_to_string = function
  | Lifetime_turn -> "turn"
  | Lifetime_thread -> "thread"

let browser_use_access_approval_lifetime_of_string = function
  | "turn" -> Some Lifetime_turn
  | "thread" -> Some Lifetime_thread
  | _ -> None

let browser_use_access_approval_lifetime_debug = function
  | Lifetime_turn -> "Turn"
  | Lifetime_thread -> "Thread"

let decode_browser_use_access_approval_lifetime =
  Apps.decode_derive_enum "BrowserUseAccessApprovalLifetimeToml"
    [ "turn"; "thread" ] browser_use_access_approval_lifetime_of_string

(* ---------- RequirementsExecPolicyDecisionToml ---------- *)

type requirements_exec_policy_decision =
  | Decision_allow
  | Decision_prompt
  | Decision_prompt_user
  | Decision_forbidden

let requirements_exec_policy_decision_to_string = function
  | Decision_allow -> "allow"
  | Decision_prompt -> "prompt"
  | Decision_prompt_user -> "prompt-user"
  | Decision_forbidden -> "forbidden"

let requirements_exec_policy_decision_of_string = function
  | "allow" -> Some Decision_allow
  | "prompt" -> Some Decision_prompt
  | "prompt-user" -> Some Decision_prompt_user
  | "forbidden" -> Some Decision_forbidden
  | _ -> None

let requirements_exec_policy_decision_debug = function
  | Decision_allow -> "Allow"
  | Decision_prompt -> "Prompt"
  | Decision_prompt_user -> "PromptUser"
  | Decision_forbidden -> "Forbidden"

let decode_requirements_exec_policy_decision =
  Apps.decode_derive_enum "RequirementsExecPolicyDecisionToml"
    [ "allow"; "prompt"; "prompt-user"; "forbidden" ]
    requirements_exec_policy_decision_of_string
