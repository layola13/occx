(* par513: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run: cli-rs mini
   prompt/status.rs + replay.rs Usage + shell.rs statusline input /
   summary / apply_usage_percent / usage_cache_label, ui/locale.rs
   cache_hit_percent, tui plugins/diffs/{base_branch,file_menu,
   load}.rs).

   Gap fixed: the mini statusline context and cost groups were
   never fed -- footer_lines was called without ~context/~cost and
   no usage was tracked at all, so the original's "N% ctx" /
   "12.3K (6%) · 99.5% cache" / "$1.23" groups and the Show
   status summary's usage details never appeared. Mini now ports
   the replay.rs usage tracker (step measurement replaces tokens
   and freezes percent against the model context limit,
   session.usage.updated moves only the authoritative cost, step
   costs sum into a fallback shown as max(session, fallback)),
   status.rs context_usage/money formatting, and shell.rs
   compact/full context pair; Mini_live seeds it from a resumed
   session, updates it at settle, and passes context/cost to the
   footer. The context group also survives shell mode (usage is
   filtered by details alone in shell.rs).

   Pinned, already matching: diff base short() strips one ref
   prefix, file-menu width/label, needs-base modes. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par513: " ^ name)

let tokens ?(input = 0.) ?(output = 0.) ?(reasoning = 0.)
    ?(cache_read = 0.) ?(cache_write = 0.) () : Message.tokens =
  { input; output; reasoning; cache_read; cache_write }

(* --- status.rs context_usage / money (its own unit cases) --- *)
let () =
  check "ctx plain" (Mini.context_usage_text 950 None = "950");
  check "ctx K percent"
    (Mini.context_usage_text 12_345 (Some 6) = "12.3K (6%)");
  check "ctx M threshold" (Mini.context_usage_text 999_950 None = "1.0M");
  check "ctx just under M"
    (Mini.context_usage_text 999_949 None = "999.9K");
  check "ctx K threshold" (Mini.context_usage_text 1000 None = "1.0K");
  check "ctx 999" (Mini.context_usage_text 999 None = "999");
  check "money half" (Mini.money_text 0.5 = "$0.50");
  check "money grouped" (Mini.money_text 1234.567 = "$1,234.57");
  check "money zero" (Mini.money_text 0. = "$0.00");
  check "money neg rounds to zero" (Mini.money_text (-0.001) = "$0.00");
  check "money neg" (Mini.money_text (-1.005) = "-$1.00" || Mini.money_text (-1.005) = "-$1.01");
  check "money millions" (Mini.money_text 1234567.89 = "$1,234,567.89");
  check "money cents pad" (Mini.money_text 1.1 = "$1.10")

(* --- replay.rs step.ended + apply_usage_percent --- *)
let () =
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:90_000. ~output:10_000. ())
      ~cost:(Some 0.2) ~limit:(Some 200_000)
  in
  (match tracker.Mini.tracker_last with
   | Some usage ->
       check "step tokens" (usage.Mini.usage_tokens = 100_000);
       check "step percent" (usage.Mini.usage_percent = Some 50);
       check "step cost" (usage.Mini.usage_cost = Some 0.2);
       check "step no cache" (usage.Mini.usage_cache_hit = None)
   | None -> check "step present" false);
  (* percent rounds half up: 1/200 = 0.5% -> 1 *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:1. ()) ~cost:None ~limit:(Some 200)
  in
  (match tracker.Mini.tracker_last with
   | Some usage -> check "percent half up" (usage.Mini.usage_percent = Some 1)
   | None -> check "percent present" false);
  (* no limit / zero limit: no percent *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:5000. ()) ~cost:None ~limit:None
  in
  (match tracker.Mini.tracker_last with
   | Some usage ->
       check "no limit no percent" (usage.Mini.usage_percent = None);
       check "context pair compact is base"
         (Mini.usage_context_pair usage = Some ("5.0K", "5.0K"))
   | None -> check "no limit present" false);
  (* zero total, no cost: nothing shows *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker ~tokens:(tokens ())
      ~cost:None ~limit:(Some 200_000)
  in
  check "zero step hidden" (tracker.Mini.tracker_last = None);
  (* zero total with cost: cost-only usage, context hidden *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker ~tokens:(tokens ())
      ~cost:(Some 0.1) ~limit:(Some 200_000)
  in
  (match tracker.Mini.tracker_last with
   | Some usage ->
       check "cost-only tokens" (usage.Mini.usage_tokens = 0);
       check "cost-only percent" (usage.Mini.usage_percent = None);
       check "cost-only pair" (Mini.usage_context_pair usage = None);
       check "cost-only text" (Mini.usage_cost_text usage = Some "$0.10")
   | None -> check "cost-only present" false);
  (* non-finite total clears the measurement *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:Float.infinity ()) ~cost:None
      ~limit:(Some 200_000)
  in
  check "infinite step hidden" (tracker.Mini.tracker_last = None);
  (* fractional total truncates *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:100.9 ()) ~cost:None ~limit:None
  in
  (match tracker.Mini.tracker_last with
   | Some usage -> check "total truncates" (usage.Mini.usage_tokens = 100)
   | None -> check "truncate present" false)

(* --- cache hit label (locale.rs, read only when cache.read > 0) --- *)
let () =
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:500. ~cache_read:99_500. ()) ~cost:None
      ~limit:(Some 200_000)
  in
  match tracker.Mini.tracker_last with
  | Some usage ->
      check "cache hit 99.5" (usage.Mini.usage_cache_hit = Some "99.5");
      check "context pair with cache"
        (Mini.usage_context_pair usage
         = Some ("50% ctx", "100.0K (50%) \u{b7} 99.5% cache"))
  | None -> check "cache present" false

(* --- fallback vs authoritative cost --- *)
let () =
  (* step costs sum into the fallback *)
  let tracker =
    Mini.empty_usage_tracker
    |> fun t ->
    Mini.usage_step t ~tokens:(tokens ~input:10. ()) ~cost:(Some 0.2)
      ~limit:None
    |> fun t ->
    Mini.usage_step t ~tokens:(tokens ~input:10. ()) ~cost:(Some 0.3)
      ~limit:None
  in
  (match tracker.Mini.tracker_last with
   | Some usage ->
       check "fallback sums"
         (match usage.Mini.usage_cost with
          | Some cost -> Float.abs (cost -. 0.5) < 1e-9
          | None -> false)
   | None -> check "fallback present" false);
  (* usage.updated sets the authoritative cost, keeps tokens/percent *)
  let tracker =
    Mini.usage_step Mini.empty_usage_tracker
      ~tokens:(tokens ~input:100_000. ()) ~cost:(Some 0.2)
      ~limit:(Some 200_000)
  in
  let tracker = Mini.usage_updated tracker ~cost:(Some 0.5) in
  (match tracker.Mini.tracker_last with
   | Some usage ->
       check "updated cost" (usage.Mini.usage_cost = Some 0.5);
       check "updated keeps percent" (usage.Mini.usage_percent = Some 50);
       check "updated keeps tokens" (usage.Mini.usage_tokens = 100_000)
   | None -> check "updated present" false);
  (* a later step never adds onto the authoritative cost:
     shown is max(session 0.5, fallback 0.2+0.1) *)
  let tracker =
    Mini.usage_step tracker ~tokens:(tokens ~input:10. ())
      ~cost:(Some 0.1) ~limit:None
  in
  (match tracker.Mini.tracker_last with
   | Some usage -> check "no double count" (usage.Mini.usage_cost = Some 0.5)
   | None -> check "no double present" false);
  (* usage.updated with nothing yet: no patch *)
  let tracker = Mini.usage_updated Mini.empty_usage_tracker ~cost:None in
  check "updated empty" (tracker.Mini.tracker_last = None);
  let tracker =
    Mini.usage_updated Mini.empty_usage_tracker ~cost:(Some 0.)
  in
  check "updated zero cost" (tracker.Mini.tracker_last = None);
  (* usage.updated cost alone shows cost with zero tokens *)
  let tracker =
    Mini.usage_updated Mini.empty_usage_tracker ~cost:(Some 1.25)
  in
  match tracker.Mini.tracker_last with
  | Some usage ->
      check "updated cost-only tokens" (usage.Mini.usage_tokens = 0);
      check "updated cost-only text"
        (Mini.usage_cost_text usage = Some "$1.25")
  | None -> check "updated cost-only present" false

(* --- Mini_live seeding + footer wiring --- *)
let () =
  let session = Session.create "ses_par513" in
  let state = Mini_live.create session in
  check "fresh session no usage"
    (state.Mini_live.usage.Mini.tracker_last = None);
  let session = Session.create ~cost:2.5 "ses_par513b" in
  ignore
    (Session.add_message session
       (Message.assistant_text ~agent:"build"
          ~model:{ Message.id = "m"; providerID = "p"; variant = None }
          ~tokens:(tokens ~input:12_345. ()) "hi"));
  let state = Mini_live.create session in
  (match state.Mini_live.usage.Mini.tracker_last with
   | Some usage ->
       check "seeded tokens" (usage.Mini.usage_tokens = 12_345);
       check "seeded cost" (usage.Mini.usage_cost = Some 2.5);
       check "seeded percent waits" (usage.Mini.usage_percent = None)
   | None -> check "seeded present" false);
  let status = Mini_live.footer_status state in
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length status
      && (String.sub status i (String.length needle) = needle || go (i + 1))
    in
    go 0
  in
  check "show status has context" (contains "12.3K");
  check "show status has cost" (contains "$2.50")

(* --- pinned diff helpers (base_branch.rs / file_menu.rs / load.rs) --- *)
let () =
  check "short heads"
    (Tui_feature.diff_base_short "refs/heads/main" = "main");
  check "short remotes"
    (Tui_feature.diff_base_short "refs/remotes/origin/main" = "origin/main");
  check "short bare" (Tui_feature.diff_base_short "main" = "main");
  check "short one strip only"
    (Tui_feature.diff_base_short "refs/heads/refs/remotes/main"
     = "refs/remotes/main");
  check "menu width" (Tui_feature.diff_menu_width ~terminal_width:80 = 19);
  check "menu width narrow"
    (Tui_feature.diff_menu_width ~terminal_width:10 = 10);
  check "menu label"
    (Tui_feature.diff_menu_label ~reviewed:false = "Mark complete"
    && Tui_feature.diff_menu_label ~reviewed:true = "Mark incomplete");
  check "needs base"
    (Tui_feature.diff_needs_base "branch"
    && Tui_feature.diff_needs_base "committed"
    && not (Tui_feature.diff_needs_base "working")
    && not (Tui_feature.diff_needs_base "turn"))

let () = print_endline "par513 ok"
