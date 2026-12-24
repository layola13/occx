(* Protocol round 19, part 3: app-server v2 thread_data +
   realtime_history + mappers + serde_helpers live
   semantics (T2 protocol, 2026-12-23; transcription
   only, hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/app-server-protocol/src/protocol/
   {mappers,serde_helpers}.rs and protocol/v2/
   {thread_data,realtime_history}.rs -- the five
   app-server-protocol files rounds 1-18 never named.
   Generated schema shapes existed; the conversions,
   compatibility decoder, redacted Debug, mapper
   defaults and realtime query contract did not.

   Reuse: core SessionSource/ThreadSource/
   ThreadHistoryMode from Codex_protocol_types,
   misalignment types from Codex_event_payloads,
   Codex_json. ococ has no app-server thread-data code
   with codex semantics; no dune dependency on the ococ
   library. Names/wording verbatim (copy-first). *)

module J = Codex_json
module P = Codex_protocol_types
module E = Codex_event_payloads
module T = Codex_turn_metadata_records

let get = T.get
let opt_str = T.opt_str

(* ---------- serde_helpers.rs ---------- *)

(* deserialize_empty_path_as_none: "" (empty OsStr)
   decodes to None; missing/null likewise. *)
let deserialize_empty_path_as_none j =
  match j with
  | J.String "" -> None
  | J.String s -> Some s
  | _ -> None

(* serde_with double_option: absent field -> None
   (outer), explicit null -> Some None, value ->
   Some (Some v). Serialization mirrors it, with the
   outer None normally skipped by skip_serializing_none. *)
let deserialize_double_option fields key dec =
  match List.assoc_opt key fields with
  | None -> Some None
  | Some J.Null -> Some (Some None)
  | Some v -> (
      match dec v with Some x -> Some (Some (Some x)) | None -> None)

let serialize_double_option enc = function
  | None -> None (* skipped *)
  | Some None -> Some J.Null
  | Some (Some v) -> Some (enc v)

(* nullable_string_schema (test-only upstream): the
   schema of Option<String> -- required-but-nullable. *)
let nullable_string_schema =
  J.Object
    [ ("anyOf",
       J.Array
         [ J.Object [ ("type", J.String "string") ];
           J.Object [ ("type", J.String "null") ] ]) ]

(* ---------- mappers.rs: v1 -> v2 command exec ---------- *)

type exec_one_off_command_params = {
  eo_command : string list;
  eo_timeout_ms : int64 option; (* u64 *)
  eo_cwd : string option;
  eo_sandbox_policy : J.t option;
}

type command_exec_params = {
  ce_command : string list;
  ce_process_id : string option;
  ce_tty : bool;
  ce_stream_stdin : bool;
  ce_stream_stdout_stderr : bool;
  ce_output_bytes_cap : int option;
  ce_disable_output_cap : bool;
  ce_disable_timeout : bool;
  ce_timeout_ms : int64 option; (* i64 *)
  ce_cwd : string option;
  ce_env : (string * string option) list option;
  ce_size : (int * int) option; (* rows, cols u16 *)
  ce_sandbox_policy : J.t option;
  ce_permission_profile : string option;
}

(* timeout_ms: i64::try_from(u64).unwrap_or(60_000) --
   overflow saturates to the 60s default, not i64::MAX. *)
let exec_one_off_to_command_exec (v : exec_one_off_command_params) =
  { ce_command = v.eo_command;
    ce_process_id = None;
    ce_tty = false;
    ce_stream_stdin = false;
    ce_stream_stdout_stderr = false;
    ce_output_bytes_cap = None;
    ce_disable_output_cap = false;
    ce_disable_timeout = false;
    ce_timeout_ms =
      (match v.eo_timeout_ms with
       | None -> None
       | Some t -> Some (if t < 0L then 60000L else t));
    ce_cwd = v.eo_cwd;
    ce_env = None;
    ce_size = None;
    ce_sandbox_policy = v.eo_sandbox_policy;
    ce_permission_profile = None }

let command_exec_params_to_json p =
  T.obj_skip
    [ ("command", Some (T.str_list p.ce_command));
      ("processId", Some (opt_str p.ce_process_id));
      ("tty", if p.ce_tty then Some (J.Bool true) else None);
      ( "streamStdin",
        if p.ce_stream_stdin then Some (J.Bool true) else None );
      ( "streamStdoutStderr",
        if p.ce_stream_stdout_stderr then Some (J.Bool true) else None );
      ( "outputBytesCap",
        Some
          (match p.ce_output_bytes_cap with
           | None -> J.Null
           | Some n -> J.int n) );
      ( "disableOutputCap",
        if p.ce_disable_output_cap then Some (J.Bool true) else None );
      ( "disableTimeout",
        if p.ce_disable_timeout then Some (J.Bool true) else None );
      ( "timeoutMs",
        Some
          (match p.ce_timeout_ms with
           | None -> J.Null
           | Some t -> J.int64 t) );
      ("cwd", Some (opt_str p.ce_cwd));
      ( "env",
        Some
          (match p.ce_env with
           | None -> J.Null
           | Some entries ->
               J.Object
                 (List.map (fun (k, v) -> (k, opt_str v)) entries)) );
      ( "size",
        Some
          (match p.ce_size with
           | None -> J.Null
           | Some (rows, cols) ->
               J.Object [ ("rows", J.int rows); ("cols", J.int cols) ]) );
      ( "sandboxPolicy",
        Some (match p.ce_sandbox_policy with
          | None -> J.Null | Some s -> s) );
      ("permissionProfile", Some (opt_str p.ce_permission_profile)) ]

(* ---------- thread_data.rs: SessionSource ---------- *)

type session_source =
  | Ss_cli
  | Ss_vscode (* default *)
  | Ss_exec
  | Ss_app_server
  | Ss_custom of string
  | Ss_sub_agent of P.sub_agent_source
  | Ss_unknown (* serde(other) *)

let session_source_default = Ss_vscode

let session_source_of_core = function
  | P.Source_cli -> Ss_cli
  | P.Source_vscode -> Ss_vscode
  | P.Source_exec -> Ss_exec
  | P.Source_mcp -> Ss_app_server
  | P.Source_custom s -> Ss_custom s
  | P.Source_internal _ -> Ss_unknown (* not rendered *)
  | P.Source_sub_agent sub -> Ss_sub_agent sub
  | P.Source_unknown -> Ss_unknown

let session_source_to_core = function
  | Ss_cli -> P.Source_cli
  | Ss_vscode -> P.Source_vscode
  | Ss_exec -> P.Source_exec
  | Ss_app_server -> P.Source_mcp
  | Ss_custom s -> P.Source_custom s
  | Ss_sub_agent sub -> P.Source_sub_agent sub
  | Ss_unknown -> P.Source_unknown

let session_source_to_json = function
  | Ss_cli -> J.String "cli"
  | Ss_vscode -> J.String "vscode"
  | Ss_exec -> J.String "exec"
  | Ss_app_server -> J.String "appServer"
  | Ss_custom s -> J.Object [ ("custom", J.String s) ]
  | Ss_sub_agent sub ->
      J.Object [ ("subAgent", P.sub_agent_source_to_json sub) ]
  | Ss_unknown -> J.String "unknown"

let session_source_of_json = function
  | J.String "cli" -> Ss_cli
  | J.String "vscode" -> Ss_vscode
  | J.String "exec" -> Ss_exec
  | J.String "appServer" -> Ss_app_server
  | J.String _ -> Ss_unknown
  | J.Object _ as j -> (
      match J.opt_string j "custom" with
      | Some s -> Ss_custom s
      | None -> (
          match J.find "subAgent" j with
          | Some sub -> (
              match P.sub_agent_source_of_json sub with
              | Ok s -> Ss_sub_agent s
              | Error _ -> Ss_unknown)
          | None -> Ss_unknown))
  | _ -> Ss_unknown

(* ThreadHistoryMode: lowercase, default legacy. *)
let thread_history_mode_to_json m =
  J.String (P.thread_history_mode_to_string m)

let thread_history_mode_of_json = function
  | J.String s -> (
      match P.thread_history_mode_of_string s with
      | Ok m -> Some m
      | Error _ -> None)
  | _ -> None

(* ThreadSource: try_from/into String via core parse;
   Feature passthrough keeps unknown spellings. *)
let thread_source_to_json s = J.String (P.thread_source_to_string s)
let thread_source_of_json = function
  | J.String s -> Some (P.thread_source_of_string s)
  | _ -> None

(* ---------- Thread / Turn / TurnError ---------- *)

type git_info = {
  gi_sha : string option;
  gi_branch : string option;
  gi_origin_url : string option;
}

type thread_section_appearance = {
  tsa_icon : string option;
  tsa_color : string option;
}

type thread_section = {
  ts_id : string;
  ts_name : string;
  ts_appearance : thread_section_appearance option;
}

type turn_items_view = Not_loaded | Summary | Full (* default *)

let turn_items_view_to_string = function
  | Not_loaded -> "notLoaded" | Summary -> "summary" | Full -> "full"

let turn_items_view_of_string = function
  | "notLoaded" -> Some Not_loaded
  | "summary" -> Some Summary
  | "full" -> Some Full
  | _ -> None

type misalignment_steer = { ms_message : string }

type misalignment_error_details = {
  med_error_type : string option;
  med_detailed_explanation : string option;
  med_steer : misalignment_steer option;
  med_review_target : string option;
}

let misalignment_of_core (d : E.misalignment_error_details) =
  { med_error_type = d.E.med_error_type;
    med_detailed_explanation = d.E.med_detailed_explanation;
    med_steer =
      (match d.E.med_steer with
       | None -> None
       | Some s -> Some { ms_message = s.E.steer_message });
    med_review_target = d.E.med_review_target }

let misalignment_to_json d =
  T.obj_skip
    [ ("errorType", Some (opt_str d.med_error_type));
      ("detailedExplanation", Some (opt_str d.med_detailed_explanation));
      ( "steer",
        Some
          (match d.med_steer with
           | None -> J.Null
           | Some s -> J.Object [ ("message", J.String s.ms_message) ]) );
      ("reviewTarget", T.some_str d.med_review_target) ]

(* Redacted Debug: presence booleans only, steer message
   never rendered. *)
let misalignment_debug d =
  Printf.sprintf
    "MisalignmentErrorDetails { error_type: %s, \
     has_detailed_explanation: %b, has_steer: %b, \
     has_review_target: %b }"
    (match d.med_error_type with
     | None -> "None"
     | Some s -> Printf.sprintf "Some(%S)" s)
    (d.med_detailed_explanation <> None)
    (d.med_steer <> None)
    (d.med_review_target <> None)

let misalignment_steer_debug _ =
  "MisalignmentSteer { message: \"[REDACTED]\" }"

type turn_error = {
  te_message : string;
  te_codex_error_info : J.t option;
  te_additional_details : string option; (* serde default *)
  te_misalignment : misalignment_error_details option;
}

(* From<ErrorEvent>: additional_details always None. *)
let turn_error_of_error_event ~message ~codex_error_info ~misalignment =
  { te_message = message;
    te_codex_error_info = codex_error_info;
    te_additional_details = None;
    te_misalignment =
      (match misalignment with
       | None -> None
       | Some d -> Some (misalignment_of_core d)) }

let turn_error_to_json e =
  T.obj_skip
    [ ("message", Some (J.String e.te_message));
      ( "codexErrorInfo",
        Some (match e.te_codex_error_info with
          | None -> J.Null | Some i -> i) );
      ("additionalDetails", T.some_str e.te_additional_details);
      ( "misalignment",
        match e.te_misalignment with
        | None -> None
        | Some d -> Some (misalignment_to_json d) ) ]

(* Display for TurnError is exactly the message. *)
let turn_error_display e = e.te_message

type turn = {
  tu_id : string;
  tu_client_turn_id : string option;
  tu_root_turn_id : string option;
  tu_items : J.t list; (* ThreadItem envelopes *)
  tu_items_view : turn_items_view;
  tu_status : string; (* completed/interrupted/failed/inProgress *)
  tu_error : turn_error option;
  tu_started_at : int64 option;
  tu_completed_at : int64 option;
  tu_duration_ms : int64 option;
}

(* item_payloads: payload of each item, in order. *)
let turn_item_payloads t = List.map (fun item -> get "payload" item) t.tu_items

let turn_to_json t =
  J.Object
    [ ("id", J.String t.tu_id);
      ("clientTurnId", opt_str t.tu_client_turn_id);
      ("rootTurnId", opt_str t.tu_root_turn_id);
      ("items", J.Array t.tu_items);
      ("itemsView", J.String (turn_items_view_to_string t.tu_items_view));
      ("status", J.String t.tu_status);
      ( "error",
        match t.tu_error with
        | None -> J.Null
        | Some e -> turn_error_to_json e );
      ( "startedAt",
        match t.tu_started_at with None -> J.Null | Some v -> J.int64 v );
      ( "completedAt",
        match t.tu_completed_at with None -> J.Null | Some v -> J.int64 v );
      ( "durationMs",
        match t.tu_duration_ms with None -> J.Null | Some v -> J.int64 v ) ]

type thread = {
  th_id : string;
  th_environments : J.t option; (* experimental, default *)
  th_extra : J.t option; (* experimental; ThreadExtra = {} *)
  th_session_id : string;
  th_forked_from_id : string option;
  th_attached_to_thread_id : string option;
  th_parent_thread_id : string option;
  th_preview : string;
  th_ephemeral : bool;
  th_section : thread_section option; (* default *)
  th_section_entered_at : int64 option; (* default *)
  th_project_id : string option; (* required-but-nullable *)
  th_history_mode : P.thread_history_mode; (* default legacy *)
  th_model_provider : string;
  th_model : string option;
  th_reasoning_effort : J.t option;
  th_created_at : int64;
  th_updated_at : int64;
  th_recency_at : int64 option;
  th_status : J.t; (* ThreadStatus verbatim *)
  th_path : string option;
  th_cwd : string; (* LegacyAppPathString *)
  th_cli_version : string;
  th_originator : string option;
  th_source : session_source;
  th_can_accept_direct_input : bool option;
  th_thread_source : P.thread_source option;
  th_agent_nickname : string option;
  th_agent_role : string option;
  th_git_info : git_info option;
  th_name : string option;
  th_daybreak_enabled : bool option;
  th_daybreak_program_propagation_enrolled : bool option;
  th_turns : turn list;
}

let git_info_to_json g =
  J.Object
    [ ("sha", opt_str g.gi_sha);
      ("branch", opt_str g.gi_branch);
      ("originUrl", opt_str g.gi_origin_url) ]

let thread_section_to_json s =
  T.obj_skip
    [ ("id", Some (J.String s.ts_id));
      ("name", Some (J.String s.ts_name));
      ( "appearance",
        match s.ts_appearance with
        | None -> None
        | Some a ->
            Some
              (J.Object
                 [ ("icon", opt_str a.tsa_icon);
                   ("color", opt_str a.tsa_color) ]) ) ]

let thread_to_json t =
  T.obj_skip
    [ ("id", Some (J.String t.th_id));
      ("environments", t.th_environments);
      ("extra", Some (match t.th_extra with
          | None -> J.Null | Some e -> e));
      ("sessionId", Some (J.String t.th_session_id));
      ("forkedFromId", Some (opt_str t.th_forked_from_id));
      ("attachedToThreadId", Some (opt_str t.th_attached_to_thread_id));
      ("parentThreadId", Some (opt_str t.th_parent_thread_id));
      ("preview", Some (J.String t.th_preview));
      ("ephemeral", Some (J.Bool t.th_ephemeral));
      ( "section",
        match t.th_section with
        | None -> None
        | Some s -> Some (thread_section_to_json s) );
      ( "sectionEnteredAt",
        match t.th_section_entered_at with
        | None -> None
        | Some v -> Some (J.int64 v) );
      ("projectId", Some (opt_str t.th_project_id));
      ("historyMode", Some (thread_history_mode_to_json t.th_history_mode));
      ("modelProvider", Some (J.String t.th_model_provider));
      ("model", Some (opt_str t.th_model));
      ( "reasoningEffort",
        Some (match t.th_reasoning_effort with
          | None -> J.Null | Some e -> e) );
      ("createdAt", Some (J.int64 t.th_created_at));
      ("updatedAt", Some (J.int64 t.th_updated_at));
      ( "recencyAt",
        Some (match t.th_recency_at with
          | None -> J.Null | Some v -> J.int64 v) );
      ("status", Some t.th_status);
      ("path", Some (opt_str t.th_path));
      ("cwd", Some (J.String t.th_cwd));
      ("cliVersion", Some (J.String t.th_cli_version));
      ("originator", Some (opt_str t.th_originator));
      ("source", Some (session_source_to_json t.th_source));
      ( "canAcceptDirectInput",
        Some (T.opt_bool t.th_can_accept_direct_input) );
      ( "threadSource",
        Some
          (match t.th_thread_source with
           | None -> J.Null
           | Some s -> thread_source_to_json s) );
      ("agentNickname", Some (opt_str t.th_agent_nickname));
      ("agentRole", Some (opt_str t.th_agent_role));
      ( "gitInfo",
        Some (match t.th_git_info with
          | None -> J.Null | Some g -> git_info_to_json g) );
      ("name", Some (opt_str t.th_name));
      ("daybreakEnabled", Some (T.opt_bool t.th_daybreak_enabled));
      ( "daybreakProgramPropagationEnrolled",
        Some (T.opt_bool t.th_daybreak_program_propagation_enrolled) );
      ("turns", Some (J.Array (List.map turn_to_json t.th_turns))) ]

(* TurnError decoder: message + codexErrorInfo required
   (nullable), additionalDetails/misalignment serde default. *)
let misalignment_of_json j =
  match j with
  | J.Object _ ->
      Some
        { med_error_type = J.opt_string j "errorType";
          med_detailed_explanation =
            J.opt_string j "detailedExplanation";
          med_steer =
            (match get "steer" j with
             | J.Object _ as s ->
                 Some
                   { ms_message =
                       (match J.opt_string s "message" with
                        | Some m -> m
                        | None -> "") }
             | _ -> None);
          med_review_target = J.opt_string j "reviewTarget" }
  | _ -> None

let turn_error_of_json j : (turn_error option, string) result =
  match j with
  | J.Null -> Ok None
  | J.Object _ -> (
      match (J.opt_string j "message", J.find "codexErrorInfo" j) with
      | None, _ -> Error "missing field `message`"
      | _, None -> Error "missing field `codexErrorInfo`"
      | Some message, Some codex_error_info ->
          Ok
            (Some
               { te_message = message;
                 te_codex_error_info =
                   (if T.is_null codex_error_info then None
                    else Some codex_error_info);
                 te_additional_details =
                   J.opt_string j "additionalDetails";
                 te_misalignment =
                   misalignment_of_json (get "misalignment" j) }))
  | _ -> Error "invalid type: expected struct TurnError"

(* Turn decoder (fix round 13, #92): id/items/status and the
   nullable clientTurnId/rootTurnId/error/startedAt/
   completedAt/durationMs are required; itemsView defaults
   to Full. Items stay verbatim ThreadItem envelopes. *)
let turn_of_json j : (turn, string) result =
  match j with
  | J.Object _ -> (
      let required key =
        match J.find key j with
        | Some v -> Ok v
        | None -> Error ("missing field `" ^ key ^ "`")
      in
      match
        ( J.opt_string j "id", required "items",
          J.opt_string j "status", required "clientTurnId",
          required "rootTurnId", required "error",
          required "startedAt", required "completedAt",
          required "durationMs" )
      with
      | None, _, _, _, _, _, _, _, _ -> Error "missing field `id`"
      | _, Error e, _, _, _, _, _, _, _ -> Error e
      | _, _, None, _, _, _, _, _, _ ->
          Error "missing field `status`"
      | _, _, _, Error e, _, _, _, _, _ -> Error e
      | _, _, _, _, Error e, _, _, _, _ -> Error e
      | _, _, _, _, _, Error e, _, _, _ -> Error e
      | _, _, _, _, _, _, Error e, _, _ -> Error e
      | _, _, _, _, _, _, _, Error e, _ -> Error e
      | _, _, _, _, _, _, _, _, Error e -> Error e
      | Some id, Ok items, Some status, Ok _, Ok _, Ok error,
        Ok _, Ok _, Ok _ -> (
          match turn_error_of_json error with
          | Error e -> Error e
          | Ok turn_error ->
              Ok
                { tu_id = id;
                  tu_client_turn_id = J.opt_string j "clientTurnId";
                  tu_root_turn_id = J.opt_string j "rootTurnId";
                  tu_items =
                    (match items with
                     | J.Array items -> items
                     | _ -> []);
                  tu_items_view =
                    (match
                       turn_items_view_of_string
                         (match J.opt_string j "itemsView" with
                          | Some s -> s
                          | None -> "full")
                     with
                     | Some view -> view
                     | None -> Full);
                  tu_status = status;
                  tu_error = turn_error;
                  tu_started_at = J.opt_int64 j "startedAt";
                  tu_completed_at = J.opt_int64 j "completedAt";
                  tu_duration_ms = J.opt_int64 j "durationMs" }))
  | _ -> Error "invalid type: expected struct Turn"

(* ThreadCompatibility decoder: fields newer servers may
   omit (environments/section/sectionEnteredAt/projectId/
   historyMode) default; everything else is required,
   including required-but-nullable Option fields and turns
   (fix round 13, #92: turns decode here, no longer
   delegated/dropped). projectId omission is the
   version-skew compat shim. *)
let thread_of_json_compat j : (thread, string) result =
  let required key =
    match J.find key j with
    | Some v -> Ok v
    | None -> Error ("missing field `" ^ key ^ "`")
  in
  let req_str key =
    match J.opt_string j key with
    | Some s -> Ok s
    | None -> Error ("missing field `" ^ key ^ "`")
  in
  let opt_str_field key = J.opt_string j key in
  let opt_i64 key = J.opt_int64 j key in
  let required_keys =
    [ "extra"; "forkedFromId"; "attachedToThreadId";
      "parentThreadId"; "ephemeral"; "model"; "reasoningEffort";
      "createdAt"; "updatedAt"; "recencyAt"; "status"; "path";
      "originator"; "source"; "canAcceptDirectInput";
      "threadSource"; "agentNickname"; "agentRole"; "gitInfo";
      "name"; "daybreakEnabled";
      "daybreakProgramPropagationEnrolled"; "turns" ]
  in
  let missing =
    List.find_opt (fun key -> J.find key j = None) required_keys
  in
  match missing with
  | Some key -> Error ("missing field `" ^ key ^ "`")
  | None -> (
      match
        ( req_str "id", req_str "sessionId", req_str "preview",
          req_str "modelProvider", req_str "cwd",
          req_str "cliVersion", required "turns" )
      with
      | Ok id, Ok session_id, Ok preview, Ok model_provider, Ok cwd,
        Ok cli_version, Ok turns_json -> (
          let turns_result =
            match turns_json with
            | J.Array items ->
                List.fold_right
                  (fun item acc ->
                    match (turn_of_json item, acc) with
                    | Ok turn, Ok turns -> Ok (turn :: turns)
                    | Error e, _ -> Error e
                    | _, Error e -> Error e)
                  items (Ok [])
            | _ -> Error "invalid type: expected a sequence"
          in
          match turns_result with
          | Error e -> Error e
          | Ok turns ->
              let ephemeral =
                match J.as_bool (get "ephemeral" j) with
                | Some b -> b
                | None -> false
              in
              let history_mode =
                match
                  thread_history_mode_of_json (get "historyMode" j)
                with
                | Some m -> m
                | None -> P.History_legacy
              in
              let section =
                match get "section" j with
                | J.Object _ as s ->
                    Some
                      { ts_id =
                          (match J.opt_string s "id" with
                           | Some v -> v
                           | None -> "");
                        ts_name =
                          (match J.opt_string s "name" with
                           | Some v -> v
                           | None -> "");
                        ts_appearance =
                          (match get "appearance" s with
                           | J.Object _ as a ->
                               Some
                                 { tsa_icon =
                                     J.opt_string a "icon";
                                   tsa_color =
                                     J.opt_string a "color" }
                           | _ -> None) }
                | _ -> None
              in
              let git_info =
                match get "gitInfo" j with
                | J.Object _ as g ->
                    Some
                      { gi_sha = J.opt_string g "sha";
                        gi_branch = J.opt_string g "branch";
                        gi_origin_url = J.opt_string g "originUrl" }
                | _ -> None
              in
              Ok
                { th_id = id;
                  th_environments =
                    (match J.find "environments" j with
                     | Some v when not (T.is_null v) -> Some v
                     | _ -> None);
                  th_extra =
                    (match J.find "extra" j with
                     | Some v when not (T.is_null v) -> Some v
                     | _ -> None);
                  th_session_id = session_id;
                  th_forked_from_id = opt_str_field "forkedFromId";
                  th_attached_to_thread_id =
                    opt_str_field "attachedToThreadId";
                  th_parent_thread_id =
                    opt_str_field "parentThreadId";
                  th_preview = preview;
                  th_ephemeral = ephemeral;
                  th_section = section;
                  th_section_entered_at = opt_i64 "sectionEnteredAt";
                  th_project_id = opt_str_field "projectId";
                  th_history_mode = history_mode;
                  th_model_provider = model_provider;
                  th_model = opt_str_field "model";
                  th_reasoning_effort =
                    (match J.find "reasoningEffort" j with
                     | Some v when not (T.is_null v) -> Some v
                     | _ -> None);
                  th_created_at = J.int64_or j "createdAt" 0L;
                  th_updated_at = J.int64_or j "updatedAt" 0L;
                  th_recency_at = opt_i64 "recencyAt";
                  th_status = get "status" j;
                  th_path = opt_str_field "path";
                  th_cwd = cwd;
                  th_cli_version = cli_version;
                  th_originator = opt_str_field "originator";
                  th_source =
                    session_source_of_json (get "source" j);
                  th_can_accept_direct_input =
                    J.as_bool (get "canAcceptDirectInput" j);
                  th_thread_source =
                    thread_source_of_json (get "threadSource" j);
                  th_agent_nickname = opt_str_field "agentNickname";
                  th_agent_role = opt_str_field "agentRole";
                  th_git_info = git_info;
                  th_name = opt_str_field "name";
                  th_daybreak_enabled =
                    J.as_bool (get "daybreakEnabled" j);
                  th_daybreak_program_propagation_enrolled =
                    J.as_bool
                      (get "daybreakProgramPropagationEnrolled" j);
                  th_turns = turns })
      | Error e, _, _, _, _, _, _ -> Error e
      | _, Error e, _, _, _, _, _ -> Error e
      | _, _, Error e, _, _, _, _ -> Error e
      | _, _, _, Error e, _, _, _ -> Error e
      | _, _, _, _, Error e, _, _ -> Error e
      | _, _, _, _, _, Error e, _ -> Error e
      | _, _, _, _, _, _, Error e -> Error e)

(* ---------- realtime_history.rs ---------- *)

type realtime_order = Observed_at (* default *) | Position

let realtime_order_to_string = function
  | Observed_at -> "observedAt" | Position -> "position"

let realtime_order_of_string = function
  | "observedAt" -> Some Observed_at
  | "position" -> Some Position
  | _ -> None

type realtime_coverage = Unsupported | Pending | Ready

let realtime_coverage_to_string = function
  | Unsupported -> "unsupported" | Pending -> "pending" | Ready -> "ready"

type realtime_list_params = {
  rp_thread_id : string;
  rp_session_id : string option;
  rp_from_observed_at_ms : int64 option; (* inclusive *)
  rp_to_observed_at_ms : int64 option; (* exclusive *)
  rp_order : realtime_order option; (* default observedAt *)
  rp_after_position : int64 option; (* u64 *)
  rp_event_id : string option;
  rp_cursor : string option;
  rp_limit : int option; (* u32 *)
  rp_snapshot_end : int64 option; (* exclusive *)
  rp_required_through_position : int64 option;
}

let realtime_list_params_default thread_id =
  { rp_thread_id = thread_id;
    rp_session_id = None;
    rp_from_observed_at_ms = None;
    rp_to_observed_at_ms = None;
    rp_order = None;
    rp_after_position = None;
    rp_event_id = None;
    rp_cursor = None;
    rp_limit = None;
    rp_snapshot_end = None;
    rp_required_through_position = None }

let realtime_list_params_to_json p =
  J.Object
    [ ("threadId", J.String p.rp_thread_id);
      ("sessionId", opt_str p.rp_session_id);
      ( "fromObservedAtMs",
        match p.rp_from_observed_at_ms with
        | None -> J.Null | Some v -> J.int64 v );
      ( "toObservedAtMs",
        match p.rp_to_observed_at_ms with
        | None -> J.Null | Some v -> J.int64 v );
      ( "order",
        match p.rp_order with
        | None -> J.Null
        | Some o -> J.String (realtime_order_to_string o) );
      ( "afterPosition",
        match p.rp_after_position with
        | None -> J.Null | Some v -> J.int64 v );
      ("eventId", opt_str p.rp_event_id);
      ("cursor", opt_str p.rp_cursor);
      ( "limit",
        match p.rp_limit with None -> J.Null | Some v -> J.int v );
      ( "snapshotEnd",
        match p.rp_snapshot_end with
        | None -> J.Null | Some v -> J.int64 v );
      ( "requiredThroughPosition",
        match p.rp_required_through_position with
        | None -> J.Null | Some v -> J.int64 v ) ]

type realtime_entry = {
  re_position : int64; (* u64, committed position *)
  re_observed_at_ms : int64;
  re_event_id : string option;
  re_session_id : string option;
  re_item : J.t; (* ThreadRealtimeItem verbatim *)
}

(* Query contract transcribed from the field docs:
   observed window [from, to), afterPosition and
   snapshotEnd bound committed position, eventId is an
   exact filter, sessionId scopes the session. The
   projection/read path itself is app-server/state
   tracks'; this predicate is the protocol contract. *)
let realtime_entry_matches p e =
  (match p.rp_session_id with
   | None -> true
   | Some s -> e.re_session_id = Some s)
  && (match p.rp_from_observed_at_ms with
      | None -> true
      | Some from -> e.re_observed_at_ms >= from)
  && (match p.rp_to_observed_at_ms with
      | None -> true
      | Some to_ -> e.re_observed_at_ms < to_)
  && (match p.rp_after_position with
      | None -> true
      | Some after -> e.re_position > after)
  && (match p.rp_snapshot_end with
      | None -> true
      | Some snapshot_end -> e.re_position < snapshot_end)
  && (match p.rp_event_id with
      | None -> true
      | Some id -> e.re_event_id = Some id)

let realtime_sort order entries =
  let cmp a b =
    match order with
    | Position -> Int64.compare a.re_position b.re_position
    | Observed_at ->
        let c = Int64.compare a.re_observed_at_ms b.re_observed_at_ms in
        if c <> 0 then c else Int64.compare a.re_position b.re_position
  in
  List.sort cmp entries

type realtime_list_response = {
  rr_data : realtime_entry list;
  rr_next_cursor : string option;
  rr_snapshot_end : int64;
  rr_projected_through_item_index : int64;
  rr_coverage : realtime_coverage;
}

(* Coverage decision from the doc contract: unsupported
   when the projection cannot serve the thread, pending
   until requiredThroughPosition / eventId is projected,
   ready otherwise. *)
let realtime_coverage_decide ~supported ~projected_through p
    ~event_projected =
  if not supported then Unsupported
  else if
    (match p.rp_required_through_position with
     | Some required -> projected_through < required
     | None -> false)
    || (p.rp_event_id <> None && not event_projected)
  then Pending
  else Ready

let realtime_entry_to_json e =
  J.Object [ ("position", J.int64 e.re_position); ("item", e.re_item) ]

let realtime_list_response_to_json r =
  J.Object
    [ ("data", J.Array (List.map realtime_entry_to_json r.rr_data));
      ("nextCursor", opt_str r.rr_next_cursor);
      ("snapshotEnd", J.int64 r.rr_snapshot_end);
      ( "projectedThroughItemIndex",
        J.int64 r.rr_projected_through_item_index );
      ("coverage", J.String (realtime_coverage_to_string r.rr_coverage)) ]
