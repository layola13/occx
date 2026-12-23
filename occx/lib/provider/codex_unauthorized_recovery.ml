(* 401 unauthorized recovery, transcribed from upstream
   login/src/auth/manager.rs (UnauthorizedRecovery state
   machine, reload_if_account_id_matches,
   request_chatgpt_token_refresh classification) and
   core/src/client.rs (handle_unauthorized + the sampling retry
   loop that calls it once per 401).
   Reuse: token refresh sending is Codex_login_flow over the
   sqrequest transport (ococ engine, no opencode semantics);
   ococ lib/oauth_refresh.ml is the mechanism precedent for
   refresh-on-401, wording/steps are codex's.

   Managed ChatGPT auth, per 401:
   1. Reload auth from storage, only if the account id still
      matches the one this process started as; a mismatch (or no
      account id) is a permanent failure with the
      account-mismatch message and no further steps.
   2. Refresh the token via the OAuth refresh flow and persist
      the rotated tokens (partial responses merge).
   If the server still answers 401 after both steps the error
   bubbles to the caller. API-key / PAT / bedrock auth never
   enters recovery. External auth retries once through the
   configured provider refresh.
   Provider-level recovery (model-provider
   recover_from_unauthorized) is attempted before auth recovery,
   once, per handle_unauthorized. *)

module A = Codex_auth
module T = Codex_transport

(* RefreshTokenError (manager.rs): Permanent carries the
   classified failure, Transient an io-style message, Policy a
   network-policy denial (neither retry nor cache). *)
type refresh_token_error =
  | Permanent of A.refresh_failed
  | Transient of string
  | Policy of string

let refresh_token_error_to_api_error = function
  | Permanent failed -> Codex_api_error.Refresh_token_failed failed.message
  | Transient msg -> Codex_api_error.Transport msg
  | Policy msg -> Codex_api_error.Fatal msg

type step = Reload | Refresh_token | External_refresh | Done

type mode = Managed | External

type reload_outcome = Reloaded_changed | Reloaded_no_change | Skipped

(* The auth snapshot the recovery machine operates on. The
   caller owns the cell: [current] is read for has_next /
   expected account id, [publish] installs reloaded/refreshed
   auth so the retry's headers are built from it. Storage is
   Codex_auth_modes load/save under [store_mode]. *)
type auth_cell = {
  current : unit -> A.auth_dot_json option;
  publish : A.auth_dot_json option -> unit;
}

type t = {
  codex_home : string;
  store_mode : Codex_auth_modes.auth_credentials_store_mode;
  cell : auth_cell;
  mutable step : step;
  expected_account_id : string option;
  mode : mode;
  (* external auth hooks (ExternalAuth trait): [has_external]
     mirrors has_external_auth, [refreshable_external] mirrors
     has_refreshable_external_auth, [external_refresh] performs
     the provider refresh and returns the new auth snapshot. *)
  has_external : unit -> bool;
  refreshable_external : unit -> bool;
  external_refresh :
    (previous_account_id:string option ->
    (A.auth_dot_json, refresh_token_error) result)
    option;
  (* injectable token-refresh send (sqrequest in production) *)
  send : T.http_request -> (T.http_response, string) result;
}

let create ~codex_home ~store_mode ~cell ?(has_external = fun () -> false)
    ?(refreshable_external = fun () -> false) ?external_refresh
    ?(send = T.Sqrequest_transport.send) () =
  let expected_account_id =
    Option.bind (cell.current ()) A.account_id_of_auth
  in
  let mode = if has_external () then External else Managed in
  let step =
    match mode with Managed -> Reload | External -> External_refresh
  in
  {
    codex_home;
    store_mode;
    cell;
    step;
    expected_account_id;
    mode;
    has_external;
    refreshable_external;
    external_refresh;
    send;
  }

let mode_name t = match t.mode with Managed -> "managed" | External -> "external"

let step_name t =
  match t.step with
  | Reload -> "reload"
  | Refresh_token -> "refresh_token"
  | External_refresh -> "external_refresh"
  | Done -> "done"

let has_next t =
  if t.refreshable_external () then t.step <> Done
  else if
    not
      (match t.cell.current () with
      | Some auth -> A.supports_unauthorized_recovery auth
      | None -> false)
  then false
  else if t.mode = External && not (t.has_external ()) then false
  else t.step <> Done

let unavailable_reason t =
  if t.refreshable_external () then
    if t.step = Done then "recovery_exhausted" else "ready"
  else if
    match t.cell.current () with
    | Some auth -> A.is_personal_access_token_auth auth
    | None -> false
  then "not_refreshable_auth"
  else if
    not
      (match t.cell.current () with
      | Some auth -> A.supports_unauthorized_recovery auth
      | None -> false)
  then "not_chatgpt_auth"
  else if t.mode = External && not (t.has_external ()) then "no_external_auth"
  else if t.step = Done then "recovery_exhausted"
  else "ready"

let auth_equal_for_refresh a b =
  match (a, b) with
  | None, None -> true
  | Some a, Some b ->
      A.effective_auth_mode a = A.effective_auth_mode b
      && Codex_json.to_string (A.auth_dot_json_to_json a)
         = Codex_json.to_string (A.auth_dot_json_to_json b)
  | _ -> false

(* reload_if_account_id_matches: no expected account id or a
   mismatched stored account id skips (permanent upstream). *)
let reload_if_account_id_matches t =
  match t.expected_account_id with
  | None -> Ok Skipped
  | Some expected -> (
      match
        Codex_auth_modes.load_auth ~codex_home:t.codex_home ~mode:t.store_mode
      with
      | Error msg -> Error (Transient msg)
      | Ok new_auth ->
          let new_account_id = Option.bind new_auth A.account_id_of_auth in
          if new_account_id <> Some expected then Ok Skipped
          else
            let changed =
              not (auth_equal_for_refresh (t.cell.current ()) new_auth)
            in
            t.cell.publish new_auth;
            Ok (if changed then Reloaded_changed else Reloaded_no_change))

(* refresh_token_from_authority (managed path): refresh with the
   stored refresh token, merge the (possibly partial) response,
   persist with last_refresh = now. Rejection permanence per
   request_chatgpt_token_refresh. *)
let refresh_managed t =
  match t.cell.current () with
  | Some ({ A.tokens = Some tokens; _ } as auth) -> (
      let client_id =
        match tokens.A.oauth_provenance with
        | Some p -> p.A.client_id
        | None -> A.oauth_client_id ()
      in
      match
        Codex_login_flow.refresh_tokens_with ~send:t.send
          ~provenance:tokens.A.oauth_provenance ~client_id
          ~refresh_token:tokens.A.refresh_token
      with
      | Ok resp ->
          let id_token =
            match resp.Codex_login_flow.id_token with
            | Some jwt -> (
                match A.parse_chatgpt_jwt_claims jwt with
                | Ok info -> info
                | Error _ -> tokens.A.id_token)
            | None -> tokens.A.id_token
          in
          let tokens' =
            {
              tokens with
              A.id_token;
              access_token =
                Option.value resp.Codex_login_flow.access_token
                  ~default:tokens.A.access_token;
              refresh_token =
                Option.value resp.Codex_login_flow.refresh_token
                  ~default:tokens.A.refresh_token;
              account_id =
                (match id_token.A.chatgpt_account_id with
                | Some _ as id -> id
                | None -> tokens.A.account_id);
            }
          in
          let auth' =
            {
              auth with
              A.tokens = Some tokens';
              last_refresh = Some (Unix.gettimeofday ());
            }
          in
          (match
             Codex_auth_modes.save_auth ~codex_home:t.codex_home
               ~mode:t.store_mode auth'
           with
          | Ok () ->
              t.cell.publish (Some auth');
              Ok ()
          | Error msg -> Error (Transient msg))
      | Error (Codex_login_flow.Rejected { status; body }) ->
          let code = Codex_login_flow.refresh_rejection_code body in
          let permanent, failed =
            A.refresh_rejection_is_permanent ~status ~code
          in
          if permanent then Error (Permanent failed)
          else
            Error
              (Transient
               (Printf.sprintf "Failed to refresh token: %s"
                  (Codex_encoding_utilities.http_status_display status)))
      | Error (Codex_login_flow.Transport_error msg) -> Error (Transient msg)
      | Error Codex_login_flow.Invalid_response ->
          Error
            (Transient "OAuth token response is invalid"))
  | _ ->
      Error
        (Permanent
           {
             A.reason = A.Other;
             message = A.refresh_unknown_message;
           })

(* next(): one recovery step per 401. Returns whether the auth
   state changed (telemetry upstream). *)
let next t =
  if not (has_next t) then
    Error
      (Permanent
         {
           A.reason = A.Other;
           message = "No more recovery steps available.";
         })
  else
    match t.step with
    | Reload -> (
        match reload_if_account_id_matches t with
        | Error e -> Error e
        | Ok Reloaded_changed ->
            t.step <- Refresh_token;
            Ok (Some true)
        | Ok Reloaded_no_change ->
            t.step <- Refresh_token;
            Ok (Some false)
        | Ok Skipped ->
            t.step <- Done;
            Error
              (Permanent
                 {
                   A.reason = A.Other;
                   message = A.refresh_account_mismatch_message;
                 }))
    | Refresh_token -> (
        match refresh_managed t with
        | Ok () ->
            t.step <- Done;
            Ok (Some true)
        | Error e -> Error e)
    | External_refresh -> (
        match t.external_refresh with
        | None ->
            t.step <- Done;
            Error
              (Permanent
                 {
                   A.reason = A.Other;
                   message = "No more recovery steps available.";
                 })
        | Some refresh -> (
            match
              refresh ~previous_account_id:t.expected_account_id
            with
            | Ok auth ->
                t.cell.publish (Some auth);
                t.step <- Done;
                Ok (Some true)
            | Error e -> Error e))
    | Done -> Ok None

(* ---------- handle_unauthorized + retry loop (client.rs) ---- *)

(* ProviderUnauthorizedRecovery (model-provider): Recovered
   retries, Not_configured falls through to auth recovery, an
   error bubbles (the original 401 wins when the recovery error
   itself is retryable upstream; the hook reports that via
   [retryable]). *)
type provider_recovery =
  | Provider_recovered
  | Provider_not_configured
  | Provider_failed of { error : Codex_api_error.t; retryable : bool }

type recovery_execution = { mode : string; phase : string }

(* One 401: provider recovery first (once per request, tracked
   by the caller cell), then one auth recovery step. Ok means
   retry the request; Error is the error to surface. *)
let handle_unauthorized ~provider_recovery ~provider_attempted
    ~auth_recovery original_error =
  let provider_outcome =
    if !provider_attempted then None
    else begin
      provider_attempted := true;
      Some (provider_recovery ())
    end
  in
  match provider_outcome with
  | Some Provider_recovered ->
      Ok { mode = "provider"; phase = "provider_refresh" }
  | Some (Provider_failed { error; retryable }) ->
      Error (if retryable then original_error else error)
  | Some Provider_not_configured | None -> (
      match auth_recovery with
      | Some recovery when has_next recovery -> (
          let mode = mode_name recovery in
          let phase = step_name recovery in
          match next recovery with
          | Ok _ -> Ok { mode; phase }
          | Error e -> Error (refresh_token_error_to_api_error e))
      | _ -> Error original_error)

(* Responses streaming with 401 recovery: attempt, and on each
   401 run handle_unauthorized and retry with headers rebuilt
   from the (possibly refreshed) auth. Managed auth therefore
   gets at most three attempts (initial, after reload, after
   refresh); a 401 with no recovery left surfaces the mapped
   API error. Non-401 outcomes pass through untouched. *)
let stream_responses ?send_streaming_idle ?idle_timeout_ms
    ?(retry_options = T.default_stream_retry_options) ~base_url
    ~headers_of_auth ~request ~on_event ~auth_recovery
    ?(provider_recovery = fun () -> Provider_not_configured) () =
  let stream_max_retries = retry_options.T.stream_max_retries in
  let on_retry = retry_options.T.on_retry in
  let sleep_ms = retry_options.T.sleep_ms in
  let provider_attempted = ref false in
  (* Each attempt runs the inner request-retry layer too, so a
     persistent 500 through the recovery path makes the same
     30 requests as the plain path; only the 401 outcome is
     consumed here. The outcome (not just the error) is kept
     so the outer reconnect can honour Retry-After. *)
  let rec attempt () =
    let headers = headers_of_auth () in
    match
      T.stream_responses_attempt_with_request_retry retry_options
        ?send_streaming_idle ?idle_timeout_ms ~base_url ~headers ~request
        ~on_event ()
    with
    | T.Stream_ok -> Ok ()
    | T.Stream_failed { error; _ } as outcome -> Error (outcome, error)
    | T.Http_status { status; error; _ } as outcome ->
        if status <> 401 then Error (outcome, error)
        else
          match
            handle_unauthorized ~provider_recovery ~provider_attempted
              ~auth_recovery error
          with
          | Ok _execution -> attempt ()
          | Error e -> Error (outcome, e)
  in
  (* Outer sampling reconnect (responses_retry.rs) wraps the
     401 recovery loop: recovery state persists across
     reconnects, so a still-401 after reload+refresh reconnects
     on the UnexpectedStatus backoff schedule and then
     surfaces. *)
  let rec outer retries =
    match attempt () with
    | Ok () -> Ok ()
    | Error (outcome, error) ->
        let codex_err =
          match error with
          | Codex_api_error.Protocol err -> err
          | other -> fst (Codex_api_error.map_api_error other)
        in
        let retry_count = retries + 1 in
        let advised =
          match outcome with
          | T.Http_status { headers = resp_headers; _ } ->
              T.server_retry_after_ms resp_headers
          | _ -> None
        in
        (match
           Codex_api_error.retry_delay_ms codex_err ~retry_count
             ~server_retry_after_ms:advised
         with
        | Some delay_ms when retries < stream_max_retries ->
            on_retry
              (T.reconnecting_message ~retry_count
                 ~max_retries:stream_max_retries error);
            sleep_ms delay_ms;
            outer retry_count
        | _ -> Error error)
  in
  outer 0
