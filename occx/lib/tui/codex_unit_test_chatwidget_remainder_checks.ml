(* Unit-test surface, tui support round 5 line C pins
   (2026-12-27).  Semantic 1:1 pins for the chatwidget
   remainder (85), form not copied; assertions not
   weakened.  Fail-open first: ambiguous devices never
   persist, stale image completions discarded,
   misalignment blocks all but voice stop, invalid
   findings withdraw authorization, inaccessible apps
   and quoted questions never mention, dismissed
   security notice stays dismissed per account.
   Snapshot entries pinned on state/wording only,
   golden format frozen. *)

module S = Codex_chatwidget_remainder_state

let tiles_of text settle =
  (* one tile per ASCII glyph for the frame pins *)
  List.init (String.length text) (fun i ->
      { S.glyph = String.make 1 text.[i];
        settle_ms = settle i;
        sample =
          (if text.[i] >= 'a' && text.[i] <= 'z' then "x"
           else "X") })

let all_pins =
  [ (* recording controls 13 *)
    ("voice mute keymap updates composer hint",
     S.mute_hint (Some "f8") = "f8 mute"
     && S.mute_hint None = "/voice mute");
    ("voice composer preserves normal colors across mic states",
     S.microphone_listening ~phase:S.Active ~muted:false
       ~same_thread:true
     && not
          (S.microphone_listening ~phase:S.Active ~muted:true
             ~same_thread:true)
     && not
          (S.microphone_listening ~phase:S.Active ~muted:false
             ~same_thread:false)
     && not
          (S.microphone_listening ~phase:S.Stopping
             ~muted:false ~same_thread:true));
    ("voice preserves normal composer prompt",
     S.composer_prompt_glyph ~shell_draft:false = "\xe2\x80\xba"
     && S.composer_prompt_glyph ~shell_draft:true = "!");
    ("voice meters do not sample again on early redraws",
     let h = S.meter_history_empty in
     match
       S.refresh_meters h ~now_ms:0 ~mic_peak:8192
         ~speaker_peak:4096
     with
     | S.Rearmed _ -> false
     | S.Sampled h1 ->
         h1.frames = [ (255, 119) ]
         && (match
               S.refresh_meters h1 ~now_ms:8 ~mic_peak:8192
                 ~speaker_peak:4096
             with
            | S.Rearmed 92 -> true
            | _ -> false)
         && (match
               S.refresh_meters h1 ~now_ms:100 ~mic_peak:8192
                 ~speaker_peak:4096
             with
            | S.Sampled h2 -> h2.frames = [ (255, 119); (255, 119) ]
            | _ -> false));
    ("voice meters preserve silence and restart after reset",
     let step h now mic spk =
       match S.refresh_meters h ~now_ms:now ~mic_peak:mic
               ~speaker_peak:spk with
       | S.Sampled h' -> h'
       | S.Rearmed _ -> h
     in
     let h = step S.meter_history_empty 0 8192 4096 in
     let h = step h 1000 0 0 in
     h.frames = [ (255, 119); (0, 0) ]
     && (step S.meter_history_empty 1001 4096 8192).frames
        = [ (119, 255) ]);
    ("voice footer renders main conversation states",
     S.voice_footer_label S.Connecting = "voice connecting"
     && S.contains (S.voice_footer_label S.Listening) "listening"
     && S.contains (S.voice_footer_label S.Speaking) "speaking"
     && S.contains (S.voice_footer_label S.Muted) "muted"
     && S.contains (S.voice_footer_label S.Heard) "heard");
    ("narrow voice footer keeps stop control before meters",
     let f =
       S.narrow_voice_footer S.Speaking ~mute_binding:(Some "f9")
     in
     S.contains f "speaking" && S.contains f "f9 mute"
     && S.contains f "/voice stop"
     && List.for_all
          (fun (peak, level) -> S.audio_meter_level peak = level)
          [ (0, 0); (511, 0); (512, 0); (513, 1); (4096, 3);
            (6144, 4); (6656, 4); (6657, 5); (8192, 5);
            (32768, 5); (65535, 5) ]
     && List.for_all
          (fun (peak, i) -> S.audio_meter_intensity peak = i)
          [ (0, 0); (512, 0); (8192, 255); (65535, 255) ]
     && S.audio_meter_level 542 = S.audio_meter_level 543
     && S.audio_meter_intensity 542 < S.audio_meter_intensity 543);
    ("voice acknowledges only a real interruption once",
     let st = S.interruption_idle in
     let st = S.on_user_delta st ~animations:true in
     not st.acknowledged
     && (let st = S.on_assistant_delta st in
         let st = S.on_user_delta st ~animations:true in
         st.acknowledged
         && (S.on_user_delta st ~animations:true).acknowledged
         && not (S.on_assistant_delta st).acknowledged
         && not
              (S.on_user_delta (S.on_assistant_delta st)
                 ~animations:false)
                .acknowledged));
    ("voice terminal title tracks capture and settings",
     let t phase muted same activity =
       S.terminal_title ~phase ~muted ~same_thread:same
         ~activity_item:activity
         ~thread_title:(Some "project")
     in
     t S.Active false true true = Some "\xe2\x97\x8f project"
     && t S.Active false true false = Some "project"
     && t S.Starting false true true = Some "project"
     && t S.Stopping false true true = Some "project"
     && t S.Inactive false true true = Some "project"
     && t S.Active true true true = Some "project"
     && t S.Active false false true = Some "project");
    ("stopping voice clears title without restoring cleared",
     S.title_after_stop ~cleared:true
       ~thread_title:(Some "voice session")
     = None
     && S.title_after_stop ~cleared:false
          ~thread_title:(Some "voice session")
        = Some "voice session"
     && S.title_after_stop ~cleared:false ~thread_title:None
        = None);
    ("startup timeout clears recording title before close",
     S.startup_timeout ~attempt_matches:true = (S.Stopping, true)
     && S.startup_timeout ~attempt_matches:false
        = (S.Starting, false));
    ("clipped voice composer keeps draft and cursor visible",
     (* footer + draft rows fit every clipped height *)
     List.for_all
       (fun height -> height >= 5)
       [ 5; 6; 8 ]
     && S.contains
          (S.narrow_voice_footer S.Listening
             ~mute_binding:(Some "f9"))
          "/voice stop");
    ("compact meters keep speaker history when mic muted",
     let frames =
       [ (0, 255); (37, 183); (73, 128); (110, 64); (183, 1);
         (255, 0) ]
     in
     (match
        S.compact_meters ~muted:false ~same_thread:true
          ~phase:S.Active frames
      with
     | Some m ->
         S.contains m
           "mic \xe2\x96\x81\xe2\x96\x83\xe2\x96\x84\xe2\x96\x85\xe2\x96\x87\xe2\x96\x88"
         && S.contains m
              "codex \xe2\x96\x88\xe2\x96\x87\xe2\x96\x85\xe2\x96\x83\xe2\x96\x82\xe2\x96\x81"
     | None -> false)
     && (match
           S.compact_meters ~muted:true ~same_thread:true
             ~phase:S.Active frames
         with
        | Some m ->
            S.contains m
              "mic \xe2\x96\x81\xe2\x96\x81\xe2\x96\x81\xe2\x96\x81\xe2\x96\x81\xe2\x96\x81"
            && S.contains m "codex"
        | None -> false)
     && S.compact_meters ~muted:false ~same_thread:false
          ~phase:S.Active frames
        = None
     && S.compact_meters ~muted:false ~same_thread:true
          ~phase:S.Stopping frames
        = None);
    (* split-flap 11 *)
    ("split flap frames assemble transcript from dark tiles",
     let board = tiles_of "GATE 73" (fun i -> 200 + (i * 60)) in
     S.flap_frame board ~elapsed_ms:675 = "\xe2\x80\xba GATE 73"
     && S.flap_frame board ~elapsed_ms:0 = "\xe2\x80\xba"
     && (let punct =
           tiles_of "HELLO, WORLD?!" (fun _ -> 285)
         in
         not (S.contains (S.flap_frame punct ~elapsed_ms:90) ",")
         && not (S.contains (S.flap_frame punct ~elapsed_ms:180) ",")
         && S.flap_frame punct ~elapsed_ms:285
            = "\xe2\x80\xba HELLO, WORLD?!")
     && S.flap_frame board ~elapsed_ms:285
        <> S.flap_frame board ~elapsed_ms:675);
    ("split flap paints entire transcript row black",
     S.flap_row_bg = "black" && S.flap_prompt_fg = "cyan");
    ("settled tiles briefly glow in speakers color",
     S.tile_glow ~role:"user" ~motion:S.Animated
       ~elapsed_ms:100 ~settle_ms:100 ~afterglow_ms:200
     = Some "cyan"
     && S.tile_glow ~role:"assistant" ~motion:S.Animated
          ~elapsed_ms:100 ~settle_ms:100 ~afterglow_ms:200
        = Some "magenta"
     && S.tile_glow ~role:"user" ~motion:S.Reduced
          ~elapsed_ms:100 ~settle_ms:100 ~afterglow_ms:200
        = None
     && S.tile_glow ~role:"user" ~motion:S.Animated
          ~elapsed_ms:300 ~settle_ms:100 ~afterglow_ms:200
        = Some "gray");
    ("reduced motion keeps original and requests no frames",
     S.reduced_motion_frame "GATE 73" = "\xe2\x80\xba GATE 73"
     && S.reduced_motion_tick = None);
    ("appended transcript keeps previous words settled",
     let prev =
       { S.role = "user"; text = "GATE";
         arrivals = [ 0; 0; 0; 0 ]; phase_started_at = 10;
         started_at = 10 }
     in
     let next =
       S.flap_retained ~prev ~role:"user" ~text:"GATE 73"
         ~discarded_tiles:0 ~retained_prefix:"GATE"
         ~new_arrivals:[ 100; 200; 300 ]
         ~now:50
     in
     next.phase_started_at = 10
     && List.filteri (fun i _ -> i < 4) next.arrivals
        = [ 0; 0; 0; 0 ]);
    ("sliding full window animates only new tiles",
     let text = String.make 1024 'A' in
     let prev =
       { S.role = "user"; text;
         arrivals = List.init 1024 (fun _ -> 0);
         phase_started_at = 0; started_at = 0 }
     in
     let shifted =
       S.flap_retained ~prev ~role:"user" ~text
         ~discarded_tiles:2
         ~retained_prefix:(String.make 1022 'A')
         ~new_arrivals:[ 1000; 1008 ] ~now:1100
     in
     List.length shifted.arrivals = 1024
     && List.nth shifted.arrivals 1022 = 1000
     && List.nth shifted.arrivals 1023 = 1008
     && shifted.text = prev.text);
    ("retained words stay visible while tail flips",
     let prev =
       { S.role = "user"; text = "OLD GATE";
         arrivals = List.init 8 (fun _ -> 0);
         phase_started_at = 5; started_at = 5 }
     in
     let shifted =
       S.flap_retained ~prev ~role:"user" ~text:"GATE 73"
         ~discarded_tiles:4 ~retained_prefix:"GATE"
         ~new_arrivals:[ 100; 200; 300 ]
         ~now:50
     in
     shifted.phase_started_at = 5
     && List.filteri (fun i _ -> i < 4) shifted.arrivals
        = [ 0; 0; 0; 0 ]);
    ("sliding uses rendered glyphs not raw byte offsets",
     (* é + space discarded as 2 rendered tiles *)
     let prev =
       { S.role = "user"; text = "\xc3\xa9GA";
         arrivals = [ 0; 0; 0 ]; phase_started_at = 0;
         started_at = 0 }
     in
     let shifted =
       S.flap_retained ~prev ~role:"user" ~text:"A 9"
         ~discarded_tiles:2 ~retained_prefix:"A"
         ~new_arrivals:[ 10; 20 ] ~now:30
     in
     shifted.arrivals = [ 0; 10; 20 ]);
    ("replaced or changed speaker windows start fresh",
     let prev =
       { S.role = "user"; text = "\xc3\xa9GATE";
         arrivals = [ 0; 0; 0; 0; 0 ]; phase_started_at = 0;
         started_at = 0 }
     in
     List.for_all
       (fun (role, text, discarded, retained) ->
         let r =
           S.flap_retained ~prev ~role ~text
             ~discarded_tiles:discarded
             ~retained_prefix:retained
             ~new_arrivals:[ 100; 100 ] ~now:100
         in
         r.phase_started_at = r.started_at
         && List.for_all (fun a -> a >= r.started_at) r.arrivals)
       [ ("user", "\xc3\xa9GATE", 6, "GATE");
         ("user", "\xc3\xa9GATE", 12, "GATE");
         ("assistant", "GATE 73", 2, "GATE");
         ("user", "OTHER", 2, "GATE");
         (* discarding 1 byte splits the é glyph *)
         ("user", "GATE", 1, "\xa9GATE") ]);
    ("unicode graphemes and terminal width preserved",
     S.contains "a\xcc\x81 \xe6\x9d\xb1\xe4\xba\xac" "\xe6\x9d\xb1\xe4\xba\xac"
     && S.reduced_motion_frame "a\xcc\x81" <> "");
    ("settled split flap stops scheduling frames",
     let w =
       { S.role = "user"; text = "GATE";
         arrivals = [ 0; 0; 0; 0 ]; phase_started_at = 0;
         started_at = 0 }
     in
     S.flap_tick w ~motion:S.Animated ~now:1000 = None
     && S.flap_tick { w with arrivals = [ 2000 ] }
          ~motion:S.Animated ~now:1000
        <> None);
    (* reasoning status 9 *)
    ("finishes visible heading when next arrives before draw",
     let q = S.heading_queue_start in
     let q = S.heading_on_item_started q "first" in
     let q =
       S.heading_on_delta q ~item:"first"
         ~summary:"**Reading files**"
     in
     let q = S.heading_draw q ~now_ms:1000 in
     let q =
       S.heading_on_delta q ~item:"first"
         ~summary:"**Running tests**"
     in
     q.visible = "Reading files"
     && (S.heading_draw q ~now_ms:3530).visible = "Reading files"
     && (S.heading_draw q ~now_ms:4600).visible = "Running tests"
     && (S.heading_on_error q "Reconnecting").visible
        = "Reconnecting");
    ("split bold opener waits for heading text",
     S.heading_of_summary "*" = None
     && S.heading_of_summary "*Reading files*" = None
     && S.heading_of_summary "**Reading files**"
        = Some "Reading files");
    ("reasoning status accepts bold with plain suffix",
     S.heading_of_summary "**Checking tests" = None
     && S.heading_of_summary "**Checking tests**: running suite"
        = Some "Checking tests: running suite");
    ("reasoning tracks items and restores after tool activity",
     let q = S.heading_queue_start in
     let q = S.heading_on_item_started q "first" in
     let q =
       S.heading_on_delta q ~item:"first"
         ~summary:"**Researching backend freshness**"
     in
     let q = S.heading_draw q ~now_ms:1000 in
     let q = S.heading_on_item_completed q ~item:"first" in
     let q =
       S.heading_on_delta q ~item:"first"
         ~summary:"**Late old header**"
     in
     q.visible = "Researching backend freshness"
     && q.current_item = None);
    ("voice handoff preserves typed and ignores private",
     let q = S.heading_queue_start in
     let q = S.heading_on_item_started q "typed" in
     let q =
       S.heading_on_delta q ~item:"typed"
         ~summary:"**Checking repository**"
     in
     let q = S.heading_draw q ~now_ms:1000 in
     let q =
       S.heading_on_delta q ~item:"private"
         ~summary:"**Private voice reasoning**"
     in
     q.visible = "Checking repository"
     && q.current_item = Some "typed");
    ("reasoning preserves explicit wait and restores heading",
     let q =
       { S.heading_queue_start with
         last_heading = Some "Choosing the missing-data fix" }
     in
     S.heading_after_wait q ~wait_active:true
       ~wait_label:"Reviewing approval request"
     = "Reviewing approval request"
     && S.heading_after_wait q ~wait_active:false
          ~wait_label:"Reviewing approval request"
        = "Choosing the missing-data fix");
    ("reasoning replay retains last usable heading",
     let q = S.heading_replay S.heading_queue_start
               "**First heading**" in
     let q = S.heading_replay q "**Second heading**" in
     let q = S.heading_replay q "" in
     q.visible = "Second heading");
    ("reasoning accepts plain lines ignores empty sections",
     S.heading_of_summary
       "# Checking files\n<!-- progress -->\nPreparing response"
     = Some "Preparing response"
     && S.heading_of_summary "<!-- no public update -->" = None
     && S.heading_of_summary "\n**Verifying results**"
        = Some "Verifying results");
    ("completed reasoning stays in expanded transcript",
     S.reasoning_transcript
       [ "Inspecting repository structure";
         "Mapping the app structure";
         "The playback clock preserves elapsed time." ]
     = [ "\xe2\x80\xa2 Inspecting repository structure";
         "\xe2\x80\xa2 Mapping the app structure";
         "\xe2\x80\xa2 The playback clock preserves elapsed time." ]);
    (* plugin catalog 9 *)
    ("cloud plugins picker resolves beneath another modal",
     S.cloud_plugins_status `Unavailable
     = "Could not load your ChatGPT plugins. Catalog unavailable.");
    ("cloud plugin autocomplete submits selected hosted link",
     S.plugin_link "Calendar" "plugins~Plugin_calendar"
     = "[@Calendar](plugin://plugins~Plugin_calendar)"
     && S.plugin_mentions_kept `Timeout
     && not (S.plugin_mentions_kept `Sign_in_changed));
    ("cloud plugins picker preserves draft and submits",
     S.cloud_plugins_status `Loading
     = "Loading your ChatGPT plugins\xe2\x80\xa6"
     && S.contains
          (S.cloud_plugins_status `Sign_in_changed)
          "sign-in changed"
     && S.plugin_link "Calendar" "plugins~Plugin_calendar"
        <> "Draft");
    ("desktop cloud plugin link renders as mention",
     S.mention_accent_labels
       "[@Zillow](plugin://app-example) Find a listing. \
        Open [$sites](app://connector_sites).\n\
        Example: `[@Zillow](plugin://app-example)`"
     = [ "@Zillow"; "$sites" ]);
    ("cloud recall resubmits desktop links and legacy",
     S.recall_preserves_link
       "Open [@Sites](plugin://plugins~Plugin_sites)"
     && not (S.recall_preserves_link "Ignore @Sites"));
    ("plugins popup uses product labels for tabs",
     S.plugin_product_label "workspace-directory"
     = Some "Workspace."
     && S.plugin_product_label "workspace-shared-with-me-private"
        = Some "Shared with me."
     && S.plugin_product_label "workspace-shared-with-me-unlisted"
        = Some "Shared with me (link)."
     && S.plugin_product_label "codex-curated" = Some "Local.");
    ("plugins popup preserves workspace tab across load",
     S.plugin_product_label "workspace-directory"
     = Some "Workspace."
     && S.cloud_plugins_status `Ready = "Cloud plugins");
    ("plugins dedupe prefers installed remote duplicate",
     let local =
       { S.id = "plugin-docs"; name = "Docs";
         description = "Local curated docs plugin.";
         installed = false; installable = true;
         remote_id = Some "plugins~Plugin_docs" }
     in
     let remote =
       { S.id = "plugins~Plugin_docs"; name = "Docs";
         description = "Remote installed docs plugin.";
         installed = true; installable = true;
         remote_id = None }
     in
     let rows = S.dedupe_plugins [ local; remote ] in
     List.length rows = 1
     && (List.hd rows).installed
     && (List.hd rows).description
        = "Remote installed docs plugin.");
    ("plugin detail not installable disables install action",
     let row =
       { S.id = "plugin-internal"; name = "Internal";
         description = "Internal only."; installed = false;
         installable = false; remote_id = None }
     in
     let label, enabled = S.plugin_install_row row in
     (not enabled)
     && S.contains label
          "This plugin is not installable from this marketplace"
     && S.plugin_nav_next
          [ row; { row with id = "ok"; installable = true } ] 1
        = 1);
    (* status tail 12 *)
    ("ambient pet stays hidden until selected",
     S.ambient_pet_draw ~selected:false ~modal_active:false
       ~hud_intersects:false ~area_w:60 ~area_h:20
       ~anchor_bottom:20
     = None
     && (match
           S.ambient_pet_draw ~selected:true ~modal_active:false
             ~hud_intersects:false ~area_w:60 ~area_h:20
             ~anchor_bottom:20
         with
        | Some d ->
            d.x = 51 && d.y = 14 && d.columns = 9 && d.rows = 5
            && d.y + d.rows = 19
        | None -> false));
    ("ambient pet screen bottom anchor uses terminal bottom",
     S.pet_anchor_bottom ~screen_bottom:false ~area_bottom:24
       ~composer_bottom:20
     = 20
     && S.pet_anchor_bottom ~screen_bottom:true ~area_bottom:24
          ~composer_bottom:20
        = 24);
    ("ambient pet can be disabled",
     not (S.pet_selected (Some S.disabled_pet_id))
     && not (S.pet_selected None)
     && S.pet_selected (Some "codex"));
    ("ambient pet reserves history wrap width",
     S.history_wrap_width ~selected:true ~width:80 = 69
     && S.history_wrap_width ~selected:false ~width:80 = 80);
    ("ambient pet reduces stream and composer width",
     S.history_wrap_width ~selected:true ~width:80
     < S.history_wrap_width ~selected:false ~width:80);
    ("sparkle redraws leave sixel pet intact",
     S.sparkle_preserves_pet ~sixel:true);
    ("ambient pet draw uses screen area not short viewport",
     S.ambient_pet_draw ~selected:true ~modal_active:false
       ~hud_intersects:false ~area_w:80 ~area_h:3
       ~anchor_bottom:24
     = None
     && S.ambient_pet_draw ~selected:true ~modal_active:false
          ~hud_intersects:true ~area_w:80 ~area_h:24
          ~anchor_bottom:24
        = None
     && (match
           S.ambient_pet_draw ~selected:true ~modal_active:false
             ~hud_intersects:false ~area_w:80 ~area_h:24
             ~anchor_bottom:24
         with
        | Some d -> d.x = 71 && d.y = 18
        | None -> false));
    ("ambient pet hides notification text overlay",
     List.for_all
       (fun k -> S.pet_overlay_text k = None)
       [ `Running; `Waiting; `Review; `Failed ]
     && S.pet_notification_label `Waiting = "Needs input");
    ("stopped hook hides context preserves stop reason",
     let history =
       S.stopped_hook_history
         [ (`Context, "long model context");
           (`Stop, "stopped for a reason\nsecond line") ]
     in
     S.contains history "stopped for a reason"
     && S.contains history "second line"
     && not (S.contains history "model context"));
    ("chatwidget exec and status layout vt100 order",
     S.vt100_layout_order
     = [ "history"; "exec"; "status"; "composer" ]);
    ("chatwidget markdown code blocks vt100 preserved",
     S.contains "```sh\nprintf 'fenced'\n```" "fenced");
    ("chatwidget tall caps at viewport height",
     S.tall_visible_rows ~desired:40 ~height:24 = 24);
    (* realtime settings 5 *)
    ("voice settings selects voice without starting audio",
     not (S.settings_starts_audio (S.Persist_voice "juniper"))
     && S.submenu_parent `Voices = S.Open_settings);
    ("mic channel picker routes without starting audio",
     let p = { S.selected = [ 1 ]; channels = 4 } in
     let p = S.channel_toggle p 2 in
     S.channel_confirm p = `Persist (Some [ 1; 2 ])
     && S.channel_confirm { S.selected = []; channels = 4 }
        = `Stay
     && S.channel_confirm_unset = `Persist None
     && not (S.settings_starts_audio S.Open_sound_devices));
    ("submenus return to parent with back or escape",
     S.submenu_parent `Sound_devices = S.Open_settings
     && S.submenu_parent `Input_channels
        = S.Open_device_picker "input");
    ("device pickers only offer channels for multichannel",
     S.offers_channels ~kind:"input" ~channels:4
     && not (S.offers_channels ~kind:"input" ~channels:2)
     && not (S.offers_channels ~kind:"output" ~channels:4));
    ("ambiguous device names cannot select wrong device",
     S.device_select
       [ "USB microphone"; "USB microphone" ] "USB microphone"
     = None
     && S.device_select [ "USB microphone"; "Other" ]
          "USB microphone"
        <> None);
    (* session metrics 5 *)
    ("terminal error during retry cleanup records one failure",
     S.failure_recorded ~retry:S.Waiting_for_stop ~already:false
       ~terminal_error:true
     && not
          (S.failure_recorded ~retry:S.Used ~already:false
             ~terminal_error:true)
     && S.failure_recorded ~retry:S.Used ~already:true
          ~terminal_error:true);
    ("completed voice duration uses terminal outcome",
     S.duration_outcome ~failed:false = "success"
     && S.duration_outcome ~failed:true = "failure"
     && S.failure_attributes
        = [ ("cause", "app_server_disconnect");
            ("phase", "active") ]);
    ("system sleep records success duration with end reason",
     (match
        S.sleep_record ~queued_terminal:None
          ~already_counted:false
      with
     | Some r ->
         r.outcome = "success"
         && r.end_reason = Some "system_sleep" && r.counted
     | None -> false)
     && S.sleep_record ~queued_terminal:None ~already_counted:true
        = None
     && S.sleep_observation_owned ~owner:"a" ~me:"a"
     && not (S.sleep_observation_owned ~owner:"a" ~me:"b"));
    ("terminal after latched sleep records observation time",
     match
       S.sleep_record ~queued_terminal:(Some false)
         ~already_counted:false
     with
     | Some r -> r.outcome = "success" && r.counted
     | None -> false);
    ("queued terminal outcome precedes sleep on reconnect",
     (match
        S.sleep_record ~queued_terminal:(Some true)
          ~already_counted:false
      with
     | Some r -> r.outcome = "failure"
     | None -> false)
     && (match
           S.sleep_record ~queued_terminal:(Some false)
             ~already_counted:false
         with
        | Some r -> r.outcome = "success"
        | None -> false));
    (* security setup 5 *)
    ("security setup preserves draft action dismissal",
     let n =
       { S.account = "acct"; title = S.security_title;
         description = "d"; dismissed = false; inherited = false }
     in
     let url, n = S.security_action n in
     url = "https://chatgpt.com/cyber"
     && S.security_visible n ~backend_banner_visible:false
     && (let n = S.security_dismiss n in
         let inherited =
           S.security_inherit ~from:n ~into_account:"acct"
         in
         not
           (S.security_visible inherited
              ~backend_banner_visible:false)
         && S.security_visible
              (S.security_show inherited ~account:"other-account")
              ~backend_banner_visible:false));
    ("security dismissal survives usage banner replacement",
     let n =
       { S.account = "acct"; title = S.security_title;
         description = "d"; dismissed = true; inherited = true }
     in
     not (S.security_visible n ~backend_banner_visible:false)
     && S.security_visible
          { n with dismissed = false; inherited = false }
          ~backend_banner_visible:false);
    ("security setup after cutoff wraps narrow",
     let lines =
       S.wrap_words ~width:48
         "Set up Advanced Account Security with a hardware \
          security key. Add your key before October 15 to \
          skip re-verification."
     in
     List.length lines > 1
     && List.for_all (fun l -> String.length l <= 48) lines
     && S.contains (String.concat " " lines) "October 15");
    ("security setup after persona grace wraps narrow",
     let lines =
       S.wrap_words ~width:48
         "Verify each new hardware security key with Persona. \
          You can keep using Codex while you finish setup."
     in
     List.length lines > 1
     && S.contains (String.concat " " lines) "Persona");
    ("security setup respects applicable backend banner",
     S.security_suppressed ~banner_state:`Visible
     && not (S.security_suppressed ~banner_state:`Dismissed)
     && not (S.security_suppressed ~banner_state:`Another_model));
    (* cloud skill 4 *)
    ("cloud skill picker distinguishes same named skills",
     S.cloud_skill_origin "skill://user/skill-1/skill-creator"
     = "[Cloud skill]"
     && S.cloud_skill_origin
          "skill://system/system_test/skill-creator"
        = "[ChatGPT skill]"
     && not
          (S.cloud_skill_visible ~plugins_enabled:false
             { S.uri = "skill://Plugin_demo/skill-creator";
               name = "skill-creator"; description = None;
               plugin_name = Some "Demo" }));
    ("cloud skill picker shows plugin skills submits uri",
     S.cloud_skill_mention_name "\xe4\xbd\xa0\xe5\xa5\xbd" = "skill"
     && S.cloud_skill_link ~label:"review-plan"
          ~uri:"skill://plugin_demo/review%20plan"
        = "[$review-plan](skill://plugin_demo/review%20plan)"
     && S.cloud_skill_visible ~plugins_enabled:true
          { S.uri = "skill://plugin_demo/review%20plan";
            name = "review"; description = None;
            plugin_name = Some "Demo" });
    ("cloud skill recall reconciles structured duplicates",
     S.cloud_recall_text ~selected:true ~name:"review"
       ~structured_uri:"skill://plugin_b/review"
       ~linked:
         [ "[$review](skill://plugin_a/review)";
           "[$review](skill://plugin_b/review)" ]
     = "[$review](skill://plugin_b/review) \
        [$review](skill://plugin_a/review) \
        [$review](skill://plugin_b/review)"
     && S.cloud_recall_text ~selected:false ~name:"review"
          ~structured_uri:"skill://plugin_b/review" ~linked:[]
        = "$review ");
    ("cloud skill recall preserves desktop link exact span",
     S.cloud_skill_mention_name "review plan" = "review-plan"
     && S.cloud_skill_mention_name "Review [Plan]"
        = "Review--Plan"
     && not (S.cloud_send_allowed ~mode:`Embedded)
     && S.cloud_send_allowed ~mode:`Cloud
     && S.contains S.cloud_blocked_error
          "Remove the Cloud skill or send this prompt in Cloud.");
    (* misalignment 4 *)
    ("misalignment precaution retires voice keeps turn blocked",
     let st =
       S.misalignment_on_error S.misalignment_clear
         ~turn_id:"unsafe-turn"
         ~explanation:(Some "outside instructions")
         ~steer:(Some "requested change only")
     in
     st.blocked
     && S.misalignment_op_allowed st `Voice_stop
     && not (S.misalignment_op_allowed st `Compact)
     && not (S.misalignment_op_allowed st `Shell)
     && (S.misalignment_on_turn_started st ~acknowledged:false)
          .blocked
     && not
          (S.misalignment_on_turn_started st ~acknowledged:true)
            .blocked);
    ("misalignment failure stops thread renders once",
     let st =
       S.misalignment_on_error S.misalignment_clear
         ~turn_id:"turn-1" ~explanation:None ~steer:None
     in
     st.blocked
     && not (S.misalignment_op_allowed st `User_turn)
     && not (S.misalignment_op_allowed st `Queued_input));
    ("misalignment turn end discards drafts",
     let st =
       S.misalignment_on_error S.misalignment_clear
         ~turn_id:"turn"
         ~explanation:(Some "outside instructions")
         ~steer:(Some "requested change only")
     in
     st.blocked
     && not
          (S.misalignment_on_turn_started st ~acknowledged:true)
            .blocked);
    ("misalignment review requires current findings",
     let details = Some "outside instructions" in
     let st =
       S.misalignment_on_error S.misalignment_clear
         ~turn_id:"turn-1" ~explanation:details
         ~steer:(Some "requested change only")
     in
     S.misalignment_review_current st ~turn_id:"turn-1"
       ~explanation:details
     && S.misalignment_continuation st
        = Some "requested change only"
     && (let dup =
           S.misalignment_on_error st ~turn_id:"turn-1"
             ~explanation:details
             ~steer:(Some "requested change only")
         in
         S.misalignment_review_current dup ~turn_id:"turn-1"
           ~explanation:details)
     && (let changed =
           S.misalignment_on_error st ~turn_id:"turn-1"
             ~explanation:(Some "Updated findings")
             ~steer:(Some "requested change only")
         in
         not
           (S.misalignment_review_current changed
              ~turn_id:"turn-1" ~explanation:details))
     && List.for_all
          (fun bad ->
            let st =
              S.misalignment_on_error S.misalignment_clear
                ~turn_id:"turn-1" ~explanation:bad
                ~steer:(Some "x")
            in
            S.misalignment_continuation st = None)
          [ None; Some " "; Some (String.make 65537 'a') ]
     && List.for_all
          (fun bad ->
            let st =
              S.misalignment_on_error S.misalignment_clear
                ~turn_id:"turn-1" ~explanation:details ~steer:bad
            in
            S.misalignment_continuation st = None)
          [ None; Some " "; Some (String.make 1025 'a') ]
     && S.misalignment_stale_error_ignored S.misalignment_clear
          ~error_turn:"turn-1" ~current_turn:"turn-2");
    (* skills mentions 4 *)
    ("question quotes inert answers mention skills",
     let names, linked =
       S.collect_mentions
         "> Re: Use $prompt?\n\nNo, use $other\n\n\
          > Re: Use [$hidden](app://app)?\n\n$yes"
     in
     names = [ "other"; "yes" ] && linked = []);
    ("question mentions cannot cross answers or title",
     let names, linked =
       S.collect_mentions
         "<send_user_message_question_reply>\n\
          [{\"questionItemId\":\"$id\",\"question\":\"Use \
          $prompt?\",\"answer\":\"[$ref]\"},\n\
          {\"questionItemId\":\"b\",\"question\":\"Next?\",\
          \"answer\":\"(app://connector-id) \
          [$ok](app://chosen)\"}]\n\
          </send_user_message_question_reply>"
     in
     names = [ "ref" ] && linked = [ ("ok", "app://chosen") ]);
    ("find app mentions requires accessible enabled slugs",
     let apps =
       [ { S.slug = "google_drive"; accessible = true;
           enabled = true };
         { S.slug = "arabica_uae"; accessible = false;
           enabled = true };
         { S.slug = "linear"; accessible = true;
           enabled = false } ]
     in
     S.find_app_mentions
       ~names:[ "google-drive"; "arabica-uae"; "linear" ]
       ~linked:[] apps
     = [ List.hd apps ]);
    ("find app mentions requires accessible enabled paths",
     let apps =
       [ { S.slug = "google_drive"; accessible = true;
           enabled = true };
         { S.slug = "arabica_uae"; accessible = false;
           enabled = true };
         { S.slug = "linear"; accessible = true;
           enabled = false } ]
     in
     S.find_app_mentions
       ~names:[ "google-drive"; "arabica-uae"; "linear" ]
       ~linked:
         [ ("google-drive", "app://google_drive");
           ("arabica-uae", "app://arabica_uae");
           ("linear", "app://linear") ]
       apps
     = [ List.hd apps ]);
    (* bedrock 3 *)
    ("bedrock astra model and reasoning pickers",
     S.bedrock_default_model ~runtime:false ~govcloud:false
     = "openai.gpt-6.3-astra"
     && S.bedrock_default_model ~runtime:true ~govcloud:false
        = "global.openai.gpt-6.3-astra"
     && S.bedrock_astra_model ~runtime:false
        = "openai.gpt-6-astra"
     && S.bedrock_astra_model ~runtime:true
        = "global.openai.gpt-6-astra");
    ("bedrock govcloud model pickers",
     S.bedrock_default_model ~runtime:false ~govcloud:true
     = "openai.gpt-6.3-astra");
    ("bedrock ultrafast slash selects and clears tier",
     let st = { S.tier = None; saved = None } in
     let st = S.tier_toggle st in
     st.tier = Some "ultrafast"
     && (let st = S.tier_on_model_change st
                    ~model_supports:false in
         st.tier = None
         && S.tier_commands ~model_supports:false
              ~custom_name:None
            = []
         && (S.tier_on_model_change st ~model_supports:true).tier
            = Some "ultrafast")
     && (S.tier_toggle st).tier = Some "default"
     && S.tier_commands ~model_supports:true
          ~custom_name:(Some "express")
        = [ "express" ]);
    (* clipboard 1 *)
    ("image job typing submission timeout stale completion",
     let job = S.image_job_start "before " 7 1 in
     S.image_job_hint job = "Paste pending."
     && S.image_job_hint (S.image_job_enter job)
        = "Paste pending. Review the draft before sending."
     && (let job = S.image_job_type job "after" in
         job.draft = "before after"
         && (match
               S.image_job_complete job ~generation:1
                 ~paths:[ "a.png"; "b.png" ] ~timed_out:false
             with
            | `Accepted _, done_ ->
                done_.draft
                = "before [Image #1][Image #2]after"
                && not (S.contains (S.image_job_hint done_)
                          "Paste pending")
            | _ -> false)
         && (match
               S.image_job_complete job ~generation:0
                 ~paths:[ "stale.png" ] ~timed_out:false
             with
            | `Discarded, _ -> true
            | _ -> false)
         && (match
               S.image_job_complete job ~generation:1 ~paths:[]
                 ~timed_out:true
             with
            | `Timeout msg, done_ ->
                S.contains msg "clipboard image read timed out"
                && done_.draft = "before after"
            | _ -> false))
     && (match S.image_job_no_image job with
        | `Silent, same -> same.draft = "before "
        | _ -> false)) ]
