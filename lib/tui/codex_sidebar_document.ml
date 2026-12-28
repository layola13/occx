(* Sidebar document orchestration, round 21:
   app/sidebar_document.rs (1604) + sidebar_document/
   {desktop_request 178, diff 175, footer 83,
   image_actions 77, open_error 129, path_actions 391,
   watch 463} semantics.  Transcription only (hard rule).
   ococ reuse (header-named, no dune dep): mini/mini_live,
   tui_notty paint/events/mouse/image lifecycle,
   tui_input editor/selection/search, tui_dialog picker,
   permission.ml hybrid confirmation shape, tui_util
   width/grapheme, tui_message markdown/diff kernel.
   ococ has no document tab/watch/desktop-request/diff
   tab; new-written codex surface reusing sidebar_chooser_tabstrip
   directory + precision_sidebar_file_image file/image plans.  Estimate:
   0 lines moved.  Approximations: PathUri/Uuid/BackendId
   strings, TranscriptView/HistoryCell injected flags,
   async fs/watch/desktop as plans, Style as tags,
   textwrap approximated by greedy wrap. *)
module B = Codex_sidebar_chooser_tabstrip
module S = Codex_sidebar_orchestration

let max_model_documents = 8
let max_source_bytes = 1024 * 1024
let max_source_lines = 10_000
let folder_timeout_secs = 3
let folder_max_entries = 2048
let folder_max_name_bytes = 1024 * 1024
let desktop_deadline_secs = 10
let desktop_feedback_secs = 4
let copy_feedback_secs = 5
let diff_lines_per_chunk = 128
let poll_interval_secs = 3
let windows_poll_deadline_secs = 5
let selection_tick_ms = 45

type origin = User of { focus : bool } | Model

type access = Access_user | Access_model of { load_pending : bool }

type preview_target =
  | Target_folder
  | Target_file of (int * int option * (int * int option) option) option
    (* start line, start column, end (line, column) *)
  | Target_unknown

let target_location = function
  | Target_file loc -> loc
  | Target_folder | Target_unknown -> None

type folder_visit = {
  visit_path : string;
  visit_original : string;
  visit_choice : int;
  visit_scroll : B.chooser_scroll;
}

type source =
  | Source_file of { thread : string; original_path : string;
                     cloud_root : (string * string) option }
  | Source_diff of { diff_thread : string option;
                     diff_pending : string option }

type doc_state =
  | Loading of { started_ms : int; position : string option }
  | Failed of { error : string; error_kind : error_kind;
                position : string option }
  | Image
  | Directory_state of B.directory
  | Ready of { has_interaction : bool; select_mode : bool;
               search_editing : bool; document_links : bool;
               has_target : bool; source_text : string }

and error_kind =
  | Manual_open
  | Preview_invalid_utf8 | Preview_binary | Preview_windows
  | Preview_other of string
  | Io_permission_denied
  | Windows_preview of string
  | Typed_server of { method_ : string; message : string }
  | Generic_error

type document = {
  source : source;
  parents : folder_visit list;
  row_parent_identity : (int * int) option;
  path : string;
  watch_request : string option;
  backend : string;
  link : int option;
  target : preview_target;
  highlight_dismissed : bool;
  state : doc_state;
  access : access;
  path_scroll : int option;
  desktop : desktop_request;
}

and desktop_request =
  | Desktop_idle
  | Desktop_pending of { deadline_ms : int }
  | Desktop_finished of { outcome : (unit, string) result;
                          expires_ms : int }

let is_diff d =
  match d.source with Source_diff _ -> true | _ -> false

let is_cloud_file d =
  match d.source with
  | Source_file { cloud_root = Some _; _ } -> true
  | _ -> false

let basename path =
  match S.split_path_parts path with
  | name :: _ when name <> "" -> Some name
  | _ -> None

let title d = Option.value (basename d.path) ~default:""

let same_file d ~path ~root ~same_document_path =
  match d.source with
  | Source_diff _ -> false
  | Source_file { cloud_root; _ } ->
      (match cloud_root, root with
       | None, None -> same_document_path d.path path
       | Some (env_a, root_a), Some (env_b, root_b) ->
           env_a = env_b && root_a = root_b && d.path = path
       | _ -> false)

let remember_file opened path ~same_document_path =
  if List.exists (fun p -> same_document_path p path) opened
  then opened else opened @ [ path ]

type file_action =
  | Desktop_action of string (* local file tag *) * string
  | Open_entry of int
  | Back
  | Copy_path
  | Toggle_path

let path_key ~kind_press ~plain_c ~plain_p =
  if not kind_press then None
  else if plain_c then Some Copy_path
  else if plain_p then Some Toggle_path
  else None

let path_actions_available d =
  if is_diff d then false
  else
    match d.state with
    | Ready r -> d.link = None && not r.has_interaction
    | _ -> true

let can_go_back d =
  d.parents <> [] && d.path_scroll = None
  && path_actions_available d

let back_key_available d ~directory_backspace_unbound
    ~footer_backspace_available =
  can_go_back d
  && (match d.state with
      | Directory_state _ -> directory_backspace_unbound
      | _ -> footer_backspace_available)

let directory_of d =
  match d.state with
  | Directory_state dir when d.path_scroll = None -> Some dir
  | _ -> None

let link_view_available d =
  if d.path_scroll <> None then false
  else
    match d.state with
    | Ready r -> not r.select_mode
    | _ -> false

let allows_tab_shortcut d ~key_is_esc ~desktop_pending
    ~scroll_cancel_pressed =
  if desktop_pending && key_is_esc then false
  else if d.path_scroll <> None
          && (key_is_esc || scroll_cancel_pressed) then false
  else
    match d.state with
    | Ready r ->
        (not r.has_interaction)
        && ((not key_is_esc)
            || (d.link = None && not r.has_target))
    | _ -> true

let is_select_mode d =
  match d.state with Ready r -> r.select_mode | _ -> false

let is_search_editing d =
  match d.state with Ready r -> r.search_editing | _ -> false

let opens_live_on_enter d ~enter_owned =
  match d.access with
  | Access_user -> false
  | Access_model _ ->
      (match d.state with
       | Ready _ | Image -> d.link = None && not enter_owned
       | Failed { error_kind = Manual_open; _ } -> true
       | Failed _ | Loading _ | Directory_state _ -> false)

let is_model_snapshot d =
  (match d.access with Access_model _ -> true | _ -> false)
  && (match d.state with Ready _ | Image -> true | _ -> false)

let model_loading d =
  match d.access with
  | Access_model { load_pending } -> load_pending
  | Access_user -> false

let position_of d =
  match d.state with
  | Ready _ -> Some "ready-position"
  | Loading { position; _ } -> position
  | Failed { position; _ } -> position
  | Image | Directory_state _ -> None

let connection_replaced d =
  let d =
    { d with watch_request = None;
             access =
               (match d.access with
                | Access_model _ ->
                    Access_model { load_pending = false }
                | a -> a) }
  in
  if is_cloud_file d
     || (match d.state with Loading _ -> true | _ -> false)
  then
    { d with state =
        Failed { error =
                   "Connection changed. Reopen this file to try again.";
                 error_kind = Generic_error; position = None } }
  else d

(* navigate: folder visits stay within tab. *)
type navigate_result =
  | Navigate_noop
  | Navigate_open of { document : document;
                       target : preview_target;
                       remember : string option }
  | Navigate_back of { document : document;
                       target : preview_target }

let join_path base name =
  if base = "" then name
  else if String.ends_with ~suffix:"/" base then base ^ name
  else base ^ "/" ^ name

let navigate d action ~now_ms =
  match d.source, action, d.state with
  | Source_diff _, _, _ -> Navigate_noop
  | Source_file _, Open_entry index, Directory_state dir ->
      (match B.directory_visible_entry dir index with
       | None -> Navigate_noop
       | Some (is_file, name) ->
           let child = join_path d.path name in
           let target =
             if is_file then Target_file None else Target_folder
           in
           let original =
             match d.source with
             | Source_file f -> join_path f.original_path name
             | Source_diff _ -> name
           in
           let source =
             match d.source with
             | Source_file f ->
                 Source_file { f with original_path = original }
             | s -> s
           in
           Navigate_open
             { document =
                 { d with source;
                          parents =
                            d.parents
                            @ [ { visit_path = d.path;
                                  visit_original =
                                    (match d.source with
                                     | Source_file f ->
                                         f.original_path
                                     | Source_diff _ -> "");
                                  visit_choice = index;
                                  visit_scroll = dir.B.dir_scroll } ];
                          row_parent_identity =
                            Some dir.B.identity;
                          path = child;
                          state = Loading { started_ms = now_ms;
                                            position = None };
                          path_scroll = None };
               target;
               remember = if is_file then Some child else None })
  | Source_file f, Back, _ ->
      (match List.rev d.parents with
       | [] -> Navigate_noop
       | visit :: rest_rev ->
           Navigate_back
             { document =
                 { d with source =
                     Source_file
                       { f with original_path =
                           visit.visit_original };
                          parents = List.rev rest_rev;
                          row_parent_identity = None;
                          path = visit.visit_path;
                          state =
                            Directory_state
                              (B.directory_returning
                                 (basename d.path)
                                 visit.visit_choice
                                 visit.visit_scroll);
                          path_scroll = None };
               target = Target_folder })
  | _ -> Navigate_noop

(* ---- loaded / source limits ---- *)

type content_result =
  | Content_directory of (int * int) * (bool * string) list
  | Content_image
  | Content_text of string
  | Content_error of string * error_kind

let lines_of s =
  if s = "" then []
  else
    let parts = String.split_on_char '\n' s in
    match List.rev parts with
    | "" :: rest -> List.rev rest
    | _ -> parts

let is_markdown_title t =
  List.exists
    (fun ext -> String.ends_with ~suffix:ext
                  (String.lowercase_ascii t))
    [ ".md"; ".markdown"; ".mdx" ]

let loaded d result =
  let d =
    { d with access =
        (match d.access with
         | Access_model _ -> Access_model { load_pending = false }
         | a -> a) }
  in
  let position = position_of d in
  let state, target =
    match result with
    | Content_directory (identity, entries) ->
        let dir =
          match d.state with
          | Directory_state prev -> prev
          | _ -> B.directory_default
        in
        let dir = B.directory_replace
                    { dir with B.identity = identity } entries in
        (Directory_state dir, Target_folder)
    | Content_image -> (Image, d.target)
    | Content_error (error, kind) ->
        (Failed { error; error_kind = kind; position }, d.target)
    | Content_text source ->
        let unchanged =
          match d.state with
          | Ready r -> r.source_text = source
          | _ -> false
        in
        if unchanged then (d.state, d.target)
        else
          let code =
            target_location d.target <> None
            || not (is_markdown_title (title d))
          in
          let cloud_markdown = (not code) && is_cloud_file d in
          if (code || cloud_markdown)
             && String.length source > max_source_bytes
          then
            (Failed { error = "Source preview limit is 1 MiB";
                      error_kind = Generic_error; position },
             d.target)
          else
            let n_lines = List.length (lines_of source) in
            if (code && n_lines > max_source_lines)
               || (cloud_markdown && n_lines > max_source_lines)
            then
              (Failed
                 { error =
                     Printf.sprintf
                       "Source preview limit is %d lines"
                       max_source_lines;
                   error_kind = Generic_error; position },
               d.target)
            else
              (Ready { has_interaction = false;
                       select_mode = false;
                       search_editing = false;
                       document_links = not (is_diff d);
                       has_target =
                         target_location d.target <> None
                         && not d.highlight_dismissed;
                       source_text = source },
               d.target)
  in
  let d = { d with state; target;
                   link =
                     (match result with
                      | Content_text _ -> None
                      | _ -> d.link) } in
  match state with
  | Failed _ -> d
  | _ -> { d with row_parent_identity = None }

let line_starts source =
  let rec go start = function
    | [] -> []
    | line :: rest ->
        start :: go (start + String.length line + 1) rest
  in go 0 (lines_of source)

type document_target = {
  first_line : int;
  last_line : int;
  offset : int;
  mark_column : bool;
}

(* source_target: clamp line, column char index ->
   grapheme boundary at or before column.  Byte offsets
   approximated on UTF-8 lead bytes (grapheme engine
   injected upstream). *)
let source_target source starts loc =
  match loc with
  | None -> None
  | Some (start_line, start_col, end_) ->
      let n = List.length starts in
      if n = 0 then None
      else
        let index = min (max 0 (start_line - 1)) (n - 1) in
        let start = List.nth starts index in
        let line = List.nth (lines_of source) index in
        let col_chars = Option.value start_col ~default:1 - 1 in
        let rec byte_of_char i chars =
          if chars <= 0 || i >= String.length line then i
          else
            let b = Char.code line.[i] in
            let step =
              if b < 0x80 then 1
              else if b < 0xE0 then 2
              else if b < 0xF0 then 3 else 4
            in byte_of_char (min (String.length line) (i + step))
                 (chars - 1)
        in
        let column = byte_of_char 0 col_chars in
        Some { first_line = index + 1;
               last_line =
                 (match end_ with
                  | Some (end_line, _) -> min end_line n
                  | None -> index + 1);
               offset = start + column;
               mark_column = end_ = None || start_col <> None }

let go_to_decision d target =
  let location = target_location target in
  let restore_markdown =
    location = None && target_location d.target <> None
    && is_markdown_title (title d)
  in
  if restore_markdown
     || (location <> None
         && (match d.state with
             | Ready r -> not (String.contains r.source_text '\n')
                          && false
             | _ -> false))
  then `Reload_text
  else if location <> None then `Jump_target
  else `Set_target

(* ---- decode / model load ---- *)

let decode_decision ~is_image_path ~image_decode_ok
    ~preview_text_ok =
  if not is_image_path then
    if preview_text_ok then `Text else `Error
  else if image_decode_ok then `Image
  else if preview_text_ok then `Text_fallback
  else `Image_error

let load_model_decision ~cancelled ~read_ok =
  if cancelled then Error "Preview closed"
  else if read_ok then Ok `Decode else Error "read failed"

(* ---- open orchestration ---- *)

let document_preview_available ~conversation_focus
    ~chooser_available ~cloud ~supports_previews
    ~supports_windows_tabs ~displayed =
  conversation_focus && chooser_available
  && (cloud || supports_previews || supports_windows_tabs)
  && displayed <> None

let can_open_on_desktop ~offline ~pending_resets ~remote
    ~thread_backend ~server_backend ~only_local_envs
    ~can_use_local_desktop =
  (not offline) && pending_resets = 0 && not remote
  && thread_backend = Some server_backend
  && only_local_envs && can_use_local_desktop

let document_request_is_current ~preview_available
    ~has_preview_workspace ~displayed ~focused ~source
    ~passive_thread =
  preview_available && has_preview_workspace
  && displayed = Some focused
  && (focused = source || passive_thread = Some source)

let open_transcript_link_decision ~transcript_action
    ~has_cwd ~request_current ~desktop_ok ~resolve_ok =
  if transcript_action && has_cwd && request_current
     && desktop_ok && resolve_ok
  then `Desktop_with_fallback else `Queue_document_open

type existing_decision =
  | Existing_return_none
  | Existing_reuse of string
  | Existing_remove_and_create
  | Existing_create

let existing_compatible ~target ~doc_target ~doc_is_directory =
  match target with
  | Target_folder -> doc_target = Target_folder
  | Target_file _ -> doc_target <> Target_folder
  | Target_unknown ->
      doc_target <> Target_folder || doc_is_directory

let existing_decision ~origin ~access ~state_is_failed
    ~state_is_directory ~source_thread ~source
    ~target_has_location =
  match origin, access with
  | User { focus = false }, _ -> Existing_return_none
  | User { focus = true }, Access_user when not state_is_failed ->
      Existing_reuse "go_to_or_resubscribe"
  | Model, Access_user when source_thread = Some source ->
      if state_is_directory then Existing_return_none
      else Existing_reuse
             (if target_has_location then "go_to" else "keep")
  | Model, Access_user -> Existing_return_none
  | _ -> Existing_remove_and_create

let model_document_limit_reached ~model_count =
  model_count >= max_model_documents

let model_limit_warning =
  "Close a model-opened sidebar tab to open another model preview."

let remember_on_open ~access ~cloud_root ~target =
  access = Access_user && cloud_root = None
  && target <> Target_folder

let refresh_visible_snapshot_decision d ~server_backend
    ~visible_is_this =
  visible_is_this && d.backend = server_backend
  && ((is_cloud_file d
       && (match d.state with Loading _ -> false | _ -> true))
      || (match d.state with Directory_state _ -> true | _ -> false)
      || d.watch_request <> None)

let open_resolved_decision ~focus ~chooser_focus_sidebar =
  if not focus then `Schedule_frame
  else if chooser_focus_sidebar then `Activate_tab
  else `Follow_link

(* ---- paint plan ---- *)

type paint_plan = {
  snapshot_banner : bool;
  open_live_hint : bool;
  path_actions : bool;
  footer_limit : int;
  back_hint : bool;
  body_kind : string;
  loading_label : string option;
  refreshing_label : bool;
  escape_label : string;
}

let footer_limit ~has_local_file = if has_local_file then 4 else 2

let paint_plan d ~body_height ~hint_active ~has_local_file
    ~resize_hint ~resize_preview ~refreshing =
  let snapshot = is_model_snapshot d && body_height > 1 in
  { snapshot_banner = snapshot;
    open_live_hint =
      snapshot && hint_active
      && opens_live_on_enter d ~enter_owned:false;
    path_actions =
      path_actions_available d && body_height > 2;
    footer_limit = footer_limit ~has_local_file;
    back_hint = can_go_back d;
    body_kind =
      (match d.state with
       | Directory_state _ -> "directory"
       | Image -> "image"
       | Loading _ -> "loading"
       | Failed _ -> "failed"
       | Ready _ -> "ready");
    loading_label =
      (match d.state with
       | Loading _ -> Some "Opening…"
       | _ -> None);
    refreshing_label = refreshing && resize_hint = None
                       && not resize_preview;
    escape_label =
      if d.link <> None then "clear link"
      else if (match d.state with
               | Ready r -> r.has_target | _ -> false)
      then "clear highlight" else "close" }

let snapshot_banner_text = "Snapshot"
let open_live_label = ("enter", "open live")
let back_label = "back"
let back_glyph = "⌫"
let close_label = "close"
let tabs_label = ("←/→", "tabs")
let refreshing_text = "Refreshing…"
let open_link_label = ("enter", "open link")
let link_label = ("Tab", "link")

let non_ready_footer_rows d ~body_height ~error_lines
    ~has_local_file =
  let limit = footer_limit ~has_local_file in
  match d.state with
  | Directory_state _ ->
      let reserved = min 2 (max 0 (body_height - 2)) in
      reserved
  | Image -> min limit (max 0 (body_height - 1))
  | Failed _ ->
      min limit (max 0 (body_height - min error_lines 65535))
  | Loading _ -> min 2 (max 0 (body_height - 1))
  | Ready _ -> 0

(* ---- footer.rs ---- *)

type pager_hints = Single_keys | With_chords

let reading_hints ~movement ~find_hint ~link_hint
    ~select_hint =
  (if movement = "" then []
   else [ (movement, "read") ])
  @ (match find_hint with
     | Some h -> [ (h, "find") ] | None -> [])
  @ (match link_hint with
     | Some h -> [ h ] | None -> [])
  @ (match select_hint with
     | Some h -> [ (h, "select") ] | None -> [])

let pager_binding_names =
  [ "jump_top"; "jump_bottom"; "scroll_up"; "scroll_down";
    "page_up"; "page_down"; "half_page_up";
    "half_page_down"; "find"; "find_transcript";
    "select_transcript" ]

let footer_paint_geometry ~body:(body : B.rect) ~line_count =
  let height = min line_count body.B.height in
  (B.rect body.B.x (B.rect_bottom body - height) body.B.width
     height,
   body.B.height - height)

(* ---- image_actions.rs ---- *)

let image_unavailable_message =
  "Image preview unavailable in this terminal"
let image_unavailable_short = "Image preview unavailable"
let image_button_width = 21

let wrap_words text width =
  if width <= 0 then []
  else
    let words = String.split_on_char ' ' text in
    let rec go lines cur = function
      | [] -> List.rev (if cur = "" then lines else cur :: lines)
      | w :: rest ->
          let cand = if cur = "" then w else cur ^ " " ^ w in
          if String.length cand <= width then go lines cand rest
          else go (cur :: lines) w rest
    in go [] "" words

let image_message_lines ~width ~height =
  if width >= String.length image_unavailable_message then
    wrap_words image_unavailable_message width
  else if height = 1 then
    wrap_words image_unavailable_short width
  else
    wrap_words image_unavailable_message
      (min width (String.length image_unavailable_short))

let image_actions_layout ~area:(area : B.rect) ~button_count =
  let lines =
    image_message_lines ~width:area.B.width ~height:area.B.height
  in
  let spare =
    max 0 (area.B.height - List.length lines - button_count)
  in
  let buttons =
    if area.B.width < image_button_width || spare = 0 then 0
    else button_count
  in
  let between = if buttons > 1 && spare >= 3 then 1 else 0 in
  let padding = min 4 (min spare 5 - between) in
  (lines, buttons, between, padding,
   area.B.y + padding / 2,
   area.B.x + max 0 ((area.B.width - image_button_width) / 2))

let capitalise_first s =
  if s = "" then s
  else String.make 1 (Char.uppercase_ascii s.[0])
       ^ String.sub s 1 (String.length s - 1)

(* ---- open_error.rs ---- *)

type error_heading = { heading : string; hint : string;
                       tone : string }

let describe_error kind error_text =
  match kind with
  | Manual_open ->
      { heading = error_text;
        hint = "In the sidebar, press Enter to open live.";
        tone = "secondary" }
  | Preview_invalid_utf8 | Preview_binary ->
      { heading = "No preview available for this file";
        hint = ""; tone = "secondary" }
  | Preview_windows ->
      { heading = "Preview unavailable on Windows";
        hint = ""; tone = "secondary" }
  | Preview_other reason ->
      { heading = reason; hint = ""; tone = "secondary" }
  | Io_permission_denied ->
      { heading = "Permission denied";
        hint = "Check your read access, then reopen the link.";
        tone = "failure" }
  | Windows_preview reason ->
      { heading = reason; hint = ""; tone = "secondary" }
  | Typed_server { method_; message }
    when method_ = "fs/readFile" || method_ = "fs/getMetadata" ->
      let reason =
        match String.index_opt message '(' with
        | Some i when i >= 1
                      && String.sub message (i - 1)
                           (min 10 (String.length message - i + 1))
                         = " (os error" ->
            String.sub message 0 (i - 1)
        | _ -> message
      in
      (match reason with
       | "No such file or directory"
       | "The system cannot find the file specified."
       | "The system cannot find the path specified." ->
           { heading = "File not found";
             hint = "This file may have moved since the link was added.";
             tone = "warning-bold" }
       | "Permission denied" | "Operation not permitted"
       | "Access is denied." ->
           { heading = "Permission denied";
             hint = "Check your read access, then reopen the link.";
             tone = "failure" }
       | r when String.starts_with
                  ~prefix:"file is too large to read:" r ->
           { heading = "File too large to preview";
             hint = message; tone = "failure" }
       | _ ->
           { heading = "Could not open file"; hint = message;
             tone = "failure" })
  | Typed_server _ | Generic_error ->
      { heading = "Could not open file"; hint = error_text;
        tone = "failure" }

let error_path_split path =
  match basename path with
  | Some name when String.ends_with ~suffix:name path ->
      (String.sub path 0
         (String.length path - String.length name), name)
  | _ -> ("", path)

(* ---- desktop_request.rs ---- *)

let desktop_deadline ~now_ms ~linux ~chooser_action
    ~chooser_timeout_ms =
  now_ms + desktop_deadline_secs * 1000
  + (if linux && chooser_action then chooser_timeout_ms else 0)

let desktop_verify_decision ~preview_matches
    ~resolved_same ~inspect_ok =
  if preview_matches then `Verified
  else if resolved_same && inspect_ok then `Verified
  else `Changed

let desktop_changed_error = "File changed. Reopen preview."
let desktop_busy_error = "Desktop busy. Try again."
let desktop_portal_timeout_error = "Desktop portal timed out"
let desktop_open_timeout_error = "Open timed out"
let desktop_could_not_open_error = "Could not open file"

type desktop_advance =
  | Advance_idle
  | Advance_wait_until of int
  | Advance_finished of (unit, string) result * int
  | Advance_clear_success_linux

let desktop_advance req ~now_ms ~linux ~poll =
  match req with
  | Desktop_idle -> Advance_idle
  | Desktop_finished { expires_ms; _ } ->
      if expires_ms <= now_ms then Advance_idle
      else Advance_wait_until expires_ms
  | Desktop_pending { deadline_ms } ->
      (match poll with
       | `Empty when now_ms < deadline_ms ->
           Advance_wait_until deadline_ms
       | `Empty ->
           Advance_finished
             (Error desktop_open_timeout_error,
              now_ms + desktop_feedback_secs * 1000)
       | `Closed ->
           Advance_finished
             (Error desktop_could_not_open_error,
              now_ms + desktop_feedback_secs * 1000)
       | `Done (Ok ()) when linux -> Advance_clear_success_linux
       | `Done outcome ->
           Advance_finished
             (outcome, now_ms + desktop_feedback_secs * 1000))

let desktop_error = function
  | Desktop_finished { outcome = Error msg; _ } -> Some msg
  | _ -> None

let desktop_is_pending = function
  | Desktop_pending _ -> true | _ -> false

let desktop_cancel req =
  if desktop_is_pending req then (Desktop_idle, true)
  else (req, false)

let desktop_succeeded ~deadline_ms ~now_ms ~outcome =
  now_ms <= deadline_ms && outcome = Some (Ok ())

(* ---- diff.rs ---- *)

let diff_empty_text = "No changes detected."
let diff_not_repo_text = "`/diff` — _not inside a git repository_"
let diff_runner_unavailable =
  "Failed to compute diff: workspace command runner unavailable"

let diff_error_text error =
  Printf.sprintf "Failed to compute diff: %s" error

let diff_chunks text =
  (* diff.rs cells: empty after Rust str::trim (Unicode
     White_Space), not OCaml String.trim (ASCII only). *)
  if Codex_markdown_table_render.trim_whitespace text = ""
  then [ "" ]
  else
    let lines = lines_of text in
    let rec chunk acc cur n = function
      | [] -> List.rev (String.concat "\n" (List.rev cur) :: acc)
      | line :: rest ->
          if n >= diff_lines_per_chunk then
            chunk (String.concat "\n" (List.rev cur) :: acc)
              [ line ] 1 rest
          else chunk acc (line :: cur) (n + 1) rest
    in chunk [] [] 0 lines

let diff_open_decision ~side_retention ~chooser_available =
  if side_retention && chooser_available then `Sidebar_tab
  else `Diff_result_event

let diff_reuse_decision ~existing_backend ~backend
    ~existing_path ~cwd ~existing_thread ~parent ~thread =
  existing_backend = backend && existing_path = cwd
  && (match existing_thread with
      | Some t -> Some t | None -> parent) = thread

let diff_finish_current ~thread_is_current ~owner ~backend
    ~cwd_matches ~thread_backend ~thread_cwd_matches =
  if thread_is_current then owner = backend && cwd_matches
  else if thread_backend <> None || thread_cwd_matches then
    (match thread_backend with
     | Some b -> b = owner
     | None -> true)
    && thread_cwd_matches
  else false

(* ---- path_actions.rs ---- *)

type copy_feedback =
  | Copy_pending of { copy_id : int; reveal : bool }
  | Copy_finished of { message : string; expires_ms : int }

type path_actions = {
  pa_scroll : int option;
  pa_feedback : copy_feedback option;
  pa_local_file : string option;
  pa_awaiting_paint : bool;
  pa_desktop : desktop_request;
  pa_targets : (file_action * B.rect) list;
}

let path_actions_default =
  { pa_scroll = None; pa_feedback = None;
    pa_local_file = None; pa_awaiting_paint = false;
    pa_desktop = Desktop_idle; pa_targets = [] }

let set_local_file pa file =
  let pa = { pa with pa_awaiting_paint = file <> None } in
  if pa.pa_local_file <> file then
    { pa with pa_desktop = Desktop_idle; pa_local_file = file }
  else pa

let desktop_actions_available pa =
  pa.pa_local_file <> None
  && not (desktop_is_pending pa.pa_desktop)
  && pa.pa_scroll = None

let desktop_key_decision pa ~kind_press ~awaiting_paint
    ~key_available =
  (not awaiting_paint) && kind_press && key_available
  && desktop_actions_available pa

let path_dismiss pa =
  { pa with pa_scroll = None;
            pa_feedback =
              (match pa.pa_feedback with
               | Some (Copy_pending r) ->
                   Some (Copy_pending { r with reveal = false })
               | f -> f) }

type copy_result =
  | Copy_result_pending of int
  | Copy_result_busy
  | Copy_result_confirmed
  | Copy_result_unconfirmed
  | Copy_result_error

let copy_result_apply pa result ~now_ms =
  match result with
  | Copy_result_pending id ->
      { pa with pa_feedback =
          Some (Copy_pending { copy_id = id; reveal = true }) }
  | Copy_result_busy
    when (match pa.pa_feedback with
          | Some (Copy_pending _) -> true | _ -> false) -> pa
  | _ ->
      let message, reveal =
        match result with
        | Copy_result_confirmed -> ("Path copied", false)
        | Copy_result_unconfirmed -> ("Copy unconfirmed", true)
        | Copy_result_busy -> ("Clipboard busy", true)
        | _ -> ("Could not copy path", true)
      in
      let pa =
        if reveal
           && not (match pa.pa_feedback with
                   | Some (Copy_pending { reveal = false; _ }) ->
                       true
                   | _ -> false)
        then { pa with pa_scroll =
                 (match pa.pa_scroll with
                  | Some _ as s -> s | None -> Some 0) }
        else pa
      in
      { pa with pa_feedback =
          Some (Copy_finished
                  { message;
                    expires_ms =
                      now_ms + copy_feedback_secs * 1000 }) }

let finish_copy pa ~completion_id ~result ~visible ~now_ms =
  match pa.pa_feedback with
  | Some (Copy_pending { copy_id; _ })
    when copy_id = completion_id ->
      if visible then copy_result_apply pa result ~now_ms
      else { pa with pa_feedback = None }
  | _ -> pa

let feedback_hint pa =
  match desktop_error pa.pa_desktop with
  | Some e -> Some e
  | None ->
      (match pa.pa_feedback with
       | Some (Copy_pending _) -> Some "Copying path…"
       | Some (Copy_finished { message; _ }) -> Some message
       | None ->
           (match pa.pa_desktop with
            | Desktop_idle -> None
            | Desktop_pending _ -> Some "Opening…"
            | Desktop_finished _ -> Some "Request sent"))

let path_labels ~showing =
  let copy = ('c', "copy path", Copy_path) in
  if showing then [ ('p', "hide path", Toggle_path); copy ]
  else [ copy; ('p', "show path", Toggle_path) ]

let handle_file_action_guard d ~choice_is_desktop_or_nav
    ~server_backend =
  path_actions_available d
  && not (d.path_scroll <> None && choice_is_desktop_or_nav)
  && d.backend = server_backend

let o_f_key_available ~code_is_o_or_f ~bound_global_or_pager
    ~chord_prefix =
  (not code_is_o_or_f)
  || ((not bound_global_or_pager) && not chord_prefix)

(* ---- watch.rs ---- *)

type watch_status =
  | Watch_reading
  | Watch_folder_complete
  | Watch_symlink_target of string * string

let watch_changed ~status ~request ~own_request ~path
    ~changed_prefixes =
  let watched =
    match status with
    | Watch_symlink_target (id, target) when request = id ->
        Some target
    | _ when request = own_request -> Some path
    | _ -> None
  in
  match watched with
  | None -> false
  | Some w ->
      List.exists
        (fun prefix -> String.starts_with ~prefix w)
        changed_prefixes

let read_directory_decision ~index ~name_bytes ~is_file
    ~is_dir ~has_control ~name_utf8 ~kind_ok =
  if index >= folder_max_entries then `Too_large
  else if name_bytes > folder_max_name_bytes then `Too_large
  else if not name_utf8 then `Skip
  else if not kind_ok then `Skip
  else if (is_file || is_dir) && not has_control then `Keep
  else `Skip

let subscribe_decision ~access ~is_diff_source =
  access = Access_user && not is_diff_source

let cloud_snapshot_decision ~target =
  if target = Target_folder then `Remote_directory_error
  else `Read_once

let windows_folder_decision ~target =
  if target = Target_folder then `Windows_unavailable
  else `Poll

let folder_probe_decision ~target ~listed_parent
    ~remote_workspace ~probe =
  match target, listed_parent, remote_workspace, probe with
  | Target_file _, None, _, _ -> `Not_folder
  | _, _, true, _ ->
      if target = Target_folder then `Remote_directory_error
      else `Not_folder
  | Target_unknown, _, _, `Dir -> `Folder
  | Target_unknown, _, _, `Not_dir -> `Not_folder
  | Target_unknown, _, _, `Busy_or_timeout -> `Probe_busy
  | Target_folder, _, _, _ -> `Folder
  | Target_file _, Some _, _, _ -> `Check_parent_only

let watch_poll_decision ~watched ~probe_busy ~remote
    ~symlink_watch_ok =
  (not watched) || probe_busy
  || ((not remote) && not symlink_watch_ok)

let watch_retry_decision ~busy_error ~target =
  if busy_error && target = Target_unknown
  then `Publish_folder_complete
  else if busy_error then `Retry_after_poll
  else `Wait_change

let windows_poll_retry ~error_kind =
  error_kind = "Timeout" || error_kind = "Temporary"

let file_changed_error = "File changed. Reopen preview."

(* ---- document input dispatch ---- *)

type doc_input =
  | Input_consumed
  | Input_unhandled
  | Input_open_document
  | Input_open_link
  | Input_copy_action
  | Input_changed

let document_key_guard ~focused ~kind_release
    ~backend_matches ~directory ~kind_press ~escape_or_enter =
  if not focused then `Unhandled
  else if kind_release then `Consumed
  else if not backend_matches then `Consumed
  else if (not directory) && (not kind_press)
          && escape_or_enter then `Consumed
  else `Proceed

let document_escape_order ~desktop_cancelled ~scroll_open
    ~has_interaction ~select_mode ~has_link ~has_target =
  if desktop_cancelled then `Cancel_desktop
  else if scroll_open then `Dismiss_scroll
  else if has_interaction && not select_mode then
    `Cancel_search_selection
  else if has_link then `Clear_link
  else if (not has_interaction) && has_target then
    `Clear_highlight
  else `Close_or_pager

let document_mouse_guard ~inside ~selection_motion ~focused =
  if selection_motion && not focused then false
  else if (not selection_motion) && not inside then false
  else true

let r21_document_pins =
  [ ("max model", max_model_documents = 8);
    ("source bytes", max_source_bytes = 1048576);
    ("source lines", max_source_lines = 10000);
    ("diff chunk", diff_lines_per_chunk = 128);
    ("folder entries", folder_max_entries = 2048);
    ("image button", image_button_width = 21);
    ("footer limit local", footer_limit ~has_local_file:true = 4);
    ("error not found",
     (describe_error
        (Typed_server { method_ = "fs/readFile";
                        message =
                          "No such file or directory (os error 2)" })
        "").heading = "File not found") ]

let sidebar_document_pins_hold =
  List.for_all snd r21_document_pins
