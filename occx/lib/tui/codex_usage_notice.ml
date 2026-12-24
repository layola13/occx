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
          Printf.sprintf " \xc2\xb7 resets at %d:%02d %s" hour12
            tm.Unix.tm_min
            (if tm.Unix.tm_hour < 12 then "AM" else "PM")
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
