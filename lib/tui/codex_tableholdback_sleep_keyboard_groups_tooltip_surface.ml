(* Streaming table holdback, system sleep, keyboard modes,
   terminal identity, computer/exploration transcript
   groups, app tooltips and background image loading.
   Upstream: streaming/table_holdback.rs (3 residual
   declarations), system_sleep.rs (3),
   terminal_capabilities/keyboard_modes.rs (3),
   terminal_capabilities/terminal_identity.rs (3),
   thread_transcript/computer_groups.rs (4),
   thread_transcript/exploration_groups.rs (3), tooltips.rs
   (4) and transcript_image/background.rs (3) non-test
   bodies at 52baeae.  Host effects are explicit plans;
   constants follow upstream.  ococ overlap:
   tui_notty/tui_message shapes registered only. *)

(* Upstream declarations transcribed: TableHoldbackState,
   PreviousLineState, TableHoldbackScanner,
   SystemSleepSender, SleepState, SystemSleepMonitor,
   ResetKeyboardEnhancementFlags, EnableModifyOtherKeys,
   DisableModifyOtherKeys, requires_inline_screen,
   inline_screen_for, device_attributes,
   older_computer_group, adjacent_items (computer and
   exploration), adjacent_activity_items, completed_group
   (computer and exploration), older_exploration_group,
   WINDOWS_APP_TOOLTIP, MACOS_APP_TOOLTIP, LINUX_APP_TOOLTIP,
   AnnouncementTips, ImageLoader, is_loading,
   recently_denied *)

(* ---- streaming/table_holdback.rs ---- *)

type table_holdback_state =
  | No_table
  | Pending_header of int
  | Confirmed of int

type previous_line_state = {
  pls_source_start : int;
  pls_fence_kind : string;
  pls_is_header : bool;
}

type table_holdback_scanner = {
  ths_source_offset : int;
  ths_fence_tracker : string;
  ths_previous_line : previous_line_state option;
  ths_pending_header_start : int option;
  ths_confirmed_table_start : int option;
  ths_in_table : bool;
}

(* ---- system_sleep.rs ---- *)

type sleep_state = {
  ss_sender : string;
  ss_first : int option;
  ss_started : int option;
}

type system_sleep_sender = {
  sss_state : sleep_state;
  sss_linux : string option;
}

type system_sleep_monitor = System_sleep_monitor

(* ---- terminal_capabilities/keyboard_modes.rs ---- *)

type reset_keyboard_enhancement_flags =
  Reset_keyboard_enhancement_flags

let reset_keyboard_enhancement_ansi = "\027[<u"
let reset_keyboard_enhancement_windows_error =
  "keyboard enhancement reset is not implemented for the \
   legacy Windows API"

type enable_modify_other_keys = Enable_modify_other_keys
let enable_modify_other_keys_ansi = "\027[>4;2m"
let enable_modify_other_keys_windows_error =
  "modifyOtherKeys enable is not implemented for the legacy \
   Windows API"

type disable_modify_other_keys = Disable_modify_other_keys
let disable_modify_other_keys_ansi = "\027[>4;0m"
let disable_modify_other_keys_windows_error =
  "modifyOtherKeys reset is not implemented for the legacy \
   Windows API"

(* ---- terminal_capabilities/terminal_identity.rs ---- *)

let requires_inline_screen_plan = `Read_display_env

(* Terminal.app (1;2 / 1;95;0) always inline; VTE 0.76
   (61;1;21;22 / 61;7600;1) inline unless DISPLAY is a
   loopback X11 forward with a numeric display. *)
let inline_screen_for_plan ~primary ~secondary ~display =
  match (primary, secondary) with
  | Some "1;2", Some "1;95;0" -> Some true
  | Some "61;1;21;22", Some "61;7600;1" ->
      let loopback =
        match display with
        | None -> false
        | Some value ->
            (match String.rindex_opt value ':' with
             | None -> false
             | Some i ->
                 let host = String.sub value 0 i in
                 let number =
                   String.sub value (i + 1)
                     (String.length value - i - 1)
                 in
                 List.mem host
                   [ "localhost"; "127.0.0.1"; "[::1]"; "::1" ]
                 && number <> ""
                 && number.[0] >= '0' && number.[0] <= '9')
      in
      Some (not loopback)
  | Some _, Some _ -> Some false
  | _ -> None

(* Device attributes scan ESC sequences outside bracketed
   paste; the payload ends at a final byte within 64 bytes
   and must end in 'c'. *)
let device_attributes_plan ~inside_paste ~prefix_matches
    ~final_is_c ~within_64 =
  (not inside_paste) && prefix_matches && final_is_c
  && within_64

let paste_start_sequence = "[200~"
let paste_end_sequence = "[201~"

(* ---- thread_transcript/computer_groups.rs ---- *)

(* The older group rebuilds from its own non-reasoning
   items and keeps its details. *)
let older_computer_group_plan ~is_computer_cell ~adjacent
    ~completed =
  is_computer_cell && adjacent && completed

let computer_adjacent_items_plan older newer = older @ newer

(* Ids must appear adjacently in one turn, reasoning items
   skipped; any other mismatch fails. *)
let adjacent_activity_items_plan ids items =
  let rec go ids items =
    match (ids, items) with
    | [], _ -> true
    | _, [] -> false
    | id :: rest, (item_id, is_reasoning) :: tail ->
        if item_id = id then go rest tail
        else if is_reasoning then go ids tail
        else false
  in
  ids <> [] && go ids items

(* Every non-reasoning item must be a computer-activity
   call; an empty group is none. *)
let computer_completed_group_plan items =
  items <> []
  && List.for_all
       (fun (is_reasoning, is_computer) ->
         is_reasoning || is_computer)
       items
  && List.exists (fun (is_reasoning, _) -> not is_reasoning)
       items

(* ---- thread_transcript/exploration_groups.rs ---- *)

let older_exploration_group_plan = older_computer_group_plan

(* Exploration adjacency also requires both cells exploring
   and the older not flushing. *)
let exploration_adjacent_items_plan ~older_exploring
    ~older_flush ~newer_exploring =
  older_exploring && not older_flush && newer_exploring

let exploration_completed_group_plan = computer_completed_group_plan

(* ---- tooltips.rs ---- *)

let windows_app_tooltip =
  "Use the **desktop app**. Install it from \
   https://chatgpt.com/codex?app-landing-page=true and run \
   `codex app`."

let macos_app_tooltip =
  "Use the **desktop app**. Run `codex app` to open it. It \
   installs automatically if needed."

let linux_app_tooltip =
  "Use the **desktop app**. Install it from \
   https://learn.chatgpt.com/docs/linux/linux-app and run \
   `chatgpt`."

type announcement_tips = string list

(* ---- transcript_image/background.rs ---- *)

type 'a image_loader = {
  il_pending : bool;
  il_denied_at : int option;
}

let image_is_loading loader = loader.il_pending

let image_recently_denied ~denied_elapsed_secs =
  match denied_elapsed_secs with
  | Some elapsed -> elapsed < 5
  | None -> false
