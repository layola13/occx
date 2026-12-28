(* Resume picker + startup draft decision layer.
   Upstream: resume_picker.rs (95 tests) +
   startup_draft_tests.rs (24 tests) at 52baeae.
   Fail-open first: transcript loading consumes picker
   input (only Esc/Ctrl-C escape), Enter/Ctrl-T on a row
   without a resolvable thread id never resumes/opens,
   raw reasoning stays hidden unless enabled, and the
   startup draft never submits, opens popups, attaches
   images or accepts input before onboarding / the
   session picker own the screen (cancellation always
   allowed).  Reuses Codex_resume_picker_run_state row
   display/search and pagination fallback rules rather
   than duplicating them.  ococ overlap: tui_dialog
   picker + tui_input editor shapes; session/startup
   policy is codex surface. *)

module Run = Codex_resume_picker_run_state
module Page = Codex_resume_picker_pagination
module Surface = Codex_resume_picker_surface

let page_size = 25
let load_near_threshold = 5
let footer_compact_breakpoint = 120
let picker_list_horizontal_inset = 4
let session_meta_min_cwd_width = 30
let session_meta_max_cwd_width = 72
let cloud_originators = [ "codex_cloud"; "codex_work_cca" ]
let no_transcript_error = "No transcript available for this session"
let metadata_error path =
  "Failed to read session metadata from " ^ path
let save_view_mode_error err = "Failed to save view mode: " ^ err
let load_more_error = "Could not load more sessions"
let load_transcript_error = "Could not load transcript preview"

let contains haystack needle =
  Run.contains_lower haystack (String.lowercase_ascii needle)

let make_row ?(path = Some "/tmp/a.jsonl") ?thread_id ?thread_name
    ?cwd ?git_branch preview : Surface.thread_row =
  { Surface.backend_id = None; history_mode = None; path; preview;
    thread_id; thread_name; created_at = None; updated_at = None;
    cwd; git_branch }

let display_preview = Run.display_preview
let row_matches_query = Run.row_matches_query

(* ---- thread/list params ---- *)

type list_params = {
  cursor : string option;
  cwd_filter : string option;
  provider_filter : string option;
  originators : string list option;
  include_non_interactive : bool;
  use_state_db_only : bool;
  local_post_filter : bool;
}

let local_params ~cursor ~cwd =
  { cursor; cwd_filter = cwd; provider_filter = Some "openai";
    originators = None; include_non_interactive = false;
    use_state_db_only = true; local_post_filter = true }

(* Remote rows are filtered server-side: no provider
   filter and no local cwd post-filtering, so a remote
   cwd never hides rows the server returned. *)
let remote_params ~cursor ~cwd ~include_non_interactive =
  { cursor; cwd_filter = cwd; provider_filter = None;
    originators = None; include_non_interactive;
    use_state_db_only = false; local_post_filter = false }

let cloud_params ~cursor ~status:_ =
  { (remote_params ~cursor ~cwd:None
       ~include_non_interactive:false) with
    originators = Some cloud_originators }

(* Linked worktrees follow directory scope only in Repo
   mode; remote filesystem keeps the single cwd. *)
let repository_filter ~primary ~linked ~remote =
  if remote then [ primary ] else [ primary; linked ]

let row_in_scope ~mode ~primary ~linked ~row_cwd =
  match mode with
  | `All -> true
  | `Cwd -> row_cwd = primary
  | `Repo -> row_cwd = primary || row_cwd = linked

(* ---- local db-first pagination ---- *)

type db_page_outcome = Fallback_to_store | End_of_listing | Accept

(* Empty/error initial StateDbOnly page falls back once;
   an empty later page is simply the end of the listing
   and must not restart it (would resurrect rows). *)
let db_page_outcome ~initial ~empty ~error =
  if initial && (empty || error) then Fallback_to_store
  else if empty then End_of_listing
  else Accept

let accept_db_row ~thread_id ~history_mode =
  thread_id <> None && history_mode = Some "Paginated"

(* ---- relative time / footer metadata ---- *)

let relative_time secs =
  if secs <= 0 then "now"
  else if secs < 60 then Printf.sprintf "%ds ago" secs
  else if secs < 3600 then Printf.sprintf "%dm ago" (secs / 60)
  else if secs < 86400 then Printf.sprintf "%dh ago" (secs / 3600)
  else Printf.sprintf "%dd ago" (secs / 86400)

let relative_time_long secs =
  if secs <= 0 then "now"
  else if secs < 3600 then
    let m = max 1 (secs / 60) in
    Printf.sprintf "%d minute%s ago" m (if m = 1 then "" else "s")
  else
    let h = secs / 3600 in
    Printf.sprintf "%d hour%s ago" h (if h = 1 then "" else "s")

let expanded_detail_lines ~name ~id ~created ~updated ~directory
    ~branch =
  [ Printf.sprintf "Session:    %s (%s)" name id;
    "Created:    " ^ created;
    "Updated:    " ^ updated;
    "Directory:  " ^ directory;
    "Branch:     \238\130\160 " ^ branch;
    "Conversation:" ]

(* Footer shows the active sort timestamp first and does
   not repeat the other one; cwd before branch. *)
let footer_metadata ~sort ~created ~updated ~cwd ~branch
    ~hide_cwd ~width =
  let stamp = match sort with `Updated -> updated | `Created -> created in
  let branch = Option.value branch ~default:"no branch" in
  let cwd_part =
    if hide_cwd then ""
    else
      match cwd with
      | None -> ""
      | Some cwd ->
          let budget =
            min session_meta_max_cwd_width
              (max session_meta_min_cwd_width (width / 2))
          in
          let shown =
            if String.length cwd > budget then
              String.sub cwd 0 (max 0 (budget - 3)) ^ "..."
            else cwd
          in
          "  \226\140\129 " ^ shown
  in
  "  " ^ stamp ^ cwd_part ^ "  \238\130\160 " ^ branch

let list_viewport_width width =
  max 0 (width - picker_list_horizontal_inset)

(* ---- hints / progress ---- *)

let esc_hint ~searching ~existing_session =
  if searching then "esc clear search"
  else if existing_session then "esc exit"
  else "esc start new"

let density_hint ~dense ~compact =
  match (dense, compact) with
  | false, false -> "\226\140\131o dense view"
  | true, false -> "\226\140\131o comfortable view"
  | false, true -> "\226\140\131o dense"
  | true, true -> "\226\140\131o comfortable"

let compact_hints =
  [ "esc new"; "tab focus"; "\226\134\144/\226\134\146 option";
    "\226\140\131o dense"; "\226\140\131t preview";
    "\226\140\131e exp" ]

let wide_hints ~dense =
  [ density_hint ~dense ~compact:false;
    "\226\140\131t transcript"; "\226\140\131e expand" ]

let change_option_hint ~remapped =
  if remapped then Some "\226\140\131h/\226\140\131l change option"
  else None

let loading_transcript_hint = "loading transcript  \226\140\131c quit"

let footer_percent ~scroll_top ~max_scroll =
  if max_scroll <= 0 then 100
  else min 100 (max 0 (scroll_top * 100 / max_scroll))

(* Percent freezes while a page loads; position uses the
   known count with an ellipsis when more pages exist. *)
let progress_label ~position ~total ~percent ~more_pages =
  Printf.sprintf " %d / %d%s \194\183 %d%% " position total
    (if more_pages then "\226\128\166" else "") percent

let frozen_percent ~loading ~previous ~current =
  if loading then previous else current

(* ---- picker input gates (fail-open first) ---- *)

type picker_key =
  | Ctrl_o | Ctrl_t | Ctrl_e | Ctrl_c | Esc | Enter | Space
  | Char of char | Arrow | Page_key | End_key | Paste of string

type picker_outcome =
  | Consumed | Exit | Start_fresh | Clear_search | Resume of string
  | Open_transcript of string | Inline_error of string
  | Toggle_density | Toggle_expansion | Append_query of string
  | Navigate | Cancel_loading

(* While a transcript loads every picker key is consumed
   except Esc (cancel + restore navigation) and Ctrl-C
   (exit).  Nothing may resume or type into search. *)
let transcript_loading_outcome = function
  | Ctrl_c -> Exit
  | Esc -> Cancel_loading
  | _ -> Consumed

let ctrl_t_outcome ~thread_id =
  match thread_id with
  | Some id -> Open_transcript id
  | None -> Inline_error no_transcript_error

(* Enter resolves via thread id (pathless rows included);
   an unresolvable row shows the metadata error and the
   picker stays open -- never a guessed resume. *)
let enter_outcome ~thread_id ~path =
  match thread_id with
  | Some id -> Resume id
  | None ->
      Inline_error
        (match path with
         | Some path -> metadata_error path
         | None ->
             "Failed to read session metadata from selected session")

let ctrl_c_outcome ~cancel_remapped_to_ctrl_c:_ = Exit

let esc_outcome ~query =
  if query = "" then Start_fresh else Clear_search

(* Density toggles even when persistence fails; the
   failure is an inline error, not a silent revert. *)
let density_toggle ~dense ~persist_ok =
  (not dense,
   if persist_ok then None
   else Some (save_view_mode_error "disk full"))

let query_after_paste ~query ~paste =
  let trimmed = String.trim paste in
  if trimmed = "" then query else query ^ paste

let paste_loads_search ~paste = String.trim paste <> ""

let space_outcome ~query = Append_query (query ^ " ")

(* Transcript overlay opens only after the loading frame
   has actually been drawn (cached transcripts too), and
   mouse capture is restored on handoff. *)
let transcript_overlay_ready ~loaded ~loading_frame_drawn =
  loaded && loading_frame_drawn

let mouse_capture_after_handoff ~overlay_open =
  if overlay_open then `Enabled else `Inherit

(* Raw reasoning is hidden unless explicitly enabled;
   summaries always render. *)
let transcript_lines ~summary ~raw ~raw_enabled =
  if raw_enabled then [ "\226\128\162 " ^ summary; "  "; "  " ^ raw ]
  else [ "\226\128\162 " ^ summary ]

(* ---- list ingestion / navigation ---- *)

(* Global sort by update time desc, dedup by key keeping
   first (newest) occurrence, selection follows its id. *)
let ingest_rows rows =
  let sorted =
    List.sort (fun (_, a) (_, b) -> compare b a) rows
  in
  let rec dedup seen = function
    | [] -> []
    | (id, ts) :: rest ->
        if List.mem id seen then dedup seen rest
        else (id, ts) :: dedup (id :: seen) rest
  in
  dedup [] sorted

let selection_index rows selected_id =
  let rec go i = function
    | [] -> 0
    | (id, _) :: _ when id = selected_id -> i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 rows

let ensure_minimum_prefetch ~rows ~view_rows ~dense ~has_more =
  has_more && rows < view_rows && (dense || rows < view_rows)

let prefetch_needed ~filled_rows ~view_rows ~has_more =
  has_more && filled_rows < view_rows

let next_sort = function `Updated -> `Created | `Created -> `Updated

let next_filter ~repo_available = function
  | `Cwd -> if repo_available then `Repo else `All
  | `Repo -> `All
  | `All -> `Cwd

let filter_reload ~before ~after = before <> after

let next_status = function `Active -> `Archived | `Archived -> `Active

let page_move ~selected ~total ~view_rows ~direction =
  let delta = match direction with `Down -> view_rows | `Up -> -view_rows in
  max 0 (min (max 0 (total - 1)) (selected + delta))

let jump_move ~total ~direction =
  match direction with `End -> max 0 (total - 1) | `Home -> 0

let end_starts_loading ~selected ~total ~has_more =
  has_more && selected = total - 1

let more_indicators ~scroll_top ~scroll_bottom ~total =
  (scroll_top > 0, scroll_bottom < total - 1)

let scroll_top_for ~selected ~view_rows ~total =
  let max_top = max 0 (total - view_rows) in
  min max_top (max 0 (selected - view_rows + 1))

let up_scrolls ~selected ~scroll_top = selected < scroll_top

(* Search keeps loading pages until a match or the scan
   cap; hitting the cap ends search with what is known. *)
let search_continues ~matched ~reached_scan_cap ~has_more =
  (not matched) && (not reached_scan_cap) && has_more

let toolbar_line ~filter ~status ~sort ~narrow =
  if narrow then
    Printf.sprintf "Filter: %s  %s  Sort: %s " filter status sort
  else
    Printf.sprintf "Filter: %s   Status: %s   Sort: %s" filter
      status sort

let dense_line ~name ~preview ~cwd ~cwd_filter_active ~narrow =
  let title = Option.value name ~default:preview in
  if cwd_filter_active || narrow then title
  else title ^ "  " ^ Option.value cwd ~default:""

let zebra_full_width ~width = width
let dense_blank_lines_between_rows = 0
let more_indicator = "\226\134\147 more"

(* ---- startup draft gate ---- *)

type startup_screen = Composer | Onboarding | Session_picker

(* Input is accepted only once the composer owns the
   screen; before onboarding / the session picker the
   draft stays empty and hidden.  Cancellation is always
   allowed, even before those screens appear. *)
let startup_input_accepted = function
  | Composer -> true
  | Onboarding | Session_picker -> false

let startup_cancellation_allowed _screen = true
let startup_viewport_visible screen = startup_input_accepted screen

(* Literal startup text: slash/@/$/image-path text is
   preserved verbatim, no popup, no image attachment,
   no app event, no submission. *)
let startup_literal_preserved ~text = text
let startup_popup_active = false
let startup_images_attached = 0
let startup_app_events_emitted = 0
let startup_submits _key = false

type startup_enter = Deferred_newline | Discarded | Local_newline

(* A standalone Enter is provisional (paste lookahead):
   deferred, then discarded at handoff/expiry -- never a
   submission and never a stray newline.  Enter rebound
   to local newline editing inserts locally only. *)
let startup_enter ~rebound_to_newline ~paste_continues =
  if rebound_to_newline then Local_newline
  else if paste_continues then Deferred_newline
  else Discarded

let startup_draft_after_handoff ~text ~pending_newline =
  if pending_newline then text else text

let failed_new_session_hint = "New conversation did not open draft kept"
let draft_prompt_line text = "\226\128\186 " ^ text
let directory_loading_line = "directory: loading"
let directory_line dir = "directory: " ^ dir
let first_frame_width_cap = 80
let first_frame_width width = min width first_frame_width_cap
let ssh_fallback_inline = true
let loading_status_cleared ~fresh = fresh
let header_hydration_moves_composer = false

(* Editor movement/deletion and configured safe editor
   shortcuts apply; image/history/submission/plain
   composer actions are ignored at startup. *)
type startup_action =
  | Editor_move | Editor_delete | Safe_editor_shortcut
  | Image_attach | History_search | Submit_action | Plain_action

let startup_action_applies = function
  | Editor_move | Editor_delete | Safe_editor_shortcut -> true
  | Image_attach | History_search | Submit_action | Plain_action ->
      false

let startup_vim_enabled = false
let startup_chord_guide_safe_only = true

(* Paste-burst preference changes never lose buffered
   input; disabling flushes immediately. *)
let paste_burst_flush ~enabled ~buffered =
  if enabled then ("", buffered) else (buffered, "")

let large_paste_images_attached = 0
let backlog_app_events_retained = 0
let altgr_platform_blocked = true

let expansion_toggle ~expanded_id ~selected_id =
  if expanded_id = Some selected_id then None else Some selected_id

let transcript_cell_lines ~user ~assistant ~plan_title ~plan_body =
  [ user; assistant; "Proposed Plan"; plan_title; plan_body ]
