(* Resume picker surface types, row projection, footer
   hints/progress and time formatting.
   Upstream: resume_picker.rs lines 104-520, 2619-2740,
   2891-3335, 4137-4230 (66 residual declarations) at
   52baeae.  Lines are plain strings; styling stays in
   codex_style.  ococ overlap: lib/tui_dialog picker,
   mini session list; wording/geometry are codex. *)

let session_meta_indent_width = 2
let session_meta_date_width = 12
let session_meta_field_gap_width = 2
let session_meta_min_cwd_width = 30
let session_meta_max_cwd_width = 72
let session_meta_branch_icon = ""
let session_meta_cwd_icon = "⌁"
let footer_compact_breakpoint = 120
let footer_hint_left_padding = 1
let footer_hint_gap = 3
let picker_list_horizontal_inset = 4
let page_size = 25
let load_near_threshold = 5

type session_target = {
  backend_id : string;
  path : string option;
  thread_id : string;
  cwd : string option;
  history_mode : string option;
}

let foreign_session_error = "session belongs to a different backend"

let ensure_backend target backend_id =
  if target.backend_id = backend_id then Ok ()
  else Error foreign_session_error

let display_label target =
  match target.path with
  | Some path -> path
  | None -> "thread " ^ target.thread_id

type session_selection =
  | Start_fresh
  | Agents_overview
  | Resume of session_target
  | Fork of session_target
  | Exit

type session_picker_action = Resume_action | Fork_action

type session_picker_launch_context =
  | Startup
  | Existing_session of (string * string) option

let action_title = function
  | Resume_action -> "Resume a previous session"
  | Fork_action -> "Fork a previous session"

let action_label = function
  | Resume_action -> "resume" | Fork_action -> "fork"

let action_selection action target =
  match action with
  | Resume_action -> Resume target
  | Fork_action -> Fork target

type provider_filter = Any | All_providers | Match_default of string

type session_filter_mode = Cwd | Repo | All

let from_show_all show_all filter_cwd =
  if show_all || filter_cwd = None then All else Cwd

type toolbar_value_direction = Previous | Next

let filter_mode_change mode direction ~filter_cwd
    ~repo_filter_available =
  match (mode, direction) with
  | Cwd, Next when repo_filter_available -> Repo
  | Cwd, _ -> All
  | Repo, Next -> All
  | Repo, Previous -> Cwd
  | All, Previous when repo_filter_available -> Repo
  | All, _ when filter_cwd <> None -> Cwd
  | All, _ -> All

type session_status = Active | Archived

type toolbar_control = Filter | Status | Sort

let toolbar_previous control action =
  match control with
  | Filter -> Sort
  | Status -> Filter
  | Sort -> if action = Resume_action then Status else Filter

let toolbar_next control action =
  match control with
  | Filter -> if action = Resume_action then Status else Sort
  | Status -> Sort
  | Sort -> Filter

type session_list_density = Comfortable | Dense

let density_toggle = function
  | Comfortable -> Dense | Dense -> Comfortable

let density_of_view_mode mode = mode
let view_mode_of_density density = density

type page_load_request = {
  filter_owner : string;
  cursor : Codex_resume_picker_pagination.page_cursor option;
  request_token : int;
  listing_token : int;
  search_token : int;
  mode : Codex_resume_picker_pagination.page_load_mode;
  filter_mode : session_filter_mode;
  cwd_filter : string option;
  status : session_status;
  provider_filter : provider_filter;
  sort_key : string;
}

type picker_load_request =
  | Acknowledge of string * string * string
  | Page of page_load_request
  | Preview of string * string
  | Transcript of string * string
  | Archive of string * string
  | Unarchive of string * string

type picker_loader = picker_load_request -> unit

type picker_background = {
  loader : picker_loader;
  mutable task_done : bool;
}

type background_event =
  | Acknowledged of string * string * string option
  | Partial_page of int * Codex_resume_picker_pagination.picker_page
  | Source_error of
      int * Codex_resume_picker_pagination.page_cursor option
  | Page_event of
      int * int * Codex_resume_picker_pagination.page_load_mode
      * (Codex_resume_picker_pagination.picker_page, string) result
  | Preview_event of string * string * (string list, string) result
  | Transcript_event of string * string * (string, string) result
  | Archive_event of string * string * (unit, string) result
  | Unarchive_event of string * (session_target, string) result

type resume_picker_app_servers = {
  ordered_backends : string list;
  displayed_owner : string;
  mutable pending_archives : (string * int) list;
}

let app_servers_new ordered_backends displayed_owner =
  assert (List.mem displayed_owner ordered_backends);
  { ordered_backends; displayed_owner; pending_archives = [] }

let singleton backend = app_servers_new [ backend ] backend

type app_server_picker_backend = {
  backend_id : string;
  pending_archive_count : int;
  uses_remote_filesystem : bool;
  include_non_interactive : bool;
  raw_reasoning_visibility : string;
  has_config : bool;
}

(* Remote-workspace sessions get no local config and count
   as remote-filesystem; pending archives follow their
   backend. *)
let resume_picker_backends ~uses_remote_filesystem
    ~include_non_interactive ~raw_reasoning_visibility
    ~session_remote app_servers =
  let backends =
    List.map
      (fun backend_id ->
        let remote = session_remote backend_id in
        { backend_id;
          pending_archive_count =
            Option.value
              (List.assoc_opt backend_id
                 app_servers.pending_archives)
              ~default:0;
          uses_remote_filesystem = uses_remote_filesystem || remote;
          include_non_interactive; raw_reasoning_visibility;
          has_config = not remote })
      app_servers.ordered_backends
  in
  (backends, app_servers.displayed_owner)

type picker_page = Codex_resume_picker_pagination.picker_page

type session_picker_view_persistence = { codex_home : string }

type session_picker_run_options = {
  backend_id : string;
  cloud_backends : string list;
  use_theme_colors : bool;
  copy_on_select : bool;
  copy_on_select_clear_selection : bool;
  mouse_scroll_speed : float;
  show_all : bool;
  filter_cwd : string option;
  local_filter_cwd : string option;
  action : session_picker_action;
  launch_context : session_picker_launch_context;
  provider_filter : provider_filter;
  initial_density : session_list_density;
  view_persistence : session_picker_view_persistence option;
  initial_page_mode : Codex_resume_picker_pagination.page_load_mode;
}

(* Entry point shape: a single app server runs through
   the multi-server path as a singleton. *)
let run_resume_picker_with_app_server backend options =
  (singleton backend, options)

(* ---- row projection / list params ---- *)

type thread_row = {
  backend_id : string option;
  history_mode : string option;
  path : string option;
  preview : string;
  thread_id : string option;
  thread_name : string option;
  created_at : int option;
  updated_at : int option;
  cwd : string option;
  git_branch : string option;
}

let trim text =
  Codex_resume_picker_archive_preview.trim text

(* Invalid thread ids skip the row; empty previews get
   the placeholder wording. *)
let row_from_app_server_thread ~valid_thread_id ~id ~preview ~name
    ~path ~created_at ~updated_at ~cwd ~git_branch =
  if not (valid_thread_id id) then None
  else
    let preview = trim preview in
    Some
      { backend_id = None; history_mode = None; path;
        preview =
          (if preview = "" then "(no message yet)" else preview);
        thread_id = Some id; thread_name = name;
        created_at; updated_at; cwd = Some cwd; git_branch }

type thread_list_params = {
  cursor : string option;
  limit : int;
  sort_key : string;
  model_providers : string list option;
  archived : bool;
  cwd_filter : Codex_resume_picker_pagination.cwd_filter option;
  use_state_db_only : bool;
  include_non_interactive : bool;
}

let thread_list_params cursor cwd_filter status provider_filter
    sort_key include_non_interactive use_state_db_only =
  { cursor; limit = page_size; sort_key;
    model_providers =
      (match provider_filter with
       | Any -> None
       | All_providers -> Some []
       | Match_default provider -> Some [ provider ]);
    archived = status = Archived; cwd_filter; use_state_db_only;
    include_non_interactive }

(* Linked worktrees widen the cwd filter to the whole
   checkout set, local filesystem only. *)
let repository_cwd_filter cwd uses_remote_filesystem
    ~linked_worktree_cwds =
  if not uses_remote_filesystem then
    match linked_worktree_cwds cwd with
    | Some cwds when List.length cwds > 1 ->
        Codex_resume_picker_pagination.Many cwds
    | _ -> Codex_resume_picker_pagination.One cwd
  else Codex_resume_picker_pagination.One cwd

let local_repo_filter_available cwd ~linked_worktree_cwds
    ~canonicalize =
  match linked_worktree_cwds cwd with
  | None -> false
  | Some cwds ->
      let canonical =
        List.filter_map canonicalize cwds
        |> List.sort_uniq compare
      in
      List.length canonical > 1

let normalize_path path =
  let parts =
    String.split_on_char '/' path
    |> List.fold_left
         (fun acc part ->
           match part with
           | "" | "." -> acc
           | ".." -> (
               match acc with _ :: rest -> rest | [] -> acc)
           | part -> part :: acc)
         []
    |> List.rev
  in
  "/" ^ String.concat "/" parts

let paths_match a b = normalize_path a = normalize_path b

(* RFC3339 to epoch seconds (UTC offsets honoured). *)
let parse_timestamp_str ts =
  try
    let year = int_of_string (String.sub ts 0 4) in
    let month = int_of_string (String.sub ts 5 2) in
    let day = int_of_string (String.sub ts 8 2) in
    let hour = int_of_string (String.sub ts 11 2) in
    let minute = int_of_string (String.sub ts 14 2) in
    let second = int_of_string (String.sub ts 17 2) in
    let offset =
      let n = String.length ts in
      if n > 19 && ts.[n - 1] = 'Z' then 0
      else if n >= 25 then
        let sign = if ts.[n - 6] = '-' then -1 else 1 in
        let oh = int_of_string (String.sub ts (n - 5) 2) in
        let om = int_of_string (String.sub ts (n - 2) 2) in
        sign * ((oh * 3600) + (om * 60))
      else 0
    in
    let days =
      let y = if month <= 2 then year - 1 else year in
      let era = y / 400 in
      let yoe = y - (era * 400) in
      let mp = (month + 9) mod 12 in
      let doy = ((153 * mp) + 2) / 5 + day - 1 in
      let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
      (era * 146097) + doe - 719468
    in
    Some
      ((days * 86400) + (hour * 3600) + (minute * 60) + second
       - offset)
  with _ -> None

let list_viewport_width width =
  max 0 (width - picker_list_horizontal_inset)

(* text_formatting::truncate_text: the limit counts
   graphemes, not bytes or cells; overflow keeps
   limit-3 graphemes plus "..." when limit >= 3, else
   the first [limit] graphemes with no ellipsis. *)
let truncate_text text width =
  let graphemes = Codex_buffer_grapheme_diff.graphemes text in
  if List.length graphemes <= width then text
  else if width >= 3 then
    String.concat ""
      (List.filteri (fun i _ -> i < width - 3) graphemes)
    ^ "..."
  else
    String.concat ""
      (List.filteri (fun i _ -> i < max 0 width) graphemes)

let search_line ~inline_error ~query width =
  match inline_error with
  | Some error -> truncate_text error width
  | None ->
      if query = "" then "Type to search"
      else truncate_text ("Search: " ^ query) width

let draw_picker ~title ~width ~height =
  (title, width, height)

let filter_mode_label = function
  | Cwd -> "Cwd" | Repo -> "Repo" | All -> "All"

(* ---- footer ---- *)

type picker_footer_hint = {
  key : string;
  wide_label : string;
  compact_label : string;
  priority : int;
}

type footer_hint_label_mode = Wide | Compact | Key_only

(* footer_hints_width measures display width (arrow and
   modifier glyphs are one cell, several bytes). *)
let hint_width hint mode =
  Codex_buffer_grapheme_diff.display_width hint.key
  +
  match mode with
  | Wide ->
      1 + Codex_buffer_grapheme_diff.display_width hint.wide_label
  | Compact ->
      1
      + Codex_buffer_grapheme_diff.display_width
          hint.compact_label
  | Key_only -> 0

let footer_hints_width hints mode =
  footer_hint_left_padding
  + (List.fold_left
      (fun (i, acc) hint ->
        ( i + 1,
          acc + hint_width hint mode
          + if i = 0 then 0 else footer_hint_gap ))
      (0, 0) hints
    |> snd)

let fit_footer_hint_refs hints mode width =
  if footer_hints_width hints mode > width then None
  else
    let parts =
      List.map
        (fun hint ->
          match mode with
          | Wide -> hint.key ^ " " ^ hint.wide_label
          | Compact -> hint.key ^ " " ^ hint.compact_label
          | Key_only -> hint.key)
        hints
    in
    Some
      (String.make footer_hint_left_padding ' '
       ^ String.concat (String.make footer_hint_gap ' ') parts)

let fit_footer_hints hints mode width =
  fit_footer_hint_refs hints mode width

(* Wide at/above the compact breakpoint, else compact,
   else drop lowest-priority hints: upstream tries every
   retain count in Compact before any KeyOnly row, so a
   shorter labelled row beats a longer key-only row. *)
let hint_line_for_row hints width =
  let wide =
    if width >= footer_compact_breakpoint then
      fit_footer_hints hints Wide width
    else None
  in
  match wide with
  | Some line -> line
  | None -> (
      match fit_footer_hints hints Compact width with
      | Some line -> line
      | None ->
          let retained =
            List.mapi (fun i hint -> (i, hint)) hints
            |> List.sort (fun (_, a) (_, b) ->
                   compare a.priority b.priority)
          in
          let candidate count =
            List.filteri (fun i _ -> i < count) retained
            |> List.sort (fun (a, _) (b, _) -> compare a b)
            |> List.map snd
          in
          let rec try_mode modes =
            match modes with
            | [] -> ""
            | mode :: rest ->
                let rec try_count count =
                  if count <= 0 then try_mode rest
                  else
                    match
                      fit_footer_hint_refs (candidate count)
                        mode width
                    with
                    | Some line -> line
                    | None -> try_count (count - 1)
                in
                try_count (List.length retained)
          in
          try_mode [ Compact; Key_only ])

type footer_state = {
  transcript_loading : bool;
  status : session_status;
  action : session_picker_action;
  query_empty : bool;
  launch_context : session_picker_launch_context;
  density : session_list_density;
  accept_key : string option;
  cancel_key : string option;
  archive_available : bool;
  has_rows : bool;
  option_keys : string;
  browse_keys : string;
}

let footer_hint_lines state width =
  if state.transcript_loading then
    let hints =
      [ { key = "loading"; wide_label = "transcript";
          compact_label = "transcript"; priority = 0 };
        { key = "^c"; wide_label = "quit";
          compact_label = "quit"; priority = 1 } ]
    in
    (* Transcript-loading row fits Wide, then Compact,
       then KeyOnly over both hints; it never drops one. *)
    let line =
      match fit_footer_hints hints Wide width with
      | Some line -> line
      | None -> (
          match fit_footer_hints hints Compact width with
          | Some line -> line
          | None -> (
              match fit_footer_hints hints Key_only width with
              | Some line -> line
              | None -> ""))
    in
    [ line; "" ]
  else
    let action =
      if state.status = Archived then "restore"
      else action_label state.action
    in
    let esc_label, esc_compact =
      if state.query_empty then
        match state.launch_context with
        | Startup -> ("start new", "new")
        | Existing_session _ -> ("exit", "exit")
      else ("clear search", "clear")
    in
    let ctrl_c_label =
      match state.launch_context with
      | Startup -> "quit" | Existing_session _ -> "exit"
    in
    let density_label, density_compact =
      match state.density with
      | Comfortable -> ("dense view", "dense")
      | Dense -> ("comfortable view", "comfy")
    in
    let first = ref [] in
    (match state.accept_key with
     | Some key ->
         first :=
           { key; wide_label = action; compact_label = action;
             priority = 0 }
           :: !first
     | None -> ());
    if state.has_rows && state.archive_available then
      first :=
        { key = "^a"; wide_label = "archive";
          compact_label = "archive"; priority = 2 }
        :: !first;
    (match state.cancel_key with
     | Some key ->
         first :=
           { key; wide_label = esc_label;
             compact_label = esc_compact; priority = 1 }
           :: !first
     | None -> ());
    let first =
      List.rev !first
      @ [ { key = "^c"; wide_label = ctrl_c_label;
            compact_label = ctrl_c_label; priority = 2 };
          { key = "tab"; wide_label = "focus sort/filter";
            compact_label = "focus"; priority = 7 } ]
      @ (if state.option_keys = "" then []
         else
           [ { key = state.option_keys;
               wide_label = "change option";
               compact_label = "option"; priority = 8 } ])
    in
    let second =
      [ { key = "^o"; wide_label = density_label;
          compact_label = density_compact; priority = 3 };
        { key = "^t"; wide_label = "transcript";
          compact_label = "preview"; priority = 4 };
        { key = "^e"; wide_label = "expand";
          compact_label = "exp"; priority = 6 } ]
      @ (if state.browse_keys = "" then []
         else
           [ { key = state.browse_keys; wide_label = "browse";
               compact_label = "browse"; priority = 5 } ])
    in
    [ hint_line_for_row first width; hint_line_for_row second width ]

let picker_footer_scroll_percent ~rows_empty ~content_rows
    ~total_height ~remaining_height ~skipped_height =
  if rows_empty then 100
  else
    let max_scroll = max 0 (total_height - content_rows) in
    if max_scroll = 0 then 100
    else if remaining_height <= content_rows then 100
    else
      int_of_float
        (Float.round
           (float_of_int (min skipped_height max_scroll)
            /. float_of_int max_scroll *. 100.0))

let picker_footer_percent ~loading ~frozen ~rows_empty ~scroll_percent =
  if loading then
    match frozen with
    | Some percent -> percent
    | None -> if rows_empty then 0 else scroll_percent
  else scroll_percent

let picker_footer_progress_label ~directory_load_failed ~rows
    ~selected ~loading ~percent width =
  if directory_load_failed && rows > 0 then
    truncate_text " Could not load older sessions. Try All. "
      (max 0 (width - 1))
  else
    let position = if rows = 0 then 0 else selected + 1 in
    let total =
      if loading then Printf.sprintf "%d…" rows
      else string_of_int rows
    in
    let labels =
      [ Printf.sprintf " %d / %s · %d%% " position total percent;
        Printf.sprintf " %d/%s · %d%% " position total percent;
        Printf.sprintf " %d%% " percent ]
    in
    match
      List.find_opt
        (fun l ->
          Codex_buffer_grapheme_diff.display_width l < width)
        labels
    with
    | Some label -> label
    | None -> ""

let render_picker_footer_separator width =
  String.concat "" (List.init (max 0 width) (fun _ -> "─"))

let render_picker_footer state width ~progress =
  footer_hint_lines state width @ [ progress ]

let transcript_loading_overlay_style ~default_bg =
  match default_bg with
  | None -> (0, 0, 0)
  | Some (r, g, b) ->
      let light = r + g + b > 384 in
      let overlay, alpha =
        if light then ((0, 0, 0), 0.08) else ((255, 255, 255), 0.14)
      in
      let blend fg bg =
        int_of_float
          (float_of_int fg *. alpha
           +. float_of_int bg *. (1.0 -. alpha))
      in
      let or_, og, ob = overlay in
      (blend or_ r, blend og g, blend ob b)

let render_transcript_loading_overlay area_width area_height =
  let message = "Loading transcript…" in
  let message_width = 19 in
  let overlay_width =
    if area_width >= message_width + 10 then message_width + 10
    else area_width
  in
  let overlay_height = if area_height >= 3 then 3 else 1 in
  ( (area_width - overlay_width) / 2,
    (area_height - overlay_height) / 2,
    overlay_width, overlay_height, message )

let render_list ~rows ~selected ~height =
  List.filteri
    (fun i _ -> i >= selected && i < selected + height)
    rows

(* ---- time ---- *)

let plural_time value unit =
  if value = 1 then Printf.sprintf "1 %s ago" unit
  else Printf.sprintf "%d %ss ago" value unit

let format_relative_time reference ts =
  match ts with
  | None -> "-"
  | Some ts ->
      let seconds = max 0 (reference - ts) in
      if seconds = 0 then "now"
      else if seconds < 60 then Printf.sprintf "%ds ago" seconds
      else if seconds / 60 < 60 then
        Printf.sprintf "%dm ago" (seconds / 60)
      else if seconds / 3600 < 24 then
        Printf.sprintf "%dh ago" (seconds / 3600)
      else Printf.sprintf "%dd ago" (seconds / 86400)

let format_relative_time_long reference ts =
  let seconds = max 0 (reference - ts) in
  if seconds = 0 then "now"
  else if seconds < 60 then plural_time seconds "second"
  else if seconds / 60 < 60 then plural_time (seconds / 60) "minute"
  else if seconds / 3600 < 24 then plural_time (seconds / 3600) "hour"
  else plural_time (seconds / 86400) "day"

type clock_format = Twelve_hour | Twenty_four_hour

let civil_of_epoch ts =
  let days = ts / 86400 and secs = ts mod 86400 in
  let z = days + 719468 in
  let era = z / 146097 in
  let doe = z - (era * 146097) in
  let yoe = (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365 in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let day = doy - (((153 * mp) + 2) / 5) + 1 in
  let month = if mp < 10 then mp + 3 else mp - 9 in
  let year = if month <= 2 then y + 1 else y in
  (year, month, day, secs / 3600, secs mod 3600 / 60, secs mod 60)

let format_timestamp ts clock_format =
  let year, month, day, hour, minute, second = civil_of_epoch ts in
  match clock_format with
  | Twenty_four_hour ->
      Printf.sprintf "%04d-%02d-%02d %02d:%02d:%02d" year month day
        hour minute second
  | Twelve_hour ->
      let hour12 = match hour mod 12 with 0 -> 12 | h -> h in
      Printf.sprintf "%04d-%02d-%02d %d:%02d:%02d %s" year month day
        hour12 minute second
        (if hour < 12 then "AM" else "PM")

let expanded_detail_line label value width =
  truncate_text (label ^ ": " ^ value) width

let expanded_time_detail_line label reference ts width clock_format =
  match ts with
  | None -> expanded_detail_line label "-" width
  | Some ts ->
      expanded_detail_line label
        (format_relative_time_long reference ts ^ " · "
         ^ format_timestamp ts clock_format)
        width

let loading_sessions_line () = "Loading sessions…"

let render_empty_state_line ~directory_load_failed ~query
    ~search_active ~loading_with_cursor =
  if directory_load_failed then
    "Could not load sessions. Switch to All to see other backends."
  else if query <> "" && (search_active || loading_with_cursor) then
    "Searching…"
  else if query <> "" then "No sessions match your search."
  else "No sessions yet."
