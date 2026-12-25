(* Feedback archive TUI presentation semantics, round 6.
   Upstream: bottom_pane/feedback_view.rs (selection,
   consent disclosure, success cell), bottom_pane/
   feedback_note_view.rs (note form), bottom_pane/
   cloud_feedback_consent.rs (paged cloud consent),
   chatwidget.rs open_feedback/open_feedback_note/
   open_feedback_consent, app/background_requests.rs
   submit_feedback/build_feedback_params/flush_cloud_
   feedback/handle_feedback_thread_event, app/
   feedback_upload.rs (staging/deliver/save ZIP),
   app_event.rs feedback types; archive shape from
   codex-rs/feedback/src/{archive,guardian,lib}.rs
   (attachment filenames, ZIP entry/manifest rules,
   limits) as presented to the TUI user.
   ococ reuse: form/picker interaction is the
   tui_dialog picker + tui_input editor + permission.ml
   hybrid confirm shape (header-named, no dune dep per
   CONTRACT section 6); paste-burst hold reuses
   Codex_paste_burst semantics; wording/gating below is
   codex surface, transcribed new. Pure decisions only:
   no network, no upload execution. *)

(* ---- app_event.rs feedback types ---- *)

type category = Bad_result | Good_result | Bug | Safety_check | Other

type consent = Note_only | Session_logs | Cloud_history of string
(* Cloud_history carries the ThreadId string. *)

type destination = Open_ai of share_target option | Local_zip
and share_target = { thread_id : string; turn_id : string }

type receipt = Uploaded of string | Saved of string

type audience = Openai_employee | External

type thread_params_mode = Embedded | Remote | Cloud

(* feedback_view.rs constants. The internal URL must
   not be shown to external users. *)
let base_cli_bug_issue_url =
  "https://github.com/openai/codex/issues/new?template=3-cli.yml"

let codex_feedback_internal_url = "http://go/codex-feedback-internal"

(* feedback crate attachment filenames (lib.rs). *)
let doctor_report_attachment_filename = "codex-doctor-report.json"
let codex_apps_tools_cache_attachment_filename = "codex-apps-tools-cache.json"

let codex_app_directory_cache_attachment_filename =
  "codex-app-directory-cache.json"

let guardian_message_board_attachment_filename = "guardian-message-board.json"
let windows_sandbox_log_attachment_filename = "windows-sandbox.log"
let rollout_content_type = "application/jsonl"
let rollout_image_omissions_filename = "omitted-rollout-images.txt"
let feedback_diagnostics_attachment_filename = "codex-connectivity-diagnostics.txt"
let max_attachment_bytes = 64 * 1024 * 1024
let max_attachments_bytes = 126 * 1024 * 1024
let max_decoded_upload_bytes = 200 * 1024 * 1024

let feedback_classification = function
  | Bad_result -> "bad_result"
  | Good_result -> "good_result"
  | Bug -> "bug"
  | Safety_check -> "safety_check"
  | Other -> "other"

(* ---- selection popup (feedback_selection_params) ---- *)

type selection_item = {
  name : string;
  description : string;
  category : category;
  dismiss_on_select : bool;
}

let feedback_selection_title = "How was this?"

(* Order is upstream order; selecting an item sends
   OpenFeedbackConsent { category, share } and
   dismisses. Share target rides along unchanged. *)
let feedback_selection_items =
  let item name description category =
    { name; description; category; dismiss_on_select = true }
  in
  [
    item "bug" "Crash, error message, hang, or broken UI/behavior" Bug;
    item "bad result"
      "Output was off-target, incorrect, incomplete, or unhelpful" Bad_result;
    item "good result"
      "Helpful, correct, high\xe2\x80\x91quality, or delightful result worth \
       celebrating"
      Good_result;
    item "safety check"
      "Benign usage blocked due to safety checks or refusals" Safety_check;
    item "other" "Slowness, feature suggestion, UX feedback, or anything else"
      Other;
  ]

(* ---- consent disclosure (feedback_consent_params) ---- *)

type diagnostic = { headline : string; details : string list }

let should_show_feedback_connectivity_details category diagnostics =
  category <> Good_result && diagnostics <> []

(* Header lines in upstream order. [rollout_name] is
   the file_name of the rollout path (None when the
   path has no file name); [auto_review_filename] is
   "auto-review-rollout-<thread>.jsonl" when a thread
   is known. Disclosure paragraph wraps untrimmed. *)
let feedback_consent_header_lines ~can_save ~category ~rollout_name
    ~auto_review_filename ~include_windows_sandbox_log ~diagnostics =
  let disclosure =
    if can_save then
      "Saving a ZIP does not submit feedback to OpenAI.\n\
       Files may contain prompts, commands, and tool output:"
    else "Files may contain prompts, commands, and tool output:"
  in
  let bullet name = "  \xe2\x80\xa2 " ^ name in
  let lines =
    [
      "Include logs and session history?";
      "";
      disclosure;
      bullet "codex-logs.log";
      bullet "client-logs.txt (if available)";
      bullet doctor_report_attachment_filename;
      bullet (codex_apps_tools_cache_attachment_filename ^ " (if available)");
      bullet
        (codex_app_directory_cache_attachment_filename ^ " (if available)");
      bullet
        (guardian_message_board_attachment_filename
       ^ " (agent tree, if available)");
    ]
  in
  let lines =
    if include_windows_sandbox_log then
      lines @ [ bullet windows_sandbox_log_attachment_filename ]
    else lines
  in
  let lines =
    match rollout_name with
    | Some name -> lines @ [ bullet name ]
    | None -> lines
  in
  let lines =
    match auto_review_filename with
    | Some name -> lines @ [ bullet name ]
    | None -> lines
  in
  let lines =
    if diagnostics <> [] then
      lines @ [ bullet feedback_diagnostics_attachment_filename ]
    else lines
  in
  if should_show_feedback_connectivity_details category diagnostics then
    lines @ [ ""; "Connectivity diagnostics" ]
    @ List.concat_map
        (fun d ->
          ("  - " ^ d.headline)
          :: List.map (fun detail -> "    - " ^ detail) d.details)
        diagnostics
  else lines

(* Consent choices: Yes carries the share target into
   OpenFeedbackNote with SessionLogs; No drops share
   (None) with NoteOnly. Both dismiss on select.
   Footer is the standard popup hint line. *)
type consent_choice = {
  choice_name : string;
  choice_description : string;
  choice_consent : consent;
  choice_keeps_share : bool;
}

let feedback_consent_choices =
  [
    {
      choice_name = "Yes";
      choice_description =
        "Include session logs and diagnostics in the report";
      choice_consent = Session_logs;
      choice_keeps_share = true;
    };
    {
      choice_name = "No";
      choice_description = "Keep only your note and report metadata";
      choice_consent = Note_only;
      choice_keeps_share = false;
    };
  ]

(* ---- success cell (feedback_success_cell) ---- *)

let issue_url_for_category category thread_id audience =
  match category with
  | Bug | Bad_result | Safety_check | Other ->
      Some
        (match audience with
        | Openai_employee -> codex_feedback_internal_url
        | External ->
            base_cli_bug_issue_url ^ "&steps=Uploaded%20thread:%20" ^ thread_id)
  | Good_result -> None

(* Plain-text lines of the WebHyperlinkHistoryCell;
   URL/ID spans are accent+underlined / bold upstream. *)
let feedback_success_lines ~category ~include_logs ~thread_id
    ~cloud_feedback_id ~audience =
  let prefix =
    if include_logs then "\xe2\x80\xa2 Feedback uploaded."
    else "\xe2\x80\xa2 Feedback recorded (no logs)."
  in
  let issue_url = issue_url_for_category category thread_id audience in
  let first =
    match (issue_url, audience) with
    | Some _, Openai_employee ->
        prefix ^ " You can share this in #codex-feedback:"
    | Some _, External ->
        prefix ^ " Please open an issue using the following URL:"
    | None, _ -> prefix ^ " Thanks for the feedback!"
  in
  let body =
    match (issue_url, audience) with
    | Some url, Openai_employee ->
        let feedback_id =
          match cloud_feedback_id with Some id -> id | None -> thread_id
        in
        [
          "";
          "  " ^ url;
          "";
          "  Sentry Feedback ID: " ^ feedback_id;
          "  Sentry URL: https://go/codex-feedback/" ^ feedback_id;
        ]
    | Some url, External ->
        [
          "";
          "  " ^ url;
          "";
          "  Or mention your thread ID " ^ thread_id ^ " in an existing issue.";
        ]
    | None, _ -> [ ""; "  Thread ID: " ^ thread_id ]
  in
  let tail =
    match cloud_feedback_id with
    | Some id when audience = External || category = Good_result ->
        [ "  Feedback ID: " ^ id ]
    | _ -> []
  in
  first :: body @ tail

(* ---- open gates (chatwidget.rs) ---- *)

type open_feedback_decision =
  | Show_selection
  | Info_message of string

let open_feedback_decision ~mode ~feedback_enabled ~has_thread =
  match mode with
  | (Remote | Cloud) when not feedback_enabled ->
      Info_message
        "Feedback uploads are disabled, and saving a ZIP requires a local \
         app server."
  | Cloud when not has_thread ->
      Info_message "Open a Cloud thread to send feedback."
  | _ -> Show_selection

type open_consent_decision =
  | Show_cloud_consent
  | Show_local_consent of { can_save : bool }
  | Reopen_feedback (* cloud but no thread / disabled *)

(* can_save only in Embedded mode; windows sandbox log
   listed only when the log file exists (Windows). *)
let open_feedback_consent_decision ~mode ~feedback_enabled ~has_thread =
  match mode with
  | Cloud ->
      if has_thread && feedback_enabled then Show_cloud_consent
      else Reopen_feedback
  | Embedded -> Show_local_consent { can_save = true }
  | Remote -> Show_local_consent { can_save = false }

(* Note view upload audience: None when feedback
   uploads are disabled (feedback_enabled gate). *)
let note_upload_audience ~feedback_enabled audience =
  if feedback_enabled then Some audience else None

(* ---- note form (feedback_note_view.rs) ---- *)

let save_locally_label = "ctrl + s"
let feedback_policy_url =
  "https://help.openai.com/en/articles/5722486-how-your-data-is-used-to-improve-model-performance"

let employee_feedback_faq_url = "https://go/codex-employee-feedback-faq"
let note_gutter = "\xe2\x96\x8c " (* "▌ " accent *)

let feedback_title_and_placeholder = function
  | Bad_result ->
      ( "Tell us more (bad result)",
        "(optional) Write a short description to help us further" )
  | Good_result ->
      ( "Tell us more (good result)",
        "(optional) Write a short description to help us further" )
  | Bug ->
      ( "Tell us more (bug)",
        "(optional) Write a short description to help us further" )
  | Safety_check ->
      ( "Tell us more (safety check)",
        "(optional) Share what was refused and why it should have been allowed"
      )
  | Other ->
      ( "Tell us more (other)",
        "(optional) Write a short description to help us further" )

type intro_content = Full | Disclosure_only

(* Intro lines before word-wrap; wrap uses the gutter
   as initial and subsequent indent. Hyperlink target:
   employee FAQ vs external policy; the linked span is
   "here" (employee) / "Learn more" (external). *)
let note_intro_lines ~category ~upload_audience ~can_save ~content =
  let title, _ = feedback_title_and_placeholder category in
  let head =
    match content with Full -> [ title; "" ] | Disclosure_only -> []
  in
  let disclosure =
    match upload_audience with
    | None -> [ "Feedback uploads are disabled." ]
    | Some Openai_employee ->
        [
          "Feedback sent to OpenAI may be used to improve our models and \
           products";
          "By submitting feedback, you agree that OpenAI can use your \
           feedback for safety purposes and internal model training, as \
           explained in more detail here. Please avoid sharing tented \
           information under NDA, or privileged, HR-related, or sensitive \
           personal information.";
        ]
    | Some External ->
        [
          "Feedback sent to OpenAI can be used to improve ChatGPT. Learn \
           more.";
        ]
  in
  let save_line =
    if can_save then
      [
        (if upload_audience <> None then
           "You can also save feedback to a ZIP file, which is not sent to \
            OpenAI."
         else
           "You can save feedback to a ZIP file, which is not sent to OpenAI.");
      ]
    else []
  in
  head @ disclosure @ save_line

let note_hyperlink_url = function
  | Some Openai_employee -> Some employee_feedback_faq_url
  | Some External -> Some feedback_policy_url
  | None -> None

(* Key handling decision. Order upstream: Ctrl+S save
   (press only, can_save gate; otherwise swallowed),
   PageUp/PageDown scroll disclosure by page height
   (saturating), Esc = Ctrl+C cancel, Enter (paste
   burst -> newline + extend window; modified Enter ->
   textarea input; plain Enter submits OpenAi only
   when uploads enabled, share taken only on Press
   kind, else dropped), plain char / Tab feed paste
   burst, everything else textarea + clear burst. *)
type note_key =
  | Ctrl_s_press
  | Page_up
  | Page_down
  | Esc
  | Enter of { modified : bool; is_press : bool }
  | Plain_char
  | Tab_key
  | Other_key

type note_action =
  | Submit of destination
  | Submit_open_ai_keep_share
  | Scroll_intro of int (* signed page delta *)
  | Cancel
  | Insert_newline_extend_burst
  | Textarea_input_extend_burst
  | Textarea_input_clear_burst
  | Textarea_input
  | Ignore

let note_key_action ~can_save ~upload_audience ~has_share
    ~paste_burst_newline key =
  match key with
  | Ctrl_s_press -> if can_save then Submit Local_zip else Ignore
  | Page_up -> Scroll_intro (-1)
  | Page_down -> Scroll_intro 1
  | Esc -> Cancel
  | Enter { modified; is_press } ->
      if paste_burst_newline then Insert_newline_extend_burst
      else if modified then Textarea_input
      else if upload_audience <> None then
        if has_share && is_press then Submit_open_ai_keep_share
        else Submit (Open_ai None)
      else Ignore
  | Plain_char -> Textarea_input_extend_burst
  | Tab_key ->
      if paste_burst_newline then Textarea_input_extend_burst
      else Textarea_input
  | Other_key -> Textarea_input_clear_burst

(* submit(): note trimmed; empty -> reason None;
   view completes immediately. *)
let note_submit_reason text =
  (* feedback_note_view.rs submit: Rust str::trim
     (Unicode White_Space), not OCaml String.trim. *)
  let trimmed =
    Codex_markdown_table_render.trim_whitespace text
  in
  if trimmed = "" then None else Some trimmed

(* Paste: empty paste not handled (false); otherwise
   insert verbatim, clear burst, handled. *)
let note_handle_paste pasted = pasted <> ""

(* Geometry: desired height = full intro + input + 2.
   Input height = clamp(textarea height,1,8)+1 capped
   9, usable width = width-2. Footer reserves 2 rows
   when height > 4 else 1; input area keeps editor +
   hints visible before disclosure rows; exactly
   4-row areas show disclosure only (no title). *)
let note_input_height ~textarea_desired_height =
  min (max 1 (min 8 textarea_desired_height) + 1) 9

let note_desired_height ~intro_lines ~input_height = intro_lines + input_height + 2

let note_intro_content_for_height height =
  if height = 4 then Disclosure_only else Full

let note_footer_height height = if height > 4 then 2 else 1

let note_input_area_height ~area_height ~input_height =
  let footer = note_footer_height area_height in
  min (min input_height (max 2 (area_height - footer - 1))) area_height

let note_intro_area_height ~area_height ~input_height ~full_intro_lines =
  let footer = note_footer_height area_height in
  min full_intro_lines (max 0 (area_height - input_height - footer))

(* Scroll clamp at render: scroll = min(scroll,
   intro_len - intro_area_height) saturating; page
   height = max(1, intro_area_height). Scroll hint
   "PgUp/PgDn scroll disclosure" only when max_scroll
   > 0, on the blank row above hints (height > 4). *)
let note_max_scroll ~intro_lines ~intro_area_height =
  max 0 (intro_lines - intro_area_height)

(* Hint line: [Ctrl+S save ZIP] [Enter send to
   OpenAI] [Esc cancel], each gated; falls back to
   short labels "save"/"send" when wider than area. *)
let note_hint_actions ~can_save ~upload_audience ~short =
  let save = if short then "save" else "save ZIP" in
  let send = if short then "send" else "send to OpenAI" in
  (if can_save then [ (save_locally_label, save) ] else [])
  @ (if upload_audience <> None then [ ("enter", send) ] else [])
  @ [ ("esc", "cancel") ]

(* Cursor: none when height < 2 or width <= 2 or the
   text area (input height - 1) is empty; textarea
   rect inset x+2, y = input_y + 1, width - 2. *)
let note_cursor_visible ~area_height ~area_width ~input_height =
  area_height >= 2 && area_width > 2 && input_height - 1 > 0

(* ---- cloud consent (cloud_feedback_consent.rs) ---- *)

let cloud_consent_title = "Share Cloud history with OpenAI?"

let cloud_consent_disclosure =
  "Cloud feedback includes saved history from this thread and related \
   threads. It may contain prompts, commands, and tool output. OpenAI may \
   use it for safety and model training."

let cloud_consent_choices = [ "Share this and related threads"; "Cancel" ]
let cloud_consent_resize_note = "Resize to review Cloud history sharing"
let cloud_consent_continue_hint = "PgDn continue \xc2\xb7 Esc cancel"

(* Paging state machine: choices unlock only after a
   render shows them below the last disclosure line
   (next_page = None). PageUp (offset > 0) resets to
   top and re-locks; PageDown/Down advance offset to
   next_page while locked; all other keys swallowed
   while locked. Width change resets offset (but not
   next_page until next render). Presentation is
   Centered; Ctrl+C delegates to the choices view. *)
type cloud_consent_state = { offset : int; next_page : int option }

let cloud_consent_initial = { offset = 0; next_page = Some 0 }

type cloud_key = Cloud_page_up | Cloud_page_down | Cloud_down | Cloud_other

type cloud_action =
  | Cloud_reset_top
  | Cloud_advance of int
  | Cloud_delegate_to_choices
  | Cloud_swallow

let cloud_consent_key state = function
  | Cloud_page_up when state.offset > 0 -> Cloud_reset_top
  | Cloud_page_down | Cloud_down -> (
      match state.next_page with
      | Some next -> Cloud_advance next
      | None -> Cloud_delegate_to_choices)
  | _ -> (
      match state.next_page with
      | None -> Cloud_delegate_to_choices
      | Some _ -> Cloud_swallow)

(* Render geometry: desired = 1 + disclosure height at
   popup content width + choices height. Resize note
   when content width < 8 or height < 2. Choices show
   when height >= remaining + 2; one padding row when
   height > remaining + 2 and offset = 0; body rows =
   min(remaining, height - 1), x inset 2. Locked
   footer is the continue hint on the last row. *)
let cloud_show_choices ~area_height ~remaining = area_height >= remaining + 2

let cloud_padding ~area_height ~remaining ~offset =
  if area_height > remaining + 2 && offset = 0 then 1 else 0

let cloud_body_rows ~area_height ~remaining = min remaining (area_height - 1)
let cloud_resize_needed ~content_width ~area_height =
  content_width < 8 || area_height < 2

(* ---- submit guards + params (background_requests) ---- *)

type submit_decision =
  | Submit_proceed of { cloud : bool }
  | Submit_info of string
  | Submit_error of string

(* LocalZip on a remote workspace: info, no submit.
   Consent must match mode/thread/enabled; a share
   target additionally pins thread + enabled and
   overrides turn_id. Mismatch: error cell wording. *)
let submit_feedback_decision ~destination ~uses_remote_workspace ~cloud
    ~origin_thread_id ~feedback_enabled ~consent ~share_thread_id =
  if destination = Local_zip && uses_remote_workspace then
    Submit_info "Saving a feedback ZIP requires a local app server."
  else
    let consent_matches =
      match consent with
      | Cloud_history id ->
          cloud && origin_thread_id = Some id && feedback_enabled
      | Session_logs | Note_only -> not cloud
    in
    let consent_matches =
      match share_thread_id with
      | Some target_thread ->
          consent_matches && (not cloud)
          && origin_thread_id = Some target_thread && feedback_enabled
      | None -> consent_matches
    in
    if not consent_matches then
      Submit_error
        "The thread or feedback settings changed. Reopen /feedback to send \
         a report."
    else Submit_proceed { cloud }

type feedback_params = {
  classification : string;
  reason : string option;
  thread_id : string option;
  include_logs : bool;
  extra_log_files : string list option;
  tags : (string * string) list option;
}

(* extra_log_files: rollout path only for SessionLogs
   + OpenAi destination (save RPC selects transcripts
   by thread id). Tags: cloud consent ->
   internal_safety_share_consent=v1; else turn_id tag
   when present. include_logs = consent <> NoteOnly
   (cloud history counts as logs). *)
let build_feedback_params ~origin_thread_id ~rollout_path ~category ~reason
    ~turn_id ~consent ~destination =
  let session_logs = consent = Session_logs in
  let extra_log_files =
    if session_logs && (match destination with Open_ai _ -> true | Local_zip -> false)
    then Option.map (fun p -> [ p ]) rollout_path
    else None
  in
  let tag =
    match consent with
    | Cloud_history _ -> Some ("internal_safety_share_consent", "v1")
    | Note_only | Session_logs -> Option.map (fun id -> ("turn_id", id)) turn_id
  in
  {
    classification = feedback_classification category;
    reason;
    thread_id = origin_thread_id;
    include_logs = consent <> Note_only;
    extra_log_files;
    tags = Option.map (fun t -> [ t ]) tag;
  }

(* Share-target eligibility (feedback_share_target):
   all gates must hold; turn id must parse as UUID. *)
let share_target_eligible ~feedback_enabled ~has_pending_submission
    ~has_chatgpt_account ~is_openai_provider ~supports_backend_routes
    ~runtime_agent_instances ~cloud ~has_thread ~has_turn ~turn_id_is_uuid
    ~has_identity =
  feedback_enabled && (not has_pending_submission) && has_chatgpt_account
  && is_openai_provider && supports_backend_routes
  && (not runtime_agent_instances) && (not cloud) && has_thread && has_turn
  && turn_id_is_uuid && has_identity

(* ---- delivery staging (feedback_upload.rs) ---- *)

let max_client_log_size = 1024 * 1024
let feedback_dir = "feedback"
let staged_client_logs_name = "client-logs.txt"
let staged_tui_logs_name = "tui-logs.txt"

(* Staging dir: $CODEX_HOME/tmp/tui-feedback-<uuid>,
   only when include_logs and home known. Client log
   buffer keeps only the last 1 MiB (drain prefix).
   Recent TUI logs staged best-effort: write failure
   warns; for LocalZip the partial file is removed so
   it cannot starve the ZIP. Any staging failure
   appends the omission note to reason (created empty
   first) and delivery continues. Staging dir removed
   afterwards; removal failure only warns. *)
let staged_log_tail_len len = min len max_client_log_size

let staging_omission_note =
  "\n\nTUI client logs were omitted because they could not be staged on the \
   app-server."

let append_staging_omission reason =
  (match reason with Some r -> r | None -> "") ^ staging_omission_note

let staging_error_no_home =
  "App server did not report $CODEX_HOME; cannot stage feedback logs"

(* Request ids: feedback-upload-<uuid>,
   feedback-save-<uuid>. Upload error wraps as
   "Failed to upload feedback"; save wraps as
   "Failed to save feedback ZIP". *)
let upload_request_id uuid = "feedback-upload-" ^ uuid
let save_request_id uuid = "feedback-save-" ^ uuid
let upload_error_wrap = "Failed to upload feedback"
let save_error_wrap = "Failed to save feedback ZIP"

(* Save path: $CODEX_HOME/feedback/
   codex-diagnostics-<UTC %Y-%m-%dT%H-%M-%SZ>-
   <first uuid field as %08x>.zip. Missing home and
   unsupported feedback/save have verbatim errors;
   directory creation error names the directory. *)
let feedback_zip_filename ~timestamp ~uuid_first_field =
  Printf.sprintf "codex-diagnostics-%s-%08x.zip" timestamp uuid_first_field

let save_no_home_error = "The app server did not report its Codex home directory"
let save_unsupported_error = "Update the Codex server to save a feedback ZIP"

let save_mkdir_error directory =
  "Could not create the feedback directory at " ^ directory

(* ---- archive shape (feedback/src/archive.rs) ---- *)

let archive_report_entry = "report.json"
let archive_manifest_entry = "manifest.json"
let archive_default_max_attachments = 128
let archive_default_max_bytes = max_decoded_upload_bytes

(* Entry naming: attachments/<index:04>/<basename>;
   basename is after last '/' or '\\', falling back to
   "attachment" for empty/"."/"..". Numbered dirs keep
   duplicate names without unsafe ZIP paths. *)
let archive_basename filename =
  let rec last_sep i acc =
    if i >= String.length filename then acc
    else
      last_sep (i + 1)
        (if filename.[i] = '/' || filename.[i] = '\\' then i else acc)
  in
  let sep = last_sep 0 (-1) in
  let base =
    String.sub filename (sep + 1) (String.length filename - sep - 1)
  in
  if base = "" || base = "." || base = ".." then "attachment" else base

let archive_entry_name index filename =
  Printf.sprintf "attachments/%04d/%s" index (archive_basename filename)

type archive_role = Required | Images | Omissions

(* Append decision: optional roles (images/omissions)
   are dropped silently at the count limit; required
   over limit is an error. Optional attachment whose
   buffer + serialized manifest exceeds remaining
   budget is dropped (manifest entry popped). *)
type append_decision = Append_ok | Append_drop_optional | Append_error of string

let archive_append_decision ~role ~index ~max_attachments ~buffer_len
    ~manifest_len ~remaining =
  let optional = role <> Required in
  if optional && index = max_attachments then Append_drop_optional
  else if index >= max_attachments then
    Append_error "feedback archive exceeds the attachment count limit"
  else if optional && buffer_len + manifest_len > remaining then
    Append_drop_optional
  else Append_ok

let archive_budget_error = "feedback archive exceeds the uncompressed size limit"
let archive_path_not_absolute_error = "feedback save path must be absolute"
let archive_path_exists_error = "feedback save path already exists"
let archive_no_parent_error = "feedback save path has no parent"

let archive_read_error path = "failed to read selected attachment " ^ path

let archive_missing_error path =
  "selected attachment " ^ path
  ^ " is missing, nonregular, or exceeds the remaining decoded size limit"

(* Images dropped by limits: warn + omissions note
   replaces/creates the omissions attachment. Manifest
   image entry carries imageOmissions note when an
   omissions attachment exists. Publication is atomic
   same-directory persist_noclobber after sync_all;
   entries deflated, large_file. Order: report.json,
   required attachments, selected rollouts, images,
   omissions, manifest.json last. *)
let archive_images_omitted_warn =
  "feedback archive limit reached; omitting rollout images"

let archive_all_images_omitted_note =
  "All images omitted: feedback archive limit reached."

let archive_image_omissions_manifest_note = "Some rollout images were omitted."

(* Guardian failed-review evidence attachment
   (feedback/src/guardian.rs): exported only with
   logs; jsonl, one record per line, scoped to the
   reported task tree, thread ids most-recent-first. *)
let guardian_failures_filename = "auto-review-failures.jsonl"
let guardian_failures_content_type = "application/x-ndjson"
let guardian_persist_timeout_ms = 250

(* ---- receipt / error presentation ---- *)

type receipt_cell =
  | Success_cell (* feedback_success_lines *)
  | Info_cell of string
  | Error_cell of string

let receipt_cell = function
  | Ok (Uploaded _) -> Success_cell
  | Ok (Saved path) -> Info_cell ("Feedback ZIP saved to " ^ path)
  | Error err -> Error_cell err

(* Cloud path: success cell uses the consent thread id
   plus report id as cloud_feedback_id; error is an
   error-event cell with the alternate-format error.
   Cells queue per thread key and flush only when no
   pending app events, no pending thread-switch
   resets, and (reconnect failed, or online with an
   active thread). *)
let flush_cloud_feedback_ready ~has_pending ~has_pending_app_events
    ~pending_thread_switch_resets ~reconnect_failed ~reconnect_offline
    ~has_active_thread =
  has_pending && (not has_pending_app_events)
  && pending_thread_switch_resets = 0
  && (reconnect_failed || ((not reconnect_offline) && has_active_thread))

(* Receipt routing: origin thread known -> enqueue as
   buffered thread event (replay may have output when
   not the active thread); else handle immediately on
   the current view. *)
type receipt_route = Enqueue_thread_event | Handle_now

let receipt_route origin_thread_id =
  match origin_thread_id with Some _ -> Enqueue_thread_event | None -> Handle_now
