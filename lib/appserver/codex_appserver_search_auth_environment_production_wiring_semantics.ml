(* Completeness deepening round 83 (appserver line, dispatch
   round 82): blocked-arm re-audit plus thread/search(+stream) /
   getAuthStatus / account/read / getConversationSummary /
   environment add-info-status production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows, junction test repeats cfg(windows)), process-exec
   console exit (1, cfg(windows) on the test), managed
   preferences (1, cfg(target_os = "macos") on test and
   loader), feedback sandbox log (1, cfg(target_os =
   "windows") on test and helper), permission validation
   before provisioning (5, cfg(target_os = "windows") on the
   fn).  All fourteen stay Blocked (13 windows / 1 macOS);
   none is fake-converted and the rescan criteria in the
   verdict registry are unchanged.

   Wiring layer: these production arms were fail-open at
   decode (serde derive in app-server-protocol
   v2/{thread,account,environment}.rs + v1.rs runs before any
   processor body upstream, so a wrong-typed field rejects
   before searches, auth reads and registrations):
   - thread/search(+stream) read only searchTerm/archived/
     sortDirection/limit, and those loosely: a wrong-typed
     archived widened the search to non-archived, an unknown
     sortDirection silently meant desc, a wrong-typed /
     negative / fractional limit silently meant "all rows"
     (no THREAD_LIST 25-default / 100-cap clamp), and
     includeAttachedThreads / currentAccountOnly / cursor /
     sortKey / sourceKinds were dropped entirely -- attached
     (parent-owned) threads leaked into ordinary search,
     explicit sourceKinds never filtered, the interactive
     default source filter never applied, cursor never
     validated ("invalid cursor: {cursor}") nor honored, and
     nextCursor answered a bare thread id instead of the
     upstream "timestamp|threadId" anchor while
     backwardsCursor always used recencyAt-1ms regardless of
     sortKey/sortDirection.
   - getAuthStatus read includeToken loosely (wrong type =
     false) and dropped refreshToken; account/read dropped
     its defaulted-bool refreshToken entirely (wrong type /
     null silently accepted).
   - getConversationSummary conflated wrong-typed
     conversationId/rolloutPath with missing, let
     conversationId win over rolloutPath although the
     untagged enum tries RolloutPath first, and accepted a
     non-UUID conversationId as a lookup instead of failing
     both untagged variants.
   - environment/add|info|status conflated a wrong-typed
     environmentId/execServerUrl with a missing one.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml, negative probes resident in
   codex_selftest.ml.  Live ripgrep search, account-scoped
   history filtering, token refresh and executor probing
   stay behind these decisions (registered, not fake-wired).
   ococ overlap: none beyond generic JSON shapes; registered,
   no code copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/account.rs", 0);
    ("app-server-protocol/src/protocol/v2/environment.rs", 0);
    ("app-server-protocol/src/protocol/v1.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
    ("app-server/src/request_processors/account_processor.rs", 0);
    ("app-server/src/filters.rs", 0);
    ("thread-store/src/local/search_threads.rs", 0);
    ("rollout/src/list.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let ( let* ) = Result.bind

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let optional_bool params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a boolean")

(* #[serde(default)] bool: absent is false, null/wrong type
   rejects instead of reading as false. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

(* Option<u32>: JSON number token must be a plain unsigned
   integer in range; fractions/exponents/signs reject. *)
let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number token) ->
      let digits =
        token <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') token
      in
      if not digits then Error (type_error name "u32")
      else (
        match Int64.of_string_opt token with
        | Some value when value <= 4294967295L ->
            Ok (Some (Int64.to_int value))
        | _ -> Error (type_error name "u32"))
  | Some _ -> Error (type_error name "u32")

let optional_enum params name variants =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) ->
      if List.mem value variants then Ok (Some value)
      else Error (Printf.sprintf "unknown variant `%s`" value)
  | Some _ -> Error (type_error name "a string")

(* ---------- thread/search(+stream) ---------- *)

(* ThreadSourceKind wire variants (camelCase, vscode renamed). *)
let source_kinds =
  [
    "cli";
    "vscode";
    "exec";
    "appServer";
    "subAgent";
    "subAgentReview";
    "subAgentCompact";
    "subAgentThreadSpawn";
    "subAgentOther";
    "unknown";
  ]

(* INTERACTIVE_SESSION_SOURCES as source kinds: cli + vscode
   (custom atlas/chatgpt sources classify as unknown locally
   and stay behind the live store scan). *)
let interactive_source_kinds = [ "cli"; "vscode" ]

type search_params = {
  search_term : string;
  include_attached_threads : bool;
  current_account_only : bool;
  cursor : string option;
  limit : int option;
  sort_key : string; (* created_at | updated_at | recency_at *)
  sort_direction : string; (* asc | desc *)
  source_kinds : string list option;
  archived : bool;
}

let search_of_params params =
  let* search_term = required_string params "searchTerm" in
  let* include_attached_threads =
    defaulted_bool params "includeAttachedThreads"
  in
  let* current_account_only =
    defaulted_bool params "currentAccountOnly"
  in
  let* cursor = optional_string params "cursor" in
  let* limit = optional_u32 params "limit" in
  let* sort_key =
    optional_enum params "sortKey"
      [ "created_at"; "updated_at"; "recency_at" ]
  in
  let* sort_direction =
    optional_enum params "sortDirection" [ "asc"; "desc" ]
  in
  let* source_kinds =
    match J.find "sourceKinds" params with
    | None | Some J.Null -> Ok None
    | Some (J.Array items) ->
        let rec go acc = function
          | [] -> Ok (Some (List.rev acc))
          | J.String value :: rest ->
              if List.mem value source_kinds then go (value :: acc) rest
              else
                Error (Printf.sprintf "unknown variant `%s`" value)
          | _ :: _ -> Error (type_error "sourceKinds" "a sequence")
        in
        go [] items
    | Some _ -> Error (type_error "sourceKinds" "a sequence")
  in
  let* archived = optional_bool params "archived" in
  Ok
    {
      search_term;
      include_attached_threads;
      current_account_only;
      cursor;
      limit;
      sort_key = Option.value sort_key ~default:"created_at";
      sort_direction = Option.value sort_direction ~default:"desc";
      source_kinds;
      archived = Option.value archived ~default:false;
    }

(* THREAD_LIST_DEFAULT_LIMIT / THREAD_LIST_MAX_LIMIT clamp. *)
let search_page_size limit =
  let requested = Option.value limit ~default:25 in
  max 1 (min 100 requested)

(* compute_source_filters: absent/empty sourceKinds means the
   interactive sources; an explicit list filters to exactly
   those kinds (post-filter upstream). *)
let search_source_allowed source_kinds kind =
  match source_kinds with
  | None | Some [] -> List.mem kind interactive_source_kinds
  | Some kinds -> List.mem kind kinds

(* Cursor anchor (rollout parse_cursor): RFC3339 timestamp,
   optionally "|threadId"; a legacy bare timestamp skips every
   row at that timestamp.  Timestamps carry millisecond
   precision (state-DB unique ms upstream). *)
type cursor_anchor = { ts_ms : int64; id : string option }

let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - (era * 400) in
  let mp = if m > 2 then m - 3 else m + 9 in
  let doy = ((153 * mp) + 2) / 5 + d - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let parse_cursor_timestamp text =
  let len = String.length text in
  let digit i = i < len && text.[i] >= '0' && text.[i] <= '9' in
  let num i n =
    if i + n <= len && String.for_all (fun c -> c >= '0' && c <= '9')
         (String.sub text i n)
    then int_of_string_opt (String.sub text i n)
    else None
  in
  (* YYYY-MM-DDTHH:MM:SS or legacy YYYY-MM-DDTHH-MM-SS *)
  if len < 19 || text.[4] <> '-' || text.[7] <> '-' || text.[10] <> 'T'
  then None
  else
    let sep = text.[13] in
    if (sep <> ':' && sep <> '-') || text.[16] <> sep then None
    else
      match
        ( num 0 4,
          num 5 2,
          num 8 2,
          num 11 2,
          num 14 2,
          num 17 2 )
      with
      | Some y, Some mo, Some d, Some hh, Some mm, Some ss
        when mo >= 1 && mo <= 12 && d >= 1 && d <= 31 && hh <= 23
             && mm <= 59 && ss <= 60 ->
          let rest = String.sub text 19 (len - 19) in
          let frac_ms, zone =
            if String.length rest > 0 && rest.[0] = '.' then
              let rec scan i =
                if i < String.length rest
                   && rest.[i] >= '0' && rest.[i] <= '9'
                then scan (i + 1)
                else i
              in
              let stop = scan 1 in
              if stop = 1 then (None, rest)
              else
                let frac = String.sub rest 1 (stop - 1) in
                let padded =
                  if String.length frac >= 3 then String.sub frac 0 3
                  else frac ^ String.make (3 - String.length frac) '0'
                in
                ( int_of_string_opt padded,
                  String.sub rest stop (String.length rest - stop) )
            else (Some 0, rest)
          in
          let offset_seconds =
            match zone with
            | "" | "Z" | "z" -> Some 0
            | _ when String.length zone = 6
                     && (zone.[0] = '+' || zone.[0] = '-')
                     && zone.[3] = ':' ->
                let zh =
                  if digit 0 then
                    int_of_string_opt (String.sub zone 1 2)
                  else None
                in
                let zm = int_of_string_opt (String.sub zone 4 2) in
                (match (zh, zm) with
                | Some zh, Some zm when zh <= 23 && zm <= 59 ->
                    let total = (zh * 3600) + (zm * 60) in
                    Some (if zone.[0] = '-' then -total else total)
                | _ -> None)
            | _ -> None
          in
          (match (frac_ms, offset_seconds) with
          | Some frac_ms, Some offset ->
              let epoch_seconds =
                (days_from_civil y mo d * 86400)
                + (hh * 3600) + (mm * 60) + ss - offset
              in
              Some
                (Int64.add
                   (Int64.mul (Int64.of_int epoch_seconds) 1000L)
                   (Int64.of_int frac_ms))
          | _ -> None)
      | _ -> None

let is_uuid text =
  let len = String.length text in
  len = 36
  && List.for_all
       (fun i -> text.[i] = '-')
       [ 8; 13; 18; 23 ]
  && String.for_all
       (fun c ->
         c = '-'
         || (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       text

let parse_cursor token =
  let timestamp, id =
    match String.rindex_opt token '|' with
    | Some index ->
        let id =
          String.sub token (index + 1)
            (String.length token - index - 1)
        in
        if is_uuid id then
          (String.sub token 0 index, Some (String.lowercase_ascii id))
        else (token, None)
    | None -> (token, None)
  in
  match parse_cursor_timestamp timestamp with
  | Some ts_ms ->
      (* a "|" suffix that is not a thread id fails the whole
         parse upstream, it does not degrade to a bare ts *)
      if String.contains token '|' && id = None then None
      else Some { ts_ms; id }
  | None -> None

let cursor_error token = Printf.sprintf "invalid cursor: %s" token

(* Row (ts_ms, id) strictly after the anchor in sort order;
   a bare-timestamp anchor skips every row at that ts. *)
let after_cursor ~direction anchor (ts_ms, id) =
  match anchor.id with
  | None ->
      if direction = "asc" then ts_ms > anchor.ts_ms
      else ts_ms < anchor.ts_ms
  | Some anchor_id ->
      let cmp =
        match Int64.compare ts_ms anchor.ts_ms with
        | 0 -> String.compare id anchor_id
        | other -> other
      in
      if direction = "asc" then cmp > 0 else cmp < 0

(* ---------- getAuthStatus / account/read ---------- *)

(* GetAuthStatusParams: both Option<bool>, absent/null false,
   wrong type rejects; refreshToken is decoded (the live
   refresh stays behind the auth backend). *)
let auth_status_of_params params =
  let* include_token = optional_bool params "includeToken" in
  let* refresh_token = optional_bool params "refreshToken" in
  Ok
    ( Option.value include_token ~default:false,
      Option.value refresh_token ~default:false )

(* GetAccountParams.refreshToken: #[serde(default)] bool. *)
let account_read_of_params params = defaulted_bool params "refreshToken"

(* ---------- getConversationSummary ---------- *)

type conversation_summary_params =
  | Rollout_path of string
  | Conversation_id of string

(* Untagged enum, RolloutPath variant first: a string
   rolloutPath wins even when conversationId is also present;
   otherwise conversationId must parse as a ThreadId (UUID,
   urn:uuid: prefix accepted by ThreadId deserialize);
   anything else matches no variant. *)
let conversation_summary_of_params params =
  match J.find "rolloutPath" params with
  | Some (J.String path) -> Ok (Rollout_path path)
  | _ -> (
      match J.find "conversationId" params with
      | Some (J.String id) ->
          let body =
            if
              String.length id >= 9
              && String.sub id 0 9 = "urn:uuid:"
            then String.sub id 9 (String.length id - 9)
            else id
          in
          if is_uuid body then
            Ok (Conversation_id (String.lowercase_ascii body))
          else
            Error
              "data did not match any variant of untagged enum \
               GetConversationSummaryParams"
      | _ ->
          Error
            "data did not match any variant of untagged enum \
             GetConversationSummaryParams")
