(* Safety-buffering status and retry confirmation.
   Upstream: codex-rs/tui/src/chatwidget/safety_buffering.rs
   at 52baeae, whole body (20 declarations): prompt view id,
   learn-more URL, header/message/footer wording,
   SafetyBufferingHeader renderable, ActiveSafetyBuffering,
   SafetyBufferingState and every ChatWidget method.
   Host effects (bottom-pane dismiss/show, status header,
   finalize, user-message display) are returned as an
   ordered effect list instead of mutating the widget;
   guard order and state transitions are upstream's.
   ococ overlap: lib/tui_dialog.ml selection-view shape;
   wording and retry gating are codex-surface, new here. *)

open Codex_style

let safety_buffering_prompt_view_id = "safety-buffering-prompt"
let safety_buffering_learn_more_url =
  "https://help.openai.com/en/articles/20001326"
let safety_buffering_header_text =
  "Giving this request a little extra thought"
let safety_buffering_message_with_retry =
  "If you'd rather not wait, retry with a faster model. It may be less capable of handling complex requests."
let safety_buffering_footer =
  "No action is required. Codex will keep waiting, and this menu will close when the response is ready."

(* SafetyBufferingHeader(Vec<Line>): word-wrapped paragraph. *)
type safety_buffering_header = line list

let safety_buffering_header_render header ~width =
  List.concat_map
    (fun l ->
      Codex_text.wrap_text (Codex_text.wrap_options width)
        (line_text l)
      |> List.map plain_line)
    header

let safety_buffering_header_desired_height header ~width =
  List.length (safety_buffering_header_render header ~width)

type active_safety_buffering = {
  turn_id : string;
  last_prompt_had_retry : bool;
  mutable agent_message_started : bool;
}

(* [turn] is the submitted AppCommand, [prompt] the
   UserMessage, both opaque payloads carried verbatim. *)
type ('turn, 'prompt) safety_buffering_state = {
  mutable submitted_turn : (string * 'turn) option;
  mutable active : active_safety_buffering option;
  mutable safety_buffering_prompt : 'prompt option;
}

let safety_buffering_state_default () =
  { submitted_turn = None; active = None;
    safety_buffering_prompt = None }

type ('turn, 'prompt, 'display) effect =
  | Dismiss_view of string
  | Restore_reasoning_status_header
  | Ensure_status_indicator
  | Set_status of {
      header : string;
      details : string option;
      preserve_capitalization : bool;
      details_max_lines : int;
    }
  | Show_buffering_prompt of {
      view_id : string;
      header : safety_buffering_header;
      footer_note : line;
      items : ('turn, 'prompt) prompt_item list;
    }
  | Show_retry_confirmation of {
      view_id : string;
      header : safety_buffering_header;
      items : ('turn, 'prompt) prompt_item list;
    }
  | Finalize_turn
  | On_user_message_display of 'display

and ('turn, 'prompt) prompt_item = {
  name : string;
  action : ('turn, 'prompt) prompt_action option;
  dismiss_on_select : bool;
  require_explicit_confirmation : bool;
}

and ('turn, 'prompt) prompt_action =
  | Confirm_safety_buffered_retry of {
      thread_id : string;
      turn_id : string;
      model : string;
      turn : 'turn;
      prompt : 'prompt;
    }
  | Retry_safety_buffered_turn of {
      thread_id : string;
      turn_id : string;
      model : string;
      turn : 'turn;
      prompt : 'prompt;
    }
  | Open_url_in_browser of string

(* Host facts the ChatWidget methods read. *)
type host = {
  agent_turn_running : bool;
  last_turn_id : string option;
  safety_recourse_present : bool;
  side_conversation_active : bool;
  thread_id : string option;
  daybreak_enabled : bool;
  daybreak_account_eligible : bool;
  catalog_requires_daybreak : string -> bool;
  model_display_name : string -> string option;
}

type replay_kind = Resume_initial_messages | Other_replay

type notification = {
  turn_id : string;
  show_buffering_ui : bool;
  faster_model : string option;
}

let record_safety_buffering_turn state ~turn_id turn =
  state.submitted_turn <- Some (turn_id, turn)

let reset_safety_buffering_for_turn_start state =
  state.active <- None;
  [ Dismiss_view safety_buffering_prompt_view_id ]

let clear_safety_buffering state =
  state.submitted_turn <- None;
  state.active <- None;
  [ Dismiss_view safety_buffering_prompt_view_id ]

let mark_safety_buffering_agent_message_started state =
  match state.active with
  | Some active when not active.agent_message_started ->
      active.agent_message_started <- true;
      [ Dismiss_view safety_buffering_prompt_view_id;
        Restore_reasoning_status_header ]
  | _ -> []

let safety_buffering_is_waiting state =
  match state.active with
  | Some active -> not active.agent_message_started
  | None -> false

(* A faster-model retry is not consent to turn on Daybreak. *)
let can_retry_with_model host model =
  (not (host.catalog_requires_daybreak model))
  || (host.daybreak_enabled && host.daybreak_account_eligible)

let can_retry_safety_buffered_turn host state turn_id =
  host.agent_turn_running
  &&
  match state.active with
  | Some active ->
      active.turn_id = turn_id && not active.agent_message_started
  | None -> false

(* Returns (last_rendered_user_message_display cleared,
   user_turn_pending_start, effects). *)
let prepare_safety_buffered_retry_submission state prompt =
  state.safety_buffering_prompt <- Some prompt;
  (true, true, [ Finalize_turn ])

let commit_safety_buffered_retry_submission ~client_id display =
  (Some client_id, [ On_user_message_display display ])

let cancel_safety_buffered_retry_submission state =
  (false, clear_safety_buffering state)

let on_model_safety_buffering_updated host state notification
    replay_kind =
  let turn_id = notification.turn_id in
  let active_for_turn =
    match state.active with
    | Some active when active.turn_id = turn_id -> Some active
    | _ -> None
  in
  if
    replay_kind = Some Resume_initial_messages
    || not host.agent_turn_running || host.safety_recourse_present
    || host.last_turn_id <> Some turn_id
    ||
    (match active_for_turn with
     | Some active -> active.agent_message_started
     | None -> false)
  then []
  else if not notification.show_buffering_ui then
    match active_for_turn with
    | Some _ ->
        state.active <- None;
        [ Dismiss_view safety_buffering_prompt_view_id;
          Restore_reasoning_status_header ]
    | None -> []
  else
    let faster_model =
      match notification.faster_model with
      | Some model when can_retry_with_model host model ->
          Some model
      | _ -> None
    in
    let retry_turn =
      if host.side_conversation_active then None
      else
        match state.submitted_turn with
        | Some (submitted_turn_id, turn)
          when replay_kind = None && submitted_turn_id = turn_id ->
            Some turn
        | _ -> None
    in
    let retry_prompt = state.safety_buffering_prompt in
    let can_offer_retry =
      faster_model <> None && retry_turn <> None
      && retry_prompt <> None && host.thread_id <> None
    in
    let should_show_prompt =
      match active_for_turn with
      | None -> true
      | Some active ->
          active.last_prompt_had_retry <> can_offer_retry
    in
    state.active <-
      Some
        { turn_id; last_prompt_had_retry = can_offer_retry;
          agent_message_started = false };
    let status_details =
      if can_offer_retry then
        safety_buffering_header_text ^ " "
        ^ safety_buffering_message_with_retry
      else safety_buffering_header_text
    in
    let status_effects =
      [ Ensure_status_indicator;
        Set_status
          { header = "Working"; details = Some status_details;
            preserve_capitalization = true; details_max_lines = 6 } ]
    in
    if not should_show_prompt then status_effects
    else
      let header =
        [ [ span ~style:(bold default_style)
              safety_buffering_header_text ] ]
        @
        if can_offer_retry then
          [ [ span ~style:(dim default_style)
                safety_buffering_message_with_retry ] ]
        else []
      in
      let retry_items =
        match (faster_model, retry_turn, retry_prompt, host.thread_id)
        with
        | Some model, Some turn, Some prompt, Some thread_id ->
            [ { name = "Retry with a faster model";
                action =
                  Some
                    (Confirm_safety_buffered_retry
                       { thread_id; turn_id; model; turn; prompt });
                dismiss_on_select = true;
                require_explicit_confirmation = false } ]
        | _ -> []
      in
      let items =
        retry_items
        @ [ { name = "Dismiss and keep waiting"; action = None;
              dismiss_on_select = true;
              require_explicit_confirmation = false };
            { name = "Learn more";
              action =
                Some
                  (Open_url_in_browser
                     safety_buffering_learn_more_url);
              dismiss_on_select = false;
              require_explicit_confirmation = false } ]
      in
      status_effects
      @ [ Dismiss_view safety_buffering_prompt_view_id;
          Show_buffering_prompt
            { view_id = safety_buffering_prompt_view_id; header;
              footer_note =
                [ span ~style:(dim default_style)
                    safety_buffering_footer ];
              items } ]

let confirm_safety_buffered_retry host state ~thread_id ~turn_id
    ~model ~turn ~prompt =
  if
    host.thread_id <> Some thread_id
    || not (can_retry_safety_buffered_turn host state turn_id)
    || not (can_retry_with_model host model)
  then []
  else
    let model_name =
      match host.model_display_name model with
      | Some name -> name
      | None -> model
    in
    let header =
      [ [ span ~style:(bold default_style)
            "Stop this attempt and retry?" ];
        [];
        [ span ~style:(dim default_style)
            "This will stop the current attempt and retry in a new thread. Any file changes or other actions already taken will remain." ];
        [];
        [ span ~style:(dim default_style)
            (Printf.sprintf
               "Your message will be sent again using %s, which may be less capable on complex tasks."
               model_name) ] ]
    in
    let items =
      [ { name = "Keep waiting"; action = None;
          dismiss_on_select = true;
          require_explicit_confirmation = false };
        { name = "Stop and retry";
          action =
            Some
              (Retry_safety_buffered_turn
                 { thread_id; turn_id; model; turn; prompt });
          dismiss_on_select = true;
          require_explicit_confirmation = true } ]
    in
    [ Dismiss_view safety_buffering_prompt_view_id;
      Show_retry_confirmation
        { view_id = safety_buffering_prompt_view_id; header; items } ]
