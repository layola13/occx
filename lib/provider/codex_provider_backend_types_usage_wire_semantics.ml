(* Completeness deepening round 44 (2026-12-25): backend-client
   types + client usage/profile wire execution本体, semantic 1:1
   at 52baeae.  Transcribes the strict serde layer earlier rounds
   left as endpoint shaping over supplied state — types.rs whole
   (reset-credit summary/details, workspace messages with other
   arm, user-settings default, voice settings, consume code,
   AccountEntry alias/defaults/malformed-SKU absorption and
   government-workspace test, AccountsCheckResponse list/map
   inventory_complete ladder, token-usage profile), profile.rs
   whole (flattened token stats, raw Number percentages, unknown
   invocation kind), plan_history.rs whole (approximate defaults
   true, unknown dimension, days=7, 404 absent), gateway_
   organization_messages.rs whole, statsig.rs whole (context
   field order with locale null, camelCase payload, 10s bound,
   status-as-error), rate_limit_resets.rs whole (consume body
   skip, luna header, ordinary-usage extraction, additional
   limits normal-model slug), analytics.rs whole (report routes
   and query-pair order, credits carries no dates), chatgpt_
   turn_cost.rs whole (legacy native default vs explicit null,
   visible total checked add, BTreeMap thread order, settled
   ids always requested), task_usage.rs whole (disjoint batch
   ladder, percentage finiteness, decimal credits validation and
   ordering, response root validation), thread_usage.rs whole
   (1-100 distinct, unexpected rows, unavailable filtered),
   turn_usage.rs whole (lowercase status, analytics host
   rewrite, provider-scope header filter).  Duplicate known
   fields fail exactly as serde derive; unknown fields are
   ignored; missing Option fields default to None (serde derive
   implicit default, round 73 strictness fix: this module
   previously required the key, dropped duplicate-field checks
   in the usage/profile/plan/gateway decoders, accepted OCaml
   number spellings (hex/underscore/leading-zero) for i64/u64/
   f64, absorbed unknown plan SKUs to None instead of the
   untagged Unknown arm, and kept the first duplicate
   accounts-map key instead of HashMap last-wins).
   Overlap registered only: URL shaping from Codex_backend;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module B = Codex_backend
module O = Codex_backend_openapi_models

let registry =
  [
    "backend types reset credits summary strict";
    "backend types reset credit details optionals";
    "backend types workspace messages default empty";
    "backend types workspace message other arm";
    "backend types user settings default disabled";
    "backend types voice settings optionals";
    "backend types consume code snake arms";
    "backend types consume windows default zero";
    "backend types account entry alias switching";
    "backend types account entry alias duplicate fails";
    "backend types account entry defaults structure";
    "backend types account sku malformed absorbed";
    "backend types government workspace origin";
    "backend accounts check list inventory complete";
    "backend accounts check map ordering inventory";
    "backend accounts check map default duplicate";
    "backend accounts check map omitted member incomplete";
    "backend token usage profile buckets";
    "backend profile identity metadata optionals";
    "backend profile stats flatten tokens";
    "backend profile number percentages raw";
    "backend profile invocation unknown kind";
    "backend profile invalid response wording";
    "backend plan history approximate default true";
    "backend plan history dimension other arm";
    "backend plan history url days seven";
    "backend plan history 404 absent";
    "backend gateway messages missing gateway";
    "backend gateway messages url no store";
    "backend statsig context field order locale null";
    "backend statsig payload camel case";
    "backend statsig url timeout status error";
    "backend reset consume body skip credit";
    "backend reset luna reserve header opt in";
    "backend reset ordinary usage allowed extract";
    "backend reset additional normal model slug";
    "backend analytics report routes prefixes";
    "backend analytics query pair order group";
    "backend analytics credits no dates";
    "backend analytics enterprise breakdown modes";
    "backend analytics workspace user limits";
    "backend analytics invalid response wording";
    "backend turn cost legacy native default";
    "backend turn cost explicit null native";
    "backend turn cost visible total checked";
    "backend turn cost request sorted settled";
    "backend task usage batch validation ladder";
    "backend task usage percentage finite";
    "backend task credits decimal validation";
    "backend task credits ordering parts";
    "backend task usage response root validation";
    "backend thread usage distinct validation";
    "backend thread usage unexpected omitted";
    "backend thread usage unavailable filtered groups";
    "backend api key turn cost status lowercase";
    "backend api key host rewrite scope filter";
    "production agrees backend types usage wire";
  ]

let registry_count = List.length registry

(* ---------- strict serde helpers (copy-style) ---------- *)

type 'a decode = ('a, string) result

let fields_of = function
  | J.Obj fields -> Ok fields
  | _ -> Error "expected object"

(* serde derive: a known field (or its alias) seen twice is a
   duplicate-field error; unknown fields are ignored. *)
let check_duplicates known fields =
  let seen = ref [] in
  let rec go = function
    | [] -> Ok ()
    | (k, _) :: rest ->
        let canonical =
          List.find_opt (fun (name, aliases) -> name = k || List.mem k aliases) known
        in
        (match canonical with
        | None -> go rest
        | Some (name, _) ->
            if List.mem name !seen then Error ("duplicate field `" ^ name ^ "`")
            else begin
              seen := name :: !seen;
              go rest
            end)
  in
  go fields

(* duplicate check over plain field names (no aliases) *)
let dup names fields =
  check_duplicates (List.map (fun name -> (name, [])) names) fields

let lookup names fields =
  List.fold_left
    (fun acc (k, v) -> if List.mem k names then Some v else acc)
    None fields

let req_string names fields =
  match lookup names fields with
  | Some (J.Str s) -> Ok s
  | Some _ -> Error "expected string"
  | None -> Error ("missing field `" ^ List.hd names ^ "`")

(* Option<T>: serde derive defaults a missing key to None,
   with or without #[serde(default)]; null is None too. *)
let opt_string names fields =
  match lookup names fields with
  | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error "expected string or null"
  | None -> Ok None

(* Option<T> with #[serde(default)]: missing key is None. *)
let opt_string_default names fields =
  match lookup names fields with
  | None -> Ok None
  | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error "expected string or null"

(* JSON number grammar for a raw Num spelling: serde_json
   never produces hex, underscores, a leading plus, or a
   leading zero, and an i64 field rejects fraction/exponent
   spellings. *)
let json_int_spelling n =
  let len = String.length n in
  let start = if len > 0 && n.[0] = '-' then 1 else 0 in
  len > start
  && (n.[start] <> '0' || len = start + 1)
  && String.for_all
       (fun c -> c >= '0' && c <= '9')
       (String.sub n start (len - start))

let json_number_spelling n =
  let len = String.length n in
  let digit i = i < len && n.[i] >= '0' && n.[i] <= '9' in
  let rec digits i = if digit i then digits (i + 1) else i in
  let i = if len > 0 && n.[0] = '-' then 1 else 0 in
  let i =
    if digit i && n.[i] = '0' then i + 1
    else if digit i then digits i
    else -1
  in
  let i =
    if i >= 0 && i < len && n.[i] = '.' then
      let j = digits (i + 1) in
      if j > i + 1 then j else -1
    else i
  in
  let i =
    if i >= 0 && i < len && (n.[i] = 'e' || n.[i] = 'E') then
      let j = if i + 1 < len && (n.[i + 1] = '+' || n.[i + 1] = '-') then i + 2 else i + 1 in
      let k = digits j in
      if k > j then k else -1
    else i
  in
  i = len && len > 0

let int64_of_json = function
  | J.Num n when json_int_spelling n -> (
      match Int64.of_string_opt n with
      | Some v -> Ok v
      | None -> Error "expected i64")
  | _ -> Error "expected i64"

let req_i64 names fields =
  match lookup names fields with
  | Some v -> int64_of_json v
  | None -> Error ("missing field `" ^ List.hd names ^ "`")

let opt_i64 names fields =
  match lookup names fields with
  | Some J.Null -> Ok None
  | Some v -> (
      match int64_of_json v with Ok x -> Ok (Some x) | Error e -> Error e)
  | None -> Ok None

let u64_of_json = function
  | J.Num n when json_int_spelling n && (n = "" || n.[0] <> '-') -> (
      match Int64.of_string_opt n with
      | Some v -> Ok v
      | None -> Error "expected u64")
  | _ -> Error "expected u64"

let opt_u64 names fields =
  match lookup names fields with
  | Some J.Null -> Ok None
  | Some v -> (
      match u64_of_json v with Ok x -> Ok (Some x) | Error e -> Error e)
  | None -> Ok None

let opt_u32 names fields =
  match opt_u64 names fields with
  | Ok (Some v) when v <= 4294967295L -> Ok (Some v)
  | Ok (Some _) -> Error "expected u32"
  | Ok None -> Ok None
  | Error e -> Error e

let req_bool names fields =
  match lookup names fields with
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error "expected bool"
  | None -> Error ("missing field `" ^ List.hd names ^ "`")

let bool_default names fields =
  match lookup names fields with
  | None -> Ok false
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error "expected bool"

let opt_bool_default names fields =
  match lookup names fields with
  | None -> Ok None
  | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error "expected bool or null"

let f64_of_json = function
  | J.Num n when json_number_spelling n -> (
      match float_of_string_opt n with
      | Some f when Float.is_finite f -> Ok f
      | _ -> Error "expected f64")
  | _ -> Error "expected f64"

let opt_f64 names fields =
  match lookup names fields with
  | Some J.Null -> Ok None
  | Some v -> (
      match f64_of_json v with Ok x -> Ok (Some x) | Error e -> Error e)
  | None -> Ok None

let req_list names fields =
  match lookup names fields with
  | Some (J.Arr xs) -> Ok xs
  | Some _ -> Error "expected array"
  | None -> Error ("missing field `" ^ List.hd names ^ "`")

let opt_list names fields =
  match lookup names fields with
  | Some J.Null -> Ok None
  | Some (J.Arr xs) -> Ok (Some xs)
  | Some _ -> Error "expected array or null"
  | None -> Ok None

let ( let* ) = Result.bind

let map_decode f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> (
        match f x with Ok v -> go (v :: acc) rest | Error e -> Error e)
  in
  go [] xs

(* ---------- types.rs ---------- *)

type reset_credits_summary = { available_count : int64 }

let reset_credits_summary_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "available_count" ] fields in
  let* available_count = req_i64 [ "available_count" ] fields in
  Ok { available_count }

type reset_credit_details = {
  credit_id : string;
  reset_type : string;
  credit_status : string;
  granted_at : string;
  expires_at : string option;
  title : string option;
  description : string option;
}

let reset_credit_details_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "id"; "reset_type"; "status"; "granted_at"; "expires_at"; "title"; "description" ]
      fields
  in
  let* credit_id = req_string [ "id" ] fields in
  let* reset_type = req_string [ "reset_type" ] fields in
  let* credit_status = req_string [ "status" ] fields in
  let* granted_at = req_string [ "granted_at" ] fields in
  let* expires_at = opt_string [ "expires_at" ] fields in
  let* title = opt_string [ "title" ] fields in
  let* description = opt_string [ "description" ] fields in
  Ok
    {
      credit_id; reset_type; credit_status; granted_at; expires_at; title;
      description;
    }

type reset_credits_details = {
  credits : reset_credit_details list;
  details_available_count : int64;
}

let reset_credits_details_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "credits"; "available_count" ] fields
  in
  let* raw = req_list [ "credits" ] fields in
  let* credits = map_decode reset_credit_details_of_json raw in
  let* details_available_count = req_i64 [ "available_count" ] fields in
  Ok { credits; details_available_count }

type workspace_message_type = Headline | Announcement | Unknown_message_type

type workspace_message = {
  message_id : string;
  message_type : workspace_message_type;
  message_body : string;
  created_at : string option;
  archived_at : string option;
}

let workspace_message_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "message_id"; "message_type"; "message_body"; "created_at"; "archived_at" ]
      fields
  in
  let* message_id = req_string [ "message_id" ] fields in
  let* raw_type = req_string [ "message_type" ] fields in
  let message_type =
    match raw_type with
    | "headline" -> Headline
    | "announcement" -> Announcement
    | _ -> Unknown_message_type
  in
  let* message_body = req_string [ "message_body" ] fields in
  let* created_at = opt_string_default [ "created_at" ] fields in
  let* archived_at = opt_string_default [ "archived_at" ] fields in
  Ok { message_id; message_type; message_body; created_at; archived_at }

let workspace_messages_response_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "messages" ] fields in
  match lookup [ "messages" ] fields with
  | None -> Ok []
  | Some (J.Arr xs) -> map_decode workspace_message_of_json xs
  | Some _ -> Error "expected array"

let user_settings_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "commit_attribution_enabled" ] fields in
  bool_default [ "commit_attribution_enabled" ] fields

type voice_option = {
  voice : string;
  voice_name : string option;
  voice_description : string option;
  accent : string option;
  preview_url : string option;
}

let voice_option_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "voice"; "name"; "description"; "accent"; "preview_url" ]
      fields
  in
  let* voice = req_string [ "voice" ] fields in
  let* voice_name = opt_string [ "name" ] fields in
  let* voice_description = opt_string [ "description" ] fields in
  let* accent = opt_string [ "accent" ] fields in
  let* preview_url = opt_string [ "preview_url" ] fields in
  Ok { voice; voice_name; voice_description; accent; preview_url }

let voice_settings_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "selected"; "voices" ] fields in
  let* selected = req_string [ "selected" ] fields in
  let* raw = req_list [ "voices" ] fields in
  let* voices = map_decode voice_option_of_json raw in
  Ok (selected, voices)

type consume_code = Reset | Nothing_to_reset | No_credit | Already_redeemed

let consume_response_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "code"; "windows_reset" ] fields
  in
  let* raw = req_string [ "code" ] fields in
  let* code =
    match raw with
    | "reset" -> Ok Reset
    | "nothing_to_reset" -> Ok Nothing_to_reset
    | "no_credit" -> Ok No_credit
    | "already_redeemed" -> Ok Already_redeemed
    | _ -> Error ("unknown variant `" ^ raw ^ "`")
  in
  let* windows_reset =
    match lookup [ "windows_reset" ] fields with
    | None -> Ok 0L
    | Some v -> int64_of_json v
  in
  Ok (code, windows_reset)

(* PlanType wire arms (protocol auth): untagged Known/Unknown,
   so any string decodes (known spellings and the hc/education
   aliases canonicalize, anything else keeps its raw spelling
   in the Unknown arm); deserialize_workspace_sku absorbs only
   non-string values to None, never an error. *)
let plan_type_of_json = function
  | J.Str s ->
      Some
        (match s with
        | "free" | "go" | "plus" | "pro" | "prolite" | "promax" | "team"
        | "self_serve_business_prolite" | "self_serve_business_usage_based"
        | "business" | "ent26" | "hc_consumption" | "law" | "finserv"
        | "enterprise_cbp_automation" | "enterprise_cbp_usage_based"
        | "enterprise" | "edu" | "edu_plus" | "edu_pro" | "sci" | "sci_plus" ->
            s
        | "hc" -> "enterprise"
        | "education" -> "edu"
        | other -> other)
  | _ -> None

type account_entry = {
  enable_account_switching : bool option;
  self_serve_business_account_switching_enabled : bool option;
  account_id : string;
  can_access_with_session : bool option;
  sso_connection_name : string option;
  is_deactivated : bool;
  is_fedramp_compliant_workspace : bool;
  plan_type : string option;
  workspace_backend_origin : string option;
  account_routing_override : string option;
  account_name : string option;
  profile_picture_url : string option;
  structure : string;
}

let account_entry_known =
  [
    ("enable_account_switching", [ "enableAccountSwitching" ]);
    ("self_serve_business_account_switching_enabled", []);
    ("id", []); ("can_access_with_session", []); ("sso_connection_name", []);
    ("is_deactivated", []); ("is_fedramp_compliant_workspace", []);
    ("plan_type", []); ("workspace_backend_origin", []);
    ("account_routing_override", []); ("name", []);
    ("profile_picture_url", []); ("structure", []);
  ]

let account_entry_of_fields ~id fields =
  let* enable_account_switching =
    opt_bool_default
      [ "enable_account_switching"; "enableAccountSwitching" ] fields
  in
  let* self_serve_business_account_switching_enabled =
    opt_bool_default [ "self_serve_business_account_switching_enabled" ] fields
  in
  let* can_access_with_session =
    match lookup [ "can_access_with_session" ] fields with
    | Some J.Null -> Ok None
    | Some (J.Bool b) -> Ok (Some b)
    | Some _ -> Error "expected bool or null"
    | None -> Ok None
  in
  let* sso_connection_name = opt_string [ "sso_connection_name" ] fields in
  let* is_deactivated = bool_default [ "is_deactivated" ] fields in
  let* is_fedramp_compliant_workspace =
    bool_default [ "is_fedramp_compliant_workspace" ] fields
  in
  let plan_type =
    match lookup [ "plan_type" ] fields with
    | None -> None
    | Some v -> plan_type_of_json v
  in
  let* workspace_backend_origin =
    opt_string [ "workspace_backend_origin" ] fields
  in
  let* account_routing_override =
    opt_string [ "account_routing_override" ] fields
  in
  let* account_name = opt_string_default [ "name" ] fields in
  let* profile_picture_url =
    opt_string_default [ "profile_picture_url" ] fields
  in
  let* structure =
    match lookup [ "structure" ] fields with
    | None -> Ok ""
    | Some (J.Str s) -> Ok s
    | Some _ -> Error "expected string"
  in
  Ok
    {
      enable_account_switching;
      self_serve_business_account_switching_enabled;
      account_id = id;
      can_access_with_session;
      sso_connection_name;
      is_deactivated;
      is_fedramp_compliant_workspace;
      plan_type;
      workspace_backend_origin;
      account_routing_override;
      account_name;
      profile_picture_url;
      structure;
    }

let account_entry_of_json j =
  let* fields = fields_of j in
  let* () = check_duplicates account_entry_known fields in
  let* id = req_string [ "id" ] fields in
  account_entry_of_fields ~id fields

let is_government_workspace entry =
  entry.is_fedramp_compliant_workspace
  || entry.workspace_backend_origin = Some "https://gov.chatgpt.com"

type accounts_check = {
  inventory_complete : bool;
  accounts : account_entry list;
  account_ordering : string list;
  default_account_id : string option;
}

(* RawAccounts untagged: a list decodes as List, an object as the
   legacy Map; anything else fails both arms. *)
let accounts_check_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "accounts"; "account_ordering"; "default_account_id" ]
      fields
  in
  let* account_ordering =
    match lookup [ "account_ordering" ] fields with
    | None -> Ok []
    | Some (J.Arr xs) ->
        map_decode
          (function J.Str s -> Ok s | _ -> Error "expected string")
          xs
    | Some _ -> Error "expected array"
  in
  let* default_account_id = opt_string_default [ "default_account_id" ] fields in
  match lookup [ "accounts" ] fields with
  | None ->
      Ok
        {
          inventory_complete = true;
          accounts = [];
          account_ordering;
          default_account_id;
        }
  | Some (J.Arr xs) ->
      let* accounts = map_decode account_entry_of_json xs in
      Ok
        {
          inventory_complete = true;
          accounts;
          account_ordering;
          default_account_id;
        }
  | Some (J.Obj entries) ->
      (* ChatGptAccountEntry { account, can_access..., sso... } *)
      let decode_entry (key, v) =
        let* efields = fields_of v in
        let* () =
          dup [ "account"; "can_access_with_session"; "sso_connection_name" ]
            efields
        in
        let* account_json =
          match lookup [ "account" ] efields with
          | Some a -> Ok a
          | None -> Error "missing field `account`"
        in
        let* afields = fields_of account_json in
        let* () =
          check_duplicates
            (("account_id", [])
             :: List.filter (fun (n, _) -> n <> "id") account_entry_known)
            afields
        in
        let* inner_id = opt_string [ "account_id" ] afields in
        let* can_access_with_session =
          match lookup [ "can_access_with_session" ] efields with
          | Some J.Null -> Ok None
          | Some (J.Bool b) -> Ok (Some b)
          | Some _ -> Error "expected bool or null"
          | None -> Ok None
        in
        let* sso_connection_name = opt_string [ "sso_connection_name" ] efields in
        (* merged field view: inner account fields plus outer
           session fields, id filled from account_id *)
        let merged =
          List.filter
            (fun (k, _) ->
              k <> "account_id" && k <> "can_access_with_session"
              && k <> "sso_connection_name")
            afields
          @ [
              ( "can_access_with_session",
                match can_access_with_session with
                | Some b -> J.Bool b
                | None -> J.Null );
              ( "sso_connection_name",
                match sso_connection_name with
                | Some s -> J.Str s
                | None -> J.Null );
            ]
        in
        Ok (key, inner_id, merged)
      in
      let* decoded = map_decode decode_entry entries in
      (* HashMap<String, _> deserialize: a repeated map key
         keeps the last entry (earlier values still decode and
         can fail the whole response). *)
      let decoded =
        List.fold_left
          (fun acc ((key, _, _) as entry) ->
            List.filter (fun (k, _, _) -> k <> key) acc @ [ entry ])
          [] decoded
      in
      let ordered_set = account_ordering in
      let has_key k = List.exists (fun (key, _, _) -> key = k) decoded in
      let inventory_complete =
        List.length (List.sort_uniq String.compare ordered_set)
        = List.length ordered_set
        && List.for_all
             (fun (key, inner_id, _) ->
               match inner_id with
               | None -> false
               | Some id ->
                   (key = "default" || key = id)
                   && id <> "default" && has_key id
                   && List.mem id ordered_set)
             decoded
        && List.for_all
             (fun id -> id <> "default" && has_key id)
             account_ordering
      in
      let remaining = ref decoded in
      let accounts =
        List.filter_map
          (fun account_id ->
            match
              List.find_opt (fun (key, _, _) -> key = account_id) !remaining
            with
            | None -> None
            | Some ((_, inner_id, merged) as entry) ->
                remaining :=
                  List.filter (fun e -> e != entry) !remaining;
                (match inner_id with
                | None -> None
                | Some id -> (
                    match account_entry_of_fields ~id merged with
                    | Ok e -> Some e
                    | Error _ -> None)))
          account_ordering
      in
      (* a malformed ordered entry still fails the whole decode
         upstream when its account fields are invalid *)
      let* () =
        map_decode
          (fun account_id ->
            match List.find_opt (fun (key, _, _) -> key = account_id) decoded with
            | Some (_, Some id, merged) -> (
                match account_entry_of_fields ~id merged with
                | Ok _ -> Ok ()
                | Error e -> Error e)
            | _ -> Ok ())
          account_ordering
        |> Result.map (fun _ -> ())
      in
      Ok
        {
          inventory_complete;
          accounts;
          account_ordering;
          default_account_id;
        }
  | Some _ -> Error "expected accounts list or map"

type daily_bucket = { start_date : string; tokens : int64 }

type token_usage_stats = {
  lifetime_tokens : int64 option;
  peak_daily_tokens : int64 option;
  longest_running_turn_sec : int64 option;
  current_streak_days : int64 option;
  longest_streak_days : int64 option;
  daily_usage_buckets : daily_bucket list option;
}

let token_usage_stats_of_fields fields =
  let* () =
    dup [ "lifetime_tokens"; "peak_daily_tokens"; "longest_running_turn_sec"; "current_streak_days"; "longest_streak_days"; "daily_usage_buckets" ]
      fields
  in
  let* lifetime_tokens = opt_i64 [ "lifetime_tokens" ] fields in
  let* peak_daily_tokens = opt_i64 [ "peak_daily_tokens" ] fields in
  let* longest_running_turn_sec =
    opt_i64 [ "longest_running_turn_sec" ] fields
  in
  let* current_streak_days = opt_i64 [ "current_streak_days" ] fields in
  let* longest_streak_days = opt_i64 [ "longest_streak_days" ] fields in
  let* daily_usage_buckets =
    match opt_list [ "daily_usage_buckets" ] fields with
    | Error e -> Error e
    | Ok None -> Ok None
    | Ok (Some xs) ->
        map_decode
          (fun j ->
            let* bf = fields_of j in
            let* () =
              dup [ "start_date"; "tokens" ] bf
            in
            let* start_date = req_string [ "start_date" ] bf in
            let* tokens = req_i64 [ "tokens" ] bf in
            Ok { start_date; tokens })
          xs
        |> Result.map (fun bs -> Some bs)
  in
  Ok
    {
      lifetime_tokens; peak_daily_tokens; longest_running_turn_sec;
      current_streak_days; longest_streak_days; daily_usage_buckets;
    }

let token_usage_profile_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "stats" ] fields in
  match lookup [ "stats" ] fields with
  | Some stats ->
      let* sfields = fields_of stats in
      token_usage_stats_of_fields sfields
  | None -> Error "missing field `stats`"

(* ---------- profile.rs ---------- *)

type profile_invocation_kind = Plugin | Skill | Unknown_invocation

type profile_invocation = {
  invocation_kind : profile_invocation_kind;
  plugin_name : string option;
  skill_name : string option;
  usage_count : int64 option;
}

type profile_stats = {
  profile_tokens : token_usage_stats;
  (* serde_json::Number kept raw: spelling is preserved *)
  fast_mode_usage_percentage : string option;
  most_used_reasoning_effort : string option;
  most_used_reasoning_effort_percentage : string option;
  unique_skills_used : int64 option;
  total_skills_used : int64 option;
  total_threads : int64 option;
  top_invocations : profile_invocation list option;
}

let opt_number_raw names fields =
  match lookup names fields with
  | Some J.Null -> Ok None
  | Some (J.Num n) when json_number_spelling n -> Ok (Some n)
  | Some _ -> Error "expected number or null"
  | None -> Ok None

let profile_invocation_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "type"; "plugin_name"; "skill_name"; "usage_count" ]
      fields
  in
  let* raw = req_string [ "type" ] fields in
  let invocation_kind =
    match raw with "plugin" -> Plugin | "skill" -> Skill | _ -> Unknown_invocation
  in
  let* plugin_name = opt_string [ "plugin_name" ] fields in
  let* skill_name = opt_string [ "skill_name" ] fields in
  let* usage_count = opt_u64 [ "usage_count" ] fields in
  Ok { invocation_kind; plugin_name; skill_name; usage_count }

let profile_stats_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "fast_mode_usage_percentage"; "most_used_reasoning_effort"; "most_used_reasoning_effort_percentage"; "unique_skills_used"; "total_skills_used"; "total_threads"; "top_invocations" ]
      fields
  in
  (* flatten: token fields live beside the profile fields *)
  let* profile_tokens = token_usage_stats_of_fields fields in
  let* fast_mode_usage_percentage =
    opt_number_raw [ "fast_mode_usage_percentage" ] fields
  in
  let* most_used_reasoning_effort =
    opt_string [ "most_used_reasoning_effort" ] fields
  in
  let* most_used_reasoning_effort_percentage =
    opt_number_raw [ "most_used_reasoning_effort_percentage" ] fields
  in
  let* unique_skills_used = opt_u64 [ "unique_skills_used" ] fields in
  let* total_skills_used = opt_u64 [ "total_skills_used" ] fields in
  let* total_threads = opt_u64 [ "total_threads" ] fields in
  let* top_invocations =
    match opt_list [ "top_invocations" ] fields with
    | Error e -> Error e
    | Ok None -> Ok None
    | Ok (Some xs) ->
        map_decode profile_invocation_of_json xs
        |> Result.map (fun v -> Some v)
  in
  Ok
    {
      profile_tokens; fast_mode_usage_percentage; most_used_reasoning_effort;
      most_used_reasoning_effort_percentage; unique_skills_used;
      total_skills_used; total_threads; top_invocations;
    }

type account_profile = {
  profile_identity : (string option * string option) option;
  profile_metadata : (string option * string option) option;
  account_stats : profile_stats;
}

let account_profile_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "profile"; "metadata"; "stats" ] fields
  in
  let pair_of names_a names_b = function
    | J.Null -> Ok None
    | v ->
        let* f = fields_of v in
        let* () =
          check_duplicates
            [ (List.hd names_a, []); (List.hd names_b, []) ]
            f
        in
        let* a = opt_string names_a f in
        let* b = opt_string names_b f in
        Ok (Some (a, b))
  in
  let* profile_identity =
    match lookup [ "profile" ] fields with
    | Some v -> pair_of [ "display_name" ] [ "username" ] v
    | None -> Ok None
  in
  let* profile_metadata =
    match lookup [ "metadata" ] fields with
    | Some v -> pair_of [ "stats_as_of" ] [ "stats_error" ] v
    | None -> Ok None
  in
  let* account_stats =
    match lookup [ "stats" ] fields with
    | Some v -> profile_stats_of_json v
    | None -> Error "missing field `stats`"
  in
  Ok { profile_identity; profile_metadata; account_stats }

(* get_account_profile maps any decode failure to this wording *)
let account_profile_decode body =
  match J.of_string body with
  | Error _ -> Error "Invalid account profile response."
  | Ok j -> (
      match account_profile_of_json j with
      | Ok p -> Ok p
      | Error _ -> Error "Invalid account profile response.")

(* ---------- plan_history.rs ---------- *)

type plan_limit_dimension =
  | Thread_source
  | Turn_trigger
  | Model_dimension
  | Surface
  | Unknown_dimension

type plan_limit_period = {
  period_id : string;
  window_minutes : int64;
  period_plan_type : string;
  starts_at : string;
  ends_at : string;
  accounting_complete : bool;
  used_basis_points : float option;
  breakdowns : (plan_limit_dimension * (string * float) list) list option;
}

type plan_limit_history = {
  data_as_of : string option;
  coverage_start : string option;
  coverage_complete : bool;
  approximate : bool;
  boundary_tolerance_seconds : int64 option;
  periods : plan_limit_period list;
}

let plan_limit_history_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "data_as_of"; "coverage_start"; "coverage_complete"; "approximate"; "boundary_tolerance_seconds"; "periods" ]
      fields
  in
  let* data_as_of = opt_string [ "data_as_of" ] fields in
  let* coverage_start = opt_string [ "coverage_start" ] fields in
  let* coverage_complete = req_bool [ "coverage_complete" ] fields in
  let* approximate =
    match lookup [ "approximate" ] fields with
    | None -> Ok true
    | Some (J.Bool b) -> Ok b
    | Some _ -> Error "expected bool"
  in
  let* boundary_tolerance_seconds =
    opt_u32 [ "boundary_tolerance_seconds" ] fields
  in
  let* raw_periods = req_list [ "periods" ] fields in
  let* periods =
    map_decode
      (fun pj ->
        let* pf = fields_of pj in
        let* () =
          dup [ "id"; "window_minutes"; "plan_type"; "starts_at"; "ends_at"; "accounting_complete"; "used_basis_points"; "breakdowns" ]
            pf
        in
        let* period_id = req_string [ "id" ] pf in
        let* window_minutes =
          match lookup [ "window_minutes" ] pf with
          | Some v -> (
              match u64_of_json v with
              | Ok n when n <= 4294967295L -> Ok n
              | _ -> Error "expected u32")
          | None -> Error "missing field `window_minutes`"
        in
        let* period_plan_type = req_string [ "plan_type" ] pf in
        let* starts_at = req_string [ "starts_at" ] pf in
        let* ends_at = req_string [ "ends_at" ] pf in
        let* accounting_complete = req_bool [ "accounting_complete" ] pf in
        let* used_basis_points = opt_f64 [ "used_basis_points" ] pf in
        let* breakdowns =
          match opt_list [ "breakdowns" ] pf with
          | Error e -> Error e
          | Ok None -> Ok None
          | Ok (Some xs) ->
              map_decode
                (fun bj ->
                  let* bf = fields_of bj in
                  let* () =
                    dup [ "dimension"; "rows" ] bf
                  in
                  let* raw_dim = req_string [ "dimension" ] bf in
                  let dimension =
                    match raw_dim with
                    | "thread_source" -> Thread_source
                    | "turn_trigger" -> Turn_trigger
                    | "model" -> Model_dimension
                    | "surface" -> Surface
                    | _ -> Unknown_dimension
                  in
                  let* rows = req_list [ "rows" ] bf in
                  let* values =
                    map_decode
                      (fun rj ->
                        let* rf = fields_of rj in
                        let* () =
                          dup [ "key"; "basis_points" ]
                            rf
                        in
                        let* key = req_string [ "key" ] rf in
                        let* basis =
                          match lookup [ "basis_points" ] rf with
                          | Some v -> f64_of_json v
                          | None -> Error "missing field `basis_points`"
                        in
                        Ok (key, basis))
                      rows
                  in
                  Ok (dimension, values))
                xs
              |> Result.map (fun v -> Some v)
        in
        Ok
          {
            period_id; window_minutes; period_plan_type; starts_at; ends_at;
            accounting_complete; used_basis_points; breakdowns;
          })
      raw_periods
  in
  Ok
    {
      data_as_of; coverage_start; coverage_complete; approximate;
      boundary_tolerance_seconds; periods;
    }

let path_prefix = function B.Codex_api -> "api/codex" | B.Chatgpt_api -> "wham"

let plan_limit_history_url base_url style =
  Printf.sprintf "%s/%s/usage/plan_limit_history?days=7" base_url
    (path_prefix style)

(* 404 is an undeployed route: Ok(None); other failures pass *)
let plan_limit_history_verdict = function
  | Ok body -> (
      match J.of_string body with
      | Ok j -> (
          match plan_limit_history_of_json j with
          | Ok h -> Ok (Some h)
          | Error _ -> Error "Invalid plan history response.")
      | Error _ -> Error "Invalid plan history response.")
  | Error (404, _) -> Ok None
  | Error (_, msg) -> Error msg

(* ---------- gateway_organization_messages.rs ---------- *)

let gateway_messages_url config_server_base_url =
  match config_server_base_url with
  | None -> Error "A management gateway must be configured"
  | Some base ->
      Ok
        (Codex_retry.trim_end_slashes base ^ "/v1/organization-messages")

let gateway_messages_headers = [ ("cache-control", "no-store") ]

let gateway_messages_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "scope_id"; "messages" ] fields
  in
  let* scope_id = req_string [ "scope_id" ] fields in
  let* raw = req_list [ "messages" ] fields in
  let* messages =
    map_decode
      (fun mj ->
        let* mf = fields_of mj in
        let* () =
          dup [ "message_id"; "message_body"; "created_at"; "archived_at" ]
            mf
        in
        let* message_id = req_string [ "message_id" ] mf in
        let* message_body = req_string [ "message_body" ] mf in
        let* created_at = req_i64 [ "created_at" ] mf in
        let* archived_at = opt_i64 [ "archived_at" ] mf in
        Ok (message_id, message_body, created_at, archived_at))
      raw
  in
  Ok (scope_id, messages)

(* ---------- statsig.rs ---------- *)

type statsig_context = {
  target_app : string;
  stable_id : string;
  app_version : string;
  locale : string option;
  system_name : string;
  system_version : string;
  window_type : string;
  brand_name : string;
}

(* Serialize derive: declaration order, locale null when absent *)
let statsig_context_to_json c =
  J.obj
    [
      ("target_app", J.str c.target_app);
      ("stable_id", J.str c.stable_id);
      ("app_version", J.str c.app_version);
      ("locale", match c.locale with Some s -> J.str s | None -> J.null);
      ("system_name", J.str c.system_name);
      ("system_version", J.str c.system_version);
      ("window_type", J.str c.window_type);
      ("brand_name", J.str c.brand_name);
    ]

let statsig_bootstrap_url base_url style =
  base_url ^ B.statsig_bootstrap_path style

let statsig_bootstrap_timeout_secs = 10

let statsig_payload_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "statsigPayload" ] fields in
  req_string [ "statsigPayload" ] fields

(* ensure!(status.is_success(), status): the error is the status
   Display; a body that will not decode keeps the status as the
   source under the context wording *)
let statsig_bootstrap_verdict ~status ~body =
  if status < 200 || status >= 300 then
    Error (B.http_status_display status)
  else
    match J.of_string body with
    | Ok j -> (
        match statsig_payload_of_json j with
        | Ok payload -> Ok payload
        | Error _ ->
            Error
              ("Could not read the Statsig bootstrap response: "
              ^ B.http_status_display status))
    | Error _ ->
        Error
          ("Could not read the Statsig bootstrap response: "
          ^ B.http_status_display status)

(* ---------- rate_limit_resets.rs ---------- *)

let consume_reset_credit_body ~redeem_request_id ~credit_id =
  J.obj
    (("redeem_request_id", J.str redeem_request_id)
     ::
     (match credit_id with
     | Some id -> [ ("credit_id", J.str id) ]
     | None -> []))

let luna_reserve_header supports =
  if supports then [ ("x-openai-codex-luna-reserve", "1") ] else []

(* ordinary_usage_allowed: payload.rate_limit?.allowed, absence
   is not permission *)
let ordinary_usage_allowed payload =
  match J.get "rate_limit" payload with
  | Some (J.Obj _ as limit) -> J.get_bool "allowed" limit
  | _ -> None

(* additional limits keep their normal_model_slug beside the
   flattened details *)
let additional_rate_limits payload =
  match J.get "additional_rate_limits" payload with
  | Some (J.Arr xs) ->
      List.map
        (fun item -> (item, J.get_string "normal_model_slug" item))
        xs
  | _ -> []

(* RateLimitStatusWithResetCredits strict decode (types.rs):
   the outer struct owns additional_rate_limits (with the
   normal_model_slug beside flattened details), the reset
   summary, account/user ids, and the raw upsell value; every
   remaining field decodes as the flattened
   RateLimitStatusPayload through the round-72 strict model
   decoder, so a malformed nested arm or a duplicated known
   field fails instead of being read fail-open. *)
type rate_limit_status_with_reset_credits = {
  status_payload : J.t;
  status_additional_rate_limits : (J.t * string option) list option;
  status_reset_credits : reset_credits_summary option;
  status_account_id : string option;
  status_user_id : string option;
  status_rate_limit_upsell : J.t option;
}

let rate_limit_status_with_reset_credits_of_json j =
  let* fields = fields_of j in
  let outer =
    [
      "additional_rate_limits"; "rate_limit_reset_credits"; "account_id";
      "user_id"; "rate_limit_upsell";
    ]
  in
  let* () =
    check_duplicates (List.map (fun name -> (name, [])) outer) fields
  in
  let* status_additional_rate_limits =
    match lookup [ "additional_rate_limits" ] fields with
    | None | Some J.Null -> Ok None
    | Some (J.Arr xs) ->
        map_decode
          (fun item ->
            let* ifields = fields_of item in
            let* () =
              dup [ "normal_model_slug" ] ifields
            in
            let* slug = opt_string [ "normal_model_slug" ] ifields in
            let details =
              J.obj
                (List.filter
                   (fun (k, _) -> k <> "normal_model_slug")
                   ifields)
            in
            match
              O.openapi_model_of_json "AdditionalRateLimitDetails" details
            with
            | Some _ -> Ok (details, slug)
            | None -> Error "invalid additional rate limit details")
          xs
        |> Result.map (fun v -> Some v)
    | Some _ -> Error "expected array or null"
  in
  let* status_reset_credits =
    match lookup [ "rate_limit_reset_credits" ] fields with
    | None | Some J.Null -> Ok None
    | Some v ->
        reset_credits_summary_of_json v |> Result.map (fun v -> Some v)
  in
  let* status_account_id = opt_string [ "account_id" ] fields in
  let* status_user_id = opt_string [ "user_id" ] fields in
  let status_rate_limit_upsell =
    match lookup [ "rate_limit_upsell" ] fields with
    | None | Some J.Null -> None
    | Some v -> Some v
  in
  let status_payload =
    J.obj (List.filter (fun (k, _) -> not (List.mem k outer)) fields)
  in
  match O.openapi_model_of_json "RateLimitStatusPayload" status_payload with
  | None -> Error "invalid rate limit status payload"
  | Some _ ->
      Ok
        {
          status_payload;
          status_additional_rate_limits;
          status_reset_credits;
          status_account_id;
          status_user_id;
          status_rate_limit_upsell;
        }

(* ordinary_usage_allowed over the validated payload:
   rate_limit.allowed, absence/null is not permission. *)
let status_ordinary_usage_allowed status =
  match J.get "rate_limit" status.status_payload with
  | Some (J.Obj _ as limit) -> J.get_bool "allowed" limit
  | _ -> None

(* ---------- analytics.rs ---------- *)

type analytics_report =
  | Usage_report
  | Enterprise_tokens
  | Credits_report
  | Workspace_credits
  | Enterprise_credits of string
  | Messages_report
  | Plugins_report of int
  | Skills_report of int

let analytics_route = function
  | Usage_report -> "usage/daily-token-usage-breakdown"
  | Credits_report -> "usage/credit-usage-events"
  | Workspace_credits | Enterprise_tokens ->
      "usage/daily-workspace-user-token-usage-breakdown"
  | Enterprise_credits _ -> "usage/daily-workspace-user-credit-usage"
  | Messages_report -> "analytics/daily-workspace-usage-counts"
  | Plugins_report _ -> "analytics/daily-plugin-usage-metrics"
  | Skills_report _ -> "analytics/daily-skill-usage-metrics"

(* url::form_urlencoded byte serializer *)
let form_encode s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
          Buffer.add_char buf c
      | ' ' -> Buffer.add_char buf '+'
      | _ -> Printf.bprintf buf "%%%02X" (Char.code c))
    s;
  Buffer.contents buf

let analytics_url base_url style report ~start_date ~end_date =
  let pairs = ref [] in
  let append k v = pairs := !pairs @ [ (k, v) ] in
  if report <> Credits_report then begin
    append "start_date" start_date;
    append "end_date" end_date;
    match report with
    | Enterprise_credits breakdown -> append "breakdown" breakdown
    | _ -> append "group_by" "day"
  end;
  (match report with
  | Messages_report | Plugins_report _ | Skills_report _ ->
      append "workspace_user" "true"
  | _ -> ());
  (match report with
  | Enterprise_tokens ->
      append "breakdown_by" "model";
      append "modes" "codex";
      append "modes" "work"
  | Plugins_report limit -> append "top_plugin_limit" (string_of_int limit)
  | Skills_report limit -> append "top_skill_limit" (string_of_int limit)
  | _ -> ());
  let base =
    Printf.sprintf "%s/%s/%s" base_url (path_prefix style)
      (analytics_route report)
  in
  match !pairs with
  | [] -> base
  | pairs ->
      base ^ "?"
      ^ String.concat "&"
          (List.map
             (fun (k, v) -> form_encode k ^ "=" ^ form_encode v)
             pairs)

(* decode arm per report; failure wording hides the body *)
let analytics_response_arm = function
  | Usage_report | Enterprise_tokens | Workspace_credits -> "Usage"
  | Credits_report -> "Credits"
  | Enterprise_credits _ -> "EnterpriseCredits"
  | Messages_report -> "Messages"
  | Plugins_report _ -> "Plugins"
  | Skills_report _ -> "Skills"

let analytics_decode_verdict report body =
  match J.of_string body with
  | Ok j -> Ok (analytics_response_arm report, j)
  | Error _ -> Error "Invalid analytics response."

(* ---------- chatgpt_turn_cost.rs ---------- *)

type chatgpt_turn_cost = {
  cost_turn_id : string;
  cost_model : string option;
  estimated_usage_usd_micros : int64 option;
  native_usage_usd_micros : int64 option;
  settled_response_ids : string list option;
}

let chatgpt_turn_cost_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "turn_id"; "model"; "estimated_usage_usd_micros"; "native_usage_usd_micros"; "settled_response_ids" ]
      fields
  in
  let* cost_turn_id = req_string [ "turn_id" ] fields in
  let* cost_model = opt_string [ "model" ] fields in
  let* estimated_usage_usd_micros =
    opt_i64 [ "estimated_usage_usd_micros" ] fields
  in
  (* missing key defaults to Some(0) for legacy backends; an
     explicit null stays None *)
  let* native_usage_usd_micros =
    match lookup [ "native_usage_usd_micros" ] fields with
    | None -> Ok (Some 0L)
    | Some J.Null -> Ok None
    | Some v -> (
        match int64_of_json v with
        | Ok x -> Ok (Some x)
        | Error e -> Error e)
  in
  let* settled_response_ids =
    match opt_list [ "settled_response_ids" ] fields with
    | Error e -> Error e
    | Ok None -> Ok None
    | Ok (Some xs) ->
        map_decode
          (function J.Str s -> Ok s | _ -> Error "expected string")
          xs
        |> Result.map (fun v -> Some v)
  in
  Ok
    {
      cost_turn_id; cost_model; estimated_usage_usd_micros;
      native_usage_usd_micros; settled_response_ids;
    }

let visible_total_usd_micros cost =
  match (cost.estimated_usage_usd_micros, cost.native_usage_usd_micros) with
  | Some converted, Some native ->
      if converted < 0L || native < 0L then None
      else if converted > Int64.sub Int64.max_int native then None
      else Some (Int64.add converted native)
  | _ -> None

(* TurnCostsResponse { threads: Vec<ChatgptThreadTurnCosts> } *)
let turn_costs_response_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "threads" ] fields in
  let* raw = req_list [ "threads" ] fields in
  map_decode
    (fun tj ->
      let* tf = fields_of tj in
      let* () =
        dup [ "thread_id"; "turns" ] tf
      in
      let* thread_id = req_string [ "thread_id" ] tf in
      let* raw_turns = req_list [ "turns" ] tf in
      let* turns = map_decode chatgpt_turn_cost_of_json raw_turns in
      Ok (thread_id, turns))
    raw

(* BTreeMap iteration: threads sorted by id *)
let turn_costs_request_body threads =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) threads
  in
  J.obj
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
             sorted) );
      ("include_settled_response_ids", J.bool true);
    ]

let turn_costs_url base_url style =
  Printf.sprintf "%s/%s/usage/thread-estimates/query" base_url
    (path_prefix style)

(* ---------- task_usage.rs ---------- *)

type task_usage_thread = {
  task_thread_id : string;
  task_created_at : string option;
  descendant_thread_ids : string list;
}

let task_usage_request_body threads =
  J.obj
    [
      ( "threads",
        J.arr
          (List.map
             (fun t ->
               J.obj
                 [
                   ("thread_id", J.str t.task_thread_id);
                   ( "created_at",
                     match t.task_created_at with
                     | Some s -> J.str s
                     | None -> J.null );
                   ( "descendant_thread_ids",
                     J.arr (List.map J.str t.descendant_thread_ids) );
                 ])
             threads) );
    ]

let task_usage_url base_url style =
  Printf.sprintf "%s/%s/usage/thread_usage/query_v2" base_url
    (path_prefix style)

let task_usage_validate_request threads =
  let ids = ref [] in
  let bad_id id =
    String.trim id = "" || String.length id > 512 || List.mem id !ids
    || begin
         ids := id :: !ids;
         false
       end
  in
  if
    threads = [] || List.length threads > 100
    || List.exists
         (fun t ->
           List.exists bad_id (t.task_thread_id :: t.descendant_thread_ids))
         threads
    || List.length !ids > 1000
  then Error "Expected at most 100 disjoint tasks and 1,000 thread IDs."
  else Ok ()

(* percentage: Number through as_f64, finite only *)
let percentage_of_json = function
  | J.Null -> Ok None
  | J.Num n when json_number_spelling n -> (
      match float_of_string_opt n with
      | Some f when Float.is_finite f -> Ok (Some f)
      | _ -> Error "Invalid task percentage.")
  | _ -> Error "Invalid task percentage."

(* TaskCredits decimal string validation *)
let task_credits_valid value =
  let mantissa =
    match String.index_opt value 'e', String.index_opt value 'E' with
    | Some i, Some j -> String.sub value 0 (min i j)
    | Some i, None -> String.sub value 0 i
    | None, Some j -> String.sub value 0 j
    | None, None -> value
  in
  let unsigned =
    let rec strip i =
      if i < String.length mantissa
         && (mantissa.[i] = '-' || mantissa.[i] = '+')
      then strip (i + 1)
      else String.sub mantissa i (String.length mantissa - i)
    in
    strip 0
  in
  let exponent =
    let find c = String.index_opt value c in
    match find 'e', find 'E' with
    | Some i, Some j ->
        let k = min i j in
        String.sub value (k + 1) (String.length value - k - 1)
    | Some i, None -> String.sub value (i + 1) (String.length value - i - 1)
    | None, Some j -> String.sub value (j + 1) (String.length value - j - 1)
    | None, None -> "0"
  in
  String.length value <= 128
  && unsigned <> ""
  && String.exists (fun c -> c >= '0' && c <= '9') unsigned
  && String.for_all
       (fun c -> (c >= '0' && c <= '9') || c = '.')
       unsigned
  && float_of_string_opt value <> None
  && (let digits =
        if
          String.length exponent > 0
          && (exponent.[0] = '-' || exponent.[0] = '+')
        then String.sub exponent 1 (String.length exponent - 1)
        else exponent
      in
      digits <> ""
      && String.for_all (fun c -> c >= '0' && c <= '9') digits
      &&
      match Int64.of_string_opt exponent with
      | Some e -> e >= -2147483648L && e <= 2147483647L
      | None -> false)

let task_credits_parts value =
  let mantissa, exponent =
    let find c = String.index_opt value c in
    match find 'e', find 'E' with
    | Some i, Some j ->
        let k = min i j in
        ( String.sub value 0 k,
          String.sub value (k + 1) (String.length value - k - 1) )
    | Some i, None ->
        ( String.sub value 0 i,
          String.sub value (i + 1) (String.length value - i - 1) )
    | None, Some j ->
        ( String.sub value 0 j,
          String.sub value (j + 1) (String.length value - j - 1) )
    | None, None -> (value, "0")
  in
  let negative = String.length mantissa > 0 && mantissa.[0] = '-' in
  let unsigned =
    let rec strip i =
      if i < String.length mantissa
         && (mantissa.[i] = '-' || mantissa.[i] = '+')
      then strip (i + 1)
      else String.sub mantissa i (String.length mantissa - i)
    in
    strip 0
  in
  let fraction =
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
    (match int_of_string_opt exponent with Some e -> e | None -> 0)
    - fraction + String.length digits
  in
  (negative && digits <> "", power, digits)

let task_credits_compare a b =
  let negative, power, digits = task_credits_parts a in
  let other_negative, other_power, other_digits = task_credits_parts b in
  let magnitude =
    match (digits = "", other_digits = "") with
    | true, true -> 0
    | true, false -> -1
    | false, true -> 1
    | false, false ->
        if power <> other_power then compare power other_power
        else
          let width = max (String.length digits) (String.length other_digits) in
          let pad s = s ^ String.make (width - String.length s) '0' in
          String.compare (pad digits) (pad other_digits)
  in
  let sign_order = compare other_negative negative in
  if sign_order <> 0 then sign_order
  else if negative then -magnitude
  else magnitude

type task_amounts = {
  five_hour_limit_percent : float option;
  weekly_limit_percent : float option;
  balance_usage_credits : string option;
}

let task_amounts_of_fields fields =
  let* five_hour_limit_percent =
    match lookup [ "five_hour_limit_percent" ] fields with
    | None -> Ok None
    | Some v -> percentage_of_json v
  in
  let* weekly_limit_percent =
    match lookup [ "weekly_limit_percent" ] fields with
    | None -> Ok None
    | Some v -> percentage_of_json v
  in
  let* balance_usage_credits =
    match lookup [ "balance_usage_credits" ] fields with
    | Some J.Null -> Ok None
    | Some (J.Str s) ->
        if task_credits_valid s then Ok (Some s)
        else Error "Invalid decimal credits."
    | Some _ -> Error "Invalid decimal credits."
    | None -> Ok None
  in
  Ok { five_hour_limit_percent; weekly_limit_percent; balance_usage_credits }

type task_usage = {
  usage_thread_id : string;
  data_status : string;
  usage_source : string;
  amounts : task_amounts;
  groups : (string option * string option * string option * string option * task_amounts) list;
}

let task_usage_response_of_json ~requested_roots j =
  let* fields = fields_of j in
  let* () =
    dup [ "data_as_of"; "threads" ] fields
  in
  let* data_as_of = opt_string [ "data_as_of" ] fields in
  let* raw = req_list [ "threads" ] fields in
  let* threads =
    map_decode
      (fun tj ->
        let* tf = fields_of tj in
        let* () =
          dup [ "thread_id"; "data_status"; "usage_source"; "five_hour_limit_percent"; "weekly_limit_percent"; "balance_usage_credits"; "groups" ]
            tf
        in
        let* usage_thread_id = req_string [ "thread_id" ] tf in
        let* data_status = req_string [ "data_status" ] tf in
        let* () =
          match data_status with
          | "available" | "partial" | "unavailable" -> Ok ()
          | other -> Error ("unknown variant `" ^ other ^ "`")
        in
        let* usage_source = req_string [ "usage_source" ] tf in
        let* amounts = task_amounts_of_fields tf in
        let* raw_groups = req_list [ "groups" ] tf in
        let* groups =
          map_decode
            (fun gj ->
              let* gf = fields_of gj in
              let* () =
                dup [ "product_experience"; "model"; "reasoning_effort"; "speed"; "five_hour_limit_percent"; "weekly_limit_percent"; "balance_usage_credits" ]
                  gf
              in
              let* product_experience = opt_string [ "product_experience" ] gf in
              let* model = opt_string [ "model" ] gf in
              let* reasoning_effort = opt_string [ "reasoning_effort" ] gf in
              let* speed = opt_string [ "speed" ] gf in
              let* gamounts = task_amounts_of_fields gf in
              Ok (product_experience, model, reasoning_effort, speed, gamounts))
            raw_groups
        in
        Ok { usage_thread_id; data_status; usage_source; amounts; groups })
      raw
  in
  let seen = ref [] in
  let invalid =
    List.exists
      (fun t ->
        (not (List.mem t.usage_thread_id requested_roots))
        || List.mem t.usage_thread_id !seen
        || begin
             seen := t.usage_thread_id :: !seen;
             List.exists
               (fun a ->
                 List.exists
                   (function
                     | Some f -> not (Float.is_finite f) | None -> false)
                   [ a.five_hour_limit_percent; a.weekly_limit_percent ])
               (t.amounts
                :: List.map (fun (_, _, _, _, a) -> a) t.groups)
           end)
      threads
  in
  if invalid then Error "Invalid task usage response."
  else Ok (data_as_of, threads)

(* ---------- thread_usage.rs ---------- *)

type thread_usage_group = {
  group_model : string option;
  group_reasoning_effort : string option;
  group_speed : string option;
  group_credits_micros : int64;
  group_native_usd_micros : int64 option;
  net_new_input_tokens : int64 option;
  cached_input_tokens : int64 option;
  input_tokens : int64 option;
  output_tokens : int64 option;
  total_tokens : int64 option;
}

type thread_usage = {
  thread_usage_id : string;
  estimated_usage_credits_micros : int64;
  estimated_usage_usd_micros : int64 option;
  thread_native_usd_micros : int64 option;
  usage_groups : thread_usage_group list;
}

let thread_usage_validate_request thread_ids =
  let distinct = List.sort_uniq String.compare thread_ids in
  if
    thread_ids = [] || List.length thread_ids > 100
    || List.length distinct <> List.length thread_ids
  then Error "expected 1\226\128\147100 distinct thread IDs"
  else Ok ()

let thread_usage_url base_url style =
  Printf.sprintf "%s/%s/usage/thread_usage/query" base_url (path_prefix style)

let thread_usage_group_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "model"; "reasoning_effort"; "speed"; "estimated_usage_credits_micros"; "native_usage_usd_micros"; "net_new_input_tokens"; "cached_input_tokens"; "input_tokens"; "output_tokens"; "total_tokens" ]
      fields
  in
  let* group_model = opt_string [ "model" ] fields in
  let* group_reasoning_effort = opt_string [ "reasoning_effort" ] fields in
  let* group_speed = opt_string [ "speed" ] fields in
  let* group_credits_micros =
    req_i64 [ "estimated_usage_credits_micros" ] fields
  in
  let* group_native_usd_micros = opt_i64 [ "native_usage_usd_micros" ] fields in
  let* net_new_input_tokens = opt_i64 [ "net_new_input_tokens" ] fields in
  let* cached_input_tokens = opt_i64 [ "cached_input_tokens" ] fields in
  let* input_tokens = opt_i64 [ "input_tokens" ] fields in
  let* output_tokens = opt_i64 [ "output_tokens" ] fields in
  let* total_tokens = opt_i64 [ "total_tokens" ] fields in
  Ok
    {
      group_model; group_reasoning_effort; group_speed; group_credits_micros;
      group_native_usd_micros; net_new_input_tokens; cached_input_tokens;
      input_tokens; output_tokens; total_tokens;
    }

(* unavailable rows (null credits) are filtered after every
   returned id is validated *)
let thread_usage_response_of_json ~requested j =
  let* fields = fields_of j in
  let* () = dup [ "threads" ] fields in
  let* raw = req_list [ "threads" ] fields in
  let* rows =
    map_decode
      (fun rj ->
        let* rf = fields_of rj in
        let* () =
          dup [ "thread_id"; "estimated_usage_credits_micros"; "estimated_usage_usd_micros"; "native_usage_usd_micros"; "groups" ]
            rf
        in
        let* thread_id = req_string [ "thread_id" ] rf in
        let* credits = opt_i64 [ "estimated_usage_credits_micros" ] rf in
        let* usd = opt_i64 [ "estimated_usage_usd_micros" ] rf in
        let* native = opt_i64 [ "native_usage_usd_micros" ] rf in
        let* groups =
          match opt_list [ "groups" ] rf with
          | Error e -> Error e
          | Ok None -> Ok None
          | Ok (Some xs) ->
              map_decode thread_usage_group_of_json xs
              |> Result.map (fun v -> Some v)
        in
        Ok (thread_id, credits, usd, native, groups))
      raw
  in
  let seen = ref [] in
  if
    List.exists
      (fun (thread_id, _, _, _, _) ->
        (not (List.mem thread_id requested))
        || List.mem thread_id !seen
        || begin
             seen := thread_id :: !seen;
             false
           end)
      rows
  then Error "thread usage returned unexpected threads"
  else
    Ok
      (List.filter_map
         (fun (thread_id, credits, usd, native, groups) ->
           match credits with
           | None -> None
           | Some estimated_usage_credits_micros ->
               Some
                 {
                   thread_usage_id = thread_id;
                   estimated_usage_credits_micros;
                   estimated_usage_usd_micros = usd;
                   thread_native_usd_micros = native;
                   usage_groups =
                     (match groups with Some gs -> gs | None -> []);
                 })
         rows)

let thread_usage_single ~thread_id usages =
  match List.find_opt (fun u -> u.thread_usage_id = thread_id) usages with
  | Some u -> Ok u
  | None -> Error "thread usage response omitted requested thread"

(* ---------- turn_usage.rs (API-key) ---------- *)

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

let api_key_turn_cost_of_json j =
  let* fields = fields_of j in
  let* () =
    dup [ "turn_id"; "status"; "total_usd"; "event_count"; "responses"; "model"; "speed"; "reasoning_effort" ]
      fields
  in
  let* api_turn_id = req_string [ "turn_id" ] fields in
  let* api_status = req_string [ "status" ] fields in
  let* () =
    match api_status with
    | "pending" | "priced" -> Ok ()
    | other -> Error ("unknown variant `" ^ other ^ "`")
  in
  let* api_total_usd = opt_string [ "total_usd" ] fields in
  let* event_count = opt_u64 [ "event_count" ] fields in
  let* responses =
    match opt_list [ "responses" ] fields with
    | Error e -> Error e
    | Ok None -> Ok None
    | Ok (Some xs) ->
        map_decode
          (fun rj ->
            let* rf = fields_of rj in
            let* () =
              dup [ "response_id"; "total_usd" ]
                rf
            in
            let* response_id = req_string [ "response_id" ] rf in
            let* total_usd = req_string [ "total_usd" ] rf in
            Ok (response_id, total_usd))
          xs
        |> Result.map (fun v -> Some v)
  in
  let* api_model = opt_string [ "model" ] fields in
  let* api_speed = opt_string [ "speed" ] fields in
  let* api_reasoning_effort = opt_string [ "reasoning_effort" ] fields in
  Ok
    {
      api_turn_id; api_status; api_total_usd; event_count; responses;
      api_model; api_speed; api_reasoning_effort;
    }

(* ApiKeyTurnCostsResponse { turns: Vec<ApiKeyTurnCost> } *)
let api_key_turn_costs_response_of_json j =
  let* fields = fields_of j in
  let* () = dup [ "turns" ] fields in
  let* raw = req_list [ "turns" ] fields in
  map_decode api_key_turn_cost_of_json raw

(* host rewrite + path/query/fragment replacement over the
   parsed base URL (scheme and port preserved) *)
let api_key_turn_costs_url base_url =
  let scheme_end =
    let rec find i =
      if i + 2 < String.length base_url
         && String.sub base_url i 3 = "://"
      then Some i
      else if i < String.length base_url then find (i + 1)
      else None
    in
    find 0
  in
  match scheme_end with
  | None -> Error "relative URL without a base"
  | Some i ->
      let scheme = String.sub base_url 0 i in
      let rest =
        String.sub base_url (i + 3) (String.length base_url - i - 3)
      in
      let authority_end =
        let rec find j =
          if j >= String.length rest then j
          else if rest.[j] = '/' || rest.[j] = '?' || rest.[j] = '#' then j
          else find (j + 1)
        in
        find 0
      in
      let authority = String.sub rest 0 authority_end in
      let host, port =
        match String.rindex_opt authority ':' with
        | Some c
          when c + 1 < String.length authority
               && String.for_all
                    (fun ch -> ch >= '0' && ch <= '9')
                    (String.sub authority (c + 1)
                       (String.length authority - c - 1)) ->
            ( String.sub authority 0 c,
              String.sub authority c (String.length authority - c) )
        | _ -> (authority, "")
      in
      let host =
        match host with
        | "chatgpt.com" | "chat.openai.com" -> "api.chatgpt.com"
        | "chatgpt-staging.com" -> "api.chatgpt-staging.com"
        | other -> other
      in
      Ok
        (scheme ^ "://" ^ host ^ port ^ "/v1/analytics/codex/turn-costs")

let provider_scope_headers headers =
  List.filter
    (fun (name, _) ->
      let lower = String.lowercase_ascii name in
      lower = "openai-organization" || lower = "openai-project")
    headers

let production_agrees () =
  B.path_style_of_base_url "https://chatgpt.com/backend-api" = B.Chatgpt_api
  && B.path_style_of_base_url "https://api.openai.com" = B.Codex_api
  && B.accounts_check_url "https://chatgpt.com/backend-api" B.Chatgpt_api
     = "https://chatgpt.com/backend-api/wham/accounts/check"
  && B.usage_url "https://api.openai.com" B.Codex_api
     = "https://api.openai.com/api/codex/usage"
  && statsig_bootstrap_url "https://chatgpt.com/backend-api" B.Chatgpt_api
     = "https://chatgpt.com/backend-api/wham/statsig/bootstrap"
  && B.thread_usage_query_url "https://api.openai.com" B.Codex_api
     = thread_usage_url "https://api.openai.com" B.Codex_api
  && B.thread_estimates_query_url "https://api.openai.com" B.Codex_api
     = turn_costs_url "https://api.openai.com" B.Codex_api
