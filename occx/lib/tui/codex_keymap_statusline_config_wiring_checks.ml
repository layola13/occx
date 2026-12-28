(* Representative transitions for keymap/statusline/
   title config readback (closing wiring-debt line D).
   True entries: config text -> session-supply parse ->
   pinned resolution -> key decision -> the live
   Codex_app.handle_key dispatch, and
   Codex_render.status_screen_line paint. *)

module W = Codex_keymap_statusline_config_wiring

let ctrl c = Codex_key.with_ctrl (Codex_key.Char c)
let alt c = Codex_key.with_alt (Codex_key.Char c)

let state_of_text text =
  W.keymap_state_of_entries
    (Codex_session_supply.keymap_entries_of_text text)

let decision text ev =
  match state_of_text text with
  | Ok state -> W.decision_of_state state ev
  | Error _ -> W.Pass

let is_translate_to expected = function
  | W.Translate ev -> ev = expected
  | _ -> false

(* config parse: sections, array and single-string
   specs, explicit empty list *)
let parse_entries =
  Codex_session_supply.keymap_entries_of_text
    "[tui]\ntheme = \"x\"\n\
     [tui.keymap.global]\ncopy = \"ctrl-y\"\n\
     open_transcript = [\"ctrl-y\", \"f6\"]\n\
     [tui.keymap.chat]\ninterrupt_turn = []\n"
  = [ ("global", "copy", [ "ctrl-y" ]);
      ("global", "open_transcript", [ "ctrl-y"; "f6" ]);
      ("chat", "interrupt_turn", []) ]

let parse_status_items =
  Codex_session_supply.config_string_list_of_text
    "[tui]\nstatus_line = [\"model\", \"run-state\"]\n\
     terminal_title = []\n"
    "tui" "status_line"
  = Some [ "model"; "run-state" ]
  && Codex_session_supply.config_string_list_of_text
       "[tui]\nterminal_title = []\n" "tui" "terminal_title"
     = Some []
  && Codex_session_supply.config_string_list_of_text "[tui]\n"
       "tui" "status_line"
     = None

(* rebound copy fires on the new key, old default
   suppressed; untouched actions pass through *)
let rebind_copy =
  let text = "[tui.keymap.global]\ncopy = \"ctrl-y\"\n" in
  is_translate_to (ctrl 'o') (decision text (ctrl 'y'))
  && decision text (ctrl 'o') = W.Suppress
  && decision text (ctrl 't') = W.Pass
  && decision text (Codex_key.plain (Codex_key.Char 'y'))
     = W.Pass

(* true entry: rebound open_transcript reaches the live
   app dispatch and toggles the transcript overlay;
   rebound clear/raw reach their app effects *)
let app_entry_transitions =
  let text =
    "[tui.keymap.global]\nopen_transcript = \"f6\"\n\
     clear_terminal = \"ctrl-y\"\n\
     toggle_raw_output = \"ctrl-u\"\n"
  in
  match state_of_text text with
  | Error _ -> false
  | Ok state ->
      let app = Codex_app.create ~width:80 ~height:24 in
      let dispatch ev =
        match W.decision_of_state state ev with
        | W.Translate ev' -> Codex_app.handle_key app ev'
        | W.Pass -> Codex_app.handle_key app ev
        | W.Suppress -> (app, [])
      in
      let app1, _ =
        dispatch (Codex_key.plain (Codex_key.F 6))
      in
      let _, clear_effects = dispatch (ctrl 'y') in
      let app2, _ = dispatch (ctrl 'u') in
      app1.overlay = Codex_app.Transcript
      && clear_effects = [ Codex_app.Clear_and_redraw ]
      && app2.chat.raw_output_mode
      && W.decision_of_state state (ctrl 't') = W.Suppress
      && W.decision_of_state state (ctrl 'l') = W.Suppress

(* leader rebind: new prefix translates to the live
   ctrl-x prefix, ctrl-x suppressed *)
let leader_rebind =
  let text = "[tui.keymap.global]\nleader = \"ctrl-a\"\n" in
  is_translate_to (ctrl 'x') (decision text (ctrl 'a'))
  && decision text (ctrl 'x') = W.Suppress

(* explicit unbind suppresses the default *)
let unbind_copy =
  decision "[tui.keymap.global]\ncopy = []\n" (ctrl 'o')
  = W.Suppress

(* chord-only binding does not suppress the default
   (chord completion dispatch is registered bucket 2) *)
let chord_only_keeps_default =
  decision
    "[tui.keymap.global]\ncopy = \"leader y\"\n" (ctrl 'o')
  = W.Pass

(* printable / fixed-key bindings never intercept
   typing or submit *)
let printable_not_translated =
  decision "[tui.keymap.global]\ncopy = \"y\"\n"
    (Codex_key.plain (Codex_key.Char 'y'))
  = W.Pass
  && decision "[tui.keymap.global]\ncopy = \"enter\"\n"
       (Codex_key.plain Codex_key.Enter)
     = W.Pass

(* conflicts and reserved keys are resolution errors
   naming the actions, never a silent winner *)
let conflict_is_error =
  match
    state_of_text
      "[tui.keymap.global]\ncopy = \"ctrl-t\"\n"
  with
  | Error message ->
      let contains needle =
        let n = String.length needle
        and m = String.length message in
        let rec go i =
          i + n <= m
          && (String.sub message i n = needle || go (i + 1))
        in
        go 0
      in
      contains "copy" && contains "open_transcript"
  | Ok _ -> false

let reserved_is_error =
  match
    state_of_text "[tui.keymap.global]\ncopy = \"ctrl-z\"\n"
  with
  | Error _ -> true
  | Ok _ -> false

(* statusline items: aliases canonicalise, unknown and
   duplicates drop, explicit [] blanks, unset/all-
   unknown keeps defaults *)
let status_items_canonical =
  W.status_line_items_of_config
    (Some [ "model-name"; "status"; "bogus"; "model" ])
  = [ "model"; "run-state" ]
  && W.status_line_items_of_config (Some []) = []
  && W.status_line_items_of_config None
     = Codex_status_items.default_ids
  && W.status_line_items_of_config (Some [ "bogus" ])
     = Codex_status_items.default_ids

(* true paint entry: configured items project in order
   through status_screen_line; defaults keep the
   historical bytes; unavailable items omitted *)
let status_paint =
  let app = Codex_app.create ~width:80 ~height:24 in
  let with_items items =
    { app with
      chat = { app.chat with status_line_items = items } }
  in
  Codex_render.status_screen_line ~model_label:"gpt-x"
    ~cwd_display:"~/proj" (with_items [ "run-state"; "model" ])
  = "  Ready \xc2\xb7 gpt-x"
  && Codex_render.status_screen_line ~model_label:"gpt-x"
       ~cwd_display:"~/proj"
       (with_items Codex_status_items.default_ids)
     = "  gpt-x \xc2\xb7 ~/proj"
  && Codex_render.status_screen_line ~model_label:"gpt-x"
       ~cwd_display:"~/proj"
       (with_items [ "five-hour-limit"; "model" ])
     = "  gpt-x"
  && Codex_render.status_screen_line ~model_label:"gpt-x"
       ~cwd_display:"~/proj" (with_items [])
     = "  "

(* title items project in configured order; activity
   spinner/action-required; unavailable omitted *)
let title_projection =
  W.title_of_items
    [ "activity"; "thread-name"; "project-name" ]
    ~working:true ~approval_pending:false ~spinner:"S"
    ~project:"proj" ~cwd_display:"~/proj"
    ~model_label:"gpt-x" ~thread_name:(Some "fix bug")
    ~thread_id:(Some "t-1")
  = "S | fix bug | proj"
  && W.title_of_items [ "app-name"; "run-state" ]
       ~working:false ~approval_pending:true ~spinner:"S"
       ~project:"proj" ~cwd_display:"~/proj"
       ~model_label:"gpt-x" ~thread_name:None
       ~thread_id:None
     = "Codex | Ready"
  && W.title_of_items [ "activity"; "project-name" ]
       ~working:false ~approval_pending:true ~spinner:"S"
       ~project:"proj" ~cwd_display:"~/proj"
       ~model_label:"gpt-x" ~thread_name:None
       ~thread_id:None
     = "[ ! ] Action Required | proj"

(* default config is identity: no translation, no
   suppression *)
let defaults_identity =
  match state_of_text "" with
  | Error _ -> false
  | Ok state ->
      List.for_all
        (fun ev -> W.decision_of_state state ev = W.Pass)
        [ ctrl 't'; ctrl 'o'; ctrl 'g'; ctrl 'l'; ctrl 'x';
          alt 'r'; Codex_key.plain (Codex_key.F 2);
          Codex_key.plain (Codex_key.Char 'a') ]

let all_pins =
  [ ("parse entries", parse_entries);
    ("parse status items", parse_status_items);
    ("rebind copy", rebind_copy);
    ("app entry transitions", app_entry_transitions);
    ("leader rebind", leader_rebind);
    ("unbind copy", unbind_copy);
    ("chord only keeps default", chord_only_keeps_default);
    ("printable not translated", printable_not_translated);
    ("conflict is error", conflict_is_error);
    ("reserved is error", reserved_is_error);
    ("status items canonical", status_items_canonical);
    ("status paint", status_paint);
    ("title projection", title_projection);
    ("defaults identity", defaults_identity) ]
