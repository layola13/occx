(* Session resume cwd resolution, archived session start,
   transcript footer, history reveal scroll and transcript
   mutation retention surface.  Upstream: session_resume.rs
   (6 residual declarations), session_start.rs (6),
   transcript_view/footer.rs (6), transcript_view/
   history_scroll.rs (6) and transcript_view/mutations.rs
   (6) non-test bodies at 52baeae.  Host app/terminal
   effects are explicit plans; constants, wording and
   guard order follow upstream.  ococ overlap: mini/
   tui_message shapes registered only; no replacement. *)

(* Upstream declarations transcribed: ResumeCwdContext,
   needs_prompt, effective_resume_cwd_mode,
   validate_resume_target, read_session_cwd,
   resolve_cwd_for_resume_or_fork, SessionStartAction,
   SessionStartConfig, complete_session_start,
   cancel_session_start, session_start_error,
   archived_session_guidance, markdown_mark_hint,
   footer_with_navigation, status_line_with_navigation,
   loading_in_footer, is_loading_history, navigation_line,
   REVEAL_DURATION, LOADING_MESSAGE, waiting_for_older_page,
   reveal_pending, reveal_older_page,
   advance_history_scroll, rebind_observed_live_revision,
   sync_history_tail, retain_before_regroup, hide_prompts,
   prepend_snapshot_history, extend_cells *)

(* ---- session_resume.rs ---- *)

type resume_cwd_context = {
  rcc_current_cwd : string;
  rcc_remembered_current_cwd : string;
  rcc_allow_remember_current : bool;
  rcc_mode : string option;
}

(* needs_prompt only when no mode is configured and the
   history cwd differs after normalization. *)
let needs_prompt context ~history_cwd ~cwds_differ =
  context.rcc_mode = None
  && (match history_cwd with
      | Some cwd -> cwds_differ context.rcc_current_cwd cwd
      | None -> false)

(* An explicit cwd override forces Current mode. *)
let effective_resume_cwd_mode ~configured_mode ~cwd_override =
  if cwd_override <> None then Some "Current"
  else configured_mode

(* validate_resume_target: unavailable metadata preserves
   existing behavior; Guardian review threads cannot
   resume, with a parent hint when known. *)
let validate_resume_target ~thread_read_ok
    ~is_guardian_review ~parent_thread_id =
  if not thread_read_ok then Ok ()
  else if is_guardian_review then
    Error
      ("Cannot resume a Guardian review thread."
       ^ (match parent_thread_id with
          | Some parent ->
              Printf.sprintf
                "\nResume its parent session instead: codex \
                 resume %s"
                parent
          | None -> ""))
  else Ok ()

(* read_session_cwd warns and yields None on failure. *)
let read_session_cwd = function
  | Ok cwd -> Some cwd
  | Error _ -> None

type resolve_cwd_outcome =
  | Continue of string option
  | Continue_after_prompt of string
  | Exit_prompt

(* resolve_cwd_for_resume_or_fork: Current uses the
   remembered cwd; Session without a recorded cwd errors;
   differing cwds prompt (auth may be stale after), exit
   propagates; otherwise the history cwd wins. *)
let resolve_cwd_for_resume_or_fork context ~history_cwd
    ~cwds_differ ~prompt_outcome =
  if context.rcc_mode = Some "Current" then
    Ok (Continue (Some context.rcc_remembered_current_cwd))
  else
    match history_cwd with
    | None ->
        if context.rcc_mode = Some "Session" then
          Error
            "failed to determine the working directory \
             recorded for the selected session"
        else Ok (Continue None)
    | Some history_cwd ->
        if needs_prompt context ~history_cwd:(Some history_cwd)
             ~cwds_differ
        then
          Ok
            (match prompt_outcome with
             | Some selected -> Continue_after_prompt selected
             | None -> Exit_prompt)
        else Ok (Continue (Some history_cwd))

(* ---- session_start.rs ---- *)

type session_start_action = Resume_action | Fork_action

let session_start_verb = function
  | Resume_action -> "resume"
  | Fork_action -> "fork"

type session_start_config = {
  ssc_config : string;
  ssc_local_settings : string;
}

(* complete_session_start: backend check, success passes;
   only an archived error for the requested ID prompts
   (an unrelated failure never unarchives); cancel goes to
   the command center, quit exits, unarchive retries by ID
   with the first attempt's config and presentation. *)
let complete_session_start_plan ~initial_ok
    ~is_archived_error ~choice =
  if initial_ok then `Started
  else if not is_archived_error then `Start_error
  else
    match choice with
    | "Cancel" -> `Command_center
    | "Quit" -> `Exit
    | _ -> `Unarchive_then_retry_by_id

let unarchive_error thread_id =
  "Failed to unarchive session " ^ thread_id

(* cancel_session_start shuts the server down, warning on
   failure, and returns default exit info. *)
let cancel_session_start_plan =
  [ "shutdown (warn on error)"; "AppExitInfo::default" ]

(* archived_session_guidance extracts from "session " up to
   the error code suffix, requiring the unarchive hint. *)
let archived_session_guidance error =
  let find_substring needle =
    let nlen = String.length needle in
    let rec go i =
      if i + nlen > String.length error then None
      else if String.sub error i nlen = needle then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_substring "session " with
  | None -> None
  | Some start ->
      let message =
        String.sub error start (String.length error - start)
      in
      let contains needle =
        let nlen = String.length needle in
        let rec go i =
          i + nlen <= String.length message
          && (String.sub message i nlen = needle || go (i + 1))
        in
        go 0
      in
      if not (contains " is archived. Run `codex unarchive ")
      then None
      else
        let cut =
          let needle = " (code " in
          let nlen = String.length needle in
          let rec go i =
            if i + nlen > String.length message then
              String.length message
            else if String.sub message i nlen = needle then i
            else go (i + 1)
          in
          go 0
        in
        Some (String.sub message 0 cut)

(* session_start_error prefers the archived guidance
   verbatim, else labels the target. *)
let session_start_error ~action ~target_label ~error =
  match archived_session_guidance error with
  | Some message -> message
  | None ->
      Printf.sprintf "Failed to %s session from %s: %s" action
        target_label error

(* Archived detection: structured errorType/threadId, or
   guidance prefixed with the requested session. *)
let is_archived_session_error ~structured_type
    ~structured_thread ~thread_id ~error =
  if structured_type = Some "thread_archived" then
    structured_thread = Some thread_id
  else
    match archived_session_guidance error with
    | Some message ->
        let prefix =
          Printf.sprintf "session %s is archived. " thread_id
        in
        String.length message >= String.length prefix
        && String.sub message 0 (String.length prefix) = prefix
    | None -> false

(* ---- transcript_view/footer.rs ---- *)

(* markdown_mark_hint needs both a block label and the
   pager mark binding. *)
let markdown_mark_hint ~block_label ~mark_label =
  match (block_label, mark_label) with
  | Some label, Some mark ->
      Some (Printf.sprintf "%s mark %s" mark label)
  | _ -> None

(* Footer precedence: copy mode, search, dot footer (unless
   yanking), select mode hint ladders, selected text,
   reading search, activity disclosure, then pending/
   unseen/return status.  Loading yields to the top row. *)
let footer_precedence =
  [ "copy_mode"; "search"; "dot"; "select_mode";
    "selected_text"; "search_reading"; "activity";
    "pending_unseen_return" ]

let copy_mode_footer label =
  ( "Copy " ^ String.lowercase_ascii label,
    "\xe2\x86\x91/\xe2\x86\x93/j/k select \xc2\xb7 g/G ends \
     \xc2\xb7 enter copy \xc2\xb7 esc close",
    "Keyboard" )

(* A mouse-down anchor with no movement is not a selection:
   source positions compare, not wrapped rows. *)
let has_selected_text ~start ~end_ = start <> end_

let select_mode_hint_ladders =
  [ ( "yanking",
      [ "Loading older lines to copy \xc2\xb7 esc cancel";
        "Loading\xe2\x80\xa6 \xc2\xb7 esc cancel"; "esc cancel";
        "esc" ] );
    ( "yank_motion",
      [ "y copy line \xc2\xb7 h/l/w/b/e/0/$ copy text \xc2\xb7 \
         j/k/g/G copy lines \xc2\xb7 esc cancel";
        "y copy line \xc2\xb7 w/b/e/0/$ copy text \xc2\xb7 j/k \
         copy lines \xc2\xb7 esc cancel";
        "y copy line \xc2\xb7 esc cancel"; "esc cancel" ] );
    ( "table_text",
      [ "arrows/hjkl move in cell \xc2\xb7 o swap \xc2\xb7 y \
         copy \xc2\xb7 v/esc clear";
        "arrows move \xc2\xb7 y copy \xc2\xb7 esc clear";
        "y copy \xc2\xb7 esc clear"; "esc clear" ] );
    ( "table_cells",
      [ "arrows/hjkl extend cells \xc2\xb7 tab expand to table \
         \xc2\xb7 v mark text \xc2\xb7 o swap \xc2\xb7 y copy \
         \xc2\xb7 esc clear";
        "arrows extend \xc2\xb7 v mark text \xc2\xb7 y copy";
        "v mark text \xc2\xb7 y copy"; "esc clear" ] ) ]

let selection_hint_ladder ~copy_label =
  [ Printf.sprintf
      "%s copy \xc2\xb7 enter copy & follow \xc2\xb7 esc clear"
      copy_label;
    "enter copy & follow \xc2\xb7 esc clear";
    "enter copy+\xe2\x86\x93 \xc2\xb7 esc"; "esc clear" ]

(* status_line_with_navigation: loading shimmers with
   unseen/navigation suffixes; failed history offers the
   retry key; partial notes earlier messages; unseen
   activity prefixes. *)
let status_line_parts ~loading ~history ~unseen ~navigation
    ~has_selection =
  if loading then
    [ "\xe2\x86\x91 Loading earlier messages\xe2\x80\xa6" ]
    @ (if unseen then [ " \xc2\xb7 New activity" ] else [])
    @ (if navigation <> "" then [ " \xc2\xb7 " ^ navigation ]
       else [])
  else if has_selection && history = "Failed" then
    [ navigation; " \xc2\xb7 Retry: beginning" ]
  else
    let history_part =
      match history with
      | "Failed" -> [ "Retry history: beginning.  " ]
      | "Partial" -> [ "Earlier messages available.  " ]
      | _ -> []
    in
    let activity =
      if unseen then
        if history_part = [] && navigation = "" then
          "New activity"
        else "New activity \xc2\xb7 "
      else ""
    in
    [ activity ] @ history_part @ [ navigation ]

let is_loading_history history =
  history = "LoadingOlder" || history = "LoadingBeginning"

(* The footer shows loading only when the top label is
   absent, or while waiting in a one-row area. *)
let loading_in_footer ~history ~loading_area_empty
    ~waiting ~area_height =
  is_loading_history history && loading_area_empty
  && ((not waiting) || area_height <= 1)

(* navigation_line styles only explicit key prefixes of
   trusted hints: known action suffixes split key from
   prose, mark/expand targets may be several words, bare
   esc is a key, unknown segments stay dim.  Never apply
   to transcript or query text. *)
let navigation_actions =
  [ " copy & follow"; " copy & latest"; " copy line";
    " copy lines"; " copy text"; " open link";
    " clear selection"; " copy+\xe2\x86\x93"; " extend cells";
    " extend"; " expand"; " shrink"; " move in cell"; " move";
    " ends"; " page"; " mark"; " find"; " swap"; " previous";
    " accept"; " cancel"; " older"; " newer"; " latest";
    " retry"; " select"; " copy"; " clear"; " next"; " close" ]

let navigation_line hint =
  let ends_with suffix =
    String.length hint >= String.length suffix
    && String.sub hint
         (String.length hint - String.length suffix)
         (String.length suffix)
       = suffix
  in
  match List.find_opt ends_with navigation_actions with
  | Some action ->
      [ ( String.sub hint 0
            (String.length hint - String.length action),
          "key" );
        (action, "dim") ]
  | None ->
      let find_last needle =
        let nlen = String.length needle in
        let rec go i found =
          if i + nlen > String.length hint then found
          else
            go (i + 1)
              (if String.sub hint i nlen = needle then Some i
               else found)
        in
        go 0 None
      in
      (match
         match find_last " mark " with
         | Some _ as found -> found
         | None -> find_last " expand to "
       with
       | Some at ->
           [ (String.sub hint 0 at, "key");
             ( String.sub hint at (String.length hint - at),
               "dim" ) ]
       | None ->
           if hint = "esc" then [ (hint, "key") ]
           else [ (hint, "dim") ])

(* ---- transcript_view/history_scroll.rs ---- *)

let reveal_duration_ms = 240
let loading_message = "Loading earlier messages\xe2\x80\xa6"

type history_scroll =
  | Scroll_idle
  | Scroll_prefetch
  | Scroll_waiting
  | Scroll_revealing of {
      first : int;
      distance : int;
      moved : int;
    }

let waiting_for_older_page = function
  | Scroll_waiting -> true
  | _ -> false

let reveal_pending = function
  | Scroll_revealing { moved = 0; _ } -> true
  | _ -> false

(* Loading label: centered width+10 by 3, bordered only
   when it fits with 4 spare columns, else one row. *)
let loading_label_geometry ~message_width ~region_height
    ~region_width =
  if region_height = 3 && region_width >= message_width + 4
  then (message_width + 10, 3, true)
  else (message_width + 10, min region_height 1, false)

(* reveal_older_page only for a waiting reader; partial
   history lands on the first non-empty inserted cell (a
   notice can stay above a fork), the final page on the
   header; distance sums wrapped rows to the old anchor;
   reduced motion jumps after one draw. *)
let reveal_first ~history_partial ~inserted_nonempty =
  if history_partial then inserted_nonempty else Some 0

let reveal_distance ~row_counts ~anchor_row =
  List.fold_left ( + ) anchor_row row_counts

let reveal_scroll_distance ~animated ~distance =
  if animated then distance else 0

(* advance_history_scroll eases with smoothstep over
   240ms, fills the label space with real rows, and jumps
   to the actual top at completion even after rewrap. *)
let reveal_eased t =
  let t = min 1.0 t in
  t *. t *. (3.0 -. (2.0 *. t))

let reveal_target ~distance ~elapsed_ms ~loading_height =
  let t =
    float_of_int elapsed_ms /. float_of_int reveal_duration_ms
  in
  max
    (int_of_float
       (Float.round (float_of_int distance *. reveal_eased t)))
    loading_height

let advance_history_scroll_plan ~distance ~target ~moved =
  if target >= distance then `Jump_to_first
  else if target > moved then `Scroll_up (target - moved)
  else `Wait

(* ---- transcript_view/mutations.rs ---- *)

(* Rebinding an observed revision rebuilds layout without
   counting reflow as new output; the key stops being
   cacheable. *)
let rebind_observed_live_revision ~key_revision ~observed
    ~updated =
  if key_revision = Some observed then
    (Some updated, false)
  else (key_revision, true)

(* sync_history_tail: unseen activity only when not
   following and visible rows arrived after the old tail;
   following clears it. *)
let sync_history_tail ~following ~last_tail ~tail
    ~visible_after_old_tail ~unseen =
  let unseen =
    if (not following) && last_tail <> None && last_tail <> tail
    then unseen || visible_after_old_tail
    else unseen
  in
  (tail, if following then false else unseen)

(* retain_before_regroup snapshots the original order when
   searching or reading inside the regrouped range, unless
   a snapshot already holds it. *)
let retain_before_regroup ~has_snapshot ~searching
    ~reading_in_range =
  (not has_snapshot) && (searching || reading_in_range)

(* Group joins retain displayed/searched/pinned/reading
   groups; unseen groups splice into the snapshot. *)
let replace_group_retains ~searching ~visible ~pinned
    ~reading =
  searching || visible || pinned || reading

(* hide_prompts removes by identity across held, saved and
   selection snapshots, rematching rebuilt cells; a
   selection touching removed keys discards, a moved
   selection losing cells drops its pointer. *)
let hide_prompts_selection_outcome ~start_removed
    ~end_removed ~moved ~cells_changed =
  if start_removed || end_removed then `Discard_selection
  else if moved && cells_changed then `Drop_pointer
  else `Keep

(* prepend_snapshot_history extends only with the inserted
   older page: aligned saved search first, then the main
   snapshot, else the painted revision. *)
let prepend_snapshot_target ~saved_aligned ~has_snapshot
    ~has_painted ~inserted_empty =
  if inserted_empty then `None
  else if has_snapshot then `Snapshot
  else if saved_aligned then `Saved_then_painted
  else if has_painted then `Painted
  else `None

(* extend_cells splices only unseen older cells after the
   last retained prefix/preceding cell; none unseen is an
   empty retained range. *)
let extend_cells ~previous_keys ~inserted_keys
    ~boundary_index =
  let older =
    List.filter
      (fun key -> not (List.mem key previous_keys))
      inserted_keys
  in
  if older = [] then (previous_keys, (0, 0))
  else
    let index =
      match boundary_index with
      | Some index -> index + 1
      | None -> 0
    in
    let before =
      List.filteri (fun i _ -> i < index) previous_keys
    in
    let after =
      List.filteri (fun i _ -> i >= index) previous_keys
    in
    (before @ older @ after, (index, index + List.length older))
