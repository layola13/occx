(* par211b: session-list pinned-global inclusion
   (component/dialog-session-list.tsx sessionMap + context/local.tsx
   pinned sync) and Go refusal notice wording
   (component/usage.tsx useLimitNotice/goNotice +
   util/usage-limits.ts). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par211b: " ^ name)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let starts_with prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let () =
  (* ---- pinned-global inclusion ---- *)
  let now = Message.now_ms () in
  let store = Session_store.create_store () in
  let add ?parent_id ?archived ~updated ~directory ~project_id id title =
    let session =
      Session.create ?parentID:parent_id ~projectID:project_id ~title
        ~location:{ Session.directory; workspaceID = None }
        ~time_created:updated ~time_updated:updated
        ?time_archived:(Option.map (fun () -> updated) archived)
        id
    in
    ignore (Session_store.put store session)
  in
  add ~updated:now ~directory:"/tmp/proj" ~project_id:"proj1" "ses_new_a"
    "New A";
  add ~updated:(Int64.sub now 1000L) ~directory:"/tmp/proj"
    ~project_id:"proj1" "ses_new_b" "New B";
  (* pins outside the newest page and outside the current directory *)
  add ~updated:(Int64.sub now 86_400_000L) ~directory:"/elsewhere"
    ~project_id:"proj2" "ses_old_pin" "Old pin";
  add ~archived:() ~updated:(Int64.sub now 172_800_000L)
    ~directory:"/elsewhere" ~project_id:"proj2" "ses_archived_pin"
    "Archived pin";
  add ~parent_id:"ses_new_a" ~updated:(Int64.sub now 259_200_000L)
    ~directory:"/elsewhere" ~project_id:"proj2" "ses_child_pin" "Child pin";
  let pinned =
    [
      "ses_archived_pin";
      "ses_old_pin";
      "ses_child_pin";
      "ses_missing_pin";
      "ses_old_pin";
    ]
  in
  (* page alone drops the old pins *)
  let page = Tui_wiring.sessions_of_store ~directory:"/tmp/proj" ~limit:2 store in
  check "page only newest"
    (List.map (fun (s : Tui_dialog.session_entry) -> s.id) page
    = [ "ses_new_a"; "ses_new_b" ]);
  (* pinned ids are fetched by id beyond the page, once each;
     unknown ids stay absent *)
  let entries =
    Tui_wiring.sessions_of_store ~directory:"/tmp/proj" ~limit:2 ~pinned store
  in
  let ids = List.map (fun (s : Tui_dialog.session_entry) -> s.id) entries in
  check "pinned beyond page included"
    (ids
    = [
        "ses_new_a";
        "ses_new_b";
        "ses_archived_pin";
        "ses_old_pin";
        "ses_child_pin";
      ]);
  (* dialog: pin outside current directory leads under Pinned with
     slot 1 (archived pin excluded from slots), archived/child pins
     never show *)
  let pinned =
    [ "ses_archived_pin"; "ses_old_pin"; "ses_child_pin"; "ses_missing_pin" ]
  in
  let options =
    Tui_dialog.session_options ~now_ms:now ~tabs_enabled:false ~pinned
      ~directory:"/tmp/proj" ~project_id:"proj1" ~filter:"" entries
  in
  let values = List.map (fun (i : Tui_dialog.item) -> i.value) options in
  check "old pin first" (List.hd values = "ses_old_pin");
  check "old pin category" ((List.hd options).category = Some "Pinned");
  check "old pin slot" ((List.hd options).gutter = Some "1");
  check "archived pin hidden" (not (List.mem "ses_archived_pin" values));
  check "child pin hidden" (not (List.mem "ses_child_pin" values));
  check "scoped rows follow" (List.tl values = [ "ses_new_a"; "ses_new_b" ]);
  (* search still gates the global pin *)
  let options =
    Tui_dialog.session_options ~now_ms:now ~tabs_enabled:false ~pinned
      ~directory:"/tmp/proj" ~project_id:"proj1" ~filter:"old pin" entries
  in
  check "search matches pin"
    (List.map (fun (i : Tui_dialog.item) -> i.value) options
    = [ "ses_old_pin" ]);
  let options =
    Tui_dialog.session_options ~now_ms:now ~tabs_enabled:false ~pinned
      ~directory:"/tmp/proj" ~project_id:"proj1" ~filter:"new a" entries
  in
  check "search excludes pin"
    (List.map (fun (i : Tui_dialog.item) -> i.value) options
    = [ "ses_new_a" ]);
  (* tabs enabled: pins do not lead *)
  let options =
    Tui_dialog.session_options ~now_ms:now ~tabs_enabled:true ~pinned
      ~directory:"/tmp/proj" ~project_id:"proj1" ~filter:"" entries
  in
  check "tabs hide pins"
    (List.map (fun (i : Tui_dialog.item) -> i.value) options
    = [ "ses_new_a"; "ses_new_b" ]);

  (* ---- Go refusal notice wording ---- *)
  let err type_ ?status ?retry ?body () : Message.error =
    {
      Message.type_;
      message = "raw";
      status;
      retryAfterMs = retry;
      response_body = body;
    }
  in
  let notice ?from_console ?served ?workspace_name error =
    Tui_screens.limit_notice ?from_console ?served ?workspace_name
      ~now_ms:0. ~model_name:"GPT 5.6 Sol" ~base_ms:1_000_000. error
  in
  let some name = function
    | Some value -> value
    | None -> failwith ("par211b: expected notice " ^ name)
  in
  (* go-active points at the model picker *)
  let n = some "go-active" (notice (err "provider.go-active" ())) in
  check "go-active title" (n.notice_title = "OpenCode Go is active");
  check "go-active body"
    (n.notice_body = "Switch to an OpenCode Go model with");
  check "go-active key" (n.notice_key = Some "/models");
  check "go-active links" (n.notice_links = []);
  (* go-limit refusal with an offered step *)
  let body =
    {|{"metadata":{"workspace":"wrk_1","limitName":"5 hour","resetsAt":"2026-11-01T12:00:00.000Z","action":{"kind":"extra_usage","url":"https://opencode.ai/console/wrk_1/go"}}}|}
  in
  let n =
    some "go-limit" (notice ~from_console:true (err "provider.go-limit" ~body ()))
  in
  check "go-limit title" (n.notice_title = "OpenCode Go 5-hour limit reached");
  check "go-limit resets" (starts_with "Resets " n.notice_body);
  check "go-limit body tail"
    (contains n.notice_body ". Switch to a free model with");
  check "go-limit no admin" (not (contains n.notice_body "owner or admin"));
  check "go-limit link"
    (n.notice_links
    = [ ("Turn on Use balance:", "https://opencode.ai/console/wrk_1/go") ]);
  (* go-limit refusal, no step offered: names who can take it *)
  let body = {|{"metadata":{"workspace":"wrk_1","limitName":"weekly"}}|} in
  let n = some "go-limit admin" (notice (err "provider.go-limit" ~body ())) in
  check "go-limit weekly title"
    (n.notice_title = "OpenCode Go weekly limit reached");
  check "go-limit admin body"
    (n.notice_body
    = "An owner or admin can turn on Use balance. Switch to a free model \
       with");
  (* go-limit without refusal metadata: Extra Usage fallback *)
  let body = {|{"limitName":"monthly","workspace":"org_9"}|} in
  let n = some "go-limit fallback" (notice (err "provider.go-limit" ~body ())) in
  check "go-limit fallback title"
    (n.notice_title = "OpenCode Go monthly usage limit reached");
  check "go-limit fallback body" (n.notice_body = "Switch to a free model with");
  check "go-limit fallback link"
    (n.notice_links
    = [
        ( "Or turn on Extra Usage on your Go page to keep going now:",
          "https://opencode.ai/console/org_9/go" );
      ]);
  let n = some "go-limit bare" (notice (err "provider.go-limit" ())) in
  check "go-limit bare title"
    (n.notice_title = "OpenCode Go usage limit reached");
  check "go-limit bare link"
    (snd (List.hd n.notice_links) = "https://opencode.ai/console");
  (* go-access reasons, plan naming, action labels *)
  let access reason extra =
    let body =
      Printf.sprintf
        {|{"metadata":{"workspace":"wrk_1","product":"go-plus","reason":"%s",%s"action":{"kind":"renew","url":"https://opencode.ai/console/wrk_1/go"}}}|}
        reason extra
    in
    some ("go-access " ^ reason) (notice (err "provider.go-access" ~body ()))
  in
  let n = access "ended" "" in
  check "ended title" (n.notice_title = "OpenCode Go Plus has ended");
  check "ended body"
    (n.notice_body
    = "Your sessions and settings are unchanged. Switch to a free model with");
  check "renew label" (fst (List.hd n.notice_links) = "Renew Go Plus:");
  let n = access "paused" "" in
  check "paused title" (n.notice_title = "OpenCode Go Plus is paused");
  check "paused body"
    (contains n.notice_body "It resumes on its own at the end of the pause.");
  let n = access "paused" {|"resumesAt":"2026-12-20T12:00:00.000Z",|} in
  check "paused until title"
    (n.notice_title = "OpenCode Go Plus is paused until Dec 20");
  check "paused until body" (contains n.notice_body "It resumes on its own then.");
  let body =
    {|{"metadata":{"reason":"lapsed","action":{"kind":"pay","url":"https://opencode.ai/console/wrk_1/go"},"secondary":{"kind":"update_payment","url":"https://opencode.ai/console/wrk_1/billing"}}}|}
  in
  let n = some "lapsed pay" (notice (err "provider.go-access" ~body ())) in
  check "lapsed title" (n.notice_title = "OpenCode Go is waiting for its renewal");
  check "lapsed pay body"
    (contains n.notice_body "Go comes back as soon as next month is paid.");
  check "lapsed links"
    (List.map fst n.notice_links
    = [ "Pay for next month:"; "Update payment method:" ]);
  let body =
    {|{"metadata":{"reason":"lapsed","action":{"kind":"update_payment","url":"https://opencode.ai/console/wrk_1/billing"}}}|}
  in
  let n = some "lapsed update" (notice (err "provider.go-access" ~body ())) in
  check "lapsed update body"
    (contains n.notice_body
       "Go comes back once the payment method is updated.");
  (* go-access without an offered step stays an error line *)
  check "go-access no links none"
    (notice
       (err "provider.go-access"
          ~body:{|{"metadata":{"workspace":"wrk_1","reason":"ended"}}|} ())
    = None);
  (* funding: 402 from Console, go_balance vs balance *)
  let body = {|{"metadata":{"workspace":"wrk_1","source":"go_balance"}}|} in
  let n =
    some "funding go_balance"
      (notice ~from_console:true (err "provider.quota" ~status:402 ~body ()))
  in
  check "funding title" (n.notice_title = "OpenCode Go limit used up");
  check "funding body"
    (n.notice_body
    = "Your balance has run out. An owner or admin can add balance. Switch \
       to a free model with");
  let body =
    {|{"metadata":{"workspace":"wrk_1","source":"balance","action":{"kind":"add_balance","url":"https://opencode.ai/console/wrk_1/billing"}}}|}
  in
  let n =
    some "funding balance"
      (notice ~from_console:true (err "provider.quota" ~status:402 ~body ()))
  in
  check "balance title" (n.notice_title = "Your balance is empty");
  check "balance body" (n.notice_body = "Switch to a free model with");
  check "balance link" (fst (List.hd n.notice_links) = "Add balance:");
  (* funding needs Console and a source *)
  check "funding not console none"
    (notice (err "provider.quota" ~status:402 ~body ()) = None);
  check "funding no source none"
    (notice ~from_console:true
       (err "provider.quota" ~status:402
          ~body:{|{"metadata":{"workspace":"wrk_1"}}|} ())
    = None);
  (* budget limits + retry reset *)
  let n =
    some "model budget"
      (notice (err "provider.model-budget-limit" ~retry:3_600_000 ()))
  in
  check "model budget title"
    (n.notice_title = "GPT 5.6 Sol usage limit reached");
  check "model budget body"
    (starts_with "Resets " n.notice_body
    && contains n.notice_body ". Switch model with");
  let n =
    some "budget"
      (notice
         (err "provider.budget-limit" ~retry:(46 * 86_400_000) ()))
  in
  check "budget title" (n.notice_title = "Usage limit reached");
  check "budget body stale retry ignored"
    (n.notice_body = "Paid models are paused. Switch to a free model with");
  (* 402 served by Console without refusal metadata: out of credits *)
  let n =
    some "credits"
      (notice ~served:true ~workspace_name:"Acme"
         (err "provider.quota" ~status:402 ()))
  in
  check "credits title" (n.notice_title = "Acme is out of credits");
  check "credits body"
    (n.notice_body
    = "Paid models are paused until an admin adds credits in OpenCode \
       Console.");
  check "credits no key" (n.notice_key = None);
  check "other error none" (notice (err "provider.rate-limit" ()) = None);
  (* usage-limits helpers *)
  check "window name" (Tui_screens.go_window_name (Some "5 hour") = Some "5-hour");
  check "action labels"
    (List.map (Tui_screens.go_action_label ~plan:"Go")
       [
         "renew";
         "pay";
         "update_payment";
         "resume";
         "extra_usage";
         "upgrade";
         "add_balance";
       ]
    = [
        "Renew Go";
        "Pay for next month";
        "Update payment method";
        "Resume Go";
        "Turn on Use balance";
        "Upgrade to Go Plus";
        "Add balance";
      ]);
  let local_ms year month day hour minute =
    let tm =
      {
        Unix.tm_sec = 0;
        tm_min = minute;
        tm_hour = hour;
        tm_mday = day;
        tm_mon = month - 1;
        tm_year = year - 1900;
        tm_wday = 0;
        tm_yday = 0;
        tm_isdst = false;
      }
    in
    fst (Unix.mktime tm) *. 1000.
  in
  check "format day" (Tui_screens.format_day (local_ms 2026 12 20 12 0) = "Dec 20");
  check "format reset midnight"
    (Tui_screens.format_reset ~now_ms:(local_ms 2026 10 1 9 0)
       (local_ms 2026 11 1 0 0)
    = "Nov 1");
  check "format reset day time"
    (Tui_screens.format_reset ~now_ms:(local_ms 2026 10 1 9 0)
       (local_ms 2026 11 1 15 30)
    = "Nov 1, 3:30 PM");
  check "format reset today"
    (Tui_screens.format_reset ~now_ms:(local_ms 2026 11 1 9 0)
       (local_ms 2026 11 1 15 30)
    = "3:30 PM today");

  (* ---- footer rendering ---- *)
  let footer error provider =
    let message =
      Message.assistant ~agent:"build" ~finish:"error" ~error
        ~model:{ Message.id = "m1"; providerID = provider; variant = None }
        []
    in
    Tui_message.assistant_footer_lines ~color:false ~width:100 message
    |> String.concat "\n"
  in
  let text = footer (err "provider.go-active" ()) "opencode" in
  check "footer go-active box" (contains text "  ┃ OpenCode Go is active");
  check "footer go-active body"
    (contains text "Switch to an OpenCode Go model with /models to continue.");
  check "footer go-active no error line" (not (contains text "Error:"));
  let text = footer (err "provider.go-limit" ()) "opencode-go" in
  check "footer go-limit title"
    (contains text "┃ OpenCode Go usage limit reached");
  check "footer go-limit link label"
    (contains text
       "Or turn on Extra Usage on your Go page to keep going now:");
  check "footer go-limit link" (contains text "https://opencode.ai/console");
  let text =
    footer
      { (err "provider.rate-limit" ()) with Message.message = "slow down" }
      "opencode"
  in
  check "footer plain error" (contains text "Error: slow down");
  print_endline "par211b ok"
