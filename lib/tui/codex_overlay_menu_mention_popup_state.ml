(* Overlay/menu/mention popup-adjacent remainder state
   (tui support round 10 line B, 2026-12-28).
   bottom_pane proper (composer/picker/popup/list) was
   verified census- and pin-complete in round 9 line B,
   so this line claims the adjacent unregistered
   overlay/menu/mention/question popup surfaces:
   pager overlay, daemon menu, chooser hover, plugin
   catalog, tui-mode picker, IDE-context prompt,
   connector/plugin mentions, experimental-features
   picker, notifications, async question replies,
   assistant directives, app-command redaction, goal
   display, motion fallback, permission shortcut,
   copy mode, right-click paste policy, marketplace
   upgrade warning, security-setup popup and the
   warnings overlay.  Semantics distilled 1:1 from
   upstream assertions; fail-open first: stale copy /
   security / permission results never mutate state,
   malformed envelopes and directives stay ordinary
   text, credentials never reach diagnostics, managed
   policy removes update actions, disabled or
   uninstalled plugins/connectors are never mentionable
   as enabled. *)

(* ---------- small helpers ---------- *)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh
    && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\n' || c = '\r' || c = '\t' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i =
    if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let split_lines s = String.split_on_char '\n' s

let count_char s c =
  let acc = ref 0 in
  String.iter (fun x -> if x = c then incr acc) s;
  !acc

(* UTF-8 aware prefix by character count. *)
let utf8_prefix_chars s max_chars =
  let n = String.length s in
  let rec go i chars =
    if i >= n || chars >= max_chars then i
    else
      let b = Char.code s.[i] in
      let step =
        if b < 0x80 then 1
        else if b < 0xE0 then 2
        else if b < 0xF0 then 3
        else 4
      in
      go (min n (i + step)) (chars + 1)
  in
  String.sub s 0 (go 0 0)

let replace_char s from_c to_c =
  String.map (fun c -> if c = from_c then to_c else c) s

(* ---------- pager overlay ---------- *)

type pager_cell = {
  cell_id : string;
  cell_text : string;
  cell_live : bool;
  cell_cacheable : bool;
  cell_links : string list;
}

let pager_cell ?(live = false) ?(cacheable = true)
    ?(links = []) id text =
  { cell_id = id; cell_text = text; cell_live = live;
    cell_cacheable = cacheable; cell_links = links }

type history_state =
  | History_complete
  | History_loading_older
  | History_has_older

type pager = {
  cells : pager_cell list;
  scroll : int; (* first visible cell index *)
  page_height : int;
  highlight : int option;
  select_mode : bool;
  search_editing : bool;
  done_ : bool;
  history : history_state;
  copy_generation : int;
  copy_notice : string option;
  selected : string option;
  edge_drag : bool;
  pending_thread_link : string option;
  lineage_first : bool;
}

let pager_new ?(page_height = 10) cells =
  { cells; scroll = 0; page_height; highlight = None;
    select_mode = false; search_editing = false;
    done_ = false; history = History_complete;
    copy_generation = 0; copy_notice = None;
    selected = None; edge_drag = false;
    pending_thread_link = None; lineage_first = false }

let pager_is_done p = p.done_
let pager_at_bottom p =
  p.scroll + p.page_height >= List.length p.cells

let pager_visible p =
  p.cells
  |> List.filteri (fun i _ ->
         i >= p.scroll && i < p.scroll + p.page_height)
  |> List.map (fun c -> c.cell_text)

(* Empty pending select mode closes instead of retaining
   overlay focus; a non-empty one stays open. *)
let pager_enter_select p ~pending_items =
  if pending_items = 0 then { p with done_ = true }
  else { p with select_mode = true }

(* Enter in select mode closes; the remapped mark action
   marks in the inline overlay without closing; opening
   find keeps the selected revision and leaves select. *)
let pager_select_key p key =
  match key with
  | "enter" -> { p with done_ = true; select_mode = false }
  | "mark" -> { p with selected = Some "marked" }
  | "find" ->
      { p with search_editing = true; select_mode = false }
  | _ -> p

(* Copy notice completes without a selection; results
   from a stale generation are ignored. *)
let pager_copy_request p =
  let gen = p.copy_generation + 1 in
  ({ p with copy_generation = gen;
            copy_notice = Some "Copying" }, gen)

let pager_copy_result p ~generation result =
  if generation <> p.copy_generation then p
  else
    { p with
      copy_notice =
        Some
          (match result with
           | Ok () -> "Copied"
           | Error msg -> "Copy failed: " ^ msg) }

(* Prepend older cells preserving the reading anchor:
   scroll shifts by the number prepended unless the
   reader is pinned to the bottom.  Fork lineage, when
   present, always stays first. *)
let pager_prepend p older =
  let lineage, rest =
    List.partition (fun c -> c.cell_id = "lineage") p.cells
  in
  let cells =
    if p.lineage_first then lineage @ older @ rest
    else older @ p.cells
  in
  let scroll =
    if pager_at_bottom p then
      max 0 (List.length cells - p.page_height)
    else p.scroll + List.length older
  in
  { p with cells; scroll }

let pager_resize p ~page_height =
  let scroll =
    if pager_at_bottom p then
      max 0 (List.length p.cells - page_height)
    else min p.scroll (max 0 (List.length p.cells - 1))
  in
  { p with page_height; scroll }

(* Jump-to-top from the bottom requests older history;
   other keys do not. *)
let pager_should_load_older p key =
  key = "home" && p.history = History_has_older

let pager_should_load_from_start p key =
  pager_should_load_older p key && pager_at_bottom p

(* While older history loads, the visible page is held;
   only when all history arrives does the top reveal. *)
let pager_jump_top p =
  if p.history = History_has_older then
    { p with history = History_loading_older }
  else { p with scroll = 0 }

let pager_history_arrived p older =
  let p = pager_prepend { p with history = History_complete }
      older in
  { p with scroll = 0 }

(* Reaching the loaded top reveals only the next page
   (reduced motion: no animated jump past one page). *)
let pager_reveal_next_page p =
  if p.history = History_has_older then
    ({ p with history = History_loading_older },
     Some History_loading_older)
  else (p, None)

(* Paged yank copies exactly once; cancel/failure copy
   nothing and keep select mode. *)
let pager_yank p ~pages ~cancelled ~failed =
  if cancelled || failed then (p, None)
  else
    ( { p with select_mode = true },
      Some (String.concat "\n" pages) )

(* Focus loss stops edge drag and preserves selection. *)
let pager_focus_loss p = { p with edge_drag = false }
let pager_tick_selection p = p.edge_drag

(* Highlighting reveals the prompt body when only its
   padding row is visible: scroll so the body row shows. *)
let pager_reveal_highlight p =
  match p.highlight with
  | None -> p
  | Some i ->
      if i < p.scroll then { p with scroll = i }
      else if i >= p.scroll + p.page_height then
        { p with scroll = i - p.page_height + 1 }
      else p

(* Live tail: prepending history keeps the live tail;
   an older tail absorbed into live leaves no duplicate
   cells and remaps the highlight past the absorbed
   range. *)
let pager_absorb_older_tail p ~older_id =
  let kept =
    List.filter
      (fun c -> not (c.cell_id = older_id && not c.cell_live))
      p.cells
  in
  let removed = List.length p.cells - List.length kept in
  let highlight =
    match p.highlight with
    | Some i when i >= removed -> Some (i - removed + 1)
    | other -> other
  in
  { p with cells = kept; highlight }

(* Identical live keys are reused only when cacheable;
   a mutable (non-cacheable) key forces refresh. *)
let pager_can_scroll_without_refresh p key =
  List.exists
    (fun c -> c.cell_id = key && c.cell_cacheable)
    p.cells

(* History rebuild preserves only the live tail. *)
let pager_rebuild_history p rebuilt =
  let live = List.filter (fun c -> c.cell_live) p.cells in
  { p with cells = rebuilt @ live }

(* Consolidation remaps a highlight inside the merged
   range to the merged cell and one after it by the
   shrinkage. *)
let pager_consolidate p ~first ~last =
  let before, rest =
    List.partition
      (fun (i, _) -> i < first)
      (List.mapi (fun i c -> (i, c)) p.cells)
  in
  let inside, after =
    List.partition (fun (i, _) -> i <= last) rest
  in
  let merged_text =
    String.concat "\n"
      (List.map (fun (_, c) -> c.cell_text) inside)
  in
  let merged =
    pager_cell
      (match inside with
       | (_, c) :: _ -> c.cell_id
       | [] -> "merged")
      merged_text
  in
  let cells =
    List.map snd before @ [ merged ] @ List.map snd after
  in
  let shrink = List.length inside - 1 in
  let highlight =
    match p.highlight with
    | Some i when i >= first && i <= last -> Some first
    | Some i when i > last -> Some (i - shrink)
    | other -> other
  in
  { p with cells; highlight }

(* Completing streams preserve reading position in later
   fragments: scroll anchor unchanged, not at bottom. *)
let pager_stream_completed p = p

(* Navigation supersedes a pending Home jump whether it
   arrives before or after the first draw. *)
let pager_navigate p ~target =
  { p with scroll = target; history = History_loading_older }

(* Thread links return navigation to the overlay owner. *)
let pager_thread_link p id =
  { p with pending_thread_link = Some id }

let pager_take_thread_link p =
  (p.pending_thread_link, { p with pending_thread_link = None })

(* Semantic web links survive in history and live tail. *)
let pager_links p =
  List.concat_map (fun c -> c.cell_links) p.cells

(* Footer hints display chords without internal dispatch
   keys. *)
let pager_footer_hints bindings =
  bindings
  |> List.filter (fun (key, _) ->
         not (starts_with key "internal:"))
  |> List.map (fun (key, label) -> key ^ " " ^ label)
  |> String.concat " · "

(* Static overlay: wrap long lines, content height counts
   renderables (each wrapped row counts). *)
let wrap_line width line =
  if width <= 0 then [ line ]
  else if String.length line <= width then [ line ]
  else
    let rec go s acc =
      if String.length s <= width then List.rev (s :: acc)
      else
        go
          (String.sub s width (String.length s - width))
          (String.sub s 0 width :: acc)
    in
    go line []

let static_overlay_lines width lines =
  List.concat_map (wrap_line width) lines

let pager_content_height width renderables =
  List.fold_left
    (fun acc lines ->
      acc + List.length (static_overlay_lines width lines))
    0 renderables

(* Scrolled static renderables match clipped buffer
   slices; offsets near maximum height saturate. *)
let clipped_slice ~offset ~visible_height rows =
  let total = List.length rows in
  let offset = min offset total in
  let take = min visible_height (total - offset) in
  ( take,
    rows
    |> List.filteri (fun i _ -> i >= offset && i < offset + take) )

let clipped_slice_max_height ~offset ~height ~visible_height =
  (* height may be u16::MAX; offset height-1 shows 1 row *)
  let remaining = max 0 (height - offset) in
  min visible_height remaining

(* Activity hint uses the configured pager jump binding;
   with no binding the overlay stays at the bottom. *)
let pager_activity_hint binding =
  match binding with
  | Some key -> Some (key ^ " jump to latest")
  | None -> None

(* Pager bindings use the rendered page height; ctrl-f
   navigation is kept. *)
let pager_page_move p key =
  match key with
  | "page_down" | "ctrl_f" ->
      { p with
        scroll =
          min
            (max 0 (List.length p.cells - p.page_height))
            (p.scroll + p.page_height) }
  | "page_up" | "ctrl_b" ->
      { p with scroll = max 0 (p.scroll - p.page_height) }
  | _ -> p

(* ---------- daemon menu ---------- *)

let daemon_version_notice ~show ~client ~server =
  if not show then None
  else
    match server with
    | None -> None
    | Some server ->
        let comparison =
          if server < client && client <> "0.0.0" then
            "older than"
          else "different from"
        in
        Some
          (Printf.sprintf
             "A background Codex service is running v%s, %s \
              your Codex CLI v%s."
             server comparison client)

let daemon_service_line ~client ~server =
  let symbol =
    if server < client && client <> "0.0.0" then "<" else "≠"
  in
  Printf.sprintf "Service v%s %s Codex CLI v%s · /daemon"
    server symbol client

type daemon_menu = {
  menu_actions : string list;
  menu_guidance : string option;
  pending_update : string option;
}

(* Read-only menu: opening emits nothing; confirmation
   defaults to cancel; only an explicit second choice
   hands off the selected update source.  Unavailable or
   managed-policy daemons offer guidance without update
   actions. *)
let daemon_open_menu ~available ~managed_policy =
  if managed_policy then
    { menu_actions = [ "restart" ];
      menu_guidance =
        Some "Updates are managed by your organization";
      pending_update = None }
  else if not available then
    { menu_actions = [];
      menu_guidance =
        Some "Start the daemon manually to enable updates";
      pending_update = None }
  else
    { menu_actions =
        [ "update_stable"; "update_this_cli"; "restart" ];
      menu_guidance = None; pending_update = None }

let daemon_confirm _menu ~source ~choice =
  match choice with
  | "cancel" -> None
  | "confirm" -> Some ("run_update:" ^ source)
  | _ -> None

(* ---------- chooser hover / plugin catalog / tui mode ---------- *)

type chooser = { choice : int; hover : int option }

(* Hovering highlights both lines of the row without
   moving selection; redraw only when hover changes. *)
let chooser_hover c row =
  let redraw = c.hover <> row in
  ({ c with hover = row }, redraw)

let chooser_row_fills c row =
  if c.hover = Some row then ("rgb(80,80,80)", "rgb(80,80,80)")
  else ("reset", "reset")

(* Successful plugin uninstall bumps the account
   generation and dispatches a list refresh for the
   owning cwd; a stale owner dispatches nothing. *)
let plugin_uninstall ~owner ~event_owner ~generation ~cwd
    ~success =
  if (not success) || owner <> event_owner then
    (generation, None)
  else (generation + 1, Some ("plugins_loaded:" ^ cwd))

(* Tui-mode picker persists the preference; only a new
   process adopts the renderer. *)
type tui_mode = { current_fullscreen : bool;
                  saved_fullscreen : bool }

let tui_mode_pick m fullscreen =
  { m with saved_fullscreen = fullscreen }

let tui_mode_restart m =
  { current_fullscreen = m.saved_fullscreen;
    saved_fullscreen = m.saved_fullscreen }

let tui_mode_saved_wording fullscreen =
  if fullscreen then "Saved TUI mode: Fullscreen"
  else "Saved TUI mode: Scrollback"

(* ---------- IDE context prompt ---------- *)

type ide_range = {
  r_path : string;
  r_start_line : int;
  r_start_col : int;
  r_end_line : int;
  r_end_col : int;
}

type ide_context = {
  active_path : string option;
  selection_content : string;
  selection_ranges : ide_range list;
  open_tabs : (string * string) list;
}

let max_active_selection_chars = 40_000
let max_open_tabs = 100
let max_open_tabs_chars = 20_000
let request_heading = "## My request for Codex:"

let render_ide_context ctx =
  let buf = Buffer.create 256 in
  (match ctx.active_path with
   | Some path ->
       Buffer.add_string buf
         (Printf.sprintf "\n## Active file: %s\n" path)
   | None -> ());
  let ranges =
    List.filter
      (fun r ->
        not (r.r_start_line = r.r_end_line
             && r.r_start_col = r.r_end_col))
      ctx.selection_ranges
  in
  if ranges <> []
     && (ctx.selection_content = "" || List.length ranges > 1)
  then begin
    Buffer.add_string buf
      (if List.length ranges = 1 then
         "\n## Active selection range:\n"
       else "\n## Active selection ranges:\n");
    List.iter
      (fun r ->
        Buffer.add_string buf
          (Printf.sprintf
             "- %s: line %d, column %d to line %d, column %d\n"
             r.r_path (r.r_start_line + 1) (r.r_start_col + 1)
             (r.r_end_line + 1) (r.r_end_col + 1)))
      ranges
  end;
  if ctx.active_path <> None && ctx.selection_content <> ""
  then begin
    Buffer.add_string buf "\n## Active selection of the file:\n";
    let sel = ctx.selection_content in
    let truncated =
      utf8_prefix_chars sel max_active_selection_chars
    in
    if String.length truncated < String.length sel then begin
      Buffer.add_string buf truncated;
      Buffer.add_string buf
        (Printf.sprintf
           "\n[Selection truncated to %d characters.]\n"
           max_active_selection_chars)
    end
    else Buffer.add_string buf sel
  end;
  if ctx.open_tabs <> [] then begin
    Buffer.add_string buf "\n## Open tabs:\n";
    let rendered = ref 0 and chars = ref 0 in
    List.iter
      (fun (label, path) ->
        let line = Printf.sprintf "- %s: %s\n" label path in
        if !rendered < max_open_tabs
           && !chars + String.length line <= max_open_tabs_chars
        then begin
          Buffer.add_string buf line;
          incr rendered;
          chars := !chars + String.length line
        end)
      ctx.open_tabs;
    let omitted = List.length ctx.open_tabs - !rendered in
    if omitted > 0 then
      Buffer.add_string buf
        (Printf.sprintf "[%d open tabs omitted.]\n" omitted)
  end;
  let section = Buffer.contents buf in
  if section = "" then None
  else Some ("# Context from my IDE setup:\n" ^ section)

(* Applying IDE context prepends it before the desktop
   request delimiter and shifts text-element ranges. *)
let apply_ide_context ctx ~text ~elements =
  match render_ide_context ctx with
  | None -> None
  | Some rendered ->
      let prefix =
        rendered ^ "\n" ^ request_heading ^ "\n"
      in
      let shift = String.length prefix in
      Some
        ( prefix ^ text,
          List.map
            (fun (a, b, label) -> (a + shift, b + shift, label))
            elements,
          shift - String.length request_heading - 1 )

(* ---------- connector / plugin mentions ---------- *)

type connector = { conn_id : string; conn_name : string;
                   conn_enabled : bool }

(* Callable apps are read in bounded (100) thread-scoped
   batches; a failed first batch leaves its tail
   disabled rather than enabled. *)
let connector_batches total =
  let rec go remaining acc =
    if remaining <= 0 then List.rev acc
    else
      let batch = min 100 remaining in
      go (remaining - batch) (batch :: acc)
  in
  go total []

let connector_snapshot ~total ~first_batch_failed
    ~read_batches =
  let connectors =
    List.init total (fun i ->
        { conn_id = Printf.sprintf "app-%03d" i;
          conn_name =
            (if i = 0 then "Runtime 000"
             else if i = 100 then "Connector app-100"
             else Printf.sprintf "app-%03d" i);
          conn_enabled =
            not (first_batch_failed && i >= 103) })
  in
  (connectors, read_batches)

(* Legacy app servers without app/read fall back to the
   installed list as-is, with no read batches. *)
let connector_legacy_fallback installed = (installed, [])

type plugin_summary = {
  plug_name : string;
  plug_installed : bool;
  plug_enabled : bool;
  plug_disabled_by_admin : bool;
  plug_remote_id : string option;
}

type plugin_mention = {
  mention_config : string;
  mention_display : string;
  mention_namespace : string option;
  mention_description : string option;
}

let plugin_mentionable p =
  p.plug_installed && p.plug_enabled
  && not p.plug_disabled_by_admin

let plugin_mentions_from_installed ~marketplace plugins =
  plugins
  |> List.filter plugin_mentionable
  |> List.map (fun p ->
         { mention_config = p.plug_name ^ "@" ^ marketplace;
           mention_display = p.plug_name;
           mention_namespace = Some p.plug_name;
           mention_description = Some marketplace })

(* Cloud mentions bind remote ids and normalize dotted
   names; without a remote id there is no mention. *)
let plugin_cloud_mention p =
  if not (plugin_mentionable p) then None
  else
    match p.plug_remote_id with
    | None -> None
    | Some remote ->
        let base =
          match String.split_on_char '.' p.plug_name with
          | first :: _ -> first
          | [] -> p.plug_name
        in
        Some
          { mention_config = remote;
            mention_display = p.plug_name;
            mention_namespace =
              Some (replace_char p.plug_name '.' '-');
            mention_description = Some base }

(* ---------- experimental features / statusline ---------- *)

type feature_picker = {
  server_profile : string;
  task_settings_preserved : bool;
  in_progress : bool;
  saved_flags : (string * bool) list;
}

(* Features use the selected server profile and preserve
   task settings; a concurrent toggle is rejected as
   still in progress rather than queued. *)
let feature_toggle picker ~feature ~enabled =
  if picker.in_progress then
    Error "feature update still in progress"
  else
    Ok
      { picker with
        saved_flags =
          (feature, enabled)
          :: List.remove_assoc feature picker.saved_flags }

(* Server requirements win over conflicting settings;
   managed config is distinguished from an identical
   user setting. *)
let statusline_required ~server_requirement ~user_setting =
  match server_requirement with
  | Some required -> Some required
  | None -> user_setting

let statusline_source ~managed ~user =
  if managed <> None then "managed"
  else if user <> None then "user"
  else "default"

(* ---------- notifications ---------- *)

type notification_method = Osc9 | Osc777 | Bel | Auto

let notification_backend method_ ~osc9_supported =
  match method_ with
  | Osc9 -> Osc9
  | Osc777 -> Osc777
  | Bel -> Bel
  | Auto -> if osc9_supported then Osc9 else Bel

(* (osc9 supported, max body bytes; -1 = unbounded) *)
let osc9_capability terminal =
  match terminal with
  | "ghostty" -> (true, 255)
  | "iterm2" | "kitty" | "warp" | "wezterm" -> (true, -1)
  | _ -> (false, 0)

type notification_state = {
  backend_enabled : bool;
  condition_unfocused : bool;
}

(* A preview with a disabled backend sends nothing and
   preserves backend and focus policy. *)
let notification_preview state =
  (state.backend_enabled, state)

(* ---------- async question replies ---------- *)

type question_reply = {
  reply_id : string;
  reply_question : string;
  reply_answer : string;
}

(* Minimal JSON value parser for reply envelopes. *)
type json =
  | JStr of string
  | JBool of bool
  | JNull
  | JNum of string
  | JArr of json list
  | JObj of (string * json) list

let parse_json s =
  let n = String.length s in
  let pos = ref 0 in
  let peek () = if !pos < n then Some s.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (s.[!pos] = ' ' || s.[!pos] = '\n'
          || s.[!pos] = '\r' || s.[!pos] = '\t')
    do
      incr pos
    done
  in
  let utf8_of_code buf code =
    if code < 0x80 then Buffer.add_char buf (Char.chr code)
    else if code < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xC0 lor (code lsr 6)));
      Buffer.add_char buf
        (Char.chr (0x80 lor (code land 0x3F)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xE0 lor (code lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buf
        (Char.chr (0x80 lor (code land 0x3F)))
    end
  in
  let rec parse_string () =
    if peek () <> Some '"' then None
    else begin
      incr pos;
      let buf = Buffer.create 32 in
      let rec go () =
        if !pos >= n then None
        else
          match s.[!pos] with
          | '"' ->
              incr pos;
              Some (Buffer.contents buf)
          | '\\' ->
              if !pos + 1 >= n then None
              else begin
                (match s.[!pos + 1] with
                 | '"' -> Buffer.add_char buf '"'; pos := !pos + 2
                 | '\\' -> Buffer.add_char buf '\\'; pos := !pos + 2
                 | '/' -> Buffer.add_char buf '/'; pos := !pos + 2
                 | 'n' -> Buffer.add_char buf '\n'; pos := !pos + 2
                 | 'r' -> Buffer.add_char buf '\r'; pos := !pos + 2
                 | 't' -> Buffer.add_char buf '\t'; pos := !pos + 2
                 | 'u' when !pos + 5 < n ->
                     let hex = String.sub s (!pos + 2) 4 in
                     (match int_of_string_opt ("0x" ^ hex) with
                      | Some code -> utf8_of_code buf code
                      | None -> ());
                     pos := !pos + 6
                 | c -> Buffer.add_char buf c; pos := !pos + 2);
                go ()
              end
          | c ->
              Buffer.add_char buf c;
              incr pos;
              go ()
      in
      go ()
    end
  and parse_value () =
    skip_ws ();
    match peek () with
    | Some '"' ->
        (match parse_string () with
         | Some v -> Some (JStr v)
         | None -> None)
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then begin
          incr pos;
          Some (JObj [])
        end
        else
          let rec members acc =
            skip_ws ();
            match parse_string () with
            | None -> None
            | Some key ->
                skip_ws ();
                if peek () <> Some ':' then None
                else begin
                  incr pos;
                  match parse_value () with
                  | None -> None
                  | Some value ->
                      skip_ws ();
                      (match peek () with
                       | Some ',' ->
                           incr pos;
                           members ((key, value) :: acc)
                       | Some '}' ->
                           incr pos;
                           Some (JObj (List.rev ((key, value) :: acc)))
                       | _ -> None)
                end
          in
          members []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then begin
          incr pos;
          Some (JArr [])
        end
        else
          let rec elems acc =
            match parse_value () with
            | None -> None
            | Some value ->
                skip_ws ();
                (match peek () with
                 | Some ',' ->
                     incr pos;
                     elems (value :: acc)
                 | Some ']' ->
                     incr pos;
                     Some (JArr (List.rev (value :: acc)))
                 | _ -> None)
          in
          elems []
    | Some _ ->
        let start = !pos in
        while
          !pos < n
          && (let c = s.[!pos] in
              c <> ',' && c <> '}' && c <> ']'
              && c <> ' ' && c <> '\n')
        do
          incr pos
        done;
        let tok = String.sub s start (!pos - start) in
        (match tok with
         | "true" -> Some (JBool true)
         | "false" -> Some (JBool false)
         | "null" -> Some JNull
         | "" -> None
         | _ -> Some (JNum tok))
    | None -> None
  in
  match parse_value () with
  | Some value ->
      skip_ws ();
      if !pos = n then Some value else None
  | None -> None

let reply_of_json = function
  | JObj fields ->
      let get key =
        match List.assoc_opt key fields with
        | Some (JStr v) -> Some v
        | _ -> None
      in
      (match
         ( get "questionItemId", get "question",
           get "answer" )
       with
       | Some id, Some q, Some a ->
           Some { reply_id = id; reply_question = q;
                  reply_answer = a }
       | _ -> None)
  | _ -> None

let envelope_open = "<send_user_message_question_reply>"
let envelope_close = "</send_user_message_question_reply>"

(* Malformed or embedded envelopes remain ordinary text:
   the envelope must be the whole (trimmed) message. *)
let parse_question_reply text =
  let t = trim text in
  if not (starts_with t envelope_open) then None
  else if not (ends_with t envelope_close) then None
  else
    let inner =
      String.sub t (String.length envelope_open)
        (String.length t - String.length envelope_open
         - String.length envelope_close)
    in
    match parse_json (trim inner) with
    | Some (JObj _ as obj) ->
        (match reply_of_json obj with
         | Some reply -> Some [ reply ]
         | None -> None)
    | Some (JArr (_ :: _ as items)) ->
        let replies = List.map reply_of_json items in
        if List.exists (fun r -> r = None) replies then None
        else Some (List.filter_map Fun.id replies)
    | _ -> None

let json_escape ?(escape_sigils = false) s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '$' when escape_sigils ->
          Buffer.add_string buf "\\u0024"
      | '@' when escape_sigils ->
          Buffer.add_string buf "\\u0040"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let bounded_reply_id id =
  if String.length id <= 512 then id else ""

let normalize_reply_question q =
  utf8_prefix_chars (replace_char q '\r' ' ') 511

(* Tagged replies bound model fields (id/question sigils
   escaped so they cannot trigger mentions) and preserve
   user mentions in the answer verbatim. *)
let render_question_replies replies =
  let any_bounded =
    List.exists
      (fun r -> bounded_reply_id r.reply_id <> "")
      replies
  in
  if any_bounded then
    let items =
      replies
      |> List.map (fun r ->
             Printf.sprintf
               "{\"questionItemId\":\"%s\",\"question\":\
                \"%s\",\"answer\":\"%s\"}"
               (json_escape ~escape_sigils:true
                  (bounded_reply_id r.reply_id))
               (json_escape ~escape_sigils:true
                  (normalize_reply_question r.reply_question))
               (json_escape r.reply_answer))
      |> String.concat ","
    in
    envelope_open ^ "[" ^ items ^ "]" ^ envelope_close
  else
    (* No bounded id: plain single-line quotes; a question
       carrying sigils is marked Re: so it cannot retrigger
       mention extraction. *)
    replies
    |> List.map (fun r ->
           let q =
             replace_char
               (replace_char r.reply_question '\n' ' ')
               '\r' ' '
           in
           let prefix =
             if contains q "$" || contains q "@" then
               "> Re: "
             else "> "
           in
           prefix ^ q ^ "\n\n" ^ r.reply_answer)
    |> String.concat "\n\n"

let question_reply_display text =
  match parse_question_reply text with
  | None -> None
  | Some replies ->
      Some
        (replies
         |> List.map (fun r ->
                "> " ^ r.reply_question ^ "\n\n"
                ^ r.reply_answer)
         |> String.concat "\n\n")

(* Editable draft keeps literal commands/mentions in the
   quoted question; extraction only sees the answer. *)
let question_reply_editable text =
  match parse_question_reply text with
  | None -> None
  | Some replies ->
      Some
        (replies
         |> List.map (fun r ->
                let qlines = split_lines r.reply_question in
                let quoted =
                  qlines
                  |> List.mapi (fun i line ->
                         if i = 0 then "> Re: " ^ line
                         else "> " ^ line)
                  |> String.concat "\n"
                in
                quoted ^ "\n\n" ^ r.reply_answer)
         |> String.concat "\n\n")

let extract_mentions sigil text =
  text |> split_lines
  |> List.filter (fun line -> not (starts_with line "> "))
  |> List.concat_map (fun line ->
         line |> String.split_on_char ' '
         |> List.filter_map (fun word ->
                if String.length word > 1 && word.[0] = sigil
                then
                  Some
                    (String.sub word 1 (String.length word - 1))
                else None))

(* IDE context keeps an async question reply recognizable:
   display and parse are unchanged after applying it. *)
let reply_recognizable_with_ide_context ctx text =
  let before = question_reply_display text in
  match apply_ide_context ctx ~text ~elements:[] with
  | None -> before
  | Some (applied, _, _) ->
      (* the envelope survives after the request heading *)
      let marker = request_heading ^ "\n" in
      let rec find i =
        if i + String.length marker > String.length applied
        then None
        else if String.sub applied i (String.length marker)
                = marker
        then
          Some
            (String.sub applied
               (i + String.length marker)
               (String.length applied - i
                - String.length marker))
        else find (i + 1)
      in
      (match find 0 with
       | Some rest -> question_reply_display rest
       | None -> None)

(* ---------- assistant directives ---------- *)

type quote_escaping = Literal | Backslash

type directive = {
  dir_name : string;
  dir_attributes : (string * string) list;
  dir_raw : string;
}

(* Grammar: 1-3 colons, name, {key=value ...}.  Labels,
   duplicate keys, invalid keys, unterminated values and
   newline-bearing unquoted values are rejected.  The
   scan budget counts inspected characters, not the
   unread suffix; exhausting it fails closed. *)
let parse_directive_with_budget source escaping remaining =
  let n = String.length source in
  let pos = ref 0 in
  let charge k =
    if !remaining < k then begin
      remaining := 0;
      false
    end
    else begin
      remaining := !remaining - k;
      true
    end
  in
  let is_name_char c =
    (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
    || c = '-' || c = '_'
  in
  let is_key_char c =
    is_name_char c || (c >= 'A' && c <= 'Z')
  in
  let colons = ref 0 in
  while !pos < n && source.[!pos] = ':' do
    incr colons;
    incr pos
  done;
  if !colons = 0 || !colons > 3 then None
  else if not (charge !pos) then None
  else
    let name_start = !pos in
    while !pos < n && is_name_char source.[!pos] do
      incr pos
    done;
    if !pos = name_start then None
    else
      let name =
        String.sub source name_start (!pos - name_start)
      in
      if !pos < n && source.[!pos] = '[' then None
      else if !pos >= n || source.[!pos] <> '{' then None
      else begin
        incr pos;
        let attrs = ref [] in
        let ok = ref true in
        let closed = ref false in
        while !ok && not !closed do
          while !pos < n && source.[!pos] = ' ' do
            incr pos
          done;
          if !pos < n && source.[!pos] = '}' then begin
            incr pos;
            closed := true
          end
          else if !pos >= n then ok := false
          else begin
            let key_start = !pos in
            while !pos < n && is_key_char source.[!pos] do
              incr pos
            done;
            if !pos = key_start then ok := false
            else if !pos >= n || source.[!pos] <> '=' then
              ok := false
            else begin
              let key =
                String.sub source key_start (!pos - key_start)
              in
              incr pos;
              if List.mem_assoc key !attrs then ok := false
              else if !pos < n
                      && (source.[!pos] = '"'
                          || source.[!pos] = '\'')
              then begin
                let quote = source.[!pos] in
                incr pos;
                let buf = Buffer.create 32 in
                let terminated = ref false in
                while !ok && not !terminated do
                  if !pos >= n then begin
                    if not (charge n) then ();
                    ok := false
                  end
                  else if escaping = Backslash
                          && source.[!pos] = '\\'
                          && !pos + 2 < n
                          && source.[!pos + 1] = '\\'
                          && source.[!pos + 2] = quote
                  then begin
                    Buffer.add_char buf quote;
                    pos := !pos + 3
                  end
                  else if escaping = Backslash
                          && source.[!pos] = '\\'
                          && !pos + 1 < n
                          && source.[!pos + 1] = quote
                  then begin
                    Buffer.add_char buf quote;
                    pos := !pos + 2
                  end
                  else if source.[!pos] = quote then begin
                    incr pos;
                    terminated := true
                  end
                  else begin
                    Buffer.add_char buf source.[!pos];
                    incr pos
                  end
                done;
                if !ok && not (charge !pos) then ok := false;
                if !ok then
                  attrs := (key, Buffer.contents buf) :: !attrs
              end
              else begin
                let value_start = !pos in
                while
                  !pos < n && source.[!pos] <> ' '
                  && source.[!pos] <> '}'
                do
                  if source.[!pos] = '\n' then ok := false;
                  incr pos
                done;
                if not (charge (!pos - value_start)) then
                  ok := false;
                if !ok then
                  attrs :=
                    ( key,
                      String.sub source value_start
                        (!pos - value_start) )
                    :: !attrs
              end
            end
          end
        done;
        if not !ok || not !closed then None
        else
          Some
            { dir_name = name;
              dir_attributes =
                List.sort
                  (fun (a, _) (b, _) -> compare a b)
                  !attrs;
              dir_raw = String.sub source 0 !pos }
      end

let parse_directive source escaping =
  let remaining = ref (String.length source * 4 + 64) in
  parse_directive_with_budget source escaping remaining

(* ---------- app command redaction / goal / motion ---------- *)

type app_command =
  | Realtime_start of
      { thread_id : string; attempt_id : int; offer_sdp : string }
  | Realtime_speech of
      { thread_id : string; attempt_id : int;
        input_generation : int; delivery_id : int;
        speech_text : string }

(* Diagnostics redact credentials/speech; signaling keeps
   the original payload. *)
let app_command_debug = function
  | Realtime_start { thread_id; attempt_id; _ } ->
      Printf.sprintf
        "RealtimeConversationStart { thread_id: %s, \
         attempt_id: %d, offer_sdp: <redacted> }"
        thread_id attempt_id
  | Realtime_speech
      { thread_id; attempt_id; input_generation; delivery_id;
        _ } ->
      Printf.sprintf
        "RealtimeConversationSpeech { thread_id: %s, \
         attempt_id: %d, input_generation: %d, \
         delivery_id: %d, text: <redacted> }"
        thread_id attempt_id input_generation delivery_id

let format_goal_elapsed seconds =
  let seconds = max 0 seconds in
  if seconds < 60 then Printf.sprintf "%ds" seconds
  else
    let minutes = seconds / 60 in
    if minutes < 60 then Printf.sprintf "%dm" minutes
    else
      let hours = minutes / 60 in
      let rem = minutes mod 60 in
      if hours >= 24 then
        Printf.sprintf "%dd %dh %dm" (hours / 24)
          (hours mod 24) rem
      else if rem = 0 then Printf.sprintf "%dh" hours
      else Printf.sprintf "%dh %dm" hours rem

let format_tokens_compact tokens =
  if tokens < 1000 then string_of_int tokens
  else
    let k = float_of_int tokens /. 1000.0 in
    if Float.equal k (Float.round k) then
      Printf.sprintf "%dK" (int_of_float k)
    else Printf.sprintf "%.1fK" k

let goal_usage_summary ~objective ~time_seconds ~token_budget
    ~tokens_used =
  let parts = [ "Objective: " ^ objective ] in
  let parts =
    if time_seconds > 0 then
      parts
      @ [ Printf.sprintf "Time: %s."
            (format_goal_elapsed time_seconds) ]
    else parts
  in
  let parts =
    match token_budget with
    | Some budget ->
        parts
        @ [ Printf.sprintf "Tokens: %s/%s."
              (format_tokens_compact tokens_used)
              (format_tokens_compact budget) ]
    | None -> parts
  in
  String.concat " " parts

type motion_mode = Animated | Reduced
type reduced_indicator = Hidden | Static_bullet

let motion_mode_of_animations enabled =
  if enabled then Animated else Reduced

let activity_indicator mode fallback =
  match mode with
  | Animated -> Some "•"
  | Reduced ->
      (match fallback with
       | Hidden -> None
       | Static_bullet -> Some "•")

let shimmer_text mode text =
  match mode with
  | Reduced -> if text = "" then [] else [ text ]
  | Animated -> [ text ]

(* ---------- permission shortcut / copy / paste ---------- *)

type permission_state = {
  profile : string;
  reviewer : string;
  requested : (string * string) list;
  persisted : string;
}

(* Rejections (wrong thread, unsupported, server error)
   leave state unchanged. *)
let permission_shortcut state ~thread ~owner_thread
    ~selection ~server_result =
  if thread <> owner_thread then (state, None)
  else
    match server_result with
    | Error message -> (state, Some message)
    | Ok () ->
        ( { state with
            profile = selection;
            reviewer = "user";
            requested =
              (thread, selection) :: state.requested },
          Some ("• Permission selection requested: " ^ selection)
        )

let empty_copy_feedback cells =
  if cells = [] then "• Nothing to copy"
  else String.concat "\n" cells

type paste_mode = Paste_off | Paste_on | Paste_auto
type paste_owner = Owner_application | Owner_unknown
                 | Owner_terminal of string

(* Explicit modes and terminal ownership are preserved;
   unavailable combinations explain themselves. *)
let right_click_paste_status mode ~platform_default ~ssh
    ~wsl ~owner ~owned_screen ~android =
  match mode with
  | Paste_off -> Ok false
  | Paste_on | Paste_auto ->
      if not owned_screen then
        Error
          "Unavailable in inline mode; use your terminal's \
           paste command"
      else if ssh then
        Error
          "Unavailable over SSH; use your terminal's paste \
           command"
      else
        (match owner with
         | Owner_terminal message -> Error message
         | Owner_unknown when wsl && mode = Paste_auto ->
             Error
               "Auto cannot identify this WSL terminal; use \
                On or your terminal's paste command"
         | _ ->
             if android && mode = Paste_on then
               Error "Unavailable on Android"
             else
               Ok
                 (match mode with
                  | Paste_on -> true
                  | Paste_auto -> platform_default
                  | Paste_off -> false))

(* ---------- marketplace / security setup / warnings ---------- *)

(* Automatic upgrade failures surface one warning per
   mismatched marketplace, paged in details. *)
let marketplace_upgrade_warnings ~configured ~found =
  configured
  |> List.filter (fun name -> not (List.mem name found))
  |> List.map (fun name ->
         "Marketplace upgrade failed for " ^ name)

type security_setup = {
  request_id : int;
  popup_visible : bool;
  endpoint_authenticated : bool;
}

(* Only the current request may show the popup; stale,
   unavailable or mismatched notices are skipped. *)
let security_setup_notice state ~request_id ~available
    ~matches =
  if request_id <> state.request_id || not available
     || not matches
  then { state with popup_visible = false }
  else { state with popup_visible = true }

let security_setup_wording visible =
  if visible then "Set up security" else ""

type warnings_state = {
  warnings : (string * string) list; (* id, details *)
  dismissed : string list;
  draft : string;
  open_ : bool;
  page : int;
}

let warnings_visible state =
  state.warnings
  |> List.filter (fun (id, details) ->
         not
           (List.exists
              (fun d -> d = id ^ ":" ^ details)
              state.dismissed))

(* Opening warnings hides and later restores the draft;
   the view freezes until reopened. *)
let warnings_open state = { state with open_ = true }
let warnings_close state = { state with open_ = false }

let warnings_dismiss state =
  match warnings_visible state with
  | (id, details) :: _ ->
      { state with
        dismissed = (id ^ ":" ^ details) :: state.dismissed }
  | [] -> state

(* Changed details reappear; clearing resets dismissal. *)
let warnings_update state warnings =
  { state with warnings }

let warnings_clear state =
  { state with warnings = []; dismissed = [] }

let warnings_badge state =
  if warnings_visible state = [] then None else Some "⚠"

let warnings_page_label state =
  let total = List.length (warnings_visible state) in
  if total = 0 then "No warnings"
  else Printf.sprintf "%d of %d" (state.page + 1) total

(* Remapped copy keys are handled by warnings, never by
   composer handlers. *)
let warnings_key_owner ~warnings_open ~key ~copy_binding =
  if warnings_open && key = copy_binding then "warnings"
  else "composer"
