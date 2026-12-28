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
module Item_codec = Codex_app_server_v2_item_plugin_codecs
module Absent = Codex_app_server_absent_wire_surface

let get = T.get
let opt_str = T.opt_str


(* ---------- strict serde-form decode helpers (round 82) ----------
   Duplicate known fields are rejected (serde derive), absent
   Option fields read as None, wrong-typed scalars error
   instead of degrading to defaults.  Unknown fields are
   ignored (no deny_unknown_fields on these structs). *)

let ( let* ) = Result.bind

let strict_i64 = function
  | J.Number text -> (
      let digits =
        if String.length text > 0 && text.[0] = '-' then
          String.sub text 1 (String.length text - 1)
        else text
      in
      let all_digits =
        String.length digits > 0
        && (let rec go i =
              i = String.length digits
              || (digits.[i] >= '0' && digits.[i] <= '9' && go (i + 1))
            in
            go 0)
        && (String.length digits = 1 || digits.[0] <> '0')
      in
      if not all_digits then None
      else try Some (Int64.of_string text) with _ -> None)
  | _ -> None

let strict_u64 value =
  match strict_i64 value with
  | Some n when n >= 0L -> Some n
  | _ -> None

let fields_of ctx = function
  | J.Object fields -> Ok fields
  | _ -> Error ("invalid type: expected struct " ^ ctx)

let no_duplicate_known ctx fields known =
  let rec go = function
    | [] -> Ok ()
    | key :: rest ->
        if
          List.mem key known
          && List.length (List.filter (fun (k, _) -> k = key) fields)
             > 1
        then Error (ctx ^ ": duplicate field `" ^ key ^ "`")
        else go rest
  in
  go known

let field_value fields key = List.assoc_opt key fields

let req_string ctx fields key =
  match field_value fields key with
  | Some (J.String value) -> Ok value
  | Some _ -> Error (ctx ^ "." ^ key ^ ": expected string")
  | None -> Error ("missing field `" ^ key ^ "`")

let opt_string_strict ctx fields key =
  match field_value fields key with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (ctx ^ "." ^ key ^ ": expected string or null")

let req_bool ctx fields key =
  match field_value fields key with
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (ctx ^ "." ^ key ^ ": expected bool")
  | None -> Error ("missing field `" ^ key ^ "`")

let opt_bool_strict ctx fields key =
  match field_value fields key with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (ctx ^ "." ^ key ^ ": expected bool or null")

let req_i64 ctx fields key =
  match field_value fields key with
  | Some value -> (
      match strict_i64 value with
      | Some n -> Ok n
      | None -> Error (ctx ^ "." ^ key ^ ": expected i64"))
  | None -> Error ("missing field `" ^ key ^ "`")

let opt_i64_strict ctx fields key =
  match field_value fields key with
  | None | Some J.Null -> Ok None
  | Some value -> (
      match strict_i64 value with
      | Some n -> Ok (Some n)
      | None -> Error (ctx ^ "." ^ key ^ ": expected i64 or null"))

let req_u64 ctx fields key =
  match field_value fields key with
  | Some value -> (
      match strict_u64 value with
      | Some n -> Ok n
      | None -> Error (ctx ^ "." ^ key ^ ": expected u64"))
  | None -> Error ("missing field `" ^ key ^ "`")

let opt_u64_strict ctx fields key =
  match field_value fields key with
  | None | Some J.Null -> Ok None
  | Some value -> (
      match strict_u64 value with
      | Some n -> Ok (Some n)
      | None -> Error (ctx ^ "." ^ key ^ ": expected u64 or null"))

let opt_u32_strict ctx fields key =
  match opt_u64_strict ctx fields key with
  | Ok (Some n) when n <= 4294967295L -> Ok (Some (Int64.to_int n))
  | Ok (Some _) -> Error (ctx ^ "." ^ key ^ ": expected u32")
  | Ok None -> Ok None
  | Error e -> Error e

let validate_all results =
  List.fold_right
    (fun result acc ->
      match (result, acc) with
      | Ok (), Ok () -> Ok ()
      | Error e, _ -> Error e
      | _, Error e -> Error e)
    results (Ok ())

let map_result_list f items =
  List.fold_right
    (fun item acc ->
      match (f item, acc) with
      | Ok value, Ok values -> Ok (value :: values)
      | Error e, _ -> Error e
      | _, Error e -> Error e)
    items (Ok [])

(* ---------- serde_helpers.rs ---------- *)

(* deserialize_empty_path_as_none: "" (empty OsStr)
   decodes to None; missing/null likewise.  A non-string,
   non-null wire is a serde type error (round 82). *)
let deserialize_empty_path_as_none_result = function
  | J.Null -> Ok None
  | J.String "" -> Ok None
  | J.String s -> Ok (Some s)
  | _ -> Error "deserialize_empty_path_as_none: expected string or null"

let deserialize_empty_path_as_none j =
  match deserialize_empty_path_as_none_result j with
  | Ok value -> value
  | Error _ -> None

(* serde_with double_option: absent field -> None
   (outer), explicit null -> Some None, value ->
   Some (Some v). Serialization mirrors it, with the
   outer None normally skipped by skip_serializing_none.
   A value the inner decoder rejects is an error, not the
   absent state (round 82). *)
let deserialize_double_option_result fields key dec =
  match List.assoc_opt key fields with
  | None -> Ok None
  | Some J.Null -> Ok (Some None)
  | Some v -> (
      match dec v with
      | Ok x -> Ok (Some (Some x))
      | Error e -> Error e)

let deserialize_double_option fields key dec =
  match
    deserialize_double_option_result fields key (fun v ->
        match dec v with
        | Some x -> Ok x
        | None -> Error "double_option: inner decode failed")
  with
  | Ok value -> value
  | Error _ -> None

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

(* Externally tagged with serde(other) Unknown: unknown
   strings and unknown single-key objects read Unknown, but
   a recognised variant with a forged payload, a multi-key
   object, or a non-string/non-object wire is a serde error
   (round 82). *)
let session_source_of_json_result = function
  | J.String "cli" -> Ok Ss_cli
  | J.String "vscode" -> Ok Ss_vscode
  | J.String "exec" -> Ok Ss_exec
  | J.String "appServer" -> Ok Ss_app_server
  | J.String _ -> Ok Ss_unknown
  | J.Object [ ("custom", J.String s) ] -> Ok (Ss_custom s)
  | J.Object [ ("custom", _) ] ->
      Error "session_source.custom: expected string"
  | J.Object [ ("subAgent", sub) ] -> (
      match P.sub_agent_source_of_json sub with
      | Ok s -> Ok (Ss_sub_agent s)
      | Error e -> Error e)
  | J.Object [ _ ] -> Ok Ss_unknown
  | J.Object _ -> Error "session_source: expected single variant"
  | _ -> Error "session_source: expected string or object"

let session_source_of_json j =
  match session_source_of_json_result j with
  | Ok source -> source
  | Error _ -> Ss_unknown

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

(* MisalignmentErrorDetails decoder: every field is an
   Option (absent/null is None); steer.message is required
   when steer is present (round 82 strict). *)
let misalignment_of_json_result j =
  match j with
  | J.Null -> Ok None
  | J.Object _ ->
      let ctx = "misalignment" in
      let* fields = fields_of "MisalignmentErrorDetails" j in
      let* () =
        no_duplicate_known ctx fields
          [ "errorType"; "detailedExplanation"; "steer";
            "reviewTarget" ]
      in
      let* error_type = opt_string_strict ctx fields "errorType" in
      let* detailed =
        opt_string_strict ctx fields "detailedExplanation"
      in
      let* review_target =
        opt_string_strict ctx fields "reviewTarget"
      in
      let* steer =
        match field_value fields "steer" with
        | None | Some J.Null -> Ok None
        | Some (J.Object _ as steer_json) ->
            let* steer_fields =
              fields_of "MisalignmentSteer" steer_json
            in
            let* () =
              no_duplicate_known "misalignment.steer" steer_fields
                [ "message" ]
            in
            let* message =
              req_string "misalignment.steer" steer_fields "message"
            in
            Ok (Some { ms_message = message })
        | Some _ ->
            Error "misalignment.steer: expected object or null"
      in
      Ok
        (Some
           { med_error_type = error_type;
             med_detailed_explanation = detailed;
             med_steer = steer;
             med_review_target = review_target })
  | _ -> Error "invalid type: expected struct MisalignmentErrorDetails"

let misalignment_of_json j =
  match misalignment_of_json_result j with
  | Ok value -> value
  | Error _ -> None

(* CodexErrorInfo: externally tagged variants plus an
   untagged Other fallback accepting any string or object;
   numbers/bools/arrays are rejected by the Other
   deserializer.  Known-variant object contents are carried
   verbatim (registered divergence). *)
let codex_error_info_validate = function
  | J.String _ | J.Object _ -> Ok ()
  | _ -> Error "codexErrorInfo: expected an error string or object"

(* TurnError decoder: message required; codexErrorInfo,
   additionalDetails and misalignment are Options
   (absent/null is None, additionalDetails/misalignment also
   serde default). *)
let turn_error_of_json j : (turn_error option, string) result =
  match j with
  | J.Null -> Ok None
  | J.Object _ ->
      let ctx = "turn_error" in
      let* fields = fields_of "TurnError" j in
      let* () =
        no_duplicate_known ctx fields
          [ "message"; "codexErrorInfo"; "additionalDetails";
            "misalignment" ]
      in
      let* message = req_string ctx fields "message" in
      let* codex_error_info =
        match field_value fields "codexErrorInfo" with
        | None | Some J.Null -> Ok None
        | Some value ->
            let* () = codex_error_info_validate value in
            Ok (Some value)
      in
      let* additional_details =
        opt_string_strict ctx fields "additionalDetails"
      in
      let* misalignment =
        match field_value fields "misalignment" with
        | None -> Ok None
        | Some value -> misalignment_of_json_result value
      in
      Ok
        (Some
           { te_message = message;
             te_codex_error_info = codex_error_info;
             te_additional_details = additional_details;
             te_misalignment = misalignment })
  | _ -> Error "invalid type: expected struct TurnError"

(* ThreadItem envelope: flattened payload with a known type
   tag plus defaulted startedAtMs/completedAtMs; the four
   payload shapes the round-79 codec covers are validated
   through it, other payload interiors are carried verbatim
   (registered divergence). *)
let thread_item_validate j =
  match j with
  | J.Object _ ->
      let ctx = "thread_item" in
      let* fields = fields_of "ThreadItem" j in
      let* () =
        no_duplicate_known ctx fields
          [ "type"; "startedAtMs"; "completedAtMs" ]
      in
      let* item_type = req_string ctx fields "type" in
      let known_types =
        [ "userMessage"; "hookPrompt"; "agentMessage";
          "functionCallOutput"; "plan"; "reasoning";
          "commandExecution"; "fileChange"; "mcpToolCall";
          "dynamicToolCall"; "collabAgentToolCall";
          "subAgentActivity"; "webSearch"; "imageView"; "sleep";
          "imageGeneration"; "enteredReviewMode";
          "exitedReviewMode"; "contextCompaction" ]
      in
      if not (List.mem item_type known_types) then
        Error ("thread_item: unknown variant `" ^ item_type ^ "`")
      else
        let* _ = opt_i64_strict ctx fields "startedAtMs" in
        let* _ = opt_i64_strict ctx fields "completedAtMs" in
        (match
           Item_codec.thread_item_payload_of_json j
         with
         | Ok _ -> Ok ()
         | Error e -> Error e)
  | _ -> Error "invalid type: expected struct ThreadItem"

(* Turn decoder: id/items/status required, the Option
   fields absent-or-null is None, itemsView serde-defaults
   to Full and otherwise must be a TurnItemsView spelling,
   status must be a TurnStatus spelling (round 82 strict). *)
let turn_of_json j : (turn, string) result =
  match j with
  | J.Object _ ->
      let ctx = "turn" in
      let* fields = fields_of "Turn" j in
      let* () =
        no_duplicate_known ctx fields
          [ "id"; "clientTurnId"; "rootTurnId"; "items";
            "itemsView"; "status"; "error"; "startedAt";
            "completedAt"; "durationMs" ]
      in
      let* id = req_string ctx fields "id" in
      let* client_turn_id =
        opt_string_strict ctx fields "clientTurnId"
      in
      let* root_turn_id = opt_string_strict ctx fields "rootTurnId" in
      let* items =
        match field_value fields "items" with
        | Some (J.Array items) ->
            let* () =
              validate_all (List.map thread_item_validate items)
            in
            Ok items
        | Some _ -> Error "turn.items: expected a sequence"
        | None -> Error "missing field `items`"
      in
      let* items_view =
        match field_value fields "itemsView" with
        | None -> Ok Full
        | Some (J.String value) -> (
            match turn_items_view_of_string value with
            | Some view -> Ok view
            | None ->
                Error ("turn.itemsView: unknown variant `" ^ value ^ "`"))
        | Some _ -> Error "turn.itemsView: expected string"
      in
      let* status = req_string ctx fields "status" in
      let* () =
        if
          List.mem status
            [ "completed"; "interrupted"; "failed"; "inProgress" ]
        then Ok ()
        else Error ("turn.status: unknown variant `" ^ status ^ "`")
      in
      let* error =
        match field_value fields "error" with
        | None -> Ok None
        | Some value -> turn_error_of_json value
      in
      let* started_at = opt_i64_strict ctx fields "startedAt" in
      let* completed_at = opt_i64_strict ctx fields "completedAt" in
      let* duration_ms = opt_i64_strict ctx fields "durationMs" in
      Ok
        { tu_id = id;
          tu_client_turn_id = client_turn_id;
          tu_root_turn_id = root_turn_id;
          tu_items = items;
          tu_items_view = items_view;
          tu_status = status;
          tu_error = error;
          tu_started_at = started_at;
          tu_completed_at = completed_at;
          tu_duration_ms = duration_ms }
  | _ -> Error "invalid type: expected struct Turn"

let git_info_of_json_result j =
  match j with
  | J.Null -> Ok None
  | J.Object _ ->
      let ctx = "git_info" in
      let* fields = fields_of "GitInfo" j in
      let* () =
        no_duplicate_known ctx fields [ "sha"; "branch"; "originUrl" ]
      in
      let* sha = opt_string_strict ctx fields "sha" in
      let* branch = opt_string_strict ctx fields "branch" in
      let* origin_url = opt_string_strict ctx fields "originUrl" in
      Ok
        (Some
           { gi_sha = sha; gi_branch = branch;
             gi_origin_url = origin_url })
  | _ -> Error "invalid type: expected struct GitInfo"

let thread_section_of_json_result j =
  match j with
  | J.Null -> Ok None
  | J.Object _ ->
      let ctx = "thread_section" in
      let* fields = fields_of "ThreadSection" j in
      let* () =
        no_duplicate_known ctx fields [ "id"; "name"; "appearance" ]
      in
      let* id = req_string ctx fields "id" in
      let* name = req_string ctx fields "name" in
      let* appearance =
        match field_value fields "appearance" with
        | None | Some J.Null -> Ok None
        | Some (J.Object _ as appearance_json) ->
            let* appearance_fields =
              fields_of "ThreadSectionAppearance" appearance_json
            in
            let* () =
              no_duplicate_known "thread_section.appearance"
                appearance_fields [ "icon"; "color" ]
            in
            let* icon =
              opt_string_strict "thread_section.appearance"
                appearance_fields "icon"
            in
            let* color =
              opt_string_strict "thread_section.appearance"
                appearance_fields "color"
            in
            Ok (Some { tsa_icon = icon; tsa_color = color })
        | Some _ ->
            Error "thread_section.appearance: expected object or null"
      in
      Ok (Some { ts_id = id; ts_name = name; ts_appearance = appearance })
  | _ -> Error "invalid type: expected struct ThreadSection"

(* ThreadStatus: internally tagged on type; active requires
   activeFlags of ThreadActiveFlag spellings. *)
let thread_status_validate j =
  match j with
  | J.Object _ ->
      let ctx = "thread_status" in
      let* fields = fields_of "ThreadStatus" j in
      let* () =
        no_duplicate_known ctx fields [ "type"; "activeFlags" ]
      in
      let* status_type = req_string ctx fields "type" in
      (match status_type with
       | "notLoaded" | "idle" | "systemError" -> Ok ()
       | "active" -> (
           match field_value fields "activeFlags" with
           | Some (J.Array flags) ->
               validate_all
                 (List.map
                    (function
                      | J.String
                          ("waitingOnApproval" | "waitingOnUserInput") ->
                          Ok ()
                      | J.String other ->
                          Error
                            ("thread_status.activeFlags: unknown \
                              variant `" ^ other ^ "`")
                      | _ ->
                          Error
                            "thread_status.activeFlags: expected string")
                    flags)
           | Some _ ->
               Error "thread_status.activeFlags: expected a sequence"
           | None -> Error "missing field `activeFlags`")
       | other ->
           Error ("thread_status: unknown variant `" ^ other ^ "`"))
  | _ -> Error "invalid type: expected enum ThreadStatus"

let thread_environment_validate j =
  match j with
  | J.Object _ ->
      let ctx = "thread_environment" in
      let* fields = fields_of "ThreadEnvironment" j in
      let* () =
        no_duplicate_known ctx fields
          [ "environmentId"; "cwd"; "runtimeWorkspaceRoots" ]
      in
      let* _ = req_string ctx fields "environmentId" in
      let* _ = req_string ctx fields "cwd" in
      (match field_value fields "runtimeWorkspaceRoots" with
       | Some (J.Array roots) ->
           validate_all
             (List.map
                (function
                  | J.String _ -> Ok ()
                  | _ ->
                      Error
                        "thread_environment.runtimeWorkspaceRoots: \
                         expected string")
                roots)
       | Some _ ->
           Error
             "thread_environment.runtimeWorkspaceRoots: expected a \
              sequence"
       | None -> Error "missing field `runtimeWorkspaceRoots`")
  | _ -> Error "invalid type: expected struct ThreadEnvironment"

(* ThreadCompatibility decoder: fields newer servers may
   omit (environments/section/sectionEnteredAt/projectId/
   historyMode) serde-default; every Option field
   absent-or-null is None; required scalars, status, source
   and turns are validated strictly (round 82).  projectId
   omission is the version-skew compat shim. *)
let thread_of_json_compat j : (thread, string) result =
  match j with
  | J.Object _ ->
      let ctx = "thread" in
      let* fields = fields_of "Thread" j in
      let* () =
        no_duplicate_known ctx fields
          [ "id"; "environments"; "extra"; "sessionId";
            "forkedFromId"; "attachedToThreadId"; "parentThreadId";
            "preview"; "ephemeral"; "section"; "sectionEnteredAt";
            "projectId"; "historyMode"; "modelProvider"; "model";
            "reasoningEffort"; "createdAt"; "updatedAt";
            "recencyAt"; "status"; "path"; "cwd"; "cliVersion";
            "originator"; "source"; "canAcceptDirectInput";
            "threadSource"; "agentNickname"; "agentRole";
            "gitInfo"; "name"; "daybreakEnabled";
            "daybreakProgramPropagationEnrolled"; "turns" ]
      in
      let* id = req_string ctx fields "id" in
      let* environments =
        match field_value fields "environments" with
        | None | Some J.Null -> Ok None
        | Some (J.Array entries as value) ->
            let* () =
              validate_all
                (List.map thread_environment_validate entries)
            in
            Ok (Some value)
        | Some _ -> Error "thread.environments: expected a sequence"
      in
      let* extra =
        match field_value fields "extra" with
        | None | Some J.Null -> Ok None
        | Some (J.Object _ as value) -> Ok (Some value)
        | Some _ -> Error "thread.extra: expected object or null"
      in
      let* session_id = req_string ctx fields "sessionId" in
      let* forked_from_id =
        opt_string_strict ctx fields "forkedFromId"
      in
      let* attached_to_thread_id =
        opt_string_strict ctx fields "attachedToThreadId"
      in
      let* parent_thread_id =
        opt_string_strict ctx fields "parentThreadId"
      in
      let* preview = req_string ctx fields "preview" in
      let* ephemeral = req_bool ctx fields "ephemeral" in
      let* section =
        match field_value fields "section" with
        | None -> Ok None
        | Some value -> thread_section_of_json_result value
      in
      let* section_entered_at =
        opt_i64_strict ctx fields "sectionEnteredAt"
      in
      let* project_id = opt_string_strict ctx fields "projectId" in
      let* history_mode =
        match field_value fields "historyMode" with
        | None -> Ok P.History_legacy
        | Some value -> (
            match thread_history_mode_of_json value with
            | Some mode -> Ok mode
            | None ->
                Error "thread.historyMode: expected legacy or paginated")
      in
      let* model_provider = req_string ctx fields "modelProvider" in
      let* model = opt_string_strict ctx fields "model" in
      let* reasoning_effort =
        match field_value fields "reasoningEffort" with
        | None | Some J.Null -> Ok None
        | Some (J.String "") ->
            Error "reasoning_effort must not be empty"
        | Some (J.String _ as value) -> Ok (Some value)
        | Some _ -> Error "thread.reasoningEffort: expected string"
      in
      let* created_at = req_i64 ctx fields "createdAt" in
      let* updated_at = req_i64 ctx fields "updatedAt" in
      let* recency_at = opt_i64_strict ctx fields "recencyAt" in
      let* status =
        match field_value fields "status" with
        | Some value ->
            let* () = thread_status_validate value in
            Ok value
        | None -> Error "missing field `status`"
      in
      let* path = opt_string_strict ctx fields "path" in
      let* cwd = req_string ctx fields "cwd" in
      let* cli_version = req_string ctx fields "cliVersion" in
      let* originator = opt_string_strict ctx fields "originator" in
      let* source =
        match field_value fields "source" with
        | Some value -> session_source_of_json_result value
        | None -> Error "missing field `source`"
      in
      let* can_accept_direct_input =
        opt_bool_strict ctx fields "canAcceptDirectInput"
      in
      let* thread_source =
        match field_value fields "threadSource" with
        | None | Some J.Null -> Ok None
        | Some value -> (
            match thread_source_of_json value with
            | Some source -> Ok (Some source)
            | None -> Error "thread.threadSource: expected string")
      in
      let* agent_nickname =
        opt_string_strict ctx fields "agentNickname"
      in
      let* agent_role = opt_string_strict ctx fields "agentRole" in
      let* git_info =
        match field_value fields "gitInfo" with
        | None -> Ok None
        | Some value -> git_info_of_json_result value
      in
      let* name = opt_string_strict ctx fields "name" in
      let* daybreak_enabled =
        opt_bool_strict ctx fields "daybreakEnabled"
      in
      let* daybreak_program_propagation_enrolled =
        opt_bool_strict ctx fields
          "daybreakProgramPropagationEnrolled"
      in
      let* turns =
        match field_value fields "turns" with
        | Some (J.Array items) -> map_result_list turn_of_json items
        | Some _ -> Error "thread.turns: expected a sequence"
        | None -> Error "missing field `turns`"
      in
      Ok
        { th_id = id;
          th_environments = environments;
          th_extra = extra;
          th_session_id = session_id;
          th_forked_from_id = forked_from_id;
          th_attached_to_thread_id = attached_to_thread_id;
          th_parent_thread_id = parent_thread_id;
          th_preview = preview;
          th_ephemeral = ephemeral;
          th_section = section;
          th_section_entered_at = section_entered_at;
          th_project_id = project_id;
          th_history_mode = history_mode;
          th_model_provider = model_provider;
          th_model = model;
          th_reasoning_effort = reasoning_effort;
          th_created_at = created_at;
          th_updated_at = updated_at;
          th_recency_at = recency_at;
          th_status = status;
          th_path = path;
          th_cwd = cwd;
          th_cli_version = cli_version;
          th_originator = originator;
          th_source = source;
          th_can_accept_direct_input = can_accept_direct_input;
          th_thread_source = thread_source;
          th_agent_nickname = agent_nickname;
          th_agent_role = agent_role;
          th_git_info = git_info;
          th_name = name;
          th_daybreak_enabled = daybreak_enabled;
          th_daybreak_program_propagation_enrolled =
            daybreak_program_propagation_enrolled;
          th_turns = turns }
  | _ -> Error "invalid type: expected struct Thread"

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

(* ---------- realtime_history.rs decoders (round 82) ----------
   The params/entry/response wire shapes previously had no
   decode path; a forged wire was honoured verbatim. *)

let realtime_coverage_of_string = function
  | "unsupported" -> Some Unsupported
  | "pending" -> Some Pending
  | "ready" -> Some Ready
  | _ -> None

let realtime_list_params_of_json j =
  match j with
  | J.Object _ ->
      let ctx = "realtime_list_params" in
      let* fields = fields_of "ThreadRealtimeListParams" j in
      let* () =
        no_duplicate_known ctx fields
          [ "threadId"; "sessionId"; "fromObservedAtMs";
            "toObservedAtMs"; "order"; "afterPosition"; "eventId";
            "cursor"; "limit"; "snapshotEnd";
            "requiredThroughPosition" ]
      in
      let* thread_id = req_string ctx fields "threadId" in
      let* session_id = opt_string_strict ctx fields "sessionId" in
      let* from_observed_at_ms =
        opt_i64_strict ctx fields "fromObservedAtMs"
      in
      let* to_observed_at_ms =
        opt_i64_strict ctx fields "toObservedAtMs"
      in
      let* order =
        match field_value fields "order" with
        | None | Some J.Null -> Ok None
        | Some (J.String value) -> (
            match realtime_order_of_string value with
            | Some order -> Ok (Some order)
            | None ->
                Error
                  ("realtime_list_params.order: unknown variant `"
                   ^ value ^ "`"))
        | Some _ -> Error "realtime_list_params.order: expected string"
      in
      let* after_position =
        opt_u64_strict ctx fields "afterPosition"
      in
      let* event_id = opt_string_strict ctx fields "eventId" in
      let* cursor = opt_string_strict ctx fields "cursor" in
      let* limit = opt_u32_strict ctx fields "limit" in
      let* snapshot_end = opt_u64_strict ctx fields "snapshotEnd" in
      let* required_through_position =
        opt_u64_strict ctx fields "requiredThroughPosition"
      in
      Ok
        { rp_thread_id = thread_id;
          rp_session_id = session_id;
          rp_from_observed_at_ms = from_observed_at_ms;
          rp_to_observed_at_ms = to_observed_at_ms;
          rp_order = order;
          rp_after_position = after_position;
          rp_event_id = event_id;
          rp_cursor = cursor;
          rp_limit = limit;
          rp_snapshot_end = snapshot_end;
          rp_required_through_position = required_through_position }
  | _ -> Error "invalid type: expected struct ThreadRealtimeListParams"

(* ThreadRealtimeItem envelope: id/realtimeSessionId
   required, observedAtMs defaulted Option, flattened
   content validated through the round-81 content codec. *)
let realtime_item_validate j =
  match j with
  | J.Object _ ->
      let ctx = "realtime_item" in
      let* fields = fields_of "ThreadRealtimeItem" j in
      let* () =
        no_duplicate_known ctx fields
          [ "id"; "realtimeSessionId"; "observedAtMs"; "type" ]
      in
      let* _ = req_string ctx fields "id" in
      let* _ = req_string ctx fields "realtimeSessionId" in
      let* observed_at_ms =
        opt_i64_strict ctx fields "observedAtMs"
      in
      (match Absent.thread_realtime_item_content_of_json j with
       | Ok _ -> Ok observed_at_ms
       | Error e -> Error e)
  | _ -> Error "invalid type: expected struct ThreadRealtimeItem"

let realtime_entry_of_json j =
  match j with
  | J.Object _ ->
      let ctx = "realtime_entry" in
      let* fields = fields_of "ThreadRealtimeEntry" j in
      let* () =
        no_duplicate_known ctx fields [ "position"; "item" ]
      in
      let* position = req_u64 ctx fields "position" in
      let* item =
        match field_value fields "item" with
        | Some value -> Ok value
        | None -> Error "missing field `item`"
      in
      let* observed_at_ms = realtime_item_validate item in
      Ok
        { re_position = position;
          re_observed_at_ms =
            (match observed_at_ms with Some n -> n | None -> 0L);
          re_event_id = None;
          re_session_id = None;
          re_item = item }
  | _ -> Error "invalid type: expected struct ThreadRealtimeEntry"

let realtime_list_response_of_json j =
  match j with
  | J.Object _ ->
      let ctx = "realtime_list_response" in
      let* fields = fields_of "ThreadRealtimeListResponse" j in
      let* () =
        no_duplicate_known ctx fields
          [ "data"; "nextCursor"; "snapshotEnd";
            "projectedThroughItemIndex"; "coverage" ]
      in
      let* data =
        match field_value fields "data" with
        | Some (J.Array entries) ->
            map_result_list realtime_entry_of_json entries
        | Some _ ->
            Error "realtime_list_response.data: expected a sequence"
        | None -> Error "missing field `data`"
      in
      let* next_cursor = opt_string_strict ctx fields "nextCursor" in
      let* snapshot_end = req_u64 ctx fields "snapshotEnd" in
      let* projected_through_item_index =
        req_u64 ctx fields "projectedThroughItemIndex"
      in
      let* coverage =
        match field_value fields "coverage" with
        | Some (J.String value) -> (
            match realtime_coverage_of_string value with
            | Some coverage -> Ok coverage
            | None ->
                Error
                  ("realtime_list_response.coverage: unknown \
                    variant `" ^ value ^ "`"))
        | Some _ ->
            Error "realtime_list_response.coverage: expected string"
        | None -> Error "missing field `coverage`"
      in
      Ok
        { rr_data = data;
          rr_next_cursor = next_cursor;
          rr_snapshot_end = snapshot_end;
          rr_projected_through_item_index =
            projected_through_item_index;
          rr_coverage = coverage }
  | _ ->
      Error "invalid type: expected struct ThreadRealtimeListResponse"
