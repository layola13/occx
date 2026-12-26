(* Completeness deepening round 26 (2026-12-25): auth storage
   execution本体, semantic 1:1 at baseline 52baeae.  Transcribes
   the executing layer round 9 left as decision plans over
   supplied state: login/src/auth/storage.rs (AuthDotJson /
   AgentIdentityStorage serde, AuthStorageBackend trait defaults,
   remove_record grant collection, File / DirectKeyring /
   SecretsKeyring / Auto / Ephemeral backends,
   create_auth_storage dispatch), storage/saved_sessions.rs
   (AuthDocument flatten decode, SavedLogin install/add/login/
   check_source/metadata, replace_grant, credential_id),
   storage_file.rs (symlink resolution, replaceable check,
   same-directory replacement), storage_error.rs (context
   wrapping with credential-JSON redaction, invalid-json
   classification, save-failure stage/reason), storage_commit.rs
   (CommittedStorage sidecar commit lock with the 5s try-lock
   ladder, SavedAccountPolicy, save/edit_sessions/rotate_grant/
   compare_and_save/delete, pending browser-source hand-off),
   storage_telemetry.rs (observed wrapper, Auto attempt
   recording into an injectable sink), revoke.rs grant
   collection (revocable_token / collect_logout_grant with its
   own resolved-mode rule), and change_state.rs revision types.
   Filesystem, keyring (secret-tool store), encrypted secrets
   file and flock effects are real; the keyring store and the
   telemetry sink are injectable where upstream injects the
   KeyringStore / global OTel counter.  Credential values never
   appear in errors or telemetry.  Overlap registered only:
   auth record types and JWT claims from Codex_auth, store modes
   from Codex_auth_modes, keyring mechanics from Codex_keyring,
   encrypted file from Codex_secrets_local; nothing replaced.
   ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module M = Codex_auth_modes
module K = Codex_keyring
module S = Codex_secrets_local

(* ---------- io errors (storage_error.rs) ---------- *)

type io_error = {
  kind : string; (* io::ErrorKind spelling, e.g. "NotFound" *)
  message : string;
  invalid_json : bool;
  stage : string option;
  reason : string option;
}

let io_error kind message =
  { kind; message; invalid_json = false; stage = None; reason = None }

let other_error message = io_error "Other" message

let io_error_to_string e = e.message

let unix_kind = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.EEXIST -> "AlreadyExists"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.EISDIR -> "IsADirectory"
  | Unix.ENOTDIR -> "NotADirectory"
  | Unix.ENOSPC -> "StorageFull"
  | Unix.EROFS -> "ReadOnlyFilesystem"
  | Unix.EINTR -> "Interrupted"
  | Unix.ETIMEDOUT -> "TimedOut"
  | Unix.EAGAIN -> "WouldBlock"
  | _ -> "Other"

let of_unix_error (e, _fn, _arg) =
  io_error (unix_kind e) (Unix.error_message e)

let io_reason = function
  | "Interrupted" -> Some "interrupted"
  | "StorageFull" -> Some "disk_full"
  | "QuotaExceeded" -> Some "quota_exceeded"
  | "ReadOnlyFilesystem" -> Some "read_only"
  | "AlreadyExists" -> Some "already_exists"
  | "NotFound" -> Some "not_found"
  | "IsADirectory" -> Some "is_directory"
  | "NotADirectory" -> Some "not_directory"
  | "InvalidData" -> Some "invalid_data"
  | "WouldBlock" -> Some "would_block"
  | "NotConnected" -> Some "not_connected"
  | "PermissionDenied" -> Some "permission_denied"
  | "TimedOut" -> Some "timed_out"
  | _ -> None

let is_invalid_json e = e.invalid_json

(* with_context: "{context}: {source}"; serde data errors are
   redacted to the bounded classification before wrapping. *)
let with_context context source =
  {
    source with
    message = context ^ ": " ^ source.message;
    reason =
      (match source.reason with
      | Some _ as r -> r
      | None -> io_reason source.kind);
  }

let invalid_json_error context detail =
  {
    kind = "Other";
    message = context ^ ": " ^ detail;
    invalid_json = true;
    stage = None;
    reason = Some "invalid_json";
  }

(* save_failure: (stage, reason) surviving redaction. *)
let save_failure error stage =
  if error.invalid_json then ("deserialize", Some "invalid_json")
  else
    ( Option.value error.stage ~default:stage,
      match error.reason with
      | Some _ as r -> r
      | None -> io_reason error.kind )

let result_map_error f = function Ok v -> Ok v | Error e -> Error (f e)

let ( let* ) r f = match r with Ok v -> f v | Error e -> Error e

(* ---------- resolved mode (manager.rs / revoke.rs) ---------- *)

let resolved_mode (auth : A.auth_dot_json) =
  match auth.auth_mode with
  | Some mode -> mode
  | None ->
      if auth.personal_access_token <> None then A.Personal_access_token
      else if auth.bedrock_api_key <> None then A.Bedrock_api_key
      else if auth.bedrock_access_keys <> None then A.Bedrock_access_keys
      else if auth.openai_api_key <> None then A.Api_key
      else A.Chatgpt

let storage_mode auth mode =
  if resolved_mode auth = A.Chatgpt_auth_tokens then M.Ephemeral else mode

(* revoke.rs resolved_auth_mode is narrower: only the API key
   field is inferred, everything else is managed ChatGPT. *)
let revoke_resolved_mode (auth : A.auth_dot_json) =
  match auth.auth_mode with
  | Some mode -> mode
  | None -> if auth.openai_api_key <> None then A.Api_key else A.Chatgpt

type revoke_token_kind = Revoke_access | Revoke_refresh

let revoke_token_kind_name = function
  | Revoke_access -> "access_token"
  | Revoke_refresh -> "refresh_token"

let managed_chatgpt_tokens auth =
  if revoke_resolved_mode auth = A.Chatgpt then auth.A.tokens else None

let revocable_token auth =
  match managed_chatgpt_tokens auth with
  | None -> None
  | Some tokens ->
      if tokens.refresh_token <> "" then
        Some (tokens.refresh_token, Revoke_refresh)
      else if tokens.access_token <> "" then
        Some (tokens.access_token, Revoke_access)
      else None

let collect_logout_grant grants auth =
  match revocable_token auth with
  | None -> grants
  | Some token ->
      if List.exists (fun g -> revocable_token g = Some token) grants then
        grants
      else grants @ [ auth ]

(* ---------- strict AuthDotJson serde ---------- *)

let fields_of = function J.Obj fields -> Some fields | _ -> None

let duplicate_field fields names =
  List.find_opt
    (fun name ->
      List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
    names

let opt_string_field fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error ("invalid type for field `" ^ name ^ "`")

let req_string_field fields name =
  match List.assoc_opt name fields with
  | Some (J.Str s) -> Ok s
  | Some _ -> Error ("invalid type for field `" ^ name ^ "`")
  | None -> Error ("missing field `" ^ name ^ "`")

let parse_token_data j =
  match fields_of j with
  | None -> Error "invalid type: expected struct TokenData"
  | Some fields -> (
      match
        duplicate_field fields
          [ "id_token"; "access_token"; "refresh_token"; "account_id" ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None ->
          let* id_jwt = req_string_field fields "id_token" in
          let* access_token = req_string_field fields "access_token" in
          let* refresh_token = req_string_field fields "refresh_token" in
          let* account_id =
            match List.assoc_opt "account_id" fields with
            | None -> Error "missing field `account_id`"
            | Some J.Null -> Ok None
            | Some (J.Str s) -> Ok (Some s)
            | Some _ -> Error "invalid type for field `account_id`"
          in
          let* login_owner_id = opt_string_field fields "login_owner_id" in
          let* oauth_provenance =
            match List.assoc_opt "oauth_provenance" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Obj pf) ->
                let* issuer = req_string_field pf "issuer" in
                let* client_id = req_string_field pf "client_id" in
                Ok (Some { A.issuer; client_id })
            | Some _ -> Error "invalid type for field `oauth_provenance`"
          in
          match A.parse_chatgpt_jwt_claims id_jwt with
          | Error e -> Error e
          | Ok id_token ->
              Ok
                {
                  A.id_token;
                  access_token;
                  refresh_token;
                  oauth_provenance;
                  login_owner_id;
                  account_id;
                })

(* AgentIdentityStorage untagged: Jwt string, else Record with
   every field typed (email default/empty-filtered, task_id
   optional).  The raw JSON is preserved for round-trip. *)
let valid_agent_identity j =
  match j with
  | J.Str _ -> true
  | J.Obj fields ->
      let req name =
        match List.assoc_opt name fields with
        | Some (J.Str _) -> true
        | _ -> false
      in
      req "agent_runtime_id" && req "agent_private_key" && req "account_id"
      && req "chatgpt_user_id" && req "plan_type"
      && (match List.assoc_opt "chatgpt_account_is_fedramp" fields with
         | Some (J.Bool _) -> true
         | _ -> false)
      && (match List.assoc_opt "email" fields with
         | None | Some J.Null | Some (J.Str _) -> true
         | _ -> false)
      && (match List.assoc_opt "task_id" fields with
         | None | Some J.Null | Some (J.Str _) -> true
         | _ -> false)
  | _ -> false

let agent_identity_has_auth_material j =
  match j with
  | J.Str jwt -> U.trim jwt <> ""
  | J.Obj fields ->
      let non_empty name =
        match List.assoc_opt name fields with
        | Some (J.Str s) -> U.trim s <> ""
        | _ -> false
      in
      non_empty "agent_runtime_id" && non_empty "agent_private_key"
  | _ -> false

let parse_auth_dot_json j =
  match fields_of j with
  | None -> Error "invalid type: expected struct AuthDotJson"
  | Some fields -> (
      match
        duplicate_field fields
          [
            "auth_mode";
            "OPENAI_API_KEY";
            "tokens";
            "last_refresh";
            "agent_identity";
            "personal_access_token";
            "bedrock_api_key";
            "bedrock_access_keys";
          ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None ->
          let* openai_api_key =
            match List.assoc_opt "OPENAI_API_KEY" fields with
            | None -> Error "missing field `OPENAI_API_KEY`"
            | Some J.Null -> Ok None
            | Some (J.Str s) -> Ok (Some s)
            | Some _ -> Error "invalid type for field `OPENAI_API_KEY`"
          in
          let* auth_mode =
            match List.assoc_opt "auth_mode" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Str s) -> (
                match A.auth_mode_of_string s with
                | Some mode -> Ok (Some mode)
                | None -> Error "unknown variant for field `auth_mode`")
            | Some _ -> Error "invalid type for field `auth_mode`"
          in
          let* tokens =
            match List.assoc_opt "tokens" fields with
            | None | Some J.Null -> Ok None
            | Some t -> (
                match parse_token_data t with
                | Ok t -> Ok (Some t)
                | Error e -> Error e)
          in
          let* last_refresh =
            match List.assoc_opt "last_refresh" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Str s) -> (
                match U.epoch_of_rfc3339 s with
                | Some ts -> Ok (Some ts)
                | None -> Error "invalid RFC 3339 timestamp")
            | Some _ -> Error "invalid type for field `last_refresh`"
          in
          let* agent_identity =
            match List.assoc_opt "agent_identity" fields with
            | None | Some J.Null -> Ok None
            | Some v ->
                if valid_agent_identity v then Ok (Some v)
                else Error "data did not match any variant of untagged enum"
          in
          let* personal_access_token =
            opt_string_field fields "personal_access_token"
          in
          let* bedrock_api_key =
            match List.assoc_opt "bedrock_api_key" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Obj bf) ->
                let* api_key = req_string_field bf "api_key" in
                let* region = req_string_field bf "region" in
                Ok (Some { A.api_key; region })
            | Some _ -> Error "invalid type for field `bedrock_api_key`"
          in
          let* bedrock_access_keys =
            match List.assoc_opt "bedrock_access_keys" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Obj bf) ->
                let* access_key_id = req_string_field bf "access_key_id" in
                let* secret_access_key =
                  req_string_field bf "secret_access_key"
                in
                let* session_token = opt_string_field bf "session_token" in
                Ok
                  (Some { A.access_key_id; secret_access_key; session_token })
            | Some _ -> Error "invalid type for field `bedrock_access_keys`"
          in
          Ok
            {
              A.auth_mode;
              openai_api_key;
              tokens;
              last_refresh;
              agent_identity;
              personal_access_token;
              bedrock_api_key;
              bedrock_access_keys;
            })

(* serde_json error redaction: data errors keep only the bounded
   classification; syntax errors keep their message. *)
let deserialize_auth context body =
  match J.of_string body with
  | Error msg ->
      Error (invalid_json_error context ("invalid credential JSON: " ^ msg))
  | Ok j -> (
      match parse_auth_dot_json j with
      | Ok auth -> Ok auth
      | Error detail ->
          Error
            (invalid_json_error context
               ("invalid credential JSON (Data: " ^ detail ^ ")")))

let auth_equal a b =
  J.to_string (A.auth_dot_json_to_json a)
  = J.to_string (A.auth_dot_json_to_json b)

let token_equal a b =
  J.to_string (A.token_data_to_json a) = J.to_string (A.token_data_to_json b)

(* ---------- saved_sessions.rs: AuthDocument ---------- *)

type saved_workspace = {
  ws_account_id : string;
  ws_name : string option;
  ws_image_url : string option;
  ws_kind : string option;
  ws_is_deactivated : bool;
  ws_is_fedramp_compliant : bool;
  ws_can_access_with_session : bool option;
}

type saved_session_metadata = {
  last_used_at : float;
  workspaces : saved_workspace list;
}

type saved_login = {
  login_auth : A.auth_dot_json;
  login_session : saved_session_metadata option;
  login_extra : (string * J.t) list; (* BTreeMap: sorted by key *)
}

type auth_document = {
  active : saved_login;
  other_sessions : saved_login list;
}

let sort_extra extra =
  List.sort (fun (a, _) (b, _) -> String.compare a b) extra

let saved_login_new auth =
  { login_auth = auth; login_session = None; login_extra = [] }

let document_single auth =
  { active = saved_login_new auth; other_sessions = [] }

let missing_login =
  io_error "NotFound" "This account is no longer signed in"

let login_user auth =
  match auth.A.tokens with
  | Some tokens -> tokens.id_token.chatgpt_user_id
  | None -> None

let managed_session_id (tokens : A.token_data) =
  match tokens.id_token.chatgpt_user_id with
  | Some user when user <> "" ->
      Some
        (match tokens.login_owner_id with
        | Some owner when owner <> "" -> owner
        | _ -> user)
  | _ -> None

let credential_id auth =
  if resolved_mode auth <> A.Chatgpt then None
  else
    match auth.A.tokens with
    | Some tokens -> managed_session_id tokens
    | None -> None

let saved_login_id login = credential_id login.login_auth

let saved_login_metadata login =
  match login.login_session with
  | Some metadata -> metadata
  | None ->
      {
        last_used_at =
          Option.value login.login_auth.last_refresh
            ~default:(Unix.gettimeofday ());
        workspaces = [];
      }

let saved_login_mark_used login =
  let metadata = saved_login_metadata login in
  {
    login with
    login_session =
      Some { metadata with last_used_at = Unix.gettimeofday () };
  }

let document_logins doc = doc.active :: doc.other_sessions

let document_login doc id =
  match List.find_opt (fun l -> saved_login_id l = Some id) (document_logins doc) with
  | Some login -> Ok login
  | None -> Error missing_login

let document_check_source doc id =
  if saved_login_id doc.active = Some id then Ok ()
  else Error (io_error "Interrupted" "The active account changed")

let two_accounts_message = "Log out of one of your two accounts to add another"

let document_install doc auth =
  match login_user auth with
  | None -> Error missing_login
  | Some user ->
      if login_user doc.active.login_auth = Some user then
        Ok
          {
            doc with
            active = saved_login_mark_used (saved_login_new auth);
          }
      else
        (* swap the matching inactive login into the active slot,
           then replace it with the fresh grant *)
        let rec split before = function
          | [] -> None
          | login :: rest ->
              if login_user login.login_auth = Some user then
                Some (List.rev before, login, rest)
              else split (login :: before) rest
        in
        (match split [] doc.other_sessions with
        | None -> Error (other_error two_accounts_message)
        | Some (before, _matched, rest) ->
            Ok
              {
                active = saved_login_mark_used (saved_login_new auth);
                other_sessions = before @ (doc.active :: rest);
              })

let document_can_add doc =
  if doc.other_sessions <> [] then
    Error (io_error "InvalidInput" two_accounts_message)
  else Ok ()

let document_add doc auth workspaces =
  let* () = document_can_add doc in
  let new_login = saved_login_new auth in
  match saved_login_id new_login with
  | None -> Error missing_login
  | Some id ->
      if
        saved_login_id doc.active = Some id
        || login_user doc.active.login_auth = login_user auth
      then
        Error (io_error "AlreadyExists" "This account is already signed in")
      else
        Ok
          {
            active =
              {
                doc.active with
                login_session = Some (saved_login_metadata doc.active);
              };
            other_sessions =
              doc.other_sessions
              @ [
                  {
                    new_login with
                    login_session =
                      Some
                        {
                          last_used_at = Unix.gettimeofday ();
                          workspaces;
                        };
                  };
                ];
          }

let replace_grant document expected updated =
  match document with
  | Some doc when auth_equal doc.active.login_auth expected ->
      Ok
        (Some
           {
             doc with
             active = { doc.active with login_auth = updated };
           })
  | _ -> Error (other_error "Credentials changed before refresh commit.")

(* document serde: root auth flatten + session/other_sessions;
   non-ChatGPT roots never interpret session fields. *)
let workspace_to_json ws =
  let fields =
    [
      ("account_id", J.str ws.ws_account_id);
      ( "name",
        match ws.ws_name with Some n -> J.str n | None -> J.Null );
    ]
  in
  let fields =
    match ws.ws_image_url with
    | Some v -> fields @ [ ("image_url", J.str v) ]
    | None -> fields
  in
  let fields =
    match ws.ws_kind with
    | Some v -> fields @ [ ("kind", J.str v) ]
    | None -> fields
  in
  let fields =
    if ws.ws_is_deactivated then fields @ [ ("is_deactivated", J.bool true) ]
    else fields
  in
  let fields =
    if ws.ws_is_fedramp_compliant then
      fields @ [ ("is_fedramp_compliant_workspace", J.bool true) ]
    else fields
  in
  let fields =
    match ws.ws_can_access_with_session with
    | Some v -> fields @ [ ("can_access_with_session", J.bool v) ]
    | None -> fields
  in
  J.obj fields

let workspace_of_json j =
  match fields_of j with
  | None -> Error "invalid type: expected struct SavedWorkspace"
  | Some fields ->
      let* account_id = req_string_field fields "account_id" in
      let* name =
        match List.assoc_opt "name" fields with
        | None -> Error "missing field `name`"
        | Some J.Null -> Ok None
        | Some (J.Str s) -> Ok (Some s)
        | Some _ -> Error "invalid type for field `name`"
      in
      let* image_url = opt_string_field fields "image_url" in
      let* kind = opt_string_field fields "kind" in
      let bool_field name =
        match List.assoc_opt name fields with
        | None -> Ok false
        | Some (J.Bool b) -> Ok b
        | Some _ -> Error ("invalid type for field `" ^ name ^ "`")
      in
      let* is_deactivated = bool_field "is_deactivated" in
      let* is_fedramp = bool_field "is_fedramp_compliant_workspace" in
      let* can_access =
        match List.assoc_opt "can_access_with_session" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Bool b) -> Ok (Some b)
        | Some _ -> Error "invalid type for field `can_access_with_session`"
      in
      Ok
        {
          ws_account_id = account_id;
          ws_name = name;
          ws_image_url = image_url;
          ws_kind = kind;
          ws_is_deactivated = is_deactivated;
          ws_is_fedramp_compliant = is_fedramp;
          ws_can_access_with_session = can_access;
        }

let metadata_to_json metadata =
  let fields =
    [ ("last_used_at", J.str (U.rfc3339_of_epoch metadata.last_used_at)) ]
  in
  let fields =
    if metadata.workspaces = [] then fields
    else
      fields
      @ [ ("workspaces", J.arr (List.map workspace_to_json metadata.workspaces)) ]
  in
  J.obj fields

let metadata_of_json j =
  match fields_of j with
  | None -> Error "invalid type: expected struct SavedSessionMetadata"
  | Some fields ->
      let* last_used_at =
        match List.assoc_opt "last_used_at" fields with
        | Some (J.Str s) -> (
            match U.epoch_of_rfc3339 s with
            | Some ts -> Ok ts
            | None -> Error "invalid RFC 3339 timestamp")
        | Some _ -> Error "invalid type for field `last_used_at`"
        | None -> Error "missing field `last_used_at`"
      in
      let* workspaces =
        match List.assoc_opt "workspaces" fields with
        | None -> Ok []
        | Some (J.Arr xs) ->
            List.fold_right
              (fun x acc ->
                match (workspace_of_json x, acc) with
                | Ok w, Ok ws -> Ok (w :: ws)
                | Error e, _ -> Error e
                | _, Error e -> Error e)
              xs (Ok [])
        | Some _ -> Error "invalid type for field `workspaces`"
      in
      Ok { last_used_at; workspaces }

let saved_login_to_json login =
  let auth_fields =
    match A.auth_dot_json_to_json login.login_auth with
    | J.Obj fields -> fields
    | _ -> []
  in
  let fields = auth_fields in
  let fields =
    match login.login_session with
    | Some metadata -> fields @ [ ("session", metadata_to_json metadata) ]
    | None -> fields
  in
  J.obj (fields @ sort_extra login.login_extra)

let document_to_json doc =
  let active_fields =
    match saved_login_to_json doc.active with
    | J.Obj fields -> fields
    | _ -> []
  in
  let fields =
    if doc.other_sessions = [] then active_fields
    else
      active_fields
      @ [
          ( "other_sessions",
            J.arr (List.map saved_login_to_json doc.other_sessions) );
        ]
  in
  J.obj fields

let auth_field_names =
  [
    "auth_mode";
    "OPENAI_API_KEY";
    "tokens";
    "last_refresh";
    "agent_identity";
    "personal_access_token";
    "bedrock_api_key";
    "bedrock_access_keys";
  ]

let saved_login_of_json j =
  let* auth = parse_auth_dot_json j in
  match fields_of j with
  | None -> Error "invalid type: expected struct SavedLogin"
  | Some fields ->
      let* session =
        match List.assoc_opt "session" fields with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match metadata_of_json v with
            | Ok m -> Ok (Some m)
            | Error e -> Error e)
      in
      let extra =
        List.filter
          (fun (k, _) -> k <> "session" && not (List.mem k auth_field_names))
          fields
      in
      Ok { login_auth = auth; login_session = session; login_extra = sort_extra extra }

let parse_document j =
  let* auth = parse_auth_dot_json j in
  if resolved_mode auth <> A.Chatgpt then Ok (document_single auth)
  else
    match fields_of j with
    | None -> Error "invalid type: expected struct AuthDocument"
    | Some fields ->
        let* active = saved_login_of_json j in
        let* other_sessions =
          match List.assoc_opt "other_sessions" fields with
          | None -> Ok []
          | Some (J.Arr xs) ->
              List.fold_right
                (fun x acc ->
                  match (saved_login_of_json x, acc) with
                  | Ok l, Ok ls -> Ok (l :: ls)
                  | Error e, _ -> Error e
                  | _, Error e -> Error e)
                xs (Ok [])
          | Some _ -> Error "invalid type for field `other_sessions`"
        in
        (* session/other_sessions are not extra fields *)
        let active =
          {
            active with
            login_extra =
              List.filter
                (fun (k, _) -> k <> "other_sessions")
                active.login_extra;
          }
        in
        Ok { active; other_sessions }

let deserialize_document context body =
  match J.of_string body with
  | Error msg ->
      Error (invalid_json_error context ("invalid credential JSON: " ^ msg))
  | Ok j -> (
      match parse_document j with
      | Ok doc -> Ok doc
      | Error detail ->
          Error
            (invalid_json_error context
               ("invalid credential JSON (Data: " ^ detail ^ ")")))

(* ---------- storage_file.rs ---------- *)

let get_auth_file codex_home = Filename.concat codex_home "auth.json"

let delete_file_if_exists codex_home =
  let auth_file = get_auth_file codex_home in
  try
    Unix.unlink auth_file;
    Ok true
  with Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
  | Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))

let resolve_auth_file path =
  let rec go remaining path =
    if remaining = 0 then
      Error (io_error "InvalidInput" "too many credential symlinks")
    else
      match Unix.lstat path with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok path
      | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
      | stats ->
          if stats.Unix.st_kind = Unix.S_LNK then
            match Unix.readlink path with
            | exception Unix.Unix_error (e, f, a) ->
                Error (of_unix_error (e, f, a))
            | target ->
                let next =
                  if Filename.is_relative target then
                    Filename.concat (Filename.dirname path) target
                  else target
                in
                go (remaining - 1) next
          else Ok path
  in
  go 40 path

let check_replaceable path =
  match Unix.stat path with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
  | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
  | stats ->
      if stats.Unix.st_perm land 0o222 = 0 then
        Error (io_error "PermissionDenied" "credential file is read-only")
      else if stats.Unix.st_nlink > 1 && stats.Unix.st_kind = Unix.S_REG then
        Error
          (io_error "Unsupported"
             "atomic credential replacement does not support hard-linked \
              files")
      else
        match Unix.openfile path [ Unix.O_WRONLY ] 0 with
        | exception Unix.Unix_error (e, f, a) ->
            Error (of_unix_error (e, f, a))
        | fd ->
            Unix.close fd;
            Ok ()

(* tempfile in the destination directory, prefix ".auth-", 0600 *)
let replacement path =
  let dir = Filename.dirname path in
  let rec attempt n =
    if n = 0 then Error (other_error "could not create credential temp file")
    else
      let name =
        Filename.concat dir
          (".auth-" ^ U.base64url_encode (U.random_bytes 6))
      in
      match
        Unix.openfile name
          [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
          0o600
      with
      | fd -> Ok (fd, name)
      | exception Unix.Unix_error (Unix.EEXIST, _, _) -> attempt (n - 1)
      | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
  in
  attempt 16

let write_all fd body =
  let rec go off =
    if off >= String.length body then Ok ()
    else
      match Unix.write_substring fd body off (String.length body - off) with
      | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
      | written -> go (off + written)
  in
  go 0

let mkdir_all dir =
  let rec go path =
    if path = "" || path = "." || path = "/" then Ok ()
    else if Sys.file_exists path then
      if Sys.is_directory path then Ok ()
      else Error (io_error "AlreadyExists" (path ^ " is not a directory"))
    else
      let* () = go (Filename.dirname path) in
      match Unix.mkdir path 0o777 with
      | exception Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
      | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
      | () -> Ok ()
  in
  go dir

(* ---------- telemetry sink (storage_telemetry.rs) ---------- *)

let telemetry_sink : (string -> unit) ref = ref (fun _ -> ())

let set_telemetry_sink sink = telemetry_sink := sink

let record_telemetry event = !telemetry_sink event

let store_name = function
  | M.File -> "file"
  | M.Keyring -> "keyring"
  | M.Auto -> "auto"
  | M.Ephemeral -> "ephemeral"

let keyring_store_name = function
  | M.Direct -> "direct_keyring"
  | M.Secrets -> "secrets"

(* ---------- keyring store seam ---------- *)

type keyring_store = {
  ks_load :
    service:string ->
    account:string ->
    (string option, K.credential_store_error) result;
  ks_save :
    service:string ->
    account:string ->
    value:string ->
    (unit, K.credential_store_error) result;
  ks_delete :
    service:string -> account:string -> (bool, K.credential_store_error) result;
}

let default_keyring_store =
  {
    ks_load = K.Secret_service_store.load;
    ks_save = K.Secret_service_store.save;
    ks_delete = K.Secret_service_store.delete;
  }

let memory_keyring_store () =
  let table = Hashtbl.create 16 in
  {
    ks_load =
      (fun ~service ~account -> Ok (Hashtbl.find_opt table (service, account)));
    ks_save =
      (fun ~service ~account ~value ->
        Hashtbl.replace table (service, account) value;
        Ok ());
    ks_delete =
      (fun ~service ~account ->
        let existed = Hashtbl.mem table (service, account) in
        Hashtbl.remove table (service, account);
        Ok existed);
  }

let keyring_service = "Codex Auth"
let codex_auth_secret_name = "CODEX_AUTH"

let compute_store_key = K.compute_store_key

(* ---------- backends ---------- *)

type backend_kind =
  | B_file
  | B_direct_keyring
  | B_secrets_keyring
  | B_auto of backend
  | B_ephemeral

and backend = {
  b_home : string;
  b_mode : M.auth_credentials_store_mode;
  b_keyring_kind : M.auth_keyring_backend_kind;
  b_store : keyring_store;
  b_secrets : S.backend option;
  b_observed : bool;
  b_kind : backend_kind;
}

let persistent_home backend =
  match backend.b_kind with B_ephemeral -> None | _ -> Some backend.b_home

(* in-process commit mutex, never held across network requests *)
let auth_storage_commit_mutex = Mutex.create ()

let auth_storage_commit_guard () =
  Mutex.lock auth_storage_commit_mutex;
  fun () -> Mutex.unlock auth_storage_commit_mutex

let lock_for_write backend =
  let release_mutex = auth_storage_commit_guard () in
  match persistent_home backend with
  | None -> Ok release_mutex
  | Some home -> (
      match mkdir_all home with
      | Error e ->
          release_mutex ();
          Error e
      | Ok () -> (
          let lock_path = Filename.concat home "auth.lock" in
          match
            Unix.openfile lock_path
              [ Unix.O_RDWR; Unix.O_CREAT ]
              0o600
          with
          | exception Unix.Unix_error (e, f, a) ->
              release_mutex ();
              Error (of_unix_error (e, f, a))
          | fd -> (
              match Unix.lockf fd Unix.F_LOCK 0 with
              | exception Unix.Unix_error (e, f, a) ->
                  Unix.close fd;
                  release_mutex ();
                  Error (of_unix_error (e, f, a))
              | () ->
                  Ok
                    (fun () ->
                      (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
                      Unix.close fd;
                      release_mutex ()))))

let with_lock_for_write backend f =
  match lock_for_write backend with
  | Error e -> Error e
  | Ok release ->
      let result = try f () with exn -> release (); raise exn in
      release ();
      result

(* remove_record: grants only after this store's deletion
   succeeds; decode separately so damaged session metadata
   cannot prevent revocation. *)
let remove_record grants read delete =
  match grants with
  | None -> delete ()
  | Some grants_ref ->
      let record =
        match read () with
        | Ok value -> value
        | Error _ ->
            record_telemetry "warn:could_not_read_stored_grants";
            None
      in
      let* removed = delete () in
      if removed then (
        match record with
        | Some (J.Obj fields) ->
            let others = List.assoc_opt "other_sessions" fields in
            let root_fields =
              List.filter (fun (k, _) -> k <> "other_sessions") fields
            in
            let stop =
              match parse_auth_dot_json (J.obj root_fields) with
              | Ok auth ->
                  if resolved_mode auth <> A.Chatgpt then true
                  else begin
                    grants_ref := collect_logout_grant !grants_ref auth;
                    false
                  end
              | Error _ -> false
            in
            if not stop then
              (match others with
              | Some (J.Arr logins) ->
                  List.iter
                    (fun login ->
                      match parse_auth_dot_json login with
                      | Ok auth ->
                          grants_ref := collect_logout_grant !grants_ref auth
                      | Error _ -> ())
                    logins
              | _ -> ())
        | _ -> ());
      Ok removed

(* --- FileAuthStorage --- *)

let file_read_record auth_file =
  match Unix.openfile auth_file [ Unix.O_RDONLY ] 0 with
  | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
  | fd ->
      let buf = Buffer.create 4096 in
      let chunk = Bytes.create 8192 in
      let rec drain () =
        match Unix.read fd chunk 0 (Bytes.length chunk) with
        | 0 -> Ok (Buffer.contents buf)
        | n ->
            Buffer.add_subbytes buf chunk 0 n;
            drain ()
        | exception Unix.Unix_error (e, f, a) ->
            Error (of_unix_error (e, f, a))
      in
      let result = drain () in
      Unix.close fd;
      result

let file_read backend parse context =
  let auth_file = get_auth_file backend.b_home in
  match file_read_record auth_file with
  | Error e when e.kind = "NotFound" -> Ok None
  | Error e -> Error e
  | Ok body -> (
      match parse context body with
      | Ok value -> Ok (Some value)
      | Error e -> Error e)

let file_write backend json =
  let* auth_file = resolve_auth_file (get_auth_file backend.b_home) in
  let parent = Filename.dirname auth_file in
  let* () = mkdir_all parent in
  let body = J.to_string_pretty json in
  let* () = check_replaceable auth_file in
  let* fd, tmp = replacement auth_file in
  let result =
    let* () = write_all fd body in
    match Unix.fsync fd with
    | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
    | () -> Ok ()
  in
  Unix.close fd;
  match result with
  | Error e ->
      (try Unix.unlink tmp with _ -> ());
      Error e
  | Ok () -> (
      match Unix.rename tmp auth_file with
      | exception Unix.Unix_error (e, f, a) ->
          (try Unix.unlink tmp with _ -> ());
          Error (of_unix_error (e, f, a))
      | () -> Ok ())

(* --- DirectKeyringAuthStorage --- *)

let keyring_error context error =
  let kind =
    match K.classify error with
    | K.Would_block -> "WouldBlock"
    | K.Not_connected -> "NotConnected"
    | K.Other_kind -> "Other"
  in
  {
    kind;
    message = context ^ ": " ^ K.credential_store_error_to_string error;
    invalid_json = false;
    stage = None;
    reason = K.failure_reason error;
  }

let load_from_keyring backend key parse context =
  match backend.b_store.ks_load ~service:keyring_service ~account:key with
  | Error e -> Error (keyring_error "failed to load CLI auth from keyring" e)
  | Ok None -> Ok None
  | Ok (Some serialized) -> (
      match parse context serialized with
      | Ok value -> Ok (Some value)
      | Error e -> Error e)

let save_to_keyring backend key value =
  match backend.b_store.ks_save ~service:keyring_service ~account:key ~value with
  | Ok () -> Ok ()
  | Error e ->
      let error =
        keyring_error "failed to write OAuth tokens to keyring" e
      in
      if backend.b_mode = M.Keyring then
        record_telemetry ("warn:" ^ error.message);
      Error error

let cleanup_fallback_file backend kind =
  let result = delete_file_if_exists backend.b_home in
  record_telemetry
    (Printf.sprintf "cleanup:%s:file:%s" (keyring_store_name kind)
       (match result with Ok _ -> "ok" | Error _ -> "error"));
  match result with
  | Ok _ -> ()
  | Error e ->
      record_telemetry
        ("warn:failed to remove CLI auth fallback file: " ^ e.message)

let direct_read backend parse context =
  load_from_keyring backend (compute_store_key backend.b_home) parse context

let direct_write backend json =
  let key = compute_store_key backend.b_home in
  let* () = save_to_keyring backend key (J.to_string json) in
  cleanup_fallback_file backend M.Direct;
  Ok ()

(* --- SecretsKeyringAuthStorage --- *)

let secrets_backend backend =
  match backend.b_secrets with
  | Some secrets -> secrets
  | None ->
      let store = backend.b_store in
      S.make_backend ~codex_home:backend.b_home ~namespace:S.Codex_auth_ns
        ~load_key:(fun ~service ~account ->
          match store.ks_load ~service ~account with
          | Ok v -> Ok v
          | Error e -> Error (K.credential_store_error_to_string e))
        ~save_key:(fun ~service ~account ~value ->
          match store.ks_save ~service ~account ~value with
          | Ok () -> Ok ()
          | Error e -> Error (K.credential_store_error_to_string e))

let secrets_error context (error : S.local_error) =
  {
    kind = "Other";
    message = context ^ ": " ^ error.message;
    invalid_json = false;
    stage = Some error.stage;
    reason = error.decrypt_reason;
  }

let secrets_read backend parse context =
  match
    S.get (secrets_backend backend) Codex_backend.Global
      codex_auth_secret_name
  with
  | Error e ->
      Error
        (secrets_error "failed to load CLI auth from encrypted auth storage" e)
  | Ok None -> Ok None
  | Ok (Some serialized) -> (
      match parse context serialized with
      | Ok value -> Ok (Some value)
      | Error e -> Error e)

let secrets_write backend json =
  match
    S.set (secrets_backend backend) Codex_backend.Global
      codex_auth_secret_name (J.to_string json)
  with
  | Error e ->
      let error =
        secrets_error "failed to write OAuth tokens to encrypted auth storage" e
      in
      if backend.b_mode = M.Keyring then
        record_telemetry ("warn:" ^ error.message);
      Error error
  | Ok () ->
      cleanup_fallback_file backend M.Secrets;
      Ok ()

(* --- EphemeralAuthStorage: global home-keyed map --- *)

let ephemeral_store : (string, A.auth_dot_json) Hashtbl.t = Hashtbl.create 16
let ephemeral_mutex = Mutex.create ()

let ephemeral_with_store backend f =
  let key = compute_store_key backend.b_home in
  Mutex.lock ephemeral_mutex;
  let result = try f ephemeral_store key with exn -> Mutex.unlock ephemeral_mutex; raise exn in
  Mutex.unlock ephemeral_mutex;
  result

(* ---------- AuthStorageBackend dispatch + trait defaults ---------- *)

let observed backend operation result =
  if backend.b_observed then
    record_telemetry
      (Printf.sprintf "%s:%s:%s" operation
         (match backend.b_mode with
         | M.File -> "file"
         | M.Ephemeral -> "ephemeral"
         | M.Keyring | M.Auto -> keyring_store_name backend.b_keyring_kind)
         (match result with Ok _ -> "ok" | Error _ -> "error"));
  result

let rec backend_load backend =
  observed backend "load"
    (match backend.b_kind with
    | B_file ->
        file_read backend deserialize_auth
          "failed to deserialize CLI auth from file"
    | B_direct_keyring ->
        direct_read backend deserialize_auth
          "failed to deserialize CLI auth from keyring"
    | B_secrets_keyring ->
        secrets_read backend deserialize_auth
          "failed to deserialize CLI auth from encrypted auth storage"
    | B_ephemeral ->
        ephemeral_with_store backend (fun store key ->
            Ok (Hashtbl.find_opt store key))
    | B_auto _ -> backend_load_active backend false)

and backend_load_document backend =
  match backend.b_kind with
  | B_file ->
      file_read backend deserialize_document
        "failed to deserialize CLI auth from file"
  | B_direct_keyring ->
      direct_read backend deserialize_document
        "failed to deserialize CLI auth from keyring"
  | B_secrets_keyring ->
      secrets_read backend deserialize_document
        "failed to deserialize CLI auth from encrypted auth storage"
  | B_ephemeral ->
      let* auth = backend_load backend in
      Ok (Option.map document_single auth)
  | B_auto keyring -> (
      match backend_load_document keyring with
      | Ok (Some doc) -> Ok (Some doc)
      | Ok None -> backend_load_document (file_backend_of backend)
      | Error e -> Error e)

and file_backend_of backend =
  { backend with b_kind = B_file; b_mode = M.File; b_observed = false }

and backend_load_active backend enabled =
  match backend.b_kind with
  | B_auto keyring -> (
      let result = backend_load_active keyring enabled in
      record_telemetry
        (Printf.sprintf "load:auto:%s:%s"
           (keyring_store_name backend.b_keyring_kind)
           (match result with
           | Ok (Some _) -> "hit"
           | Ok None -> "miss"
           | Error _ -> "error"));
      match result with
      | Ok (Some auth) -> Ok (Some auth)
      | Ok None -> backend_load_active (file_backend_of backend) enabled
      | Error e ->
          record_telemetry
            ("warn:failed to load CLI auth from keyring, falling back to \
              file storage: " ^ e.message);
          backend_load_active (file_backend_of backend) enabled)
  | _ ->
      if enabled then
        let* doc = backend_load_document backend in
        Ok (Option.map (fun doc -> doc.active.login_auth) doc)
      else backend_load backend

let backend_load_account_grant backend =
  match backend.b_kind with
  | B_auto keyring -> (
      (* an unavailable keyring cannot authorize an older fallback *)
      match backend_load keyring with
      | Ok (Some auth) -> Ok (Some auth)
      | Ok None -> backend_load (file_backend_of backend)
      | Error e -> Error e)
  | _ -> backend_load backend

let backend_load_sessions backend enabled =
  if enabled then backend_load_document backend
  else
    let* auth = backend_load_account_grant backend in
    Ok (Option.map document_single auth)

let rec backend_save backend auth =
  observed backend "save"
    (match backend.b_kind with
    | B_file -> file_write backend (A.auth_dot_json_to_json auth)
    | B_direct_keyring -> direct_write backend (A.auth_dot_json_to_json auth)
    | B_secrets_keyring -> secrets_write backend (A.auth_dot_json_to_json auth)
    | B_ephemeral ->
        ephemeral_with_store backend (fun store key ->
            Hashtbl.replace store key auth;
            Ok ())
    | B_auto keyring -> (
        match backend_save keyring auth with
        | Ok () ->
            record_telemetry
              (Printf.sprintf "save:auto:%s:ok"
                 (keyring_store_name backend.b_keyring_kind));
            Ok ()
        | Error e ->
            record_telemetry
              ("warn:failed to save auth to keyring, falling back to file \
                storage: " ^ e.message);
            let result = backend_save (file_backend_of backend) auth in
            record_telemetry
              (Printf.sprintf "save:auto:file:%s"
                 (match result with Ok () -> "ok" | Error _ -> "error"));
            result))

let rec auto_write_to_owner backend from_keyring document =
  let store =
    if from_keyring then keyring_store_name backend.b_keyring_kind
    else "file"
  in
  let result =
    if from_keyring then
      match backend.b_kind with
      | B_auto keyring -> backend_write_back keyring document
      | _ -> backend_write_back backend document
    else begin
      record_telemetry
        (Printf.sprintf "load:auto:%s:miss"
           (keyring_store_name backend.b_keyring_kind));
      backend_write_back (file_backend_of backend) document
    end
  in
  record_telemetry
    (Printf.sprintf "save:auto:%s:%s" store
       (match result with Ok () -> "ok" | Error _ -> "error"));
  result

and backend_write_back backend document =
  if document.other_sessions = [] then
    backend_save backend document.active.login_auth
  else backend_save_linked backend document

and backend_save_linked backend document =
  match backend.b_kind with
  | B_file -> file_write backend (document_to_json document)
  | B_direct_keyring -> direct_write backend (document_to_json document)
  | B_secrets_keyring -> secrets_write backend (document_to_json document)
  | B_ephemeral ->
      Error (other_error "Saved accounts require persistent storage")
  | B_auto keyring -> (
      match backend_load_document keyring with
      | Error e ->
          if not (is_invalid_json e) then
            record_telemetry
              (Printf.sprintf "save:auto:%s:read_error"
                 (keyring_store_name backend.b_keyring_kind));
          Error e
      | Ok doc ->
          auto_write_to_owner backend (doc <> None) document)

let backend_load_document_for_sign_in backend =
  match backend.b_kind with
  | B_auto keyring -> (
      match backend_load_document keyring with
      | Ok (Some doc) -> Ok (Some doc)
      | Ok None -> backend_load_document (file_backend_of backend)
      | Error e ->
          if not (is_invalid_json e) then
            record_telemetry
              (Printf.sprintf "save:auto:%s:read_error"
                 (keyring_store_name backend.b_keyring_kind));
          Error e)
  | _ -> backend_load_document backend

let rec backend_delete_for_logout backend grants =
  observed backend "delete"
    (match backend.b_kind with
    | B_file ->
        remove_record grants
          (fun () ->
            match file_read_record (get_auth_file backend.b_home) with
            | Error e when e.kind = "NotFound" -> Ok None
            | Error e -> Error e
            | Ok body -> (
                match J.of_string body with
                | Ok j -> Ok (Some j)
                | Error msg -> Error (other_error msg)))
          (fun () -> delete_file_if_exists backend.b_home)
    | B_direct_keyring ->
        let key = compute_store_key backend.b_home in
        let* keyring_removed =
          remove_record grants
            (fun () ->
              direct_read backend
                (fun _context body ->
                  match J.of_string body with
                  | Ok j -> Ok j
                  | Error msg -> Error (other_error msg))
                "")
            (fun () ->
              match
                backend.b_store.ks_delete ~service:keyring_service
                  ~account:key
              with
              | Ok removed -> Ok removed
              | Error e ->
                  Error (keyring_error "failed to delete auth from keyring" e))
        in
        let* file_removed =
          backend_delete_for_logout (file_backend_of backend) grants
        in
        Ok (keyring_removed || file_removed)
    | B_secrets_keyring ->
        let* keyring_removed =
          remove_record grants
            (fun () ->
              secrets_read backend
                (fun _context body ->
                  match J.of_string body with
                  | Ok j -> Ok j
                  | Error msg -> Error (other_error msg))
                "")
            (fun () ->
              match
                S.delete (secrets_backend backend) Codex_backend.Global
                  codex_auth_secret_name
              with
              | Ok removed -> Ok removed
              | Error e ->
                  Error
                    (secrets_error
                       "failed to delete auth from encrypted auth storage" e))
        in
        let direct = { backend with b_kind = B_direct_keyring } in
        let* direct_removed = backend_delete_for_logout direct grants in
        Ok (keyring_removed || direct_removed)
    | B_ephemeral ->
        ephemeral_with_store backend (fun store key ->
            match Hashtbl.find_opt store key with
            | None -> Ok false
            | Some auth ->
                Hashtbl.remove store key;
                (match grants with
                | Some grants_ref ->
                    grants_ref := collect_logout_grant !grants_ref auth
                | None -> ());
                Ok true)
    | B_auto keyring ->
        (* keyring storage deletes from disk as well *)
        let result = backend_delete_for_logout keyring grants in
        record_telemetry
          (Printf.sprintf "delete:auto:multiple:%s"
             (match result with Ok _ -> "ok" | Error _ -> "error"));
        result)

let backend_delete backend = backend_delete_for_logout backend None

let backend_edit_document backend edit =
  match backend.b_kind with
  | B_auto keyring -> (
      match backend_load_document keyring with
      | Error e ->
          record_telemetry
            (Printf.sprintf "save:auto:%s:read_error"
               (keyring_store_name backend.b_keyring_kind));
          Error e
      | Ok keyring_doc ->
          let from_keyring = keyring_doc <> None in
          let* document =
            if from_keyring then Ok keyring_doc
            else backend_load_document (file_backend_of backend)
          in
          let* document = edit document in
          (match document with
          | Some document -> auto_write_to_owner backend from_keyring document
          | None ->
              let* _ = backend_delete backend in
              Ok ()))
  | _ ->
      let* document = backend_load_document backend in
      let* document = edit document in
      (match document with
      | Some document -> backend_write_back backend document
      | None ->
          let* _ = backend_delete backend in
          Ok ())

let rec backend_compare_and_save backend expected auth preserve_sessions =
  match backend.b_kind with
  | B_auto keyring -> (
      match backend_load_sessions keyring preserve_sessions with
      | Error _ ->
          (* preserve refreshed fallback tokens without writing to a
             keyring whose current generation could not be read *)
          record_telemetry
            (Printf.sprintf "save:auto:%s:read_error"
               (keyring_store_name backend.b_keyring_kind));
          let result =
            backend_compare_and_save (file_backend_of backend) expected auth
              preserve_sessions
          in
          record_telemetry
            (Printf.sprintf "save:auto:file:%s"
               (match result with Ok () -> "ok" | Error _ -> "error"));
          result
      | Ok keyring_doc ->
          let from_keyring = keyring_doc <> None in
          let* current =
            if from_keyring then Ok keyring_doc
            else
              backend_load_sessions (file_backend_of backend)
                preserve_sessions
          in
          let* updated = replace_grant current expected auth in
          (match updated with
          | None -> Error missing_login
          | Some document ->
              if document.other_sessions = [] then backend_save backend auth
              else auto_write_to_owner backend from_keyring document))
  | _ ->
      if preserve_sessions then
        backend_edit_document backend (fun document ->
            replace_grant document expected auth)
      else
        let* current = backend_load_account_grant backend in
        match current with
        | Some current when auth_equal current expected ->
            backend_save backend auth
        | _ ->
            Error (other_error "Credentials changed before refresh commit.")

(* ---------- create_auth_storage ---------- *)

let create_keyring_auth_storage ~codex_home ~store ~kind ~mode =
  {
    b_home = codex_home;
    b_mode = mode;
    b_keyring_kind = kind;
    b_store = store;
    b_secrets = None;
    b_observed = false;
    b_kind =
      (match kind with
      | M.Direct -> B_direct_keyring
      | M.Secrets -> B_secrets_keyring);
  }

let observe_backend backend mode kind =
  (* Auto records both attempts together *)
  if mode = M.Auto then backend
  else { backend with b_observed = true; b_keyring_kind = kind }

(* ---------- storage_commit.rs: CommittedStorage ---------- *)

type saved_account_policy = {
  policy_decision : bool option ref;
  policy_pending_source : A.token_data ref option ref;
}

let saved_account_policy_default () =
  { policy_decision = ref None; policy_pending_source = ref None }

let policy_set_enabled policy enabled = policy.policy_decision := Some enabled
let policy_clear policy = policy.policy_decision := None
let policy_decision policy = !(policy.policy_decision)

type committed_storage = {
  cs_inner : backend;
  cs_home : string;
  cs_mode : M.auth_credentials_store_mode;
  cs_saved_accounts : saved_account_policy;
}

let wrap_committed inner home mode =
  {
    cs_inner = inner;
    cs_home = home;
    cs_mode = mode;
    cs_saved_accounts = saved_account_policy_default ();
  }

let create_auth_storage_with_store ~codex_home ~mode ~store ~kind =
  let backend =
    match mode with
    | M.File ->
        {
          b_home = codex_home;
          b_mode = mode;
          b_keyring_kind = kind;
          b_store = store;
          b_secrets = None;
          b_observed = false;
          b_kind = B_file;
        }
    | M.Keyring ->
        create_keyring_auth_storage ~codex_home ~store ~kind ~mode
    | M.Auto ->
        {
          b_home = codex_home;
          b_mode = mode;
          b_keyring_kind = kind;
          b_store = store;
          b_secrets = None;
          b_observed = false;
          b_kind =
            B_auto
              (create_keyring_auth_storage ~codex_home ~store ~kind
                 ~mode:M.Auto);
        }
    | M.Ephemeral ->
        {
          b_home = codex_home;
          b_mode = mode;
          b_keyring_kind = kind;
          b_store = store;
          b_secrets = None;
          b_observed = false;
          b_kind = B_ephemeral;
        }
  in
  wrap_committed (observe_backend backend mode kind) codex_home mode

let create_auth_storage ~codex_home ~mode ~kind =
  create_auth_storage_with_store ~codex_home ~mode
    ~store:default_keyring_store ~kind

let committed_saved_accounts_enabled storage =
  storage.cs_mode <> M.Ephemeral
  && policy_decision storage.cs_saved_accounts = Some true

(* sidecar auth.json.lock, never renamed/removed; 5s try-lock *)
let committed_lock storage =
  if storage.cs_mode = M.Ephemeral then Ok (fun () -> ())
  else
    let auth_file = get_auth_file storage.cs_home in
    let* resolved =
      match resolve_auth_file auth_file with
      | Ok path -> Ok path
      | Error _ when storage.cs_mode = M.Keyring -> Ok auth_file
      | Error e -> Error e
    in
    let lock_path =
      let base =
        if Filename.check_suffix resolved ".json" then
          Filename.chop_suffix resolved ".json"
        else resolved
      in
      base ^ ".json.lock"
    in
    let parent = Filename.dirname lock_path in
    let* () =
      if parent = "" then
        Error (other_error "credential lock has no parent")
      else mkdir_all parent
    in
    match Unix.openfile lock_path [ Unix.O_RDWR; Unix.O_CREAT ] 0o600 with
    | exception Unix.Unix_error (e, f, a) -> Error (of_unix_error (e, f, a))
    | fd ->
        let deadline = Unix.gettimeofday () +. 5.0 in
        let rec attempt () =
          match Unix.lockf fd Unix.F_TLOCK 0 with
          | () ->
              Ok
                (fun () ->
                  (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
                  Unix.close fd)
          | exception Unix.Unix_error ((Unix.EAGAIN | Unix.EACCES), _, _) ->
              if Unix.gettimeofday () < deadline then begin
                Thread.delay 0.01;
                attempt ()
              end
              else begin
                Unix.close fd;
                Error
                  (io_error "TimedOut" "credential commit lock timed out")
              end
          | exception Unix.Unix_error (e, f, a) ->
              Unix.close fd;
              Error (of_unix_error (e, f, a))
        in
        attempt ()

let with_committed_lock storage f =
  match committed_lock storage with
  | Error e -> Error e
  | Ok release ->
      let result = try f () with exn -> release (); raise exn in
      release ();
      result

let committed_lock_for_write storage = lock_for_write storage.cs_inner

let committed_track_browser_source storage source =
  let cell = ref source in
  storage.cs_saved_accounts.policy_pending_source := Some cell;
  cell

let committed_load storage =
  backend_load_active storage.cs_inner
    (committed_saved_accounts_enabled storage)

let committed_load_account_grant storage =
  backend_load_account_grant storage.cs_inner

let committed_sessions storage =
  backend_load_sessions storage.cs_inner
    (committed_saved_accounts_enabled storage)

let committed_inactive_grants_for_logout storage =
  let* doc = backend_load_document storage.cs_inner in
  Ok
    (match doc with
    | None -> []
    | Some doc -> List.map (fun l -> l.login_auth) doc.other_sessions)

let committed_safe_to_auto_logout storage =
  let document =
    match backend_load_document storage.cs_inner with
    | Ok doc -> Ok doc
    | Error _ -> backend_load_document storage.cs_inner
  in
  let* doc = document in
  Ok
    (match doc with
    | Some doc -> doc.other_sessions = []
    | None -> false)

let committed_save storage auth =
  with_committed_lock storage (fun () ->
      if
        resolved_mode auth <> A.Chatgpt
        || not (committed_saved_accounts_enabled storage)
      then backend_save storage.cs_inner auth
      else
        match backend_load_document_for_sign_in storage.cs_inner with
        | Ok (Some doc) when doc.other_sessions <> [] -> (
            match document_install doc auth with
            | Ok doc -> backend_save_linked storage.cs_inner doc
            | Error e -> Error e)
        | Ok _ -> backend_save storage.cs_inner auth
        | Error e when is_invalid_json e -> backend_save storage.cs_inner auth
        | Error e -> Error e)

let committed_edit_sessions storage edit =
  with_lock_for_write storage.cs_inner (fun () ->
      with_committed_lock storage (fun () ->
          if not (committed_saved_accounts_enabled storage) then
            Error (io_error "Unsupported" "Saved accounts are disabled")
          else backend_edit_document storage.cs_inner edit))

let committed_compare_and_save_locked storage expected auth =
  let preserve_sessions =
    resolved_mode expected = A.Chatgpt
    && resolved_mode auth = A.Chatgpt
    && storage.cs_mode <> M.Ephemeral
    && policy_decision storage.cs_saved_accounts <> Some false
  in
  let* () =
    backend_compare_and_save storage.cs_inner expected auth preserve_sessions
  in
  (match (expected.A.tokens, auth.A.tokens) with
  | Some previous, Some updated
    when previous.login_owner_id = None
         && previous.refresh_token <> updated.refresh_token -> (
      match !(storage.cs_saved_accounts.policy_pending_source) with
      | Some source when (!source).refresh_token = previous.refresh_token ->
          source := { !source with refresh_token = updated.refresh_token }
      | _ -> ())
  | _ -> ());
  Ok ()

let committed_compare_and_save storage expected auth =
  with_committed_lock storage (fun () ->
      committed_compare_and_save_locked storage expected auth)

let committed_rotate_grant storage matches rotate =
  with_lock_for_write storage.cs_inner (fun () ->
      with_committed_lock storage (fun () ->
          let changed =
            other_error "Account credentials changed during refresh."
          in
          let* original = committed_load storage in
          match original with
          | None -> Error changed
          | Some original ->
              if matches original then
                let* updated = rotate original in
                let* () =
                  committed_compare_and_save_locked storage original updated
                in
                Ok (updated, true)
              else
                let updated = ref None in
                let* () =
                  backend_edit_document storage.cs_inner (fun document ->
                      match document with
                      | None -> Error changed
                      | Some doc -> (
                          let rec find before = function
                            | [] -> Error changed
                            | login :: rest ->
                                if matches login.login_auth then
                                  match rotate login.login_auth with
                                  | Error e -> Error e
                                  | Ok rotated ->
                                      updated := Some rotated;
                                      Ok
                                        (Some
                                           {
                                             doc with
                                             other_sessions =
                                               List.rev before
                                               @ ({ login with login_auth = rotated }
                                                  :: rest);
                                           })
                                else find (login :: before) rest
                          in
                          find [] doc.other_sessions))
                in
                (match !updated with
                | Some auth -> Ok (auth, false)
                | None -> Error changed)))

let committed_delete storage =
  if storage.cs_mode = M.File && not (Sys.file_exists storage.cs_home) then
    Ok false
  else
    with_committed_lock storage (fun () -> backend_delete storage.cs_inner)

let committed_delete_for_logout storage grants =
  match grants with
  | None -> committed_delete storage
  | Some _ ->
      with_committed_lock storage (fun () ->
          backend_delete_for_logout storage.cs_inner grants)

(* ---------- change_state.rs revision types ---------- *)

type auth_change_state = {
  generation : int;
  owner_generation : int;
  source_generation : int;
  login_generation : int;
}

let auth_change_state_default =
  {
    generation = 0;
    owner_generation = 0;
    source_generation = 0;
    login_generation = 0;
  }

type request_auth_change = Unchanged | Credentials_changed | Owner_changed

let compare_for_request state ~expected_owner ~prepared =
  if state.owner_generation <> expected_owner then Owner_changed
  else if state.generation <> prepared.generation then Credentials_changed
  else Unchanged

let registry =
  [
    "delete_file_if_exists";
    "auth_storage_commit_guard";
    "lock_for_write";
    "load";
    "save";
    "load_document";
    "load_document_for_sign_in";
    "save_linked";
    "write_back";
    "edit_document";
    "compare_and_save";
    "delete_for_logout";
    "remove_record";
    "file_write";
    "compute_store_key";
    "load_from_keyring";
    "save_to_keyring";
    "direct_write";
    "secrets_write";
    "create_auth_storage";
    "create_auth_storage_with_store";
    "create_keyring_auth_storage";
    "resolve_auth_file";
    "invalid_json";
    "with_context";
    "is_invalid_json";
    "save_failure";
    "document_single";
    "document_install";
    "document_add";
    "document_login";
    "document_check_source";
    "saved_login_metadata";
    "credential_id";
    "replace_grant";
    "collect_logout_grant";
    "revocable_token";
    "resolved_mode";
    "committed_lock";
    "committed_save";
    "committed_edit_sessions";
    "rotate_grant";
    "committed_compare_and_save";
    "committed_delete";
    "inactive_grants_for_logout";
    "safe_to_auto_logout";
    "track_browser_source";
    "saved_accounts_enabled";
    "compare_for_request";
    "observe";
  ]

let registry_count = List.length registry
