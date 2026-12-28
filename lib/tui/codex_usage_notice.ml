(* Composer usage hint (entry 150): quota notice above
   the fullscreen composer when no interaction takes
   priority. Upstream: app/composer_hints.rs gate +
   chatwidget/usage_notice.rs line builder at 52baeae.
   Rate-limit data is integrator supply (options.
   usage_notice); the gate and wording are tui-side.
   ococ reuse: none; new-written codex surface. *)

type notice = {
  label : string; (* e.g. "5h", "weekly", "monthly spend" *)
  used_percent : int;
  resets_at : float option; (* unix seconds *)
  turn_only : bool;
}

let warning_thresholds = [ 70; 85 ]

(* usage_notice.rs line: summary/compact forms, first
   fitting within max(width/2, compact width). *)
let line ~width ~now notice =
  if width <= 0 then None
  else
    let remaining =
      if notice.used_percent >= 100 then "<1%"
      else Printf.sprintf "%d%%" (100 - notice.used_percent)
    in
    let emphasis = if notice.used_percent >= 95 then "only " else "" in
    let summary =
      Printf.sprintf "\xe2\x9a\xa0 %s limit: %s%s left" notice.label
        emphasis remaining
    in
    let reset =
      match notice.resets_at with
      | Some ts when ts > now ->
          let tm = Unix.localtime ts in
          let hour12 =
            let h = tm.Unix.tm_hour mod 12 in
            if h = 0 then 12 else h
          in
          (* status/helpers.rs format_reset_timestamp:
             time today, else "time on D Mon" *)
          let now_tm = Unix.localtime now in
          let months =
            [| "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun";
               "Jul"; "Aug"; "Sep"; "Oct"; "Nov"; "Dec" |]
          in
          let date =
            if
              tm.Unix.tm_year = now_tm.Unix.tm_year
              && tm.Unix.tm_yday = now_tm.Unix.tm_yday
            then ""
            else
              Printf.sprintf " on %d %s" tm.Unix.tm_mday
                months.(tm.Unix.tm_mon)
          in
          Printf.sprintf " \xc2\xb7 resets at %d:%02d %s%s"
            hour12 tm.Unix.tm_min
            (if tm.Unix.tm_hour < 12 then "AM" else "PM")
            date
      | _ -> ""
    in
    let hint = if notice.turn_only then "" else " \xc2\xb7 /status" in
    let compact =
      Printf.sprintf "\xe2\x9a\xa0 %s %s left" notice.label remaining
    in
    let notice_width =
      min width
        (max (width / 2) (Codex_text.display_width compact))
    in
    let candidates =
      [ summary ^ reset ^ hint; summary ^ hint; summary; compact ]
    in
    match
      List.find_opt
        (fun candidate ->
          Codex_text.display_width candidate <= notice_width)
        candidates
    with
    | Some _ as found -> found
    | None ->
        if Codex_text.display_width compact <= width then
          Some compact
        else None

(* composer_hints.rs gate: no modal/popup, following
   the transcript, no active interaction/backtrack. *)
let gated_line ~width ~now ~modal_or_popup ~following
    ~active_interaction ~backtrack notice =
  if
    modal_or_popup || not following || active_interaction
    || backtrack
  then None
  else if width < 2 then None
  else line ~width:(width - 2) ~now notice

(* ---- UsageNoticeState (usage_notice.rs) ----
   Rolling windows retain omitted fields on sparse turn
   updates; a retained window above threshold is not
   cleared by a sparse drop below it (non-turn sources);
   credits suppress the notice; spend (monthly) wins
   ties against rolling. Root supplies snapshots. *)

type window = {
  window_used_percent : int;
  window_minutes : int option;
  window_resets_at : float option;
}

type snapshot = {
  snapshot_primary : window option;
  snapshot_secondary : window option;
  snapshot_credits_usable : bool option;
  snapshot_spend : (int * float) option;
    (* used percent, resets_at *)
  snapshot_plan_plus_or_team : bool;
}

type source = Account_usage | Rolling_update | Provider_turn

type state = {
  state_primary : window option;
  state_secondary : window option;
  state_spend : (int * float) option;
  state_credits_usable : bool;
  state_turn_only : bool;
  state_plan_plus_or_team : bool;
}

let empty_state =
  { state_primary = None; state_secondary = None;
    state_spend = None; state_credits_usable = false;
    state_turn_only = false; state_plan_plus_or_team = false }

let is_approximate minutes expected =
  float_of_int minutes >= float_of_int expected *. 0.95
  && float_of_int minutes <= float_of_int expected *. 1.05

let warning_threshold ~plan_plus_or_team window_minutes =
  if
    plan_plus_or_team
    &&
    match window_minutes with
    | Some minutes -> is_approximate minutes (5 * 60)
    | None -> false
  then 50
  else 75

let limit_label window_minutes is_secondary =
  let label =
    match window_minutes with
    | None -> None
    | Some minutes ->
        let minutes = max 0 minutes in
        if is_approximate minutes (5 * 60) then Some "5h"
        else if is_approximate minutes (24 * 60) then
          Some "daily"
        else if is_approximate minutes (7 * 24 * 60) then
          Some "weekly"
        else if is_approximate minutes (30 * 24 * 60) then
          Some "monthly"
        else if is_approximate minutes (365 * 24 * 60) then
          Some "annual"
        else None
  in
  Option.value label
    ~default:
      (if is_secondary then "secondary usage" else "usage")

let current_window state =
  if state.state_credits_usable then None
  else
    [ (state.state_secondary, true);
      (state.state_primary, false) ]
    |> List.filter_map (fun (window, secondary) ->
           Option.map (fun w -> (w, secondary)) window)
    |> List.filter (fun (window, _) ->
           window.window_used_percent
           >= warning_threshold
                ~plan_plus_or_team:
                  state.state_plan_plus_or_team
                window.window_minutes)
    |> List.fold_left
         (fun best candidate ->
           match best with
           | None -> Some candidate
           | Some (best_window, _) ->
               (* max_by_key: last equal wins (primary) *)
               if
                 (fst candidate).window_used_percent
                 >= best_window.window_used_percent
               then Some candidate
               else best)
         None

let notice_of_state ~now state =
  let spend =
    match state.state_spend with
    | Some (used, resets) when resets > now -> Some (used, resets)
    | _ -> None
  in
  match (spend, current_window state) with
  | Some (used, resets), rolling
    when (match rolling with
          | None -> true
          | Some (window, _) ->
              used >= window.window_used_percent) ->
      Some
        { label = "monthly spend"; used_percent = used;
          resets_at = Some resets; turn_only = false }
  | _, Some (window, secondary) ->
      Some
        { label = limit_label window.window_minutes secondary;
          used_percent = window.window_used_percent;
          resets_at = window.window_resets_at;
          turn_only = state.state_turn_only }
  | _, None -> None

let update state ~source snapshot =
  let rolling = source <> Account_usage in
  let turn_only = source = Provider_turn in
  let merge current incoming =
    if not rolling then incoming
    else
      match (current, incoming) with
      | _, None -> current
      | None, Some _ -> incoming
      | Some previous, Some window ->
          let window =
            { window with
              window_minutes =
                (match window.window_minutes with
                 | Some _ -> window.window_minutes
                 | None -> previous.window_minutes);
              window_resets_at =
                (match window.window_resets_at with
                 | Some _ -> window.window_resets_at
                 | None -> previous.window_resets_at) }
          in
          let threshold =
            warning_threshold
              ~plan_plus_or_team:
                snapshot.snapshot_plan_plus_or_team
              window.window_minutes
          in
          if
            (not turn_only)
            && previous.window_used_percent >= threshold
            && window.window_used_percent < threshold
          then current
          else Some window
  in
  { state_primary =
      merge state.state_primary snapshot.snapshot_primary;
    state_secondary =
      merge state.state_secondary snapshot.snapshot_secondary;
    state_spend =
      (match snapshot.snapshot_spend with
       | Some _ -> snapshot.snapshot_spend
       | None -> if rolling then state.state_spend else None);
    state_credits_usable =
      (match snapshot.snapshot_credits_usable with
       | Some usable -> usable
       | None ->
           if rolling then state.state_credits_usable else false);
    state_turn_only = turn_only;
    state_plan_plus_or_team =
      snapshot.snapshot_plan_plus_or_team }

(* Monthly spend warning thresholds 70/85: notice only
   at/above a threshold, history warning once per
   threshold crossing (caller tracks announced). *)
let spend_notice_of ~used_percent ~resets_at ~reached =
  if reached then None
  else
    match
      List.filter
        (fun threshold -> used_percent >= threshold)
        warning_thresholds
    with
    | [] -> None
    | _ -> Some (used_percent, resets_at)
