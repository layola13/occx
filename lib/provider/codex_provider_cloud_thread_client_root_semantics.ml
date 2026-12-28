(* Completeness deepening round 11 (2026-12-24): cloud-client
   thread root supply shallow surface, semantic 1:1 at 52baeae.

   Rounds 2-10 transcribed the analytics/feedback/login/http root
   supply.  What the generic engine still only pinned in
   codex_provider_surface_cloud (18 entries) and
   codex_provider_census_cloud (6 entries) was the cloud thread
   client本体: thread activation/discovery/fork/prewarm/realtime-attach/turn admission
   ladders with their verbatim RPC paths and InvalidRequest /
   OutcomeUnknown / ThreadArchived classification, environment
   catalog + file preview gates, transcript inventory/status tags,
   feedback-upload id validation.  Effectful RPC/HTTP sends,
   socket dials, spawns and disk writes stay with the wiring modules; every decision those
   calls depend on is computed here over supplied state, with
   outcomes injected so the ladders are executable.  Copy complete
   first; literals verbatim, embedded constants only in code.
   Credential values never cross the JSON boundary: headers and
   auth managers are presence/shape only (the account-id header
   value is compared, never echoed).

   JSON boundary convention (as registered): registry entries carry
   no [self], so adapters run over the default client/service
   (empty bound account, default catalog URL, empty latest bundle,
   sends succeed, responses echo the requested id) unless a
   parameter object carries supplied state: ["client"] /
   ["service"] / ["self"] state objects, an injected ["response"]
   or ["payload"], or an outcome field (["mutate_error"],
   ["read_error"], ["http_status"], ["timeout"], ["decode_error"],
   ["error"], ...).  Results are [{ok:true, value|...}] /
   [{ok:false, error:{variant,...}}] with upstream variant names
   verbatim; enum values ride as variant name or numeric code,
   whichever the caller supplied. *)

module J = Codex_json
(* ---------- generic JSON helpers ---------- *)

let field name j = J.get name j
let field_string name j = J.get_string name j
let field_or_null name j = Option.value (J.get name j) ~default:J.Null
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

(* An optional string argument: Null/absent is None, a string is
   Some, an object wraps it under value/id/name. *)
let opt_string_of_json = function
  | J.Null -> None
  | J.Str s -> Some s
  | J.Obj _ as j -> (
      match field_string "value" j with
      | Some _ as v -> v
      | None -> (
          match field_string "id" j with
          | Some _ as v -> v
          | None -> field_string "name" j))
  | _ -> None

(* A required string argument, possibly wrapped in a state object
   carrying the upstream parameter name. *)
let string_param name j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match field_string name j with
      | Some s -> s
      | None -> string_or_empty (field_or_null "value" j))
  | _ -> ""

(* First supplied field among the parameter objects (injected
   state/outcomes ride inside a parameter object). *)
let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> J.get name j | _ -> None)
    params

let injected_string name params =
  Option.bind (injected name params) string_of_json

let injected_bool name params =
  match injected name params with Some (J.Bool b) -> b | _ -> false

let state_of params =
  match injected "client" params with
  | Some _ as s -> s
  | None -> (
      match injected "service" params with
      | Some _ as s -> s
      | None -> injected "self" params)

let state_field name params =
  Option.bind (state_of params) (fun s -> J.get name s)

let state_string name params =
  Option.bind (state_field name params) string_of_json

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let split_once s sep =
  let n = String.length s and m = String.length sep in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sep then
      Some (String.sub s 0 i, String.sub s (i + m) (n - i - m))
    else go (i + 1)
  in
  if m = 0 then None else go 0

(* Rust str::trim: Unicode Pattern_White_Space.  ASCII whitespace
   plus the multi-byte sequences for U+0085, U+00A0, U+1680,
   U+2000..U+200A, U+2028, U+2029, U+202F, U+205F, U+3000. *)
let whitespace_prefix_len s i =
  let n = String.length s in
  if i >= n then 0
  else
    match s.[i] with
    | ' ' | '\t' | '\n' | '\011' | '\012' | '\r' -> 1
    | '\194' when i + 1 < n && (s.[i + 1] = '\133' || s.[i + 1] = '\160') ->
        2
    | '\225' when i + 2 < n && s.[i + 1] = '\154' && s.[i + 2] = '\128' -> 3
    | '\226'
      when i + 2 < n && s.[i + 1] = '\128'
           && (('\128' <= s.[i + 2] && s.[i + 2] <= '\138')
              || s.[i + 2] = '\168' || s.[i + 2] = '\169'
              || s.[i + 2] = '\175') ->
        3
    | '\226' when i + 2 < n && s.[i + 1] = '\129' && s.[i + 2] = '\159' -> 3
    | '\227' when i + 2 < n && s.[i + 1] = '\128' && s.[i + 2] = '\128' -> 3
    | _ -> 0

let trim s =
  let n = String.length s in
  let i = ref 0 in
  let rec skip_front () =
    let len = whitespace_prefix_len s !i in
    if len > 0 then begin
      i := !i + len;
      skip_front ()
    end
  in
  skip_front ();
  (* Trim from the back by scanning the remaining prefix once and
     remembering the end of the last non-whitespace run. *)
  let last = ref !i in
  let j = ref !i in
  while !j < n do
    let len = whitespace_prefix_len s !j in
    if len > 0 then j := !j + len
    else begin
      (* one UTF-8 code point *)
      let step =
        let c = Char.code s.[!j] in
        if c < 0x80 then 1 else if c < 0xE0 then 2
        else if c < 0xF0 then 3
        else 4
      in
      j := min n (!j + step);
      last := !j
    end
  done;
  if !last <= !i then "" else String.sub s !i (!last - !i)

let trim_is_empty s = trim s = ""

let is_ascii_hexdigit c =
  ('0' <= c && c <= '9') || ('a' <= c && c <= 'f') || ('A' <= c && c <= 'F')

(* ---------- result / error envelopes ---------- *)

let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]
let err_json e = J.obj [ ("ok", J.bool false); ("error", e) ]
let variant name = J.obj [ ("variant", J.str name) ]

let variant_with name fields =
  J.obj (("variant", J.str name) :: fields)

let mutation_invalid_request = variant "InvalidRequest"

let mutation_outcome_unknown inner =
  variant_with "OutcomeUnknown" [ ("error", inner) ]

let invalid_response = variant "InvalidResponse"

let unsupported_response what =
  variant_with "UnsupportedResponse" [ ("message", J.str what) ]

let io_error message =
  variant_with "Io" [ ("message", J.str message) ]

(* classify_archive_error (activation.rs): an OutcomeUnknown Rpc
   whose protocol-error details struct carries
   errorType="thread_archived" for this exact thread id becomes
   ThreadArchived; anything else passes through unchanged. *)
let classify_archive_error error thread_id =
  let inner =
    match field_string "variant" error with
    | Some "OutcomeUnknown" -> field_or_null "error" error
    | _ -> error
  in
  let details =
    match field "details" inner with
    | Some _ as d -> d
    | None -> field "data" inner
  in
  match details with
  | Some d
    when field_string "errorType" d = Some "thread_archived"
         && field_string "threadId" d = Some thread_id ->
      variant_with "ThreadArchived" [ ("thread_id", J.str thread_id) ]
  | _ -> error

(* A mutation RPC outcome: injected mutate_error wins, then an
   injected generic error; otherwise the send succeeded and the
   caller decodes the (injected or synthesized) response. *)
let mutation_error params =
  match injected "mutate_error" params with
  | Some e -> Some e
  | None -> injected "error" params

(* ---------- upstream constants (verbatim) ---------- *)

let request_timeout_secs = 150
let max_message_bytes = 64 * 1024 * 1024
let model_catalog_timeout_secs = 10
let catalog_timeout_secs = 10
let environment_file_timeout_secs = 30
let default_environment_config_id = "asenvcfg_base"
let max_attachment_message_bytes = (4 * 1024 * 1024) - (256 * 1024)
let chatgpt_account_id_header = "chatgpt-account-id"
let sec_websocket_protocol_header = "sec-websocket-protocol"
let realtime_subprotocol = "codex-app-server"
let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let fedramp_chatgpt_base_url = "https://gov.chatgpt.com/backend-api/"

let rpc_path method_name =
  "/oaiproto.codex_app_server_backend.ThreadService/" ^ method_name

(* transcript notification tags (transcript.rs) *)
let tag_thread_started = 2
let tag_thread_status_changed = 3
let tag_thread_archived = 4
let tag_thread_unarchived = 6
let tag_thread_name_updated = 10
let tag_thread_settings_updated = 19
let tag_turn_started = 21
let tag_turn_completed = 23

(* ---------- activation: from_settings and friends ---------- *)

(* required / nonempty (activation.rs) *)
let required_field name j =
  match field name j with
  | Some J.Null | None -> Error invalid_response
  | Some v -> Ok v

let nonempty_field name j =
  match required_field name j with
  | Error _ as e -> e
  | Ok v -> (
      match string_of_json v with
      | Some "" | None -> Error invalid_response
      | Some s -> Ok s)

let values_list j =
  match j with
  | J.Arr _ -> list_of_json j
  | J.Obj _ -> list_of_json (field_or_null "values" j)
  | _ -> []

let opt_values_field name j =
  match field name j with
  | Some J.Null | None -> []
  | Some v -> values_list v

(* parse_collaboration_mode: settings required, model nonempty,
   mode 1=Plan / 2=Default, anything else unsupported. *)
let parse_collaboration_mode value =
  match required_field "settings" value with
  | Error _ as e -> e
  | Ok settings -> (
      match nonempty_field "model" settings with
      | Error _ as e -> e
      | Ok model -> (
          let parsed_settings =
            J.obj
              [
                ("model", J.str model);
                ("reasoning_effort", field_or_null "reasoning_effort" settings);
                ( "developer_instructions",
                  field_or_null "developer_instructions" settings );
              ]
          in
          match required_field "mode" value with
          | Error _ as e -> e
          | Ok mode -> (
              match int_of_json (-1) mode with
              | 1 ->
                  Ok
                    (J.obj
                       [
                         ("variant", J.str "Plan");
                         ("settings", parsed_settings);
                       ])
              | 2 ->
                  Ok
                    (J.obj
                       [
                         ("variant", J.str "Default");
                         ("settings", parsed_settings);
                       ])
              | _ -> Error (unsupported_response "collaboration mode"))))

(* parse_approval: Simple 1=UnlessTrusted 2=OnRequest 3=Never,
   other simple codes unsupported; Granular requires
   sandbox_approval/rules/mcp_elicitations, skill_approval and
   request_permissions default false. *)
let rec parse_approval value =
  let simple code =
    match code with
    | 1 -> Ok (variant "UnlessTrusted")
    | 2 -> Ok (variant "OnRequest")
    | 3 -> Ok (variant "Never")
    | _ -> Error (unsupported_response "approval policy")
  in
  match value with
  | J.Num _ -> simple (int_of_json (-1) value)
  | J.Str name -> Ok (variant name)
  | J.Obj _ -> (
      match field "value" value with
      | Some (J.Num _ as code) -> simple (int_of_json (-1) code)
      | Some inner -> (
          match field_string "variant" inner with
          | Some "Simple" -> simple (int_of_json (-1) (field_or_null "value" inner))
          | Some "Granular" -> (
              let wrapper =
                match field "granular" inner with
                | Some _ as g -> g
                | None -> field "value" inner
              in
              match wrapper with
              | None -> Error invalid_response
              | Some wrapper -> (
                  let granular =
                    match field "granular" wrapper with
                    | Some g -> g
                    | None -> wrapper
                  in
                  match
                    ( required_field "sandbox_approval" granular,
                      required_field "rules" granular,
                      required_field "mcp_elicitations" granular )
                  with
                  | Ok sandbox_approval, Ok rules, Ok mcp_elicitations ->
                      Ok
                        (variant_with "Granular"
                           [
                             ("sandbox_approval", sandbox_approval);
                             ("rules", rules);
                             ( "skill_approval",
                               J.bool
                                 (bool_of_json false
                                    (field_or_null "skill_approval" granular))
                             );
                             ( "request_permissions",
                               J.bool
                                 (bool_of_json false
                                    (field_or_null "request_permissions"
                                       granular)) );
                             ("mcp_elicitations", mcp_elicitations);
                           ])
                  | _ -> Error invalid_response))
          | _ -> (
              (* a bare granular object *)
              match field "granular" value with
              | Some _ ->
                  parse_approval
                    (J.obj
                       [
                         ( "value",
                           J.obj
                             [
                               ("variant", J.str "Granular");
                               ("value", value);
                             ] );
                       ])
              | None -> Error invalid_response))
      | None -> Error invalid_response)
  | _ -> Error invalid_response

(* parse_reviewer: 1=User, 2|3=AutoReview, else unsupported. *)
let parse_reviewer value =
  match value with
  | J.Str name -> Ok (variant name)
  | _ -> (
      match int_of_json (-1) value with
      | 1 -> Ok (variant "User")
      | 2 | 3 -> Ok (variant "AutoReview")
      | _ -> Error (unsupported_response "approvals reviewer"))

(* parse_sandbox: DangerFullAccess / ReadOnly(network_access
   default false) / ExternalSandbox(network 1|absent=Restricted,
   2=Enabled, else unsupported) / WorkspaceWrite(roots default [],
   flags default false). *)
let parse_sandbox value =
  let inner =
    match field "value" value with Some v -> v | None -> value
  in
  let variant_name =
    match field_string "variant" inner with
    | Some _ as v -> v
    | None -> string_of_json inner
  in
  let policy =
    match field "value" inner with
    | Some (J.Obj _ as p) -> p
    | _ -> inner
  in
  match variant_name with
  | Some "DangerFullAccess" -> Ok (variant "DangerFullAccess")
  | Some "ReadOnly" ->
      Ok
        (variant_with "ReadOnly"
           [
             ( "network_access",
               J.bool
                 (bool_of_json false (field_or_null "network_access" policy))
             );
           ])
  | Some "ExternalSandbox" -> (
      match field "network_access" policy with
      | None | Some J.Null ->
          Ok
            (variant_with "ExternalSandbox"
               [ ("network_access", variant "Restricted") ])
      | Some code -> (
          match int_of_json (-1) code with
          | 1 ->
              Ok
                (variant_with "ExternalSandbox"
                   [ ("network_access", variant "Restricted") ])
          | 2 ->
              Ok
                (variant_with "ExternalSandbox"
                   [ ("network_access", variant "Enabled") ])
          | _ -> Error (unsupported_response "external network policy")))
  | Some "WorkspaceWrite" ->
      Ok
        (variant_with "WorkspaceWrite"
           [
             ( "writable_roots",
               J.arr (opt_values_field "writable_roots" policy) );
             ( "network_access",
               J.bool
                 (bool_of_json false (field_or_null "network_access" policy))
             );
             ( "exclude_tmpdir_env_var",
               J.bool
                 (bool_of_json false
                    (field_or_null "exclude_tmpdir_env_var" policy)) );
             ( "exclude_slash_tmp",
               J.bool
                 (bool_of_json false
                    (field_or_null "exclude_slash_tmp" policy)) );
           ])
  | _ -> Error invalid_response

(* parse_status (activation.rs): NotLoaded/Idle/SystemError, or
   Active with required flag list 1=WaitingOnApproval
   2=WaitingOnUserInput, other flags unsupported. *)
let parse_status value =
  let inner =
    match field "value" value with Some v -> v | None -> value
  in
  let variant_name =
    match field_string "variant" inner with
    | Some _ as v -> v
    | None -> string_of_json inner
  in
  match variant_name with
  | Some ("NotLoaded" | "Idle" | "SystemError") as name ->
      Ok (variant (Option.get name))
  | Some "Active" -> (
      let active =
        match field "value" inner with
        | Some (J.Obj _ as a) -> a
        | _ -> inner
      in
      match required_field "active_flags" active with
      | Error _ as e -> e
      | Ok flags ->
          let rec map_flags = function
            | [] -> Ok []
            | flag :: rest -> (
                let parsed =
                  match flag with
                  | J.Str name -> Ok (variant name)
                  | _ -> (
                      match int_of_json (-1) flag with
                      | 1 -> Ok (variant "WaitingOnApproval")
                      | 2 -> Ok (variant "WaitingOnUserInput")
                      | _ ->
                          Error (unsupported_response "thread active flag"))
                in
                match (parsed, map_flags rest) with
                | Ok p, Ok ps -> Ok (p :: ps)
                | Error _ as e, _ -> e
                | _, (Error _ as e) -> e)
          in
          match map_flags (values_list flags) with
          | Ok parsed ->
              Ok
                (variant_with "Active"
                   [ ("active_flags", J.arr parsed) ])
          | Error _ as e -> e)
  | _ -> Error invalid_response

(* ThreadActivation::from_settings: thread required and decoded,
   session_id/model_provider on the thread nonempty, then every
   settings field in upstream order; service_tier is a nullable
   string (String arm keeps, Null/absent drops), list fields
   default empty, active_permission_profile id nonempty. *)
let from_settings_result response =
  match required_field "thread" response with
  | Error _ as e -> e
  | Ok thread -> (
      let session_id = string_or_empty (field_or_null "session_id" thread) in
      let thread_provider =
        string_or_empty (field_or_null "model_provider" thread)
      in
      if session_id = "" || thread_provider = "" then
        Error invalid_response
      else
        let collaboration =
          match field "collaboration_mode" response with
          | None | Some J.Null -> Ok J.Null
          | Some mode -> parse_collaboration_mode mode
        in
        match
          ( collaboration,
            nonempty_field "model" response,
            nonempty_field "model_provider" response,
            nonempty_field "cwd" response )
        with
        | Ok collaboration_mode, Ok model, Ok model_provider, Ok cwd -> (
            let service_tier =
              match field "service_tier" response with
              | None | Some J.Null -> J.Null
              | Some (J.Str s) -> J.str s
              | Some wrapper -> (
                  match field "value" wrapper with
                  | Some (J.Str s) -> J.str s
                  | Some inner -> (
                      match field_string "variant" inner with
                      | Some "String" ->
                          opt_string_json (field_string "value" inner)
                      | _ -> J.Null)
                  | None -> J.Null)
            in
            let profile =
              match field "active_permission_profile" response with
              | None | Some J.Null -> Ok J.Null
              | Some p -> (
                  match nonempty_field "id" p with
                  | Ok id ->
                      Ok
                        (J.obj
                           [
                             ("id", J.str id);
                             ("extends", field_or_null "extends" p);
                           ])
                  | Error _ as e -> e)
            in
            let approval =
              match required_field "approval_policy" response with
              | Ok v -> parse_approval v
              | Error _ as e -> e
            in
            let reviewer =
              match required_field "approvals_reviewer" response with
              | Ok v -> parse_reviewer v
              | Error _ as e -> e
            in
            let sandbox =
              match required_field "sandbox" response with
              | Ok v -> parse_sandbox v
              | Error _ as e -> e
            in
            match (approval, reviewer, sandbox, profile) with
            | Ok approval_policy, Ok approvals_reviewer, Ok sandbox, Ok profile
              ->
                Ok
                  (J.obj
                     [
                       ("thread", thread);
                       ("collaboration_mode", collaboration_mode);
                       ("model", J.str model);
                       ("model_provider", J.str model_provider);
                       ("service_tier", service_tier);
                       ("cwd", J.str cwd);
                       ( "instruction_sources",
                         J.arr (opt_values_field "instruction_sources" response)
                       );
                       ( "runtime_workspace_roots",
                         J.arr
                           (opt_values_field "runtime_workspace_roots" response)
                       );
                       ("approval_policy", approval_policy);
                       ("approvals_reviewer", approvals_reviewer);
                       ("sandbox", sandbox);
                       ("active_permission_profile", profile);
                       ( "reasoning_effort",
                         field_or_null "reasoning_effort" response );
                       ( "turns_backwards_cursor",
                         field_or_null "turns_backwards_cursor" response );
                       ( "items_backwards_cursor",
                         field_or_null "items_backwards_cursor" response );
                     ])
            | Error _ as e, _, _, _ -> e
            | _, (Error _ as e), _, _ -> e
            | _, _, (Error _ as e), _ -> e
            | _, _, _, (Error _ as e) -> e)
        | Error _ as e, _, _, _ -> e
        | _, (Error _ as e), _, _ -> e
        | _, _, (Error _ as e), _ -> e
        | _, _, _, (Error _ as e) -> e)

let from_settings_json ~response =
  match from_settings_result response with
  | Ok settings -> ok_value settings
  | Error e -> err_json e

(* A synthesized valid UpdateConfigResponse echoing the thread id,
   used when no response outcome is injected. *)
let default_settings_response thread_id =
  J.obj
    [
      ( "thread",
        J.obj
          [
            ("id", J.str thread_id);
            ("session_id", J.str thread_id);
            ("model_provider", J.str "openai");
          ] );
      ("model", J.str "gpt-5");
      ("model_provider", J.str "openai");
      ("cwd", J.str "/");
      ("approval_policy", J.int 2);
      ("approvals_reviewer", J.int 1);
      ( "sandbox",
        J.obj
          [
            ( "value",
              J.obj
                [
                  ("variant", J.str "WorkspaceWrite");
                  ("value", J.obj []);
                ] );
          ] );
    ]

(* activate: trim-empty id is InvalidRequest before any RPC;
   UpdateConfig{exclude_turns:true} mutation errors pass through
   classify_archive_error; decode failure and from_settings
   failure are OutcomeUnknown; the returned thread id must match
   the requested id exactly.  Never retried. *)
let activate_json ~thread_id =
  let id = string_param "thread_id" thread_id in
  if trim_is_empty id then err_json mutation_invalid_request
  else
    match mutation_error [ thread_id ] with
    | Some e -> err_json (classify_archive_error e id)
    | None ->
        if injected_bool "decode_error" [ thread_id ] then
          err_json (mutation_outcome_unknown invalid_response)
        else
          let response =
            match injected "response" [ thread_id ] with
            | Some r -> r
            | None -> default_settings_response id
          in
          match from_settings_result response with
          | Error e -> err_json (mutation_outcome_unknown e)
          | Ok settings ->
              let returned_id =
                string_or_empty
                  (field_or_null "id" (field_or_null "thread" settings))
              in
              if returned_id <> id then
                err_json (mutation_outcome_unknown invalid_response)
              else
                J.obj
                  [
                    ("ok", J.bool true);
                    ("value", settings);
                    ("request_path", J.str (rpc_path "UpdateConfig"));
                    ("exclude_turns", J.bool true);
                  ]

(* discover_thread: Rpc status 5 (NotFound) or 7 (PermissionDenied)
   on the read is Ok(None), other read errors propagate; metadata
   (archived, discoverable) must be exactly (false, true) to
   resolve, (true, _) or (_, false) is Ok(None), anything else
   (including missing flags) is InvalidResponse; unread comes
   from read_state.first_unread presence. *)
let discover_thread_json ~thread_id =
  let id = string_param "thread_id" thread_id in
  let read_error =
    match injected "read_error" [ thread_id ] with
    | Some _ as e -> e
    | None -> injected "error" [ thread_id ]
  in
  match read_error with
  | Some e ->
      let code =
        match field "code" e with
        | Some c -> int_of_json (-1) c
        | None -> int_of_json (-1) (field_or_null "status_code" e)
      in
      if field_string "variant" e = Some "Rpc" && (code = 5 || code = 7)
      then ok_value J.Null
      else err_json e
  | None ->
      if injected_bool "decode_error" [ thread_id ] then
        err_json invalid_response
      else
        let metadata =
          match injected "metadata" [ thread_id ] with
          | Some m -> m
          | None -> (
              match injected "response" [ thread_id ] with
              | Some r -> r
              | None ->
                  J.obj
                    [ ("archived", J.bool false); ("discoverable", J.bool true) ])
        in
        let archived =
          match field "archived" metadata with
          | Some (J.Bool b) -> Some b
          | _ -> None
        in
        let discoverable =
          match field "discoverable" metadata with
          | Some (J.Bool b) -> Some b
          | _ -> None
        in
        match (archived, discoverable) with
        | Some false, Some true ->
            let unread =
              match field "read_state" metadata with
              | Some state ->
                  (match field "first_unread" state with
                  | Some J.Null | None -> false
                  | Some _ -> true)
              | None -> false
            in
            let thread =
              match field "thread" metadata with
              | Some t -> t
              | None -> J.obj [ ("id", J.str id) ]
            in
            if string_or_empty (field_or_null "id" thread) <> id then
              err_json invalid_response
            else
              ok_value
                (J.obj
                   [ ("thread", thread); ("unread", J.bool unread) ])
        | Some true, _ | _, Some false -> ok_value J.Null
        | _ -> err_json invalid_response

(* move_thread_to_section: only the thread id is trim-validated;
   an absent section removes placement, before_thread_id rides
   verbatim. *)
let move_thread_to_section_json ~thread_id ~section_id ~before_thread_id =
  let id = string_param "thread_id" thread_id in
  if trim_is_empty id then err_json mutation_invalid_request
  else
    match mutation_error [ thread_id; section_id; before_thread_id ] with
    | Some e -> err_json e
    | None ->
        if injected_bool "decode_error" [ thread_id ] then
          err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("request_path", J.str (rpc_path "MoveThreadToSection"));
              ( "request",
                J.obj
                  [
                    ("thread_id", J.str id);
                    ("section_id", opt_string_json (opt_string_of_json section_id));
                    ( "before_thread_id",
                      opt_string_json (opt_string_of_json before_thread_id) );
                  ] );
            ]

(* ---------- environments ---------- *)

(* list_saved_environment_scope page filter: version_revision > 1,
   latest_ready_version_id present, status ready|pending|failed,
   id nonempty and not the default config id, name trim-nonempty;
   workspace_shared is set from the scope, not the payload. *)
let saved_environment_of_entry scope entry =
  let config =
    match field "environment" entry with Some c -> c | None -> entry
  in
  let revision_ok =
    match field "version_revision" entry with
    | Some r -> int64_of_json 0L r > 1L
    | None -> false
  in
  let ready_ok =
    match field "latest_ready_version_id" entry with
    | Some J.Null | None -> false
    | Some _ -> true
  in
  let status = string_or_empty (field_or_null "status" entry) in
  let id = string_or_empty (field_or_null "id" config) in
  let name = string_or_empty (field_or_null "name" config) in
  if
    revision_ok && ready_ok
    && (status = "ready" || status = "pending" || status = "failed")
    && id <> "" && id <> default_environment_config_id
    && not (trim_is_empty name)
  then
    Some
      (J.obj
         [
           ("id", J.str id);
           ("name", J.str name);
           ("workspace_shared", J.bool (scope = "workspace"));
         ])
  else None

(* One scope's pagination: pages follow next_cursor, a repeated
   cursor is EnvironmentCatalogUnavailable, as is any fetch/parse
   failure.  Injected pages ride as {user_pages:[...],
   workspace_pages:[...]} or a flat {pages:[...]} for user. *)
let list_saved_environment_scope scope pages =
  let rec go seen_cursors acc = function
    | [] -> Ok (List.rev acc)
    | page :: rest ->
        if injected_bool "error" [ page ] then
          Error (variant "EnvironmentCatalogUnavailable")
        else
          let entries = list_of_json (field_or_null "data" page) in
          let kept =
            List.filter_map (saved_environment_of_entry scope) entries
          in
          let acc = List.rev_append kept acc in
          (match field "next_cursor" page with
          | None | Some J.Null -> Ok (List.rev acc)
          | Some cursor_json -> (
              let cursor = string_or_empty cursor_json in
              if List.mem cursor seen_cursors then
                Error (variant "EnvironmentCatalogUnavailable")
              else go (cursor :: seen_cursors) acc rest))
  in
  go [] [] pages

(* list_saved_environments: user scope then workspace scope under
   one 10s catalog timeout, deduped by id keeping the first
   (personal) occurrence; timeout/failure is
   EnvironmentCatalogUnavailable. *)
let list_saved_environments_with ~state =
  if injected_bool "timeout" [ state ] then
    err_json (variant "EnvironmentCatalogUnavailable")
  else
    let pages_for scope =
      match field (scope ^ "_pages") state with
      | Some p -> list_of_json p
      | None ->
          if scope = "user" then
            list_of_json (field_or_null "pages" state)
          else []
    in
    match list_saved_environment_scope "user" (pages_for "user") with
    | Error e -> err_json e
    | Ok user -> (
        match
          list_saved_environment_scope "workspace" (pages_for "workspace")
        with
        | Error e -> err_json e
        | Ok workspace ->
            let seen = ref [] in
            let deduped =
              List.filter
                (fun env ->
                  let id = string_or_empty (field_or_null "id" env) in
                  if List.mem id !seen then false
                  else begin
                    seen := id :: !seen;
                    true
                  end)
                (user @ workspace)
            in
            J.obj
              [
                ("ok", J.bool true);
                ("value", J.arr deduped);
                ("timeout_secs", J.int catalog_timeout_secs);
                ("scopes", J.arr [ J.str "user"; J.str "workspace" ]);
              ])

let list_saved_environments_json () =
  list_saved_environments_with ~state:(J.obj [])

(* read_environment_file: environment_id "", "." or ".." is
   FilePreviewUnavailable before any request; the URL path is
   replaced with v1/environments/<id>/file, root/path ride as
   query pairs, x-openai-product-sku: codex, 30s timeout; send
   failure or non-200 is FilePreviewUnavailable, an over-max_bytes
   body is FilePreviewTooLarge. *)
let read_environment_file_json ~environment_id ~root ~path ~max_bytes =
  let id = string_param "environment_id" environment_id in
  let params = [ environment_id; root; path; max_bytes ] in
  if id = "" || id = "." || id = ".." then
    err_json (variant "FilePreviewUnavailable")
  else if injected_bool "url_error" params then
    err_json (variant "InvalidEndpoint")
  else
    let status =
      match injected "http_status" params with
      | Some s -> int_of_json 200 s
      | None -> 200
    in
    if injected_bool "send_error" params || status <> 200 then
      err_json (variant "FilePreviewUnavailable")
    else
      let body = injected "body" params in
      let body_len =
        match body with
        | Some (J.Str s) -> String.length s
        | Some (J.Arr xs) -> List.length xs
        | _ -> (
            match injected "body_len" params with
            | Some n -> int_of_json 0 n
            | None -> 0)
      in
      let limit = int_of_json max_int max_bytes in
      if body_len > limit then err_json (variant "FilePreviewTooLarge")
      else
        J.obj
          [
            ("ok", J.bool true);
            ("value", Option.value body ~default:(J.str ""));
            ( "url_path",
              J.str ("/v1/environments/" ^ id ^ "/file") );
            ( "query",
              J.obj
                [
                  ("root", J.str (string_param "root" root));
                  ("path", J.str (string_param "path" path));
                ] );
            ("header_x_openai_product_sku", J.str "codex");
            ("timeout_secs", J.int environment_file_timeout_secs);
          ]

(* fork_thread: thread id and (when present) last_turn_id are
   trim-validated; the fork config pins deferred_executor=true;
   the acknowledgement must decode to a thread forked from this
   id, not ephemeral, listing_scope absent or 1, with a
   trim-nonempty id different from the source — anything else is
   OutcomeUnknown(InvalidResponse), never a retryable failure. *)
let fork_thread_json ~thread_id ~last_turn_id =
  let id = string_param "thread_id" thread_id in
  let last = opt_string_of_json last_turn_id in
  if
    trim_is_empty id
    || (match last with Some l -> trim_is_empty l | None -> false)
  then err_json mutation_invalid_request
  else
    match mutation_error [ thread_id; last_turn_id ] with
    | Some e -> err_json (classify_archive_error e id)
    | None ->
        let response =
          match injected "response" [ thread_id; last_turn_id ] with
          | Some r -> r
          | None ->
              J.obj
                [
                  ( "thread",
                    J.obj
                      [
                        ("id", J.str (id ^ "-fork"));
                        ("forked_from_id", J.str id);
                      ] );
                ]
        in
        let thread = field_or_null "thread" response in
        let forked_from = field_string "forked_from_id" thread in
        let ephemeral =
          match field "ephemeral" thread with
          | Some (J.Bool b) -> Some b
          | _ -> None
        in
        let listing_scope =
          match field "listing_scope" thread with
          | Some J.Null | None -> None
          | Some v -> Some (int_of_json (-1) v)
        in
        let new_id = field_string "id" thread in
        let accepted =
          (not (injected_bool "decode_error" [ thread_id ]))
          && forked_from = Some id
          && ephemeral <> Some true
          && (listing_scope = None || listing_scope = Some 1)
          &&
          match new_id with
          | Some n -> not (trim_is_empty n) && n <> id
          | None -> false
        in
        if not accepted then
          err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("value", J.str (Option.get new_id));
              ("request_path", J.str (rpc_path "Fork"));
              ( "request",
                J.obj
                  [
                    ("thread_id", J.str id);
                    ("last_turn_id", opt_string_json last);
                    ( "config",
                      J.obj
                        [
                          ( "features",
                            J.obj
                              [
                                ( "flags",
                                  J.obj
                                    [ ("deferred_executor", J.bool true) ] );
                              ] );
                        ] );
                  ] );
            ]

(* list_turns: the page cursor/limit/order/access ride verbatim
   into TurnsRequest; decode failure of the page or any turn is
   InvalidResponse.  Order/access codes: Ascending/Default are
   the registered defaults when absent. *)
let list_turns_json ~request =
  let thread_id = string_or_empty (field_or_null "thread_id" request) in
  let page = field_or_null "page" request in
  match injected "error" [ request ] with
  | Some e -> err_json e
  | None ->
      if injected_bool "decode_error" [ request ] then
        err_json invalid_response
      else
        let response =
          match injected "response" [ request ] with
          | Some r -> r
          | None ->
              J.obj
                [
                  ("thread_id", J.str thread_id);
                  ("data", J.arr []);
                  ("next_cursor", J.Null);
                  ("backwards_cursor", J.Null);
                ]
        in
        J.obj
          [
            ("ok", J.bool true);
            ("value", response);
            ("request_path", J.str (rpc_path "ListTurns"));
            ( "request",
              J.obj
                [
                  ("thread_id", J.str thread_id);
                  ("cursor", field_or_null "cursor" page);
                  ("limit", field_or_null "limit" page);
                  ("order", field_or_null "order" page);
                  ("access", field_or_null "access" page);
                ] );
          ]

(* ---------- lib.rs client本体 ---------- *)

(* matches_account: the bound chatgpt-account-id header must be
   present and exactly equal; absent never matches, not even an
   empty account id.  The bound value is compared, never echoed. *)
let matches_account_json ~account_id =
  let account = string_param "account_id" account_id in
  let bound =
    match state_string "bound_account_id" [ account_id ] with
    | Some _ as b -> b
    | None -> (
        match injected "headers" [ account_id ] with
        | Some headers -> field_string chatgpt_account_id_header headers
        | None -> None)
  in
  J.bool (match bound with Some b -> b = account | None -> false)

(* model_catalog_is_current: the factory network policy must
   still acquire the bound model-catalog URL. *)
let model_catalog_is_current_with ~state =
  let denied = injected_bool "policy_denied" [ state ] in
  let acquire_ok =
    match field "acquire_ok" state with
    | Some (J.Bool b) -> b
    | _ -> not denied
  in
  J.bool acquire_ok

let model_catalog_is_current_json () =
  model_catalog_is_current_with ~state:(J.obj [])

(* read_thread_name: read payload, decode, the thread id must
   match exactly, then the saved name (possibly absent). *)
let read_thread_name_json ~thread_id =
  let id = string_param "thread_id" thread_id in
  match injected "read_error" [ thread_id ] with
  | Some e -> err_json e
  | None ->
      if injected_bool "decode_error" [ thread_id ] then
        err_json invalid_response
      else
        let thread =
          match injected "response" [ thread_id ] with
          | Some r -> field_or_null "thread" r
          | None -> J.obj [ ("id", J.str id); ("name", J.Null) ]
        in
        if field_string "id" thread <> Some id then
          err_json invalid_response
        else ok_value (field_or_null "name" thread)

(* set_thread_name / archive_thread: trim-empty inputs are
   InvalidRequest; EmptyResponse decode failure is
   OutcomeUnknown(InvalidResponse). *)
let set_thread_name_json ~thread_id ~name =
  let id = string_param "thread_id" thread_id in
  let saved_name = string_param "name" name in
  if trim_is_empty id || trim_is_empty saved_name then
    err_json mutation_invalid_request
  else
    match mutation_error [ thread_id; name ] with
    | Some e -> err_json e
    | None ->
        if injected_bool "decode_error" [ thread_id ] then
          err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("request_path", J.str (rpc_path "SetThreadName"));
              ( "request",
                J.obj
                  [ ("thread_id", J.str id); ("name", J.str saved_name) ] );
            ]

let archive_thread_json ~thread_id =
  let id = string_param "thread_id" thread_id in
  if trim_is_empty id then err_json mutation_invalid_request
  else
    match mutation_error [ thread_id ] with
    | Some e -> err_json e
    | None ->
        if injected_bool "decode_error" [ thread_id ] then
          err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("request_path", J.str (rpc_path "ArchiveThread"));
              ("request", J.obj [ ("thread_id", J.str id) ]);
            ]

(* unarchive_thread: restores without resuming; the decoded
   snapshot id must match, decode/id failure is OutcomeUnknown. *)
let unarchive_thread_json ~thread_id =
  let id = string_param "thread_id" thread_id in
  if trim_is_empty id then err_json mutation_invalid_request
  else
    match mutation_error [ thread_id ] with
    | Some e -> err_json e
    | None ->
        let thread =
          match injected "response" [ thread_id ] with
          | Some r -> field_or_null "thread" r
          | None -> J.obj [ ("id", J.str id) ]
        in
        if
          injected_bool "decode_error" [ thread_id ]
          || field_string "id" thread <> Some id
        then err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("value", thread);
              ("request_path", J.str (rpc_path "UnarchiveThread"));
            ]

(* upload_feedback_with_history: explicit-consent export, sent
   once with include_logs=true and internal_safety_share_consent
   "v1"; the returned Sentry event id must be exactly 32 ASCII
   hex digits or the outcome is unknown. *)
let upload_feedback_with_history_json ~thread_id ~classification ~reason =
  let id = string_param "thread_id" thread_id in
  if trim_is_empty id then err_json mutation_invalid_request
  else
    match mutation_error [ thread_id; classification; reason ] with
    | Some e -> err_json e
    | None ->
        let sentry_id =
          match injected_string "sentry_event_id" [ thread_id ] with
          | Some s -> s
          | None -> (
              match injected "response" [ thread_id ] with
              | Some r ->
                  string_or_empty (field_or_null "sentry_event_id" r)
              | None -> String.make 32 '0')
        in
        let valid_id =
          String.length sentry_id = 32
          && (let rec all i =
                i >= 32 || (is_ascii_hexdigit sentry_id.[i] && all (i + 1))
              in
              all 0)
        in
        if injected_bool "decode_error" [ thread_id ] || not valid_id then
          err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("value", J.str sentry_id);
              ("request_path", J.str (rpc_path "UploadFeedback"));
              ( "request",
                J.obj
                  [
                    ("thread_id", J.str id);
                    ( "classification",
                      J.str (string_param "classification" classification) );
                    ("reason", opt_string_json (opt_string_of_json reason));
                    ("include_logs", J.bool true);
                    ("internal_safety_share_consent", J.str "v1");
                  ] );
            ]

(* ---------- prewarm ---------- *)

(* The managed-environment arm: Saved(id) pins that config id;
   Project pins the default config id with cwd + repository
   overrides + name; absent environment is the default (empty)
   managed environment, and deferred_environment is Some(true)
   exactly when an environment was supplied. *)
let managed_environment environment =
  match environment with
  | J.Null -> (J.obj [], false)
  | J.Obj _ -> (
      let variant_name =
        match field_string "variant" environment with
        | Some _ as v -> v
        | None -> field_string "kind" environment
      in
      match variant_name with
      | Some "Saved" ->
          let id =
            match field_string "id" environment with
            | Some _ as i -> i
            | None -> field_string "value" environment
          in
          ( J.obj [ ("environment_config_id", opt_string_json id) ],
            true )
      | Some "Project" ->
          let project =
            match field "value" environment with
            | Some (J.Obj _ as p) -> p
            | _ -> environment
          in
          let origin_urls =
            list_of_json (field_or_null "origin_urls" project)
          in
          ( J.obj
              [
                ( "environment_config_id",
                  J.str default_environment_config_id );
                ("cwd", field_or_null "cwd" project);
                ( "overrides",
                  J.obj
                    [
                      ( "repositories",
                        J.obj
                          [
                            ( "values",
                              J.arr
                                (List.map
                                   (fun origin_url ->
                                     J.obj
                                       [
                                         ( "origin_url",
                                           J.str
                                             (string_or_empty origin_url) );
                                       ])
                                   origin_urls) );
                          ] );
                      ("name", field_or_null "name" project);
                    ] );
              ],
            true )
      | _ ->
          (* a bare saved-environment id object *)
          ( J.obj
              [
                ( "environment_config_id",
                  opt_string_json (field_string "id" environment) );
              ],
            true ))
  | J.Str id ->
      (J.obj [ ("environment_config_id", J.str id) ], true)
  | _ -> (J.obj [], false)

(* prewarm_thread_with_service_name: effort becomes
   config.model_reasoning_effort only when present, plugins_mcp
   pins product_sku "codex", service_name rides verbatim for
   originator attribution; the response thread bytes get the
   empty ThreadTurns field (tag 31) prefixed before
   from_settings, and malformed/absent thread is
   InvalidResponse.  Never retried. *)
let prewarm_thread_with_service_name_json ~model ~model_provider
    ~environment ~service_name ~effort =
  let params = [ model; model_provider; environment; service_name; effort ] in
  match mutation_error params with
  | Some e -> err_json e
  | None ->
      let managed, has_environment = managed_environment environment in
      let request =
        J.obj
          [
            ( "config",
              match opt_string_of_json effort with
              | Some e ->
                  J.obj [ ("model_reasoning_effort", J.str e) ]
              | None -> J.Null );
            ("model", opt_string_json (opt_string_of_json model));
            ( "model_provider",
              opt_string_json (opt_string_of_json model_provider) );
            ( "service_name",
              opt_string_json (opt_string_of_json service_name) );
            ( "plugins_mcp",
              J.obj [ ("product_sku", J.str "codex") ] );
            ( "deferred_environment",
              if has_environment then J.bool true else J.Null );
            ( "environments",
              J.obj
                [
                  ( "values",
                    J.arr [ J.obj [ ("managed", managed) ] ] );
                ] );
          ]
      in
      if injected_bool "decode_error" params then
        err_json invalid_response
      else
        let response =
          match injected "response" params with
          | Some r -> r
          | None ->
              default_settings_response
                (Option.value (injected_string "thread_id" params)
                   ~default:"prewarm-thread")
        in
        (match field "thread" response with
        | None | Some J.Null -> err_json invalid_response
        | Some _ -> (
            match from_settings_result response with
            | Error e -> err_json e
            | Ok settings ->
                J.obj
                  [
                    ("ok", J.bool true);
                    ("value", settings);
                    ("request_path", J.str (rpc_path "Prewarm"));
                    ("request", request);
                    ("thread_turns_tag", J.int 31);
                  ]))

(* prewarm_thread: service_name and effort absent. *)
let prewarm_thread_json ~model ~model_provider ~environment =
  prewarm_thread_with_service_name_json ~model ~model_provider ~environment
    ~service_name:J.Null ~effort:J.Null

(* prewarm_default_thread: no environment (ordinary thread, not
   for ephemeral sessions). *)
let prewarm_default_thread_json ~model ~model_provider =
  prewarm_thread_json ~model ~model_provider ~environment:J.Null

(* ---------- realtime attach ---------- *)

(* attach_realtime: refreshed credentials must carry the same
   bound account header as the pinned credentials or
   InvalidCredentials; http catalog URL becomes ws (loopback
   direct dial), anything else wss; path reset to "/",
   sec-websocket-protocol: codex-app-server, tcp_nodelay,
   max_message_size 64MiB, 150s connect timeout; Http rejection
   keeps its status (RealtimeRejected), other connect failures
   and timeout are RealtimeConnect; a missing/unparseable Date
   header is RealtimeClockUnavailable; then the initialize
   exchange (id cloud-voice-initialize, clientInfo codex-tui,
   experimentalApi) must return a result before "initialized"
   is sent, all inside a second 150s timeout. *)
let attach_realtime_json ~refreshed =
  let bound_account = state_string "bound_account_id" [ refreshed ] in
  let refreshed_account =
    match refreshed with
    | J.Null -> bound_account
    | J.Obj _ -> (
        match field "headers" refreshed with
        | Some headers -> field_string chatgpt_account_id_header headers
        | None -> (
            match field_string "account_id" refreshed with
            | Some _ as a -> a
            | None -> bound_account))
    | _ -> bound_account
  in
  if refreshed_account <> bound_account then
    err_json (variant "InvalidCredentials")
  else
    let catalog_url =
      Option.value (state_string "model_catalog_url" [ refreshed ])
        ~default:default_chatgpt_base_url
    in
    let loopback_http = starts_with "http://" catalog_url in
    if injected_bool "url_error" [ refreshed ] then
      err_json (variant "InvalidEndpoint")
    else if injected_bool "connector_error" [ refreshed ] then
      err_json (variant "ClientBuild")
    else if injected_bool "connect_timeout" [ refreshed ] then
      err_json (variant "RealtimeConnect")
    else
      match injected "connect_error" [ refreshed ] with
      | Some e ->
          if field_string "variant" e = Some "Http" then
            err_json
              (variant_with "RealtimeRejected"
                 [ ("status", field_or_null "status" e) ])
          else err_json (variant "RealtimeConnect")
      | None ->
          let date_header =
            match injected_string "date_header" [ refreshed ] with
            | Some _ as d -> d
            | None ->
                if injected_bool "missing_date" [ refreshed ] then None
                else Some "Thu, 01 Jan 1970 00:00:00 GMT"
          in
          (match date_header with
          | None -> err_json (variant "RealtimeClockUnavailable")
          | Some _ ->
              if
                injected_bool "initialize_timeout" [ refreshed ]
                || injected_bool "initialize_no_result" [ refreshed ]
                || injected_bool "initialize_error" [ refreshed ]
              then err_json (variant "RealtimeConnect")
              else
                J.obj
                  [
                    ("ok", J.bool true);
                    ( "value",
                      J.obj
                        [
                          ( "scheme",
                            J.str (if loopback_http then "ws" else "wss") );
                          ("path", J.str "/");
                          ( "loopback_direct",
                            J.bool loopback_http );
                          ("tcp_nodelay", J.bool true);
                          ("max_message_bytes", J.int max_message_bytes);
                          ("connect_timeout_secs", J.int request_timeout_secs);
                          ( "header_sec_websocket_protocol",
                            J.str realtime_subprotocol );
                          ( "initialize",
                            J.obj
                              [
                                ("id", J.str "cloud-voice-initialize");
                                ("method", J.str "initialize");
                                ( "params",
                                  J.obj
                                    [
                                      ( "clientInfo",
                                        J.obj
                                          [
                                            ("name", J.str "codex-tui");
                                            ( "version",
                                              J.str
                                                (Option.value
                                                   (injected_string "version"
                                                      [ refreshed ])
                                                   ~default:"") );
                                          ] );
                                      ( "capabilities",
                                        J.obj
                                          [
                                            ( "experimentalApi",
                                              J.bool true );
                                          ] );
                                    ] );
                              ] );
                          ( "initialized",
                            J.obj [ ("method", J.str "initialized") ] );
                        ] );
                  ])

(* estimated_server_time: upgrade-response server time plus the
   monotonic elapsed since receipt. *)
let estimated_server_time_with ~state =
  let server_time = int64_of_json 0L (field_or_null "server_time" state) in
  let elapsed = int64_of_json 0L (field_or_null "elapsed" state) in
  J.int64 (Int64.add server_time elapsed)

let estimated_server_time_json () =
  estimated_server_time_with ~state:(J.obj [])

(* ---------- transcript inventory / status ---------- *)

(* inventory_change: only Notification events; archived /
   unarchived / settings-updated carry a nonempty thread id,
   started / status-changed / name-updated / turn-started /
   turn-completed are a bare Refresh, every other tag (and any
   decode failure) is None. *)
let inventory_change_with ~event =
  let variant_name = field_string "variant" event in
  if variant_name <> None && variant_name <> Some "Notification" then
    J.Null
  else
    match field "tag" event with
    | None -> J.Null
    | Some tag_json ->
        let tag = int_of_json (-1) tag_json in
        if
          tag = tag_thread_archived || tag = tag_thread_unarchived
          || tag = tag_thread_settings_updated
        then
          let params =
            match field "params" event with
            | Some p -> p
            | None -> event
          in
          let id = string_or_empty (field_or_null "thread_id" params) in
          if id = "" || injected_bool "decode_error" [ event ] then J.Null
          else
            let change =
              if tag = tag_thread_archived then "Archived"
              else if tag = tag_thread_settings_updated then
                "SettingsUpdated"
              else "Unarchived"
            in
            variant_with change [ ("thread_id", J.str id) ]
        else if
          tag = tag_thread_started || tag = tag_thread_status_changed
          || tag = tag_thread_name_updated || tag = tag_turn_started
          || tag = tag_turn_completed
        then variant "Refresh"
        else J.Null

let inventory_change_json () = inventory_change_with ~event:(J.obj [])

(* thread_status_for: only a status-changed notification for
   exactly this thread, parsed by parse_status; every mismatch
   or decode failure is None. *)
let thread_status_for_json ~thread_id =
  let id = string_param "thread_id" thread_id in
  let event =
    match injected "event" [ thread_id ] with
    | Some e -> e
    | None -> thread_id
  in
  let variant_name = field_string "variant" event in
  if variant_name <> None && variant_name <> Some "Notification" then
    J.Null
  else
    match field "tag" event with
    | Some tag_json when int_of_json (-1) tag_json = tag_thread_status_changed
      -> (
        let params =
          match field "params" event with Some p -> p | None -> event
        in
        if field_string "thread_id" params <> Some id then J.Null
        else
          match field "status" params with
          | None | Some J.Null -> J.Null
          | Some status -> (
              match parse_status status with
              | Ok parsed -> parsed
              | Error _ -> J.Null))
    | _ -> J.Null

(* ---------- turns ---------- *)

let input_variant input =
  match field_string "variant" input with
  | Some _ as v -> v
  | None -> field_string "kind" input

(* Submission validation, upstream order: trim-empty thread /
   client message id; model/effort/service_tier overrides are
   forbidden in Queue mode; at least one substantive input
   (trim-nonempty text or any image; mentions never count); no
   invalid input (text element byte range outside the text,
   image URL not a data: URL with nonempty payload, trim-empty
   file id, or any mention). *)
let add_user_message_invalid request =
  let thread_id = string_or_empty (field_or_null "thread_id" request) in
  let client_id =
    string_or_empty (field_or_null "client_user_message_id" request)
  in
  let mode =
    match field "mode" request with
    | Some (J.Str m) -> m
    | Some (J.Num n) -> (
        match int_of_string_opt n with
        | Some 1 -> "Steer"
        | Some 2 -> "Queue"
        | Some 3 -> "StartIfIdle"
        | _ -> "")
    | _ -> "StartIfIdle"
  in
  let has_override name =
    match field name request with None | Some J.Null -> false | Some _ -> true
  in
  let inputs = list_of_json (field_or_null "input" request) in
  let substantive input =
    match input_variant input with
    | Some "Text" ->
        not (trim_is_empty (string_or_empty (field_or_null "text" input)))
    | Some "Image" -> true
    | _ -> false
  in
  let invalid_input input =
    match input_variant input with
    | Some "Text" ->
        let text = string_or_empty (field_or_null "text" input) in
        List.exists
          (fun element ->
            let start = int_of_json (-1) (field_or_null "start" element) in
            let stop = int_of_json (-1) (field_or_null "end" element) in
            start < 0 || stop < start || stop > String.length text)
          (list_of_json (field_or_null "text_elements" input))
    | Some "Image" -> (
        let image = field_or_null "image" input in
        match input_variant image with
        | Some "FileId" ->
            trim_is_empty (string_or_empty (field_or_null "value" image))
        | _ ->
            (* Url arm (also the bare-string shape) *)
            let value =
              match image with
              | J.Str s -> s
              | _ -> string_or_empty (field_or_null "value" image)
            in
            (match split_once value "," with
            | None -> true
            | Some (prefix, payload) ->
                let scheme_ok =
                  String.length prefix >= 5
                  && String.lowercase_ascii (String.sub prefix 0 5) = "data:"
                in
                (not scheme_ok) || trim_is_empty payload))
    | _ -> true
  in
  trim_is_empty thread_id || trim_is_empty client_id
  || ((has_override "model" || has_override "effort"
       || has_override "service_tier")
      && mode = "Queue")
  || not (List.exists substantive inputs)
  || List.exists invalid_input inputs

(* Wire construction: skill files become additional_context
   entries skill_file_%03d, kind Untrusted=1; text elements keep
   byte ranges (empty list omitted); image detail Auto=1 Low=2
   High=3 Original=4; service_tier is a nullable string (outer
   absent vs inner Null are distinct); shared access is 1;
   mode Steer=1 Queue=2 StartIfIdle=3. *)
let add_user_message_wire request =
  let skill_files = list_of_json (field_or_null "skill_files" request) in
  let additional_context =
    if skill_files = [] then J.Null
    else
      J.obj
        [
          ( "values",
            J.obj
              (List.mapi
                 (fun index contents ->
                   ( Printf.sprintf "skill_file_%03d" index,
                     J.obj
                       [
                         ("kind", J.int 1);
                         ("value", J.str (string_or_empty contents));
                       ] ))
                 skill_files) );
        ]
  in
  let wire_input input =
    match input_variant input with
    | Some "Image" ->
        let detail =
          match field "detail" input with
          | None | Some J.Null -> J.Null
          | Some (J.Str "Auto") -> J.int 1
          | Some (J.Str "Low") -> J.int 2
          | Some (J.Str "High") -> J.int 3
          | Some (J.Str "Original") -> J.int 4
          | Some (J.Num _ as n) -> n
          | Some _ -> J.Null
        in
        let image = field_or_null "image" input in
        let arm =
          match input_variant image with
          | Some "FileId" -> "FileId"
          | _ -> "Url"
        in
        let value =
          match image with
          | J.Str s -> s
          | _ -> string_or_empty (field_or_null "value" image)
        in
        J.obj
          [
            ( "value",
              J.obj
                [
                  ("variant", J.str "Image");
                  ( "value",
                    J.obj
                      [
                        ("variant", J.str arm);
                        ("detail", detail);
                        ("value", J.str value);
                      ] );
                ] );
          ]
    | _ ->
        let elements =
          list_of_json (field_or_null "text_elements" input)
        in
        J.obj
          [
            ( "value",
              J.obj
                [
                  ("variant", J.str "Text");
                  ("text", field_or_null "text" input);
                  ( "text_elements",
                    if elements = [] then J.Null
                    else
                      J.obj
                        [
                          ( "values",
                            J.arr
                              (List.map
                                 (fun element ->
                                   J.obj
                                     [
                                       ( "byte_range",
                                         J.obj
                                           [
                                             ( "start",
                                               field_or_null "start" element );
                                             ( "end",
                                               field_or_null "end" element );
                                           ] );
                                       ( "placeholder",
                                         field_or_null "placeholder" element );
                                     ])
                                 elements) );
                        ] );
                ] );
          ]
  in
  let mode_code =
    match field "mode" request with
    | Some (J.Str "Steer") -> 1
    | Some (J.Str "Queue") -> 2
    | Some (J.Num n) -> Option.value (int_of_string_opt n) ~default:3
    | _ -> 3
  in
  J.obj
    [
      ("additional_context", additional_context);
      ( "client_user_message_id",
        field_or_null "client_user_message_id" request );
      ( "input",
        J.obj
          [
            ( "values",
              J.arr
                (List.map wire_input
                   (list_of_json (field_or_null "input" request))) );
          ] );
      ("model", field_or_null "model" request);
      ("effort", field_or_null "effort" request);
      ( "service_tier",
        match field "service_tier" request with
        | None -> J.Null
        | Some J.Null ->
            J.obj
              [
                ( "value",
                  J.obj [ ("variant", J.str "Null"); ("value", J.obj []) ] );
              ]
        | Some (J.Str tier) ->
            J.obj
              [
                ( "value",
                  J.obj
                    [ ("variant", J.str "String"); ("value", J.str tier) ] );
              ]
        | Some other -> other );
      ("thread_id", field_or_null "thread_id" request);
      ("turn_trigger", field_or_null "turn_trigger" request);
      ( "access",
        if bool_of_json false (field_or_null "shared_access" request) then
          J.int 1
        else J.Null );
      ("mode", J.int mode_code);
    ]

(* decode_admission: the echoed client_user_message_id must
   match; outcome 3=Duplicate (turn id optional but trim-nonempty
   when present), 1=Started / 2=Steered require a turn with
   trim-nonempty id, 4=Queued requires a submission whose id is
   trim-nonempty and whose client id matches; anything else is
   InvalidResponse. *)
let decode_admission message_id response =
  if field_string "client_user_message_id" response <> Some message_id then
    Error invalid_response
  else
    let outcome = int_of_json (-1) (field_or_null "outcome" response) in
    let turn = field "turn" response in
    if outcome = 3 then
      let turn_id =
        match turn with
        | None | Some J.Null -> Ok J.Null
        | Some t -> (
            match field_string "id" t with
            | None -> Error invalid_response
            | Some id ->
                if trim_is_empty id then Error invalid_response
                else Ok (J.str id))
      in
      match turn_id with
      | Ok id ->
          Ok (variant_with "Duplicate" [ ("turn_id", id) ])
      | Error _ as e -> e
    else
      let turn_ok =
        match turn with
        | None | Some J.Null -> Ok None
        | Some t ->
            if trim_is_empty (string_or_empty (field_or_null "id" t)) then
              Error invalid_response
            else Ok (Some t)
      in
      match turn_ok with
      | Error _ as e -> e
      | Ok turn -> (
          match outcome with
          | 1 | 2 -> (
              match turn with
              | None -> Error invalid_response
              | Some t ->
                  Ok
                    (variant_with
                       (if outcome = 1 then "Started" else "Steered")
                       [ ("turn", t) ]))
          | 4 -> (
              match field "queued_submission" response with
              | None | Some J.Null -> Error invalid_response
              | Some queued ->
                  let submission_id = field_string "id" queued in
                  if
                    (match submission_id with
                    | Some id -> trim_is_empty id
                    | None -> true)
                    || field_string "client_user_message_id" queued
                       <> Some message_id
                  then Error invalid_response
                  else
                    Ok
                      (variant_with "Queued"
                         [
                           ( "submission_id",
                             J.str (Option.get submission_id) );
                         ]))
          | _ -> Error invalid_response)

(* add_user_message: validation above, then the attachment size
   gate — with skill files or any image, an encoded request over
   4MiB-256KiB is InvalidRequest before sending; admission decode
   failure is OutcomeUnknown(InvalidResponse).  Sent once. *)
let add_user_message_json ~request =
  if add_user_message_invalid request then
    err_json mutation_invalid_request
  else
    let wire = add_user_message_wire request in
    let has_attachment =
      list_of_json (field_or_null "skill_files" request) <> []
      || List.exists
           (fun input -> input_variant input = Some "Image")
           (list_of_json (field_or_null "input" request))
    in
    let encoded_len =
      match injected "encoded_len" [ request ] with
      | Some n -> int_of_json 0 n
      | None -> String.length (J.to_string wire)
    in
    if has_attachment && encoded_len > max_attachment_message_bytes then
      err_json mutation_invalid_request
    else
      match mutation_error [ request ] with
      | Some e -> err_json e
      | None ->
          let client_id =
            string_or_empty (field_or_null "client_user_message_id" request)
          in
          let response =
            match injected "response" [ request ] with
            | Some r -> r
            | None ->
                J.obj
                  [
                    ("client_user_message_id", J.str client_id);
                    ("outcome", J.int 1);
                    ( "turn",
                      J.obj [ ("id", J.str "turn-1") ] );
                  ]
          in
          if injected_bool "decode_error" [ request ] then
            err_json (mutation_outcome_unknown invalid_response)
          else
            match decode_admission client_id response with
            | Error e -> err_json (mutation_outcome_unknown e)
            | Ok outcome ->
                J.obj
                  [
                    ("ok", J.bool true);
                    ( "value",
                      J.obj
                        [
                          ( "thread_id",
                            field_or_null "thread_id" request );
                          ("client_user_message_id", J.str client_id);
                          ("outcome", outcome);
                        ] );
                    ("request_path", J.str (rpc_path "AddUserMessage"));
                    ("request", wire);
                  ]

(* interrupt_turn: both ids trim-validated, shared access is 1,
   EmptyResponse decode failure is OutcomeUnknown. *)
let interrupt_turn_json ~request =
  let thread_id = string_or_empty (field_or_null "thread_id" request) in
  let turn_id = string_or_empty (field_or_null "turn_id" request) in
  if trim_is_empty thread_id || trim_is_empty turn_id then
    err_json mutation_invalid_request
  else
    match mutation_error [ request ] with
    | Some e -> err_json e
    | None ->
        if injected_bool "decode_error" [ request ] then
          err_json (mutation_outcome_unknown invalid_response)
        else
          J.obj
            [
              ("ok", J.bool true);
              ("request_path", J.str (rpc_path "InterruptTurn"));
              ( "request",
                J.obj
                  [
                    ("thread_id", J.str thread_id);
                    ("turn_id", J.str turn_id);
                    ( "access",
                      if
                        bool_of_json false
                          (field_or_null "shared_access" request)
                      then J.int 1
                      else J.Null );
                  ] );
            ]

let codex_provider_cloud_thread_client_root_registry_count = 24
