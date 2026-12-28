(* par423: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/usage.rs, dialogs/automations/format.rs
   + mod.rs, util/time.rs Zone::at, read as text only; par419
   items avoided).

   Gaps fixed:
   - Zone::at(at as i64) has no reading outside the years chrono
     represents (-262143..262142), saturating past the i64 range
     and reading NaN as the epoch. The automations dialog fell
     through none of that: a far relative date wrapped to the
     epoch's month-day, an expiry past the range still showed, a
     one-off schedule whose due instant had no reading never
     fell through to its wall clock or last run, and the next
     run read a wrapped date instead of the relative wording.
   - Usage format_reset reads "Invalid Date" for such an
     instant; the replica wrapped it through the C library to
     some other day. A wire resetsAt past the int range also
     wrapped through int_of_float to the epoch before it ever
     reached the dialog; it saturates now, keeping its sign.
   - Automations cut(): kept.trim_end() is Rust whitespace, so
     a no-break space or NEL before the ellipsis goes too; the
     replica stripped only space and tab. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par423: " ^ name)

let eq name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par423: %s: expected %S, got %S" name expected actual)

let row ?next_due_at ?last_run_at ?expires trigger : Tui_automations.row =
  {
    id = "auto1";
    name = "job";
    directory = "/tmp";
    trigger;
    action = Tui_automations.Shell "true";
    status = Tui_automations.Active;
    next_due_at;
    run_count = 1;
    last_run_at;
    last_outcome = None;
    last_output = None;
    expires;
    running = false;
  }

let utc = Tui_automations.Fixed 0
let huge = 1e16 (* year ~318k, past the chrono years *)
let now = 1_700_000_000_000.

(* --- automations Zone::at (format.rs) --- *)

let () =
  let relative at = Tui_automations.relative at now utc in
  eq "far future past chrono reads empty" "" (relative huge);
  eq "far past past chrono reads empty" "" (relative (-.huge));
  eq "infinite future reads empty" "" (relative Float.infinity);
  eq "infinite past reads empty" "" (relative Float.neg_infinity);
  eq "nan reads as the epoch" "Jan 1" (relative Float.nan);
  eq "ordinary far date stands" "Oct 15"
    (relative (now -. (30. *. 86_400_000.)));
  let next at full = Tui_automations.when_next at now utc full in
  eq "next past chrono is the relative wording" "" (next huge false);
  eq "next within the hour past chrono stays relative" "in 30m"
    (Tui_automations.when_next (huge +. 1_800_000.) huge utc true);
  eq "ordinary next stands" "in 30m" (next (now +. 1_800_000.) false);
  check "expiry past chrono is absent"
    (Tui_automations.expires_text
       (row ~expires:huge (Tui_automations.Every "1 hours"))
       utc
     = None);
  check "infinite expiry is absent"
    (Tui_automations.expires_text
       (row ~expires:Float.infinity (Tui_automations.Every "1 hours"))
       utc
     = None);
  eq "ordinary expiry stands" "Nov 14, 10:13 PM"
    (Option.value
       (Tui_automations.expires_text
          (row ~expires:now (Tui_automations.Every "1 hours"))
          utc)
       ~default:"");
  let schedule row = Tui_automations.schedule row utc in
  eq "due past chrono falls through to the wall clock"
    "Once, Dec 2, 10:00 AM"
    (schedule
       (row ~next_due_at:huge (Tui_automations.At "2026-12-02T10:00")));
  eq "due past chrono falls through to the last run"
    "Once, Nov 14, 10:13 PM"
    (schedule
       (row ~next_due_at:huge ~last_run_at:now
          (Tui_automations.At "whenever")));
  eq "due past chrono with nothing else reads as written"
    "Once, whenever"
    (schedule (row ~next_due_at:huge (Tui_automations.At "whenever")));
  eq "ordinary due stands" "Once, Nov 14, 10:13 PM"
    (schedule (row ~next_due_at:now (Tui_automations.At "whenever")))

(* --- automations cut trim_end (mod.rs) --- *)

let () =
  eq "nbsp before a kept ellipsis goes" "abc\xe2\x80\xa6"
    (Tui_automations.cut "abc\xc2\xa0\xe2\x80\xa6" 10);
  eq "nel before a cut ellipsis goes" "abc\xe2\x80\xa6"
    (Tui_automations.cut "abc\xc2\x85defghij" 5);
  eq "space before a cut ellipsis goes" "abc\xe2\x80\xa6"
    (Tui_automations.cut "abc defghij" 5);
  eq "uncut text stands" "abc" (Tui_automations.cut "abc" 10)

(* --- usage format_reset (dialogs/usage.rs) --- *)

let () =
  let reset ms = Tui_screens.format_reset ~now_ms:now ms in
  eq "infinite reset is invalid" "Invalid Date" (reset Float.infinity);
  eq "negative infinite reset is invalid" "Invalid Date"
    (reset Float.neg_infinity);
  eq "reset past chrono is invalid" "Invalid Date" (reset huge);
  eq "reset before chrono is invalid" "Invalid Date" (reset (-.huge));
  check "nan reset reads as the epoch, not invalid"
    (reset Float.nan <> "Invalid Date");
  check "reset today reads today"
    (let text = Tui_screens.format_reset ~now_ms:now now in
     String.length text > 6
     && String.sub text (String.length text - 6) 6 = " today");
  check "local reading truncates toward zero"
    (Tui_dialog.local_at_opt 1500.9 = Tui_dialog.local_at_opt 1500.);
  check "local reading of nan is the epoch"
    (Tui_dialog.local_at_opt Float.nan = Tui_dialog.local_at_opt 0.);
  check "local reading past chrono is none"
    (Tui_dialog.local_at_opt huge = None)

(* --- usage wire resetsAt saturation (schema Instant) --- *)

let () =
  let json =
    match
      Json.parse
        ({|{"workspace":{"id":"w1","usageURL":"https://127.0.0.1/w1"},|}^
        {|"go":{"rolling":{"percent":10,"limited":false,"resetsAt":1e30},|}^
        {|"weekly":{"percent":0,"limited":false,"resetsAt":0},|}^
        {|"monthly":{"percent":0,"limited":false,"resetsAt":0}},|}^
        {|"budgets":[{"id":"b1","limit":10,"spent":1,"scope":"each",|}^
        {|"per":"set","coverage":"all","models":[],"vendors":[],|}^
        {|"picked":false,"shared":false,"resetsAt":-1e30}]}|})
    with
    | Ok json -> json
    | Error error ->
        failwith ("par423: json: " ^ Json.error_to_string error)
  in
  match Usage_limits.info_of_json json with
  | None -> failwith "par423: expected usage info"
  | Some info ->
      (match info.go with
       | Some go ->
           check "go resetsAt saturates high"
             (go.rolling.resets_at = max_int)
       | None -> failwith "par423: expected go");
      (match info.budgets with
       | [ budget ] ->
           check "budget resetsAt saturates low"
             (budget.resets_at = min_int)
       | _ -> failwith "par423: expected one budget");
      (* and the dialog reads the saturated instant as invalid *)
      eq "saturated reset reads invalid" "Invalid Date"
        (Tui_screens.format_reset ~now_ms:now (float_of_int max_int))
