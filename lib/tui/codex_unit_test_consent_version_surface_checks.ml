(* Unit-test surface, second expansion (tui line).
   Upstream codex-rs/tui at 52baeae: 7,407 tests in 717
   files; 131 registered before this round.  This module
   pins the assertion semantics of 40 further upstream
   tests across 15 clusters onto the production surfaces
   that carry them (semantic 1:1, form not copied),
   fail-open clusters first: keymap consent, security
   notice, safety retry fork point, backend banner bounds,
   approval permission conversion, network destinations,
   clipboard HTML destination policy.  Scenario-string
   registrations in the *_checks transcription modules
   are not counted here; these pins execute.
   Lion four-way classification of the selected surface:
   pure semantic 40 (this file); mock IO frozen, not
   counted: network_policy shared-client revocation (1),
   MCP elicitation consent overlay (1), resume
   permissions config build (1); blocked / platform:
   windows/macos cfg arms in the selected files;
   implementation detail / golden frozen, not counted:
   clipboard_html snapshots (2) and table-fence preference
   (1), terminal_hyperlinks 50k-token perf cases (2),
   decorated-emoji buffer marking and cursor-sentinel
   remap (2).  PTY frame-sequence criteria stay with the
   journey pins in codex_unit_test_expansion_checks
   (approval overlay bottom-anchored and frame-stable,
   Working spinner frame cycle, option-3 session
   decision); no PTY case is counted in this round.
   ococ overlap registered only; no replacement. *)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---- keymap/consent_tests.rs (2) +
        keymap/unicode_tests.rs consent boundary (1) ---- *)

module Keymap = Codex_keymap_runtime_surface
module Chord = Codex_keymap_chord_context_surface
module Leaders = Codex_keymap_chords_leader

let empty_keymap () : Keymap.runtime_keymap =
  { Keymap.app = [];
    chat =
      { Keymap.chat_table = [];
        chat_chord_hints = Chord.chord_keymap_default () };
    composer = []; editor = []; vim_normal = [];
    vim_operator = []; vim_text_object = [];
    pager =
      { Keymap.pager_table = [];
        pager_chord_hints = Chord.chord_keymap_default () };
    list =
      { Keymap.list_table = [];
        list_chord_hints = Chord.chord_keymap_default () };
    agents =
      { Keymap.agents_table = [];
        agents_chord_hints = Chord.chord_keymap_default () };
    approval =
      { Keymap.approval_table = [];
        approval_chord_hints = Chord.chord_keymap_default () };
    chords = Chord.chord_keymap_default () }

(* A non-ASCII scalar in this surface is a Char byte >= 128
   (first byte of the UTF-8 encoding). *)
let non_ascii = Chord.Char '\xd1'

let keymap_with context action bindings chords =
  let km = empty_keymap () in
  let table = [ (action, bindings) ] in
  let km =
    match context with
    | "list" ->
        { km with
          Keymap.list = { km.Keymap.list with list_table = table } }
    | "composer" -> { km with Keymap.composer = table }
    | "chat" ->
        { km with
          Keymap.chat = { km.Keymap.chat with chat_table = table } }
    | "approval" ->
        { km with
          Keymap.approval =
            { km.Keymap.approval with approval_table = table } }
    | "global" -> { km with Keymap.app = table }
    | _ -> km
  in
  km.Keymap.chords.Chord.bindings <- chords;
  km

let chord_binding context action prefix completion spec :
    Chord.runtime_chord_binding =
  let ctx =
    match context with
    | "list" -> Leaders.List
    | "composer" -> Leaders.Composer
    | "chat" -> Leaders.Chat
    | "approval" -> Leaders.Approval
    | _ -> Leaders.Global
  in
  { Chord.chord_action = { Leaders.context = ctx; action };
    chord = { Chord.prefix; completion }; spec }

let consent_pin =
  let consent_actions =
    [ ("list", "accept"); ("composer", "submit");
      ("composer", "queue");
      (* global submit/queue resolve onto the composer
         actions upstream, same resolved path *)
      ("composer", "submit"); ("composer", "queue");
      ("approval", "approve");
      ("approval", "approve_for_session");
      ("approval", "approve_for_prefix");
      ("chat", "next_permission_mode");
      ("chat", "previous_permission_mode") ]
  in
  let stroke_variants =
    [ Chord.plain non_ascii;
      Chord.binding non_ascii Chord.modifier_shift;
      Chord.binding non_ascii Chord.modifier_alt;
      Chord.binding non_ascii Chord.modifier_super;
      Chord.ctrl non_ascii;
      Chord.binding non_ascii
        (Chord.modifier_control lor Chord.modifier_shift);
      Chord.binding non_ascii
        (Chord.modifier_control lor Chord.modifier_alt) ]
  in
  let rejects km path =
    match Keymap.validate_consent_bindings km with
    | Error message ->
        contains message path && contains message "non-ASCII"
    | Ok () -> false
  in
  List.for_all
    (fun (context, action) ->
      let path = "tui.keymap." ^ context ^ "." ^ action in
      List.for_all
        (fun binding ->
          rejects (keymap_with context action [ binding ] []) path)
        stroke_variants
      && rejects
           (keymap_with context action []
              [ chord_binding context action
                  (Chord.ctrl (Chord.Char 'x'))
                  (Chord.ctrl non_ascii) "ctrl-x ctrl-x" ])
           path
      && rejects
           (keymap_with context action []
              [ chord_binding context action (Chord.ctrl non_ascii)
                  (Chord.plain (Chord.Char 'x')) "ctrl-x x" ])
           path
      (* every expanded leader prefix must be safe *)
      && rejects
           (keymap_with context action []
              [ chord_binding context action (Chord.ctrl non_ascii)
                  (Chord.plain (Chord.Char 'y')) "leader y" ])
           path)
    consent_actions
  (* unicode_case_folding consent boundary: the same
     rejection for other non-ASCII scalars, and an ASCII
     shift binding never presses on a non-ASCII stroke *)
  && rejects
       (keymap_with "approval" "approve"
          [ Chord.binding non_ascii Chord.modifier_shift ] [])
       "tui.keymap.approval.approve"
  && not
       (Chord.is_press
          (Chord.binding (Chord.Char 'i') Chord.modifier_shift)
          { Chord.event_code = non_ascii;
            event_modifiers = Chord.modifier_shift;
            event_kind = `Press })

let consent_outside_pin =
  let ok km = Keymap.validate_consent_bindings km = Ok () in
  ok (keymap_with "list" "move_down" [ Chord.ctrl non_ascii ] [])
  && ok
       (keymap_with "composer" "history_search_previous"
          [ Chord.ctrl non_ascii ] [])
  && ok
       (keymap_with "global" "toggle_raw_output"
          [ Chord.ctrl non_ascii ] [])
  && ok
       (keymap_with "composer" "history_search_previous" []
          [ chord_binding "composer" "history_search_previous"
              (Chord.ctrl non_ascii)
              (Chord.plain (Chord.Char 'h')) "leader h" ])
  && ok
       (keymap_with "list" "accept"
          [ Chord.binding (Chord.Char 'y') Chord.modifier_alt ] [])
  && ok
       (keymap_with "approval" "approve"
          [ Chord.binding (Chord.Char 'y') Chord.modifier_alt ] [])

(* ---- security_setup_tests.rs (1) ---- *)

module App_info = Codex_app_info_backend_cli

let security_setup_pin =
  let notice : App_info.security_notice =
    { notice_title = "Keep using Daybreak mode";
      notice_description = "Set up security.";
      action_label = "Set up security";
      action_url = "https://chatgpt.com/cyber" }
  in
  App_info.security_notice_valid notice
  && List.for_all
       (fun url ->
         not
           (App_info.security_notice_valid
              { notice with action_url = url }))
       [ "http://chatgpt.com/cyber";
         "https://chatgpt.com.evil.test/cyber";
         "https://evil.test/"; "https://user@chatgpt.com/cyber";
         "https://chatgpt.com:8080/cyber"; "javascript:alert(1)" ]
  && not
       (App_info.security_notice_valid
          { notice with notice_title = "untrusted\x1b[31m" })
  (* negative probes: Unicode-blank title/label, control in
     description, overlong title; explicit default port is
     still the canonical https origin upstream *)
  && not
       (App_info.security_notice_valid
          { notice with notice_title = "\xc2\xa0\xe3\x80\x80" })
  && not
       (App_info.security_notice_valid
          { notice with action_label = " \xc2\xa0" })
  && not
       (App_info.security_notice_valid
          { notice with notice_description = "bad\x07bell" })
  && not
       (App_info.security_notice_valid
          { notice with notice_title = String.make 257 'x' })
  && App_info.security_notice_valid
       { notice with action_url = "https://chatgpt.com:443/cyber" }

(* ---- app/safety_buffering_tests.rs (2) ---- *)

module Safety =
  Codex_reactions_loaded_realtime_reconnect_safety_path_surface

let safety_buffering_pin =
  let is_err turns id =
    match Safety.safety_retry_fork_point turns id with
    | Error _ -> true
    | Ok _ -> false
  in
  let is_ok turns id =
    match Safety.safety_retry_fork_point turns id with
    | Ok _ -> true
    | Error _ -> false
  in
  is_err
    [ ("turn-1", "Interrupted"); ("turn-2", "InProgress") ]
    "turn-1"
  && is_err [ ("turn-1", "InProgress") ] "turn-1"
  && is_err [ ("turn-1", "InProgress") ] "missing"
  && is_err
       [ ("turn-1", "InProgress"); ("turn-2", "Interrupted") ]
       "turn-2"
  && is_ok
       [ ("turn-1", "Completed"); ("turn-2", "Interrupted") ]
       "turn-2"
  && is_ok [ ("turn-2", "Interrupted") ] "turn-2"

(* ---- backend_banners_tests.rs (2) ---- *)

module Banner = Codex_backend_banner

let banner_base : Banner.banner =
  { banner_type = "usage_limit";
    title = "Usage limit reached";
    description = "Choose how to continue.";
    ctas = []; reset_at = None; model_slug = None;
    blocked_model_slug = None; fallback_model_slugs = [];
    presentation = Banner.Inline; request_url = None;
    account_id = ""; plan_is_workspace = false;
    plan_is_plus_or_pro_lite = false; plan_is_pro_lite = false;
    has_plan = false }

let backend_banners_pin =
  let labels =
    List.init 8 (fun i -> Printf.sprintf "Action %d" (i + 1))
  in
  let ctas =
    List.map
      (fun label -> { Banner.action = "view_usage"; label })
      labels
  in
  let eight = { banner_base with ctas } in
  (match Banner.parse (Some eight) with
   | Some banner ->
       List.map fst
         (Banner.actionable_banner ~member_usage_hidden:false
            ~reset_time:None banner)
           .Banner.actions
       = labels
   | None -> false)
  && Banner.parse
       (Some
          { eight with
            ctas =
              ctas
              @ [ { Banner.action = "view_usage";
                    label = "Hidden ninth action" } ] })
     = None
  && Banner.parse None = None (* unknown presentation *)
  && List.for_all
       (fun banner -> Banner.parse (Some banner) = None)
       [ { banner_base with title = " " };
         { banner_base with title = "\xc2\xa0\xe3\x80\x80" };
         { banner_base with title = String.make 1025 'x' };
         { banner_base with
           title = "line\nline\nline\nline\n" };
         { banner_base with description = String.make 4097 'x' };
         { banner_base with
           description =
             String.concat ""
               (List.init 13 (fun _ -> "line\n")) };
         { banner_base with blocked_model_slug = Some "" };
         { banner_base with
           blocked_model_slug = Some "bad\nslug" };
         { banner_base with
           fallback_model_slugs = [ String.make 257 'x' ] };
         { banner_base with
           fallback_model_slugs = List.init 17 (fun _ -> "model") } ]
  && Banner.parse (Some banner_base) <> None

(* ---- workspace_messages_tests.rs (2) ---- *)

let workspace_messages_pin =
  let message wm_type wm_body wm_archived_at : App_info.workspace_message =
    { wm_type; wm_body; wm_archived_at }
  in
  App_info.workspace_headline_from_response ~feature_enabled:true
    [ message "Headline" "Previous announcement"
        (Some 1_700_000_000);
      message "Announcement" "Announcement body" None;
      message "Headline" "   " None;
      message "Headline" " Workspace headline " None ]
  = App_info.Headline_available (Some "Workspace headline")
  && App_info.workspace_headline_from_response
       ~feature_enabled:false []
     = App_info.Headline_feature_disabled
  && App_info.workspace_headline_from_response
       ~feature_enabled:true
       [ message "Headline" "\xc2\xa0" None ]
     = App_info.Headline_available None

(* ---- session_queue_commands_tests.rs (1) ---- *)

module Queue = Codex_queue_statusline_commit_contrast_timer_surface

let session_queue_pin =
  let experimental_message =
    Queue.thread_queue_add_method
    ^ " requires experimentalApi capability"
  in
  let check code message =
    Queue.is_unsupported_queue_error
      ~method_:Queue.thread_queue_add_method ~code ~message
      ~experimental_message
  in
  check Queue.jsonrpc_method_not_found "Method not found"
  && check Queue.jsonrpc_invalid_request experimental_message
  && check Queue.jsonrpc_invalid_request
       "Invalid request: unknown variant `thread/queue/add`, \
        expected `thread/list`"
  && not
       (check Queue.jsonrpc_invalid_request
          "queue cannot contain more than 100 submissions")
  (* transport errors carry no server code/message pair and
     are never definitively unsupported *)
  && not (check 0 "request timed out")
  && not
       (Queue.is_unsupported_queue_error ~method_:"thread/list"
          ~code:Queue.jsonrpc_method_not_found
          ~message:"Method not found" ~experimental_message)

(* ---- assistant_directives_tests.rs (6) ---- *)

module Directive =
  Codex_terminal_input_launch_directive_prompt_surface

let directive_attrs directive =
  List.sort compare directive.Directive.ad_attributes

let assistant_directives_pin =
  let parse = Directive.parse_assistant_directive in
  let git_raw =
    "::git-create-pr{cwd=\"/repo\\\" branch=\"feature/report\" \
     isDraft=true}"
  in
  (match parse git_raw Directive.Literal with
   | Some d ->
       d.Directive.ad_name = "git-create-pr"
       && d.ad_label = None && d.ad_raw = git_raw
       && directive_attrs d
          = [ ("branch", "feature/report"); ("cwd", "/repo\\");
              ("isDraft", "true") ]
   | None -> false)
  &&
  let comment_raw =
    ":::code-comment{title=\"Fix class\" body=\"Keep \
     \\\"px-${size}\\\" literal.\" \
     file=\"C:\\Users\\me\\app.ts\" start=10 priority=2}"
  in
  (match
     parse (comment_raw ^ " remaining text") Directive.Backslash
   with
   | Some d ->
       d.Directive.ad_name = "code-comment"
       && d.ad_raw = comment_raw
       && directive_attrs d
          = [ ("body", "Keep \"px-${size}\" literal.");
              ("file", "C:\\Users\\me\\app.ts");
              ("priority", "2"); ("start", "10");
              ("title", "Fix class") ]
   | None -> false)
  &&
  let artifact_raw =
    ":artifact{path='Quarterly Report.xlsx' \
     label='team\\'s report' sheet='Revenue' range='A1:D8'}"
  in
  (match parse artifact_raw Directive.Backslash with
   | Some d ->
       d.Directive.ad_name = "artifact"
       && directive_attrs d
          = [ ("label", "team's report");
              ("path", "Quarterly Report.xlsx");
              ("range", "A1:D8"); ("sheet", "Revenue") ]
   | None -> false)
  && List.for_all
       (fun source -> parse source Directive.Backslash = None)
       [ "::git-push{cwd=\"/repo\" cwd=\"/other\"}";
         "::git-push{cwd=\"/repo\" branch=\"feature\"";
         "::git-push[anything]{cwd=/repo branch=main}";
         "::code-comment[anything]{body=comment file=foo}";
         ":codex-file-citation[caption]{path=foo}";
         "::::code-comment{title=comment}";
         ":artifact{path=/tmp/a path=:artifact{path=/tmp/b}}";
         ":artifact{invalid:key=:artifact{path=/tmp/a}}";
         ":artifact{path=/tmp/a\nnext=value}" ]

let assistant_directive_budget_pin =
  let repeat s n =
    let buf = Buffer.create (String.length s * n) in
    for _ = 1 to n do Buffer.add_string buf s done;
    Buffer.contents buf
  in
  let source =
    "codex-file-citation " ^ repeat ":a{k=" 16_000 ^ " x bad}}"
  in
  let remaining = ref (String.length source * 4) in
  let attempts = ref 0 in
  let all_none = ref true in
  String.iteri
    (fun offset c ->
      if c = ':' && !remaining > 0 then begin
        let suffix =
          String.sub source offset (String.length source - offset)
        in
        if
          Directive.parse_assistant_directive_with_budget suffix
            Directive.Literal remaining
          <> None
        then all_none := false;
        incr attempts
      end)
    source;
  !all_none && !attempts <= 8 && !remaining = 0
  &&
  let tail = String.make 16_000 'x' in
  let raw = ":artifact{path=report.xlsx}" in
  let remaining = ref 64 in
  Directive.parse_assistant_directive_with_budget (raw ^ tail)
    Directive.Literal remaining
  = Directive.parse_assistant_directive raw Directive.Literal
  && List.for_all
       (fun source ->
         let remaining = ref 64 in
         Directive.parse_assistant_directive_with_budget source
           Directive.Literal remaining
         = None
         && !remaining = 0)
       [ ":artifact{path=\"" ^ tail; ":artifact{path=" ^ tail ]

(* ---- terminal_hyperlinks_tests.rs (2 of 5) ---- *)

module Url = Codex_url_whatwg
module Bidi = Codex_bidi_masking

let terminal_hyperlinks_pin =
  let prefix = "https://example.com/" in
  let destination =
    prefix
    ^ String.make
        (Url.max_hyperlink_destination_bytes - String.length prefix)
        'a'
  in
  Url.web_destination destination = Some destination
  &&
  let oversized = destination ^ "\xc3\xa9" in
  Url.web_destination oversized = None
  && Url.osc8_hyperlink oversized "visible" = "visible"
  &&
  let destination = "https://example.com/a_(b)[c]{d}<e>" in
  let text =
    destination
    ^ String.concat "" (List.init 50_000 (fun _ -> ")]}>"))
  in
  Bidi.web_link_ranges text
  = [ ((0, String.length destination), destination) ]

(* ---- notifications/mod.rs (3) ---- *)

module Notify = Codex_notifications
module Caps = Codex_terminal_title_status

let notifications_pin =
  List.for_all
    (fun method_ ->
      Notify.backend_method
        (Notify.detect_backend ~method_ ~terminal:"unknown"
           ~in_tmux:false)
      = method_)
    [ Notify.Notify_osc9; Notify.Notify_osc777; Notify.Notify_bel ]
  && List.for_all
       (fun (name, limit) ->
         let caps =
           Caps.notification_capabilities ~name ~multiplexer:None
         in
         caps.Caps.osc9 && caps.max_body_bytes = limit)
       [ (Caps.Ghostty, Some 255); (Caps.Iterm2, None);
         (Caps.Kitty, None); (Caps.Warp_terminal, None);
         (Caps.Wez_term, None) ]
  && List.for_all
       (fun name ->
         not
           (Caps.notification_capabilities ~name ~multiplexer:None)
             .Caps.osc9)
       [ Caps.Apple_terminal; Caps.Alacritty; Caps.Dumb;
         Caps.Gnome_terminal; Caps.Konsole;
         Caps.Unknown_terminal; Caps.Vs_code; Caps.Vte;
         Caps.Windows_terminal ]

(* ---- clipboard_html_tests.rs (2 of 5, event semantics) ---- *)

module Clipboard = Codex_clipboard_paste_image

let clipboard_html_pin =
  let filter = Clipboard.html_filter ~web_destination:Url.web_destination in
  (* images are inert: no image event survives, alt text is
     ordinary text, a wrapping safe link stays a link *)
  filter
    [ Clipboard.Other_event "<p>"; Clipboard.Image_start;
      Clipboard.Other_event "tracking pixel";
      Clipboard.Image_end; Clipboard.Other_event "</p>" ]
  = [ Clipboard.Out_other "<p>";
      Clipboard.Out_other "tracking pixel";
      Clipboard.Out_other "</p>" ]
  && filter
       [ Clipboard.Link_start "https://example.com/page";
         Clipboard.Image_start;
         Clipboard.Other_event "Preview & details";
         Clipboard.Image_end; Clipboard.Link_end ]
     = [ Clipboard.Out_link_start "https://example.com/page";
         Clipboard.Out_other "Preview & details";
         Clipboard.Out_link_end ]
  (* raw HTML becomes text; unsafe destinations lose the
     link and stay visible as trailing text *)
  && filter
       [ Clipboard.Html_raw "<script>alert(1)</script>";
         Clipboard.Inline_html "<img src=x onerror=alert(1)>" ]
     = [ Clipboard.Out_text "<script>alert(1)</script>";
         Clipboard.Out_text "<img src=x onerror=alert(1)>" ]
  && List.for_all
       (fun destination ->
         filter
           [ Clipboard.Link_start destination;
             Clipboard.Other_event "link"; Clipboard.Link_end;
             Clipboard.Image_start; Clipboard.Other_event "image";
             Clipboard.Image_end ]
         = [ Clipboard.Out_other "link";
             Clipboard.Out_text (" (" ^ destination ^ ")");
             Clipboard.Out_other "image" ])
       [ "javascript:alert(1)"; "JaVaScRiPt:alert(1)";
         "data:text/html,unsafe" ]

(* ---- app_command_tests.rs (2) ---- *)

module Command = Codex_app_command_sender_surface

let app_command_pin =
  let thread_id = "00000000-0000-0000-0000-000000000001" in
  let offer =
    "v=0\r\na=ice-ufrag:private-user\r\n\
     a=ice-pwd:private-credential\r\n"
  in
  let command =
    Command.Command_realtime_start
      { thread_id; attempt_id = 1;
        offer_sdp = Command.realtime_sdp_of_string offer }
  in
  Command.app_command_debug command
  = "RealtimeConversationStart { thread_id: " ^ thread_id
    ^ ", attempt_id: 1, offer_sdp: <redacted> }"
  && (match command with
      | Command.Command_realtime_start { offer_sdp; _ } ->
          Command.string_of_realtime_sdp offer_sdp = offer
      | _ -> false)
  &&
  let text = "Private spoken answer" in
  let command =
    Command.Command_realtime_speech
      { thread_id; attempt_id = 1; input_generation = 2;
        delivery_id = 3;
        text = Command.realtime_speech_text_of_string text }
  in
  not (contains (Command.app_command_debug command) text)
  && (match command with
      | Command.Command_realtime_speech { text = stored; _ } ->
          Command.string_of_realtime_speech_text stored = text
      | _ -> false)

(* ---- app_server_approval_conversions.rs (2) ---- *)

module Approval_conv = Codex_root_approval_terminal_tools_surface

let approval_conversions_pin =
  let open Approval_conv in
  granted_permission_profile_from_request
    ~network_enabled:(Some (Some true))
    ~file_system:
      (Some
         { core_entries =
             [ { fs_path = "/tmp/read-only"; fs_access = Fs_read };
               { fs_path = "/tmp/write"; fs_access = Fs_write } ];
           core_glob_scan_max_depth = None;
           core_legacy_roots =
             Some (Some [ "/tmp/read-only" ], Some [ "/tmp/write" ]) })
  = { granted_network_enabled = Some (Some true);
      granted_file_system =
        Some
          { granted_read = Some [ "/tmp/read-only" ];
            granted_write = Some [ "/tmp/write" ];
            granted_glob_scan_max_depth = None;
            granted_entries =
              Some
                [ { fs_path = "/tmp/read-only";
                    fs_access = Fs_read };
                  { fs_path = "/tmp/write"; fs_access = Fs_write } ] } }
  && granted_permission_profile_from_request ~network_enabled:None
       ~file_system:
         (Some
            { core_entries =
                [ { fs_path = "special:Root"; fs_access = Fs_write } ];
              core_glob_scan_max_depth = None;
              core_legacy_roots = None })
     = { granted_network_enabled = None;
         granted_file_system =
           Some
             { granted_read = None; granted_write = None;
               granted_glob_scan_max_depth = None;
               granted_entries =
                 Some
                   [ { fs_path = "special:Root";
                       fs_access = Fs_write } ] } }
  (* negative probe: a Deny entry is never downgraded into
     the legacy read/write lists *)
  && (granted_fs_from_core
        { core_entries =
            [ { fs_path = "/tmp/secret"; fs_access = Fs_deny } ];
          core_glob_scan_max_depth = None;
          core_legacy_roots = None })
       .granted_read
     = None

(* ---- app_server_session/network_policy_tests.rs (1 of 2) ---- *)

module Network = Codex_root_selection_session_server_surface

let network_policy_pin =
  let open Network in
  network_destinations ~local:Destinations_unrestricted
    Rules_field_missing
  = None
  && network_destinations ~local:Destinations_unrestricted
       Rules_field_null
     = Some Destinations_unrestricted
  (* server rules cannot widen a restricted local policy,
     and Deny domains never become destinations *)
  && network_destinations
       ~local:(Destinations_restricted [ "chatgpt.com" ])
       (Rules_present
          { rules_enabled = true;
            rules_domains =
              [ ("chatgpt.com", "Allow");
                ("example.com", "Allow");
                ("us.chatgpt.com", "Deny") ] })
     = Some (Destinations_restricted [ "chatgpt.com" ])
  && network_destinations
       ~local:(Destinations_restricted [ "chatgpt.com" ])
       (Rules_present
          { rules_enabled = false;
            rules_domains = [ ("example.com", "Allow") ] })
     = Some (Destinations_restricted [ "chatgpt.com" ])

(* ---- update_versions.rs (11) ---- *)

module Versions = Codex_terminal_title_status

let update_versions_pin =
  List.for_all
    (fun (client, server, expected) ->
      Versions.daemon_supports_search_mcp ~client ~server = expected)
    [ ("0.9.0", Some "0.9.0", true);
      ("0.9.0", Some "0.10.0", true);
      ("0.10.0", Some "0.9.0", false);
      ("0.10.0", Some "0.10.0-alpha.1", false);
      ("0.10.0", Some "unknown", false);
      ("0.10.0", None, false); ("0.0.0", Some "0.0.0", true);
      ("0.0.0", Some "0.10.0", false) ]
  && Versions.extract_version_from_latest_tag "rust-v1.5.0"
     = Ok "1.5.0"
  && (match Versions.extract_version_from_latest_tag "v1.5.0" with
      | Error _ -> true
      | Ok _ -> false)
  && Versions.is_newer ~latest:"0.11.0-beta.1" ~current:"0.11.0"
     = None
  && Versions.is_newer ~latest:"1.0.0-rc.1" ~current:"1.0.0"
     = None
  && List.for_all
       (fun (latest, current, expected) ->
         Versions.is_newer ~latest ~current = Some expected)
       [ ("0.11.1", "0.11.0", true); ("0.11.0", "0.11.1", false);
         ("1.0.0", "0.9.9", true); ("0.9.9", "1.0.0", false) ]
  && Versions.is_source_build_version "0.0.0"
  && not (Versions.is_source_build_version "0.1.0")
  && Versions.parse_version_loose " 1.2.3 \n" = Some (1, 2, 3)
  && Versions.is_newer ~latest:" 1.2.3 " ~current:"1.2.2"
     = Some true

let server_version_notice_pin =
  let notice client server =
    Versions.server_version_notice_kind ~client ~server
  in
  List.for_all
    (fun (client, server, expected) -> notice client server = expected)
    [ ("0.152.1", "0.152.0", Some Versions.Notice_older);
      ("0.153.0", "0.152.1", Some Versions.Notice_older);
      ("0.153.0", "0.153.0-alpha.10.1",
       Some Versions.Notice_older);
      ("0.156.0", "0.155.0-alpha.12", Some Versions.Notice_older);
      ("0.153.0", "0.153.0", None); ("0.153.0", "0.154.0", None);
      ("0.153.0", "0.154.0-alpha.1", None);
      ("0.153.0", "0.0.0", None);
      ("0.153.0", "0.0.0-alpha.1", None);
      ("0.153.0", "0.152.0+dev", None) ]
  && List.for_all
       (fun (newer, older) ->
         notice newer older = Some Versions.Notice_older
         && notice older newer = None
         && notice newer newer = None)
       [ ("0.155.0-alpha.23", "0.155.0-alpha.22");
         ("0.155.0-alpha.24", "0.155.0-alpha.23");
         ("0.153.0-alpha.10", "0.153.0-alpha.9");
         ("0.153.0-alpha.10.1", "0.153.0-alpha.9.2");
         ("0.153.0-alpha.10.10", "0.153.0-alpha.10.9");
         ("0.153.0-alpha.10.1", "0.153.0-alpha.10");
         ("0.155.0", "0.155.0-alpha.23") ]
  && List.for_all
       (fun (client, server) ->
         notice client server = Some Versions.Notice_different
         && notice client client = None)
       [ ("0.155.0-alpha.23", "0.156.0");
         ("0.155.0-alpha.12", "0.154.0"); ("0.0.0", "0.153.0");
         ("0.0.0", "0.153.0-alpha.10");
         ("0.153.0+dev", "0.153.0");
         ("0.153.0-alpha.10", "0.0.0") ]
  && List.for_all
       (fun version ->
         List.for_all
           (fun release ->
             notice version release = None
             && notice release version = None)
           [ "0.153.0"; "0.153.0-alpha.10"; "0.0.0" ])
       [ "unknown"; "dev"; "0.0.0.0"; "0.153"; "0.153.0.1";
         " 0.153.0"; "+0.153.0"; "0.0153.0";
         "0.153.0-alpha.01"; "0.153.0-alpha..1" ]

let all_pins =
  [ ("consent keymap", consent_pin);
    ("consent outside", consent_outside_pin);
    ("security setup", security_setup_pin);
    ("safety buffering", safety_buffering_pin);
    ("backend banners", backend_banners_pin);
    ("workspace messages", workspace_messages_pin);
    ("session queue", session_queue_pin);
    ("assistant directives", assistant_directives_pin);
    ("assistant directive budget", assistant_directive_budget_pin);
    ("terminal hyperlinks", terminal_hyperlinks_pin);
    ("notifications", notifications_pin);
    ("clipboard html", clipboard_html_pin);
    ("app command redaction", app_command_pin);
    ("approval conversions", approval_conversions_pin);
    ("network policy", network_policy_pin);
    ("update versions", update_versions_pin);
    ("server version notice", server_version_notice_pin) ]
