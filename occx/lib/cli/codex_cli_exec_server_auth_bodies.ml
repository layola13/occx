(* Exec-server-cli auth / credential / telemetry bodies
   (unit-test round 22, 2026-12-27; upstream 52baeae).

   Real executable bodies for the surfaces previously held
   as plans in Codex_cli_websocket_tunnel_auth:
   - exec_server_credential.rs: stdin credential pipe
     (reader thread, frame size/shape/environment/expiry
     validation in upstream order, latched failure,
     EOF clearing, per-request expiry, refresh only on a
     changed replacement, sensitive header redaction).
   - exec_server_telemetry.rs: run_until_shutdown race
     (parent disconnect vs shutdown signal; a signal
     listener error disables the signal arm instead of
     stopping the executor; graceful sends shutdown and
     awaits the run result, immediate returns Ok).
   - exec_server_auth.rs + exec-server account_auth.rs:
     SigV4 provider (profile preference, trim/filter,
     empty-service rejection, canonical-request signing,
     prepared-body preservation) and the reloading
     ChatGPT executor provider (identity pinning across
     disk rotation, incomplete-identity freeze, logout /
     account / user / workspace / fedramp / kind-switch
     rejection, identity check before refresh, detached
     resolution surviving caller cancellation, 30s
     resolution timeout with unsettled-refresh
     quarantine, headers_valid gating of sync callers).
   - login auth manager subset the executor tests drive:
     auth.json file store reload, allowed-mode pinning
     before hydration, PAT whoami hydration with
     same-token cache reuse, proactive/forced ChatGPT
     refresh persistence with compare-and-swap on the
     refresh-token generation (logout/replacement during
     refresh are never overwritten).

   Transport seams (B, mock IO only): PAT whoami and the
   OAuth refresh exchange, plus AWS credential loading,
   are injected callbacks; the default transport fails
   closed (no network in this partition).  Keyring /
   env / external-auth / agent-identity record
   validation bodies stay with their owning tracks.

   Reuse: in-library Sha256/HMAC/JWT/JSON helpers; ococ
   checked, nothing carried verbatim (lion criterion).
   New-write share: 100%. *)

module W = Codex_cli_websocket_tunnel_auth
module P = Codex_cli_codec_hash_primitives
module J = Codex_exec_events

(* ================= shared shapes ================= *)

type auth_error = Build of string | Transient of string

let auth_error_message = function Build m | Transient m -> m

type header = { h_name : string; h_value : string; h_sensitive : bool }

type headers = header list

let header name value = { h_name = name; h_value = value; h_sensitive = false }

let sensitive_header name value =
  { h_name = name; h_value = value; h_sensitive = true }

let header_get headers name =
  let wanted = String.lowercase_ascii name in
  List.find_map
    (fun h ->
      if String.lowercase_ascii h.h_name = wanted then Some h.h_value
      else None)
    headers

let headers_extend base extra =
  List.fold_left
    (fun acc h ->
      List.filter
        (fun old ->
          String.lowercase_ascii old.h_name
          <> String.lowercase_ascii h.h_name)
        acc
      @ [ h ])
    base extra

let headers_equal a b =
  let norm hs =
    List.sort compare
      (List.map
         (fun h -> (String.lowercase_ascii h.h_name, h.h_value))
         hs)
  in
  norm a = norm b

(* http crate Debug redacts sensitive header values. *)
let headers_debug headers =
  "{"
  ^ String.concat ", "
      (List.map
         (fun h ->
           Printf.sprintf "%S: %S"
             (String.lowercase_ascii h.h_name)
             (if h.h_sensitive then "Sensitive" else h.h_value))
         headers)
  ^ "}"

let unix_now () = Unix.gettimeofday ()

let unix_timestamp () =
  let now = unix_now () in
  if now < 0. then Error W.Cred_clock else Ok (Int64.of_float now)

(* one-shot latch, the oneshot/watch seam *)
type 'a latch = { l_mutex : Mutex.t; l_value : 'a option ref }

let latch_create () = { l_mutex = Mutex.create (); l_value = ref None }

let latch_set latch value =
  Mutex.lock latch.l_mutex;
  (match !(latch.l_value) with
  | None -> latch.l_value := Some value
  | Some _ -> ());
  Mutex.unlock latch.l_mutex

let latch_peek latch =
  Mutex.lock latch.l_mutex;
  let value = !(latch.l_value) in
  Mutex.unlock latch.l_mutex;
  value

let latch_wait_timeout latch timeout_secs =
  let deadline = unix_now () +. timeout_secs in
  let rec go () =
    match latch_peek latch with
    | Some _ as value -> value
    | None ->
        if unix_now () >= deadline then None
        else (
          Thread.delay 0.001;
          go ())
  in
  go ()

let latch_wait latch =
  let rec go () =
    match latch_peek latch with
    | Some value -> value
    | None ->
        Thread.delay 0.001;
        go ()
  in
  go ()

(* ================= JSON helpers ================= *)

let json_parse s =
  match J.json_value_of_string s with Ok v -> Some v | Error _ -> None

let json_fields = function J.Json_object fields -> Some fields | _ -> None

let field fields name =
  match List.filter (fun (k, _) -> k = name) fields with
  | [] -> `Absent
  | [ (_, v) ] -> `Present v
  | _ -> `Duplicate

let string_field fields name =
  match field fields name with
  | `Present (J.Json_string s) -> Some (Some s)
  | `Present J.Json_null -> Some None
  | `Absent -> Some None
  | _ -> None

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let rec json_serialize = function
  | J.Json_null -> "null"
  | J.Json_bool b -> if b then "true" else "false"
  | J.Json_number spelling -> spelling
  | J.Json_string s -> json_escape s
  | J.Json_array items ->
      "[" ^ String.concat "," (List.map json_serialize items) ^ "]"
  | J.Json_object fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) -> json_escape k ^ ":" ^ json_serialize v)
             fields)
      ^ "}"

let read_file path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let content = really_input_string ic len in
    close_in ic;
    Some content
  with _ -> None

let write_file_atomic path content =
  let tmp = path ^ ".tmp-occx" in
  let oc = open_out_bin tmp in
  output_string oc content;
  close_out oc;
  Unix.rename tmp path

(* ================= credential pipe ================= *)
(* exec_server_credential.rs *)

type credential_state =
  | Cred_pending
  | Cred_active of { token : string; expires_at : int64 }
  | Cred_failed of W.credential_error
  | Cred_closed

let credential_state_header ~now = function
  | Cred_active { token; expires_at } ->
      if expires_at > now then Ok token else Error W.Cred_expired
  | Cred_failed error -> Error error
  | Cred_pending -> Error W.Cred_missing
  | Cred_closed -> Error W.Cred_closed

(* parse_frame: serde deny_unknown_fields shape first,
   then version/token, environment, expiry (upstream
   order).  Error values never carry frame input. *)
let credential_parse_frame ~now frame environment_id =
  let invalid = Error W.Cred_invalid_frame in
  match Option.bind (json_parse frame) json_fields with
  | None -> invalid
  | Some fields ->
      let known =
        [ "version"; "environment_id"; "token"; "expires_at" ]
      in
      if
        List.exists (fun (k, _) -> not (List.mem k known)) fields
      then invalid
      else
        let version =
          match field fields "version" with
          | `Present (J.Json_number spelling) -> (
              match int_of_string_opt spelling with
              | Some v
                when string_of_int v = spelling && v >= 0 && v <= 255 ->
                  Some v
              | _ -> None)
          | _ -> None
        in
        let expires_at =
          match field fields "expires_at" with
          | `Present (J.Json_number spelling) -> (
              match Int64.of_string_opt spelling with
              | Some v when Int64.to_string v = spelling && v >= 0L ->
                  Some v
              | _ -> None)
          | _ -> None
        in
        (match
           ( version,
             string_field fields "environment_id",
             string_field fields "token",
             expires_at )
         with
        | Some version, Some (Some frame_env), Some (Some token),
          Some expires_at ->
            let graphic =
              token <> ""
              && String.for_all
                   (fun c -> Char.code c >= 0x21 && Char.code c <= 0x7e)
                   token
            in
            if version <> 1 || not graphic then invalid
            else if environment_id = "" || frame_env <> environment_id
            then Error W.Cred_wrong_environment
            else if expires_at <= now then Error W.Cred_expired
            else Ok (Cred_active { token; expires_at })
        | _ -> invalid)

type credential_provider = {
  cp_mutex : Mutex.t;
  cp_state : credential_state ref;
}

type credential_pipe = {
  pipe_provider : credential_provider;
  pipe_parent_closed : unit latch;
}

let credential_provider_of_state state =
  { cp_mutex = Mutex.create (); cp_state = ref state }

let credential_state provider =
  Mutex.lock provider.cp_mutex;
  let state = !(provider.cp_state) in
  Mutex.unlock provider.cp_mutex;
  state

let credential_publish provider state =
  Mutex.lock provider.cp_mutex;
  provider.cp_state := state;
  Mutex.unlock provider.cp_mutex

let credential_spawn_with_reader ~environment_id fd =
  let provider = credential_provider_of_state Cred_pending in
  let parent_closed = latch_create () in
  let _thread =
    Thread.create
      (fun () ->
        let frame = Buffer.create 256 in
        let chunk = Bytes.create 8192 in
        let rec loop () =
          match Unix.read fd chunk 0 (Bytes.length chunk) with
          | 0 ->
              (* EOF: clean only on a frame boundary *)
              if Buffer.length frame = 0 then Ok ()
              else Error W.Cred_invalid_frame
          | count ->
              let rec consume index =
                if index >= count then loop ()
                else
                  let byte = Bytes.get chunk index in
                  if Buffer.length frame + 1
                     > W.credential_max_frame_bytes
                  then Error W.Cred_frame_too_large
                  else (
                    Buffer.add_char frame byte;
                    if byte = '\n' then
                      let text = Buffer.contents frame in
                      Buffer.clear frame;
                      match unix_timestamp () with
                      | Error error -> Error error
                      | Ok now -> (
                          match
                            credential_parse_frame ~now text
                              environment_id
                          with
                          | Ok state ->
                              credential_publish provider state;
                              consume (index + 1)
                          | Error error -> Error error)
                    else consume (index + 1))
              in
              consume 0
          | exception Unix.Unix_error _ -> Error W.Cred_read
        in
        let result = loop () in
        credential_publish provider
          (match result with
          | Ok () -> Cred_closed
          | Error error -> Cred_failed error);
        latch_set parent_closed ())
      ()
  in
  { pipe_provider = provider; pipe_parent_closed = parent_closed }

let credential_wait_initial_with_timeout provider timeout_secs =
  let deadline = unix_now () +. timeout_secs in
  let rec go () =
    match credential_state provider with
    | Cred_pending ->
        if unix_now () >= deadline then Error W.Cred_initial_timeout
        else (
          Thread.delay 0.001;
          go ())
    | state -> (
        match unix_timestamp () with
        | Error error -> Error error
        | Ok now ->
            Result.map (fun _ -> ()) (credential_state_header ~now state))
  in
  go ()

let credential_wait_initial provider =
  credential_wait_initial_with_timeout provider
    (float_of_int W.credential_initial_timeout_secs)

let credential_check_pipe_failure provider =
  match credential_state provider with
  | Cred_failed error -> Error error
  | _ -> Ok ()

let credential_add_auth_headers provider base =
  match unix_timestamp () with
  | Error error ->
      Error (Build (W.credential_error_display error))
  | Ok now -> (
      match credential_state_header ~now (credential_state provider) with
      | Error error ->
          Error (Build (W.credential_error_display error))
      | Ok token ->
          Ok
            (headers_extend base
               [ sensitive_header "authorization" ("Bearer " ^ token) ]))

let credential_refresh_after_unauthorized provider rejected =
  match credential_add_auth_headers provider [] with
  | Error _ -> false
  | Ok current ->
      header_get current "authorization"
      <> header_get rejected "authorization"

let credential_provider_debug _provider =
  "ExecutorCredentialProvider { .. }"

(* ================= telemetry shutdown ================= *)
(* exec_server_telemetry.rs *)

type shutdown_behavior =
  | Shutdown_immediate
  | Shutdown_graceful of (unit -> unit)

type parent_lifetime =
  | Parent_independent
  | Parent_monitored_stdin of unit latch
  | Parent_stdin_pipe

let monitor_stdin_close () =
  let latch = latch_create () in
  let _thread =
    Thread.create
      (fun () ->
        let chunk = Bytes.create 8192 in
        let rec loop () =
          match Unix.read Unix.stdin chunk 0 (Bytes.length chunk) with
          | 0 -> ()
          | _ -> loop ()
          | exception Unix.Unix_error (error, _, _) ->
              Printf.eprintf
                "Could not read exec-server parent lifetime pipe: %s\n%!"
                (Unix.error_message error)
        in
        loop ();
        latch_set latch ())
      ()
  in
  latch

(* run_until_shutdown_with_signals: race run / parent /
   signal; a signal error prints and disables the signal
   arm, it never stops the executor by itself. *)
let run_until_shutdown_with_signals ~run ~parent_disconnected
    ~shutdown_signal behavior =
  let run_result = latch_create () in
  let _thread =
    Thread.create
      (fun () ->
        latch_set run_result
          (try run () with exn -> Error (Printexc.to_string exn)))
      ()
  in
  let signal_enabled = ref true in
  let rec loop () =
    match latch_peek run_result with
    | Some result -> `Run_finished result
    | None -> (
        match Option.bind parent_disconnected latch_peek with
        | Some () ->
            Printf.eprintf
              "Stopping exec-server after its parent closed stdin\n%!";
            `Break
        | None -> (
            match
              if !signal_enabled then latch_peek shutdown_signal
              else None
            with
            | Some (Ok ()) -> `Break
            | Some (Error message) ->
                Printf.eprintf
                  "Could not listen for exec-server shutdown signal: \
                   %s\n%!"
                  message;
                signal_enabled := false;
                loop ()
            | None ->
                Thread.delay 0.001;
                loop ()))
  in
  match loop () with
  | `Run_finished result -> result
  | `Break -> (
      match behavior with
      | Shutdown_immediate -> Ok ()
      | Shutdown_graceful send ->
          send ();
          latch_wait run_result)

let run_until_shutdown ~run ~parent_lifetime behavior =
  let parent_disconnected =
    match parent_lifetime with
    | Parent_independent -> None
    | Parent_monitored_stdin latch -> Some latch
    | Parent_stdin_pipe -> Some (monitor_stdin_close ())
  in
  let shutdown_signal = latch_create () in
  let on_signal _ = latch_set shutdown_signal (Ok ()) in
  (try
     Sys.set_signal Sys.sigint (Sys.Signal_handle on_signal);
     Sys.set_signal Sys.sigterm (Sys.Signal_handle on_signal)
   with _ ->
     latch_set shutdown_signal
       (Error "signal listener unavailable"));
  run_until_shutdown_with_signals ~run ~parent_disconnected
    ~shutdown_signal behavior

(* ================= stored auth ================= *)
(* login auth manager subset + account_auth.rs *)

type pat_metadata = {
  pat_email : string option;
  pat_user_id : string;
  pat_account_id : string;
  pat_plan_type : string;
  pat_fedramp : bool;
}

type chatgpt_tokens = {
  tok_id_token : string;
  tok_access_token : string;
  tok_refresh_token : string;
  tok_account_id : string option;
  tok_user_id : string option;
  tok_plan_type : string option;
  tok_fedramp : bool;
}

type stored_auth =
  | Auth_chatgpt of {
      tokens : chatgpt_tokens;
      last_refresh : string option;
    }
  | Auth_personal_access_token of {
      pat_token : string;
      pat_metadata : pat_metadata;
    }
  | Auth_agent_identity of {
      agent_account_id : string;
      agent_user_id : string;
      agent_plan_type : string option;
      agent_fedramp : bool;
    }
  | Auth_other of string (* auth_mode wire name *)

let stored_auth_mode = function
  | Auth_chatgpt _ -> "chatgpt"
  | Auth_personal_access_token _ -> "personal_access_token"
  | Auth_agent_identity _ -> "agent_identity"
  | Auth_other mode -> mode

let stored_is_chatgpt_auth auth =
  match stored_auth_mode auth with
  | "chatgpt" | "chatgpt_auth_tokens" | "personal_access_token" -> true
  | _ -> false

let plan_is_workspace raw =
  match String.lowercase_ascii raw with
  | "team" | "self_serve_business_prolite"
  | "self_serve_business_usage_based" | "business" | "ent26"
  | "hc_consumption" | "law" | "finserv" | "enterprise_cbp_automation"
  | "enterprise_cbp_usage_based" | "enterprise" | "hc" | "education"
  | "edu" | "edu_plus" | "edu_pro" | "sci" | "sci_plus" ->
      true
  | _ -> false

let stored_account_id = function
  | Auth_chatgpt { tokens; _ } -> tokens.tok_account_id
  | Auth_personal_access_token { pat_metadata; _ } ->
      Some pat_metadata.pat_account_id
  | Auth_agent_identity { agent_account_id; _ } -> Some agent_account_id
  | Auth_other _ -> None

let stored_user_id = function
  | Auth_chatgpt { tokens; _ } -> tokens.tok_user_id
  | Auth_personal_access_token { pat_metadata; _ } ->
      Some pat_metadata.pat_user_id
  | Auth_agent_identity { agent_user_id; _ } -> Some agent_user_id
  | Auth_other _ -> None

let stored_workspace_account = function
  | Auth_chatgpt { tokens; _ } ->
      Option.fold ~none:false ~some:plan_is_workspace
        tokens.tok_plan_type
  | Auth_personal_access_token { pat_metadata; _ } ->
      plan_is_workspace pat_metadata.pat_plan_type
  | Auth_agent_identity { agent_plan_type; _ } ->
      Option.fold ~none:false ~some:plan_is_workspace agent_plan_type
  | Auth_other _ -> false

let stored_fedramp_account = function
  | Auth_chatgpt { tokens; _ } -> tokens.tok_fedramp
  | Auth_personal_access_token { pat_metadata; _ } ->
      pat_metadata.pat_fedramp
  | Auth_agent_identity { agent_fedramp; _ } -> agent_fedramp
  | Auth_other _ -> false

(* get_token: ChatGPT requires tokens + last_refresh *)
let stored_token = function
  | Auth_chatgpt { tokens; last_refresh } ->
      if last_refresh = None then
        Error "Token data is not available."
      else Ok tokens.tok_access_token
  | Auth_personal_access_token { pat_token; _ } -> Ok pat_token
  | Auth_agent_identity _ ->
      Error "agent identity auth does not expose a bearer token"
  | Auth_other _ -> Error "auth does not expose a bearer token"

(* BearerAuthProvider headers (model-provider auth.rs) *)
let bearer_headers_of_auth auth =
  let acc = [] in
  let acc =
    match stored_token auth with
    | Ok token ->
        headers_extend acc [ header "authorization" ("Bearer " ^ token) ]
    | Error _ -> acc
  in
  let acc =
    match stored_account_id auth with
    | Some account ->
        headers_extend acc [ header "chatgpt-account-id" account ]
    | None -> acc
  in
  if stored_fedramp_account auth then
    headers_extend acc [ header "x-openai-fedramp" "true" ]
  else acc

(* id_token claims (token_data.rs parse_chatgpt_jwt_claims,
   payload-only decode) *)
let jwt_payload_fields token =
  match String.split_on_char '.' token with
  | header :: payload :: signature :: _
    when header <> "" && payload <> "" && signature <> "" -> (
      match W.base64url_decode_nopad payload with
      | Some raw -> Option.bind (json_parse raw) json_fields
      | None -> None)
  | _ -> None

let parse_id_token_claims id_token =
  match jwt_payload_fields id_token with
  | None -> None
  | Some fields -> (
      let auth_fields =
        match field fields "https://api.openai.com/auth" with
        | `Absent | `Present J.Json_null -> Some []
        | `Present (J.Json_object af) -> Some af
        | _ -> None
      in
      match auth_fields with
      | None -> None
      | Some af -> (
          match
            ( string_field af "chatgpt_plan_type",
              string_field af "chatgpt_user_id",
              string_field af "user_id" )
          with
          | Some plan, Some user, Some user2 ->
              let fedramp =
                match field af "chatgpt_account_is_fedramp" with
                | `Absent | `Present J.Json_null -> Some false
                | `Present (J.Json_bool b) -> Some b
                | _ -> None
              in
              Option.map
                (fun fedramp ->
                  ( plan,
                    (match user with Some _ -> user | None -> user2),
                    fedramp ))
                fedramp
          | _ -> None))

let jwt_expiration token =
  match jwt_payload_fields token with
  | None -> None
  | Some fields -> (
      match field fields "exp" with
      | `Present (J.Json_number spelling) -> Int64.of_string_opt spelling
      | _ -> None)

type auth_transport = {
  whoami : string -> (pat_metadata, string) result;
  oauth_refresh : string -> (string * string option, string) result;
}

let unavailable_transport =
  {
    whoami =
      (fun _ ->
        Error "personal access token metadata request unavailable");
    oauth_refresh = (fun _ -> Error "token refresh unavailable");
  }

type auth_manager = {
  am_home : string;
  am_transport : auth_transport;
  am_mutex : Mutex.t;
  am_cached : stored_auth option ref;
  am_allowed_modes : string list option ref;
  am_unsettled : (string * string * string) option ref;
}

let auth_json_path manager = Filename.concat manager.am_home "auth.json"

let manager_cached manager =
  Mutex.lock manager.am_mutex;
  let cached = !(manager.am_cached) in
  Mutex.unlock manager.am_mutex;
  cached

let manager_set_cached manager auth =
  Mutex.lock manager.am_mutex;
  manager.am_cached := auth;
  Mutex.unlock manager.am_mutex

let restrict_auth_modes manager modes =
  Mutex.lock manager.am_mutex;
  let modes =
    match !(manager.am_allowed_modes) with
    | None -> modes
    | Some previous -> List.filter (fun m -> List.mem m previous) modes
  in
  manager.am_allowed_modes := Some modes;
  Mutex.unlock manager.am_mutex

(* Determine the stored kind before any hydration, so a
   pinned mode rejects a kind switch without network. *)
let stored_kind_of_fields fields =
  match field fields "personal_access_token" with
  | `Present (J.Json_string _) -> Some "personal_access_token"
  | _ -> (
      match string_field fields "auth_mode" with
      | Some (Some mode) -> Some mode
      | _ -> (
          match field fields "tokens" with
          | `Present (J.Json_object _) -> Some "chatgpt"
          | _ -> None))

let load_stored_auth manager ~cached =
  match read_file (auth_json_path manager) with
  | None -> Ok None
  | Some content -> (
      match Option.bind (json_parse content) json_fields with
      | None -> Error "could not parse auth.json"
      | Some fields -> (
          let allowed =
            Mutex.lock manager.am_mutex;
            let allowed = !(manager.am_allowed_modes) in
            Mutex.unlock manager.am_mutex;
            allowed
          in
          match stored_kind_of_fields fields with
          | None -> Ok None
          | Some kind
            when Option.is_some allowed
                 && not (List.mem kind (Option.get allowed)) ->
              Ok None
          | Some "personal_access_token" -> (
              match string_field fields "personal_access_token" with
              | Some (Some token) -> (
                  match cached with
                  | Some
                      (Auth_personal_access_token
                         { pat_token; pat_metadata })
                    when pat_token = token ->
                      Ok
                        (Some
                           (Auth_personal_access_token
                              { pat_token; pat_metadata }))
                  | _ -> (
                      match manager.am_transport.whoami token with
                      | Ok metadata ->
                          Ok
                            (Some
                               (Auth_personal_access_token
                                  {
                                    pat_token = token;
                                    pat_metadata = metadata;
                                  }))
                      | Error message -> Error message))
              | _ -> Error "could not parse auth.json")
          | Some "agent_identity" -> (
              match field fields "agent_identity" with
              | `Present (J.Json_object record) -> (
                  match
                    ( string_field record "account_id",
                      string_field record "chatgpt_user_id",
                      string_field record "plan_type" )
                  with
                  | Some (Some account), Some (Some user), Some plan ->
                      let fedramp =
                        match
                          field record "chatgpt_account_is_fedramp"
                        with
                        | `Present (J.Json_bool b) -> b
                        | _ -> false
                      in
                      Ok
                        (Some
                           (Auth_agent_identity
                              {
                                agent_account_id = account;
                                agent_user_id = user;
                                agent_plan_type = plan;
                                agent_fedramp = fedramp;
                              }))
                  | _ -> Error "could not parse auth.json")
              | _ -> Error "could not parse auth.json")
          | Some "chatgpt" -> (
              match field fields "tokens" with
              | `Present (J.Json_object token_fields) -> (
                  match
                    ( string_field token_fields "id_token",
                      string_field token_fields "access_token",
                      string_field token_fields "refresh_token",
                      string_field token_fields "account_id",
                      string_field fields "last_refresh" )
                  with
                  | Some (Some id_token), Some (Some access),
                    Some (Some refresh), Some account, Some last_refresh
                    -> (
                      match parse_id_token_claims id_token with
                      | None -> Error "could not parse auth.json"
                      | Some (plan, user, fedramp) ->
                          Ok
                            (Some
                               (Auth_chatgpt
                                  {
                                    tokens =
                                      {
                                        tok_id_token = id_token;
                                        tok_access_token = access;
                                        tok_refresh_token = refresh;
                                        tok_account_id = account;
                                        tok_user_id = user;
                                        tok_plan_type = plan;
                                        tok_fedramp = fedramp;
                                      };
                                    last_refresh;
                                  })))
                  | _ -> Error "could not parse auth.json")
              | _ -> Error "could not parse auth.json")
          | Some other -> Ok (Some (Auth_other other))))

let auth_manager_create ~home ~transport =
  let manager =
    {
      am_home = home;
      am_transport = transport;
      am_mutex = Mutex.create ();
      am_cached = ref None;
      am_allowed_modes = ref None;
      am_unsettled = ref None;
    }
  in
  (match load_stored_auth manager ~cached:None with
  | Ok auth -> manager.am_cached := auth
  | Error _ -> ());
  manager

(* reload_with_cached_auth: failed loads retain the last
   known owner in cache; callers reject on error. *)
let reload_with_cached_auth manager ~cancelled =
  match load_stored_auth manager ~cached:(manager_cached manager) with
  | Error message -> Error message
  | Ok auth ->
      if not !cancelled then manager_set_cached manager auth;
      Ok ()

let tokens_fingerprint tokens =
  (tokens.tok_id_token, tokens.tok_access_token, tokens.tok_refresh_token)

let is_refresh_unsettled manager auth =
  match auth with
  | Auth_chatgpt { tokens; _ } ->
      Mutex.lock manager.am_mutex;
      let unsettled = !(manager.am_unsettled) in
      Mutex.unlock manager.am_mutex;
      unsettled = Some (tokens_fingerprint tokens)
  | _ -> false

let rfc3339_now () =
  let tm = Unix.gmtime (unix_now ()) in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" (tm.Unix.tm_year + 1900)
    (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
    tm.Unix.tm_sec

let parse_rfc3339_epoch s =
  try
    Scanf.sscanf s "%04d-%02d-%02dT%02d:%02d:%02d"
      (fun year month day hour minute second ->
        let tm =
          {
            Unix.tm_sec = second;
            tm_min = minute;
            tm_hour = hour;
            tm_mday = day;
            tm_mon = month - 1;
            tm_year = year - 1900;
            tm_wday = 0;
            tm_yday = 0;
            tm_isdst = false;
          }
        in
        (* mktime is local; correct by the local offset *)
        let local, _ = Unix.mktime tm in
        let utc_tm = Unix.gmtime local in
        let as_utc, _ =
          Unix.mktime { utc_tm with Unix.tm_isdst = false }
        in
        Some (local +. (local -. as_utc)))
  with _ -> None

(* Refresh exchange + persistence.  The unsettled record
   is set before the exchange and retained when the
   attempt is cancelled/times out, quarantining that
   generation.  Persistence compare-and-swaps on the
   refresh-token generation: logout or an external
   replacement during the exchange is never overwritten
   or recreated. *)
let refresh_chatgpt_tokens manager ~cancelled =
  match manager_cached manager with
  | Some (Auth_chatgpt { tokens; _ }) ->
      Mutex.lock manager.am_mutex;
      manager.am_unsettled := Some (tokens_fingerprint tokens);
      Mutex.unlock manager.am_mutex;
      let clear_unsettled () =
        Mutex.lock manager.am_mutex;
        manager.am_unsettled := None;
        Mutex.unlock manager.am_mutex
      in
      (match manager.am_transport.oauth_refresh tokens.tok_refresh_token with
      | Error message ->
          if not !cancelled then clear_unsettled ();
          Error message
      | Ok (access, refresh) ->
          if !cancelled then
            (* timed out: discard, keep quarantine *)
            Error "refresh cancelled"
          else (
            (match read_file (auth_json_path manager) with
            | Some content -> (
                match Option.bind (json_parse content) json_fields with
                | Some fields -> (
                    match field fields "tokens" with
                    | `Present (J.Json_object token_fields) -> (
                        match string_field token_fields "refresh_token" with
                        | Some (Some current)
                          when current = tokens.tok_refresh_token ->
                            let replace name value fields =
                              (name, J.Json_string value)
                              :: List.filter (fun (k, _) -> k <> name) fields
                            in
                            let token_fields =
                              replace "access_token" access token_fields
                            in
                            let token_fields =
                              match refresh with
                              | Some refresh ->
                                  replace "refresh_token" refresh
                                    token_fields
                              | None -> token_fields
                            in
                            let fields =
                              replace "last_refresh" (rfc3339_now ())
                                (("tokens", J.Json_object token_fields)
                                :: List.filter
                                     (fun (k, _) -> k <> "tokens")
                                     fields)
                            in
                            write_file_atomic (auth_json_path manager)
                              (json_serialize (J.Json_object fields))
                        | _ -> ())
                    | _ -> ())
                | None -> ())
            | None -> ());
            clear_unsettled ();
            (match
               load_stored_auth manager
                 ~cached:(manager_cached manager)
             with
            | Ok auth -> manager_set_cached manager auth
            | Error _ -> ());
            Ok ()))
  | _ -> Ok ()

let proactive_refresh_reason auth =
  match auth with
  | Auth_chatgpt { tokens; last_refresh } -> (
      match jwt_expiration tokens.tok_access_token with
      | Some expires_at ->
          if
            Int64.to_float expires_at
            <= unix_now () +. (5. *. 60.)
          then Some "proactive_expiry"
          else None
      | None -> (
          match Option.bind last_refresh parse_rfc3339_epoch with
          | Some refreshed
            when refreshed < unix_now () -. (8. *. 24. *. 3600.) ->
              Some "scheduled"
          | _ -> None))
  | _ -> None

(* auth(): proactive refresh, snapshot fallback on error *)
let manager_auth manager ~cancelled =
  match manager_cached manager with
  | None -> None
  | Some auth ->
      (match proactive_refresh_reason auth with
      | Some _ ->
          ignore (refresh_chatgpt_tokens manager ~cancelled)
      | None -> ());
      manager_cached manager

(* ================= executor provider ================= *)
(* exec-server account_auth.rs *)

let executor_resolution_timeout_secs = 30.

type executor_provider = {
  ep_manager : auth_manager;
  ep_account_id : string option;
  ep_user_id : string option;
  ep_workspace : bool;
  ep_fedramp : bool;
  ep_unidentified_headers : headers option;
  ep_semaphore : Mutex.t;
  ep_headers_valid : bool ref;
  ep_timeout_secs : float;
}

let chatgpt_auth_provider ?(timeout_secs = executor_resolution_timeout_secs)
    manager expected =
  restrict_auth_modes manager [ stored_auth_mode expected ];
  let account_id = stored_account_id expected in
  let user_id = stored_user_id expected in
  let complete id =
    Option.fold ~none:false
      ~some:(fun id -> String.trim id <> "")
      id
  in
  let identity_complete = complete account_id && complete user_id in
  Ok
    {
      ep_manager = manager;
      ep_account_id = account_id;
      ep_user_id = user_id;
      ep_workspace = stored_workspace_account expected;
      ep_fedramp = stored_fedramp_account expected;
      ep_unidentified_headers =
        (if identity_complete then None
         else Some (bearer_headers_of_auth expected));
      ep_semaphore = Mutex.create ();
      ep_headers_valid = ref true;
      ep_timeout_secs = timeout_secs;
    }

let checked_credentials provider auth =
  match auth with
  | Some auth
    when stored_is_chatgpt_auth auth
         && stored_account_id auth = provider.ep_account_id
         && stored_user_id auth = provider.ep_user_id
         && stored_workspace_account auth = provider.ep_workspace
         && stored_fedramp_account auth = provider.ep_fedramp -> (
      match stored_token auth with
      | Error _ ->
          Error
            (Build "executor credential has no usable bearer")
      | Ok token ->
          if String.trim token = "" then
            Error (Build "executor credential has an empty bearer")
          else if is_refresh_unsettled provider.ep_manager auth then
            Error
              (Transient
                 "executor refresh outcome is unknown; replace or \
                  renew stored credentials")
          else
            let headers = bearer_headers_of_auth auth in
            (match provider.ep_unidentified_headers with
            | Some expected when not (headers_equal expected headers) ->
                Error
                  (Build
                     "executor credential rotation requires a complete \
                      account and user identity")
            | _ -> Ok (auth, headers)))
  | _ -> Error (Build "executor authentication changed")

let executor_add_auth_headers provider base =
  if not !(provider.ep_headers_valid) then
    Error
      (Transient
         "executor credentials have not been successfully revalidated")
  else
    match
      checked_credentials provider (manager_cached provider.ep_manager)
    with
    | Error error -> Error error
    | Ok (_, current) -> Ok (headers_extend base current)

let executor_to_auth_headers provider =
  executor_add_auth_headers provider []

(* Detached resolution: the worker outlives a cancelled
   caller, holds the semaphore until it finishes or the
   timeout fires, and quarantines an unsettled refresh
   generation on timeout. *)
let executor_resolve_async provider rejected =
  let handle = latch_create () in
  let _worker =
    Thread.create
      (fun () ->
        Mutex.lock provider.ep_semaphore;
        provider.ep_headers_valid := false;
        let cancelled = ref false in
        let sequence_result = latch_create () in
        let _sequence =
          Thread.create
            (fun () ->
              let storage_error () =
                Error
                  (Transient
                     "executor credential storage or hydration is \
                      unavailable")
              in
              let result =
                match
                  reload_with_cached_auth provider.ep_manager ~cancelled
                with
                | Error _ -> storage_error ()
                | Ok () -> (
                    match
                      checked_credentials provider
                        (manager_cached provider.ep_manager)
                    with
                    | Error error -> Error error
                    | Ok (_, current) ->
                        if provider.ep_unidentified_headers <> None then
                          Ok current
                        else (
                          (match rejected with
                          | Some rejected ->
                              let differs =
                                List.exists
                                  (fun h ->
                                    header_get rejected h.h_name
                                    <> Some h.h_value)
                                  current
                              in
                              if not differs then
                                ignore
                                  (refresh_chatgpt_tokens
                                     provider.ep_manager ~cancelled)
                          | None ->
                              ignore
                                (manager_auth provider.ep_manager
                                   ~cancelled));
                          if !cancelled then
                            Error
                              (Transient
                                 "executor credential resolution timed \
                                  out; retry after repairing credentials")
                          else
                            match
                              reload_with_cached_auth provider.ep_manager
                                ~cancelled
                            with
                            | Error _ -> storage_error ()
                            | Ok () -> (
                                match
                                  checked_credentials provider
                                    (manager_cached provider.ep_manager)
                                with
                                | Error error -> Error error
                                | Ok (_, headers) -> Ok headers)))
              in
              latch_set sequence_result result)
            ()
        in
        let result =
          match
            latch_wait_timeout sequence_result provider.ep_timeout_secs
          with
          | Some result -> result
          | None ->
              cancelled := true;
              Error
                (Transient
                   "executor credential resolution timed out; retry \
                    after repairing credentials")
        in
        provider.ep_headers_valid := Result.is_ok result;
        Mutex.unlock provider.ep_semaphore;
        latch_set handle result)
      ()
  in
  handle

let executor_resolve provider rejected =
  latch_wait (executor_resolve_async provider rejected)

let executor_apply_auth_headers provider base =
  match executor_resolve provider None with
  | Error error -> Error error
  | Ok current -> Ok (headers_extend base current)

let executor_refresh_after_unauthorized provider rejected =
  match executor_resolve provider (Some rejected) with
  | Error _ -> false
  | Ok headers ->
      List.exists
        (fun h -> header_get rejected h.h_name <> Some h.h_value)
        headers

(* ================= SigV4 ================= *)
(* exec_server_auth.rs + aws-auth signing.rs *)

type aws_config = {
  aws_profile : string option;
  aws_region : string option;
  aws_service : string;
}

type aws_access_keys = {
  key_id : string;
  key_secret : string;
  key_session_token : string option;
}

type aws_error =
  | Aws_empty_service
  | Aws_missing_profile
  | Aws_missing_region
  | Aws_credentials_retryable of string
  | Aws_credentials_permanent of string
  | Aws_signing_request of string

let aws_error_display = function
  | Aws_empty_service -> "AWS service name must not be empty"
  | Aws_missing_profile -> "AWS profile must be configured"
  | Aws_missing_region -> "AWS SDK config did not resolve a region"
  | Aws_credentials_retryable m | Aws_credentials_permanent m -> m
  | Aws_signing_request m -> m

let aws_error_retryable = function
  | Aws_credentials_retryable _ -> true
  | _ -> false

type aws_context = {
  ctx_credentials : unit -> (aws_access_keys, aws_error) result;
  ctx_region : string;
  ctx_service : string;
}

let aws_context_with_access_keys config keys =
  if String.trim config.aws_service = "" then Error Aws_empty_service
  else
    match config.aws_region with
    | None -> Error Aws_missing_region
    | Some region ->
        Ok
          {
            ctx_credentials = (fun () -> Ok keys);
            ctx_region = region;
            ctx_service = String.trim config.aws_service;
          }

(* aws_sigv4_auth_provider: trim/filter profile+region,
   explicit profile preferred over the default chain. *)
let aws_sigv4_auth_provider config ~load_profile ~load_default =
  let config =
    {
      config with
      aws_profile = W.normalize_opt config.aws_profile;
      aws_region = W.normalize_opt config.aws_region;
    }
  in
  if String.trim config.aws_service = "" then Error Aws_empty_service
  else if config.aws_profile <> None then load_profile config
  else load_default config

let hmac_sha256 ~key message = W.ws_hmac_sha256 ~key message

let sha256_hex s = P.Sha256.hex_digest s

let uri_encode ~encode_slash s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      let unreserved =
        (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z')
        || (c >= '0' && c <= '9')
        || c = '-' || c = '_' || c = '.' || c = '~'
        || (c = '/' && not encode_slash)
      in
      if unreserved then Buffer.add_char buf c
      else Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents buf

type parsed_url = {
  url_scheme : string;
  url_host : string;
  url_path : string;
  url_query : string;
}

let parse_signing_url url =
  let invalid = Error (Aws_signing_request "invalid URL") in
  if
    String.exists
      (fun c -> Char.code c <= 0x20 || Char.code c = 0x7f)
      url
  then invalid
  else
    match String.index_opt url ':' with
    | None -> invalid
    | Some colon -> (
        let scheme =
          String.lowercase_ascii (String.sub url 0 colon)
        in
        let rest =
          String.sub url (colon + 1) (String.length url - colon - 1)
        in
        if
          (scheme <> "http" && scheme <> "https")
          || not (String.starts_with ~prefix:"//" rest)
        then invalid
        else
          let authority_and_path =
            String.sub rest 2 (String.length rest - 2)
          in
          let authority, path_query =
            match String.index_opt authority_and_path '/' with
            | Some i ->
                ( String.sub authority_and_path 0 i,
                  String.sub authority_and_path i
                    (String.length authority_and_path - i) )
            | None -> (authority_and_path, "/")
          in
          if authority = "" || String.contains authority '@' then
            invalid
          else
            let path, query =
              match String.index_opt path_query '?' with
              | Some i ->
                  ( String.sub path_query 0 i,
                    String.sub path_query (i + 1)
                      (String.length path_query - i - 1) )
              | None -> (path_query, "")
            in
            let path =
              match String.index_opt path '#' with
              | Some i -> String.sub path 0 i
              | None -> path
            in
            Ok
              {
                url_scheme = scheme;
                url_host = String.lowercase_ascii authority;
                url_path = (if path = "" then "/" else path);
                url_query = query;
              })

let canonical_query query =
  if query = "" then ""
  else
    query |> String.split_on_char '&'
    |> List.map (fun pair ->
           match String.index_opt pair '=' with
           | Some i ->
               ( uri_encode ~encode_slash:true
                   (String.sub pair 0 i),
                 uri_encode ~encode_slash:true
                   (String.sub pair (i + 1)
                      (String.length pair - i - 1)) )
           | None -> (uri_encode ~encode_slash:true pair, ""))
    |> List.sort compare
    |> List.map (fun (k, v) -> k ^ "=" ^ v)
    |> String.concat "&"

let amz_date_of_epoch epoch =
  let tm = Unix.gmtime epoch in
  ( Printf.sprintf "%04d%02d%02dT%02d%02d%02dZ" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
      tm.Unix.tm_sec,
    Printf.sprintf "%04d%02d%02d" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday )

let collapse_header_value value =
  value |> String.split_on_char ' '
  |> List.filter (fun part -> part <> "")
  |> String.concat " "

(* sign_request at a fixed time (aws-sigv4 canonical
   request; host signed but not materialised as a
   header, matching apply_to_request_http1x). *)
let aws_sign_at context ~method_ ~url ~headers ~body ~epoch =
  match parse_signing_url url with
  | Error error -> Error error
  | Ok parsed -> (
      match context.ctx_credentials () with
      | Error error -> Error error
      | Ok keys ->
          let amz_date, date_stamp = amz_date_of_epoch epoch in
          let signing_headers =
            ("host", parsed.url_host)
            :: ("x-amz-date", amz_date)
            :: (match keys.key_session_token with
               | Some token -> [ ("x-amz-security-token", token) ]
               | None -> [])
            @ List.map
                (fun h ->
                  ( String.lowercase_ascii h.h_name,
                    collapse_header_value (String.trim h.h_value) ))
                headers
          in
          let signing_headers =
            List.sort_uniq
              (fun (a, _) (b, _) -> compare a b)
              (List.rev signing_headers)
            |> List.sort (fun (a, _) (b, _) -> compare a b)
          in
          let canonical_headers =
            String.concat ""
              (List.map
                 (fun (name, value) -> name ^ ":" ^ value ^ "\n")
                 signing_headers)
          in
          let signed_headers =
            String.concat ";" (List.map fst signing_headers)
          in
          let canonical_request =
            String.concat "\n"
              [
                String.uppercase_ascii method_;
                uri_encode ~encode_slash:false parsed.url_path;
                canonical_query parsed.url_query;
                canonical_headers;
                signed_headers;
                sha256_hex body;
              ]
          in
          let scope =
            Printf.sprintf "%s/%s/%s/aws4_request" date_stamp
              context.ctx_region context.ctx_service
          in
          let string_to_sign =
            String.concat "\n"
              [
                "AWS4-HMAC-SHA256";
                amz_date;
                scope;
                sha256_hex canonical_request;
              ]
          in
          let k_date =
            hmac_sha256 ~key:("AWS4" ^ keys.key_secret) date_stamp
          in
          let k_region = hmac_sha256 ~key:k_date context.ctx_region in
          let k_service =
            hmac_sha256 ~key:k_region context.ctx_service
          in
          let k_signing = hmac_sha256 ~key:k_service "aws4_request" in
          let signature =
            P.hex_of_bytes (hmac_sha256 ~key:k_signing string_to_sign)
          in
          let authorization =
            Printf.sprintf
              "AWS4-HMAC-SHA256 Credential=%s/%s, SignedHeaders=%s, \
               Signature=%s"
              keys.key_id scope signed_headers signature
          in
          let signed =
            headers_extend headers
              ([ header "x-amz-date" amz_date ]
              @ (match keys.key_session_token with
                | Some token -> [ header "x-amz-security-token" token ]
                | None -> [])
              @ [ header "authorization" authorization ])
          in
          Ok (url, signed))

(* ---- http-client request preparation ---- *)

type request_compression = Compression_none | Compression_zstd

type request_body =
  | Body_json of J.json_value
  | Body_raw of string

type http_request = {
  req_method : string;
  req_url : string;
  req_headers : headers;
  req_body : request_body option;
  req_compression : request_compression;
  req_timeout_secs : float option;
}

(* Valid zstd frame with raw blocks (RFC 8878): magic,
   single-segment frame header, raw blocks of at most
   128 KiB.  Decoders accept it; byte shape differs
   from a level-3 compressed frame. *)
let zstd_encode_raw input =
  let buf = Buffer.create (String.length input + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd";
  let len = String.length input in
  if len < 256 then (
    Buffer.add_char buf '\x20';
    Buffer.add_char buf (Char.chr len))
  else if len < 65536 then (
    Buffer.add_char buf '\x60';
    Buffer.add_char buf (Char.chr (len land 0xff));
    Buffer.add_char buf (Char.chr (len lsr 8)))
  else (
    Buffer.add_char buf '\xa0';
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
    done);
  let rec blocks offset =
    let remaining = len - offset in
    let size = min remaining (128 * 1024) in
    let last = if offset + size >= len then 1 else 0 in
    let header = last lor (size lsl 3) in
    for i = 0 to 2 do
      Buffer.add_char buf (Char.chr ((header lsr (8 * i)) land 0xff))
    done;
    Buffer.add_substring buf input offset size;
    if last = 0 then blocks (offset + size)
  in
  blocks 0;
  Buffer.contents buf

let prepare_body_for_send request =
  match request.req_body with
  | None -> Ok (request.req_headers, None)
  | Some (Body_raw raw) ->
      if request.req_compression <> Compression_none then
        Error "request compression cannot be used with raw bodies"
      else Ok (request.req_headers, Some raw)
  | Some (Body_json value) ->
      let bytes = json_serialize value in
      let headers = request.req_headers in
      let compressed =
        match request.req_compression with
        | Compression_none -> Ok (headers, bytes)
        | Compression_zstd ->
            if header_get headers "content-encoding" <> None then
              Error
                "request compression was requested but \
                 content-encoding is already set"
            else
              Ok
                ( headers_extend headers
                    [ header "content-encoding" "zstd" ],
                  zstd_encode_raw bytes )
      in
      Result.map
        (fun (headers, bytes) ->
          let headers =
            if header_get headers "content-type" = None then
              headers_extend headers
                [ header "content-type" "application/json" ]
            else headers
          in
          (headers, Some bytes))
        compressed

(* AwsSigV4AuthProvider::apply_auth *)
let sigv4_apply_auth context request =
  match prepare_body_for_send request with
  | Error message -> Error (Build message)
  | Ok (prepared_headers, prepared_body) -> (
      match
        aws_sign_at context ~method_:request.req_method
          ~url:request.req_url ~headers:prepared_headers
          ~body:(Option.value ~default:"" prepared_body)
          ~epoch:(unix_now ())
      with
      | Error error ->
          let message = aws_error_display error in
          if aws_error_retryable error then Error (Transient message)
          else Error (Build message)
      | Ok (url, signed_headers) ->
          Ok
            {
              request with
              req_url = url;
              req_headers = signed_headers;
              req_body = Option.map (fun b -> Body_raw b) prepared_body;
              req_compression = Compression_none;
            })

let sigv4_add_auth_headers _context base = Ok base
