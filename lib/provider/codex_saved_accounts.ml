(* Multi-account saved sessions + workspace switching/routing.
   Upstream: login/src/auth/storage/saved_sessions.rs,
   login/src/auth/manager/{saved_accounts,workspace_routing,
   workspace_switching}.rs, login/src/auth/account_grant.rs
   (same_account_grant/same_account_login), login/src/token_data.rs
   (managed_session_id), login/src/auth/manager.rs
   (resolved_mode, same_login_for_persistence).
   Reuse: Codex_auth AuthDotJson/TokenData codecs (auth.json shape
   re-transcribed upstream, never ococ auth shapes); transport is
   sqrequest via Codex_transport (ococ engine, no opencode
   semantics). Storage ownership (CommittedStorage lock/commit)
   stays with the integrator; this module is the document +
   decision logic those owners call. Credentials never logged. *)

module A = Codex_auth
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* io::ErrorKind + message, wording verbatim upstream. *)
type io_error = { kind : string; message : string }

let io_err kind message = Error { kind; message }
let missing_login = { kind = "not_found"; message = "This account is no longer signed in" }

(* manager.rs resolved_mode: explicit mode wins, then material in
   PAT > bedrock key > bedrock keys > API key order, else Chatgpt. *)
let resolved_mode (a : A.auth_dot_json) : A.auth_mode =
  match a.auth_mode with
  | Some m -> m
  | None ->
      if a.personal_access_token <> None then Personal_access_token
      else if a.bedrock_api_key <> None then Bedrock_api_key
      else if a.bedrock_access_keys <> None then Bedrock_access_keys
      else if a.openai_api_key <> None then Api_key
      else Chatgpt

(* token_data.rs managed_session_id *)
let managed_session_id (t : A.token_data) : string option =
  match t.id_token.chatgpt_user_id with
  | None | Some "" -> None
  | Some user_id -> (
      match t.login_owner_id with
      | Some id when id <> "" -> Some id
      | _ -> Some user_id)

let login_user (a : A.auth_dot_json) : string option =
  match a.tokens with
  | Some t -> t.id_token.chatgpt_user_id
  | None -> None

(* saved_sessions.rs credential_id *)
let credential_id (a : A.auth_dot_json) : string option =
  if resolved_mode a <> Chatgpt then None
  else match a.tokens with Some t -> managed_session_id t | None -> None

(* account_grant.rs *)
let same_account_login (a : A.token_data) (b : A.token_data) =
  a.login_owner_id = b.login_owner_id
  && a.account_id = b.account_id
  && a.id_token.chatgpt_user_id = b.id_token.chatgpt_user_id

let same_account_grant (a : A.token_data) (b : A.token_data) =
  a.oauth_provenance = b.oauth_provenance && same_account_login a b

(* manager.rs same_login_for_persistence: ordinary auth tolerates
   legacy metadata loss; grant checks remain strict. *)
let same_login_for_persistence (expected : A.token_data) (stored : A.token_data) =
  same_account_login expected stored
  || (expected.login_owner_id <> None
      && stored.login_owner_id = None
      && stored.account_id = expected.account_id
      && stored.id_token.chatgpt_user_id = expected.id_token.chatgpt_user_id
      && stored.refresh_token <> ""
      && stored.refresh_token = expected.refresh_token)

(* ---------- saved_sessions.rs types ---------- *)

type saved_workspace = {
  account_id : string;
  name : string option;
  image_url : string option;
  kind : string option;
  is_deactivated : bool;
  is_fedramp_compliant_workspace : bool;
  can_access_with_session : bool option;
}

let saved_workspace_default account_id =
  {
    account_id;
    name = None;
    image_url = None;
    kind = None;
    is_deactivated = false;
    is_fedramp_compliant_workspace = false;
    can_access_with_session = None;
  }

type saved_session_metadata = {
  last_used_at : float; (* epoch seconds, RFC3339 on disk *)
  workspaces : saved_workspace list;
}

type saved_login = {
  auth : A.auth_dot_json;
  session : saved_session_metadata option;
  extra : (string * J.t) list; (* flattened unknown fields, preserved *)
}

type auth_document = {
  active : saved_login;
  other_sessions : saved_login list;
}

let saved_login_new auth = { auth; session = None; extra = [] }
let document_single auth = { active = saved_login_new auth; other_sessions = [] }
let saved_login_id login = credential_id login.auth
let document_logins doc = doc.active :: doc.other_sessions

let saved_login_metadata ?(now = Unix.gettimeofday ()) login =
  match login.session with
  | Some m -> m
  | None ->
      {
        last_used_at = Option.value login.auth.last_refresh ~default:now;
        workspaces = [];
      }

let mark_used ?now login =
  let m = saved_login_metadata ?now login in
  { login with session = Some { m with last_used_at = Option.value now ~default:(Unix.gettimeofday ()) } }

(* ---------- JSON codecs (serde flatten shapes) ---------- *)

let saved_workspace_to_json w =
  let fields = [ ("account_id", J.str w.account_id);
                 ("name", match w.name with Some n -> J.str n | None -> J.null) ] in
  let fields = match w.image_url with Some u -> fields @ [ ("image_url", J.str u) ] | None -> fields in
  let fields = match w.kind with Some k -> fields @ [ ("kind", J.str k) ] | None -> fields in
  let fields = if w.is_deactivated then fields @ [ ("is_deactivated", J.bool true) ] else fields in
  let fields =
    if w.is_fedramp_compliant_workspace then
      fields @ [ ("is_fedramp_compliant_workspace", J.bool true) ]
    else fields
  in
  let fields =
    match w.can_access_with_session with
    | Some b -> fields @ [ ("can_access_with_session", J.bool b) ]
    | None -> fields
  in
  J.obj fields

(* Strict serde shape (round 70): wrong-typed or duplicated known
   fields and missing required fields fail the decode instead of
   defaulting/filtering; unknown fields are ignored. *)
let saved_fields = function J.Obj fields -> Some fields | _ -> None

let saved_duplicate fields names =
  List.exists
    (fun name ->
      List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
    names

let saved_opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Some None
  | Some (J.Str s) -> Some (Some s)
  | Some _ -> None

let saved_workspace_of_json j =
  match saved_fields j with
  | None -> None
  | Some fields ->
      if
        saved_duplicate fields
          [ "account_id"; "name"; "image_url"; "kind"; "is_deactivated";
            "is_fedramp_compliant_workspace"; "can_access_with_session" ]
      then None
      else
        let bool_default name =
          match List.assoc_opt name fields with
          | None -> Some false
          | Some (J.Bool b) -> Some b
          | Some _ -> None
        in
        let can_access =
          match List.assoc_opt "can_access_with_session" fields with
          | None | Some J.Null -> Some None
          | Some (J.Bool b) -> Some (Some b)
          | Some _ -> None
        in
        (* name is Option without default: missing is an error,
           null is None *)
        let name =
          match List.assoc_opt "name" fields with
          | None -> None
          | Some J.Null -> Some None
          | Some (J.Str s) -> Some (Some s)
          | Some _ -> None
        in
        (match
           ( List.assoc_opt "account_id" fields,
             name,
             saved_opt_string fields "image_url",
             saved_opt_string fields "kind",
             bool_default "is_deactivated",
             bool_default "is_fedramp_compliant_workspace",
             can_access )
         with
        | ( Some (J.Str account_id),
            Some name,
            Some image_url,
            Some kind,
            Some is_deactivated,
            Some is_fedramp_compliant_workspace,
            Some can_access_with_session ) ->
            Some
              { account_id; name; image_url; kind; is_deactivated;
                is_fedramp_compliant_workspace; can_access_with_session }
        | _ -> None)

let metadata_to_json m =
  let fields = [ ("last_used_at", J.str (U.rfc3339_of_epoch m.last_used_at)) ] in
  let fields =
    if m.workspaces = [] then fields
    else fields @ [ ("workspaces", J.arr (List.map saved_workspace_to_json m.workspaces)) ]
  in
  J.obj fields

let metadata_of_json j =
  match saved_fields j with
  | None -> None
  | Some fields ->
      if saved_duplicate fields [ "last_used_at"; "workspaces" ] then None
      else
        let last_used_at =
          match List.assoc_opt "last_used_at" fields with
          | Some (J.Str s) -> U.epoch_of_rfc3339 s
          | _ -> None
        in
        let workspaces =
          match List.assoc_opt "workspaces" fields with
          | None -> Some []
          | Some (J.Arr items) ->
              List.fold_right
                (fun item acc ->
                  match (saved_workspace_of_json item, acc) with
                  | Some w, Some ws -> Some (w :: ws)
                  | _ -> None)
                items (Some [])
          | Some _ -> None
        in
        (match (last_used_at, workspaces) with
        | Some last_used_at, Some workspaces ->
            Some { last_used_at; workspaces }
        | _ -> None)

let auth_fields = function J.Obj fields -> fields | _ -> []

let saved_login_to_json login =
  let fields = auth_fields (A.auth_dot_json_to_json login.auth) in
  let fields =
    match login.session with
    | Some m -> fields @ [ ("session", metadata_to_json m) ]
    | None -> fields
  in
  J.obj (fields @ login.extra)

let auth_document_to_json doc =
  let fields = auth_fields (saved_login_to_json doc.active) in
  let fields =
    if doc.other_sessions = [] then fields
    else
      fields
      @ [ ("other_sessions", J.arr (List.map saved_login_to_json doc.other_sessions)) ]
  in
  J.obj fields

let known_auth_keys =
  [ "auth_mode"; "OPENAI_API_KEY"; "tokens"; "last_refresh"; "agent_identity";
    "personal_access_token"; "bedrock_api_key"; "bedrock_access_keys";
    "session"; "other_sessions" ]

let saved_login_of_json j =
  match A.auth_dot_json_of_json j with
  | Error e -> Error e
  | Ok auth ->
      let session =
        match J.get "session" j with
        | None | Some J.Null -> Ok None
        | Some s -> (
            match metadata_of_json s with
            | Some m -> Ok (Some m)
            | None -> Error "invalid saved session metadata")
      in
      (match session with
       | Error e -> Error e
       | Ok session ->
           let extra =
             (* flatten BTreeMap: sorted by key, last duplicate wins *)
             List.fold_left
               (fun acc (k, v) ->
                 if List.mem k known_auth_keys then acc
                 else (k, v) :: List.filter (fun (k2, _) -> k2 <> k) acc)
               [] (auth_fields j)
             |> List.sort (fun (a, _) (b, _) -> String.compare a b)
           in
           Ok { auth; session; extra })

(* Decode the root first: non-ChatGPT modes never interpret session
   fields (saved_sessions.rs Deserialize impl). *)
let auth_document_of_json j =
  match A.auth_dot_json_of_json j with
  | Error e -> Error e
  | Ok auth ->
      if resolved_mode auth <> Chatgpt then Ok (document_single auth)
      else
        let other =
          match J.get "other_sessions" j with
          | None -> Ok []
          | Some (J.Arr items) ->
              List.fold_left
                (fun acc item ->
                  match (acc, saved_login_of_json item) with
                  | Ok xs, Ok login -> Ok (xs @ [ login ])
                  | Error e, _ -> Error e
                  | _, Error e -> Error e)
                (Ok []) items
          | Some _ -> Error "invalid other_sessions"
        in
        (match (saved_login_of_json j, other) with
         | Ok active, Ok other_sessions -> Ok { active; other_sessions }
         | Error e, _ -> Error e
         | _, Error e -> Error e)

(* ---------- document operations ---------- *)

let document_login doc id =
  match List.find_opt (fun l -> saved_login_id l = Some id) (document_logins doc) with
  | Some login -> Ok login
  | None -> Error missing_login

let document_check_source doc id =
  if saved_login_id doc.active <> Some id then
    io_err "interrupted" "The active account changed"
  else Ok ()

(* install: fresh sign-in replaces either saved user's grant, but
   cannot evict a third user. *)
let document_install ?now doc auth =
  match login_user auth with
  | None -> Error missing_login
  | Some user ->
      if login_user doc.active.auth = Some user then
        Ok { doc with active = mark_used ?now (saved_login_new auth) }
      else
        match
          List.partition (fun s -> login_user s.auth = Some user) doc.other_sessions
        with
        | [ other ], rest ->
            (* swap active <-> other, then replace active *)
            Ok
              {
                active = mark_used ?now (saved_login_new auth);
                other_sessions = doc.active :: rest;
              }
            |> fun r -> ignore other; r
        | _ -> io_err "other" "Log out of one of your two accounts to add another"

let document_can_add doc =
  if doc.other_sessions <> [] then
    io_err "invalid_input" "Log out of one of your two accounts to add another"
  else Ok ()

let document_add ?(now = Unix.gettimeofday ()) doc auth workspaces =
  match document_can_add doc with
  | Error e -> Error e
  | Ok () -> (
      let new_login = saved_login_new auth in
      match saved_login_id new_login with
      | None -> Error missing_login
      | Some id ->
          if
            saved_login_id doc.active = Some id
            || login_user doc.active.auth = login_user new_login.auth
          then io_err "already_exists" "This account is already signed in"
          else
            let new_login =
              { new_login with session = Some { last_used_at = now; workspaces } }
            in
            let active =
              { doc.active with session = Some (saved_login_metadata ~now doc.active) }
            in
            Ok { active; other_sessions = doc.other_sessions @ [ new_login ] })

(* replace_grant: conditional refresh commit *)
let replace_grant (document : auth_document option) ~expected ~updated =
  match document with
  | Some doc when doc.active.auth = expected ->
      Ok (Some { doc with active = { doc.active with auth = updated } })
  | _ -> io_err "other" "Credentials changed before refresh commit."

(* ---------- saved_accounts.rs ---------- *)

type saved_account = {
  id : string;
  metadata : saved_session_metadata;
  user_id : string option;
  email : string option;
  workspace_id : string option;
  active : bool;
}

let document_accounts ?now doc =
  let rec go index = function
    | [] -> Ok []
    | login :: rest -> (
        match (login.auth.tokens, saved_login_id login) with
        | Some tokens, Some id -> (
            match go (index + 1) rest with
            | Ok xs ->
                Ok
                  ({
                     id;
                     metadata = saved_login_metadata ?now login;
                     user_id = tokens.id_token.chatgpt_user_id;
                     email = tokens.id_token.email;
                     workspace_id = tokens.account_id;
                     active = index = 0;
                   }
                  :: xs)
            | Error e -> Error e)
        | _ -> Error missing_login)
  in
  go 0 (document_logins doc)

(* AccountChangeSource::check *)
let account_change_check ~expected_grant doc =
  match managed_session_id expected_grant with
  | None -> Error missing_login
  | Some id -> (
      match document_check_source doc id with
      | Error e -> Error e
      | Ok () -> (
          match doc.active.auth.tokens with
          | None -> Error missing_login
          | Some current ->
              if
                (not (same_account_grant expected_grant current))
                || (current.login_owner_id = None
                    && current.refresh_token <> expected_grant.refresh_token)
              then
                io_err "interrupted" "The login that requested this account changed"
              else Ok ()))

(* AddAccountLogin::save one-shot callback gate *)
type add_account_login = { mutable accepts_callback : bool }

let add_account_save state ~check_source doc auth workspaces =
  match check_source doc with
  | Error e -> Error e
  | Ok () ->
      if not state.accepts_callback then
        io_err "interrupted" "Account sign-in was cancelled"
      else begin
        state.accepts_callback <- false;
        document_add doc auth workspaces
      end

(* cache_saved_workspaces decision core *)
let cache_saved_workspaces (doc : auth_document) ~id ~expected_workspace workspaces =
  match saved_login_id doc.active with
  | None -> Error missing_login
  | Some source -> (
      match document_login doc id with
      | Error e -> Error e
      | Ok login ->
          if
            doc.other_sessions = []
            || (match login.session with
                | Some m -> m.workspaces = workspaces
                | None -> false)
          then Ok doc
          else
            match document_check_source doc source with
            | Error e -> Error e
            | Ok () ->
                let current_workspace =
                  match login.auth.tokens with
                  | Some t -> t.account_id
                  | None -> None
                in
                if current_workspace <> expected_workspace then
                  io_err "interrupted" "The selected workspace changed"
                else
                  let update l =
                    if saved_login_id l = Some id then
                      let m = saved_login_metadata l in
                      { l with session = Some { m with workspaces } }
                    else l
                  in
                  Ok
                    {
                      active = update doc.active;
                      other_sessions = List.map update doc.other_sessions;
                    })

(* ---------- workspace_switching.rs ---------- *)

let validate_workspace_switch ~workspace_id ~allowed_workspaces ~is_managed_chatgpt
    ~has_external_auth ~managed_session_id:session_id ~requested_session_id =
  if String.trim workspace_id = "" then
    io_err "invalid_input" "accountId must not be empty"
  else
    match allowed_workspaces with
    | Some allowed when not (List.mem workspace_id allowed) ->
        (* server.rs ensure_workspace_account_allowed *)
        io_err "permission_denied"
          (Printf.sprintf "Login is restricted to workspace id(s) %s."
             (String.concat ", " allowed))
    | _ ->
        if not is_managed_chatgpt then
          io_err "unsupported" "Workspace switching requires a managed ChatGPT login"
        else if has_external_auth then
          io_err "unsupported"
            "Workspace switching is owned by the external authentication provider"
        else if session_id <> Some requested_session_id then
          io_err "invalid_input" "Only the active managed account session can be switched"
        else Ok ()

(* exchange_workspace_token: POST {base}/accounts/switch-workspace-token *)
(* workspace_switching.rs WorkspaceTokenResponse: one
   required String; a duplicated known field fails the
   decode, unknown fields are ignored. *)
let parse_workspace_token_response body =
  match J.of_string body with
  | Error e -> Error e
  | Ok (J.Obj fields) ->
      if
        List.length (List.filter (fun (k, _) -> k = "access_token") fields)
        > 1
      then Error "missing access_token in workspace token response"
      else (
        match List.assoc_opt "access_token" fields with
        | Some (J.Str token) -> Ok token
        | _ -> Error "missing access_token in workspace token response")
  | Ok _ -> Error "missing access_token in workspace token response"

let exchange_workspace_token ~send ~chatgpt_base_url ~access_token ~workspace_id
    ~user_id =
  let base = U.trim_end_matches '/' chatgpt_base_url in
  let endpoint = base ^ "/accounts/switch-workspace-token" in
  let req : T.http_request =
    {
      meth = "POST";
      url = endpoint;
      headers =
        A.default_headers ()
        @ [ ("authorization", "Bearer " ^ access_token);
            ("content-type", "application/json") ];
      body = Some (J.to_string (J.obj [ ("workspace_id", J.str workspace_id) ]));
    }
  in
  match send req with
  | Error msg -> io_err "other" msg
  | Ok (resp : T.http_response) ->
      if resp.status < 200 || resp.status >= 300 then
        let kind =
          if resp.status >= 400 && resp.status < 500 then "permission_denied"
          else "other"
        in
        io_err kind
          (Printf.sprintf "Workspace switch was rejected (HTTP %s)"
             (U.http_status_display resp.status))
      else
        match parse_workspace_token_response resp.body with
        | Error e -> io_err "other" e
        | Ok token -> (
                match A.parse_chatgpt_jwt_claims token with
                | Error e -> io_err "other" e
                | Ok claims ->
                    if
                      claims.chatgpt_account_id <> Some workspace_id
                      || claims.chatgpt_user_id <> Some user_id
                    then
                      io_err "other"
                        "Workspace exchange returned a different user or workspace"
                    else Ok token)

(* WorkspaceLogin::save validation *)
let workspace_login_validate ~original ~updated ~workspace_id =
  match (original.A.tokens, updated.A.tokens) with
  | None, _ -> io_err "other" "Missing managed login"
  | _, None -> io_err "other" "Missing sign-in credentials"
  | Some previous, Some tokens -> (
      match A.parse_chatgpt_jwt_claims tokens.access_token with
      | Error e -> io_err "other" e
      | Ok access ->
          if
            previous.id_token.chatgpt_user_id = None
            || tokens.id_token.chatgpt_user_id <> previous.id_token.chatgpt_user_id
            || access.chatgpt_user_id <> previous.id_token.chatgpt_user_id
            || tokens.account_id <> Some workspace_id
            || access.chatgpt_account_id <> tokens.account_id
          then
            io_err "permission_denied" "Sign-in returned a different user or workspace"
          else
            let tokens = { tokens with login_owner_id = previous.login_owner_id } in
            Ok { updated with tokens = Some tokens })

(* selected_workspace_tokens *)
let selected_workspace_tokens (tokens : A.token_data) : A.token_data =
  if tokens.account_id <> tokens.id_token.chatgpt_account_id then
    match A.parse_chatgpt_jwt_claims tokens.access_token with
    | Ok claims
      when claims.chatgpt_account_id = tokens.account_id
           && claims.chatgpt_user_id = tokens.id_token.chatgpt_user_id ->
        {
          tokens with
          id_token =
            {
              tokens.id_token with
              chatgpt_account_id = claims.chatgpt_account_id;
              chatgpt_plan_type = claims.chatgpt_plan_type;
              chatgpt_account_is_fedramp = claims.chatgpt_account_is_fedramp;
            };
        }
    | _ -> tokens
  else tokens

(* switch result application: exchange does not renew session *)
let apply_workspace_switch snapshot ~access_token ~workspace_id =
  match snapshot.A.tokens with
  | None -> io_err "other" "Authentication is unavailable"
  | Some tokens ->
      Ok
        {
          snapshot with
          tokens =
            Some { tokens with access_token; account_id = Some workspace_id };
          agent_identity = None;
        }

(* ---------- workspace_routing.rs ---------- *)

type workspace_routing = {
  chatgpt_account_id : string;
  backend_origin : string;
  account_routing_override : string;
}

type workspace_routing_request = {
  provider_base_url : string;
  chatgpt_base_url : string;
  previously_routed : bool;
  has_session : bool;
}

(* AuthManager::workspace_routing post-discovery validation *)
let validate_workspace_routing ~owner_generation_before ~owner_generation_after
    ~auth_account_id routing =
  if owner_generation_after <> owner_generation_before then
    io_err "other" "account changed during workspace routing discovery"
  else
    match routing with
    | Some r when auth_account_id <> Some r.chatgpt_account_id ->
        io_err "other" "account changed during workspace routing discovery"
    | _ -> Ok routing

let workspace_routing_owner_unavailable =
  { kind = "other"; message = "workspace routing owner is unavailable" }
