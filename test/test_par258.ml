(* par258: TUI attention/audio/clipboard/update-notification/
   reconnecting/startup-loading/migration-overlay/error-component/
   theme-error-toast 对版 (upstream v2.6.6 packages/tui/src/
   attention.ts, audio.ts, clipboard.ts,
   context/update-notification.tsx, component/reconnecting.tsx,
   component/startup-loading.tsx, component/migration-overlay.tsx,
   component/error-component.tsx, component/theme-error-toast.tsx,
   feature-plugins/system/notifications.ts).
   - attention notify had settings but no execution: normalize/
     clamp/focus-skip/skip reasons, terminal notification escape,
     bundled sounds + override candidates, notifications plugin
     event machine (dedup, subagent sound-only, running-child
     suppression, free-limit silence).
   - update dismiss was session-only: persisted history
     (source:version, legacy bare client, last 100), server
     notice never replaces client, epilogue arming, open() rules.
   - reconnecting/startup/migration overlays missing: grace
     timers, 500ms/3000ms startup chip, migration poll retry
     budget + count suffix.
   - crash died with a bare stack: ErrorComponent lines, keys,
     palette, issue URL budget.
   - clipboard read failures were silent: timed-out/unsupported/
     limit-exceeded messages. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par258: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let () =
  (* --- attention normalizeText --- *)
  check "normalize ansi+newline+controls"
    (Tui_attention.normalize_text
       (Some "\027[31mhello\027[0m\n  world\001\009!")
       ~fallback:"" ~limit:240
     = "hello world!");
  check "normalize fallback"
    (Tui_attention.normalize_text (Some "  \n ") ~fallback:"OpenCode"
       ~limit:80
     = "OpenCode");
  check "normalize codepoint slice"
    (Tui_attention.normalize_text (Some "世界世界") ~fallback:"" ~limit:3
     = "世界世");
  check "clamp volume nan"
    (Tui_attention.clamp_volume Float.nan = 0.
    && Tui_attention.clamp_volume 2. = 1.
    && Tui_attention.clamp_volume (-1.) = 0.);
  (* config resolve defaults *)
  let config = Tui_attention.config_of_json (Json.Object []) in
  check "attention defaults"
    ((not config.notifications) && (not config.sound)
    && config.volume = 0.4 && config.sound_pack = "opencode.default");
  let config =
    Tui_attention.config_of_json
      (Json.Object
         [
           ( "attention",
             Json.Object
               [
                 ("notifications", Json.Bool true);
                 ("sound", Json.Bool true);
                 ("volume", Json.Number "0.5");
                 ( "sounds",
                   Json.Object [ ("done", Json.String "/tmp/done.mp3") ] );
               ] );
         ])
  in
  check "sound candidates override first"
    (Tui_attention.sound_candidates config Tui_attention.Done
     = [ "/tmp/done.mp3"; "bip-bop-01.mp3" ]);
  check "builtin sound names"
    (Tui_attention.builtin_sound_file Tui_attention.Question = "bip-bop-03.mp3"
    && Tui_attention.builtin_sound_file Tui_attention.Permission
       = "staplebops-06.mp3"
    && Tui_attention.builtin_sound_file Tui_attention.Error = "nope-03.mp3"
    && Tui_attention.builtin_sound_file Tui_attention.Subagent_done
       = "yup-01.mp3");
  check "bundled sound bytes decode as mp3"
    (let bytes =
       Tui_attention.base64_decode
         (Option.get (Tui_attention_sounds.builtin "bip-bop-01.mp3"))
     in
     String.length bytes = 4574
     && (String.sub bytes 0 3 = "ID3"
        || Char.code bytes.[0] = 0xff));
  (* notify decisions *)
  let trigger_calls = ref [] in
  let play_calls = ref [] in
  let trigger message title =
    trigger_calls := (message, title) :: !trigger_calls;
    true
  in
  let play name volume =
    play_calls := (name, volume) :: !play_calls;
    true
  in
  let result =
    Tui_attention.notify ~config:Tui_attention.default_config
      ~focus:Tui_attention.Blurred ~trigger ~play
      (Tui_attention.request "hi")
  in
  check "attention disabled skip"
    (result.skipped = Some Tui_attention.Attention_disabled && not result.ok);
  let result =
    Tui_attention.notify ~config ~focus:Tui_attention.Unknown ~trigger ~play
      (Tui_attention.request "Session done")
  in
  check "unknown focus: notification skipped, sound always plays"
    ((not result.notification) && result.sound && result.ok
    && !play_calls = [ (Tui_attention.Default, 0.5) ]);
  trigger_calls := [];
  play_calls := [];
  let result =
    Tui_attention.notify ~config ~focus:Tui_attention.Blurred ~trigger ~play
      (Tui_attention.request ~title:"Fix parser"
         ~notification:(true, Tui_attention.When_blurred)
         ~sound:(true, Tui_attention.Always, Some "done", None)
         "Session done")
  in
  check "blurred notify + done sound"
    (result.ok && result.notification && result.sound
    && !trigger_calls = [ ("Session done", "Fix parser") ]
    && !play_calls = [ (Tui_attention.Done, 0.5) ]);
  let result =
    Tui_attention.notify ~config ~focus:Tui_attention.Focused ~trigger ~play
      (Tui_attention.request
         ~notification:(true, Tui_attention.When_blurred)
         ~sound:(false, Tui_attention.Always, None, None)
         "Session done")
  in
  check "focused skip reason"
    (result.skipped = Some Tui_attention.Focused && not result.ok);
  let result =
    Tui_attention.notify ~config ~focus:Tui_attention.Blurred ~trigger ~play
      (Tui_attention.request "   ")
  in
  check "empty message skip"
    (result.skipped = Some Tui_attention.Empty_message);
  (* terminal notification escapes *)
  let env_of pairs name = List.assoc_opt name pairs in
  check "osc9 default"
    (Tui_attention.notification_sequence
       ~env:(env_of [ ("TERM_PROGRAM", "iTerm.app") ])
       ~message:"done" ~title:"OpenCode" ()
     = "\027]9;OpenCode: done\007");
  check "osc777 wezterm"
    (contains
       (Tui_attention.notification_sequence
          ~env:(env_of [ ("TERM_PROGRAM", "WezTerm") ])
          ~message:"done" ~title:"OpenCode" ())
       "]777;notify;OpenCode;done");
  check "osc99 kitty"
    (contains
       (Tui_attention.notification_sequence
          ~env:(env_of [ ("TERM", "xterm-kitty") ])
          ~message:"done" ~title:"OpenCode" ())
       "]99;i=opencode");
  (* --- notifications plugin state machine --- *)
  let session_of = function
    | "ses_parent" ->
        Some { Tui_attention.title = Some "Parent"; parent_id = None }
    | "ses_child" ->
        Some
          { Tui_attention.title = Some "Child"; parent_id = Some "ses_parent" }
    | _ -> None
  in
  let step state event =
    Tui_attention.notifications_step state ~session_of
      ~has_running_child:(fun _ -> false) event
  in
  let state, emission =
    step Tui_attention.notifications_empty
      (Tui_attention.Permission_asked { id = "per_1"; session_id = "ses_parent" })
  in
  check "permission notify"
    (match emission.requests with
     | [ request ] ->
         request.message = "Permission needs input"
         && request.title = Some "Parent"
         && request.notification = Some (true, Tui_attention.When_blurred)
     | _ -> false);
  let _state, emission =
    step state
      (Tui_attention.Permission_asked { id = "per_1"; session_id = "ses_parent" })
  in
  check "permission dedup" (emission.requests = []);
  let _state, emission =
    step Tui_attention.notifications_empty
      (Tui_attention.Execution_succeeded "ses_child")
  in
  check "subagent done sound only"
    (match emission.requests with
     | [ request ] ->
         request.message = "Session done"
         && request.notification = Some (false, Tui_attention.When_blurred)
         && (match request.sound with
             | Some (true, _, Some "subagent_done", _) -> true
             | _ -> false)
     | _ -> false);
  let _state, emission =
    Tui_attention.notifications_step Tui_attention.notifications_empty
      ~session_of ~has_running_child:(fun _ -> true)
      (Tui_attention.Execution_succeeded "ses_parent")
  in
  check "running child suppresses done" (emission.requests = []);
  let _state, emission =
    step Tui_attention.notifications_empty
      (Tui_attention.Execution_failed
         {
           session_id = "ses_parent";
           error_type = "provider.free-limit";
           message = "limit";
         })
  in
  check "free-limit failure silent" (emission.requests = [] && emission.toast = None);
  let _state, emission =
    step Tui_attention.notifications_empty
      (Tui_attention.Execution_failed
         {
           session_id = "ses_parent";
           error_type = "provider.error";
           message = "boom";
         })
  in
  check "failure notify + toast, no done after"
    (List.length emission.requests = 1
    && emission.toast = Some ("Session failed", "boom", "ses_parent"));
  (* --- update-notification --- *)
  let notice kind version source remote : Tui_screens.update_notice =
    {
      notice_kind = kind;
      notice_version = version;
      notice_source = source;
      notice_remote = remote;
    }
  in
  let state =
    Tui_screens.update_notify ~has_updater:true
      Tui_screens.update_notification_empty
      (notice `Available "2.7.0" `Client false)
  in
  check "update notice shows" (state.notification <> None);
  let state =
    Tui_screens.update_notify ~has_updater:true state
      (notice `Available "2.7.0" `Server true)
  in
  check "server notice does not replace client"
    (match state.notification with
     | Some current -> current.notice_source = `Client
     | None -> false);
  let state = Tui_screens.update_dismiss state in
  check "dismiss persists source:version"
    (state.notification = None && state.versions = [ "client:2.7.0" ]);
  let state =
    Tui_screens.update_notify ~has_updater:true state
      (notice `Available "2.7.0" `Client false)
  in
  check "dismissed version never reshows" (state.notification = None);
  let legacy =
    {
      Tui_screens.update_notification_empty with
      versions = [ "2.7.0" ];
    }
  in
  check "legacy bare client version dismissed"
    ((Tui_screens.update_notify ~has_updater:true legacy
        (notice `Available "2.7.0" `Client false))
       .notification
     = None);
  let installed =
    Tui_screens.update_notify ~has_updater:true
      Tui_screens.update_notification_empty
      (notice `Installed "2.7.0" `Server true)
  in
  check "remote installed does not arm epilogue"
    (installed.epilogue_version = None);
  let installed =
    Tui_screens.update_notify ~has_updater:true
      Tui_screens.update_notification_empty
      (notice `Installed "2.7.0" `Client false)
  in
  check "local installed arms epilogue"
    (installed.epilogue_version = Some "2.7.0");
  check "open from remote notification blocked"
    (Tui_screens.update_open ~has_updater:true ~origin:`Notification
       {
         Tui_screens.update_notification_empty with
         notification = Some (notice `Available "2.7.0" `Server true);
       }
       Tui_screens.Update_current
     = None);
  check "versions json roundtrip"
    (Tui_screens.update_versions_of_json
       (Tui_screens.update_versions_to_json [ "client:2.7.0" ])
     = [ "client:2.7.0" ]);
  (* --- reconnecting / startup-loading --- *)
  check "reconnect grace"
    ((not
        (Tui_screens.reconnecting_visible
           ~status:Tui_screens.Reconnecting_status ~since_ms:0. ~now_ms:999.))
    && Tui_screens.reconnecting_visible
         ~status:Tui_screens.Reconnecting_status ~since_ms:0. ~now_ms:1000.
    && (not
          (Tui_screens.reconnecting_visible ~status:Tui_screens.Connecting
             ~since_ms:0. ~now_ms:4999.))
    && not
         (Tui_screens.reconnecting_visible ~status:Tui_screens.Connected
            ~since_ms:0. ~now_ms:99999.));
  check "reconnecting lines"
    (Tui_screens.reconnecting_lines ~managed:true
     = [ "Restarting service…"; "Your session will resume automatically." ]
    && Tui_screens.reconnecting_lines ~managed:false
       = [ "Connection lost…"; "Reconnecting to the server automatically." ]);
  let loading = Tui_screens.startup_loading_empty in
  let loading =
    Tui_screens.startup_loading_step loading ~ready:false ~now_ms:0.
  in
  check "startup hidden before 500ms" (not loading.startup_show);
  let loading =
    Tui_screens.startup_loading_step loading ~ready:false ~now_ms:500.
  in
  check "startup shows at 500ms" loading.startup_show;
  let loading =
    Tui_screens.startup_loading_step loading ~ready:true ~now_ms:1000.
  in
  check "startup holds 3000ms" loading.startup_show;
  let loading =
    Tui_screens.startup_loading_step loading ~ready:true ~now_ms:3500.
  in
  check "startup hides after hold" (not loading.startup_show);
  check "startup text"
    (Tui_screens.startup_loading_text ~ready:true ~label:None
     = "Finishing startup…"
    && Tui_screens.startup_loading_text ~ready:false ~label:None
       = "Loading plugins…"
    && Tui_screens.startup_loading_label ~plugins_ready:true
       = "Loading session…");
  (* --- migration overlay --- *)
  let progress : Tui_screens.migration_progress =
    {
      migration_label = "Migrating sessions";
      migration_numerator = Some 3;
      migration_denominator = Some 10;
    }
  in
  check "migration line count"
    (Tui_screens.migration_line progress = "Migrating sessions 3/10"
    && Tui_screens.migration_line
         { progress with migration_denominator = None }
       = "Migrating sessions 3"
    && Tui_screens.migration_line
         { progress with migration_numerator = None }
       = "Migrating sessions");
  check "migration transient retry budget"
    (Tui_screens.migration_poll_step ~failures:29 (`Transient "503")
     = Tui_screens.Migration_retry 30
    && Tui_screens.migration_poll_step ~failures:30 (`Transient "503")
       = Tui_screens.Migration_failed "503"
    && Tui_screens.migration_transient ~transport:false ~status:(Some 503)
    && not (Tui_screens.migration_transient ~transport:false ~status:(Some 404)));
  check "migration status json"
    (match
       Tui_screens.migration_status_of_json
         (Json.Object
            [
              ("status", Json.String "running");
              ( "progress",
                Json.Object
                  [
                    ("label", Json.String "Migrating");
                    ("numerator", Json.Number "1");
                  ] );
            ])
     with
     | Tui_screens.Migration_running progress ->
         progress.migration_label = "Migrating"
         && progress.migration_numerator = Some 1
     | _ -> false);
  (* --- theme-error-toast --- *)
  let toast = Tui_screens.theme_error_toast ~name:"mine" ~message:"bad" in
  check "theme error toast"
    (toast.toast_title = Some "Failed to load theme: mine"
    && toast.message = "bad"
    && toast.variant = Tui_screens.Toast_error);
  (* --- error component --- *)
  check "crash palette"
    ((Tui_screens.crash_palette ~light:false).crash_primary = "#fab283"
    && (Tui_screens.crash_palette ~light:true).crash_bg = "#ffffff");
  check "crash thresholds"
    (Tui_screens.crash_content_width ~width:200 = 84
    && Tui_screens.crash_content_width ~width:20 = 24
    && Tui_screens.crash_show_subtext ~height:18
    && not (Tui_screens.crash_show_footer ~height:19));
  check "crash keys"
    (Tui_screens.crash_key ~selected:0 ~ctrl:true "c"
     = Tui_screens.Crash_quit
    && Tui_screens.crash_key ~selected:0 ~ctrl:false "right"
       = Tui_screens.Crash_move 1
    && Tui_screens.crash_key ~selected:0 ~ctrl:false "left"
       = Tui_screens.Crash_move 2
    && Tui_screens.crash_activate 1 = Tui_screens.Crash_restart);
  let url =
    Tui_screens.crash_issue_url ~message:"boom" ~stack:"frame1\nframe2"
      ~version:"2.6.6" ~os:"Linux 6.1 (x64)" ~terminal:"xterm in tmux"
  in
  check "issue url prefilled"
    (contains url "template=bug-report.yml"
    && contains url "title=TUI+crash%3A+boom"
    && contains url "opencode-version=2.6.6");
  let long_url =
    Tui_screens.crash_issue_url ~message:"boom"
      ~stack:(String.make 20000 'x') ~version:"2.6.6" ~os:"Linux"
      ~terminal:"xterm"
  in
  check "issue url budget + truncation marker"
    (String.length long_url <= 6000 && contains long_url "truncated");
  check "describe terminal"
    (Tui_screens.describe_terminal
       ~env:(env_of [ ("TERM_PROGRAM", "iTerm.app");
                      ("TERM_PROGRAM_VERSION", "3.5");
                      ("TMUX", "/tmp/tmux") ])
     = "iTerm.app 3.5 in tmux");
  check "describe os emulated"
    (Tui_screens.describe_os ~platform:"win32" ~release:"10.0" ~arch:"x64"
       ~processor_identifier:(Some "ARMv8")
     = "Windows 10.0 (x64, emulated on ARM64)");
  let lines =
    Tui_screens.crash_lines ~width:80 ~height:24 ~message:"boom"
      ~stack:"frame1\nframe2" ~version:"2.6.6" ~selected:0
      ~copy_state:Tui_screens.Crash_idle ~scroll:0
  in
  check "crash lines shape"
    (List.length lines = 24
    && List.exists (fun line -> contains line "OpenCode crashed") lines
    && List.exists (fun line -> contains line "Copy report") lines
    && List.exists (fun line -> contains line "Stack trace") lines
    && List.exists (fun line -> contains line "OpenCode 2.6.6") lines);
  (* --- clipboard read errors --- *)
  check "clipboard error messages"
    (Prompt_attach.clipboard_read_error Prompt_attach.Clipboard_timed_out
     = Some "Clipboard read timed out"
    && Prompt_attach.clipboard_read_error Prompt_attach.Clipboard_unsupported
       = Some "Clipboard read is not supported on this system"
    && Prompt_attach.clipboard_read_error Prompt_attach.Clipboard_empty = None);
  print_endline "par258 ok"
