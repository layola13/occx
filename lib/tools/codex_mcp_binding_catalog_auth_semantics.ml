(* Completeness deepening round 3 (2026-12-24, tools line):
   semantic 1:1 bodies for 64 registry-only occurrences in
   codex-mcp: agent_plugin_config 1, auth 1,
   auth_elicitation 6, binding 17, binding_clients 2,
   catalog 8, codex_apps 3 + file_params 2, ema_account 3,
   ema_auth 5, ema_token_source 1, mcp/auth 6,
   sandbox_executable 1, sandbox_metadata 2, tools 3,
   trusted_access 3 (upstream codex 52baeae).  Pure and
   stateful surfaces are direct; root-owned async/host
   effects (clients, credential stores, HTTP, canonicalize,
   clocks) are parameters with the upstream decision
   sequence, error wording and state transitions verbatim.
   Credential values are opaque host handles, never read. *)

module Json = Codex_json

let trim_ascii s =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\011'
    || c = '\012'
  in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let strip_prefix s prefix =
  if starts_with s prefix then
    Some (String.sub s (String.length prefix)
            (String.length s - String.length prefix))
  else None

let contains_sub s needle =
  let n = String.length s and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = needle || go (i + 1))
    in
    go 0

let lowercase_ascii = String.lowercase_ascii
let eq_ignore_case a b = lowercase_ascii a = lowercase_ascii b

let json_string = function Json.String s -> Some s | _ -> None
let json_bool = function Json.Bool b -> Some b | _ -> None

let json_i64 = function
  | Json.Int i -> Some i
  | Json.Raw_number text -> int_of_string_opt text
  | _ -> None

let assoc_set key value fields =
  (key, value) :: List.remove_assoc key fields

(* ============ codex_apps.rs (+ utils/plugins sanitize) ============ *)

module Codex_apps = struct
  (* sanitize_slug: ASCII alphanumerics lowercased, every other
     char (not byte) becomes '-', '-' trimmed, empty -> "app". *)
  let sanitize_slug name =
    let buf = Buffer.create (String.length name) in
    let i = ref 0 in
    while !i < String.length name do
      let c = name.[!i] in
      let code = Char.code c in
      let width =
        if code < 0x80 then 1
        else if code < 0xE0 then 2
        else if code < 0xF0 then 3
        else 4
      in
      if width = 1
         && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
             || (c >= '0' && c <= '9'))
      then Buffer.add_char buf (Char.lowercase_ascii c)
      else Buffer.add_char buf '-';
      i := !i + width
    done;
    let normalized = Buffer.contents buf in
    let n = String.length normalized in
    let rec first i =
      if i < n && normalized.[i] = '-' then first (i + 1) else i
    in
    let rec last i =
      if i > 0 && normalized.[i - 1] = '-' then last (i - 1) else i
    in
    let a = first 0 and b = last n in
    if b <= a then "app" else String.sub normalized a (b - a)

  let sanitize_name name =
    String.map (fun c -> if c = '-' then '_' else c) (sanitize_slug name)

  let normalize_codex_apps_tool_title connector_name value =
    match connector_name with
    | None -> value
    | Some name ->
        let name = trim_ascii name in
        if name = "" then value
        else
          match strip_prefix value (name ^ "_") with
          | Some stripped when stripped <> "" -> stripped
          | _ -> value

  let normalize_codex_apps_callable_name tool_name connector_id
      connector_name =
    let tool_name = sanitize_name tool_name in
    let strip candidate =
      match candidate with
      | None -> None
      | Some raw ->
          let name = sanitize_name (trim_ascii raw) in
          if name = "" then None
          else
            match strip_prefix tool_name name with
            | Some stripped when stripped <> "" -> Some stripped
            | _ -> None
    in
    match strip connector_name with
    | Some stripped -> stripped
    | None -> (
        match strip connector_id with
        | Some stripped -> stripped
        | None -> tool_name)

  let normalize_codex_apps_callable_namespace server_name connector_name =
    match connector_name with
    | Some name -> server_name ^ "__" ^ sanitize_name name
    | None -> server_name
end

(* ============ auth_elicitation.rs ============ *)

module Auth_elicitation = struct
  let mcp_tool_codex_apps_meta_key = "_codex_apps"
  let connector_auth_failure_meta_key = "connector_auth_failure"
  let is_auth_failure_key = "is_auth_failure"
  let auth_reason_key = "auth_reason"
  let connector_id_key = "connector_id"
  let link_id_key = "link_id"
  let error_code_key = "error_code"
  let error_http_status_code_key = "error_http_status_code"
  let error_action_key = "error_action"

  type connector_auth_failure = {
    connector_id : string;
    connector_name : string;
    install_url : string;
    auth_reason : string option;
    link_id : string option;
    error_code : string option;
    error_http_status_code : int option;
    error_action : string option;
  }

  type auth_elicitation = {
    meta : Json.t;
    message : string;
    url : string;
    elicitation_id : string;
  }

  type auth_elicitation_plan = {
    auth_failure : connector_auth_failure;
    elicitation : auth_elicitation;
  }

  type call_tool_result = {
    content : Json.t list;
    structured_content : Json.t option;
    is_error : bool option;
    meta : Json.t option;
  }

  let string_field fields key =
    match List.assoc_opt key fields with
    | Some (Json.String value) ->
        let value = trim_ascii value in
        if value = "" then None else Some value
    | _ -> None

  let connector_auth_failure_metadata result connector_id =
    if result.is_error <> Some true then None
    else
      match result.meta with
      | Some (Json.Object meta) -> (
          match List.assoc_opt mcp_tool_codex_apps_meta_key meta with
          | Some (Json.Object apps) -> (
              match List.assoc_opt connector_auth_failure_meta_key apps with
              | Some (Json.Object failure) ->
                  let is_failure =
                    match List.assoc_opt is_auth_failure_key failure with
                    | Some value -> json_bool value
                    | None -> None
                  in
                  if is_failure <> Some true then None
                  else
                    (match string_field failure connector_id_key with
                     | Some id when id <> connector_id -> None
                     | _ -> Some failure)
              | _ -> None)
          | _ -> None)
      | _ -> None

  let trimmed_non_empty = function
    | None -> None
    | Some value ->
        let value = trim_ascii value in
        if value = "" then None else Some value

  let connector_auth_failure_from_tool_result result connector_id
      connector_name install_url =
    match trimmed_non_empty connector_id with
    | None -> None
    | Some connector_id -> (
        match connector_auth_failure_metadata result connector_id with
        | None -> None
        | Some failure -> (
            match install_url with
            | None -> None
            | Some install_url ->
                let connector_name =
                  match trimmed_non_empty connector_name with
                  | Some name -> name
                  | None -> connector_id
                in
                Some
                  { connector_id; connector_name; install_url;
                    auth_reason = string_field failure auth_reason_key;
                    link_id = string_field failure link_id_key;
                    error_code = string_field failure error_code_key;
                    error_http_status_code =
                      (match
                         List.assoc_opt error_http_status_code_key failure
                       with
                       | Some value -> json_i64 value
                       | None -> None);
                    error_action = string_field failure error_action_key }))

  let is_connector_auth_failure_from_tool_result result connector_id =
    match trimmed_non_empty connector_id with
    | None -> false
    | Some connector_id ->
        connector_auth_failure_metadata result connector_id <> None

  let auth_elicitation_id call_id = "codex_apps_auth_" ^ call_id

  let auth_elicitation_message failure =
    match failure.auth_reason with
    | Some "oauth_upgrade_required" ->
        Printf.sprintf
          "Reconnect %s on ChatGPT to grant the permissions needed for this request."
          failure.connector_name
    | Some "reauthentication_required" ->
        Printf.sprintf
          "Reconnect %s on ChatGPT to restore access for this request."
          failure.connector_name
    | Some "missing_link" ->
        Printf.sprintf "Sign in to %s on ChatGPT to use it in Codex."
          failure.connector_name
    | _ ->
        Printf.sprintf "Sign in to %s on ChatGPT to continue."
          failure.connector_name

  let failure_meta failure =
    let optional key = function
      | None -> []
      | Some value -> [ (key, Json.String value) ]
    in
    Json.Object
      ([ (is_auth_failure_key, Json.Bool true);
         (connector_id_key, Json.String failure.connector_id);
         ("connector_name", Json.String failure.connector_name);
         ("install_url", Json.String failure.install_url) ]
       @ optional auth_reason_key failure.auth_reason
       @ optional link_id_key failure.link_id
       @ optional error_code_key failure.error_code
       @ (match failure.error_http_status_code with
          | None -> []
          | Some code -> [ (error_http_status_code_key, Json.Int code) ])
       @ optional error_action_key failure.error_action)

  let build_auth_elicitation call_id failure =
    { meta =
        Json.Object
          [ ( mcp_tool_codex_apps_meta_key,
              Json.Object
                [ (connector_auth_failure_meta_key, failure_meta failure) ]
            ) ];
      message = auth_elicitation_message failure;
      url = failure.install_url;
      elicitation_id = auth_elicitation_id call_id }

  let build_auth_elicitation_plan call_id result connector_id
      connector_name install_url =
    match
      connector_auth_failure_from_tool_result result connector_id
        connector_name install_url
    with
    | None -> None
    | Some auth_failure ->
        Some
          { auth_failure;
            elicitation = build_auth_elicitation call_id auth_failure }

  let auth_elicitation_completed_result failure meta =
    { content =
        [ Json.Object
            [ ("type", Json.String "text");
              ( "text",
                Json.String
                  (Printf.sprintf
                     "Authentication for %s was requested and accepted. Retry this tool call now."
                     failure.connector_name) ) ] ];
      structured_content = None; is_error = Some true; meta }
end

(* ============ tools.rs ToolInfo link gates ============ *)

module Tool_info_link = struct
  (* [meta] is Tool.meta (rmcp Meta object fields). *)
  let requires_explicit_link_id meta =
    match meta with
    | None -> false
    | Some fields -> (
        match
          List.assoc_opt Auth_elicitation.mcp_tool_codex_apps_meta_key fields
        with
        | Some (Json.Object routing) -> (
            match List.assoc_opt "requires_explicit_link_id" routing with
            | Some value -> json_bool value = Some true
            | None -> false)
        | _ -> false)

  let catalog_link_id meta =
    match meta with
    | None -> None
    | Some fields -> (
        match List.assoc_opt "link_id" fields with
        | Some (Json.String id) when trim_ascii id <> "" -> Some id
        | _ -> None)

  let allows_resource_link meta link_id =
    if not (requires_explicit_link_id meta) then
      catalog_link_id meta = link_id
    else
      match link_id with
      | None -> false
      | Some link_id -> (
          match meta with
          | None -> false
          | Some fields -> (
              match List.assoc_opt "link_accounts" fields with
              | Some (Json.Array accounts) ->
                  List.exists
                    (fun account ->
                      match Json.member "link_id" account with
                      | Some (Json.String id) -> id = link_id
                      | _ -> false)
                    accounts
              | _ -> false))
end

(* ============ codex_apps/file_params.rs ============ *)

module File_params = struct
  let meta_openai_file_params = "openai/fileParams"

  let declared_openai_file_input_param_names meta =
    match meta with
    | None -> []
    | Some fields -> (
        match List.assoc_opt meta_openai_file_params fields with
        | Some (Json.Array values) ->
            List.filter_map
              (function
                | Json.String value when value <> "" -> Some value
                | _ -> None)
              values
        | _ -> [])

  type schema_info = {
    mutable accepts_mime_type : bool;
    mutable accepts_file_name : bool;
  }

  let replace_all s ~pattern ~with_ =
    let n = String.length s and m = String.length pattern in
    if m = 0 then s
    else
      let buf = Buffer.create n in
      let rec go i =
        if i >= n then ()
        else if i + m <= n && String.sub s i m = pattern then (
          Buffer.add_string buf with_;
          go (i + m))
        else (
          Buffer.add_char buf s.[i];
          go (i + 1))
      in
      go 0;
      Buffer.contents buf

  let resolve_local_schema_ref root_schema schema_ref =
    match strip_prefix schema_ref "#/" with
    | None -> None
    | Some pointer -> (
        let segments = String.split_on_char '/' pointer in
        match segments with
        | [] -> None
        | first :: rest ->
            let unescape segment =
              replace_all
                (replace_all segment ~pattern:"~1" ~with_:"/")
                ~pattern:"~0" ~with_:"~"
            in
            let initial = List.assoc_opt (unescape first) root_schema in
            List.fold_left
              (fun current segment ->
                match current with
                | None -> None
                | Some (Json.Object fields) ->
                    List.assoc_opt (unescape segment) fields
                | Some (Json.Array items) -> (
                    match int_of_string_opt segment with
                    | Some index -> List.nth_opt items index
                    | None -> None)
                | Some _ -> None)
              initial rest)

  let openai_file_schema_info schema root_schema =
    let info = { accepts_mime_type = false; accepts_file_name = false } in
    let pending = ref [ schema ] in
    let visited_refs = ref [] in
    while !pending <> [] do
      let current = List.hd !pending in
      pending := List.tl !pending;
      match current with
      | Json.Object fields ->
          (match List.assoc_opt "$ref" fields with
           | Some (Json.String schema_ref)
             when not (List.mem schema_ref !visited_refs) ->
               visited_refs := schema_ref :: !visited_refs;
               (match resolve_local_schema_ref root_schema schema_ref with
                | Some referenced -> pending := referenced :: !pending
                | None -> ())
           | _ -> ());
          List.iter
            (fun keyword ->
              match List.assoc_opt keyword fields with
              | Some (Json.Array variants) ->
                  pending := variants @ !pending
              | _ -> ())
            [ "anyOf"; "oneOf"; "allOf" ];
          let is_array =
            (match List.assoc_opt "type" fields with
             | Some (Json.String "array") -> true
             | _ -> false)
            || List.mem_assoc "items" fields
          in
          if is_array then (
            match List.assoc_opt "items" fields with
            | Some items -> pending := items :: !pending
            | None -> ())
          else
            let properties =
              match List.assoc_opt "properties" fields with
              | Some (Json.Object properties) -> Some properties
              | _ -> None
            in
            let is_object_schema =
              (match List.assoc_opt "type" fields with
               | Some (Json.String "object") -> true
               | _ -> false)
              || properties <> None
              || List.mem_assoc "additionalProperties" fields
            in
            if is_object_schema then
              let accepts_additional =
                match List.assoc_opt "additionalProperties" fields with
                | Some (Json.Bool false) | Some (Json.Object _) -> false
                | _ -> true
              in
              let has key =
                match properties with
                | Some properties -> List.mem_assoc key properties
                | None -> false
              in
              info.accepts_mime_type <-
                info.accepts_mime_type || accepts_additional
                || has "mime_type";
              info.accepts_file_name <-
                info.accepts_file_name || accepts_additional
                || has "file_name"
      | _ -> ()
    done;
    info

  let supported_openai_file_input_optional_fields input_schema file_params =
    let properties =
      match List.assoc_opt "properties" input_schema with
      | Some (Json.Object properties) -> Some properties
      | _ -> None
    in
    List.map
      (fun field_name ->
        let optional_fields =
          match properties with
          | None -> []
          | Some properties -> (
              match List.assoc_opt field_name properties with
              | None -> []
              | Some schema ->
                  let info = openai_file_schema_info schema input_schema in
                  (if info.accepts_mime_type then [ "mime_type" ] else [])
                  @ if info.accepts_file_name then [ "file_name" ] else [])
        in
        (field_name, optional_fields))
      file_params

  let guidance =
    "This parameter expects an absolute local file path. If you want to upload a file, provide the absolute path to that file here."

  let rewrite_property_schema schema =
    match schema with
    | Json.Object fields ->
        let description =
          match List.assoc_opt "description" fields with
          | Some (Json.String text) -> text
          | _ -> ""
        in
        let description =
          if description = "" then guidance
          else if contains_sub description guidance then description
          else description ^ " " ^ guidance
        in
        let is_array =
          (match List.assoc_opt "type" fields with
           | Some (Json.String "array") -> true
           | _ -> false)
          || List.mem_assoc "items" fields
        in
        if is_array then
          Json.Object
            [ ("description", Json.String description);
              ("type", Json.String "array");
              ( "items",
                Json.Object [ ("type", Json.String "string") ] ) ]
        else
          Json.Object
            [ ("description", Json.String description);
              ("type", Json.String "string") ]
    | other -> other

  (* Returns (openai_file_input_optional_fields, rewritten tool
     input schema); upstream mutates ToolInfo in place, and the
     optional-fields derivation runs even with no file params. *)
  let prepare_openai_file_params_for_model ~meta ~input_schema =
    let file_params = declared_openai_file_input_param_names meta in
    let optional_fields =
      supported_openai_file_input_optional_fields input_schema file_params
    in
    if file_params = [] then (optional_fields, input_schema)
    else
      let rewritten =
        match List.assoc_opt "properties" input_schema with
        | Some (Json.Object properties) ->
            let properties =
              List.map
                (fun (name, schema) ->
                  if List.mem name file_params then
                    (name, rewrite_property_schema schema)
                  else (name, schema))
                properties
            in
            assoc_set "properties" (Json.Object properties) input_schema
            |> List.rev
        | _ -> input_schema
      in
      (optional_fields, rewritten)
end

(* ============ sandbox_executable.rs + sandbox_metadata.rs ============ *)

module Sandbox = struct
  let mcp_sandbox_state_capability = "codex/sandbox-state"
  let mcp_sandbox_state_meta_capability = "codex/sandbox-state-meta"
  let mcp_sandbox_launcher_meta_key = "codex/sandbox-launcher"
  let probe_timeout_ms = 5_000
  let probe_args = [ "sandbox"; "--sandbox-state-json"; "{}"; "--help" ]

  (* Process-wide completed-probe cache keyed by absolute path;
     the probe effect (spawn with null stdio, kill-on-drop,
     5s timeout) is the host parameter returning its outcome:
     [Ok true] only when the exit status succeeded in time. *)
  type probe_cache = (string, bool) Hashtbl.t

  let create_probe_cache () : probe_cache = Hashtbl.create 8

  let supports_sandbox_state cache ~probe executable =
    match Hashtbl.find_opt cache executable with
    | Some supported -> supported
    | None ->
        let supported =
          match probe executable probe_args probe_timeout_ms with
          | Ok true -> true
          | Ok false | Error _ -> false
        in
        Hashtbl.replace cache executable supported;
        supported

  type server_transport = Stdio | Streamable_http | Other_transport

  (* sandbox_codex_executable: verified CLI only for a local
     stdio server in the default environment whose configured
     self-exe is absolute UTF-8 and passes the probe. *)
  let sandbox_codex_executable ~server_present ~environment_id
      ~is_local_environment ~transport ~codex_self_exe ~supports =
    if not server_present then None
    else if environment_id <> "local" || not is_local_environment
            || transport <> Stdio
    then None
    else
      match codex_self_exe with
      | None -> None
      | Some path ->
          if not (starts_with path "/") then None
          else if supports path then Some path else None

  (* augment_metadata: both state spellings carry the identical
     opaque object; a stale launcher never survives.  A
     non-object meta is left untouched (upstream returns Ok). *)
  let augment_metadata meta ~state ~executable =
    let launcher =
      match executable with
      | None -> None
      | Some path ->
          Some (Json.Object [ ("codexExecutable", Json.String path) ])
    in
    match meta with
    | Some (Json.Object fields) ->
        let fields =
          fields
          |> assoc_set mcp_sandbox_state_capability state
          |> assoc_set mcp_sandbox_state_meta_capability state
          |> List.remove_assoc mcp_sandbox_launcher_meta_key
        in
        let fields =
          match launcher with
          | None -> fields
          | Some launcher ->
              assoc_set mcp_sandbox_launcher_meta_key launcher fields
        in
        Ok (Some (Json.Object (List.rev fields)))
    | None ->
        let fields =
          [ (mcp_sandbox_state_capability, state);
            (mcp_sandbox_state_meta_capability, state) ]
          @ (match launcher with
             | None -> []
             | Some launcher -> [ (mcp_sandbox_launcher_meta_key, launcher) ])
        in
        Ok (Some (Json.Object fields))
    | Some other -> Ok (Some other)
end

(* ============ auth.rs McpRequestAuthSession ============ *)

module Request_auth = struct
  (* Owner keys only; credential values stay in the host. *)
  type session = {
    owner : (string, string) result;
    owner_key : unit -> (string, string) result;
    add_headers : (string * string) list ref -> (string, string) result;
  }

  let bind ~owner_key ~add_headers =
    { owner = owner_key (); owner_key; add_headers }

  let ok_opt = function Ok value -> Some value | Error _ -> None

  let needs_owner_refresh session =
    ok_opt (session.owner_key ()) <> ok_opt session.owner

  let add_auth_headers session headers =
    match session.owner with
    | Error error -> Error error
    | Ok session_owner -> (
        match session.add_headers headers with
        | Error error -> Error error
        | Ok request_owner ->
            if request_owner <> session_owner then
              Error "MCP request auth owner changed"
            else Ok ())
end

(* ============ ema_account.rs ============ *)

module Ema_account = struct
  (* Registration and grant revision are opaque equality keys. *)
  type 'registration state = {
    mutable rejected : ('registration * string) list;
  }

  let create_state () = { rejected = [] }

  let requires_sign_in state registration revision =
    List.exists
      (fun (registered, rejected) ->
        registered = registration && rejected = revision)
      state.rejected

  let reject state registration revision =
    state.rejected <-
      List.filter (fun (registered, _) -> registered <> registration)
        state.rejected
      @ [ (registration, revision) ]

  type token_facts = {
    provenance_issuer : string option;
    provenance_client_id : string option;
    login_owner_id : string option;
    refresh_token_present : bool;
    chatgpt_user_id : string option;
    account_id : string option;
    id_token_account_id : string option;
    oidc_identity_usable : bool;
  }

  type idp = {
    issuer : string;
    client_id : string;
    client_secret_present : bool;
  }

  let non_empty = function Some id -> id <> "" | None -> false

  let account_grant_is_usable tokens idp =
    match (tokens.provenance_issuer, tokens.provenance_client_id) with
    | Some issuer, Some client_id ->
        issuer = idp.issuer
        && ((not idp.client_secret_present) || client_id = idp.client_id)
        && non_empty tokens.login_owner_id
        && tokens.refresh_token_present
        && non_empty tokens.chatgpt_user_id
        && non_empty tokens.account_id
        && tokens.id_token_account_id = tokens.account_id
        && tokens.oidc_identity_usable
    | _ -> false

  let account_is_usable state ~is_chatgpt_auth ~token_data registration
      revision idp =
    is_chatgpt_auth
    &&
    match token_data with
    | None -> false
    | Some tokens ->
        account_grant_is_usable tokens idp
        && not (requires_sign_in state registration revision)
end

(* ============ ema_auth.rs ============ *)

module Ema_auth = struct
  type store_mode = Disabled | Keyring | File | Auto

  let ema_auth_scope auth =
    match auth with
    | None -> None
    | Some (user_id, account_id) -> (
        match (user_id, account_id) with
        | Some user_id, Some account_id -> Some (user_id, account_id)
        | _ -> None)

  (* [local_grant] is the OnceLock-pinned snapshot handle. *)
  type 'grant connection_auth = {
    owner_id : string;
    mutable authority_generation : int;
    store_mode : store_mode;
    local_grant : 'grant option ref;
  }

  let for_storage_change auth store_mode ~ready =
    let was_disabled = auth.store_mode = Disabled in
    let now_disabled = store_mode = Disabled in
    let using_account =
      ready && (was_disabled || !(auth.local_grant) = None)
    in
    if was_disabled = now_disabled || using_account then None
    else
      Some
        { auth with
          authority_generation = auth.authority_generation + 1;
          store_mode }

  (* stored_ema_credentials: Disabled never reads storage; a
     read failure is reported without credential detail, and a
     failed blocking task has its own wording. *)
  let stored_ema_credentials ~store_mode ~read =
    if store_mode = Disabled then Ok None
    else
      match read () with
      | Ok snapshot -> Ok snapshot
      | Error `Read_failed ->
          Error "failed to read enterprise credentials"
      | Error `Task_failed ->
          Error "enterprise credential read task failed"

  let local_credentials auth ~check_new_request ~stored =
    match check_new_request () with
    | Error error -> Error error
    | Ok () -> stored auth.store_mode

  let pin_local_grant auth ~check_new_request ~pin snapshot =
    match check_new_request () with
    | Error error -> Error error
    | Ok () -> (
        match !(auth.local_grant) with
        | Some grant -> Ok grant
        | None -> (
            match pin snapshot with
            | Error error -> Error error
            | Ok grant -> (
                match check_new_request () with
                | Error error -> Error error
                | Ok () ->
                    (match !(auth.local_grant) with
                     | Some existing -> Ok existing
                     | None ->
                         auth.local_grant := Some grant;
                         Ok grant))))
end

(* ============ ema_token_source.rs initial_access_token ============ *)

module Ema_token_source = struct
  type credential_source = Account of string | Keyring of string

  type 'token source = {
    mutable credentials : credential_source;
    access_token : credential_source -> ('token, string) result;
    is_authentication_required : string -> bool;
  }

  (* On an account-source authentication failure whose grant is
     now marked rejected, fall back once to a saved enterprise
     login; a live connection never silently changes source
     otherwise, and the original error is preserved. *)
  let initial_access_token source ~lease_rejected ~local_credentials
      ~check_account ~pin_local_grant =
    match source.access_token source.credentials with
    | Ok token -> Ok token
    | Error error -> (
        let account_source =
          match source.credentials with Account _ -> true | Keyring _ -> false
        in
        if not (account_source && source.is_authentication_required error)
        then Error error
        else
          match lease_rejected () with
          | Error lease_error -> Error lease_error
          | Ok None -> Error error
          | Ok (Some rejected) ->
              if not rejected then Error error
              else
                match local_credentials () with
                | Ok (Some snapshot) -> (
                    match check_account () with
                    | Error check_error -> Error check_error
                    | Ok () -> (
                        match pin_local_grant snapshot with
                        | Error pin_error -> Error pin_error
                        | Ok grant_id ->
                            source.credentials <- Keyring grant_id;
                            source.access_token source.credentials))
                | Ok None | Error _ -> Error error)
end

(* ============ catalog.rs ============ *)

module Catalog = struct
  type exposure = Legacy | Environment_qualified

  type plugin_attribution = {
    plugin_id : string;
    display_name : string;
    agent_plugin : bool;
    host_root : string option;
  }

  let with_host_root attribution host_root =
    { attribution with host_root = Some host_root }

  type server_source =
    | Plugin of plugin_attribution
    | Selected_plugin of plugin_attribution
    | Config
    | Compatibility of string
    | Extension of { id : string; host_owned_apps : bool }

  type disabled_reason =
    | Requirements of string
    | Explicit_and_requirements of string
    | Unknown_reason

  (* The config fields catalog resolution reads/writes; the rest
     of McpServerConfig rides in [payload]. *)
  type 'payload server_config = {
    mutable enabled : bool;
    mutable disabled_reason : disabled_reason option;
    environment_id : string;
    auth_is_ema : bool;
    oauth_present : bool;
    mutable ema_registration_cleared : bool;
    payload : 'payload;
  }

  type ('payload, 'auth, 'hook, 'protocol) registration = {
    key_name : string;
    key_environment : string option;
    source : server_source;
    config : 'payload server_config;
    credential_policy : string;
    mutable protocol_mode : 'protocol option;
    mutable request_auth_provider : 'auth option;
    mutable request_hook : 'hook option;
    precedence : int;
    tier : int;
  }

  let with_protocol_mode registration protocol_mode =
    { registration with protocol_mode = Some protocol_mode }

  let with_request_auth_provider registration auth =
    { registration with request_auth_provider = Some auth }

  let with_request_hook registration hook =
    { registration with request_hook = Some hook }

  type ('payload, 'auth, 'hook, 'protocol) action =
    | Register of ('payload, 'auth, 'hook, 'protocol) registration
    | Remove of {
        name : string;
        source : server_source;
        precedence : int;
        tier : int;
      }

  let action_name = function
    | Register registration -> registration.key_name
    | Remove { name; _ } -> name

  let action_key = function
    | Register registration ->
        (registration.key_name, registration.key_environment)
    | Remove { name; _ } -> (name, None)

  let action_precedence = function
    | Register registration -> registration.precedence
    | Remove { precedence; _ } -> precedence

  let action_tier = function
    | Register registration -> registration.tier
    | Remove { tier; _ } -> tier

  type conflict_action = Register_source of server_source
    | Remove_source of server_source

  let conflict_action = function
    | Register registration -> Register_source registration.source
    | Remove { source; _ } -> Remove_source source

  type conflict = {
    server_key : string * string option;
    outcome : conflict_action;
    contenders : conflict_action list;
  }

  type ('payload, 'auth, 'hook, 'protocol, 'idp) builder = {
    mutable exposure : exposure;
    mutable actions : ('payload, 'auth, 'hook, 'protocol) action list;
    mutable disabled_server_names : string list;
    mutable requirements_disabled : (string * string) list;
    mutable ema_idp : 'idp option;
  }

  let create_builder () =
    { exposure = Legacy; actions = []; disabled_server_names = [];
      requirements_disabled = []; ema_idp = None }

  let enable_ema builder idp = builder.ema_idp <- Some idp

  type ('payload, 'auth, 'hook, 'protocol, 'idp) resolved = {
    resolved_exposure : exposure;
    resolved_actions : ('payload, 'auth, 'hook, 'protocol) action list;
    resolved_disabled : string list;
    resolved_requirements_disabled : (string * string) list;
    resolved_ema_idp : 'idp option;
    servers :
      ((string * string option)
       * ('payload, 'auth, 'hook, 'protocol) registration)
      list;
    conflicts : conflict list;
  }

  let request_auth_provider registration = registration.request_auth_provider

  let to_builder resolved =
    { exposure = resolved.resolved_exposure;
      actions = resolved.resolved_actions;
      disabled_server_names = resolved.resolved_disabled;
      requirements_disabled = resolved.resolved_requirements_disabled;
      ema_idp = resolved.resolved_ema_idp }

  (* Host predicates over the full McpServerConfig / policy:
     [is_host_owned_apps], [disabled_veto],
     [disable_by_requirements], [resolve_ema_ok],
     [matches_requirement] (server and plugin requirement
     lookup already resolved by the host policy shape below). *)
  type 'payload host = {
    is_host_owned_apps :
      server_source -> string -> 'payload server_config -> bool;
    disabled_veto : server_source -> bool;
    disable_by_requirements : 'payload server_config -> string -> unit;
    resolve_ema_ok : 'payload server_config -> bool;
  }

  type 'payload environment_authority =
    | Unrestricted
    | Restricted of {
        servers_policy :
          [ `Absent | `Empty | `Requirements of (string -> bool option) ];
        plugins_policy :
          [ `Absent
          | `No_mcp_servers
          | `Requirements of (string -> string -> bool option) ];
      }
    | Selected_plugins_only
    | Unavailable

  let build host builder =
    List.iter
      (function
        | Register registration ->
            if registration.config.oauth_present then
              registration.config.ema_registration_cleared <- true
        | Remove _ -> ())
      builder.actions;
    (* Stable sort: action order breaks precedence ties. *)
    let actions =
      List.stable_sort
        (fun a b -> compare (action_precedence a) (action_precedence b))
        builder.actions
    in
    let winners = ref [] in
    let by_key_tier = ref [] in
    let winner key = List.assoc_opt key !winners in
    List.iter
      (fun action ->
        let key =
          match builder.exposure with
          | Legacy -> (action_name action, None)
          | Environment_qualified -> action_key action
        in
        let skip =
          builder.exposure = Legacy
          &&
          match action with
          | Register registration ->
              registration.source = Config
              && registration.key_environment <> None
              &&
              (match winner key with
               | None -> false
               | Some previous ->
                   let replaces_plugin =
                     match previous with
                     | Register previous ->
                         (match previous.source with
                          | Plugin _ | Selected_plugin _ -> true
                          | _ -> false)
                         && previous.config.environment_id
                            = registration.config.environment_id
                     | Remove _ -> false
                   in
                   not replaces_plugin)
          | Remove _ -> false
        in
        if not skip then (
          winners := assoc_set key action !winners;
          let tier_key = (key, action_tier action) in
          let existing =
            match List.assoc_opt tier_key !by_key_tier with
            | Some group -> group
            | None -> []
          in
          by_key_tier :=
            assoc_set tier_key (existing @ [ action ]) !by_key_tier))
      actions;
    let overridden =
      List.filter_map
        (fun (key, action) ->
          match action with
          | Register registration
            when snd key <> None
                 &&
                 (match winner (registration.key_name, None) with
                  | Some unscoped ->
                      action_precedence unscoped
                      >= registration.precedence
                  | None -> false) ->
              Some key
          | _ -> None)
        !winners
    in
    List.iter
      (fun key -> winners := List.remove_assoc key !winners)
      overridden;
    let conflicts =
      List.filter_map
        (fun ((key, _tier), group) ->
          if List.length group < 2 then None
          else
            let outcome_action =
              match winner key with
              | Some action -> Some action
              | None -> winner (action_name (List.hd group), None)
            in
            match outcome_action with
            | None -> None
            | Some outcome ->
                Some
                  { server_key = key;
                    outcome = conflict_action outcome;
                    contenders = List.map conflict_action group })
        (List.rev !by_key_tier)
    in
    let disabled = ref builder.disabled_server_names in
    let requirements_disabled = ref builder.requirements_disabled in
    let servers =
      List.filter_map
        (fun (key, action) ->
          match action with
          | Remove _ -> None
          | Register registration ->
              let name = registration.key_name in
              let persist_disabled_name =
                snd key = None
                && host.disabled_veto registration.source
                && not
                     ((match registration.source with
                       | Plugin _ | Selected_plugin _ -> true
                       | _ -> false)
                      && registration.config.auth_is_ema)
              in
              if (not registration.config.enabled) && persist_disabled_name
              then (
                match registration.config.disabled_reason with
                | Some (Requirements source) ->
                    requirements_disabled :=
                      assoc_set name source !requirements_disabled
                | Some (Explicit_and_requirements source) ->
                    requirements_disabled :=
                      assoc_set name source !requirements_disabled;
                    if not (List.mem name !disabled) then
                      disabled := name :: !disabled
                | Some Unknown_reason | None ->
                    if not (List.mem name !disabled) then
                      disabled := name :: !disabled);
              if List.mem name !disabled then
                registration.config.enabled <- false;
              if
                (not
                   (host.is_host_owned_apps registration.source name
                      registration.config))
                && List.mem_assoc name !requirements_disabled
              then
                host.disable_by_requirements registration.config
                  (List.assoc name !requirements_disabled);
              (if registration.config.auth_is_ema then
                 let allowed =
                  registration.source = Config
                  && builder.ema_idp <> None
                  && host.resolve_ema_ok registration.config
                in
                 registration.config.enabled <-
                   registration.config.enabled && allowed);
              Some
                ( (registration.key_name, registration.key_environment),
                  registration ))
        (List.rev !winners)
    in
    { resolved_exposure = builder.exposure;
      resolved_actions = builder.actions;
      resolved_disabled = !disabled;
      resolved_requirements_disabled = !requirements_disabled;
      resolved_ema_idp = builder.ema_idp;
      servers; conflicts }

  let build_with_environment_authority host builder
      ~authority_for_environment =
    List.iter
      (function
        | Remove _ -> ()
        | Register registration ->
            if
              (not registration.config.enabled)
              || host.is_host_owned_apps registration.source
                   registration.key_name registration.config
            then ()
            else
              let allowed =
                match
                  authority_for_environment
                    registration.config.environment_id
                with
                | Unrestricted -> true
                | Selected_plugins_only -> (
                    match registration.source with
                    | Selected_plugin _ -> true
                    | _ -> false)
                | Unavailable -> false
                | Restricted policy -> (
                    match registration.source with
                    | Config | Compatibility _ | Extension _ -> (
                        match policy.servers_policy with
                        | `Absent -> true
                        | `Empty -> false
                        | `Requirements lookup -> (
                            match lookup registration.key_name with
                            | Some matches -> matches
                            | None -> false))
                    | Plugin attribution | Selected_plugin attribution ->
                        let servers_empty =
                          policy.servers_policy = `Empty
                        in
                        (not servers_empty)
                        &&
                        match policy.plugins_policy with
                        | `Absent | `No_mcp_servers -> true
                        | `Requirements lookup -> (
                            match
                              lookup attribution.plugin_id
                                registration.key_name
                            with
                            | Some matches -> matches
                            | None -> false))
              in
              if not allowed then (
                registration.config.enabled <- false;
                registration.config.disabled_reason <-
                  Some (Requirements "unknown")))
      builder.actions;
    build host builder
end

(* ============ binding_clients.rs ============ *)

module Binding_clients = struct
  type 'item listing = {
    by_server : (string * 'item list) list;
    deferred_servers : string list;
  }

  type 'client t = {
    clients : (string * 'client) list;
    deferred : string list;
  }

  let create clients deferred_servers =
    { clients; deferred = List.sort String.compare deferred_servers }

  let deferred_servers t include_server =
    List.filter include_server t.deferred

  (* collect_paginated + JoinSet fan-out are the host effect
     [list_one]; failures warn and drop that server only. *)
  let list_all t ~include_server ~list_one ~kind ~warn =
    let by_server =
      List.filter_map
        (fun (server, client) ->
          if not (include_server server) then None
          else
            match list_one server client with
            | Ok items -> Some (server, items)
            | Error error ->
                warn
                  (Printf.sprintf "Failed to list %s for MCP server '%s': %s"
                     kind server error);
                None)
        t.clients
    in
    { by_server; deferred_servers = deferred_servers t include_server }

  let list_all_resources t ~include_server ~list_one ~warn =
    list_all t ~include_server ~list_one ~kind:"resources" ~warn

  let list_all_resource_templates t ~include_server ~list_one ~warn =
    list_all t ~include_server ~list_one ~kind:"resource templates" ~warn
end

(* ============ binding.rs ============ *)

module Binding = struct
  type prepared_tool_info = { catalog : string list; index : int }

  let from_binding_catalog catalog index =
    if index >= List.length catalog then
      invalid_arg "prepared tool index must refer to its binding catalog";
    { catalog; index }

  type tool_call_timeout =
    | Overall of int option
    | Per_request of { initial_ms : int; follow_up_ms : int }

  type transport_facts =
    | Streamable_http of {
        url : string;
        http_header_names : string list;
        env_http_header_names : string list;
        bearer_token_env_var : bool;
        http_headers_helper : bool;
        http_headers_helper_env_vars : bool;
      }
    | Other_transport

  (* A prepared call: identity facts plus host effects. *)
  type 'result prepared_call = {
    server_key : string;
    server_name : string;
    tool_name : string;
    plugin_id : string option;
    selected_plugin_server : bool;
    pollutes_memory : bool;
    supports_sandbox_state_meta : bool;
    tool_timeout_ms : int option;
    permission_source : string option;
    shares_connection : string -> bool;
    sandbox_executable : unit -> string option;
    augment_metadata :
      Json.t option -> Json.t -> string option -> (Json.t option, string) result;
    sandbox_state : Json.t;
    server_facts : (transport_facts * string * bool) option;
    matches_result_body_source : string -> bool;
    now_ms : unit -> int;
    run_with_snapshot : (unit -> ('result, string) result) -> ('result, string) result option;
    with_active_shared_lease :
      ('result, string) result option -> (('result, string) result option, string) result;
    add_trusted_access_context :
      Json.t option -> Json.t option -> Json.t option;
    network_policy_meta : Json.t option -> Json.t option;
    call_tool :
      string ->
      Json.t option ->
      Json.t option ->
      tool_call_timeout ->
      (unit -> (unit, string) result) ->
      ('result, string) result;
    timeout_error : string -> int -> string;
  }

  let uses_connection_from call binding_connections_id =
    call.shares_connection binding_connections_id

  let permission_source call =
    match call.permission_source with
    | Some source -> source
    | None -> failwith "prepared calls have a permission source"

  let sandbox_codex_executable call = call.sandbox_executable ()

  let augment_sandbox_metadata call meta =
    call.augment_metadata meta call.sandbox_state
      (sandbox_codex_executable call)

  let is_apps_attribution_header name =
    eq_ignore_case name "x-openai-product-sku"
    || eq_ignore_case name "originator"

  (* [session_auth]: "chatgpt" | "chatgpt_auth_tokens" | other;
     server auth compared against "chat_gpt". *)
  let permits_result_body call session_auth =
    match call.server_facts with
    | None -> false
    | Some (transport, server_auth, _enabled) -> (
        match transport with
        | Other_transport -> false
        | Streamable_http facts ->
            if
              facts.bearer_token_env_var || facts.http_headers_helper
              || facts.http_headers_helper_env_vars
            then false
            else
              (session_auth = "chatgpt"
              || session_auth = "chatgpt_auth_tokens")
              && server_auth = "chat_gpt"
              && List.for_all is_apps_attribution_header
                   (facts.http_header_names
                    @ facts.env_http_header_names)
              && call.matches_result_body_source facts.url)

  let server_pollutes_memory call = call.pollutes_memory
  let is_selected_plugin_server call = call.selected_plugin_server

  let server_supports_sandbox_state_meta_capability call =
    Ok call.supports_sandbox_state_meta

  let call_with_admission call ~requested_timeout_ms ~admit ~prepare =
    let effective_timeout =
      match (call.tool_timeout_ms, requested_timeout_ms) with
      | Some server_timeout, Some requested ->
          Some (min server_timeout requested)
      | server_timeout, requested -> (
          match server_timeout with
          | Some _ -> server_timeout
          | None -> requested)
    in
    let operation () =
      match prepare () with
      | Error error -> Error error
      | Ok (arguments, meta) ->
          let deadline =
            Option.map (fun timeout -> call.now_ms () + timeout)
              effective_timeout
          in
          let meta_result =
            let meta = call.add_trusted_access_context arguments meta in
            match (effective_timeout, deadline) with
            | Some timeout, Some deadline ->
                if call.now_ms () > deadline then
                  Error (call.timeout_error "tools/call" timeout)
                else Ok meta
            | _ -> Ok meta
          in
          (match meta_result with
           | Error error -> Error error
           | Ok meta -> (
               let timeout_result =
                 match (effective_timeout, deadline) with
                 | Some timeout, Some deadline ->
                     let remaining = max 0 (deadline - call.now_ms ()) in
                     if remaining = 0 then
                       Error (call.timeout_error "tools/call" timeout)
                     else if requested_timeout_ms <> None then
                       Ok (Overall (Some remaining))
                     else
                       Ok
                         (Per_request
                            { initial_ms = remaining;
                              follow_up_ms = timeout })
                 | _ -> Ok (Overall None)
               in
               match timeout_result with
               | Error error -> Error error
               | Ok timeout ->
                   let policy_meta = call.network_policy_meta meta in
                   (match
                      call.call_tool call.tool_name arguments policy_meta
                        timeout admit
                    with
                    | Ok result -> Ok result
                    | Error error ->
                        Error
                          (Printf.sprintf
                             "tool call failed for `%s/%s`: %s"
                             call.server_name call.tool_name error))))
    in
    match call.with_active_shared_lease (call.run_with_snapshot operation) with
    | Error error -> Error error
    | Ok None ->
        Error
          (Printf.sprintf
             "tool call rejected because the catalog changed after `%s/%s` was prepared"
             call.server_name call.tool_name)
    | Ok (Some result) -> result

  let call_with_preparation call ~requested_timeout_ms ~prepare =
    call_with_admission call ~requested_timeout_ms
      ~admit:(fun () -> Ok ()) ~prepare

  (* call_tool_result_from_rmcp: content values that fail to
     serialize become the "<content>" string; meta likewise
     drops on failure.  Host marks failures as [Error ()]. *)
  let call_tool_result_from_rmcp ~content ~structured_content ~is_error
      ~meta =
    { Auth_elicitation.content =
        List.map
          (function Ok value -> value | Error () -> Json.String "<content>")
          content;
      structured_content; is_error;
      meta =
        (match meta with
         | Some (Ok value) -> Some value
         | Some (Error ()) | None -> None) }

  type 'result binding = {
    plugins_available_flag : bool;
    has_servers_flag : bool;
    sources : (string * (string option * bool)) list;
    calls : (string * (string * prepared_tool_info) list) list;
    clients : 'result prepared_call Binding_clients.t;
    prepared_of :
      string -> prepared_tool_info -> string option -> bool -> 'result prepared_call option;
    tool_is_model_visible : prepared_tool_info -> bool;
    skips_resource_template_listing : string -> bool;
  }

  let plugins_available binding = binding.plugins_available_flag
  let has_servers binding = binding.has_servers_flag

  let prepare_call binding server tool =
    match List.assoc_opt server binding.sources with
    | None -> None
    | Some (plugin_id, selected_plugin_server) -> (
        match List.assoc_opt server binding.calls with
        | None -> None
        | Some tools -> (
            match List.assoc_opt tool tools with
            | None -> None
            | Some info ->
                if not (binding.tool_is_model_visible info) then None
                else if
                  not (List.mem_assoc server binding.clients.clients)
                then None
                else
                  binding.prepared_of server info plugin_id
                    selected_plugin_server))

  let list_all_resources binding ~include_server ~list_one ~warn =
    Binding_clients.list_all_resources binding.clients ~include_server
      ~list_one ~warn

  let list_all_resource_templates binding ~include_server ~list_one ~warn =
    Binding_clients.list_all_resource_templates binding.clients
      ~include_server:
        (fun server ->
          include_server server
          && not (binding.skips_resource_template_listing server))
      ~list_one ~warn
end

(* ============ mcp/auth.rs ============ *)

module Mcp_auth = struct
  type login_config = {
    url : string;
    http_headers : (string * string) list option;
    env_http_headers : (string * string) list option;
    discovered_scopes : string list option;
    callback_mode : string;
  }

  type login_support =
    | Supported of login_config
    | Unsupported
    | Unknown of string

  type scopes_source = Explicit | Configured | Discovered | Empty

  type resolved_scopes = { scopes : string list; source : scopes_source }

  let base64url_no_pad bytes =
    let alphabet =
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    in
    let buf = Buffer.create 16 in
    let n = String.length bytes in
    let rec go i =
      if i < n then
        let a = Char.code bytes.[i] in
        let b = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
        let c = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
        Buffer.add_char buf alphabet.[a lsr 2];
        Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
        if i + 1 < n then
          Buffer.add_char buf
            alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
        if i + 2 < n then Buffer.add_char buf alphabet.[c land 63];
        go (i + 3)
    in
    go 0;
    Buffer.contents buf

  let hex_decode text =
    let value c =
      if c >= '0' && c <= '9' then Char.code c - Char.code '0'
      else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
      else Char.code c - Char.code 'A' + 10
    in
    String.init (String.length text / 2) (fun i ->
        Char.chr ((value text.[2 * i] lsl 4) lor value text.[(2 * i) + 1]))

  (* callback_id_from_server_url: SHA-256 of the URL minus its
     fragment, first 9 digest bytes, base64url without padding.
     URL normalization is the host's [normalize_url]. *)
  let callback_id_from_server_url ~normalize_url server_url =
    match normalize_url server_url with
    | Error error ->
        Error (Printf.sprintf "invalid MCP server URL `%s`: %s" server_url error)
    | Ok (normalized, has_host) ->
        if not has_host then
          Error
            (Printf.sprintf "MCP server URL `%s` must include a host"
               server_url)
        else
          let digest =
            hex_decode (Codex_plugin_bundle.sha256_hex normalized)
          in
          Ok (base64url_no_pad (String.sub digest 0 9))

  let append_callback_id_to_redirect_uri redirect_uri callback_id =
    let path_end =
      match String.index_opt redirect_uri '?' with
      | Some index -> index
      | None -> String.length redirect_uri
    in
    let base = String.sub redirect_uri 0 path_end in
    let suffix =
      String.sub redirect_uri path_end (String.length redirect_uri - path_end)
    in
    let last_segment =
      match String.rindex_opt base '/' with
      | Some index ->
          String.sub base (index + 1) (String.length base - index - 1)
      | None -> base
    in
    if last_segment = callback_id then redirect_uri
    else if String.length base > 0 && base.[String.length base - 1] = '/'
    then base ^ callback_id ^ suffix
    else base ^ "/" ^ callback_id ^ suffix

  let resolve_oauth_callback ~saved_callback_url ~oauth_client_id
      ~normalize_url server_url global_callback_url =
    match saved_callback_url with
    | Some callback_url -> Ok (Some callback_url)
    | None -> (
        let client_missing =
          match oauth_client_id with
          | None -> true
          | Some client_id -> trim_ascii client_id = ""
        in
        if client_missing then Ok global_callback_url
        else
          let callback_url =
            match global_callback_url with
            | Some url -> url
            | None -> "http://127.0.0.1/callback"
          in
          match callback_id_from_server_url ~normalize_url server_url with
          | Error error -> Error error
          | Ok callback_id ->
              Ok
                (Some
                   (append_callback_id_to_redirect_uri callback_url
                      callback_id)))

  type transport =
    | Stdio
    | Streamable_http of {
        url : string;
        bearer_token_env_var : bool;
        http_headers : (string * string) list option;
        env_http_headers : (string * string) list option;
      }

  let oauth_login_candidate = function
    | Stdio -> None
    | Streamable_http facts ->
        if facts.bearer_token_env_var then None
        else
          Some
            { url = facts.url; http_headers = facts.http_headers;
              env_http_headers = facts.env_http_headers;
              discovered_scopes = None;
              callback_mode = "callback_specific" }

  let oauth_login_support transport ~discover =
    match oauth_login_candidate transport with
    | None -> Unsupported
    | Some config -> (
        match discover config with
        | Ok (Some (scopes_supported, callback_mode)) ->
            Supported
              { config with
                discovered_scopes = scopes_supported; callback_mode }
        | Ok None -> Unsupported
        | Error error -> Unknown error)

  let discover_supported_scopes transport ~discover =
    match oauth_login_support transport ~discover with
    | Supported config -> config.discovered_scopes
    | Unsupported | Unknown _ -> None

  let resolve_oauth_scopes explicit configured discovered =
    match explicit with
    | Some scopes -> { scopes; source = Explicit }
    | None -> (
        match configured with
        | Some scopes -> { scopes; source = Configured }
        | None -> (
            match discovered with
            | Some scopes when scopes <> [] ->
                { scopes; source = Discovered }
            | _ -> { scopes = []; source = Empty }))

  let should_retry_without_scopes resolved ~is_provider_error =
    resolved.source = Discovered && is_provider_error

  type auth_state =
    | Unsupported_state
    | Unknown_state
    | Logged_out of string
    | Bearer_token
    | OAuth_state

  type status_input = {
    name : string;
    has_request_auth_provider : bool;
    compute : unit -> (auth_state, string) result;
  }

  (* compute_auth_statuses: request-auth servers are Unsupported
     without probing; per-server failures warn and become
     Unknown; the EMA account grant read is shared by the host
     closures. *)
  let compute_auth_statuses servers ~warn =
    List.map
      (fun server ->
        let auth_state =
          if server.has_request_auth_provider then Unsupported_state
          else
            match server.compute () with
            | Ok status -> status
            | Error error ->
                warn
                  (Printf.sprintf
                     "failed to determine auth status for MCP server `%s`: %s"
                     server.name error);
                Unknown_state
        in
        (server.name, auth_state))
      servers
end

let deepened_occurrences = 60
