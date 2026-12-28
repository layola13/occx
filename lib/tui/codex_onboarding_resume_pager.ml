(* Secondary surfaces: onboarding, resume picker, pager
   overlay, bottom-pane view inventory.
   Upstream: codex-rs/tui/src/onboarding/onboarding_screen.rs
   (Step Welcome/Auth/GatewayDevice/TrustDirectory/
   GovCloudGuidance, StepState Hidden/InProgress/Complete,
   'q' quit guard during API-key entry), resume_picker.rs
   (PAGE_SIZE=25, LOAD_NEAR_THRESHOLD=5, session meta column
   widths), pager_overlay.rs (Overlay Transcript/Static/
   Analytics, HINTS_HEIGHT=3), bottom_pane/bottom_pane_view.rs
   + bottom_pane/*.rs view structs.
   ococ reuse: lib/tui_screens.ml / lib/tui_dialog.ml are
   opencode screens (surface, not carried); state machines
   here are codex. Picker mechanics reuse Codex_picker.
   Depth pass: welcome/auth/trust rendering + trust
   config entry shape. Remaining: auth flows, session
   loading — onboarding/auth.rs, app/session_lifecycle.rs. *)

(* --- onboarding --- *)
type onboarding_step =
  | Welcome | Auth | Gateway_device | Trust_directory | Gov_cloud_guidance

type step_state = Hidden | In_progress | Complete

type onboarding = {
  steps : (onboarding_step * step_state) list;
  current : onboarding_step;
  api_key_draft : string;
  done_ : bool;
}

let onboarding_create steps =
  match steps with
  | [] -> { steps = []; current = Welcome; api_key_draft = ""; done_ = true }
  | first :: _ ->
      { steps =
          List.map
            (fun s -> (s, if s = first then In_progress else Hidden))
            steps;
        current = first; api_key_draft = ""; done_ = false }

let onboarding_advance t =
  let steps =
    List.map
      (fun (s, st) -> if s = t.current then (s, Complete) else (s, st))
      t.steps
  in
  match
    List.find_opt (fun (_, st) -> st = Hidden) steps
  with
  | None -> { t with steps; done_ = true }
  | Some (next, _) ->
      { t with
        steps =
          List.map
            (fun (s, st) -> if s = next then (s, In_progress) else (s, st))
            steps;
        current = next }

(* 'q' quits except while editing a non-empty API key
   (onboarding_screen.rs guard); ctrl-c always quits. *)
let onboarding_quit_key t (ev : Codex_key.event) =
  let open Codex_key in
  if ev.code = Char 'c' && ev.modifiers.ctrl then true
  else if ev.code = Char 'q' && ev.modifiers = no_mods then
    not (t.current = Auth && t.api_key_draft <> "")
  else false

(* --- resume picker --- *)
let resume_page_size = 25
let resume_load_near_threshold = 5
let session_meta_indent_width = 2
let session_meta_date_width = 12
let session_meta_field_gap_width = 2
let session_meta_min_cwd_width = 30
let session_meta_max_cwd_width = 72
let footer_compact_breakpoint = 120

type session_entry = {
  id : string;
  title : string;
  updated_label : string; (* pre-formatted date column *)
  cwd : string;
  branch : string option;
}

let resume_picker entries =
  Codex_picker.create ~title:"Resume a previous session"
    ~max_rows:resume_page_size
    (List.map
       (fun e ->
         Codex_picker.item
           ~description:
             (Codex_text.pad_to_width e.updated_label
                session_meta_date_width
              ^ String.make session_meta_field_gap_width ' '
              ^ Codex_text.truncate_to_width e.cwd
                  session_meta_max_cwd_width
              ^ (match e.branch with
                 | Some b -> "  " ^ b
                 | None -> ""))
           ~search_value:(e.title ^ " " ^ e.cwd ^ " " ^ e.id)
           e.title)
       entries)

(* Pagination: request next page when selection within
   LOAD_NEAR_THRESHOLD of the loaded end. *)
let resume_should_load_more ~selected ~loaded ~has_more =
  has_more && loaded - selected <= resume_load_near_threshold

(* --- pager overlay --- *)
type overlay_kind = Transcript_overlay | Static_overlay | Analytics_overlay

let pager_hints_height = 3

type pager = {
  kind : overlay_kind;
  lines : string list;
  scroll : int; (* first visible line *)
  height : int;
}

let pager_create kind ~height lines =
  { kind; lines; scroll = 0; height = max 1 (height - pager_hints_height) }

let pager_max_scroll p = max 0 (List.length p.lines - p.height)
let pager_clamp p = { p with scroll = max 0 (min p.scroll (pager_max_scroll p)) }
let pager_scroll_down p n = pager_clamp { p with scroll = p.scroll + n }
let pager_scroll_up p n = pager_clamp { p with scroll = p.scroll - n }
let pager_page_down p = pager_scroll_down p p.height
let pager_page_up p = pager_scroll_up p p.height
let pager_jump_top p = { p with scroll = 0 }
let pager_jump_bottom p = { p with scroll = pager_max_scroll p }

let pager_visible p =
  p.lines
  |> List.filteri (fun i _ -> i >= p.scroll && i < p.scroll + p.height)

let pager_handle_key p (ev : Codex_key.event) =
  let open Codex_key in
  if action_pressed "pager" "scroll_down" ev then
    `Moved (pager_scroll_down p 1)
  else if action_pressed "pager" "scroll_up" ev then
    `Moved (pager_scroll_up p 1)
  else if action_pressed "pager" "page_down" ev then
    `Moved (pager_page_down p)
  else if action_pressed "pager" "page_up" ev then `Moved (pager_page_up p)
  else if action_pressed "pager" "half_page_down" ev then
    `Moved (pager_scroll_down p (max 1 (p.height / 2)))
  else if action_pressed "pager" "half_page_up" ev then
    `Moved (pager_scroll_up p (max 1 (p.height / 2)))
  else if action_pressed "pager" "jump_top" ev then `Moved (pager_jump_top p)
  else if action_pressed "pager" "jump_bottom" ev then
    `Moved (pager_jump_bottom p)
  else if action_pressed "pager" "close" ev then `Close
  else `Ignored p

(* --- bottom-pane view inventory (bottom_pane/*.rs) --- *)
let bottom_pane_views =
  [ "AppLinkView"; "ApprovalOverlay"; "ChatComposer";
    "CloudFeedbackConsentView"; "CustomPromptView";
    "ExperimentalFeaturesView"; "FeedbackNoteView"; "FeedbackView";
    "FileSearchPopup"; "Footer"; "HooksBrowserView";
    "ListSelectionView"; "McpServerElicitationView";
    "MemoriesSettingsView"; "MultiSelectPicker"; "QuestionsView";
    "RequestUserInputView"; "SelectionView"; "SkillPopup";
    "SkillsToggleView"; "StatusLineSetupView"; "TitleSetupView";
    "UserVerificationView"; "WarningsView" ]

(* --- onboarding / trust rendering (onboarding_screen.rs,
   trust_directory.rs wording) --- *)
let welcome_lines =
  [
    "  Welcome to Codex, OpenAI's command-line coding agent";
    "";
    "  Sign in with ChatGPT to use Codex as part of your paid plan";
    "  or connect an API key for usage-based billing";
  ]

let auth_option_lines ~selected =
  let marker i = if i = selected then "> " else "  " in
  [
    marker 0 ^ "1. Sign in with ChatGPT";
    "     Usage included with Plus, Pro, Business, and Enterprise plans";
    "";
    marker 1 ^ "2. Sign in with Device Code";
    "     Sign in from another device with a one-time code";
    "";
    marker 2 ^ "3. Provide your own API key";
    "     Pay for what you use";
    "";
    "  Press enter to continue";
  ]

let trust_lines ~cwd ~selected ~width =
  let marker i = if i = selected then "\xe2\x80\xba " else "  " in
  [
    "";
    "  Folder access";
    "  " ^ Codex_text.truncate_middle cwd (max 10 (width - 2));
    "";
  ]
  @ Codex_text.wrap_text
      { (Codex_text.wrap_options width) with
        initial_indent = "  "; subsequent_indent = "  " }
      "Trust this folder? Codex can read, edit, and run files here, \
       subject to your permission settings. Folder settings can run \
       code automatically, even without a model request. Continue \
       only if you trust these files. Your trust decision will be saved."
  @ [
      "";
      marker 0 ^ "1. Trust and continue";
      marker 1 ^ "2. Quit";
      "";
      "  enter continue \xc2\xb7 esc quit";
    ]

(* Trust decision persistence shape: config.toml
   [projects."<cwd>"] trust_level = "trusted" (config
   track owns writing; this is the value). *)
let trust_config_entry cwd =
  Printf.sprintf "[projects.%S]\ntrust_level = \"trusted\"\n" cwd
