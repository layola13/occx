(* Dedicated picker surfaces: /theme, /keymap, /resume,
   f2 warnings panel. Upstream: theme_picker.rs,
   keymap_setup/picker.rs, resume_picker.rs,
   warnings panel (history_cell/warnings.rs), at 52baeae;
   frames verified against oracle 0.164.0-alpha.9 PTY
   captures (fix round five, 80x24).
   ococ reuse (copy-style, no dune dep): tui_dialog
   picker shape (filter + list + hint); codex titles,
   rows, hints and geometry are new-written surface. *)

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let lh = String.length h and ln = String.length n in
  if ln = 0 then true
  else
    let rec go i =
      if i + ln > lh then false
      else if String.sub h i ln = n then true
      else go (i + 1)
    in
    go 0

(* ---- /theme ---- *)

(* Embedded + model themes, alphabetical (oracle list:
   ada, ansi, babbage, base16, base16-256, ...). *)
let theme_names =
  List.sort compare
    (Codex_theme.embedded_theme_names
     @ Codex_theme.model_theme_names)

let theme_filter filter =
  List.filter (fun name -> contains_ci name filter) theme_names

(* Bottom block: blank, title, subtitle, blank, filter,
   up-arrow (or blank), up to 8 rows windowed on the
   selection, down-arrow (or blank), blank, 4 preview
   rows, hint. Window keeps the selection visible with
   the initial current theme at the bottom row. *)
let theme_lines ?start ?width ?home ?codex_home ~filter ~selected ~current () =
  let names = theme_filter filter in
  let count = List.length names in
  let selected = max 0 (min selected (max 0 (count - 1))) in
  let window = 8 in
  let start =
    match start with
    | Some start ->
        Codex_bottom_pane_live_dispatch.paint_window_start
          names ~start ~max_rows:window
    | None ->
        if count <= window then 0
        else max 0 (min (selected - window + 1) (count - window))
  in
  let visible =
    names
    |> List.filteri (fun i _ -> i >= start && i < start + window)
  in
  let rows =
    List.mapi
      (fun j name ->
        let i = start + j in
        let marker = if i = selected then "\xe2\x80\xba " else "  " in
        marker ^ name
        ^ if name = current then " (current)" else "")
      visible
  in
  let rows =
    (* alpha oracle theme filter frame: bare "no matches" *)
    if rows = [] then [ "no matches" ] else rows
  in
  [ ""; "  Select Syntax Theme";
    "  "
    ^ (match width with
       | Some width ->
           Codex_keymap_terminal_theme_statusline_wiring
           .theme_picker_subtitle ~home ~codex_home ~width
       | None ->
           Codex_terminal_theme_statusline_render_state
           .preview_fallback_subtitle);
    "";
    (if filter = "" then "  Type to filter themes..."
     else "  " ^ filter);
    (if start > 0 then "\xe2\x86\x91" else "") ]
  @ rows
  @ [ (if start + window < count then "\xe2\x86\x93" else "");
      "" ]
  @ Codex_keymap_terminal_theme_statusline_wiring
    .theme_preview_lines ()
  @ [ "  enter select \xc2\xb7 esc back" ]

(* ---- /keymap ---- *)

type keymap_tab = {
  tab_label : string;
  tab_description : string;
  tab_summary : string;
  tab_rows : Codex_keymap_catalog.action_row list;
}

let keymap_tabs () =
  let open Codex_keymap_catalog in
  let count_line n =
    if n = 1 then "1 action." else Printf.sprintf "%d actions." n
  in
  [ { tab_label = "All";
      tab_description = "All configurable shortcuts.";
      tab_summary =
        Printf.sprintf "%d actions, 0 customized, %d unbound."
          total unbound_count;
      tab_rows = actions };
    { tab_label = "Common";
      tab_description = "Frequently customized shortcuts.";
      tab_summary = count_line (List.length common_actions);
      tab_rows = common_actions };
    { tab_label = "Customized (0)";
      tab_description = "Root-level shortcut overrides.";
      tab_summary = count_line 0;
      tab_rows = [] };
    { tab_label =
        Printf.sprintf "Unbound (%d)" unbound_count;
      tab_description = "Actions without an active shortcut.";
      tab_summary = count_line unbound_count;
      tab_rows =
        List.filter (fun r -> r.bindings = "unbound") actions } ]
  @ List.map
      (fun (label, description, contexts) ->
        let rows =
          List.filter
            (fun r -> List.mem r.context contexts)
            actions
        in
        { tab_label = label;
          tab_description = description;
          tab_summary = count_line (List.length rows);
          tab_rows = rows })
      context_tabs
  @ [ { tab_label = "Debug";
        tab_description = "Inspect keypresses from your terminal.";
        tab_summary =
          "See the key Codex detects and any shortcuts assigned to it.";
        tab_rows =
          [ { context = "debug";
              context_label = "Debug";
              action = "inspect";
              label = "Inspect keypresses";
              description =
                "Press Enter, then any key to inspect it (Ctrl+C exits)";
              bindings =
                "Open a live inspector that shows the detected key, config key, and matching actions" } ] } ]

let keymap_filter_rows rows filter =
  if filter = "" then rows
  else
    List.filter
      (fun (r : Codex_keymap_catalog.action_row) ->
        contains_ci
          (r.context_label ^ " " ^ r.action ^ " " ^ r.label
           ^ " " ^ r.description ^ " " ^ r.bindings
           ^ " Default")
          filter)
      rows

(* Tab strip with overflow arrows (oracle frames):
   tabs are " Label " segments separated by spaces,
   windowed so the active tab is visible; a dim
   left/right arrow marks hidden tabs on that side. *)
let tab_strip ~width tabs active =
  let labels = List.map (fun t -> t.tab_label) tabs in
  let segment label = " " ^ label ^ " " in
  let seg_width label = Codex_text.display_width (segment label) in
  (* choose the smallest start that keeps [active]
     inside the strip budget *)
  let budget = width - 2 in
  let rec start_from s =
    let total = ref 0 in
    let fits = ref true in
    List.iteri
      (fun i label ->
        if i >= s && i <= active then (
          total := !total + seg_width label + 1;
          if !total > budget then fits := false))
      labels;
    if !fits || s >= active then s else start_from (s + 1)
  in
  let start = start_from 0 in
  let buf = Buffer.create width in
  Buffer.add_string buf "  ";
  if start > 0 then Buffer.add_string buf "\xe2\x80\xb9 ";
  let used = ref (2 + if start > 0 then 2 else 0) in
  let rec emit i = function
    | [] -> ()
    | label :: rest ->
        if i < start then emit (i + 1) rest
        else
          let w = seg_width label in
          let more = rest <> [] in
          let reserve = if more then 5 else 0 in
          if !used + w + reserve > width && i > active then
            Buffer.add_string buf
              (String.make (max 1 (width - 3 - !used)) ' '
               ^ "\xe2\x80\xba")
          else (
            if i > start then (
              Buffer.add_char buf ' ';
              incr used);
            Buffer.add_string buf (segment label);
            used := !used + w;
            if more && !used + 5 > width && i >= active then
              Buffer.add_string buf
                (String.make (max 1 (width - 3 - !used)) ' '
                 ^ "\xe2\x80\xba")
            else emit (i + 1) rest)
  in
  emit 0 labels;
  Buffer.contents buf

(* Full-screen keymap surface (height rows): blank,
   title, description, summary, blank, tab strip,
   blank, search, blank, 13 rows, down-arrow, hint.
   Rows reserve their viewport when filtered. *)
let keymap_lines ~width ~height ~tab ~filter ~selected =
  let tabs = keymap_tabs () in
  let tab = max 0 (min tab (List.length tabs - 1)) in
  let current = List.nth tabs tab in
  let rows = keymap_filter_rows current.tab_rows filter in
  let count = List.length rows in
  let selected = max 0 (min selected (max 0 (count - 1))) in
  let visible_rows = max 1 (height - 11) in
  let start =
    if count <= visible_rows then 0
    else
      max 0
        (min (selected - visible_rows + 1)
           (count - visible_rows))
  in
  (* name column: prefix 15 + longest label over all
     rows, capped so bindings stay on screen *)
  let label_width =
    List.fold_left
      (fun acc (r : Codex_keymap_catalog.action_row) ->
        max acc (Codex_text.display_width r.label))
      0 rows
  in
  (* description column: marker + prefix + longest
     label + gap, floored at 42 (oracle tab frames) *)
  let binding_col =
    min (max 42 (17 + label_width + 2)) (max 20 (width - 10))
  in
  let row_line i (r : Codex_keymap_catalog.action_row) =
    let marker = if i = selected then "\xe2\x80\xba " else "  " in
    let indicator =
      if r.bindings = "unbound" then "- " else "  "
    in
    let left =
      marker
      ^ Codex_text.pad_to_width r.context_label 12
      ^ " " ^ indicator ^ r.label
    in
    let left =
      if Codex_text.display_width left < binding_col then
        Codex_text.pad_to_width left binding_col
      else left ^ "  "
    in
    Codex_text.truncate_to_width (left ^ r.bindings) width
  in
  let visible =
    rows
    |> List.filteri (fun i _ ->
           i >= start && i < start + visible_rows)
    |> List.mapi (fun j r -> row_line (start + j) r)
  in
  let visible =
    if visible = [] then
      [ "  No shortcuts match" ]
    else visible
  in
  let body =
    visible
    @ List.init
        (max 0 (visible_rows - List.length visible))
        (fun _ -> "")
  in
  let hint =
    if current.tab_label = "Debug" then
      "  enter start inspector \xc2\xb7 esc close"
    else
      "  left/right group \xc2\xb7 enter edit shortcut \xc2\xb7 * custom \xc2\xb7 - unbound \xc2\xb7 esc close"
  in
  [ ""; "  Keymap"; "  " ^ current.tab_description;
    "  " ^ current.tab_summary; "";
    tab_strip ~width tabs tab; "";
    (if filter = "" then "  Type to search shortcuts"
     else "  " ^ filter);
    "" ]
  @ body
  @ [ (if start + visible_rows < count then "\xe2\x86\x93"
       else "");
      hint ]

(* ---- /resume ---- *)

type resume_entry = {
  resume_id : string;
  resume_age : string; (* e.g. "1h ago" *)
  resume_title : string;
  resume_archived : bool;
  resume_path : string; (* rollout path, Already-viewing notice *)
  resume_cwd : string;
  resume_created_age : string;
}

(* Resume picker filter row state (resume_picker.rs):
   Tab cycles focus Filter/Status/Sort, Left/Right
   changes the focused option. Defaults Cwd/Active/
   Updated. *)
type resume_filter_state = {
  resume_search : string;
  resume_selected : int;
  resume_focus : int; (* 0 filter, 1 status, 2 sort *)
  resume_all_cwd : bool;
  resume_show_archived : bool;
  resume_sort_created : bool;
}

let default_resume_filter =
  { resume_search = "";
    resume_selected = 0;
    resume_focus = 0;
    resume_all_cwd = false;
    resume_show_archived = false;
    resume_sort_created = false }

let resume_visible_rows ~cwd state entries =
  entries
  |> List.filter (fun e ->
         e.resume_archived = state.resume_show_archived
         && (state.resume_all_cwd || e.resume_cwd = "" || e.resume_cwd = cwd)
         && contains_ci e.resume_title state.resume_search)
  |> if state.resume_sort_created then
       List.sort (fun a b -> compare b.resume_path a.resume_path)
     else fun rows -> rows

(* Full-screen resume surface (oracle frame): title,
   blank, filter/status/sort row, blank, search, blank,
   session rows, filler, percent rule, two hint rows,
   blank. *)
let resume_lines ~width ~height ~filter ~selected
    ?(state = default_resume_filter) ?(cwd = "") entries =
  let state =
    { state with resume_search = filter; resume_selected = selected }
  in
  let rows = resume_visible_rows ~cwd state entries in
  let count = List.length rows in
  let selected = max 0 (min selected (max 0 (count - 1))) in
  let body_height = max 1 (height - 10) in
  let start =
    if count <= body_height then 0
    else max 0 (min (selected - body_height + 1) (count - body_height))
  in
  let visible =
    rows
    |> List.filteri (fun i _ -> i >= start && i < start + body_height)
    |> List.mapi (fun j e ->
           let i = start + j in
           let marker =
             if i = selected then "  \xe2\x80\xba " else "    "
           in
           Codex_text.truncate_to_width
             (marker
              ^ Codex_text.pad_to_width
                  (if state.resume_sort_created then
                     e.resume_created_age
                   else e.resume_age)
                  12
              ^ e.resume_title)
             width)
  in
  let visible =
    if visible = [] then
      [ if filter <> "" then "  No results for your search"
        else "  No sessions yet" ]
    else visible
  in
  let body =
    visible
    @ List.init (max 0 (body_height - List.length visible))
        (fun _ -> "")
  in
  let rule =
    let label =
      Printf.sprintf " %d / %d \xc2\xb7 100%% \xe2\x94\x80"
        (if count = 0 then 0 else selected + 1)
        count
    in
    let fill =
      max 0 (width - Codex_text.display_width label)
    in
    String.concat ""
      (List.init fill (fun _ -> "\xe2\x94\x80"))
    ^ label
  in
  [ " Resume a previous session"; "";
    " Filter:  Cwd  All    Status:  Active  Archived    Sort:  Updated  Created";
    "";
    (if filter = "" then " Type to search"
     else " Search: " ^ filter);
    "" ]
  @ body
  @ [ rule;
      (* oracle resume14: ^a archive only with a selected
         row; esc clears a non-empty search first *)
      (if state.resume_show_archived then
         " enter restore   esc "
         ^ (if filter = "" then "exit" else "clear")
         ^ "   ^c exit   tab focus   \xe2\x86\x90/\xe2\x86\x92 option"
       else
         " enter resume   "
         ^ (if count > 0 then "^a archive   " else "")
         ^ "esc "
         ^ (if filter = "" then "exit" else "clear")
         ^ "   ^c exit   tab focus   \xe2\x86\x90/\xe2\x86\x92 option");
      " ^o comfy   ^t preview   ^e exp   \xe2\x86\x91/\xe2\x86\x93 browse";
      "" ]

(* ---- f2 warnings panel ---- *)

type warning_entry = {
  warning_source : string;
  warning_text : string;
}

(* Bottom block: blank, title, blank, wrapped warning,
   filler to a fixed panel height, hint. *)
let warnings_lines ~width ~warnings ~index =
  let count = List.length warnings in
  let index = max 0 (min index (max 0 (count - 1))) in
  let source, text =
    match List.nth_opt warnings index with
    | Some entry ->
        ( entry.warning_source,
          entry.warning_text )
    | None -> ("Startup", "")
  in
  let wrapped =
    Codex_text.wrap_text
      { (Codex_text.wrap_options width) with
        initial_indent = "  ";
        subsequent_indent = "  " }
      text
  in
  let panel_rows = 11 in
  let head =
    [ Printf.sprintf "  Warnings \xc2\xb7 %d of %d \xc2\xb7 %s"
        (index + 1) count source;
      "" ]
    @ wrapped
  in
  head
  @ List.init (max 0 (panel_rows - List.length head)) (fun _ -> "")
  @ [ "  k keep & next \xc2\xb7 esc dismiss & close \xc2\xb7 ^o copy \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 warning \xc2\xb7 \xe2\x86\x93 scroll" ]
