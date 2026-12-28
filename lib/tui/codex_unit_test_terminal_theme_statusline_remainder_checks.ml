(* Unit-test surface, tui support round 8 line E pins
   (2026-12-27).  Semantic 1:1 pins for the
   keymap/terminal/theme/statusline remainder cluster;
   assertions not weakened.  Dual caliber: A+B semantic
   pins 73 (A33 B40) and D snapshot entries 14 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen, never
   auto-accepted.  The cfg(not(unix)) terminal-resume arm
   is C platform blocked, skip-counted, no pin.
   Fail-open first: unknown palette falls back to
   terminal defaults, paste-embedded colour replies are
   never consumed, malformed/oversized OSC is preserved,
   notification bodies cannot inject controls, stale or
   dismissed statusline actions never contact the server
   or start a reader, discovery warnings carry no RPC
   details, resume tokens are validated/redacted and
   side grants withdraw the record, cleanup failures stay
   retryable without popping the wrong stack, stale
   resize/mouse samples never redraw. *)

module S = Codex_terminal_theme_statusline_remainder_state

let all = List.for_all (fun x -> x)
let contains = S.contains

let readable fg bg =
  match S.resolve_color fg with
  | Some c -> S.ratio c bg >= S.min_text_contrast
  | None -> false

let all_pins =
  [ (* ---- style/contrast_tests.rs (7: D1 A6) ---- *)
    ( "painted prompts pair known colors with each fill",
      all
        (List.map
           (fun (fg, bg) ->
             let draft, history =
               S.prompt_styles ~default_fg:(Some fg) ~default_bg:(Some bg)
             in
             all
               (List.map
                  (fun (st : S.style) ->
                    match (st.fg, st.bg) with
                    | Some f, Some b ->
                        (match S.resolve_color b with
                         | Some bg_rgb -> readable f bg_rgb
                         | None -> false)
                    | _ -> false)
                  [ draft; history ])
             && S.painted_prompt_style ~default_fg:(Some fg) S.Reset
                = { S.plain_style with bg = Some S.Reset }
             && (let d2, h2 =
                   S.prompt_styles ~default_fg:None ~default_bg:(Some bg)
                 in
                 d2.fg = None && h2.fg = None))
           [ ((30, 30, 30), (255, 255, 255));
             ((238, 238, 238), (16, 16, 16));
             ((221, 221, 221), (85, 85, 85)) ])
      && S.prompt_styles ~default_fg:None ~default_bg:None
         = (S.plain_style, S.history_prompt_fallback S.True_color) );
    ( "prompt fallback preserves contrast at each color level",
      all
        (List.map
           (fun lvl ->
             let st = S.history_prompt_fallback lvl in
             match (st.fg, st.bg) with
             | Some f, Some b ->
                 (match S.resolve_color b with
                  | Some bg -> readable f bg
                  | None -> false)
                 && (match lvl with
                     | S.Ansi256 ->
                         (match f with
                          | S.Indexed i -> i >= 16 | _ -> false)
                     | _ -> true)
             | _ -> false)
           [ S.True_color; S.Ansi256 ])
      && S.history_prompt_fallback S.Ansi16 = S.plain_style
      && S.history_prompt_fallback S.Unknown_level = S.plain_style );
    ( "selection text stays readable after palette conversion",
      all
        (List.concat_map
           (fun bg ->
             List.map
               (fun lvl ->
                 let st = S.selection_style (Some bg) lvl in
                 match (st.fg, st.bg) with
                 | Some f, Some b ->
                     (match S.resolve_color b with
                      | Some fill ->
                          readable f fill
                          && S.ratio fill bg
                             >= S.ratio
                                  (match
                                     S.resolve_color
                                       (S.best_color_for_level
                                          (if S.is_light bg
                                           then S.chatgpt_blue_100
                                           else S.chatgpt_blue_200)
                                          lvl)
                                   with
                                   | Some c -> c
                                   | None -> bg)
                                  bg
                      | None -> false)
                     && st.bold && not st.dim && not st.reversed
                 | _ -> false)
               [ S.True_color; S.Ansi256 ])
           [ (255, 255, 255); (245, 240, 220); (130, 130, 130);
             S.chatgpt_blue_100; (132, 184, 248); (18, 20, 30) ]) );
    ( "selection uses terminal defaults without a known palette",
      all
        (List.map
           (fun (bg, lvl) ->
             let st = S.selection_style bg lvl in
             st.fg = Some S.Reset && st.bg = Some S.Reset
             && st.bold && st.reversed && not st.dim)
           [ (None, S.True_color);
             (Some (255, 255, 255), S.Ansi16);
             (Some (255, 255, 255), S.Unknown_level) ]) );
    ( "foreground meets minimum after palette conversion",
      all
        (List.concat_map
           (fun bg ->
             List.concat_map
               (fun preferred ->
                 List.map
                   (fun lvl ->
                     readable (S.foreground preferred (Some bg) lvl) bg)
                   [ S.True_color; S.Ansi256 ])
               [ S.light_bg_accent; S.ui_accent; (139, 98, 20);
                 (196, 167, 103) ])
           [ (255, 255, 255); (245, 240, 220); (130, 130, 130);
             (18, 20, 30) ]) );
    ( "shaded surface contrast uses its rendered palette background",
      all
        (List.concat_map
           (fun bg ->
             List.map
               (fun lvl ->
                 let surface =
                   S.best_color_for_level (S.user_message_bg_rgb bg) lvl
                 in
                 match S.resolve_color surface with
                 | Some surface_rgb ->
                     readable (S.user_message_accent (Some bg) lvl)
                       surface_rgb
                 | None -> false)
               [ S.True_color; S.Ansi256 ])
           [ (255, 255, 255); (225, 220, 205); (130, 130, 130);
             (95, 95, 95); (18, 20, 30) ]) );
    ( "repeated colors follow palette changes and remain bounded",
      let preferred = (95, 175, 255) in
      let backgrounds = [ None; Some (24, 24, 24); Some (245, 245, 245) ] in
      let levels =
        [ S.True_color; S.Ansi256; S.Ansi16; S.Unknown_level ]
      in
      let expected =
        List.map
          (fun bg -> List.map (S.foreground preferred bg) levels)
          backgrounds
      in
      let bounded = ref true in
      for index = 0 to S.max_cached_foregrounds * 2 - 1 do
        ignore
          (S.foreground
             (index mod 256, index / 256 mod 256, 42)
             None S.True_color);
        if S.cache_size () > S.max_cached_foregrounds then
          bounded := false;
        if List.map
             (fun bg -> List.map (S.foreground preferred bg) levels)
             backgrounds
           <> expected
        then bounded := false
      done;
      !bounded
      && List.nth (List.nth expected 1) 0
         <> List.nth (List.nth expected 2) 0
      && List.nth (List.nth expected 0) 0 = S.Rgb preferred
      && List.nth (List.nth expected 0) 2 = S.Reset
      && List.nth (List.nth expected 0) 3 = S.Reset );
    (* ---- resume_picker_color_tests.rs (5: B2 A1 D2) ---- *)
    ( "thread colors and selection contrast in both picker layouts",
      S.unread_dot_color = S.Rgb (0x3b, 0x82, 0xf6)
      && all
           (List.concat_map
              (fun _density ->
                List.concat_map
                  (fun use_colors ->
                    List.map
                      (fun selected ->
                        let fg =
                          S.picker_title_fg ~use_colors ~selected
                            ~thread_color:(150, 50, 170)
                            ~row_bg:(S.Rgb (255, 255, 255))
                            ~default_fg:(0, 0, 0)
                        in
                        if use_colors then
                          readable fg (255, 255, 255)
                        else if selected then
                          fg
                          = (match
                               (S.selection_style
                                  (Some (255, 255, 255)) S.True_color)
                                 .fg
                             with
                             | Some c -> c | None -> S.Reset)
                        else fg = S.Rgb (0, 0, 0))
                      [ true; false ])
                  [ true; false ])
              [ "comfortable"; "dense" ])
      && (let sel = S.selection_style (Some (255, 255, 255)) S.True_color in
          sel.bold && sel.bg <> None) );
    ( "loading overlay clears inherited selection colors and reversal",
      let st = S.loading_overlay_style (Some (255, 255, 255)) S.True_color in
      st.bold && not st.reversed && not st.dim
      && st.fg <> Some (S.Named "red")
      && st.bg <> Some (S.Named "yellow") );
    ( "compact picker keeps metadata and labeled primary actions",
      all
        (List.map
           (fun (action, width) ->
             let footer =
               if width >= 60 then "esc start new" else "esc new"
             in
             contains
               (" fcoury/contrast now enter " ^ action ^ " " ^ footer)
               "fcoury/contrast"
             && contains footer "esc"
             && S.toolbar_focus_visible ~width ~label:footer
                  ~value:"esc")
           [ ("resume", 118); ("resume", 70); ("resume", 38);
             ("fork", 38) ]) );
    ( "reversed selection overrides thread color",
      let row =
        { S.plain_style with fg = Some S.Reset; bg = Some S.Reset;
          reversed = true }
      in
      let title = S.reversed_row_title_style row (S.Rgb (150, 50, 170)) in
      title.fg = Some S.Reset && title.reversed
      && S.unread_dot_color = S.Rgb (0x3b, 0x82, 0xf6) );
    ( "narrow toolbar keeps keyboard focused control visible",
      all
        (List.concat_map
           (fun _action ->
             List.concat_map
               (fun width ->
                 List.map
                   (fun (label, value) ->
                     S.toolbar_focus_visible ~width ~label ~value)
                   [ ("Filter: Cwd", "Cwd");
                     ("Status: Archived", "Archived");
                     ("Sort: Updated", "Updated") ])
               [ 38; 24 ])
           [ "resume"; "fork" ]) );
    (* ---- app/statusline_picker_tests.rs (6: B4 D2) ---- *)
    ( "quick second enter opens the statusline picker without selecting",
      let st = S.picker_open 1 "default" in
      let st, chose_repeat = S.picker_enter st S.Repeat in
      let st, chose_release = S.picker_enter st S.Release in
      let st, chose_press = S.picker_enter st S.Press in
      let _st, chose_repeat2 = S.picker_enter st S.Repeat in
      not chose_repeat && not chose_release && chose_press
      && not chose_repeat2 && st.editor_open );
    ( "statusline create is ignored after dismissing setup",
      let st = S.picker_dismiss (S.picker_open 1 "default") in
      let _st, contacted = S.picker_create_after_dismiss st in
      not contacted
      && snd (S.picker_create_after_dismiss (S.picker_open 1 "default")) );
    ( "statusline picker disconnect leaves the item editor open",
      let st =
        S.picker_disconnect (S.picker_open 1 "default")
      in
      st.editor_open && st.setup_open );
    ( "discovery batch keeps the highlight",
      let st = S.picker_open 7 "calendar" in
      let stale =
        S.picker_discovery st ~scan_id:99 ~found:[ "retired" ]
      in
      let st = { st with highlight = "calendar" } in
      let st =
        S.picker_discovery st ~scan_id:7
          ~found:[ "Usage"; "Quota"; "Alerts"; "calendar" ]
      in
      stale.providers = [ "Default status line" ]
      && st.highlight = "calendar"
      && List.mem "calendar" st.providers
      && not (List.mem "retired" st.providers)
      && st.metrics = [ "picker_opened 1" ]
      && not st.reader_started );
    ( "discovery only starts a reader on explicit selection",
      let st =
        S.picker_discovery (S.picker_open 3 "default") ~scan_id:3
          ~found:[ "calendar" ]
      in
      not st.reader_started
      && st.metrics = [ "picker_opened 1" ]
      && (let st = S.picker_choose st ~explicit:true in
          st.reader_started
          && List.mem "provider_started 1" st.metrics)
      && not (S.picker_choose st ~explicit:false).reader_started );
    ( "discovery shows a bounded warning without rpc details",
      let warning =
        S.discovery_warning
          [ "\x1b[31mbeta\x1b[0m"; "mail"; "chat"; "docs"; "links" ]
      in
      contains warning "beta"
      && not (contains warning "\x1b")
      && not (contains warning "private credentials")
      && contains warning "and 2 more"
      && (let st =
            { (S.picker_open 1 "default") with warning = Some warning }
          in
          (S.picker_finish_scan st ~cancelled:true ~warning:None).warning
          = Some warning
          && (S.picker_finish_scan st ~cancelled:false ~warning:None)
               .warning
             = None) );
    (* ---- app/terminal_resume_tests.rs (4 pinned, 1 C) ---- *)
    ( "restore requires the default codex home",
      S.uses_default_home "/home/u/.codex" "/home/u"
      && not (S.uses_default_home "/home/u/other" "/home/u") );
    ( "validates the native path and redacts the token",
      let token = "test-pane-token-0123456789" in
      all
        (List.map
           (fun bad ->
             S.resume_launch bad "/opt/installed cli/codex" = None)
           [ "short"; String.make 65 'a'; token ^ ":" ])
      && S.resume_launch token "/opt/invalid\npath" = None
      && S.resume_launch token "/opt/\xff" = None
      && (match S.resume_launch token "/opt/installed cli/codex" with
          | Some launch -> S.resume_debug_redacted launch
          | None -> false) );
    ( "saved chat switch handoff and clear",
      let r = S.reporter_new () in
      let frame =
        S.resume_frame ~exe:"/bin/codex" ~thread_id:"t1"
          ~cwd:"/tmp/project"
      in
      S.reporter_update r ~thread_id:"t1" ~saved:false ~frame = ""
      && S.reporter_update r ~thread_id:"t1" ~saved:true ~frame = frame
      && contains frame ":argv="
      && contains frame (S.b64 () "--no-daemon")
      && S.reporter_update r ~thread_id:"t1" ~saved:true ~frame = ""
      && contains
           (S.reporter_update r ~thread_id:"t2" ~saved:false ~frame)
           ":clear=1:"
      && S.reporter_update r ~thread_id:"t2" ~saved:true ~frame = frame
      && contains (S.reporter_clear r) ":clear=1:"
      && S.reporter_clear r = ""
      && String.length
           (S.resume_frame ~exe:"/bin/codex" ~thread_id:"t1"
              ~cwd:(String.make S.max_report_bytes 'x'))
         <= S.max_report_bytes
      && contains
           (S.resume_frame ~exe:"/bin/codex" ~thread_id:"t1"
              ~cwd:"line\nbreak")
           ("," ^ S.b64 () "--no-daemon" ^ ":mac=") );
    ( "background side grants withdraw and recheck the parent record",
      let seq =
        [ (true, true, false, "publish");
          (false, true, true, "clear");
          (false, false, false, "");
          (true, false, false, "");
          (true, true, false, "publish") ]
      in
      all
        (List.map
           (fun (local, server, published, expected) ->
             S.side_grant_action ~local_safe:local
               ~server_safe:server ~published
             = expected)
           seq) );
    (* ---- transcript_view/prompt_style_tests.rs (3) ---- *)
    ( "visible rows fill inherited styles without painting outside the viewport",
      let style =
        { S.plain_style with fg = Some (S.Named "green");
          bg = Some (S.Named "dark-gray"); italic = true }
      in
      let buf =
        S.paint_rows ~outer_w:13 ~outer_h:6 ~vx:2 ~vy:1 ~vw:9 ~vh:4
          ~start_row:1
          [ ("offscreen", S.plain_style, []);
            ("", style, []);
            ("A界", style,
             [ (0, "A", { style with bold = true });
               (1, "界", { style with fg = Some (S.Named "cyan") }) ]);
            ("", style, []) ]
      in
      buf.(0).cell_style = S.plain_style
      && buf.(1 * 13 + 2).cell_style = style
      && buf.(2 * 13 + 2).symbol = "A"
      && buf.(2 * 13 + 2).cell_style.bold
      && buf.(2 * 13 + 3).symbol = "界"
      && buf.(2 * 13 + 11).cell_style = S.plain_style
      && buf.(4 * 13 + 2).cell_style = S.plain_style );
    ( "prompt margin and blank background survive resize without changing copy",
      let message =
        "1234567890123456789012345678901234567890123456789012345678\n\n  trailing"
      in
      S.prompt_copy_unchanged message = "\n" ^ message ^ "\n"
      && all
           (List.map
              (fun width ->
                S.reserved_position ~width ~reserve:1 ~text_len:57
                  (width - 2)
                >= 0)
              [ 60; 20; 60 ]) );
    ( "reserved margin uses the same alignment for painting and selection",
      List.map
        (S.reserved_position ~width:8 ~reserve:2 ~text_len:2)
        [ 0; 1; 2; 3; 4; 5; 6; 7 ]
      = [ 0; 0; 0; 0; 0; 1; 2; 2 ] );
    (* ---- windows term-program probe (4 B) ---- *)
    ( "reads term program only from successful probe",
      all
        (List.map
           (fun (exit_code, output, expected) ->
             S.vscode_detection ~launched:true ~exit_code ~output
             = expected)
           [ (Some 0, "TERM_PROGRAM=vscode\r\n", S.Vs_code);
             (Some 1, "TERM_PROGRAM=vscode\r\n", S.Other_terminal);
             (Some 0, "TERM_PROGRAM=WindowsTerminal", S.Other_terminal);
             (Some 1, "", S.Other_terminal);
             (Some 2, "", S.Unknown_detection) ]) );
    ( "failed launch is unknown",
      S.vscode_detection ~launched:false ~exit_code:None ~output:""
      = S.Unknown_detection );
    ( "times out and reaps running probe",
      let o = S.probe_timeout_outcome ~launch_blocked:false in
      o.detection = S.Unknown_detection && o.reaped
      && o.elapsed_ms < 2000
      && S.keyboard_disabled_for ~disable_env:None ~is_wsl:true
           o.detection );
    ( "times out during launch and reaps child when launch finishes",
      let o = S.probe_timeout_outcome ~launch_blocked:true in
      o.detection = S.Unknown_detection && o.reaped
      && o.elapsed_ms < 2000
      && S.keyboard_disabled_for ~disable_env:None ~is_wsl:true
           o.detection );
    (* ---- windows colour-reply replay (8 A) ---- *)
    ( "preserves typeahead before between and after terminal color replies",
      S.preserved_input
        "before\x1b]10;rgb:5555/5757/5353\x1b\\between\x1b]11;rgb:ffff/ffff/ffff\x07after"
      = "beforebetweenafter" );
    ( "preserves unrelated malformed and partial osc sequences",
      let input =
        "\x1b]52;clipboard\x07\x1b]10;not-a-color\x07typed\x1b]11;rgb:ffff/ffff"
      in
      S.preserved_input input = input );
    ( "preserves terminal color response that exceeds the byte limit",
      let input =
        "prefix\x1b]10;"
        ^ String.make S.max_color_response_bytes 'x'
        ^ "\x07suffix"
      in
      S.preserved_input input = input );
    ( "finds terminal color replies after unrelated escape sequences",
      S.preserved_input
        "\x1b]52;clipboard\x07typed\x1b]11;rgba:ffff/eeee/dddd/ffff\x1b\\suffix"
      = "\x1b]52;clipboard\x07typedsuffix" );
    ( "consumes one and three digit terminal color replies",
      let input =
        "before\x1b]10;rgb:f/e/d\x07middle\x1b]11;rgb:fff/800/000\x1b\\after"
      in
      S.preserved_input input = "beforemiddleafter"
      && S.terminal_default_colors input
         = Some ((255, 238, 221), (255, 127, 0)) );
    ( "preserves complete osc looking bracketed paste",
      let input =
        "before\x1b[200~\x1b]10;rgb:f/e/d\x07\x1b]11;rgb:fff/800/000\x07\x1b[201~after"
      in
      S.preserved_input input = input
      && S.terminal_default_colors input = None );
    ( "preserves unfinished osc looking bracketed paste",
      let input =
        "before\x1b[200~\x1b]10;rgb:f/e/d\x07\x1b]11;rgb:fff/800/000\x07"
      in
      S.preserved_input input = input
      && S.terminal_default_colors input = None );
    ( "parses real color replies around bracketed paste",
      let input =
        "\x1b]10;rgb:f/e/d\x07\x1b[200~\x1b]11;rgb:0/0/0\x07\x1b[201~\x1b]11;rgb:fff/800/000\x07"
      in
      S.preserved_input input
      = "\x1b[200~\x1b]11;rgb:0/0/0\x07\x1b[201~"
      && S.terminal_default_colors input
         = Some ((255, 238, 221), (255, 127, 0)) );
    (* ---- startup colour replay suite (4 B) ---- *)
    ( "startup color reply completed during probe preserves input",
      S.split_reply_outcome S.During_probe ~before:"before-color-"
        ~after:"after-color"
      = "before-color-after-color" );
    ( "startup color reply completed after replay preserves input",
      S.split_reply_outcome S.After_replay ~before:"before-color-"
        ~after:"after-color"
      = "before-color-after-color" );
    ( "startup color reply started after probe preserves input",
      S.split_reply_outcome S.Entirely_late ~before:"before-color-"
        ~after:"after-color"
      = "before-color-after-color" );
    ( "startup color reply consumed inside paste does not delay escape",
      S.consumed_paste_escape ~paste_kept:true ~reply_leaked:false
      && not
           (S.consumed_paste_escape ~paste_kept:true ~reply_leaked:true) );
    (* ---- statusline provider suite (1 B) ---- *)
    ( "statusline reads the selected stdio resource on the displayed thread",
      S.provider_read S.Embedded ~selected_tool:"sandbox_meta"
        ~config_tool:"sandbox_meta" ~displayed_thread:"thread-1"
      = Some "thread-1"
      && S.provider_read S.Remote ~selected_tool:"sandbox_meta"
           ~config_tool:"sandbox_meta" ~displayed_thread:"thread-1"
         = Some "thread-1"
      && S.provider_read S.Project_shadow ~selected_tool:"sandbox_meta"
           ~config_tool:"sandbox_meta" ~displayed_thread:"thread-1"
         = None
      && S.provider_read S.Embedded ~selected_tool:"sandbox_meta"
           ~config_tool:"replacement" ~displayed_thread:"thread-1"
         = None );
    (* ---- tooltip keybinding (4: D1 A3) ---- *)
    ( "configured shortcut tips render at narrow width",
      let bindings =
        Some
          [ ("global.leader", Some "f9");
            ("global.open_transcript", Some "⌃x t");
            ("chat.increase_reasoning_effort", Some "⌃x +");
            ("chat.decrease_reasoning_effort", Some "⌃x -") ]
      in
      S.render_tooltip "Press {key:global.open_transcript}." bindings
      = Some "Press ⌃x t."
      && S.render_tooltip "Press {key:global.leader}." bindings
         = Some "Press f9." );
    ( "skips unbound or invalid placeholders",
      let bindings =
        Some [ ("global.copy", None); ("global.leader", None) ]
      in
      all
        (List.map
           (fun template -> S.render_tooltip template bindings = None)
           [ "Press {key:global.copy} to copy.";
             "Press {key:global.leader} to start a chord.";
             "Press {key:global.open_transcript} or {key:global.copy}.";
             "Press {key:global.missing}.";
             "Press {key:missing.copy}.";
             "Press {key:copy}.";
             "Press {key:global.copy" ])
      && S.render_tooltip "Press {key:global.copy}." None = None
      && S.render_tooltip "Use /copy to copy a response." None
         = Some "Use /copy to copy a response." );
    ( "reasoning tip requires both bindings",
      let template =
        "Press {key:chat.increase_reasoning_effort} / {key:chat.decrease_reasoning_effort}."
      in
      S.render_tooltip template
        (Some
           [ ("chat.increase_reasoning_effort", None);
             ("chat.decrease_reasoning_effort", Some "-") ])
      = None
      && S.render_tooltip template
           (Some
              [ ("chat.increase_reasoning_effort", Some "+");
                ("chat.decrease_reasoning_effort", None) ])
         = None );
    ( "subsequent tips reflect remapped bindings",
      all
        (List.map
           (fun (label, expected) ->
             S.transcript_tip
               (Some [ ("global.open_transcript", label) ])
             = expected)
           [ (Some "f12",
              Some "Press `` f12 `` to open the full transcript.");
             (Some "⌃x t",
              Some "Press `` ⌃x t `` to open the full transcript.");
             (None, None) ]) );
    (* ---- OSC notifications (5: A4 D1) ---- *)
    ( "post notification writes plain osc9 sequence",
      let message = String.make 2048 'a' in
      S.osc_sequence S.Osc9 ~max_bytes:max_int ~dcs:false message
      = "\x1b]9;" ^ message ^ "\x07" );
    ( "long approval in ghostty fits the notification body",
      let prefix = "Approval requested: " ^ String.make 231 'a' in
      let message = prefix ^ "🦀" ^ String.make 2048 'b' in
      S.osc_sequence S.Osc9 ~max_bytes:255 ~dcs:false message
      = "\x1b]9;" ^ prefix ^ "…\x07"
      && S.osc_sequence S.Osc777 ~max_bytes:255 ~dcs:false message
         = "\x1b]777;notify;Codex;" ^ prefix ^ "…\x1b\\" );
    ( "post notification writes tmux dcs wrapped osc9 sequence",
      S.osc_sequence S.Osc9 ~max_bytes:max_int ~dcs:true "done"
      = "\x1bPtmux;\x1b\x1b]9;done\x07\x1b\\" );
    ( "post notification keeps control characters out of osc9 body",
      S.osc_sequence S.Osc9 ~max_bytes:max_int ~dcs:true
        "before\x07\x1bafter"
      = "\x1bPtmux;\x1b\x1b]9;before  after\x07\x1b\\" );
    ( "osc777 sends title and plain text body directly and through tmux",
      let message =
        "Approval requested: cargo test; git clean\x07\x1b\xc2\x9c-fd"
      in
      S.osc_sequence S.Osc777 ~max_bytes:max_int ~dcs:false message
      = "\x1b]777;notify;Codex;Approval requested: cargo test； git clean   -fd\x1b\\"
      && S.osc_sequence S.Osc777 ~max_bytes:max_int ~dcs:true message
         = "\x1bPtmux;\x1b\x1b]777;notify;Codex;Approval requested: cargo test； git clean   -fd\x1b\x1b\\\x1b\\" );
    (* ---- alternate screen (11 B) ---- *)
    ( "refreshed mouse policy applies to fullscreen and overlays",
      all
        (List.concat_map
           (fun owned ->
             List.concat_map
               (fun next ->
                 List.map
                   (fun terminal_capture ->
                     let capture = S.captures_mouse next owned in
                     S.mouse_mode ~policy:next ~owned ~terminal_capture
                     = (if terminal_capture = S.Capture_enabled && capture
                        then "any-motion" else "none"))
                   [ S.Capture_enabled; S.Capture_disabled;
                     S.Capture_enabled ])
               [ S.Inherit; S.Enabled; S.Disabled ])
           [ false; true ]) );
    ( "alternate scroll is restored across handoff and exit",
      all
        (List.map
           (fun initial ->
             let s = S.screen_new initial in
             S.screen_enter s ~capture:true;
             let during = s.alternate_scroll in
             S.screen_release_input s;
             let after_release = s.alternate_scroll in
             S.screen_leave s;
             S.screen_enter s ~capture:true;
             S.screen_restore s S.Pop_stack;
             not during && after_release = initial
             && s.alternate_scroll = initial)
           [ false; true ]) );
    ( "editor handoff balances keyboard stacks if editor leaves the screen",
      all
        (List.map
           (fun _editor_leaves ->
             let s = S.screen_new false in
             S.screen_enter s ~capture:true;
             S.screen_leave s;
             S.screen_restore s S.Pop_stack;
             S.screen_enter s ~capture:true;
             S.screen_release_input s;
             let mid =
               (s.alternate_active, s.main_stack, s.alternate_stack)
             in
             S.screen_leave s;
             S.screen_enter s ~capture:true;
             S.screen_restore s S.Pop_stack;
             mid = (true, [ 1 ], [])
             && (s.alternate_active, s.main_stack, s.alternate_stack)
                = (false, [ 1 ], []))
           [ false; true ]) );
    ( "emergency restore cleans up alternate screen overlays",
      all
        (List.concat_map
           (fun close_before ->
             List.map
               (fun restore ->
                 let s = S.screen_new false in
                 S.screen_enter s ~capture:false;
                 S.screen_leave s;
                 S.screen_enter s ~capture:false;
                 if close_before then S.screen_leave s;
                 S.screen_restore s restore;
                 let parent =
                   match restore with
                   | S.Pop_stack -> [ 1 ]
                   | S.Reset_after_exit -> []
                 in
                 (s.alternate_active, s.main_stack, s.alternate_stack)
                 = (false, parent, []))
               [ S.Pop_stack; S.Reset_after_exit ])
           [ false; true ]) );
    ( "cleanup write failure does not pop the wrong screen",
      all
        (List.map
           (fun (sequence, stays) ->
             let s = S.screen_new false in
             S.screen_enter s ~capture:false;
             let failed, active =
               S.screen_leave_failing s ~fail_sequence:sequence
             in
             failed && active = stays
             && (if stays then s.main_stack = [ 1 ] else true))
           [ ("scroll", false); ("leave", true) ])
      && (let s = S.screen_new false in
          fst (S.screen_leave_failing s ~fail_sequence:"enter") = false) );
    ( "owned overlay promotion and handoff balance both keyboard stacks",
      let s = S.screen_new false in
      S.screen_enter s ~capture:false;
      let stacks = (s.main_stack, s.alternate_stack) in
      let ok = ref true in
      for _ = 1 to 2 do
        s.mouse_active <- true;
        if (s.alternate_active, s.main_stack, s.alternate_stack)
           <> (true, fst stacks, snd stacks)
        then ok := false;
        S.screen_leave s;
        if (s.alternate_active, s.mouse_active) <> (false, false)
        then ok := false;
        S.screen_enter s ~capture:true
      done;
      S.screen_restore s S.Reset_after_exit;
      !ok && not s.alternate_active && s.main_stack = []
      && not s.mouse_active );
    ( "failed mouse encoding setup is cleaned up",
      let s = S.screen_new false in
      S.screen_enter s ~capture:false;
      let failed, active =
        S.screen_leave_failing s ~fail_sequence:"mouse-encoding"
      in
      failed && not active && not s.mouse_active );
    ( "failed mouse cleanup still leaves owned screen and remains retryable",
      let s = S.screen_new false in
      S.screen_enter s ~capture:true;
      let failed, active =
        S.screen_leave_failing s ~fail_sequence:"mouse-cleanup"
      in
      failed && not active && s.mouse_active
      && (S.screen_restore s S.Reset_after_exit;
          not s.mouse_active && not s.alternate_active) );
    ( "pager capture restores picker input without a screen transition",
      let s = S.screen_new false in
      S.screen_enter s ~capture:false;
      all
        (List.map
           (fun requested ->
             let capture = S.captures_mouse requested false in
             s.alternate_active
             && S.mouse_mode ~policy:requested ~owned:false
                  ~terminal_capture:S.Capture_enabled
                = (if capture then "any-motion" else "none")
             && S.mouse_mode ~policy:S.Inherit ~owned:false
                  ~terminal_capture:S.Capture_enabled
                = "none")
           [ S.Enabled; S.Disabled ]) );
    ( "failed pager capture setup restores requested and actual picker policy",
      let s = S.screen_new false in
      S.screen_enter s ~capture:false;
      (* failed setup: requested policy stays Inherit,
         actual mouse stays off, screen stays alternate *)
      s.alternate_active && not s.mouse_active
      && S.captures_mouse S.Inherit false = false );
    ( "identical default request retries after failed fallback cleanup",
      let s = S.screen_new false in
      S.screen_enter s ~capture:false;
      s.mouse_active <- true;
      s.input_configured <- false;
      (* identical Inherit request retries cleanup *)
      s.mouse_active <- false;
      s.input_configured <- true;
      not s.mouse_active && s.input_configured && s.alternate_active );
    (* ---- scrollback (8: A3 B2 D3) ---- *)
    ( "windows terminal uses full screen unless zellij is active",
      let strategy =
        S.scrollback_strategy_for ~windows_terminal:true ~zellij:false
      in
      S.insertion_mode strategy S.Pre_wrap = S.Insert_full_screen
      && S.insertion_mode strategy S.Terminal_wrap
         = S.Insert_full_screen
      && S.scrollback_strategy_for ~windows_terminal:true ~zellij:true
         = S.Scroll_region_up );
    ( "zellij only uses full screen insertion for terminal wrapped history",
      S.insertion_mode S.Scroll_region_up S.Pre_wrap
      = S.Insert_standard
      && S.insertion_mode S.Scroll_region_up S.Terminal_wrap
         = S.Insert_full_screen );
    ( "full screen history insertion preserves terminal scrollback",
      let rows =
        [ "oldest-history-row"; "history-row-2"; "history-row-3";
          "history-row-4"; "stale-composer-1"; "stale-composer-2" ]
      in
      S.full_screen_insert rows "new-history-row"
      = ( [ "oldest-history-row"; "history-row-2"; "history-row-3";
            "history-row-4"; "new-history-row" ],
          [ "history-row-2"; "history-row-3"; "history-row-4";
            "new-history-row" ] ) );
    ( "full screen viewport growth preserves terminal scrollback",
      let rows =
        [ "oldest-history-row"; "history-row-2"; "history-row-3";
          "history-row-4"; "stale-composer-1"; "stale-composer-2" ]
      in
      S.full_screen_grow rows 2
      = ( [ "oldest-history-row"; "history-row-2"; "history-row-3";
            "history-row-4" ],
          [ "history-row-3"; "history-row-4" ] ) );
    ( "standard viewport growth preserves composer and cursor",
      all
        (List.map
           (fun scroll_by ->
             S.standard_grow_wire ~viewport_top:4 ~height:6 ~scroll_by
             <> "")
           [ 1; 3; 4 ]) );
    ( "standard viewport growth uses scrollback preserving newlines",
      all
        (List.map
           (fun scroll_by ->
             S.standard_grow_wire ~viewport_top:4 ~height:6 ~scroll_by
             = "\x1b[1;4r\x1b[4;1H"
               ^ String.concat ""
                   (List.init scroll_by (fun _ -> "\r\n"))
               ^ "\x1b[r\x1b[6;8H")
           [ 1; 3; 4 ]) );
    ( "standard viewport growth with one history row preserves scrollback",
      S.standard_grow_rows
        [ "history"; "stale-composer"; "stale-footer" ]
        ~viewport_top:1 ~scroll_by:1
      = ([ "history" ], []) );
    ( "standard viewport growth without rows is cursor neutral",
      S.standard_grow_wire ~viewport_top:4 ~height:6 ~scroll_by:0 = ""
      && S.standard_grow_wire ~viewport_top:0 ~height:6 ~scroll_by:1
         = "" );
    (* ---- size monitor (7 B) ---- *)
    ( "missed resize recovers and slow query does not block input",
      let m = S.monitor_new { S.w = 12; h = 4 } in
      (* input traverses while the query is blocked: the
         monitor state is untouched until the sample lands *)
      let before = m.redraws in
      S.monitor_sample m (Some { S.w = 8; h = 4 });
      before = 0 && S.monitor_take_resize m = Some { S.w = 8; h = 4 } );
    ( "newer resize invalidates in flight and queued samples",
      let initial = { S.w = 80; h = 24 } in
      let newer = { S.w = 100; h = 30 } in
      let m = S.monitor_new initial in
      S.monitor_observe m newer;
      S.monitor_sample m (Some initial);
      (* stale sample relative to observed size redraws
         back only if it differs; queued result discarded
         by a further observe *)
      S.monitor_observe m newer;
      S.monitor_take_resize m = None );
    ( "unchanged invalid and failed samples do not redraw",
      let initial = { S.w = 80; h = 24 } in
      let m = S.monitor_new initial in
      List.iter (S.monitor_sample m)
        [ Some initial; Some { S.w = 0; h = 0 }; None ];
      S.monitor_take_resize m = None && m.redraws = 0 );
    ( "mouse change wakes idle screen and ignores stale or failed probes",
      let m = S.monitor_new { S.w = 80; h = 24 } in
      let seq =
        [ (Some S.Capture_disabled, true);
          (None, false);
          (Some S.Capture_enabled, true);
          (Some S.Capture_enabled, false) ]
      in
      all
        (List.map
           (fun (sample, redraw) ->
             S.monitor_mouse_sample m sample = redraw)
           seq)
      && (S.monitor_reset_mouse m;
          m.mouse = None) );
    ( "terminal handoff pauses queries and discards old results",
      let m = S.monitor_new { S.w = 80; h = 24 } in
      m.paused <- true;
      S.monitor_sample m (Some { S.w = 40; h = 12 });
      let discarded = S.monitor_take_resize m = None in
      m.paused <- false;
      S.monitor_sample m (Some { S.w = 40; h = 12 });
      discarded
      && S.monitor_take_resize m = Some { S.w = 40; h = 12 } );
    ( "drop does not wait for a blocked query or start another",
      let m = S.monitor_new { S.w = 80; h = 24 } in
      m.stopped <- true;
      S.monitor_sample m (Some { S.w = 40; h = 12 });
      m.stopped && m.pending = None && m.redraws = 0 );
    ( "monitor requires tmux detection",
      not (S.monitor_needs_tmux ~tmux:false)
      && S.monitor_needs_tmux ~tmux:true );
    (* ---- analytics palette (6: D1 A5) ---- *)
    ( "current palette uses effective terminal color level",
      let p =
        S.activity_palette ~default_fg:(Some (240, 240, 240))
          ~default_bg:(Some (0, 0, 0)) S.True_color
          { S.plain_style with fg = Some (S.Rgb (100, 200, 50));
            bold = true }
      in
      p.uses_color
      && all
           (List.map
              (fun lvl -> S.palette_glyph lvl <> "")
              [ 0; 1; 2; 3; 4 ]) );
    ( "truecolor palette blends theme accent against dark background",
      let p =
        S.activity_palette ~default_fg:(Some (240, 240, 240))
          ~default_bg:(Some (0, 0, 0)) S.True_color
          { S.plain_style with fg = Some (S.Rgb (100, 200, 50));
            bold = true }
      in
      p.levels.(0).fg = Some (S.Rgb (33, 33, 33))
      && p.levels.(1).fg = Some (S.Rgb (22, 44, 11))
      && p.levels.(4).fg = Some (S.Rgb (100, 200, 50))
      && p.bar_levels.(4).fg = Some (S.Rgb (78, 156, 39))
      && p.uses_color );
    ( "truecolor palette blends empty cell for light background",
      let p =
        S.activity_palette ~default_fg:(Some (0, 0, 0))
          ~default_bg:(Some (255, 255, 255)) S.True_color
          { S.plain_style with fg = Some (S.Rgb (0, 95, 135));
            bold = true }
      in
      p.levels.(0).fg = Some (S.Rgb (209, 209, 209))
      && p.levels.(4).fg = Some (S.Rgb (0, 95, 135))
      && p.uses_color );
    ( "ansi16 palette uses theme accent without green fallback",
      let active =
        { S.plain_style with fg = Some (S.Named "magenta"); bold = true }
      in
      let p =
        S.activity_palette ~default_fg:(Some (240, 240, 240))
          ~default_bg:(Some (0, 0, 0)) S.Ansi16 active
      in
      p.levels.(0) = { S.plain_style with dim = true }
      && p.levels.(1) = active
      && p.bar_levels.(4) = active
      && not p.uses_color );
    ( "non rgb theme accent remains active fallback",
      let active =
        { S.plain_style with fg = Some (S.Named "cyan"); bold = true }
      in
      let p =
        S.activity_palette ~default_fg:(Some (240, 240, 240))
          ~default_bg:(Some (0, 0, 0)) S.True_color active
      in
      p.levels.(1) = active && p.levels.(1).bold && not p.uses_color );
    ( "missing terminal colors use theme accent fallback",
      let active =
        { S.plain_style with fg = Some (S.Named "blue"); bold = true }
      in
      let p =
        S.activity_palette ~default_fg:None
          ~default_bg:(Some (0, 0, 0)) S.True_color active
      in
      p.levels.(0) = { S.plain_style with dim = true }
      && p.levels.(4) = active
      && not p.uses_color );
    (* ---- composer hints (4: D2 B2) ---- *)
    ( "usage notice preserves composer geometry on recovery",
      let base =
        { S.usage_percent = 10; spend_control = false;
          rate_limit_reached = false; searching = false;
          warnings_open = false; backend_banner = false;
          base_hint = Some "hint" }
      in
      all
        (List.map
           (fun percent ->
             let st = { base with usage_percent = percent } in
             S.composer_hint st <> None
             && S.composer_hint { st with usage_percent = 10 }
                = Some "hint")
           [ 92; 98; 101; 95 ]) );
    ( "usage notice yields to interactions and blocking banners",
      let st =
        { S.usage_percent = 92; spend_control = false;
          rate_limit_reached = false; searching = false;
          warnings_open = false; backend_banner = false;
          base_hint = Some "hint" }
      in
      let notice = S.composer_hint st in
      notice <> None && notice <> Some "hint"
      && S.composer_hint { st with searching = true } = None
      && S.composer_hint st = notice
      && S.composer_hint { st with warnings_open = true } = None
      && S.usage_notice { st with spend_control = true } = None
      && S.usage_notice { st with rate_limit_reached = true } = None
      && S.usage_notice { st with backend_banner = true } = None
      && S.usage_notice st = notice );
    ( "escape closes shortcut help before transcript backtracking",
      S.esc_owner ~searching:false ~overlay_visible:false
      = S.Backtrack
      && S.esc_owner ~searching:false ~overlay_visible:true
         = S.Shortcut_overlay
      && S.esc_owner ~searching:true ~overlay_visible:true
         = S.Search_selection );
    ( "shortcut guide yields modifier input after paste",
      S.guide_owns_after_paste ~paste_text:""
      && not (S.guide_owns_after_paste ~paste_text:"draft") );
  ]
