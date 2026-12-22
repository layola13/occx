(* Remaining TUI screens, 1:1 opencode (pure state/step/render;
   effects return as actions for the caller, as in Tui_dialogs):
   component/dialog-open.tsx, dialog-workspaces.tsx (semantics in
   Worktree, rendering here), dialog-highlights.tsx, dialog-pair.tsx,
   dialog-update.tsx, dialog-experiments.tsx, dialog-stash.tsx,
   dialog-image-preview.tsx, dialog-shell-output.tsx,
   dialog-error-details.tsx, ui/toast.tsx. *)

(* ---------- shared text helpers ---------- *)

let basename path =
  let path =
    if String.length path > 1 && path.[String.length path - 1] = '/' then
      String.sub path 0 (String.length path - 1)
    else path
  in
  match String.rindex_opt path '/' with
  | Some index -> String.sub path (index + 1) (String.length path - index - 1)
  | None -> path

(* Locale.truncate: ellipsis counts inside the budget *)
let truncate_locale max_length text =
  if Tui.text_width text <= max_length then text
  else if max_length <= 0 then ""
  else Tui.truncate (max_length - 1) text ^ "…"

(* ui/file-path.tsx truncateFilePath (segment-aware compaction,
   Tui_util.truncate_file_path) *)
let truncate_file_path max_length text =
  Tui_util.truncate_file_path text max_length

let wrap_words width text =
  if width <= 0 then [ text ]
  else
    text |> String.split_on_char '\n'
    |> List.concat_map (fun paragraph ->
           let words =
             String.split_on_char ' ' paragraph |> List.filter (( <> ) "")
           in
           match words with
           | [] -> [ "" ]
           | _ ->
               let lines, current =
                 List.fold_left
                   (fun (lines, current) word ->
                     let word =
                       if Tui.text_width word > width then
                         Tui.truncate width word
                       else word
                     in
                     if current = "" then (lines, word)
                     else if Tui.text_width current + 1 + Tui.text_width word <= width
                     then (lines, current ^ " " ^ word)
                     else (lines @ [ current ], word))
                   ([], "") words
               in
               lines @ [ current ])

let scroll_window ~max_height ~offset lines =
  let total = List.length lines in
  let max_offset = max 0 (total - max_height) in
  let offset = max 0 (min offset max_offset) in
  ( offset,
    lines |> List.filteri (fun i _ -> i >= offset && i < offset + max_height) )

(* scroll keys shared by highlights/shell-output/error-details:
   up/k down/j pageup/pagedown home/end (error-details: no j/k,
   page step 20) *)
let scroll_step ~page ~vim_keys offset total max_height = function
  | Tui_dialog.Up -> Some (offset - 1)
  | Tui_dialog.Down -> Some (offset + 1)
  | Tui_dialog.Char "k" when vim_keys -> Some (offset - 1)
  | Tui_dialog.Char "j" when vim_keys -> Some (offset + 1)
  | Tui_dialog.Page_up -> Some (offset - page)
  | Tui_dialog.Page_down -> Some (offset + page)
  | Tui_dialog.Home -> Some 0
  | Tui_dialog.End -> Some total
  | _ -> None
  |> Option.map (fun next -> max 0 (min next (max 0 (total - max_height))))

(* ---------- DialogOpen ---------- *)

type open_session = {
  session_id : string;
  title : string;
  directory : string;
  project_name : string option;
  project_canonical : string option;
  updated_ms : float;
  attention : bool;
  running : bool;
  in_tab : bool;
  parent_id : string option;
  archived : bool;
}

type open_project = {
  project_id : string option;
  canonical : string;
  name : string option;
  vcs_git : bool;
}

type open_target =
  | Open_session of string
  | Open_project of { directory : string; project_id : string option }

let open_recent_limit = 8
let open_title = "Open"
let open_placeholder = "Search sessions and projects…"
let open_worktrees_placeholder = "Search worktrees…"
let open_empty = "No recent sessions or projects"
let open_loading_worktrees = "Loading worktrees…"
let open_refreshing = "Refreshing sessions and projects…"
let open_searching = "Searching sessions and projects…"
let open_no_matching_worktrees = "No matching worktrees"
let open_new_worktree_placeholder = "Worktree name (optional)"
let open_new_worktree_description = "Leave blank for a random name."
let open_creating_worktree = "Creating worktree…"
let open_loading_worktrees_failed_title = "Loading worktrees failed"
let open_creating_worktree_failed_title = "Creating worktree failed"

let open_refresh_failed ~sessions_failed ~projects_failed =
  "Could not refresh "
  ^ (if sessions_failed then
       if projects_failed then "sessions and projects" else "sessions"
     else "projects")
  ^ "."

let open_no_matches ~session_list_shortcut =
  match session_list_shortcut with
  | Some shortcut -> "No matches · search all sessions with " ^ shortcut
  | None -> "No matches"

(* dialog-open.tsx timeAgo *)
let open_time_ago ~now_ms timestamp_ms =
  let minutes = int_of_float ((now_ms -. timestamp_ms) /. 60_000.0) in
  if minutes < 1 then "now"
  else if minutes < 60 then string_of_int minutes ^ "m"
  else
    let hours = minutes / 60 in
    if hours < 24 then string_of_int hours ^ "h"
    else
      let days = hours / 24 in
      if days < 30 then string_of_int days ^ "d"
      else
        let months = days / 30 in
        if months < 12 then string_of_int months ^ "mo"
        else string_of_int (days / 365) ^ "y"

let open_encode_target = function
  | Open_session id -> "session:" ^ id
  | Open_project { directory; project_id } ->
      "project:" ^ Option.value project_id ~default:"" ^ "\n" ^ directory

let open_decode_target value =
  let starts prefix =
    String.length value >= String.length prefix
    && String.sub value 0 (String.length prefix) = prefix
  in
  if starts "session:" then
    Some (Open_session (String.sub value 8 (String.length value - 8)))
  else if starts "project:" then
    let rest = String.sub value 8 (String.length value - 8) in
    match String.index_opt rest '\n' with
    | Some index ->
        let project_id = String.sub rest 0 index in
        Some
          (Open_project
             {
               directory =
                 String.sub rest (index + 1) (String.length rest - index - 1);
               project_id = (if project_id = "" then None else Some project_id);
             })
    | None -> None
  else None

(* util/session-mention.ts parseSessionID: a raw ses_ id longer
   than 20 chars with no whitespace, or an exact
   @session:ses_<26 alnum> mention. Anything else is a search
   string, not a session lookup. *)
let open_parse_session_id text =
  let trimmed = String.trim text in
  let is_alnum c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
  in
  let mention_prefix = "@session:ses_" in
  if
    String.length trimmed = String.length mention_prefix + 26
    && String.sub trimmed 0 (String.length mention_prefix) = mention_prefix
    && String.for_all is_alnum
         (String.sub trimmed (String.length mention_prefix) 26)
  then Some (String.sub trimmed 9 (String.length trimmed - 9))
  else if
    String.length trimmed > 20
    && String.sub trimmed 0 4 = "ses_"
    && not
         (String.exists
            (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r')
            trimmed)
  then Some trimmed
  else None

(* sessions(): dedupe, drop child/archived (matched id exempt),
   attention first then updated desc. Empty filter: recents exclude
   open tabs unless attention (the current session's own tab never
   re-enters recents), capped max(8, attentionCount); typing
   widens to every session. *)
let open_visible_sessions ?current_id ~filter ~matched_id sessions =
  let seen = ref [] in
  let list =
    sessions
    |> List.filter (fun session ->
           if List.mem session.session_id !seen then false
           else if
             session.parent_id <> None && Some session.session_id <> matched_id
           then false
           else if session.archived && Some session.session_id <> matched_id
           then false
           else begin
             seen := session.session_id :: !seen;
             true
           end)
    |> List.stable_sort (fun a b ->
           if a.attention <> b.attention then if a.attention then -1 else 1
           else compare b.updated_ms a.updated_ms)
  in
  if String.trim filter <> "" then list
  else
    let candidates =
      List.filter
        (fun session ->
          (not session.in_tab)
          || (session.attention && Some session.session_id <> current_id))
        list
    in
    let attention_count =
      List.length (List.filter (fun session -> session.attention) candidates)
    in
    let limit = max open_recent_limit attention_count in
    List.filteri (fun i _ -> i < limit) candidates

let open_session_label session =
  let base = basename session.directory in
  match session.project_name with
  | Some name
    when Some session.directory <> session.project_canonical
         && String.lowercase_ascii name <> String.lowercase_ascii base ->
      name ^ " · " ^ base
  | Some name -> name
  | None -> base

let open_dialog ?theme ?color_enabled ?(gutters = []) ~now_ms ~home
    ~current_directory ~current_session_id ~filter ~matched_id sessions
    projects =
  let session_items =
    open_visible_sessions ?current_id:current_session_id ~filter ~matched_id
      sessions
    |> List.map (fun session ->
           let label = open_session_label session in
           let footer =
             (if label = "" then "" else truncate_locale 30 label ^ " · ")
             ^ open_time_ago ~now_ms session.updated_ms
           in
           (* dialog-session-list.tsx sessionStatusGutter:
              attention (! permission / ? question, the caller
              refines the glyph through [gutters]) over the
              running spinner over the open-tab ▪ *)
           let gutter =
             match List.assoc_opt session.session_id gutters with
             | Some _ as glyph -> glyph
             | None ->
                 if session.attention then Some "!"
                 else if session.running then Some "◐"
                 else if session.in_tab then Some "▪"
                 else None
           in
           Tui_dialog.make_item
             ~value:(open_encode_target (Open_session session.session_id))
             ~title:session.title ~category:(I18n.tr "Sessions") ~footer
             ~search_text:(session.session_id ^ " " ^ session.directory)
             ~current:(Some session.session_id = current_session_id)
             ?gutter ())
  in
  let seen = ref [] in
  let project_items =
    projects
    |> List.filter (fun project ->
           project.canonical <> "/"
           && not (List.mem project.canonical !seen)
           &&
           (seen := project.canonical :: !seen;
            true))
    |> List.map (fun project ->
           (* util/project.ts projectName: name || basename, an
              empty stored name falls back too *)
           let title =
             match project.name with
             | Some name when name <> "" -> name
             | _ -> basename project.canonical
           in
           let footer =
             Worktree.abbreviate_home ~home project.canonical
           in
           Tui_dialog.make_item
             ~value:
               (open_encode_target
                  (Open_project
                     {
                       directory = project.canonical;
                       project_id =
                         (if project.vcs_git then project.project_id else None);
                     }))
             ~title ~category:"Projects"
             ~footer:(footer ^ if project.vcs_git then " →" else "")
             ~search_text:(footer ^ " " ^ title)
             ~current:(project.canonical = current_directory)
             ())
  in
  (* dialog-open.tsx: sectionNavigation (alt+up/down) *)
  Tui_dialog.create ?theme ?color_enabled ~kind:Tui_dialog.Commands
    ~size:Tui_dialog.Large ~title:open_title ~section_navigation:true
    ~title_placeholder:open_placeholder (session_items @ project_items)

(* worktreeOptions(): canonical first, then current, deduped *)
let open_worktrees_dialog ?theme ?color_enabled ~home ~project_name ~canonical
    ~current_directory directories =
  let directories =
    canonical :: directories
    |> List.fold_left
         (fun acc directory ->
           if List.mem directory acc then acc else acc @ [ directory ])
         []
    |> List.stable_sort (fun a b ->
           if a = canonical then -1
           else if b = canonical then 1
           else if a = current_directory then -1
           else if b = current_directory then 1
           else 0)
  in
  let items =
    directories
    |> List.map (fun directory ->
           let title =
             if directory = canonical then
               Option.value project_name ~default:(basename directory)
             else basename directory
           in
           Tui_dialog.make_item
             ~value:
               (open_encode_target
                  (Open_project { directory; project_id = None }))
             ~title
             ~footer:(Worktree.abbreviate_home ~home directory)
             ~current:(directory = current_directory) ())
  in
  Tui_dialog.create ?theme ?color_enabled ~kind:Tui_dialog.Commands
    ~size:Tui_dialog.Large
    ~title:(Option.value project_name ~default:"Project" ^ " / Worktrees")
    ~title_placeholder:open_worktrees_placeholder ~section_navigation:true
    ~footer_actions:[ ("new worktree", "ctrl+n") ] ~footer_secondary:1
    ~empty_view:open_empty ~no_match_view:open_no_matching_worktrees items

let open_new_worktree_title project_name =
  Option.value project_name ~default:"Project" ^ " / New worktree"

(* ---------- DialogWorkspaces rendering ---------- *)

type workspace_load =
  | Workspaces_loading
  | Workspaces_failed of string
  | Workspaces_loaded

let workspaces_empty_lines = function
  | Workspaces_failed message ->
      [
        Worktree.dialog_error_title;
        message;
        Worktree.dialog_error_hint;
      ]
  | Workspaces_loading -> [ Worktree.dialog_empty_loading ]
  | Workspaces_loaded -> [ Worktree.dialog_empty_none ]

let workspaces_dialog ?theme ?color_enabled ?(load = Workspaces_loaded)
    ?(session_route = true) ?(keybinds = []) ~roots ~current_directory
    ~sessions ~project_id ~home ~to_delete ~removing () =
  (* dialog-workspaces.tsx actions resolve through the
     dialog.move_session.* keybind registry, not fixed keys *)
  let shortcut name default =
    match Tui_keybind.keys_for keybinds name with
    | key :: _ -> key
    | [] -> default
  in
  let options =
    Worktree.dialog_options ~roots ~current_directory ~sessions ~project_id
      ~home ~to_delete ~removing
      ~delete_shortcut:(shortcut "dialog.move_session.delete" "ctrl+d")
  in
  let items =
    options
    |> List.map (fun (option : Worktree.dialog_option) ->
           let directory, subdirectory =
             match option.value with
             | Worktree.Directory { directory; subdirectory } ->
                 (directory, subdirectory)
             | Worktree.New _ -> (option.title, false)
           in
           Tui_dialog.make_item
             ~value:
               (directory ^ if subdirectory then "\nsub" else "\nroot")
             ~title:(Option.value option.title_view ~default:option.title)
             ~category:option.category
             ~current:(Some directory = current_directory)
             ())
  in
  (* dialog-workspaces.tsx: default placeholder; actions
     move(session route)/new/delete/refresh grouped
     secondary(new,refresh) then primary(move,delete);
     empty/noMatch views by load state *)
  let secondary =
    [
      ("new", shortcut "dialog.move_session.new" "ctrl+a");
      ("refresh", shortcut "dialog.move_session.refresh" "ctrl+r");
    ]
  in
  let primary =
    (if session_route then
       [ ("move", shortcut "dialog.move_session.move" "ctrl+m") ]
     else [])
    @ [ ("delete", shortcut "dialog.move_session.delete" "ctrl+d") ]
  in
  Tui_dialog.create ?theme ?color_enabled ~kind:Tui_dialog.Commands
    ~size:Tui_dialog.Xlarge ~flat:true ~title:Worktree.dialog_title
    ~title_placeholder:(I18n.tr "Search")
    ~footer_actions:(secondary @ primary)
    ~footer_secondary:(List.length secondary)
    ~empty_view:(String.concat "\n" (workspaces_empty_lines load))
    ~no_match_view:"No worktrees found"
    ~render_filter:(match load with Workspaces_failed _ -> false | _ -> true)
    items

let workspace_decode value =
  match String.rindex_opt value '\n' with
  | Some index ->
      let directory = String.sub value 0 index in
      let kind =
        String.sub value (index + 1) (String.length value - index - 1)
      in
      Some
        (Worktree.Directory { directory; subdirectory = kind = "sub" })
  | None -> None

(* ---------- DialogHighlights ---------- *)

type highlight = { highlight_title : string; body : string }

let highlights_title version = "What's new in " ^ version
let highlights_max_height ~terminal_height =
  max 6 (terminal_height * 60 / 100 - 2)

(* backtick code spans lose the backticks in rendering *)
let highlight_body_lines ~width body =
  let stripped =
    body |> String.split_on_char '`' |> String.concat ""
  in
  wrap_words width stripped

let highlights_lines ~width items =
  items
  |> List.concat_map (fun item ->
         item.highlight_title :: highlight_body_lines ~width item.body @ [ "" ])
  |> (fun lines ->
       match List.rev lines with "" :: rest -> List.rev rest | _ -> lines)

let highlights_panel ?theme ?color_enabled ~version ~width ~max_height ~offset
    items =
  let lines = highlights_lines ~width:(max 1 (width - 8)) items in
  let _, shown = scroll_window ~max_height ~offset lines in
  Tui_dialogs.make_panel ?theme ?color_enabled
    ~title:(highlights_title version)
    ~footer_actions:[ ("ok", "enter") ] shown

(* ---------- DialogPair ---------- *)

type pair_info = {
  links : string list;
  localhost : string option;
  minutes : int;
  loopback : bool;
}

type pair_load =
  | Pair_loading
  | Pair_failed of string
  | Pair_loaded of pair_info

let pair_title = "Pair"
let pair_loading = "Loading server information…"
let pair_error_title = "Could not load server information"
let pair_error_hint = "Close and reopen Pair to try again."
let pair_loopback_hint =
  "Run `opencode service set hostname 0.0.0.0` to access the service remotely."

let pair_link ~code url =
  let base =
    if String.length url > 0 && url.[String.length url - 1] = '/' then
      String.sub url 0 (String.length url - 1)
    else url
  in
  base ^ "/auth/connect/" ^ code

let url_hostname url =
  match String.index_opt url '/' with
  | None -> url
  | Some _ -> (
      let after_scheme =
        match
          let rec find i =
            if i + 2 < String.length url && String.sub url i 3 = "://" then
              Some (i + 3)
            else if i + 2 < String.length url then find (i + 1)
            else None
          in
          find 0
        with
        | Some index -> String.sub url index (String.length url - index)
        | None -> url
      in
      let hostport =
        match String.index_opt after_scheme '/' with
        | Some index -> String.sub after_scheme 0 index
        | None -> after_scheme
      in
      if String.length hostport > 0 && hostport.[0] = '[' then
        match String.index_opt hostport ']' with
        | Some index -> String.sub hostport 0 (index + 1)
        | None -> hostport
      else
        match String.index_opt hostport ':' with
        | Some index -> String.sub hostport 0 index
        | None -> hostport)

let pair_info_of ~urls ~code ~expires_in =
  let links = List.map (pair_link ~code) urls in
  let localhost =
    match urls with
    | [] -> None
    | first :: _ ->
        let hostname = url_hostname first in
        let replaced =
          let rec find i =
            if i + String.length hostname <= String.length first
               && String.sub first i (String.length hostname) = hostname
            then i
            else find (i + 1)
          in
          let index = find 0 in
          String.sub first 0 index ^ "localhost"
          ^ String.sub first (index + String.length hostname)
              (String.length first - index - String.length hostname)
        in
        Some (pair_link ~code replaced)
  in
  {
    links;
    localhost;
    minutes = int_of_float (Float.round (float_of_int expires_in /. 60.0));
    loopback =
      List.exists
        (fun url ->
          List.mem (url_hostname url) [ "localhost"; "127.0.0.1"; "[::1]" ])
        urls;
  }

let pair_lines ~width = function
  | Pair_loading -> [ pair_loading ]
  | Pair_failed message -> [ pair_error_title; message; pair_error_hint ]
  | Pair_loaded info ->
      let intro =
        wrap_words width
          (Printf.sprintf
             "Open a link to connect. Links work once and expire in %d minutes."
             info.minutes)
      in
      let device =
        match info.localhost with
        | Some url -> [ ""; "This device"; url ]
        | None -> []
      in
      let links = "" :: "Links" :: info.links in
      let hint =
        if info.loopback then "" :: wrap_words width pair_loopback_hint else []
      in
      let qr =
        match info.links with
        | [] -> []
        | first :: _ ->
            "" :: String.split_on_char '\n'
                    (Qr.render_unicode_compact ~border:1 first)
      in
      intro @ device @ links @ hint @ qr

let pair_panel ?theme ?color_enabled ~width load =
  Tui_dialogs.make_panel ?theme ?color_enabled ~title:pair_title
    ~size:Tui_dialog.Large (pair_lines ~width:(max 1 (width - 8)) load)

(* ---------- DialogUpdate ---------- *)

type update_state =
  | Update_checking
  | Update_available
  | Update_available_version of string
  | Update_installing of string (* version *)
  | Update_installed
  | Update_installed_version of string
  | Update_current
  | Update_unavailable of string
  | Update_failed of string
  | Update_check_failed of string

let update_title = function
  | Update_installing _ -> "Updating OpenCode"
  | Update_available | Update_available_version _ | Update_failed _ ->
      "Update available"
  | _ -> (I18n.tr "Update")

let update_lines = function
  | Update_checking -> [ "Checking for updates…" ]
  | Update_available | Update_available_version _ ->
      [
        "An update is available. After installing, you'll be prompted to restart OpenCode.";
      ]
  | Update_installing version -> [ "Installing OpenCode " ^ version ^ "…" ]
  | Update_installed | Update_installed_version _ ->
      [
        "Update successful! Restart closes OpenCode, then run opencode to use the new version.";
      ]
  | Update_current -> [ "OpenCode is already up to date." ]
  | Update_unavailable message -> [ message ]
  | Update_failed message | Update_check_failed message -> [ message ]

(* buttons(): installing none; Skip always, then Update/Restart *)
let update_buttons = function
  | Update_installing _ -> []
  | Update_available | Update_available_version _ -> [ "Skip"; (I18n.tr "Update") ]
  | Update_installed | Update_installed_version _ -> [ "Skip"; "Restart" ]
  | _ -> [ "Skip" ]

type update_action = Update_skip | Update_install | Update_restart | Update_none

let update_confirm state active =
  match (state, List.nth_opt (update_buttons state) active) with
  | _, Some "Skip" -> Update_skip
  | (Update_available | Update_available_version _), Some "Update" ->
      Update_install
  | (Update_installed | Update_installed_version _), Some "Restart" ->
      Update_restart
  | _ -> Update_none

let update_move state active step =
  let count = List.length (update_buttons state) in
  if count = 0 then active else (active + step + count) mod count

(* routes/home.tsx UpdateNotification state from the update
   check: available/installed with version; remote flag is set
   by the caller for server-sourced updates. *)
let update_notification_of_state ?(remote = false) = function
  | Update_available_version version ->
      Some { Tui_feature.kind = `Available; version; remote }
  | Update_installed_version version ->
      Some { Tui_feature.kind = `Installed; version; remote }
  | _ -> None

let update_panel ?theme ?color_enabled ~active state =
  let buttons =
    update_buttons state
    |> List.mapi (fun i label ->
           if i = active then "[" ^ label ^ "]" else label)
  in
  Tui_dialogs.make_panel ?theme ?color_enabled ~title:(update_title state)
    (update_lines state
    @ (if buttons = [] then [] else [ ""; String.concat "  " buttons ]))

(* ---------- context/update-notification.tsx ---------- *)

(* Notice = ClientNotice & (client | server+remote). The home
   slot shows [notification]; [versions] is the persisted
   update-notifications storage ({versions:[...]}), entries
   "source:version" plus legacy bare client versions. *)
type update_notice = {
  notice_kind : [ `Available | `Installed ];
  notice_version : string;
  notice_source : [ `Client | `Server ];
  notice_remote : bool;
}

type update_notification_state = {
  notification : update_notice option;
  versions : string list;
  (* epilogue.updatedVersion: set on every local install path *)
  epilogue_version : string option;
}

let update_notification_empty =
  { notification = None; versions = []; epilogue_version = None }

let update_versions_of_json json =
  match Json.find "versions" json with
  | Some (Json.Array items) ->
      List.filter_map
        (function Json.String version -> Some version | _ -> None)
        items
  | _ -> []

let update_versions_to_json versions =
  Json.Object
    [ ("versions", Json.Array (List.map (fun v -> Json.String v) versions)) ]

(* notify(): installed (unless remote server) arms the epilogue
   even when the notice itself was already dismissed; a notice
   whose source:version (or legacy bare client version) is in
   history never shows; a server notice never replaces a client
   one. No updater = no notifications at all. *)
let update_notify ~has_updater state notice =
  if not has_updater then state
  else
    let state =
      if
        notice.notice_kind = `Installed
        && not (notice.notice_source = `Server && notice.notice_remote)
      then { state with epilogue_version = Some notice.notice_version }
      else state
    in
    let source =
      match notice.notice_source with `Client -> "client" | `Server -> "server"
    in
    if
      List.mem (source ^ ":" ^ notice.notice_version) state.versions
      || (notice.notice_source = `Client
         && List.mem notice.notice_version state.versions)
    then state
    else
      match state.notification with
      | Some current
        when notice.notice_source = `Server
             && current.notice_source = `Client ->
          state
      | _ -> { state with notification = Some notice }

(* dismiss(): only interactions with the automatic notification
   update its history; history keeps the last 100 entries. *)
let update_dismiss state =
  match state.notification with
  | None -> state
  | Some current ->
      let source =
        match current.notice_source with
        | `Client -> "client"
        | `Server -> "server"
      in
      let versions = state.versions @ [ source ^ ":" ^ current.notice_version ] in
      let versions =
        let excess = List.length versions - 100 in
        if excess <= 0 then versions
        else List.filteri (fun i _ -> i >= excess) versions
      in
      { state with notification = None; versions }

(* open(origin): from the notification, a remote server notice
   does not open the dialog; a known notice re-seeds the dialog
   state unless an install of it is running/finished; check runs
   only when state is undefined/failed. Returns
   (dialog_state, run_check) or None when it does not open. *)
let update_open ~has_updater ~origin state dialog_state =
  if not has_updater then None
  else
    let known =
      match state.notification with
      | Some notice
        when notice.notice_source = `Client || not notice.notice_remote ->
          Some notice
      | _ -> None
    in
    if origin = `Notification && known = None then None
    else
      let dialog_state =
        match known with
        | Some notice -> (
            match dialog_state with
            | Update_installing _ -> dialog_state
            | Update_installed_version version
              when version = notice.notice_version ->
                dialog_state
            | _ -> (
                match notice.notice_kind with
                | `Available -> Update_available_version notice.notice_version
                | `Installed -> Update_installed_version notice.notice_version))
        | None -> dialog_state
      in
      let run_check =
        match dialog_state with
        | Update_checking | Update_failed _ | Update_check_failed _ -> true
        | _ -> false
      in
      Some (dialog_state, run_check)

(* install()/check()/restart() state transitions *)
let update_install_start = function
  | Update_available_version version -> Some (Update_installing version)
  | _ -> None

let update_install_done version = Update_installed_version version
let update_install_failed message = Update_failed message

(* check(): an installing state left over when check settles is
   cleared; unavailable carries its message; installed arms the
   epilogue. *)
let update_check_settled state result =
  let state =
    match state with Update_installing _ -> Update_current | state -> state
  in
  match result with
  | `Unavailable message -> (Update_unavailable message, Some message, None)
  | `Notice notice ->
      let epilogue =
        if notice.notice_kind = `Installed then Some notice.notice_version
        else None
      in
      let dialog =
        match notice.notice_kind with
        | `Available -> Update_available_version notice.notice_version
        | `Installed -> Update_installed_version notice.notice_version
      in
      (dialog, None, epilogue)
  | `None -> (state, None, None)

let update_restart = function
  | Update_installed | Update_installed_version _ -> true
  | _ -> false

(* ---------- component/reconnecting.tsx + app.tsx grace ---------- *)

(* app.tsx: connected hides at once; "reconnecting" surfaces
   after 1000ms, any other non-connected status after 5000ms.
   A status change restarts the timer. *)
type connection_status = Connected | Reconnecting_status | Connecting

let reconnect_grace_ms = function
  | Connected -> None
  | Reconnecting_status -> Some 1000
  | Connecting -> Some 5000

let reconnecting_visible ~status ~since_ms ~now_ms =
  match reconnect_grace_ms status with
  | None -> false
  | Some grace -> now_ms -. since_ms >= float_of_int grace

let reconnecting_lines ~managed =
  if managed then
    [ "Restarting service…"; "Your session will resume automatically." ]
  else
    [ "Connection lost…"; "Reconnecting to the server automatically." ]

(* Centered 48-wide (max 90%) box over a dimmed screen. *)
let reconnecting_box_width ~width = min 48 (width * 90 / 100)

(* ---------- component/startup-loading.tsx ---------- *)

(* Show only if startup takes >500ms; once shown, hold at least
   3000ms from when it appeared ("Finishing startup…" while
   holding). ready flips back to not-ready cancel the hold. *)
type startup_loading = {
  startup_show : bool;
  startup_stamp_ms : float; (* when shown *)
  startup_wait_since_ms : float option; (* not-ready since *)
}

let startup_loading_empty =
  { startup_show = false; startup_stamp_ms = 0.; startup_wait_since_ms = None }

let startup_loading_step state ~ready ~now_ms =
  if ready then
    if not state.startup_show then
      { state with startup_wait_since_ms = None }
    else if now_ms -. state.startup_stamp_ms >= 3000. then
      { startup_loading_empty with startup_stamp_ms = state.startup_stamp_ms }
    else { state with startup_wait_since_ms = None }
  else if state.startup_show then state
  else
    match state.startup_wait_since_ms with
    | None -> { state with startup_wait_since_ms = Some now_ms }
    | Some since ->
        if now_ms -. since >= 500. then
          {
            startup_show = true;
            startup_stamp_ms = now_ms;
            startup_wait_since_ms = None;
          }
        else state

let startup_loading_text ~ready ~label =
  if ready then "Finishing startup…"
  else Option.value label ~default:"Loading plugins…"

(* app.tsx label: plugins ready but session resolving *)
let startup_loading_label ~plugins_ready =
  if plugins_ready then "Loading session…" else "Loading plugins…"

(* ---------- component/migration-overlay.tsx ---------- *)

type migration_progress = {
  migration_label : string;
  migration_numerator : int option;
  migration_denominator : int option;
}

type migration_status =
  | Migration_running of migration_progress
  | Migration_completed
  | Migration_required
  | Migration_error of string

let migration_status_of_json json =
  match Json.find "status" json with
  | Some (Json.String "running") ->
      let progress =
        match Json.find "progress" json with
        | Some (Json.Object _ as value) -> value
        | _ -> Json.Object []
      in
      let int_field name =
        match Json.find name progress with
        | Some (Json.Number raw) -> int_of_string_opt raw
        | _ -> None
      in
      Migration_running
        {
          migration_label =
            (match Json.find "label" progress with
             | Some (Json.String label) -> label
             | _ -> "");
          migration_numerator = int_field "numerator";
          migration_denominator = int_field "denominator";
        }
  | Some (Json.String "completed") -> Migration_completed
  | Some (Json.String "error") ->
      Migration_error
        (match Json.find "error" json with
         | Some (Json.String error) -> error
         | _ -> "")
  | _ -> Migration_required

(* count(): " n" / " n/d" suffix *)
let migration_count progress =
  match (progress.migration_numerator, progress.migration_denominator) with
  | None, _ -> ""
  | Some numerator, None -> " " ^ string_of_int numerator
  | Some numerator, Some denominator ->
      " " ^ string_of_int numerator ^ "/" ^ string_of_int denominator

let migration_line progress = progress.migration_label ^ migration_count progress

(* Poll loop: first poll after one interval (1000ms default),
   then every interval; transient failures (transport or
   HTTP >= 500) retry about 30 polls, then the error toast
   "Data migration failed" for 10s. A successful poll resets
   the failure count; completed stops; error status throws. *)
let migration_interval_ms = 1000
let migration_retries = 30
let migration_error_title = "Data migration failed"
let migration_error_duration_ms = 10_000

let migration_transient ~transport ~status =
  transport || (match status with Some code -> code >= 500 | None -> false)

type migration_poll =
  | Migration_show of migration_progress option
  | Migration_done
  | Migration_retry of int (* failures so far *)
  | Migration_failed of string

let migration_poll_step ~failures = function
  | `Status (Migration_running progress) -> Migration_show (Some progress)
  | `Status Migration_completed -> Migration_done
  | `Status Migration_required -> Migration_show None
  | `Status (Migration_error error) -> Migration_failed error
  | `Transient message ->
      if failures + 1 > migration_retries then Migration_failed message
      else Migration_retry (failures + 1)
  | `Fatal message -> Migration_failed message

(* ---------- component/error-component.tsx ---------- *)

type crash_palette = {
  crash_bg : string;
  crash_element : string;
  crash_border_subtle : string;
  crash_text : string;
  crash_muted : string;
  crash_primary : string;
  crash_on_primary : string;
  crash_error : string;
  crash_success : string;
}

(* Safe fallback palette per mode (mirrors theme opencode.json) *)
let crash_palette ~light =
  if light then
    {
      crash_bg = "#ffffff";
      crash_element = "#f5f5f5";
      crash_border_subtle = "#d4d4d4";
      crash_text = "#1a1a1a";
      crash_muted = "#8a8a8a";
      crash_primary = "#3b7dd8";
      crash_on_primary = "#ffffff";
      crash_error = "#d1383d";
      crash_success = "#3d9a57";
    }
  else
    {
      crash_bg = "#0a0a0a";
      crash_element = "#1e1e1e";
      crash_border_subtle = "#3c3c3c";
      crash_text = "#eeeeee";
      crash_muted = "#808080";
      crash_primary = "#fab283";
      crash_on_primary = "#0a0a0a";
      crash_error = "#e06c75";
      crash_success = "#7fd88f";
    }

let crash_message message =
  if message = "" then "An unknown error occurred." else message

let crash_stack stack =
  if stack = "" then "No stack trace available." else stack

type crash_copy_state = Crash_idle | Crash_copied | Crash_copy_failed

let crash_action_labels copy_state =
  [
    ( "c",
      match copy_state with
      | Crash_idle -> "Copy report"
      | Crash_copied -> "✓ Copied"
      | Crash_copy_failed -> "Copy failed" );
    ("r", "Restart");
    ("q", "Quit");
  ]

let crash_move selected delta =
  let count = 3 in
  (selected + delta + count) mod count

type crash_key_action =
  | Crash_copy
  | Crash_restart
  | Crash_quit
  | Crash_move of int
  | Crash_scroll of int (* lines; page/home/end resolved by caller *)
  | Crash_scroll_page of int
  | Crash_scroll_home
  | Crash_scroll_end
  | Crash_activate
  | Crash_none

(* useKeyboard: ctrl+c quit, return activates, left/right/tab
   move between buttons, vertical keys scroll the stack,
   q/c/r direct. *)
let crash_key ~selected ~ctrl name =
  if ctrl && name = "c" then Crash_quit
  else
    match name with
    | "return" -> Crash_activate
    | "left" -> Crash_move (crash_move selected (-1))
    | "right" -> Crash_move (crash_move selected 1)
    | "tab" -> Crash_move (crash_move selected 1)
    | "shift+tab" -> Crash_move (crash_move selected (-1))
    | "up" -> Crash_scroll (-1)
    | "down" -> Crash_scroll 1
    | "pageup" -> Crash_scroll_page (-1)
    | "pagedown" -> Crash_scroll_page 1
    | "home" -> Crash_scroll_home
    | "end" -> Crash_scroll_end
    | "q" -> Crash_quit
    | "c" -> Crash_copy
    | "r" -> Crash_restart
    | _ -> Crash_none

let crash_activate selected =
  match selected with 0 -> Crash_copy | 1 -> Crash_restart | _ -> Crash_quit

(* Responsive thresholds *)
let crash_content_width ~width = min 84 (max 24 (width - 4))
let crash_show_subtext ~height = height >= 18
let crash_show_footer ~height = height >= 20

let crash_footer_lines copy_state version =
  [
    (match copy_state with
     | Crash_copied -> "Report copied — paste it into a new GitHub issue."
     | Crash_copy_failed ->
         "Clipboard write failed. Try again or report the crash manually."
     | Crash_idle -> "Copy the report and open a GitHub issue to help us fix this.");
    "OpenCode " ^ version;
  ]

(* util/system.ts describeOS/describeTerminal *)
let describe_os ~platform ~release ~arch ~processor_identifier =
  let name =
    match platform with
    | "darwin" -> "macOS"
    | "win32" -> "Windows"
    | "linux" -> "Linux"
    | other -> other
  in
  let emulated =
    platform = "win32" && arch = "x64"
    &&
    match processor_identifier with
    | Some value ->
        String.length value >= 3 && String.sub value 0 3 = "ARM"
    | None -> false
  in
  Printf.sprintf "%s %s (%s%s)" name release arch
    (if emulated then ", emulated on ARM64" else "")

let describe_terminal ~env =
  let program =
    match env "TERM_PROGRAM" with
    | Some value when value <> "" -> value
    | _ -> (
        match env "TERM" with
        | Some value when value <> "" -> value
        | _ -> "unknown")
  in
  let version =
    match env "TERM_PROGRAM_VERSION" with
    | Some value when value <> "" -> " " ^ value
    | _ -> ""
  in
  let multiplexer =
    if env "TMUX" <> None then " in tmux"
    else if env "STY" <> None then " in screen"
    else ""
  in
  program ^ version ^ multiplexer

(* buildIssueURL: prefilled bug-report form; the stack is
   budgeted against the fully URL-encoded length (6000 max)
   with a truncation marker. *)
let crash_issue_url ~message ~stack ~version ~os ~terminal =
  let encode text =
    (* URLSearchParams application/x-www-form-urlencoded *)
    let buf = Buffer.create (String.length text) in
    String.iter
      (fun c ->
        match c with
        | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
            Buffer.add_char buf c
        | ' ' -> Buffer.add_char buf '+'
        | c ->
            Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
      text;
    Buffer.contents buf
  in
  let build body =
    "https://github.com/anomalyco/opencode/issues/new?template=bug-report.yml"
    ^ "&title=" ^ encode ("TUI crash: " ^ message)
    ^ "&opencode-version=" ^ encode version
    ^ "&os=" ^ encode os
    ^ "&terminal=" ^ encode terminal
    ^ "&reproduce="
    ^ encode
        "Reported automatically from the OpenCode crash screen. If you can, \
         describe what you were doing when it crashed."
    ^ "&description=" ^ encode body
  in
  let head =
    "The OpenCode TUI crashed with an unexpected error.\n\n**Error:** "
    ^ message ^ "\n\n**Stack trace:**\n"
  in
  let set_body stack = build (head ^ "```\n" ^ stack ^ "\n```") in
  let full = set_body stack in
  if String.length full <= 6000 then full
  else
    let marker = "\n… (truncated)" in
    (* largest raw stack prefix (JS slice is UTF-16 units; a byte
       prefix that splits UTF-8 is backed off to a boundary) *)
    let boundary n =
      let rec go i =
        if i <= 0 then 0
        else if Char.code stack.[i] land 0xc0 = 0x80 then go (i - 1)
        else i
      in
      if n >= String.length stack then String.length stack else go n
    in
    let rec search lo hi =
      if lo >= hi then lo
      else
        let mid = (lo + hi + 1) / 2 in
        let url = set_body (String.sub stack 0 (boundary mid) ^ marker) in
        if String.length url <= 6000 then search mid hi else search lo (mid - 1)
    in
    let keep = search 0 (String.length stack) in
    set_body (String.sub stack 0 (boundary keep) ^ marker)

(* Plain-line crash screen (headline, error panel, actions,
   stack panel, footer) at the component's thresholds. *)
let crash_lines ~width ~height ~message ~stack ~version ~selected ~copy_state
    ~scroll =
  let content = crash_content_width ~width in
  let center text =
    let w = Tui.text_width text in
    let left = max 0 ((width - w) / 2) in
    String.make left ' ' ^ text
  in
  let panel ~title lines =
    let inner = max 1 (content - 4) in
    let border_top =
      let label = " " ^ title ^ " " in
      "╭─" ^ label
      ^ String.concat "" (List.init (max 0 (content - 3 - Tui.text_width label)) (fun _ -> "─"))
      ^ "╮"
    in
    let body =
      List.map
        (fun line ->
          let line = Tui.truncate inner line in
          "│ " ^ line
          ^ String.make (max 0 (inner - Tui.text_width line)) ' '
          ^ " │")
        lines
    in
    let border_bottom = "╰" ^ String.concat "" (List.init (max 0 (content - 2)) (fun _ -> "─")) ^ "╯" in
    List.map center (border_top :: body @ [ border_bottom ])
  in
  let headline =
    [ center "OpenCode crashed" ]
    @
    if crash_show_subtext ~height then
      [ center "An unexpected error stopped the session." ]
    else []
  in
  let error_panel = panel ~title:"Error" [ crash_message message ] in
  let actions =
    crash_action_labels copy_state
    |> List.mapi (fun i (key, label) ->
           let label =
             if i = selected then "[ " ^ label ^ " ]" else "  " ^ label ^ "  "
           in
           (label, key))
  in
  let action_row =
    center (String.concat "  " (List.map fst actions))
  in
  let key_row =
    center
      (String.concat "  "
         (List.map
            (fun (label, key) ->
              let w = Tui.text_width label in
              String.make (max 0 ((w - 1) / 2)) ' ' ^ key
              ^ String.make (max 0 (w - 1 - ((w - 1) / 2))) ' ')
            actions))
  in
  let stack_lines_all =
    String.split_on_char '\n' (crash_stack stack)
  in
  let footer =
    if crash_show_footer ~height then
      List.map center (crash_footer_lines copy_state version)
    else []
  in
  let fixed =
    headline @ [ "" ] @ error_panel @ [ "" ] @ [ action_row; key_row ] @ [ "" ]
  in
  let stack_room =
    max 3 (height - List.length fixed - List.length footer - 2)
  in
  let scroll =
    max 0 (min scroll (max 0 (List.length stack_lines_all - stack_room)))
  in
  let stack_visible =
    stack_lines_all
    |> List.filteri (fun i _ -> i >= scroll && i < scroll + stack_room)
  in
  let stack_panel = panel ~title:"Stack trace" stack_visible in
  let lines = fixed @ stack_panel @ footer in
  let lines =
    if List.length lines < height then
      lines @ List.init (height - List.length lines) (fun _ -> "")
    else List.filteri (fun i _ -> i < height) lines
  in
  List.map (fun line -> Tui.pad width (Tui.truncate width line)) lines


(* ---------- DialogExperiments ---------- *)

type experiment = {
  experiment_id : string;
  experiment_title : string;
  experiment_description : string;
  experiment_default : bool;
  experiment_flag : string option;
}

(* dialog-experiments.tsx registry, verbatim order *)
let experiments =
  [
    {
      experiment_id = "new-designs";
      experiment_title = "New designs";
      experiment_description = "Preview the new TUI designs";
      experiment_default = true;
      experiment_flag = None;
    };
    {
      experiment_id = "client-mcp";
      experiment_title = "TUI tools";
      experiment_description =
        "Let the agent open terminals in this TUI (requires server support)";
      experiment_default = false;
      experiment_flag = None;
    };
    {
      experiment_id = "session-find";
      experiment_title = "Find in session";
      experiment_description =
        "Search the open session's messages with /find or <leader>f";
      experiment_default = false;
      experiment_flag = None;
    };
    {
      experiment_id = "compaction_fold";
      experiment_title = "Fold compactions";
      experiment_description =
        "Show a finished compaction as one line that opens its summary";
      experiment_default = false;
      experiment_flag = None;
    };
    {
      experiment_id = "terminal-results";
      experiment_title = "Terminal result badges";
      experiment_description =
        "Report unread completions and errors to terminals that support OSC 7501";
      experiment_default = false;
      experiment_flag = None;
    };
    {
      experiment_id = "rich_media";
      experiment_title = "Rich media";
      experiment_description =
        "Inline video, a fullscreen media viewer and picture-in-picture";
      experiment_default = false;
      experiment_flag = Some "rich_media";
    };
  ]

let experiments_title = "Experiments"
let experiments_empty = "No experiments available"

let experiment_enabled ~config ~flag_enabled experiment =
  match experiment.experiment_flag with
  | Some flag -> flag_enabled flag
  | None -> (
      match List.assoc_opt experiment.experiment_id config with
      | Some value -> value
      | None -> experiment.experiment_default)

let experiment_env_locked_message experiment =
  "OPENCODE_FLAGS sets " ^ experiment.experiment_title
  ^ ", so this setting cannot change it"

type experiment_change =
  | Experiment_toggle of string * bool (* id, next *)
  | Experiment_env_locked of string (* toast message *)
  | Experiment_saving

let experiment_change ~config ~flag_enabled ~flag_source_env ~saving experiment =
  if saving then Experiment_saving
  else if
    experiment.experiment_flag <> None
    && flag_source_env (Option.get experiment.experiment_flag)
  then Experiment_env_locked (experiment_env_locked_message experiment)
  else
    Experiment_toggle
      ( experiment.experiment_id,
        not (experiment_enabled ~config ~flag_enabled experiment) )

let experiments_dialog ?theme ?color_enabled ~config ~flag_enabled () =
  let items =
    experiments
    |> List.map (fun experiment ->
           Tui_dialog.make_item ~value:experiment.experiment_id
             ~title:experiment.experiment_title
             ~search_text:experiment.experiment_description
             ~footer:
               (if experiment_enabled ~config ~flag_enabled experiment then "on"
                else "off")
             ())
  in
  Tui_dialog.create ?theme ?color_enabled ~kind:Tui_dialog.Commands
    ~title:experiments_title ~title_placeholder:(I18n.tr "Search") items

(* ---------- DialogStash ---------- *)

(* prompt is the full PromptInfo JSON as stored (text/files/agents/
   skills/pasted/mode): another terminal's entry must survive a
   rewrite here byte-semantically, and remove() matches by deep
   equality on {prompt, timestamp} (prompt/stash.tsx). *)
type stash_entry = {
  stash_id : string;
  text : string;
  timestamp_ms : float;
  prompt : Json.t;
}

let stash_title = "Stash"
let stash_delete_shortcut = "ctrl+d"

(* getRelativeTime; >= 7d falls back to Locale.datetime (caller text) *)
let stash_relative_time ~now_ms ~datetime timestamp_ms =
  let diff = now_ms -. timestamp_ms in
  let seconds = int_of_float (diff /. 1000.0) in
  let minutes = seconds / 60 in
  let hours = minutes / 60 in
  let days = hours / 24 in
  if seconds < 60 then "just now"
  else if minutes < 60 then string_of_int minutes ^ "m ago"
  else if hours < 24 then string_of_int hours ^ "h ago"
  else if days < 7 then string_of_int days ^ "d ago"
  else datetime timestamp_ms

let stash_preview ?(max_length = 50) text =
  let first_line =
    match String.index_opt text '\n' with
    | Some index -> String.sub text 0 index
    | None -> text
  in
  truncate_locale max_length (String.trim first_line)

let stash_line_count text =
  List.length (String.split_on_char '\n' text)

(* most recent first; deleting row asks for the second press *)
let stash_dialog ?theme ?color_enabled
    ?(shortcut = stash_delete_shortcut) ~now_ms ~datetime ~to_delete entries =
  let items =
    entries |> List.rev
    |> List.map (fun entry ->
           let deleting = to_delete = Some entry.stash_id in
           let lines = stash_line_count entry.text in
           Tui_dialog.make_item ~value:entry.stash_id
             ~title:
               (if deleting then
                  "Press " ^ shortcut ^ " again to confirm"
                else stash_preview entry.text)
             ~description:
               (stash_relative_time ~now_ms ~datetime entry.timestamp_ms)
             ?footer:
               (if lines > 1 then Some ("~" ^ string_of_int lines ^ " lines")
                else None)
             ())
  in
  (* dialog-stash.tsx: default placeholder, delete footer action *)
  Tui_dialog.create ?theme ?color_enabled ~kind:Tui_dialog.Commands
    ~title:stash_title ~title_placeholder:(I18n.tr "Search")
    ~footer_actions:[ ("delete", shortcut) ] items

type stash_delete_step = Stash_arm of string | Stash_delete_now of string

let stash_delete_step ~to_delete entry_id =
  if to_delete = Some entry_id then Stash_delete_now entry_id
  else Stash_arm entry_id

(* ---------- DialogImagePreview ---------- *)

type image_item = { uri : string; mention : string option }

let image_title ~index ~count =
  Printf.sprintf "Image %d of %d" (index + 1) count

let image_height ~terminal_height = max 3 (terminal_height - 8)

let image_clamp_index ~count initial =
  max 0 (min (count - 1) initial)

let image_move ~count index direction =
  if count < 2 then index else (index + direction + count) mod count

let image_footer_label ~failed ~index item =
  if failed then (I18n.tr "No preview")
  else Option.value item.mention ~default:("Image " ^ string_of_int (index + 1))

let image_panel ?theme ?color_enabled ~failed ~index images =
  let count = List.length images in
  let index = image_clamp_index ~count index in
  let item = List.nth_opt images index in
  let label =
    match item with
    | Some item -> image_footer_label ~failed ~index item
    | None -> (I18n.tr "No preview")
  in
  let footer =
    if count > 1 then [ ("previous", "←"); ("next", "→") ] else []
  in
  Tui_dialogs.make_panel ?theme ?color_enabled
    ~title:(image_title ~index ~count) ~size:Tui_dialog.Xlarge
    ~footer_actions:footer
    [ (match item with Some item -> item.uri | None -> ""); label ]

(* DialogImagePreview mouse: xlarge centered box (pad/header/pad,
   image max(3,h-8), footer gap + band under new designs, legacy
   footer row between pads); footer previous/next are clickable,
   the esc label and backdrop close, other inside clicks do
   nothing (dialog.tsx backdrop onMouseUp, content stops it). *)
type image_hit = Image_prev | Image_next | Image_close | Image_inside

let image_hit ~width ~height ~count ~new_designs ~x ~y =
  let bw = min (Tui_dialog.dialog_width Tui_dialog.Xlarge) (max 1 (width - 2)) in
  let box_x = max 0 ((width - bw) / 2) in
  let img_h = image_height ~terminal_height:height in
  let box_h = if new_designs then img_h + 7 else img_h + 6 in
  let box_y = max 0 ((height - box_h) / 2) in
  if x < box_x || x >= box_x + bw || y < box_y || y >= box_y + box_h then
    Image_close
  else if
    y = box_y + 1
    && x >= box_x + bw - Tui_dialog.dialog_inset - 3
    && x < box_x + bw - Tui_dialog.dialog_inset
  then Image_close
  else if count < 2 then Image_inside
  else if new_designs then
    (* primary band items right-aligned, band inset 2:
       " previous \xe2\x86\x90 " (12) gap 1 " next \xe2\x86\x92 " (8) *)
    if y <> box_y + img_h + 5 then Image_inside
    else
      let right = box_x + bw - 2 in
      if x >= right - 8 && x < right then Image_next
      else if x >= right - 21 && x < right - 9 then Image_prev
      else Image_inside
  else if y <> box_y + img_h + 4 then Image_inside
  else if x >= box_x + 3 && x < box_x + 13 then Image_prev
  else if x >= box_x + bw - 9 && x < box_x + bw - 3 then Image_next
  else Image_inside

(* ---------- rich media: component/media/{model,viewer,pip,
   seek-bar}.tsx + context/media.tsx (rich_media flag) ---------- *)

type media_kind = Media_image | Media_video | Media_other

type media_item = {
  media_id : string;
  kind : media_kind;
  mime : string;
  uri : string;
  name : string option;
  path : string option; (* absolute path on this terminal's machine *)
  source : string option; (* file:// the sent copy was read from *)
  mention : string option;
}

let media_make ?name ?path ?source ?mention ~id ~kind ~mime uri =
  { media_id = id; kind; mime; uri; name; path; source; mention }

(* model.ts MEDIA_EXTENSIONS: note .bmp/.svg/.avif are absent *)
let media_mime_of_name name =
  let lower = String.lowercase_ascii name in
  List.find_map
    (fun (ext, mime) ->
      if Filename.check_suffix lower ext then Some mime else None)
    [
      (".gif", "image/gif");
      (".jpeg", "image/jpeg");
      (".jpg", "image/jpeg");
      (".png", "image/png");
      (".webp", "image/webp");
      (".mp4", "video/mp4");
      (".mov", "video/quicktime");
      (".m4v", "video/x-m4v");
    ]

(* model.ts mediaKind: mime wins; a missing/generic mime sniffs the
   name's extension; any other concrete mime is "other" *)
let media_kind_of ~mime ?name () =
  let type_ = String.lowercase_ascii mime in
  let starts prefix =
    String.length type_ >= String.length prefix
    && String.sub type_ 0 (String.length prefix) = prefix
  in
  if starts "image/" then Media_image
  else if starts "video/" then Media_video
  else if type_ <> "" && type_ <> "application/octet-stream" then Media_other
  else
    match Option.bind name media_mime_of_name with
    | Some sniffed ->
        if String.sub sniffed 0 6 = "image/" then Media_image else Media_video
    | None -> Media_other

let media_playable_mimes = [ "video/mp4"; "video/quicktime"; "video/x-m4v" ]

(* model.ts isPlayableVideo: container only, codec unknown till open *)
let media_is_playable item =
  item.kind = Media_video
  && List.exists
       (fun mime -> List.mem mime media_playable_mimes)
       (String.lowercase_ascii item.mime
       :: (match media_mime_of_name (Option.value item.path ~default:(Option.value item.name ~default:"")) with
           | Some mime -> [ mime ]
           | None -> []))

let media_basename name =
  (* a backslash separates only in a Windows path (model.ts
     mediaName via pathFlavor) *)
  let windows =
    String.length name >= 3
    && ((name.[1] = ':' && (name.[2] = '\\' || name.[2] = '/'))
       || (String.length name >= 2 && name.[0] = '\\' && name.[1] = '\\'))
  in
  let sep = if windows then '\\' else '/' in
  match String.rindex_opt name sep with
  | Some i when windows || true ->
      let base = String.sub name (i + 1) (String.length name - i - 1) in
      if windows then
        match String.rindex_opt base '/' with
        | Some j -> String.sub base (j + 1) (String.length base - j - 1)
        | None -> base
      else base
  | _ -> name

let media_name item =
  match item.name with
  | Some name when media_basename name <> "" -> media_basename name
  | _ -> (
      match item.kind with
      | Media_image -> "Image"
      | Media_video -> "Video"
      | Media_other -> "File")

let media_percent_decode text =
  let hex c =
    if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
    else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
    else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
    else None
  in
  let buffer = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if
        text.[i] = '%' && i + 2 < String.length text
        && hex text.[i + 1] <> None && hex text.[i + 2] <> None
      then begin
        Buffer.add_char buffer
          (Char.chr
             ((Option.get (hex text.[i + 1]) * 16)
             + Option.get (hex text.[i + 2])));
        go (i + 3)
      end
      else begin
        Buffer.add_char buffer text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buffer

(* model.ts mediaPath: local path, else the file: URL's path
   (uri first, then source); Windows drive/UNC keep backslashes *)
let media_path item =
  match item.path with
  | Some _ as path -> path
  | None ->
      let url =
        let lower = String.lowercase_ascii item.uri in
        if String.length lower >= 5 && String.sub lower 0 5 = "file:" then
          Some item.uri
        else item.source
      in
      (match url with
       | None -> None
       | Some url ->
           let lower = String.lowercase_ascii url in
           if not (String.length lower >= 5 && String.sub lower 0 5 = "file:")
           then None
           else
             let rest = String.sub url 5 (String.length url - 5) in
             let host, pathname =
               if String.length rest >= 2 && String.sub rest 0 2 = "//" then
                 let after = String.sub rest 2 (String.length rest - 2) in
                 match String.index_opt after '/' with
                 | Some i ->
                     ( String.sub after 0 i,
                       String.sub after i (String.length after - i) )
                 | None -> (after, "")
               else ("", rest)
             in
             let pathname = media_percent_decode pathname in
             if host <> "" then
               Some
                 ("\\\\" ^ host
                 ^ String.map (fun c -> if c = '/' then '\\' else c) pathname)
             else if
               String.length pathname >= 3
               && pathname.[0] = '/'
               && ((pathname.[1] >= 'a' && pathname.[1] <= 'z')
                  || (pathname.[1] >= 'A' && pathname.[1] <= 'Z'))
               && pathname.[2] = ':'
             then
               Some
                 (String.map
                    (fun c -> if c = '/' then '\\' else c)
                    (String.sub pathname 1 (String.length pathname - 1)))
             else Some pathname)

(* model.ts mediaSource/mediaFileKey: a file spelling names the
   file (drive letter upper-cased), other URIs name their content *)
let media_source_key item =
  match media_path item with
  | Some path ->
      if
        String.length path >= 2
        && path.[1] = ':'
        && path.[0] >= 'a' && path.[0] <= 'z'
      then String.make 1 (Char.uppercase_ascii path.[0])
           ^ String.sub path 1 (String.length path - 1)
      else path
  | None -> item.uri

(* model.ts viewerMedia: each file once at first appearance; the
   index is [item]'s file, or the last item without one *)
let media_viewer_items ?item items =
  let seen = ref [] in
  let unique =
    List.filter
      (fun entry ->
        let key = media_source_key entry in
        if List.mem_assoc key !seen then false
        else begin
          seen := (key, List.length !seen) :: !seen;
          true
        end)
      items
  in
  let index =
    match item with
    | Some item -> Option.value (List.assoc_opt (media_source_key item) !seen) ~default:0
    | None -> List.length unique - 1
  in
  (unique, max 0 index)

(* viewer.tsx unsupported() *)
let media_playable_hint =
  "The viewer plays MP4, MOV and M4V files with H.264 video and AAC audio."

let media_unsupported item =
  match item.kind with
  | Media_other -> Some [ "No preview for this file"; item.mime ]
  | Media_video when not (media_is_playable item) ->
      Some
        [
          "Can't play " ^ (if item.mime = "" then "this video" else item.mime);
          media_playable_hint;
        ]
  | _ -> None

(* tile.tsx formatDuration / seek-bar.tsx formatTimecode *)
let media_format_duration seconds =
  let total = max 0 (int_of_float (Float.round seconds)) in
  let minutes = total / 60 in
  let clock = Printf.sprintf "%d:%02d" (minutes mod 60) (total mod 60) in
  if total >= 3600 then
    Printf.sprintf "%d:%s" (total / 3600)
      (if String.length clock < 5 then "0" ^ clock else clock)
  else clock

let media_format_timecode seconds =
  media_format_duration (Float.floor (max 0. seconds))

(* viewer.tsx geometry: roomy at height >= 22 (header/stage/
   controls gain a margin row), filmstrip over 1 item at
   height >= 24 (CARD_HEIGHT 4 + name row, marginTop 1) *)
let media_roomy ~height = height >= 22
let media_filmstrip ~height ~count = count > 1 && height >= 24

(* viewer.tsx strip(): cards share the width evenly within
   [12,18], the window keeps the current item near its middle *)
let media_strip ~width ~count ~index =
  if count <= 0 then (12, 0, 0)
  else
    let room = width - 4 + 2 in
    let card = max 12 (min 18 (room / count - 2)) in
    let shown = max 1 (min count (room / (card + 2))) in
    let first = max 0 (min (count - shown) (index - (shown / 2))) in
    (card, first, shown)

(* pip.tsx geometry: width clamp(round(w/3), min(24,w), 48);
   video height from aspect (16/9 until metadata), at most half
   the terminal; until dragged it sits right, above the prompt
   (top = h - videoHeight - 10), clamped on screen *)
let media_pip_width ~width = max (min 24 width) (min 48 ((width + 1) / 3))

let media_pip_video_height ~width ~height ?aspect () =
  let aspect = Option.value aspect ~default:(16. /. 9.) in
  (* cellAspect defaults to 2 without a pixel resolution *)
  max 2 (min (int_of_float (Float.round (float_of_int width /. (aspect *. 2.)))) (height / 2))

let media_pip_place ~width ~height ~pip_width ~video_height ?moved () =
  let left, top =
    match moved with
    | Some place -> place
    | None -> (width - pip_width - 2, height - video_height - 10)
  in
  ( max 0 (min (width - pip_width) left),
    max 0 (min (height - video_height - 2) top) )

(* seek-bar.tsx TransportControls: the total goes before the bar
   would shrink below 10 cells (gap 2 viewer / 1 pip) *)
let media_show_total ~bar_width ~total ~gap ~shown =
  bar_width >= 10 + (if shown then 0 else String.length total + gap)

(* seek-bar.tsx SeekBar head column *)
let media_seek_head ~width ~position ~duration =
  if duration > 0. && width > 1 then
    int_of_float
      (Float.round (min duration position /. duration *. float_of_int (width - 1)))
  else 0

(* viewer.tsx KEYS panel content *)
let media_keys_groups =
  [
    ( "Playback",
      [
        ("space", "Play or pause");
        ("⇧← ⇧→", "Seek 5 seconds");
        (", .", "Step one frame");
        ("0–9", "Jump to 0–90%");
        ("↑ ↓", "Volume");
        ("m", "Mute");
        ("l", "Loop");
      ] );
    ("Navigate", [ ("← →", "Previous or next"); ("p", "Picture-in-picture"); ("esc", (I18n.tr "Close")) ]);
    ( "View",
      [
        ("+ -", "Zoom");
        ("f", "Fit, fill, actual size");
        ("r", "Reset zoom");
        ("⇧← ⇧→", "Pan a zoomed picture");
        ("drag", "Pan a zoomed picture");
        ("i", "Details");
        ("c", "Copy path");
        ("?", "Keys");
      ] );
  ]

(* ---------- DialogShellOutput ---------- *)

type shell_status =
  | Shell_running
  | Shell_timeout
  | Shell_killed
  | Shell_exited of int option

let shell_page_bytes = 64 * 1024
let shell_poll_interval_ms = 1000
let shell_title = "Shell output"
let shell_omitted = "Earlier output omitted · showing recent output"
let shell_loading = "Loading output…"
let shell_no_output =
  "No captured output. Output redirected to files is not shown here."
let shell_missing = "Shell output is no longer available."
let shell_retrying = "Unable to read shell output. Retrying…"
let shell_height ~terminal_height =
  max 3 (terminal_height * 60 / 100 - 6)

let shell_status_label = function
  | Shell_running -> (I18n.tr "Running")
  | Shell_timeout -> "Timed out"
  | Shell_killed -> "Killed"
  | Shell_exited None -> "Exited"
  | Shell_exited (Some code) -> "Exited · code " ^ string_of_int code

(* stripAnsi + CRLF normalization (text memo) *)
let shell_text output =
  let buffer = Buffer.create (String.length output) in
  let rec go i =
    if i < String.length output then
      if output.[i] = '\027' && i + 1 < String.length output && output.[i + 1] = '['
      then begin
        let rec skip j =
          if j >= String.length output then j
          else
            let c = output.[j] in
            if c >= '@' && c <= '~' then j + 1 else skip (j + 1)
        in
        go (skip (i + 2))
      end
      else if output.[i] = '\r' then begin
        Buffer.add_char buffer '\n';
        go (if i + 1 < String.length output && output.[i + 1] = '\n' then i + 2 else i + 1)
      end
      else begin
        Buffer.add_char buffer output.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buffer

(* tail page: keep last PAGE_BYTES, omitted when head was skipped *)
let shell_tail output =
  if String.length output <= shell_page_bytes then (output, false)
  else
    ( String.sub output (String.length output - shell_page_bytes)
        shell_page_bytes,
      true )

type shell_copy = Shell_copy_command | Shell_copy_output

let shell_copy_action ~copied kind =
  let name = match kind with Shell_copy_command -> "command" | Shell_copy_output -> "output" in
  if copied = Some kind then ("✓ copied", "")
  else ("copy " ^ name, match kind with Shell_copy_command -> "c" | Shell_copy_output -> "o")

let shell_panel ?theme ?color_enabled ~command ~status ~output ~omitted ~error
    ~copied ~width ~max_height ~offset () =
  let body =
    match output with
    | None -> [ shell_loading ]
    | Some raw ->
        let text = shell_text raw in
        if text = "" then [ shell_no_output ]
        else
          text |> String.split_on_char '\n'
          |> List.concat_map (wrap_words (max 1 (width - 8)))
  in
  let _, shown = scroll_window ~max_height ~offset body in
  let lines =
    wrap_words (max 1 (width - 8)) command
    @ (if omitted then [ shell_omitted ] else [])
    @ shown
    @ (match error with Some message -> [ message ] | None -> [])
  in
  Tui_dialogs.make_panel ?theme ?color_enabled
    ~title:(shell_title ^ "  " ^ shell_status_label status)
    ~size:Tui_dialog.Xlarge
    ~footer_actions:
      [
        ("follow", "end");
        shell_copy_action ~copied Shell_copy_command;
        shell_copy_action ~copied Shell_copy_output;
      ]
    lines

(* ---------- DialogErrorDetails ---------- *)

type error_details = {
  error_title : string;
  source : string option;
  error : string;
  context : string option;
  diagnostic_ref : string option;
}

(* util/error-details.ts *)
let error_details_text details =
  [ details.error_title ]
  @ (match details.context with Some context -> [ context ] | None -> [])
  @ [ "Error: " ^ details.error ]
  @ (match details.diagnostic_ref with
     | Some ref_ -> [ "Reference: " ^ ref_ ]
     | None -> [])
  |> String.concat "\n"

let error_details_prompt details =
  [
    "Investigate why this OpenCode component failed in the current project.";
    error_details_text details;
  ]
  @ (match details.diagnostic_ref with
     | Some ref_ ->
         [
           "Find the server log entry matching reference " ^ ref_
           ^ " and inspect its original cause. If the server logs are not accessible from this session, say so and ask for the matching log entry; do not infer the cause from the reference alone.";
         ]
     | None -> [])
  @ [
      "Inspect the relevant project and global OpenCode configuration, startup or loading behavior, required environment variables or credentials, dependencies, and logs. Identify the root cause and recommend a fix. Do not expose credentials.";
    ]
  |> String.concat "\n\n"

let error_max_height = 20

(* DialogErrorDetails: same large dialog as the list it came
   from; source is a muted FilePath line under the header,
   error scrolls in a maxHeight-20 box, Reference muted below.
   New designs: primary investigate/copy. Legacy footer:
   secondary investigate/copy, primary scroll ↑/↓. *)
let error_panel ?theme ?color_enabled ?(new_designs = true)
    ?(size = Tui_dialog.Large) ~copied ~width ~offset details =
  let box_width = min (Tui_dialog.dialog_width size) (max 1 (width - 2)) in
  let inner = max 1 (box_width - (2 * Tui_dialog.dialog_inset)) in
  let body =
    details.error |> String.split_on_char '\n'
    |> List.concat_map (wrap_words inner)
  in
  let _, shown = scroll_window ~max_height:error_max_height ~offset body in
  let source_lines =
    match details.source with
    | Some source -> [ Tui.truncate inner source ]
    | None -> []
  in
  let reference_lines =
    match details.diagnostic_ref with
    | Some ref_ -> [ "Reference: " ^ ref_ ]
    | None -> []
  in
  let lines = source_lines @ shown @ reference_lines in
  let muted_lines =
    (if source_lines = [] then [] else [ 0 ])
    @ (if reference_lines = [] then []
       else [ List.length lines - 1 ])
  in
  let copy_action =
    if copied then ("✓ copied", "") else ("copy details", "c")
  in
  let footer_actions, footer_secondary =
    if new_designs then ([ ("investigate", "i"); copy_action ], 0)
    else ([ ("investigate", "i"); copy_action; ("scroll", "↑/↓") ], 2)
  in
  Tui_dialogs.make_panel ?theme ?color_enabled ~title:details.error_title
    ~size ~new_designs ~muted_lines ~footer_actions
    ~footer_secondary lines

(* ---------- DialogGoUpsell (component/dialog-go-upsell.tsx) ---------- *)

let go_url = "https://opencode.ai/go"
let go_upsell_title = "Free limit reached"
let go_upsell_body =
  [
    "You've used today's free messages.";
    "OpenCode Go gives you reliable access to the best open-source \
     models for $10/month.";
  ]

(* v2.5.1 binary FreeLimitNotice/DialogGoUpsell reset line:
   local h:mm AM/PM of now + retryAfterMs *)
let format_reset_time ms =
  let tm = Unix.localtime (ms /. 1000.) in
  let hour = tm.Unix.tm_hour in
  let suffix = if hour < 12 then "AM" else "PM" in
  let hour12 = match hour mod 12 with 0 -> 12 | h -> h in
  Printf.sprintf "%d:%02d %s" hour12 tm.Unix.tm_min suffix

let go_upsell_body_with_reset reset =
  match reset with
  | None -> go_upsell_body
  | Some time ->
      [
        "You've used today's free messages. Resets at " ^ time ^ ".";
        "OpenCode Go gives you reliable access to the best open-source \
         models for $10/month.";
      ]

(* ACTIONS order; the dialog opens with subscribe selected *)
let go_upsell_actions = [ "don't show again"; "dismiss"; "subscribe" ]

(* routes/session/index.tsx go-upsell storage {lastSeenAt,
   dontShow}: offer once per 86_400_000ms, never if dontShow *)
type go_upsell_store = { last_seen_at : float option; dont_show : bool }
let go_upsell_should_show ~now_ms store =
  (not store.dont_show)
  &&
  match store.last_seen_at with
  | None -> true
  | Some seen -> seen <= 0. || now_ms -. seen >= 86_400_000.
let go_upsell_store_of_json = function
  | Json.Object fields ->
      {
        last_seen_at =
          (match List.assoc_opt "lastSeenAt" fields with
           | Some (Json.Number n) -> float_of_string_opt n
           | _ -> None);
        dont_show =
          (match List.assoc_opt "dontShow" fields with
           | Some (Json.Bool b) -> b
           | _ -> false);
      }
  | _ -> { last_seen_at = None; dont_show = false }
let go_upsell_store_to_json store =
  Json.Object
    ((match store.last_seen_at with
      | Some n -> [ ("lastSeenAt", Json.Number (Printf.sprintf "%.0f" n)) ]
      | None -> [])
    @ if store.dont_show then [ ("dontShow", Json.Bool true) ] else [])

(* routes/session/index.tsx session.step.failed handler: restore
   the recalled prompt when free/go limit stops the turn (only
   into an empty normal-mode prompt), and offer Go on the first
   free-limit hit per day with no dialog open. *)
type limit_restore = Skip | Restore_only | Restore_and_offer

let limit_restore_decision ~error_type ~input_empty ~mode_normal
    ~dialog_open ~now_ms store =
  if
    error_type <> "provider.free-limit"
    && error_type <> "provider.go-limit"
    && error_type <> "provider.go-access"
  then Skip
  else if not (input_empty && mode_normal) then Skip
  else if
    error_type = "provider.free-limit" && (not dialog_open)
    && go_upsell_should_show ~now_ms store
  then Restore_and_offer
  else Restore_only

type go_upsell_attempt = {
  go_url : string;
  go_instructions : string option;
}

(* OAUTH_CODE /[A-Z0-9]{4}-[A-Z0-9]{4,5}/ in the instructions
   switches the copy action from copy link to copy code *)
let go_upsell_has_code instructions =
  let is_code_char c =
    (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
  in
  let n = String.length instructions in
  let run i =
    let rec go j = if j < n && is_code_char instructions.[j] then go (j + 1) else j in
    go i - i
  in
  let rec search i =
    if i >= n then false
    else if is_code_char instructions.[i] then
      let first = run i in
      if
        first >= 4 && i + first < n && instructions.[i + first] = '-'
        && (let second = run (i + first + 1) in second >= 4 && second <= 5)
      then true
      else search (i + first)
    else search (i + 1)
  in
  search 0

(* ---------- UsageLimitNotice (component/usage.tsx useLimitNotice
   + goNotice, util/usage-limits.ts) ----------

   Why a turn stopped at a usage limit or for lack of credits, and
   how to keep going; nothing for other errors. A Go refusal, usage
   limit or empty balance says what happened, when Go comes back,
   and links the steps OpenCode Console offers in its metadata.
   Without an offered step it is left to the error line shown
   before, except that a limit or empty balance names who can take
   the step. *)

type limit_notice = {
  notice_title : string;
  notice_body : string;
  notice_key : string option;
  notice_links : (string * string) list;
}

(* util/usage-limits.ts goActionLabel: naming [plan] where it
   renews or resumes *)
let go_action_label ~plan = function
  | "renew" -> "Renew " ^ plan
  | "pay" -> "Pay for next month"
  | "update_payment" -> "Update payment method"
  | "resume" -> "Resume " ^ plan
  | "extra_usage" -> "Turn on Use balance"
  | "upgrade" -> "Upgrade to Go Plus"
  | "add_balance" -> "Add balance"
  | kind -> kind

(* util/usage-limits.ts goWindowName *)
let go_window_name = function Some "5 hour" -> Some "5-hour" | name -> name

let month_abbrev =
  [|
    "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep"; "Oct";
    "Nov"; "Dec";
  |]

(* util/usage-limits.ts formatDay: "Dec 20" *)
let format_day ms =
  let tm = Unix.localtime (ms /. 1000.) in
  Printf.sprintf "%s %d" month_abbrev.(tm.Unix.tm_mon) tm.Unix.tm_mday

(* util/usage-limits.ts formatReset: the day, with the time unless
   it is midnight here, or just the time when that is today *)
let format_reset ?(now_ms = Unix.gettimeofday () *. 1000.) ms =
  let tm = Unix.localtime (ms /. 1000.) in
  let today = Unix.localtime (now_ms /. 1000.) in
  if tm.Unix.tm_year = today.Unix.tm_year && tm.Unix.tm_yday = today.Unix.tm_yday
  then format_reset_time ms ^ " today"
  else if tm.Unix.tm_hour = 0 && tm.Unix.tm_min = 0 then format_day ms
  else format_day ms ^ ", " ^ format_reset_time ms

(* util/usage-limits.ts field scans over the raw response body:
   a quoted field name, colon, quoted value; first match wins *)
let body_string_field body name =
  match body with
  | None -> None
  | Some body ->
      let needle = "\"" ^ name ^ "\"" in
      let n = String.length body and m = String.length needle in
      let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
      let rec scan i =
        if i + m > n then None
        else if String.sub body i m <> needle then scan (i + 1)
        else
          let j = ref (i + m) in
          while !j < n && is_space body.[!j] do
            incr j
          done;
          if !j >= n || body.[!j] <> ':' then scan (i + 1)
          else begin
            incr j;
            while !j < n && is_space body.[!j] do
              incr j
            done;
            if !j >= n || body.[!j] <> '"' then scan (i + 1)
            else
              let start = !j + 1 in
              match String.index_from_opt body start '"' with
              | Some stop when stop > start ->
                  Some (String.sub body start (stop - start))
              | _ -> scan (i + 1)
          end
      in
      scan 0

(* util/usage-limits.ts refusalReset: Console names it resetsAt in
   every protocol's error envelope *)
let refusal_reset_ms body =
  Option.bind (body_string_field body "resetsAt") Schema_contracts.parse_iso_ms

(* util/usage-limits.ts goLimitName / goLimitLink *)
let go_limit_name body = body_string_field body "limitName"

let go_limit_link body =
  match body_string_field body "workspace" with
  | Some workspace when Schema_contracts.go_workspace_valid workspace ->
      "https://opencode.ai/console/" ^ workspace ^ "/go"
  | _ -> "https://opencode.ai/console"

let limit_notice ?now_ms ?workspace_name ?(from_console = false)
    ?(served = false) ?(key = "/models") ~model_name ~base_ms
    (error : Message.error) =
  (* util/usage-limits.ts retryReset: nothing past 45 days, as a
     bad header *)
  let reset =
    match refusal_reset_ms error.response_body with
    | Some _ as reset -> reset
    | None -> (
        match error.retryAfterMs with
        | Some delay when delay >= 0 && delay <= 45 * 86_400_000 ->
            Some (base_ms +. float_of_int delay)
        | _ -> None)
  in
  let resets =
    match reset with
    | None -> ""
    | Some at -> "Resets " ^ format_reset ?now_ms at ^ ". "
  in
  let notice title body links =
    Some
      {
        notice_title = title;
        notice_body = body;
        notice_key = Some key;
        notice_links = links;
      }
  in
  (* component/usage.tsx goNotice *)
  let go_notice () =
    (* Console's free limit says the workspace has Go while this
       client is still on a free model: the fix is to pick a Go
       model, not a step in Console's metadata. *)
    if error.type_ = "provider.go-active" then
      notice "OpenCode Go is active" "Switch to an OpenCode Go model with" []
    else
      (* Any provider can answer 402 with a body, so only OpenCode
         Console's own gets Go's wording. *)
      let funding = error.status = Some 402 && from_console in
      if
        (not funding) && error.type_ <> "provider.go-limit"
        && error.type_ <> "provider.go-access"
      then None
      else
        match Schema_contracts.go_refusal_decode error.response_body with
        | None -> None
        | Some refusal ->
            let plan = Schema_contracts.go_plan_name refusal.product in
            let links =
              List.filter_map
                (fun action ->
                  Option.map
                    (fun (action : Schema_contracts.go_action) ->
                      (go_action_label ~plan action.kind ^ ":", action.url))
                    action)
                [ refusal.action; refusal.secondary ]
            in
            (* Console offers no step to a plain member or a service
               key, only who can take it, so the notice says the
               same. *)
            let admin text = if links <> [] then "" else text ^ " " in
            if funding then
              if
                refusal.source = None
                || (links = [] && refusal.workspace = None)
              then None
              else
                let title =
                  if refusal.source = Some "go_balance" then
                    "OpenCode Go limit used up"
                  else "Your balance is empty"
                in
                let empty =
                  if refusal.source = Some "go_balance" then
                    "Your balance has run out. "
                  else ""
                in
                notice title
                  (empty
                  ^ admin "An owner or admin can add balance."
                  ^ "Switch to a free model with")
                  links
            else if error.type_ = "provider.go-limit" then
              if links = [] && refusal.workspace = None then None
              else
                let window =
                  match go_window_name refusal.limit_name with
                  | Some window -> window ^ " "
                  | None -> ""
                in
                notice
                  ("OpenCode " ^ plan ^ " " ^ window ^ "limit reached")
                  (resets
                  ^ admin "An owner or admin can turn on Use balance."
                  ^ "Switch to a free model with")
                  links
            else if links = [] then None
            else
              let body text = text ^ " Switch to a free model with" in
              match refusal.reason with
              | Some "ended" ->
                  notice
                    ("OpenCode " ^ plan ^ " has ended")
                    (body "Your sessions and settings are unchanged.")
                    links
              | Some "paused" -> (
                  match refusal.resumes_at_ms with
                  | None ->
                      notice
                        ("OpenCode " ^ plan ^ " is paused")
                        (body "It resumes on its own at the end of the pause.")
                        links
                  | Some resumes_at ->
                      notice
                        ("OpenCode " ^ plan ^ " is paused until "
                        ^ format_day resumes_at)
                        (body "It resumes on its own then.")
                        links)
              | Some "lapsed" ->
                  notice
                    ("OpenCode " ^ plan ^ " is waiting for its renewal")
                    (body
                       (match refusal.action with
                       | Some { kind = "pay"; _ } ->
                           plan ^ " comes back as soon as next month is paid."
                       | _ ->
                           plan
                           ^ " comes back once the payment method is updated."))
                    links
              | _ -> None
  in
  match go_notice () with
  | Some _ as found -> found
  | None ->
      if error.type_ = "provider.go-limit" then
        let window =
          match go_limit_name error.response_body with
          | Some name -> name ^ " "
          | None -> ""
        in
        notice
          ("OpenCode Go " ^ window ^ "usage limit reached")
          (resets ^ "Switch to a free model with")
          [
            ( "Or turn on Extra Usage on your Go page to keep going now:",
              go_limit_link error.response_body );
          ]
      else if error.type_ = "provider.model-budget-limit" then
        notice
          (model_name ^ " usage limit reached")
          (resets ^ "Switch model with") []
      else if error.type_ = "provider.budget-limit" then
        notice "Usage limit reached"
          (resets ^ "Paid models are paused. Switch to a free model with")
          []
      else if error.status = Some 402 && served then
        Some
          {
            notice_title =
              Option.value workspace_name ~default:"Your workspace"
              ^ " is out of credits";
            notice_body =
              "Paid models are paused until an admin adds credits in \
               OpenCode Console.";
            notice_key = None;
            notice_links = [];
          }
      else None

(* ---------- DialogWorkspaceFileChanges ---------- *)

type workspace_file_change = {
  change_file : string;
  change_status : string; (* added / deleted / modified *)
  change_additions : int;
  change_deletions : int;
}

let workspace_file_changes_title = "File Changes Found"
let workspace_file_changes_message =
  "Do you want to move these changes with the session?"

let workspace_change_status_label = function
  | "added" -> "A"
  | "deleted" -> "D"
  | _ -> "M"

(* ---------- /btw Answer (feature-plugins/prompt/btw.tsx) ---------- *)

let btw_title = "/btw"
let btw_max_height ~terminal_height =
  max 8 (terminal_height * 60 / 100)

(* ---------- GoalDialog (feature-plugins/prompt/goal.tsx) ---------- *)

type goal_status = Goal_active | Goal_paused | Goal_complete

type goal_view = {
  goal_objective : string;
  goal_status : goal_status;
  goal_reason : string option;
}

let goal_title = "Goal"

(* footer.tsx GoalStatus label *)
let goal_footer_label = function
  | Goal_active -> "◎ goal"
  | Goal_paused -> "◎ goal paused"
  | Goal_complete -> "◎ goal met"

let goal_status_label = function
  | Goal_active -> "Active"
  | Goal_paused -> "Paused"
  | Goal_complete -> "Met"

(* actions(): pause/resume by status, clear always *)
let goal_actions = function
  | Goal_active -> [ ("pause", "p"); ("clear", "x") ]
  | Goal_paused -> [ ("resume", "r"); ("clear", "x") ]
  | Goal_complete -> [ ("clear", "x") ]

let goal_max_height ~terminal_height =
  max 3
    (min (terminal_height * 60 / 100)
       (terminal_height
        - int_of_float (Float.ceil (float_of_int terminal_height /. 4.0))
        - 8))

(* ---------- DialogExecute (routes/session/dialog-execute.tsx) ---------- *)

type execute_copy = Execute_copy_code | Execute_copy_output

type execute_view = {
  execute_code : string option;
  execute_output : string option;
  execute_status : string;
  execute_failed : bool;
  execute_completed : bool;
}

let execute_title = "execute"
let execute_max_height ~terminal_height =
  max 3 (terminal_height * 70 / 100 - 6)

let execute_copy_action ~copied kind =
  let name =
    match kind with Execute_copy_code -> "code" | Execute_copy_output -> "output"
  in
  if copied = Some kind then ("✓ copied", "")
  else
    ( "copy " ^ name,
      match kind with Execute_copy_code -> "c" | Execute_copy_output -> "o" )

(* ---------- DialogAlert / export (ui/dialog-alert.tsx,
   ui/dialog-export-options.tsx, ui/dialog-export-result.tsx) ---------- *)

type export_format = Export_markdown | Export_json
type export_location = Export_project | Export_temp

type export_options = {
  export_format : export_format;
  export_location : export_location;
  export_thinking : bool;
  export_tools : bool;
  export_sanitize : bool;
  (* legacy focus: markdown/json/thinking/tools/sanitize/copy/export *)
  export_active : string;
}

let export_title = "Export session"
let export_result_title = "Session exported"

(* ---------- Toast (ui/toast.tsx) ---------- *)

type toast_variant = Toast_info | Toast_success | Toast_warning | Toast_error

type toast = {
  toast_title : string option;
  message : string;
  variant : toast_variant;
  duration_ms : int;
  action_label : string option;
}

let toast_make ?title ?(duration_ms = 5000) ?action_label ~variant message =
  { toast_title = title; message; variant; duration_ms; action_label }

(* ---------- component/theme-error-toast.tsx ---------- *)

let theme_error_toast ~name ~message =
  toast_make ~variant:Toast_error ~title:("Failed to load theme: " ^ name)
    message


let toast_error message = toast_make ~variant:Toast_error message

type toast_queue = {
  current : toast option;
  queue : toast list;
  paused : bool;
  remaining_ms : int;
  started_at_ms : float;
}

let toast_empty =
  { current = None; queue = []; paused = false; remaining_ms = 0; started_at_ms = 0.0 }

(* show(): replace current unless paused or a queue already formed *)
let toast_show ~now_ms state toast =
  (* Identical toasts coalesce instead of queueing: repeated
     copies while the clipboard toast is hover-paused used to
     stack a backlog that flashed one after another at the
     top-right when the pointer moved away. A repeat of the
     current toast refreshes its timer; a repeat of a queued
     toast adds nothing. *)
  let same (a : toast) (b : toast) =
    a.toast_title = b.toast_title && a.message = b.message
    && a.variant = b.variant
    && a.action_label = b.action_label
  in
  match state.current with
  | Some current when same current toast ->
      {
        state with
        current = Some toast;
        queue =
          List.filter (fun queued -> not (same queued toast)) state.queue;
        remaining_ms = toast.duration_ms;
        started_at_ms = now_ms;
      }
  | Some _ when List.exists (same toast) state.queue -> state
  | Some _ when state.paused || state.queue <> [] ->
      { state with queue = state.queue @ [ toast ] }
  | _ ->
      {
        current = Some toast;
        queue = state.queue;
        paused = state.paused;
        remaining_ms = toast.duration_ms;
        started_at_ms = now_ms;
      }

let toast_dismiss ~now_ms state =
  match state.queue with
  | [] -> { toast_empty with paused = false }
  | next :: rest ->
      {
        current = Some next;
        queue = rest;
        paused = state.paused;
        remaining_ms = next.duration_ms;
        started_at_ms = now_ms;
      }

(* activate(): dismiss first, then run the action *)
let toast_activate ~now_ms state =
  let action =
    Option.bind state.current (fun toast -> toast.action_label)
  in
  (toast_dismiss ~now_ms state, action)

let toast_pause ~now_ms state =
  match state.current with
  | None -> state
  | Some _ when state.paused -> state
  | Some _ ->
      {
        state with
        paused = true;
        remaining_ms =
          max 0 (state.remaining_ms - int_of_float (now_ms -. state.started_at_ms));
      }

let toast_resume ~now_ms state =
  match state.current with
  | None -> state
  | Some _ when not state.paused -> state
  | Some _ -> { state with paused = false; started_at_ms = now_ms }

(* timer expiry check for the caller's loop *)
let toast_expired ~now_ms state =
  match state.current with
  | None -> false
  | Some _ ->
      (not state.paused)
      && now_ms -. state.started_at_ms >= float_of_int state.remaining_ms

let toast_pending state = List.length state.queue

let toast_variant_color theme = function
  | Toast_info -> theme.Tui_theme.text_feedback_info.base
  | Toast_success -> theme.Tui_theme.text_feedback_success.base
  | Toast_warning -> theme.Tui_theme.text_feedback_warning.base
  | Toast_error -> theme.Tui_theme.text_feedback_error.base

(* ToastSurface: absolute top=1 right=2, maxWidth min(60, width-6)
   but shrink-to-content, SplitBorder ┃ both sides in the variant
   color, padding 2/1 on background.raised.high, title row with
   marginBottom 1, pending with marginTop 1, affordance › label or
   x at marginLeft 2 (muted; hovered action.primary, bold only with
   an action). An empty title is falsy in the original <Show>, so
   it renders the no-title form. Same geometry as
   Tui_pixel.toast_image. Returns (row, col, lines), or None. *)
let toast_overlay ?(theme = Tui_theme.default) ?(color_enabled = true)
    ?(hovered = false) ~width state =
  match state.current with
  | None -> None
  | Some toast ->
      let max_width = min 60 (width - 6) in
      if max_width < 8 then None
      else
        let title =
          match toast.toast_title with Some "" -> None | title -> title
        in
        let affordance =
          match toast.action_label with
          | Some label -> "› " ^ label
          | None -> "x"
        in
        let affordance_w = Tui.text_width affordance in
        let max_inner = max_width - 6 (* borders + padding *) in
        let message_lines =
          wrap_words
            (match title with
             | Some _ -> max_inner
             | None -> max 1 (max_inner - affordance_w - 2))
            toast.message
        in
        let title_w =
          match title with
          | Some title -> Tui.text_width title + 2 + affordance_w
          | None -> 0
        in
        let message_w =
          message_lines |> List.map Tui.text_width |> List.fold_left max 0
        in
        let inner =
          min max_inner
            (max title_w
               (match title with
                | Some _ -> message_w
                | None -> message_w + 2 + affordance_w))
        in
        let inner = max inner (min max_inner (affordance_w + 2)) in
        let styled = Tui_theme.style ~enabled:color_enabled in
        let bg = theme.background_raised_high in
        let border =
          styled ~fg:(toast_variant_color theme toast.variant) ~bg "┃"
        in
        let affordance_styled =
          styled
            ~fg:
              (if hovered then theme.text_action_primary.base
               else theme.text_muted)
            ~bg ~bold:(hovered && toast.action_label <> None) affordance
        in
        let row segments =
          let visible =
            List.fold_left (fun acc (w, _) -> acc + w) 0 segments
          in
          border ^ styled ~bg "  "
          ^ String.concat "" (List.map snd segments)
          ^ styled ~bg (String.make (max 0 (inner - visible)) ' ')
          ^ styled ~bg "  " ^ border
        in
        let text_row text fg bold =
          let visible = Tui.truncate inner text in
          row [ (Tui.text_width visible, styled ~fg ~bg ~bold visible) ]
        in
        let blank = row [] in
        let content_row left left_w fg bold =
          let gap = max 2 (inner - left_w - affordance_w) in
          row
            [
              (left_w, styled ~fg ~bg ~bold left);
              (gap, styled ~bg (String.make gap ' '));
              (affordance_w, affordance_styled);
            ]
        in
        let body =
          match title with
          | Some title ->
              let shown =
                Tui.truncate (max 0 (inner - affordance_w - 2)) title
              in
              content_row shown (Tui.text_width shown) theme.text_base true
              :: blank
              :: List.map
                   (fun line -> text_row line theme.text_base false)
                   message_lines
          | None -> (
              match message_lines with
              | [] -> [ content_row "" 0 theme.text_base false ]
              | first :: rest ->
                  content_row first (Tui.text_width first) theme.text_base
                    false
                  :: List.map
                       (fun line -> text_row line theme.text_base false)
                       rest)
        in
        let pending =
          let count = toast_pending state in
          if count > 0 then
            [
              blank;
              text_row
                ("+" ^ string_of_int count ^ " more")
                theme.text_muted false;
            ]
          else []
        in
        let lines = blank :: body @ pending @ [ blank ] in
        let box_width = inner + 6 in
        Some (1, max 0 (width - 2 - box_width), lines)

(* overlay toast lines onto rendered screen lines (z 2600: above
   content, below dialogs — caller skips it while a dialog is open) *)
let overlay_toast ?theme ?color_enabled ?hovered ~width state lines =
  match toast_overlay ?theme ?color_enabled ?hovered ~width state with
  | None -> lines
  | Some (row, col, toast_lines) ->
      lines
      |> List.mapi (fun i line ->
             let index = i - row in
             if index < 0 || index >= List.length toast_lines then line
             else
               let toast_line = List.nth toast_lines index in
               (* plain-text splice; ANSI in the base line is dropped
                  only inside the toast box span *)
               let plain = Tui.truncate col line in
               let plain =
                 plain ^ String.make (max 0 (col - Tui.text_width plain)) ' '
               in
               plain ^ toast_line)

(* ---------- caller-fed screen data (one snapshot record) ---------- *)

type shell_view = {
  shell_command : string;
  shell_status : shell_status;
  shell_output : string option;
  shell_omitted : bool;
  shell_error : string option;
}

type data = {
  home : string;
  open_sessions : open_session list;
  open_projects : open_project list;
  (* dialog-open worktrees subview: project id -> directories *)
  open_worktrees : (string * string list) list;
  open_matched_id : string option;
  workspace_roots : Worktree.directory_entry list;
  workspace_sessions : Worktree.session_binding list;
  workspace_project_id : string;
  workspace_current_directory : string option;
  workspace_load : workspace_load;
  highlights_version : string;
  highlights_items : highlight list;
  pair_load : pair_load;
  update_state : update_state;
  experiments_config : (string * bool) list;
  session_scrollbar : bool; (* config session.scrollbar, default false *)
  mouse_enabled : bool; (* config mouse, default true *)
  session_thinking_show : bool; (* config session.thinking, default hide *)
  session_grouping_auto : bool; (* config session.grouping, default auto *)
  session_verbosity : string; (* config session.verbosity, default low *)
  session_markdown_source : bool; (* config session.markdown, default rendered *)
  session_tps : bool; (* config session.tps, default true *)
  (* config session.new_location: "launch" (default) | "inherit"
     (config/new-session-location.ts) + the launch directory *)
  session_new_location : string;
  launch_directory : string;
  experiments_flag_enabled : string -> bool;
  experiments_flag_source_env : string -> bool;
  stash_entries : stash_entry list;
  images : image_item list;
  shell_view : shell_view option;
  error_details : error_details option;
  (* feature-plugin panels (diff-viewer/plugins/stats) and the
     terminal pane: caller-fed rendered lines, empty = empty state *)
  diff_lines : string list;
  plugin_lines : string list;
  stats_lines : string list;
  terminal_lines : string list;
  (* structured feature-plugin data (diff-viewer/plugins/stats):
     caller-fed, empty = empty state / lines fallback *)
  diff_files : Tui_feature.diff_file list;
  diff_source : string;
  diff_source_detail : string option;
  (* diff resource still resolving (light first frame) *)
  diff_loading : bool;
  plugin_entries : Tui_feature.plugin_entry list;
  stats_input : Tui_feature.stats_input option;
  update_remote : bool;
  (* config attention resolved (config/index.tsx resolve) *)
  attention : Tui_attention.config;
  (* config keybinds resolved (config/keybind.ts): name -> keys *)
  keybinds : (string * string list) list;
  leader_timeout_ms : int; (* config leader.timeout, default 2000 *)
  (* config cursor.style/blinking (config/index.tsx resolve):
     default block + blinking *)
  cursor_style : string;
  cursor_blinking : bool;
  (* diff-viewer base picker (DiffBaseDialog): branch names,
     selected base ref remembered until the TUI exits *)
  diff_branches : string list;
  (* DiffBaseDialog onFilter: debounced (150ms) vcs.branch.list
     search (substring, limit 100); Error drives the picker's
     "Could not load branches" empty view *)
  diff_branch_search : string -> (string list, string) result;
  (* external JS TUI plugin slot claims with extracted text
     (placement, path, text); JSX render approximated as text *)
  plugin_slot_texts : (string * string * string) list;
  (* ui.panel.open target (plugin, name, presentation);
     context/panel.tsx PanelTarget + presentation *)
  plugin_panel : (string * string * string) option;
  diff_base : string option;
}

let default_data =
  {
    home = "";
    open_sessions = [];
    open_projects = [];
    open_worktrees = [];
    open_matched_id = None;
    workspace_roots = [];
    workspace_sessions = [];
    workspace_project_id = "";
    workspace_current_directory = None;
    workspace_load = Workspaces_loaded;
    highlights_version = "";
    highlights_items = [];
    pair_load = Pair_loading;
    update_state = Update_checking;
    experiments_config = [];
    session_scrollbar = false;
    mouse_enabled = true;
    session_thinking_show = false;
    session_grouping_auto = true;
    session_verbosity = "low";
    session_markdown_source = false;
    session_tps = true;
    session_new_location = "launch";
    launch_directory = "";
    experiments_flag_enabled = (fun _ -> false);
    experiments_flag_source_env = (fun _ -> false);
    stash_entries = [];
    images = [];
    shell_view = None;
    error_details = None;
    diff_lines = [];
    plugin_lines = [];
    stats_lines = [];
    terminal_lines = [];
    diff_files = [];
    diff_source = "branch";
    diff_source_detail = None;
    diff_loading = false;
    plugin_entries = [];
    stats_input = None;
    update_remote = false;
    attention = Tui_attention.default_config;
    keybinds = Tui_keybind.resolve (Json.Object []);
    leader_timeout_ms = 2000;
    cursor_style = "block";
    cursor_blinking = true;
    diff_branches = [];
    diff_branch_search = (fun _ -> Ok []);
    plugin_slot_texts = [];
    plugin_panel = None;
    diff_base = None;
  }
