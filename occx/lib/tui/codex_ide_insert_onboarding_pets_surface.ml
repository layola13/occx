(* IDE prompt context rendering, history insertion into
   scrollback, GCP and trust onboarding, and the pets
   picker surface.  Upstream: ide_context/prompt.rs (6
   residual declarations), insert_history.rs (6),
   onboarding/gcp.rs (6), onboarding/trust_directory.rs
   (6) and pets/picker.rs (6) non-test bodies at 52baeae.
   Host terminal/filesystem effects are explicit plans;
   constants, wording and guard order follow upstream.
   ococ overlap: tui_dialog/mini shapes registered only;
   no replacement. *)

(* Upstream declarations transcribed: MAX_ACTIVE_SELECTION_CHARS,
   MAX_OPEN_TABS, MAX_OPEN_TABS_CHARS,
   apply_ide_context_to_user_input, has_prompt_context,
   render_prompt_context, InsertHistoryMode,
   insert_history_lines, insert_history_lines_with_wrap_policy,
   insert_history_lines_with_mode_and_wrap_policy,
   SetScrollRegion, ResetScrollRegion, GcpState, GcpView,
   is_text_entry_active, is_configuring, active_input_mut,
   handle_gcp_key_event, TrustDirectoryWidget,
   TrustCancelAction, TrustDirectorySelection,
   get_step_state, handle_trust, handle_quit,
   PET_PICKER_VIEW_ID, PET_PICKER_PREVIEW_WIDTH,
   PetPickerEntry, build_pet_picker_params,
   available_pet_entries, custom_pet_entries *)

(* ---- ide_context/prompt.rs ---- *)

let max_active_selection_chars = 40_000
let max_open_tabs = 100
let max_open_tabs_chars = 20_000

type ide_selection_range = {
  isr_start_line : int;
  isr_start_character : int;
  isr_end_line : int;
  isr_end_character : int;
}

type ide_context = {
  ic_active_path : string option;
  ic_selections : ide_selection_range list;
  ic_selection_content : string;
  ic_open_tabs : (string * string) list;
}

(* render_prompt_context sections in order: active file,
   selection ranges (only when content is empty or ranges
   are multiple; empty ranges drop; 1-based positions),
   selection content truncated at 40,000 chars, open tabs
   capped at 100 lines / 20,000 chars with an omission
   note.  No section, no context. *)
let render_prompt_context context =
  let buf = Buffer.create 256 in
  (match context.ic_active_path with
   | Some path ->
       Buffer.add_string buf
         (Printf.sprintf "\n## Active file: %s\n" path)
   | None -> ());
  let selected =
    List.filter
      (fun range ->
        (range.isr_start_line, range.isr_start_character)
        <> (range.isr_end_line, range.isr_end_character))
      context.ic_selections
  in
  (match context.ic_active_path with
   | Some path
     when selected <> []
          && (context.ic_selection_content = ""
              || List.length selected > 1) ->
       Buffer.add_string buf
         (if List.length selected = 1 then
            "\n## Active selection range:\n"
          else "\n## Active selection ranges:\n");
       List.iter
         (fun range ->
           Buffer.add_string buf
             (Printf.sprintf
                "- %s: line %d, column %d to line %d, column \
                 %d\n"
                path
                (range.isr_start_line + 1)
                (range.isr_start_character + 1)
                (range.isr_end_line + 1)
                (range.isr_end_character + 1)))
         selected
   | _ -> ());
  if context.ic_active_path <> None
     && context.ic_selection_content <> ""
  then begin
    Buffer.add_string buf "\n## Active selection of the file:\n";
    let selection = context.ic_selection_content in
    (* Truncate by characters, not bytes: cut after the
       40,000th UTF-8 codepoint when one follows. *)
    let cut =
      let n = String.length selection in
      let rec go i chars =
        if chars >= max_active_selection_chars then
          if i < n then Some i else None
        else if i >= n then None
        else
          let lead = Char.code selection.[i] in
          let step =
            if lead < 0x80 then 1
            else if lead < 0xe0 then 2
            else if lead < 0xf0 then 3
            else 4
          in
          go (min n (i + step)) (chars + 1)
      in
      go 0 0
    in
    (match cut with
     | Some at ->
         Buffer.add_string buf (String.sub selection 0 at);
         Buffer.add_string buf
           (Printf.sprintf
              "\n[Selection truncated to %d characters.]\n"
              max_active_selection_chars)
     | None -> Buffer.add_string buf selection)
  end;
  if context.ic_open_tabs <> [] then begin
    Buffer.add_string buf "\n## Open tabs:\n";
    let rendered = ref 0 and rendered_chars = ref 0 in
    (* Upstream breaks at the first tab over the char
       budget (or past 100 tabs); later smaller tabs are
       omitted too, not skipped to. *)
    let rec go = function
      | [] -> ()
      | (label, path) :: rest ->
          if !rendered >= max_open_tabs then ()
          else
            let line = Printf.sprintf "- %s: %s\n" label path in
            if !rendered_chars + String.length line
               > max_open_tabs_chars
            then ()
            else begin
              Buffer.add_string buf line;
              incr rendered;
              rendered_chars := !rendered_chars + String.length line;
              go rest
            end
    in
    go context.ic_open_tabs;
    let omitted = List.length context.ic_open_tabs - !rendered in
    if omitted > 0 then
      Buffer.add_string buf
        (Printf.sprintf "[%d open tabs omitted.]\n" omitted)
  end;
  let section = Buffer.contents buf in
  if section = "" then None
  else Some ("# Context from my IDE setup:\n" ^ section)

let has_prompt_context context =
  render_prompt_context context <> None

(* apply folds the rendered context into the user input,
   returning its byte size when present. *)
let apply_ide_context_to_user_input context =
  Option.map String.length (render_prompt_context context)

(* ---- insert_history.rs ---- *)

(* Full-screen insertion preserves terminal-native
   scrollback when partial scroll regions are unreliable
   and keeps soft wrapping intact for Zellij. *)
type insert_history_mode = Standard | Full_screen

type history_wrap_policy =
  | Pre_wrap
  | Pre_wrap_at_width of int
  | Terminal_wrap

let insert_history_lines_plan =
  ("Standard", "PreWrap")

let insert_history_lines_with_wrap_policy_plan policy =
  ("Standard", policy)

let insert_history_lines_with_mode_and_wrap_policy_plan mode
    policy =
  (mode, policy)

(* Wrap paths: URL-only lines stay intact for terminal
   link matching, mixed lines wrap adaptively keeping URL
   tokens unsplit, other lines wrap adaptively too. *)
let history_wrap_path ~url_like ~mixed =
  if url_like && not mixed then `Keep_intact
  else `Adaptive_wrap

(* Standard mode: scroll the viewport down first when it
   is not at the bottom, then write inside a scroll region
   above it; full-screen clears after the viewport, writes
   from its top, pads its height and restores the cursor.
   The viewport area and inserted row count update after. *)
let insert_history_standard_plan ~viewport_bottom
    ~screen_height ~wrapped_lines =
  let scroll_amount =
    if viewport_bottom < screen_height then
      min wrapped_lines (screen_height - viewport_bottom)
    else 0
  in
  (scroll_amount, [ "SetScrollRegion(1..top)"; "write lines";
                    "ResetScrollRegion"; "restore cursor" ])

let insert_history_full_screen_plan =
  [ "clear_after_position(viewport)"; "MoveTo(0,top)";
    "write lines"; "pad viewport height"; "restore cursor" ]

let full_screen_viewport_top ~area_y ~wrapped_lines
    ~screen_height ~area_height =
  min (area_y + wrapped_lines)
    (max 0 (screen_height - area_height))

type set_scroll_region = int * int

let set_scroll_region_ansi (start, end_) =
  Printf.sprintf "\x1b[%d;%dr" start end_

let reset_scroll_region_ansi = "\x1b[r"

(* Untrusted content follows ratatui control filtering
   before semantic hyperlinks add trusted escapes; span
   writing diffs modifiers and colors, resetting at end. *)
let write_spans_plan =
  [ "modifier_diff"; "set_colors_on_change"; "print";
    "reset fg/bg/attributes" ]

(* ---- onboarding/gcp.rs ---- *)

type gcp_view =
  | Gcp_project
  | Gcp_location
  | Gcp_credentials
  | Gcp_configuring of string

type gcp_state = {
  gs_view : gcp_view;
  gs_project_id : string option;
  gs_location : string option;
  gs_credential_file : string option;
}

let gcp_state_default =
  { gs_view = Gcp_project; gs_project_id = None;
    gs_location = None; gs_credential_file = None }

let is_text_entry_active state =
  match state.gs_view with Gcp_configuring _ -> false | _ -> true

let is_configuring state request_id =
  state.gs_view = Gcp_configuring request_id

let active_input_mut state =
  match state.gs_view with
  | Gcp_project -> Some "project_id"
  | Gcp_location -> Some "location"
  | Gcp_credentials -> Some "credential_file"
  | Gcp_configuring _ -> None

let gcp_guidance = function
  | Gcp_project ->
      ( "Enter the Google Cloud project ID to use with Vertex \
         AI.",
        Some ("  Project ID: ", "my-project") )
  | Gcp_location ->
      ( "Press Enter to use global, or enter a Vertex AI \
         location.",
        Some ("  Location (optional): ", "global") )
  | Gcp_credentials ->
      ( "Enter an absolute file path on the host running \
         Codex, or press Enter to use Application Default \
         Credentials (ADC).",
        Some ("  Credential file (optional): ", "") )
  | Gcp_configuring _ ->
      ("Validating credentials and saving configuration\xe2\x80\xa6",
       None)

let gcp_title = "> Set up Google Cloud Vertex AI"
let gcp_adc_hint =
  [ "  To set up ADC with the Google Cloud CLI, run";
    "  gcloud auth application-default login" ]

(* handle_gcp_key_event: releases and configuring swallow
   keys (a dispatched setup can persist; no cancellation
   or second submission); cancel walks back a step, from
   Project to mode picking; confirm needs a press, project
   ID required, credentials dispatch the setup with a
   retry snapshot; other keys edit the active input. *)
let handle_gcp_key_event_plan state ~kind ~key =
  if kind = "Release" || not (is_text_entry_active state) then
    `Swallowed
  else if key = "Cancel" then
    match state.gs_view with
    | Gcp_project -> `Pick_mode
    | Gcp_location -> `View Gcp_project
    | Gcp_credentials -> `View Gcp_location
    | Gcp_configuring _ -> `Swallowed
  else if key = "Confirm" then
    if kind <> "Press" then `Swallowed
    else
      match state.gs_view with
      | Gcp_project when state.gs_project_id = None ->
          `Error "Enter a Google Cloud project ID."
      | Gcp_project -> `View Gcp_location
      | Gcp_location -> `View Gcp_credentials
      | Gcp_credentials -> `Dispatch_setup
      | Gcp_configuring _ -> `Swallowed
  else `Edit_active_input

(* ---- onboarding/trust_directory.rs ---- *)

type trust_cancel_action =
  | Cancel_quit
  | Cancel_startup_overview
  | Cancel_agents_overview
  | Cancel_current_task

type trust_directory_selection = Trust | Quit_selection

type trust_directory_widget = {
  td_restricted : bool;
  td_existing_task : bool;
  td_cancel : trust_cancel_action;
  td_cwd : string;
  td_trust_target : string;
  td_show_windows_hint : bool;
  td_should_quit : bool;
  td_selection : trust_directory_selection option;
  td_highlighted : trust_directory_selection;
  td_error : string option;
}

let trust_disclosure ~restricted ~existing_task =
  if restricted && existing_task then
    "This existing task may retain settings and history, \
     including project configuration or hooks loaded while \
     it was trusted. To use restricted settings, start a \
     new task. The folder's trust setting will not change."
  else if restricted then
    "Config, hooks, and exec policies from untrusted \
     folders stay disabled. Trusted project folders can \
     still contribute settings. Skills still load, and \
     tools follow your permission settings. Opening will \
     not change saved trust."
  else
    "Trust this folder? Codex can read, edit, and run files \
     here, subject to your permission settings. Folder \
     settings can run code automatically, even without a \
     model request. Continue only if you trust these files. \
     Your trust decision will be saved."

let trust_options widget =
  [ ( (if widget.td_restricted && widget.td_existing_task then
         "Open existing task"
       else if widget.td_restricted then "Open restricted"
       else "Trust and continue"),
      Trust );
    ( (match widget.td_cancel with
       | Cancel_quit -> "Quit"
       | Cancel_startup_overview | Cancel_agents_overview ->
           "Back to Agent Command Center"
       | Cancel_current_task -> "Keep current directory"),
      Quit_selection ) ]

let trust_git_root_warning widget =
  if (not widget.td_restricted)
     && widget.td_cwd <> widget.td_trust_target
  then
    Some
      "Note: You\xe2\x80\x99re in a subdirectory of a Git \
       project. Trusting will apply to the repository root:"
  else None

(* Keys: press only; up/first highlight Trust (a terminal
   fragment can start with 1; trust needs explicit Enter),
   down highlights Quit, second/quit/cancel quit, confirm
   applies the highlight. *)
let trust_key_plan ~kind ~key =
  if kind <> "Press" then `Ignored
  else
    match key with
    | "MoveUp" | "SelectFirst" -> `Highlight Trust
    | "MoveDown" -> `Highlight Quit_selection
    | "SelectSecond" | "Quit" | "Cancel" -> `Handle_quit
    | "Confirm" -> `Apply_highlighted
    | _ -> `Ignored

let get_step_state widget =
  if widget.td_selection <> None || widget.td_should_quit then
    "Complete"
  else "InProgress"

let handle_trust widget =
  { widget with
    td_highlighted = Trust;
    td_error = None;
    td_selection = Some Trust }

let handle_quit widget =
  { widget with
    td_highlighted = Quit_selection;
    td_should_quit = true }

(* Path rows: mandatory content measures first; the git
   root splits remaining path height, one row shows the
   root; overlong paths center-truncate to one line. *)
let trust_path_heights ~path_height ~has_warning =
  if has_warning then
    (path_height / 2, path_height - (path_height / 2))
  else (path_height, 0)

(* ---- pets/picker.rs ---- *)

let pet_picker_view_id = "pet-picker"
let pet_picker_preview_width = 30
let pet_picker_side_min_width = 28

type pet_picker_entry = {
  ppe_selector : string;
  ppe_legacy_selector : string option;
  ppe_display_name : string;
  ppe_description : string option;
}

(* build_pet_picker_params merges built-ins, the disable
   entry (moved first after name sort) and custom pets;
   the default pet preselects when none is configured;
   selection changes emit preview requests; the picker
   does not load images itself. *)
let build_pet_picker_params ~entries ~current_pet
    ~default_pet_id ~disabled_pet_id =
  let sorted =
    List.sort
      (fun a b ->
        String.compare a.ppe_display_name b.ppe_display_name)
      entries
  in
  let entries =
    match
      List.partition
        (fun entry -> entry.ppe_selector = disabled_pet_id)
        sorted
    with
    | disabled :: _, rest -> disabled :: rest
    | [], rest -> rest
  in
  let preferred =
    Option.value current_pet ~default:default_pet_id
  in
  let initial_selected =
    let rec find index = function
      | [] -> None
      | entry :: rest ->
          if preferred = entry.ppe_selector
             || entry.ppe_legacy_selector = Some preferred
          then Some index
          else find (index + 1) rest
    in
    find 0 entries
  in
  (entries, initial_selected)

let pet_picker_title = "Select Pet"
let pet_picker_subtitle = "Choose a pet to wake in the terminal."
let pet_picker_search_placeholder = "Type to filter pets..."

let pet_search_value ~selector ~disabled_pet_id =
  if selector = disabled_pet_id then
    "disable disabled hide hidden off none"
  else selector

let pet_action ~selector ~disabled_pet_id =
  if selector = disabled_pet_id then "PetDisabled"
  else "PetSelected:" ^ selector

let pet_is_current entry ~current_pet =
  match current_pet with
  | Some current ->
      current = entry.ppe_selector
      || entry.ppe_legacy_selector = Some current
  | None -> false

(* available_pet_entries: catalog, disable entry, custom. *)
let available_pet_entries ~builtins ~disabled_pet_id ~custom =
  builtins
  @ [ { ppe_selector = disabled_pet_id;
        ppe_legacy_selector = None;
        ppe_display_name = "Disable terminal pets";
        ppe_description = None } ]
  @ custom

(* custom_pet_entries scans avatars/avatar.json then
   pets/pet.json; later directories overwrite by selector;
   disabled and prefixed ids skip; unloadable pets skip;
   empty descriptions become None. *)
let custom_pet_sources =
  [ ("avatars", "avatar.json"); ("pets", "pet.json") ]

let custom_pet_id_accepted ~id ~disabled_pet_id ~prefix =
  id <> disabled_pet_id
  && not
       (String.length id >= String.length prefix
        && String.sub id 0 (String.length prefix) = prefix)

let custom_pet_entries entries =
  List.fold_left
    (fun acc entry ->
      entry
      :: List.filter
           (fun existing ->
             existing.ppe_selector <> entry.ppe_selector)
           acc)
    [] entries
  |> List.rev
