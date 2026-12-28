(* par339: dialogs/usage/connect rescan vs opencode v2.6.6
   (component/usage.tsx useUsageAlerts/limitLabel/DialogUsage,
   util/usage-limits.ts, core usage-limits.ts + plugin/provider/
   refresh.ts + opencode.ts register, integration.ts
   connection.resolve; read as text only).

   Gaps fixed:
   - useUsageAlerts was missing entirely: no low/reached toast for
     the selected model. Now the warned-once-per-model logic lives
     in Tui_screens.usage_alert, refresh_data evaluates it against
     the usage rows, and the toast action dispatches model.list /
     usage.show (toast action_command; click previously dropped
     every host action label on the floor).
   - ProviderRefresh was a noop at both usage call sites
     (~refresh:(fun _ -> ())). Now Provider_refresh is the
     register/request registry, the opencode plugin side registers
     a reload that re-reads the Console config when the catalog
     still lacks opencode-go, and usage announce requests it.
   - Usage reads bypassed connection.resolve: an expiring Console
     OAuth token was sent stale. Both the TUI fetch and the
     experimental.usage.limits route now resolve (refresh +
     persist) first, failures surfacing as Unavailable.
   - DialogUsage Go footer used Float.round (half away from zero)
     where the original is Math.round (half toward +infinity). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par339: " ^ name)

let alert warned level =
  Tui_screens.usage_alert ~warned ~provider_id:"opencode"
    ~model_id:"paid" ~model_name:"Paid Model" ~level ~left:"$0.50"
    ~resets:"Dec 20, 3:00 PM"

let () =
  (* plenty never warns and never marks *)
  let warned, toast = alert [] Tui_screens.Usage_plenty in
  check "plenty no toast" (toast = None && warned = []);
  (* low warns once, warning variant, View usage -> usage.show *)
  let warned, toast = alert [] Tui_screens.Usage_low in
  (match toast with
   | Some toast ->
       check "low title" (toast.toast_title = Some "Running low on Paid Model");
       check "low message"
         (toast.message = "$0.50 left \u{00b7} resets Dec 20, 3:00 PM");
       check "low variant" (toast.variant = Tui_screens.Toast_warning);
       check "low action"
         (toast.action_label = Some "View usage"
         && toast.action_command = Some "usage.show")
   | None -> failwith "par339: low toast missing");
  check "low warned key" (warned = [ "opencode/paid:low" ]);
  let warned', toast = alert warned Tui_screens.Usage_low in
  check "low once" (toast = None && warned' = warned);
  (* out shares the low warning, in either order *)
  let _, toast = alert warned Tui_screens.Usage_out in
  check "out after low silent" (toast = None);
  let warned_out, toast = alert [] Tui_screens.Usage_out in
  check "out warns as low"
    (toast <> None && warned_out = [ "opencode/paid:low" ]);
  (* reached is its own warning even after low fired *)
  let warned, toast = alert warned Tui_screens.Usage_reached in
  (match toast with
   | Some toast ->
       check "reached title"
         (toast.toast_title = Some "Paid Model limit reached");
       check "reached message" (toast.message = "Resets Dec 20, 3:00 PM");
       check "reached variant" (toast.variant = Tui_screens.Toast_error);
       check "reached action"
         (toast.action_label = Some "Switch model"
         && toast.action_command = Some "model.list")
   | None -> failwith "par339: reached toast missing");
  let _, toast = alert warned Tui_screens.Usage_reached in
  check "reached once" (toast = None);
  (* a different model warns independently *)
  let _, toast =
    Tui_screens.usage_alert ~warned ~provider_id:"opencode"
      ~model_id:"other" ~model_name:"Other" ~level:Tui_screens.Usage_low
      ~left:"$1" ~resets:"Dec 21"
  in
  check "other model warns" (toast <> None);

  (* ProviderRefresh: request with no registration is a noop;
     registered reload runs in the background; unregister removes
     only its own registration. *)
  Provider_refresh.request "par339-unregistered";
  let ran = ref 0 in
  let mutex = Mutex.create () in
  let bump () =
    Mutex.lock mutex;
    incr ran;
    Mutex.unlock mutex
  in
  let wait_ran target =
    let rec go tries =
      Mutex.lock mutex;
      let value = !ran in
      Mutex.unlock mutex;
      if value >= target then true
      else if tries = 0 then false
      else begin
        Thread.delay 0.01;
        go (tries - 1)
      end
    in
    go 200
  in
  let unregister = Provider_refresh.register "par339" bump in
  Provider_refresh.request "par339";
  check "refresh ran" (wait_ran 1);
  (* a newer registration wins; the stale unregister keeps it *)
  let unregister2 =
    Provider_refresh.register "par339" (fun () -> bump ())
  in
  unregister ();
  Provider_refresh.request "par339";
  check "newer registration survives stale unregister" (wait_ran 2);
  unregister2 ();
  Provider_refresh.request "par339";
  Thread.delay 0.05;
  Mutex.lock mutex;
  let value = !ran in
  Mutex.unlock mutex;
  check "unregistered request noop" (value = 2);
  (* a failing reload does not take the caller down *)
  let unregister =
    Provider_refresh.register "par339-fail" (fun () -> failwith "boom")
  in
  Provider_refresh.request "par339-fail";
  Thread.delay 0.05;
  unregister ();

  (* DialogUsage Go footer: Math.round semantics, incl. the
     negative-half edge the schema's Finite percent allows. *)
  let info percent =
    {
      Usage_limits.workspace_id = "wrk_1";
      workspace_name = None;
      usage_url = "https://opencode.ai/console/wrk_1/activity/overview";
      go =
        Some
          {
            Usage_limits.rolling =
              { percent; limited = false; resets_at = 0 };
            weekly = { percent = 0.; limited = false; resets_at = 0 };
            monthly = { percent = 0.; limited = false; resets_at = 0 };
          };
      budgets = [];
    }
  in
  let rolling_footer percent =
    let go, _, _ = Tui_data.usage_rows_of_info (info percent) in
    (List.hd go).Tui_dialogs.usage_footer
  in
  check "percent 99.5 rounds up" (rolling_footer 99.5 = Some "100% used");
  check "percent -0.5 rounds to 0" (rolling_footer (-0.5) = Some "0% used");
  check "percent -1.5 rounds to -1"
    (rolling_footer (-1.5) = Some "-1% used");

  (* limitLabel edges the alert verdict rides on: left exactly at
     one full-context request is low (not out), exactly three is
     plenty; a reached budget with money left on the binding limit
     still reads Limit reached. *)
  let model =
    {
      Tui_screens.limited_id = "paid";
      limited_provider_id = "opencode";
      limited_cost_input = [ 2. ];
      limited_context = 1_000_000;
    }
  in
  let usage left reached =
    {
      Tui_screens.usage_left = left;
      usage_reached = reached;
      usage_resets_at = 0;
      usage_limits = [];
    }
  in
  check "left = one request is low"
    (Tui_screens.usage_level_of (usage 2. false) model
    = Tui_screens.Usage_low);
  check "left = three requests is plenty"
    (Tui_screens.usage_level_of (usage 6. false) model
    = Tui_screens.Usage_plenty);
  check "reached label wins over left"
    (Tui_screens.limit_label (Some (usage 50. true)) model
    = Some ("Limit reached", true));
  print_endline "par339 ok"
