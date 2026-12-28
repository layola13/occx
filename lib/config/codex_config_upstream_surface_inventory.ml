(* Machine-extracted upstream surface inventory for occx config
   (second-pass breadth transcription, OCCX-023/024).

   Upstream correspondence: every .rs file under codex-rs/config,
   codex-rs/cloud-config, codex-rs/config-schema and the related
   codex-rs/model-provider-info crate at baseline 52baeae, in path
   order.  For each file: line count, test/non-test class, the occx
   module that carries its transcription, and its public surface --
   struct fields (name, Rust type verbatim, serde rename), enum
   variants (name, serde rename, payload shape), constants (name,
   type, value verbatim), type aliases and public fn names.
   Extracted mechanically (same precedent as Codex_config_toml_field_tables);
   regenerate against a new baseline rather than hand-editing rows.
   Semantic transcription lives in the named occx modules; this table
   is the checklist that proves no upstream module was skipped and
   feeds Codex_config_schema nested definitions.  Private items and
   impl-method bodies are not surface; deep behaviour for them is
   transcribed (or STUB-registered) in the semantic modules.

   Reuse note: no ococ code reused -- ococ has no equivalent upstream
   inventory; the extraction approach follows the first-pass
   Codex_config_toml_field_tables precedent. *)

type field = {
  fname : string;
  rust_type : string;
  serde_rename : string; (* "" when absent *)
  is_pub : bool;
}

type variant = {
  vname : string;
  serde_rename : string;
  payload : string; (* "" for unit variants *)
}

type item = {
  kind : string; (* struct | enum | trait | fn | const | type *)
  name : string;
  detail : string; (* serde attrs (struct/enum), rust type (const) *)
  fields : field list;
  variants : variant list;
  value : string; (* const value / type-alias RHS / tuple|unit *)
}

type upstream_module = {
  path : string; (* relative to codex-rs/ *)
  lines : int;
  is_test : bool;
  occx_module : string;
  items : item list;
}

let modules : upstream_module list =
  [
    { path = "config/examples/generate-proto.rs"; lines = 20; is_test = false;
      occx_module = "Codex_config_toml_types";
      items =
        [
        ] };
    { path = "config/src/application_requirements.rs"; lines = 74; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "ApplicationRequirementsToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "network"; rust_type = "Option<ApplicationNetworkRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "storage"; rust_type = "Option<Box<crate::ApplicationStorageRequirementsToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ApplicationNetworkRequirementsToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "domains"; rust_type = "BTreeMap<String, NetworkDomainPermissionToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "Network"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "domains"; rust_type = "BTreeMap<String, NetworkDomainPermissionToml>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/application_requirements_tests.rs"; lines = 348; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/application_storage_requirements.rs"; lines = 75; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "ApplicationStorageRequirementsToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "default_project_parent"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "projectless_workspace_root"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_empty"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_to_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "exact_requirement_for_config_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/application_storage_requirements_tests.rs"; lines = 171; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/auth_policy.rs"; lines = 62; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "ManagedAuthPolicy"; detail = "";
            fields =
              [
                { fname = "allowed_login_methods"; rust_type = "Option<Vec<ForcedLoginMethod>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_chatgpt_workspaces"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allows_login_method"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allowed_login_methods"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "effective_chatgpt_workspaces"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/bedrock_runtime_tests.rs"; lines = 49; is_test = true;
      occx_module = "Codex_config_toml_types";
      items =
        [
        ] };
    { path = "config/src/browser_computer_use_requirements.rs"; lines = 144; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "enum"; name = "AllowDenyRequirementToml"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Allow"; serde_rename = ""; payload = "" };
                { vname = "Deny"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "BrowserUseOriginPolicyToml"; detail = "rename_all = \"lowercase\"";
            fields =
              [
                { fname = "access"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "downloads"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "uploads"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "full_cdp_access"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "auto_review"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "persistent_approval"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "access_approval_lifetime"; rust_type = "Option<BrowserUseAccessApprovalLifetimeToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "BrowserUseAccessApprovalLifetimeToml"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Turn"; serde_rename = ""; payload = "" };
                { vname = "Thread"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "BrowserUseRequirementsToml"; detail = "rename_all = \"lowercase\"";
            fields =
              [
                { fname = "extension"; rust_type = "Option<BrowserUseExtensionRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "allow_webmcp"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "bypass_network_sandbox_policy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_history_access"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "disable_auto_review"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_global_persistent_approval"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "default_origin_policy"; rust_type = "Option<BrowserUseOriginPolicyToml>"; serde_rename = ""; is_pub = true };
                { fname = "origins"; rust_type = "Option<BTreeMap<String, BrowserUseOriginPolicyToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "BrowserUseExtensionRequirementsToml"; detail = "";
            fields =
              [
                { fname = "request_headers"; rust_type = "Option<Vec<RequestHeaderToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RequestHeaderToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "value"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseMacosRequirementsToml"; detail = "";
            fields =
              [
                { fname = "bundle_ids"; rust_type = "Option<BTreeMap<String, AllowDenyRequirementToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseWindowsRequirementsToml"; detail = "";
            fields =
              [
                { fname = "aumids"; rust_type = "Option<BTreeMap<String, AllowDenyRequirementToml>>"; serde_rename = ""; is_pub = true };
                { fname = "exes"; rust_type = "Option<Vec<ComputerUseWindowsExeRequirementToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseWindowsExeRequirementToml"; detail = "";
            fields =
              [
                { fname = "publisher_name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "product_name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "binary_name"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "access"; rust_type = "AllowDenyRequirementToml"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseRequirementsToml"; detail = "";
            fields =
              [
                { fname = "allow_locked_computer_use"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_persistent_approval"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "default_app_access"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "macos"; rust_type = "Option<ComputerUseMacosRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "windows"; rust_type = "Option<ComputerUseWindowsRequirementsToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_empty"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/browser_computer_use_requirements_tests.rs"; lines = 137; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/browser_use.rs"; lines = 27; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "BrowserUseConfigToml"; detail = "";
            fields =
              [
                { fname = "allow_history_access"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "default_origin_policy"; rust_type = "Option<BrowserUseOriginPolicyConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "origins"; rust_type = "Option<BTreeMap<String, BrowserUseOriginPolicyConfigToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "BrowserUseOriginPolicyConfigToml"; detail = "";
            fields =
              [
                { fname = "access"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "downloads"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "uploads"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "full_cdp_access"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/browser_use_tests.rs"; lines = 53; is_test = true;
      occx_module = "Codex_config_extensions";
      items =
        [
        ] };
    { path = "config/src/cloud_config_bundle.rs"; lines = 595; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "struct"; name = "CloudConfigBundle"; detail = "";
            fields =
              [
                { fname = "config_toml"; rust_type = "CloudConfigTomlBundle"; serde_rename = ""; is_pub = true };
                { fname = "requirements_toml"; rust_type = "CloudRequirementsTomlBundle"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigTomlBundle"; detail = "";
            fields =
              [
                { fname = "enterprise_managed"; rust_type = "Vec<CloudConfigFragment>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudRequirementsTomlBundle"; detail = "";
            fields =
              [
                { fname = "enterprise_managed"; rust_type = "Vec<CloudRequirementsFragment>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudRequirementsFragment"; detail = "";
            fields =
              [
                { fname = "id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "contents"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleLayers"; detail = "";
            fields =
              [
                { fname = "enterprise_managed_config"; rust_type = "Vec<ConfigLayerEntry>"; serde_rename = ""; is_pub = true };
                { fname = "enterprise_managed_requirements"; rust_type = "Vec<RequirementsLayerEntry>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CloudConfigBundleLoadErrorCode"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Auth"; serde_rename = ""; payload = "" };
                { vname = "Timeout"; serde_rename = ""; payload = "" };
                { vname = "RequestFailed"; serde_rename = ""; payload = "" };
                { vname = "InvalidBundle"; serde_rename = ""; payload = "" };
                { vname = "Internal"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleLoadError"; detail = "";
            fields =
              [
                { fname = "code"; rust_type = "CloudConfigBundleLoadErrorCode"; serde_rename = ""; is_pub = false };
                { fname = "message"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "status_code"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = false };
                { fname = "login_required"; rust_type = "bool"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundlePolicy"; detail = "";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "struct"; name = "CloudConfigBundlePolicyState"; detail = "";
            fields =
              [
                { fname = "revision"; rust_type = "u64"; serde_rename = ""; is_pub = false };
                { fname = "bundle"; rust_type = "Option<CloudConfigBundle>"; serde_rename = ""; is_pub = false };
                { fname = "phase"; rust_type = "CloudConfigBundlePolicyPhase"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CloudConfigBundlePolicyPhase"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Uninitialized"; serde_rename = ""; payload = "" };
                { vname = "Suspended"; serde_rename = ""; payload = "" };
                { vname = "Active"; serde_rename = ""; payload = "" };
                { vname = "Retired"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundlePolicyRevision"; detail = "";
            fields =
              [
                { fname = "revision"; rust_type = "u64"; serde_rename = ""; is_pub = false };
                { fname = "policy"; rust_type = "CloudConfigBundlePolicy"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleBinding"; detail = "";
            fields =
              [
                { fname = "revision"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = false };
                { fname = "policy"; rust_type = "CloudConfigBundlePolicy"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CloudConfigBundleBindingStatus"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Current"; serde_rename = ""; payload = "" };
                { vname = "Stale"; serde_rename = ""; payload = "" };
                { vname = "Suspended"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleBindingGuard"; detail = "";
            fields =
              [
                { fname = "_state"; rust_type = "watch::Ref<'a, CloudConfigBundlePolicyState>"; serde_rename = ""; is_pub = false };
                { fname = "status"; rust_type = "CloudConfigBundleBindingStatus"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundlePolicyChanges"; detail = "";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "enum"; name = "BundleConfigServer"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Configured"; serde_rename = ""; payload = "(crate::ConfigServer)" };
                { vname = "Resolved"; serde_rename = ""; payload = "(Arc<crate::ConfigServerResolution>)" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleSnapshot"; detail = "";
            fields =
              [
                { fname = "bundle"; rust_type = "Result<Option<CloudConfigBundle>, CloudConfigBundleLoadError>"; serde_rename = ""; is_pub = true };
                { fname = "binding"; rust_type = "Option<CloudConfigBundleBinding>"; serde_rename = ""; is_pub = true };
                { fname = "config_server"; rust_type = "Option<BundleConfigServer>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleLoader"; detail = "";
            fields =
              [
                { fname = "getter"; rust_type = "Arc<CloudConfigBundleGetter>"; serde_rename = ""; is_pub = false };
                { fname = "snapshot_getter"; rust_type = "Option<Arc<CloudConfigBundleSnapshotGetter>>"; serde_rename = ""; is_pub = false };
                { fname = "ema_policy"; rust_type = "Option<CloudConfigBundlePolicy>"; serde_rename = ""; is_pub = false };
                { fname = "config_server"; rust_type = "Option<BundleConfigServer>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_empty"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "into_layers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_bundle"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_bundle_strict_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_bundle_with_options"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "login_required"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "requires_login"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "code"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "status_code"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "observe_remote_bundle"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "publish_snapshot"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "commit_if_current"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "invalidated"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "read"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "wait_until_active"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "configured"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolution"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_getter"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_snapshot"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_ema_policy_snapshots"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_snapshot"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_config_server_resolution"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_server_resolution"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ema_policy_changes"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "retire_ema_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/cloud_config_bundle_tests.rs"; lines = 331; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "config/src/cloud_config_layers.rs"; lines = 129; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "struct"; name = "CloudConfigFragment"; detail = "";
            fields =
              [
                { fname = "id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "contents"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigFragmentSource"; detail = "";
            fields =
              [
                { fname = "id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "name"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CloudConfigLayerError"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Parse"; serde_rename = ""; payload = "{ fragment: CloudConfigFragmentSource, message: String, }" };
                { vname = "Invalid"; serde_rename = ""; payload = "{ fragment: CloudConfigFragmentSource, message: String, }" };
              ];
            value = "" };
          { kind = "fn"; name = "cloud_config_layers_from_fragments"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "cloud_config_layers_from_fragments_with_options"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/cloud_config_layers_tests.rs"; lines = 252; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "config/src/codex_home_symlink.rs"; lines = 29; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "fn"; name = "allowed_symlinked_codex_home"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/computer_use.rs"; lines = 40; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "ComputerUseConfigToml"; detail = "";
            fields =
              [
                { fname = "default_app_access"; rust_type = "Option<AllowDenyRequirementToml>"; serde_rename = ""; is_pub = true };
                { fname = "macos"; rust_type = "Option<ComputerUseMacosConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "windows"; rust_type = "Option<ComputerUseWindowsConfigToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseMacosConfigToml"; detail = "";
            fields =
              [
                { fname = "bundle_ids"; rust_type = "Option<BTreeMap<String, AllowDenyRequirementToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseWindowsConfigToml"; detail = "";
            fields =
              [
                { fname = "aumids"; rust_type = "Option<BTreeMap<String, AllowDenyRequirementToml>>"; serde_rename = ""; is_pub = true };
                { fname = "exes"; rust_type = "Option<Vec<ComputerUseWindowsExeConfigToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ComputerUseWindowsExeConfigToml"; detail = "";
            fields =
              [
                { fname = "publisher_name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "product_name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "binary_name"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "access"; rust_type = "AllowDenyRequirementToml"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/computer_use_tests.rs"; lines = 55; is_test = true;
      occx_module = "Codex_config_extensions";
      items =
        [
        ] };
    { path = "config/src/config_layer_source.rs"; lines = 162; is_test = false;
      occx_module = "Codex_config_layer_source";
      items =
        [
          { kind = "enum"; name = "ConfigLayerSource"; detail = "";
            fields = [];
            variants =
              [
                { vname = "PackagedDefaults"; serde_rename = ""; payload = "{ file: AbsolutePathBuf }" };
                { vname = "Mdm"; serde_rename = ""; payload = "{ domain: String, key: String }" };
                { vname = "System"; serde_rename = ""; payload = "{ file: AbsolutePathBuf }" };
                { vname = "EnterpriseManaged"; serde_rename = ""; payload = "{ id: String, name: String }" };
                { vname = "User"; serde_rename = ""; payload = "{ file: AbsolutePathBuf, profile: Option<String>, }" };
                { vname = "Project"; serde_rename = ""; payload = "{ dot_codex_folder: AbsolutePathBuf }" };
                { vname = "SessionFlags"; serde_rename = ""; payload = "" };
                { vname = "LegacyManagedConfigTomlFromFile"; serde_rename = ""; payload = "{ file: AbsolutePathBuf }" };
                { vname = "LegacyManagedConfigTomlFromMdm"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ConfigLayerMetadata"; detail = "";
            fields =
              [
                { fname = "name"; rust_type = "ConfigLayerSource"; serde_rename = ""; is_pub = true };
                { fname = "version"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigLayer"; detail = "";
            fields =
              [
                { fname = "name"; rust_type = "ConfigLayerSource"; serde_rename = ""; is_pub = true };
                { fname = "version"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "config"; rust_type = "JsonValue"; serde_rename = ""; is_pub = true };
                { fname = "disabled_reason"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "without_status_line_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allows_status_line_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "effective_values"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "precedence"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "status_line_provider_is_valid"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "format_config_layer_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/config_requirements.rs"; lines = 2986; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "enum"; name = "RequirementSource"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Unknown"; serde_rename = ""; payload = "" };
                { vname = "MdmManagedPreferences"; serde_rename = ""; payload = "{ domain: String, key: String, }" };
                { vname = "Composite"; serde_rename = ""; payload = "{ sources: Vec<RequirementSource>, }" };
                { vname = "EnterpriseManaged"; serde_rename = ""; payload = "{ id: String, name: String, }" };
                { vname = "SystemRequirementsToml"; serde_rename = ""; payload = "{ file: AbsolutePathBuf, }" };
                { vname = "LegacyManagedConfigTomlFromFile"; serde_rename = ""; payload = "{ file: AbsolutePathBuf, }" };
                { vname = "LegacyManagedConfigTomlFromMdm"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ConstrainedWithSource"; detail = "";
            fields =
              [
                { fname = "value"; rust_type = "Constrained<T>"; serde_rename = ""; is_pub = true };
                { fname = "source"; rust_type = "Option<RequirementSource>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigRequirements"; detail = "";
            fields =
              [
                { fname = "gateway_enrolled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "allowed_login_methods"; rust_type = "Option<Sourced<Vec<ForcedLoginMethod>>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_chatgpt_workspaces"; rust_type = "Option<Sourced<Vec<String>>>"; serde_rename = ""; is_pub = true };
                { fname = "cli_auth_credentials_store"; rust_type = "Option<Sourced<AuthCredentialsStoreMode>>"; serde_rename = ""; is_pub = true };
                { fname = "chatgpt_base_url"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "sqlite_home"; rust_type = "Option<Sourced<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "unsafe_enforce_sqlite_journal_mode"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "log_dir"; rust_type = "Option<Sourced<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_json"; rust_type = "Option<Sourced<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "model_provider"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_model_providers"; rust_type = "Option<Sourced<Vec<String>>>"; serde_rename = ""; is_pub = true };
                { fname = "model_providers"; rust_type = "Option<Sourced<HashMap<String, ModelProviderInfo>>>"; serde_rename = ""; is_pub = true };
                { fname = "check_for_update_on_startup"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_login_shell"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "feedback"; rust_type = "Option<Sourced<FeedbackConfigToml>>"; serde_rename = ""; is_pub = true };
                { fname = "approval_policy"; rust_type = "ConstrainedWithSource<AskForApproval>"; serde_rename = ""; is_pub = true };
                { fname = "approvals_reviewer"; rust_type = "ConstrainedWithSource<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
                { fname = "auto_review_required_models"; rust_type = "Option<Sourced<BTreeSet<String>>>"; serde_rename = ""; is_pub = true };
                { fname = "permission_profile"; rust_type = "ConstrainedWithSource<PermissionProfile>"; serde_rename = ""; is_pub = true };
                { fname = "windows_sandbox_mode"; rust_type = "ConstrainedWithSource<Option<WindowsSandboxModeToml>>"; serde_rename = ""; is_pub = true };
                { fname = "web_search_mode"; rust_type = "ConstrainedWithSource<WebSearchMode>"; serde_rename = ""; is_pub = true };
                { fname = "allow_managed_hooks_only"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_appshots"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_local"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_remote_control"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "computer_use"; rust_type = "Option<Sourced<ComputerUseRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "feature_requirements"; rust_type = "Option<Sourced<FeatureRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "managed_hooks"; rust_type = "Option<ConstrainedWithSource<ManagedHooksRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_servers"; rust_type = "Option<Sourced<BTreeMap<String, McpServerRequirement>>>"; serde_rename = ""; is_pub = true };
                { fname = "plugins"; rust_type = "Option<Sourced<BTreeMap<String, PluginRequirementsToml>>>"; serde_rename = ""; is_pub = true };
                { fname = "marketplaces"; rust_type = "Option<Sourced<MarketplaceRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "otel"; rust_type = "Option<Box<Sourced<OtelRequirementsToml>>>"; serde_rename = ""; is_pub = true };
                { fname = "exec_policy"; rust_type = "Option<Sourced<RequirementsExecPolicy>>"; serde_rename = ""; is_pub = true };
                { fname = "enforce_residency"; rust_type = "ConstrainedWithSource<Option<ResidencyRequirement>>"; serde_rename = ""; is_pub = true };
                { fname = "network"; rust_type = "Option<Sourced<NetworkConstraints>>"; serde_rename = ""; is_pub = true };
                { fname = "application"; rust_type = "Option<Sourced<ApplicationRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "workload_grants"; rust_type = "Option<Sourced<Arc<serde_json::Value>>>"; serde_rename = ""; is_pub = true };
                { fname = "filesystem"; rust_type = "Option<Sourced<FilesystemConstraints>>"; serde_rename = ""; is_pub = true };
                { fname = "additional_developer_instructions"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "guardian_policy_config_source"; rust_type = "Option<RequirementSource>"; serde_rename = ""; is_pub = true };
                { fname = "guardian_extra_policy_source"; rust_type = "Option<RequirementSource>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "MarketplaceRequirementsToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "restrict_to_allowed_sources"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_sources"; rust_type = "BTreeMap<String, MarketplaceAllowedSourceToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "MarketplaceAllowedSourceToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "source"; rust_type = "Option<MarketplaceAllowedSourceKind>"; serde_rename = ""; is_pub = true };
                { fname = "url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "ref_name"; rust_type = "Option<String>"; serde_rename = "ref"; is_pub = true };
                { fname = "host_pattern"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "path"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "MarketplaceAllowedSourceKind"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Git"; serde_rename = ""; payload = "" };
                { vname = "HostPattern"; serde_rename = ""; payload = "" };
                { vname = "Local"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkDomainPermissionsToml"; detail = "";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, NetworkDomainPermissionToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "NetworkDomainPermissionToml"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Allow"; serde_rename = ""; payload = "" };
                { vname = "Deny"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkUnixSocketPermissionsToml"; detail = "";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, NetworkUnixSocketPermissionToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "NetworkUnixSocketPermissionToml"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Allow"; serde_rename = ""; payload = "" };
                { vname = "Deny"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkRequirementsToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "http_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "socks_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "allow_upstream_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "transparent_tcp"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dangerously_allow_non_loopback_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dangerously_allow_all_unix_sockets"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "domains"; rust_type = "Option<NetworkDomainPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "review_domains"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "managed_allowed_domains_only"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "unix_sockets"; rust_type = "Option<NetworkUnixSocketPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "allow_local_binding"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "header_injections"; rust_type = "Option<Vec<NetworkHeaderInjectionToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NetworkHeaderInjectionToml"; detail = "";
            fields =
              [
                { fname = "host"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "methods"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "path_prefixes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "headers"; rust_type = "BTreeMap<String, String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RawNetworkRequirementsToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "http_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = false };
                { fname = "socks_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = false };
                { fname = "allow_upstream_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "transparent_tcp"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "dangerously_allow_non_loopback_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "dangerously_allow_all_unix_sockets"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "domains"; rust_type = "Option<NetworkDomainPermissionsToml>"; serde_rename = ""; is_pub = false };
                { fname = "review_domains"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "allowed_domains"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "managed_allowed_domains_only"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "denied_domains"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "unix_sockets"; rust_type = "Option<NetworkUnixSocketPermissionsToml>"; serde_rename = ""; is_pub = false };
                { fname = "allow_unix_sockets"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "allow_local_binding"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "header_injections"; rust_type = "Option<Vec<NetworkHeaderInjectionToml>>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NetworkConstraints"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "http_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "socks_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "allow_upstream_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "transparent_tcp"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dangerously_allow_non_loopback_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dangerously_allow_all_unix_sockets"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "domains"; rust_type = "Option<NetworkDomainPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "review_domains"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "managed_allowed_domains_only"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "unix_sockets"; rust_type = "Option<NetworkUnixSocketPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "allow_local_binding"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "header_injections"; rust_type = "Option<Vec<NetworkHeaderInjectionToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FilesystemRequirementsToml"; detail = "";
            fields =
              [
                { fname = "deny_read"; rust_type = "Option<Vec<FilesystemDenyReadPattern>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RawFilesystemRequirementsToml"; detail = "";
            fields =
              [
                { fname = "deny_read"; rust_type = "Option<Vec<FilesystemDenyReadPattern>>"; serde_rename = ""; is_pub = false };
                { fname = "description"; rust_type = "Option<serde::de::IgnoredAny>"; serde_rename = ""; is_pub = false };
                { fname = "extends"; rust_type = "Option<serde::de::IgnoredAny>"; serde_rename = ""; is_pub = false };
                { fname = "workspace_roots"; rust_type = "Option<serde::de::IgnoredAny>"; serde_rename = ""; is_pub = false };
                { fname = "filesystem"; rust_type = "Option<serde::de::IgnoredAny>"; serde_rename = ""; is_pub = false };
                { fname = "network"; rust_type = "Option<serde::de::IgnoredAny>"; serde_rename = ""; is_pub = false };
                { fname = "credentials"; rust_type = "Option<serde::de::IgnoredAny>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PermissionsRequirementsToml"; detail = "";
            fields =
              [
                { fname = "filesystem"; rust_type = "Option<FilesystemRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "network"; rust_type = "Option<Box<NetworkRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "credentials"; rust_type = "Option<CredentialPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "profiles"; rust_type = "BTreeMap<String, PermissionProfileToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FilesystemConstraints"; detail = "";
            fields =
              [
                { fname = "deny_read"; rust_type = "Vec<FilesystemDenyReadPattern>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FilesystemDenyReadPattern"; detail = "transparent";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "enum"; name = "WebSearchModeRequirement"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Disabled"; serde_rename = ""; payload = "" };
                { vname = "Cached"; serde_rename = ""; payload = "" };
                { vname = "Indexed"; serde_rename = ""; payload = "" };
                { vname = "Live"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "WindowsRequirementsToml"; detail = "";
            fields =
              [
                { fname = "allowed_sandbox_implementations"; rust_type = "Option<Vec<WindowsSandboxImplementationToml>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_mxc"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "require_mxc"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "WindowsSandboxImplementationToml"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Elevated"; serde_rename = ""; payload = "" };
                { vname = "Unelevated"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "FeatureRequirementsToml"; detail = "from = \"FeatureRequirementsInput\"";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, bool>"; serde_rename = ""; is_pub = true };
                { fname = "runtime_auth_mode"; rust_type = "Option<RuntimeAuthMode>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FeatureRequirementsInput"; detail = "";
            fields =
              [
                { fname = "runtime_agent_instances"; rust_type = "Option<FeatureToml<RuntimeAgentInstancesConfigToml>>"; serde_rename = ""; is_pub = false };
                { fname = "entries"; rust_type = "BTreeMap<String, bool>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppToolRequirementToml"; detail = "";
            fields =
              [
                { fname = "approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
                { fname = "analytics_result_source"; rust_type = "Option<AppToolResultSourceRequirementToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppToolResultSourceRequirementToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "format"; rust_type = "AppToolResultSourceFormat"; serde_rename = ""; is_pub = true };
                { fname = "source_type"; rust_type = "String"; serde_rename = "type"; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "AppToolResultSourceFormat"; detail = "rename = \"type\"";
            fields = [];
            variants =
              [
                { vname = "DetailedMessageSearchV1"; serde_rename = ""; payload = "" };
                { vname = "Unknown"; serde_rename = ""; payload = "(String)" };
              ];
            value = "" };
          { kind = "struct"; name = "AppToolsRequirementsToml"; detail = "";
            fields =
              [
                { fname = "tools"; rust_type = "BTreeMap<String, AppToolRequirementToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppRequirementToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "Option<AppToolsRequirementsToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppsRequirementsToml"; detail = "";
            fields =
              [
                { fname = "apps"; rust_type = "BTreeMap<String, AppRequirementToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigRequirementsToml"; detail = "";
            fields =
              [
                { fname = "gateway"; rust_type = "Option<Box<crate::GatewayRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "config_server"; rust_type = "Option<crate::ConfigServer>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_login_methods"; rust_type = "Option<Vec<ForcedLoginMethod>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_chatgpt_workspaces"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "cli_auth_credentials_store"; rust_type = "Option<AuthCredentialsStoreMode>"; serde_rename = ""; is_pub = true };
                { fname = "chatgpt_base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "sqlite_home"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "unsafe_enforce_sqlite_journal_mode"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_dir"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_json"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "model_provider"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_model_providers"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "model_providers"; rust_type = "Option<HashMap<String, ModelProviderInfo>>"; serde_rename = ""; is_pub = true };
                { fname = "check_for_update_on_startup"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_login_shell"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "feedback"; rust_type = "Option<FeedbackConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_approval_policies"; rust_type = "Option<Vec<AskForApproval>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_approvals_reviewers"; rust_type = "Option<Vec<ApprovalsReviewer>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_sandbox_modes"; rust_type = "Option<Vec<SandboxModeRequirement>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_permission_profiles"; rust_type = "Option<BTreeMap<String, bool>>"; serde_rename = ""; is_pub = true };
                { fname = "default_permissions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "remote_sandbox_config"; rust_type = "Option<Vec<RemoteSandboxConfigToml>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_web_search_modes"; rust_type = "Option<Vec<WebSearchModeRequirement>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_managed_hooks_only"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_browser_and_computer_use"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_appshots"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_local"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_remote_control"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "computer_use"; rust_type = "Option<ComputerUseRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "browser_use"; rust_type = "Option<BrowserUseRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "in_app_browser"; rust_type = "Option<InAppBrowserRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "windows"; rust_type = "Option<WindowsRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "feature_requirements"; rust_type = "Option<FeatureRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "hooks"; rust_type = "Option<ManagedHooksRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_servers"; rust_type = "Option<BTreeMap<String, McpServerRequirement>>"; serde_rename = "features"; is_pub = true };
                { fname = "plugins"; rust_type = "Option<BTreeMap<String, PluginRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "workspace_announcements"; rust_type = "Option<Vec<WorkspaceAnnouncementToml>>"; serde_rename = ""; is_pub = true };
                { fname = "marketplaces"; rust_type = "Option<MarketplaceRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "otel"; rust_type = "Option<Box<OtelRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "apps"; rust_type = "Option<AppsRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "rules"; rust_type = "Option<RequirementsExecPolicyToml>"; serde_rename = ""; is_pub = true };
                { fname = "enforce_residency"; rust_type = "Option<ResidencyRequirement>"; serde_rename = ""; is_pub = true };
                { fname = "network"; rust_type = "Option<NetworkRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "application"; rust_type = "Option<ApplicationRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "workload_grants"; rust_type = "Option<Arc<serde_json::Value>>"; serde_rename = "network_proxy"; is_pub = true };
                { fname = "permissions"; rust_type = "Option<PermissionsRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "auto_review"; rust_type = "Option<AutoReviewRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "models"; rust_type = "Option<ModelsRequirementsToml>"; serde_rename = ""; is_pub = true };
                { fname = "additional_developer_instructions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "guardian_policy_config"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "guardian_extra_policy"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "OtelRequirementsToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "headers_helper"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "headers_helper_refresh_interval_ms"; rust_type = "Option<NonZeroU64>"; serde_rename = ""; is_pub = true };
                { fname = "managed_helper_targets"; rust_type = "OtelHeadersHelperTargets"; serde_rename = ""; is_pub = false };
                { fname = "tool_result"; rust_type = "Option<ToolResultLogConfig>"; serde_rename = ""; is_pub = true };
                { fname = "log_sse_deltas"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_user_prompt"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_agent_responses"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_guardian_assessments"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "environment"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "exporter"; rust_type = "Option<OtelExporterKind>"; serde_rename = ""; is_pub = true };
                { fname = "trace_exporter"; rust_type = "Option<OtelExporterKind>"; serde_rename = ""; is_pub = true };
                { fname = "metrics_exporter"; rust_type = "Option<OtelExporterKind>"; serde_rename = ""; is_pub = true };
                { fname = "span_attributes"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "resource_attributes"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "tracestate"; rust_type = "Option<BTreeMap<String, BTreeMap<String, String>>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "OtelHeadersHelperTargets"; detail = "";
            fields =
              [
                { fname = "logs"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "traces"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "metrics"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AutoReviewRequirementsToml"; detail = "";
            fields =
              [
                { fname = "required_on_models"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "ignore_rules"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ModelsRequirementsToml"; detail = "";
            fields =
              [
                { fname = "new_thread"; rust_type = "Option<NewThreadModelDefaultsToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NewThreadModelDefaultsToml"; detail = "";
            fields =
              [
                { fname = "model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; serde_rename = ""; is_pub = true };
                { fname = "service_tier"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RemoteSandboxConfigToml"; detail = "";
            fields =
              [
                { fname = "hostname_patterns"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_sandbox_modes"; rust_type = "Vec<SandboxModeRequirement>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "Sourced"; detail = "";
            fields =
              [
                { fname = "value"; rust_type = "T"; serde_rename = ""; is_pub = true };
                { fname = "source"; rust_type = "RequirementSource"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigRequirementsWithSources"; detail = "";
            fields =
              [
                { fname = "gateway_enrolled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "config_server"; rust_type = "Option<Sourced<crate::ConfigServer>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_login_methods"; rust_type = "Option<Sourced<Vec<ForcedLoginMethod>>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_chatgpt_workspaces"; rust_type = "Option<Sourced<Vec<String>>>"; serde_rename = ""; is_pub = true };
                { fname = "cli_auth_credentials_store"; rust_type = "Option<Sourced<AuthCredentialsStoreMode>>"; serde_rename = ""; is_pub = true };
                { fname = "chatgpt_base_url"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "sqlite_home"; rust_type = "Option<Sourced<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "unsafe_enforce_sqlite_journal_mode"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "log_dir"; rust_type = "Option<Sourced<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_json"; rust_type = "Option<Sourced<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "model_provider"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_model_providers"; rust_type = "Option<Sourced<Vec<String>>>"; serde_rename = ""; is_pub = true };
                { fname = "model_providers"; rust_type = "Option<Sourced<HashMap<String, ModelProviderInfo>>>"; serde_rename = ""; is_pub = true };
                { fname = "check_for_update_on_startup"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_login_shell"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "feedback"; rust_type = "Option<Sourced<FeedbackConfigToml>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_approval_policies"; rust_type = "Option<Sourced<Vec<AskForApproval>>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_approvals_reviewers"; rust_type = "Option<Sourced<Vec<ApprovalsReviewer>>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_sandbox_modes"; rust_type = "Option<Sourced<Vec<SandboxModeRequirement>>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_permission_profiles"; rust_type = "Option<Sourced<BTreeMap<String, bool>>>"; serde_rename = ""; is_pub = true };
                { fname = "default_permissions"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "allowed_web_search_modes"; rust_type = "Option<Sourced<Vec<WebSearchModeRequirement>>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_managed_hooks_only"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_browser_and_computer_use"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_appshots"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_local"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "allow_remote_control"; rust_type = "Option<Sourced<bool>>"; serde_rename = ""; is_pub = true };
                { fname = "computer_use"; rust_type = "Option<Sourced<ComputerUseRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "browser_use"; rust_type = "Option<Sourced<BrowserUseRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "in_app_browser"; rust_type = "Option<Sourced<InAppBrowserRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "windows"; rust_type = "Option<Sourced<WindowsRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "feature_requirements"; rust_type = "Option<Sourced<FeatureRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "hooks"; rust_type = "Option<Sourced<ManagedHooksRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_servers"; rust_type = "Option<Sourced<BTreeMap<String, McpServerRequirement>>>"; serde_rename = ""; is_pub = true };
                { fname = "plugins"; rust_type = "Option<Sourced<BTreeMap<String, PluginRequirementsToml>>>"; serde_rename = ""; is_pub = true };
                { fname = "workspace_announcements"; rust_type = "Option<Sourced<Vec<WorkspaceAnnouncementToml>>>"; serde_rename = ""; is_pub = true };
                { fname = "marketplaces"; rust_type = "Option<Sourced<MarketplaceRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "otel"; rust_type = "Option<Box<Sourced<OtelRequirementsToml>>>"; serde_rename = ""; is_pub = true };
                { fname = "apps"; rust_type = "Option<Sourced<AppsRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "rules"; rust_type = "Option<Sourced<RequirementsExecPolicyToml>>"; serde_rename = ""; is_pub = true };
                { fname = "enforce_residency"; rust_type = "Option<Sourced<ResidencyRequirement>>"; serde_rename = ""; is_pub = true };
                { fname = "network"; rust_type = "Option<Sourced<NetworkRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "application"; rust_type = "Option<Sourced<ApplicationRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "workload_grants"; rust_type = "Option<Sourced<Arc<serde_json::Value>>>"; serde_rename = ""; is_pub = true };
                { fname = "permissions"; rust_type = "Option<Sourced<PermissionsRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "permissions_network"; rust_type = "Option<Box<Sourced<NetworkRequirementsToml>>>"; serde_rename = ""; is_pub = true };
                { fname = "auto_review"; rust_type = "Option<Sourced<AutoReviewRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "models"; rust_type = "Option<Sourced<ModelsRequirementsToml>>"; serde_rename = ""; is_pub = true };
                { fname = "additional_developer_instructions"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "guardian_policy_config"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
                { fname = "guardian_extra_policy"; rust_type = "Option<Sourced<String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "SandboxModeRequirement"; detail = "";
            fields = [];
            variants =
              [
                { vname = "ReadOnly"; serde_rename = "read-only"; payload = "" };
                { vname = "WorkspaceWrite"; serde_rename = "workspace-write"; payload = "" };
                { vname = "DangerFullAccess"; serde_rename = "danger-full-access"; payload = "" };
                { vname = "ExternalSandbox"; serde_rename = "external-sandbox"; payload = "" };
              ];
            value = "" };
          { kind = "fn"; name = "composite"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "local_allowed"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "auto_review_required_for_model"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_auth_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "exec_policy_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_empty"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allowed_domains"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "denied_domains"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "canonical_pattern"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "pattern_identity"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allow_unix_sockets"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_domain_patterns"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "describes_same_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "credential_files_for_profile"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "constrain_credentials"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "take_network"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "as_str"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "contains_glob"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_input"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_app_requirements_descending"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "headers_helper_targets"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_network_spelling"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_unset_fields"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "into_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "for_allowlist"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "clear_network"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "requires_remote_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_remote_sandbox_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_exact_to_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "exact_requirement_for_config_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_otel_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_otel_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "sandbox_mode_requirement_for_permission_profile"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/config_requirements_tests.rs"; lines = 1879; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/config_server.rs"; lines = 127; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "enum"; name = "ConfigServerOAuth"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Explicit"; serde_rename = ""; payload = "(OAuthSessionConfig)" };
                { vname = "Discover"; serde_rename = ""; payload = "(OAuthDiscoveryOverrides)" };
              ];
            value = "" };
          { kind = "struct"; name = "OAuthDiscoveryOverrides"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "client_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "scopes"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "resource"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "redirect_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "device_authorization_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigServer"; detail = "try_from = \"ConfigServerInput\"";
            fields =
              [
                { fname = "base_url"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "oauth"; rust_type = "Option<Box<ConfigServerOAuth>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigServerResolution"; detail = "";
            fields =
              [
                { fname = "outbound_proxy_policy"; rust_type = "codex_http_client::OutboundProxyPolicy"; serde_rename = ""; is_pub = true };
                { fname = "system_proxy_fallback"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "configured"; rust_type = "ConfigServer"; serde_rename = ""; is_pub = true };
                { fname = "resolved"; rust_type = "ConfigServer"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigServerInput"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "base_url"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "oauth"; rust_type = "Option<Box<ConfigServerOAuth>>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "explicit_oauth"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validated_base_url"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/config_toml.rs"; lines = 1280; is_test = false;
      occx_module = "Codex_config_toml_types";
      items =
        [
          { kind = "enum"; name = "ForcedChatgptWorkspaceIds"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Single"; serde_rename = ""; payload = "(String)" };
                { vname = "Multiple"; serde_rename = ""; payload = "(Vec<String>)" };
              ];
            value = "" };
          { kind = "enum"; name = "Repr"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Single"; serde_rename = ""; payload = "(String)" };
                { vname = "Multiple"; serde_rename = ""; payload = "(Vec<String>)" };
              ];
            value = "" };
          { kind = "struct"; name = "OrchestratorToml"; detail = "";
            fields =
              [
                { fname = "skills"; rust_type = "Option<FeatureToggleToml>"; serde_rename = ""; is_pub = true };
                { fname = "mcp"; rust_type = "Option<FeatureToggleToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudToml"; detail = "";
            fields =
              [
                { fname = "skills"; rust_type = "Option<FeatureToggleToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FeatureToggleToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RolloutTraceToml"; detail = "";
            fields =
              [
                { fname = "max_payload_bytes"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "max_bytes"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigToml"; detail = "";
            fields =
              [
                { fname = "model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "daybreak"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "review_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_provider"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_context_window"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "model_auto_compact_token_limit"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "model_auto_compact_token_limit_scope"; rust_type = "Option<AutoCompactTokenLimitScope>"; serde_rename = ""; is_pub = true };
                { fname = "model_post_turn_compact_threshold_percent"; rust_type = "Option<u8>"; serde_rename = ""; is_pub = true };
                { fname = "approval_policy"; rust_type = "Option<AskForApproval>"; serde_rename = ""; is_pub = true };
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
                { fname = "auto_review"; rust_type = "Option<AutoReviewToml>"; serde_rename = ""; is_pub = true };
                { fname = "browser_use"; rust_type = "Option<BrowserUseConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "computer_use"; rust_type = "Option<ComputerUseConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "shell_environment_policy"; rust_type = "ShellEnvironmentPolicyToml"; serde_rename = ""; is_pub = true };
                { fname = "allow_login_shell"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "sandbox_mode"; rust_type = "Option<SandboxMode>"; serde_rename = ""; is_pub = true };
                { fname = "allow_symlinked_codex_home"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "sandbox_workspace_write"; rust_type = "Option<SandboxWorkspaceWrite>"; serde_rename = ""; is_pub = true };
                { fname = "default_permissions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "permissions"; rust_type = "Option<PermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "notify"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "instructions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "developer_instructions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "include_permissions_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_apps_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_collaboration_mode_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_environment_context"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_environment_context_time"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "model_instructions_file"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "compact_prompt"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "forced_chatgpt_workspace_id"; rust_type = "Option<ForcedChatgptWorkspaceIds>"; serde_rename = ""; is_pub = true };
                { fname = "forced_login_method"; rust_type = "Option<ForcedLoginMethod>"; serde_rename = ""; is_pub = true };
                { fname = "cli_auth_credentials_store"; rust_type = "Option<AuthCredentialsStoreMode>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_servers"; rust_type = "HashMap<String, McpServerConfig>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_enterprise_managed_auth"; rust_type = "Option<McpEnterpriseManagedAuthConfig>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_oauth_credentials_store"; rust_type = "Option<OAuthCredentialsStoreMode>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_oauth_callback_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_oauth_callback_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_optional_startup_grace_ms"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "model_providers"; rust_type = "HashMap<String, ModelProviderInfo>"; serde_rename = ""; is_pub = true };
                { fname = "project_doc_max_bytes"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "project_doc_fallback_filenames"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "tool_output_token_limit"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "background_terminal_max_timeout"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "thread_unload_delay_secs"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "js_repl_node_path"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "js_repl_node_module_dirs"; rust_type = "Option<Vec<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "profile"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "profiles"; rust_type = "HashMap<String, ConfigProfile>"; serde_rename = ""; is_pub = true };
                { fname = "history"; rust_type = "Option<History>"; serde_rename = ""; is_pub = true };
                { fname = "rollout_trace"; rust_type = "Option<RolloutTraceToml>"; serde_rename = ""; is_pub = true };
                { fname = "sqlite_home"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "log_dir"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "file_opener"; rust_type = "Option<UriBasedFileOpener>"; serde_rename = ""; is_pub = true };
                { fname = "tui"; rust_type = "Option<Tui>"; serde_rename = ""; is_pub = true };
                { fname = "hide_agent_reasoning"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "show_raw_agent_reasoning"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "model_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; serde_rename = ""; is_pub = true };
                { fname = "plan_mode_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; serde_rename = ""; is_pub = true };
                { fname = "model_reasoning_summary"; rust_type = "Option<ReasoningSummary>"; serde_rename = ""; is_pub = true };
                { fname = "model_verbosity"; rust_type = "Option<Verbosity>"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_json"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "personality"; rust_type = "Option<Personality>"; serde_rename = ""; is_pub = true };
                { fname = "service_tier"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "chatgpt_base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "apps_mcp_product_sku"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "responses"; rust_type = "Option<ResponsesToml>"; serde_rename = ""; is_pub = true };
                { fname = "responses_api_metadata"; rust_type = "Option<BTreeMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "orchestrator"; rust_type = "Option<OrchestratorToml>"; serde_rename = ""; is_pub = true };
                { fname = "cloud"; rust_type = "Option<CloudToml>"; serde_rename = ""; is_pub = true };
                { fname = "openai_base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "audio"; rust_type = "Option<RealtimeAudioToml>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_realtime_ws_base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_realtime_webrtc_call_base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_realtime_ws_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "realtime"; rust_type = "Option<RealtimeToml>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_realtime_ws_backend_prompt"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_realtime_ws_startup_context"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_realtime_start_instructions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_thread_store_endpoint"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_thread_store"; rust_type = "Option<ThreadStoreToml>"; serde_rename = ""; is_pub = true };
                { fname = "projects"; rust_type = "Option<HashMap<String, ProjectConfig>>"; serde_rename = ""; is_pub = true };
                { fname = "web_search"; rust_type = "Option<WebSearchMode>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "Option<ToolsToml>"; serde_rename = ""; is_pub = true };
                { fname = "tool_suggest"; rust_type = "Option<ToolSuggestConfig>"; serde_rename = ""; is_pub = true };
                { fname = "code_mode"; rust_type = "Option<CodeModeToml>"; serde_rename = ""; is_pub = true };
                { fname = "agents"; rust_type = "Option<AgentsToml>"; serde_rename = ""; is_pub = true };
                { fname = "goals"; rust_type = "Option<GoalsToml>"; serde_rename = ""; is_pub = true };
                { fname = "memories"; rust_type = "Option<MemoriesToml>"; serde_rename = ""; is_pub = true };
                { fname = "skills"; rust_type = "Option<SkillsConfig>"; serde_rename = ""; is_pub = true };
                { fname = "hooks"; rust_type = "Option<HooksToml>"; serde_rename = ""; is_pub = true };
                { fname = "plugins"; rust_type = "PluginsConfigToml"; serde_rename = ""; is_pub = true };
                { fname = "marketplaces"; rust_type = "HashMap<String, MarketplaceConfig>"; serde_rename = ""; is_pub = true };
                { fname = "features"; rust_type = "Option<FeaturesToml>"; serde_rename = ""; is_pub = true };
                { fname = "suppress_unstable_features_warning"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "ghost_snapshot"; rust_type = "Option<GhostSnapshotToml>"; serde_rename = ""; is_pub = true };
                { fname = "project_root_markers"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "check_for_update_on_startup"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "disable_paste_burst"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "analytics"; rust_type = "Option<AnalyticsConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "feedback"; rust_type = "Option<FeedbackConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "apps"; rust_type = "Option<AppsConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "desktop"; rust_type = "Option<HashMap<String, JsonValue>>"; serde_rename = ""; is_pub = true };
                { fname = "otel"; rust_type = "Option<OtelConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "windows"; rust_type = "Option<WindowsToml>"; serde_rename = ""; is_pub = true };
                { fname = "notice"; rust_type = "Option<Notice>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_compact_prompt_file"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_use_unified_exec_tool"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "oss_provider"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "ThreadStoreToml"; detail = "tag = \"type\", rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Local"; serde_rename = ""; payload = "{}" };
                { vname = "InMemory"; serde_rename = ""; payload = "{ id: String, }" };
              ];
            value = "" };
          { kind = "struct"; name = "AutoReviewToml"; detail = "";
            fields =
              [
                { fname = "timeout_ms"; rust_type = "Option<u32>"; serde_rename = ""; is_pub = true };
                { fname = "circuit_break_action"; rust_type = "Option<CircuitBreakAction>"; serde_rename = ""; is_pub = true };
                { fname = "policy"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_conversation_history_prompt"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "conversation_history_max_output_tokens"; rust_type = "Option<NonZeroUsize>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CircuitBreakAction"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Default"; serde_rename = ""; payload = "" };
                { vname = "Strict"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ProjectConfig"; detail = "";
            fields =
              [
                { fname = "trust_level"; rust_type = "Option<TrustLevel>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "MicrophoneChannels"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Single"; serde_rename = ""; payload = "(std::num::NonZeroU16)" };
                { vname = "Multiple"; serde_rename = ""; payload = "(Vec<std::num::NonZeroU16>)" };
              ];
            value = "" };
          { kind = "struct"; name = "RealtimeAudioConfig"; detail = "";
            fields =
              [
                { fname = "microphone_channel"; rust_type = "Option<MicrophoneChannels>"; serde_rename = ""; is_pub = true };
                { fname = "microphone"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "speaker"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "RealtimeWsMode"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Conversational"; serde_rename = ""; payload = "" };
                { vname = "Transcription"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "RealtimeTransport"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "WebRtc"; serde_rename = "webrtc"; payload = "" };
                { vname = "Websocket"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "RealtimeConfig"; detail = "";
            fields =
              [
                { fname = "version"; rust_type = "RealtimeWsVersion"; serde_rename = ""; is_pub = true };
                { fname = "session_type"; rust_type = "RealtimeWsMode"; serde_rename = "type"; is_pub = true };
                { fname = "transport"; rust_type = "RealtimeTransport"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RealtimeToml"; detail = "rename = \"type\"";
            fields =
              [
                { fname = "version"; rust_type = "Option<RealtimeWsVersion>"; serde_rename = ""; is_pub = true };
                { fname = "session_type"; rust_type = "Option<RealtimeWsMode>"; serde_rename = "type"; is_pub = true };
                { fname = "transport"; rust_type = "Option<RealtimeTransport>"; serde_rename = ""; is_pub = true };
                { fname = "legacy_voice"; rust_type = "Option<String>"; serde_rename = "voice"; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RealtimeAudioToml"; detail = "rename = \"voice\", skip_serializing";
            fields =
              [
                { fname = "microphone_channel"; rust_type = "Option<MicrophoneChannels>"; serde_rename = ""; is_pub = true };
                { fname = "microphone"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "speaker"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ToolsToml"; detail = "";
            fields =
              [
                { fname = "web_search"; rust_type = "Option<WebSearchToolConfig>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_request_user_input"; rust_type = "Option<ExperimentalRequestUserInput>"; serde_rename = ""; is_pub = true };
                { fname = "update_plan"; rust_type = "Option<UpdatePlanToolConfig>"; serde_rename = ""; is_pub = true };
                { fname = "image_generation"; rust_type = "Option<ImageGenerationToolConfig>"; serde_rename = ""; is_pub = true };
                { fname = "history"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "notes"; rust_type = "Option<NotesToolConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NotesToolConfig"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "recent"; rust_type = "Option<RecentNotes>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "RecentNotes"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "None"; serde_rename = ""; payload = "" };
                { vname = "Names"; serde_rename = ""; payload = "" };
                { vname = "Content"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "CodeModeToml"; detail = "";
            fields =
              [
                { fname = "heartbeat_interval_s"; rust_type = "Option<u32>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ResponsesToml"; detail = "";
            fields =
              [
                { fname = "process_mode"; rust_type = "Option<ResponseProcessMode>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "ResponseProcessMode"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Streaming"; serde_rename = ""; payload = "" };
                { vname = "AfterCompleteResponse"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ExperimentalRequestUserInput"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "UpdatePlanToolConfig"; detail = "default = \"default_true\"";
            fields =
              [
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ImageGenerationToolConfig"; detail = "default";
            fields =
              [
                { fname = "storage"; rust_type = "ImageGenerationStorage"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "ImageGenerationStorage"; detail = "default; rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "CodexHome"; serde_rename = ""; payload = "" };
                { vname = "Workspace"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "WebSearchToolConfigInput"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Enabled"; serde_rename = ""; payload = "(bool)" };
                { vname = "Config"; serde_rename = ""; payload = "(WebSearchToolConfig)" };
              ];
            value = "" };
          { kind = "struct"; name = "GoalsToml"; detail = "";
            fields =
              [
                { fname = "max_goal_token_budget"; rust_type = "Option<NonZeroU64>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AgentsToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "max_concurrent_threads_per_session"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "max_depth"; rust_type = "Option<i32>"; serde_rename = ""; is_pub = true };
                { fname = "default_subagent_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "default_subagent_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; serde_rename = ""; is_pub = true };
                { fname = "job_max_runtime_seconds"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "interrupt_message"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "roles"; rust_type = "BTreeMap<String, AgentRoleToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AgentRoleToml"; detail = "default, flatten";
            fields =
              [
                { fname = "description"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "config_file"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "nickname_candidates"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "GhostSnapshotToml"; detail = "";
            fields =
              [
                { fname = "ignore_large_untracked_files"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "ignore_large_untracked_dirs"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "disable_warnings"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "into_vec"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_trusted"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_untrusted"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "as_slice"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "effective_sandbox_mode"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "derive_permission_profile"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_active_project"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_reserved_model_provider_id"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_reserved_model_provider_ids"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_model_providers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_oss_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "DEFAULT_PROJECT_DOC_MAX_BYTES"; detail = "usize";
            fields = [];
            variants = [];
            value = "32 * 1024" };
        ] };
    { path = "config/src/config_toml_tests.rs"; lines = 332; is_test = true;
      occx_module = "Codex_config_toml_types";
      items =
        [
        ] };
    { path = "config/src/constraint.rs"; lines = 348; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "enum"; name = "ConstraintError"; detail = "";
            fields = [];
            variants =
              [
                { vname = "InvalidValue"; serde_rename = ""; payload = "{ field_name: &'static str, candidate: String, allowed: String, requirement_source: RequirementSource, }" };
                { vname = "FeatureNotAllowed"; serde_rename = ""; payload = "{ key: &'static str }" };
                { vname = "AutoReviewRequired"; serde_rename = ""; payload = "{ model: String }" };
                { vname = "EmptyField"; serde_rename = ""; payload = "{ field_name: String }" };
                { vname = "ExecPolicyParse"; serde_rename = ""; payload = "{ requirement_source: RequirementSource, reason: String, }" };
                { vname = "McpServerRequirementParse"; serde_rename = ""; payload = "{ server_name: String, requirement_source: RequirementSource, reason: String, }" };
              ];
            value = "" };
          { kind = "struct"; name = "Constrained"; detail = "";
            fields =
              [
                { fname = "value"; rust_type = "T"; serde_rename = ""; is_pub = false };
                { fname = "validator"; rust_type = "Arc<ConstraintValidator<T>>"; serde_rename = ""; is_pub = false };
                { fname = "normalizer"; rust_type = "Option<Arc<ConstraintNormalizer<T>>>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "empty_field"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "normalized"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allow_any"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allow_only"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allow_any_from_default"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "value"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "can_set"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "add_validator"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "set"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "type"; name = "ConstraintResult"; detail = "";
            fields = [];
            variants = [];
            value = "Result<T, ConstraintError>" };
        ] };
    { path = "config/src/diagnostics.rs"; lines = 538; is_test = false;
      occx_module = "Codex_config_diagnostics";
      items =
        [
          { kind = "struct"; name = "TextPosition"; detail = "";
            fields =
              [
                { fname = "line"; rust_type = "usize"; serde_rename = ""; is_pub = true };
                { fname = "column"; rust_type = "usize"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TextRange"; detail = "";
            fields =
              [
                { fname = "start"; rust_type = "TextPosition"; serde_rename = ""; is_pub = true };
                { fname = "end"; rust_type = "TextPosition"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigError"; detail = "";
            fields =
              [
                { fname = "path"; rust_type = "PathBuf"; serde_rename = ""; is_pub = true };
                { fname = "range"; rust_type = "TextRange"; serde_rename = ""; is_pub = true };
                { fname = "message"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigLoadError"; detail = "";
            fields =
              [
                { fname = "error"; rust_type = "ConfigError"; serde_rename = ""; is_pub = false };
                { fname = "source"; rust_type = "Option<toml::de::Error>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "ConfigDiagnosticSource"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Path"; serde_rename = ""; payload = "(&'a Path)" };
                { vname = "DisplayName"; serde_rename = ""; payload = "(&'a str)" };
              ];
            value = "" };
          { kind = "enum"; name = "DiagnosticSchema"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Config"; serde_rename = ""; payload = "" };
                { vname = "ShellEnvironmentFilters"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "TomlNode"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Item"; serde_rename = ""; payload = "(&'a Item)" };
                { vname = "Table"; serde_rename = ""; payload = "(&'a Table)" };
                { vname = "Value"; serde_rename = ""; payload = "(&'a Value)" };
              ];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_error"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "to_path_buf"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "io_error_from_config_error"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_error_from_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_error_from_toml_for_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_error_from_typed_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "first_layer_config_error"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "first_layer_config_error_from_entries"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "first_layer_shell_environment_filter_error"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "text_range_from_span"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "format_config_error"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "format_config_error_with_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "default_range"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "span_for_config_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "span_for_toml_key_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/feature_policy.rs"; lines = 96; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "fn"; name = "validate_requests"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "feature_warnings"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ignored_feature_warning"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "filter_feature_settings"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/filesystem_constraints.rs"; lines = 63; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "fn"; name = "apply_to_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/fingerprint.rs"; lines = 73; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "fn"; name = "version_for_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/fingerprint_tests.rs"; lines = 27; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/guardian.rs"; lines = 113; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "GuardianPolicyLoader"; detail = "";
            fields =
              [
                { fname = "default"; rust_type = "GuardianModelPolicy"; serde_rename = ""; is_pub = false };
                { fname = "scoring_disabled"; rust_type = "bool"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "disables_all_guardian_scoring"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "constrain_guardian_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/guardian_policy.rs"; lines = 102; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "GuardianPolicy"; detail = "";
            fields =
              [
                { fname = "requirements"; rust_type = "ConfigRequirements"; serde_rename = ""; is_pub = true };
                { fname = "requirements_toml"; rust_type = "ConfigRequirementsToml"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "GuardianPolicySnapshot"; detail = "";
            fields =
              [
                { fname = "revision"; rust_type = "u64"; serde_rename = ""; is_pub = true };
                { fname = "binding"; rust_type = "Option<CloudConfigBundleBinding>"; serde_rename = ""; is_pub = true };
                { fname = "policy"; rust_type = "Box<GuardianPolicy>"; serde_rename = ""; is_pub = true };
                { fname = "managed_config"; rust_type = "Vec<GuardianFallbackLayer>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "GuardianFallbackLayer"; detail = "";
            fields =
              [
                { fname = "source"; rust_type = "ConfigLayerSource"; serde_rename = ""; is_pub = true };
                { fname = "value"; rust_type = "toml::Value"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "copy_guardian_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "project"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/guardian_tests.rs"; lines = 154; is_test = true;
      occx_module = "Codex_config_extensions";
      items =
        [
        ] };
    { path = "config/src/hook_config.rs"; lines = 79; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "HooksFile"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "description"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "hooks"; rust_type = "HookEventsToml"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "HooksToml"; detail = "default, skip_serializing_if = \"Option::is_none\"; default";
            fields =
              [
                { fname = "events"; rust_type = "HookEventsToml"; serde_rename = ""; is_pub = true };
                { fname = "state"; rust_type = "BTreeMap<String, HookStateToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "HookStateToml"; detail = "flatten; default, skip_serializing_if = \"BTreeMap::is_empty\"";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "trusted_hash"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "trusted_content_hash"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ManagedHooksRequirementsToml"; detail = "default, skip_serializing_if = \"Option::is_none\"";
            fields =
              [
                { fname = "managed_dir"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "windows_managed_dir"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "hooks"; rust_type = "Box<HookEventsToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_empty"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "handler_count"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_dir_for_current_platform"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/hooks_tests.rs"; lines = 394; is_test = true;
      occx_module = "Codex_config_extensions";
      items =
        [
        ] };
    { path = "config/src/host_name.rs"; lines = 120; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "fn"; name = "host_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "os_host_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/in_app_browser_requirements.rs"; lines = 15; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "InAppBrowserRequirementsToml"; detail = "";
            fields =
              [
                { fname = "allow_external_browser_settings_import"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/in_app_browser_requirements_tests.rs"; lines = 145; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/key_aliases.rs"; lines = 127; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "ConfigKeyAlias"; detail = "";
            fields =
              [
                { fname = "legacy"; rust_type = "&'static [&'static str]"; serde_rename = ""; is_pub = false };
                { fname = "canonical"; rust_type = "&'static [&'static str]"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "normalize_key_aliases"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "normalize_base_key_aliases"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/lib.rs"; lines = 276; is_test = false;
      occx_module = "Codex_config_toml_types";
      items =
        [
          { kind = "const"; name = "CONFIG_TOML_FILE"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"config.toml\"" };
        ] };
    { path = "config/src/loader/application.rs"; lines = 99; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "LocalApplicationRequirements"; detail = "";
            fields =
              [
                { fname = "system"; rust_type = "Option<RequirementsLayerEntry>"; serde_rename = ""; is_pub = false };
                { fname = "mdm"; rust_type = "Option<RequirementsLayerEntry>"; serde_rename = ""; is_pub = false };
                { fname = "ignore_managed"; rust_type = "bool"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "compose"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_local_application_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/cloud_layers_tests.rs"; lines = 452; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "config/src/loader/diagnostics_tests.rs"; lines = 191; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/layer_io.rs"; lines = 219; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "MangedConfigFromFile"; detail = "";
            fields =
              [
                { fname = "managed_config"; rust_type = "TomlValue"; serde_rename = ""; is_pub = true };
                { fname = "file"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ManagedConfigFromMdm"; detail = "";
            fields =
              [
                { fname = "managed_config"; rust_type = "TomlValue"; serde_rename = ""; is_pub = true };
                { fname = "raw_toml"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LoadedConfigLayers"; detail = "";
            fields =
              [
                { fname = "managed_config"; rust_type = "Option<MangedConfigFromFile>"; serde_rename = ""; is_pub = true };
                { fname = "managed_config_from_mdm"; rust_type = "Option<ManagedConfigFromMdm>"; serde_rename = ""; is_pub = true };
                { fname = "startup_warnings"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/layer_precedence_tests.rs"; lines = 808; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/layer_selection_tests.rs"; lines = 344; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/local.rs"; lines = 457; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "LocalConfigLayers"; detail = "";
            fields =
              [
                { fname = "config"; rust_type = "LocalTomlLayerStack<ConfigLayerSource>"; serde_rename = ""; is_pub = true };
                { fname = "requirements"; rust_type = "LocalTomlLayerStack<RequirementSource>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LocalTomlLayerStack"; detail = "";
            fields =
              [
                { fname = "layers"; rust_type = "Vec<LocalTomlLayer<S>>"; serde_rename = ""; is_pub = true };
                { fname = "cloud_insertion_index"; rust_type = "usize"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LocalTomlLayer"; detail = "";
            fields =
              [
                { fname = "source"; rust_type = "S"; serde_rename = ""; is_pub = true };
                { fname = "base_dir"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = true };
                { fname = "toml"; rust_type = "TomlValue"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "SelectorNode"; detail = "";
            fields =
              [
                { fname = "terminal"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "children"; rust_type = "BTreeMap<String, SelectorNode>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "project"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_local_config_layers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/macos.rs"; lines = 280; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "ManagedAdminConfigLayer"; detail = "";
            fields =
              [
                { fname = "config"; rust_type = "TomlValue"; serde_rename = ""; is_pub = true };
                { fname = "raw_toml"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_managed_admin_config_layer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_managed_admin_requirements_layer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/macos_tests.rs"; lines = 140; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/managed_preferences_tests.rs"; lines = 273; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/managed_project_discovery_tests.rs"; lines = 715; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "Fixture"; detail = "";
            fields =
              [
                { fname = "_temp"; rust_type = "TempDir"; serde_rename = ""; is_pub = false };
                { fname = "home"; rust_type = "PathBuf"; serde_rename = ""; is_pub = false };
                { fname = "repo"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "project"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "cwd"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "managed"; rust_type = "PathBuf"; serde_rename = ""; is_pub = false };
                { fname = "overrides"; rust_type = "LoaderOverrides"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/managed_requirements.rs"; lines = 297; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "fn"; name = "load_managed_requirements_state"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_managed_requirements_with_layers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_guardian_policy_snapshot"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/mod.rs"; lines = 2231; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "LayerOptions"; detail = "";
            fields =
              [
                { fname = "strict_config"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "feature_policy"; rust_type = "FeaturePolicy"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LoadedTomlFile"; detail = "";
            fields =
              [
                { fname = "toml"; rust_type = "TomlValue"; serde_rename = ""; is_pub = false };
                { fname = "base_dir"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CredentialBrokerProjectState"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Unconfigured"; serde_rename = ""; payload = "" };
                { vname = "Disabled"; serde_rename = ""; payload = "" };
                { vname = "Enabled"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ProjectTrustContext"; detail = "";
            fields =
              [
                { fname = "project_root"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "has_project_root_marker"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "project_root_key"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "project_root_lookup_keys"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
                { fname = "checkout_root"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = false };
                { fname = "repo_root"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = false };
                { fname = "repo_root_key"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "repo_root_lookup_keys"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "projects_trust"; rust_type = "std::collections::HashMap<String, TrustLevel>"; serde_rename = ""; is_pub = false };
                { fname = "user_config_file"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "credential_broker"; rust_type = "CredentialBrokerProjectState"; serde_rename = ""; is_pub = false };
                { fname = "credential_broker_provider_env_keys"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ProjectTrustConfigToml"; detail = "";
            fields =
              [
                { fname = "projects"; rust_type = "Option<std::collections::HashMap<String, ProjectConfig>>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ProjectTrustDecision"; detail = "";
            fields =
              [
                { fname = "trust_level"; rust_type = "Option<TrustLevel>"; serde_rename = ""; is_pub = true };
                { fname = "trust_key"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "StripAction"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "strip_request_headers"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "StripPolicy"; detail = "deny_unknown_fields; deny_unknown_fields";
            fields =
              [
                { fname = "actions"; rust_type = "std::collections::BTreeMap<String, StripAction>"; serde_rename = ""; is_pub = false };
                { fname = "hooks"; rust_type = "std::collections::BTreeMap<String, crate::permissions_toml::NetworkMitmHookToml>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LoadedProjectLayers"; detail = "";
            fields =
              [
                { fname = "layers"; rust_type = "Vec<ConfigLayerEntry>"; serde_rename = ""; is_pub = false };
                { fname = "startup_warnings"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "DiscoveredProjectLayer"; detail = "";
            fields =
              [
                { fname = "dot_codex_folder"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "config"; rust_type = "TomlValue"; serde_rename = ""; is_pub = false };
                { fname = "disabled_reason"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "hooks_config_folder_override"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = false };
                { fname = "load_root_checkout_hooks"; rust_type = "bool"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "DiscoveredProjectLayers"; detail = "";
            fields =
              [
                { fname = "layers"; rust_type = "Vec<DiscoveredProjectLayer>"; serde_rename = ""; is_pub = false };
                { fname = "startup_warnings"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LegacyManagedConfigToml"; detail = "";
            fields =
              [
                { fname = "approval_policy"; rust_type = "Option<AskForApproval>"; serde_rename = ""; is_pub = false };
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = false };
                { fname = "sandbox_mode"; rust_type = "Option<SandboxMode>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "named_source_error"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "refresh_managed_preferences"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_config_layers_state"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_requirements_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "has_local_managed_configuration"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "system_config_toml_file"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "project_permission_views"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_project_mitm_profiles"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "project_trust_key"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "normalized_project_trust_keys"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_relative_paths_in_config_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_layer_paths"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "find_project_root"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "discover_project_root"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/project_discovery.rs"; lines = 43; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/project_layers_tests.rs"; lines = 217; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/project_trust_tests.rs"; lines = 996; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/loader/projectless_directory_tests.rs"; lines = 176; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "Fixture"; detail = "";
            fields =
              [
                { fname = "_temp"; rust_type = "TempDir"; serde_rename = ""; is_pub = false };
                { fname = "home"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "cwd"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "overrides"; rust_type = "LoaderOverrides"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/requirements_tests.rs"; lines = 477; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/loader/test_support.rs"; lines = 188; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "TestFileSystem"; detail = "";
            fields = [];
            variants = [];
            value = "unit" };
        ] };
    { path = "config/src/loader/windows.rs"; lines = 69; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "enum"; name = "WindowsSystemConfigNamespaceProbe"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Missing"; serde_rename = ""; payload = "" };
                { vname = "Expected"; serde_rename = ""; payload = "" };
                { vname = "UnexpectedType"; serde_rename = ""; payload = "" };
                { vname = "UnexpectedOwner"; serde_rename = ""; payload = "" };
                { vname = "StandardUserMutationAcl"; serde_rename = ""; payload = "" };
                { vname = "CheckError"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "fn"; name = "probe_windows_system_config_namespace"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/loader/worktree_hooks_tests.rs"; lines = 386; is_test = true;
      occx_module = "Codex_config_extensions";
      items =
        [
        ] };
    { path = "config/src/marketplace_edit.rs"; lines = 385; is_test = false;
      occx_module = "Codex_toml_edit";
      items =
        [
          { kind = "struct"; name = "MarketplaceConfigUpdate"; detail = "";
            fields =
              [
                { fname = "source_type"; rust_type = "&'a str"; serde_rename = ""; is_pub = true };
                { fname = "source"; rust_type = "&'a str"; serde_rename = ""; is_pub = true };
                { fname = "ref_name"; rust_type = "Option<&'a str>"; serde_rename = ""; is_pub = true };
                { fname = "sparse_paths"; rust_type = "&'a [String]"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "RemoveMarketplaceConfigOutcome"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Removed"; serde_rename = ""; payload = "" };
                { vname = "NotFound"; serde_rename = ""; payload = "" };
                { vname = "NameCaseMismatch"; serde_rename = ""; payload = "{ configured_name: String }" };
              ];
            value = "" };
          { kind = "fn"; name = "record_user_marketplace"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "remove_user_marketplace"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "remove_user_marketplace_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/mcp_edit.rs"; lines = 57; is_test = false;
      occx_module = "Codex_toml_edit";
      items =
        [
          { kind = "fn"; name = "load_global_mcp_servers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/mcp_ema.rs"; lines = 425; is_test = false;
      occx_module = "Codex_config_mcp";
      items =
        [
          { kind = "enum"; name = "McpEmaTokenEndpointAuthMethod"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "ClientSecretBasic"; serde_rename = ""; payload = "" };
                { vname = "ClientSecretPost"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "McpServerIdpOAuthConfig"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "issuer"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "client_id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "client_secret"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "token_endpoint_auth_method"; rust_type = "Option<McpEmaTokenEndpointAuthMethod>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "McpEnterpriseManagedAuthConfig"; detail = "default, skip_serializing_if = \"Option::is_none\"; deny_unknown_fields";
            fields =
              [
                { fname = "idp"; rust_type = "McpServerIdpOAuthConfig"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "McpEmaRegistration"; detail = "";
            fields =
              [
                { fname = "idp"; rust_type = "McpServerIdpOAuthConfig"; serde_rename = ""; is_pub = false };
                { fname = "server_url"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "resource"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "client_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "client_secret"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = false };
                { fname = "token_endpoint_auth_method"; rust_type = "Option<McpEmaTokenEndpointAuthMethod>"; serde_rename = ""; is_pub = false };
                { fname = "authorization_server_issuer"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "scopes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "McpEmaAuthScope"; detail = "";
            fields =
              [
                { fname = "user_id"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "workspace_id"; rust_type = "String"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "as_str"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "idp"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "server_url"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resource"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "client_id"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "client_secret"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "token_endpoint_auth_method"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "authorization_server_issuer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "scopes"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "credential_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "oauth_idp"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ema_registration"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_ema_registration"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_ema_auth_transport"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/mcp_ema_cancellation.rs"; lines = 85; is_test = false;
      occx_module = "Codex_config_mcp";
      items =
        [
          { kind = "struct"; name = "McpEmaCancellation"; detail = "";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "struct"; name = "State"; detail = "";
            fields =
              [
                { fname = "startup"; rust_type = "CancellationToken"; serde_rename = ""; is_pub = false };
                { fname = "owner"; rust_type = "CancellationToken"; serde_rename = ""; is_pub = false };
                { fname = "lifetime"; rust_type = "CancellationToken"; serde_rename = ""; is_pub = false };
                { fname = "published"; rust_type = "AtomicBool"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "pending"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "for_startup"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "refreshed"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "publish"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "cancel"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_cancelled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "token"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "cancelled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/mcp_ema_tests.rs"; lines = 328; is_test = true;
      occx_module = "Codex_config_mcp";
      items =
        [
        ] };
    { path = "config/src/mcp_header_helper.rs"; lines = 141; is_test = false;
      occx_module = "Codex_config_mcp";
      items =
        [
          { kind = "fn"; name = "resolve_http_headers_helper_env"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_http_headers_helper_grants"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/mcp_header_helper_tests.rs"; lines = 104; is_test = true;
      occx_module = "Codex_config_mcp";
      items =
        [
        ] };
    { path = "config/src/mcp_requirements.rs"; lines = 95; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "fn"; name = "validate_mcp_server_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "matches_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/mcp_requirements_tests.rs"; lines = 259; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/mcp_types.rs"; lines = 762; is_test = false;
      occx_module = "Codex_config_mcp";
      items =
        [
          { kind = "enum"; name = "AppToolApproval"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Auto"; serde_rename = ""; payload = "" };
                { vname = "Prompt"; serde_rename = ""; payload = "" };
                { vname = "Writes"; serde_rename = ""; payload = "" };
                { vname = "Approve"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "McpServerDisabledReason"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Unknown"; serde_rename = ""; payload = "" };
                { vname = "Requirements"; serde_rename = ""; payload = "{ source: RequirementSource }" };
                { vname = "ExplicitAndRequirements"; serde_rename = ""; payload = "{ source: RequirementSource }" };
              ];
            value = "" };
          { kind = "struct"; name = "McpServerToolConfig"; detail = "";
            fields =
              [
                { fname = "approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
                { fname = "output_token_limit"; rust_type = "Option<NonZeroUsize>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "McpServerEnvVar"; detail = "untagged, deny_unknown_fields";
            fields = [];
            variants =
              [
                { vname = "Name"; serde_rename = ""; payload = "(String)" };
                { vname = "Config"; serde_rename = ""; payload = "{ name: String, source: Option<String>, }" };
              ];
            value = "" };
          { kind = "struct"; name = "McpServerOAuthConfig"; detail = "";
            fields =
              [
                { fname = "client_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "client_secret"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "token_endpoint_auth_method"; rust_type = "Option<McpEmaTokenEndpointAuthMethod>"; serde_rename = ""; is_pub = true };
                { fname = "callback_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "callback_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "authorization_server_issuer"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "ema_registration"; rust_type = "Option<McpEmaRegistration>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "McpServerAuth"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "OAuth"; serde_rename = "oauth"; payload = "" };
                { vname = "ChatGpt"; serde_rename = ""; payload = "" };
                { vname = "EmaAuth"; serde_rename = "chatgpt"; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "McpStartupReadiness"; detail = "rename = \"ema_auth\"; rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Connection"; serde_rename = ""; payload = "" };
                { vname = "Catalog"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "McpServerConfig"; detail = "";
            fields =
              [
                { fname = "transport"; rust_type = "McpServerTransportConfig"; serde_rename = ""; is_pub = true };
                { fname = "auth"; rust_type = "McpServerAuth"; serde_rename = ""; is_pub = true };
                { fname = "environment_id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "required"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "startup_readiness"; rust_type = "McpStartupReadiness"; serde_rename = ""; is_pub = true };
                { fname = "supports_parallel_tool_calls"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "tool_input_schema_max_bytes"; rust_type = "Option<NonZeroUsize>"; serde_rename = ""; is_pub = true };
                { fname = "omit_tools_from"; rust_type = "Option<Vec<ToolExposureSurface>>"; serde_rename = ""; is_pub = true };
                { fname = "disabled_reason"; rust_type = "Option<McpServerDisabledReason>"; serde_rename = ""; is_pub = true };
                { fname = "upstream_url"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "startup_timeout_sec"; rust_type = "Option<Duration>"; serde_rename = ""; is_pub = true };
                { fname = "tool_timeout_sec"; rust_type = "Option<Duration>"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
                { fname = "enabled_tools"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "disabled_tools"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "scopes"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "oauth"; rust_type = "Option<McpServerOAuthConfig>"; serde_rename = ""; is_pub = true };
                { fname = "oauth_resource"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "HashMap<String, McpServerToolConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RawMcpServerConfig"; detail = "";
            fields =
              [
                { fname = "command"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "args"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "env"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "env_vars"; rust_type = "Option<Vec<McpServerEnvVar>>"; serde_rename = ""; is_pub = true };
                { fname = "cwd"; rust_type = "Option<LegacyAppPathString>"; serde_rename = ""; is_pub = true };
                { fname = "http_headers"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "env_http_headers"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "bearer_token"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "bearer_token_env_var"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "http_headers_helper"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "http_headers_helper_env_vars"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "environment_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "auth"; rust_type = "Option<McpServerAuth>"; serde_rename = ""; is_pub = true };
                { fname = "startup_timeout_sec"; rust_type = "Option<f64>"; serde_rename = ""; is_pub = true };
                { fname = "startup_timeout_ms"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "tool_timeout_sec"; rust_type = "Option<Duration>"; serde_rename = ""; is_pub = true };
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "required"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "startup_readiness"; rust_type = "Option<McpStartupReadiness>"; serde_rename = ""; is_pub = true };
                { fname = "supports_parallel_tool_calls"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "tool_input_schema_max_bytes"; rust_type = "Option<NonZeroUsize>"; serde_rename = ""; is_pub = true };
                { fname = "omit_tools_from"; rust_type = "Option<Vec<ToolExposureSurface>>"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
                { fname = "enabled_tools"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "disabled_tools"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "scopes"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "oauth"; rust_type = "Option<McpServerOAuthConfig>"; serde_rename = ""; is_pub = true };
                { fname = "oauth_resource"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "_name"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "Option<HashMap<String, McpServerToolConfig>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "McpHttpHeadersHelper"; detail = "transparent";
            fields =
              [
                { fname = "command"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "env_vars"; rust_type = "Option<Vec<McpServerEnvVar>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "McpServerTransportConfig"; detail = "untagged, deny_unknown_fields, rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Stdio"; serde_rename = ""; payload = "{ command: String, args: Vec<String>, env: Option<HashMap<String, String>>, env_vars: Vec<McpServerEnvVar>, cwd: Option<LegacyAppPathString>, }" };
                { vname = "StreamableHttp"; serde_rename = ""; payload = "{ url: String, bearer_token_env_var: Option<String>, http_headers: Option<HashMap<String, String>>, env_http_headers: Option<HashMap<String, String>>, http_head" };
              ];
            value = "" };
          { kind = "fn"; name = "restrict_to"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "restrict_output_token_limit"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_remote_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "disable_by_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "can_defer_stdio_startup"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_local_environment"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "oauth_credential_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "oauth_client_id"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "oauth_client_secret"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "oauth_callback_port"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "serialize"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "deserialize"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "DEFAULT_MCP_SERVER_ENVIRONMENT_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"local\"" };
        ] };
    { path = "config/src/mcp_types_tests.rs"; lines = 819; is_test = true;
      occx_module = "Codex_config_mcp";
      items =
        [
        ] };
    { path = "config/src/merge.rs"; lines = 257; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "enum"; name = "ShellEnvironmentPolicyFilterRepresentation"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Filters"; serde_rename = ""; payload = "" };
                { vname = "Legacy"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "fn"; name = "from_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_edit"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "displaced_fields"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_toml_values"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_normalized_toml_values"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_structured_feature_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "structured_feature_toggle_field"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "shell_environment_filter_entry"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/merge_tests.rs"; lines = 759; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/model_provider_defaults.rs"; lines = 28; is_test = false;
      occx_module = "Codex_config_model_provider";
      items =
        [
          { kind = "fn"; name = "apply_default_gcp_auth"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/model_provider_requirements.rs"; lines = 113; is_test = false;
      occx_module = "Codex_config_model_provider";
      items =
        [
          { kind = "fn"; name = "default_allowed_model_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "manages_chatgpt_route"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allows_model_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "check_model_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "to_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/model_provider_requirements_tests.rs"; lines = 100; is_test = true;
      occx_module = "Codex_config_model_provider";
      items =
        [
        ] };
    { path = "config/src/overrides.rs"; lines = 101; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "fn"; name = "default_empty_table"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "build_cli_overrides_layer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/path_context.rs"; lines = 116; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "ConfigPathContext"; detail = "";
            fields =
              [
                { fname = "convention"; rust_type = "PathConvention"; serde_rename = ""; is_pub = false };
                { fname = "base_dir"; rust_type = "Option<PathUri>"; serde_rename = ""; is_pub = false };
                { fname = "user_home_dir"; rust_type = "Option<PathUri>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PathContextGuard"; detail = "";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "convention"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_against"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "enter"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/path_context_tests.rs"; lines = 256; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/permission_config.rs"; lines = 108; is_test = false;
      occx_module = "Codex_config_permissions";
      items =
        [
          { kind = "struct"; name = "PermissionSelectors"; detail = "";
            fields =
              [
                { fname = "sandbox_mode"; rust_type = "Option<SandboxMode>"; serde_rename = ""; is_pub = false };
                { fname = "default_permissions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "PermissionConfig"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Legacy"; serde_rename = ""; payload = "{ mode: SandboxMode, workspace_write: Option<&'a SandboxWorkspaceWrite>, }" };
                { vname = "Named"; serde_rename = ""; payload = "{ id: &'a str, }" };
              ];
            value = "" };
          { kind = "fn"; name = "resolve_permission_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "translate_legacy_permissions"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/permission_config_tests.rs"; lines = 168; is_test = true;
      occx_module = "Codex_config_permissions";
      items =
        [
        ] };
    { path = "config/src/permissions_toml.rs"; lines = 740; is_test = false;
      occx_module = "Codex_config_permissions";
      items =
        [
          { kind = "struct"; name = "PermissionsToml"; detail = "";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, PermissionProfileToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PermissionProfileToml"; detail = "";
            fields =
              [
                { fname = "description"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "extends"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "workspace_roots"; rust_type = "Option<WorkspaceRootsToml>"; serde_rename = ""; is_pub = true };
                { fname = "filesystem"; rust_type = "Option<FilesystemPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "network"; rust_type = "Option<NetworkToml>"; serde_rename = ""; is_pub = true };
                { fname = "credentials"; rust_type = "Option<CredentialPermissionsToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CredentialPermissionsToml"; detail = "";
            fields =
              [
                { fname = "mask_files"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "files"; rust_type = "Option<Vec<CredentialFileRule>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CredentialFileRule"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "path"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "extract"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "url_prefixes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "PermissionProfileResolutionError"; detail = "";
            fields = [];
            variants =
              [
                { vname = "UndefinedProfile"; serde_rename = ""; payload = "{ profile_name: String }" };
                { vname = "UndefinedParent"; serde_rename = ""; payload = "{ profile_name: String, parent_profile_name: String, }" };
                { vname = "UnsupportedBuiltInParent"; serde_rename = ""; payload = "{ profile_name: String, parent_profile_name: String, }" };
                { vname = "Cycle"; serde_rename = ""; payload = "{ cycle: Vec<String> }" };
                { vname = "SerializeProfileToml"; serde_rename = ""; payload = "{ source: toml::ser::Error, }" };
                { vname = "DeserializeProfileToml"; serde_rename = ""; payload = "{ source: toml::de::Error, }" };
              ];
            value = "" };
          { kind = "struct"; name = "WorkspaceRootsToml"; detail = "";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FilesystemPermissionsToml"; detail = "";
            fields =
              [
                { fname = "glob_scan_max_depth"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "entries"; rust_type = "BTreeMap<String, FilesystemPermissionToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "FilesystemPermissionToml"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Access"; serde_rename = ""; payload = "(FileSystemAccessMode)" };
                { vname = "Scoped"; serde_rename = ""; payload = "(BTreeMap<String, FileSystemAccessMode>)" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkDomainPermissionsToml"; detail = "untagged";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, NetworkDomainPermissionToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "NetworkDomainPermissionToml"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Allow"; serde_rename = ""; payload = "" };
                { vname = "Deny"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkUnixSocketPermissionsToml"; detail = "";
            fields =
              [
                { fname = "entries"; rust_type = "BTreeMap<String, NetworkUnixSocketPermissionToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "NetworkUnixSocketPermissionToml"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Allow"; serde_rename = ""; payload = "" };
                { vname = "Deny"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "proxy_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "enable_socks5"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "transparent_tcp"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "socks_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "enable_socks5_udp"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "allow_upstream_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dangerously_allow_non_loopback_proxy"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dangerously_allow_all_unix_sockets"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "mode"; rust_type = "Option<NetworkMode>"; serde_rename = ""; is_pub = true };
                { fname = "domains"; rust_type = "Option<NetworkDomainPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "unix_sockets"; rust_type = "Option<NetworkUnixSocketPermissionsToml>"; serde_rename = ""; is_pub = true };
                { fname = "allow_local_binding"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "mitm"; rust_type = "Option<NetworkMitmToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NetworkMitmToml"; detail = "";
            fields =
              [
                { fname = "version"; rust_type = "Option<u8>"; serde_rename = ""; is_pub = true };
                { fname = "hooks"; rust_type = "Option<IndexMap<String, NetworkMitmHookToml>>"; serde_rename = ""; is_pub = true };
                { fname = "actions"; rust_type = "Option<IndexMap<String, NetworkMitmActionToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NetworkMitmTomlUnchecked"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "version"; rust_type = "Option<u8>"; serde_rename = ""; is_pub = false };
                { fname = "hooks"; rust_type = "Option<IndexMap<String, NetworkMitmHookToml>>"; serde_rename = ""; is_pub = true };
                { fname = "actions"; rust_type = "Option<IndexMap<String, NetworkMitmActionToml>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NetworkMitmHookToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "schemes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "ports"; rust_type = "Vec<u16>"; serde_rename = ""; is_pub = true };
                { fname = "host"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "methods"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "path_prefixes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "query"; rust_type = "BTreeMap<String, Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "headers"; rust_type = "BTreeMap<String, Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "body"; rust_type = "Option<MitmHookBodyConfig>"; serde_rename = ""; is_pub = true };
                { fname = "action"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "NetworkModeSchema"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Limited"; serde_rename = ""; payload = "" };
                { vname = "Full"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "NetworkMitmActionToml"; detail = "default, deny_unknown_fields";
            fields =
              [
                { fname = "body_secret_substitution"; rust_type = "Option<codex_network_proxy::BodySecretSubstitutionConfig>"; serde_rename = ""; is_pub = true };
                { fname = "aws_sigv4"; rust_type = "Option<codex_network_proxy::AwsSigV4Config>"; serde_rename = ""; is_pub = true };
                { fname = "strip_request_headers"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "inject_request_headers"; rust_type = "Vec<NetworkMitmInjectedHeaderToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NetworkMitmInjectedHeaderToml"; detail = "default, deny_unknown_fields";
            fields =
              [
                { fname = "placeholder"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "secret_env_var"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "secret_file"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "prefix"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "MitmHookBodyConfigSchema"; detail = "transparent";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "fn"; name = "is_empty"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_profile"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "profile_ancestry"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_credentials_only"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "constrain_with"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "enabled_roots"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allowed_domains"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "denied_domains"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allow_unix_sockets"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_action_definitions"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "to_runtime_hooks"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_to_network_proxy_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "to_network_proxy_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "overlay_network_domain_permissions"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/permissions_toml_tests.rs"; lines = 322; is_test = true;
      occx_module = "Codex_config_permissions";
      items =
        [
          { kind = "struct"; name = "LegacyMitm"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "_hooks"; rust_type = "toml::Value"; serde_rename = "hooks"; is_pub = false };
                { fname = "_actions"; rust_type = "toml::Value"; serde_rename = "actions"; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/plugin_edit.rs"; lines = 308; is_test = false;
      occx_module = "Codex_toml_edit";
      items =
        [
          { kind = "enum"; name = "PluginConfigEdit"; detail = "";
            fields = [];
            variants =
              [
                { vname = "SetEnabled"; serde_rename = ""; payload = "{ plugin_key: String, enabled: bool }" };
                { vname = "Clear"; serde_rename = ""; payload = "{ plugin_key: String }" };
              ];
            value = "" };
          { kind = "fn"; name = "set_user_plugin_enabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "clear_user_plugin"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_user_plugin_config_edits"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/profile_toml.rs"; lines = 84; is_test = false;
      occx_module = "Codex_config_toml_types";
      items =
        [
          { kind = "struct"; name = "ConfigProfile"; detail = "";
            fields =
              [
                { fname = "model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "service_tier"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_provider"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "approval_policy"; rust_type = "Option<AskForApproval>"; serde_rename = ""; is_pub = true };
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
                { fname = "sandbox_mode"; rust_type = "Option<SandboxMode>"; serde_rename = ""; is_pub = true };
                { fname = "model_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; serde_rename = ""; is_pub = true };
                { fname = "plan_mode_reasoning_effort"; rust_type = "Option<ReasoningEffort>"; serde_rename = ""; is_pub = true };
                { fname = "model_reasoning_summary"; rust_type = "Option<ReasoningSummary>"; serde_rename = ""; is_pub = true };
                { fname = "model_verbosity"; rust_type = "Option<Verbosity>"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_json"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "personality"; rust_type = "Option<Personality>"; serde_rename = ""; is_pub = true };
                { fname = "chatgpt_base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_instructions_file"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "js_repl_node_path"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "js_repl_node_module_dirs"; rust_type = "Option<Vec<AbsolutePathBuf>>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_compact_prompt_file"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "include_permissions_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_apps_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_collaboration_mode_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_environment_context"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "include_environment_context_time"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_use_unified_exec_tool"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "Option<ToolsToml>"; serde_rename = ""; is_pub = true };
                { fname = "web_search"; rust_type = "Option<WebSearchMode>"; serde_rename = ""; is_pub = true };
                { fname = "analytics"; rust_type = "Option<AnalyticsConfigToml>"; serde_rename = ""; is_pub = true };
                { fname = "tui"; rust_type = "Option<ProfileTui>"; serde_rename = ""; is_pub = true };
                { fname = "windows"; rust_type = "Option<WindowsToml>"; serde_rename = ""; is_pub = true };
                { fname = "features"; rust_type = "Option<FeaturesToml>"; serde_rename = ""; is_pub = true };
                { fname = "oss_provider"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ProfileTui"; detail = "";
            fields =
              [
                { fname = "session_picker_view"; rust_type = "Option<SessionPickerViewMode>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/project_root_markers.rs"; lines = 51; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "fn"; name = "project_root_markers_from_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "default_project_root_markers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/project_trust.rs"; lines = 109; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "ProjectTrustPath"; detail = "";
            fields =
              [
                { fname = "original"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "canonical"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ProjectTrustLookup"; detail = "";
            fields =
              [
                { fname = "convention"; rust_type = "PathConvention"; serde_rename = ""; is_pub = false };
                { fname = "keys"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_native_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_paths"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_active_project_for_lookup"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/project_trust_tests.rs"; lines = 92; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/requirements_exec_policy.rs"; lines = 211; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "RequirementsExecPolicyToml"; detail = "";
            fields =
              [
                { fname = "prefix_rules"; rust_type = "Vec<RequirementsExecPolicyPrefixRuleToml>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RequirementsExecPolicyPrefixRuleToml"; detail = "";
            fields =
              [
                { fname = "canonical_matching"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "pattern"; rust_type = "Vec<RequirementsExecPolicyPatternTokenToml>"; serde_rename = ""; is_pub = true };
                { fname = "decision"; rust_type = "Option<RequirementsExecPolicyDecisionToml>"; serde_rename = ""; is_pub = true };
                { fname = "justification"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RequirementsExecPolicyPatternTokenToml"; detail = "";
            fields =
              [
                { fname = "token"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "any_of"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "RequirementsExecPolicyDecisionToml"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Allow"; serde_rename = ""; payload = "" };
                { vname = "Prompt"; serde_rename = ""; payload = "" };
                { vname = "PromptUser"; serde_rename = ""; payload = "" };
                { vname = "Forbidden"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "RequirementsExecPolicyParseError"; detail = "";
            fields = [];
            variants =
              [
                { vname = "EmptyPrefixRules"; serde_rename = ""; payload = "" };
                { vname = "EmptyPattern"; serde_rename = ""; payload = "{ rule_index: usize }" };
                { vname = "InvalidPatternToken"; serde_rename = ""; payload = "{ rule_index: usize, token_index: usize, reason: String, }" };
                { vname = "EmptyJustification"; serde_rename = ""; payload = "{ rule_index: usize }" };
                { vname = "MissingDecision"; serde_rename = ""; payload = "{ rule_index: usize }" };
                { vname = "AllowDecisionNotAllowed"; serde_rename = ""; payload = "{ rule_index: usize }" };
              ];
            value = "" };
          { kind = "fn"; name = "to_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "to_requirements_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_exec_policy_tests.rs"; lines = 209; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/requirements_layers/gateway.rs"; lines = 222; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "GatewayRequirementsToml"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "name"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "base_url"; rust_type = "RedactedString"; serde_rename = ""; is_pub = false };
                { fname = "requires_openai_auth"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "auth"; rust_type = "Option<Box<GatewayAuth>>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "GatewayAuth"; detail = "default";
            fields =
              [
                { fname = "delivery"; rust_type = "GatewayOAuthDelivery"; serde_rename = ""; is_pub = false };
                { fname = "oauth"; rust_type = "ConfigServerOAuth"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_layers/hooks.rs"; lines = 246; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "enum"; name = "HookDirectoryField"; detail = "";
            fields = [];
            variants =
              [
                { vname = "ManagedDir"; serde_rename = ""; payload = "" };
                { vname = "WindowsManagedDir"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "HookMergeState"; detail = "";
            fields =
              [
                { fname = "directory_field"; rust_type = "HookDirectoryField"; serde_rename = ""; is_pub = false };
                { fname = "dir_sources"; rust_type = "BTreeMap<HookDirectoryField, RequirementSource>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_layers/layer.rs"; lines = 411; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "RequirementsLayerEntry"; detail = "";
            fields =
              [
                { fname = "toml"; rust_type = "RequirementsLayerToml"; serde_rename = ""; is_pub = false };
                { fname = "base_dir"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = false };
                { fname = "path_context"; rust_type = "Option<ConfigPathContext>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "RequirementsLayerToml"; detail = "";
            fields = [];
            variants =
              [
                { vname = "String"; serde_rename = ""; payload = "(String)" };
                { vname = "Value"; serde_rename = ""; payload = "(TomlValue)" };
              ];
            value = "" };
          { kind = "struct"; name = "ComposableRequirementsLayer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "struct"; name = "DomainMergedRequirementsFields"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_enterprise_managed"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_toml_value"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_base_dir"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_path_context"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "into_raw_parts"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "strip_cloud_auth_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_layers/mod.rs"; lines = 16; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/requirements_layers/models.rs"; lines = 61; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "AutoReviewModelsMergeState"; detail = "";
            fields =
              [
                { fname = "slugs"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = false };
                { fname = "source"; rust_type = "Option<RequirementSource>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_layers/network.rs"; lines = 324; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/requirements_layers/permissions.rs"; lines = 85; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "struct"; name = "DenyReadMergeState"; detail = "";
            fields =
              [
                { fname = "deny_read"; rust_type = "Vec<FilesystemDenyReadPattern>"; serde_rename = ""; is_pub = false };
                { fname = "source"; rust_type = "Option<RequirementSource>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_layers/policy_tests.rs"; lines = 1032; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/requirements_layers/rules.rs"; lines = 27; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/requirements_layers/stack.rs"; lines = 532; is_test = false;
      occx_module = "Codex_config_requirements";
      items =
        [
          { kind = "enum"; name = "RequirementsCompositionError"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Parse"; serde_rename = ""; payload = "{ layer_source: RequirementSource, message: String, }" };
                { vname = "ComposedParse"; serde_rename = ""; payload = "{ message: String }" };
                { vname = "Conflict"; serde_rename = ""; payload = "{ field: String, existing_source: RequirementSource, incoming_source: RequirementSource, message: String, }" };
              ];
            value = "" };
          { kind = "struct"; name = "RequirementsLayerStack"; detail = "";
            fields =
              [
                { fname = "layers"; rust_type = "Vec<ComposableRequirementsLayer>"; serde_rename = ""; is_pub = false };
                { fname = "hook_directory_field"; rust_type = "HookDirectoryField"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "compose_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "compose_requirements_for_hostname"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "compose_requirements_with_config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/requirements_layers/stack_tests.rs"; lines = 1575; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/requirements_merge_tests.rs"; lines = 943; is_test = true;
      occx_module = "Codex_config_requirements";
      items =
        [
        ] };
    { path = "config/src/schema.rs"; lines = 333; is_test = false;
      occx_module = "Codex_config_schema";
      items =
        [
          { kind = "enum"; name = "ConfigAskForApproval"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "OnRequest"; serde_rename = ""; payload = "" };
                { vname = "Granular"; serde_rename = ""; payload = "(GranularApprovalConfig)" };
                { vname = "Never"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "fn"; name = "features_schema"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "mcp_servers_schema"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_schema"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "canonicalize"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_schema_json"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "write_config_schema"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/shell_environment_policy.rs"; lines = 174; is_test = false;
      occx_module = "Codex_config_toml_types";
      items =
        [
          { kind = "struct"; name = "ShellEnvironmentPolicyToml"; detail = "";
            fields =
              [
                { fname = "inherit"; rust_type = "Option<ShellEnvironmentPolicyInherit>"; serde_rename = ""; is_pub = true };
                { fname = "ignore_default_excludes"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "exclude"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "set"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "include_only"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "filters"; rust_type = "Option<BTreeMap<String, ShellEnvironmentPolicyFilter>>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_use_profile"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ShellEnvironmentPolicyTomlRaw"; detail = "";
            fields =
              [
                { fname = "inherit"; rust_type = "Option<ShellEnvironmentPolicyInherit>"; serde_rename = ""; is_pub = false };
                { fname = "ignore_default_excludes"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
                { fname = "exclude"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "set"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = false };
                { fname = "include_only"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "filters"; rust_type = "Option<BTreeMap<String, ShellEnvironmentPolicyFilter>>"; serde_rename = ""; is_pub = false };
                { fname = "experimental_use_profile"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ShellEnvironmentPolicyFilterConfigToml"; detail = "";
            fields =
              [
                { fname = "_shell_environment_policy"; rust_type = "()"; serde_rename = "shell_environment_policy"; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_shell_environment_policy_filter_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/shell_environment_policy_tests.rs"; lines = 110; is_test = true;
      occx_module = "Codex_config_toml_types";
      items =
        [
        ] };
    { path = "config/src/skills_config.rs"; lines = 230; is_test = false;
      occx_module = "Codex_config_extensions";
      items =
        [
          { kind = "struct"; name = "SkillConfig"; detail = "";
            fields =
              [
                { fname = "path"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "name"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ScopedSkillsConfig"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "required"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "SkillsConfig"; detail = "default, skip_serializing_if = \"Vec::is_empty\"";
            fields =
              [
                { fname = "catalog_layout"; rust_type = "Option<SkillCatalogLayout>"; serde_rename = ""; is_pub = true };
                { fname = "bundled"; rust_type = "Option<BundledSkillsConfig>"; serde_rename = ""; is_pub = true };
                { fname = "include_instructions"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "max_context_tokens"; rust_type = "Option<NonZeroUsize>"; serde_rename = ""; is_pub = true };
                { fname = "config"; rust_type = "Vec<SkillConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "BundledSkillsConfig"; detail = "default, skip_serializing_if = \"Vec::is_empty\"";
            fields =
              [
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "SkillConfigRuleSelector"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Name"; serde_rename = ""; payload = "(String)" };
                { vname = "Path"; serde_rename = ""; payload = "(PathUri)" };
              ];
            value = "" };
          { kind = "struct"; name = "SkillConfigRule"; detail = "";
            fields =
              [
                { fname = "selector"; rust_type = "SkillConfigRuleSelector"; serde_rename = ""; is_pub = true };
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "SkillConfigRules"; detail = "";
            fields =
              [
                { fname = "entries"; rust_type = "Vec<SkillConfigRule>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "resolve_disabled_paths"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "bundled_skills_enabled_from_stack"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "skill_config_rules_from_stack"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/skills_config_tests.rs"; lines = 281; is_test = true;
      occx_module = "Codex_config_extensions";
      items =
        [
        ] };
    { path = "config/src/state.rs"; lines = 1200; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "enum"; name = "ProjectLayers"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Refreshed"; serde_rename = ""; payload = "" };
                { vname = "FromSession"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ConfigLoadOptions"; detail = "";
            fields =
              [
                { fname = "loader_overrides"; rust_type = "LoaderOverrides"; serde_rename = ""; is_pub = true };
                { fname = "strict_config"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "cloud_config_bundle"; rust_type = "CloudConfigBundleLoader"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LoaderOverrides"; detail = "";
            fields =
              [
                { fname = "feature_policy"; rust_type = "FeaturePolicy"; serde_rename = ""; is_pub = true };
                { fname = "editing_user_config"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "use_memories"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "packaged_defaults_path"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "default_cwd"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "user_config_path"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "user_config_profile"; rust_type = "Option<ProfileV2Name>"; serde_rename = ""; is_pub = true };
                { fname = "managed_config_path"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "system_config_path"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "system_requirements_path"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "ignore_managed_requirements"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "ignore_login_requirements"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "ignore_user_config"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "ignore_project_config"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "ignore_user_and_project_exec_policy_rules"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "managed_preferences_base64"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "macos_managed_config_requirements_base64"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigLayerEntry"; detail = "";
            fields =
              [
                { fname = "name"; rust_type = "ConfigLayerSource"; serde_rename = ""; is_pub = true };
                { fname = "config"; rust_type = "TomlValue"; serde_rename = ""; is_pub = true };
                { fname = "version"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "disabled_reason"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "raw_toml"; rust_type = "Option<RawTomlLayer>"; serde_rename = ""; is_pub = false };
                { fname = "hooks_config_folder_override"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "RawTomlLayer"; detail = "";
            fields =
              [
                { fname = "contents"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "base_dir"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ConfigLayerStack"; detail = "";
            fields =
              [
                { fname = "feature_policy"; rust_type = "FeaturePolicy"; serde_rename = ""; is_pub = false };
                { fname = "user_config_generation"; rust_type = "u64"; serde_rename = ""; is_pub = true };
                { fname = "cloud_config_binding"; rust_type = "Option<crate::CloudConfigBundleBinding>"; serde_rename = ""; is_pub = false };
                { fname = "mcp_ema_cancellation"; rust_type = "crate::McpEmaCancellation"; serde_rename = ""; is_pub = false };
                { fname = "applied_config_server"; rust_type = "Option<std::sync::Arc<crate::ConfigServer>>"; serde_rename = ""; is_pub = false };
                { fname = "model_provider_requirements"; rust_type = "Option<TomlValue>"; serde_rename = ""; is_pub = false };
                { fname = "loaded_model_catalog_pin"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = false };
                { fname = "layers"; rust_type = "Vec<Arc<ConfigLayerEntry>>"; serde_rename = ""; is_pub = false };
                { fname = "guardian_config"; rust_type = "Option<Arc<[GuardianFallbackLayer]>>"; serde_rename = ""; is_pub = false };
                { fname = "managed_guardian_fallback"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "guardian_binding"; rust_type = "Option<crate::CloudConfigBundleBinding>"; serde_rename = ""; is_pub = false };
                { fname = "requirements"; rust_type = "ConfigRequirements"; serde_rename = ""; is_pub = false };
                { fname = "requirements_toml"; rust_type = "Box<ConfigRequirementsToml>"; serde_rename = ""; is_pub = false };
                { fname = "app_tool_preapproval_disabled"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "ignore_user_and_project_exec_policy_rules"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "startup_warnings"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = false };
                { fname = "is_projectless"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "project_trust"; rust_type = "Option<crate::loader::ProjectTrustDecision>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "without_managed_config_for_tests"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_managed_config_path_for_tests"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "user_config_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new_with_raw_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new_disabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_disabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "raw_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "raw_toml_base_dir"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_hooks_config_folder_override"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "metadata"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "as_layer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_folder"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "hooks_config_folder"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new_with_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_project_mitm_profiles"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "permissions_before_project"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "feature_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_app_tool_preapproval_disabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "app_tool_preapproval_disabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_user_and_project_exec_policy_rules_ignored"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ignore_user_and_project_exec_policy_rules"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_cloud_config_binding"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "cloud_config_binding"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_mcp_ema_cancellation"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "mcp_ema_cancellation"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_applied_config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "applied_config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ensure_config_server_applied"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "apply_guardian_policy"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "guardian_policy_binding"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "retain_guardian_policy_from"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "retain_guardian_threshold_inputs_from"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "loaded_model_catalog_is_pinned"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "has_managed_guardian_fallback"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "guardian_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "refresh_mcp_requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_startup_warnings"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "startup_warnings"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_projectless"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_active_user_layer"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_user_config_file"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "effective_user_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "requirements"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "requirements_toml"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_user_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_user_config_profile"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_session_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_session_mcp_servers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_memory_preference"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_session_plugins"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_session_apps"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "rebuild_preserving_session"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_user_layer_from"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "effective_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "required_model_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "origins"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "origins_with_path_filter"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "layers_low_to_high"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "layers_high_to_low"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "all_layers_low_to_high"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "all_layers_high_to_low"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_enabled_config_layers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/state_tests.rs"; lines = 499; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/strict_config.rs"; lines = 408; is_test = false;
      occx_module = "Codex_config_diagnostics";
      items =
        [
          { kind = "fn"; name = "config_error_from_ignored_toml_fields"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_error_from_ignored_toml_value_fields"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_error_from_ignored_toml_value_fields_for_source_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "unknown_tui_toml_value_path"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ignored_toml_value_fields"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_toml_value"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "unknown_feature_toml_value_field"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "status_line_provider_warning"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ignored_config_warning"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/strict_config_tests.rs"; lines = 371; is_test = true;
      occx_module = "Codex_config_diagnostics";
      items =
        [
        ] };
    { path = "config/src/test_support.rs"; lines = 94; is_test = false;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
          { kind = "struct"; name = "CloudConfigBundleFixture"; detail = "";
            fields =
              [
                { fname = "bundle"; rust_type = "CloudConfigBundle"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "enterprise_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "enterprise_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "loader_with_enterprise_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "loader_with_enterprise_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "add_enterprise_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "add_enterprise_config"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "into_bundle"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "into_loader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "WORKLOAD_GRANT"; detail = "&str";
            fields = [];
            variants = [];
            value = "r#\" [[workload_grants]] connection_id = \"ci-read\" federation_rule_id = \"rule-1\" workspace_id = \"workspace-1\" wif_token_endpoint = \"https://auth.example/token\" platform_issuer = \"https://platform.examp" };
        ] };
    { path = "config/src/test_support_tests.rs"; lines = 26; is_test = true;
      occx_module = "Codex_config_layer_stack_state";
      items =
        [
        ] };
    { path = "config/src/thread_config.rs"; lines = 328; is_test = false;
      occx_module = "Codex_config_thread_scoped_config";
      items =
        [
          { kind = "struct"; name = "ThreadConfigContext"; detail = "";
            fields =
              [
                { fname = "thread_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "cwd"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "SessionThreadConfig"; detail = "";
            fields =
              [
                { fname = "model_provider"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_providers"; rust_type = "HashMap<String, ModelProviderInfo>"; serde_rename = ""; is_pub = true };
                { fname = "features"; rust_type = "BTreeMap<String, bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "UserThreadConfig"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "enum"; name = "ThreadConfigSource"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Session"; serde_rename = ""; payload = "(SessionThreadConfig)" };
                { vname = "User"; serde_rename = ""; payload = "(UserThreadConfig)" };
              ];
            value = "" };
          { kind = "enum"; name = "ThreadConfigLoadErrorCode"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Auth"; serde_rename = ""; payload = "" };
                { vname = "Timeout"; serde_rename = ""; payload = "" };
                { vname = "Parse"; serde_rename = ""; payload = "" };
                { vname = "RequestFailed"; serde_rename = ""; payload = "" };
                { vname = "Internal"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ThreadConfigLoadError"; detail = "";
            fields =
              [
                { fname = "code"; rust_type = "ThreadConfigLoadErrorCode"; serde_rename = ""; is_pub = false };
                { fname = "message"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "status_code"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "trait"; name = "ThreadConfigLoader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "struct"; name = "StaticThreadConfigLoader"; detail = "";
            fields =
              [
                { fname = "sources"; rust_type = "Vec<ThreadConfigSource>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "NoopThreadConfigLoader"; detail = "";
            fields = [];
            variants = [];
            value = "unit" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "code"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "type"; name = "ThreadConfigLoaderFuture"; detail = "";
            fields = [];
            variants = [];
            value = "Pin<Box<dyn Future<Output = Result<T, ThreadConfigLoadError>> + Send + 'a>>" };
        ] };
    { path = "config/src/thread_config/proto/codex.thread_config.v1.rs"; lines = 420; is_test = false;
      occx_module = "Codex_config_thread_scoped_config";
      items =
        [
          { kind = "struct"; name = "LoadThreadConfigRequest"; detail = "";
            fields =
              [
                { fname = "thread_id"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "cwd"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LoadThreadConfigResponse"; detail = "";
            fields =
              [
                { fname = "sources"; rust_type = "::prost::alloc::vec::Vec<ThreadConfigSource>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ThreadConfigSource"; detail = "";
            fields =
              [
                { fname = "source"; rust_type = "::core::option::Option<thread_config_source::Source>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "Source"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Session"; serde_rename = ""; payload = "(super::SessionThreadConfig)" };
                { vname = "User"; serde_rename = ""; payload = "(super::UserThreadConfig)" };
              ];
            value = "" };
          { kind = "struct"; name = "SessionThreadConfig"; detail = "";
            fields =
              [
                { fname = "model_provider"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "model_providers"; rust_type = "::prost::alloc::vec::Vec<ModelProvider>"; serde_rename = ""; is_pub = true };
                { fname = "features"; rust_type = "::std::collections::HashMap<::prost::alloc::string::String, bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "UserThreadConfig"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ModelProvider"; detail = "";
            fields =
              [
                { fname = "id"; rust_type = "::prost::alloc::string::String"; serde_rename = ""; is_pub = true };
                { fname = "name"; rust_type = "::prost::alloc::string::String"; serde_rename = ""; is_pub = true };
                { fname = "base_url"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "env_key"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "env_key_instructions"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_bearer_token"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "auth"; rust_type = "::core::option::Option<ModelProviderAuthInfo>"; serde_rename = ""; is_pub = true };
                { fname = "wire_api"; rust_type = "i32"; serde_rename = ""; is_pub = true };
                { fname = "query_params"; rust_type = "::core::option::Option<StringMap>"; serde_rename = ""; is_pub = true };
                { fname = "http_headers"; rust_type = "::core::option::Option<StringMap>"; serde_rename = ""; is_pub = true };
                { fname = "env_http_headers"; rust_type = "::core::option::Option<StringMap>"; serde_rename = ""; is_pub = true };
                { fname = "request_max_retries"; rust_type = "::core::option::Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "stream_max_retries"; rust_type = "::core::option::Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "stream_idle_timeout_ms"; rust_type = "::core::option::Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "websocket_connect_timeout_ms"; rust_type = "::core::option::Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "requires_openai_auth"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "supports_websockets"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "supports_standalone_web_search"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_url"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "project_id"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "location"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "credential_file"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "capabilities"; rust_type = "::core::option::Option<ModelProviderCapabilities>"; serde_rename = ""; is_pub = true };
                { fname = "usage_url"; rust_type = "::core::option::Option<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ModelProviderCapabilities"; detail = "";
            fields =
              [
                { fname = "cyber_access_programs"; rust_type = "::core::option::Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "StringMap"; detail = "";
            fields =
              [
                { fname = "values"; rust_type = "::std::collections::HashMap<::prost::alloc::string::String, ::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ModelProviderAuthInfo"; detail = "";
            fields =
              [
                { fname = "command"; rust_type = "::prost::alloc::string::String"; serde_rename = ""; is_pub = true };
                { fname = "args"; rust_type = "::prost::alloc::vec::Vec<::prost::alloc::string::String>"; serde_rename = ""; is_pub = true };
                { fname = "timeout_ms"; rust_type = "u64"; serde_rename = ""; is_pub = true };
                { fname = "refresh_interval_ms"; rust_type = "u64"; serde_rename = ""; is_pub = true };
                { fname = "cwd"; rust_type = "::prost::alloc::string::String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "WireApi"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Unspecified"; serde_rename = ""; payload = "" };
                { vname = "Responses"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ThreadConfigLoaderClient"; detail = "";
            fields =
              [
                { fname = "inner"; rust_type = "tonic::client::Grpc<T>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "trait"; name = "ThreadConfigLoader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ThreadConfigLoaderServer"; detail = "";
            fields =
              [
                { fname = "inner"; rust_type = "Arc<T>"; serde_rename = ""; is_pub = false };
                { fname = "accept_compression_encodings"; rust_type = "EnabledCompressionEncodings"; serde_rename = ""; is_pub = false };
                { fname = "send_compression_encodings"; rust_type = "EnabledCompressionEncodings"; serde_rename = ""; is_pub = false };
                { fname = "max_decoding_message_size"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = false };
                { fname = "max_encoding_message_size"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "LoadSvc"; detail = "";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "fn"; name = "as_str_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_str_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "connect"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_origin"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "with_interceptor"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "send_compressed"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "accept_compressed"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "max_decoding_message_size"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "max_encoding_message_size"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_arc"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "SERVICE_NAME"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"codex.thread_config.v1.ThreadConfigLoader\"" };
        ] };
    { path = "config/src/thread_config/remote.rs"; lines = 651; is_test = false;
      occx_module = "Codex_config_thread_scoped_config";
      items =
        [
          { kind = "struct"; name = "RemoteThreadConfigLoader"; detail = "";
            fields =
              [
                { fname = "endpoint"; rust_type = "String"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TestServer"; detail = "";
            fields =
              [
                { fname = "sources"; rust_type = "Vec<proto::ThreadConfigSource>"; serde_rename = ""; is_pub = false };
                { fname = "expected_cwd"; rust_type = "String"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/tui_config_tests.rs"; lines = 244; is_test = true;
      occx_module = "Codex_config_tui";
      items =
        [
        ] };
    { path = "config/src/tui_effects.rs"; lines = 38; is_test = false;
      occx_module = "Codex_config_tui";
      items =
        [
          { kind = "struct"; name = "TuiEffects"; detail = "default";
            fields =
              [
                { fname = "starfield"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "shimmer"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "welcome"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "effort"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "progress"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "title"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/tui_keymap.rs"; lines = 971; is_test = false;
      occx_module = "Codex_config_tui";
      items =
        [
          { kind = "struct"; name = "KeybindingSpec"; detail = "transparent";
            fields = [];
            variants = [];
            value = "tuple" };
          { kind = "enum"; name = "KeybindingsSpec"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "One"; serde_rename = ""; payload = "(KeybindingSpec)" };
                { vname = "Many"; serde_rename = ""; payload = "(Vec<KeybindingSpec>)" };
              ];
            value = "" };
          { kind = "struct"; name = "KeybindingsVisitor"; detail = "";
            fields = [];
            variants = [];
            value = "unit" };
          { kind = "struct"; name = "TuiGlobalKeymap"; detail = "";
            fields =
              [
                { fname = "leader"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "change_host"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "choose_cloud_environment"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "focus_main_composer"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "focus_sidebar_content"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "focus_sidebar_tabs"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "hide_pane"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "hide_all_sidebars"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "close_sidebar_tab"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "sidebar_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "sidebar_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "focus_pane_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "focus_pane_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "minimize_pane_width"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "maximize_pane_width"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "equalize_pane_widths"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "resize_panes"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_divider_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_divider_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_pane_zoom"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_agents"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_transcript"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "find_transcript"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "select_transcript"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "focus_activity"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_external_editor"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "copy"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "clear_terminal"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "submit"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "queue"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_shortcuts"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_vim_mode"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_fast_mode"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_raw_output"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_side_conversation"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiChatKeymap"; detail = "";
            fields =
              [
                { fname = "scroll_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "scroll_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_presets"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_voice"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_voice_mute"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "interrupt_turn"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "decrease_reasoning_effort"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "increase_reasoning_effort"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "previous_permission_mode"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "next_permission_mode"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "edit_queued_message"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "prompt_stack_back"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "skip_question"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiComposerKeymap"; detail = "";
            fields =
              [
                { fname = "submit"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "queue"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_shortcuts"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "history_search_previous"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "history_search_next"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "undo"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "redo"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiEditorKeymap"; detail = "";
            fields =
              [
                { fname = "insert_newline"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_word_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_word_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_line_start"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_backward_word"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_forward_word"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "kill_line_start"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "kill_whole_line"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "kill_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "yank"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiVimNormalKeymap"; detail = "";
            fields =
              [
                { fname = "enter_insert"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "append_after_cursor"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "append_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "insert_line_start"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_line_below"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_line_above"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "enter_replace_mode"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_word_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_word_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_word_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_line_start"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "find_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "find_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "till_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "till_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "jump_top"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "jump_bottom"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_char"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "replace_char"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_case"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "repeat_last_change"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "substitute_char"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_to_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "change_to_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "yank_line"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete_char_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "substitute_line"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "paste_before"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "paste_after"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "start_delete_operator"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "start_yank_operator"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "start_change_operator"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "undo"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "redo"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "cancel_operator"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiVimOperatorKeymap"; detail = "";
            fields =
              [
                { fname = "delete_line"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "yank_line"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_word_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_word_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_word_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_line_start"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_line_end"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_find_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_find_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_till_forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_till_backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_jump_top"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "motion_jump_bottom"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "select_inner_text_object"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "select_around_text_object"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "cancel"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiVimSearchKeymap"; detail = "";
            fields =
              [
                { fname = "forward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "backward"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "next"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "previous"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiVimTextObjectKeymap"; detail = "";
            fields =
              [
                { fname = "word"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "big_word"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "parentheses"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "brackets"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "braces"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "double_quote"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "single_quote"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "backtick"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "cancel"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiPagerKeymap"; detail = "";
            fields =
              [
                { fname = "scroll_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "scroll_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "page_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "page_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "half_page_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "half_page_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "jump_top"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "jump_bottom"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "close"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "close_transcript"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "find"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "mark_markdown"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiListKeymap"; detail = "";
            fields =
              [
                { fname = "move_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_left"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "move_right"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "page_up"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "page_down"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "jump_top"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "jump_bottom"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "accept"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "cancel"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiAgentsKeymap"; detail = "";
            fields =
              [
                { fname = "next_group"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "previous_group"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "resume"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "search"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "new_task"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "new_worktree"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "fork"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "rename"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "stop"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "archive"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "delete"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "hide"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_pin"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "toggle_grouping"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiApprovalKeymap"; detail = "";
            fields =
              [
                { fname = "open_fullscreen"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "open_thread"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "approve"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "approve_for_session"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "approve_for_prefix"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "deny"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "decline"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
                { fname = "cancel"; rust_type = "Option<KeybindingsSpec>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TuiKeymap"; detail = "";
            fields =
              [
                { fname = "global"; rust_type = "TuiGlobalKeymap"; serde_rename = ""; is_pub = true };
                { fname = "chat"; rust_type = "TuiChatKeymap"; serde_rename = ""; is_pub = true };
                { fname = "composer"; rust_type = "TuiComposerKeymap"; serde_rename = ""; is_pub = true };
                { fname = "editor"; rust_type = "TuiEditorKeymap"; serde_rename = ""; is_pub = true };
                { fname = "vim_normal"; rust_type = "TuiVimNormalKeymap"; serde_rename = ""; is_pub = true };
                { fname = "vim_operator"; rust_type = "TuiVimOperatorKeymap"; serde_rename = ""; is_pub = true };
                { fname = "vim_search"; rust_type = "TuiVimSearchKeymap"; serde_rename = ""; is_pub = true };
                { fname = "vim_text_object"; rust_type = "TuiVimTextObjectKeymap"; serde_rename = ""; is_pub = true };
                { fname = "pager"; rust_type = "TuiPagerKeymap"; serde_rename = ""; is_pub = true };
                { fname = "list"; rust_type = "TuiListKeymap"; serde_rename = ""; is_pub = true };
                { fname = "agents"; rust_type = "TuiAgentsKeymap"; serde_rename = ""; is_pub = true };
                { fname = "approval"; rust_type = "TuiApprovalKeymap"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_literal_character"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "as_str"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "specs"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "MAX_FUNCTION_KEY"; detail = "u8";
            fields = [];
            variants = [];
            value = "24" };
        ] };
    { path = "config/src/tui_keymap_chord_tests.rs"; lines = 94; is_test = true;
      occx_module = "Codex_config_tui";
      items =
        [
        ] };
    { path = "config/src/tui_mouse_scroll.rs"; lines = 27; is_test = false;
      occx_module = "Codex_config_tui";
      items =
        [
          { kind = "fn"; name = "schema"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "deserialize"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/tui_rendering.rs"; lines = 32; is_test = false;
      occx_module = "Codex_config_tui";
      items =
        [
          { kind = "struct"; name = "TuiRendering"; detail = "default";
            fields =
              [
                { fname = "mermaid"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "math"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "tables"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "lists"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "config/src/types.rs"; lines = 1419; is_test = false;
      occx_module = "Codex_config_toml_types";
      items =
        [
          { kind = "enum"; name = "ImageGenerationPromptGuidance"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Control"; serde_rename = ""; payload = "" };
                { vname = "Contextual"; serde_rename = ""; payload = "" };
                { vname = "MinimalRewrite"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ImageGenerationSettings"; detail = "";
            fields =
              [
                { fname = "provider"; rust_type = "codex_model_provider_info::ModelProviderInfo"; serde_rename = ""; is_pub = true };
                { fname = "http_client_factory"; rust_type = "codex_http_client::HttpClientFactory"; serde_rename = ""; is_pub = true };
                { fname = "gif_enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "per_environment_context"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "deferred"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "prompt_guidance"; rust_type = "ImageGenerationPromptGuidance"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "AgentsOverviewGrouping"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Project"; serde_rename = ""; payload = "" };
                { vname = "Status"; serde_rename = ""; payload = "" };
                { vname = "Model"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "SessionPickerViewMode"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Comfortable"; serde_rename = ""; payload = "" };
                { vname = "Dense"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "ResumeCwdMode"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Current"; serde_rename = ""; payload = "" };
                { vname = "Session"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "AuthCredentialsStoreMode"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "File"; serde_rename = ""; payload = "" };
                { vname = "Keyring"; serde_rename = ""; payload = "" };
                { vname = "Auto"; serde_rename = ""; payload = "" };
                { vname = "Ephemeral"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "OAuthCredentialsStoreMode"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Auto"; serde_rename = ""; payload = "" };
                { vname = "File"; serde_rename = ""; payload = "" };
                { vname = "Keyring"; serde_rename = ""; payload = "" };
                { vname = "Disabled"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "AuthKeyringBackendKind"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Direct"; serde_rename = ""; payload = "" };
                { vname = "Secrets"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "WindowsSandboxModeToml"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Elevated"; serde_rename = ""; payload = "" };
                { vname = "Unelevated"; serde_rename = ""; payload = "" };
                { vname = "Mxc"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "WindowsToml"; detail = "";
            fields =
              [
                { fname = "sandbox"; rust_type = "Option<WindowsSandboxModeToml>"; serde_rename = ""; is_pub = true };
                { fname = "allow_mxc"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "UriBasedFileOpener"; detail = "";
            fields = [];
            variants =
              [
                { vname = "VsCode"; serde_rename = "vscode"; payload = "" };
                { vname = "VsCodeInsiders"; serde_rename = "vscode-insiders"; payload = "" };
                { vname = "Windsurf"; serde_rename = "windsurf"; payload = "" };
                { vname = "Cursor"; serde_rename = "cursor"; payload = "" };
                { vname = "None"; serde_rename = "none"; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "History"; detail = "default";
            fields =
              [
                { fname = "persistence"; rust_type = "HistoryPersistence"; serde_rename = ""; is_pub = true };
                { fname = "max_bytes"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "HistoryPersistence"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "SaveAll"; serde_rename = ""; payload = "" };
                { vname = "None"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "AnalyticsConfigToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "FeedbackConfigToml"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "ToolSuggestDiscoverableType"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Connector"; serde_rename = ""; payload = "" };
                { vname = "Plugin"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ToolSuggestDiscoverable"; detail = "";
            fields =
              [
                { fname = "kind"; rust_type = "ToolSuggestDiscoverableType"; serde_rename = "type"; is_pub = true };
                { fname = "id"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ToolSuggestDisabledTool"; detail = "rename = \"type\"";
            fields =
              [
                { fname = "kind"; rust_type = "ToolSuggestDiscoverableType"; serde_rename = "type"; is_pub = true };
                { fname = "id"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ToolSuggestConfig"; detail = "";
            fields =
              [
                { fname = "discoverables"; rust_type = "Vec<ToolSuggestDiscoverable>"; serde_rename = ""; is_pub = true };
                { fname = "disabled_tools"; rust_type = "Vec<ToolSuggestDisabledTool>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "MemoriesToml"; detail = "";
            fields =
              [
                { fname = "version"; rust_type = "Option<MemoryVersion>"; serde_rename = ""; is_pub = true };
                { fname = "dual_write"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "disable_on_external_context"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "generate_memories"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "use_memories"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "dedicated_tools"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "max_raw_memories_for_consolidation"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "max_unused_days"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "max_rollout_age_days"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "max_rollouts_per_startup"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
                { fname = "min_rollout_idle_hours"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "min_rate_limit_remaining_percent"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "extract_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "consolidation_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "consolidation_service_tier"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "MemoriesConfig"; detail = "";
            fields =
              [
                { fname = "version"; rust_type = "MemoryVersion"; serde_rename = ""; is_pub = true };
                { fname = "dual_write"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "disable_on_external_context"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "generate_memories"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "use_memories"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "dedicated_tools"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "max_raw_memories_for_consolidation"; rust_type = "usize"; serde_rename = ""; is_pub = true };
                { fname = "max_unused_days"; rust_type = "i64"; serde_rename = ""; is_pub = true };
                { fname = "max_rollout_age_days"; rust_type = "i64"; serde_rename = ""; is_pub = true };
                { fname = "max_rollouts_per_startup"; rust_type = "usize"; serde_rename = ""; is_pub = true };
                { fname = "min_rollout_idle_hours"; rust_type = "i64"; serde_rename = ""; is_pub = true };
                { fname = "min_rate_limit_remaining_percent"; rust_type = "i64"; serde_rename = ""; is_pub = true };
                { fname = "extract_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "consolidation_model"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "consolidation_service_tier"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppsDefaultConfig"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
                { fname = "destructive_enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "open_world_enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppToolConfig"; detail = "default, skip_serializing_if = \"Option::is_none\"";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppToolsConfig"; detail = "default, skip_serializing_if = \"Option::is_none\"";
            fields =
              [
                { fname = "tools"; rust_type = "HashMap<String, AppToolConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppLinkConfig"; detail = "";
            fields =
              [
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppLinksConfig"; detail = "default, skip_serializing_if = \"Option::is_none\"";
            fields =
              [
                { fname = "links"; rust_type = "HashMap<String, AppLinkConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppConfig"; detail = "default, flatten";
            fields =
              [
                { fname = "enabled"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "omit_tools_from"; rust_type = "Option<Vec<ToolExposureSurface>>"; serde_rename = ""; is_pub = true };
                { fname = "approvals_reviewer"; rust_type = "Option<ApprovalsReviewer>"; serde_rename = ""; is_pub = true };
                { fname = "destructive_enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "open_world_enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "Option<AppToolsConfig>"; serde_rename = ""; is_pub = true };
                { fname = "links"; rust_type = "Option<AppLinksConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AppsConfigToml"; detail = "default, skip_serializing_if = \"Option::is_none\"";
            fields =
              [
                { fname = "default"; rust_type = "Option<AppsDefaultConfig>"; serde_rename = "_default"; is_pub = true };
                { fname = "apps"; rust_type = "HashMap<String, AppConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "OtelHttpProtocol"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Binary"; serde_rename = ""; payload = "" };
                { vname = "Json"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "OtelTlsConfig"; detail = "rename_all = \"kebab-case\"";
            fields =
              [
                { fname = "ca_certificate"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "client_certificate"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "client_private_key"; rust_type = "Option<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "OtelExporterKind"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "None"; serde_rename = ""; payload = "" };
                { vname = "Gateway"; serde_rename = ""; payload = "" };
                { vname = "Statsig"; serde_rename = ""; payload = "" };
                { vname = "OtlpHttp"; serde_rename = ""; payload = "{ endpoint: String, headers: HashMap<String, RedactedString>, protocol: OtelHttpProtocol, tls: Option<OtelTlsConfig>, }" };
                { vname = "OtlpGrpc"; serde_rename = ""; payload = "{ endpoint: String, headers: HashMap<String, RedactedString>, tls: Option<OtelTlsConfig>, }" };
              ];
            value = "" };
          { kind = "struct"; name = "OtelConfigToml"; detail = "";
            fields =
              [
                { fname = "headers_helper"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "headers_helper_refresh_interval_ms"; rust_type = "Option<NonZeroU64>"; serde_rename = ""; is_pub = true };
                { fname = "tool_result"; rust_type = "Option<codex_protocol::config_types::ToolResultLogConfig>"; serde_rename = ""; is_pub = true };
                { fname = "log_sse_deltas"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_user_prompt"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_agent_responses"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "log_guardian_assessments"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "environment"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "exporter"; rust_type = "Option<OtelExporterKind>"; serde_rename = ""; is_pub = true };
                { fname = "trace_exporter"; rust_type = "Option<OtelExporterKind>"; serde_rename = ""; is_pub = true };
                { fname = "metrics_exporter"; rust_type = "Option<OtelExporterKind>"; serde_rename = ""; is_pub = true };
                { fname = "span_attributes"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "resource_attributes"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "tracestate"; rust_type = "Option<BTreeMap<String, BTreeMap<String, String>>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "OtelConfig"; detail = "";
            fields =
              [
                { fname = "headers_helper"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "headers_helper_refresh_interval_ms"; rust_type = "Option<NonZeroU64>"; serde_rename = ""; is_pub = true };
                { fname = "tool_result"; rust_type = "codex_protocol::config_types::ToolResultLogConfig"; serde_rename = ""; is_pub = true };
                { fname = "log_sse_deltas"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "log_user_prompt"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "log_agent_responses"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "log_guardian_assessments"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "environment"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "exporter"; rust_type = "OtelExporterKind"; serde_rename = ""; is_pub = true };
                { fname = "trace_exporter"; rust_type = "OtelExporterKind"; serde_rename = ""; is_pub = true };
                { fname = "metrics_exporter"; rust_type = "OtelExporterKind"; serde_rename = ""; is_pub = true };
                { fname = "span_attributes"; rust_type = "HashMap<String, String>"; serde_rename = ""; is_pub = true };
                { fname = "resource_attributes"; rust_type = "HashMap<String, String>"; serde_rename = ""; is_pub = true };
                { fname = "tracestate"; rust_type = "BTreeMap<String, BTreeMap<String, String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "Notifications"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Enabled"; serde_rename = ""; payload = "(bool)" };
                { vname = "Custom"; serde_rename = ""; payload = "(Vec<String>)" };
              ];
            value = "" };
          { kind = "enum"; name = "NotificationMethod"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Auto"; serde_rename = ""; payload = "" };
                { vname = "Osc9"; serde_rename = ""; payload = "" };
                { vname = "Osc777"; serde_rename = ""; payload = "" };
                { vname = "Bel"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "NotificationCondition"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Unfocused"; serde_rename = ""; payload = "" };
                { vname = "Always"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "TuiPetAnchor"; detail = "rename_all = \"kebab-case\"";
            fields = [];
            variants =
              [
                { vname = "Composer"; serde_rename = ""; payload = "" };
                { vname = "ScreenBottom"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "RightClickPaste"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Auto"; serde_rename = ""; payload = "" };
                { vname = "On"; serde_rename = ""; payload = "" };
                { vname = "Off"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "CopyOnSelect"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Auto"; serde_rename = ""; payload = "" };
                { vname = "Always"; serde_rename = ""; payload = "" };
                { vname = "Never"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "TuiNotificationSettings"; detail = "";
            fields =
              [
                { fname = "notifications"; rust_type = "Notifications"; serde_rename = "notifications"; is_pub = true };
                { fname = "method"; rust_type = "NotificationMethod"; serde_rename = "notification_method"; is_pub = true };
                { fname = "condition"; rust_type = "NotificationCondition"; serde_rename = "notification_condition"; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ModelAvailabilityNuxConfig"; detail = "default, rename = \"notification_condition\"";
            fields =
              [
                { fname = "shown_count"; rust_type = "HashMap<String, u32>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "QuickDial"; detail = "";
            fields =
              [
                { fname = "input"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "label"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "StatusLineProviderId"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "server"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "tool"; rust_type = "String"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "StatusLineSelection"; detail = "untagged";
            fields = [];
            variants =
              [
                { vname = "Builtin"; serde_rename = ""; payload = "(BuiltinStatusLine)" };
                { vname = "Mcp"; serde_rename = ""; payload = "(StatusLineProviderId)" };
              ];
            value = "" };
          { kind = "enum"; name = "BuiltinStatusLine"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Default"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "Tui"; detail = "";
            fields =
              [
                { fname = "default_hosts"; rust_type = "BTreeMap<String, BTreeMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "default_cloud_environments"; rust_type = "BTreeMap<String, BTreeMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "notification_settings"; rust_type = "TuiNotificationSettings"; serde_rename = ""; is_pub = true };
                { fname = "animations"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "screen_reader_detection_done"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "effects"; rust_type = "TuiEffects"; serde_rename = ""; is_pub = true };
                { fname = "rendering"; rust_type = "TuiRendering"; serde_rename = ""; is_pub = true };
                { fname = "show_tooltips"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "show_server_version_notice"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "auto_recap"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "recap_2026_seen"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "disable_paste_burst"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "vim_mode_default"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "question_esc_back"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "raw_output_mode"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "fullscreen_transcript"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "collapse_turn_details"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "max_conversation_width"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "sidebar_width_percent"; rust_type = "Option<u8>"; serde_rename = ""; is_pub = true };
                { fname = "mouse_scroll_speed"; rust_type = "Option<f64>"; serde_rename = ""; is_pub = true };
                { fname = "copy_on_select"; rust_type = "CopyOnSelect"; serde_rename = ""; is_pub = true };
                { fname = "copy_on_select_clear_selection"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "right_click_paste"; rust_type = "RightClickPaste"; serde_rename = ""; is_pub = true };
                { fname = "alternate_screen"; rust_type = "AltScreenMode"; serde_rename = ""; is_pub = true };
                { fname = "status_line"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "status_line_provider"; rust_type = "Option<Box<StatusLineSelection>>"; serde_rename = ""; is_pub = true };
                { fname = "status_line_use_colors"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "terminal_title"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "theme"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "pet"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "pet_anchor"; rust_type = "TuiPetAnchor"; serde_rename = ""; is_pub = true };
                { fname = "session_picker_view"; rust_type = "Option<SessionPickerViewMode>"; serde_rename = ""; is_pub = true };
                { fname = "agents_overview_grouping"; rust_type = "AgentsOverviewGrouping"; serde_rename = ""; is_pub = true };
                { fname = "close_command_center_on_chat_switch"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "resume_cwd"; rust_type = "Option<ResumeCwdMode>"; serde_rename = ""; is_pub = true };
                { fname = "keymap"; rust_type = "TuiKeymap"; serde_rename = ""; is_pub = true };
                { fname = "quick_dials"; rust_type = "BTreeMap<String, QuickDial>"; serde_rename = ""; is_pub = true };
                { fname = "model_availability_nux"; rust_type = "ModelAvailabilityNuxConfig"; serde_rename = ""; is_pub = true };
                { fname = "terminal_resize_reflow_max_rows"; rust_type = "Option<usize>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ExternalConfigMigrationPrompts"; detail = "";
            fields =
              [
                { fname = "home"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "home_last_prompted_at"; rust_type = "Option<i64>"; serde_rename = ""; is_pub = true };
                { fname = "projects"; rust_type = "BTreeMap<String, bool>"; serde_rename = ""; is_pub = true };
                { fname = "project_last_prompted_at"; rust_type = "BTreeMap<String, i64>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "Notice"; detail = "default";
            fields =
              [
                { fname = "hide_gov_cloud_guidance"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "hide_full_access_warning"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "hide_world_writable_warning"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "fast_default_opt_out"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "hide_rate_limit_model_nudge"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "hide_gpt5_1_migration_prompt"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "hide_gpt_5_1_codex_max_migration_prompt"; rust_type = "Option<bool>"; serde_rename = "hide_gpt-5.1-codex-max_migration_prompt"; is_pub = true };
                { fname = "model_migrations"; rust_type = "BTreeMap<String, String>"; serde_rename = ""; is_pub = true };
                { fname = "external_config_migration_prompts"; rust_type = "ExternalConfigMigrationPrompts"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PluginsConfigToml"; detail = "";
            fields =
              [
                { fname = "default"; rust_type = "Option<PluginsDefaultConfig>"; serde_rename = ""; is_pub = true };
                { fname = "plugins"; rust_type = "HashMap<String, PluginConfig>"; serde_rename = "_default"; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PluginConfig"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "remote_plugin_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "release_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "auto_provision"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "mcp_servers"; rust_type = "HashMap<String, PluginMcpServerConfig>"; serde_rename = ""; is_pub = true };
                { fname = "apps"; rust_type = "HashMap<String, AppConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PluginMcpServerConfig"; detail = "";
            fields =
              [
                { fname = "enabled"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "has_unsupported_ema_auth"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "default_tools_approval_mode"; rust_type = "Option<AppToolApproval>"; serde_rename = "ema_auth"; is_pub = true };
                { fname = "enabled_tools"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "disabled_tools"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
                { fname = "tools"; rust_type = "HashMap<String, McpServerToolConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "MarketplaceConfig"; detail = "";
            fields =
              [
                { fname = "auto_update"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "last_updated"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "last_revision"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "source_type"; rust_type = "Option<MarketplaceSourceType>"; serde_rename = ""; is_pub = true };
                { fname = "source"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "ref_name"; rust_type = "Option<String>"; serde_rename = "ref"; is_pub = true };
                { fname = "sparse_paths"; rust_type = "Option<Vec<String>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "MarketplaceSourceType"; detail = "default; rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Git"; serde_rename = ""; payload = "" };
                { vname = "Local"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "SandboxWorkspaceWrite"; detail = "";
            fields =
              [
                { fname = "writable_roots"; rust_type = "Vec<AbsolutePathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "network_access"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "exclude_tmpdir_env_var"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "exclude_slash_tmp"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "plugin"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "connector"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "normalized"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "for_tool"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "remove_tool_preapprovals"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_explicit_otlp"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "agent_response_logging_enabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "guardian_assessment_logging_enabled"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "allows_plugin"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "DEFAULT_OTEL_ENVIRONMENT"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"dev\"" };
          { kind = "const"; name = "DEFAULT_MEMORIES_MAX_ROLLOUTS_PER_STARTUP"; detail = "usize";
            fields = [];
            variants = [];
            value = "2" };
          { kind = "const"; name = "DEFAULT_MEMORIES_MAX_ROLLOUT_AGE_DAYS"; detail = "i64";
            fields = [];
            variants = [];
            value = "10" };
          { kind = "const"; name = "DEFAULT_MEMORIES_MIN_ROLLOUT_IDLE_HOURS"; detail = "i64";
            fields = [];
            variants = [];
            value = "6" };
          { kind = "const"; name = "DEFAULT_MEMORIES_MIN_RATE_LIMIT_REMAINING_PERCENT"; detail = "i64";
            fields = [];
            variants = [];
            value = "25" };
          { kind = "const"; name = "DEFAULT_MEMORIES_MAX_RAW_MEMORIES_FOR_CONSOLIDATION"; detail = "usize";
            fields = [];
            variants = [];
            value = "256" };
          { kind = "const"; name = "DEFAULT_MEMORIES_MAX_UNUSED_DAYS"; detail = "i64";
            fields = [];
            variants = [];
            value = "30" };
          { kind = "const"; name = "NAMESPACE"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"image_gen\"" };
          { kind = "const"; name = "DEFAULT_TERMINAL_RESIZE_REFLOW_FALLBACK_MAX_ROWS"; detail = "usize";
            fields = [];
            variants = [];
            value = "1_000" };
        ] };
    { path = "config/src/types_tests.rs"; lines = 223; is_test = true;
      occx_module = "Codex_config_toml_types";
      items =
        [
        ] };
    { path = "config/src/workspace_announcements.rs"; lines = 81; is_test = false;
      occx_module = "Codex_config_tui";
      items =
        [
          { kind = "struct"; name = "WorkspaceAnnouncementToml"; detail = "remote = \"Self\"";
            fields =
              [
                { fname = "id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "message"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "title"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "button_label"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AnnouncementVisitor"; detail = "";
            fields = [];
            variants = [];
            value = "unit" };
          { kind = "fn"; name = "deserialize"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/backend.rs"; lines = 208; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "enum"; name = "RetryableFailureKind"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Request"; serde_rename = ""; payload = "{ status_code: Option<u16> }" };
                { vname = "AuthRecovery"; serde_rename = ""; payload = "{ status_code: Option<u16> }" };
              ];
            value = "" };
          { kind = "enum"; name = "BundleRequestError"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Policy"; serde_rename = ""; payload = "(codex_http_client::NetworkPolicyDenied)" };
                { vname = "Fatal"; serde_rename = ""; payload = "{ error: codex_config::CloudConfigBundleLoadError, metric_reason: Option<&'static str>, }" };
                { vname = "Retryable"; serde_rename = ""; payload = "(RetryableFailureKind)" };
                { vname = "Unauthorized"; serde_rename = ""; payload = "{ status_code: Option<u16>, message: String, }" };
              ];
            value = "" };
          { kind = "trait"; name = "BundleClient"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "struct"; name = "BackendBundleClient"; detail = "";
            fields =
              [
                { fname = "base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = false };
                { fname = "http_client_factory"; rust_type = "HttpClientFactory"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "status_code"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "auth_failure"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "configured_discovery_url"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "account_check_base_url"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "policy_base_url"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "policy_client_factory"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "fetch_bundle"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "bundle_from_response"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/bundle_loader.rs"; lines = 345; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "enum"; name = "ConfigServerLoginMethod"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Browser"; serde_rename = ""; payload = "" };
                { vname = "DeviceCode"; serde_rename = ""; payload = "{ present: fn(&OAuthDeviceCodePrompt), browser_fallback: Option<fn(&str)>, }" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleLoaderLifetime"; detail = "";
            fields =
              [
                { fname = "service"; rust_type = "Arc<CloudConfigBundleService<C>>"; serde_rename = ""; is_pub = false };
                { fname = "refresh_task"; rust_type = "AbortHandle"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_config_auth_manager"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_server_sign_in_message"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_server_device_code_message"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "login_to_config_server_if_missing"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "sign_in"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_config_bundle_loader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "saved_account_config_bundle_loader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_config_bundle_loader_for_storage"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "chatgpt_config_bundle_loader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_config_bundle_loader_for_service"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "chatgpt_config_bundle_loader_for_storage"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_config_bundle_loader_for_auth"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "chatgpt_config_bundle_loader_for_storage_without_cache"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/cache.rs"; lines = 293; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "struct"; name = "CloudConfigBundleCache"; detail = "";
            fields =
              [
                { fname = "path"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "StagedCloudConfigBundleCache"; detail = "";
            fields =
              [
                { fname = "temporary"; rust_type = "NamedTempFile"; serde_rename = ""; is_pub = false };
                { fname = "destination"; rust_type = "PathBuf"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "CacheLoadStatus"; detail = "";
            fields = [];
            variants =
              [
                { vname = "AuthIdentityIncomplete"; serde_rename = ""; payload = "" };
                { vname = "CacheFileNotFound"; serde_rename = ""; payload = "" };
                { vname = "CacheReadFailed"; serde_rename = ""; payload = "(String)" };
                { vname = "CacheParseFailed"; serde_rename = ""; payload = "(String)" };
                { vname = "CacheSignatureInvalid"; serde_rename = ""; payload = "" };
                { vname = "CacheIdentityIncomplete"; serde_rename = ""; payload = "" };
                { vname = "CacheIdentityMismatch"; serde_rename = ""; payload = "" };
                { vname = "CacheVersionUnsupported"; serde_rename = ""; payload = "(u32)" };
                { vname = "CacheExpired"; serde_rename = ""; payload = "" };
                { vname = "CacheInvalidBundle"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleCacheError"; detail = "";
            fields = [];
            variants = [];
            value = "unit" };
          { kind = "struct"; name = "CloudConfigBundleCacheFile"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleCacheSignedPayload"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/cache_tests.rs"; lines = 213; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "cloud-config/src/chatgpt.rs"; lines = 110; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "struct"; name = "ChatGptSource"; detail = "";
            fields =
              [
                { fname = "auth_manager"; rust_type = "Arc<AuthManager>"; serde_rename = ""; is_pub = true };
                { fname = "client"; rust_type = "Arc<C>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "managed_config_eligible"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/config_server.rs"; lines = 518; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "struct"; name = "ConfigServerSource"; detail = "";
            fields =
              [
                { fname = "cache_namespace"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "client"; rust_type = "BackendClient"; serde_rename = ""; is_pub = false };
                { fname = "auth"; rust_type = "Option<OAuthSessionManager>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_server_bundle_loader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "ensure_config_server_login"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "login_to_config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "anonymous_config_server_bundle_loader"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "config_server_auth_manager"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/config_server_tests.rs"; lines = 561; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "cloud-config/src/config_source.rs"; lines = 44; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "trait"; name = "BundleSource"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/discovery.rs"; lines = 115; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "fn"; name = "resolve_config_server"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/discovery_tests.rs"; lines = 287; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "cloud-config/src/lib.rs"; lines = 36; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "cloud-config/src/metrics.rs"; lines = 96; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "fn"; name = "emit_fetch_attempt_metric"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "emit_fetch_final_metric"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "emit_load_metric"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "bundle_shape_tag"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/service.rs"; lines = 561; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "enum"; name = "CachedBundleLookup"; detail = "";
            fields = [];
            variants =
              [
                { vname = "Hit"; serde_rename = ""; payload = "(Option<CloudConfigBundle>)" };
                { vname = "Miss"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "CloudConfigBundleService"; detail = "";
            fields =
              [
                { fname = "source"; rust_type = "S"; serde_rename = ""; is_pub = true };
                { fname = "cache"; rust_type = "CloudConfigBundleCache"; serde_rename = ""; is_pub = false };
                { fname = "cache_enabled"; rust_type = "bool"; serde_rename = ""; is_pub = false };
                { fname = "codex_home"; rust_type = "AbsolutePathBuf"; serde_rename = ""; is_pub = false };
                { fname = "timeout"; rust_type = "Duration"; serde_rename = ""; is_pub = false };
                { fname = "latest_bundle"; rust_type = "OnceCell<Mutex<CloudConfigBundleSnapshot>>"; serde_rename = ""; is_pub = false };
                { fname = "policy"; rust_type = "CloudConfigBundlePolicy"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "new"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "from_source"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "without_cache"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_for_login"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_latest"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "get_latest_snapshot"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "load_startup_bundle_with_timeout"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "refresh_cache_in_background"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "CLOUD_CONFIG_BUNDLE_TIMEOUT"; detail = "Duration";
            fields = [];
            variants = [];
            value = "Duration::from_secs(20)" };
        ] };
    { path = "cloud-config/src/service_tests.rs"; lines = 1877; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "struct"; name = "StaticBundleClient"; detail = "";
            fields =
              [
                { fname = "bundle"; rust_type = "CloudConfigBundle"; serde_rename = ""; is_pub = false };
                { fname = "request_count"; rust_type = "AtomicUsize"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "PendingBundleClient"; detail = "";
            fields = [];
            variants = [];
            value = "unit" };
          { kind = "struct"; name = "NotifyingPendingBundleClient"; detail = "";
            fields =
              [
                { fname = "request_started"; rust_type = "Arc<tokio::sync::Notify>"; serde_rename = ""; is_pub = false };
                { fname = "request_cancelled"; rust_type = "Arc<tokio::sync::Notify>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "SequenceBundleClient"; detail = "";
            fields =
              [
                { fname = "responses"; rust_type = "tokio::sync::Mutex<VecDeque<Result<CloudConfigBundle, BundleRequestError>>>"; serde_rename = ""; is_pub = false };
                { fname = "request_count"; rust_type = "AtomicUsize"; serde_rename = ""; is_pub = false };
                { fname = "request_started"; rust_type = "tokio::sync::Notify"; serde_rename = ""; is_pub = false };
                { fname = "timeout_attempts"; rust_type = "usize"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TokenBundleClient"; detail = "";
            fields =
              [
                { fname = "expected_token"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "bundle"; rust_type = "CloudConfigBundle"; serde_rename = ""; is_pub = false };
                { fname = "request_count"; rust_type = "AtomicUsize"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "UnauthorizedBundleClient"; detail = "";
            fields =
              [
                { fname = "message"; rust_type = "String"; serde_rename = ""; is_pub = false };
                { fname = "request_count"; rust_type = "AtomicUsize"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "TestExternalChatgptAuth"; detail = "";
            fields =
              [
                { fname = "current"; rust_type = "RwLock<CodexAuth>"; serde_rename = ""; is_pub = false };
                { fname = "refreshed"; rust_type = "CodexAuth"; serde_rename = ""; is_pub = false };
                { fname = "refresh_count"; rust_type = "AtomicUsize"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/validation.rs"; lines = 43; is_test = false;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
          { kind = "fn"; name = "validate_bundle"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "cloud-config/src/validation_tests.rs"; lines = 112; is_test = true;
      occx_module = "Codex_config_cloud_bundle_delivery";
      items =
        [
        ] };
    { path = "config-schema/src/main.rs"; lines = 44; is_test = false;
      occx_module = "Codex_config_schema";
      items =
        [
          { kind = "struct"; name = "Args"; detail = "";
            fields =
              [
                { fname = "out"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = false };
              ];
            variants = [];
            value = "" };
        ] };
    { path = "model-provider-info/src/capabilities.rs"; lines = 37; is_test = false;
      occx_module = "Codex_config_model_provider";
      items =
        [
          { kind = "struct"; name = "ModelProviderCapabilities"; detail = "";
            fields =
              [
                { fname = "cyber_access_programs"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "external_web_access"; rust_type = "Option<bool>"; serde_rename = ""; is_pub = true };
                { fname = "remote_compaction"; rust_type = "Option<RemoteCompactionSupport>"; serde_rename = ""; is_pub = true };
                { fname = "tool_search_fallback"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "RemoteCompactionSupport"; detail = "rename_all = \"snake_case\"";
            fields = [];
            variants =
              [
                { vname = "Unsupported"; serde_rename = ""; payload = "" };
                { vname = "V2"; serde_rename = ""; payload = "" };
              ];
            value = "" };
        ] };
    { path = "model-provider-info/src/gateway_oauth.rs"; lines = 327; is_test = false;
      occx_module = "Codex_config_model_provider";
      items =
        [
          { kind = "enum"; name = "GatewayOAuthConfig"; detail = "";
            fields = [];
            variants =
              [
                { vname = "OAuth"; serde_rename = ""; payload = "(GatewayOAuthSettings)" };
                { vname = "Export"; serde_rename = ""; payload = "{ credential_export: CredentialExportConfig, delivery: GatewayOAuthDelivery, openai_delivery: Option<Box<OpenAiDelivery>>, }" };
              ];
            value = "" };
          { kind = "struct"; name = "GatewayOAuthSettings"; detail = "skip_serializing_if = \"Option::is_none\"; deny_unknown_fields";
            fields =
              [
                { fname = "authorization_url"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "device_authorization_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "token_url"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "client_id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "resource"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "scopes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "redirect_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "credentials_store"; rust_type = "OAuthCredentialsStore"; serde_rename = ""; is_pub = true };
                { fname = "delivery"; rust_type = "GatewayOAuthDelivery"; serde_rename = ""; is_pub = true };
                { fname = "openai_delivery"; rust_type = "Option<Box<OpenAiDelivery>>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "GatewayOAuthDelivery"; detail = "tag = \"kind\", rename_all = \"snake_case\", deny_unknown_fields";
            fields = [];
            variants =
              [
                { vname = "Header"; serde_rename = ""; payload = "{ name: String, scheme: String, }" };
                { vname = "Cookie"; serde_rename = ""; payload = "{ name: String, }" };
              ];
            value = "" };
          { kind = "enum"; name = "OpenAiDelivery"; detail = "tag = \"kind\", rename_all = \"snake_case\", deny_unknown_fields";
            fields = [];
            variants =
              [
                { vname = "Header"; serde_rename = ""; payload = "{ name: String }" };
              ];
            value = "" };
          { kind = "fn"; name = "header_name"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "header"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "delivery"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "openai_delivery"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "rejects_redirects"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "uses_credential_export"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "requires_gateway_origin"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate"; detail = "";
            fields = [];
            variants = [];
            value = "" };
        ] };
    { path = "model-provider-info/src/gateway_oauth_tests.rs"; lines = 196; is_test = true;
      occx_module = "Codex_config_model_provider";
      items =
        [
        ] };
    { path = "model-provider-info/src/lib.rs"; lines = 981; is_test = false;
      occx_module = "Codex_config_model_provider";
      items =
        [
          { kind = "enum"; name = "ResidencyRequirement"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Us"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "enum"; name = "WireApi"; detail = "rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Responses"; serde_rename = ""; payload = "" };
              ];
            value = "" };
          { kind = "struct"; name = "ModelProviderInfo"; detail = "";
            fields =
              [
                { fname = "name"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "base_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "model_catalog_url"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "usage_url"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "env_key"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "env_key_instructions"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "experimental_bearer_token"; rust_type = "Option<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "auth"; rust_type = "Option<ModelProviderAuthInfo>"; serde_rename = ""; is_pub = true };
                { fname = "gateway_oauth"; rust_type = "Option<GatewayOAuthConfig>"; serde_rename = ""; is_pub = true };
                { fname = "aws"; rust_type = "Option<ModelProviderAwsAuthInfo>"; serde_rename = ""; is_pub = true };
                { fname = "project_id"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "location"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "credential_file"; rust_type = "Option<PathBuf>"; serde_rename = ""; is_pub = true };
                { fname = "wire_api"; rust_type = "WireApi"; serde_rename = ""; is_pub = true };
                { fname = "capabilities"; rust_type = "Option<ModelProviderCapabilities>"; serde_rename = ""; is_pub = true };
                { fname = "query_params"; rust_type = "Option<HashMap<String, RedactedString>>"; serde_rename = ""; is_pub = true };
                { fname = "http_headers"; rust_type = "Option<HashMap<String, RedactedString>>"; serde_rename = ""; is_pub = true };
                { fname = "env_http_headers"; rust_type = "Option<HashMap<String, String>>"; serde_rename = ""; is_pub = true };
                { fname = "request_max_retries"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "stream_max_retries"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "stream_idle_timeout_ms"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "websocket_connect_timeout_ms"; rust_type = "Option<u64>"; serde_rename = ""; is_pub = true };
                { fname = "requires_openai_auth"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "supports_websockets"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "supports_standalone_web_search"; rust_type = "bool"; serde_rename = ""; is_pub = true };
                { fname = "include_internal_metadata"; rust_type = "bool"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "ModelProviderAwsAuthInfo"; detail = "";
            fields =
              [
                { fname = "profile"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "region"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "credential_export"; rust_type = "Option<AwsCredentialExportConfig>"; serde_rename = ""; is_pub = true };
                { fname = "auth_refresh"; rust_type = "Option<AwsAuthRefreshConfig>"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "CredentialExportConfig"; detail = "";
            fields =
              [
                { fname = "command"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "args"; rust_type = "Vec<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "timeout_ms"; rust_type = "NonZeroU64"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "struct"; name = "AwsAuthRefreshConfig"; detail = "";
            fields =
              [
                { fname = "command"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "args"; rust_type = "Vec<RedactedString>"; serde_rename = ""; is_pub = true };
                { fname = "timeout_ms"; rust_type = "NonZeroU64"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "fn"; name = "set_managed_residency_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "read_managed_residency_requirement"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "timeout"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_bedrock_override"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "validate_gcp_credential_file"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "build_header_map"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "to_api_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "api_key"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "request_max_retries"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "stream_max_retries"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "stream_idle_timeout"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "websocket_connect_timeout"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "create_openai_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "create_amazon_bedrock_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "create_amazon_bedrock_runtime_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "create_gcp_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "supports_cyber_access_programs"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_openai"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "supports_codex_backend_routes"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "uses_openai_actor_authorization"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_amazon_bedrock"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_amazon_bedrock_runtime"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "is_gcp"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "has_command_auth"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "uses_builtin_auth"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "built_in_model_providers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_configured_model_providers"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "merge_gcp_provider_overrides"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "create_oss_provider"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "fn"; name = "create_oss_provider_with_base_url"; detail = "";
            fields = [];
            variants = [];
            value = "" };
          { kind = "const"; name = "RESIDENCY_HEADER_NAME"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"x-openai-internal-codex-residency\"" };
          { kind = "const"; name = "DEFAULT_WEBSOCKET_CONNECT_TIMEOUT_MS"; detail = "u64";
            fields = [];
            variants = [];
            value = "15_000" };
          { kind = "const"; name = "OPENAI_PROVIDER_NAME"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"OpenAI\"" };
          { kind = "const"; name = "OPENAI_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai\"" };
          { kind = "const"; name = "CHATGPT_CODEX_BASE_URL"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"https://chatgpt.com/backend-api/codex\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_PROVIDER_NAME"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"Amazon Bedrock\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"amazon-bedrock\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_RUNTIME_PROVIDER_NAME"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"Amazon Bedrock Runtime\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_RUNTIME_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"amazon-bedrock-runtime\"" };
          { kind = "const"; name = "GCP_PROVIDER_NAME"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"Google Cloud Vertex AI\"" };
          { kind = "const"; name = "GCP_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"gcp\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_5_5_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-5.5\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_5_6_SOL_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-5.6-sol\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_1_SOL_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6.1-sol\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_1_TERRA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6.1-terra\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_2_ASTRA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6.2-astra\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_2_SOL_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6.2-sol\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_3_ASTRA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6.3-astra\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_SOL_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6-sol\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_LUNA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6-luna\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_6_ASTRA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-6-astra\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_5_6_TERRA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-5.6-terra\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_GPT_5_6_LUNA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"openai.gpt-5.6-luna\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_RUNTIME_GLOBAL_GPT_5_6_TERRA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"global.openai.gpt-5.6-terra\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_RUNTIME_GLOBAL_GPT_5_6_LUNA_MODEL_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"global.openai.gpt-5.6-luna\"" };
          { kind = "const"; name = "AMAZON_BEDROCK_DEFAULT_BASE_URL"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"https://bedrock-mantle.us-east-1.api.aws/openai/v1\"" };
          { kind = "const"; name = "LEGACY_OLLAMA_CHAT_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"ollama-chat\"" };
          { kind = "const"; name = "OLLAMA_CHAT_PROVIDER_REMOVED_ERROR"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"`ollama-chat` is no longer supported.\\nHow to fix: replace `ollama-chat` with `ollama` in `model_provider`, `oss_provider`, or `--local-provider`.\\nMore info: https://github.com/openai/codex/discussi" };
          { kind = "const"; name = "DEFAULT_LMSTUDIO_PORT"; detail = "u16";
            fields = [];
            variants = [];
            value = "1234" };
          { kind = "const"; name = "DEFAULT_OLLAMA_PORT"; detail = "u16";
            fields = [];
            variants = [];
            value = "11434" };
          { kind = "const"; name = "LMSTUDIO_OSS_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"lmstudio\"" };
          { kind = "const"; name = "OLLAMA_OSS_PROVIDER_ID"; detail = "&str";
            fields = [];
            variants = [];
            value = "\"ollama\"" };
          { kind = "type"; name = "AwsCredentialExportConfig"; detail = "";
            fields = [];
            variants = [];
            value = "CredentialExportConfig" };
        ] };
    { path = "model-provider-info/src/model_provider_info_tests.rs"; lines = 1129; is_test = true;
      occx_module = "Codex_config_model_provider";
      items =
        [
        ] };
    { path = "model-provider-info/src/oauth_session.rs"; lines = 42; is_test = false;
      occx_module = "Codex_config_model_provider";
      items =
        [
          { kind = "struct"; name = "OAuthSessionConfig"; detail = "deny_unknown_fields";
            fields =
              [
                { fname = "authorization_url"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "token_url"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "device_authorization_url"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "client_id"; rust_type = "String"; serde_rename = ""; is_pub = true };
                { fname = "resource"; rust_type = "Option<String>"; serde_rename = ""; is_pub = true };
                { fname = "scopes"; rust_type = "Vec<String>"; serde_rename = ""; is_pub = true };
                { fname = "redirect_port"; rust_type = "Option<u16>"; serde_rename = ""; is_pub = true };
                { fname = "credentials_store"; rust_type = "OAuthCredentialsStore"; serde_rename = ""; is_pub = true };
              ];
            variants = [];
            value = "" };
          { kind = "enum"; name = "OAuthCredentialsStore"; detail = "skip; rename_all = \"lowercase\"";
            fields = [];
            variants =
              [
                { vname = "Keyring"; serde_rename = ""; payload = "" };
                { vname = "File"; serde_rename = ""; payload = "" };
              ];
            value = "" };
        ] };
  ]

let non_test_modules = List.filter (fun m -> not m.is_test) modules
let test_modules = List.filter (fun m -> m.is_test) modules

let find_module path = List.find_opt (fun m -> m.path = path) modules

let find_item ~path ~name =
  match find_module path with
  | None -> None
  | Some m -> List.find_opt (fun i -> i.name = name) m.items

(* First struct/enum with this name anywhere in the inventory; used by
   the schema generator for nested definitions. *)
let find_type name =
  let rec go = function
    | [] -> None
    | m :: rest -> (
        match
          List.find_opt
            (fun i -> i.name = name && (i.kind = "struct" || i.kind = "enum"))
            m.items
        with
        | Some _ as hit -> hit
        | None -> go rest)
  in
  go modules

let struct_field_names name =
  match find_type name with
  | Some i ->
      List.map
        (fun (f : field) -> if f.serde_rename <> "" then f.serde_rename else f.fname)
        i.fields
  | None -> []

let total_items =
  List.fold_left (fun acc m -> acc + List.length m.items) 0 modules
