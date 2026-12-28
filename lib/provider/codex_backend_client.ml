(* Backend-client main-path client (unit-test surface round
   nine).  Upstream: backend-client/src/client.rs plus
   client/{analytics,chatgpt_turn_cost,plan_history,profile,
   rate_limit_resets,task_usage,thread_usage,turn_usage}.rs and
   types.rs.  The transport is an injected send seam (the
   wiremock role in upstream tests); request shaping, header
   precedence, response decoding and ownership validation are
   production code here.  Credential headers supplied by a
   provider never override this client's own auth: headers_with
   applies client auth and the selected account after any
   initial headers, and the API-key turn-cost query forwards
   only the organization/project scope headers.  Decode errors
   for billing-shaped responses carry fixed wording and never
   echo the body. *)

module B = Codex_backend
module J = Codex_json

let ( let* ) = Result.bind

type request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
}

type response = { status : int; content_type : string; body : string }

type request_error = { status : int option; message : string }

let error message = Error { status = None; message }
let status_error status message = Error { status = Some status; message }

type client = {
  base_url : string;
  style : B.path_style;
  auth_headers : (string * string) list;
  account_id : string option;
  fedramp : bool;
  user_agent : string option;
  send : request -> (response, string) result;
}

let make_client ~base_url ?style ?(auth_headers = []) ?account_id
    ?(fedramp = false) ?user_agent ~send () =
  let base_url = B.normalize_backend_base_url base_url in
  let style =
    match style with
    | Some style -> style
    | None -> B.path_style_of_base_url base_url
  in
  { base_url; style; auth_headers; account_id; fedramp; user_agent; send }

let with_path_style client style = { client with style }

let with_chatgpt_account_id client account_id =
  { client with account_id = Some account_id }

(* headers_with: initial headers first, then user agent, client
   auth, selected account and fedramp routing replace any
   same-name initial values (case-insensitive). *)
let headers_with client initial =
  B.backend_headers ~initial ~user_agent:client.user_agent
    ~auth_headers:client.auth_headers ~account_id:client.account_id
    ~fedramp:client.fedramp

let headers client = headers_with client []

let exec client ~meth ~url ?(initial = []) ?body () =
  let headers =
    let headers = headers_with client initial in
    match body with
    | Some _ ->
        List.filter
          (fun (k, _) -> String.lowercase_ascii k <> "content-type")
          headers
        @ [ ("content-type", "application/json") ]
    | None -> headers
  in
  match client.send { meth; url; headers; body } with
  | Error message -> error message
  | Ok resp ->
      if resp.status >= 200 && resp.status < 300 then Ok resp
      else
        status_error resp.status
          (B.exec_failure_message ~meth ~url ~status:resp.status
             ~content_type:resp.content_type ~body:resp.body)

let decode_body resp message decode =
  match J.of_string resp.body with
  | Error _ -> error message
  | Ok json -> (
      match decode json with Ok value -> Ok value | Error _ -> error message)

(* ---------- JSON decode helpers (serde struct semantics) ---------- *)

let fields_of = function
  | J.Obj fields -> Ok fields
  | _ -> Error "expected object"

let check_duplicates known fields =
  let rec go seen = function
    | [] -> Ok ()
    | (name, _) :: rest ->
        if List.mem name known && List.mem name seen then
          Error ("duplicate field " ^ name)
        else go (name :: seen) rest
  in
  go [] fields

let lookup name fields =
  List.fold_left
    (fun acc (k, v) -> if k = name then Some v else acc)
    None fields

let int64_of_json = function
  | J.Num text -> (
      match Int64.of_string_opt text with
      | Some value
        when not
               (String.contains text '.'
               || String.contains text 'e'
               || String.contains text 'E') ->
          Ok value
      | _ -> Error "expected integer")
  | _ -> Error "expected integer"

let float_of_json = function
  | J.Num text -> (
      match float_of_string_opt text with
      | Some value -> Ok value
      | None -> Error "expected number")
  | _ -> Error "expected number"

let req_string name fields =
  match lookup name fields with
  | Some (J.Str value) -> Ok value
  | _ -> Error ("missing or invalid " ^ name)

let opt_string name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str value) -> Ok (Some value)
  | Some _ -> Error ("invalid " ^ name)

let req_bool name fields =
  match lookup name fields with
  | Some (J.Bool value) -> Ok value
  | _ -> Error ("missing or invalid " ^ name)

let opt_bool name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error ("invalid " ^ name)

let req_int64 name fields =
  match lookup name fields with
  | Some value -> int64_of_json value
  | None -> Error ("missing " ^ name)

let opt_int64 name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some value -> int64_of_json value |> Result.map (fun v -> Some v)

let req_float name fields =
  match lookup name fields with
  | Some value -> float_of_json value
  | None -> Error ("missing " ^ name)

let opt_float name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some value -> float_of_json value |> Result.map (fun v -> Some v)

let req_list name fields =
  match lookup name fields with
  | Some (J.Arr values) -> Ok values
  | _ -> Error ("missing or invalid " ^ name)

let opt_list name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Arr values) -> Ok (Some values)
  | Some _ -> Error ("invalid " ^ name)

let map_decode decode values =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | value :: rest -> (
        match decode value with
        | Ok decoded -> go (decoded :: acc) rest
        | Error e -> Error e)
  in
  go [] values

let string_list_of_json values =
  map_decode
    (function J.Str value -> Ok value | _ -> Error "expected string")
    values

let opt_string_list name fields =
  match opt_list name fields with
  | Ok None -> Ok None
  | Ok (Some values) ->
      string_list_of_json values |> Result.map (fun v -> Some v)
  | Error e -> Error e

let float_map_of_json = function
  | J.Obj fields ->
      map_decode
        (fun (name, value) ->
          float_of_json value |> Result.map (fun v -> (name, v)))
        fields
  | _ -> Error "expected object"

(* ---------- user settings / workspace messages ---------- *)

type user_settings = { commit_attribution_enabled : bool }

let user_settings_of_json json =
  let* fields = fields_of json in
  let* () = check_duplicates [ "commit_attribution_enabled" ] fields in
  match lookup "commit_attribution_enabled" fields with
  | None -> Ok { commit_attribution_enabled = false }
  | Some (J.Bool value) -> Ok { commit_attribution_enabled = value }
  | Some _ -> Error "invalid commit_attribution_enabled"

let user_settings_url client =
  B.settings_user_url client.base_url client.style

let get_user_settings client =
  let url = user_settings_url client in
  let* resp =
    exec client ~meth:"GET" ~url
      ~initial:[ ("cache-control", B.user_settings_cache_control) ]
      ()
  in
  decode_body resp "Invalid user settings response." user_settings_of_json

type workspace_message_type = Headline | Announcement | Unknown_message_type

type workspace_message = {
  message_id : string;
  message_type : workspace_message_type;
  message_body : string;
  created_at : string option;
  archived_at : string option;
}

let workspace_message_of_json json =
  let* fields = fields_of json in
  let* () =
    check_duplicates
      [ "message_id"; "message_type"; "message_body"; "created_at";
        "archived_at" ]
      fields
  in
  let* message_id = req_string "message_id" fields in
  let* raw_type = req_string "message_type" fields in
  let* message_body = req_string "message_body" fields in
  let* created_at = opt_string "created_at" fields in
  let* archived_at = opt_string "archived_at" fields in
  let message_type =
    match raw_type with
    | "headline" -> Headline
    | "announcement" -> Announcement
    | _ -> Unknown_message_type
  in
  Ok { message_id; message_type; message_body; created_at; archived_at }

let workspace_messages_of_json json =
  let* fields = fields_of json in
  let* () = check_duplicates [ "messages" ] fields in
  match lookup "messages" fields with
  | None -> Ok []
  | Some (J.Arr values) -> map_decode workspace_message_of_json values
  | Some _ -> Error "invalid messages"

let workspace_messages_url client =
  B.workspace_messages_url client.base_url client.style

let list_workspace_messages client =
  let url = workspace_messages_url client in
  let* resp =
    exec client ~meth:"GET" ~url
      ~initial:[ ("cache-control", B.workspace_messages_cache_control) ]
      ()
  in
  decode_body resp "Invalid workspace messages response."
    workspace_messages_of_json

let token_usage_profile_url client =
  B.profiles_me_url client.base_url client.style

let send_add_credits_nudge_email_url client =
  B.send_add_credits_nudge_email_url client.base_url client.style

let send_add_credits_nudge_email client credit_type =
  let url = send_add_credits_nudge_email_url client in
  let body = J.to_string (B.add_credits_nudge_body credit_type) in
  let* _resp = exec client ~meth:"POST" ~url ~body () in
  Ok ()

(* ---------- rate-limit snapshot mapping ---------- *)

type rate_limit_window = {
  used_percent : float;
  window_minutes : int64 option;
  resets_at : int64 option;
}

type credits_snapshot = {
  has_credits : bool;
  unlimited : bool;
  balance : string option;
}

type individual_limit = {
  unit : string;
  limit : string;
  used : string;
  remaining_percent : int64;
  resets_at : int64;
}

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : credits_snapshot option;
  individual_limit : individual_limit option;
  spend_control_reached : bool option;
  plan_type : string option;
  rate_limit_reached_type : string option;
}

let window_of_json json =
  let* fields = fields_of json in
  let* () =
    check_duplicates
      [ "used_percent"; "limit_window_seconds"; "reset_after_seconds";
        "reset_at" ]
      fields
  in
  let* used_percent = req_int64 "used_percent" fields in
  let* limit_window_seconds = req_int64 "limit_window_seconds" fields in
  let* _reset_after_seconds = req_int64 "reset_after_seconds" fields in
  let* reset_at = req_int64 "reset_at" fields in
  Ok
    {
      used_percent = Int64.to_float used_percent;
      window_minutes =
        (if limit_window_seconds <= 0L then None
         else Some (Int64.div (Int64.add limit_window_seconds 59L) 60L));
      resets_at = Some reset_at;
    }

let opt_window name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some value -> window_of_json value |> Result.map (fun v -> Some v)

(* RateLimitStatusDetails: allowed/limit_reached are required
   booleans; the windows are double-option (absent or null). *)
let rate_limit_details_windows json =
  let* fields = fields_of json in
  let* () =
    check_duplicates
      [ "allowed"; "limit_reached"; "primary_window"; "secondary_window" ]
      fields
  in
  let* _allowed = req_bool "allowed" fields in
  let* _limit_reached = req_bool "limit_reached" fields in
  let* primary = opt_window "primary_window" fields in
  let* secondary = opt_window "secondary_window" fields in
  Ok (primary, secondary)

let credits_of_json json =
  let* fields = fields_of json in
  let* has_credits = req_bool "has_credits" fields in
  let* unlimited = req_bool "unlimited" fields in
  let* balance = opt_string "balance" fields in
  Ok { has_credits; unlimited; balance }

let individual_limit_of_json json =
  let* fields = fields_of json in
  let* unit_raw = opt_string "unit" fields in
  let* limit = req_string "limit" fields in
  let* used = req_string "used" fields in
  let* _remaining = req_string "remaining" fields in
  let* _used_percent = req_int64 "used_percent" fields in
  let* remaining_percent = req_int64 "remaining_percent" fields in
  let* _reset_after_seconds = req_int64 "reset_after_seconds" fields in
  let* resets_at = req_int64 "reset_at" fields in
  (* An unknown unit drops only the individual limit, keeping
     the rest of the account snapshot. *)
  match B.map_individual_limit_unit unit_raw with
  | None -> Ok None
  | Some unit ->
      Ok (Some { unit; limit; used; remaining_percent; resets_at })

let make_snapshot ~limit_id ~limit_name ~normal_model_slug ~rate_limit
    ~credits ~spend_control ~plan_type ~rate_limit_reached_type =
  let* primary, secondary =
    match rate_limit with
    | None -> Ok (None, None)
    | Some details -> rate_limit_details_windows details
  in
  let* credits =
    match credits with
    | None -> Ok None
    | Some details -> credits_of_json details |> Result.map (fun v -> Some v)
  in
  let* spend_control_reached, individual_limit =
    match spend_control with
    | None -> Ok (None, None)
    | Some details ->
        let* fields = fields_of details in
        let* reached = req_bool "reached" fields in
        let* individual =
          match lookup "individual_limit" fields with
          | None | Some J.Null -> Ok None
          | Some value -> individual_limit_of_json value
        in
        Ok (Some reached, individual)
  in
  Ok
    {
      limit_id;
      limit_name;
      normal_model_slug;
      primary;
      secondary;
      credits;
      individual_limit;
      spend_control_reached;
      plan_type;
      rate_limit_reached_type;
    }

let double_option name fields =
  match lookup name fields with
  | None | Some J.Null -> None
  | Some value -> Some value

let additional_snapshot ~plan_type json =
  let* fields = fields_of json in
  let* () =
    check_duplicates [ "limit_name"; "metered_feature"; "rate_limit" ]
      fields
  in
  let* limit_name = req_string "limit_name" fields in
  let* metered_feature = req_string "metered_feature" fields in
  make_snapshot ~limit_id:(Some metered_feature)
    ~limit_name:(Some limit_name) ~normal_model_slug:None
    ~rate_limit:(double_option "rate_limit" fields) ~credits:None
    ~spend_control:None ~plan_type ~rate_limit_reached_type:None

(* rate_limit_snapshots_from_payload: the primary snapshot is
   always present (zero windows when rate_limit is absent);
   additional snapshots carry no credits, spend control or
   reached type.  An unknown reached kind maps to None. *)
let rate_limit_snapshots_from_payload json =
  let* fields = fields_of json in
  let* () =
    check_duplicates
      [ "plan_type"; "rate_limit"; "credits"; "spend_control";
        "additional_rate_limits"; "rate_limit_reached_type" ]
      fields
  in
  let* raw_plan = req_string "plan_type" fields in
  let plan_type = Some (B.map_backend_plan_type raw_plan) in
  let* rate_limit_reached_type =
    match double_option "rate_limit_reached_type" fields with
    | None -> Ok None
    | Some details ->
        let* detail_fields = fields_of details in
        let* kind = req_string "type" detail_fields in
        Ok (B.map_rate_limit_reached_kind kind)
  in
  let* primary =
    make_snapshot ~limit_id:(Some "codex") ~limit_name:None
      ~normal_model_slug:None
      ~rate_limit:(double_option "rate_limit" fields)
      ~credits:(double_option "credits" fields)
      ~spend_control:(double_option "spend_control" fields) ~plan_type
      ~rate_limit_reached_type
  in
  let* additional =
    match double_option "additional_rate_limits" fields with
    | None -> Ok []
    | Some (J.Arr values) ->
        map_decode (additional_snapshot ~plan_type) values
    | Some _ -> Error "invalid additional_rate_limits"
  in
  Ok (primary :: additional)

(* get_rate_limits preference: limit_id codex, else the first
   snapshot; an empty list has no preferred snapshot. *)
let preferred_snapshot snapshots =
  match
    List.find_opt (fun snapshot -> snapshot.limit_id = Some "codex")
      snapshots
  with
  | Some snapshot -> Some snapshot
  | None -> ( match snapshots with [] -> None | first :: _ -> Some first)

(* ---------- rate-limit reset credits ---------- *)

type reset_credits_summary = { available_count : int64 }

let reset_credits_summary_of_json json =
  let* fields = fields_of json in
  let* () = check_duplicates [ "available_count" ] fields in
  let* available_count = req_int64 "available_count" fields in
  Ok { available_count }

type rate_limits_with_reset_credits = {
  rate_limits : rate_limit_snapshot list;
  ordinary_usage_allowed : bool option;
  rate_limit_reset_credits : reset_credits_summary option;
  account_id : string option;
  user_id : string option;
  rate_limit_upsell : J.t option;
}

let rate_limit_status_url client = B.usage_url client.base_url client.style

let rate_limit_reset_credits_url client =
  B.rate_limit_reset_credits_url client.base_url client.style

let consume_rate_limit_reset_credit_url client =
  B.rate_limit_reset_credits_consume_url client.base_url client.style

(* The outer status struct owns additional_rate_limits (with
   normal_model_slug beside the flattened details), the reset
   summary, account/user ids and the raw upsell value; the
   remaining fields decode as the flattened payload, so the
   payload arm never double-counts additional limits. *)
let rate_limits_with_reset_credits_of_json json =
  let* fields = fields_of json in
  let outer =
    [ "additional_rate_limits"; "rate_limit_reset_credits"; "account_id";
      "user_id"; "rate_limit_upsell" ]
  in
  let* () = check_duplicates outer fields in
  let payload_fields =
    List.filter (fun (name, _) -> not (List.mem name outer)) fields
  in
  let* snapshots = rate_limit_snapshots_from_payload (J.Obj payload_fields) in
  let plan_type =
    match snapshots with
    | first :: _ -> first.plan_type
    | [] -> None
  in
  let* additional =
    match double_option "additional_rate_limits" fields with
    | None -> Ok []
    | Some (J.Arr values) ->
        map_decode
          (fun item ->
            let* item_fields = fields_of item in
            let* normal_model_slug =
              opt_string "normal_model_slug" item_fields
            in
            let details =
              J.Obj
                (List.filter
                   (fun (name, _) -> name <> "normal_model_slug")
                   item_fields)
            in
            let* snapshot = additional_snapshot ~plan_type details in
            Ok { snapshot with normal_model_slug })
          values
    | Some _ -> Error "invalid additional_rate_limits"
  in
  let* rate_limit_reset_credits =
    match double_option "rate_limit_reset_credits" fields with
    | None -> Ok None
    | Some value ->
        reset_credits_summary_of_json value
        |> Result.map (fun v -> Some v)
  in
  let* account_id = opt_string "account_id" fields in
  let* user_id = opt_string "user_id" fields in
  (* ordinary_usage_allowed is the backend decision in
     rate_limit.allowed; absence is not permission and the
     display percent never substitutes for it. *)
  let ordinary_usage_allowed =
    match double_option "rate_limit" payload_fields with
    | Some (J.Obj limit_fields) -> (
        match lookup "allowed" limit_fields with
        | Some (J.Bool allowed) -> Some allowed
        | _ -> None)
    | _ -> None
  in
  Ok
    {
      rate_limits = snapshots @ additional;
      ordinary_usage_allowed;
      rate_limit_reset_credits;
      account_id;
      user_id;
      rate_limit_upsell = double_option "rate_limit_upsell" fields;
    }

let get_rate_limits_for_usage client ~supports_luna_reserve =
  let url = rate_limit_status_url client in
  let initial =
    if supports_luna_reserve then [ ("x-openai-codex-luna-reserve", "1") ]
    else []
  in
  let* resp = exec client ~meth:"GET" ~url ~initial () in
  decode_body resp "Invalid rate limit status response."
    rate_limits_with_reset_credits_of_json

let get_rate_limits_with_reset_credits client =
  get_rate_limits_for_usage client ~supports_luna_reserve:false

let get_rate_limits_with_luna_reserve client =
  get_rate_limits_for_usage client ~supports_luna_reserve:true

type reset_credit_details = {
  id : string;
  reset_type : string;
  status : string;
  granted_at : string;
  expires_at : string option;
  title : string option;
  description : string option;
}

type reset_credits_details = {
  credits : reset_credit_details list;
  available_count : int64;
}

let reset_credit_details_of_json json =
  let* fields = fields_of json in
  let* id = req_string "id" fields in
  let* reset_type = req_string "reset_type" fields in
  let* status = req_string "status" fields in
  let* granted_at = req_string "granted_at" fields in
  let* expires_at = opt_string "expires_at" fields in
  let* title = opt_string "title" fields in
  let* description = opt_string "description" fields in
  Ok { id; reset_type; status; granted_at; expires_at; title; description }

let reset_credits_details_of_json json =
  let* fields = fields_of json in
  let* () = check_duplicates [ "credits"; "available_count" ] fields in
  let* raw_credits = req_list "credits" fields in
  let* credits = map_decode reset_credit_details_of_json raw_credits in
  let* available_count = req_int64 "available_count" fields in
  Ok { credits; available_count }

let list_rate_limit_reset_credits client =
  let url = rate_limit_reset_credits_url client in
  let* resp = exec client ~meth:"GET" ~url () in
  decode_body resp "Invalid rate limit reset credits response."
    reset_credits_details_of_json

type consume_code = Reset | Nothing_to_reset | No_credit | Already_redeemed

type consume_response = { code : consume_code; windows_reset : int64 }

let consume_response_of_json json =
  let* fields = fields_of json in
  let* () = check_duplicates [ "code"; "windows_reset" ] fields in
  let* raw_code = req_string "code" fields in
  let* code =
    match raw_code with
    | "reset" -> Ok Reset
    | "nothing_to_reset" -> Ok Nothing_to_reset
    | "no_credit" -> Ok No_credit
    | "already_redeemed" -> Ok Already_redeemed
    | _ -> Error "unknown consume code"
  in
  let* windows_reset =
    match lookup "windows_reset" fields with
    | None -> Ok 0L
    | Some value -> int64_of_json value
  in
  Ok { code; windows_reset }

let consume_request_body ~redeem_request_id ~credit_id =
  J.obj
    (("redeem_request_id", J.str redeem_request_id)
    ::
    (match credit_id with
    | Some id -> [ ("credit_id", J.str id) ]
    | None -> []))

let consume_rate_limit_reset_credit_request client ~redeem_request_id
    ~credit_id =
  let url = consume_rate_limit_reset_credit_url client in
  let body =
    J.to_string (consume_request_body ~redeem_request_id ~credit_id)
  in
  let* resp = exec client ~meth:"POST" ~url ~body () in
  decode_body resp "Invalid rate limit reset credit response."
    consume_response_of_json

let consume_rate_limit_reset_credit client redeem_request_id =
  consume_rate_limit_reset_credit_request client ~redeem_request_id
    ~credit_id:None

let consume_rate_limit_reset_credit_by_id client ~redeem_request_id
    ~credit_id =
  consume_rate_limit_reset_credit_request client ~redeem_request_id
    ~credit_id:(Some credit_id)

(* ---------- plan limit history ---------- *)

type plan_limit_value = { value_key : string; basis_points : float }

type plan_limit_breakdown = {
  dimension : string;
  rows : plan_limit_value list;
}

type plan_limit_period = {
  period_id : string;
  window_minutes : int64;
  period_plan_type : string;
  starts_at : string;
  ends_at : string;
  accounting_complete : bool;
  used_basis_points : float option;
  breakdowns : plan_limit_breakdown list option;
}

type plan_limit_history = {
  data_as_of : string option;
  coverage_start : string option;
  coverage_complete : bool;
  approximate : bool;
  boundary_tolerance_seconds : int64 option;
  periods : plan_limit_period list;
}

let plan_limit_history_of_json json =
  let* fields = fields_of json in
  let* data_as_of = opt_string "data_as_of" fields in
  let* coverage_start = opt_string "coverage_start" fields in
  let* coverage_complete = req_bool "coverage_complete" fields in
  let* approximate =
    match lookup "approximate" fields with
    | None -> Ok true
    | Some (J.Bool value) -> Ok value
    | Some _ -> Error "invalid approximate"
  in
  let* boundary_tolerance_seconds =
    opt_int64 "boundary_tolerance_seconds" fields
  in
  let* raw_periods = req_list "periods" fields in
  let* periods =
    map_decode
      (fun period ->
        let* period_fields = fields_of period in
        let* period_id = req_string "id" period_fields in
        let* window_minutes = req_int64 "window_minutes" period_fields in
        let* period_plan_type = req_string "plan_type" period_fields in
        let* starts_at = req_string "starts_at" period_fields in
        let* ends_at = req_string "ends_at" period_fields in
        let* accounting_complete =
          req_bool "accounting_complete" period_fields
        in
        let* used_basis_points =
          opt_float "used_basis_points" period_fields
        in
        let* breakdowns =
          match opt_list "breakdowns" period_fields with
          | Ok None -> Ok None
          | Ok (Some raw_breakdowns) ->
              map_decode
                (fun breakdown ->
                  let* breakdown_fields = fields_of breakdown in
                  let* raw_dimension =
                    req_string "dimension" breakdown_fields
                  in
                  let dimension =
                    match raw_dimension with
                    | "thread_source" | "turn_trigger" | "model" | "surface"
                      ->
                        raw_dimension
                    | _ -> "unknown"
                  in
                  let* raw_rows = req_list "rows" breakdown_fields in
                  let* rows =
                    map_decode
                      (fun row ->
                        let* row_fields = fields_of row in
                        let* value_key = req_string "key" row_fields in
                        let* basis_points =
                          req_float "basis_points" row_fields
                        in
                        Ok { value_key; basis_points })
                      raw_rows
                  in
                  Ok { dimension; rows })
                raw_breakdowns
              |> Result.map (fun value -> Some value)
          | Error e -> Error e
        in
        Ok
          {
            period_id;
            window_minutes;
            period_plan_type;
            starts_at;
            ends_at;
            accounting_complete;
            used_basis_points;
            breakdowns;
          })
      raw_periods
  in
  Ok
    {
      data_as_of;
      coverage_start;
      coverage_complete;
      approximate;
      boundary_tolerance_seconds;
      periods;
    }

let plan_limit_history_url client =
  let prefix =
    match client.style with B.Codex_api -> "api/codex" | B.Chatgpt_api -> "wham"
  in
  Printf.sprintf "%s/%s/usage/plan_limit_history?days=7" client.base_url
    prefix

(* A 404 is an undeployed route (no report); every other
   failure keeps its status. *)
let get_plan_limit_history client =
  let url = plan_limit_history_url client in
  match exec client ~meth:"GET" ~url () with
  | Error { status = Some 404; _ } -> Ok None
  | Error e -> Error e
  | Ok resp ->
      decode_body resp "Invalid plan history response."
        plan_limit_history_of_json
      |> Result.map (fun value -> Some value)

(* ---------- account profile ---------- *)

type profile_identity = {
  display_name : string option;
  username : string option;
}

type profile_metadata = {
  stats_as_of : string option;
  stats_error : string option;
}

type daily_bucket = { start_date : string; tokens : int64 }

type token_usage_stats = {
  lifetime_tokens : int64 option;
  peak_daily_tokens : int64 option;
  longest_running_turn_sec : int64 option;
  current_streak_days : int64 option;
  longest_streak_days : int64 option;
  daily_usage_buckets : daily_bucket list option;
}

type profile_invocation_kind = Plugin_kind | Skill_kind | Unknown_kind

type profile_invocation = {
  kind : profile_invocation_kind;
  invocation_plugin_name : string option;
  invocation_skill_name : string option;
  usage_count : int64 option;
}

type profile_stats = {
  tokens : token_usage_stats;
  fast_mode_usage_percentage : string option;
  most_used_reasoning_effort : string option;
  most_used_reasoning_effort_percentage : string option;
  unique_skills_used : int64 option;
  total_skills_used : int64 option;
  total_threads : int64 option;
  top_invocations : profile_invocation list option;
}

type account_profile = {
  profile : profile_identity option;
  metadata : profile_metadata option;
  stats : profile_stats;
}

let opt_number_spelling name fields =
  match lookup name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Num text) -> Ok (Some text)
  | Some _ -> Error ("invalid " ^ name)

let token_usage_stats_of_fields fields =
  let* lifetime_tokens = opt_int64 "lifetime_tokens" fields in
  let* peak_daily_tokens = opt_int64 "peak_daily_tokens" fields in
  let* longest_running_turn_sec =
    opt_int64 "longest_running_turn_sec" fields
  in
  let* current_streak_days = opt_int64 "current_streak_days" fields in
  let* longest_streak_days = opt_int64 "longest_streak_days" fields in
  let* daily_usage_buckets =
    match opt_list "daily_usage_buckets" fields with
    | Ok None -> Ok None
    | Ok (Some raw_buckets) ->
        map_decode
          (fun bucket ->
            let* bucket_fields = fields_of bucket in
            let* start_date = req_string "start_date" bucket_fields in
            let* tokens = req_int64 "tokens" bucket_fields in
            Ok { start_date; tokens })
          raw_buckets
        |> Result.map (fun value -> Some value)
    | Error e -> Error e
  in
  Ok
    {
      lifetime_tokens;
      peak_daily_tokens;
      longest_running_turn_sec;
      current_streak_days;
      longest_streak_days;
      daily_usage_buckets;
    }

let account_profile_of_json json =
  let* fields = fields_of json in
  let* profile =
    match lookup "profile" fields with
    | None | Some J.Null -> Ok None
    | Some value ->
        let* profile_fields = fields_of value in
        let* display_name = opt_string "display_name" profile_fields in
        let* username = opt_string "username" profile_fields in
        Ok (Some { display_name; username })
  in
  let* metadata =
    match lookup "metadata" fields with
    | None | Some J.Null -> Ok None
    | Some value ->
        let* metadata_fields = fields_of value in
        let* stats_as_of = opt_string "stats_as_of" metadata_fields in
        let* stats_error = opt_string "stats_error" metadata_fields in
        Ok (Some { stats_as_of; stats_error })
  in
  let* stats =
    match lookup "stats" fields with
    | Some value ->
        let* stats_fields = fields_of value in
        let* tokens = token_usage_stats_of_fields stats_fields in
        let* fast_mode_usage_percentage =
          opt_number_spelling "fast_mode_usage_percentage" stats_fields
        in
        let* most_used_reasoning_effort =
          opt_string "most_used_reasoning_effort" stats_fields
        in
        let* most_used_reasoning_effort_percentage =
          opt_number_spelling "most_used_reasoning_effort_percentage"
            stats_fields
        in
        let* unique_skills_used = opt_int64 "unique_skills_used" stats_fields in
        let* total_skills_used = opt_int64 "total_skills_used" stats_fields in
        let* total_threads = opt_int64 "total_threads" stats_fields in
        let* top_invocations =
          match opt_list "top_invocations" stats_fields with
          | Ok None -> Ok None
          | Ok (Some raw_invocations) ->
              map_decode
                (fun invocation ->
                  let* invocation_fields = fields_of invocation in
                  let* raw_kind = req_string "type" invocation_fields in
                  let kind =
                    match raw_kind with
                    | "plugin" -> Plugin_kind
                    | "skill" -> Skill_kind
                    | _ -> Unknown_kind
                  in
                  let* invocation_plugin_name =
                    opt_string "plugin_name" invocation_fields
                  in
                  let* invocation_skill_name =
                    opt_string "skill_name" invocation_fields
                  in
                  let* usage_count =
                    opt_int64 "usage_count" invocation_fields
                  in
                  Ok
                    {
                      kind;
                      invocation_plugin_name;
                      invocation_skill_name;
                      usage_count;
                    })
                raw_invocations
              |> Result.map (fun value -> Some value)
          | Error e -> Error e
        in
        Ok
          {
            tokens;
            fast_mode_usage_percentage;
            most_used_reasoning_effort;
            most_used_reasoning_effort_percentage;
            unique_skills_used;
            total_skills_used;
            total_threads;
            top_invocations;
          }
    | None -> Error "missing stats"
  in
  Ok { profile; metadata; stats }

let get_account_profile client =
  let url = token_usage_profile_url client in
  let* resp = exec client ~meth:"GET" ~url () in
  decode_body resp "Invalid account profile response."
    account_profile_of_json

(* ---------- ChatGPT turn costs ---------- *)

type chatgpt_turn_cost = {
  turn_id : string;
  model : string option;
  estimated_usage_usd_micros : int64 option;
  native_usage_usd_micros : int64 option;
  settled_response_ids : string list option;
}

(* Older backends omit native USD (legacy zero); an explicit
   null means unavailable and hides the visible total. *)
let chatgpt_turn_cost_of_json json =
  let* fields = fields_of json in
  let* () =
    check_duplicates
      [ "turn_id"; "model"; "estimated_usage_usd_micros";
        "native_usage_usd_micros"; "settled_response_ids" ]
      fields
  in
  let* turn_id = req_string "turn_id" fields in
  let* model = opt_string "model" fields in
  let* estimated_usage_usd_micros =
    opt_int64 "estimated_usage_usd_micros" fields
  in
  let* native_usage_usd_micros =
    match lookup "native_usage_usd_micros" fields with
    | None -> Ok (Some 0L)
    | Some J.Null -> Ok None
    | Some value -> int64_of_json value |> Result.map (fun v -> Some v)
  in
  let* settled_response_ids = opt_string_list "settled_response_ids" fields in
  Ok
    {
      turn_id;
      model;
      estimated_usage_usd_micros;
      native_usage_usd_micros;
      settled_response_ids;
    }

let visible_total_usd_micros cost =
  match (cost.estimated_usage_usd_micros, cost.native_usage_usd_micros) with
  | Some converted, Some native ->
      if converted < 0L || native < 0L then None
      else if converted > Int64.sub Int64.max_int native then None
      else Some (Int64.add converted native)
  | _ -> None

type chatgpt_thread_turn_costs = {
  thread_id : string;
  turns : chatgpt_turn_cost list;
}

let chatgpt_turn_costs_url client =
  B.thread_estimates_query_url client.base_url client.style

let query_chatgpt_turn_costs client threads =
  let url = chatgpt_turn_costs_url client in
  let body =
    J.to_string
      (J.obj
         [
           ( "threads",
             J.arr
               (List.map
                  (fun (thread_id, turn_ids) ->
                    J.obj
                      [
                        ("thread_id", J.str thread_id);
                        ("turn_ids", J.arr (List.map J.str turn_ids));
                      ])
                  threads) );
           ("include_settled_response_ids", J.bool true);
         ])
  in
  let* resp = exec client ~meth:"POST" ~url ~body () in
  decode_body resp "Invalid ChatGPT turn costs response." (fun json ->
      let* fields = fields_of json in
      let* raw_threads = req_list "threads" fields in
      map_decode
        (fun thread ->
          let* thread_fields = fields_of thread in
          let* thread_id = req_string "thread_id" thread_fields in
          let* raw_turns = req_list "turns" thread_fields in
          let* turns = map_decode chatgpt_turn_cost_of_json raw_turns in
          Ok { thread_id; turns })
        raw_threads)

(* ---------- thread usage ---------- *)

type thread_usage_group = {
  group_model : string option;
  reasoning_effort : string option;
  speed : string option;
  group_credits_micros : int64;
  group_native_usd_micros : int64 option;
  net_new_input_tokens : int64 option;
  cached_input_tokens : int64 option;
  input_tokens : int64 option;
  output_tokens : int64 option;
  total_tokens : int64 option;
}

type thread_usage = {
  usage_thread_id : string;
  estimated_usage_credits_micros : int64;
  estimated_usage_usd_micros : int64 option;
  usage_native_usd_micros : int64 option;
  groups : thread_usage_group list;
}

let thread_usage_group_of_json json =
  let* fields = fields_of json in
  let* group_model = opt_string "model" fields in
  let* reasoning_effort = opt_string "reasoning_effort" fields in
  let* speed = opt_string "speed" fields in
  let* group_credits_micros =
    req_int64 "estimated_usage_credits_micros" fields
  in
  let* group_native_usd_micros = opt_int64 "native_usage_usd_micros" fields in
  let* net_new_input_tokens = opt_int64 "net_new_input_tokens" fields in
  let* cached_input_tokens = opt_int64 "cached_input_tokens" fields in
  let* input_tokens = opt_int64 "input_tokens" fields in
  let* output_tokens = opt_int64 "output_tokens" fields in
  let* total_tokens = opt_int64 "total_tokens" fields in
  Ok
    {
      group_model;
      reasoning_effort;
      speed;
      group_credits_micros;
      group_native_usd_micros;
      net_new_input_tokens;
      cached_input_tokens;
      input_tokens;
      output_tokens;
      total_tokens;
    }

let thread_usage_url client =
  B.thread_usage_query_url client.base_url client.style

let thread_usage_request_body thread_ids =
  J.obj [ ("thread_ids", J.arr (List.map J.str thread_ids)) ]

(* At most 100 distinct threads, validated before any HTTP;
   omitted results are unavailable, not zero, and duplicate or
   unrequested response rows are rejected before filtering. *)
let get_threads_usage client thread_ids =
  let distinct =
    List.sort_uniq String.compare thread_ids |> List.length
  in
  if thread_ids = [] || List.length thread_ids > 100
     || distinct <> List.length thread_ids
  then
    error "expected 1\226\128\147100 distinct thread IDs"
  else
    let url = thread_usage_url client in
    let body = J.to_string (thread_usage_request_body thread_ids) in
    let* resp = exec client ~meth:"POST" ~url ~body () in
    let* rows =
      decode_body resp "Invalid thread usage response." (fun json ->
          let* fields = fields_of json in
          let* raw_threads = req_list "threads" fields in
          map_decode
            (fun row ->
              let* row_fields = fields_of row in
              let* usage_thread_id = req_string "thread_id" row_fields in
              let* credits =
                opt_int64 "estimated_usage_credits_micros" row_fields
              in
              let* estimated_usage_usd_micros =
                opt_int64 "estimated_usage_usd_micros" row_fields
              in
              let* usage_native_usd_micros =
                opt_int64 "native_usage_usd_micros" row_fields
              in
              let* groups =
                match opt_list "groups" row_fields with
                | Ok None -> Ok []
                | Ok (Some raw_groups) ->
                    map_decode thread_usage_group_of_json raw_groups
                | Error e -> Error e
              in
              Ok
                ( usage_thread_id,
                  credits,
                  estimated_usage_usd_micros,
                  usage_native_usd_micros,
                  groups ))
            raw_threads)
    in
    let seen = ref [] in
    let unexpected =
      List.exists
        (fun (thread_id, _, _, _, _) ->
          if List.mem thread_id !seen
             || not (List.mem thread_id thread_ids)
          then true
          else begin
            seen := thread_id :: !seen;
            false
          end)
        rows
    in
    if unexpected then error "thread usage returned unexpected threads"
    else
      Ok
        (List.filter_map
           (fun ( usage_thread_id,
                  credits,
                  estimated_usage_usd_micros,
                  usage_native_usd_micros,
                  groups ) ->
             match credits with
             | None -> None
             | Some estimated_usage_credits_micros ->
                 Some
                   {
                     usage_thread_id;
                     estimated_usage_credits_micros;
                     estimated_usage_usd_micros;
                     usage_native_usd_micros;
                     groups;
                   })
           rows)

let get_thread_usage client thread_id =
  let* usages = get_threads_usage client [ thread_id ] in
  match
    List.find_opt (fun usage -> usage.usage_thread_id = thread_id) usages
  with
  | Some usage -> Ok usage
  | None -> error "thread usage response omitted requested thread"

(* ---------- task usage / decimal credits ---------- *)

(* Decimal strings retain every backend digit for rendering
   and sorting; validation mirrors the upstream deserialize
   gate (bounded length, digit/dot mantissa with a digit,
   i32 exponent). *)
let task_credits_of_string value =
  let length = String.length value in
  let split_exponent =
    let rec find i =
      if i >= length then None
      else if value.[i] = 'e' || value.[i] = 'E' then Some i
      else find (i + 1)
    in
    find 0
  in
  let mantissa, exponent =
    match split_exponent with
    | Some i ->
        ( String.sub value 0 i,
          String.sub value (i + 1) (length - i - 1) )
    | None -> (value, "0")
  in
  let unsigned =
    if mantissa <> "" && (mantissa.[0] = '-' || mantissa.[0] = '+') then
      String.sub mantissa 1 (String.length mantissa - 1)
    else mantissa
  in
  let dots =
    String.fold_left (fun acc c -> if c = '.' then acc + 1 else acc) 0
      unsigned
  in
  let exponent_ok =
    match Int64.of_string_opt exponent with
    | Some parsed ->
        parsed >= -2147483648L && parsed <= 2147483647L
        && exponent <> ""
        && String.for_all
             (fun c -> (c >= '0' && c <= '9') || c = '-' || c = '+')
             exponent
    | None -> false
  in
  if length > 128 || unsigned = "" || dots > 1
     || not (String.exists (fun c -> c >= '0' && c <= '9') unsigned)
     || not
          (String.for_all
             (fun c -> (c >= '0' && c <= '9') || c = '.')
             unsigned)
     || not exponent_ok
  then Error "Invalid decimal credits."
  else Ok value

let task_credits_parts value =
  let length = String.length value in
  let split_exponent =
    let rec find i =
      if i >= length then None
      else if value.[i] = 'e' || value.[i] = 'E' then Some i
      else find (i + 1)
    in
    find 0
  in
  let mantissa, exponent =
    match split_exponent with
    | Some i ->
        ( String.sub value 0 i,
          Int64.of_string_opt (String.sub value (i + 1) (length - i - 1))
          |> Option.value ~default:0L )
    | None -> (value, 0L)
  in
  let negative = mantissa <> "" && mantissa.[0] = '-' in
  let unsigned =
    if mantissa <> "" && (mantissa.[0] = '-' || mantissa.[0] = '+') then
      String.sub mantissa 1 (String.length mantissa - 1)
    else mantissa
  in
  let fraction_length =
    match String.index_opt unsigned '.' with
    | Some i -> String.length unsigned - i - 1
    | None -> 0
  in
  let digits =
    String.concat "" (String.split_on_char '.' unsigned)
  in
  let digits =
    let rec strip i =
      if i < String.length digits && digits.[i] = '0' then strip (i + 1)
      else String.sub digits i (String.length digits - i)
    in
    strip 0
  in
  let power =
    Int64.sub
      (Int64.add exponent (Int64.of_int (String.length digits)))
      (Int64.of_int fraction_length)
  in
  (negative && digits <> "", power, digits)

let task_credits_compare left right =
  let left_negative, left_power, left_digits = task_credits_parts left in
  let right_negative, right_power, right_digits =
    task_credits_parts right
  in
  let magnitude =
    match (left_digits = "", right_digits = "") with
    | true, true -> 0
    | true, false -> -1
    | false, true -> 1
    | false, false ->
        let by_power = Int64.compare left_power right_power in
        if by_power <> 0 then by_power
        else
          let width =
            max (String.length left_digits) (String.length right_digits)
          in
          let pad digits =
            digits ^ String.make (width - String.length digits) '0'
          in
          String.compare (pad left_digits) (pad right_digits)
  in
  let by_sign = Bool.compare right_negative left_negative in
  if by_sign <> 0 then by_sign
  else if left_negative then -magnitude
  else magnitude

type task_usage_thread = {
  task_thread_id : string;
  created_at : string option;
  descendant_thread_ids : string list;
}

type task_amounts = {
  five_hour_limit_percent : float option;
  weekly_limit_percent : float option;
  balance_usage_credits : string option;
}

type task_usage_group = {
  product_experience : string option;
  task_group_model : string option;
  task_reasoning_effort : string option;
  task_speed : string option;
  group_amounts : task_amounts;
}

type task_usage = {
  task_usage_thread_id : string;
  data_status : string;
  usage_source : string;
  amounts : task_amounts;
  task_groups : task_usage_group list;
}

type task_usage_response = {
  task_data_as_of : string option;
  task_threads : task_usage list;
}

let task_amounts_of_fields fields =
  let* five_hour_limit_percent =
    opt_float "five_hour_limit_percent" fields
  in
  let* weekly_limit_percent = opt_float "weekly_limit_percent" fields in
  let* balance_usage_credits =
    match lookup "balance_usage_credits" fields with
    | None | Some J.Null -> Ok None
    | Some (J.Str value) ->
        task_credits_of_string value |> Result.map (fun v -> Some v)
    | Some _ -> Error "invalid balance_usage_credits"
  in
  let finite = function
    | None -> true
    | Some value -> Float.is_finite value
  in
  if finite five_hour_limit_percent && finite weekly_limit_percent then
    Ok { five_hour_limit_percent; weekly_limit_percent; balance_usage_credits }
  else Error "Invalid task percentage."

let task_usage_url client =
  B.backend_url client.base_url client.style "usage/thread_usage/query_v2"

(* Disjoint tasks only, validated before any HTTP; response
   rows must belong to a requested root exactly once. *)
let get_task_usage client threads =
  let ids = ref [] in
  let invalid_id id =
    let trimmed =
      let length = String.length id in
      let rec first i =
        if i < length
           && (id.[i] = ' ' || id.[i] = '\t' || id.[i] = '\n'
              || id.[i] = '\r')
        then first (i + 1)
        else i
      in
      let rec last i =
        if i > 0
           && (id.[i - 1] = ' ' || id.[i - 1] = '\t' || id.[i - 1] = '\n'
              || id.[i - 1] = '\r')
        then last (i - 1)
        else i
      in
      String.sub id (first 0) (last length - first 0)
    in
    trimmed = "" || String.length id > 512 || List.mem id !ids
    || (ids := id :: !ids; false)
  in
  let invalid =
    threads = [] || List.length threads > 100
    || List.exists
         (fun thread ->
           List.exists invalid_id
             (thread.task_thread_id :: thread.descendant_thread_ids))
         threads
    || List.length !ids > 1000
  in
  if invalid then
    error "Expected at most 100 disjoint tasks and 1,000 thread IDs."
  else
    let url = task_usage_url client in
    let body =
      J.to_string
        (J.obj
           [
             ( "threads",
               J.arr
                 (List.map
                    (fun thread ->
                      J.obj
                        [
                          ("thread_id", J.str thread.task_thread_id);
                          ( "created_at",
                            match thread.created_at with
                            | Some value -> J.str value
                            | None -> J.null );
                          ( "descendant_thread_ids",
                            J.arr
                              (List.map J.str
                                 thread.descendant_thread_ids) );
                        ])
                    threads) );
           ])
    in
    let* resp = exec client ~meth:"POST" ~url ~body () in
    let* response =
      decode_body resp "Invalid task usage response." (fun json ->
          let* fields = fields_of json in
          let* task_data_as_of = opt_string "data_as_of" fields in
          let* raw_threads = req_list "threads" fields in
          let* task_threads =
            map_decode
              (fun row ->
                let* row_fields = fields_of row in
                let* task_usage_thread_id =
                  req_string "thread_id" row_fields
                in
                let* data_status = req_string "data_status" row_fields in
                let* () =
                  match data_status with
                  | "available" | "partial" | "unavailable" -> Ok ()
                  | _ -> Error "unknown data_status"
                in
                let* usage_source = req_string "usage_source" row_fields in
                let* amounts = task_amounts_of_fields row_fields in
                let* raw_groups = req_list "groups" row_fields in
                let* task_groups =
                  map_decode
                    (fun group ->
                      let* group_fields = fields_of group in
                      let* product_experience =
                        opt_string "product_experience" group_fields
                      in
                      let* task_group_model =
                        opt_string "model" group_fields
                      in
                      let* task_reasoning_effort =
                        opt_string "reasoning_effort" group_fields
                      in
                      let* task_speed = opt_string "speed" group_fields in
                      let* group_amounts =
                        task_amounts_of_fields group_fields
                      in
                      Ok
                        {
                          product_experience;
                          task_group_model;
                          task_reasoning_effort;
                          task_speed;
                          group_amounts;
                        })
                    raw_groups
                in
                Ok
                  {
                    task_usage_thread_id;
                    data_status;
                    usage_source;
                    amounts;
                    task_groups;
                  })
              raw_threads
          in
          Ok { task_data_as_of; task_threads })
    in
    let roots = List.map (fun thread -> thread.task_thread_id) threads in
    let seen = ref [] in
    let invalid_response =
      List.exists
        (fun row ->
          if List.mem row.task_usage_thread_id !seen
             || not (List.mem row.task_usage_thread_id roots)
          then true
          else begin
            seen := row.task_usage_thread_id :: !seen;
            false
          end)
        response.task_threads
    in
    if invalid_response then error "Invalid task usage response."
    else Ok response

(* ---------- API-key turn costs ---------- *)

type api_key_turn_cost = {
  api_turn_id : string;
  api_status : string;
  api_total_usd : string option;
  event_count : int64 option;
  responses : (string * string) list option;
  api_model : string option;
  api_speed : string option;
  api_reasoning_effort : string option;
}

let api_key_turn_cost_of_json json =
  let* fields = fields_of json in
  let* api_turn_id = req_string "turn_id" fields in
  let* api_status = req_string "status" fields in
  let* () =
    match api_status with
    | "pending" | "priced" -> Ok ()
    | _ -> Error "unknown status"
  in
  let* api_total_usd = opt_string "total_usd" fields in
  let* event_count = opt_int64 "event_count" fields in
  let* responses =
    match opt_list "responses" fields with
    | Ok None -> Ok None
    | Ok (Some raw_responses) ->
        map_decode
          (fun response ->
            let* response_fields = fields_of response in
            let* response_id = req_string "response_id" response_fields in
            let* total_usd = req_string "total_usd" response_fields in
            Ok (response_id, total_usd))
          raw_responses
        |> Result.map (fun value -> Some value)
    | Error e -> Error e
  in
  let* api_model = opt_string "model" fields in
  let* api_speed = opt_string "speed" fields in
  let* api_reasoning_effort = opt_string "reasoning_effort" fields in
  Ok
    {
      api_turn_id;
      api_status;
      api_total_usd;
      event_count;
      responses;
      api_model;
      api_speed;
      api_reasoning_effort;
    }

let provider_scope_headers provider_headers =
  List.filter
    (fun (name, _) ->
      let lower = String.lowercase_ascii name in
      lower = "openai-organization" || lower = "openai-project")
    provider_headers

(* Host rewrite for the analytics endpoint: chatgpt hosts map
   to their api host, path/query/fragment are replaced, and
   scheme, userinfo and port are preserved. *)
let api_key_turn_costs_url base_url =
  let length = String.length base_url in
  let rec find_scheme_end i =
    if i + 2 < length && String.sub base_url i 3 = "://" then Some i
    else if i < length then find_scheme_end (i + 1)
    else None
  in
  match find_scheme_end 0 with
  | None -> Error "relative URL without a base"
  | Some scheme_end ->
      let scheme = String.sub base_url 0 scheme_end in
      let rest =
        String.sub base_url (scheme_end + 3) (length - scheme_end - 3)
      in
      let authority_end =
        let rec find i =
          if i >= String.length rest then i
          else if rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#' then i
          else find (i + 1)
        in
        find 0
      in
      let authority = String.sub rest 0 authority_end in
      if authority = "" then Error "empty host"
      else
        let userinfo, host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              ( String.sub authority 0 (at + 1),
                String.sub authority (at + 1)
                  (String.length authority - at - 1) )
          | None -> ("", authority)
        in
        let host, port =
          if host_port <> "" && host_port.[0] = '[' then
            match String.index_opt host_port ']' with
            | Some close ->
                ( String.sub host_port 0 (close + 1),
                  String.sub host_port (close + 1)
                    (String.length host_port - close - 1) )
            | None -> (host_port, "")
          else
            match String.rindex_opt host_port ':' with
            | Some colon
              when colon + 1 < String.length host_port
                   && String.for_all
                        (fun c -> c >= '0' && c <= '9')
                        (String.sub host_port (colon + 1)
                           (String.length host_port - colon - 1)) ->
                ( String.sub host_port 0 colon,
                  String.sub host_port colon
                    (String.length host_port - colon) )
            | _ -> (host_port, "")
        in
        let host =
          match String.lowercase_ascii host with
          | "chatgpt.com" | "chat.openai.com" -> "api.chatgpt.com"
          | "chatgpt-staging.com" -> "api.chatgpt-staging.com"
          | _ -> host
        in
        Ok
          (scheme ^ "://" ^ userinfo ^ host ^ port
         ^ "/v1/analytics/codex/turn-costs")

let query_api_key_turn_costs_at client ~url ~turn_ids ~provider_headers =
  let body =
    J.to_string
      (J.obj [ ("turn_ids", J.arr (List.map J.str turn_ids)) ])
  in
  let* resp =
    exec client ~meth:"POST" ~url ~initial:provider_headers ~body ()
  in
  decode_body resp "Invalid API key turn costs response." (fun json ->
      let* fields = fields_of json in
      let* raw_turns = req_list "turns" fields in
      map_decode api_key_turn_cost_of_json raw_turns)

let query_api_key_turn_costs client ~turn_ids ~provider_headers =
  match api_key_turn_costs_url client.base_url with
  | Error message -> error message
  | Ok url ->
      query_api_key_turn_costs_at client ~url ~turn_ids
        ~provider_headers:(provider_scope_headers provider_headers)
