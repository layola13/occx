(* Unit-test surface, tui support round 6 line F pins
   (2026-12-27).  Semantic 1:1 pins for the terminal probe /
   startup replay / image support / program status / screen
   reader / event stream / frame scheduling / link pointer /
   screen size cluster; assertions not weakened.  Dual
   caliber: A+B semantic pins 83 and D snapshot entries 4
   reported separately, never mixed; snapshot entries pinned
   on state/wording only, golden format frozen, never
   auto-accepted.  Fail-open first: partial or malformed
   terminal replies never become capabilities, paste is
   never consumed as a reply, Escape never overtakes queued
   input, queued gestures without capture are dropped,
   failed writes keep cleanup armed, malformed config edits
   never expose contents. *)

module S = Codex_terminal_event_frame_state

let all = List.for_all (fun x -> x)
let repeat c n = String.make n c
let ms n = n * 1_000_000

let info ?term_program ?version ?term ?multiplexer name =
  S.terminal_info ?term_program ?version ?term ?multiplexer name

let all_pins =
  [ (* ---- terminal_capabilities/terminal_probe.rs ---- *)
    ( "terminal probe stops reading when its deadline expires",
      let buffer, queue =
        S.probe_read_available ~queue:"still queued" ~buffer:""
          ~deadline_passed:true ~max_bytes:S.max_terminal_probe_bytes
      in
      buffer = "" && queue = "still queued" );
    ( "terminal probe leaves input queued after reaching its byte budget",
      all
        (List.map
           (fun max_bytes ->
             let buffer, queue =
               S.probe_read_available ~queue:(repeat 'x' 256)
                 ~buffer:(repeat 'x' (max_bytes - 32))
                 ~deadline_passed:false ~max_bytes
             in
             String.length buffer = max_bytes
             && queue = repeat 'x' 224)
           [ S.max_terminal_probe_bytes; S.max_startup_probe_bytes ]) );
    ( "parses cursor position as zero based",
      S.parse_cursor_position "\x1b[20;10R" = Some (9, 19)
      && S.parse_cursor_position "\x1b[I\x1b[20;10R" = Some (9, 19) );
    ( "parses keyboard enhancement flags and pda fallback",
      S.parse_keyboard_enhancement_support "\x1b[?7u" = S.Supported
      && S.parse_keyboard_enhancement_support "\x1b[?64;1;2c"
         = S.Unsupported_fallback
      && S.parse_keyboard_enhancement_support "\x1b[?64;1;2c\x1b[?7u"
         = S.Supported_and_fallback
      && S.parse_keyboard_enhancement_support "\x1b[?7u\x1b[?64;1;2c"
         = S.Supported_and_fallback
      && S.parse_keyboard_enhancement_support "" = S.Pending );
    ( "startup probe parses batched terminal responses",
      let probe = { S.empty_startup_probe with
                    prefer_inline_screen = Some false } in
      let input =
        "\x1b[?1007;1$y\x1b[20;10R\x1b]11;rgb:1111/1111/1111\x07\
         \x1b[?64;1;2c\x1b[?7u"
      in
      let probe, saw =
        S.update_startup_probe probe false input S.Query
      in
      (not (S.startup_probe_complete probe S.Query))
      &&
      let probe, _ =
        S.update_startup_probe probe saw
          (input ^ "\x1b]10;rgb:eeee/eeee/eeee\x1b\\") S.Query
      in
      probe
      = { S.alternate_scroll_enabled = Some true;
          cursor_position = Some (9, 19);
          default_colors =
            Some { S.fg = Some (238, 238, 238); bg = (17, 17, 17) };
          keyboard_enhancement_supported = Some true;
          prefer_inline_screen = Some false; implicit_bidi = None;
          kitty_graphics = false }
      && S.startup_probe_complete probe S.Query );
    ( "startup probe waits for identity even when keyboard probe is skipped",
      let input =
        "\x1b[1;1R\x1b]10;rgb:eeee/eeee/eeee\x07\
         \x1b]11;rgb:1111/1111/1111\x07\x1b[?1;2c"
      in
      let probe, saw =
        S.update_startup_probe S.empty_startup_probe false input S.Skip
      in
      (not (S.startup_probe_complete probe S.Skip))
      &&
      let probe, _ =
        S.update_startup_probe probe saw (input ^ "\x1b[>1;95;0c")
          S.Skip
      in
      probe.S.prefer_inline_screen = Some true
      && S.startup_probe_complete probe S.Skip );
    ( "startup deadline preserves background without foreground or identity",
      (* D: fill colour pinned, golden format frozen *)
      let probe =
        S.startup_probe_at_deadline
          ~buffer:"\x1b[?1;2c\x1b]11;rgb:1b1b/1b1b/1b1b\x07"
          ~mode:S.Skip ~query_identity:true
      in
      probe.S.prefer_inline_screen = None
      &&
      match probe.S.default_colors with
      | Some colors ->
          colors.S.fg = None
          && S.user_message_bg_rgb colors.S.bg = (54, 54, 54)
      | None -> false );
    ( "startup probe finds responses after large typeahead",
      let typeahead = repeat 'x' 2048 in
      let input =
        typeahead
        ^ "\x1b[?1007;2$y\x1b[20;10R\x1b]11;rgb:1111/1111/1111\x07\
           \x1b[?64;1;2c\x1b]10;rgb:eeee/eeee/eeee\x1b\\\x1b[?7u"
      in
      let buffer, queue =
        S.probe_read_available ~queue:input ~buffer:""
          ~deadline_passed:false ~max_bytes:S.max_startup_probe_bytes
      in
      queue = ""
      &&
      let probe =
        { S.empty_startup_probe with prefer_inline_screen = Some false }
      in
      let probe, _ = S.update_startup_probe probe false buffer S.Query in
      probe
      = { S.alternate_scroll_enabled = Some false;
          cursor_position = Some (9, 19);
          default_colors =
            Some { S.fg = Some (238, 238, 238); bg = (17, 17, 17) };
          keyboard_enhancement_supported = Some true;
          prefer_inline_screen = Some false; implicit_bidi = None;
          kitty_graphics = false }
      &&
      let parsed =
        S.parse_startup_input buffer ~probe_kitty_graphics:false
          ~probe_bidi:false
      in
      parsed.S.replay
      = typeahead ^ "\x1b[20;10R\x1b[?64;1;2c\x1b[?7u"
      && not parsed.S.kitty_graphics
      && parsed.S.implicit_bidi = None
      && not parsed.S.pending.S.foreground
      && not parsed.S.pending.S.background );
    ( "startup probe finds valid responses after many incomplete sequences",
      let input =
        String.concat "" (List.init 2048 (fun _ -> "\x1b[?"))
        ^ "\x1b[20;10R\x1b[?64;1;2c\x1b[?7u"
      in
      S.parse_cursor_position input = Some (9, 19)
      && S.parse_keyboard_enhancement_support input
         = S.Supported_and_fallback );
    ( "parses osc colors with bel and st",
      S.parse_osc_color "\x1b]10;rgb:ffff/8000/0000\x07" 10
      = Some (255, 127, 0)
      && S.parse_osc_color "\x1b]11;rgba:00/80/ff/ff\x1b\\" 11
         = Some (0, 128, 255) );
    ( "parses one to four digit color components",
      S.parse_osc_rgb "rgb:f/e/d" = Some (255, 238, 221)
      && S.parse_osc_rgb "rgb:00/80/ff" = Some (0, 128, 255)
      && S.parse_osc_rgb "rgb:fff/800/000" = Some (255, 127, 0)
      && S.parse_osc_rgb "rgba:ffff/8000/0000/ffff"
         = Some (255, 127, 0)
      && S.parse_osc_rgb "rgb:fffff/0/0" = None );
    ( "parses default colors from one buffer",
      let expected =
        Some { S.fg = Some (238, 238, 238); bg = (17, 17, 17) }
      in
      S.parse_default_colors
        "\x1b]10;rgb:eeee/eeee/eeee\x1b\\\x1b]11;rgb:1111/1111/1111\x07"
      = expected
      && S.parse_default_colors
           "\x1b]11;rgb:1111/1111/1111\x07\x1b]10;rgb:eeee/eeee/eeee\x1b\\"
         = expected
      && S.parse_default_colors "\x1b]10;rgb:eeee/eeee/eeee\x1b\\"
         = None );
    ( "ignores malformed or partial default color responses",
      S.parse_default_colors
        "\x1b]10;rgb:eeee/eeee/eeee\x1b\\\x1b]11;rgb:nope\x07"
      = None
      && S.parse_default_colors
           "\x1b]10;rgb:eeee/eeee/eeee\x1b\\\x1b]11;rgb:11/11/11/11\x07"
         = None
      && S.parse_default_colors
           "\x1b]10;rgb:eeee/eeee/eeee\x1b\\\x1b]11;rgb:1111/1111/1111"
         = None );
    ( "parses default colors with unrelated bytes",
      S.parse_default_colors
        "typed\x1b]10;rgb:eeee/eeee/eeee\x1b\\noise\
         \x1b]11;rgb:1111/1111/1111\x07"
      = Some { S.fg = Some (238, 238, 238); bg = (17, 17, 17) } );
    (* ---- startup_replay_tests.rs ---- *)
    ( "startup replay bounds oversized osc without exposing its payload",
      let replay input =
        (S.parse_startup_input input ~probe_kitty_graphics:false
           ~probe_bidi:false).S.replay
      in
      let input =
        "typed\x1b]10;" ^ repeat 'x' S.max_replayed_osc_bytes ^ "1\r"
      in
      replay input
      = String.sub input 0 (5 + S.max_replayed_osc_bytes)
      && replay (input ^ "\x07suffix") = "typedsuffix"
      && replay "typed\x1b]10;partial\x1b"
         = "typed\x1b]10;partial\x1b" );
    ( "startup replay preserves osc looking bracketed paste",
      let input =
        "prefix\x1b[200~\x1b]10;" ^ repeat 'x' 2048 ^ "\x1b[201~suffix"
      in
      (S.parse_startup_input input ~probe_kitty_graphics:false
         ~probe_bidi:false).S.replay
      = input );
    ( "startup replay omits terminal color replies interleaved with bracketed paste",
      let parse input =
        S.parse_startup_input input ~probe_kitty_graphics:false
          ~probe_bidi:false
      in
      let parsed =
        parse
          "prefix\x1b[200~hello\x1b]10;rgb:eeee/eeee/eeee\x07 \
           \x1b]11;rgb:1111/1111/1111\x1b\\world\x1b[201~suffix"
      in
      parsed.S.replay = "prefix\x1b[200~hello world\x1b[201~suffix"
      && not parsed.S.pending.S.foreground
      && not parsed.S.pending.S.background
      &&
      let parsed =
        parse "\x1b[200~hello\x1b]10;rgb:eeee/eeee/eeee\x07 world"
      in
      parsed.S.replay = "\x1b[200~hello world"
      && not parsed.S.pending.S.foreground
      && parsed.S.pending.S.background
      &&
      let unrelated = "\x1b[200~\x1b]52;preserve me\x07\x1b[201~" in
      let parsed = parse unrelated in
      parsed.S.replay = unrelated
      && parsed.S.pending.S.foreground
      && parsed.S.pending.S.background
      &&
      let after = "\x1b[200~\x1b]10;unfinished\x1b[201~suffix\x07" in
      (parse after).S.replay = after );
    ( "herdr graphics reply selects previews without replaying the response as keys",
      let paste = "\x1b[200~\x1b_Gi=31;OK\x1b\\\x1b[201~" in
      all
        (List.map
           (fun (reply, expected) ->
             let parsed =
               S.parse_startup_input (paste ^ reply ^ "typed")
                 ~probe_kitty_graphics:true ~probe_bidi:false
             in
             parsed.S.replay = paste ^ "typed"
             && parsed.S.kitty_graphics = expected
             && parsed.S.implicit_bidi = None)
           [ ("\x1b_Gi=31;OK\x1b\\", true);
             ("\x1b_Gi=31;EINVAL: unsupported\x1b\\", false);
             ("", false) ]) );
    ( "bidi replies interleaved with paste are consumed only when queried",
      all
        (List.map
           (fun (mode, implicit) ->
             let input =
               Printf.sprintf "typed\x1b[200~a\x1b[8;%d$yb\x1b[201~"
                 mode
             in
             let parsed =
               S.parse_startup_input input ~probe_kitty_graphics:false
                 ~probe_bidi:true
             in
             parsed.S.replay = "typed\x1b[200~ab\x1b[201~"
             && not parsed.S.kitty_graphics
             && parsed.S.implicit_bidi = implicit
             && (S.parse_startup_input input
                   ~probe_kitty_graphics:false ~probe_bidi:false)
                  .S.replay
                = input)
           [ (0, None); (1, Some true); (2, Some false);
             (3, Some true); (4, Some false) ]) );
    ( "pending color tracks each complete slot without requiring rgb",
      let pending = S.pending_color_replies "\x1b]10;unsupported\x07\x1b]11;" in
      (not pending.S.foreground) && pending.S.background
      &&
      let pending = S.pending_color_replies "\x1b]11;unsupported\x1b\\" in
      pending.S.foreground && not pending.S.background );
    ( "pending color interrupted reply does not consume the next frame",
      let pending =
        S.pending_color_replies "\x1b]10;partial\x1b]11;unsupported\x07"
      in
      pending.S.foreground && not pending.S.background
      &&
      let pending =
        S.pending_color_replies
          "\x1b]10;partial\x1b[200~\x1b]11;text\x07\x1b[201~"
      in
      pending.S.foreground && pending.S.background );
    ( "pending color paste and interrupted replies stay pending",
      all
        (List.map
           (fun input ->
             let pending = S.pending_color_replies input in
             pending.S.foreground && pending.S.background)
           [ "\x1b[200~\x1b]10;rgb:1111/2222/3333\x07\x1b]11;x\x07\x1b[201~";
             "\x1b]10;rgb:1111\x1bX" ]) );
    (* ---- exit_report_tests.rs ---- *)
    ( "only a complete device status ends the drain",
      all
        (List.map
           (fun status ->
             let rec go input i =
               if i = String.length status then
                 S.find_device_status input = Some ()
               else
                 S.find_device_status input = None
                 && go (input ^ String.make 1 status.[i]) (i + 1)
             in
             go "\x1b[?1;2c\x1b[6;8R\x1b[<35;26;8M" 0)
           [ "\x1b[0n"; "\x1b[3n" ]) );
    (* ---- images_tests.rs ---- *)
    ( "pet image support prefers multiplexer safety",
      S.pet_image_support_for_terminal
        (info ~multiplexer:(Some S.Tmux) ~term_program:(Some "Ghostty")
           S.Ghostty)
      = S.Unsupported S.Requires_virtual_placement
      && S.pet_image_support_for_terminal
           (info ~multiplexer:(Some S.Zellij)
              ~term_program:(Some "kitty") S.Kitty_term)
         = S.Unsupported S.Unsafe_pane_placement );
    ( "pet image support detects iterm2 kitty file graphics",
      all
        (List.map
           (fun i ->
             S.pet_image_support_for_terminal i
             = S.Supported S.Kitty_local_file)
           [ info ~term_program:(Some "iTerm.app")
               ~version:(Some "3.6.10") S.Iterm2;
             info ~term_program:(Some "iTerm.app")
               ~version:(Some "3.6.10") ~term:(Some "xterm-256color")
               S.Unknown_term ]) );
    ( "pet image support rejects old iterm2 versions",
      all
        (List.map
           (fun i ->
             S.pet_image_support_for_terminal i
             = S.Unsupported S.Upgrade_required)
           [ info ~term_program:(Some "iTerm.app")
               ~version:(Some "3.5.14") S.Iterm2;
             info ~term_program:(Some "iTerm.app")
               ~term:(Some "xterm-256color") S.Unknown_term;
             info ~term_program:(Some "iTerm.app")
               ~version:(Some "3.5") S.Iterm2 ]) );
    ( "pet image support old iterm2 message mentions upgrade",
      S.pet_unsupported_message S.Upgrade_required
      = "Pets require iTerm2 3.6 or newer. Upgrade iTerm2 to use \
         terminal pets." );
    ( "pet image support detects kitty graphics terminals",
      all
        (List.map
           (fun i ->
             S.pet_image_support_for_terminal i = S.Supported S.Kitty)
           [ info ~term_program:(Some "Ghostty") S.Ghostty;
             info ~term_program:(Some "kitty") S.Kitty_term;
             info ~term_program:(Some "rex") S.Rex;
             info ~term_program:(Some "WezTerm") S.Wez_term;
             info ~term:(Some "xterm-kitty") S.Unknown_term;
             info ~term:(Some "wezterm") S.Unknown_term;
             info ~term_program:(Some "WezTerm")
               ~term:(Some "xterm-256color") S.Unknown_term ]) );
    ( "orca graphics require a direct terminal and advertised protocol",
      let orca = info ~term_program:(Some "Orca") S.Orca in
      all
        (List.map
           (fun (protocol, term, sty, expected) ->
             S.supports_orca_kitty_graphics orca protocol term sty
             = expected)
           [ (Some "kitty", Some "xterm-256color", false, true);
             (None, Some "xterm-256color", false, false);
             (Some "kitty", Some "screen-256color", false, false);
             (Some "kitty", Some "tmux-256color", false, false);
             (Some "kitty", Some "dumb", false, false);
             (Some "kitty", Some "xterm-256color", true, false) ])
      && not
           (S.supports_orca_kitty_graphics
              { orca with multiplexer = Some S.Tmux }
              (Some "kitty") (Some "xterm-256color") false) );
    ( "pet image support detects sixel terminals",
      all
        (List.map
           (fun i ->
             S.pet_image_support_for_terminal i = S.Supported S.Sixel)
           [ info ~term:(Some "xterm-sixel") S.Unknown_term;
             info ~term:(Some "foot") S.Unknown_term;
             info ~term:(Some "mlterm") S.Unknown_term;
             info ~term_program:(Some "WindowsTerminal")
               ~term:(Some "xterm-256color") S.Windows_terminal ]) );
    ( "wezterm env uses kitty graphics for ambient pets",
      S.image_support_for_environment (info S.Unknown_term)
        ~orca_protocol:None ~term_env:None ~sty_present:false
        ~kitty_window_id:false ~wezterm_env:true
      = S.Supported S.Kitty
      && S.image_support_for_environment
           (info ~term_program:(Some "Orca") S.Orca)
           ~orca_protocol:None ~term_env:None ~sty_present:false
           ~kitty_window_id:false ~wezterm_env:true
         = S.Unsupported S.Terminal_unsupported );
    ( "pet image support rejects unknown terminals",
      S.pet_image_support_for_terminal
        (info ~term:(Some "xterm-256color") S.Unknown_term)
      = S.Unsupported S.Terminal_unsupported );
    ( "parse dotted version requires simple numeric components",
      S.parse_dotted_version (Some "3.6.10") = Some (3, 6, 10)
      && S.parse_dotted_version (Some "3.6") = Some (3, 6, 0)
      && S.parse_dotted_version (Some "3") = Some (3, 0, 0)
      && S.parse_dotted_version (Some "3.6.10.1") = None
      && S.parse_dotted_version (Some "3.6beta") = None
      && S.parse_dotted_version None = None );
    (* ---- resize_reflow_cap.rs ---- *)
    ( "auto resize reflow max rows uses terminal defaults",
      all
        (List.map
           (fun (name, expected) ->
             S.auto_resize_reflow_max_rows name false = expected)
           [ (S.Vs_code, 1000); (S.Windows_terminal, 9001);
             (S.Wez_term, 3500); (S.Alacritty, 10000);
             (S.Ghostty, S.fallback_max_rows);
             (S.Unknown_term, S.fallback_max_rows) ]) );
    ( "auto resize reflow max rows prefers vscode probe",
      S.auto_resize_reflow_max_rows S.Windows_terminal true = 1000 );
    ( "configured resize reflow max rows overrides auto detection",
      S.resize_reflow_max_rows (S.Limit 42) S.Vs_code false = Some 42 );
    ( "disabled resize reflow max rows keeps all rows",
      S.resize_reflow_max_rows S.Disabled S.Vs_code false = None );
    ( "unknown terminal uses fallback even under multiplexer",
      S.resize_reflow_max_rows S.Auto S.Unknown_term false
      = Some S.fallback_max_rows );
    (* ---- primary_tests.rs ---- *)
    ( "missing data control requires the compositors own x11 listener",
      let available probe display =
        S.wayland_primary_available probe display (fun n -> n = 0)
      in
      available (S.Probe_ok true) None
      && available S.Missing_protocol (Some ":0.0")
      && not (available S.Missing_protocol (Some ":99"))
      && not (available S.Missing_protocol None)
      && not (available S.Missing_protocol (Some "localhost:0"))
      && not (available (S.Probe_ok true) (Some "localhost:0"))
      && not (available (S.Probe_ok false) (Some ":0"))
      && not (available S.No_seats (Some ":0")) );
    (* ---- iterm_session_status_tests.rs ---- *)
    ( "encodes iterm session status fields",
      (* D: encoded fields pinned, golden format frozen *)
      List.map
        (fun (status, detail) ->
          S.encode_program_status status detail true)
        [ (S.Idle, ""); (S.Working, "Reading source");
          (S.Blocked S.Permission, ""); (S.Blocked S.Question, "");
          (S.Blocked S.Auth, ""); (S.Done, ""); (S.Error_status, "") ]
      = [ "\x1b]21337;status=Idle;indicator=#00d75f;status-color=;\
           detail=\x07\x1b]7501;state=idle:app=codex\x1b\\";
          "\x1b]21337;status=Working;indicator=#ff9500;status-color=;\
           detail=Reading source\x07\x1b]7501;state=working:app=codex\
           \x1b\\";
          "\x1b]21337;status=Waiting;indicator=#5f87ff;status-color=;\
           detail=\x07\x1b]7501;state=blocked:app=codex:kind=permission\
           \x1b\\";
          "\x1b]21337;status=Waiting;indicator=#5f87ff;status-color=;\
           detail=\x07\x1b]7501;state=blocked:app=codex:kind=question\
           \x1b\\";
          "\x1b]21337;status=Waiting;indicator=#5f87ff;status-color=;\
           detail=\x07\x1b]7501;state=blocked:app=codex:kind=auth\x1b\\";
          "\x1b]21337;status=Idle;indicator=#00d75f;status-color=;\
           detail=\x07\x1b]7501;state=done:app=codex\x1b\\";
          "\x1b]21337;status=Idle;indicator=#00d75f;status-color=;\
           detail=\x07\x1b]7501;state=error:app=codex\x1b\\" ] );
    ( "encodes generic program status",
      S.encode_program_status S.Working "ignored" false
      = "\x1b]7501;state=working:app=codex\x1b\\" );
    ( "detail is safe bounded osc text",
      S.sanitize_iterm_session_detail
        "  Read a\\b; c\n\xe2\x80\xae\x1b  "
      = "Read a\\\\b\\; c"
      && S.sanitize_iterm_session_detail (repeat 'x' 300)
         = repeat 'x' 240 );
    ( "clear empties every owned field",
      S.encode_clear_program_status true
      = "\x1b]21337;status=;indicator=;status-color=;detail=\x07\
         \x1b]7501;state=clear\x1b\\"
      && S.encode_clear_program_status false
         = "\x1b]7501;state=clear\x1b\\" );
    ( "cache changes only after a successful write",
      let state = S.new_session_status () in
      let emitted = ref [] in
      let working = S.Reported S.Working in
      let update status detail emit =
        S.session_status_update state status detail emit
      in
      (match update working "Thinking" (fun () -> Error "write failed") with
       | Error _ -> true
       | Ok () -> false)
      && update working "Thinking"
           (fun () -> emitted := !emitted @ [ working ]; Ok ())
         = Ok ()
      && update working "Thinking"
           (fun () ->
             emitted :=
               !emitted @ [ S.Reported (S.Blocked S.Question) ];
             Ok ())
         = Ok ()
      && update working "Reading"
           (fun () -> emitted := !emitted @ [ working ]; Ok ())
         = Ok ()
      && (S.session_status_invalidate state;
          update working "Thinking"
            (fun () -> emitted := !emitted @ [ working ]; Ok ())
          = Ok ())
      && update S.Cleared ""
           (fun () -> emitted := !emitted @ [ S.Cleared ]; Ok ())
         = Ok ()
      && !emitted = [ working; working; working; S.Cleared ] );
    ( "selects protocols for terminal environment",
      let direct =
        info ~term_program:(Some "iTerm.app") ~version:(Some "3.7.0")
          S.Iterm2
      in
      let both = { S.osc_7501 = true; osc_21337 = true } in
      let none = { S.osc_7501 = false; osc_21337 = false } in
      let generic = { S.osc_7501 = true; osc_21337 = false } in
      S.terminal_program_status_support direct true false = both
      && S.terminal_program_status_support direct false false = none
      && S.terminal_program_status_support
           { direct with multiplexer = Some S.Tmux } true false
         = generic
      && S.terminal_program_status_support
           { direct with name = S.Ghostty } true false
         = generic
      && S.terminal_program_status_support direct true true = generic
      && S.terminal_program_status_support
           { direct with backend_vte_version = Some (Some 5204) }
           true false
         = none );
    ( "selects protocols for vte backends",
      all
        (List.concat_map
           (fun name ->
             List.map
               (fun (version, osc_7501) ->
                 S.terminal_program_status_support
                   { (info name) with
                     backend_vte_version = Some version }
                   true false
                 = { S.osc_7501; osc_21337 = false })
               [ (Some 5204, false); (Some 5300, false);
                 (Some 5399, false); (Some 5400, true);
                 (Some 7600, true); (None, true) ])
           [ S.Gnome_terminal; S.Vte ]) );
    (* ---- screen_reader_tests.rs ---- *)
    ( "seeds only missing preferences and never probes again",
      all
        (List.map
           (fun (input, detected, expected) ->
             let first =
               S.screen_reader_initialize_file ~initial:(Some input)
                 ~animations_configured:false ~during:None
                 ~detected:(Some detected) ~write_fails:false
             in
             let second =
               S.screen_reader_initialize_file ~initial:first.S.file
                 ~animations_configured:false ~during:None
                 ~detected:(Some detected) ~write_fails:false
             in
             first.S.error = None && first.S.file = Some expected
             && not second.S.probed && second.S.file = Some expected)
           [ ( "", true,
               "[tui]\nanimations = false\n\
                screen_reader_detection_done = true\n" );
             ("", false, "[tui]\nscreen_reader_detection_done = true\n");
             ( "[tui]\nanimations = true\n", true,
               "[tui]\nanimations = true\n\
                screen_reader_detection_done = true\n" );
             ( "[tui]\nanimations = false\n", true,
               "[tui]\nanimations = false\n\
                screen_reader_detection_done = true\n" );
             ( "[tui]\nscreen_reader_detection_done = false\n", true,
               "[tui]\nscreen_reader_detection_done = false\n" );
             ( "[tui]\nscreen_reader_detection_done = true\n", true,
               "[tui]\nscreen_reader_detection_done = true\n" ) ]) );
    ( "timeout is recorded without changing animations",
      let result =
        S.screen_reader_initialize_file ~initial:None
          ~animations_configured:false ~during:None ~detected:None
          ~write_fails:false
      in
      result.S.elapsed_ms = S.detection_timeout_ms
      && result.S.file
         = Some "[tui]\nscreen_reader_detection_done = true\n" );
    ( "preserves preferences from other layers and edits during detection",
      let layered =
        S.screen_reader_initialize_file ~initial:(Some "")
          ~animations_configured:true ~during:None
          ~detected:(Some true) ~write_fails:false
      in
      layered.S.file
      = Some "[tui]\nscreen_reader_detection_done = true\n"
      &&
      let edited =
        S.screen_reader_initialize_file ~initial:(Some "")
          ~animations_configured:false
          ~during:
            (Some "# My preferences\n[tui]\nanimations = true # keep this\n")
          ~detected:(Some true) ~write_fails:false
      in
      edited.S.file
      = Some
          "# My preferences\n[tui]\nanimations = true # keep this\n\
           screen_reader_detection_done = true\n" );
    ( "persisted default loads and renders without animation",
      (* D: header wording pinned, frame format frozen *)
      let seeded =
        S.screen_reader_initialize_file ~initial:(Some "")
          ~animations_configured:false ~during:None
          ~detected:(Some true) ~write_fails:false
      in
      let animations =
        match seeded.S.file with
        | Some text ->
            not (S.contains_sub text "animations = false")
        | None -> true
      in
      let frame_requested, line =
        S.status_header_render ~animations
          ~header:"Reading the terminal output"
      in
      (not animations) && not frame_requested
      && line
         = "Reading the terminal output (0s \xe2\x80\xa2 esc to \
            interrupt)         " );
    ( "temporary cli override does not suppress the saved default",
      let result =
        S.screen_reader_initialize_with_probe
          ~user_animations_present:false ~detection_done_present:false
          ~initial:(Some "") ~detected:true ~write_fails:false
      in
      result.S.file
      = Some
          "[tui]\nanimations = false\n\
           screen_reader_detection_done = true\n" );
    ( "detected preference survives failed persistence",
      let result =
        S.screen_reader_initialize_with_probe
          ~user_animations_present:false ~detection_done_present:false
          ~initial:(Some "") ~detected:true ~write_fails:true
      in
      result.S.mode = S.Reduced && result.S.error <> None );
    ( "malformed edit during detection does not expose config contents",
      let result =
        S.screen_reader_initialize_file ~initial:None
          ~animations_configured:false
          ~during:(Some "token = secret-token")
          ~detected:(Some true) ~write_fails:false
      in
      result.S.error = Some "invalid TOML in user config" );
    (* ---- tui/event_stream.rs ---- *)
    ( "wheel scrolls without capture but queued gestures are ignored",
      List.filter
        (fun kind -> S.should_forward_mouse kind true)
        [ S.Down_left; S.Scroll_up; S.Drag_left; S.Scroll_down;
          S.Up_left ]
      = [ S.Scroll_up; S.Scroll_down ] );
    ( "selection escape does not overtake input",
      let stream = S.new_event_stream () in
      let release = S.Key ("Enter", S.Release, true) in
      let escape = S.Key ("Esc", S.Press, true) in
      S.send_event stream release;
      S.send_event stream escape;
      S.wait_for_selection_escape stream
      && S.next_event stream = S.Ready (Some release)
      && all
           (List.map
              (fun event ->
                S.send_event stream event;
                S.send_event stream escape;
                (not (S.wait_for_selection_escape stream))
                && S.next_event stream = S.Ready (Some event)
                && S.next_event stream = S.Ready (Some escape))
              [ S.Key ("Enter", S.Press, true); S.Paste "draft" ]) );
    ( "canceling a download preserves other input",
      let stream = S.new_event_stream () in
      let key = S.Key ("x", S.Press, true) in
      S.send_event stream (S.Key ("Enter", S.Press, true));
      S.send_event stream (S.Key ("Tab", S.Press, true));
      for _ = 1 to 1100 do S.send_event stream key done;
      S.send_event stream (S.Key ("Esc", S.Press, true));
      S.wait_for_cancel stream
        ~cancel:(fun code _ -> code = "Esc")
        ~sends:(fun code -> code = "Enter" || code = "Tab")
      && S.next_event stream = S.Ready (Some S.Select_mention)
      && S.next_event stream = S.Ready (Some S.Select_mention)
      && all
           (List.init 1100 (fun _ ->
                S.next_event stream = S.Ready (Some key))) );
    ( "mouse events preserve coordinates and do not consume the next key",
      let stream = S.new_event_stream () in
      let mouse = S.Mouse (S.Drag_left, 123, 42, "SHIFT") in
      S.send_event stream mouse;
      S.next_event stream = S.Ready (Some mouse)
      && (S.send_event stream (S.Key ("a", S.Press, true));
          S.next_event stream
          = S.Ready (Some (S.Key ("a", S.Press, true)))) );
    ( "only captured divider motion is coalesced and stops at input boundaries",
      let stream = S.new_event_stream () in
      let drag col = S.Mouse (S.Drag_left, col, 4, "") in
      S.send_event stream (drag 8);
      S.send_event stream (drag 9);
      S.send_event stream S.Focus_lost;
      S.send_event stream S.Focus_gained;
      S.send_event stream (S.Key ("Esc", S.Press, true));
      S.wait_for_cancel stream
        ~cancel:(fun code _ -> code = "Esc") ~sends:(fun _ -> false)
      && S.next_event stream = S.Ready (Some (drag 8))
      && S.next_event stream = S.Ready (Some (drag 9))
      && S.next_event stream = S.Ready (Some S.Focus_lost)
      && S.next_event stream = S.Ready (Some S.Focus_gained)
      && (List.iter (S.send_event stream)
            [ drag 10; drag 11; drag 12; drag 13; S.Focus_lost;
              drag 14; S.Mouse (S.Up_left, 15, 4, "");
              S.Key ("Enter", S.Press, true) ];
          S.next_event stream = S.Ready (Some (drag 10))
          && S.next_event stream = S.Ready (Some (drag 11))
          && (stream.S.coalesce_divider_drags <- true;
              S.next_event stream = S.Ready (Some (drag 13)))
          && S.next_event stream = S.Ready (Some S.Focus_lost)
          && S.next_event stream = S.Ready (Some (drag 14))
          && S.next_event stream
             = S.Ready (Some (S.Mouse (S.Up_left, 15, 4, "")))
          && S.next_event stream
             = S.Ready (Some (S.Key ("Enter", S.Press, true)))) );
    ( "focus lost is forwarded and updates terminal state",
      let stream = S.new_event_stream () in
      S.send_event stream S.Focus_lost;
      S.next_event stream = S.Ready (Some S.Focus_lost)
      && not stream.S.focused );
    ( "focus lost consumed by startup remains visible to the tui",
      let stream = S.new_event_stream () in
      let was_focused = stream.S.focused in
      S.send_event stream S.Focus_lost;
      was_focused
      && S.next_event stream = S.Ready (Some S.Focus_lost)
      && not stream.S.focused );
    ( "focus gained preserves already queued key",
      let stream = S.new_event_stream () in
      stream.S.focused <- false;
      let key = S.Key ("f", S.Press, true) in
      S.send_event stream S.Focus_gained;
      S.send_event stream key;
      S.next_event stream = S.Ready (Some S.Focus_gained)
      && stream.S.focused
      && S.next_event stream = S.Ready (Some key) );
    ( "draw and key events yield both",
      let stream = S.new_event_stream () in
      let key = S.Key ("a", S.Press, true) in
      S.send_draw stream;
      S.send_event stream key;
      let first = S.next_event stream in
      let second = S.next_event stream in
      (first = S.Ready (Some key) && second = S.Ready (Some S.Draw))
      || (first = S.Ready (Some S.Draw)
          && second = S.Ready (Some key)) );
    ( "lagged draw maps to draw",
      let stream = S.new_event_stream () in
      S.send_draw stream;
      S.send_draw stream;
      S.next_event stream = S.Ready (Some S.Draw) );
    ( "resize event maps to resize",
      let stream = S.new_event_stream () in
      S.send_event stream (S.Resize (80, 24));
      S.next_event stream = S.Ready (Some (S.Resize (80, 24))) );
    ( "error or eof ends stream",
      let stream = S.new_event_stream () in
      S.send_event stream S.Stream_error;
      S.next_event stream = S.Ready None );
    ( "resume wakes paused stream",
      let stream = S.new_event_stream () in
      S.pause_events stream;
      let pending = S.next_event stream = S.Pending_poll in
      S.resume_events stream;
      let key = S.Key ("r", S.Press, true) in
      S.send_event stream key;
      pending && S.next_event stream = S.Ready (Some key) );
    ( "resume wakes pending stream",
      let stream = S.new_event_stream () in
      let pending = S.next_event stream = S.Pending_poll in
      S.pause_events stream;
      S.resume_events stream;
      let key = S.Key ("p", S.Press, true) in
      S.send_event stream key;
      pending && S.next_event stream = S.Ready (Some key) );
    (* ---- tui/frame_requester.rs ---- *)
    ( "test schedule frame immediate triggers once",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame sched;
      S.advance_frames sched (ms 1) = 1
      && S.advance_frames sched (ms 20) = 0 );
    ( "test schedule frame in triggers at delay",
      let sched = S.new_frame_scheduler () in
      ignore (S.advance_frames sched (ms 1000));
      S.schedule_frame_in sched (ms 50);
      S.advance_frames sched (ms 30) = 0
      && S.advance_frames sched (ms 10) = 0
      && S.advance_frames sched (ms 15) = 1
      && S.advance_frames sched (ms 20) = 0 );
    ( "test coalesces multiple requests into single draw",
      let sched = S.new_frame_scheduler () in
      for _ = 1 to 1000 do S.schedule_frame sched done;
      S.advance_frames sched (ms 1) = 1
      && (S.schedule_frame_in sched (ms 50);
          S.advance_frames sched (ms 20) = 0)
      && S.advance_frames sched (ms 50) = 1 );
    ( "test coalesces mixed immediate and delayed requests",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame_in sched (ms 100);
      S.schedule_frame sched;
      S.advance_frames sched (ms 1) = 1
      && S.advance_frames sched (ms 120) = 0 );
    ( "test limits draw notifications to 120fps",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame sched;
      S.advance_frames sched (ms 1) = 1
      && (S.schedule_frame sched;
          S.advance_frames sched (ms 1) = 0)
      && S.advance_frames sched (ms 1) = 0
      && S.advance_frames sched S.min_frame_interval_ns = 1 );
    ( "test late draw still limits the next frame",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame sched;
      S.advance_frames sched (2 * S.min_frame_interval_ns) = 1
      && (S.schedule_frame sched;
          S.advance_frames sched (ms 1) = 0)
      && S.advance_frames sched S.min_frame_interval_ns = 1 );
    ( "test rate limit clamps early delayed requests",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame sched;
      S.advance_frames sched (ms 1) = 1
      && (S.schedule_frame_in sched (ms 1);
          S.advance_frames sched (S.min_frame_interval_ns / 2) = 0)
      && S.advance_frames sched (ms 1) = 0
      && S.advance_frames sched S.min_frame_interval_ns = 1 );
    ( "test rate limit does not delay future draws",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame sched;
      S.advance_frames sched (ms 1) = 1
      && (S.schedule_frame_in sched (ms 50);
          S.advance_frames sched (ms 48) = 0)
      && S.advance_frames sched (ms 1) = 0
      && S.advance_frames sched (ms 2) = 1 );
    ( "test multiple delayed requests coalesce to earliest",
      let sched = S.new_frame_scheduler () in
      S.schedule_frame_in sched (ms 100);
      S.schedule_frame_in sched (ms 20);
      S.schedule_frame_in sched (ms 120);
      S.advance_frames sched (ms 9) = 0
      && S.advance_frames sched (ms 10) = 0
      && S.advance_frames sched (ms 20) = 1
      && S.advance_frames sched (ms 120) = 0 );
    (* ---- tui/frame_rate_limiter.rs ---- *)
    ( "default does not clamp",
      S.frame_rate_clamp None 12345 = 12345 );
    ( "clamps to min interval since last emit",
      S.frame_rate_clamp None 0 = 0
      && S.frame_rate_clamp (Some 0) (ms 1)
         = S.min_frame_interval_ns );
    (* ---- tui/link_pointer_tests.rs ---- *)
    ( "hover transitions are deduplicated and restore after leaving a link",
      (* D: emitted sequences pinned, golden format frozen *)
      let frames = ref [] in
      all
        (List.map
           (fun terminal ->
             let pointer = S.new_link_pointer () in
             List.iter
               (fun shape ->
                 match
                   S.pointer_update pointer ~write_fails:false shape
                 with
                 | Ok out -> frames := !frames @ [ out ]
                 | Error _ -> frames := !frames @ [ "error" ])
               [ S.Default_shape; S.Link_shape; S.Link_shape;
                 S.Resize_shape; S.Resize_shape; S.Default_shape;
                 S.Default_shape; S.Link_shape ];
             (match
                S.pointer_restore pointer ~write_fails:false terminal
              with
              | Ok out -> frames := !frames @ [ out ]
              | Error _ -> frames := !frames @ [ "error" ]);
             ignore
               (S.pointer_restore pointer ~write_fails:false terminal);
             S.pointer_update pointer ~write_fails:false
               S.Default_shape
             = Ok ""
             &&
             match
               S.pointer_update pointer ~write_fails:false S.Link_shape
             with
             | Ok out ->
                 frames := !frames @ [ out ];
                 true
             | Error _ -> false)
           [ S.Reset_text; S.Reset_release ])
      && !frames
         = [ ""; "\x1b]22;pointer\x1b\\"; "";
             "\x1b]22;ew-resize\x1b\\"; ""; "\x1b]22;default\x1b\\";
             ""; "\x1b]22;pointer\x1b\\"; "\x1b]22;text\x1b\\";
             "\x1b]22;pointer\x1b\\"; ""; "\x1b]22;pointer\x1b\\";
             ""; "\x1b]22;ew-resize\x1b\\"; "";
             "\x1b]22;default\x1b\\"; ""; "\x1b]22;pointer\x1b\\";
             "\x1b]22;\x1b\\"; "\x1b]22;pointer\x1b\\" ] );
    ( "capture release restores pointer even after moving off link",
      all
        (List.map
           (fun (name, expected) ->
             let reset = S.pointer_reset_detect name None in
             reset <> None
             && all
                  (List.map
                     (fun shape ->
                       let screen = S.new_pointer_screen reset in
                       S.screen_configure_capture screen true;
                       ignore
                         (S.screen_set_pointer screen S.Link_shape);
                       ignore (S.screen_set_pointer screen shape);
                       match S.screen_release_input screen with
                       | Ok out ->
                           S.starts_with_at out 0 expected
                           && S.screen_set_pointer screen S.Link_shape
                              = Ok ""
                       | Error _ -> false)
                     [ S.Link_shape; S.Resize_shape; S.Default_shape ]))
           [ (S.Kitty_term, "\x1b]22;\x1b\\");
             (S.Ghostty, "\x1b]22;text\x1b\\") ]) );
    ( "failed write is retried and cleanup remains armed",
      all
        (List.map
           (fun (terminal, expected) ->
             let pointer = S.new_link_pointer () in
             (match
                S.pointer_update pointer ~write_fails:true S.Link_shape
              with
              | Error _ -> true
              | Ok _ -> false)
             && S.pointer_update pointer ~write_fails:false
                  S.Link_shape
                = Ok "\x1b]22;pointer\x1b\\"
             && (match
                   S.pointer_restore pointer ~write_fails:true terminal
                 with
                 | Error _ -> true
                 | Ok _ -> false)
             && S.pointer_restore pointer ~write_fails:false terminal
                = Ok expected)
           [ (S.Reset_text, "\x1b]22;text\x1b\\");
             (S.Reset_release, "\x1b]22;\x1b\\") ]) );
    ( "motion survives repaint but not drag focus loss resize or resume",
      let mouse = S.Mouse (S.Moved, 8, 3, "") in
      all
        (List.map
           (fun event ->
             let hover = S.new_link_hover () in
             S.hover_observe hover mouse;
             S.hover_observe hover S.Draw;
             hover.S.mouse = Some mouse
             && (S.hover_observe hover event;
                 hover.S.mouse = None))
           [ S.Mouse (S.Drag_left, 8, 3, ""); S.Focus_lost;
             S.Resize (80, 24); S.Resume ]) );
    (* ---- tui/screen_size_tests.rs ---- *)
    ( "draw size policy refreshes only after resume",
      let policy = S.new_screen_size_policy (80, 24) in
      let cached = (120, 40) in
      let resumed = (80, 24) in
      policy.S.cached <- cached;
      let resized = (100, 30) in
      let sequence =
        [ (S.Draw, cached); (S.Resume, resumed);
          (S.Resize resized, resized); (S.Paste "", cached);
          (S.Draw, resized); (S.Paste "", cached) ]
      in
      all
        (List.map
           (fun (event, expected) ->
             let size = S.screen_size_for_event policy event in
             (match event with
              | S.Resize size -> S.defer_screen_size policy size
              | _ -> ());
             size = expected)
           sequence)
      && S.take_event_screen_size policy = resumed
      && policy.S.pending_recheck_at = None );
    ( "standalone resize draw rechecks settled screen size once",
      let policy = S.new_screen_size_policy (80, 24) in
      let resize_size = (120, 40) in
      S.screen_size_for_event policy (S.Resize resize_size)
      = resize_size
      && (S.terminal_resize_cached policy resize_size;
          S.screen_size_for_event policy S.Draw = resize_size)
      && (S.schedule_screen_size_recheck policy 0;
          S.screen_size_for_event policy S.Draw = policy.S.backend)
      && policy.S.pending_recheck_at = None );
    ( "resize reflow draw consumes reserved screen size",
      let policy = S.new_screen_size_policy (80, 24) in
      let backend = policy.S.backend in
      let resize_size = (fst backend, snd backend + 13) in
      let size = S.screen_size_for_event policy (S.Resize resize_size) in
      size = resize_size
      && (S.draw_with_resize_reflow policy;
          S.prepare_draw_size policy = backend) );
    ( "early paint preserves settled size recheck",
      let policy = S.new_screen_size_policy (80, 24) in
      let backend = policy.S.backend in
      S.schedule_screen_size_recheck policy 1000;
      let deadline = policy.S.pending_recheck_at in
      let size = S.prepare_draw_size policy in
      ignore size;
      S.draw_with_resize_reflow policy;
      policy.S.pending_recheck_at = deadline
      && (policy.S.pending_recheck_at <- Some policy.S.now_ms;
          S.terminal_resize_cached policy (fst backend + 16, snd backend);
          S.screen_size_for_event policy S.Draw = backend) );
    ( "entering alternate screen updates cached screen size",
      let policy = S.new_screen_size_policy (80, 24) in
      policy.S.cached <- (120, 40);
      S.enter_alt_screen policy;
      policy.S.cached = (80, 24) ) ]
