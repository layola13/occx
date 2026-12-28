(* Upstream unit-test transcription, semantic 1:1.
   Sources (codex-rs/tui/src): clock_format_tests.rs (4),
   line_truncation_tests.rs (1), user_prompt_tests.rs (1),
   thread_links_tests.rs (2), footer_hint_tests.rs (2 of 3),
   key_hint_label_tests.rs (1 of 2).  Each entry is the
   upstream test name with its assertions executed against
   the occx implementation, plus permanent negative probes
   (marked probe:) for the constraint side of each surface.
   Blocked upstream tests are registered in [blocked], not
   fake-converted. *)

module Clock = Codex_precision_clock_color_goal
module Width = Codex_width_line_truncation

let twelve = Some Clock.Twelve_hour
let twenty_four = Some Clock.Twenty_four_hour

(* clock_format_tests::time_locale_uses_first_nonempty_setting *)
let clock_time_locale =
  let cases =
    [ ((Some "C", Some "en_US.UTF-8", Some "de_DE.UTF-8"), Some "C");
      ((Some "", Some "C.UTF-8", Some "en_US.UTF-8"), Some "C.UTF-8");
      ((None, Some "", Some "C.utf8"), Some "C.utf8");
      ((Some "invalid", Some "C", None), Some "invalid");
      ((None, Some "", None), None) ]
  in
  List.for_all
    (fun ((lc_all, lc_time, lang), expected) ->
      Clock.time_locale ~lc_all ~lc_time ~lang = expected)
    cases

(* clock_format_tests::standard_locales_and_unavailable_locales
   (the non-glibc de_DE arm: occx detect_time_locale_c is the
   C/POSIX fast path; unavailable locales are unknown) *)
let clock_standard_locales =
  List.for_all
    (fun locale -> Clock.detect_time_locale_c locale = twenty_four)
    [ "C"; "POSIX"; "C.UTF-8"; "C.utf8" ]
  && List.for_all
       (fun locale -> Clock.detect_time_locale_c locale = None)
       [ "codex_missing_locale"; "C.codex_missing_encoding";
         "invalid\000locale" ]

(* clock_format_tests::strftime_hour_fields_determine_the_clock *)
let clock_strftime =
  let cases =
    [ ("%I:%M:%S %p", twelve); ("%l:%M %P", twelve);
      ("%r", twelve); ("%H:%M:%S", twenty_four);
      ("%k:%M", twenty_four); ("%R", twenty_four);
      ("%T %Z", twenty_four);
      ("%%I %_2OH:%M", twenty_four);
      ("%%H %-I:%M", twelve); ("%H %I", None);
      ("%H %X", None); ("%H %", None); ("%H %Q", None);
      ("%p", None); ("%%H", None); ("", None) ]
  in
  List.for_all
    (fun (pattern, expected) ->
      Clock.parse_strftime pattern = expected)
    cases

(* clock_format_tests::
   native_patterns_ignore_literals_and_use_the_first_alternative *)
let clock_native =
  let cases =
    [ ("h:mm tt", "hH", twelve); ("HH:mm", "hH", twenty_four);
      ("h 'H; o''clock' a", "hHKk", twelve);
      ("'h' HH:mm;h:mm tt", "hH", twenty_four);
      ("h:mm tt;HH:mm", "hH", twelve);
      ("K a", "hHKk", twelve); ("kk", "hHKk", twenty_four);
      ("K HH:mm", "hH", twenty_four);
      ("h 'unterminated", "hH", None); ("h HH", "hH", None);
      ("'HH' mm", "hH", None); ("", "hH", None) ]
  in
  List.for_all
    (fun (pattern, symbols, expected) ->
      Clock.parse_native_pattern pattern symbols = expected)
    cases

(* line_truncation_tests::
   halfwidth_sound_marks_stay_with_their_grapheme_when_truncated
   Line::from("abｶﾞc") is one span; width 5 (ｶﾞ = 2 cells). *)
let line_truncation_halfwidth =
  let line : Width.span list = [ { Width.text = "ab\xef\xbd\xb6\xef\xbe\x9ec";
                 style = "" } ] in
  let text_of (spans : Width.span list) =
    String.concat "" (List.map (fun (s : Width.span) -> s.Width.text) spans)
  in
  Width.line_width line = 5
  && text_of (Width.truncate_line_to_width line 3) = "ab"
  && text_of (Width.truncate_line_to_width line 4)
     = "ab\xef\xbd\xb6\xef\xbe\x9e"

(* user_prompt_tests::
   extract_prompt_request_returns_text_after_last_delimiter
   Checked against both occx copies of the extractor. *)
let user_prompt_last_delimiter =
  let message =
    "# Context\n## My request for Codex:\nFirst\n\
     ## My request for Codex:\n  Second\n"
  in
  let offset =
    let rec find i =
      if String.sub message i 6 = "Second" then i else find (i + 1)
    in
    find 0
  in
  Codex_terminal_title_status.extract_prompt_request_with_offset
    message
  = ("Second", offset)
  && Codex_app_info_backend_cli.extract_prompt_request message
     = ("Second", offset)

(* footer_hint_tests::wraps_whole_hints_using_display_width *)
let footer_wrap_display_width =
  Codex_shortcut_hud_layout.wrap_hint_rows
    [ "\xe2\x86\x91 \xe4\xb8\x8a"; "\xe2\x86\x93 \xe4\xb8\x8b";
      "enter select" ]
    9 1 Width.display_width
  = [ [ "\xe2\x86\x91 \xe4\xb8\x8a"; "\xe2\x86\x93 \xe4\xb8\x8b" ];
      [ "enter select" ] ]

(* footer_hint_tests::retains_oversized_hints_and_an_empty_row *)
let footer_wrap_oversized_empty =
  Codex_shortcut_hud_layout.wrap_hint_rows
    [ "ctrl+x stop"; "esc back" ] 0 3 String.length
  = [ [ "ctrl+x stop" ]; [ "esc back" ] ]
  && Codex_shortcut_hud_layout.wrap_hint_rows [] 40 3 String.length
     = [ [] ]


(* thread_links_tests::only_exact_thread_links_are_navigable *)
let thread_links_exact =
  let id = "019e60fc-0518-7c21-9596-980fe97225ba" in
  Codex_app_info_backend_cli.thread_id_of_destination
    ("codex://threads/" ^ id)
  = Some id
  && List.for_all
       (fun destination ->
         Codex_app_info_backend_cli.thread_id_of_destination
           destination
         = None)
       [ "https://threads/" ^ id;
         "codex://threads/" ^ id ^ "/extra";
         "codex://threads/" ^ id ^ "?other=1";
         "codex://threads/" ^ id ^ "#fragment";
         "codex://threads/\x07" ^ id;
         "codex://threads/not-a-thread" ]

(* thread_links_tests::
   thread_links_are_clickable_without_desktop_hyperlinks
   Interaction destination is the codex:// link verbatim;
   terminal (OSC 8) destination is None: markdown_destination
   passes thread ids through, web_destination rejects the
   codex scheme. *)
let thread_links_clickable =
  let destination =
    "codex://threads/019e60fc-0518-7c21-9596-980fe97225ba"
  in
  let is_thread_id =
    Codex_app_info_backend_cli.thread_id_of_destination destination
    <> None
  in
  let web =
    Codex_precision_hyperlink_diff.web_destination destination
      ~parse_ok:true ~scheme:"codex" ~has_host:true
  in
  Codex_precision_hyperlink_diff.markdown_destination destination
    ~is_thread_id ~web
  = Some destination
  && web = None

(* key_hint_label_tests::
   modifier_combinations_stay_compact_inside_chords
   (cfg(test)/macOS compact modifier labels) *)
let key_hint_compact_chords =
  let module K = Codex_key in
  let cases =
    [ ({ K.no_mods with ctrl = true }, "\xe2\x8c\x83t");
      ({ K.no_mods with alt = true }, "\xe2\x8c\xa5t");
      ( { K.no_mods with ctrl = true; shift = true },
        "\xe2\x8c\x83\xe2\x87\xa7t" );
      ( { K.no_mods with ctrl = true; alt = true },
        "\xe2\x8c\x83\xe2\x8c\xa5t" );
      ({ K.no_mods with super_ = true }, "\xe2\x8c\x98t") ]
  in
  List.for_all
    (fun (modifiers, expected) ->
      let prefix = { K.code = K.Char 't'; modifiers } in
      let chord =
        Codex_key_hint.Chord (prefix, K.plain K.Enter)
      in
      ( Codex_key_hint.display_label_compact prefix,
        Codex_key_hint.hint_label_compact chord )
      = (expected, expected ^ " enter"))
    cases

(* ---- permanent negative probes ---- *)

let probes =
  [ (* unknown clock preference preserves 12-hour output *)
    ( "probe: clock unknown defaults twelve-hour",
      Clock.system_format None = Clock.Twelve_hour
      && Clock.time_format Clock.Twelve_hour = "%-I:%M %p"
      && Clock.time_format Clock.Twenty_four_hour = "%H:%M"
      && Clock.date_time_format Clock.Twelve_hour
         = "%b %-d %-I:%M %p"
      && Clock.date_time_format Clock.Twenty_four_hour
         = "%b %-d %H:%M" );
    (* no heading: message returned untrimmed at offset 0 *)
    ( "probe: user_prompt no heading untrimmed",
      Codex_terminal_title_status
      .extract_prompt_request_with_offset "  plain  "
      = ("  plain  ", 0) );
    (* non-canonical UUID forms never navigate *)
    ( "probe: thread link non-canonical uuid rejected",
      Codex_app_info_backend_cli.thread_id_of_destination
        "codex://threads/019E60FC-0518-7C21-9596-980FE97225BA"
      = None
      && Codex_app_info_backend_cli.thread_id_of_destination
           "codex://threads/{019e60fc-0518-7c21-9596-980fe97225ba}"
         = None
      && Codex_app_info_backend_cli.thread_id_of_destination
           "codex://threads/"
         = None );
    (* Linux runtime labels stay spelled/^, not compact *)
    ( "probe: key hint linux label not compact",
      Codex_key_hint.display_label
        (Codex_key.with_alt (Codex_key.Char 't'))
      = "alt+t" );
    (* truncation at 0 / ellipsis overflow policy *)
    ( "probe: line truncation zero and ellipsis",
      Width.truncate_line_to_width
        [ { Width.text = "abc"; style = "" } ] 0
      = []
      && (let spans =
            Width.truncate_line_with_ellipsis_if_overflow
              [ { Width.text = "abcdef"; style = "" } ] 4
          in
          String.concat ""
            (List.map (fun (s : Width.span) -> s.Width.text) spans)
          = "abc\xe2\x80\xa6") ) ]

let blocked =
  [ ( "footer_hint_tests::\
       inactive_hints_keep_controls_and_measure_only_visible_items",
      "HintFocus render_row/render_hints mouse-target surface \
       has no occx executable equivalent yet" );
    ( "key_hint_label_tests::\
       hint_cells_remain_readable_across_terminal_palettes",
      "ratatui TestBackend cell fg/modifier + terminal palette \
       injection; no occx buffer-cell equivalent" );
    ( "clock_format_tests glibc newlocale arm",
      "host locale database dependent; C/POSIX and unavailable \
       arms transcribed, de_DE via nl_langinfo not reproducible \
       in selftest" ) ]

let all_checks =
  [ ("clock_format time_locale_uses_first_nonempty_setting",
     clock_time_locale);
    ("clock_format standard_locales_and_unavailable_locales",
     clock_standard_locales);
    ("clock_format strftime_hour_fields_determine_the_clock",
     clock_strftime);
    ( "clock_format native_patterns_ignore_literals_and_use_\
       the_first_alternative",
      clock_native );
    ( "line_truncation halfwidth_sound_marks_stay_with_their_\
       grapheme_when_truncated",
      line_truncation_halfwidth );
    ( "user_prompt extract_prompt_request_returns_text_after_\
       last_delimiter",
      user_prompt_last_delimiter );
    ("footer_hint wraps_whole_hints_using_display_width",
     footer_wrap_display_width);
    ("footer_hint retains_oversized_hints_and_an_empty_row",
     footer_wrap_oversized_empty);
    ("thread_links only_exact_thread_links_are_navigable",
     thread_links_exact);
    ( "thread_links thread_links_are_clickable_without_       desktop_hyperlinks",
      thread_links_clickable );
    ( "key_hint_label modifier_combinations_stay_compact_       inside_chords",
      key_hint_compact_chords ) ]
  @ probes

let transcription_pin =
  List.for_all snd all_checks && List.length blocked = 3
