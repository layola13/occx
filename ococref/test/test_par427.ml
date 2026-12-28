(* par427: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/open.rs, dialogs/timeline.rs +
   dialogs/fork.rs, dialogs/session_list.rs, read as text only;
   par423 items avoided).

   Gaps fixed:
   - open.rs time_ago floors the minute span and casts to i64,
     saturating past the range and reading NaN as 0. The replica
     truncated through int_of_float, so an update far in the past
     (or an infinite/NaN stamp) wrapped back to "now" instead of
     the saturated year count.
   - timeline.rs time() is Zone::Local.at(created as i64)
     short_time, empty when the instant has no reading; the fork
     dialog's prompt rows share it. The replica read the footer
     through the C library, wrapping a far-out created to some
     other day's time.
   - open.rs / session_list.rs filter.trim() is Rust whitespace:
     a lone NEL filter is empty and a lone U+FEFF filter is a
     search. The replica trimmed JS-style in the open dialog's
     recents widening and the session list's loading/searching
     choice, exactly backwards. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par427: " ^ name)

let eq name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par427: %s: expected %S, got %S" name expected actual)

(* --- open time_ago (dialogs/open.rs) --- *)

let () =
  let ago now ts = Tui_screens.open_time_ago ~now_ms:now ts in
  eq "under a minute" "now" (ago 1_000_000. 999_000.);
  eq "future" "now" (ago 0. 3_600_000.);
  eq "minutes floor" "1m" (ago 119_999. 0.);
  eq "hours" "1h" (ago 3_600_000. 0.);
  eq "days" "29d" (ago (86_400_000. *. 29.) 0.);
  eq "months" "1mo" (ago (86_400_000. *. 40.) 0.);
  eq "years" "2y" (ago (86_400_000. *. 800.) 0.);
  (* NaN reads as 0 minutes; a span past i64 saturates at
     i64::MAX minutes = 17548272520652 years *)
  eq "nan stamp" "now" (ago 1_700_000_000_000. Float.nan);
  eq "nan now" "now" (ago Float.nan 0.);
  eq "infinite past saturates" "17548272520652y"
    (ago 1_700_000_000_000. Float.neg_infinity);
  eq "huge past saturates" "17548272520652y" (ago 1e30 0.);
  eq "infinite future" "now" (ago 0. Float.infinity)

(* --- timeline/fork footer time (dialogs/timeline.rs) --- *)

let () =
  let time = Tui_dialog.timeline_time in
  eq "past chrono years is empty" "" (time 1e16);
  eq "far past is empty" "" (time (-1e16));
  eq "infinite is empty" "" (time Float.infinity);
  eq "nan reads as the epoch" (time 0.) (time Float.nan);
  check "epoch has a reading" (time 0. <> "");
  (* an ordinary instant matches the local wall clock *)
  let ms = 1_700_000_000_000. in
  let tm = Unix.localtime (ms /. 1000.) in
  let hour12 = match tm.Unix.tm_hour mod 12 with 0 -> 12 | h -> h in
  eq "ordinary time"
    (Printf.sprintf "%d:%02d %s" hour12 tm.Unix.tm_min
       (if tm.Unix.tm_hour < 12 then "AM" else "PM"))
    (time ms);
  (* sub-minute truncation toward zero, as `created as i64` *)
  eq "fractional ms truncates" (time 60_000.) (time 60_000.9)

(* --- open filter trim (dialogs/open.rs) --- *)

let session id updated : Tui_screens.open_session =
  {
    session_id = id;
    title = "t-" ^ id;
    directory = "/home/u/proj";
    project_name = Some "proj";
    project_canonical = Some "/home/u/proj";
    updated_ms = updated;
    attention = false;
    running = false;
    in_tab = false;
    parent_id = None;
    archived = false;
  }

let () =
  let current =
    { (session "cur" 300.) with attention = true; in_tab = true }
  in
  let other = { (session "oth" 200.) with attention = true; in_tab = true } in
  let plain = session "pln" 100. in
  let ids filter =
    Tui_screens.open_visible_sessions ~current_id:"cur" ~filter
      ~matched_id:None [ current; other; plain ]
    |> List.map (fun s -> s.Tui_screens.session_id)
  in
  (* Rust trim: NEL alone is an empty filter, so recents rules
     apply and the current attention tab stays out *)
  check "nel filter is recents" (ids "\u{0085}" = [ "oth"; "pln" ]);
  check "nel around spaces is recents" (ids " \u{0085} " = [ "oth"; "pln" ]);
  (* U+FEFF is not Rust whitespace: it is a search, widening to
     every session *)
  check "feff filter widens" (List.length (ids "\u{feff}") = 3);
  check "empty filter is recents" (ids "" = [ "oth"; "pln" ])
