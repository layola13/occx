(* Terminal input dispatch order, launch config overrides,
   assistant directive parsing and custom prompt picker
   surface.  Upstream: app/terminal_input.rs (7 residual
   declarations), app_server_session/launch_overrides.rs
   (7), assistant_directives.rs (7),
   bottom_pane/custom_prompt_view.rs (7) and
   bottom_pane/custom_prompt_view/picker.rs (6) non-test
   bodies at 52baeae.  Host app/terminal effects are
   explicit plans; guard order, wording and constants
   follow upstream.  ococ overlap: tui_input/mini prompt
   shapes registered only; no replacement. *)

(* Upstream declarations transcribed: IncomingEvent,
   PreparedInput, InputFrame, InputTarget, PassivePress,
   InputAction, handle_tui_event, is_launch_source,
   LaunchOverrides, disable_goals, into_request, for_launch,
   for_session, launch_tier, AssistantDirective,
   QuoteEscaping, parse_assistant_directive,
   parse_assistant_directive_with_budget,
   trim_attribute_space, spend_scan_budget, is_name_byte,
   PromptSubmitted, PendingTextSuggestion, with_child_flow,
   enable_vim_in_insert_mode, with_text_suggestion,
   dismiss_after_child_accept, apply_text_suggestion,
   PromptAreas, picker_header, picker_desired_height,
   picker_areas, render_picker, picker_cursor_pos *)

(* ---- app/terminal_input.rs ---- *)

type incoming_event = {
  ie_event : string;
  ie_queued_prompt_needs_draw : bool;
}

type prepared_input = {
  pi_event : string;
  pi_queued_prompt_needs_draw : bool;
  pi_composer_paste : bool;
  pi_guide_owns_input : bool;
}

type input_frame = {
  if_screen_width : int;
  if_screen_height : int;
  if_draws_history : bool;
  if_defer_inline_draw : bool;
}

type input_target =
  | Target_handled
  | Target_exit
  | Target_workspace of string
  | Target_document of string
  | Target_shared_key of string
  | Target_conversation of prepared_input * input_frame

type passive_press =
  | Press_outside
  | Press_handled
  | Press_focus of {
      peer : string;
      draft_cursor : int option;
      thread_id : string;
      area : int * int * int * int;
      press : string;
    }

type input_action =
  | Action_handled
  | Action_toggle_voice of string
  | Action_mute
  | Action_key of {
      key : string;
      overview_was_open : bool;
      dot_draft : string option;
    }

(* handle_tui_event precedence: a declining transition
   resumes at the next stage, never restarts routing or
   consumes the activation key twice.  Each stage returning
   handled stops with Continue; only route Exit exits. *)
let handle_tui_event_stages =
  [ "begin_tui_event"; "sidebar_close"; "handle_pane_resize";
    "prepare_tui_event"; "handle_divider_event";
    "route_tui_event"; "cancel_dot_open";
    "recover_vim_insert_escape"; "route_conversation_key";
    "handle_side_focus_key"; "handle_sidebar_input";
    "passive_pane_press"; "cancel_primed_browsing";
    "try_model_welcome"; "dispatch_tui_event" ]

let handle_tui_event_outcome = function
  | Target_handled -> "Continue"
  | Target_exit -> "Exit(UserRequested)"
  | Target_workspace _ -> "Continue:handle_workspace_key"
  | Target_document _ -> "Continue:handle_document_input"
  | Target_shared_key _ -> "Continue:handle_shared_app_keymap_action"
  | Target_conversation _ -> "Continue:conversation"

(* Vim insert-escape recovery: a held Alt motion is one
   physical key; both strokes are restored (Escape through
   chord routing, then the key without Alt) unless an owned
   screen jump target claims it or a view transition
   consumes it. *)
let recover_vim_insert_escape ~should_recover ~owned_screen
    ~jump_target ~transition_consumed =
  if not should_recover || (owned_screen && jump_target) then
    `Keep
  else if transition_consumed then `Consumed
  else `Restore_both_strokes_without_alt

(* Sidebar input is skipped for composer paste; passive
   focus toggles the side conversation, reporting errors
   inline, and replays the press only when the displayed
   thread is the focused one. *)
let sidebar_input_runs ~composer_paste = not composer_paste

let passive_focus_outcome ~toggle_error ~displayed_matches =
  match toggle_error with
  | Some err -> `Error_message err
  | None when displayed_matches -> `Replay_press_after_replay
  | None -> `Continue

(* Model welcome routes against the last presented frame,
   before transcript input can redraw it, for key/mouse. *)
let try_model_welcome_runs = function
  | "Key" | "Mouse" -> true
  | _ -> false

(* After a dispatched key: sync the shortcut guide mode,
   cancel cloud inventory refresh when the overview closed,
   and report dot draft edits against the previous text. *)
let after_dispatch_key ~overview_was_open ~overview_still_open
    ~dot_draft =
  [ "handle_key_event"; "sync_shortcut_guide_keyboard_mode" ]
  @ (if overview_was_open && not overview_still_open then
       [ "cancel_cloud_inventory_refresh" ]
     else [])
  @ (match dot_draft with
     | Some _ -> [ "dot_draft_edited" ]
     | None -> [])

(* ---- app_server_session/launch_overrides.rs ---- *)

(* Only session flags and a named user profile are launch
   sources; other layers may shadow but never supply
   request defaults. *)
let is_launch_source = function
  | "SessionFlags" -> true
  | "User(profile=Some)" -> true
  | _ -> false

type launch_overrides = {
  lo_service_tier : string option option;
  lo_model : string option;
  lo_effort : string option;
  lo_overrides : (string * string) list;
}

let launch_override_keys =
  [ "allow_login_shell"; "default_permissions"; "features";
    "network"; "permissions"; "personality";
    "sandbox_workspace_write"; "shell_environment_policy";
    "suppress_unstable_features_warning" ]

let set_override key value overrides =
  (key, value) :: List.remove_assoc key overrides

(* capture: session-flag layers merge low-to-high, only the
   allow-listed keys survive; winning launch choices add
   model_reasoning_summary/verbosity and the nested
   concurrent_reasoning_summaries feature; bypass_hook_trust
   is inserted when requested. *)
let capture_overrides ~session_entries ~launch_keys
    ~effective ~bypass_hook_trust =
  let base =
    List.filter
      (fun (key, _) -> List.mem key launch_override_keys)
      session_entries
  in
  let with_launch =
    List.fold_left
      (fun acc key ->
        if List.mem key launch_keys then
          match List.assoc_opt key effective with
          | Some value -> set_override key value acc
          | None -> acc
        else acc)
      base
      [ "model_reasoning_summary"; "model_verbosity" ]
  in
  let with_feature =
    if List.mem "features.concurrent_reasoning_summaries" launch_keys
    then
      match
        List.assoc_opt "features.concurrent_reasoning_summaries"
          effective
      with
      | Some value ->
          let features =
            match List.assoc_opt "features" with_launch with
            | Some existing -> existing
            | None -> "{}"
          in
          set_override "features"
            (features ^ ";concurrent_reasoning_summaries=" ^ value)
            with_launch
      | None -> with_launch
    else with_launch
  in
  if bypass_hook_trust then
    set_override "bypass_hook_trust" "true" with_feature
  else with_feature

(* disable_goals: only fresh threads opt out.  An existing
   features table gains goals=false in place; otherwise the
   dotted key avoids replacing server feature overrides. *)
let disable_goals overrides =
  if List.mem_assoc "features" overrides then
    set_override "features"
      (List.assoc "features" overrides ^ ";goals=false")
      overrides
  else set_override "features.goals" "false" overrides

(* into_request: effort serializes as model_reasoning_effort;
   an empty map is no request overrides at all. *)
let into_request launch =
  let overrides =
    match launch.lo_effort with
    | Some effort ->
        set_override "model_reasoning_effort" effort
          launch.lo_overrides
    | None -> launch.lo_overrides
  in
  if overrides = [] then None else Some overrides

(* for_launch: selector permission flags replace the
   normalized default_permissions; a non-server sandbox
   drops default_permissions and sandbox_mode; a deliberate
   approvals reviewer drops the captured one; a config
   approval policy extends last. *)
let for_launch_overrides ~captured ~permission_flags
    ~sandbox_is_server ~reviewer_is_invocation_none
    ~approval_policy =
  let without_default =
    List.remove_assoc "default_permissions" captured
  in
  let with_flags =
    List.fold_left
      (fun acc (k, v) -> set_override k v acc)
      without_default permission_flags
  in
  let with_sandbox =
    if sandbox_is_server then with_flags
    else
      with_flags
      |> List.remove_assoc "default_permissions"
      |> List.remove_assoc "sandbox_mode"
  in
  let with_reviewer =
    if reviewer_is_invocation_none then with_sandbox
    else List.remove_assoc "approvals_reviewer" with_sandbox
  in
  List.fold_left
    (fun acc (k, v) -> set_override k v acc)
    with_reviewer approval_policy

(* for_session: service tier is always Some-wrapped; model
   is client-owned only when the mode says so; effort is
   serialized independently of both. *)
let for_session_choices ~service_tier ~settings_owner_client
    ~model ~effort =
  ( Option.map (fun tier -> Some tier) service_tier,
    (if settings_owner_client then model else None),
    effort )

(* launch_tier: the winning layer must itself be a launch
   source, and the value is normalized. *)
let launch_tier ~winning_is_launch ~value ~normalize =
  if winning_is_launch then Option.map normalize value else None

(* ---- assistant_directives.rs ---- *)

type assistant_directive = {
  ad_name : string;
  ad_label : string option;
  ad_attributes : (string * string) list;
  ad_raw : string;
}

(* Git receipts preserve backslashes; review comments allow
   escaped quote delimiters. *)
type quote_escaping = Literal | Backslash

let is_name_byte c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_' || c = '-'

(* spend_scan_budget charges inspected bytes; a scan may
   finish its current token before exhausting the budget,
   subsequent attempts return immediately. *)
let spend_scan_budget remaining scanned =
  if scanned <= !remaining then begin
    remaining := !remaining - scanned;
    true
  end
  else begin
    remaining := 0;
    false
  end

let trim_attribute_space source remaining =
  let len = String.length source in
  let rec skip i =
    if i < len && (source.[i] = ' ' || source.[i] = '\t') then
      skip (i + 1)
    else i
  in
  let start = skip 0 in
  if spend_scan_budget remaining (start + 1) then
    Some (String.sub source start (len - start))
  else None

let replace_all ~pattern ~with_ text =
  let plen = String.length pattern in
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i + plen <= String.length text
       && String.sub text i plen = pattern
    then begin
      Buffer.add_string buf with_;
      go (i + plen)
    end
    else if i < String.length text then begin
      Buffer.add_char buf text.[i];
      go (i + 1)
    end
  in
  go 0;
  Buffer.contents buf

(* Label scan for codex-followup: nested brackets, backslash
   escapes and matched backtick runs; an unmatched backtick
   run replays as literal Markdown.  Returns label and the
   suffix after the closing bracket. *)
let scan_label source remaining =
  let len = String.length source in
  let rec go i depth code_ticks =
    if i >= len then None
    else
      let c = source.[i] in
      if not (spend_scan_budget remaining 1) then None
      else if c = '\n' || c = '\r' then
        if code_ticks > 0 then go i depth 0 else None
      else if c = '`' then
        let rec ticks j n =
          if j < len && source.[j] = '`' then ticks (j + 1) (n + 1)
          else (j, n)
        in
        let next, n = ticks i 0 in
        if code_ticks = 0 then go next depth n
        else if code_ticks = n then go next depth 0
        else go next depth code_ticks
      else if code_ticks > 0 then go (i + 1) depth code_ticks
      else if c = '\\' then
        if i + 1 >= len || source.[i + 1] = '\n'
           || source.[i + 1] = '\r'
        then None
        else go (i + 2) depth 0
      else if c = '[' then go (i + 1) (depth + 1) 0
      else if c = ']' then
        if depth = 1 then
          Some
            ( String.sub source 0 i,
              String.sub source (i + 1) (len - i - 1) )
        else go (i + 1) (depth - 1) 0
      else go (i + 1) depth 0
  in
  go 0 1 0

let parse_assistant_directive_with_budget source escaping remaining =
  let len = String.length source in
  if not (spend_scan_budget remaining 1) then None
  else
    let rec colons i =
      if i < len && source.[i] = ':' then colons (i + 1) else i
    in
    let marker = colons 0 in
    if not (spend_scan_budget remaining marker) then None
    else if marker < 1 || marker > 3 then None
    else
      let rest = String.sub source marker (len - marker) in
      let rlen = String.length rest in
      let rec name_len i =
        if i < rlen && is_name_byte rest.[i] then name_len (i + 1)
        else i
      in
      let nlen = name_len 0 in
      if not (spend_scan_budget remaining (nlen + 1)) then None
      else
        let name = String.sub rest 0 nlen in
        let suffix = String.sub rest nlen (rlen - nlen) in
        let labelled =
          if String.length suffix > 0 && suffix.[0] = '[' then
            if name <> "codex-followup" then None
            else
              match
                scan_label
                  (String.sub suffix 1 (String.length suffix - 1))
                  remaining
              with
              | Some (label, after) -> Some (Some label, after)
              | None -> None
          else Some (None, suffix)
        in
        match labelled with
        | None -> None
        | Some (label, suffix) ->
            if String.length suffix = 0 || suffix.[0] <> '{' then
              None
            else if nlen = 0
                    || not
                         ((name.[0] >= 'a' && name.[0] <= 'z')
                          || (name.[0] >= 'A' && name.[0] <= 'Z'))
            then None
            else
              let rec attributes rest acc =
                match trim_attribute_space rest remaining with
                | None -> None
                | Some rest ->
                    if String.length rest > 0 && rest.[0] = '}' then
                      let consumed =
                        len
                        - (String.length rest - 1)
                      in
                      Some
                        { ad_name = name;
                          ad_label = label;
                          ad_attributes = List.rev acc;
                          ad_raw = String.sub source 0 consumed }
                    else
                      let rlen = String.length rest in
                      let rec key_len i =
                        if i < rlen && is_name_byte rest.[i] then
                          key_len (i + 1)
                        else i
                      in
                      let klen = key_len 0 in
                      if not
                           (spend_scan_budget remaining (klen + 1))
                      then None
                      else
                        let key = String.sub rest 0 klen in
                        (* Malformed and duplicate keys reject
                           before scanning a long value. *)
                        if key = "" || List.mem_assoc key acc then
                          None
                        else
                          let after_key =
                            String.sub rest klen (rlen - klen)
                          in
                          match
                            trim_attribute_space after_key remaining
                          with
                          | Some s
                            when String.length s > 0 && s.[0] = '=' ->
                              let value_src =
                                String.sub s 1 (String.length s - 1)
                              in
                              (match
                                 trim_attribute_space value_src
                                   remaining
                               with
                               | None -> None
                               | Some v -> parse_value v key acc)
                          | _ -> None
              and parse_value v key acc =
                if String.length v > 0
                   && (v.[0] = '"' || v.[0] = '\'')
                then
                  let delimiter = v.[0] in
                  let quoted =
                    String.sub v 1 (String.length v - 1)
                  in
                  let qlen = String.length quoted in
                  let rec scan i =
                    if i >= qlen then None
                    else if not (spend_scan_budget remaining 1)
                    then None
                    else if quoted.[i] = delimiter then Some i
                    else if quoted.[i] = '\n' || quoted.[i] = '\r'
                    then None
                    else if quoted.[i] = '\\'
                            && escaping = Backslash
                            && i + 1 < qlen
                            && quoted.[i + 1] = delimiter
                    then
                      if spend_scan_budget remaining 1 then
                        scan (i + 2)
                      else None
                    else scan (i + 1)
                  in
                  match scan 0 with
                  | None -> None
                  | Some end_ ->
                      let raw_value = String.sub quoted 0 end_ in
                      let value =
                        if escaping = Backslash then
                          replace_all
                            ~pattern:
                              ("\\" ^ String.make 1 delimiter)
                            ~with_:(String.make 1 delimiter)
                            raw_value
                        else raw_value
                      in
                      attributes
                        (String.sub quoted (end_ + 1)
                           (qlen - end_ - 1))
                        ((key, value) :: acc)
                else
                  (* Unquoted values end at whitespace or }. *)
                  let vlen = String.length v in
                  let rec find_end i =
                    if i >= vlen then i
                    else if List.mem v.[i]
                              [ ' '; '\t'; '}'; '\n'; '\r' ]
                    then i
                    else find_end (i + 1)
                  in
                  let end_ = find_end 0 in
                  if not (spend_scan_budget remaining (end_ + 1))
                  then None
                  else if end_ = 0 then None
                  else
                    attributes
                      (String.sub v end_ (vlen - end_))
                      ((key, String.sub v 0 end_) :: acc)
              in
              attributes
                (String.sub suffix 1 (String.length suffix - 1))
                []

let parse_assistant_directive source escaping =
  parse_assistant_directive_with_budget source escaping
    (ref max_int)

(* ---- bottom_pane/custom_prompt_view.rs ---- *)

type prompt_submitted = string -> unit

type pending_text_suggestion = {
  pts_request_id : string;
  pts_applied_label : string;
}

type custom_prompt = {
  cp_title : string;
  cp_placeholder : string;
  cp_context_label : string option;
  cp_submit_label : string;
  cp_preserve_whitespace : bool;
  cp_dismiss_after_child_accept : bool;
  cp_text : string;
  cp_completion : string option;
  cp_pending_suggestion : pending_text_suggestion option;
  cp_user_edited : bool;
}

let custom_prompt_new ~title ~placeholder ~initial_text
    ~context_label =
  { cp_title = title;
    cp_placeholder = placeholder;
    cp_context_label = context_label;
    cp_submit_label = "submit";
    cp_preserve_whitespace = false;
    cp_dismiss_after_child_accept = false;
    cp_text = initial_text;
    cp_completion = None;
    cp_pending_suggestion = None;
    cp_user_edited = false }

(* with_child_flow keeps the prompt open while its
   submission opens a child view. *)
let with_child_flow prompt submit_label =
  { prompt with
    cp_submit_label = submit_label;
    cp_dismiss_after_child_accept = true }

let dismiss_after_child_accept prompt =
  prompt.cp_dismiss_after_child_accept

(* enable_vim_in_insert_mode: same editor/Vim bindings as
   the main composer, ready for immediate input. *)
let enable_vim_in_insert_mode_plan =
  [ "set_vim_enabled(true)"; "enter_vim_insert_mode" ]

(* with_text_suggestion opts into one correlated background
   suggestion; the loading label shows until it resolves. *)
let with_text_suggestion prompt ~request_id ~loading_label
    ~applied_label =
  { prompt with
    cp_context_label = Some loading_label;
    cp_pending_suggestion =
      Some
        { pts_request_id = request_id;
          pts_applied_label = applied_label } }

(* apply_text_suggestion: completed prompts and mismatched
   request ids reject; a match always clears the loading
   label, and applies only when the user has not edited. *)
let apply_text_suggestion prompt ~request_id ~suggestion =
  if prompt.cp_completion <> None then (prompt, false)
  else
    match prompt.cp_pending_suggestion with
    | Some pending when pending.pts_request_id = request_id ->
        let cleared =
          { prompt with
            cp_pending_suggestion = None;
            cp_context_label = None }
        in
        (match suggestion with
         | Some text when not prompt.cp_user_edited ->
             ( { cleared with
                 cp_text = text;
                 cp_context_label = Some pending.pts_applied_label },
               true )
         | _ -> (cleared, true))
    | _ -> (prompt, false)

(* Submit gate from handle_key_event_at: plain Enter only,
   non-blank after trim, whitespace preserved only when
   opted in, completion Accepted unless child flow. *)
let custom_prompt_submit prompt =
  let trimmed =
    let text = prompt.cp_text in
    let len = String.length text in
    let rec first i =
      if i < len
         && List.mem text.[i] [ ' '; '\t'; '\n'; '\r' ]
      then first (i + 1)
      else i
    in
    let rec last i =
      if i > 0
         && List.mem text.[i - 1] [ ' '; '\t'; '\n'; '\r' ]
      then last (i - 1)
      else i
    in
    let a = first 0 and b = last len in
    if b <= a then "" else String.sub text a (b - a)
  in
  if trimmed = "" then None
  else
    Some
      ( (if prompt.cp_preserve_whitespace then prompt.cp_text
         else trimmed),
        if prompt.cp_dismiss_after_child_accept then None
        else Some "Accepted" )

(* ---- bottom_pane/custom_prompt_view/picker.rs ---- *)

type rect = { rx : int; ry : int; rw : int; rh : int }

type prompt_areas = {
  pa_panel : rect;
  pa_header : rect;
  pa_input : rect;
  pa_footer : rect;
}

let saturating_sub a b = max 0 (a - b)

(* picker_header: bold title, accent context line when set,
   wrapped without trimming. *)
let picker_header_lines prompt =
  prompt.cp_title
  :: (match prompt.cp_context_label with
      | Some context -> [ context ]
      | None -> [])

(* picker_desired_height: content width reserves 4 columns;
   textarea height clamps to 1..=8; 4 rows of chrome. *)
let picker_desired_height ~width ~header_height ~textarea_height =
  let _content_width = saturating_sub width 4 in
  header_height + max 1 (min 8 textarea_height) + 4

(* picker_areas: panel drops the footer row; top gap needs
   height >= 4; header is capped leaving one row; the
   input gap needs remaining >= 3 and is reserved twice. *)
let picker_areas ~area ~header_desired =
  let panel = { area with rh = saturating_sub area.rh 1 } in
  let width = saturating_sub area.rw 4 in
  let top_gap = if panel.rh >= 4 then 1 else 0 in
  let header_height =
    min header_desired
      (saturating_sub panel.rh (top_gap + 1))
  in
  let remaining =
    saturating_sub panel.rh (top_gap + header_height)
  in
  let gap = if remaining >= 3 then 1 else 0 in
  let header =
    { rx = area.rx + 2;
      ry = area.ry + top_gap;
      rw = width;
      rh = header_height }
  in
  { pa_panel = panel;
    pa_header = header;
    pa_input =
      { header with
        ry = header.ry + header.rh + gap;
        rh = saturating_sub remaining (gap * 2) };
    pa_footer =
      { header with
        ry = panel.ry + panel.rh;
        rh = (if area.rh > 0 then 1 else 0) } }

(* render_picker: clear, user-message panel, header, input
   with dim placeholder and accent prompt glyph, footer
   hint with Esc label by Vim mode, right-aligned Vim mode
   only when the hint still fits. *)
let render_picker_plan ~input_empty ~prefer_esc
    ~submit_label ~vim_mode_fits =
  [ "Clear"; "Block(user_message_style)"; "picker_header" ]
  @ (if input_empty then [ "textarea"; "placeholder(dim)" ]
     else [ "textarea" ])
  @ [ "prompt_glyph";
      Printf.sprintf "Enter %s · Esc%s" submit_label
        (if prefer_esc then " normal mode" else " back") ]
  @ (if vim_mode_fits then [ "render_context_right(vim_mode)" ]
     else [])

(* picker_cursor_pos shares the input rectangle with
   rendering; empty input has no cursor. *)
let picker_cursor_pos ~area ~header_desired ~textarea_cursor =
  let areas = picker_areas ~area ~header_desired in
  if areas.pa_input.rw = 0 || areas.pa_input.rh = 0 then None
  else textarea_cursor areas.pa_input
