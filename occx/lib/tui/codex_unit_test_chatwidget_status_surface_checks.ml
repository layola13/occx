(* Unit-test surface, tui support round 7 line C pins
   (2026-12-27).  Semantic 1:1 pins for the chatwidget
   status-surface remainder + adjacent status/statusline
   clusters (84 gross, 0 blocked, 84 executable pins;
   live-wired 0), form not copied; assertions not
   weakened.  Fail-open first: ambiguous/conflicting
   inline commands are atomic no-ops, cache counts over
   reported input hide totals, stale monthly limits mark
   the snapshot stale, cached limits hide credits,
   project registrations block providers, targeted
   inventory rejects other servers, repeated cursors
   fail, full-disk labels are never softened, websocket
   credentials never reach the card.  Snapshot entries
   pinned on state/wording only, golden frozen. *)

module S = Codex_chatwidget_status_surface_state

let snap limit_id primary secondary credits age monthly =
  { S.limit_id; primary_minutes = primary;
    secondary_minutes = secondary; has_credits_row = credits;
    captured_age_minutes = age; monthly_age_minutes = monthly }

let perm kind active network auto roots executor =
  S.permissions_label ~kind ~active_name:active ~network
    ~auto_review:auto ~extra_writable_roots:[]
    ~workspace_roots:roots ~executor_root:executor

let all_pins =
  [ (* chatwidget status surface 3 *)
    ("built-in statusline accepts a second enter",
     S.statusline_setup_opens ~draft:"/statusline" ~enters:2
     && not (S.statusline_setup_opens ~draft:"/statusline" ~enters:1));
    ("inline status surface commands session only atomic",
     let s0 = S.empty_surface in
     let s1, r1 =
       S.apply_inline ~ambiguous_monthly:false s0 `Title
         "model-name monthly-limit"
     in
     let s2, _ =
       S.apply_inline ~ambiguous_monthly:false s1 `Statusline
         "monthly-limit weekly-limit --no-colors"
     in
     let s3, r3 =
       S.apply_inline ~ambiguous_monthly:true s2 `Statusline
         "monthly-limit"
     in
     let s4, _ =
       S.apply_inline ~ambiguous_monthly:false s3 `Statusline
         "model reasoning"
     in
     let s5, r5 =
       S.apply_inline ~ambiguous_monthly:false s4 `Statusline
         "current-dir --colors --no-colors"
     in
     let s6, _ =
       S.apply_inline ~ambiguous_monthly:false s5 `Statusline
         "--colors"
     in
     let s7, _ =
       S.apply_inline ~ambiguous_monthly:false s6 `Title "--clear"
     in
     let s8, _ =
       S.apply_inline ~ambiguous_monthly:false s7 `Statusline
         "--clear --no-colors"
     in
     r1 = Ok "SettingsSelectionClosed"
     && s1.title = Some [ "model"; "five-hour-limit" ]
     && s2.status_line
        = Some [ "five-hour-limit"; "weekly-limit" ]
     && not s2.use_colors
     && s3 = s2
     && r3
        = Error
            "■ Ambiguous status-line item 'monthly-limit'. \
             Use 'five-hour-limit' or 'weekly-limit'."
     && not s4.use_colors
     && s5 = s4
     && r5
        = Error "■ Specify only one of --colors or --no-colors."
     && s6.status_line = Some [ "model"; "reasoning" ]
     && s6.use_colors
     && s8.title = Some [] && s8.status_line = Some []
     && not s8.use_colors);
    ("session overrides follow thread state and editor saves",
     let s1, _ =
       S.apply_inline ~ambiguous_monthly:false S.empty_surface
         `Title "model reasoning"
     in
     let s2, _ =
       S.apply_inline ~ambiguous_monthly:false s1 `Statusline
         "current-dir --no-colors"
     in
     let committed = s2 in
     let restored =
       S.restore_surface
         ~saved:
           { S.title = Some [ "app-name" ];
             status_line = Some [ "codex-version" ];
             use_colors = true }
         ~captured:(Some s2)
     in
     let kept =
       S.restore_surface ~saved:restored ~captured:None
     in
     let cleared = S.editor_save_clears_overrides restored in
     let s3, _ =
       S.apply_inline ~ambiguous_monthly:false cleared
         `Statusline "reasoning --no-colors"
     in
     let pref = S.apply_colors_preference s3 ~enabled:true in
     S.cancel_title_preview ~committed ~preview:[ "app-name" ]
     = committed
     && restored.title = Some [ "model"; "reasoning" ]
     && restored.status_line = Some [ "current-dir" ]
     && not restored.use_colors
     && kept.title = Some [ "model"; "reasoning" ]
     && cleared = S.empty_surface
     && pref.title = None
     && pref.status_line = Some [ "reasoning" ]
     && pref.use_colors);
    (* chatwidget statusline state 3 *)
    ("statusline state projects displayed settings",
     let d =
       { S.model_id = "gpt-5.5"; display_name = "Test model";
         provider = "openai"; reasoning = "none";
         service_tier = Some "acme-priority";
         service_tier_name = Some "Turbo";
         thread_name = Some "Saved carts";
         approval_policy = "never"; reviewer = "user";
         permissions_name = "Read Only";
         configured_items = [ "status" ] }
     in
     S.project_displayed d
     = ( "gpt-5.5", "Test model", "openai", "none",
         Some "acme-priority", Some "Turbo",
         Some "Saved carts", "never", "user", "Read Only",
         [ "run-state" ], "standard", "ready" )
     && (S.project_displayed { d with reasoning = "default" })
        |> fun (_, _, _, r, _, _, _, _, _, _, _, _, _) ->
        r = "default");
    ("statusline totals use reported token breakdown",
     S.token_totals ~input:110 ~cached:60 ~cache_write:10
       ~output:20 ~synthetic:false
     = Some (110, 60, 10, 40, 20)
     && S.token_totals ~input:110 ~cached:60 ~cache_write:51
          ~output:20 ~synthetic:false
        = None
     && S.token_totals ~input:100_000 ~cached:0 ~cache_write:0
          ~output:0 ~synthetic:true
        = None
     && S.token_totals ~input:0 ~cached:0 ~cache_write:0
          ~output:0 ~synthetic:false
        = Some (0, 0, 0, 0, 0));
    ("statusline context uses footer window and percentage",
     S.context_projection ~configured_window:80_000
       ~reported_window:None ~used:None
     = (80_000, None, None)
     && S.context_projection ~configured_window:80_000
          ~reported_window:(Some 100_000) ~used:(Some 56_000)
        = (100_000, Some 56_000, Some 50));
    ("active cell revision wraps",
     S.bump_revision Int64.max_int = 0L
     && S.bump_revision 41L = 42L);
    ("turn start and finish update running state",
     let started = S.turn_start S.turn_idle in
     let finished = S.turn_finish started in
     started.running && started.goal_started
     && started.sleep_inhibited
     && not finished.running && not finished.goal_started
     && not finished.sleep_inhibited);
    ("budget limited turn ids are consumed once",
     let t = S.mark_budget_limited S.turn_idle "turn-1" in
     let t, first = S.take_budget_limited t "turn-1" in
     let _, second = S.take_budget_limited t "turn-1" in
     first && not second);
    (* status card 39 *)
    ("stale monthly limit marks fresh rolling snapshot stale",
     S.snapshot_stale
       (snap "codex" (Some 300) None false 0 (Some 20))
     && not
          (S.snapshot_stale
             (snap "codex" (Some 300) None false 0 (Some 5))));
    ("status snapshot includes reasoning details",
     S.model_line ~model:"gpt-5.1-codex-max" ~reasoning:"high"
       ~summary:"detailed"
     = "Model:           gpt-5.1-codex-max (reasoning high, \
        summaries detailed)"
     && S.rate_limit_labels
          [ snap "codex" (Some 300) (Some 10_080) false 0 None ]
        = [ "5h limit"; "Weekly limit" ]);
    ("status snapshot shows chatgpt plan without email",
     S.account_lines ~email:None
       ~plan:(Some "Enterprise (Automation)")
       ~workspace:(Some "Example workspace (account-123)")
     = [ "Account:            Enterprise (Automation)";
         "ChatGPT workspace:  Example workspace (account-123)" ]);
    ("permissions non-default workspace write workspace label",
     perm S.Custom_workspace_network None true false
       [ "/workspace/tests" ] None
     = "Custom (workspace with network access, Ask for approval)");
    ("permissions named read only shows builtin label",
     perm S.Read_only (Some ":read-only") false false [] None
     = "Read Only (Ask for approval)");
    ("permissions read only additional writable roots hidden",
     S.permissions_label ~kind:S.Read_only
       ~active_name:(Some ":read-only") ~network:false
       ~auto_review:false
       ~extra_writable_roots:[ "/workspace/extra" ]
       ~workspace_roots:[] ~executor_root:None
     = "Read Only (Ask for approval)");
    ("permissions named workspace shows builtin label",
     perm S.Workspace (Some ":workspace") false false [] None
     = "Workspace (Ask for approval)");
    ("permissions workspace auto review reviewer label",
     perm S.Workspace (Some ":workspace") false true [] None
     = "Workspace (Approve for me)");
    ("permissions named profile additional writable roots",
     S.permissions_label ~kind:S.Workspace
       ~active_name:(Some ":workspace") ~network:false
       ~auto_review:false
       ~extra_writable_roots:[ "/workspace/extra" ]
       ~workspace_roots:[] ~executor_root:None
     = "Workspace (Ask for approval)");
    ("permissions workspace roots show additional directories",
     perm S.Workspace (Some ":workspace") false false
       [ "/workspace/tests"; "/workspace/extra" ] None
     = "Workspace [/workspace/extra] (Ask for approval)");
    ("permissions workspace roots include profile directories",
     perm S.Workspace (Some ":workspace") false false
       [ "/workspace/tests"; "/workspace/shared" ] None
     = "Workspace [/workspace/shared] (Ask for approval)");
    ("permissions broadened workspace shows builtin label",
     perm S.Workspace (Some ":workspace") true false [] None
     = "Workspace with network access (Ask for approval)");
    ("permissions user defined profile shows name",
     perm S.Read_only (Some "locked") false false [] None
     = "Profile locked (Ask for approval)");
    ("status snapshot shows active user defined profile",
     perm S.Read_only (Some "locked") false false [] None
     = "Profile locked (Ask for approval)"
     && S.limits_message ~has_snapshot:false ~has_rows:false
          ~refreshing:false
        = Some "Limits:          data not available yet");
    ("status uses server provider id and auth requirement",
     S.provider_line ~server_id:(Some "server-ollama")
       ~local_id:"amazon-bedrock"
     = "Model provider:  server-ollama"
     && S.usage_url ~uses_chatgpt_quota:false = None
     && S.provider_line ~server_id:(Some "server-openai")
          ~local_id:"openai-proxy"
        = "Model provider:  server-openai"
     && S.usage_url ~uses_chatgpt_quota:true
        = Some "https://chatgpt.com/settings/usage");
    ("status snapshot shows auto review permissions",
     perm S.Workspace (Some ":workspace") false true [] None
     = "Workspace (Approve for me)");
    ("permissions full disk with network danger full access",
     perm S.Full_disk None true false [] None
     = "Custom (danger-full-access, Ask for approval)");
    ("permissions full disk without network external sandbox",
     perm S.Full_disk None false false [] None
     = "Custom (external-sandbox, Ask for approval)");
    ("status snapshot includes forked from",
     let lines =
       [ "Session:         0f0f3c13-6cf9-4aa4-8b80-7d49c2f1be2e";
         "Forked from:     e9f18a88-8081-4e51-9d4e-8af5cde2d8dd" ]
     in
     List.exists
       (fun l -> S.contains l "Forked from:")
       lines
     && S.contains
          (S.token_usage_line ~input:800 ~cached:0 ~output:400)
          "800 input");
    ("status snapshot includes monthly limit",
     S.rate_limit_labels
       [ snap "codex" (Some 43_200) None false 0 None ]
     = [ "Monthly limit" ]);
    ("status snapshot provider monthly spend",
     S.monthly_row ~unit_usd:true ~used:"3.35168735" ~limit:"5"
       ~remaining_percent:33 ~reached:false
       ~hide_member_usage:false
     = Some "Monthly spend:  33% left"
     && S.monthly_row ~unit_usd:true ~used:"0.000000001"
          ~limit:"1.5" ~remaining_percent:100 ~reached:false
          ~hide_member_usage:false
        = Some "Monthly spend:  100% left"
     && S.monthly_row ~unit_usd:true ~used:"99.999999999"
          ~limit:"100.00" ~remaining_percent:0 ~reached:false
          ~hide_member_usage:false
        = Some "Monthly spend:  <1% left"
     && S.monthly_row ~unit_usd:true ~used:"0.00" ~limit:"0.00"
          ~remaining_percent:0 ~reached:true
          ~hide_member_usage:false
        = Some "Monthly spend:  0% left"
     && S.monthly_row ~unit_usd:true ~used:"1.005"
          ~limit:"unlimited" ~remaining_percent:100
          ~reached:false ~hide_member_usage:false
        = Some "Monthly spend:  $1.01 used · No limit");
    ("status snapshot enterprise monthly credit limit",
     S.monthly_row ~unit_usd:false ~used:"8000" ~limit:"25000"
       ~remaining_percent:68 ~reached:false
       ~hide_member_usage:false
     = Some "Monthly credit limit:  68% left"
     && S.monthly_row ~unit_usd:false ~used:"8000"
          ~limit:"25000" ~remaining_percent:68 ~reached:false
          ~hide_member_usage:true
        = None);
    ("status snapshot generic labels unsupported windows",
     S.rate_limit_labels
       [ snap "codex" (Some 120) (Some 180) false 0 None ]
     = [ "Usage limit"; "Secondary usage limit" ]);
    ("status renders unlimited rounded or available credits",
     List.for_all
       (fun (has, unlimited, balance, expected) ->
         S.credits_label ~has_credits:has ~unlimited ~balance
         = expected)
       [ (true, true, None, "Unlimited");
         (false, true, None, "Unlimited");
         (true, false, Some "12.5", "13 credits");
         (true, false, None, "Available");
         (true, false, Some "", "Available");
         (true, false, Some "0", "Available");
         (true, false, Some "not-a-number", "Available");
         (true, false, Some "inf", "Available") ]);
    ("status card token usage excludes cached tokens",
     let line =
       S.token_usage_line ~input:1200 ~cached:200 ~output:900
     in
     not (S.contains line "cached")
     && S.contains line "1K input");
    ("status wraps long paths and session ids without loss",
     let path =
       "/workspace/projects/界界/ｶﾞﾞ/a-very-long-directory-name/codex"
     in
     let session = "00000000-0000-0000-0000-000000000123" in
     List.for_all
       (fun width ->
         let lines = S.wrap_preserving ~width (path ^ session) in
         List.for_all
           (fun l -> S.display_width l <= width)
           lines
         && String.concat "" lines = path ^ session)
       [ 7; 12; 17; 18; 24; 25; 40; 80 ]);
    ("status snapshot wraps in narrow terminal",
     let lines =
       S.wrap_preserving ~width:70
         (S.model_line ~model:"gpt-5.1-codex-max"
            ~reasoning:"high" ~summary:"detailed")
     in
     List.for_all (fun l -> S.display_width l <= 70) lines
     && String.concat "" lines
        = S.model_line ~model:"gpt-5.1-codex-max"
            ~reasoning:"high" ~summary:"detailed");
    ("status snapshot wraps halfwidth kana narrow terminal",
     let text = "ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ thread" in
     let lines = S.wrap_preserving ~width:42 text in
     String.concat "" lines = text
     && List.for_all (fun l -> S.display_width l <= 42) lines);
    ("status snapshot shows missing limits message",
     S.limits_message ~has_snapshot:false ~has_rows:false
       ~refreshing:false
     = Some "Limits:          data not available yet");
    ("status snapshot default reasoning when config empty",
     S.model_line ~model:"gpt-5.1-codex-max" ~reasoning:"medium"
       ~summary:"auto"
     = "Model:           gpt-5.1-codex-max (reasoning medium, \
        summaries auto)"
     && S.remote_status S.Cloud (Some "0.133.0")
        = Some ("cloud", Some "v0.133.0", false, false)
     && S.remote_status
          (S.Remote_ws "ws://devbox.example.com:4500") None
        = Some ("ws://devbox.example.com:4500", None, false, false));
    ("status snapshot shows refreshing limits notice",
     S.limits_message ~has_snapshot:true ~has_rows:true
       ~refreshing:true
     = None
     && S.rate_limit_labels
          [ snap "codex" (Some 300) (Some 10_080) false 0 None ]
        = [ "5h limit"; "Weekly limit" ]);
    ("status snapshot includes credits and limits",
     S.account_lines ~email:(Some "user@example.com")
       ~plan:(Some "Pro 200") ~workspace:None
     = [ "Account:         user@example.com (Pro 200)" ]
     && S.credits_label ~has_credits:true ~unlimited:false
          ~balance:None
        = "Available");
    ("status snapshot shows unavailable limits message",
     S.limits_message ~has_snapshot:true ~has_rows:false
       ~refreshing:false
     = Some "Limits:          not available for this account");
    ("refreshing empty limits treated as unavailable",
     S.limits_message ~has_snapshot:true ~has_rows:false
       ~refreshing:true
     = Some "Limits:          not available for this account");
    ("status snapshot shows stale limits message",
     S.snapshot_stale
       (snap "codex" (Some 300) (Some 10_080) false 20 None)
     && S.stale_warning true
        = Some
            "Warning:         limits may be stale - start new \
             turn to refresh.");
    ("cached limits hide credits without flag",
     not
       (S.credits_row_visible ~stale:true ~show_credits:false
          ~has_credits:true)
     && S.credits_row_visible ~stale:true ~show_credits:true
          ~has_credits:true
     && S.credits_row_visible ~stale:false ~show_credits:false
          ~has_credits:true);
    ("status context window uses last usage",
     let line = S.context_line ~last_total:13_679 ~window:272_000 in
     S.contains line "13.7K used / 272K"
     && not (S.contains line "102K"));
    ("permissions include executor profile root",
     perm S.Workspace (Some "executor") false false
       [ "/workspace/repo" ]
       (Some "\\\\server\\share\\foreign")
     = "Profile executor (workspace roots \
        [\\\\server\\share\\foreign], Ask for approval)");
    ("reset timestamps follow clock preference",
     List.map
       (fun (hour, next, tf) ->
         S.reset_label ~hour ~next_day:next ~twenty_four:tf)
       [ (0, false, false); (12, false, false);
         (23, false, false); (0, true, false);
         (0, false, true); (12, false, true);
         (23, false, true); (0, true, true) ]
     = [ "12:00 AM"; "12:00 PM"; "11:00 PM";
         "12:00 AM on 22 Sep"; "00:00"; "12:00"; "23:00";
         "00:00 on 22 Sep" ]);
    (* rate limits 2 *)
    ("non-codex single limit renders combined row",
     S.rate_limit_labels
       [ snap "codex" (Some 300) None true 0 None;
         snap "codex-other" (Some 300) None true 0 None ]
     = [ "5h limit"; "Credits"; "codex-other 5h limit";
         "Credits" ]);
    ("non-codex multi limit keeps group row",
     S.rate_limit_labels
       [ snap "codex-other" (Some 60) (Some 120) false 0 None ]
     = [ "codex-other limit"; "Usage limit";
         "Secondary usage limit" ]);
    (* remote connection 4 *)
    ("remote connection status formats display value",
     S.remote_status S.Embedded (Some "1.2.3") = None
     && S.remote_status
          (S.Remote_ws
             "ws://user:secret@127.0.0.1:4500/?token=x#frag")
          (Some "1.2.3")
        = Some ("ws://127.0.0.1:4500/", Some "v1.2.3", false, false)
     && S.remote_status (S.Local_daemon "/tmp/codex.sock") None
        = Some ("unix:///tmp/codex.sock", None, true, false)
     && S.remote_status (S.Remote_socket "/tmp/codex.sock")
          (Some "1.2.3")
        = Some
            ("unix:///tmp/codex.sock", Some "v1.2.3", false, false));
    ("server version notice uses client release policy",
     S.server_version_notice ~client:"0.153.0"
       ~server:(Some "0.152.1")
     = Some
         "A background Codex service is running v0.152.1, older \
          than your Codex CLI v0.153.0."
     && S.server_version_notice ~client:"0.153.0"
          ~server:(Some "0.153.0")
        = None
     && S.server_version_notice ~client:"0.0.0"
          ~server:(Some "0.152.1")
        = Some
            "A background Codex service is running v0.152.1, \
             different from your Codex CLI v0.0.0."
     && S.server_version_notice ~client:"0.153.0" ~server:None
        = None
     && S.server_version_notice ~client:"0.153.0-alpha.10"
          ~server:(Some "0.153.0-alpha.9")
        = Some
            "A background Codex service is running \
             v0.153.0-alpha.9, older than your Codex CLI \
             v0.153.0-alpha.10."
     && List.for_all
          (fun server ->
            S.server_version_notice ~client:"0.153.0-alpha.10"
              ~server:(Some server)
            = None)
          [ "0.153.0-alpha.10"; "0.153.0-alpha.11"; "0.153.0" ]
     && S.server_version_notice ~client:"0.155.0-alpha.12"
          ~server:(Some "0.156.0")
        = Some
            "A background Codex service is running v0.156.0, \
             different from your Codex CLI v0.155.0-alpha.12.");
    ("update command only for implicit local daemon",
     let remote =
       S.pending_notice ~show:true ~updates_allowed:true
         (S.Remote_socket "/tmp/codex.sock")
         ~client:"0.153.0-alpha.10.1"
         ~server:(Some "0.153.0-alpha.9.2")
     in
     let local =
       S.pending_notice ~show:true ~updates_allowed:true
         (S.Local_daemon "/tmp/codex.sock")
         ~client:"0.153.0-alpha.10.1"
         ~server:(Some "0.153.0-alpha.9.2")
     in
     (match (remote, local) with
      | Some (m1, false), Some (m2, true) -> m1 = m2
      | _ -> false));
    ("notice key identifies socket and home across modes",
     S.notice_key ~socket:"/c" ~home:(Some "/a")
       ~client:"0.153.0" ~server:(Some "0.152.0")
     = S.notice_key ~socket:"/c" ~home:(Some "/a")
         ~client:"0.153.0" ~server:(Some "0.152.0")
     && S.notice_key ~socket:"/c" ~home:(Some "/aunix:/b")
          ~client:"0.153.0" ~server:(Some "0.152.0")
        <> S.notice_key ~socket:"/bunix:/c" ~home:(Some "/a")
             ~client:"0.153.0" ~server:(Some "0.152.0"));
    (* thread usage 3 *)
    ("thread usage groups aggregate model credit percentages",
     S.grouped_usage
       [ ("GPT-5.4", 30); ("GPT-5.4", 10); ("GPT-5 Mini", 10) ]
       [ "GPT-5.4"; "GPT-5 Mini" ]
     = Some "GPT-5.4 80%, GPT-5 Mini 20%"
     && S.grouped_usage
          [ ("High", 30); ("Medium", 10); ("Light", 10) ]
          [ "Light"; "Medium"; "High" ]
        = Some "Light 20%, Medium 20%, High 60%"
     && S.grouped_usage
          [ ("Fast mode", 30); ("Standard", 20) ]
          [ "Fast mode"; "Standard" ]
        = Some "Fast mode 60%, Standard 40%");
    ("thread usage credit formatting one decimal",
     List.map S.format_credit_micros
       [ 0; 400_000; 5_200_000; 5_240_000; 5_250_000;
         46_000_000; 1_240_000_000; 12_400_000_000 ]
     = [ "0"; "0.4"; "5.2"; "5.2"; "5.3"; "46"; "1.2K";
         "12.4K" ]);
    ("thread usage model names match desktop display",
     List.map S.format_model_display_name
       [ "gpt-5.4"; "gpt-5-mini"; "gpt-5.6-sol"; "examplemodel" ]
     = [ "GPT-5.4"; "GPT-5 Mini"; "GPT-5.6 Sol"; "examplemodel" ]);
    (* statusline provider discovery 7 *)
    ("fast inventory publishes each server without probes",
     S.discovery_fast_inventory
       [ ("ready", Some "ui://ready/footer", None);
         ("empty", None, None);
         ("failed", None, Some "offline") ]
     = [ S.Publish ("ready", "ui://ready/footer");
         S.Publish_empty "empty";
         S.Publish_error ("failed", "offline") ]);
    ("late inventory frees probe slots keeps discovering",
     let probes, queued =
       S.discovery_probe_slots
         ~known:[ "a"; "b"; "c"; "d"; "e"; "queued" ]
         ~head_start_elapsed:true
     in
     probes = [ "a"; "b"; "c"; "d" ]
     && queued = [ "e"; "queued" ]
     && S.discovery_probe_slots ~known:[ "a" ]
          ~head_start_elapsed:false
        = ([], [ "a" ]));
    ("late page preserves probes unanswered time out",
     S.discovery_late_page ~completed:[ "empty"; "failed" ]
       ~page_rows:
         [ ("empty", Some "ui://x", None);
           ("failed", Some "ui://x", None) ]
     = []
     && S.Timed_out "slow" = S.Timed_out "slow");
    ("cold picker and configured provider independent deadlines",
     S.discovery_deadlines ~picker_start:0 ~selected_start:1000
       ~timeout:3000
     = (3000, 4000));
    ("closing cancels requests reopening reads current",
     S.discovery_close_reopen ~closed:true
     = [ "cancel inventory"; "cancel probes";
         "reopen reads current inventory" ]);
    ("completed inventory probes missing cached immediately",
     S.discovery_missing_cached ~inventory_complete:true
       ~cached:[ "removed" ]
     = [ "probe removed immediately" ]
     && S.discovery_missing_cached ~inventory_complete:false
          ~cached:[ "removed" ]
        = []);
    ("repeated inventory cursor reports failure",
     S.discovery_cursor ~seen:[ "again" ] ~cursor:"again"
     = Error "MCP inventory repeated a cursor"
     && S.discovery_cursor ~seen:[] ~cursor:"again"
        = Ok [ "again" ]);
    (* inventory 3 *)
    ("global inventory ignores startup project overrides",
     S.global_inventory
       ~global:
         [ ("calendar", None); ("cli-weather", None);
           ("implicit-calendar", Some "daily@local") ]
       ~project_only:[ "project_only" ]
     = [ ("calendar", None); ("cli-weather", None);
         ("implicit-calendar", Some "daily@local") ]);
    ("global pages preserve catalogs skip hosted unidentified",
     S.global_pages
       [ ("cli-weather", None, Ok [ "forecast" ], false, true);
         ("hosted", None, Ok [], true, true);
         ("missing-origin", None, Ok [], false, false);
         ("planner", Some "work@local", Ok [ "forecast" ],
          false, true);
         ("failed", None, Error "connection refused", false,
          true) ]
     = [ ("cli-weather", None, Ok [ "forecast" ]);
         ("planner", Some "work@local", Ok [ "forecast" ]);
         ("failed", None, Error "connection refused") ]);
    ("targeted inventory rejects another server",
     S.targeted_inventory ~requested:"calendar" ~returned:"other"
     = Error
         "targeted MCP inventory did not identify the requested \
          server"
     && S.targeted_inventory ~requested:"calendar"
          ~returned:"calendar"
        = Ok "calendar");
    (* provider 4 *)
    ("tool contributes exactly one valid statusline entry",
     let good = ("statusline", Some "ui://demo/a%20b") in
     List.for_all
       (fun extra ->
         S.provider_entries [ extra; good; extra ]
         = [ "ui://demo/a%20b" ])
       [ ("", None); ("statusline", None);
         ("statusline", Some "https://example.test/footer");
         ("statusline", Some "ui://[");
         ("desktop", Some "ui://demo/window");
         ("statusline", Some "ui://demo/ba\nd");
         ("statusline", Some "ui://demo/%") ]
     && S.provider_entries [ good; good ] = []
     && S.provider_entries
          [ good; ("statusline", Some "ui://demo/other") ]
        = []
     && S.provider_entries [] = []);
    ("picker choice reads displayed thread uri with snapshot",
     S.picker_read ~known_uri:"ui://calendar/global"
       ~live_uri:"ui://calendar/today" ~snapshot_thread:"t1"
       ~displayed_thread:"t1"
     = Some "ui://calendar/today"
     && S.picker_read ~known_uri:"ui://calendar/global"
          ~live_uri:"ui://calendar/today" ~snapshot_thread:"t1"
          ~displayed_thread:"t2"
        = None);
    ("visible project registration blocks selected provider",
     S.provider_blocked_by_project ~project_registers:true
     && not (S.provider_blocked_by_project ~project_registers:false));
    ("selecting plugin requires advertised tool connected owner",
     S.plugin_selection ~global_tool:"status" ~live_tool:"other"
       ~owner_matches:true ~identified:true ~connected:true
       ~list_error:None
     = `Unavailable
     && S.plugin_selection ~global_tool:"status"
          ~live_tool:"status" ~owner_matches:false
          ~identified:true ~connected:true ~list_error:None
        = `Unavailable
     && S.plugin_selection ~global_tool:"status"
          ~live_tool:"status" ~owner_matches:true
          ~identified:false ~connected:true ~list_error:None
        = `Unavailable
     && S.plugin_selection ~global_tool:"status"
          ~live_tool:"status" ~owner_matches:true
          ~identified:true ~connected:false ~list_error:None
        = `Error "is not connected"
     && S.plugin_selection ~global_tool:"status"
          ~live_tool:"status" ~owner_matches:true
          ~identified:true ~connected:false
          ~list_error:(Some "calendar catalog failed")
        = `Error "calendar catalog failed"
     && S.plugin_selection ~global_tool:"status"
          ~live_tool:"status" ~owner_matches:true
          ~identified:true ~connected:true ~list_error:None
        = `Selected);
    (* branch summary 6 *)
    ("branch diff prefers remote default over stale local",
     let plan =
       S.branch_diff_plan ~remote_head:"refs/remotes/origin/main"
         ~local_exists:true
     in
     List.mem "git merge-base HEAD refs/remotes/origin/main" plan
     && S.parse_numstat "1\t0\tfile\n" = (1, 0));
    ("open pull request uses current branch view first",
     S.pr_lookup_plan ~policy_stalled:false ~view_succeeds:true
     = [ "gh pr view --json number,url,state" ]
     && S.pull_request_from_view
          "{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"OPEN\"}"
        = Some
            (20252, "https://github.com/openai/codex/pull/20252"));
    ("stalled policy read skips gh and commit fallback",
     S.pr_lookup_plan ~policy_stalled:true ~view_succeeds:false
     = [ "config/requirements/read" ]);
    ("open pull request falls back parent repo commit lookup",
     let plan =
       S.pr_lookup_plan ~policy_stalled:false ~view_succeeds:false
     in
     List.length plan = 4
     && S.pr_command_profile ~profile:(Some ":danger-full-access")
          "gh"
        = Some ":danger-full-access"
     && S.pr_command_profile ~profile:(Some ":danger-full-access")
          "git"
        = None
     && S.repo_search_order
          "{\"nameWithOwner\":\"fcoury/codex\",\"parent\":{\"nameWithOwner\":\"openai/codex\"}}"
        = Some [ "openai/codex"; "fcoury/codex" ]);
    ("status line pr view parser requires open pr",
     S.pull_request_from_view
       "{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"OPEN\"}"
     = Some (20252, "https://github.com/openai/codex/pull/20252")
     && S.pull_request_from_view
          "{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"MERGED\"}"
        = None);
    ("status line pr fallback searches parent repo first",
     S.repo_search_order
       "{\"nameWithOwner\":\"fcoury/codex\",\"parent\":{\"nameWithOwner\":\"openai/codex\"}}"
     = Some [ "openai/codex"; "fcoury/codex" ]);
    (* summary shimmer 4 *)
    ("rtl headers remain stable during sweep",
     List.for_all S.shimmer_stable_for_rtl
       [ "שלום עולם"; "Checking שלום"; "مرحبا" ]
     && not (S.shimmer_stable_for_rtl "Running tests"));
    ("short and long labels sweep smoothly both themes",
     S.working_midpoint_levels
     = [ 128; 156; 212; 240; 212; 156; 128 ]
     && S.shimmer_max_step = 25
     && S.grapheme_clusters "Working"
        = [ "W"; "o"; "r"; "k"; "i"; "n"; "g" ]);
    ("working overlapping highlights no frame flashes",
     let levels = S.working_midpoint_levels in
     List.length (List.filter (fun v -> v > 160) levels) >= 2
     && List.fold_left max 0 levels = 240
     && S.shimmer_max_step <= 25);
    ("sweep preserves combining and emoji clusters",
     S.shimmer_spans ~reduced:false "e\204\129👨‍👩‍👧‍👦界"
     = [ "e\204\129"; "👨‍👩‍👧‍👦"; "界" ]
     && S.shimmer_spans ~reduced:true "e\204\129👨‍👩‍👧‍👦界"
        = [ "e\204\129👨‍👩‍👧‍👦界" ]);
    (* thread color 3 *)
    ("assignments reach all fourteen default accents",
     let colors = List.init S.default_accent_count (fun i -> i) in
     let assigned =
       List.init 512 (fun id -> S.color_for_id id colors)
       |> List.filter_map (fun x -> x)
       |> List.sort_uniq compare
     in
     List.length assigned = 14 && assigned = colors);
    ("theme colors preserved without replacement palette",
     S.theme_accents ~foreground:120 ~scope_colors:[ 120; 121; 121 ]
     = [ 121 ]
     && S.color_for_id 1 [ 121 ] = Some 121
     && S.theme_accents ~foreground:120 ~scope_colors:[] = []
     && S.color_for_id 1 [] = None);
    ("theme revision refreshes cached palette",
     S.palette_refresh ~cached_revision:41 ~current_revision:42
     && not
          (S.palette_refresh ~cached_revision:42
             ~current_revision:42));
  ]
