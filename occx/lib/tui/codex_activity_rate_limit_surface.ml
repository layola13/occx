(* Token activity chart + status rate-limit shaping surface.
   Upstream: analytics/activity_chart.rs (18) and
   status/rate_limits.rs (18) non-test residual bodies at
   52baeae.  Dates are epoch-day integers; palette glyphs,
   compact amounts, reset formatting and limit labels are
   host hooks with upstream bucketing/ordering preserved.
   ococ overlap: none named; chart/limit policy is codex. *)

let week_count = 52
let day_count = 7
let cell_count = week_count * day_count
let chart_left_width = 4

type token_activity_view = View_daily | View_weekly | View_cumulative

(* Civil date <-> epoch days (Howard Hinnant algorithms). *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - era * 400 in
  let mp = (m + 9) mod 12 in
  let doy = (153 * mp + 2) / 5 + d - 1 in
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy in
  era * 146097 + doe - 719468

let civil_from_days z =
  let z = z + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - era * 146097 in
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 in
  let y = yoe + era * 400 in
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100) in
  let mp = (5 * doy + 2) / 153 in
  let d = doy - (153 * mp + 2) / 5 + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  ((if m <= 2 then y + 1 else y), m, d)

let weekday_from_sunday epoch_day =
  (* 1970-01-01 was a Thursday (4 from Sunday). *)
  ((epoch_day + 4) mod 7 + 7) mod 7

let chart_start today =
  let week_start = today - weekday_from_sunday today in
  week_start - (week_count - 1) * 7

let cell_date today index = Some (chart_start today + index)

let shown_columns width =
  min week_count (max 0 (width - chart_left_width + 1) / 2)

let numeric_style = "constant.numeric"
let label_style = "comment"

let weekday_label view row =
  if view <> View_daily then
    match row with 0 -> "max " | 6 -> "  0 " | _ -> "    "
  else
    match row with
    | 0 -> " Su " | 1 -> " Mo " | 2 -> " Tu " | 3 -> " We "
    | 4 -> " Th " | 5 -> " Fr " | 6 -> " Sa " | _ -> "    "

let parse_date s =
  match String.split_on_char '-' s with
  | [ y; m; d ] -> (
      try
        let y = int_of_string y and m = int_of_string m
        and d = int_of_string d in
        if m < 1 || m > 12 || d < 1 || d > 31 then None
        else Some (days_from_civil y m d)
      with _ -> None)
  | _ -> None

type daily_bucket = { bucket_start_date : string; bucket_tokens : int }

let daily_values buckets today =
  let start = chart_start today in
  let end_ = start + cell_count in
  let by_date = Hashtbl.create 64 in
  List.iter
    (fun bucket ->
      match parse_date bucket.bucket_start_date with
      | None -> ()
      | Some date ->
          if date >= start && date < end_ && date <= today then
            let prev =
              Option.value (Hashtbl.find_opt by_date date) ~default:0
            in
            Hashtbl.replace by_date date
              (prev + max 0 bucket.bucket_tokens))
    buckets;
  List.init cell_count (fun offset ->
      Option.value (Hashtbl.find_opt by_date (start + offset)) ~default:0)

let graded_levels values =
  let max_v = List.fold_left max 0 values in
  List.map
    (fun value ->
      if value = 0 || max_v = 0 then 0
      else if value * 4 > max_v * 3 then 4
      else if value * 2 > max_v then 3
      else if value * 4 > max_v then 2
      else 1)
    values

let weekly_totals values =
  let rec chunks acc = function
    | [] -> List.rev acc
    | values ->
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | x :: rest ->
              if n = 0 then (List.rev acc, x :: rest)
              else take (n - 1) (x :: acc) rest
        in
        let week, rest = take day_count [] values in
        chunks (List.fold_left ( + ) 0 week :: acc) rest
  in
  chunks [] values

let bar_levels totals =
  let max_v = List.fold_left max 0 totals in
  List.concat_map
    (fun value ->
      let height =
        if value <= 0 || max_v <= 0 then 0
        else (value * day_count + max_v - 1) / max_v
      in
      List.init day_count (fun row ->
          if day_count - row <= height then 4 else 0))
    totals

let levels_for_view values view =
  match view with
  | View_daily -> graded_levels values
  | View_weekly -> bar_levels (weekly_totals values)
  | View_cumulative ->
      let cumulative =
        let _, acc =
          List.fold_left
            (fun (sum, acc) value ->
              let sum = sum + value in
              (sum, sum :: acc))
            (0, []) (weekly_totals values)
        in
        List.rev acc
      in
      bar_levels cumulative

let month_abbrev m =
  [| "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep";
     "Oct"; "Nov"; "Dec" |].(m - 1)

let month_labels today first_column shown =
  let cells = Array.make (max 0 (shown * 2 - 1)) ' ' in
  let start = chart_start today in
  let last_end = ref 0 in
  for column = first_column to week_count - 1 do
    let date = start + column * day_count in
    let _, month, day = civil_from_days date in
    if day <= 7 then begin
      let label = month_abbrev month in
      let offset = (column - first_column) * 2 in
      if offset >= !last_end && offset + String.length label <= Array.length cells
      then begin
        String.iteri (fun i ch -> cells.(offset + i) <- ch) label;
        last_end := offset + String.length label + 1
      end
    end
  done;
  "    " ^ String.init (Array.length cells) (fun i -> cells.(i))

let legend_line ~glyph =
  "   Less "
  ^ String.concat " " (List.init 5 (fun level -> glyph View_daily level))
  ^ " More"

let bar_caption view values ~compact_amount =
  let weeks = weekly_totals values in
  let lead, peak =
    match view with
    | View_weekly ->
        ("Each column = 1 week · tallest ", List.fold_left max 0 weeks)
    | View_cumulative ->
        ("Running total · top ", List.fold_left ( + ) 0 weeks)
    | View_daily -> ("", 0)
  in
  if peak <= 0 then "   No token activity in the last 12 months"
  else "   " ^ lead ^ compact_amount (float_of_int peak)

let chart_lines view buckets today width ~glyph ~compact_amount =
  let values = daily_values buckets today in
  let shown = shown_columns width in
  if shown = 0 then [ "   Widen terminal to show activity graph" ]
  else
    let levels = levels_for_view values view in
    let first_column = week_count - shown in
    let rows =
      List.init day_count (fun row ->
          let cells =
            List.init shown (fun i ->
                let column = first_column + i in
                let index = column * day_count + row in
                if view = View_daily
                   && (match cell_date today index with
                       | Some date -> date > today
                       | None -> false)
                then " "
                else glyph view (List.nth levels index))
          in
          weekday_label view row ^ String.concat " " cells)
    in
    [ month_labels today first_column shown ] @ rows @ [ "" ]
    @ [ (match view with
         | View_daily -> legend_line ~glyph
         | View_weekly | View_cumulative ->
             bar_caption view values ~compact_amount) ]

(* ---- status/rate_limits.rs ---- *)

let status_limit_bar_segments = 20
let status_limit_bar_filled = "█"
let status_limit_bar_empty = "░"
let rate_limit_stale_threshold_minutes = 15

type status_rate_limit_value =
  | Limit_window of {
      percent_used : float;
      less_than_one_percent_left : bool;
      resets_at : string option;
      details : string option;
    }
  | Limit_text of string

type status_rate_limit_row = {
  field_id : string option;
  row_label : string;
  row_value : status_rate_limit_value;
}

type status_rate_limit_data =
  | Limits_available of status_rate_limit_row list
  | Limits_stale of status_rate_limit_row list
  | Limits_unavailable
  | Limits_missing

type rate_limit_window_display = {
  captured_at : int; (* epoch minutes *)
  used_percent : float;
  resets_at_unix : int option;
  resets_at : string option;
  window_minutes : int option;
}

let from_window ~used_percent ~resets_at_unix ~window_minutes ~captured_at
    ~format_reset =
  { captured_at; used_percent = float_of_int used_percent;
    resets_at_unix;
    resets_at = Option.map format_reset resets_at_unix;
    window_minutes }

type credits_snapshot_display = {
  has_credits : bool;
  unlimited : bool;
  balance : string option;
}

type spend_control_limit_snapshot_display = {
  limit_captured_at : int;
  percent_remaining : float option;
  details : string;
  label : string;
  less_than_one_percent_left : bool;
  limit_resets_at : string option;
}

type rate_limit_snapshot_display = {
  limit_id : string;
  limit_name : string;
  normal_model_slug : string option;
  snapshot_captured_at : int;
  primary : rate_limit_window_display option;
  secondary : rate_limit_window_display option;
  credits : credits_snapshot_display option;
  individual_limit : spend_control_limit_snapshot_display option;
}

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t') do incr i done;
  while !j > !i && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t') do decr j done;
  String.sub s !i (!j - !i)

let format_usd_amount raw =
  let whole, fraction =
    match String.index_opt raw '.' with
    | Some i ->
        ( String.sub raw 0 i,
          String.sub raw (i + 1) (String.length raw - i - 1) )
    | None -> (raw, "")
  in
  let all_digits s =
    let ok = ref true in
    String.iter (fun c -> if c < '0' || c > '9' then ok := false) s;
    !ok
  in
  if not (all_digits whole && all_digits fraction) then None
  else
    match int_of_string_opt whole with
    | None -> None
    | Some dollars ->
        let digit i =
          if i < String.length fraction then
            Char.code fraction.[i] - Char.code '0'
          else 0
        in
        let cents = dollars * 100 + digit 0 * 10 + digit 1 in
        if cents = 0
           && String.exists (fun c -> c <> '0') fraction
        then Some "<$0.01"
        else
          let cents = cents + (if digit 2 >= 5 then 1 else 0) in
          Some (Printf.sprintf "$%d.%02d" (cents / 100) (cents mod 100))

let format_with_separators value =
  let sign = if value < 0 then "-" else "" in
  let digits = string_of_int (abs value) in
  let n = String.length digits in
  let buf = Buffer.create (n + n / 3) in
  String.iteri
    (fun i c ->
      if i > 0 && (n - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    digits;
  sign ^ Buffer.contents buf

let format_credit_amount raw =
  match float_of_string_opt (trim raw) with
  | Some value when Float.is_finite value && value >= 0.0 ->
      Some (format_with_separators (int_of_float (Float.round value)))
  | _ -> None

type spend_control_input = {
  unit : string; (* "credit" | "usd" *)
  used : string;
  limit : string;
  remaining_percent : int;
  resets_at_unix : int;
}

let from_limit value reached captured_at ~format_reset =
  let amount raw =
    if value.unit = "credit" then format_credit_amount raw
    else format_usd_amount raw
  in
  match amount value.used with
  | None -> None
  | Some used ->
      let label, suffix =
        if value.unit = "credit" then ("Monthly credit limit", " credits")
        else ("Monthly spend", "")
      in
      let less_than_one =
        value.remaining_percent = 0 && reached = Some false
      in
      let percent_details =
        if value.limit = "unlimited" then
          Some (None, used ^ suffix ^ " used · No limit")
        else
          Option.map
            (fun limit ->
              let details =
                if value.unit = "usd" && reached = Some false
                   && used = limit
                then "<$0.01 left of " ^ limit
                else used ^ " of " ^ limit ^ suffix ^ " used"
              in
              ( Some
                  (float_of_int
                     (max 0 (min 100 value.remaining_percent))),
                details ))
            (amount value.limit)
      in
      Option.map
        (fun (percent_remaining, details) ->
          { limit_captured_at = captured_at; percent_remaining; details;
            label; less_than_one_percent_left = less_than_one;
            limit_resets_at = Some (format_reset value.resets_at_unix) })
        percent_details

let rate_limit_snapshot_display_for_limit ~limit_id ~normal_model_slug
    ~limit_name ~captured_at ~primary ~secondary ~credits
    ~individual_limit =
  { limit_id = Option.value limit_id ~default:"codex"; limit_name;
    normal_model_slug; snapshot_captured_at = captured_at; primary;
    secondary; credits; individual_limit }

let rate_limit_snapshot_display ~limit_id ~normal_model_slug
    ~captured_at ~primary ~secondary ~credits ~individual_limit =
  rate_limit_snapshot_display_for_limit ~limit_id ~normal_model_slug
    ~limit_name:"codex" ~captured_at ~primary ~secondary ~credits
    ~individual_limit

let credit_status_value credits =
  if credits.unlimited then Some "Unlimited"
  else if not credits.has_credits then None
  else
    let balance =
      Option.bind credits.balance (fun raw ->
          let trimmed = trim raw in
          if trimmed = "" then None
          else
            match int_of_string_opt trimmed with
            | Some v when v > 0 -> Some (string_of_int v)
            | _ -> (
                match float_of_string_opt trimmed with
                | Some v when Float.is_finite v && v > 0.0 ->
                    Some (string_of_int (int_of_float (Float.round v)))
                | _ -> None))
    in
    Some
      (match balance with
       | Some b -> b ^ " credits"
       | None -> "Available")

let capitalize_first s =
  if s = "" then s
  else
    String.make 1 (Char.uppercase_ascii s.[0])
    ^ String.sub s 1 (String.length s - 1)

let compose_rate_limit_data_many snapshots now ~model_display_name
    ~limit_label_for_window ~fallback_limit_label =
  if snapshots = [] then Limits_missing
  else
    (* Ordinary plan usage before model-specific quotas. *)
    let ordered =
      List.stable_sort
        (fun a b ->
          compare
            (String.lowercase_ascii a.limit_name <> "codex")
            (String.lowercase_ascii b.limit_name <> "codex"))
        snapshots
    in
    let stale = ref false in
    let rows = ref [] in
    let push row = rows := !rows @ [ row ] in
    List.iter
      (fun snapshot ->
        let credit_value =
          Option.bind snapshot.credits credit_status_value
        in
        let metadata_only =
          snapshot.primary = None && snapshot.secondary = None
          && credit_value = None && snapshot.individual_limit = None
        in
        if not metadata_only then begin
          if now - snapshot.snapshot_captured_at
             > rate_limit_stale_threshold_minutes
          then stale := true;
          (match snapshot.individual_limit with
           | Some limit
             when now - limit.limit_captured_at
                  > rate_limit_stale_threshold_minutes ->
               stale := true
           | _ -> ());
          let bucket_label = model_display_name snapshot.limit_name in
          let show_prefix =
            String.lowercase_ascii bucket_label <> "codex"
          in
          let primary_label =
            Option.map
              (fun w ->
                capitalize_first
                  (limit_label_for_window w.window_minutes false))
              snapshot.primary
          in
          let secondary_label =
            Option.map
              (fun w ->
                capitalize_first
                  (limit_label_for_window w.window_minutes true))
              snapshot.secondary
          in
          let window_count =
            (if snapshot.primary <> None then 1 else 0)
            + (if snapshot.secondary <> None then 1 else 0)
          in
          let combine_single = show_prefix && window_count = 1 in
          let monthly_only =
            window_count = 0 && credit_value = None
            && snapshot.individual_limit <> None
          in
          if show_prefix && not combine_single && not monthly_only then
            push
              { field_id = None; row_label = bucket_label ^ " limit";
                row_value = Limit_text "" };
          let window_row window label_opt is_secondary field_prefix =
            let base_label =
              Option.value label_opt
                ~default:
                  (capitalize_first (fallback_limit_label is_secondary))
            in
            let label =
              if combine_single then
                bucket_label ^ " " ^ base_label ^ " limit"
              else base_label ^ " limit"
            in
            push
              { field_id =
                  Some
                    (field_prefix ^ ":" ^ snapshot.limit_id ^ ":"
                     ^ Option.fold ~none:"" ~some:string_of_int
                         window.window_minutes);
                row_label = label;
                row_value =
                  Limit_window
                    { percent_used = window.used_percent;
                      less_than_one_percent_left = false;
                      resets_at = window.resets_at; details = None } }
          in
          (match snapshot.primary with
           | Some w -> window_row w primary_label false "primary"
           | None -> ());
          (match snapshot.secondary with
           | Some w -> window_row w secondary_label true "secondary"
           | None -> ());
          (match credit_value with
           | Some value ->
               push
                 { field_id = Some ("credits:" ^ snapshot.limit_id);
                   row_label = "Credits"; row_value = Limit_text value }
           | None -> ());
          (match snapshot.individual_limit with
           | Some limit ->
               let value =
                 match limit.percent_remaining with
                 | Some percent_remaining ->
                     Limit_window
                       { percent_used = 100.0 -. percent_remaining;
                         less_than_one_percent_left =
                           limit.less_than_one_percent_left;
                         resets_at = limit.limit_resets_at;
                         details = Some limit.details }
                 | None ->
                     let reset =
                       Option.fold ~none:""
                         ~some:(fun at -> " (resets " ^ at ^ ")")
                         limit.limit_resets_at
                     in
                     Limit_text (limit.details ^ reset)
               in
               push
                 { field_id = Some ("monthly:" ^ snapshot.limit_id);
                   row_label = limit.label; row_value = value }
           | None -> ())
        end)
      ordered;
    if !rows = [] then Limits_unavailable
    else if !stale then Limits_stale !rows
    else Limits_available !rows
