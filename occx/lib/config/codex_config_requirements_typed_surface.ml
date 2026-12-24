(* Typed ConfigRequirementsToml surface transcription (completeness
   round, user redirect 2026-12-24: copy complete first).

   Upstream correspondence (52baeae): config/src/config_requirements.rs
   (ConfigRequirementsToml field set + aliases, is_empty, merge_unset_fields,
   into_toml, merge_app_requirements_descending, constrained construction
   defaults for approval/reviewer/sandbox/web-search/windows, otel exact
   projection), application_requirements.rs, application_storage_requirements.rs,
   in_app_browser_requirements.rs, browser_computer_use_requirements.rs,
   workspace_announcements.rs, mcp_requirements.rs (identity/matcher),
   requirements_exec_policy.rs.  Table-based: the raw TOML table is the
   lossless carrier, as in Codex_config_requirements; this module adds the
   typed validation / emptiness / sourced-merge semantics that were only
   shallow there. *)

module T = Codex_toml
module Req = Codex_config_requirements
module Tui = Codex_config_tui

type source = Req.requirement_source

let entries_of = function T.Table entries -> entries | _ -> []
let get key value = T.get key value
let is_table = function T.Table _ -> true | _ -> false

let string_of_value = function T.String s -> Some s | _ -> None
let bool_of_value = function T.Boolean b -> Some b | _ -> None

let string_list_of_value = function
  | T.Array xs ->
      if List.for_all (function T.String _ -> true | _ -> false) xs then
        Some (List.filter_map string_of_value xs)
      else None
  | _ -> None

let blank s = String.trim s = ""

(* Canonical field names; serde aliases: features = feature_requirements,
   network_proxy / experimental_network = network. *)
let canonical_field = function
  | "features" -> "feature_requirements"
  | "network_proxy" | "experimental_network" -> "network"
  | other -> other

let requirements_fields =
  Req.config_requirements_toml_fields
  @ [ "features"; "network_proxy"; "experimental_network" ]

let bool_fields =
  [
    "unsafe_enforce_sqlite_journal_mode";
    "check_for_update_on_startup";
    "allow_login_shell";
    "allow_managed_hooks_only";
    "allow_browser_and_computer_use";
    "allow_appshots";
    "allow_local";
    "allow_remote_control";
  ]

let string_fields =
  [
    "chatgpt_base_url";
    "sqlite_home";
    "log_dir";
    "model_catalog_json";
    "model_provider";
    "default_permissions";
    "additional_developer_instructions";
    "guardian_policy_config";
    "guardian_extra_policy";
  ]

let string_list_fields =
  [
    "allowed_chatgpt_workspaces";
    "allowed_model_providers";
  ]

let approvals_reviewers = [ "user"; "auto_review"; "guardian_subagent" ]
let sandbox_modes =
  [ "read-only"; "workspace-write"; "danger-full-access"; "external-sandbox" ]

let web_search_modes = [ "disabled"; "cached"; "indexed"; "live" ]
let windows_implementations = [ "elevated"; "unelevated" ]
let allow_deny = [ "allow"; "deny" ]

let err fmt = Printf.ksprintf (fun s -> Error s) fmt

(* serde-style unknown-variant diagnostic: the offending value and
   the expected variants, not just the field name.  Non-string
   values are a type error, as serde reports them. *)
let unknown_variant context expected = function
  | T.String v ->
      err "unknown variant `%s` for `%s`, expected %s" v context expected
  | _ -> err "invalid type for `%s`, expected a string" context

let validate_bool_field context value key =
  match get key value with
  | None | Some (T.Boolean _) -> Ok ()
  | Some _ -> err "invalid type for `%s.%s`, expected a boolean" context key

let validate_string_field context value key =
  match get key value with
  | None | Some (T.String _) -> Ok ()
  | Some _ -> err "invalid type for `%s.%s`, expected a string" context key

let validate_string_list_field context value key =
  match get key value with
  | None -> Ok ()
  | Some v -> (
      match string_list_of_value v with
      | Some _ -> Ok ()
      | None ->
          err "invalid type for `%s.%s`, expected a list of strings" context
            key)

let validate_enum_list field allowed value =
  match string_list_of_value value with
  | None -> err "invalid type for `%s`, expected a list of strings" field
  | Some xs -> (
      match List.find_opt (fun x -> not (List.mem x allowed)) xs with
      | Some bad -> err "unknown variant `%s` for `%s`" bad field
      | None -> Ok ())

let validate_unknown_fields ~context allowed value =
  match
    List.find_opt (fun (k, _) -> not (List.mem k allowed)) (entries_of value)
  with
  | Some (k, _) -> err "unknown field `%s` in %s" k context
  | None -> Ok ()

let ( let* ) = Result.bind

(* Serde struct fields typed as tables reject scalars; entries_of
   alone would silently treat them as empty tables. *)
let require_table context = function
  | T.Table _ -> Ok ()
  | _ -> err "invalid type for `%s`, expected a table" context

let validate_enum_field context allowed = function
  | T.String v when List.mem v allowed -> Ok ()
  | v ->
      unknown_variant context
        (String.concat ", " (List.map (fun a -> "`" ^ a ^ "`") allowed))
        v

let validate_workspace_announcements value =
  match value with
  | T.Array items ->
      let rec go index ids = function
        | [] -> Ok ()
        | item :: rest ->
            if not (is_table item) then
              err
                "workspace_announcements[%d] must be a table with id and \
                 message"
                index
            else
              let id = Option.bind (get "id" item) string_of_value in
              let message =
                Option.bind (get "message" item) string_of_value
              in
              (match (id, message) with
              | None, _ ->
                  err "workspace_announcements[%d].id must be a string" index
              | _, None ->
                  err "workspace_announcements[%d].message must be a string"
                    index
              | Some id, Some message ->
                  if blank id || List.mem id ids then
                    err
                      "workspace_announcements[%d].id must be nonblank and \
                       unique"
                      index
                  else
                    let check_label field max_chars text =
                      match text with
                      | None -> Ok ()
                      | Some text ->
                          if
                            blank text
                            || Tui.char_count text > max_chars
                          then
                            err
                              "workspace_announcements[%d].%s must be \
                               nonblank and at most %d characters"
                              index field max_chars
                          else Ok ()
                    in
                    let label field =
                      match get field item with
                      | None -> Ok None
                      | Some (T.String s) -> Ok (Some s)
                      | Some _ ->
                          err
                            "workspace_announcements[%d].%s must be a string"
                            index field
                    in
                    let* () =
                      check_label "message" Tui.max_announcement_message_chars
                        (Some message)
                    in
                    let* title = label "title" in
                    let* () =
                      check_label "title" Tui.max_announcement_label_chars
                        title
                    in
                    let* button = label "button_label" in
                    let* () =
                      check_label "button_label"
                        Tui.max_announcement_label_chars button
                    in
                    go (index + 1) (id :: ids) rest)
      in
      go 0 [] items
  | _ -> err "invalid type for `workspace_announcements`, expected a list"

let validate_remote_sandbox_config value =
  match value with
  | T.Array items ->
      List.fold_left
        (fun acc item ->
          let* () = acc in
          match get "hostname_patterns" item with
          | Some (T.String _) ->
              err "invalid type: string, expected a sequence for \
                   `hostname_patterns`"
          | Some patterns -> (
              match string_list_of_value patterns with
              | None ->
                  err "invalid type for `hostname_patterns`, expected a list"
              | Some _ -> (
                  match get "allowed_sandbox_modes" item with
                  | Some modes ->
                      validate_enum_list "allowed_sandbox_modes" sandbox_modes
                        modes
                  | None ->
                      err "missing field `allowed_sandbox_modes` in \
                           remote_sandbox_config"))
          | None -> err "missing field `hostname_patterns` in remote_sandbox_config")
        (Ok ()) items
  | _ -> err "invalid type for `remote_sandbox_config`, expected a list"

let validate_application_network value =
  let* () = require_table "application.network" value in
  let* () =
    validate_unknown_fields ~context:"application.network"
      [ "enabled"; "domains" ] value
  in
  let* () =
    match get "enabled" value with
    | None | Some (T.Boolean _) -> Ok ()
    | Some _ -> err "invalid type for `application.network.enabled`"
  in
  match get "domains" value with
  | None -> Ok ()
  | Some domains ->
      let seen = ref [] in
      List.fold_left
        (fun acc (domain, permission) ->
          let* () = acc in
          let normalized =
            let d = String.lowercase_ascii domain in
            if d <> "" && d.[String.length d - 1] = '.' then
              String.sub d 0 (String.length d - 1)
            else d
          in
          let label_ok label =
            label <> "" && String.length label <= 63
            && label.[0] <> '-'
            && label.[String.length label - 1] <> '-'
            && String.for_all
                 (fun c ->
                   (c >= 'a' && c <= 'z')
                   || (c >= '0' && c <= '9')
                   || c = '-')
                 label
          in
          if
            String.length normalized > 253
            || not
                 (List.for_all label_ok
                    (String.split_on_char '.' normalized))
          then
            err
              "application.network.domains requires exact ASCII domain \
               names without URLs, ports, or wildcards"
          else if List.mem normalized !seen then
            err
              "duplicate application.network domain after normalization: %S"
              domain
          else (
            seen := normalized :: !seen;
            match permission with
            | T.String ("allow" | "deny") -> Ok ()
            | v ->
                unknown_variant
                  ("application.network.domains." ^ domain)
                  "`allow` or `deny`" v))
        (Ok ()) (entries_of domains)

let validate_application value =
  let* () = require_table "application" value in
  let* () =
    validate_unknown_fields ~context:"application" [ "network"; "storage" ]
      value
  in
  let* () =
    match get "network" value with
    | None -> Ok ()
    | Some network -> validate_application_network network
  in
  match get "storage" value with
  | None -> Ok ()
  | Some storage ->
      let* () =
        validate_unknown_fields ~context:"application.storage"
          [ "default_project_parent"; "projectless_workspace_root" ] storage
      in
      List.fold_left
        (fun acc (key, path) ->
          let* () = acc in
          match path with
          | T.String s when s <> "" && s.[0] = '/' -> Ok ()
          | T.String _ ->
              err
                "application.storage.%s must be an absolute path" key
          | _ -> err "invalid type for `application.storage.%s`" key)
        (Ok ()) (entries_of storage)

let validate_origin_policy context value =
  let fields =
    [
      "access";
      "downloads";
      "uploads";
      "full_cdp_access";
      "auto_review";
      "persistent_approval";
      "access_approval_lifetime";
    ]
  in
  let _ = fields in
  (* BrowserUseOriginPolicyToml has no deny_unknown_fields *)
  let* () = require_table context value in
  List.fold_left
    (fun acc (key, v) ->
      let* () = acc in
      match key with
      | k when not (List.mem k fields) -> Ok ()
      | "persistent_approval" -> (
          match v with
          | T.Boolean _ -> Ok ()
          | _ ->
              err "invalid type for `%s.%s`, expected a boolean" context
                key)
      | "access_approval_lifetime" -> (
          match v with
          | T.String ("turn" | "thread") -> Ok ()
          | v ->
              unknown_variant (context ^ "." ^ key) "`turn` or `thread`" v)
      | _ -> (
          match v with
          | T.String s when List.mem s allow_deny -> Ok ()
          | v ->
              unknown_variant (context ^ "." ^ key) "`allow` or `deny`" v))
    (Ok ()) (entries_of value)

let validate_browser_use value =
  let* () = require_table "browser_use" value in
  let fields =
    [
      "extension";
      "allow_webmcp";
      "bypass_network_sandbox_policy";
      "allow_history_access";
      "disable_auto_review";
      "allow_global_persistent_approval";
      "default_origin_policy";
      "origins";
    ]
  in
  let _ = fields in
  (* BrowserUseRequirementsToml has no deny_unknown_fields: unknown
     subtables (e.g. [browser_use.iab]) are ignored, not rejected. *)
  let* () =
    List.fold_left
      (fun acc key ->
        let* () = acc in
        match get key value with
        | None | Some (T.Boolean _) -> Ok ()
        | Some _ -> err "invalid type for `browser_use.%s`, expected a boolean" key)
      (Ok ())
      [
        "allow_webmcp";
        "bypass_network_sandbox_policy";
        "allow_history_access";
        "disable_auto_review";
        "allow_global_persistent_approval";
      ]
  in
  let* () =
    match get "default_origin_policy" value with
    | None -> Ok ()
    | Some policy ->
        validate_origin_policy "browser_use.default_origin_policy" policy
  in
  let* () =
    match get "origins" value with
    | None -> Ok ()
    | Some origins ->
        let* () = require_table "browser_use.origins" origins in
        List.fold_left
          (fun acc (origin, policy) ->
            let* () = acc in
            validate_origin_policy ("browser_use.origins." ^ origin) policy)
          (Ok ()) (entries_of origins)
  in
  match get "extension" value with
  | None -> Ok ()
  | Some extension ->
      let* () = require_table "browser_use.extension" extension in
      (* extension headers: list of {name, value} string pairs *)
      let headers = get "request_headers" extension in
      (match headers with
      | None -> Ok ()
      | Some (T.Array items) ->
          List.fold_left
            (fun acc item ->
              let* () = acc in
              match (get "name" item, get "value" item) with
              | Some (T.String name), Some (T.String _)
                when name <> ""
                     && List.for_all
                          (fun (k, _) -> k = "name" || k = "value")
                          (entries_of item) ->
                  Ok ()
              | _ ->
                  err
                    "browser_use.extension.request_headers entries require \
                     nonempty name and string value")
            (Ok ()) items
      | Some _ ->
          err "invalid type for `browser_use.extension.request_headers`")

let validate_computer_use value =
  (* ComputerUseRequirementsToml has no deny_unknown_fields *)
  let* () = require_table "computer_use" value in
  let* () = validate_bool_field "computer_use" value "allow_locked_computer_use" in
  let* () = validate_bool_field "computer_use" value "allow_persistent_approval" in
  let* () =
    match get "default_app_access" value with
    | None | Some (T.String ("allow" | "deny")) -> Ok ()
    | Some v ->
        unknown_variant "computer_use.default_app_access"
          "`allow` or `deny`" v
  in
  let check_map context table =
    let* () = require_table context table in
    List.fold_left
      (fun acc (key, v) ->
        let* () = acc in
        match v with
        | T.String ("allow" | "deny") -> Ok ()
        | v -> unknown_variant (context ^ "." ^ key) "`allow` or `deny`" v)
      (Ok ()) (entries_of table)
  in
  let* () =
    match get "macos" value with
    | Some macos ->
        let* () = require_table "computer_use.macos" macos in
        (
        match get "bundle_ids" macos with
        | Some ids -> check_map "computer_use.macos.bundle_ids" ids
        | None -> Ok ())
    | None -> Ok ()
  in
  match get "windows" value with
  | None -> Ok ()
  | Some windows ->
      let* () = require_table "computer_use.windows" windows in
      let* () =
        match get "aumids" windows with
        | Some ids -> check_map "computer_use.windows.aumids" ids
        | None -> Ok ()
      in
      (match get "exes" windows with
      | None -> Ok ()
      | Some (T.Array items) ->
          List.fold_left
            (fun acc item ->
              let* () = acc in
              match
                ( get "publisher_name" item,
                  get "product_name" item,
                  get "access" item,
                  get "binary_name" item )
              with
              | ( Some (T.String _),
                  Some (T.String _),
                  Some (T.String ("allow" | "deny")),
                  (None | Some (T.String _)) ) ->
                  Ok ()
              | _ ->
                  err
                    "computer_use.windows.exes entries require \
                     publisher_name, product_name and access")
            (Ok ()) items
      | Some _ -> err "invalid type for `computer_use.windows.exes`")

let validate_apps value =
  let* () = require_table "apps" value in
  List.fold_left
    (fun acc (app_id, app) ->
      let* () = acc in
      (* AppRequirementToml has no deny_unknown_fields *)
      let* () = require_table ("apps." ^ app_id) app in
      let* () =
        match get "enabled" app with
        | None | Some (T.Boolean _) -> Ok ()
        | Some _ ->
            err "invalid type for `apps.%s.enabled`, expected a boolean"
              app_id
      in
      match get "tools" app with
      | None -> Ok ()
      | Some tools ->
          let* () = require_table ("apps." ^ app_id ^ ".tools") tools in
          List.fold_left
            (fun acc (tool_name, tool) ->
              let* () = acc in
              (* AppToolRequirementToml has no deny_unknown_fields *)
              let* () =
                require_table
                  ("apps." ^ app_id ^ ".tools." ^ tool_name)
                  tool
              in
              let* () =
                (* AppToolApproval (mcp_types.rs) *)
                match get "approval_mode" tool with
                | None -> Ok ()
                | Some (T.String mode)
                  when List.mem mode
                         [ "auto"; "prompt"; "writes"; "approve" ] ->
                    Ok ()
                | Some (T.String mode) ->
                    err
                      "unknown variant `%s`, expected one of `auto`, \
                       `prompt`, `writes`, `approve`"
                      mode
                | Some _ ->
                    err
                      "invalid type for `apps.%s.tools.%s.approval_mode`, \
                       expected a string"
                      app_id tool_name
              in
              match get "analytics_result_source" tool with
              | None -> Ok ()
              | Some source ->
                  let* () =
                    validate_unknown_fields
                      ~context:"analytics_result_source"
                      [ "format"; "type" ] source
                  in
                  (match (get "format" source, get "type" source) with
                  | Some (T.String "detailed_message_search_v1"), Some (T.String _) ->
                      Ok ()
                  | Some (T.String format), Some (T.String _) ->
                      err
                        "unknown variant `%s` for `analytics_result_source.format`, expected `detailed_message_search_v1`"
                        format
                  | _ ->
                      err
                        "analytics_result_source requires format and type"))
            (Ok ()) (entries_of tools))
    (Ok ()) (entries_of value)

let validate_feature_requirements value =
  let* () = require_table "features" value in
  List.fold_left
    (fun acc (key, v) ->
      let* () = acc in
      match v with
      | T.Boolean _ -> Ok ()
      | T.Table _ when key = "runtime_agent_instances" -> Ok ()
      | _ ->
          err "invalid type for `features.%s`, expected a boolean" key)
    (Ok ()) (entries_of value)

let validate_windows value =
  (* WindowsRequirementsToml has no deny_unknown_fields *)
  let* () = require_table "windows" value in
  let* () = validate_bool_field "windows" value "allow_mxc" in
  let* () = validate_bool_field "windows" value "require_mxc" in
  match get "allowed_sandbox_implementations" value with
  | None -> Ok ()
  | Some implementations ->
      validate_enum_list "windows.allowed_sandbox_implementations"
        windows_implementations implementations

let validate_models value =
  (* ModelsRequirementsToml has no deny_unknown_fields *)
  let* () = require_table "models" value in
  match get "new_thread" value with
  | None -> Ok ()
  | Some new_thread ->
      let* () = require_table "models.new_thread" new_thread in
      let* () = validate_string_field "models.new_thread" new_thread "model" in
      let* () =
        validate_string_field "models.new_thread" new_thread "service_tier"
      in
      (* ReasoningEffort (openai_models.rs): known variants plus
         Custom(any non-empty string), incl. "persistent"; only the
         empty string is rejected. *)
      (match get "model_reasoning_effort" new_thread with
      | None -> Ok ()
      | Some (T.String effort) when effort <> "" -> Ok ()
      | Some (T.String "") -> err "reasoning_effort must not be empty"
      | Some _ ->
          err
            "invalid type for `models.new_thread.model_reasoning_effort`, \
             expected a string")

let validate_marketplaces value =
  let* () = require_table "marketplaces" value in
  let* () =
    validate_unknown_fields ~context:"marketplaces"
      [ "restrict_to_allowed_sources"; "allowed_sources" ] value
  in
  let* () =
    validate_bool_field "marketplaces" value "restrict_to_allowed_sources"
  in
  match get "allowed_sources" value with
  | None -> Ok ()
  | Some (T.Table sources) ->
      List.fold_left
        (fun acc (name, item) ->
          let* () = acc in
          let context = "marketplaces.allowed_sources." ^ name in
          let* () = require_table context item in
          let* () =
            validate_unknown_fields ~context:"marketplaces.allowed_sources"
              [ "source"; "url"; "ref"; "host_pattern"; "path" ] item
          in
          let* () =
            match get "source" item with
            | None -> Ok ()
            | Some v ->
                validate_enum_field (context ^ ".source")
                  [ "git"; "host_pattern"; "local" ] v
          in
          List.fold_left
            (fun acc key ->
              let* () = acc in
              validate_string_field context item key)
            (Ok ()) [ "url"; "ref"; "host_pattern"; "path" ])
        (Ok ()) sources
  | Some _ -> err "invalid type for `marketplaces.allowed_sources`"

(* OtelRequirementsToml: deny_unknown_fields, unlike most
   requirements tables. *)
let validate_otel_exporter context = function
  | T.String ("none" | "gateway" | "statsig") -> Ok ()
  | T.String v ->
      unknown_variant context
        "`none`, `gateway`, `statsig`, `otlp-http` or `otlp-grpc`"
        (T.String v)
  | T.Table [ (kind, body) ] when kind = "otlp-http" || kind = "otlp-grpc" ->
      let* () = require_table (context ^ "." ^ kind) body in
      let* () =
        match get "endpoint" body with
        | Some (T.String _) -> Ok ()
        | Some _ ->
            err "invalid type for `%s.%s.endpoint`, expected a string"
              context kind
        | None ->
            err "missing field `endpoint` in `%s.%s`" context kind
      in
      let* () =
        match get "headers" body with
        | None -> Ok ()
        | Some headers ->
            let* () =
              require_table (context ^ "." ^ kind ^ ".headers") headers
            in
            List.fold_left
              (fun acc (name, v) ->
                let* () = acc in
                match v with
                | T.String _ -> Ok ()
                | _ ->
                    err
                      "invalid type for `%s.%s.headers.%s`, expected a string"
                      context kind name)
              (Ok ()) (entries_of headers)
      in
      let* () =
        if kind = "otlp-http" then
          match get "protocol" body with
          | Some v ->
              validate_enum_field (context ^ ".otlp-http.protocol")
                [ "binary"; "json" ] v
          | None -> err "missing field `protocol` in `%s.otlp-http`" context
        else Ok ()
      in
      (match get "tls" body with
      | None -> Ok ()
      | Some tls ->
          let* () = require_table (context ^ "." ^ kind ^ ".tls") tls in
          List.fold_left
            (fun acc key ->
              let* () = acc in
              validate_string_field (context ^ "." ^ kind ^ ".tls") tls key)
            (Ok ())
            [ "ca-certificate"; "client-certificate"; "client-private-key" ])
  | T.Table [ (kind, _) ] ->
      unknown_variant context
        "`none`, `gateway`, `statsig`, `otlp-http` or `otlp-grpc`"
        (T.String kind)
  | _ -> err "invalid type for `%s`, expected an OTEL exporter" context

let validate_otel value =
  let* () = require_table "otel" value in
  let* () =
    validate_unknown_fields ~context:"otel"
      [
        "headers_helper";
        "headers_helper_refresh_interval_ms";
        "tool_result";
        "log_sse_deltas";
        "log_user_prompt";
        "log_agent_responses";
        "log_guardian_assessments";
        "environment";
        "exporter";
        "trace_exporter";
        "metrics_exporter";
        "span_attributes";
        "resource_attributes";
        "tracestate";
      ]
      value
  in
  let* () = validate_string_field "otel" value "headers_helper" in
  let* () = validate_string_field "otel" value "environment" in
  let* () =
    match get "headers_helper_refresh_interval_ms" value with
    | None -> Ok ()
    | Some (T.Integer n) when n > 0L -> Ok ()
    | Some (T.Integer n) ->
        err
          "invalid value: integer `%Ld`, expected a nonzero u64 for `otel.headers_helper_refresh_interval_ms`"
          n
    | Some _ ->
        err
          "invalid type for `otel.headers_helper_refresh_interval_ms`, expected a nonzero u64"
  in
  let* () =
    List.fold_left
      (fun acc key ->
        let* () = acc in
        validate_bool_field "otel" value key)
      (Ok ())
      [
        "log_sse_deltas";
        "log_user_prompt";
        "log_agent_responses";
        "log_guardian_assessments";
      ]
  in
  let* () =
    match get "tool_result" value with
    | None -> Ok ()
    | Some tool_result ->
        let* () = require_table "otel.tool_result" tool_result in
        (match get "max_bytes" tool_result with
        | None -> Ok ()
        | Some (T.Integer n) when n >= 0L -> Ok ()
        | Some _ ->
            err
              "invalid type for `otel.tool_result.max_bytes`, expected a nonnegative integer")
  in
  let* () =
    List.fold_left
      (fun acc key ->
        let* () = acc in
        match get key value with
        | None -> Ok ()
        | Some exporter -> validate_otel_exporter ("otel." ^ key) exporter)
      (Ok ()) [ "exporter"; "trace_exporter"; "metrics_exporter" ]
  in
  let string_map context = function
    | None -> Ok ()
    | Some table ->
        let* () = require_table context table in
        List.fold_left
          (fun acc (name, v) ->
            let* () = acc in
            match v with
            | T.String _ -> Ok ()
            | _ ->
                err "invalid type for `%s.%s`, expected a string" context
                  name)
          (Ok ()) (entries_of table)
  in
  let* () = string_map "otel.span_attributes" (get "span_attributes" value) in
  let* () =
    string_map "otel.resource_attributes" (get "resource_attributes" value)
  in
  match get "tracestate" value with
  | None -> Ok ()
  | Some tracestate ->
      let* () = require_table "otel.tracestate" tracestate in
      List.fold_left
        (fun acc (member, fields) ->
          let* () = acc in
          string_map ("otel.tracestate." ^ member) (Some fields))
        (Ok ()) (entries_of tracestate)

(* Full typed decode validation of one requirements table. *)
let validate_requirements_toml raw =
  match raw with
  | T.Table entries ->
      (* ConfigRequirementsToml has no deny_unknown_fields: older
         clients ignore unknown top-level keys (upstream comment on
         workload_grants). *)
      let _ = requirements_fields in
      let* () =
        if
          List.mem_assoc "network_proxy" entries
          && List.mem_assoc "experimental_network" entries
        then
          err
            "duplicate field `network` in requirements.toml \
             (network_proxy / experimental_network)"
        else Ok ()
      in
      let* () =
        if
          List.mem_assoc "features" entries
          && List.mem_assoc "feature_requirements" entries
        then err "duplicate field `features` in requirements.toml"
        else Ok ()
      in
      let* () = Req.validate_permissions_requirements raw in
      List.fold_left
        (fun acc (key, value) ->
          let* () = acc in
          match canonical_field key with
          | k when List.mem k bool_fields -> (
              match value with
              | T.Boolean _ -> Ok ()
              | _ -> err "invalid type for `%s`, expected a boolean" k)
          | k when List.mem k string_fields -> (
              match value with
              | T.String _ -> Ok ()
              | _ -> err "invalid type for `%s`, expected a string" k)
          | k when List.mem k string_list_fields -> (
              match string_list_of_value value with
              | Some _ -> Ok ()
              | None ->
                  err "invalid type for `%s`, expected a list of strings" k)
          | "cli_auth_credentials_store" ->
              validate_enum_field key
                [ "file"; "keyring"; "auto"; "ephemeral" ] value
          | "enforce_residency" -> validate_enum_field key [ "us" ] value
          | "allowed_login_methods" ->
              validate_enum_list key [ "chatgpt"; "api" ] value
          | "allowed_approval_policies" ->
              (* AskForApproval: plain strings plus the granular
                 table variant; "granular" alone is not a unit
                 variant upstream. *)
              (match value with
              | T.Array items ->
                  List.fold_left
                    (fun acc item ->
                      let* () = acc in
                      match item with
                      | T.String
                          ("untrusted" | "on-failure" | "on-request"
                          | "never") ->
                          Ok ()
                      | T.Table [ ("granular", config) ] ->
                          let* () =
                            require_table
                              "allowed_approval_policies.granular" config
                          in
                          List.fold_left
                            (fun acc field ->
                              let* () = acc in
                              let required =
                                List.mem field
                                  [
                                    "sandbox_approval";
                                    "rules";
                                    "mcp_elicitations";
                                  ]
                              in
                              match get field config with
                              | Some (T.Boolean _) -> Ok ()
                              | None when not required -> Ok ()
                              | None ->
                                  err
                                    "missing field `%s` in granular approval config"
                                    field
                              | Some _ ->
                                  err
                                    "invalid type for `granular.%s`, expected a boolean"
                                    field)
                            (Ok ())
                            [
                              "sandbox_approval";
                              "rules";
                              "skill_approval";
                              "request_permissions";
                              "mcp_elicitations";
                            ]
                      | T.Table [ (other, _) ] ->
                          unknown_variant "allowed_approval_policies"
                            "one of `untrusted`, `on-failure`, \
                             `on-request`, `granular`, `never`"
                            (T.String other)
                      | v ->
                          unknown_variant "allowed_approval_policies"
                            "one of `untrusted`, `on-failure`, \
                             `on-request`, `never`, `granular`"
                            v)
                    (Ok ()) items
              | _ -> err "invalid type for `allowed_approval_policies`")
          | "allowed_approvals_reviewers" ->
              validate_enum_list key approvals_reviewers value
          | "allowed_sandbox_modes" ->
              validate_enum_list key sandbox_modes value
          | "allowed_web_search_modes" ->
              validate_enum_list key web_search_modes value
          | "allowed_permission_profiles" ->
              let* () = require_table key value in
              List.fold_left
                (fun acc (name, v) ->
                  let* () = acc in
                  match v with
                  | T.Boolean _ -> Ok ()
                  | _ ->
                      err
                        "invalid type for \
                         `allowed_permission_profiles.%s`, expected a \
                         boolean"
                        name)
                (Ok ()) (entries_of value)
          | "remote_sandbox_config" -> validate_remote_sandbox_config value
          | "workspace_announcements" ->
              validate_workspace_announcements value
          | "application" -> validate_application value
          | "browser_use" -> validate_browser_use value
          | "computer_use" -> validate_computer_use value
          | "in_app_browser" ->
              (* no deny_unknown_fields upstream *)
              let* () = require_table "in_app_browser" value in
              (match
                 get "allow_external_browser_settings_import" value
               with
              | None | Some (T.Boolean _) -> Ok ()
              | Some _ ->
                  err
                    "invalid type for \
                     `in_app_browser.allow_external_browser_settings_import`, \
                     expected a boolean")
          | "windows" -> validate_windows value
          | "feature_requirements" -> validate_feature_requirements value
          | "apps" -> validate_apps value
          | "models" -> validate_models value
          | "marketplaces" -> validate_marketplaces value
          | "auto_review" ->
              let* () = require_table "auto_review" value in
              let* () =
                validate_string_list_field "auto_review" value
                  "required_on_models"
              in
              validate_string_list_field "auto_review" value "ignore_rules"
          | "feedback" ->
              (* schemars deny only; serde ignores unknown fields *)
              let* () = require_table "feedback" value in
              validate_bool_field "feedback" value "enabled"
          | "otel" -> validate_otel value
          | _ -> Ok ())
        (Ok ()) entries
  | v ->
      err "invalid type: %s, expected struct ConfigRequirementsToml"
        (T.type_name v)

let decode_typed ~source raw =
  match validate_requirements_toml raw with
  | Error _ as e -> e
  | Ok () -> Req.decode_requirements ~source raw

(* ---------- is_empty (semantic, not raw-table emptiness) ---------- *)

let value_is_empty key value =
  match (canonical_field key, value) with
  | ("guardian_policy_config" | "guardian_extra_policy"), T.String s ->
      blank s
  | "otel", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match k with
          | "span_attributes" | "resource_attributes" -> entries_of v = []
          | "tracestate" ->
              List.for_all (fun (_, fields) -> entries_of fields = [])
                (entries_of v)
          | "tool_result" -> entries_of v = []
          | _ -> false)
        entries
  | "apps", T.Table apps ->
      List.for_all
        (fun (_, app) ->
          List.for_all
            (fun (k, v) ->
              match k with
              | "tools" ->
                  List.for_all
                    (fun (_, tool) -> entries_of tool = [])
                    (entries_of v)
              | _ -> false)
            (entries_of app))
        apps
  | "application", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match k with
          | "storage" -> entries_of v = []
          | "network" -> false
          | _ -> false)
        entries
  | "models", T.Table entries ->
      List.for_all
        (fun (_, v) -> entries_of v = [])
        entries
  | "feature_requirements", T.Table entries -> entries = []
  | "windows", T.Table entries -> entries = []
  | "browser_use", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match k with
          | "default_origin_policy" -> entries_of v = []
          | "origins" ->
              List.for_all (fun (_, p) -> entries_of p = []) (entries_of v)
          | "extension" -> get "request_headers" v = None
          | "allow_webmcp" | "bypass_network_sandbox_policy"
          | "allow_history_access" | "disable_auto_review"
          | "allow_global_persistent_approval" ->
              false
          | _ -> true (* unknown subtables are ignored upstream *))
        entries
  | "computer_use", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match k with
          | "macos" | "windows" ->
              List.for_all
                (fun (_, sub) ->
                  match sub with
                  | T.Table fields -> fields = []
                  | T.Array items -> items = []
                  | _ -> false)
                (entries_of v)
          | _ -> false)
        entries
  | "in_app_browser", T.Table entries -> entries = []
  | "marketplaces", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match (k, v) with
          | "allowed_sources", T.Array items -> items = []
          | _ -> false)
        entries
  | "auto_review", T.Table entries ->
      List.for_all
        (fun (_, v) -> match v with T.Array items -> items = [] | _ -> false)
        entries
  | "hooks", T.Table entries ->
      (* ManagedHooksRequirementsToml::is_empty: no dirs, no handlers *)
      List.for_all
        (fun (k, v) ->
          match k with
          | "managed_dir" | "windows_managed_dir" -> false
          | _ -> ( match v with T.Array items -> items = [] | _ -> false))
        entries
  | "plugins", T.Table entries ->
      List.for_all (fun (_, v) -> entries_of v = []) entries
  | "model_providers", T.Table entries -> entries = []
  | "workload_grants", T.Array _ -> false
  | _, T.Table entries -> entries = []
  | _ -> false

let requirements_toml_is_empty raw =
  List.for_all (fun (k, v) -> value_is_empty k v) (entries_of raw)

(* ---------- sourced merge (merge_unset_fields / into_toml) ---------- *)

type sourced_fields = (string * T.value * source) list

let field_of sourced name =
  List.find_map
    (fun (k, v, s) -> if k = name then Some (v, s) else None)
    sourced

let merge_apps_descending base incoming =
  let merge_app base_app incoming_app =
    let enabled =
      match (get "enabled" base_app, get "enabled" incoming_app) with
      | Some (T.Boolean false), _ | _, Some (T.Boolean false) ->
          Some (T.Boolean false)
      | Some v, _ -> Some v
      | None, v -> v
    in
    let tools =
      let base_tools = entries_of (Option.value (get "tools" base_app) ~default:(T.Table [])) in
      let incoming_tools =
        entries_of (Option.value (get "tools" incoming_app) ~default:(T.Table []))
      in
      let merged =
        List.fold_left
          (fun acc (tool_name, incoming_tool) ->
            let base_tool =
              Option.value (List.assoc_opt tool_name acc) ~default:(T.Table [])
            in
            let fill key =
              match (get key base_tool, get key incoming_tool) with
              | Some v, _ -> Some v
              | None, v -> v
            in
            let fields =
              List.filter_map
                (fun key ->
                  Option.map (fun v -> (key, v)) (fill key))
                [ "approval_mode"; "analytics_result_source" ]
            in
            (tool_name, T.Table fields)
            :: List.filter (fun (k, _) -> k <> tool_name) acc)
          base_tools incoming_tools
      in
      if merged = [] then None
      else
        (* AppToolsRequirementsToml.tools is a BTreeMap: sorted by name *)
        Some
          (T.Table
             (List.sort (fun (a, _) (b, _) -> String.compare a b) merged))
    in
    T.Table
      (List.filter_map
         (fun (k, v) -> Option.map (fun v -> (k, v)) v)
         [ ("enabled", enabled); ("tools", tools) ])
  in
  let base_apps = entries_of base in
  List.fold_left
    (fun acc (app_id, incoming_app) ->
      let base_app =
        Option.value (List.assoc_opt app_id acc) ~default:(T.Table [])
      in
      (app_id, merge_app base_app incoming_app)
      :: List.filter (fun (k, _) -> k <> app_id) acc)
    base_apps (entries_of incoming)
  (* AppsRequirementsToml.apps is a BTreeMap: sorted by app id *)
  |> fun apps ->
  T.Table (List.sort (fun (a, _) (b, _) -> String.compare a b) apps)

(* merge_unset_fields: fill missing fields from [other] with [source];
   blank guardian policies are dropped; auto_review unions required
   models and fills ignore_rules (composite source on contribution);
   apps merge descending; permissions.network is split out. *)
(* ApplicationRequirementsToml deserialize normalization:
   network.enabled defaults true, domain keys lowercase with a
   single trailing dot stripped (EXAMPLE.com. = example.com). *)
let normalize_application_value value =
  match get "network" value with
  | None -> value
  | Some network ->
      let domains =
        match get "domains" network with
        | Some domains ->
            Some
              (T.Table
                 (List.map
                    (fun (domain, permission) ->
                      let d = String.lowercase_ascii domain in
                      let d =
                        if d <> "" && d.[String.length d - 1] = '.' then
                          String.sub d 0 (String.length d - 1)
                        else d
                      in
                      (d, permission))
                    (entries_of domains)))
        | None -> None
      in
      let network_entries =
        List.filter
          (fun (k, _) -> k <> "enabled" && k <> "domains")
          (entries_of network)
      in
      let enabled =
        match get "enabled" network with
        | Some _ as v -> v
        | None -> Some (T.Boolean true)
      in
      let network =
        T.Table
          (network_entries
          @ (match enabled with Some v -> [ ("enabled", v) ] | None -> [])
          @ match domains with Some v -> [ ("domains", v) ] | None -> [])
      in
      T.Table
        (("network", network)
        :: List.filter (fun (k, _) -> k <> "network") (entries_of value))

let merge_unset_fields sourced ~source other =
  let other_entries =
    List.filter_map
      (fun (k, v) ->
        let k = canonical_field k in
        match (k, v) with
        | ("guardian_policy_config" | "guardian_extra_policy"), T.String s
          when blank s ->
            None
        | ("gateway" | "remote_sandbox_config"), _ -> None
        | "application", _ -> Some (k, normalize_application_value v)
        | "browser_use", T.Table entries ->
            (* typed decode drops unknown browser_use subtables and
               unknown extension keys *)
            Some
              ( k,
                T.Table
                  (List.filter_map
                     (fun (bk, bv) ->
                       match bk with
                       | "extension" ->
                           Some
                             ( bk,
                               T.Table
                                 (List.filter
                                    (fun (ek, _) -> ek = "request_headers")
                                    (entries_of bv)) )
                       | "allow_webmcp" | "bypass_network_sandbox_policy"
                       | "allow_history_access" | "disable_auto_review"
                       | "allow_global_persistent_approval"
                       | "default_origin_policy" | "origins" ->
                           Some (bk, bv)
                       | _ -> None)
                     entries) )
        | _ -> Some (k, v))
      (entries_of other)
  in
  (* split permissions.network into permissions_network *)
  let other_entries, permissions_network =
    match List.assoc_opt "permissions" other_entries with
    | Some permissions -> (
        match get "network" permissions with
        | Some network ->
            let permissions =
              T.Table
                (List.filter
                   (fun (k, _) -> k <> "network")
                   (entries_of permissions))
            in
            ( ("permissions", permissions)
              :: List.filter (fun (k, _) -> k <> "permissions") other_entries,
              Some network )
        | None -> (other_entries, None))
    | None -> (other_entries, None)
  in
  let sourced =
    match permissions_network with
    | Some network when field_of sourced "permissions_network" = None ->
        sourced @ [ ("permissions_network", network, source) ]
    | _ -> sourced
  in
  List.fold_left
    (fun sourced (key, value) ->
      match (key, field_of sourced key) with
      | "auto_review", Some (existing, existing_source) ->
          let required =
            let existing_models =
              Option.value
                (Option.bind (get "required_on_models" existing)
                   string_list_of_value)
                ~default:[]
            in
            let incoming_models =
              Option.value
                (Option.bind (get "required_on_models" value)
                   string_list_of_value)
                ~default:[]
            in
            existing_models
            @ List.filter
                (fun m -> not (List.mem m existing_models))
                incoming_models
          in
          let ignore_rules =
            match get "ignore_rules" existing with
            | Some _ as v -> v
            | None -> get "ignore_rules" value
          in
          let contributed =
            required
            <> Option.value
                 (Option.bind (get "required_on_models" existing)
                    string_list_of_value)
                 ~default:[]
            || (get "ignore_rules" existing = None && ignore_rules <> None)
          in
          let merged =
            T.Table
              (List.filter_map
                 (fun (k, v) -> Option.map (fun v -> (k, v)) v)
                 [
                   ( "required_on_models",
                     if required = [] then get "required_on_models" existing
                     else
                       Some
                         (T.Array (List.map (fun m -> T.String m) required))
                   );
                   ("ignore_rules", ignore_rules);
                 ])
          in
          let merged_source =
            if contributed && existing_source <> source then
              Req.composite_source [ existing_source; source ]
            else existing_source
          in
          List.map
            (fun (k, v, s) ->
              if k = key then (k, merged, merged_source) else (k, v, s))
            sourced
      | "apps", Some (existing, existing_source) ->
          List.map
            (fun (k, v, s) ->
              if k = key then
                (k, merge_apps_descending existing value, existing_source)
              else (k, v, s))
            sourced
      | _, Some _ -> sourced
      | _, None -> sourced @ [ (key, value, source) ])
    sourced other_entries

let into_toml sourced =
  let permissions =
    match
      (field_of sourced "permissions", field_of sourced "permissions_network")
    with
    | Some (permissions, _), Some (network, _) ->
        Some
          (T.Table
             (("network", network)
             :: List.filter
                  (fun (k, _) -> k <> "network")
                  (entries_of permissions)))
    | Some (permissions, _), None -> Some permissions
    | None, Some (network, _) -> Some (T.Table [ ("network", network) ])
    | None, None -> None
  in
  let network =
    match field_of sourced "network" with
    | Some (network, _) -> Some network
    | None ->
        Option.bind permissions (fun p -> get "network" p)
  in
  let fields =
    List.filter_map
      (fun (k, v, _) ->
        match k with
        | "permissions" | "permissions_network" | "network" -> None
        | _ -> Some (k, v))
      sourced
  in
  let fields =
    match permissions with
    | Some p -> fields @ [ ("permissions", p) ]
    | None -> fields
  in
  let fields =
    match network with
    | Some n -> fields @ [ ("network", n) ]
    | None -> fields
  in
  T.Table fields

(* ---------- constrained construction defaults ---------- *)

(* ManagedHooksRequirementsToml (hook_config.rs) + the managed_hooks
   ConstrainedWithSource construction in ConfigRequirements::try_from:
   present only when handler_count > 0, and set() rejects any drift
   from the sourced value with InvalidValue field_name "hooks". *)
type managed_hooks_requirements = {
  managed_dir : string option;
  windows_managed_dir : string option;
  hook_events : T.value;
}

let managed_hooks_handler_count events =
  List.fold_left
    (fun acc (_, groups) ->
      match groups with
      | T.Array groups ->
          acc
          + List.fold_left
              (fun acc group ->
                match get "hooks" group with
                | Some (T.Array handlers) -> acc + List.length handlers
                | _ -> acc)
              0 groups
      | _ -> acc)
    0 (entries_of events)

let managed_hooks_debug m =
  let opt = function
    | Some s -> Printf.sprintf "Some(%S)" s
    | None -> "None"
  in
  Printf.sprintf
    "ManagedHooksRequirementsToml { managed_dir: %s, \
     windows_managed_dir: %s, hooks: %s }"
    (opt m.managed_dir) (opt m.windows_managed_dir)
    (T.to_string m.hook_events)

let managed_hooks_of_raw ~source raw =
  match get "hooks" raw with
  | Some (T.Table entries) ->
      let events =
        T.Table
          (List.filter
             (fun (k, _) ->
               k <> "managed_dir" && k <> "windows_managed_dir")
             entries)
      in
      let value =
        {
          managed_dir =
            Option.bind (get "managed_dir" (T.Table entries)) string_of_value;
          windows_managed_dir =
            Option.bind
              (get "windows_managed_dir" (T.Table entries))
              string_of_value;
          hook_events = events;
        }
      in
      if managed_hooks_handler_count events = 0 then None
      else
        let allowed = managed_hooks_debug value in
        (match
           Req.constrained_new value (fun candidate ->
               if candidate = value then Ok ()
               else
                 Error
                   (Req.Invalid_value
                      {
                        field_name = "hooks";
                        candidate = managed_hooks_debug candidate;
                        allowed;
                        requirement_source = source;
                      }))
         with
        | Ok constrained ->
            Some { Req.constrained; source = Some source }
        | Error _ -> None)
  | _ -> None

type constrained_view = {
  approval_default : string;
  approval_allowed : string list option;
  reviewer_default : string;
  reviewer_allowed : string list option;
  sandbox_allowed : string list option;
  web_search_default : string;
  web_search_allowed : string list;
  windows_default : string option;
  windows_allowed : string list option;
  windows_allow_mxc : bool;
  enforce_residency : string option;
}

let approval_debug = function
  | "untrusted" -> "UnlessTrusted"
  | "on-failure" -> "OnFailure"
  | "on-request" -> "OnRequest"
  | "never" -> "Never"
  | "granular" -> "Granular"
  | other -> other

let reviewer_canonical = function
  | "guardian_subagent" -> "auto_review"
  | other -> other

let sandbox_debug = function
  | "read-only" -> "ReadOnly"
  | "workspace-write" -> "WorkspaceWrite"
  | "danger-full-access" -> "DangerFullAccess"
  | "external-sandbox" -> "ExternalSandbox"
  | other -> other

let web_search_debug = function
  | "disabled" -> "Disabled"
  | "cached" -> "Cached"
  | "indexed" -> "Indexed"
  | "live" -> "Live"
  | other -> other

(* try_into: empty allow-lists for reviewers/windows are EmptyField;
   approval/reviewer default = first allowed; web-search always allows
   Disabled and defaults to the single/first configured mode (Disabled
   when empty); windows prefers elevated fallback, MXC allowed unless
   allow_mxc = false (require_mxc forces MXC-only view). *)
let constrained_view_of raw =
  let allowed key =
    Option.bind (get key raw) string_list_of_value
  in
  let* () =
    match allowed "allowed_approvals_reviewers" with
    | Some [] ->
        Error
          (Req.constraint_error_to_string
             (Req.Empty_field
                { field_name = "allowed_approvals_reviewers" }))
    | _ -> Ok ()
  in
  let windows = get "windows" raw in
  let windows_allowed =
    Option.bind windows (fun w ->
        Option.bind (get "allowed_sandbox_implementations" w)
          string_list_of_value)
  in
  let* () =
    match windows_allowed with
    | Some [] ->
        Error
          (Req.constraint_error_to_string
             (Req.Empty_field
                { field_name = "windows.allowed_sandbox_implementations" }))
    | _ -> Ok ()
  in
  let approval_allowed = allowed "allowed_approval_policies" in
  let reviewer_allowed =
    Option.map (List.map reviewer_canonical)
      (allowed "allowed_approvals_reviewers")
  in
  let web_search_configured =
    Option.value (allowed "allowed_web_search_modes") ~default:[]
  in
  let web_search_allowed =
    if List.mem "disabled" web_search_configured then web_search_configured
    else "disabled" :: web_search_configured
  in
  let windows_allow_mxc =
    match Option.bind windows (fun w -> get "allow_mxc" w) with
    | Some (T.Boolean b) -> b
    | _ -> true
  in
  let windows_require_mxc =
    match Option.bind windows (fun w -> get "require_mxc" w) with
    | Some (T.Boolean b) -> b
    | _ -> false
  in
  Ok
    {
      approval_default =
        (match approval_allowed with
        | Some (first :: _) -> first
        | _ -> "on-request");
      approval_allowed;
      reviewer_default =
        (match reviewer_allowed with
        | Some (first :: _) -> first
        | _ -> "user");
      reviewer_allowed;
      sandbox_allowed = allowed "allowed_sandbox_modes";
      web_search_default =
        (match web_search_configured with
        | first :: _ -> first
        | [] -> "disabled");
      web_search_allowed;
      windows_default =
        (if windows_require_mxc then Some "mxc"
         else
           match windows_allowed with
           | Some implementations ->
               if List.mem "elevated" implementations then Some "elevated"
               else List.nth_opt implementations 0
           | None -> None);
      windows_allowed;
      windows_allow_mxc;
      enforce_residency =
        Option.bind (get "enforce_residency" raw) string_of_value;
    }

let can_set_windows view candidate =
  match (view.windows_allowed, candidate) with
  | None, _ -> true
  | Some _, None -> false
  | Some _, Some "mxc" -> view.windows_allow_mxc
  | Some allowed, Some mode -> List.mem mode allowed

(* ---------- otel exact projection ---------- *)

let otel_exact_fields =
  [
    "tool_result";
    "headers_helper";
    "headers_helper_refresh_interval_ms";
    "log_user_prompt";
    "log_sse_deltas";
    "log_agent_responses";
    "log_guardian_assessments";
    "environment";
    "exporter";
    "trace_exporter";
    "metrics_exporter";
  ]

let otel_map_fields =
  [ "span_attributes"; "resource_attributes"; "tracestate" ]

(* apply_exact_to_config for [otel]: scalar/exporter fields replace,
   attribute/tracestate maps merge per managed key only. *)
let apply_otel_exact requirements config =
  match get "otel" requirements with
  | None -> config
  | Some otel ->
      if value_is_empty "otel" otel then config
      else
        let existing =
          entries_of (Option.value (get "otel" config) ~default:(T.Table []))
        in
        let merged =
          List.fold_left
            (fun acc (key, value) ->
              if List.mem key otel_exact_fields then
                (key, value) :: List.filter (fun (k, _) -> k <> key) acc
              else if List.mem key otel_map_fields then
                let existing_map =
                  entries_of
                    (Option.value (List.assoc_opt key acc)
                       ~default:(T.Table []))
                in
                let merged_map =
                  if key = "tracestate" then
                    List.fold_left
                      (fun acc (member, fields) ->
                        if entries_of fields = [] then acc
                        else
                          let existing_fields =
                            entries_of
                              (Option.value (List.assoc_opt member acc)
                                 ~default:(T.Table []))
                          in
                          let merged_fields =
                            List.fold_left
                              (fun acc (k, v) ->
                                (k, v)
                                :: List.filter (fun (ek, _) -> ek <> k) acc)
                              existing_fields (entries_of fields)
                          in
                          (member, T.Table merged_fields)
                          :: List.filter (fun (k, _) -> k <> member) acc)
                      existing_map (entries_of value)
                  else
                    List.fold_left
                      (fun acc (k, v) ->
                        (k, v) :: List.filter (fun (ek, _) -> ek <> k) acc)
                      existing_map (entries_of value)
                in
                (key, T.Table merged_map)
                :: List.filter (fun (k, _) -> k <> key) acc
              else acc)
            existing (entries_of otel)
        in
        T.Table
          (("otel", T.Table merged)
          :: List.filter (fun (k, _) -> k <> "otel") (entries_of config))

let otel_exact_requirement_for_path requirements segments =
  match get "otel" requirements with
  | None -> None
  | Some otel -> (
      match segments with
      | "otel" :: rest ->
          let managed key =
            match get key otel with
            | Some v -> not (value_is_empty "otel" (T.Table [ (key, v) ]))
            | None -> false
          in
          (match rest with
          | [] ->
              List.find_map
                (fun key ->
                  if managed key then Some ("otel." ^ key) else None)
                (otel_exact_fields @ otel_map_fields)
          | key :: sub ->
              if List.mem key otel_exact_fields && managed key then
                Some ("otel." ^ key)
              else if List.mem key otel_map_fields then
                match (get key otel, sub) with
                | Some _map, [] ->
                    if managed key then Some ("otel." ^ key) else None
                | Some map, [ entry ] ->
                    if key = "tracestate" then
                      match get entry map with
                      | Some fields when entries_of fields <> [] ->
                          Some "otel.tracestate"
                      | _ -> None
                    else if List.mem_assoc entry (entries_of map) then
                      Some ("otel." ^ key)
                    else None
                | Some map, entry :: _ when key = "tracestate" -> (
                    match get entry map with
                    | Some fields ->
                        if
                          List.mem_assoc (List.hd sub) (entries_of fields)
                          || entries_of fields <> []
                             && List.length sub >= 1
                             && List.mem_assoc (List.nth sub 0)
                                  (entries_of fields)
                        then Some "otel.tracestate"
                        else None
                    | None -> None)
                | _ -> None
              else None)
      | _ -> None)

(* ---------- MCP server requirements identity/matcher ---------- *)

type mcp_value_matcher =
  | Exact of string
  | Prefix of string
  | Regex of string

(* protocol/src/mcp_policy.rs McpServerRequirement: Identity keeps
   the released exact-match contract (identity.command / identity.url
   strings); Command/Url are the matcher forms under the same key
   (identity.command = { executable, args = [{match, value|
   expression}] }, identity.url = { match, value|expression }).
   Sibling fields beside [identity] are ignored; a requirement
   without [identity] is the missing-field error. *)
type mcp_identity =
  | Legacy_command of string
  | Legacy_url of string
  | Matcher_command of {
      executable : string;
      args : mcp_value_matcher list;
    }
  | Matcher_url of mcp_value_matcher

(* Full-value regex match via Str (anchored); invalid patterns and
   patterns that cannot be wrapped for full matching are rejected. *)
let regex_full_match pattern value =
  try
    let re = Str.regexp ("\\(" ^ pattern ^ "\\)") in
    Str.string_match re value 0 && Str.match_end () = String.length value
  with _ -> false

let regex_valid pattern =
  try
    ignore (Str.regexp ("\\(" ^ pattern ^ "\\)"));
    (* reject constructs that break wrapping: backreferences / lookahead *)
    not
      (String.contains pattern '\\'
      && (let rec go i =
            i + 1 < String.length pattern
            && ((pattern.[i] = '\\'
                 && pattern.[i + 1] >= '1'
                 && pattern.[i + 1] <= '9')
                || go (i + 1))
          in
          go 0))
  with _ -> false

let matcher_matches matcher value =
  match matcher with
  | Exact expected -> expected = value
  | Prefix prefix ->
      String.length value >= String.length prefix
      && String.sub value 0 (String.length prefix) = prefix
  | Regex pattern -> regex_full_match pattern value

(* McpServerValueMatcher: serde tag [match], deny_unknown_fields. *)
let decode_value_matcher context value =
  match value with
  | T.Table entries -> (
      match List.assoc_opt "match" entries with
      | Some (T.String "exact") -> (
          match entries with
          | [ ("match", _); ("value", T.String v) ]
          | [ ("value", T.String v); ("match", _) ] ->
              Ok (Exact v)
          | _ -> err "invalid exact matcher in %s" context)
      | Some (T.String "prefix") -> (
          match entries with
          | [ ("match", _); ("value", T.String v) ]
          | [ ("value", T.String v); ("match", _) ] ->
              Ok (Prefix v)
          | _ -> err "invalid prefix matcher in %s" context)
      | Some (T.String "regex") -> (
          match entries with
          | [ ("match", _); ("expression", T.String pattern) ]
          | [ ("expression", T.String pattern); ("match", _) ] ->
              if regex_valid pattern then Ok (Regex pattern)
              else err "invalid regex `%s`" pattern
          | _ -> err "invalid regex matcher in %s" context)
      | _ -> err "invalid matcher in %s" context)
  | _ -> err "invalid type for matcher in %s" context

let decode_mcp_identity _server_name value =
  match get "identity" value with
  | None -> err "missing field `identity`"
  | Some identity -> (
      let keys = List.map fst (entries_of identity) in
      match (get "command" identity, get "url" identity) with
      | Some (T.String command), None ->
          if keys = [ "command" ] then Ok (Legacy_command command)
          else (match List.find_opt (fun k -> k <> "command" && k <> "url") keys with
           | Some k -> err "unknown field `%s` in mcp identity" k
           | None -> err "unknown field in mcp identity")
      | None, Some (T.String url) ->
          if keys = [ "url" ] then Ok (Legacy_url url)
          else (match List.find_opt (fun k -> k <> "command" && k <> "url") keys with
           | Some k -> err "unknown field `%s` in mcp identity" k
           | None -> err "unknown field in mcp identity")
      | Some (T.Table _ as matcher), None ->
          if keys <> [ "command" ] then (match List.find_opt (fun k -> k <> "command" && k <> "url") keys with
           | Some k -> err "unknown field `%s` in mcp identity" k
           | None -> err "unknown field in mcp identity")
          else
            let* () =
              validate_unknown_fields ~context:"identity.command"
                [ "executable"; "args" ] matcher
            in
            (match (get "executable" matcher, get "args" matcher) with
            | Some (T.String executable), Some (T.Array items) ->
                let rec go index acc = function
                  | [] -> Ok (List.rev acc)
                  | item :: rest -> (
                      match
                        decode_value_matcher "identity.command.args" item
                      with
                      | Ok m -> go (index + 1) (m :: acc) rest
                      | Error reason ->
                          err "invalid argument matcher at index %d: %s"
                            index reason)
                in
                let* args = go 0 [] items in
                Ok (Matcher_command { executable; args })
            | _ ->
                err
                  "identity.command matcher requires executable and args")
      | None, Some (T.Table _ as matcher) ->
          if keys <> [ "url" ] then (match List.find_opt (fun k -> k <> "command" && k <> "url") keys with
           | Some k -> err "unknown field `%s` in mcp identity" k
           | None -> err "unknown field in mcp identity")
          else
            let* m = decode_value_matcher "identity.url" matcher in
            Ok (Matcher_url m)
      | _ -> err "mcp identity requires exactly one of command or url")

let mcp_identity_matches identity ~command ~args ~url =
  match identity with
  | Legacy_command expected -> command = Some expected
  | Legacy_url expected -> url = Some expected
  | Matcher_url matcher ->
      Option.fold ~none:false ~some:(matcher_matches matcher) url
  | Matcher_command { executable; args = matchers } ->
      command = Some executable
      && List.length matchers = List.length args
      && List.for_all2 matcher_matches matchers args

(* Validate every mcp_servers / plugins.*.mcp_servers requirement;
   regex failures report server (or plugin/server) name + source. *)
let validate_mcp_requirements ~source raw =
  let check_servers prefix servers =
    List.fold_left
      (fun acc (name, requirement) ->
        let* () = acc in
        match decode_mcp_identity name requirement with
        | Ok _ -> Ok ()
        | Error reason ->
            Error
              (Req.constraint_error_to_string
                 (Req.Mcp_server_requirement_parse
                    {
                      server_name = prefix ^ name;
                      requirement_source = source;
                      reason;
                    })))
      (Ok ()) (entries_of servers)
  in
  let* () =
    match get "mcp_servers" raw with
    | None -> Ok ()
    | Some servers -> check_servers "" servers
  in
  match get "plugins" raw with
  | None -> Ok ()
  | Some plugins ->
      List.fold_left
        (fun acc (plugin_id, plugin) ->
          let* () = acc in
          match get "mcp_servers" plugin with
          | None -> Ok ()
          | Some servers -> check_servers (plugin_id ^ "/") servers)
        (Ok ()) (entries_of plugins)

(* ---------- exec policy requirements ---------- *)

type exec_prefix_rule = {
  pattern : string list;
  decision : string;
  justification : string option;
}

(* RequirementsExecPolicyToml raw parse (requirements_exec_policy.rs):
   pattern tokens keep token/any_of alternatives unexpanded,
   canonical_matching defaults false, decision is the kebab-case
   enum (allow/prompt/prompt-user/forbidden) or absent. *)
type exec_policy_pattern_token = {
  token : string option;
  any_of : string list option;
}

type exec_policy_prefix_rule_toml = {
  canonical_matching : bool;
  toml_pattern : exec_policy_pattern_token list;
  toml_decision : string option;
  toml_justification : string option;
}

let decode_exec_policy_toml raw =
  let rules =
    match get "rules" raw with Some rules -> rules | None -> raw
  in
  match get "prefix_rules" rules with
  | Some (T.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            let pattern =
              match get "pattern" item with
              | Some (T.Array tokens) ->
                  Some
                    (List.map
                       (fun token ->
                         {
                           token =
                             Option.bind (get "token" token) string_of_value;
                           any_of =
                             Option.bind (get "any_of" token)
                               string_list_of_value;
                         })
                       tokens)
              | _ -> None
            in
            let decision =
              match get "decision" item with
              | None -> Ok None
              | Some (T.String decision)
                when List.mem decision
                       [ "allow"; "prompt"; "prompt-user"; "forbidden" ] ->
                  Ok (Some decision)
              | Some (T.String other) ->
                  Error
                    (Printf.sprintf
                       "unknown variant `%s`, expected one of `allow`, \
                        `prompt`, `prompt-user`, `forbidden`"
                       other)
              | Some _ -> Error "invalid type for `decision`"
            in
            match (pattern, decision) with
            | Some pattern, Ok decision ->
                go
                  ({
                     canonical_matching =
                       Option.value
                         (Option.bind
                            (get "canonical_matching" item)
                            bool_of_value)
                         ~default:false;
                     toml_pattern = pattern;
                     toml_decision = decision;
                     toml_justification =
                       Option.bind (get "justification" item)
                         string_of_value;
                   }
                  :: acc)
                  rest
            | None, _ -> Error "missing field `pattern`"
            | _, Error e -> Error e)
      in
      go [] items
  | _ -> Error "missing field `prefix_rules`"

let decode_exec_policy ~source raw =
  let fail reason =
    Error
      (Req.constraint_error_to_string
         (Req.Exec_policy_parse { requirement_source = source; reason }))
  in
  match get "rules" raw with
  | None -> Ok []
  | Some rules -> (
      match get "prefix_rules" rules with
      | None -> Ok []
      | Some (T.Array []) -> fail "rules prefix_rules cannot be empty"
      | Some (T.Array items) ->
          let rec go index acc = function
            | [] -> Ok (List.rev acc)
            | item :: rest -> (
                let pattern : string list list =
                  match get "pattern" item with
                  | Some (T.Array tokens) ->
                      List.map
                        (fun token ->
                          match get "token" token with
                          | Some (T.String s) -> [ s ]
                          | _ -> (
                              match get "any_of" token with
                              | Some (T.Array options) ->
                                  List.filter_map
                                    (function
                                      | T.String s -> Some s | _ -> None)
                                    options
                              | _ -> []))
                        tokens
                  | _ -> []
                in
                if pattern = [] || List.exists (fun alts -> alts = []) pattern
                then
                  fail
                    (Printf.sprintf
                       "rules prefix_rule at index %d has an empty pattern"
                       index)
                else if
                  match get "justification" item with
                  | Some (T.String s) -> blank s
                  | _ -> false
                then
                  fail
                    (Printf.sprintf
                       "rules prefix_rule at index %d has an empty justification"
                       index)
                else
                  match get "decision" item with
                  | None ->
                      fail
                        (Printf.sprintf
                           "rules prefix_rule at index %d is missing a decision"
                           index)
                  | Some (T.String "allow") ->
                      fail
                        (Printf.sprintf
                           "rules prefix_rule at index %d has decision \
                        'allow', which is not permitted in \
                        requirements.toml: Codex merges these rules with \
                        other config and uses the most restrictive result \
                        (use 'prompt', 'prompt-user', or 'forbidden')"
                           index)
                  | Some (T.String decision)
                    when List.mem decision
                           [ "prompt"; "prompt-user"; "forbidden" ] ->
                      let expanded =
                        match pattern with
                        | [] -> []
                        | head_options :: tail ->
                            let tail_tokens =
                              List.map
                                (fun options ->
                                  match options with
                                  | [ single ] -> single
                                  | _ -> String.concat "|" options)
                                tail
                            in
                            List.map
                              (fun head -> head :: tail_tokens)
                              head_options
                      in
                      let rules =
                        List.map
                          (fun pattern ->
                            {
                              pattern;
                              decision;
                              justification =
                                Option.bind (get "justification" item)
                                  string_of_value;
                            })
                          expanded
                      in
                      go (index + 1) (List.rev_append rules acc) rest
                  | Some _ -> fail "unknown decision in prefix rule")
          in
          go 0 [] items
      | Some _ -> fail "invalid type for `rules.prefix_rules`")

(* Network domain permission containers project to allowed/denied lists. *)
let network_domain_projection domains =
  let allowed, denied =
    List.partition (fun (_, v) -> v = T.String "allow") (entries_of domains)
  in
  ( List.map fst allowed,
    List.map fst denied )

let header_injection_debug injection =
  (* names only; values redacted *)
  let names =
    List.map fst (entries_of (Option.value (get "headers" injection) ~default:(T.Table [])))
  in
  Printf.sprintf "NetworkHeaderInjection { host: %s, headers: [%s] }"
    (Option.value (Option.bind (get "host" injection) string_of_value)
       ~default:"")
    (String.concat ", " names)


(* RequestHeaderToml Debug (browser_computer_use_requirements):
   the header name is shown, the value is always [REDACTED], and
   the parent requirements Debug inherits the redaction. *)
let request_header_debug header =
  Printf.sprintf "RequestHeaderToml { name: %S, value: \"[REDACTED]\" }"
    (Option.value (Option.bind (get "name" header) string_of_value)
       ~default:"")

let rec redact_request_headers = function
  | T.Table entries ->
      T.Table
        (List.map
           (fun (key, value) ->
             if key = "request_headers" then
               match value with
               | T.Array headers ->
                   ( key,
                     T.Array
                       (List.map
                          (function
                            | T.Table fields ->
                                T.Table
                                  (List.map
                                     (fun (k, v) ->
                                       if k = "value" then
                                         (k, T.String "[REDACTED]")
                                       else (k, v))
                                     fields)
                            | other -> other)
                          headers) )
               | other -> (key, other)
             else (key, redact_request_headers value))
           entries)
  | T.Array items -> T.Array (List.map redact_request_headers items)
  | other -> other

let requirements_toml_debug raw = T.to_string (redact_request_headers raw)

(* Exec-policy evaluation over decoded prefix rules: a rule matches
   when its pattern is a prefix of the command tokens; the longest
   match wins, forbidden beats prompt on ties. *)
type exec_policy_evaluation = {
  matched_decision : string;
  matched_prefix : string list;
  matched_justification : string option;
}

let exec_policy_check rules tokens =
  let is_prefix pattern =
    let rec go = function
      | [], _ -> true
      | _ :: _, [] -> false
      | p :: ps, t :: ts -> p = t && go (ps, ts)
    in
    go (pattern, tokens)
  in
  let severity = function "forbidden" -> 2 | "prompt" -> 1 | _ -> 0 in
  match List.filter (fun rule -> is_prefix rule.pattern) rules with
  | [] -> None
  | first :: rest ->
      let best =
        List.fold_left
          (fun best rule ->
            if
              List.length rule.pattern > List.length best.pattern
              || (List.length rule.pattern = List.length best.pattern
                 && severity rule.decision > severity best.decision)
            then rule
            else best)
          first rest
      in
      Some
        {
          matched_decision = best.decision;
          matched_prefix = best.pattern;
          matched_justification = best.justification;
        }
