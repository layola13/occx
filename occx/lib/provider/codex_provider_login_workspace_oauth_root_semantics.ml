(* Completeness deepening round 13 (2026-12-24): login /
   model-provider / models-manager root supply shallow surface,
   semantic 1:1 at 52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_login (35 entries) was the本体 of:
   saved-account source auth and the workspace-routing resolver
   OnceLock; workspace switching and rollback (validate ladder
   twice around the refresh lock, snapshot/user/session gates,
   same-workspace short circuit, token exchange, allowed-
   workspace recheck, external-auth interruption, conditional
   replace and reload; rollback grant equality, missing
   credential/workspace/user gates, exchange back, replace and
   reload even on replace failure); agent-identity storage
   as_record and JWT-to-record conversion; the saved-account
   policy decision cell; auth-env telemetry projection; device
   authorization (URL validation, network-policy permits,
   scope/resource request shaping, server-error classification,
   user-code control rejection, verification-URL validation,
   prompt presentation, polling error classification); OAuth
   error-URL redaction; OAuth session manager request/resolve/
   refresh entry points; gateway login control for_runtime /
   status subscription / try_start_login lock / snapshot_status
   expiry downgrade / browser and device-code login / replace
   login candidate isolation and concurrent-grant guard;
   bound-token resolution; login server completion, cancel
   handle and token persistence (add-account membership gates,
   provenance, originator scope, AuthDotJson assembly, save
   dispatch, spawn-blocking failure wording); the static
   Bedrock model catalog (bundled-model derivation in priority
   order plus Mantle normalization); Bedrock region resolution
   wiring; models-endpoint runtime-auth builder; configured
   runtime model provider construction; runtime-auth selection
   (resource-selection header parsing, error mapping, detached
   finish for the source-bound arm); models-manager
   construction (cache settings, bundled seed, catalog entry,
   provider-catalog clearing); and originator classification.
   Live effects (HTTP sends, browser/device login, storage I/O,
   spawns, sleeps, lock acquisition) stay with the wiring
   modules; every decision those calls depend on is computed
   here over supplied state, with outcomes injected so the
   ladders are executable.  Agent-identity JWT decoding, URL
   validation/redaction primitives, ChatGPT JWT claims, the
   bundled catalog and Bedrock normalization are reused from
   their owner modules.  Copy complete first; literals
   verbatim.  Credential values never cross the JSON boundary
   by value: tokens and private keys supplied by callers are
   presence/shape only in results (snapshots keep their
   non-credential fields; token fields become presence flags).

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over default state unless a
   parameter object carries supplied state (["self"] / ["state"]
   / ["manager"] / ["session"]) or an outcome field
   (["exchange"], ["replace"], ["authorization"], ["poll"],
   ["validate"], ["persist"], ...).  Process-global cells
   (resolver OnceLock, policy decision, session status
   snapshot, shutdown handle) are real module state unless
   supplied state overrides them.  Results are
   [{ok:true, value|...}] / [{ok:false, error:{kind,message}}]
   with upstream io::ErrorKind names and messages verbatim;
   builder methods return the updated self object directly. *)

module J = Codex_json
module U = Codex_encoding_utilities

let field name j = J.get name j
let field_string name j = J.get_string name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let int_of_json default = function
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | _ -> default
let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let is_present = function J.Null -> false | _ -> true
let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> J.get name j | _ -> None)
    params
let state_of params =
  match injected "self" params with
  | Some _ as s -> s
  | None -> (
      match injected "state" params with
      | Some _ as s -> s
      | None -> (
          match injected "manager" params with
          | Some _ as s -> s
          | None -> injected "session" params))
let state_obj params =
  match state_of params with Some (J.Obj _ as s) -> s | _ -> J.obj []
let state_field name params =
  match field name (state_obj params) with
  | Some _ as v -> v
  | None -> injected name params
let state_bool name default params =
  match state_field name params with
  | Some j -> bool_of_json default j
  | None -> default
let state_string name params =
  match state_field name params with
  | Some j -> string_of_json j
  | None -> None
let set_field name value = function
  | J.Obj fields -> J.obj ((name, value) :: List.remove_assoc name fields)
  | _ -> J.obj [ (name, value) ]
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]
let io_error kind message =
  J.obj
    [ ("ok", J.bool false);
      ("error", J.obj [ ("kind", J.str kind); ("message", J.str message) ]) ]
let other_error message = io_error "Other" message
let string_param name j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match field_string name j with
      | Some s -> s
      | None ->
          string_or_empty (Option.value (field "value" j) ~default:J.Null))
  | _ -> ""
let opt_string_param = function
  | J.Null -> None
  | J.Str s -> Some s
  | J.Obj _ as j -> field_string "value" j
  | _ -> None
let trim_ascii s =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c' || c = '\x0b'
  in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)
let starts_with prefix s = U.starts_with ~prefix s
let ends_with suffix s = U.ends_with ~suffix s
let contains_control s =
  let found = ref false in
  (* char::is_control: U+0000..=U+001F and U+007F..=U+009F; the
     UTF-8 two-byte forms of U+0080..=U+009F start 0xC2 0x80.. *)
  String.iteri
    (fun i c ->
      let code = Char.code c in
      if code < 0x20 || code = 0x7f then found := true;
      if
        code = 0xc2 && i + 1 < String.length s
        && Char.code s.[i + 1] >= 0x80 && Char.code s.[i + 1] <= 0x9f
      then found := true)
    s;
  !found
let headers_of_json j =
  match j with
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v)
          | J.Obj _ as o -> (
              match (field_string "name" o, field_string "value" o) with
              | Some k, Some v -> Some (k, v)
              | _ -> None)
          | _ -> None)
        xs
  | J.Obj fields ->
      List.filter_map
        (fun (k, v) -> match v with J.Str s -> Some (k, s) | _ -> None)
        fields
  | _ -> []
let header_get name headers =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    headers
(* Credential-bearing fields become presence flags; every other
   field of a supplied snapshot/token object is carried over. *)
let redact_credentials j =
  let credential_keys =
    [ "access_token"; "refresh_token"; "id_token_raw"; "agent_private_key";
      "openai_api_key"; "personal_access_token"; "bedrock_api_key";
      "api_key"; "token"; "authorization" ]
  in
  let rec go = function
    | J.Obj fields ->
        J.obj
          (List.concat_map
             (fun (k, v) ->
               if List.mem k credential_keys then
                 [ (k ^ "_present", J.bool (is_present v && v <> J.str "")) ]
               else [ (k, go v) ])
             fields)
    | J.Arr xs -> J.arr (List.map go xs)
    | other -> other
  in
  go j

(* ---------- upstream constants (verbatim) ---------- *)

let gateway_login_failure_message =
  "Gateway sign-in failed; check the gateway configuration and credential \
   store."
let max_oauth_response_bytes = 64 * 1024
let workspace_exchange_timeout_secs = 30
let gpt_5_bedrock_context_window = 272_000
let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

(* ---------- process-global cells ---------- *)

let workspace_routing_resolver_set = ref false
let saved_account_policy_decision : bool option ref = ref None
let oauth_session_status_snapshot : J.t option ref = ref None
let login_shutdown_handle : J.t ref =
  ref (J.obj [ ("shutdown_requested", J.bool false) ])

(* ---------- login/src/auth/manager/saved_accounts.rs ---------- *)

(* AddAccountLogin::source_auth: &self.source.auth *)
let source_auth_json () =
  let state = state_obj [] in
  match field "source" state with
  | Some source -> (
      match field "auth" source with
      | Some auth -> redact_credentials auth
      | None -> J.Null)
  | None -> J.obj [ ("variant", J.str "Chatgpt") ]

(* ---------- login/src/auth/manager/workspace_routing.rs ---------- *)

(* AuthManager::set_workspace_routing_resolver:
   assert!(self.workspace_routing_resolver.set(resolver).is_ok()) *)
let set_workspace_routing_resolver_json ~resolver =
  let params = [ resolver ] in
  let already =
    state_bool "resolver_already_set" !workspace_routing_resolver_set params
  in
  if already then
    J.obj
      [ ("ok", J.bool false);
        ( "panic",
          J.str
            "assertion failed: \
             self.workspace_routing_resolver.set(resolver).is_ok()" ) ]
  else begin
    workspace_routing_resolver_set := true;
    J.obj
      [ ("ok", J.bool true);
        ("resolver_set", J.bool true);
        ("resolver_present", J.bool (is_present resolver)) ]
  end

(* ---------- workspace switching (workspace_switching.rs) ---------- *)

(* ensure_workspace_account_allowed + ensure_auth_workspace_allowed:
   None allows everything; otherwise exact membership, denied as
   PermissionDenied with the restricted-workspace wording. *)
let ensure_auth_workspace_allowed expected workspace_id =
  match expected with
  | None -> Ok ()
  | Some ids ->
      if List.mem workspace_id ids then Ok ()
      else
        Error
          (io_error "PermissionDenied"
             (Printf.sprintf "Login is restricted to workspace id(s) %s."
                (String.concat ", " ids)))

let effective_workspaces params =
  match state_field "effective_chatgpt_workspaces" params with
  | Some (J.Arr xs) -> Some (List.filter_map string_of_json xs)
  | _ -> None

let tokens_of snapshot =
  match field "tokens" snapshot with Some (J.Obj _ as t) -> Some t | _ -> None

let id_token_of tokens =
  match field "id_token" tokens with Some (J.Obj _ as t) -> t | _ -> J.obj []

(* TokenData::managed_session_id: login_owner_id (non-empty) wins
   over the ChatGPT user id; no user id means no session. *)
let managed_session_id tokens =
  match field_string "chatgpt_user_id" (id_token_of tokens) with
  | None -> None
  | Some user_id ->
      if user_id = "" then None
      else
        match field_string "login_owner_id" tokens with
        | Some owner when owner <> "" -> Some owner
        | _ -> Some user_id

let snapshot_of params =
  match state_field "snapshot" params with
  | Some (J.Obj _ as s) -> Some s
  | _ -> (
      match state_field "current_auth_json" params with
      | Some (J.Obj _ as s) -> Some s
      | _ -> None)

let auth_kind params =
  Option.value (state_string "auth_kind" params) ~default:"Chatgpt"

(* AuthManager::validate_workspace_switch ladder, in order. *)
let validate_workspace_switch params ~session_id ~workspace_id =
  if trim_ascii workspace_id = "" then
    Error (io_error "InvalidInput" "accountId must not be empty")
  else
    match
      ensure_auth_workspace_allowed (effective_workspaces params) workspace_id
    with
    | Error _ as e -> e
    | Ok () ->
        if auth_kind params <> "Chatgpt" then
          Error
            (io_error "Unsupported"
               "Workspace switching requires a managed ChatGPT login")
        else if state_bool "has_external_auth" false params then
          Error
            (io_error "Unsupported"
               "Workspace switching is owned by the external authentication \
                provider")
        else
          let managed =
            match snapshot_of params with
            | Some snapshot -> (
                match tokens_of snapshot with
                | Some tokens -> managed_session_id tokens
                | None -> None)
            | None -> state_string "managed_account_session_id" params
          in
          if managed <> Some session_id then
            Error
              (io_error "InvalidInput"
                 "Only the active managed account session can be switched")
          else Ok ()

(* AuthDocument::single(snapshot).accounts(): one active saved
   account; missing tokens or credential id is missing_login. *)
let accounts_of_snapshot params snapshot =
  match tokens_of snapshot with
  | None ->
      Error (io_error "NotFound" "This account is no longer signed in")
  | Some tokens -> (
      match managed_session_id tokens with
      | None ->
          Error (io_error "NotFound" "This account is no longer signed in")
      | Some id ->
          let id_token = id_token_of tokens in
          let last_used_at =
            match field "last_refresh" snapshot with
            | Some (J.Str _ as v) -> v
            | _ ->
                opt_string_json (state_string "now" params)
          in
          Ok
            (J.arr
               [ J.obj
                   [ ("id", J.str id);
                     ( "metadata",
                       J.obj
                         [ ("last_used_at", last_used_at);
                           ("workspaces", J.arr []) ] );
                     ("user_id", opt_string_json (field_string "chatgpt_user_id" id_token));
                     ("email", opt_string_json (field_string "email" id_token));
                     ("workspace_id", opt_string_json (field_string "account_id" tokens));
                     ("active", J.bool true) ] ]))

(* exchange_workspace_token decision surface: endpoint, bearer
   header presence, JSON body, 30s timeout; injected outcome
   carries status / claims / error.  The exchanged token itself
   is presence only. *)
let exchange_workspace_token params ~workspace_id ~user_id =
  let outcome =
    match state_field "exchange" params with
    | Some (J.Obj _ as o) -> o
    | _ -> J.obj []
  in
  let base_url =
    let raw =
      Option.value (state_string "chatgpt_base_url" params)
        ~default:"https://chatgpt.com/backend-api"
    in
    U.trim_end_matches '/' raw
  in
  let plan =
    J.obj
      [ ("method", J.str "POST");
        ("url", J.str (base_url ^ "/accounts/switch-workspace-token"));
        ("authorization_present", J.bool true);
        ("body", J.obj [ ("workspace_id", J.str workspace_id) ]);
        ("timeout_secs", J.int workspace_exchange_timeout_secs);
        ("route_class", J.str "auth");
        ("redirects", J.bool false);
        ("request_logging", J.bool false);
        ("chatgpt_cloudflare_cookies", J.bool true) ]
  in
  match field_string "error" outcome with
  | Some message -> Error (other_error message, plan)
  | None -> (
      match J.get_int "status" outcome with
      | Some status when status < 200 || status >= 300 ->
          let kind =
            if status >= 400 && status < 500 then "PermissionDenied"
            else "Other"
          in
          Error
            ( io_error kind
                (Printf.sprintf "Workspace switch was rejected (HTTP %d)"
                   status),
              plan )
      | _ ->
          let claims =
            match field "claims" outcome with
            | Some (J.Obj _ as c) -> c
            | _ ->
                J.obj
                  [ ("chatgpt_account_id", J.str workspace_id);
                    ("chatgpt_user_id", J.str user_id) ]
          in
          if
            field_string "chatgpt_account_id" claims <> Some workspace_id
            || field_string "chatgpt_user_id" claims <> Some user_id
          then
            Error
              ( other_error
                  "Workspace exchange returned a different user or workspace",
                plan )
          else Ok plan)

(* replace_if_current: commit lock, grant equality, compare-and-
   save; injected current grant / save outcome. *)
let replace_if_current params ~expected =
  match state_field "replace_error" params with
  | Some (J.Str message) -> Error (other_error message)
  | _ -> (
      match state_field "current_grant" params with
      | Some current when current <> J.Null && current <> expected ->
          Error (io_error "Interrupted" "Account credentials changed")
      | _ -> Ok ())

let switch_workspace_json ~session_id ~workspace_id =
  let params = [ session_id; workspace_id ] in
  let session_id = string_param "session_id" session_id in
  let workspace_id = string_param "workspace_id" workspace_id in
  match validate_workspace_switch params ~session_id ~workspace_id with
  | Error e -> e
  | Ok () -> (
      (* self.auth().await; refresh_lock.acquire() *)
      match state_string "refresh_lock_error" params with
      | Some message -> other_error message
      | None -> (
          match validate_workspace_switch params ~session_id ~workspace_id with
          | Error e -> e
          | Ok () ->
              if auth_kind params <> "Chatgpt" then
                other_error "Authentication is unavailable"
              else
                match snapshot_of params with
                | None -> other_error "Authentication is unavailable"
                | Some snapshot -> (
                    match tokens_of snapshot with
                    | None -> other_error "Authentication is unavailable"
                    | Some tokens -> (
                        let user_id =
                          match
                            field_string "chatgpt_user_id" (id_token_of tokens)
                          with
                          | Some id when id <> "" -> Some id
                          | _ -> None
                        in
                        match user_id with
                        | None ->
                            other_error
                              "Authentication is missing a user identity"
                        | Some user_id ->
                            if managed_session_id tokens <> Some session_id
                            then
                              io_error "InvalidInput"
                                "Only the active managed account session can \
                                 be switched"
                            else if
                              field_string "account_id" tokens
                              = Some workspace_id
                            then
                              (* Same workspace: no exchange, no save. *)
                              match accounts_of_snapshot params snapshot with
                              | Error e -> e
                              | Ok accounts ->
                                  J.obj
                                    [ ("ok", J.bool true);
                                      ("accounts", accounts);
                                      ( "storage",
                                        Option.value
                                          (state_field "storage" params)
                                          ~default:J.Null );
                                      ("previous", redact_credentials snapshot);
                                      ("selected", redact_credentials snapshot);
                                      ("exchanged", J.bool false);
                                      ("reloaded", J.bool false) ]
                            else
                              match
                                exchange_workspace_token params ~workspace_id
                                  ~user_id
                              with
                              | Error (e, _plan) -> e
                              | Ok plan -> (
                                  match
                                    ensure_auth_workspace_allowed
                                      (effective_workspaces params)
                                      workspace_id
                                  with
                                  | Error e -> e
                                  | Ok () ->
                                      if
                                        state_bool
                                          "has_external_auth_after_exchange"
                                          (state_bool "has_external_auth" false
                                             params)
                                          params
                                      then
                                        io_error "Interrupted"
                                          "Authentication changed during \
                                           workspace switching"
                                      else
                                        let updated_tokens =
                                          tokens
                                          |> set_field "access_token"
                                               (J.str "<exchanged>")
                                          |> set_field "account_id"
                                               (J.str workspace_id)
                                        in
                                        let updated =
                                          snapshot
                                          |> set_field "tokens" updated_tokens
                                          |> set_field "agent_identity" J.Null
                                        in
                                        match
                                          accounts_of_snapshot params updated
                                        with
                                        | Error e -> e
                                        | Ok accounts -> (
                                            match
                                              replace_if_current params
                                                ~expected:snapshot
                                            with
                                            | Error e -> e
                                            | Ok () ->
                                                J.obj
                                                  [ ("ok", J.bool true);
                                                    ("accounts", accounts);
                                                    ( "storage",
                                                      Option.value
                                                        (state_field "storage"
                                                           params)
                                                        ~default:J.Null );
                                                    ( "previous",
                                                      redact_credentials
                                                        snapshot );
                                                    ( "selected",
                                                      redact_credentials
                                                        updated );
                                                    ("exchanged", J.bool true);
                                                    ("exchange_plan", plan);
                                                    ("reloaded", J.bool true) ]
                                          ))))))

let rollback_workspace_switch_json ~switched =
  let params = [ switched ] in
  let switched_obj =
    match switched with
    | J.Obj _ -> (
        match field "switched" switched with
        | Some (J.Obj _ as s) -> s
        | _ -> switched)
    | _ -> J.obj []
  in
  match state_string "refresh_lock_error" params with
  | Some message -> other_error message
  | None ->
      let selected =
        match field "selected" switched_obj with
        | Some (J.Obj _ as s) -> s
        | _ -> J.obj []
      in
      let previous =
        match field "previous" switched_obj with
        | Some (J.Obj _ as s) -> s
        | _ -> J.obj []
      in
      let grant_matches =
        match state_field "load_account_grant" params with
        | Some grant -> grant = selected
        | None -> state_bool "grant_matches_selected" true params
      in
      if state_bool "has_external_auth" false params || not grant_matches then
        io_error "Interrupted" "Account credentials changed"
      else
        match tokens_of selected with
        | None -> other_error "Missing selected credentials"
        | Some selected_tokens -> (
            let previous_workspace =
              match tokens_of previous with
              | Some t -> field_string "account_id" t
              | None -> None
            in
            match previous_workspace with
            | None -> other_error "Missing previous workspace"
            | Some previous_workspace -> (
                match
                  field_string "chatgpt_user_id" (id_token_of selected_tokens)
                with
                | None -> other_error "Missing selected user"
                | Some user -> (
                    match
                      exchange_workspace_token params
                        ~workspace_id:previous_workspace ~user_id:user
                    with
                    | Error (e, _plan) -> e
                    | Ok plan ->
                        (* reload() runs even when replace fails. *)
                        let result =
                          replace_if_current params ~expected:selected
                        in
                        match result with
                        | Error e ->
                            set_field "reloaded" (J.bool true)
                              (set_field "exchange_plan" plan e)
                        | Ok () ->
                            J.obj
                              [ ("ok", J.bool true);
                                ("exchange_plan", plan);
                                ("reloaded", J.bool true);
                                ("restored_workspace", J.str previous_workspace) ]
                  )))

(* ---------- login/src/auth/storage.rs ---------- *)

(* AgentIdentityStorage::as_record *)
let as_record_json () =
  match oauth_session_status_snapshot.contents with
  | Some (J.Obj _ as state) -> (
      match field "agent_identity" state with
      | Some (J.Obj _ as storage) -> (
          match field_string "variant" storage with
          | Some "Record" ->
              redact_credentials
                (Option.value (field "record" storage) ~default:J.Null)
          | _ -> J.Null)
      | _ -> J.Null)
  | _ -> J.Null

(* AgentIdentityAuthRecord::from_agent_identity_jwt: decode with
   no JWKS, context wording, claims into the record (task_id
   None; the private key is presence only). *)
let from_agent_identity_jwt_json ~jwt =
  let jwt = string_param "jwt" jwt in
  match Codex_agent_identity.decode_agent_identity_jwt jwt None with
  | Error message ->
      io_error "Other"
        (Printf.sprintf "failed to decode agent identity JWT: %s" message)
  | Ok claims ->
      ok_value
        (J.obj
           [ ("agent_runtime_id", J.str claims.agent_runtime_id);
             ("agent_private_key_present", J.bool (claims.agent_private_key <> ""));
             ("account_id", J.str claims.account_id);
             ("chatgpt_user_id", J.str claims.chatgpt_user_id);
             ("email", opt_string_json claims.email);
             ("plan_type", J.str claims.plan_type);
             ("chatgpt_account_is_fedramp", J.bool claims.chatgpt_account_is_fedramp);
             ("task_id", J.Null) ])

(* ---------- login/src/auth/storage_commit.rs ---------- *)

(* SavedAccountPolicy::set_enabled: poison-tolerant write of
   Some(enabled) into the decision cell. *)
let set_enabled_json ~enabled =
  let params = [ enabled ] in
  let enabled =
    match enabled with
    | J.Bool b -> b
    | J.Obj _ -> state_bool "enabled" false params
    | _ -> false
  in
  saved_account_policy_decision := Some enabled;
  J.obj
    [ ("ok", J.bool true);
      ("decision", J.bool enabled);
      ("poison_recovered", J.bool (state_bool "poisoned" false params)) ]

(* ---------- login/src/auth_env_telemetry.rs ---------- *)

let to_otel_metadata_json () =
  let state =
    match oauth_session_status_snapshot.contents with
    | Some (J.Obj _ as s) -> s
    | _ -> J.obj []
  in
  let flag name =
    bool_of_json false (Option.value (field name state) ~default:J.Null)
  in
  J.obj
    [ ("openai_api_key_env_present", J.bool (flag "openai_api_key_env_present"));
      ("codex_api_key_env_present", J.bool (flag "codex_api_key_env_present"));
      ("codex_api_key_env_enabled", J.bool (flag "codex_api_key_env_enabled"));
      ( "provider_env_key_name",
        opt_string_json (field_string "provider_env_key_name" state) );
      ("provider_env_key_present", J.bool (flag "provider_env_key_present"));
      ( "refresh_token_url_override_present",
        J.bool (flag "refresh_token_url_override_present") ) ]

(* ---------- login/src/oauth/device.rs ---------- *)

(* device_grant_error: unsupported grant / unauthorized client
   are Unsupported, every other grant error is Other. *)
let device_grant_error_kind = function
  | "unsupported_grant_type" | "unauthorized_client" -> "Unsupported"
  | _ -> "Other"

let device_authorization_error variant =
  let message =
    match variant with
    | "Expired" -> "Device authorization expired; start sign-in again"
    | "Denied" ->
        "Device authorization was denied; start sign-in again when ready"
    | "InvalidVerificationUrl" ->
        "The authorization server returned an invalid device verification URL"
    | "InvalidUserCode" ->
        "The authorization server returned an invalid user code"
    | _ -> variant
  in
  J.obj [ ("variant", J.str variant); ("message", J.str message) ]

let valid_oauth_url url =
  (* oauth2 DeviceAuthorizationUrl/TokenUrl::new: absolute URL
     parse; scheme and host required by the url crate shape. *)
  match Codex_http_client.parse_url url with
  | Some parsed -> parsed.host <> None && parsed.scheme <> ""
  | None -> false

let authorize_device_json ~factory ~options ~present =
  let params = [ factory; options; present ] in
  let opt name =
    match options with
    | J.Obj _ -> field_string name options
    | _ -> state_string name params
  in
  let device_url = Option.value (opt "device_url") ~default:"" in
  let token_url = Option.value (opt "token_url") ~default:"" in
  if not (valid_oauth_url device_url) then
    other_error "Invalid device authorization URL"
  else if not (valid_oauth_url token_url) then
    other_error "Invalid OAuth token URL"
  else
    let policy_denied stage =
      match state_field stage params with
      | Some denial when is_present denial ->
          Some
            (J.obj
               [ ("ok", J.bool false);
                 ( "error",
                   J.obj
                     [ ("kind", J.str "PermissionDenied");
                       ( "device_error",
                         J.obj
                           [ ("variant", J.str "Policy");
                             ("denial", denial) ] ) ] ) ])
      | _ -> None
    in
    match policy_denied "device_permit_denied" with
    | Some e -> e
    | None ->
        let scopes =
          match options with
          | J.Obj _ -> list_of_json (Option.value (field "scopes" options) ~default:J.Null)
          | _ -> []
        in
        let resource = opt "resource" in
        let request =
          J.obj
            ([ ("grant_type", J.str "urn:ietf:params:oauth:grant-type:device_code");
               ("client_id_present", J.bool (opt "client_id" <> None));
               ("scopes", J.arr scopes);
               ("route_class", J.str "auth");
               ("redirects", J.bool false);
               ("request_logging", J.bool false);
               ("max_response_bytes", J.int max_oauth_response_bytes) ]
             @ (match resource with
                | Some r -> [ ("resource", J.str r) ]
                | None -> []))
        in
        let authorization =
          match state_field "authorization" params with
          | Some (J.Obj _ as a) -> a
          | _ -> J.obj []
        in
        match field_string "server_error" authorization with
        | Some error ->
            io_error (device_grant_error_kind error) ""
            |> set_field "device_request" request
        | None -> (
            match field_string "transport_error" authorization with
            | Some _ -> other_error "Device authorization request failed"
            | None ->
                let user_code =
                  Option.value (field_string "user_code" authorization)
                    ~default:""
                in
                if contains_control user_code then
                  J.obj
                    [ ("ok", J.bool false);
                      ( "error",
                        J.obj
                          [ ("kind", J.str "InvalidData");
                            ( "device_error",
                              device_authorization_error "InvalidUserCode" ) ] )
                    ]
                else
                  let verification_uri =
                    Option.value
                      (field_string "verification_uri" authorization)
                      ~default:""
                  in
                  match
                    Codex_http_client.validate_endpoint_url verification_uri
                      "device verification URL"
                  with
                  | Error _ ->
                      J.obj
                        [ ("ok", J.bool false);
                          ( "error",
                            J.obj
                              [ ("kind", J.str "InvalidData");
                                ( "device_error",
                                  device_authorization_error
                                    "InvalidVerificationUrl" ) ] ) ]
                  | Ok _ -> (
                      match policy_denied "token_permit_denied" with
                      | Some e -> e
                      | None ->
                          let prompt =
                            J.obj
                              [ ("verification_uri", J.str verification_uri);
                                ("user_code", J.str user_code) ]
                          in
                          let poll =
                            match state_field "poll" params with
                            | Some (J.Obj _ as p) -> p
                            | _ -> J.obj []
                          in
                          let poll_request =
                            J.obj
                              ([ ("grant_type", J.str "device_code");
                                 ("poll_timeout", J.Null) ]
                               @ (match resource with
                                  | Some r -> [ ("resource", J.str r) ]
                                  | None -> []))
                          in
                          match field_string "server_error" poll with
                          | Some "access_denied" ->
                              J.obj
                                [ ("ok", J.bool false);
                                  ("prompt", prompt);
                                  ( "error",
                                    J.obj
                                      [ ("kind", J.str "PermissionDenied");
                                        ( "device_error",
                                          device_authorization_error "Denied" )
                                      ] ) ]
                          | Some "expired_token" ->
                              J.obj
                                [ ("ok", J.bool false);
                                  ("prompt", prompt);
                                  ( "error",
                                    J.obj
                                      [ ("kind", J.str "TimedOut");
                                        ( "device_error",
                                          device_authorization_error "Expired" )
                                      ] ) ]
                          | Some error ->
                              (* Basic grant errors keep their kind;
                                 unknown device errors are Other with
                                 the failed wording. *)
                              if
                                List.mem error
                                  [ "invalid_request"; "invalid_client";
                                    "invalid_grant"; "unauthorized_client";
                                    "unsupported_grant_type"; "invalid_scope" ]
                              then
                                io_error (device_grant_error_kind error) ""
                                |> set_field "prompt" prompt
                              else
                                other_error "Device authorization failed"
                                |> set_field "prompt" prompt
                          | None -> (
                              match field_string "transport_error" poll with
                              | Some _ ->
                                  other_error "Device authorization failed"
                                  |> set_field "prompt" prompt
                              | None ->
                                  J.obj
                                    [ ("ok", J.bool true);
                                      ("prompt", prompt);
                                      ("device_request", request);
                                      ("poll_request", poll_request);
                                      ( "token_present",
                                        J.bool
                                          (state_bool "token_present" true
                                             params) ) ])))

(* ---------- login/src/oauth/diagnostics.rs ---------- *)

let sensitive_url_query_keys =
  [ "access_token"; "api_key"; "client_secret"; "code"; "code_verifier";
    "id_token"; "key"; "refresh_token"; "requested_token"; "state";
    "subject_token"; "token" ]

(* redact_sensitive_url_parts: clear userinfo and fragment,
   redact sensitive query values, drop an empty query. *)
let redact_sensitive_url_parts url =
  match Codex_http_client.parse_url url with
  | None -> url
  | Some parsed ->
      let query =
        match parsed.query with
        | None -> None
        | Some q ->
            let pairs = U.decode_query q in
            if pairs = [] then None
            else
              Some
                (U.encode_query
                   (List.map
                      (fun (k, v) ->
                        if
                          List.exists
                            (fun candidate ->
                              String.lowercase_ascii candidate
                              = String.lowercase_ascii k)
                            sensitive_url_query_keys
                        then (k, "<redacted>")
                        else (k, v))
                      pairs))
      in
      let authority =
        match parsed.host with
        | None -> ""
        | Some host ->
            "//" ^ host
            ^ (match parsed.port with
               | Some port -> ":" ^ string_of_int port
               | None -> "")
      in
      parsed.scheme ^ ":" ^ authority ^ parsed.path
      ^ (match query with Some q -> "?" ^ q | None -> "")

(* redact_error_url: mutate the attached URL if present. *)
let redact_error_url_json ~err =
  match err with
  | J.Obj _ -> (
      match field_string "url" err with
      | Some url -> set_field "url" (J.str (redact_sensitive_url_parts url)) err
      | None -> err)
  | J.Str url -> J.str (redact_sensitive_url_parts url)
  | other -> other

(* ---------- login/src/oauth_session.rs ---------- *)

let oauth_manager_state params =
  match state_of params with
  | Some (J.Obj _ as s) -> s
  | _ -> (
      match oauth_session_status_snapshot.contents with
      | Some (J.Obj _ as s) -> s
      | _ -> J.obj [])

(* OAuthSessionManager::begin_request *)
let begin_request_json () =
  let state = oauth_manager_state [] in
  J.obj
    [ ("manager", redact_credentials state);
      ("binding_present", J.bool (is_present (Option.value (field "binding" state) ~default:J.Null))) ]

(* resolve_with_browser outcome shared by the entry points:
   injected resolution result, otherwise a usable cached token. *)
let resolve_with_browser params ~policy =
  let state = oauth_manager_state params in
  match field "resolution" state with
  | Some (J.Obj _ as r) -> (
      match field_string "error" r with
      | Some message -> io_error (Option.value (field_string "kind" r) ~default:"Other") message
      | None ->
          J.obj
            [ ("ok", J.bool true);
              ("policy", policy);
              ("token_present", J.bool true);
              ( "binding",
                Option.value (field "binding" r) ~default:J.Null ) ])
  | _ ->
      J.obj
        [ ("ok", J.bool true);
          ("policy", policy);
          ("token_present", J.bool (state_bool "token_present" true params));
          ("browser", J.str "open_browser") ]

let resolve_access_token_json () =
  resolve_with_browser [] ~policy:(J.str "WhenExpired")

let refresh_access_token_json ~rejected_access_token =
  let params = [ rejected_access_token ] in
  resolve_with_browser params
    ~policy:
      (J.obj
         [ ("variant", J.str "AfterRejection");
           ( "rejected_token_present",
             J.bool
               (match rejected_access_token with
                | J.Str s -> s <> ""
                | J.Obj _ -> state_bool "rejected_token_present" true params
                | _ -> false) ) ])

(* ---------- login/src/oauth_session_login.rs ---------- *)

(* OAuthLoginControl::for_runtime: for_host(codex_home,
   auth_route_config.http_client_factory()) *)
let for_runtime_json ~runtime =
  let params = [ runtime ] in
  let codex_home =
    match runtime with
    | J.Obj _ -> field_string "codex_home" runtime
    | _ -> state_string "codex_home" params
  in
  J.obj
    [ ("codex_home", opt_string_json codex_home);
      ("http_client_factory_present", J.bool true);
      ("shared", J.bool true) ]

let subscribe_oauth_session_status_json ~runtime =
  let control = for_runtime_json ~runtime in
  J.obj
    [ ("control", control);
      ("subscribed", J.bool true);
      ( "status",
        Option.value
          (match oauth_session_status_snapshot.contents with
           | Some s -> field_string "status" s
           | None -> None)
          ~default:"NotReady" |> J.str ) ]

(* OAuthSessionManager::try_start_login: try_lock_login over
   (codex_home, credential_id). *)
let try_start_login_json () =
  let state = oauth_manager_state [] in
  match field_string "lock_error" state with
  | Some message ->
      io_error (Option.value (field_string "lock_error_kind" state) ~default:"WouldBlock") message
  | None ->
      J.obj
        [ ("ok", J.bool true);
          ("codex_home", opt_string_json (field_string "codex_home" state));
          ("credential_id", opt_string_json (field_string "credential_id" state));
          ("lock_held", J.bool true) ]

(* snapshot_status: atomic check-and-downgrade; an expired
   Succeeded snapshot becomes NotReady and broadcasts, anything
   else is returned as-is; no snapshot means NotReady. *)
let snapshot_status_json () =
  let state = oauth_manager_state [] in
  let snapshot =
    match field "snapshot" state with
    | Some (J.Obj _ as s) -> Some s
    | _ -> (
        match oauth_session_status_snapshot.contents with
        | Some (J.Obj _ as s) when Option.is_some (field "status" s) ->
            Some s
        | _ -> None)
  in
  match snapshot with
  | None -> J.obj [ ("status", J.str "NotReady"); ("downgraded", J.bool false) ]
  | Some snapshot ->
      let status = Option.value (field_string "status" snapshot) ~default:"NotReady" in
      let credential_usable =
        match field "credential" snapshot with
        | Some (J.Obj _ as c) ->
            bool_of_json false (Option.value (field "usable" c) ~default:(J.bool true))
        | Some _ -> true
        | None -> false
      in
      let expired = status = "Succeeded" && not credential_usable in
      if expired then begin
        oauth_session_status_snapshot :=
          Some (set_field "status" (J.str "NotReady") snapshot);
        J.obj
          [ ("status", J.str "NotReady");
            ("downgraded", J.bool true);
            ("broadcast", J.str "NotReady") ]
      end
      else
        J.obj [ ("status", J.str status); ("downgraded", J.bool false) ]

let login_with_method params ~method_json =
  match state_field "login_error" params with
  | Some (J.Str message) -> other_error message
  | _ ->
      J.obj
        [ ("ok", J.bool true);
          ("method", method_json);
          ("failure_message", J.str gateway_login_failure_message) ]

let login_with_browser_json ~cancel ~open_browser =
  let params = [ cancel; open_browser ] in
  match try_start_login_json () with
  | J.Obj _ as attempt when J.get_bool "ok" attempt = Some false -> attempt
  | _ ->
      login_with_method params
        ~method_json:(J.obj [ ("variant", J.str "Browser") ])

let login_with_device_code_json ~cancel ~present =
  let params = [ cancel; present ] in
  match try_start_login_json () with
  | J.Obj _ as attempt when J.get_bool "ok" attempt = Some false -> attempt
  | _ ->
      let state = oauth_manager_state params in
      let endpoint =
        match field "config" state with
        | Some config -> field_string "device_authorization_url" config
        | None -> state_string "device_authorization_url" params
      in
      match endpoint with
      | None ->
          other_error
            "The configured gateway does not specify \
             gateway_oauth.device_authorization_url"
      | Some endpoint -> (
          match
            Codex_http_client.validate_endpoint_url endpoint
              "provider OAuth device authorization endpoint"
          with
          | Error message -> other_error message
          | Ok _ ->
              login_with_method params
                ~method_json:
                  (J.obj
                     [ ("variant", J.str "DeviceCode");
                       ("endpoint", J.str endpoint);
                       ("browser_fallback", J.Null) ]))

(* replace_login: candidate manager with in-memory storage and
   interactive login disabled, original lock cloned, previous
   token loaded, validate, candidate token required, cached +
   credential locks, concurrent-change guard (same
   authorization_id rotation is allowed), persist pending,
   publish Succeeded. *)
let replace_login_json ~validate =
  let params = [ validate ] in
  let state = oauth_manager_state params in
  let outcome =
    match validate with
    | J.Obj _ -> validate
    | _ -> state
  in
  let get name = field name outcome in
  match get "lock_clone_error" with
  | Some (J.Str message) -> other_error message
  | _ -> (
      match get "previous_error" with
      | Some (J.Str message) -> other_error message
      | _ -> (
          match get "validate_error" with
          | Some (J.Str message) -> other_error message
          | _ ->
              let candidate_token =
                match get "candidate_token" with
                | Some t -> t
                | None -> J.obj [ ("present", J.bool true) ]
              in
              if not (is_present candidate_token) then
                other_error "No replacement OAuth grant"
              else
                match get "cached_lock_error" with
                | Some (J.Str message) -> other_error message
                | _ -> (
                    match get "credentials_lock_error" with
                    | Some (J.Str message) -> other_error message
                    | _ -> (
                        match get "current_error" with
                        | Some (J.Str message) -> other_error message
                        | _ ->
                            let previous = get "previous" in
                            let current = get "current" in
                            let rotated_same_authorization =
                              match (previous, current) with
                              | Some (J.Obj _ as p), Some (J.Obj _ as c) -> (
                                  match field_string "authorization_id" p with
                                  | Some id ->
                                      field_string "authorization_id" c
                                      = Some id
                                  | None -> false)
                              | _ -> false
                            in
                            if
                              previous <> current
                              && not rotated_same_authorization
                            then
                              other_error
                                "Saved OAuth grant changed during sign-in"
                            else
                              match get "persist_error" with
                              | Some (J.Str message) -> other_error message
                              | _ ->
                                  J.obj
                                    [ ("ok", J.bool true);
                                      ( "candidate",
                                        J.obj
                                          [ ("storage", J.str "InMemory");
                                            ( "allow_interactive_login",
                                              J.bool false );
                                            ("status_channel_capacity", J.int 1);
                                            ("lock_cloned", J.bool true) ] );
                                      ( "result",
                                        Option.value (get "result")
                                          ~default:J.Null );
                                      ("published_status", J.str "Succeeded");
                                      ("token_present", J.bool true) ]))))

(* ---------- login/src/oauth_session_request.rs ---------- *)

let resolve_bound_access_token_json () =
  let result =
    resolve_with_browser [] ~policy:(J.str "WhenExpired")
  in
  match J.get_bool "ok" result with
  | Some false -> result
  | _ ->
      J.obj
        [ ("ok", J.bool true);
          ("token_present", J.bool true);
          ( "binding",
            Option.value (field "binding" result) ~default:J.Null ) ]

(* ---------- login/src/server.rs ---------- *)

(* LoginServer::block_until_done_with_callback_result *)
let block_until_done_with_callback_result_json () =
  let state = oauth_manager_state [] in
  match field_string "join_error" state with
  | Some err ->
      other_error (Printf.sprintf "login server thread panicked: %s" err)
  | None -> (
      match field "callback_result" state with
      | Some result -> ok_value (redact_credentials result)
      | None -> ok_unit)

(* LoginServer::cancel_handle *)
let cancel_handle_json () = !login_shutdown_handle

(* persist_tokens_async: add-account membership gates over the
   exchanged JWT claims, provenance + originator capture,
   TokenData/AuthDotJson assembly (account id from the id-token
   auth claims), save dispatch add-account > workspace >
   policy, spawn-blocking failure wording.  Token values are
   presence only; the generated login owner id is fresh. *)
let persist_tokens_async_json ~opts ~api_key ~exchanged =
  let params = [ opts; api_key; exchanged ] in
  let opt_field name =
    match opts with J.Obj _ -> field name opts | _ -> state_field name params
  in
  let exchanged_field name =
    match exchanged with
    | J.Obj _ -> field name exchanged
    | _ -> state_field name params
  in
  let token_string name =
    match exchanged_field name with
    | Some (J.Str s) -> s
    | _ -> ""
  in
  let id_token = token_string "id_token" in
  let access_token = token_string "access_token" in
  let has_add_account = is_present (Option.value (opt_field "add_account_login") ~default:J.Null) in
  let has_workspace_login = is_present (Option.value (opt_field "workspace_login") ~default:J.Null) in
  let membership_gate () =
    if not has_add_account then Ok (J.arr [])
    else
      match
        ( Codex_auth.parse_chatgpt_jwt_claims id_token,
          Codex_auth.parse_chatgpt_jwt_claims access_token )
      with
      | Error message, _ | _, Error message -> Error (other_error message)
      | Ok id_claims, Ok access_claims -> (
          match id_claims.chatgpt_account_id with
          | None -> Error (other_error "Missing workspace in the new login")
          | Some workspace ->
              if
                id_claims.chatgpt_account_is_fedramp
                || id_claims.chatgpt_user_id = None
                || id_claims.chatgpt_user_id <> access_claims.chatgpt_user_id
                || access_claims.chatgpt_account_id <> Some workspace
              then
                Error
                  (io_error "PermissionDenied"
                     "This login cannot be added to the saved accounts")
              else
                match state_field "membership_error" params with
                | Some (J.Str message) -> Error (other_error message)
                | _ ->
                    Ok
                      (Option.value (state_field "workspaces" params)
                         ~default:(J.arr [])))
  in
  match membership_gate () with
  | Error e -> e
  | Ok workspaces -> (
      match state_field "persist_task_error" params with
      | Some (J.Str message) ->
          other_error (Printf.sprintf "persist task failed: %s" message)
      | _ -> (
          match state_field "save_error" params with
          | Some (J.Str message) -> other_error message
          | _ ->
              let auth_claims = Codex_login_flow.jwt_auth_claims id_token in
              let account_id = field_string "chatgpt_account_id" auth_claims in
              let save_dispatch =
                if has_add_account then "add_account_login.save"
                else if has_workspace_login then "workspace_login.save"
                else "save_auth_with_policy"
              in
              J.obj
                [ ("ok", J.bool true);
                  ("save_dispatch", J.str save_dispatch);
                  ("workspaces", workspaces);
                  ( "auth",
                    J.obj
                      [ ("auth_mode", J.str "chatgpt");
                        ( "openai_api_key_present",
                          J.bool
                            (match api_key with
                             | J.Str s -> s <> ""
                             | _ -> is_present api_key) );
                        ( "tokens",
                          J.obj
                            [ ("id_token_present", J.bool (id_token <> ""));
                              ( "access_token_present",
                                J.bool (access_token <> "") );
                              ( "refresh_token_present",
                                J.bool (token_string "refresh_token" <> "") );
                              ( "oauth_provenance",
                                J.obj
                                  [ ( "issuer",
                                      opt_string_json
                                        (match opt_field "issuer" with
                                         | Some j -> string_of_json j
                                         | None -> None) );
                                    ( "client_id",
                                      opt_string_json
                                        (match opt_field "client_id" with
                                         | Some j -> string_of_json j
                                         | None -> None) ) ] );
                              ( "login_owner_id",
                                J.str (Codex_auth.generate_state ()) );
                              ("account_id", opt_string_json account_id) ] );
                        ("last_refresh_present", J.bool true);
                        ("agent_identity", J.Null);
                        ("personal_access_token_present", J.bool false);
                        ("bedrock_api_key_present", J.bool false);
                        ("bedrock_access_keys", J.Null) ] );
                  ("originator_scope_preserved", J.bool true);
                  ("spawn_blocking", J.bool true) ]))

(* ---------- model-provider bedrock catalog ---------- *)

let bedrock_catalog_entries =
  [ ("gpt-6.3-astra", "openai.gpt-6.3-astra", "GPT-6.3 Astra", 0, false);
    ("gpt-6.2-sol", "openai.gpt-6.2-sol", "GPT-6.2 Sol", 1, false);
    ("gpt-6.2-astra", "openai.gpt-6.2-astra", "GPT-6.2 Astra", 2, false);
    ("gpt-6.1-terra", "openai.gpt-6.1-terra", "GPT-6.1 Terra", 3, false);
    ("gpt-6.1-sol", "openai.gpt-6.1-sol", "GPT-6.1 Sol", 4, false);
    ("gpt-6-astra", "openai.gpt-6-astra", "GPT-6-Astra", 5, false);
    ("gpt-6-sol", "openai.gpt-6-sol", "GPT-6 Sol", 6, false);
    ("gpt-6-luna", "openai.gpt-6-luna", "GPT-6 Luna", 7, false);
    ("gpt-5.6-sol", "openai.gpt-5.6-sol", "GPT-5.6 Sol", 8, false);
    ("gpt-5.6-terra", "openai.gpt-5.6-terra", "GPT-5.6 Terra", 9, false);
    ("gpt-5.6-luna", "openai.gpt-5.6-luna", "GPT-5.6 Luna", 10, false);
    (* GPT-5.5 has no bundled tool mode; inherit the unset value. *)
    ("gpt-5.5", "openai.gpt-5.5", "GPT-5.5", 11, true) ]

let bundled_model_json slug =
  match J.of_string Codex_models_data.bundled_models_json with
  | Error err ->
      failwith (Printf.sprintf "bundled models.json should parse: %s" err)
  | Ok catalog -> (
      let models =
        list_of_json (Option.value (field "models" catalog) ~default:J.Null)
      in
      match
        List.find_opt (fun m -> field_string "slug" m = Some slug) models
      with
      | Some model -> model
      | None ->
          failwith
            (Printf.sprintf "bundled models.json should include %s" slug))

(* static_model_catalog: bedrock_model / gpt_5_bedrock_model
   derivation per entry, then Mantle normalization (reused). *)
let static_model_catalog_json () =
  let models =
    List.map
      (fun (openai_slug, bedrock_slug, display_name, priority, gpt5) ->
        let model = bundled_model_json openai_slug in
        let model =
          model
          |> set_field "slug" (J.str bedrock_slug)
          |> set_field "display_name" (J.str display_name)
          |> set_field "priority" (J.int priority)
          |> set_field "visibility" (J.str "list")
          |> set_field "availability_nux" J.Null
          |> set_field "upgrade" J.Null
        in
        if gpt5 then
          model
          |> set_field "context_window" (J.int gpt_5_bedrock_context_window)
          |> set_field "max_context_window"
               (J.int gpt_5_bedrock_context_window)
        else set_field "use_responses_lite" (J.bool false) model)
      bedrock_catalog_entries
  in
  Codex_provider_auth_storage_provider_root_semantics
  .normalize_bundled_bedrock_catalog
    (J.obj [ ("models", J.arr models) ])
    "mantle"

(* ---------- model-provider region / provider construction ---------- *)

(* resolve_amazon_bedrock_region: provider construction, managed
   auth, factory network policy re-scoped to the current
   account, resolve_region over (auth_source, managed_auth,
   aws, endpoint, factory); injected region outcome. *)
let resolve_amazon_bedrock_region_json ~provider_info ~auth_manager =
  let params = [ provider_info; auth_manager ] in
  let plan =
    J.obj
      [ ("provider_present", J.bool (is_present provider_info));
        ("auth_manager_present", J.bool (is_present auth_manager));
        ("network_policy_scope", J.str "for_current_account");
        ( "endpoint",
          opt_string_json (state_string "endpoint" params) );
        ("auth_source", opt_string_json (state_string "auth_source" params)) ]
  in
  match state_field "region_error" params with
  | Some (J.Str message) -> other_error message |> set_field "plan" plan
  | _ ->
      J.obj
        [ ("ok", J.bool true);
          ("region", opt_string_json (state_string "region" params));
          ("plan", plan) ]

(* OpenAiModelsEndpoint::with_runtime_auth *)
let with_runtime_auth_json ~runtime_auth =
  let params = [ runtime_auth ] in
  let self_obj = state_obj params in
  set_field "runtime_auth"
    (if is_present runtime_auth then
       J.obj [ ("present", J.bool true) ]
     else J.Null)
    self_obj

(* ConfiguredModelProvider::runtime_model_provider *)
let runtime_model_provider_json ~info ~credentials ~runtime =
  J.obj
    [ ("info", redact_credentials info);
      ("credentials_present", J.bool (is_present credentials));
      ("runtime_auth_present", J.bool (is_present runtime));
      ("shared", J.bool true) ]

(* ---------- model-provider runtime auth selection ---------- *)

(* resource_selection: organization then project header, UTF-8
   (header-value) failure is InvalidResourceSelection(name).
   Non-string JSON header values model invalid header bytes. *)
let resource_selection headers =
  (* selector(name) for organization, then project; the
     invalid-header-bytes arm is decided by the caller over the
     raw JSON values. *)
  ( header_get openai_organization_header headers,
    header_get openai_project_header headers )

let resource_selection_of_params params : (J.t, J.t) result =
  let headers_json =
    match state_field "headers" params with
    | Some h -> h
    | None -> J.obj []
  in
  (* Invalid header bytes arrive as non-string values. *)
  let invalid =
    match headers_json with
    | J.Obj fields ->
        List.find_map
          (fun name ->
            match List.assoc_opt name fields with
            | Some (J.Str _) | None -> None
            | Some _ -> Some name)
          [ openai_organization_header; openai_project_header ]
    | _ -> None
  in
  match invalid with
  | Some name ->
      Error
        (J.obj
           [ ("ok", J.bool false);
             ( "error",
               J.obj
                 [ ("variant", J.str "InvalidResourceSelection");
                   ("field", J.str name) ] ) ])
  | None ->
      let organization_id, project_id =
        resource_selection (headers_of_json headers_json)
      in
      Ok
        (J.obj
           [ ("organization_id", opt_string_json organization_id);
             ("project_id", opt_string_json project_id) ])

(* map_runtime_auth_error: RefreshTokenFailed passes through,
   everything else goes through AuthError -> map_api_error. *)
let map_runtime_auth_error error =
  match field_string "variant" error with
  | Some "RefreshTokenFailed" -> error
  | Some variant ->
      J.obj
        [ ("variant", J.str "Api");
          ("source_variant", J.str variant);
          ( "message",
            opt_string_json (field_string "message" error) ) ]
  | None -> error

let select_runtime_auth_common params ~mode =
  match resource_selection_of_params params with
  | Error e ->
      if mode = "source" then e
      else
        (* CodexResult arms map through map_runtime_auth_error. *)
        (match field "error" e with
         | Some error ->
             J.obj
               [ ("ok", J.bool false);
                 ("error", map_runtime_auth_error error) ]
         | None -> e)
  | Ok selection -> (
      match state_field "auth_error" params with
      | Some (J.Obj _ as error) ->
          J.obj
            [ ("ok", J.bool false);
              ( "error",
                if mode = "source" then
                  (* AuthError::from(RuntimeAuthError) *)
                  J.obj
                    [ ("variant", J.str "Auth");
                      ("source", error) ]
                else map_runtime_auth_error error );
              ("selection", selection);
              ("detached", J.bool (mode = "source")) ]
      | _ ->
          J.obj
            [ ("ok", J.bool true);
              ("selection", selection);
              ("mode", J.str mode);
              ("detached", J.bool (mode = "source"));
              ("auth_present", J.bool true) ])

let select_runtime_auth_json ~manager ~headers =
  select_runtime_auth_common [ manager; headers ] ~mode:"manager"

let select_runtime_auth_for_json ~binding ~auth ~headers =
  select_runtime_auth_common [ binding; auth; headers ] ~mode:"for_auth"

let select_runtime_auth_for_source_json ~manager ~source_generation ~headers =
  let params = [ manager; source_generation; headers ] in
  let result = select_runtime_auth_common params ~mode:"source" in
  set_field "source_generation"
    (J.int64
       (int64_of_json 0L
          (match source_generation with
           | J.Num _ as n -> n
           | J.Obj _ ->
               Option.value (field "value" source_generation) ~default:J.Null
           | _ -> J.Null)))
    result

(* ---------- models-manager construction ---------- *)

(* client_version_to_whole over the workspace version
   (0.0.0 at baseline; supplied package version wins). *)
let client_version_to_whole params =
  Codex_models.client_version_to_whole
    (Option.value (state_string "package_version" params) ~default:"0.0.0")

let models_manager_json params ~settings =
  let endpoint_client =
    match state_field "endpoint_client" params with
    | Some c -> c
    | None -> J.obj []
  in
  let identity = field "identity" endpoint_client in
  let skip_bundled_seed =
    bool_of_json false
      (Option.value (field "skip_bundled_seed" settings) ~default:J.Null)
  in
  let bundled =
    if skip_bundled_seed then J.arr []
    else
      match J.of_string Codex_models_data.bundled_models_json with
      | Ok catalog ->
          Option.value (field "models" catalog) ~default:(J.arr [])
      | Error _ -> J.arr []
  in
  J.obj
    [ ("originator_managers", J.obj []);
      ("catalog_updates", J.Null);
      ( "remote_models",
        J.obj
          [ ("variant", J.str "Bundled");
            ( "entry",
              J.obj
                [ ( "fetched_at",
                    opt_string_json (state_string "now" params) );
                  ("etag", J.Null);
                  ("client_version", J.str (client_version_to_whole params));
                  ("identity", Option.value identity ~default:J.Null);
                  ("models", bundled) ] ) ] );
      ("settings", settings);
      ("endpoint_client_present", J.bool true);
      ("catalog_source", J.str "Default");
      ( "auth_manager_present",
        J.bool
          (match state_field "auth_manager" params with
           | Some a -> is_present a
           | None -> false) ) ]

(* OpenAiModelsManager::new_with_cache =
   with_settings(ModelCatalogSettings::with_cache(cache), ..) *)
let new_with_cache_json ~cache ~endpoint_client ~auth_manager =
  let params = [ cache; endpoint_client; auth_manager ] in
  let settings =
    J.obj
      [ ("cache_present", J.bool (is_present cache));
        ("api_key_model_discovery_default", J.bool false);
        ("skip_bundled_seed", J.bool false);
        ("live_discovery", J.Null) ]
  in
  models_manager_json
    (J.obj [ ("endpoint_client", endpoint_client); ("auth_manager", auth_manager) ]
     :: params)
    ~settings

(* OpenAiModelsManager::with_settings *)
let with_settings_json ~settings ~endpoint_client ~auth_manager =
  let params = [ settings; endpoint_client; auth_manager ] in
  let settings_obj =
    match settings with J.Obj _ -> settings | _ -> J.obj []
  in
  models_manager_json
    (J.obj [ ("endpoint_client", endpoint_client); ("auth_manager", auth_manager) ]
     :: params)
    ~settings:settings_obj

(* OpenAiModelsManager::with_provider_catalog: explicit-provider
   source, bundled entry models cleared. *)
let with_provider_catalog_json () =
  let state = oauth_manager_state [] in
  let manager =
    if Option.is_some (field "remote_models" state) then state
    else
      models_manager_json []
        ~settings:
          (J.obj
             [ ("cache_present", J.bool false);
               ("api_key_model_discovery_default", J.bool false);
               ("skip_bundled_seed", J.bool false);
               ("live_discovery", J.Null) ])
  in
  let remote =
    match field "remote_models" manager with
    | Some (J.Obj _ as r) -> r
    | _ -> J.obj []
  in
  let entry =
    match field "entry" remote with Some (J.Obj _ as e) -> e | _ -> J.obj []
  in
  manager
  |> set_field "catalog_source" (J.str "ExplicitProvider")
  |> set_field "remote_models"
       (set_field "entry" (set_field "models" (J.arr []) entry) remote)

(* ModelCatalogOriginator::from_originator *)
let from_originator_json ~originator =
  let originator = string_param "originator" originator in
  match
    List.assoc_opt originator
      [ ("codex_work_cca", "Work");
        ("codex_work_web", "WorkWeb");
        ("codex_work_desktop", "WorkDesktop");
        ("codex_work_mobile", "WorkMobile");
        ("chatgpt_cca", "Chat");
        ("orbit_cca", "Orbit");
        ("orbit_cca_web", "OrbitWeb");
        ("orbit_cca_desktop", "OrbitDesktop");
        ("orbit_cca_mobile", "OrbitMobile") ]
  with
  | Some variant -> J.obj [ ("variant", J.str variant) ]
  | None -> J.Null

(* ---------- registry (35 surface_login entries) ---------- *)

let codex_provider_login_workspace_oauth_root_registry =
  [ ("login", "login/src/auth/manager/saved_accounts.rs", "fn", "source_auth");
    ("login", "login/src/auth/manager/workspace_routing.rs", "fn", "set_workspace_routing_resolver");
    ("login", "login/src/auth/manager/workspace_switching.rs", "fn", "switch_workspace");
    ("login", "login/src/auth/manager/workspace_switching.rs", "fn", "rollback_workspace_switch");
    ("login", "login/src/auth/storage.rs", "fn", "as_record");
    ("login", "login/src/auth/storage.rs", "fn", "from_agent_identity_jwt");
    ("login", "login/src/auth/storage_commit.rs", "fn", "set_enabled");
    ("login", "login/src/auth_env_telemetry.rs", "fn", "to_otel_metadata");
    ("login", "login/src/oauth/device.rs", "fn", "authorize_device");
    ("login", "login/src/oauth/diagnostics.rs", "fn", "redact_error_url");
    ("login", "login/src/oauth_session.rs", "fn", "begin_request");
    ("login", "login/src/oauth_session.rs", "fn", "resolve_access_token");
    ("login", "login/src/oauth_session.rs", "fn", "refresh_access_token");
    ("login", "login/src/oauth_session_login.rs", "fn", "for_runtime");
    ("login", "login/src/oauth_session_login.rs", "fn", "subscribe_oauth_session_status");
    ("login", "login/src/oauth_session_login.rs", "fn", "try_start_login");
    ("login", "login/src/oauth_session_login.rs", "fn", "snapshot_status");
    ("login", "login/src/oauth_session_login.rs", "fn", "login_with_browser");
    ("login", "login/src/oauth_session_login.rs", "fn", "login_with_device_code");
    ("login", "login/src/oauth_session_login.rs", "fn", "replace_login");
    ("login", "login/src/oauth_session_request.rs", "fn", "resolve_bound_access_token");
    ("login", "login/src/server.rs", "fn", "block_until_done_with_callback_result");
    ("login", "login/src/server.rs", "fn", "cancel_handle");
    ("login", "login/src/server.rs", "fn", "persist_tokens_async");
    ("model-provider", "model-provider/src/amazon_bedrock/catalog.rs", "fn", "static_model_catalog");
    ("model-provider", "model-provider/src/amazon_bedrock/region.rs", "fn", "resolve_amazon_bedrock_region");
    ("model-provider", "model-provider/src/models_endpoint.rs", "fn", "with_runtime_auth");
    ("model-provider", "model-provider/src/provider.rs", "fn", "runtime_model_provider");
    ("model-provider", "model-provider/src/runtime_auth.rs", "fn", "select_runtime_auth");
    ("model-provider", "model-provider/src/runtime_auth.rs", "fn", "select_runtime_auth_for");
    ("model-provider", "model-provider/src/runtime_auth.rs", "fn", "select_runtime_auth_for_source");
    ("models-manager", "models-manager/src/manager.rs", "fn", "new_with_cache");
    ("models-manager", "models-manager/src/manager.rs", "fn", "with_settings");
    ("models-manager", "models-manager/src/manager.rs", "fn", "with_provider_catalog");
    ("models-manager", "models-manager/src/originator.rs", "fn", "from_originator") ]

let codex_provider_login_workspace_oauth_root_registry_count =
  List.length codex_provider_login_workspace_oauth_root_registry
