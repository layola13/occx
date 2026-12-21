(* axonhub plugin shared core: request statistics and request
   detail over the host's own session store, modelled on
   looplj/axonhub's dashboard/analytics (overview KPI, requests
   and tokens by channel/model/api-key, daily series, TTFT and
   tokens-per-second throughput, request list + detail).

   Mapping onto opencode data (read-only, nothing is written
   back to the host store):
   - request      = one assistant message (one model step)
   - channel      = providerID
   - api key      = credentialID (masked, never the secret)
   - usage log    = message tokens {input,output,reasoning,
                    cache{read,write}} + cost
   - latency      = time.completed - time.created
   - TTFT         = time.firstToken - time.created
   - throughput   = output tokens / (latency - TTFT), as axonhub
   - failed       = message carries an error

   The store is ~/.local/share/opencode/opencode.db (XDG /
   OPENCODE_DB honoured like the host); it is read through the
   system sqlite3 CLI in -readonly mode, the same backend the
   host itself uses. *)

type record = {
  id : string;
  session_id : string;
  session_title : string;
  agent : string;
  provider : string;
  model : string;
  variant : string;
  credential : string;
  created_ms : float;
  first_token_ms : float option;
  completed_ms : float option;
  finish : string;
  error_type : string;
  error_message : string;
  error_status : string;
  retry_attempt : int;
  cost : float;
  tok_in : float;
  tok_out : float;
  tok_reason : float;
  cache_read : float;
  cache_write : float;
  tool_calls : int;
  text_chars : int;
  reasoning_chars : int;
  reasoning_ms : float option;
  tool_details : (string * string * float option) list;
  raw_finish : string;
  snapshot_files : int;
  directory : string;
  project_id : string;
  parent_session : string;
  text_preview : string;
}

let home_dir () = Option.value (Sys.getenv_opt "HOME") ~default:"."

let env_nonempty name =
  match Sys.getenv_opt name with
  | Some value when value <> "" -> Some value
  | _ -> None

let data_dir () =
  let root =
    match env_nonempty "XDG_DATA_HOME" with
    | Some dir -> dir
    | None -> Filename.concat (Filename.concat (home_dir ()) ".local") "share"
  in
  Filename.concat root "opencode"

let config_dir () =
  match env_nonempty "OPENCODE_CONFIG_DIR" with
  | Some dir -> dir
  | None ->
      let root =
        match env_nonempty "XDG_CONFIG_HOME" with
        | Some dir -> dir
        | None -> Filename.concat (home_dir ()) ".config"
      in
      Filename.concat root "opencode"

let db_path () =
  match Sys.getenv_opt "OPENCODE_DB" with
  | Some ":memory:" -> ":memory:"
  | Some name when name <> "" && name.[0] = '/' -> name
  | Some name -> Filename.concat (data_dir ()) name
  | None -> Filename.concat (data_dir ()) "opencode.db"

let sqlite3_path () =
  let candidates =
    (match env_nonempty "OPENCODE_SQLITE3" with
     | Some path -> [ path ]
     | None -> [])
    @ [
        Filename.concat (Filename.dirname Sys.executable_name) "sqlite3";
        "sqlite3";
        "/usr/bin/sqlite3";
        "/usr/local/bin/sqlite3";
      ]
  in
  List.find_opt
    (fun path ->
      if String.contains path '/' then Sys.file_exists path
      else
        match Sys.getenv_opt "PATH" with
        | None -> false
        | Some path_env ->
            String.split_on_char ':' path_env
            |> List.exists (fun dir ->
                   Sys.file_exists (Filename.concat dir path)))
    candidates

let run_capture argv =
  let read_fd, write_fd = Unix.pipe () in
  Unix.set_close_on_exec read_fd;
  let pid =
    Unix.create_process_env argv.(0) argv (Unix.environment ()) Unix.stdin
      write_fd write_fd
  in
  Unix.close write_fd;
  let buffer = Buffer.create 65536 in
  let chunk = Bytes.create 16384 in
  let rec drain () =
    match Unix.read read_fd chunk 0 (Bytes.length chunk) with
    | 0 -> ()
    | count ->
        Buffer.add_subbytes buffer chunk 0 count;
        drain ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> drain ()
  in
  drain ();
  Unix.close read_fd;
  let _, status = Unix.waitpid [] pid in
  (Buffer.contents buffer, status)

let query =
  "SELECT m.id AS id, m.session_id AS session_id, \
   COALESCE(s.title,'') AS title, COALESCE(s.directory,'') AS directory, \
   COALESCE(s.project_id,'') AS project_id, \
   COALESCE(s.parent_id,'') AS parent_id, \
   m.time_created AS created, m.data AS data \
   FROM session_message m \
   LEFT JOIN session_v2 s ON s.id = m.session_id \
   WHERE m.type = 'assistant' ORDER BY m.time_created DESC LIMIT 20000"

let str_field name json =
  match Json.find name json with Some (Json.String s) -> s | _ -> ""

let float_field name json =
  match Json.find name json with
  | Some (Json.Number raw) -> Option.value (float_of_string_opt raw) ~default:0.
  | _ -> 0.

let float_field_opt name json =
  match Json.find name json with
  | Some (Json.Number raw) -> float_of_string_opt raw
  | _ -> None

let record_of_row row =
  let data =
    match Json.parse (str_field "data" row) with
    | Ok json -> json
    | Error _ -> Json.Object []
  in
  let model =
    match Json.find "model" data with Some json -> json | None -> Json.Object []
  in
  let time =
    match Json.find "time" data with Some json -> json | None -> Json.Object []
  in
  let tokens =
    match Json.find "tokens" data with Some json -> json | None -> Json.Object []
  in
  let cache =
    match Json.find "cache" tokens with
    | Some json -> json
    | None -> Json.Object []
  in
  let error =
    match Json.find "error" data with Some json -> json | None -> Json.Object []
  in
  let retry =
    match Json.find "retry" data with Some json -> json | None -> Json.Object []
  in
  let content =
    match Json.find "content" data with
    | Some (Json.Array items) -> items
    | _ -> []
  in
  let tool_calls =
    List.fold_left
      (fun acc item ->
        if str_field "type" item = "tool" then acc + 1 else acc)
      0 content
  in
  let text_chars =
    List.fold_left
      (fun acc item ->
        if str_field "type" item = "text" then
          acc + String.length (str_field "text" item)
        else acc)
      0 content
  in
  let reasoning_chars =
    List.fold_left
      (fun acc item ->
        if str_field "type" item = "reasoning" then
          acc + String.length (str_field "text" item)
        else acc)
      0 content
  in
  let reasoning_ms =
    let durations =
      List.filter_map
        (fun item ->
          if str_field "type" item <> "reasoning" then None
          else
            match Json.find "time" item with
            | Some time -> (
                match
                  (float_field_opt "created" time, float_field_opt "completed" time)
                with
                | Some created, Some completed when completed >= created ->
                    Some (completed -. created)
                | _ -> None)
            | None -> None)
        content
    in
    match durations with
    | [] -> None
    | _ -> Some (List.fold_left ( +. ) 0. durations)
  in
  let tool_details =
    List.filter_map
      (fun item ->
        if str_field "type" item <> "tool" then None
        else
          let state =
            match Json.find "state" item with
            | Some json -> json
            | None -> Json.Object []
          in
          let duration =
            match Json.find "time" item with
            | Some time -> (
                match
                  (float_field_opt "created" time, float_field_opt "completed" time)
                with
                | Some created, Some completed when completed >= created ->
                    Some (completed -. created)
                | _ -> None)
            | None -> None
          in
          Some (str_field "name" item, str_field "status" state, duration))
      content
  in
  let snapshot_files =
    match Json.find "snapshot" data with
    | Some snapshot -> (
        match Json.find "files" snapshot with
        | Some (Json.Array files) -> List.length files
        | _ -> 0)
    | None -> 0
  in
  let text_preview =
    let texts =
      List.filter_map
        (fun item ->
          if str_field "type" item = "text" then Some (str_field "text" item)
          else None)
        content
    in
    String.concat " " texts
  in
  {
    id = str_field "id" row;
    session_id = str_field "session_id" row;
    session_title = str_field "title" row;
    agent = str_field "agent" data;
    provider = str_field "providerID" model;
    model = str_field "id" model;
    variant = str_field "variant" model;
    credential = str_field "credentialID" data;
    created_ms = float_field "created" row;
    first_token_ms = float_field_opt "firstToken" time;
    completed_ms = float_field_opt "completed" time;
    finish = str_field "finish" data;
    error_type = str_field "type" error;
    error_message = str_field "message" error;
    error_status =
      (match Json.find "status" error with
       | Some (Json.Number raw) -> raw
       | Some (Json.String s) -> s
       | _ -> "");
    retry_attempt = int_of_float (float_field "attempt" retry);
    cost = float_field "cost" data;
    tok_in = float_field "input" tokens;
    tok_out = float_field "output" tokens;
    tok_reason = float_field "reasoning" tokens;
    cache_read = float_field "read" cache;
    cache_write = float_field "write" cache;
    tool_calls;
    text_chars;
    reasoning_chars;
    reasoning_ms;
    tool_details;
    raw_finish = str_field "rawFinish" data;
    snapshot_files;
    directory = str_field "directory" row;
    project_id = str_field "project_id" row;
    parent_session = str_field "parent_id" row;
    text_preview;
  }

let load () : (record list, string) result =
  let db = db_path () in
  if db <> ":memory:" && not (Sys.file_exists db) then
    Error ("no session store yet at " ^ db)
  else
    match sqlite3_path () with
    | None -> Error "sqlite3 CLI not found (host dependency)"
    | Some sqlite3 -> (
        try
          let output, status =
            run_capture [| sqlite3; "-readonly"; "-json"; db; query |]
          in
          (* older stores may lack session_v2 columns: retry bare *)
          let output, status =
            match status with
            | Unix.WEXITED 0 -> (output, status)
            | _ ->
                run_capture
                  [|
                    sqlite3;
                    "-readonly";
                    "-json";
                    db;
                    "SELECT id, session_id, '' AS title, '' AS directory, \
                     '' AS project_id, '' AS parent_id, time_created AS \
                     created, data FROM session_message WHERE type = \
                     'assistant' ORDER BY time_created DESC LIMIT 20000";
                  |]
          in
          match status with
          | Unix.WEXITED 0 -> (
              match Json.parse output with
              | Ok (Json.Array rows) -> Ok (List.map record_of_row rows)
              | Ok _ -> Ok []
              | Error _ ->
                  if String.trim output = "" then Ok []
                  else Error "could not parse session store reply")
          | _ ->
              Error
                ("sqlite3 read failed: "
                ^ String.trim (String.sub output 0 (min 200 (String.length output))))
        with exn -> Error ("sqlite3 read failed: " ^ Printexc.to_string exn))

(* ---------- derived metrics ---------- *)

let contains_ci hay needle =
  let hay = String.lowercase_ascii hay in
  let needle = String.lowercase_ascii needle in
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let failed r = r.error_type <> "" || r.error_message <> ""

(* axonhub request status: pending/processing/completed/
   failed/canceled; derived from error + completion here *)
let status r =
  if failed r then
    if
      contains_ci r.error_type "abort" || contains_ci r.error_type "cancel"
      || contains_ci r.finish "abort"
    then "canceled"
    else "failed"
  else if r.completed_ms = None then "processing"
  else "completed"

(* axonhub metric-colour tiers (default cuts): cache hit
   50/80/90/95%, TTFT 3/5/10/20s, throughput 10/20/60/100,
   throughput incl. first token 10/20/40/60 tok/s *)
let tier ~higher_is_better cuts value =
  let tiers =
    if higher_is_better then [| "red"; "yellow"; "neutral"; "blue"; "green" |]
    else [| "green"; "blue"; "neutral"; "yellow"; "red" |]
  in
  let rec go index = function
    | [] -> index
    | cut :: rest ->
        let reached =
          if higher_is_better then value >= cut else value > cut
        in
        if reached then go (index + 1) rest else index
  in
  tiers.(go 0 cuts)
let total_tokens r = r.tok_in +. r.tok_out +. r.tok_reason +. r.cache_read +. r.cache_write

let latency_ms r =
  match r.completed_ms with
  | Some completed when completed >= r.created_ms ->
      Some (completed -. r.created_ms)
  | _ -> None

let ttft_ms r =
  match r.first_token_ms with
  | Some first when first >= r.created_ms -> Some (first -. r.created_ms)
  | _ -> None

(* axonhub throughput: completion tokens over effective latency
   (latency minus first-token latency) *)
(* effective latency for throughput: latency minus TTFT,
   clamped to axonhub's 10ms minimum (MinLatencyMs) *)
let effective_ms r =
  match latency_ms r with
  | None -> None
  | Some latency ->
      let effective =
        match ttft_ms r with
        | Some ttft -> latency -. ttft
        | None -> latency
      in
      Some (max 10. effective)

let tps r =
  match effective_ms r with
  | Some effective when r.tok_out > 0. ->
      Some (r.tok_out /. (effective /. 1000.))
  | _ -> None

let cache_hit_percent r =
  let denom = r.tok_in +. r.cache_read in
  if denom <= 0. then None else Some (100. *. r.cache_read /. denom)

let mask_credential credential =
  if credential = "" then "(none)"
  else if String.length credential <= 8 then credential
  else
    String.sub credential 0 4 ^ "…"
    ^ String.sub credential (String.length credential - 4) 4

(* ---------- periods & filters ---------- *)

let now_ms () = Unix.gettimeofday () *. 1000.

let day_start_ms ms =
  let tm = Unix.localtime (ms /. 1000.) in
  let midnight =
    { tm with Unix.tm_hour = 0; tm_min = 0; tm_sec = 0 }
  in
  fst (Unix.mktime midnight) *. 1000.

(* Calendar periods as axonhub: today / this week (Monday) /
   this month (1st); rolling windows keep their own names. *)
let week_start_ms ms =
  let today = day_start_ms ms in
  let tm = Unix.localtime (today /. 1000.) in
  let weekday = if tm.Unix.tm_wday = 0 then 7 else tm.Unix.tm_wday in
  today -. float_of_int (weekday - 1) *. 86400000.

let month_start_ms ms =
  let tm = Unix.localtime (ms /. 1000.) in
  fst
    (Unix.mktime
       { tm with Unix.tm_mday = 1; tm_hour = 0; tm_min = 0; tm_sec = 0 })
  *. 1000.

let year_start_ms ms =
  let tm = Unix.localtime (ms /. 1000.) in
  fst
    (Unix.mktime
       {
         tm with
         Unix.tm_mon = 0;
         tm_mday = 1;
         tm_hour = 0;
         tm_min = 0;
         tm_sec = 0;
       })
  *. 1000.

let period_start = function
  | "today" | "day" -> Some (day_start_ms (now_ms ()))
  | "week" -> Some (week_start_ms (now_ms ()))
  | "month" -> Some (month_start_ms (now_ms ()))
  | "year" -> Some (year_start_ms (now_ms ()))
  | "7d" -> Some (now_ms () -. (7. *. 86400000.))
  | "30d" -> Some (now_ms () -. (30. *. 86400000.))
  | "90d" -> Some (now_ms () -. (90. *. 86400000.))
  | _ -> None

let period_label = function
  | "today" | "day" -> "today"
  | "week" -> "this week"
  | "month" -> "this month"
  | "year" -> "this year"
  | "7d" -> "last 7 days"
  | "30d" -> "last 30 days"
  | "90d" -> "last 90 days"
  | _ -> "all time"

let in_period period records =
  match period_start period with
  | None -> records
  | Some start -> List.filter (fun r -> r.created_ms >= start) records


let filter_text text records =
  if text = "" then records
  else if
    List.mem text
      [ "failed"; "error"; "completed"; "processing"; "canceled"; "pending" ]
  then List.filter (fun r -> status r = text || (text = "error" && failed r)) records
  else if text = "ok" || text = "success" then
    List.filter (fun r -> not (failed r)) records
  else
    List.filter
      (fun r ->
        contains_ci r.provider text || contains_ci r.model text
        || contains_ci r.agent text || contains_ci r.session_id text
        || contains_ci r.session_title text || contains_ci r.id text
        || contains_ci r.error_type text)
      records

(* ---------- aggregation ---------- *)

type aggregate = {
  requests : int;
  failures : int;
  cost : float;
  tok_in : float;
  tok_out : float;
  tok_reason : float;
  cache_read : float;
  cache_write : float;
  tool_calls : int;
  retries : int;
  latencies : float list;
  ttfts : float list;
  tpss : float list;
  (* axonhub aggregate throughput: sum(completion tokens) /
     sum(effective latency) over completed requests only
     (qb/throughput.go), not the mean of per-request rates *)
  tps_tokens : float;
  tps_effective_ms : float;
  successes : int;
  canceled : int;
}

let empty_aggregate =
  {
    requests = 0;
    failures = 0;
    cost = 0.;
    tok_in = 0.;
    tok_out = 0.;
    tok_reason = 0.;
    cache_read = 0.;
    cache_write = 0.;
    tool_calls = 0;
    retries = 0;
    latencies = [];
    ttfts = [];
    tpss = [];
    tps_tokens = 0.;
    tps_effective_ms = 0.;
    successes = 0;
    canceled = 0;
  }

let add_record agg r =
  {
    requests = agg.requests + 1;
    failures = agg.failures + (if failed r then 1 else 0);
    cost = agg.cost +. r.cost;
    tok_in = agg.tok_in +. r.tok_in;
    tok_out = agg.tok_out +. r.tok_out;
    tok_reason = agg.tok_reason +. r.tok_reason;
    cache_read = agg.cache_read +. r.cache_read;
    cache_write = agg.cache_write +. r.cache_write;
    tool_calls = agg.tool_calls + r.tool_calls;
    retries = agg.retries + r.retry_attempt;
    latencies =
      (match latency_ms r with Some v -> v :: agg.latencies | None -> agg.latencies);
    ttfts = (match ttft_ms r with Some v -> v :: agg.ttfts | None -> agg.ttfts);
    tpss = (match tps r with Some v -> v :: agg.tpss | None -> agg.tpss);
    tps_tokens =
      agg.tps_tokens
      +. (if status r = "completed" && r.tok_out > 0. then r.tok_out
          else 0.);
    tps_effective_ms =
      agg.tps_effective_ms
      +. (if status r = "completed" && r.tok_out > 0. then
            match (latency_ms r, ttft_ms r) with
            | Some latency, Some ttft when ttft >= latency -> 0.
            | _ -> Option.value (effective_ms r) ~default:0.
          else 0.);
    successes = agg.successes + (if status r = "completed" then 1 else 0);
    canceled = agg.canceled + (if status r = "canceled" then 1 else 0);
  }

let agg_tps agg =
  if agg.tps_effective_ms > 0. && agg.tps_tokens > 0. then
    Some (agg.tps_tokens /. (agg.tps_effective_ms /. 1000.))
  else None

let merge_aggregate a b =
  {
    requests = a.requests + b.requests;
    failures = a.failures + b.failures;
    cost = a.cost +. b.cost;
    tok_in = a.tok_in +. b.tok_in;
    tok_out = a.tok_out +. b.tok_out;
    tok_reason = a.tok_reason +. b.tok_reason;
    cache_read = a.cache_read +. b.cache_read;
    cache_write = a.cache_write +. b.cache_write;
    tool_calls = a.tool_calls + b.tool_calls;
    retries = a.retries + b.retries;
    latencies = a.latencies @ b.latencies;
    ttfts = a.ttfts @ b.ttfts;
    tpss = a.tpss @ b.tpss;
    tps_tokens = a.tps_tokens +. b.tps_tokens;
    tps_effective_ms = a.tps_effective_ms +. b.tps_effective_ms;
    successes = a.successes + b.successes;
    canceled = a.canceled + b.canceled;
  }

let aggregate records = List.fold_left add_record empty_aggregate records

let group_by key records =
  let table = Hashtbl.create 32 in
  List.iter
    (fun r ->
      let name = key r in
      let agg =
        match Hashtbl.find_opt table name with
        | Some agg -> agg
        | None -> empty_aggregate
      in
      Hashtbl.replace table name (add_record agg r))
    records;
  Hashtbl.fold (fun name agg acc -> (name, agg) :: acc) table []
  |> List.sort (fun (_, a) (_, b) -> compare b.requests a.requests)

let mean values =
  match values with
  | [] -> None
  | _ ->
      Some
        (List.fold_left ( +. ) 0. values /. float_of_int (List.length values))

let percentile p values =
  match List.sort compare values with
  | [] -> None
  | sorted ->
      let index =
        int_of_float (p *. float_of_int (List.length sorted - 1) +. 0.5)
      in
      Some (List.nth sorted (max 0 (min (List.length sorted - 1) index)))

(* ---------- formatting ---------- *)

let fmt_int value =
  let text = Printf.sprintf "%.0f" value in
  let sign, digits =
    if String.length text > 0 && text.[0] = '-' then
      ("-", String.sub text 1 (String.length text - 1))
    else ("", text)
  in
  let length = String.length digits in
  let buffer = Buffer.create (length + length / 3 + 1) in
  Buffer.add_string buffer sign;
  String.iteri
    (fun i char ->
      if i > 0 && (length - i) mod 3 = 0 then Buffer.add_char buffer ',';
      Buffer.add_char buffer char)
    digits;
  Buffer.contents buffer

let fmt_tokens value =
  if value >= 1_000_000. then Printf.sprintf "%.2fM" (value /. 1_000_000.)
  else if value >= 10_000. then Printf.sprintf "%.1fk" (value /. 1000.)
  else fmt_int value

let fmt_cost value =
  if value = 0. then "$0"
  else if value < 0.01 then Printf.sprintf "$%.4f" value
  else Printf.sprintf "$%.2f" value

let fmt_ms = function
  | None -> "-"
  | Some value when value < 1000. -> Printf.sprintf "%.0fms" value
  | Some value -> Printf.sprintf "%.1fs" (value /. 1000.)

let fmt_opt format = function None -> "-" | Some value -> format value

let fmt_time ms =
  let tm = Unix.localtime (ms /. 1000.) in
  Printf.sprintf "%04d-%02d-%02d %02d:%02d:%02d" (tm.Unix.tm_year + 1900)
    (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
    tm.Unix.tm_sec

let fmt_day ms =
  let tm = Unix.localtime (ms /. 1000.) in
  Printf.sprintf "%04d-%02d-%02d" (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1)
    tm.Unix.tm_mday

let pad width text =
  let length = String.length text in
  if length >= width then text else text ^ String.make (width - length) ' '

let truncate width text =
  (* codepoint-safe: never split a UTF-8 sequence *)
  let rec count i acc =
    if i >= String.length text then acc
    else
      let step =
        let c = Char.code text.[i] in
        if c < 0x80 then 1 else if c < 0xE0 then 2
        else if c < 0xF0 then 3 else 4
      in
      count (min (String.length text) (i + step)) (acc + 1)
  in
  if count 0 0 <= width then text
  else
    let rec take i remaining =
      if remaining <= 0 || i >= String.length text then i
      else
        let step =
          let c = Char.code text.[i] in
          if c < 0x80 then 1 else if c < 0xE0 then 2
          else if c < 0xF0 then 3 else 4
        in
        take (min (String.length text) (i + step)) (remaining - 1)
    in
    String.sub text 0 (take 0 (max 0 (width - 1))) ^ "…"

let bar ~width ~value ~max_value =
  if max_value <= 0. then String.make width '.'
  else
    let filled =
      int_of_float (float_of_int width *. value /. max_value +. 0.5)
    in
    let filled = max 0 (min width filled) in
    String.make filled '#' ^ String.make (width - filled) '.'

let success_percent agg =
  if agg.requests = 0 then 100.
  else
    100. *. float_of_int (agg.requests - agg.failures)
    /. float_of_int agg.requests

let agg_tokens agg =
  agg.tok_in +. agg.tok_out +. agg.tok_reason +. agg.cache_read
  +. agg.cache_write

let agg_cache_hit agg =
  let denom = agg.tok_in +. agg.cache_read in
  if denom <= 0. then None else Some (100. *. agg.cache_read /. denom)

(* ---------- text views (slash toasts + frontend tabs) ---------- *)

let add_days_ms ms days =
  let tm = Unix.localtime (ms /. 1000.) in
  fst
    (Unix.mktime
       { tm with Unix.tm_mday = tm.Unix.tm_mday + days;
         tm_hour = 0; tm_min = 0; tm_sec = 0 })
  *. 1000.

let next_month_ms ms =
  let tm = Unix.localtime (ms /. 1000.) in
  fst
    (Unix.mktime
       { tm with Unix.tm_mon = tm.Unix.tm_mon + 1; tm_mday = 1;
         tm_hour = 0; tm_min = 0; tm_sec = 0 })
  *. 1000.

let calendar_counts records =
  let now = now_ms () in
  let count start finish =
    List.fold_left
      (fun acc r ->
        if r.created_ms >= start && r.created_ms < finish then acc + 1
        else acc)
      0 records
  in
  let today = day_start_ms now in
  let week = week_start_ms now in
  let month = month_start_ms now in
  ( count today (add_days_ms today 1),
    count week (add_days_ms week 7),
    count (add_days_ms week (-7)) week,
    count month (next_month_ms month) )

let delta_percent current previous =
  if previous = 0 then if current = 0 then "0%" else "+inf%"
  else
    Printf.sprintf "%+.1f%%"
      (100. *. float_of_int (current - previous) /. float_of_int previous)

let overview_lines period records =
  let agg = aggregate (in_period period records) in
  let today = aggregate (in_period "today" records) in
  let week = aggregate (in_period "7d" records) in
  let month = aggregate (in_period "30d" records) in
  [
    Printf.sprintf "axonhub · %s · %s requests" (period_label period)
      (fmt_int (float_of_int agg.requests));
    Printf.sprintf
      "success %.1f%% (%d failed) · cost %s · tokens %s (in %s / out %s / \
       reasoning %s)"
      (success_percent agg) agg.failures (fmt_cost agg.cost)
      (fmt_tokens (agg_tokens agg)) (fmt_tokens agg.tok_in)
      (fmt_tokens agg.tok_out) (fmt_tokens agg.tok_reason);
    Printf.sprintf "cache read %s write %s hit %s · tool calls %d · retries %d"
      (fmt_tokens agg.cache_read) (fmt_tokens agg.cache_write)
      (fmt_opt (Printf.sprintf "%.1f%%") (agg_cache_hit agg))
      agg.tool_calls agg.retries;
    Printf.sprintf "latency avg %s p50 %s p95 %s · TTFT avg %s · throughput %s tok/s"
      (fmt_ms (mean agg.latencies))
      (fmt_ms (percentile 0.5 agg.latencies))
      (fmt_ms (percentile 0.95 agg.latencies))
      (fmt_ms (mean agg.ttfts))
      (fmt_opt (Printf.sprintf "%.1f") (agg_tps agg));
    Printf.sprintf "today %d req %s · 7d %d req %s · 30d %d req %s"
      today.requests (fmt_cost today.cost) week.requests
      (fmt_cost week.cost) month.requests (fmt_cost month.cost);
    (let c_today, c_week, c_last_week, c_month = calendar_counts records in
     Printf.sprintf
       "calendar: today %d · this week %d (vs last week %d, %s) · this         month %d"
       c_today c_week c_last_week (delta_percent c_week c_last_week) c_month);
    Printf.sprintf
      "input split: cached %s / uncached %s · avg response %s · updated %s"
      (fmt_tokens agg.cache_read) (fmt_tokens agg.tok_in)
      (fmt_ms (mean agg.latencies))
      (fmt_time (now_ms ()));
  ]

let group_lines ~title ~key period records =
  let groups = group_by key records in
  let max_requests =
    List.fold_left (fun acc (_, agg) -> max acc agg.requests) 0 groups
  in
  (Printf.sprintf "axonhub %s · %s" title (period_label period)
   :: Printf.sprintf "%s %s %s %s %s %s %s"
        (pad 28 "name") (pad 8 "req") (pad 8 "fail%") (pad 10 "tokens")
        (pad 9 "cost") (pad 9 "TTFT") "tok/s"
   :: List.map
        (fun (name, agg) ->
          Printf.sprintf "%s %s %s %s %s %s %s %s"
            (pad 28 (truncate 28 (if name = "" then "(none)" else name)))
            (pad 8 (string_of_int agg.requests))
            (pad 8
               (Printf.sprintf "%.1f"
                  (100. -. success_percent agg)))
            (pad 10 (fmt_tokens (agg_tokens agg)))
            (pad 9 (fmt_cost agg.cost))
            (pad 9 (fmt_ms (mean agg.ttfts)))
            (fmt_opt (Printf.sprintf "%.1f") (agg_tps agg))
            (bar ~width:16 ~value:(float_of_int agg.requests)
               ~max_value:(float_of_int max_requests)))
        (List.filteri (fun i _ -> i < 15) groups))

let daily_lines period records =
  let days = if period = "today" then 1 else 30 in
  let today_start = day_start_ms (now_ms ()) in
  let rows =
    List.init days (fun i ->
        let start = add_days_ms today_start (-(days - 1 - i)) in
        let day_records =
          List.filter
            (fun r -> r.created_ms >= start && r.created_ms < add_days_ms start 1)
            records
        in
        (start, aggregate day_records))
  in
  let max_requests =
    List.fold_left (fun acc (_, agg) -> max acc agg.requests) 0 rows
  in
  Printf.sprintf "axonhub daily trend (%dd) · req / cached-in / uncached-in / out / cost" days
  :: List.map
       (fun (start, agg) ->
         Printf.sprintf "%s %s %s %s %s %s %s" (fmt_day start)
           (pad 6 (string_of_int agg.requests))
           (pad 10 (fmt_tokens agg.cache_read))
           (pad 10 (fmt_tokens agg.tok_in))
           (pad 10 (fmt_tokens agg.tok_out))
           (pad 9 (fmt_cost agg.cost))
           (bar ~width:24 ~value:(float_of_int agg.requests)
              ~max_value:(float_of_int max_requests)))
       rows

let request_line index r =
  Printf.sprintf
    "#%d %s %-10s %s/%s tok %s cache %s cost %s lat %s ttft %s tps %s%s"
    index (fmt_time r.created_ms) (status r) r.provider r.model
    (fmt_tokens (total_tokens r))
    (fmt_opt (Printf.sprintf "%.0f%%") (cache_hit_percent r))
    (fmt_cost r.cost) (fmt_ms (latency_ms r)) (fmt_ms (ttft_ms r))
    (fmt_opt (Printf.sprintf "%.0f") (tps r))
    (if r.retry_attempt > 0 then
       Printf.sprintf " retry=%d" r.retry_attempt
     else "")

let requests_lines ?(limit = 20) records =
  Printf.sprintf "axonhub requests · latest %d of %d"
    (min limit (List.length records))
    (List.length records)
  :: List.mapi request_line (List.filteri (fun i _ -> i < limit) records)

let detail_lines r =
  [
    Printf.sprintf "request %s" r.id;
    Printf.sprintf "time %s · status %s%s" (fmt_time r.created_ms)
      (status r)
      (if r.finish = "" then "" else " · finish " ^ r.finish);
    Printf.sprintf "channel(provider) %s · model %s%s · agent %s" r.provider
      r.model
      (if r.variant = "" then "" else "#" ^ r.variant)
      r.agent;
    Printf.sprintf "api key(credential) %s · session %s %s"
      (mask_credential r.credential) r.session_id r.session_title;
    Printf.sprintf
      "tokens in %s out %s reasoning %s cache-read %s cache-write %s total %s"
      (fmt_int r.tok_in) (fmt_int r.tok_out) (fmt_int r.tok_reason)
      (fmt_int r.cache_read) (fmt_int r.cache_write)
      (fmt_int (total_tokens r));
    Printf.sprintf "cache hit %s · cost %s · tool calls %d · text %d chars"
      (fmt_opt (Printf.sprintf "%.1f%%") (cache_hit_percent r))
      (fmt_cost r.cost) r.tool_calls r.text_chars;
    Printf.sprintf "latency %s · TTFT %s · throughput %s tok/s · retries %d"
      (fmt_ms (latency_ms r)) (fmt_ms (ttft_ms r))
      (fmt_opt (Printf.sprintf "%.1f") (tps r))
      r.retry_attempt;
  ]
  @ [
      Printf.sprintf
        "tiers: cache %s · TTFT %s · throughput %s (incl. first token %s)"
        (fmt_opt
           (tier ~higher_is_better:true [ 50.; 80.; 90.; 95. ])
           (cache_hit_percent r))
        (fmt_opt
           (fun ms ->
             tier ~higher_is_better:false [ 3.; 5.; 10.; 20. ] (ms /. 1000.))
           (ttft_ms r))
        (fmt_opt (tier ~higher_is_better:true [ 10.; 20.; 60.; 100. ]) (tps r))
        (fmt_opt
           (tier ~higher_is_better:true [ 10.; 20.; 40.; 60. ])
           (match latency_ms r with
            | Some latency when latency > 50. && r.tok_out > 0. ->
                Some (r.tok_out /. (latency /. 1000.))
            | _ -> None));
      Printf.sprintf
        "reasoning %s chars / %s · snapshot files %d · directory %s%s"
        (fmt_int (float_of_int r.reasoning_chars))
        (fmt_ms r.reasoning_ms) r.snapshot_files r.directory
        (if r.parent_session = "" then ""
         else " · parent session " ^ r.parent_session);
      "executions: 1"
      ^ (if r.retry_attempt > 0 then
           Printf.sprintf " (+%d retries, retry process in host log)"
             r.retry_attempt
         else "")
      ^ Printf.sprintf " · status %s · raw finish %s" (status r)
          (if r.raw_finish = "" then "-" else r.raw_finish);
    ]
  @ (if r.tool_details = [] then []
     else
       "tools:"
       :: List.map
            (fun (name, tool_status, duration) ->
              Printf.sprintf "  %s [%s] %s" name
                (if tool_status = "" then "?" else tool_status)
                (fmt_ms duration))
            r.tool_details)
  @ (if r.text_preview = "" then []
     else [ "response preview: " ^ truncate 200 r.text_preview ])
  @
  if failed r then
    [
      Printf.sprintf "error %s%s: %s" r.error_type
        (if r.error_status = "" then "" else " (" ^ r.error_status ^ ")")
        (truncate 160 r.error_message);
    ]
  else []

let find_detail selector records =
  let selector = String.trim selector in
  if selector = "" then List.nth_opt records 0
  else if selector.[0] = '#' then
    match int_of_string_opt (String.sub selector 1 (String.length selector - 1)) with
    | Some index -> List.nth_opt records index
    | None -> None
  else
    match int_of_string_opt selector with
    | Some index when index >= 0 && index < 1000 ->
        List.nth_opt records index
    | _ ->
        List.find_opt
          (fun r ->
            r.id = selector
            || (String.length r.id >= String.length selector
                && String.sub r.id 0 (String.length selector) = selector))
          records

(* ---------- export ---------- *)

let csv_escape text =
  if
    String.contains text ',' || String.contains text '"'
    || String.contains text '\n'
  then "\"" ^ String.concat "\"\"" (String.split_on_char '"' text) ^ "\""
  else text

let export_csv records =
  let header =
    "id,time,session,provider,model,variant,agent,credential,status,finish,\
     input,output,reasoning,cache_read,cache_write,cost,latency_ms,ttft_ms,\
     tps,retries,tool_calls,error_type,error_status"
  in
  header
  :: List.map
       (fun r ->
         String.concat ","
           (List.map csv_escape
              [
                r.id;
                fmt_time r.created_ms;
                r.session_id;
                r.provider;
                r.model;
                r.variant;
                r.agent;
                mask_credential r.credential;
                (status r);
                r.finish;
                Printf.sprintf "%.0f" r.tok_in;
                Printf.sprintf "%.0f" r.tok_out;
                Printf.sprintf "%.0f" r.tok_reason;
                Printf.sprintf "%.0f" r.cache_read;
                Printf.sprintf "%.0f" r.cache_write;
                Printf.sprintf "%.6f" r.cost;
                fmt_opt (Printf.sprintf "%.0f") (latency_ms r);
                fmt_opt (Printf.sprintf "%.0f") (ttft_ms r);
                fmt_opt (Printf.sprintf "%.2f") (tps r);
                string_of_int r.retry_attempt;
                string_of_int r.tool_calls;
                r.error_type;
                r.error_status;
              ]))
       records
  |> String.concat "\n"

let record_json r =
  Json.Object
    [
      ("id", Json.String r.id);
      ("time", Json.String (fmt_time r.created_ms));
      ("sessionID", Json.String r.session_id);
      ("sessionTitle", Json.String r.session_title);
      ("provider", Json.String r.provider);
      ("model", Json.String r.model);
      ("variant", Json.String r.variant);
      ("agent", Json.String r.agent);
      ("credential", Json.String (mask_credential r.credential));
      ("status", Json.String (status r));
      ("finish", Json.String r.finish);
      ("inputTokens", Json.Number (Printf.sprintf "%.0f" r.tok_in));
      ("outputTokens", Json.Number (Printf.sprintf "%.0f" r.tok_out));
      ("reasoningTokens", Json.Number (Printf.sprintf "%.0f" r.tok_reason));
      ("cacheReadTokens", Json.Number (Printf.sprintf "%.0f" r.cache_read));
      ("cacheWriteTokens", Json.Number (Printf.sprintf "%.0f" r.cache_write));
      ("cost", Json.Number (Printf.sprintf "%.6f" r.cost));
      ( "latencyMs",
        match latency_ms r with
        | Some v -> Json.Number (Printf.sprintf "%.0f" v)
        | None -> Json.Null );
      ( "ttftMs",
        match ttft_ms r with
        | Some v -> Json.Number (Printf.sprintf "%.0f" v)
        | None -> Json.Null );
      ( "tokensPerSecond",
        match tps r with
        | Some v -> Json.Number (Printf.sprintf "%.2f" v)
        | None -> Json.Null );
      ("retries", Json.Number (string_of_int r.retry_attempt));
      ("toolCalls", Json.Number (string_of_int r.tool_calls));
      ("errorType", Json.String r.error_type);
      ("errorStatus", Json.String r.error_status);
    ]

let export_json records =
  Json.to_string_pretty (Json.Array (List.map record_json records))

let mkdir_p dir =
  let rec go path =
    if path = "" || path = "/" || path = "." || Sys.file_exists path then ()
    else begin
      go (Filename.dirname path);
      try Unix.mkdir path 0o755 with _ -> ()
    end
  in
  go dir

let write_export format records =
  let dir = config_dir () in
  mkdir_p dir;
  let stamp =
    let tm = Unix.localtime (Unix.gettimeofday ()) in
    Printf.sprintf "%04d%02d%02d-%02d%02d%02d" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
      tm.Unix.tm_sec
  in
  let extension, body =
    if format = "json" then ("json", export_json records)
    else ("csv", export_csv records)
  in
  let path =
    Filename.concat dir (Printf.sprintf "axonhub-requests-%s.%s" stamp extension)
  in
  let channel = open_out path in
  output_string channel body;
  output_char channel '\n';
  close_out channel;
  path

(* ---------- deep views (axonhub dashboard/analytics) ---------- *)

(* axonhub confidence: <100 requests low; ratio to median
   >=1.5 and >=500 high; ratio >=0.5 medium *)
let confidence count median =
  if median = 0. || count < 100 then "low"
  else
    let ratio = float_of_int count /. median in
    if ratio >= 1.5 && count >= 500 then "high"
    else if ratio >= 0.5 then "medium"
    else "low"

let fastest_lines ~title ~key period records =
  let groups =
    group_by key records
    |> List.filter (fun (_, agg) -> agg_tps agg <> None)
  in
  let counts =
    List.map (fun (_, agg) -> agg.requests) groups |> List.sort compare
  in
  let median =
    match counts with
    | [] -> 0.
    | _ ->
        let n = List.length counts in
        if n mod 2 = 0 then
          float_of_int (List.nth counts (n / 2 - 1) + List.nth counts (n / 2))
          /. 2.
        else float_of_int (List.nth counts (n / 2))
  in
  (* axonhub calculateConfidenceAndSort: confidence tier first,
     throughput within tier; low-confidence rows are dropped
     when at least [limit] high/medium rows exist *)
  let limit = 5 in
  let scored =
    List.map
      (fun ((_, agg) as group) ->
        let level = confidence agg.requests median in
        let score =
          match level with "high" -> 3 | "medium" -> 2 | _ -> 1
        in
        (score, group))
      groups
  in
  let kept =
    let trusted = List.filter (fun (score, _) -> score >= 2) scored in
    if List.length trusted >= limit then trusted else scored
  in
  let groups =
    kept
    |> List.sort (fun (score_a, (_, a)) (score_b, (_, b)) ->
           if score_a <> score_b then compare score_b score_a
           else
             compare
               (Option.value (agg_tps b) ~default:0.)
               (Option.value (agg_tps a) ~default:0.))
    |> List.map snd
  in
  Printf.sprintf "axonhub fastest %s · %s (tok/s, confidence by sample)"
    title (period_label period)
  :: List.mapi
       (fun i (name, agg) ->
         Printf.sprintf "%d. %s %s tok/s · %d req · TTFT %s · confidence %s"
           (i + 1)
           (pad 28 (truncate 28 (if name = "" then "(none)" else name)))
           (fmt_opt (Printf.sprintf "%.1f") (agg_tps agg))
           agg.requests (fmt_ms (mean agg.ttfts))
           (confidence agg.requests median))
       (List.filteri (fun i _ -> i < limit) groups)

let success_lines period records =
  (* axonhub channelSuccessRates: rate over completed+failed
     executions only (processing/canceled excluded), ordered
     by total count descending *)
  let rate agg =
    let total = agg.successes + agg.failures - agg.canceled in
    if total <= 0 then (100., total)
    else
      ( 100. *. float_of_int agg.successes /. float_of_int total,
        total )
  in
  let groups =
    group_by (fun r -> r.provider) records
    |> List.sort (fun (_, a) (_, b) ->
           compare (snd (rate b)) (snd (rate a)))
  in
  Printf.sprintf "axonhub channel success rates · %s (by volume)"
    (period_label period)
  :: List.map
       (fun (name, agg) ->
         let percent, total = rate agg in
         Printf.sprintf
           "%s success %.1f%% (%d ok / %d failed / %d total%s)%s"
           (pad 24 (truncate 24 (if name = "" then "(none)" else name)))
           percent agg.successes (agg.failures - agg.canceled) total
           (if agg.canceled > 0 then
              Printf.sprintf ", %d canceled" agg.canceled
            else "")
           (if percent < 90. && total >= 5 then "  WARNING" else ""))
       groups

let hourly_lines records =
  let today = day_start_ms (now_ms ()) in
  let hours = Array.make 24 0 in
  List.iter
    (fun r ->
      if r.created_ms >= today && r.created_ms < add_days_ms today 1 then begin
        let tm = Unix.localtime (r.created_ms /. 1000.) in
        hours.(tm.Unix.tm_hour) <- hours.(tm.Unix.tm_hour) + 1
      end)
    records;
  let max_count = Array.fold_left max 0 hours in
  "axonhub requests by hour (today)"
  :: List.init 24 (fun hour ->
         Printf.sprintf "%02d:00 %s %s" hour
           (pad 6 (string_of_int hours.(hour)))
           (bar ~width:24 ~value:(float_of_int hours.(hour))
              ~max_value:(float_of_int max_count)))

(* 30-day performance trend: daily throughput + TTFT *)
let performance_lines records =
  let today = day_start_ms (now_ms ()) in
  "axonhub performance 30d · tok/s / TTFT / requests"
  :: List.init 30 (fun i ->
         let start = add_days_ms today (-(29 - i)) in
         let day =
           List.filter
             (fun r ->
               r.created_ms >= start && r.created_ms < add_days_ms start 1)
             records
         in
         let agg = aggregate day in
         Printf.sprintf "%s %s tok/s · TTFT %s · %d req" (fmt_day start)
           (pad 7 (fmt_opt (Printf.sprintf "%.1f") (agg_tps agg)))
           (pad 8 (fmt_ms (mean agg.ttfts)))
           agg.requests)

(* analytics dimension table + distribution shares (pie) *)
let analytics_lines ~dimension period records =
  let key =
    match dimension with
    | "channel" -> fun r -> r.provider
    | "apikey" | "apiKey" | "key" ->
        fun r -> mask_credential r.credential
    | "agent" -> fun r -> r.agent
    | "session" -> fun r -> r.session_id
    | _ -> fun r -> if r.provider = "" then r.model else r.provider ^ "/" ^ r.model
  in
  let groups = group_by key records in
  let total = aggregate records in
  let share value whole =
    if whole <= 0. then 0. else 100. *. value /. whole
  in
  let top = List.filteri (fun i _ -> i < 10) groups in
  let rest = List.filteri (fun i _ -> i >= 10) groups in
  let other =
    List.fold_left
      (fun acc (_, agg) -> merge_aggregate acc agg)
      empty_aggregate rest
  in
  let rows =
    top @ if rest = [] then [] else [ ("other", other) ]
  in
  Printf.sprintf
    "axonhub analytics by %s · %s · cached input %s / uncached %s · cache \
     hit %s"
    dimension (period_label period) (fmt_tokens total.cache_read)
    (fmt_tokens total.tok_in)
    (fmt_opt (Printf.sprintf "%.1f%%") (agg_cache_hit total))
  :: Printf.sprintf "%s %s %s %s %s %s %s %s" (pad 26 "name")
       (pad 14 "req (share)") (pad 16 "tokens (share)")
       (pad 14 "cost (share)") (pad 10 "cached") (pad 9 "cache%")
       (pad 9 "TTFT") "tok/s"
  :: List.map
       (fun (name, agg) ->
         Printf.sprintf "%s %s %s %s %s %s %s %s"
           (pad 26 (truncate 26 (if name = "" then "(none)" else name)))
           (pad 14
              (Printf.sprintf "%d (%.1f%%)" agg.requests
                 (share (float_of_int agg.requests)
                    (float_of_int total.requests))))
           (pad 16
              (Printf.sprintf "%s (%.1f%%)"
                 (fmt_tokens (agg_tokens agg))
                 (share (agg_tokens agg) (agg_tokens total))))
           (pad 14
              (Printf.sprintf "%s (%.1f%%)" (fmt_cost agg.cost)
                 (share agg.cost total.cost)))
           (pad 10 (fmt_tokens agg.cache_read))
           (pad 9 (fmt_opt (Printf.sprintf "%.1f") (agg_cache_hit agg)))
           (pad 9 (fmt_ms (mean agg.ttfts)))
           (fmt_opt (Printf.sprintf "%.1f") (agg_tps agg)))
       rows

let errors_lines period records =
  let failed_records = List.filter failed records in
  let groups =
    group_by
      (fun r ->
        r.error_type
        ^ if r.error_status = "" then "" else " (" ^ r.error_status ^ ")")
      failed_records
  in
  Printf.sprintf "axonhub errors · %s · %d failed of %d" (period_label period)
    (List.length failed_records) (List.length records)
  :: List.map
       (fun (name, agg) ->
         Printf.sprintf "%s %d (%.1f%% of failures) · last models: %s"
           (pad 36 (truncate 36 name)) agg.requests
           (if failed_records = [] then 0.
            else
              100. *. float_of_int agg.requests
              /. float_of_int (List.length failed_records))
           (failed_records
            |> List.filter (fun r ->
                   r.error_type
                   ^ (if r.error_status = "" then ""
                      else " (" ^ r.error_status ^ ")")
                   = name)
            |> List.map (fun r -> r.provider ^ "/" ^ r.model)
            |> List.sort_uniq compare
            |> List.filteri (fun i _ -> i < 3)
            |> String.concat ", "))
       groups

let sessions_lines period records =
  let groups =
    group_by
      (fun r ->
        r.session_id
        ^ if r.session_title = "" then "" else " " ^ r.session_title)
      records
  in
  Printf.sprintf "axonhub top sessions · %s" (period_label period)
  :: List.map
       (fun (name, agg) ->
         Printf.sprintf "%s %d req · %s tok · %s · fail %.1f%%"
           (pad 44 (truncate 44 name)) agg.requests
           (fmt_tokens (agg_tokens agg)) (fmt_cost agg.cost)
           (100. -. success_percent agg))
       (List.filteri (fun i _ -> i < 10) groups)

let projects_lines period records =
  let groups =
    group_by
      (fun r -> if r.directory = "" then r.project_id else r.directory)
      records
  in
  Printf.sprintf "axonhub top projects · %s" (period_label period)
  :: List.map
       (fun (name, agg) ->
         Printf.sprintf "%s %d req · %s tok · %s"
           (pad 44 (truncate 44 (if name = "" then "(none)" else name)))
           agg.requests
           (fmt_tokens (agg_tokens agg)) (fmt_cost agg.cost))
       (List.filteri (fun i _ -> i < 10) groups)

let help_text =
  String.concat "\n"
    [
      "axonhub — request statistics & detail (looplj/axonhub style)";
      "/axonhub                 open dashboard (tabs 1-8, j/k scroll, r refresh, /opencode back)";
      "/axonhub-stats [today|7d|30d|all]   overview KPI";
      "/axonhub-models [period]            requests/tokens/cost/TTFT/tok-s by model";
      "/axonhub-channels [period]          by provider (channel)";
      "/axonhub-keys [period]              by credential (api key, masked)";
      "/axonhub-agents [period]            by agent";
      "/axonhub-daily                      30-day trend (cached/uncached/out)";
      "/axonhub-fastest [period]           fastest models+channels, confidence";
      "/axonhub-success [period]           channel success rates, warnings";
      "/axonhub-hourly                     today's requests by hour";
      "/axonhub-performance                30d throughput/TTFT trend";
      "/axonhub-analytics [model|channel|key|agent|session]  dimension shares";
      "/axonhub-errors [period]            failure breakdown by type/status";
      "/axonhub-sessions|projects [period] top sessions / projects";
      "/axonhub-requests [n|failed|text]   latest request list / filter";
      "/axonhub-detail <#n|id-prefix>      one request in full";
      "/axonhub-export [csv|json]          write export file, report path";
      "/axonhub-help                       this help";
    ]

(* Parse a slash argument into (period, rest). *)
let parse_period input =
  let words =
    String.split_on_char ' ' (String.trim (Option.value input ~default:""))
    |> List.filter (fun word -> word <> "")
  in
  match words with
  | ("today" | "day" | "week" | "month" | "year" | "7d" | "30d" | "90d"
    | "all") as period
    :: rest ->
      (period, String.concat " " rest)
  | _ -> ("all", String.concat " " words)

let with_records_overview input =
  let period, rest = parse_period input in
  match load () with
  | Error message -> Ok [ "axonhub: " ^ message ]
  | Ok records ->
      Ok [ String.concat "\n" (overview_lines period (filter_text rest records)) ]

let with_records input render =
  let period, rest = parse_period input in
  match load () with
  | Error message -> Ok [ "axonhub: " ^ message ]
  | Ok records ->
      let scoped = filter_text rest (in_period period records) in
      Ok [ String.concat "\n" (render period scoped) ]
