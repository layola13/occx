(* Typed mode-enum TOML surface (config/src/types.rs
   AgentsOverviewGrouping / SessionPickerViewMode /
   ResumeCwdMode / AuthCredentialsStoreMode /
   OAuthCredentialsStoreMode / AuthKeyringBackendKind /
   WindowsSandboxModeToml / UriBasedFileOpener, round 73).

   These eight enums are all serde derives, but every wiring
   site used the custom string-only "unit variant" wording
   (FEnum in the field-check tables and the top-level
   validate_field arms, opt_enum in the typed extraction,
   decode_enum in Codex_config_profile_toml for ProfileTui
   and WindowsToml), so a non-string value reported the
   wrong error and a TOML datetime spelling was not an
   unknown variant.  Those sites now report the derive
   wording (FDeriveEnum / opt_derive_enum / a derive-enum
   decoder in the profile module); this module carries the
   typed serde surface that had no exact bodies: decode,
   encode, Debug, Default and as_str / Display where
   upstream defines them.

   Serde shape (all eight):
   - Externally-tagged unit variants only: a string (or a
     TOML datetime, which deserializes as its string
     spelling) naming a variant decodes; any other string
     is the unknown-variant wording listing the canonical
     spellings in declaration order; any non-string shape
     is "invalid type: ..., expected enum <Name>".
   - Rename rules: AgentsOverviewGrouping /
     SessionPickerViewMode / ResumeCwdMode /
     WindowsSandboxModeToml are rename_all = "kebab-case"
     (no variant actually contains a hyphen, so the
     spellings are the lowercase variant names);
     AuthCredentialsStoreMode / OAuthCredentialsStoreMode /
     AuthKeyringBackendKind are rename_all = "lowercase";
     UriBasedFileOpener carries per-variant renames
     (vscode / vscode-insiders / windsurf / cursor / none).
   - Defaults: AgentsOverviewGrouping::Project,
     SessionPickerViewMode::Dense,
     AuthCredentialsStoreMode::File,
     OAuthCredentialsStoreMode::Auto.  ResumeCwdMode,
     WindowsSandboxModeToml and UriBasedFileOpener derive
     no Default.  AuthKeyringBackendKind has a manual
     Default impl: Secrets on Windows, Direct elsewhere
     (cfg!(windows)); both arms are pinned here through
     the platform parameter.
   - as_str exists on AgentsOverviewGrouping,
     SessionPickerViewMode and ResumeCwdMode only;
     SessionPickerViewMode also implements Display via
     as_str.  The other five have no as_str upstream.
   - Serialize is the bare variant string; Debug is the
     derived variant name (VsCode / VsCodeInsiders /
     Opener none prints as None upstream).
   - Wiring: cli_auth_credentials_store /
     mcp_oauth_credentials_store / file_opener are
     Option<...> top-level ConfigToml fields;
     tui.session_picker_view and tui.resume_cwd are
     Option<...> with #[serde(default)],
     tui.agents_overview_grouping is a plain field with
     #[serde(default)] (absent decodes to Project);
     ProfileTui.session_picker_view is Option<...>;
     windows.sandbox is Option<WindowsSandboxModeToml>
     inside WindowsToml (typed body in
     Codex_config_profile_toml).  AuthKeyringBackendKind
     has no ConfigToml field upstream; it is consumed by
     the auth/keyring layer, so only its typed surface is
     pinned here.

   Reuse note: ococ has no config mode-enum surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module T = Codex_toml

(* ---------- AgentsOverviewGrouping ---------- *)

type agents_overview_grouping = Grouping_project | Grouping_status | Grouping_model

let default_agents_overview_grouping = Grouping_project

let agents_overview_grouping_to_string = function
  | Grouping_project -> "project"
  | Grouping_status -> "status"
  | Grouping_model -> "model"

(* AgentsOverviewGrouping::as_str *)
let agents_overview_grouping_as_str = agents_overview_grouping_to_string

let agents_overview_grouping_of_string = function
  | "project" -> Some Grouping_project
  | "status" -> Some Grouping_status
  | "model" -> Some Grouping_model
  | _ -> None

let agents_overview_grouping_debug = function
  | Grouping_project -> "Project"
  | Grouping_status -> "Status"
  | Grouping_model -> "Model"

let decode_agents_overview_grouping =
  Apps.decode_derive_enum "AgentsOverviewGrouping"
    [ "project"; "status"; "model" ] agents_overview_grouping_of_string

let encode_agents_overview_grouping v =
  T.String (agents_overview_grouping_to_string v)

(* ---------- SessionPickerViewMode ---------- *)

type session_picker_view_mode = Comfortable | Dense

let default_session_picker_view_mode = Dense

let session_picker_view_mode_to_string = function
  | Comfortable -> "comfortable"
  | Dense -> "dense"

(* SessionPickerViewMode::as_str; Display forwards to it. *)
let session_picker_view_mode_as_str = session_picker_view_mode_to_string
let session_picker_view_mode_display = session_picker_view_mode_to_string

let session_picker_view_mode_of_string = function
  | "comfortable" -> Some Comfortable
  | "dense" -> Some Dense
  | _ -> None

let session_picker_view_mode_debug = function
  | Comfortable -> "Comfortable"
  | Dense -> "Dense"

let decode_session_picker_view_mode =
  Apps.decode_derive_enum "SessionPickerViewMode" [ "comfortable"; "dense" ]
    session_picker_view_mode_of_string

let encode_session_picker_view_mode v =
  T.String (session_picker_view_mode_to_string v)

(* ---------- ResumeCwdMode ---------- *)

type resume_cwd_mode = Resume_current | Resume_session

let resume_cwd_mode_to_string = function
  | Resume_current -> "current"
  | Resume_session -> "session"

(* ResumeCwdMode::as_str *)
let resume_cwd_mode_as_str = resume_cwd_mode_to_string

let resume_cwd_mode_of_string = function
  | "current" -> Some Resume_current
  | "session" -> Some Resume_session
  | _ -> None

let resume_cwd_mode_debug = function
  | Resume_current -> "Current"
  | Resume_session -> "Session"

let decode_resume_cwd_mode =
  Apps.decode_derive_enum "ResumeCwdMode" [ "current"; "session" ]
    resume_cwd_mode_of_string

let encode_resume_cwd_mode v = T.String (resume_cwd_mode_to_string v)

(* ---------- AuthCredentialsStoreMode ---------- *)

type auth_credentials_store_mode =
  | Auth_store_file
  | Auth_store_keyring
  | Auth_store_auto
  | Auth_store_ephemeral

let default_auth_credentials_store_mode = Auth_store_file

let auth_credentials_store_mode_to_string = function
  | Auth_store_file -> "file"
  | Auth_store_keyring -> "keyring"
  | Auth_store_auto -> "auto"
  | Auth_store_ephemeral -> "ephemeral"

let auth_credentials_store_mode_of_string = function
  | "file" -> Some Auth_store_file
  | "keyring" -> Some Auth_store_keyring
  | "auto" -> Some Auth_store_auto
  | "ephemeral" -> Some Auth_store_ephemeral
  | _ -> None

let auth_credentials_store_mode_debug = function
  | Auth_store_file -> "File"
  | Auth_store_keyring -> "Keyring"
  | Auth_store_auto -> "Auto"
  | Auth_store_ephemeral -> "Ephemeral"

let decode_auth_credentials_store_mode =
  Apps.decode_derive_enum "AuthCredentialsStoreMode"
    [ "file"; "keyring"; "auto"; "ephemeral" ]
    auth_credentials_store_mode_of_string

let encode_auth_credentials_store_mode v =
  T.String (auth_credentials_store_mode_to_string v)

(* ---------- OAuthCredentialsStoreMode ---------- *)

type oauth_credentials_store_mode =
  | Oauth_store_auto
  | Oauth_store_file
  | Oauth_store_keyring
  | Oauth_store_disabled

let default_oauth_credentials_store_mode = Oauth_store_auto

let oauth_credentials_store_mode_to_string = function
  | Oauth_store_auto -> "auto"
  | Oauth_store_file -> "file"
  | Oauth_store_keyring -> "keyring"
  | Oauth_store_disabled -> "disabled"

let oauth_credentials_store_mode_of_string = function
  | "auto" -> Some Oauth_store_auto
  | "file" -> Some Oauth_store_file
  | "keyring" -> Some Oauth_store_keyring
  | "disabled" -> Some Oauth_store_disabled
  | _ -> None

let oauth_credentials_store_mode_debug = function
  | Oauth_store_auto -> "Auto"
  | Oauth_store_file -> "File"
  | Oauth_store_keyring -> "Keyring"
  | Oauth_store_disabled -> "Disabled"

let decode_oauth_credentials_store_mode =
  Apps.decode_derive_enum "OAuthCredentialsStoreMode"
    [ "auto"; "file"; "keyring"; "disabled" ]
    oauth_credentials_store_mode_of_string

let encode_oauth_credentials_store_mode v =
  T.String (oauth_credentials_store_mode_to_string v)

(* ---------- AuthKeyringBackendKind ---------- *)

type auth_keyring_backend_kind = Keyring_direct | Keyring_secrets

(* Manual Default impl upstream: Secrets on Windows
   (cfg!(windows)), Direct elsewhere. *)
let default_auth_keyring_backend_kind ~windows =
  if windows then Keyring_secrets else Keyring_direct

let auth_keyring_backend_kind_to_string = function
  | Keyring_direct -> "direct"
  | Keyring_secrets -> "secrets"

let auth_keyring_backend_kind_of_string = function
  | "direct" -> Some Keyring_direct
  | "secrets" -> Some Keyring_secrets
  | _ -> None

let auth_keyring_backend_kind_debug = function
  | Keyring_direct -> "Direct"
  | Keyring_secrets -> "Secrets"

let decode_auth_keyring_backend_kind =
  Apps.decode_derive_enum "AuthKeyringBackendKind" [ "direct"; "secrets" ]
    auth_keyring_backend_kind_of_string

let encode_auth_keyring_backend_kind v =
  T.String (auth_keyring_backend_kind_to_string v)

(* ---------- WindowsSandboxModeToml ---------- *)

type windows_sandbox_mode_toml = Sandbox_elevated | Sandbox_unelevated | Sandbox_mxc

let windows_sandbox_mode_toml_to_string = function
  | Sandbox_elevated -> "elevated"
  | Sandbox_unelevated -> "unelevated"
  | Sandbox_mxc -> "mxc"

let windows_sandbox_mode_toml_of_string = function
  | "elevated" -> Some Sandbox_elevated
  | "unelevated" -> Some Sandbox_unelevated
  | "mxc" -> Some Sandbox_mxc
  | _ -> None

let windows_sandbox_mode_toml_debug = function
  | Sandbox_elevated -> "Elevated"
  | Sandbox_unelevated -> "Unelevated"
  | Sandbox_mxc -> "Mxc"

let decode_windows_sandbox_mode_toml =
  Apps.decode_derive_enum "WindowsSandboxModeToml"
    [ "elevated"; "unelevated"; "mxc" ] windows_sandbox_mode_toml_of_string

let encode_windows_sandbox_mode_toml v =
  T.String (windows_sandbox_mode_toml_to_string v)

(* ---------- UriBasedFileOpener ---------- *)

type uri_based_file_opener =
  | Opener_vscode
  | Opener_vscode_insiders
  | Opener_windsurf
  | Opener_cursor
  | Opener_none

let uri_based_file_opener_to_string = function
  | Opener_vscode -> "vscode"
  | Opener_vscode_insiders -> "vscode-insiders"
  | Opener_windsurf -> "windsurf"
  | Opener_cursor -> "cursor"
  | Opener_none -> "none"

let uri_based_file_opener_of_string = function
  | "vscode" -> Some Opener_vscode
  | "vscode-insiders" -> Some Opener_vscode_insiders
  | "windsurf" -> Some Opener_windsurf
  | "cursor" -> Some Opener_cursor
  | "none" -> Some Opener_none
  | _ -> None

let uri_based_file_opener_debug = function
  | Opener_vscode -> "VsCode"
  | Opener_vscode_insiders -> "VsCodeInsiders"
  | Opener_windsurf -> "Windsurf"
  | Opener_cursor -> "Cursor"
  | Opener_none -> "None"

let decode_uri_based_file_opener =
  Apps.decode_derive_enum "UriBasedFileOpener"
    [ "vscode"; "vscode-insiders"; "windsurf"; "cursor"; "none" ]
    uri_based_file_opener_of_string

let encode_uri_based_file_opener v =
  T.String (uri_based_file_opener_to_string v)
