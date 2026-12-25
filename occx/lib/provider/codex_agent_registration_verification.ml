(* Provider agent registration verification semantics.
   Scope: network policy types + turn milestones (continued
   from codex_local_providers_websocket), runtime agent instance live
   registration semantics (runtime-agent-instance/src/...),
   user verification (user-verification/src/...), remote agent
   message board client (agent-message-board-client/src/...).
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json / Codex_encoding_utilities / Codex_crypto25519 Ed25519 /
   Codex_agent_identity SSH public-key encoding / local_providers helpers
   executed, sending stays the sqrequest subprocess engine
   (unchanged). Embedded upstream constants copied 1:1;
   credential values only in code, never in comments/logs/
   reports. Transcription only: no network/login/dialogue. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Local_providers = Codex_local_providers_websocket

let starts_with = Local_providers.starts_with
let contains_sub = Local_providers.contains_sub
let trim = String.trim
let is_success_status = Local_providers.is_success_status
let status_display = Local_providers.status_display

(* ================================================================== *)
(* 5. Network policy types (network-policy-types/src/lib.rs)          *)
(* ================================================================== *)

(* EnvironmentNetworkPolicy: camelCase wire names in field
   order; requiresProxy/transparentTcp default false and skip
   when false; reviewDomains defaults [] and skips when empty;
   domains/unixSockets/allowLocalBinding are nullable and
   always serialized (explicit false allowLocalBinding is a
   restriction, omission inherits). *)
type environment_network_policy = {
  enp_requires_proxy : bool;
  enp_transparent_tcp : bool;
  enp_domains : (string * string) list option;
  enp_review_domains : string list;
  enp_unix_sockets : (string * string) list option;
  enp_allow_upstream_proxy : bool;
  enp_dangerously_allow_all_unix_sockets : bool;
  enp_allow_local_binding : bool option;
  enp_managed_allowed_domains_only : bool;
}

let environment_network_policy_to_json p =
  let fields = ref [] in
  let push f = fields := !fields @ [ f ] in
  if p.enp_requires_proxy then push ("requiresProxy", J.bool true);
  if p.enp_transparent_tcp then push ("transparentTcp", J.bool true);
  push
    ( "domains",
      match p.enp_domains with
      | None -> J.null
      | Some entries ->
          J.obj (List.map (fun (k, v) -> (k, J.str v)) entries) );
  if p.enp_review_domains <> [] then
    push
      ( "reviewDomains",
        J.arr (List.map J.str p.enp_review_domains) );
  push
    ( "unixSockets",
      match p.enp_unix_sockets with
      | None -> J.null
      | Some entries ->
          J.obj (List.map (fun (k, v) -> (k, J.str v)) entries) );
  push ("allowUpstreamProxy", J.bool p.enp_allow_upstream_proxy);
  push
    ( "dangerouslyAllowAllUnixSockets",
      J.bool p.enp_dangerously_allow_all_unix_sockets );
  push
    ( "allowLocalBinding",
      match p.enp_allow_local_binding with
      | None -> J.null
      | Some b -> J.bool b );
  push
    ( "managedAllowedDomainsOnly",
      J.bool p.enp_managed_allowed_domains_only );
  J.obj !fields

(* NetworkDomainPermission order is precedence: None < Allow <
   Deny, lowercase wire. effective_entries keeps first-seen
   pattern order with the max permission; serialization goes
   through a BTreeMap so wire keys are sorted; deserialization
   reads a BTreeMap so entries arrive sorted by pattern. *)
type network_domain_permission =
  | Ndp_none
  | Ndp_allow
  | Ndp_deny

let network_domain_permission_rank = function
  | Ndp_none -> 0
  | Ndp_allow -> 1
  | Ndp_deny -> 2

let network_domain_permission_wire = function
  | Ndp_none -> "none"
  | Ndp_allow -> "allow"
  | Ndp_deny -> "deny"

let network_domain_permission_of_wire = function
  | "none" -> Some Ndp_none
  | "allow" -> Some Ndp_allow
  | "deny" -> Some Ndp_deny
  | _ -> None

let network_domain_effective_entries entries =
  let order = ref [] in
  let best = ref [] in
  List.iter
    (fun (pattern, permission) ->
      match List.assoc_opt pattern !best with
      | None ->
          order := !order @ [ pattern ];
          best := (pattern, permission) :: !best
      | Some current ->
          if
            network_domain_permission_rank permission
            > network_domain_permission_rank current
          then
            best :=
              (pattern, permission)
              :: List.filter (fun (p, _) -> p <> pattern) !best)
    entries;
  List.filter_map
    (fun pattern ->
      Option.map
        (fun permission -> (pattern, permission))
        (List.assoc_opt pattern !best))
    !order

let network_domain_permissions_to_json entries =
  let effective = network_domain_effective_entries entries in
  let sorted =
    List.sort (fun (a, _) (b, _) -> compare a b) effective
  in
  J.obj
    (List.map
       (fun (pattern, permission) ->
         (pattern, J.str (network_domain_permission_wire permission)))
       sorted)

let network_domain_permissions_of_json = function
  | J.Obj fields ->
      let parsed =
        List.filter_map
          (fun (pattern, value) ->
            match value with
            | J.Str wire ->
                Option.map
                  (fun permission -> (pattern, permission))
                  (network_domain_permission_of_wire wire)
            | _ -> None)
          fields
      in
      if List.length parsed = List.length fields then
        Some
          (List.sort (fun (a, _) (b, _) -> compare a b) parsed)
      else None
  | _ -> None

(* NetworkUnixSocketPermission allow|deny; entries flatten a
   BTreeMap (sorted keys, duplicates last-wins on decode).
   Allow keys must be NUL-free absolute per executor OS; Deny
   keys are retained unvalidated (enforcement is proxy-side). *)
let network_unix_socket_permission_wire = function
  | `Allow -> "allow"
  | `Deny -> "deny"

let network_unix_socket_allow_key_valid key =
  starts_with key "/" && not (contains_sub key "\000")

(* NetworkPolicyDecision deny|ask; NetworkDecisionSource
   snake_case baseline_policy|mode_guard|proxy_state|decider. *)
let network_policy_decision_wire = function
  | `Deny -> "deny"
  | `Ask -> "ask"

let network_decision_source_wire = function
  | `Baseline_policy -> "baseline_policy"
  | `Mode_guard -> "mode_guard"
  | `Proxy_state -> "proxy_state"
  | `Decider -> "decider"

(* CredentialProviderConfig: serde default + deny_unknown_fields;
   env/patterns/url_prefixes/auth default [] and always
   serialize; url_prefix_from_env/header/prefix skip when
   None. Bare loopback url_prefix hosts imply HTTP, other bare
   hosts HTTPS (proxy-side reading). CredentialAuthMethod
   snake_case bearer|token|basic|header. *)
type credential_provider_config = {
  cpc_env : string list;
  cpc_patterns : string list;
  cpc_url_prefixes : string list;
  cpc_url_prefix_from_env : string option;
  cpc_auth : string list;
  cpc_header : string option;
  cpc_prefix : string option;
}

let credential_auth_method_wire = function
  | `Bearer -> "bearer"
  | `Token -> "token"
  | `Basic -> "basic"
  | `Header -> "header"

let credential_provider_config_fields =
  [ "env";
    "patterns";
    "url_prefixes";
    "url_prefix_from_env";
    "auth";
    "header";
    "prefix" ]

let credential_provider_config_to_json c =
  let fields =
    [ ("env", J.arr (List.map J.str c.cpc_env));
      ("patterns", J.arr (List.map J.str c.cpc_patterns));
      ("url_prefixes", J.arr (List.map J.str c.cpc_url_prefixes)) ]
    @ (match c.cpc_url_prefix_from_env with
       | Some v -> [ ("url_prefix_from_env", J.str v) ]
       | None -> [])
    @ [ ("auth", J.arr (List.map J.str c.cpc_auth)) ]
    @ (match c.cpc_header with
       | Some v -> [ ("header", J.str v) ]
       | None -> [])
    @ (match c.cpc_prefix with
       | Some v -> [ ("prefix", J.str v) ]
       | None -> [])
  in
  J.obj fields

let credential_provider_config_of_json = function
  | J.Obj fields ->
      if
        List.exists
          (fun (name, _) ->
            not (List.mem name credential_provider_config_fields))
          fields
      then None
      else
        let strings name =
          match List.assoc_opt name fields with
          | None -> Some []
          | Some (J.Arr items) ->
              let rec go acc = function
                | [] -> Some (List.rev acc)
                | J.Str s :: rest -> go (s :: acc) rest
                | _ :: _ -> None
              in
              go [] items
          | Some _ -> None
        in
        let opt_string name =
          match List.assoc_opt name fields with
          | None | Some J.Null -> Some None
          | Some (J.Str s) -> Some (Some s)
          | Some _ -> None
        in
        (match
           ( strings "env",
             strings "patterns",
             strings "url_prefixes",
             opt_string "url_prefix_from_env",
             strings "auth",
             opt_string "header",
             opt_string "prefix" )
         with
         | ( Some cpc_env,
             Some cpc_patterns,
             Some cpc_url_prefixes,
             Some cpc_url_prefix_from_env,
             Some cpc_auth,
             Some cpc_header,
             Some cpc_prefix ) ->
             Some
               { cpc_env;
                 cpc_patterns;
                 cpc_url_prefixes;
                 cpc_url_prefix_from_env;
                 cpc_auth;
                 cpc_header;
                 cpc_prefix }
         | _ -> None)
  | _ -> None

(* ================================================================== *)
(* 6. Turn milestones (turn-milestones/src/lib.rs)                    *)
(* ================================================================== *)

(* One optional watch per source. The caller evaluates the
   predicate BEFORE its timing lock (concurrent candidates may
   both pass), claims under the lock, and delivers after
   releasing it; the latch only arbitrates ownership. *)
type assistant_text_candidate = {
  atc_text : string;
  atc_response_id : string option;
  atc_item_id : string;
}

type milestone_source_id =
  | Milestone_assistant_text of {
      response_id : string option;
      item_id : string;
    }
  | Milestone_direct_tool_start of {
      call_id : string;
      resource_uri : string;
    }

type 'a milestone_observation = {
  mo_thread_id : string;
  mo_turn_id : string;
  mo_source : milestone_source_id;
  mo_cutoff : float;
  mo_elapsed : float;
  mo_critical_path : 'a;
}

type 'p milestone_watch = {
  mw_predicate : 'p;
  mutable mw_pending : bool;
}

let milestone_watch_create predicate =
  { mw_predicate = predicate; mw_pending = true }

let milestone_watch_is_pending watch = watch.mw_pending

(* try_claim: swap(false) returns the previous value, so only
   the first claimer wins; claiming does not re-check the
   predicate. *)
let milestone_watch_try_claim watch =
  let was = watch.mw_pending in
  watch.mw_pending <- false;
  was

let milestone_assistant_text_matches watch candidate =
  watch.mw_predicate candidate

let milestone_direct_apps_matches watch resource_uri =
  watch.mw_predicate resource_uri

(* TurnMilestoneWatches: fresh registration per opted-in turn;
   take() transfers to at most one turn (poisoned lock still
   yields the inner value). Active watches expose only pending
   watches; deliver runs the observer synchronously. *)
type 'a active_milestone_watches = {
  amw_assistant_text :
    (assistant_text_candidate -> bool) milestone_watch option;
  amw_direct_apps_tool_start :
    (string -> bool) milestone_watch option;
  amw_observer : 'a milestone_observation -> unit;
}

type 'a turn_milestone_watches = {
  mutable tmw_active : 'a active_milestone_watches option;
}

let turn_milestone_watches_create ~assistant_text
    ~direct_apps_tool_start ~observer =
  { tmw_active =
      Some
        { amw_assistant_text =
            Option.map milestone_watch_create assistant_text;
          amw_direct_apps_tool_start =
            Option.map milestone_watch_create direct_apps_tool_start;
          amw_observer = observer } }

let turn_milestone_watches_take watches =
  let active = watches.tmw_active in
  watches.tmw_active <- None;
  active

let active_assistant_text_watch active =
  match active.amw_assistant_text with
  | Some watch when milestone_watch_is_pending watch -> Some watch
  | _ -> None

let active_direct_apps_watch active =
  match active.amw_direct_apps_tool_start with
  | Some watch when milestone_watch_is_pending watch -> Some watch
  | _ -> None

let active_milestone_deliver active observation =
  active.amw_observer observation

(* ================================================================== *)
(* 7. Runtime agent instance (runtime-agent-instance/src/...)           *)
(* ================================================================== *)

(* bootstrap.rs wire types. AuthenticatedActorAuthorization is
   internally tagged on "type", snake_case variants; the
   credential is a RedactedString (serializes as the bare
   string, Debug redacts). PlatformApiKey flattens the
   selection (organization_id/project_id skip when None).
   AgentHostAuthorization::InstallationId is tracking metadata,
   not proof of device ownership. *)
type platform_resource_selection = {
  prs_organization_id : string option;
  prs_project_id : string option;
}

let platform_resource_selection_default =
  { prs_organization_id = None; prs_project_id = None }

type authenticated_actor_authorization =
  | Actor_oauth of string
  | Actor_personal_access_token of string
  | Actor_platform_api_key of string * platform_resource_selection

let authenticated_actor_authorization_to_json = function
  | Actor_oauth credential ->
      J.obj [ ("type", J.str "oauth"); ("credential", J.str credential) ]
  | Actor_personal_access_token credential ->
      J.obj
        [ ("type", J.str "personal_access_token");
          ("credential", J.str credential) ]
  | Actor_platform_api_key (credential, selection) ->
      J.obj
        ([ ("type", J.str "platform_api_key");
           ("credential", J.str credential) ]
         @ (match selection.prs_organization_id with
            | Some v -> [ ("organization_id", J.str v) ]
            | None -> [])
         @ match selection.prs_project_id with
           | Some v -> [ ("project_id", J.str v) ]
           | None -> [])

type agent_host_authorization = Host_installation_id of string

let agent_host_authorization_to_json (Host_installation_id uuid) =
  J.obj
    [ ("type", J.str "installation_id");
      ("installation_id", J.str uuid) ]

type runtime_role =
  | Role_orchestrator
  | Role_executor
  | Role_orchestrator_and_executor

let runtime_role_wire = function
  | Role_orchestrator -> "orchestrator"
  | Role_executor -> "executor"
  | Role_orchestrator_and_executor -> "orchestrator_and_executor"

type runtime_registration_metadata = {
  rrm_harness : string option;
  rrm_harness_version : string option;
  rrm_role : runtime_role;
}

let runtime_registration_metadata_to_json m =
  J.obj
    ((match m.rrm_harness with
      | Some v -> [ ("harness", J.str v) ]
      | None -> [])
     @ (match m.rrm_harness_version with
        | Some v -> [ ("harness_version", J.str v) ]
        | None -> [])
     @ [ ("role", J.str (runtime_role_wire m.rrm_role)) ])

(* RuntimeRegistrationRequest field order: actor_auth,
   agent_host_auth, public_key, metadata. *)
let runtime_registration_request_to_json ~actor_auth ~host_auth
    ~public_key ~metadata =
  J.obj
    [ ("actor_auth", authenticated_actor_authorization_to_json actor_auth);
      ("agent_host_auth", agent_host_authorization_to_json host_auth);
      ("public_key", J.str public_key);
      ("metadata", runtime_registration_metadata_to_json metadata) ]

(* ActorInfo is tagged on "kind": chatgpt{user_id,account_id}
   | platform{user_id,organization_id,project_id} where
   project_id is required-but-nullable (no default/skip). *)
type actor_info =
  | Actor_chatgpt of { user_id : string; account_id : string }
  | Actor_platform of {
      user_id : string;
      organization_id : string;
      project_id : string option;
    }

let actor_info_of_json json =
  match J.get "kind" json with
  | Some (J.Str "chatgpt") -> (
      match (J.get "user_id" json, J.get "account_id" json) with
      | Some (J.Str user_id), Some (J.Str account_id) ->
          Some (Actor_chatgpt { user_id; account_id })
      | _ -> None)
  | Some (J.Str "platform") -> (
      match
        ( J.get "user_id" json,
          J.get "organization_id" json,
          J.get "project_id" json )
      with
      | Some (J.Str user_id), Some (J.Str organization_id), Some J.Null
        ->
          Some
            (Actor_platform
               { user_id; organization_id; project_id = None })
      | ( Some (J.Str user_id),
          Some (J.Str organization_id),
          Some (J.Str project_id) ) ->
          Some
            (Actor_platform
               { user_id;
                 organization_id;
                 project_id = Some project_id })
      | _ -> None)
  | _ -> None

type runtime_registration_response = {
  rrr_runtime_agent_instance_id : string;
  rrr_agent_host_id : string;
  rrr_actor : actor_info;
}

let runtime_registration_response_of_json json =
  match
    ( J.get "runtime_agent_instance_id" json,
      J.get "agent_host_id" json,
      J.get "actor" json )
  with
  | Some (J.Str id), Some (J.Str host), Some actor -> (
      match actor_info_of_json actor with
      | Some actor ->
          Some
            { rrr_runtime_agent_instance_id = id;
              rrr_agent_host_id = host;
              rrr_actor = actor }
      | None -> None)
  | _ -> None

(* registration.rs constants and endpoint gate: https always,
   http only for loopback hosts (localhost, [::1], loopback
   IP); any username/password/query/fragment is
   InvalidEndpoint. Credentials travel only in the body and
   redirects are disabled (pool without redirects or request
   logging, ChatGPT Cloudflare cookies, route class Auth). *)
let runtime_default_registration_url =
  "https://auth.openai.com/agent/register"

let runtime_staging_registration_url =
  "https://auth.api.openai.org/agent/register"

let runtime_registration_max_body_bytes = 64 * 1024
let runtime_registration_timeout_secs = 30
let runtime_registration_route_class = "Auth"

type registration_error =
  | Reg_invalid_endpoint
  | Reg_invalid_request
  | Reg_policy of string
  | Reg_transport
  | Reg_invalid_response
  | Reg_rejected of int * string option

let registration_error_message = function
  | Reg_invalid_endpoint ->
      "runtime registration requires a secure endpoint without \
       credentials or query parameters"
  | Reg_invalid_request -> "invalid runtime registration request"
  | Reg_policy denial -> denial
  | Reg_transport -> "runtime registration transport failed"
  | Reg_invalid_response -> "invalid runtime registration response"
  | Reg_rejected (status, code) ->
      Printf.sprintf "runtime registration rejected (%s, %s)"
        (status_display status)
        (match code with
         | Some c -> "Some(" ^ c ^ ")"
         | None -> "None")

(* RegistrationErrorCode snake_case, unknown codes deserialize
   as Unknown (serde other) instead of failing the envelope. *)
let registration_error_codes =
  [ "token_expired";
    "runtime_actor_invalid";
    "runtime_instance_revoked";
    "runtime_actor_source_inactive";
    "runtime_input_invalid";
    "runtime_idempotency_key_invalid";
    "runtime_actor_conflict";
    "runtime_host_conflict";
    "runtime_registration_conflict";
    "runtime_input_too_large";
    "runtime_rate_limited";
    "runtime_verification_unavailable";
    "not_found" ]

let registration_error_code_of_wire wire =
  if List.mem wire registration_error_codes then wire else "unknown"

let runtime_registration_endpoint_valid ~scheme ~host ~username
    ~has_password ~has_query ~has_fragment =
  let loopback =
    match host with
    | None -> false
    | Some host ->
        host = "localhost" || host = "[::1]"
        || Local_providers.ip_is_loopback host
  in
  (scheme = "https" || (scheme = "http" && loopback))
  && username = "" && not has_password && not has_query
  && not has_fragment

(* register_inner: serialize (failure or body > 64KiB is
   InvalidRequest before any send); POST with Content-Type
   application/json and Idempotency-Key = initialization_id,
   30s timeout; policy denials stay Policy, other transport
   failures collapse to Transport; the response body is
   bounded at 64KiB while streaming (overflow is
   InvalidResponse regardless of status); non-200 parses the
   {error:{code}} envelope best-effort (unparsable -> code
   None) and is Rejected; 200 must parse and carry non-empty
   runtime/host ids. One bounded attempt per call; retries
   reuse the pending registration (same key + idempotency). *)
let runtime_registration_request_plan ~initialization_id body =
  if String.length body > runtime_registration_max_body_bytes then
    Error Reg_invalid_request
  else
    Ok
      ( "POST",
        [ ("Content-Type", "application/json");
          ("Idempotency-Key", initialization_id) ],
        runtime_registration_timeout_secs,
        body )

let runtime_registration_response_verdict ~status ~body =
  if String.length body > runtime_registration_max_body_bytes then
    Error Reg_invalid_response
  else if status <> 200 then
    let code =
      match J.of_string body with
      | Ok json -> (
          match J.get "error" json with
          | Some error -> (
              match J.get "code" error with
              | Some (J.Str wire) ->
                  Some (registration_error_code_of_wire wire)
              | _ -> None)
          | None -> None)
      | Error _ -> None
    in
    Error (Reg_rejected (status, code))
  else
    match J.of_string body with
    | Error _ -> Error Reg_invalid_response
    | Ok json -> (
        match runtime_registration_response_of_json json with
        | Some response
          when response.rrr_runtime_agent_instance_id <> ""
               && response.rrr_agent_host_id <> "" ->
            Ok response
        | _ -> Error Reg_invalid_response)

(* runtime.rs: RuntimeRegistration generates a fresh Ed25519
   seed from OsRng (zeroized after), a v4 initialization_id,
   and the SSH-format public key; neither key nor runtime is
   persisted. finish() binds the response ids to the same
   signing key and the original host authorization. *)
type runtime_registration = {
  mutable reg_initialization_id : string;
  mutable reg_actor_auth : authenticated_actor_authorization;
  reg_host_auth : agent_host_authorization;
  reg_metadata : runtime_registration_metadata;
  reg_seed : string;
}

let runtime_registration_public_key seed =
  Codex_agent_identity.encode_ssh_ed25519_public_key
    (Codex_crypto25519.ed_public_key seed)

let runtime_registration_request_json reg =
  runtime_registration_request_to_json ~actor_auth:reg.reg_actor_auth
    ~host_auth:reg.reg_host_auth
    ~public_key:(runtime_registration_public_key reg.reg_seed)
    ~metadata:reg.reg_metadata

type runtime_agent_instance = {
  rai_id : string;
  rai_actor : actor_info;
  rai_host_id : string;
  rai_host_auth : agent_host_authorization;
  rai_seed : string;
}

let runtime_registration_finish reg response =
  { rai_id = response.rrr_runtime_agent_instance_id;
    rai_actor = response.rrr_actor;
    rai_host_id = response.rrr_agent_host_id;
    rai_host_auth = reg.reg_host_auth;
    rai_seed = reg.reg_seed }

let runtime_agent_instance_debug instance =
  Printf.sprintf
    "RuntimeAgentInstance { runtime_agent_instance_id: %S, .. }"
    instance.rai_id

(* assertion(): fresh per request attempt/handshake. Protected
   header is the exact JSON {"alg":"EdDSA","typ":
   "openai-agent-assertion+jws"}; payload {"version":1,
   "runtime_agent_instance":id,"iat":secs,"id":uuid-v4} in
   that key order; Ed25519 over "protected.payload"; wire is
   "1.{protected}.{payload}.{signature}" (outer version routes,
   not signed); over 8192 bytes is an error; a pre-epoch clock
   errors first. *)
let runtime_assertion_protected_json =
  "{\"alg\":\"EdDSA\",\"typ\":\"openai-agent-assertion+jws\"}"

let runtime_assertion_max_bytes = 8192

let runtime_agent_assertion instance ~issued_at ~assertion_id =
  if issued_at < 0L then
    Error "system clock is before the Unix epoch"
  else
    let protected = U.base64url_encode runtime_assertion_protected_json in
    let payload_json =
      J.to_string
        (J.obj
           [ ("version", J.int 1);
             ("runtime_agent_instance", J.str instance.rai_id);
             ("iat", J.int64 issued_at);
             ("id", J.str assertion_id) ])
    in
    let payload = U.base64url_encode payload_json in
    let signing_input = protected ^ "." ^ payload in
    let signature =
      U.base64url_encode
        (Codex_crypto25519.ed_sign instance.rai_seed signing_input)
    in
    let assertion = "1." ^ signing_input ^ "." ^ signature in
    if String.length assertion > runtime_assertion_max_bytes then
      Error "runtime assertion exceeds the size limit"
    else Ok assertion

(* installation_id.rs: {codex_home}/installation_id, created
   0o644, shared lock first; a valid trimmed UUID is reused
   (normalized lowercase) without serializing readers, and its
   mode is still repaired to 0o644 under the shared lock; an
   invalid file re-reads under the exclusive lock before
   rewriting (another process may have initialized it), then
   writes a fresh v4 with no trailing newline, flush+sync. *)
let installation_id_filename = "installation_id"
let installation_id_mode = 0o644

let uuid_is_valid s =
  let n = String.length s in
  n = 36
  && List.for_all
       (fun i -> s.[i] = '-')
       [ 8; 13; 18; 23 ]
  &&
  let rec go i =
    i = n
    || (match s.[i] with
        | '-' -> go (i + 1)
        | c -> Local_providers.hex_nibble_value c <> None && go (i + 1))
  in
  go 0

type installation_id_action =
  | Install_reuse of string
  | Install_rewrite_new_v4
  | Install_reread_exclusive

let installation_id_first_read_verdict contents =
  let trimmed = trim contents in
  if uuid_is_valid trimmed then
    Install_reuse (String.lowercase_ascii trimmed)
  else Install_reread_exclusive

let installation_id_second_read_verdict contents =
  let trimmed = trim contents in
  if trimmed <> "" && uuid_is_valid trimmed then
    Install_reuse (String.lowercase_ascii trimmed)
  else Install_rewrite_new_v4

(* binding.rs: RegistrationTarget Explicit{host,url} or
   ChatGpt{installation_id,base_url}; the ChatGPT arm parses
   the installation id as UUID (failure InvalidRequest) and
   resolves the environment from the base URL (failure
   InvalidEndpoint): production -> default URL, staging ->
   staging URL. Resolution is lazy, at first registration. *)
type registration_target =
  | Target_explicit of agent_host_authorization * string
  | Target_chatgpt of { installation_id : string; base_url : string }

let registration_target_host = function
  | Target_explicit (host, _) -> Ok host
  | Target_chatgpt { installation_id; _ } ->
      if uuid_is_valid installation_id then
        Ok (Host_installation_id installation_id)
      else Error Reg_invalid_request

let registration_target_url ~environment_of_base_url = function
  | Target_explicit (_, url) -> Ok url
  | Target_chatgpt { base_url; _ } -> (
      match environment_of_base_url base_url with
      | Some `Production -> Ok runtime_default_registration_url
      | Some `Staging -> Ok runtime_staging_registration_url
      | None -> Error Reg_invalid_endpoint)

(* actor_authorization: a non-default selection with a
   non-API-key credential is UnsupportedResourceSelection,
   checked BEFORE reading the token; get_token failure is
   Unsupported; ApiKey -> platform_api_key+selection,
   Chatgpt/ChatgptAuthTokens -> oauth, PersonalAccessToken ->
   personal_access_token, Headers/AgentIdentity/Bedrock arms
   are Unsupported. *)
type runtime_auth_error =
  | Rae_unavailable
  | Rae_unsupported
  | Rae_unsupported_resource_selection
  | Rae_invalid_resource_selection of string
  | Rae_changed
  | Rae_refresh_failed
  | Rae_refresh_token_failed of string
  | Rae_task of string
  | Rae_key_generation
  | Rae_policy of string
  | Rae_registration of registration_error

let runtime_auth_error_message = function
  | Rae_unavailable -> "runtime registration requires an actor credential"
  | Rae_unsupported ->
      "this credential cannot register a runtime; sign in again \
       with a supported OpenAI credential"
  | Rae_unsupported_resource_selection ->
      "organization and project selection requires an OpenAI API key"
  | Rae_invalid_resource_selection field ->
      "invalid " ^ field ^ " resource selector"
  | Rae_changed ->
      "credentials changed during runtime registration; try again"
  | Rae_refresh_failed ->
      "runtime registration could not refresh actor credentials"
  | Rae_refresh_token_failed message -> message
  | Rae_task message -> "runtime auth task failed: " ^ message
  | Rae_key_generation -> "failed to generate runtime signing key"
  | Rae_policy denial -> denial
  | Rae_registration error -> registration_error_message error

let runtime_auth_error_of_registration = function
  | Reg_policy denial -> Rae_policy denial
  | error -> Rae_registration error

type actor_credential_kind =
  | Cred_api_key
  | Cred_chatgpt
  | Cred_chatgpt_auth_tokens
  | Cred_personal_access_token
  | Cred_headers
  | Cred_agent_identity
  | Cred_bedrock_api_key
  | Cred_bedrock_access_keys

let actor_authorization kind ~token selection =
  if
    kind <> Cred_api_key
    && selection <> platform_resource_selection_default
  then Error Rae_unsupported_resource_selection
  else
    match token with
    | None -> Error Rae_unsupported
    | Some credential -> (
        match kind with
        | Cred_api_key ->
            Ok (Actor_platform_api_key (credential, selection))
        | Cred_chatgpt | Cred_chatgpt_auth_tokens ->
            Ok (Actor_oauth credential)
        | Cred_personal_access_token ->
            Ok (Actor_personal_access_token credential)
        | Cred_headers | Cred_agent_identity | Cred_bedrock_api_key
        | Cred_bedrock_access_keys ->
            Error Rae_unsupported)

(* Cached runtime state machine. Invalidation: source
   generation change OR organization change always drops the
   cache; a project-only change drops Pending/Denied but a
   Ready runtime serves other projects. Pending retries keep
   key+idempotency and only swap actor_auth. Denied (403 only)
   is sticky for the same scope. Other errors leave Pending.
   A generation change during registration discards the late
   response (Changed) even on success. *)
type cached_runtime_state =
  | Cached_pending of runtime_registration
  | Cached_ready of runtime_agent_instance
  | Cached_denied of registration_error

type cached_runtime = {
  cr_source_generation : int64;
  cr_selection : platform_resource_selection;
  mutable cr_state : cached_runtime_state;
}

let cached_runtime_invalidated cached ~source_generation ~selection =
  cached.cr_source_generation <> source_generation
  || cached.cr_selection.prs_organization_id
     <> selection.prs_organization_id
  || ((match cached.cr_state with
       | Cached_ready _ -> false
       | Cached_pending _ | Cached_denied _ -> true)
      && cached.cr_selection <> selection)

let cached_runtime_apply_result cached ~generation_changed result =
  if generation_changed then `Discard_changed
  else
    match result with
    | Ok response -> (
        match cached.cr_state with
        | Cached_pending reg ->
            let instance = runtime_registration_finish reg response in
            cached.cr_state <- Cached_ready instance;
            `Ready instance
        | Cached_ready instance -> `Ready instance
        | Cached_denied error -> `Denied error)
    | Error (Reg_rejected (403, _) as error) ->
        cached.cr_state <- Cached_denied error;
        `Denied error
    | Error error -> `Failed error

(* select_auth recovery loop: only a 401 Rejected enters
   unauthorized recovery, and only while recovery has a next
   step; each step re-checks the expected source, refreshes
   (Policy/Permanent/Transient map distinctly), re-reads auth
   (missing is Unavailable) and retries auth_once. *)
let runtime_recovery_should_retry result ~recovery_has_next =
  recovery_has_next
  &&
  match result with
  | Error (Rae_registration (Reg_rejected (401, _))) -> true
  | _ -> false

type refresh_outcome =
  | Refresh_policy of string
  | Refresh_permanent of string
  | Refresh_transient of string

let runtime_recovery_error = function
  | Refresh_policy denial -> Rae_policy denial
  | Refresh_permanent message -> Rae_refresh_token_failed message
  | Refresh_transient _ -> Rae_refresh_failed

(* auth_for/auth_for_source bind credential identity: a
   same-source refresh is allowed, a different source is
   Changed; restoring the exact credential may select a new
   runtime after logout. check_source runs before auth read
   and before each recovery step. *)
let runtime_check_source ~expected ~current =
  match expected with
  | Some expected when expected <> current -> Error Rae_changed
  | _ -> Ok ()

(* manager.rs: one login binding plus per-source bindings.
   bind() returns the login binding for the same AuthManager
   identity, else the existing Provider binding for that
   identity, else creates one sharing registration target and
   metadata. bind_api_key keys on (api key bytes, runtime
   config) among ApiKey bindings only: an explicit key is
   independent of login storage even when bytes match.
   for_codex metadata: harness "codex", harness_version =
   CARGO_PKG_VERSION, role Orchestrator by default; no
   registration or key generation at construction. *)
type credential_registration_kind = Reg_provider | Reg_api_key

type manager_binding_entry = {
  mbe_kind : credential_registration_kind;
  mbe_identity : string;
  mbe_api_key : string option;
  mbe_runtime_config : string option;
}

let manager_bind_lookup entries ~is_login ~identity =
  if is_login then `Login
  else
    match
      List.find_opt
        (fun e -> e.mbe_kind = Reg_provider && e.mbe_identity = identity)
        entries
    with
    | Some entry -> `Existing entry
    | None -> `Create_provider

let manager_bind_api_key_lookup entries ~api_key ~runtime_config =
  match
    List.find_opt
      (fun e ->
        e.mbe_kind = Reg_api_key
        && e.mbe_api_key = Some api_key
        && e.mbe_runtime_config = Some runtime_config)
      entries
  with
  | Some entry -> `Existing entry
  | None -> `Create_api_key

let runtime_for_codex_metadata ~crate_version ~role =
  { rrm_harness = Some "codex";
    rrm_harness_version = Some crate_version;
    rrm_role = role }

(* auth.rs header application. DualHeader (default): Bearer
   actor token + x-openai-agent-assertion; AssertionOnly:
   Authorization "AgentAssertion {assertion}". ChatGPT actor
   adds chatgpt-account-id; fedramp accounts add
   x-openai-fedramp: true. Secret headers are marked
   sensitive; invalid header values are Build errors with the
   verbatim wordings. apply_auth_headers first REMOVES all
   four runtime-owned names (authorization, assertion,
   account, fedramp) even ones this request omits, then
   extends. Telemetry reports attached=true,
   name="authorization". No credential-only fallback. *)
let runtime_auth_header_names =
  [ "authorization";
    "x-openai-agent-assertion";
    "chatgpt-account-id";
    "x-openai-fedramp" ]

let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

type runtime_auth_mode = Runtime_dual_header | Runtime_assertion_only

let runtime_auth_mode_default = Runtime_dual_header

let header_value_valid value =
  let rec go i =
    i = String.length value
    ||
    let c = value.[i] in
    ((c >= ' ' && c <= '~') || c = '\t') && go (i + 1)
  in
  go 0

let runtime_auth_headers instance ~mode ~assertion ~token ~is_fedramp =
  match assertion with
  | Error _ -> Error "failed to sign runtime assertion"
  | Ok assertion -> (
      let secret name value =
        if header_value_valid value then Ok (name, value, true)
        else Error "invalid runtime authentication header"
      in
      let base =
        match mode with
        | Runtime_dual_header -> (
            match token with
            | None ->
                Error "runtime actor credential is unavailable"
            | Some token -> (
                match
                  ( secret "authorization" ("Bearer " ^ token),
                    secret "x-openai-agent-assertion" assertion )
                with
                | Ok a, Ok b -> Ok [ a; b ]
                | Error e, _ | _, Error e -> Error e))
        | Runtime_assertion_only -> (
            match
              secret "authorization" ("AgentAssertion " ^ assertion)
            with
            | Ok a -> Ok [ a ]
            | Error e -> Error e)
      in
      match base with
      | Error e -> Error e
      | Ok headers ->
          let with_account =
            match instance.rai_actor with
            | Actor_chatgpt { account_id; _ } ->
                if header_value_valid account_id then
                  Ok (headers @ [ ("chatgpt-account-id", account_id, false) ])
                else Error "invalid runtime account header"
            | Actor_platform _ -> Ok headers
          in
          (match with_account with
           | Error e -> Error e
           | Ok headers ->
               Ok
                 (headers
                  @ if is_fedramp then
                      [ ("x-openai-fedramp", "true", false) ]
                    else [])))

let runtime_replace_auth_headers existing auth_headers =
  List.filter
    (fun (name, _, _) ->
      not
        (List.mem (String.lowercase_ascii name)
           runtime_auth_header_names))
    existing
  @ auth_headers

let runtime_auth_header_telemetry = (true, Some "authorization")

(* bind_http_client_factory: independent managed policies must
   not replace each other; unbindable is a Build error, and
   the bound factory gains sensitive-header protection. *)
let runtime_bind_factory_verdict binding_ok =
  if binding_ok then Ok `Bound_with_sensitive_protection
  else
    Error
      "runtime credentials and transport must share the application \
       network policy"

(* RuntimeAuthError -> AuthError: Policy passes through;
   Transport and 5xx/429 Rejected are Transient; everything
   else (including other Rejected statuses) is Build. *)
let runtime_auth_error_class = function
  | Rae_policy denial -> `Policy denial
  | Rae_registration (Reg_policy denial) -> `Policy denial
  | Rae_registration Reg_transport -> `Transient
  | Rae_registration (Reg_rejected (status, _))
    when (status >= 500 && status < 600) || status = 429 ->
      `Transient
  | _ -> `Build

(* ================================================================== *)
(* 8. User verification (user-verification/src/...)                     *)
(* ================================================================== *)

(* Error taxonomy (error.rs): three categories, each with a
   stable reason and a message; Display prefixes are verbatim.
   Provider diagnostics stay outside public messages. *)
type uv_unavailable_reason =
  | Uv_credential_missing
  | Uv_biometrics_unavailable
  | Uv_provider_unavailable

type uv_cancellation_reason = Uv_user_cancelled | Uv_interrupted

type uv_failure_reason =
  | Uv_authentication_failed
  | Uv_timeout
  | Uv_provider_error

type uv_error =
  | Uv_unavailable of uv_unavailable_reason * string
  | Uv_cancelled of uv_cancellation_reason * string
  | Uv_failed of uv_failure_reason * string

let uv_error_message = function
  | Uv_unavailable (_, message) ->
      "user verification is unavailable: " ^ message
  | Uv_cancelled (_, message) ->
      "user verification was cancelled: " ^ message
  | Uv_failed (_, message) -> "user verification failed: " ^ message

(* credential.rs: algorithm string, credential id = base64url
   no-pad SHA-256 of the SPKI DER, public key = base64url
   no-pad SPKI DER. SEC1 input must be a valid P-256 point
   (uncompressed 65-byte 0x04||X||Y or compressed 33-byte);
   the SPKI prefix for id-ecPublicKey/prime256v1 is fixed.
   Any encode failure is ProviderError with the verbatim
   message. Private keys never cross this boundary. *)
let uv_algorithm = "ecdsaP256Sha256X962"

let uv_spki_prefix =
  "\x30\x59\x30\x13\x06\x07\x2a\x86\x48\xce\x3d\x02\x01\x06\x08\x2a\
   \x86\x48\xce\x3d\x03\x01\x07\x03\x42\x00"

type uv_key_info = {
  uv_credential_id : string;
  uv_algorithm : string;
  uv_public_key : string;
}

let uv_key_info_of_spki_der der =
  { uv_credential_id = U.base64url_encode (U.sha256 der);
    uv_algorithm;
    uv_public_key = U.base64url_encode der }

let uv_invalid_public_key =
  Uv_failed
    ( Uv_provider_error,
      "could not encode the user-verification public key" )

(* p256 from_sec1_bytes validates the point itself: coordinates
   below p, on y^2 = x^3 - 3x + b (mod p), identity rejected;
   compressed points expand to the uncompressed form embedded
   after the BIT STRING header.  The legacy [point_valid]
   callback no longer gates acceptance (round 56: compressed
   points were rejected outright and off-curve uncompressed
   points were accepted whenever the caller said so). *)
module Bn = Codex_crypto25519

let uv_p256_p =
  Bn.bn_of_bytes_be
    "\xff\xff\xff\xff\x00\x00\x00\x01\x00\x00\x00\x00\x00\x00\x00\x00\
     \x00\x00\x00\x00\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff"

let uv_p256_b =
  Bn.bn_of_bytes_be
    "\x5a\xc6\x35\xd8\xaa\x3a\x93\xe7\xb3\xeb\xbd\x55\x76\x98\x86\xbc\
     \x65\x1d\x06\xb0\xcc\x53\xb0\xf6\x3b\xce\x3c\x3e\x27\xd2\x60\x4b"

let uv_p256_rhs x =
  let x3 = Bn.bn_modmul (Bn.bn_modmul x x uv_p256_p) x uv_p256_p in
  let sum = Bn.bn_mod (Bn.bn_add x3 uv_p256_b) uv_p256_p in
  let three_x = Bn.bn_modmul [| 3 |] x uv_p256_p in
  if Bn.bn_compare sum three_x >= 0 then Bn.bn_sub sum three_x
  else Bn.bn_sub (Bn.bn_add sum uv_p256_p) three_x

let uv_p256_sqrt rhs =
  (* p = 3 (mod 4): sqrt = rhs^((p+1)/4); exponent little-endian. *)
  let exp_le =
    String.init 32 (fun i ->
        let be =
          "\x3f\xff\xff\xff\xc0\x00\x00\x00\x40\x00\x00\x00\x00\x00\x00\
           \x00\x00\x00\x00\x00\x40\x00\x00\x00\x00\x00\x00\x00\x00\x00\
           \x00\x00"
        in
        be.[31 - i])
  in
  Bn.bn_modpow rhs exp_le uv_p256_p

let uv_bn_to_be32 a =
  let le = Bn.bn_to_bytes_le a 32 in
  String.init 32 (fun i -> le.[31 - i])

let uv_key_info_from_sec1 ~point_valid:_ bytes =
  let len = String.length bytes in
  let uncompressed =
    if len = 65 && bytes.[0] = '\x04' then
      let x = Bn.bn_of_bytes_be (String.sub bytes 1 32) in
      let y = Bn.bn_of_bytes_be (String.sub bytes 33 32) in
      if
        Bn.bn_compare x uv_p256_p < 0
        && Bn.bn_compare y uv_p256_p < 0
        && Bn.bn_compare
             (Bn.bn_modmul y y uv_p256_p)
             (uv_p256_rhs x)
           = 0
      then Some bytes
      else None
    else if len = 33 && (bytes.[0] = '\x02' || bytes.[0] = '\x03') then
      let x = Bn.bn_of_bytes_be (String.sub bytes 1 32) in
      if Bn.bn_compare x uv_p256_p >= 0 then None
      else
        let rhs = uv_p256_rhs x in
        let root = uv_p256_sqrt rhs in
        if Bn.bn_compare (Bn.bn_modmul root root uv_p256_p) rhs <> 0
        then None
        else
          let want_odd = bytes.[0] = '\x03' in
          let root_odd = root.(0) land 1 = 1 in
          let y =
            if root_odd = want_odd then root
            else Bn.bn_sub uv_p256_p root
          in
          (* y = 0 has no odd representative. *)
          if want_odd && Bn.bn_compare y [| 0 |] = 0 then None
          else
            Some
              ("\x04" ^ String.sub bytes 1 32 ^ uv_bn_to_be32 y)
    else None
  in
  match uncompressed with
  | Some point -> Ok (uv_key_info_of_spki_der (uv_spki_prefix ^ point))
  | None -> Error uv_invalid_public_key

type uv_key_creation = {
  uv_created : bool;
  uv_credential : uv_key_info;
}

type uv_key_deletion = { uv_deleted_credential_id : string option }

type uv_status = {
  uv_status_credential : uv_key_info option;
  uv_status_unavailable_reason : uv_unavailable_reason option;
  uv_status_unavailable_message : string option;
}

(* Proof Debug redacts credential_id and signature and omits
   biometric_type entirely. Signature is base64url no-pad of
   the ASN.1 DER ECDSA signature over the challenge, hashed
   once. BiometricType has the single Fingerprint variant. *)
type uv_proof = {
  uv_proof_credential_id : string;
  uv_proof_signature : string;
  uv_proof_biometric_type : [ `Fingerprint ] option;
}

let uv_proof_debug _proof =
  "UserVerificationProof { credential_id: \"[REDACTED]\", \
   signature: \"[REDACTED]\" }"

type uv_request = {
  uv_challenge : string;
  uv_title : string;
  uv_description : string;
}

(* key_namespace.rs: label isolates account-user identities in
   the fixed plugin-service scope; the identity is hashed, so
   the raw account id never appears in keychain labels or
   lock file names. *)
let uv_key_namespace_label account_user_id =
  "com.openai.codex.user-verification.plugin-service.v1."
  ^ U.base64url_encode (U.sha256 account_user_id)

(* guard.rs: cancellation latch + optional activity check.
   is_active runs the check first; a failing check cancels the
   guard permanently (later checks cannot revive it). check()
   is Interrupted with the verbatim message. *)
type uv_guard = {
  uvg_cancelled : bool ref;
  uvg_activity_check : (unit -> bool) option;
}

let uv_guard_create () =
  { uvg_cancelled = ref false; uvg_activity_check = None }

let uv_guard_with_activity_check check =
  { uvg_cancelled = ref false; uvg_activity_check = Some check }

(* Clone shares the cancellation latch (Arc<AtomicBool>) and
   the activity check, exactly like the upstream derive. *)
let uv_guard_clone guard =
  { uvg_cancelled = guard.uvg_cancelled;
    uvg_activity_check = guard.uvg_activity_check }

let uv_guard_cancel guard = guard.uvg_cancelled := true

let uv_guard_is_active guard =
  (match guard.uvg_activity_check with
   | Some check when not (check ()) -> uv_guard_cancel guard
   | _ -> ());
  not !(guard.uvg_cancelled)

let uv_guard_check guard =
  if uv_guard_is_active guard then Ok ()
  else
    Error
      (Uv_cancelled
         ( Uv_interrupted,
           "the verification operation is no longer active" ))

(* lifecycle_lock.rs: per-account cross-process lock at
   {data_local}/com.openai.codex/user-verification/
   {label}.lock, 60s timeout, 50ms poll (sleep capped at the
   timeout), guard checked before create, each poll, and
   after acquiring. Timeout is Uv_timeout; other lock errors
   warn with detail and surface the generic ProviderError. *)
let uv_lifecycle_lock_timeout_secs = 60
let uv_lifecycle_lock_poll_ms = 50

let uv_lifecycle_lock_path ~data_local_dir ~label =
  data_local_dir ^ "/com.openai.codex/user-verification/" ^ label
  ^ ".lock"

type uv_lock_step =
  | Uv_lock_acquired
  | Uv_lock_would_block
  | Uv_lock_error of string

let uv_lifecycle_lock_step_verdict ~elapsed_secs step =
  match step with
  | Uv_lock_acquired -> `Acquired_check_guard
  | Uv_lock_would_block
    when elapsed_secs >= float_of_int uv_lifecycle_lock_timeout_secs ->
      `Failed
        (Uv_failed
           ( Uv_timeout,
             "timed out waiting for another credential operation" ))
  | Uv_lock_would_block -> `Sleep_poll
  | Uv_lock_error _ ->
      `Failed
        (Uv_failed
           (Uv_provider_error, "could not acquire the credential lock"))

let uv_lifecycle_lock_no_directory =
  Uv_failed
    ( Uv_provider_error,
      "could not locate the credential lock directory" )

(* native_operation.rs wait_with_cancellation: 50ms recv polls;
   on guard inactivation it cancels the prompt but KEEPS
   waiting for the callback (lock held) and then rejects the
   late result via the final guard.check; a disconnected
   channel is the completion ProviderError; the final check
   runs even after a successful completion. *)
let uv_native_poll_ms = 50

let uv_native_completion_error =
  Uv_failed
    ( Uv_provider_error,
      "the user-verification authorization could not complete" )

type uv_native_event =
  | Uv_native_completed of (unit, uv_error) result
  | Uv_native_poll_timeout
  | Uv_native_disconnected

let uv_native_wait_step guard = function
  | Uv_native_completed result -> `Finish result
  | Uv_native_disconnected -> `Finish (Error uv_native_completion_error)
  | Uv_native_poll_timeout ->
      if uv_guard_is_active guard then `Keep_polling
      else `Cancel_and_drain

let uv_native_finish guard result =
  match uv_guard_check guard with
  | Error e -> Error e
  | Ok () -> result

(* unsupported.rs (non-macOS): status still answers (guard
   checked first) with ProviderUnavailable; ensure/delete/
   verify are Unavailable with the same message. platform_
   supported is compile-time macOS only; device_supported
   probes TouchID without prompting or reading credentials. *)
let uv_unsupported_message =
  "this platform does not support user verification"

let uv_platform_supported ~target_os = target_os = "macos"

let uv_unsupported_status guard =
  match uv_guard_check guard with
  | Error e -> Error e
  | Ok () ->
      Ok
        { uv_status_credential = None;
          uv_status_unavailable_reason = Some Uv_provider_unavailable;
          uv_status_unavailable_message = Some uv_unsupported_message }

let uv_unsupported_operation guard =
  match uv_guard_check guard with
  | Error e -> Error e
  | Ok () ->
      Error (Uv_unavailable (Uv_provider_unavailable, uv_unsupported_message))

(* platform_macos verification_status: readiness Ok + no key
   is CredentialMissing; readiness Ok + key is ready; an
   Unavailable readiness error passes its reason/message
   through (credential still reported); any other readiness
   error propagates. *)
let uv_verification_status credential readiness =
  match readiness with
  | Ok () ->
      if credential = None then
        Ok
          { uv_status_credential = None;
            uv_status_unavailable_reason = Some Uv_credential_missing;
            uv_status_unavailable_message =
              Some "no user-verification credential has been created" }
      else
        Ok
          { uv_status_credential = credential;
            uv_status_unavailable_reason = None;
            uv_status_unavailable_message = None }
  | Error (Uv_unavailable (reason, message)) ->
      Ok
        { uv_status_credential = credential;
          uv_status_unavailable_reason = Some reason;
          uv_status_unavailable_message = Some message }
  | Error error -> Error error

(* macOS provider operation order (provider.rs). status:
   lock -> noninteractive context -> find Protected -> key
   info -> verification_status with biometric readiness ->
   final guard check. ensure_key: lock -> find Enrollment ->
   guard -> existing (created=false) or create (true) ->
   export (failure logs export_public_key stage) -> guard.
   delete: lock -> best-effort credential id (errors ignored)
   -> guard -> delete item (errSecItemNotFound is success)
   -> guard; idempotent. verify: guard -> shape validation
   BEFORE the lock -> lock -> interactive context (fallback
   title empty, reason title or title\n\ndescription) ->
   biometrics check -> guard -> attributes+ref search
   (not-found is CredentialMissing) -> key ref -> protection
   validation -> access control -> guard -> evaluate
   UseKeySign -> drain with cancellation -> sign. *)
let uv_verify_request_valid request =
  let challenge_len = String.length request.uv_challenge in
  let title_len = String.length request.uv_title in
  let description_len = String.length request.uv_description in
  not
    (challenge_len = 0 || challenge_len > 4096 || title_len = 0
     || title_len > 256 || description_len > 4096)

let uv_verify_invalid_request =
  Uv_failed
    ( Uv_provider_error,
      "invalid user-verification challenge or display text" )

let uv_verify_reason request =
  if request.uv_description = "" then request.uv_title
  else request.uv_title ^ "\n\n" ^ request.uv_description

let uv_verify_operation_plan =
  [ "guard_check";
    "validate_shape";
    "lifecycle_lock";
    "interactive_context";
    "fallback_title_empty_and_reason";
    "check_biometrics";
    "guard_check";
    "search_attributes_and_ref_noninteractive";
    "key_reference";
    "validate_key_protection";
    "access_control";
    "guard_check";
    "evaluate_use_key_sign";
    "wait_with_cancellation";
    "interaction_not_allowed";
    "find_key_protected_authorized";
    "key_info";
    "guard_check";
    "sign_challenge";
    (* guard.check runs after signing, before the signature
       result is unwrapped: cancellation beats sign errors. *)
    "guard_check_before_signature_unwrap";
    "biometric_type_touch_id_only" ]

let uv_delete_not_found_is_success os_status_code =
  os_status_code = -25300 (* errSecItemNotFound *)

(* key_protection.rs: creation policy is
   AccessibleWhenUnlockedThisDeviceOnly + BiometryAny +
   PrivateKeyUsage. Validation compares exactly four
   attributes (SecureEnclave token, private class, EC prime
   random type, 256 bits) and deliberately does NOT compare
   the opaque access-control object. *)
let uv_key_protection_expected_attributes =
  [ ("kSecAttrTokenID", "kSecAttrTokenIDSecureEnclave");
    ("kSecAttrKeyClass", "kSecAttrKeyClassPrivate");
    ("kSecAttrKeyType", "kSecAttrKeyTypeECSECPrimeRandom");
    ("kSecAttrKeySizeInBits", "256") ]

let uv_key_protection_validate attributes =
  if
    List.for_all
      (fun (name, expected) ->
        List.assoc_opt name attributes = Some expected)
      uv_key_protection_expected_attributes
  then Ok ()
  else
    Error
      (Uv_unavailable
         ( Uv_provider_unavailable,
           "the local credential has incompatible key protection; \
            delete it before enrolling again" ))

(* platform_macos/error.rs classify: (domain, code) table;
   localized OS diagnostics never surface. *)
let uv_classify_native_error domain code =
  match (domain, code) with
  | ("NSOSStatusErrorDomain", -128)
  | ("com.apple.LocalAuthentication", (-2 | -3)) ->
      Uv_cancelled (Uv_user_cancelled, "authentication was cancelled")
  | ("com.apple.LocalAuthentication", (-4 | -9)) ->
      Uv_cancelled (Uv_interrupted, "authentication was interrupted")
  | ("NSOSStatusErrorDomain", -25293)
  | ("com.apple.LocalAuthentication", -1) ->
      Uv_failed
        (Uv_authentication_failed, "biometric authentication failed")
  | ( "com.apple.LocalAuthentication",
      (-5 | -6 | -7 | -8 | -12 | -13) ) ->
      Uv_unavailable
        ( Uv_biometrics_unavailable,
          "biometric authentication is not available right now" )
  | ("com.apple.LocalAuthentication", -1004) ->
      Uv_unavailable
        ( Uv_provider_unavailable,
          "authentication UI is not permitted in this process" )
  | ("NSOSStatusErrorDomain", -34018) ->
      Uv_unavailable
        ( Uv_provider_unavailable,
          "this binary is missing the required keychain entitlements" )
  | ("NSOSStatusErrorDomain", (-25291 | -25308)) ->
      Uv_unavailable
        ( Uv_provider_unavailable,
          "the platform keychain is not available right now" )
  | _ ->
      Uv_failed
        ( Uv_provider_error,
          "the platform could not complete user verification" )

(* enrollment_diagnostics: failure stages are logged with a
   sanitized (domain, code) pair only; unknown domains
   collapse to a fixed label. *)
let uv_enrollment_diagnostic_domain domain =
  match domain with
  | "NSOSStatusErrorDomain" | "com.apple.LocalAuthentication"
  | "CryptoTokenKit" ->
      domain
  | _ -> "other"

(* ================================================================== *)
(* 9. Remote message board (agent-message-board-client/src/...)         *)
(* ================================================================== *)

let board_max_body_bytes = 512 * 1024
let board_max_response_bytes = 1024 * 1024
let board_request_timeout_secs = 30
let board_notification_preview_max_chars = 150
let board_notification_reopen_delay_secs = 1

(* protocol.rs AccessToken: 32..=4096 bytes, all ASCII graphic
   (no whitespace); Debug redacts; deserialization revalidates
   with the same wordings. Length is checked before alphabet. *)
let board_access_token_validate value =
  let len = String.length value in
  if len < 32 || len > 4096 then
    Error "credentials must contain 32\226\128\1474096 bytes"
  else
    let rec go i =
      i = len
      ||
      let c = value.[i] in
      c >= '!' && c <= '~' && go (i + 1)
    in
    if go 0 then Ok value
    else Error "credential must be ASCII without whitespace"

let board_access_token_debug = "AccessToken([REDACTED])"

(* Operation is adjacently tagged: {"method": snake_case,
   "params": ...} flattened into Call{caller, timestamp,
   ...operation}; timestamp serializes even when None (null).
   Registration is {"members": {thread: path}}; Watch is
   {caller, turn_id}. *)
let board_operation_methods =
  [ "create_channel";
    "list_channels";
    "post";
    "list_threads";
    "search_posts";
    "read_thread";
    "read_post";
    "set_subscription" ]

let board_call_to_json ~caller ~timestamp ~method_name ~params =
  J.obj
    [ ("caller", J.str caller);
      ( "timestamp",
        match timestamp with Some ts -> J.str ts | None -> J.null );
      ("method", J.str method_name);
      ("params", params) ]

(* Timestamp policy per operation: CreateChannel requires the
   caller clock (error propagates), Post uses it best-effort
   (clock error -> None, the service can replay a committed
   post; never wall-clock substitution), reads/subscription
   send None. *)
let board_call_timestamp_policy = function
  | "create_channel" -> `Required_clock
  | "post" -> `Best_effort_clock
  | _ -> `None

(* Client construction: endpoint must parse, be http/https
   with a host, and carry no query/fragment; the board path
   {prefix}/v1/boards/{board} appends to any path prefix
   (trailing slashes trimmed). *)
let board_endpoint_verdict ~scheme ~has_host ~has_query ~has_fragment
    ~path ~board =
  if not ((scheme = "http" || scheme = "https") && has_host) then
    Error "message-board endpoint must be an HTTP(S) URL"
  else if has_query || has_fragment then
    Error "message-board endpoint must not contain a query or fragment"
  else
    Ok
      (Local_providers.trim_end_slashes path ^ "/v1/boards/" ^ board)

let board_url board_path suffix = board_path ^ suffix

(* Board-level calls, all bearer-authed with a 30s timeout:
   create PUT {board}, delete DELETE {board} (success is Ok
   without decoding; failure decodes the error envelope),
   register POST {board}/members, call POST {board}/call
   with explicit content-type and the 512KiB body bound
   checked before sending (InvalidRequest wording),
   notifications POST {board}/notifications. *)
let board_call_body_verdict body =
  if String.length body > board_max_body_bytes then
    Error "board request exceeds the service limit"
  else Ok body

let board_unsupported_operations =
  [ ( "upsert_channel",
      "remote message boards do not support channel upsert" );
    ( "append",
      "remote message boards do not support silent append" ) ]

(* decode: body bounded at 1MiB while streaming (saturating
   add, overflow is a transport error); non-success parses
   {code,message} (unparsable is "invalid board error
   response (HTTP {status})" as transport); 403 +
   permission_denied re-parses {action,resource} details into
   the typed PermissionDenied; other failures are
   "{code}: {message}" as transport for 5xx and
   InvalidRequest otherwise. *)
type board_decode_error =
  | Board_transport of string
  | Board_invalid_request of string
  | Board_permission_denied of {
      message : string;
      action : string option;
      resource : string option;
    }

let board_decode_error_verdict ~status ~body =
  if String.length body > board_max_response_bytes then
    Board_transport "board response exceeds the service limit"
  else
    match J.of_string body with
    | Ok json -> (
        match (J.get "code" json, J.get "message" json) with
        | Some (J.Str code), Some (J.Str message) ->
            if status = 403 && code = "permission_denied" then
              (* PermissionDeniedDetails re-parse: action and
                 resource are required-but-nullable (no serde
                 default); a missing or mistyped field is a
                 parse error, not a None default. *)
              let opt name =
                match J.get name json with
                | Some (J.Str v) -> Some (Some v)
                | Some J.Null -> Some None
                | _ -> None
              in
              match (opt "action", opt "resource") with
              | Some action, Some resource ->
                  Board_permission_denied { message; action; resource }
              | _ ->
                  Board_transport
                    "invalid board permission denied details"
            else
              let text = code ^ ": " ^ message in
              if status >= 500 && status < 600 then
                Board_transport text
              else Board_invalid_request text
        | _ ->
            Board_transport
              (Printf.sprintf "invalid board error response (HTTP %s)"
                 (status_display status)))
    | Error _ ->
        Board_transport
          (Printf.sprintf "invalid board error response (HTTP %s)"
             (status_display status))

(* Notifications setup shares one 30s deadline across the POST,
   a possible error-body decode, and the readiness event.
   Non-success warns, decodes the error, and if that decode
   somehow succeeds the verdict is still the transport
   "unexpected notification response". The first SSE event
   must be "ready"; a closed stream or another event is a
   transport error with the verbatim wordings. *)
let board_notification_ready_verdict = function
  | None -> Error "notification stream closed before readiness"
  | Some "ready" -> Ok ()
  | Some _ ->
      Error "notification stream did not acknowledge readiness"

(* SSE frame bound: wire bytes counted before parsing, reset
   at blank lines; CR handling defers so CRLF is one line
   ending even across chunks; a frame over 512KiB is a
   transport error and ends the stream. UTF-8 is validated
   incrementally with at most 3 carry bytes; malformed input
   is a transport error, an incomplete code point carries. *)
type board_sse_frame_counter = {
  mutable bfc_frame_bytes : int;
  mutable bfc_line_empty : bool;
  mutable bfc_previous_cr : bool;
}

let board_sse_counter_create () =
  { bfc_frame_bytes = 0;
    bfc_line_empty = true;
    bfc_previous_cr = false }

let board_sse_feed_byte counter byte =
  if counter.bfc_previous_cr && byte <> '\n' then begin
    if counter.bfc_line_empty then counter.bfc_frame_bytes <- 0;
    counter.bfc_line_empty <- true
  end;
  counter.bfc_frame_bytes <- counter.bfc_frame_bytes + 1;
  if counter.bfc_frame_bytes > board_max_body_bytes then
    Error "board SSE frame exceeds the service limit"
  else begin
    (match byte with
     | '\n' ->
         if counter.bfc_line_empty then counter.bfc_frame_bytes <- 0;
         counter.bfc_line_empty <- true
     | '\r' -> ()
     | _ -> counter.bfc_line_empty <- false);
    counter.bfc_previous_cr <- byte = '\r';
    Ok ()
  end

let board_sse_feed_chunk counter chunk =
  let rec go i =
    if i = String.length chunk then Ok ()
    else
      match board_sse_feed_byte counter chunk.[i] with
      | Ok () -> go (i + 1)
      | Error e -> Error e
  in
  go 0

(* BoardNotifications::next skips invalid individual notices
   with a warn kind, in check order: event name, JSON shape,
   recipient+turn binding, preview length (chars, not bytes,
   > 150). Transport/framing failures remain errors; stream
   end is None. A received preview must never start a turn. *)
type board_notification = {
  bn_recipient : string;
  bn_turn_id : string;
  bn_text_preview : string;
}

let board_notification_verdict ~caller ~turn_id ~event_name ~data =
  if event_name <> "notification" then Error "unexpected_event"
  else
    match J.of_string data with
    | Error _ -> Error "invalid_json"
    | Ok json -> (
        let recipient =
          match J.get "recipient" json with
          | Some (J.Str v) -> Some v
          | _ -> None
        in
        let notice_turn =
          match J.get "turn_id" json with
          | Some (J.Str v) -> Some v
          | _ -> None
        in
        let preview =
          match J.get "post" json with
          | Some post -> (
              match J.get "text_preview" post with
              | Some (J.Str v) -> Some v
              | _ -> None)
          | None -> None
        in
        match (recipient, notice_turn, preview) with
        | Some recipient, Some notice_turn, Some preview ->
            if recipient <> caller || notice_turn <> turn_id then
              Error "wrong_recipient_or_turn"
            else if
              U.utf8_char_count preview
              > board_notification_preview_max_chars
            then Error "oversized_preview"
            else
              Ok
                { bn_recipient = recipient;
                  bn_turn_id = notice_turn;
                  bn_text_preview = preview }
        | _ -> Error "invalid_json")

(* notifications.rs lifecycle: RegularTaskStart phase; an
   unresolvable binding or unparsable thread id installs
   nothing; the receiver task is turn-store owned
   (AbortOnDrop) and removed on stop/abort/error; the first
   connection attempt (success or failure) releases turn
   startup while the same receiver keeps retrying every 1s;
   delivery failures warn and the stream continues; missed
   previews are never replayed. *)
let board_notifications_lifecycle_plan =
  [ "regular_task_start";
    "resolve_binding_or_skip";
    "parse_caller_or_skip";
    "spawn_receiver_abort_on_drop";
    "first_attempt_releases_startup";
    "deliver_via_host_notify";
    "reopen_after_1s_no_replay";
    "remove_on_stop_abort_error" ]
