(* Protocol round 21, part 3: rollout list.rs pure core
   (T2 protocol, 2026-12-23; transcription only, hard
   rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/rollout/src/list.rs (1,728 lines)
   -- ThreadsPage/ThreadItem/ThreadSortKey/SortDirection/
   ThreadListLayout/ThreadListConfig/Cursor (+serde,
   From<Anchor>), AnchorState, parse_cursor,
   ThreadItem::filesystem_{sort_key,cursor},
   ProviderMatcher, SummaryFilters::matches,
   matches_cwd_filters, read_head_summary +
   event_msg_preview, build_thread_item gate,
   read_head_for_summary projection, MetadataReadError,
   read_session_meta_{line,from_lines,from_bytes} +
   session_meta_from_head_line + missing_session_meta,
   truncate_to_millis/format_rfc3339, the four traverse
   loops' pagination/scan-cap/next-cursor logic, and
   the find_* filename-selection logic
   (find_thread_path_by_id_str[_in_subdir] decision
   flow, find_thread_path_by_id_from_filenames newest
   pick, find_rollout_path_by_rollout_id[_excluding],
   find_rollout_paths_by_rollout_ids,
   prefetch_sibling_rollout_paths gates,
   rollout_date_parts).

   Representation: filesystem/async/DB effects are
   injected (candidate lists, line lists, lookup
   results) exactly as earlier rounds model IO; every
   decision, ordering, cap and error shape is the
   upstream body. Timestamps are epoch-nanos int64
   pairs (secs,nanos) parsed from RFC3339 / the legacy
   filename format; UUIDs compare as strings after
   lower-casing (UUID Ord = byte Ord).

   Reuse (iron rule): Codex_json (ococ lib/json.ml
   shape), Codex_rollout parse_rollout_file_name +
   reject_unknown_history_mode + subdir constants,
   Codex_rollout_filesystem rollout_image_reference_slots,
   Codex_state_db guardian preview/source + user_
   message_preview + delivered_prompt_preview,
   Codex_ids Thread_id validation. ococ has no codex
   thread listing; no dune dependency on the ococ
   library. Constants verbatim (copy-first). *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Db = Codex_state_db
module Ids = Codex_ids

let max_scan_files = 10000
let head_record_limit = 10
let user_event_scan_limit = 200

let str_field j key = Option.value (J.opt_string j key) ~default:""

(* ---------- timestamps (OffsetDateTime modelled) ---------- *)

type timestamp = { ts_secs : int64; ts_nanos : int }

let timestamp_epoch = { ts_secs = 0L; ts_nanos = 0 }

let compare_timestamp a b =
  match Int64.compare a.ts_secs b.ts_secs with
  | 0 -> compare a.ts_nanos b.ts_nanos
  | c -> c

(* days-from-civil (Howard Hinnant), proleptic Gregorian *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = if y >= 0 then y else y - 399 in
  let era = era / 400 in
  let yoe = y - era * 400 in
  let mp = (m + 9) mod 12 in
  let doy = (153 * mp + 2) / 5 + d - 1 in
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy in
  era * 146097 + doe - 719468

let civil_from_days z =
  let z = z + 719468 in
  let era = if z >= 0 then z else z - 146096 in
  let era = era / 146097 in
  let doe = z - era * 146097 in
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 in
  let y = yoe + era * 400 in
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100) in
  let mp = (5 * doy + 2) / 153 in
  let d = doy - (153 * mp + 2) / 5 + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  ((if m <= 2 then y + 1 else y), m, d)

let int_sub s off len =
  if off + len > String.length s then None
  else
    let rec go i acc =
      if i = off + len then Some acc
      else if s.[i] >= '0' && s.[i] <= '9' then
        go (i + 1) (acc * 10 + (Char.code s.[i] - Char.code '0'))
      else None
    in
    go off 0

let valid_civil_datetime y mo d h mi sec =
  let leap = y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0) in
  let month_days =
    match mo with
    | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
    | 4 | 6 | 9 | 11 -> 30
    | 2 -> if leap then 29 else 28
    | _ -> 0
  in
  mo >= 1 && mo <= 12 && d >= 1 && d <= month_days && h <= 23 && mi <= 59
  && sec <= 59

(* RFC3339: YYYY-MM-DDTHH:MM:SS[.frac](Z|+HH:MM|-HH:MM);
   returns the instant and the stored offset (time crate
   OffsetDateTime keeps it; Cursor serialize renders it). *)
let parse_rfc3339_with_offset s =
  let len = String.length s in
  if len < 20 then None
  else
    match
      ( int_sub s 0 4, int_sub s 5 2, int_sub s 8 2, int_sub s 11 2,
        int_sub s 14 2, int_sub s 17 2 )
    with
    | Some y, Some mo, Some d, Some h, Some mi, Some sec
      when s.[4] = '-' && s.[7] = '-' && (s.[10] = 'T' || s.[10] = 't')
           && s.[13] = ':' && s.[16] = ':'
           && valid_civil_datetime y mo d h mi sec ->
        let idx = ref 19 in
        let nanos = ref 0 in
        (if !idx < len && s.[!idx] = '.' then begin
           incr idx;
           let digits = ref 0 in
           while
             !idx < len && s.[!idx] >= '0' && s.[!idx] <= '9'
           do
             if !digits < 9 then begin
               nanos :=
                 (!nanos * 10) + (Char.code s.[!idx] - Char.code '0');
               incr digits
             end;
             incr idx
           done;
           while !digits < 9 do
             nanos := !nanos * 10;
             incr digits
           done
         end);
        let offset_secs =
          if !idx < len && (s.[!idx] = 'Z' || s.[!idx] = 'z') then
            Some 0
          else if
            !idx + 6 = len && (s.[!idx] = '+' || s.[!idx] = '-')
            && s.[!idx + 3] = ':'
          then
            match (int_sub s (!idx + 1) 2, int_sub s (!idx + 4) 2) with
            | Some oh, Some om when oh <= 23 && om <= 59 ->
                let v = (oh * 3600) + (om * 60) in
                Some (if s.[!idx] = '-' then -v else v)
            | _ -> None
          else None
        in
        Option.map
          (fun offset ->
            let days = days_from_civil y mo d in
            let secs =
              Int64.of_int
                ((days * 86400) + (h * 3600) + (mi * 60) + sec - offset)
            in
            ({ ts_secs = secs; ts_nanos = !nanos }, offset))
          offset_secs
    | _ -> None

let parse_rfc3339 s =
  Option.map fst (parse_rfc3339_with_offset s)

(* Legacy cursor/filename format: [year]-[month]-[day]T[hour]-[minute]-[second], UTC *)
let parse_legacy_timestamp s =
  if String.length s <> 19 then None
  else
    match
      ( int_sub s 0 4, int_sub s 5 2, int_sub s 8 2, int_sub s 11 2,
        int_sub s 14 2, int_sub s 17 2 )
    with
    | Some y, Some mo, Some d, Some h, Some mi, Some sec
      when s.[4] = '-' && s.[7] = '-' && s.[10] = 'T' && s.[13] = '-'
           && s.[16] = '-' && valid_civil_datetime y mo d h mi sec ->
        let days = days_from_civil y mo d in
        Some
          { ts_secs =
              Int64.of_int
                ((days * 86400) + (h * 3600) + (mi * 60) + sec);
            ts_nanos = 0 }
    | _ -> None

(* time crate Rfc3339 formatting: fractional digits in
   groups of 3, omitted when zero; zero offset rendered Z,
   otherwise the stored +-HH:MM offset. *)
let format_rfc3339_with_offset ts offset_secs =
  let secs = Int64.to_int ts.ts_secs + offset_secs in
  let days = if secs >= 0 then secs / 86400 else -((-secs + 86399) / 86400) in
  let rem = secs - (days * 86400) in
  let y, mo, d = civil_from_days days in
  let frac =
    if ts.ts_nanos = 0 then ""
    else if ts.ts_nanos mod 1_000_000 = 0 then
      Printf.sprintf ".%03d" (ts.ts_nanos / 1_000_000)
    else if ts.ts_nanos mod 1_000 = 0 then
      Printf.sprintf ".%06d" (ts.ts_nanos / 1_000)
    else Printf.sprintf ".%09d" ts.ts_nanos
  in
  let offset_text =
    if offset_secs = 0 then "Z"
    else
      let sign = if offset_secs < 0 then '-' else '+' in
      let magnitude = abs offset_secs in
      Printf.sprintf "%c%02d:%02d" sign (magnitude / 3600)
        (magnitude mod 3600 / 60)
  in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d%s%s" y mo d
    (rem / 3600) (rem mod 3600 / 60) (rem mod 60) frac offset_text

let format_rfc3339 ts = format_rfc3339_with_offset ts 0

let truncate_to_millis ts =
  { ts with ts_nanos = ts.ts_nanos / 1_000_000 * 1_000_000 }

(* ---------- Cursor / AnchorState ---------- *)

type thread_sort_key = Created_at | Updated_at | Recency_at
type sort_direction = Asc | Desc
type thread_list_layout = Nested_by_date | Flat

type cursor = {
  cursor_ts : timestamp;
  cursor_offset_secs : int;
  cursor_id : string option;
}

let cursor_with_thread_id ts id =
  { cursor_ts = ts; cursor_offset_secs = 0; cursor_id = Some id }

(* parse_cursor: rsplit_once('|') -- the id is the LAST
   segment; ThreadId parse failure fails the whole token;
   timestamp tries RFC3339 then the legacy format. *)
let parse_cursor token =
  let timestamp_str, id =
    match String.rindex_opt token '|' with
    | Some i ->
        let id_str =
          String.sub token (i + 1) (String.length token - i - 1)
        in
        (match Ids.Thread_id.from_string id_str with
         | Ok id -> (String.sub token 0 i, Some id)
         | Error _ -> (token, None))
    | None -> (token, None)
  in
  (* upstream: id parse error returns None overall *)
  let id_ok =
    match String.rindex_opt token '|' with
    | None -> true
    | Some _ -> id <> None
  in
  if not id_ok then None
  else
    match
      match parse_rfc3339_with_offset timestamp_str with
      | Some _ as v -> v
      | None ->
          Option.map
            (fun ts -> (ts, 0))
            (parse_legacy_timestamp timestamp_str)
    with
    | None -> None
    | Some (ts, offset_secs) ->
        Some
          { cursor_ts = ts; cursor_offset_secs = offset_secs;
            cursor_id = id }

(* Cursor Serialize: "{rfc3339}|{id}" or bare timestamp *)
let cursor_to_string c =
  let ts = format_rfc3339_with_offset c.cursor_ts c.cursor_offset_secs in
  match c.cursor_id with Some id -> ts ^ "|" ^ id | None -> ts

let cursor_of_json = function
  | J.String s -> parse_cursor s
  | _ -> None

(* From<state::Anchor>: nanos -> timestamp, epoch on overflow *)
let cursor_of_anchor nanos id =
  let secs = Int64.div nanos 1_000_000_000L in
  let rem = Int64.rem nanos 1_000_000_000L in
  let ts =
    if secs > 253402300799L || secs < -62167219200L then
      timestamp_epoch
    else { ts_secs = secs; ts_nanos = Int64.to_int rem }
  in
  { cursor_ts = ts; cursor_offset_secs = 0; cursor_id = id }

(* AnchorState::should_skip: descending scan; skip until
   strictly past the anchor (ts,id); a legacy cursor
   without id skips every file AT its timestamp. *)
type anchor_state = {
  anchor_ts : timestamp;
  anchor_id : string option;
  mutable anchor_passed : bool;
}

let anchor_state_new = function
  | Some c ->
      { anchor_ts = c.cursor_ts;
        anchor_id = c.cursor_id;
        anchor_passed = false }
  | None ->
      { anchor_ts = timestamp_epoch;
        anchor_id = None;
        anchor_passed = true }

let anchor_should_skip state ts id =
  if state.anchor_passed then false
  else if
    compare_timestamp ts state.anchor_ts < 0
    || (compare_timestamp ts state.anchor_ts = 0
        && match state.anchor_id with
           | Some anchor -> String.compare id anchor < 0
           | None -> false)
  then begin
    state.anchor_passed <- true;
    false
  end
  else true

(* ---------- ThreadItem summary ---------- *)

type thread_item = {
  ti_originator : string option;
  ti_path : string;
  ti_thread_id : string option;
  ti_first_user_message : string option;
  ti_preview : string option;
  ti_section : J.t option;
  ti_project_id : string option;
  ti_daybreak_enabled : bool option;
  ti_cwd : string option;
  ti_git_branch : string option;
  ti_git_sha : string option;
  ti_git_origin_url : string option;
  ti_source : J.t option;
  ti_history_mode : string;
  ti_attached_to_thread_id : string option;
  ti_parent_thread_id : string option;
  ti_agent_nickname : string option;
  ti_agent_role : string option;
  ti_model_provider : string option;
  ti_model : string option;
  ti_reasoning_effort : string option;
  ti_cli_version : string option;
  ti_created_at : string option;
  ti_updated_at : string option;
  ti_recency_at : string option;
}

type threads_page = {
  page_items : thread_item list;
  page_next_cursor : cursor option;
  page_num_scanned_files : int;
  page_reached_scan_cap : bool;
}

let threads_page_empty =
  { page_items = [];
    page_next_cursor = None;
    page_num_scanned_files = 0;
    page_reached_scan_cap = false }

(* parse_timestamp_uuid_from_filename *)
let parse_timestamp_uuid_from_filename name =
  match R.parse_rollout_file_name name with
  | None -> None
  | Some f -> (
      match parse_legacy_timestamp f.R.timestamp with
      | None -> None
      | Some ts -> Some (ts, f.R.thread_id))

let filesystem_sort_key item sort_key =
  match
    parse_timestamp_uuid_from_filename (Filename.basename item.ti_path)
  with
  | None -> None
  | Some (created_at, id) ->
      let timestamp =
        match sort_key with
        | Created_at -> Some created_at
        | Updated_at -> (
            match
              match item.ti_updated_at with
              | Some _ as v -> v
              | None -> item.ti_created_at
            with
            | None -> None
            | Some s -> parse_rfc3339 s)
        | Recency_at -> (
            match
              match item.ti_recency_at with
              | Some _ as v -> v
              | None -> (
                  match item.ti_updated_at with
                  | Some _ as v -> v
                  | None -> item.ti_created_at)
            with
            | None -> None
            | Some s -> parse_rfc3339 s)
      in
      Option.map (fun ts -> (ts, id)) timestamp

let filesystem_cursor item sort_key =
  Option.map
    (fun (ts, id) -> cursor_with_thread_id ts id)
    (filesystem_sort_key item sort_key)

(* ---------- filters ---------- *)

type provider_matcher = {
  pm_filters : string list;
  pm_matches_default_provider : bool;
}

let provider_matcher_new filters default_provider =
  if filters = [] then None
  else
    Some
      { pm_filters = filters;
        pm_matches_default_provider =
          List.mem default_provider filters }

let provider_matcher_matches matcher session_provider =
  match session_provider with
  | Some provider -> List.mem provider matcher.pm_filters
  | None -> matcher.pm_matches_default_provider

(* paths_match_after_normalization (utils/path-utils):
   identical spellings match; otherwise both paths are
   canonicalized (symlinks resolved) and compared, and
   if either cannot be canonicalized the fallback is
   Path equality (component-wise: repeated separators
   and interior . dropped, .. kept). Fix round 9: the
   previous lexical normalization resolved .. without
   the filesystem and missed symlink equality. *)
let path_components_for_equality p =
  let absolute = String.length p > 0 && p.[0] = '/' in
  let parts = String.split_on_char '/' p in
  let rec go first acc = function
    | [] -> List.rev acc
    | "" :: rest -> go first acc rest
    | "." :: rest ->
        if first && not absolute then go false ("." :: acc) rest
        else go false acc rest
    | part :: rest -> go false (part :: acc) rest
  in
  (absolute, go true [] parts)

let paths_match_after_normalization a b =
  if a = b then true
  else
    match (Unix.realpath a, Unix.realpath b) with
    | exception Unix.Unix_error _ ->
        path_components_for_equality a
        = path_components_for_equality b
    | left, right -> left = right

(* matches_cwd_filters: exact-match shortcut only when
   more than one filter (saves resolving earlier roots). *)
let matches_cwd_filters cwd filters =
  if List.length filters > 1 && List.mem cwd filters then true
  else
    List.exists
      (fun root -> paths_match_after_normalization cwd root)
      filters

type summary_filters = {
  sf_allowed_sources : J.t list;
  sf_provider_matcher : provider_matcher option;
  sf_cwd_filters : string list option;
  sf_include_attached_threads : bool;
}

(* ---------- head summary ---------- *)

type head_tail_summary = {
  mutable hs_originator : string option;
  mutable hs_saw_session_meta : bool;
  mutable hs_has_fork_history : bool;
  mutable hs_attached_to_thread_id : string option;
  mutable hs_thread_id : string option;
  mutable hs_first_user_message : string option;
  mutable hs_preview : string option;
  mutable hs_cwd : string option;
  mutable hs_git_branch : string option;
  mutable hs_git_sha : string option;
  mutable hs_git_origin_url : string option;
  mutable hs_source : J.t option;
  mutable hs_history_mode : string;
  mutable hs_parent_thread_id : string option;
  mutable hs_agent_nickname : string option;
  mutable hs_agent_role : string option;
  mutable hs_model_provider : string option;
  mutable hs_cli_version : string option;
  mutable hs_created_at : string option;
  mutable hs_updated_at : string option;
}

let head_tail_summary_default () =
  { hs_originator = None;
    hs_saw_session_meta = false;
    hs_has_fork_history = false;
    hs_attached_to_thread_id = None;
    hs_thread_id = None;
    hs_first_user_message = None;
    hs_preview = None;
    hs_cwd = None;
    hs_git_branch = None;
    hs_git_sha = None;
    hs_git_origin_url = None;
    hs_source = None;
    hs_history_mode = "legacy";
    hs_parent_thread_id = None;
    hs_agent_nickname = None;
    hs_agent_role = None;
    hs_model_provider = None;
    hs_cli_version = None;
    hs_created_at = None;
    hs_updated_at = None }

let summary_filters_matches filters summary =
  (filters.sf_include_attached_threads
   || summary.hs_attached_to_thread_id = None)
  && (filters.sf_allowed_sources = []
      || match summary.hs_source with
         | Some source -> List.mem source filters.sf_allowed_sources
         | None -> false)
  && (match filters.sf_provider_matcher with
      | None -> true
      | Some matcher ->
          provider_matcher_matches matcher summary.hs_model_provider)
  && match filters.sf_cwd_filters with
     | None -> true
     | Some cwd_filters -> (
         match summary.hs_cwd with
         | Some cwd -> matches_cwd_filters cwd cwd_filters
         | None -> false)

let source_is_non_root_agent source =
  match J.find "subagent" source with Some _ -> true | None -> false

let source_is_guardian_review source =
  Db.is_guardian_review_source (J.to_string source)

(* Persisted events may carry a numeric inner tag; 20 is
   user_message (list.rs head-summary decode). *)
let event_type_name event =
  match J.opt_string event "type" with
  | Some _ as name -> name
  | None -> (
      match J.find "type" event with
      | Some value -> (
          match J.as_int64 value with
          | Some 20L -> Some "user_message"
          | _ -> None)
      | None -> None)

(* event_msg_preview *)
let event_msg_preview event =
  match event_type_name event with
  | Some "user_message" -> Db.user_message_preview event
  | Some "item_completed" -> (
      let item =
        Option.value (J.find "item" event) ~default:(J.Object [])
      in
      match J.opt_string item "type" with
      | Some "UserMessage" ->
          (* as_legacy_user_message_event: flatten text parts *)
          let message =
            J.array_or item "content"
            |> List.filter_map (fun part ->
                   match J.opt_string part "type" with
                   | Some "text" -> J.opt_string part "text"
                   | _ -> None)
            |> String.concat ""
          in
          let parts kind =
            J.some
              (J.Array
                 (List.filter
                    (fun part -> J.opt_string part "type" = Some kind)
                    (J.array_or item "content")))
          in
          Db.user_message_preview
            (J.obj
               [ ("message", J.some (J.String message));
                 ("images", parts "image");
                 ("local_images", parts "localImage");
                 ("audio", parts "audio");
                 ("local_audio", parts "localAudio") ])
      | Some "FunctionCallOutput" ->
          Db.delivered_prompt_preview_of_output item
      | _ -> None)
  | Some "thread_goal_updated" -> (
      let goal =
        Option.value (J.find "goal" event) ~default:(J.Object [])
      in
      let objective = J.rust_trim (str_field goal "objective") in
      if objective = "" then None else Some objective)
  | _ -> None

let contains_substring haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    i + ln <= lh
    && (String.sub haystack i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* read_head_summary over decoded lines. Returns
   Error msg for the unknown-history-mode hard error,
   Ok None when filters reject the first session meta. *)
let read_head_summary lines filters =
  let summary = head_tail_summary_default () in
  let lines_scanned = ref 0 in
  let rest = ref lines in
  let outcome = ref (Ok (Some summary)) in
  let stop = ref false in
  while
    (not !stop)
    && (!lines_scanned < head_record_limit
        || (summary.hs_saw_session_meta
            && (summary.hs_preview = None
                || summary.hs_first_user_message = None)
            && !lines_scanned
               < head_record_limit + user_event_scan_limit))
  do
    match !rest with
    | [] -> stop := true
    | line :: tail ->
        rest := tail;
        let trimmed = String.trim line in
        if trimmed <> "" then begin
          incr lines_scanned;
          (* After the first session header, only events can
             change the summary; either marker forces decode. *)
          let skip =
            summary.hs_saw_session_meta
            && not
                 (contains_substring trimmed "\"event_msg\""
                  || contains_substring trimmed "\\u")
          in
          if not skip then
            match J.of_string_result trimmed with
            | Error _ -> ()
            | Ok value -> (
                (* parse_rollout_line failure path: unknown
                   history mode before first meta is fatal *)
                let mode_check =
                  if summary.hs_saw_session_meta then Ok ()
                  else R.reject_unknown_history_mode value
                in
                match mode_check with
                | Error e ->
                    outcome := Error e;
                    stop := true
                | Ok () -> (
                    match J.opt_string value "type" with
                    | Some "session_meta" ->
                        if not summary.hs_saw_session_meta then begin
                          let payload =
                            Option.value (J.find "payload" value)
                              ~default:(J.Object [])
                          in
                          let originator =
                            str_field payload "originator"
                          in
                          summary.hs_originator <-
                            (if originator = "" then None
                             else Some originator);
                          summary.hs_source <-
                            J.find "source" payload;
                          summary.hs_attached_to_thread_id <-
                            (match
                               ( J.opt_string payload "forked_from_id",
                                 J.find "attached_thread" payload )
                             with
                             | Some id, Some (J.Bool true) -> Some id
                             | _ -> None);
                          summary.hs_has_fork_history <-
                            J.opt_string payload "forked_from_id"
                            <> None
                            && (match J.find "history_base" payload with
                                | Some base ->
                                    J.int64_or base
                                      "end_ordinal_exclusive" 0L
                                    > 0L
                                | None -> false)
                            && not
                                 (source_is_non_root_agent
                                    (Option.value
                                       (J.find "source" payload)
                                       ~default:J.Null));
                          summary.hs_history_mode <-
                            Option.value
                              (J.opt_string payload "history_mode")
                              ~default:"legacy";
                          summary.hs_parent_thread_id <-
                            J.opt_string payload "parent_thread_id";
                          summary.hs_agent_nickname <-
                            J.opt_string payload "agent_nickname";
                          summary.hs_agent_role <-
                            J.opt_string payload "agent_role";
                          summary.hs_model_provider <-
                            J.opt_string payload "model_provider";
                          summary.hs_thread_id <-
                            J.opt_string payload "id";
                          summary.hs_cwd <-
                            J.opt_string payload "cwd";
                          let git =
                            Option.value (J.find "git" payload)
                              ~default:(J.Object [])
                          in
                          summary.hs_git_branch <-
                            J.opt_string git "branch";
                          summary.hs_git_sha <-
                            J.opt_string git "commit_hash";
                          summary.hs_git_origin_url <-
                            J.opt_string git "repository_url";
                          summary.hs_cli_version <-
                            J.opt_string payload "cli_version";
                          summary.hs_created_at <-
                            J.opt_string payload "timestamp";
                          summary.hs_saw_session_meta <- true;
                          if not (summary_filters_matches filters summary)
                          then begin
                            outcome := Ok None;
                            stop := true
                          end
                          else if
                            source_is_guardian_review
                              (Option.value summary.hs_source
                                 ~default:J.Null)
                          then begin
                            summary.hs_preview <-
                              Some Db.guardian_thread_preview;
                            stop := true
                          end
                        end
                    | Some ("response_item" | "inter_agent_communication") ->
                        if summary.hs_created_at = None then
                          summary.hs_created_at <-
                            J.opt_string value "timestamp"
                    | Some "event_msg" -> (
                        let event =
                          Option.value (J.find "payload" value)
                            ~default:(J.Object [])
                        in
                        match event_msg_preview event with
                        | None -> ()
                        | Some preview ->
                            let is_user_message =
                              match event_type_name event with
                              | Some "user_message" -> true
                              | Some "item_completed" ->
                                  let item =
                                    Option.value
                                      (J.find "item" event)
                                      ~default:(J.Object [])
                                  in
                                  J.opt_string item "type"
                                  = Some "UserMessage"
                              | _ -> false
                            in
                            if summary.hs_preview = None then
                              summary.hs_preview <- Some preview;
                            if
                              is_user_message
                              && summary.hs_first_user_message = None
                            then
                              summary.hs_first_user_message <-
                                Some preview)
                    | _ -> ()))
        end;
        if
          summary.hs_saw_session_meta
          && summary.hs_preview <> None
          && summary.hs_first_user_message <> None
        then stop := true
  done;
  !outcome

type preview_filter = Require_preview | Include_empty

(* build_thread_item gate + field projection *)
let build_thread_item path summary updated_at preview_filter =
  match summary with
  | None -> None
  | Some summary ->
      if
        summary.hs_saw_session_meta
        && (preview_filter = Include_empty
            || summary.hs_preview <> None
            || summary.hs_has_fork_history
            || summary.hs_attached_to_thread_id <> None)
      then
        let summary_updated_at =
          match summary.hs_updated_at with
          | Some _ as v -> v
          | None -> (
              match updated_at with
              | Some _ as v -> v
              | None -> summary.hs_created_at)
        in
        Some
          { ti_originator = summary.hs_originator;
            ti_path = path;
            ti_thread_id = summary.hs_thread_id;
            ti_attached_to_thread_id =
              summary.hs_attached_to_thread_id;
            ti_first_user_message = summary.hs_first_user_message;
            ti_preview = summary.hs_preview;
            ti_section = None;
            ti_project_id = None;
            ti_daybreak_enabled = None;
            ti_cwd = summary.hs_cwd;
            ti_git_branch = summary.hs_git_branch;
            ti_git_sha = summary.hs_git_sha;
            ti_git_origin_url = summary.hs_git_origin_url;
            ti_source = summary.hs_source;
            ti_history_mode = summary.hs_history_mode;
            ti_parent_thread_id = summary.hs_parent_thread_id;
            ti_agent_nickname = summary.hs_agent_nickname;
            ti_agent_role = summary.hs_agent_role;
            ti_model_provider = summary.hs_model_provider;
            ti_model = None;
            ti_reasoning_effort = None;
            ti_cli_version = summary.hs_cli_version;
            ti_created_at = summary.hs_created_at;
            ti_recency_at = summary_updated_at;
            ti_updated_at = summary_updated_at }
      else None

(* read_head_for_summary projection: first HEAD_RECORD_LIMIT
   records; session_meta/response_item/inter-agent payloads
   only. Note: empty lines do not consume the budget. *)
let read_head_for_summary lines =
  let head = ref [] in
  let rest = ref lines in
  while List.length !head < head_record_limit && !rest <> [] do
    match !rest with
    | [] -> ()
    | line :: tail ->
        rest := tail;
        let trimmed = String.trim line in
        if trimmed <> "" then
          match J.of_string_result trimmed with
          | Error _ -> ()
          | Ok value -> (
              match J.opt_string value "type" with
              | Some ("session_meta" | "response_item") ->
                  head :=
                    Option.value (J.find "payload" value)
                      ~default:J.Null
                    :: !head
              | Some "inter_agent_communication" ->
                  (* to_model_input_item modelled as payload *)
                  head :=
                    Option.value (J.find "payload" value)
                      ~default:J.Null
                    :: !head
              | _ -> ())
  done;
  List.rev !head

(* ---------- session meta head reading ---------- *)

type metadata_read_error = {
  mre_reason : string;
  mre_message : string;
}

let metadata_read_error_debug e =
  Printf.sprintf "MetadataReadError { reason: %S, .. }" e.mre_reason

let missing_session_meta path =
  { mre_reason = "missing_metadata";
    mre_message = Printf.sprintf "rollout at %s is empty" path }

(* session_meta_from_head_line *)
let session_meta_from_head_line path line =
  match J.of_string_result (String.trim line) with
  | Error _ -> Ok None
  | Ok value -> (
      match R.reject_unknown_history_mode value with
      | Error e ->
          Error { mre_reason = "invalid_history_mode"; mre_message = e }
      | Ok () -> (
          match J.opt_string value "type" with
          | Some "session_meta" ->
              Ok
                (Some
                   (Option.value (J.find "payload" value)
                      ~default:(J.Object [])))
          | Some ("response_item" | "inter_agent_communication") ->
              Error
                { mre_reason = "response_before_metadata";
                  mre_message =
                    Printf.sprintf
                      "rollout at %s does not start with session metadata"
                      path }
          | _ ->
              if Fs.rollout_image_reference_slots value <> [] then
                Error
                  { mre_reason = "response_before_metadata";
                    mre_message =
                      Printf.sprintf
                        "rollout at %s does not start with session metadata"
                        path }
              else Ok None))

let read_session_meta_from_lines path lines =
  let rec go = function
    | [] -> Error (missing_session_meta path)
    | line :: rest -> (
        match session_meta_from_head_line path line with
        | Ok (Some header) -> Ok header
        | Ok None -> go rest
        | Error e -> Error e)
  in
  go lines

(* read_session_meta_from_bytes: split on \n; invalid UTF-8
   in any examined line is InvalidData (modelled check). *)
let valid_utf8 s =
  let len = String.length s in
  let rec go i =
    if i >= len then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else
        let need =
          if c >= 0xf0 then 3 else if c >= 0xe0 then 2 else 1
        in
        if i + need >= len then false
        else
          let rec cont j =
            j > need
            || (Char.code s.[i + j] land 0xc0 = 0x80 && cont (j + 1))
          in
          cont 1 && go (i + need + 1)
  in
  go 0

let read_session_meta_from_bytes path bytes =
  let lines = String.split_on_char '\n' bytes in
  let rec go = function
    | [] -> Error (missing_session_meta path)
    | line :: rest ->
        if not (valid_utf8 line) then
          Error
            { mre_reason = "invalid_data";
              mre_message = "stream did not contain valid UTF-8" }
        else
          match session_meta_from_head_line path line with
          | Ok (Some header) -> Ok header
          | Ok None -> go rest
          | Error e -> Error e
  in
  go lines

(* ---------- traverse pagination core ---------- *)

(* One candidate file in scan order. [build] is the injected
   build_thread_item (None = filtered out). *)
type rollout_candidate = {
  cand_ts : timestamp;
  cand_id : string;
  cand_path : string;
  cand_updated_at : timestamp option;
}

(* Shared loop of the four traverse_* fns: anchor skip,
   page-full break sets more_matches, scan cap forces
   more_matches when items non-empty, next cursor from
   the last item's filesystem_cursor. [created_visitor]
   additionally breaks on scan-cap+full-page before the
   anchor check (FilesByCreatedAtVisitor). *)
let traverse_page ~page_size ~anchor ~sort_key ~scanned_files
    ~created_visitor candidates build =
  let anchor_state = anchor_state_new anchor in
  let items = ref [] in
  let more_matches = ref false in
  let stop = ref false in
  let scanned = ref 0 in
  List.iter
    (fun cand ->
      if not !stop then begin
        incr scanned;
        if
          created_visitor
          && !scanned >= max_scan_files
          && List.length !items >= page_size
        then begin
          more_matches := true;
          stop := true
        end
        else if anchor_should_skip anchor_state cand.cand_ts cand.cand_id
        then ()
        else if List.length !items = page_size then begin
          more_matches := true;
          stop := true
        end
        else
          match build cand with
          | Some item -> items := item :: !items
          | None -> ()
      end)
    candidates;
  let items = List.rev !items in
  let reached_scan_cap = scanned_files >= max_scan_files in
  if reached_scan_cap && items <> [] then more_matches := true;
  let next_cursor =
    if !more_matches then
      match List.rev items with
      | last :: _ -> filesystem_cursor last sort_key
      | [] -> None
    else None
  in
  { page_items = items;
    page_next_cursor = next_cursor;
    page_num_scanned_files = scanned_files;
    page_reached_scan_cap = reached_scan_cap }

(* updated/recency candidates sort: (Reverse(ts), Reverse(id)),
   missing mtime = epoch *)
let sort_candidates_by_updated candidates =
  List.sort
    (fun a b ->
      let ts_a =
        Option.value a.cand_updated_at ~default:timestamp_epoch
      in
      let ts_b =
        Option.value b.cand_updated_at ~default:timestamp_epoch
      in
      match compare_timestamp ts_b ts_a with
      | 0 -> String.compare b.cand_id a.cand_id
      | c -> c)
    candidates

type thread_list_config = {
  tlc_allowed_sources : J.t list;
  tlc_model_providers : string list option;
  tlc_cwd_filters : string list option;
  tlc_default_provider : string;
  tlc_layout : thread_list_layout;
  tlc_include_attached_threads : bool;
}

let summary_filters_of_config config =
  { sf_allowed_sources = config.tlc_allowed_sources;
    sf_provider_matcher =
      Option.bind config.tlc_model_providers (fun providers ->
          provider_matcher_new providers config.tlc_default_provider);
    sf_cwd_filters = config.tlc_cwd_filters;
    sf_include_attached_threads = config.tlc_include_attached_threads }

(* get_threads: sessions subdir, nested layout, attached
   excluded. get_threads_in_root: missing root = empty page. *)
let get_threads_config allowed_sources model_providers cwd_filters
    default_provider =
  { tlc_allowed_sources = allowed_sources;
    tlc_model_providers = model_providers;
    tlc_cwd_filters = cwd_filters;
    tlc_default_provider = default_provider;
    tlc_layout = Nested_by_date;
    tlc_include_attached_threads = false }

(* ---------- find_* selection logic ---------- *)

(* find_thread_path_by_id_from_filenames: newest by
   (filename timestamp, rollout-id UUID) *)
let newest_thread_path candidates target_thread_id =
  let best = ref None in
  List.iter
    (fun path ->
      match
        R.parse_rollout_file_name (Filename.basename path)
      with
      | Some f when f.R.thread_id = target_thread_id -> (
          match parse_legacy_timestamp f.R.timestamp with
          | None -> ()
          | Some ts ->
              let candidate = (ts, f.R.rollout_id, path) in
              (match !best with
               | None -> best := Some candidate
               | Some (bts, bid, _) ->
                   if
                     compare_timestamp ts bts > 0
                     || (compare_timestamp ts bts = 0
                         && String.compare f.R.rollout_id bid > 0)
                   then best := Some candidate))
      | _ -> ())
    candidates;
  Option.map (fun (_, _, path) -> path) !best

(* DB-lookup decision flow of find_thread_path_by_id_str_
   in_subdir, effects injected:
   - invalid UUID -> None immediately
   - verified DB path (meta id matches) -> it
   - unverified DB path is kept as last resort
   - filename match wins over file-search match
   - filename scan error surfaces only when search
     also finds nothing
   Returns (path, fallback_reason_to_record). *)
type db_lookup_result =
  | Db_unavailable
  | Db_missing_row
  | Db_error
  | Db_stale_path
  | Db_mismatched_path
  | Db_unverified_path of string
  | Db_verified_path of string

let find_thread_path_decision id_str db_result filename_match
    filename_scan_error search_match =
  match Ids.Thread_id.from_string id_str with
  | Error _ -> (None, None)
  | Ok _ -> (
      match db_result with
      | Db_verified_path path -> (Some path, None)
      | _ ->
          let unverified, fallback_reason =
            match db_result with
            | Db_unavailable -> (None, Some "db_unavailable")
            | Db_missing_row -> (None, Some "missing_row")
            | Db_error -> (None, Some "db_error")
            | Db_stale_path -> (None, Some "stale_path")
            | Db_mismatched_path -> (None, Some "mismatch")
            | Db_unverified_path path -> (Some path, None)
            | Db_verified_path _ -> (None, None)
          in
          let found =
            match filename_match with
            | Some _ as v -> v
            | None -> search_match
          in
          match found with
          | Some path -> (Some path, fallback_reason)
          | None -> (
              match filename_scan_error with
              | Some _ when filename_match = None ->
                  (* caller re-raises the scan error *)
                  (None, Some "filename_scan_error")
              | _ -> (unverified, fallback_reason)))

let archived_only_of_subdir subdir =
  if subdir = R.sessions_subdir then Some false
  else if subdir = R.archived_sessions_subdir then Some true
  else None

(* find_rollout_paths_by_rollout_ids: first match wins,
   active before archived, stop when all found; a read
   error stops scanning keeping earlier matches. *)
let find_rollout_paths_by_rollout_ids rollout_ids active_candidates
    archived_candidates =
  let wanted = List.sort_uniq String.compare rollout_ids in
  let paths = ref [] in
  let scan candidates =
    List.iter
      (fun path ->
        if List.length !paths < List.length wanted then
          match
            R.parse_rollout_file_name (Filename.basename path)
          with
          | Some f
            when List.mem f.R.rollout_id wanted
                 && not (List.mem_assoc f.R.rollout_id !paths) ->
              paths := (f.R.rollout_id, path) :: !paths
          | _ -> ())
      candidates
  in
  scan active_candidates;
  if List.length !paths < List.length wanted then
    scan archived_candidates;
  List.rev !paths

(* prefetch_sibling_rollout_paths gates *)
let prefetch_sibling_gate child_path first_ancestor_id sibling_ids
    child_in_active_root =
  match
    R.parse_rollout_file_name (Filename.basename child_path)
  with
  | None -> false
  | Some child ->
      child.R.thread_id <> child.R.rollout_id
      && first_ancestor_id <> child.R.thread_id
      && child_in_active_root
      && List.length sibling_ids >= 2
      && List.mem first_ancestor_id sibling_ids

(* rollout_date_parts: strip "rollout-", first 10 chars
   YYYY-MM-DD split without validation (upstream get()
   slicing only fails on short/non-boundary input). *)
let rollout_date_parts file_name =
  let prefix = "rollout-" in
  if
    String.length file_name < String.length prefix + 10
    || String.sub file_name 0 (String.length prefix) <> prefix
  then None
  else
    let date = String.sub file_name (String.length prefix) 10 in
    Some
      ( String.sub date 0 4,
        String.sub date 5 2,
        String.sub date 8 2 )
