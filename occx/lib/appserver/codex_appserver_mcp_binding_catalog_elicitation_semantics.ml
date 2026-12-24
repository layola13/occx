(* Completeness deepening round 4 (appserver line): behavioral 1:1
   transcription of generic-note Partial modules codex-mcp binding,
   catalog, elicitation, mcp/mod, connection_manager/tool_catalog
   (openai/codex 52baeae).  Registration resolution, permission and
   elicitation policy decisions, name/URL shaping and catalog
   admission tables; live MCP connections stay in COVERAGE.md. *)

module J = Codex_json

let transcribed_modules =
  [
    ("codex-mcp/src/binding.rs", 611);
    ("codex-mcp/src/catalog.rs", 956);
    ("codex-mcp/src/elicitation.rs", 795);
    ("codex-mcp/src/mcp/mod.rs", 965);
    ("codex-mcp/src/connection_manager/tool_catalog.rs", 1103);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let lowercase = String.lowercase_ascii

(* ---------- catalog.rs: keys, sources, precedence ---------- *)

let codex_apps_mcp_server_name = "codex_apps"
let default_mcp_server_environment_id = "local"

(* McpServerKey: unscoped (thread-wide) or environment-scoped. *)
type server_key = { key_name : string; key_environment : string option }

let unscoped_key name = { key_name = name; key_environment = None }

let scoped_key environment_id name =
  { key_name = name; key_environment = Some environment_id }

type plugin_attribution = {
  plugin_id : string;
  display_name : string;
  agent_plugin : bool;
  host_root : string option;
}

type server_source =
  | Plugin_source of plugin_attribution
  | Selected_plugin_source of plugin_attribution
  | Config_source
  | Compatibility_source of string
  | Extension_source of string * bool (* id, host_owned_apps *)

let source_is_agent_plugin = function
  | Plugin_source attribution | Selected_plugin_source attribution ->
      attribution.agent_plugin
  | Config_source | Compatibility_source _ | Extension_source _ -> false

let source_is_host_owned_apps source ~name ~is_local_environment =
  name = codex_apps_mcp_server_name && is_local_environment
  &&
  match source with
  | Compatibility_source _ -> true
  | Extension_source (_, host_owned_apps) -> host_owned_apps
  | Plugin_source _ | Selected_plugin_source _ | Config_source -> false

(* A disabled selected-plugin registration is not a name veto. *)
let disabled_registration_is_name_veto = function
  | Selected_plugin_source _ -> false
  | _ -> true

(* RegistrationPrecedence tiers; plugin order is Reverse (earlier
   plugin wins), extension order is plain (later contribution wins
   because stable sort + last insert). *)
let precedence_tier = function
  | `Plugin _ -> 0
  | `Selected_plugin _ -> 1
  | `Config -> 2
  | `Compatibility -> 3
  | `Extension _ -> 4

let precedence_rank = function
  | `Plugin order -> (0, -order)
  | `Selected_plugin order -> (1, -order)
  | `Config -> (2, 0)
  | `Compatibility -> (3, 0)
  | `Extension order -> (4, order)

type credential_policy = Host_fallback_allowed | Executor_only

(* Registration key derivation: plugin/selected and executor-only
   config are environment-scoped; the rest are unscoped. *)
let registration_key source ~credential_policy ~environment_id ~name =
  match source with
  | Plugin_source _ | Selected_plugin_source _ ->
      scoped_key environment_id name
  | Config_source when credential_policy = Executor_only ->
      scoped_key environment_id name
  | Config_source | Compatibility_source _ | Extension_source _ ->
      unscoped_key name

(* Selected-plugin credential policy: non-local source environment
   plus HTTP transport means executor-only. *)
let selected_plugin_credential_policy ~source_environment_id ~is_http =
  if source_environment_id <> default_mcp_server_environment_id && is_http
  then Executor_only
  else Host_fallback_allowed

type exposure = Legacy | Environment_qualified

let exposure_environment_id exposure key =
  match exposure with Legacy -> None | Environment_qualified -> key.key_environment

type catalog_registration = {
  reg_key : server_key;
  reg_source : server_source;
  reg_environment_id : string;
  reg_is_local_environment : bool;
  mutable reg_enabled : bool;
  mutable reg_disabled_reason : string option;
  (* requirements | explicitAndRequirements | unknown *)
  reg_auth : string; (* chatgpt | oauth | emaAuth | ... *)
  reg_precedence : [ `Plugin of int | `Selected_plugin of int | `Config
                   | `Compatibility | `Extension of int ];
  reg_credential_policy : credential_policy;
  reg_has_request_auth_provider : bool;
  reg_has_request_hook : bool;
  reg_transport_id : string;
}

type catalog_action =
  | Register of catalog_registration
  | Remove of {
      remove_name : string;
      remove_source : server_source;
      remove_precedence :
        [ `Plugin of int | `Selected_plugin of int | `Config
        | `Compatibility | `Extension of int ];
    }

let action_name = function
  | Register registration -> registration.reg_key.key_name
  | Remove { remove_name; _ } -> remove_name

let action_key = function
  | Register registration -> registration.reg_key
  | Remove { remove_name; _ } -> unscoped_key remove_name

let action_precedence = function
  | Register registration -> registration.reg_precedence
  | Remove { remove_precedence; _ } -> remove_precedence

let action_conflict_label = function
  | Register _ -> "register"
  | Remove _ -> "remove"

(* Environment authority gate (build_with_environment_authority):
   disabled and host-owned Apps registrations are skipped entirely. *)
let authority_allows ~authority ~source ~matches_requirement
    ~plugin_allowed =
  match authority with
  | `Unrestricted -> true
  | `Selected_plugins_only -> (
      match source with Selected_plugin_source _ -> true | _ -> false)
  | `Unavailable -> false
  | `Restricted -> (
      match source with
      | Config_source | Compatibility_source _ | Extension_source _ ->
          matches_requirement
      | Plugin_source _ | Selected_plugin_source _ -> plugin_allowed)

(* Restricted plugin policy: an empty server map denies every
   plugin; a plugins map with no mcp_servers entries at all allows;
   otherwise the plugin's own requirement must match. *)
let restricted_plugin_allowed ~servers_empty ~any_plugin_has_mcp_servers
    ~requirement_matches =
  (not servers_empty)
  && ((not any_plugin_has_mcp_servers) || requirement_matches)

type resolved_catalog = {
  exposure : exposure;
  servers : (server_key * catalog_registration) list;
  conflicts : (server_key * string * string list) list;
  disabled_server_names : string list;
  requirements_disabled : (string * string) list;
  actions : catalog_action list;
}

(* build(): stable precedence sort (action order breaks ties, last
   insert wins), legacy grouping by name with the first-executor
   preservation rule, thread-wide override of scoped peers,
   same-tier conflicts, disabled-name veto persistence, EMA gate. *)
let catalog_build ~exposure ~disabled_names ~ema_allowed actions =
  let sorted =
    List.stable_sort
      (fun a b ->
        compare
          (precedence_rank (action_precedence a))
          (precedence_rank (action_precedence b)))
      actions
  in
  let winners : (server_key, catalog_action) Hashtbl.t = Hashtbl.create 16 in
  let by_key_tier : (server_key * int, catalog_action list ref) Hashtbl.t =
    Hashtbl.create 16
  in
  List.iter
    (fun action ->
      let key =
        match exposure with
        | Legacy -> unscoped_key (action_name action)
        | Environment_qualified -> action_key action
      in
      let skip =
        exposure = Legacy
        &&
        match action with
        | Register registration
          when registration.reg_source = Config_source
               && registration.reg_key.key_environment <> None -> (
            match Hashtbl.find_opt winners key with
            | None -> false
            | Some previous ->
                let replaces_plugin =
                  match previous with
                  | Register previous ->
                      (match previous.reg_source with
                       | Plugin_source _ | Selected_plugin_source _ -> true
                       | _ -> false)
                      && previous.reg_environment_id
                         = registration.reg_environment_id
                  | Remove _ -> false
                in
                not replaces_plugin)
        | _ -> false
      in
      if not skip then begin
        Hashtbl.replace winners key action;
        let tier_key = (key, precedence_tier (action_precedence action)) in
        let bucket =
          match Hashtbl.find_opt by_key_tier tier_key with
          | Some bucket -> bucket
          | None ->
              let bucket = ref [] in
              Hashtbl.replace by_key_tier tier_key bucket;
              bucket
        in
        bucket := !bucket @ [ action ]
      end)
    sorted;
  (* Thread-wide entry at equal-or-higher precedence removes scoped
     peers of the same name. *)
  let overridden =
    Hashtbl.fold
      (fun key action acc ->
        match action with
        | Register registration when key.key_environment <> None -> (
            match Hashtbl.find_opt winners (unscoped_key registration.reg_key.key_name) with
            | Some unscoped
              when precedence_rank (action_precedence unscoped)
                   >= precedence_rank registration.reg_precedence ->
                key :: acc
            | _ -> acc)
        | _ -> acc)
      winners []
  in
  List.iter (Hashtbl.remove winners) overridden;
  let conflicts =
    Hashtbl.fold
      (fun (key, _tier) bucket acc ->
        if List.length !bucket < 2 then acc
        else
          let outcome =
            match Hashtbl.find_opt winners key with
            | Some action -> Some (action_conflict_label action)
            | None -> (
                match
                  Hashtbl.find_opt winners
                    (unscoped_key (action_name (List.hd !bucket)))
                with
                | Some action -> Some (action_conflict_label action)
                | None -> None)
          in
          match outcome with
          | None -> acc
          | Some outcome ->
              (key, outcome, List.map action_conflict_label !bucket) :: acc)
      by_key_tier []
  in
  let disabled = ref disabled_names in
  let requirements_disabled = ref [] in
  let servers =
    Hashtbl.fold
      (fun key action acc ->
        match action with
        | Remove _ -> acc
        | Register registration ->
            let name = registration.reg_key.key_name in
            let persist_disabled_name =
              key.key_environment = None
              && disabled_registration_is_name_veto registration.reg_source
              && not
                   ((match registration.reg_source with
                     | Plugin_source _ | Selected_plugin_source _ -> true
                     | _ -> false)
                    && registration.reg_auth = "emaAuth")
            in
            (if (not registration.reg_enabled) && persist_disabled_name then
               match registration.reg_disabled_reason with
              | Some "requirements" ->
                  requirements_disabled :=
                    (name, "requirements") :: !requirements_disabled
              | Some "explicitAndRequirements" ->
                  requirements_disabled :=
                    (name, "requirements") :: !requirements_disabled;
                  if not (List.mem name !disabled) then
                    disabled := name :: !disabled
               | Some _ | None ->
                   if not (List.mem name !disabled) then
                     disabled := name :: !disabled);
            (if List.mem name !disabled then
               registration.reg_enabled <- false);
            if
              (not
                 (source_is_host_owned_apps registration.reg_source ~name
                    ~is_local_environment:
                      registration.reg_is_local_environment))
              && List.mem_assoc name !requirements_disabled
            then begin
              registration.reg_enabled <- false;
              registration.reg_disabled_reason <- Some "requirements"
            end;
            (if registration.reg_auth = "emaAuth" then
               registration.reg_enabled <-
                 registration.reg_enabled
                 && registration.reg_source = Config_source
                 && ema_allowed registration);
            (registration.reg_key, registration) :: acc)
      winners []
  in
  {
    exposure;
    servers;
    conflicts;
    disabled_server_names = !disabled;
    requirements_disabled = !requirements_disabled;
    actions = sorted;
  }

let catalog_server catalog key =
  List.assoc_opt key catalog.servers

(* resolve_server_name: unscoped winner first, else the first
   action (in precedence order) whose exact key still resolves. *)
let catalog_resolve_server_name catalog name =
  match List.find_opt (fun (key, _) -> key = unscoped_key name) catalog.servers with
  | Some (key, _) -> Some key
  | None ->
      List.find_map
        (fun action ->
          if action_name action = name then
            match
              List.find_opt
                (fun (key, _) -> key = action_key action)
                catalog.servers
            with
            | Some (key, _) -> Some key
            | None -> None
          else None)
        catalog.actions

let catalog_resolve_server_key catalog ~name ~environment_id =
  match environment_id with
  | Some environment_id -> scoped_key environment_id name
  | None ->
      Option.value (catalog_resolve_server_name catalog name)
        ~default:(unscoped_key name)

(* legacy_server_name: shadowed peers are omitted from the
   name-only projection. *)
let catalog_legacy_server_name catalog key =
  match catalog_resolve_server_name catalog key.key_name with
  | Some resolved -> if resolved = key then Some key.key_name else None
  | None -> if key.key_environment = None then Some key.key_name else None

let catalog_configured_servers catalog =
  List.filter_map
    (fun (key, registration) ->
      Option.map
        (fun name -> (name, registration))
        (catalog_legacy_server_name catalog key))
    catalog.servers

let catalog_plugin_attributions catalog =
  List.filter_map
    (fun (key, registration) ->
      match registration.reg_source with
      | Plugin_source attribution | Selected_plugin_source attribution ->
          Some (key, attribution)
      | _ -> None)
    catalog.servers

let catalog_selected_plugin_keys catalog =
  List.filter_map
    (fun (key, registration) ->
      match registration.reg_source with
      | Selected_plugin_source _ -> Some key
      | _ -> None)
    catalog.servers

(* with_materialized_servers: unknown names panic upstream; a
   transport change disables registrations carrying in-process
   credentials instead of retargeting them. *)
let materialized_registration_decide ~known ~has_credentials
    ~transport_changed =
  if not known then `Panic_missing_registration
  else if has_credentials && transport_changed then `Disable
  else `Keep_credentials

let materialized_precedence = function
  | Plugin_source _ -> `Plugin 0
  | Selected_plugin_source _ -> `Selected_plugin 0
  | Config_source -> `Config
  | Compatibility_source _ -> `Compatibility
  | Extension_source _ -> `Extension 0

(* ---------- binding.rs ---------- *)

(* prepare_call admission: source, catalog entry, model visibility
   and a client must all exist; PreparedMcpCall::new additionally
   requires a permission source. *)
let prepare_call_admitted ~has_source ~has_tool ~model_visible ~has_client
    ~has_permission_source =
  has_source && has_tool && model_visible && has_client
  && has_permission_source

(* Resource routing: binding clients win over the connection set;
   template listing is skipped (empty) for opted-out servers. *)
let binding_resource_route ~has_client ~skips_templates ~templates =
  if templates && skips_templates then `Empty_templates
  else if has_client then `Binding_client
  else `Connection_set

let binding_debug_fields = [ "tools"; "server_count" ]

let is_apps_attribution_header name =
  lowercase name = "x-openai-product-sku" || lowercase name = "originator"

(* permits_result_body: host-owned Apps, streamable HTTP without
   bearer/helper, ChatGPT session + ChatGpt auth, attribution-only
   headers, and a matching result-body source. *)
let permits_result_body ~is_host_owned_apps ~is_streamable_http
    ~has_bearer_env ~has_headers_helper ~session_auth ~server_auth
    ~header_names ~source_matches =
  is_host_owned_apps && is_streamable_http && (not has_bearer_env)
  && (not has_headers_helper)
  && (session_auth = "chatgpt" || session_auth = "chatgptAuthTokens")
  && server_auth = "chatgpt"
  && List.for_all is_apps_attribution_header header_names
  && source_matches

(* Effective tool timeout: min of server/requested when both set. *)
let effective_tool_timeout ~server ~requested =
  match (server, requested) with
  | Some server, Some requested -> Some (min server requested)
  | Some _ as server, None -> server
  | None, requested -> requested

(* Timeout shape after trusted-access preparation: an explicit
   requested timeout stays Overall(remaining); a server-only
   timeout becomes PerRequest{initial: remaining, follow_up: full};
   zero remaining is a request timeout error. *)
let tool_call_timeout_shape ~effective ~requested ~remaining =
  match effective with
  | None -> `Overall_none
  | Some timeout ->
      if remaining <= 0 then `Timeout_error timeout
      else if requested <> None then `Overall remaining
      else `Per_request (remaining, timeout)

let tool_call_failed_context ~server_name ~tool_name =
  Printf.sprintf "tool call failed for `%s/%s`" server_name tool_name

let catalog_changed_rejection ~server_name ~tool_name =
  Printf.sprintf
    "tool call rejected because the catalog changed after `%s/%s` was \
     prepared"
    server_name tool_name

(* call_tool_result_from_rmcp: unserializable content becomes the
   "<content>" placeholder string; meta drops on failure. *)
let call_tool_content_item = function
  | Some json -> json
  | None -> J.String "<content>"

(* ---------- elicitation.rs ---------- *)

let strict_auto_review_decline_message =
  "Automated review of this operation failed. Do not proceed without \
   asking the user for explicit approval."

let elicitation_response_json ~action ~content ~meta =
  J.Object
    [
      ("action", J.String action);
      ("content", Option.value content ~default:J.Null);
      ("_meta", Option.value meta ~default:J.Null);
    ]

let strict_auto_review_decline () =
  elicitation_response_json ~action:"decline" ~content:None
    ~meta:
      (Some
         (J.Object
            [ ("message", J.String strict_auto_review_decline_message) ]))

let decline_response () =
  elicitation_response_json ~action:"decline" ~content:None ~meta:None

(* ElicitationPolicy::for_interaction: only host-owned Apps form /
   user-verification requests with preserveOnSteer, not tool-call
   approvals, unscoped, may keep the turn open on steer. *)
let elicitation_policy ~request_kind ~meta ~approval_kind
    ~scoped_environment ~is_host_owned_apps =
  let preserve =
    match meta with
    | Some meta -> J.find "openai/preserveOnSteer" meta = Some (J.Bool true)
    | None -> false
  in
  if
    (request_kind = "form" || request_kind = "userVerification")
    && meta <> None && preserve
    && approval_kind <> Some "mcp_tool_call"
    && (not scoped_environment) && is_host_owned_apps
  then "keepTurnOpenOnSteer"
  else "blockToolResults"

let elicitation_is_rejected_by_policy = function
  | `Never -> true
  | `On_request | `Unless_trusted -> false
  | `Granular allows_mcp_elicitations -> not allows_mcp_elicitations

(* can_auto_accept: only an MCP form with no schema properties. *)
let can_auto_accept_elicitation ~kind ~properties_empty =
  kind = "mcpForm" && properties_empty

(* Full-access form surfacing: enabled router flag, auto-approved
   prompt, no approval-kind meta, non-empty form properties. *)
let should_surface_form_in_full_access ~router_enabled ~auto_approved
    ~has_approval_kind ~kind ~properties_empty =
  router_enabled && auto_approved && (not has_approval_kind)
  && (kind = "mcpForm" || kind = "openaiElicitationForm")
  && not properties_empty

(* Strict auto-review reviewer response acceptance: accept with
   empty-object content, or decline/cancel with no content, and
   meta approvals_reviewer == "auto_review". Anything else, None,
   or an error declines with the strict message. *)
let strict_review_response_accepted ~action ~content ~reviewer_meta =
  ((action = "accept" && content = Some (J.Object []))
   || ((action = "decline" || action = "cancel") && content = None))
  && reviewer_meta = Some "auto_review"

(* Sender routing order: user-verification gate, tool-suggestion
   decline, missing authority decline, missing permission profile
   decline, strict-review branch, auto-accept, policy rejection,
   reviewer, then surface to the user. *)
let elicitation_route ~kind ~user_verification_enabled ~approval_kind
    ~has_authority ~has_permission_profile ~strict_meta
    ~granular_allows ~has_reviewer ~auto_approved ~can_auto_accept
    ~surface_full_access ~policy_rejected =
  if kind = "userVerification" then
    if user_verification_enabled then `Route_user_verification
    else `Cancel_approval_unavailable
  else if approval_kind = Some "tool_suggestion" then `Decline
  else if not has_authority then `Decline
  else if not has_permission_profile then `Decline
  else
    match strict_meta with
    | `Invalid -> `Strict_decline
    | `True ->
        if (not granular_allows) || not has_reviewer then `Strict_decline
        else `Strict_review
    | `Absent | `False ->
        if auto_approved && can_auto_accept then `Auto_accept
        else if (not surface_full_access) && policy_rejected then `Decline
        else if (not surface_full_access) && has_reviewer then
          `Reviewer_then_surface
        else `Surface

let user_verification_enabled_of_extensions extensions =
  match J.find "openai/elicitation" extensions with
  | Some settings -> (
      match J.find "userVerification" settings with
      | Some (J.Object _) -> true
      | _ -> false)
  | None -> false

(* Router: public token ids are codex-mcp-elicitation-<counter>. *)
let public_elicitation_request_id counter =
  Printf.sprintf "codex-mcp-elicitation-%d" counter

type elicitation_router = {
  pending : (string * string, bool) Hashtbl.t;
  (* key -> has abandonment events *)
  mutable phase : [ `Open | `Closing | `Closed ];
  mutable terminal_actions : int;
  mutable full_access_form_input : bool;
}

let elicitation_router_new () =
  {
    pending = Hashtbl.create 16;
    phase = `Open;
    terminal_actions = 0;
    full_access_form_input = false;
  }

let router_take_responder router key =
  match Hashtbl.find_opt router.pending key with
  | None -> None
  | Some has_abandonment ->
      Hashtbl.remove router.pending key;
      router.terminal_actions <- router.terminal_actions + 1;
      Some has_abandonment

let router_delivery_finished router =
  router.terminal_actions <- router.terminal_actions - 1;
  if router.phase = `Closing && router.terminal_actions = 0 then
    router.phase <- `Closed

(* close(): only abandonment-carrying (unbounded) responders are
   extracted and abandoned; bounded ones keep request-only
   behavior. Already-closed is a no-op. *)
let router_close router =
  if router.phase = `Closed then []
  else begin
    if router.phase = `Open then router.phase <- `Closing;
    let extracted =
      Hashtbl.fold
        (fun key has_abandonment acc ->
          if has_abandonment then key :: acc else acc)
        router.pending []
    in
    List.iter (Hashtbl.remove router.pending) extracted;
    router.terminal_actions <- router.terminal_actions + 1;
    extracted
  end

let router_resolve_error = function
  | `Not_found -> "elicitation request not found"
  | `Receiver_closed -> "elicitation response receiver closed"
  | `Router_unavailable -> "elicitation request router unavailable"
  | `Router_closed -> "elicitation request router closed"

(* No event channel: decline immediately, nothing is published. *)
let request_user_interaction_no_events = decline_response

let elicitation_event_ids = ("mcp_elicitation_request", "mcp_elicitation_abandoned")

let elicitation_delivery_contexts = function
  | `User_verification ->
      ( "failed to deliver user-verification request",
        "user-verification response channel closed" )
  | `Other ->
      ( "failed to deliver MCP elicitation request",
        "elicitation request channel closed unexpectedly" )

(* ---------- mcp/mod.rs ---------- *)

let default_codex_apps_mcp_product_sku = "codex"
let mcp_tool_name_prefix = "mcp"
let mcp_tool_name_delimiter = "__"
let codex_connectors_token_env_var = "CODEX_CONNECTORS_TOKEN"
let default_optional_mcp_startup_grace_secs = 1

let snapshot_include_resources = function
  | `Full -> true
  | `Tools_and_auth_only -> false

(* sanitize: ASCII alphanumeric and '_' survive, every other char
   (including '-') becomes one '_'; empty becomes "_". Char-wise
   over Unicode scalar values. *)
let sanitize_responses_api_tool_name name =
  let buf = Buffer.create (String.length name) in
  let rec go i =
    if i < String.length name then
      let byte = Char.code name.[i] in
      if byte < 0x80 then begin
        let c = name.[i] in
        Buffer.add_char buf
          (if
             (c >= 'a' && c <= 'z')
             || (c >= 'A' && c <= 'Z')
             || (c >= '0' && c <= '9')
             || c = '_'
           then c
           else '_');
        go (i + 1)
      end
      else begin
        Buffer.add_char buf '_';
        let width =
          if byte >= 0xF0 then 4 else if byte >= 0xE0 then 3 else 2
        in
        go (min (String.length name) (i + width))
      end
  in
  go 0;
  let sanitized = Buffer.contents buf in
  if sanitized = "" then "_" else sanitized

let qualified_mcp_tool_name_prefix server_name =
  sanitize_responses_api_tool_name
    (mcp_tool_name_prefix ^ mcp_tool_name_delimiter ^ server_name
   ^ mcp_tool_name_delimiter)

(* mcp_permission_prompt_is_auto_approved *)
let permission_prompt_auto_approved ~tool_approval_mode ~approval_policy
    ~permission_profile =
  if tool_approval_mode = Some "approve" then true
  else if approval_policy <> "never" then false
  else
    match permission_profile with
    | `Disabled | `External -> true
    | `Managed_full_disk_write -> true
    | `Managed_restricted -> false

(* set_server_permissions decision per enabled server. *)
let server_permissions_kind ~enabled ~in_catalog ~is_host_owned_apps
    ~has_environment_sandbox ~is_local_environment ~is_selected_plugin =
  if (not enabled) || not in_catalog then None
  else if is_host_owned_apps then Some "thread"
  else if has_environment_sandbox then Some "environment"
  else if is_local_environment || is_selected_plugin then Some "thread"
  else None

(* for_threadless_operations: default profile, every enabled
   server on thread permissions. *)
let threadless_permissions servers =
  List.filter_map
    (fun (key, enabled) -> if enabled then Some (key, "thread") else None)
    servers

let host_owned_codex_apps_enabled ~apps_enabled ~auth_uses_codex_backend =
  apps_enabled && auth_uses_codex_backend

let origin_of_url url =
  (* scheme://host[:port] *)
  match String.index_opt url ':' with
  | None -> None
  | Some colon ->
      let scheme = String.sub url 0 colon in
      if scheme <> "http" && scheme <> "https" then None
      else
        let rest =
          String.sub url (colon + 1) (String.length url - colon - 1)
        in
        if not (starts_with "//" rest) then None
        else
          let authority_and_path =
            String.sub rest 2 (String.length rest - 2)
          in
          let authority =
            match String.index_opt authority_and_path '/' with
            | Some slash -> String.sub authority_and_path 0 slash
            | None -> authority_and_path
          in
          let authority =
            match String.rindex_opt authority '@' with
            | Some at ->
                String.sub authority (at + 1)
                  (String.length authority - at - 1)
            | None -> authority
          in
          if authority = "" then None
          else Some (scheme ^ "://" ^ lowercase authority)

let host_of_origin origin =
  match String.index_opt origin ':' with
  | None -> origin
  | Some colon ->
      let rest =
        String.sub origin (colon + 3) (String.length origin - colon - 3)
      in
      let host =
        match String.rindex_opt rest ':' with
        | Some port_colon -> String.sub rest 0 port_colon
        | None -> rest
      in
      host

(* is_trusted_chatgpt_mcp_server: http(s) origin equal to the
   ChatGPT / gov origins, or to an https chatgpt-staging origin
   configured as the base URL. *)
let chatgpt_codex_base_url = "https://chatgpt.com/backend-api/codex"

let is_trusted_chatgpt_mcp_server ~transport_url ~chatgpt_base_url =
  match transport_url with
  | None -> false
  | Some url -> (
      match origin_of_url url with
      | None -> false
      | Some origin ->
          let trusted =
            [ chatgpt_codex_base_url; "https://gov.chatgpt.com" ]
            |> List.filter_map origin_of_url
          in
          if List.mem origin trusted then true
          else
            match origin_of_url chatgpt_base_url with
            | Some staging when starts_with "https://" staging ->
                let host = host_of_origin staging in
                (host = "chatgpt-staging.com"
                 || ends_with ".chatgpt-staging.com" host)
                && origin = staging
            | _ -> false)

(* effective_mcp_server: codex_apps drops out unless host-owned
   Apps are enabled; ChatGpt auth on an untrusted server without a
   request auth provider downgrades to OAuth. *)
let effective_server_decide ~name ~apps_enabled ~auth_uses_codex_backend
    ~has_request_auth_provider ~auth ~trusted_chatgpt =
  if
    name = codex_apps_mcp_server_name
    && not (host_owned_codex_apps_enabled ~apps_enabled
              ~auth_uses_codex_backend)
  then None
  else
    let auth =
      if (not has_request_auth_provider) && auth = "chatgpt"
         && not trusted_chatgpt
      then "oauth"
      else auth
    in
    Some auth

let codex_apps_bearer_token_env_var = function
  | `Present_nonblank | `Not_unicode -> Some codex_connectors_token_env_var
  | `Present_blank | `Not_present -> None

let normalize_codex_apps_base_url base_url =
  let rec trim_end s =
    if ends_with "/" s then trim_end (String.sub s 0 (String.length s - 1))
    else s
  in
  let base_url = trim_end base_url in
  if
    (starts_with "https://chatgpt.com" base_url
     || starts_with "https://chat.openai.com" base_url)
    && not (contains "/backend-api" base_url)
  then base_url ^ "/backend-api"
  else base_url

let codex_apps_mcp_url_for_base_url base_url =
  let base_url = normalize_codex_apps_base_url base_url in
  let base_url =
    if contains "/backend-api" base_url || contains "/api/codex" base_url
    then base_url
    else base_url ^ "/api/codex"
  in
  base_url ^ "/ps/mcp"

(* mcp_server_config_for_url fixed fields. *)
let codex_apps_server_config_fields ~product_sku ~originator =
  let sku = Option.value product_sku ~default:default_codex_apps_mcp_product_sku in
  let headers =
    ("X-OpenAI-Product-Sku", sku)
    :: (match originator with Some o -> [ ("originator", o) ] | None -> [])
  in
  ( headers,
    [
      ("enabled", "true");
      ("required", "false");
      ("supportsParallelToolCalls", "false");
      ("startupTimeoutSec", "30");
      ("environmentId", default_mcp_server_environment_id);
    ] )

(* Status snapshot auth override: authentication-failed servers
   flip OAuth (or EMA-configured) entries to NotLoggedIn. *)
let snapshot_auth_status ~current ~is_ema_configured ~authentication_failed =
  if authentication_failed && (current = "oauth" || is_ema_configured) then
    "notLoggedIn"
  else current

let tool_plugin_names_normalize names =
  List.sort_uniq String.compare names

let connector_id_allowed ~disabled_connector_ids = function
  | None -> true
  | Some id -> not (List.mem id disabled_connector_ids)

(* ---------- connection_manager/tool_catalog.rs ---------- *)

let search_model_switch_timeout_secs = 2

(* tool_is_model_visible: ui.visibility metadata hides the tool
   unless it explicitly lists "model"; no such metadata is visible. *)
let tool_is_model_visible meta =
  match meta with
  | None -> true
  | Some meta -> (
      match J.find "ui" meta with
      | Some (J.Object _ as ui) -> (
          match J.find "visibility" ui with
          | Some (J.Array targets) ->
              List.exists (fun target -> target = J.String "model") targets
          | _ -> true)
      | _ -> true)

let tracks_tool_list_changes ~refresh_tool_list ~is_codex_apps =
  refresh_tool_list && not is_codex_apps

let has_pending_tool_list_change ~refresh_tool_list ~is_codex_apps
    ~notifications_current =
  tracks_tool_list_changes ~refresh_tool_list ~is_codex_apps
  && not notifications_current

(* select_search_tools gate: same/absent discovery model or no
   Search tool means no relisting. *)
let search_relist_needed ~initial_model ~model ~has_search_tool =
  (match initial_model with None -> false | Some initial -> initial <> model)
  && has_search_tool

(* Search replacement keeps only existing routes: non-search tools
   stay, search tools without an updated definition drop out. *)
let search_tools_replace tools updated_names =
  List.filter
    (fun (name, is_search) ->
      (not is_search) || List.mem name updated_names)
    tools

(* stable_catalog_revisions per-server decision. *)
let stable_revision_decide ~startup_complete ~readiness_catalog
    ~ready_client ~allows_cached ~cancelled ~explicitly_required
    ~has_cached_revision ~is_codex_apps ~required ~startup_failed
    ~client_closed ~pending_tool_list_change =
  if (not startup_complete) || (readiness_catalog && not ready_client) then
    if
      (not allows_cached) || cancelled || explicitly_required
    then `Unstable
    else if has_cached_revision then `Cached
    else `Unstable
  else if not ready_client then
    if (not is_codex_apps) && (not required) && startup_failed then `Skip
    else `Unstable
  else if client_closed then `Unstable
  else if pending_tool_list_change then `Unstable
  else `Ready

(* Epochs rechecked after the sweep: any change unstables all. *)
let stable_revisions_epochs_current epochs =
  List.for_all (fun (before, after) -> before = after) epochs

let startup_readiness_observed ~readiness_catalog ~tracing_info_enabled =
  tracing_info_enabled && readiness_catalog

let startup_explicitly_required ~required_servers ~is_selected_plugin
    ~plugin_id ~required_plugins key =
  List.mem key required_servers
  || (is_selected_plugin
      && match plugin_id with
         | Some plugin_id -> List.mem plugin_id required_plugins
         | None -> false)

(* capture_binding omission warnings: pending optional servers are
   omitted with a once-only warning. *)
let binding_omission_warning ~startup_pending ~warning_already_emitted =
  startup_pending && not warning_already_emitted

let prepare_call_for_tool_error = function
  | `Filtered -> "unavailable"
  | `Start_failed server_name ->
      Printf.sprintf "Could not start MCP server `%s`" server_name

let app_hook_call_error = function
  | `Apps_unavailable -> "Apps runtime is unavailable"
  | `Start_failed -> "Could not start Apps server"
  | `Unavailable -> "App hook tool is unavailable"
  | `Ambiguous -> "App hook tool name is ambiguous"

let refresh_apps_error = function
  | `Unknown_server ->
      Printf.sprintf "unknown MCP server '%s'" codex_apps_mcp_server_name
  | `Skipped_publication -> "Apps discovery refresh skipped publication"
  | `Get_client_failed -> "failed to get client"

(* Deferred servers are those still startup-pending at capture. *)
let deferred_servers servers =
  List.filter_map
    (fun (key, startup_pending) -> if startup_pending then Some key else None)
    servers
