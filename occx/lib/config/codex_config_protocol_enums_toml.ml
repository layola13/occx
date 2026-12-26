(* Typed protocol-enum TOML surface (protocol/src/config_types.rs
   AutoCompactTokenLimitScope / ReasoningSummary / Verbosity /
   SandboxMode / ApprovalsReviewer / Personality / WebSearchMode /
   ForcedLoginMethod, round 74).

   These eight enums are all serde derives consumed by ConfigToml
   (model_auto_compact_token_limit_scope, model_reasoning_summary,
   model_verbosity, sandbox_mode, approvals_reviewer, personality,
   web_search, forced_login_method) and, except
   AutoCompactTokenLimitScope / ForcedLoginMethod, by ConfigProfile,
   but every wiring site used the custom string-only "unit variant"
   wording (FEnum in the profile / remaining field-check tables and
   the top-level validate_field arms, opt_enum in the typed
   extraction, decode_enum in Codex_config_profile_toml), so a
   non-string value reported the wrong error and a TOML datetime
   spelling was not an unknown variant.  ApprovalsReviewer was
   already derive-worded in the field tables (round 67) but its
   typed extraction still used opt_enum.  Those sites now report
   the derive wording (FDeriveEnum / opt_derive_enum /
   decode_derive_enum in the profile module); this module carries
   the typed serde surface that had no exact bodies: decode,
   encode, Debug, Default, Display and the Personality
   EnumIter/Ord and WebSearchMode::restrict_to bodies.  The types
   themselves are the Codex_config_toml_types ones (no duplicate
   variants).

   Serde shape (all eight):
   - Externally-tagged unit variants only: a string (or a TOML
     datetime, which deserializes as its string spelling) naming a
     variant decodes; any other string is the unknown-variant
     wording listing the canonical spellings in declaration order;
     any non-string shape is "invalid type: ..., expected enum
     <Name>".
   - Rename rules: AutoCompactTokenLimitScope / WebSearchMode are
     rename_all = "snake_case"; ReasoningSummary / Verbosity /
     Personality / ForcedLoginMethod are rename_all = "lowercase";
     SandboxMode is rename_all = "kebab-case" with per-variant
     renames read-only / workspace-write / danger-full-access;
     ApprovalsReviewer carries per-variant renames user /
     auto_review with alias guardian_subagent (decodes to
     AutoReview, never listed in unknown-variant wording, encodes
     back as auto_review).
   - Defaults: AutoCompactTokenLimitScope::Total,
     ReasoningSummary::Auto, Verbosity::Medium,
     SandboxMode::ReadOnly, ApprovalsReviewer::User,
     WebSearchMode::Cached.  Personality and ForcedLoginMethod
     derive no Default upstream and none is invented here.
   - Display (strum) is the canonical spelling for all eight;
     Personality also derives EnumIter (declaration order) and
     Ord (None < Friendly < Pragmatic); WebSearchMode::restrict_to
     is the min under Disabled < Cached < Indexed < Live.
   - Serialize is the bare canonical variant string; Debug is the
     derived variant name (None for Personality::None, Chatgpt /
     Api for ForcedLoginMethod).
   - Wiring: all eight are Option<...> top-level ConfigToml
     fields; sandbox_mode / approvals_reviewer /
     model_reasoning_summary / model_verbosity / personality /
     web_search are also Option<...> ConfigProfile fields (typed
     body in Codex_config_profile_toml).  TrustLevel and
     AskForApproval are deliberately not in this cluster: their
     loader / approval wording is oracle-probed ("wanted string
     or table" vs the merged unit-variant cause) and stays as is.

   Reuse note: ococ has no protocol config-enum TOML surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module T = Codex_toml
module Ty = Codex_config_toml_types

(* ---------- AutoCompactTokenLimitScope ---------- *)
type auto_compact_token_limit_scope = Ty.auto_compact_token_limit_scope =
  | Total | Body_after_prefix

let default_auto_compact_token_limit_scope = Total

let auto_compact_token_limit_scope_to_string = function
  | Total -> "total"
  | Body_after_prefix -> "body_after_prefix"

(* AutoCompactTokenLimitScope Display (strum serialize_all) *)
let auto_compact_token_limit_scope_display = auto_compact_token_limit_scope_to_string

let auto_compact_token_limit_scope_of_string = Ty.auto_compact_scope_of_string

let auto_compact_token_limit_scope_debug = function
  | Total -> "Total"
  | Body_after_prefix -> "BodyAfterPrefix"

let decode_auto_compact_token_limit_scope =
  Apps.decode_derive_enum "AutoCompactTokenLimitScope" [ "total"; "body_after_prefix" ] auto_compact_token_limit_scope_of_string

let encode_auto_compact_token_limit_scope v = T.String (auto_compact_token_limit_scope_to_string v)

(* ---------- ReasoningSummary ---------- *)
type reasoning_summary = Ty.reasoning_summary =
  | Summary_auto | Concise | Detailed | Summary_none

let default_reasoning_summary = Summary_auto

let reasoning_summary_to_string = function
  | Summary_auto -> "auto"
  | Concise -> "concise"
  | Detailed -> "detailed"
  | Summary_none -> "none"

(* ReasoningSummary Display (strum serialize_all) *)
let reasoning_summary_display = reasoning_summary_to_string

let reasoning_summary_of_string = Ty.reasoning_summary_of_string

let reasoning_summary_debug = function
  | Summary_auto -> "Auto"
  | Concise -> "Concise"
  | Detailed -> "Detailed"
  | Summary_none -> "None"

let decode_reasoning_summary =
  Apps.decode_derive_enum "ReasoningSummary" [ "auto"; "concise"; "detailed"; "none" ] reasoning_summary_of_string

let encode_reasoning_summary v = T.String (reasoning_summary_to_string v)

(* ---------- Verbosity ---------- *)
type verbosity = Ty.verbosity =
  | Verbosity_low | Verbosity_medium | Verbosity_high

let default_verbosity = Verbosity_medium

let verbosity_to_string = function
  | Verbosity_low -> "low"
  | Verbosity_medium -> "medium"
  | Verbosity_high -> "high"

(* Verbosity Display (strum serialize_all) *)
let verbosity_display = verbosity_to_string

let verbosity_of_string = Ty.verbosity_of_string

let verbosity_debug = function
  | Verbosity_low -> "Low"
  | Verbosity_medium -> "Medium"
  | Verbosity_high -> "High"

let decode_verbosity =
  Apps.decode_derive_enum "Verbosity" [ "low"; "medium"; "high" ] verbosity_of_string

let encode_verbosity v = T.String (verbosity_to_string v)

(* ---------- SandboxMode ---------- *)
type sandbox_mode = Ty.sandbox_mode =
  | Read_only | Workspace_write | Danger_full_access

let default_sandbox_mode = Read_only

let sandbox_mode_to_string = function
  | Read_only -> "read-only"
  | Workspace_write -> "workspace-write"
  | Danger_full_access -> "danger-full-access"

(* SandboxMode Display (strum serialize_all) *)
let sandbox_mode_display = sandbox_mode_to_string

let sandbox_mode_of_string = Ty.sandbox_mode_of_string

let sandbox_mode_debug = function
  | Read_only -> "ReadOnly"
  | Workspace_write -> "WorkspaceWrite"
  | Danger_full_access -> "DangerFullAccess"

let decode_sandbox_mode =
  Apps.decode_derive_enum "SandboxMode" [ "read-only"; "workspace-write"; "danger-full-access" ] sandbox_mode_of_string

let encode_sandbox_mode v = T.String (sandbox_mode_to_string v)

(* ---------- ApprovalsReviewer ---------- *)
type approvals_reviewer = Ty.approvals_reviewer =
  | User | Auto_review

let default_approvals_reviewer = User

let approvals_reviewer_to_string = function
  | User -> "user"
  | Auto_review -> "auto_review"

(* ApprovalsReviewer Display (strum serialize_all) *)
let approvals_reviewer_display = approvals_reviewer_to_string

let approvals_reviewer_of_string = Ty.approvals_reviewer_of_string

let approvals_reviewer_debug = function
  | User -> "User"
  | Auto_review -> "AutoReview"

let decode_approvals_reviewer =
  Apps.decode_derive_enum "ApprovalsReviewer" [ "user"; "auto_review" ] approvals_reviewer_of_string

let encode_approvals_reviewer v = T.String (approvals_reviewer_to_string v)

(* ---------- Personality ---------- *)
type personality = Ty.personality =
  | Personality_none | Friendly | Pragmatic

let personality_to_string = function
  | Personality_none -> "none"
  | Friendly -> "friendly"
  | Pragmatic -> "pragmatic"

(* Personality Display (strum serialize_all) *)
let personality_display = personality_to_string

let personality_of_string = Ty.personality_of_string

let personality_debug = function
  | Personality_none -> "None"
  | Friendly -> "Friendly"
  | Pragmatic -> "Pragmatic"

let decode_personality =
  Apps.decode_derive_enum "Personality" [ "none"; "friendly"; "pragmatic" ] personality_of_string

let encode_personality v = T.String (personality_to_string v)

(* ---------- WebSearchMode ---------- *)
type web_search_mode = Ty.web_search_mode =
  | Disabled | Cached | Indexed | Live

let default_web_search_mode = Cached

let web_search_mode_to_string = function
  | Disabled -> "disabled"
  | Cached -> "cached"
  | Indexed -> "indexed"
  | Live -> "live"

(* WebSearchMode Display (strum serialize_all) *)
let web_search_mode_display = web_search_mode_to_string

let web_search_mode_of_string = Ty.web_search_mode_of_string

let web_search_mode_debug = function
  | Disabled -> "Disabled"
  | Cached -> "Cached"
  | Indexed -> "Indexed"
  | Live -> "Live"

let decode_web_search_mode =
  Apps.decode_derive_enum "WebSearchMode" [ "disabled"; "cached"; "indexed"; "live" ] web_search_mode_of_string

let encode_web_search_mode v = T.String (web_search_mode_to_string v)

(* ---------- ForcedLoginMethod ---------- *)
type forced_login_method = Ty.forced_login_method =
  | Chatgpt | Api

let forced_login_method_to_string = function
  | Chatgpt -> "chatgpt"
  | Api -> "api"

(* ForcedLoginMethod Display (strum serialize_all) *)
let forced_login_method_display = forced_login_method_to_string

let forced_login_method_of_string = Ty.forced_login_method_of_string

let forced_login_method_debug = function
  | Chatgpt -> "Chatgpt"
  | Api -> "Api"

let decode_forced_login_method =
  Apps.decode_derive_enum "ForcedLoginMethod" [ "chatgpt"; "api" ] forced_login_method_of_string

let encode_forced_login_method v = T.String (forced_login_method_to_string v)

(* Personality EnumIter: declaration order. *)
let personality_iter = [ Personality_none; Friendly; Pragmatic ]

(* Personality derived Ord: declaration order. *)
let personality_compare a b =
  let rank = function
    | Personality_none -> 0
    | Friendly -> 1
    | Pragmatic -> 2
  in
  compare (rank a) (rank b)

(* WebSearchMode::restrict_to (body in Codex_config_toml_types). *)
let web_search_mode_restrict_to = Ty.web_search_restrict_to
