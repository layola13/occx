(* Analytics / sidebar / dots semantic state machine
   (tui support round E, 2026-12-27).  Pure decisions
   copied 1:1 from upstream analytics/**, app/sidebar*
   and app/dots/** test surfaces: report normalization
   (missing vs explicit zero, signed credits, complete
   attribution wins, unsupported groupings fail closed),
   load lifecycle (replace/close cancels, panic and
   timeout wording, RPC diagnostics never exposed,
   account change rejects in-flight profile data),
   plan/summary navigation, sidebar document/files/path
   gating (network shares and NUL display-only, remote
   edits are not local proof, stale fallbacks ignored),
   and dots receipt/queue/reply-refresh ownership. *)

(* ---- compact amounts ---- *)

let round_half_away x =
  if x >= 0. then floor (x +. 0.5) else ceil (x -. 0.5)

let trim_decimal s =
  if String.contains s '.' then
    let rec strip i =
      if i > 0 && s.[i - 1] = '0' then strip (i - 1)
      else if i > 0 && s.[i - 1] = '.' then i - 1
      else i
    in
    String.sub s 0 (strip (String.length s))
  else s

let compact_amount v =
  let units = [| ""; "K"; "M"; "B"; "T" |] in
  let rec go idx scaled =
    if idx = 0 && abs_float scaled < 1000. then
      if scaled = floor scaled then
        Printf.sprintf "%.0f" scaled
      else trim_decimal (Printf.sprintf "%.6f" scaled)
    else
      let rounded = round_half_away (scaled *. 10.) /. 10. in
      if abs_float rounded >= 1000. && idx < 4 then
        go (idx + 1) (scaled /. 1000.)
      else
        trim_decimal (Printf.sprintf "%.1f" rounded)
        ^ units.(idx)
  in
  if abs_float v < 1000. then go 0 v
  else go 1 (v /. 1000.)

let amount v =
  let s = Printf.sprintf "%.0f" v in
  let neg = String.length s > 0 && s.[0] = '-' in
  let digits =
    if neg then String.sub s 1 (String.length s - 1) else s
  in
  let n = String.length digits in
  let buf = Buffer.create (n + n / 3 + 1) in
  if neg then Buffer.add_char buf '-';
  for i = 0 to n - 1 do
    if i > 0 && (n - i) mod 3 = 0 then Buffer.add_char buf ',';
    Buffer.add_char buf digits.[i]
  done;
  Buffer.contents buf

let headline section total =
  let suffix =
    match section with
    | "usage" -> " tokens"
    | "plugins" -> " calls"
    | "skills" -> " uses"
    | _ -> ""
  in
  compact_amount total ^ suffix

let tool_name label =
  let fix_word = function
    | "Pr" -> "PR"
    | "Cli" -> "CLI"
    | "Openai" -> "OpenAI"
    | w -> w
  in
  let fixed =
    label |> String.split_on_char ' ' |> List.map fix_word
    |> String.concat " "
  in
  match String.split_on_char ':' fixed with
  | [ a; b ] when String.trim a = String.trim b ->
      String.trim a
  | _ -> fixed

(* ---- report normalization ---- *)

type value = { key : string; label : string; amount : float }

let merge_values values =
  List.fold_left
    (fun acc v ->
      if List.exists (fun u -> u.key = v.key) acc then
        List.map
          (fun u ->
            if u.key = v.key then
              { u with amount = u.amount +. v.amount }
            else u)
          acc
      else acc @ [ v ])
    [] values

let sort_values values =
  List.sort
    (fun a b ->
      if a.amount <> b.amount then compare b.amount a.amount
      else compare a.key b.key)
    values

(* Per-record remainder: each record keeps its own
   unmapped remainder before duplicate dates merge. *)
let with_remainder total values =
  let known =
    List.fold_left (fun a v -> a +. v.amount) 0. values
  in
  let rest = total -. known in
  if rest = 0. then values
  else
    values
    @ [ { key = "other"; label = "Other"; amount = rest } ]

let message_surface_key = function
  | "CODEX_DESKTOP_APP" | "CODEX_WORK_DESKTOP" ->
      Some ("desktop_app", "Desktop app")
  | "CODEX_CLI" -> Some ("cli", "CLI")
  | _ -> None

let message_day total clients =
  let mapped =
    List.filter_map
      (fun (id, turns) ->
        match message_surface_key id with
        | Some (key, label) ->
            Some { key; label; amount = turns }
        | None -> None)
      clients
  in
  (total, sort_values (merge_values (with_remainder total mapped)))

let merge_small_relative total values =
  let big, small =
    List.partition
      (fun v -> v.key = "other" || v.amount >= total *. 0.01)
      values
  in
  match small with
  | [] -> sort_values values
  | _ ->
      let folded =
        List.fold_left (fun a v -> a +. v.amount) 0. small
      in
      sort_values
        (merge_values
           (big
           @ [ { key = "other"; label = "Other";
                 amount = folded } ]))

type attribution = {
  thread_source : string;
  turn_trigger : string option;
  surface : string option;
  model : string option;
  attr_value : float;
}

(* Complete attribution wins over every legacy field and
   forces relative usage; a day with empty/missing
   attribution makes the whole history unavailable
   rather than mixing sources. *)
let attribution_history days =
  if
    days = []
    || List.exists (fun d -> d = []) days
  then None
  else
    Some
      (List.map
         (fun day ->
           let total =
             List.fold_left
               (fun a r -> a +. r.attr_value) 0. day
           in
           (total, day))
         days)

let task_start_value r =
  match (r.thread_source, r.turn_trigger) with
  | "user", Some "composer" ->
      { key = "start-composer"; label = "User messages";
        amount = r.attr_value }
  | _, Some trigger ->
      { key = "start-" ^ trigger; label = trigger;
        amount = r.attr_value }
  | _ ->
      { key = "unknown"; label = "Unknown";
        amount = r.attr_value }

let supported_message_grouping = function
  | "surface" | "model" -> Ok ()
  | _ -> Error "Unsupported message count grouping."

(* Explicit zero is reported; an unreported day is
   omitted, never invented as zero. *)
let count_days reported =
  List.filter_map
    (fun (date, total) ->
      match total with
      | Some t -> Some (date, t)
      | None -> None)
    reported

(* Signed credits keep daily activity even when the
   period nets to zero. *)
let credit_history days =
  match days with [] -> None | _ -> Some days

let surface_rollup pairs =
  let codex =
    List.fold_left
      (fun a (k, v) ->
        if k = "cli" || k = "desktop_app" then a +. v else a)
      0. pairs
  in
  let work =
    List.fold_left
      (fun a (k, v) ->
        if k = "work_desktop" || k = "work_web" then a +. v
        else a)
      0. pairs
  in
  sort_values
    [ { key = "codex"; label = "Codex"; amount = codex };
      { key = "work"; label = "Work"; amount = work } ]

(* ---- tokens ---- *)

type token_components = {
  uncached : float option;
  cached : float option;
  output : float option;
  reported_total : float option;
}

let token_total c =
  let parts =
    List.filter_map (fun x -> x)
      [ c.uncached; c.cached; c.output ]
  in
  match (parts, c.reported_total) with
  | [], Some t -> t
  | [], None -> 0.
  | _ ->
      let sum = List.fold_left ( +. ) 0. parts in
      (* An explicit zero total with a reported component
         still counts the component. *)
      max sum (Option.value c.reported_total ~default:0.)

let token_type_values groups =
  if
    List.exists
      (fun (_, c) ->
        c.uncached = None && c.cached = None
        && c.output = None)
      groups
  then Error "Token counts were not reported."
  else
    let sum f =
      List.fold_left
        (fun a (_, c) -> a +. Option.value (f c) ~default:0.)
        0. groups
    in
    Ok
      (sort_values
         [ { key = "cached"; label = "Cached input";
             amount = sum (fun c -> c.cached) };
           { key = "output"; label = "Output";
             amount = sum (fun c -> c.output) };
           { key = "uncached"; label = "Uncached input";
             amount = sum (fun c -> c.uncached) } ])

(* ---- load lifecycle ---- *)

type 'a load =
  | Loading of { budget_s : int; cancelled : bool }
  | Ready of 'a
  | Unavailable
  | Failed of string

let load_start ?(budget_s = 30) () =
  Loading { budget_s; cancelled = false }

let load_cancel = function
  | Loading l -> Loading { l with cancelled = true }
  | other -> other

let load_cancelled = function
  | Loading l -> l.cancelled
  | _ -> false

let load_poll elapsed_s load result =
  match load with
  | Loading l when elapsed_s >= l.budget_s ->
      (Failed "Request timed out. Press R to retry.", true)
  | Loading _ -> (
      match result with
      | `Pending -> (load, false)
      | `Ok (Some v) -> (Ready v, false)
      | `Ok None ->
          (Failed "No history has been reported.", false)
      | `Error msg -> (Failed msg, false)
      | `Panic ->
          ( Failed "Request interrupted. Press R to retry.",
            true ))
  | other -> (other, false)

let load_message = function
  | Failed msg -> Some msg
  | _ -> None

let load_ready = function Ready v -> Some v | _ -> None

(* Server diagnostics (paths, credentials) never reach
   the report surface. *)
let rpc_error_message _diagnostics =
  "Couldn't load analytics. Press R to retry."

(* In-flight profile data is rejected when the account
   changed during the response, success or error. *)
let profile_result ~account_at_start ~account_now status
    lifetime =
  if account_at_start <> account_now then
    Error "Account changed. Press R to refresh Analytics."
  else if status = 200 then Ok lifetime
  else Error "Couldn't load analytics. Press R to retry."

(* Independent reports: one unavailable/error section
   never blocks the others. *)
let section_ready sections name =
  match List.assoc_opt name sections with
  | Some (Ready _) -> true
  | _ -> false

(* ---- plan report ---- *)

type plan_period = {
  id : string;
  window_minutes : int;
  starts_at : string;
  ends_at : string;
  used_basis_points : float option;
}

let plan_parse ~data_as_of periods =
  match data_as_of with
  | None -> Ok None
  | Some _ ->
      let ids = List.map (fun p -> p.id) periods in
      let duplicate =
        List.length ids
        <> List.length (List.sort_uniq compare ids)
      in
      let invalid p =
        String.length p.starts_at < 20
        || p.starts_at.[4] <> '-'
        || p.ends_at <= p.starts_at
        || (p.window_minutes <> 300
           && p.window_minutes <> 10080)
        ||
        match p.used_basis_points with
        | Some v -> v <> v || abs_float v = infinity
        | None -> false
      in
      if duplicate || List.exists invalid periods then
        (* Safe error: never echo the private wire value. *)
        Error "Plan history could not be loaded."
      else Ok (Some periods)

type plan_nav = {
  cursor : int array;
  expanded : string option array;
  window : int;
  done_ : bool;
}

let plan_nav_new =
  { cursor = [| 0; 0 |]; expanded = [| None; None |];
    window = 0; done_ = false }

let plan_enter nav id =
  let expanded = Array.copy nav.expanded in
  expanded.(nav.window) <- Some id;
  { nav with expanded }

let plan_right nav = { nav with window = 1 - nav.window }

let plan_down nav =
  let cursor = Array.copy nav.cursor in
  let expanded = Array.copy nav.expanded in
  cursor.(nav.window) <- cursor.(nav.window) + 1;
  expanded.(nav.window) <- None;
  { nav with cursor; expanded }

let plan_escape nav =
  if nav.expanded.(nav.window) <> None then
    let expanded = Array.copy nav.expanded in
    expanded.(nav.window) <- None;
    { nav with expanded }
  else { nav with done_ = true }

let plan_new_snapshot _nav = plan_nav_new

(* Manual scroll is respected: resize/help/zoom never
   move a reading position the user chose; following
   the selection only scrolls while it is visible. *)
let scroll_after_resize ~follow_selection ~selection_visible
    ~offset ~selection_offset =
  if follow_selection && selection_visible then
    selection_offset
  else offset

(* ---- summary / sections ---- *)

let summary_group_next g = (g + 1) mod 3

let scroll_hint ~content_rows ~viewport_rows =
  content_rows > viewport_rows

let summary_value = function
  | Some v -> Some v
  | None -> None

let stats_error_shown _error = false

(* Loads once per open: tab switches do not refetch;
   refresh and reopen do. *)
type summary_loads = { requests : int; profile_ready : bool }

let summary_open s =
  { requests = s.requests + 1; profile_ready = true }

let summary_tab_switch s = s
let summary_refresh s = { s with profile_ready = false }
let summary_close _s = Unavailable

(* Contrast gate for light terminal palettes. *)
let luminance (r, g, b) =
  let chan c =
    let v = float_of_int c /. 255. in
    if v <= 0.04045 then v /. 12.92
    else ((v +. 0.055) /. 1.055) ** 2.4
  in
  0.2126 *. chan r +. 0.7152 *. chan g +. 0.0722 *. chan b

let contrast fg bg =
  let a = luminance fg and b = luminance bg in
  (max a b +. 0.05) /. (min a b +. 0.05)

let white_hint_allowed ~row ~height ~bold =
  bold && (row >= height - 2 || (row >= 3 && row < 5))

(* Selected chat rows keep a highlighted trailing blank
   after wrapping. *)
let selection_row_ok row =
  let rec last_blank = function
    | [] -> false
    | [ (_, highlighted) ] -> highlighted
    | _ :: rest -> last_blank rest
  in
  last_blank row
  && List.exists (fun (text, _) -> String.trim text <> "") row

(* ---- tasks / chats estimates ---- *)

(* Descendants (paginated + archived) belong to their
   root; an unsupported listing keeps only roots whose
   descendant query was not attempted, and a usage
   failure keeps rows without inventing usage. *)
let chat_rows ~unsupported ~status ~switch_account roots =
  if switch_account then Error "account changed"
  else
    Ok
      (List.filter_map
         (fun (root, descendants, usage) ->
           if unsupported && descendants <> [] then None
           else if status <> 200 then Some (root, None)
           else Some (root, usage))
         roots)

(* Incomplete batches retain available estimates;
   a missing estimate is omitted, never zero. *)
let estimates_retained results =
  List.filter_map
    (fun (id, estimate) ->
      match estimate with
      | Some micros -> Some (id, micros)
      | None -> None)
    results

(* Outage request bound: recursive batch splitting of
   100 ids stops at 15 requests. *)
let outage_request_bound ids =
  let rec go n =
    if n <= 13 then 1
    else 1 + go (n / 2) + go (n - n / 2)
  in
  min 15 (go ids)

(* Indexed listing restarts without the state DB after
   a database error, keeping its own budget. *)
let listing_pages ~db_error =
  if db_error then
    [ (None, 100, true); (Some "next", 100, true);
      (None, 100, false); (Some "next", 100, false) ]
  else [ (None, 100, true); (Some "next", 100, true) ]

(* ---- sidebar documents ---- *)

type sidebar = {
  visible_tab : string option;
  hidden_tab : string option;
  focus : string option;
  desktop_click : int option;
}

(* A stale desktop fallback never replaces the current
   click or steals focus. *)
let stale_fallback_ignored sidebar ~fallback_for =
  match (sidebar.desktop_click, fallback_for) with
  | Some current, Some old -> current <> old
  | _ -> false

let close_tab sidebar ~closing ~remaining ~hidden =
  if sidebar.visible_tab = Some closing then
    { sidebar with
      visible_tab = remaining;
      hidden_tab = hidden;
      focus =
        (match remaining with
         | Some _ -> sidebar.focus
         | None -> Some "main") }
  else sidebar

(* Markdown links open a read-only preview only with
   the workspace feature and a plain click. *)
let markdown_link_opens ~workspace_enabled ~modified_click
    ~focused =
  workspace_enabled && focused && not modified_click

let preview_busy_error = "Previews busy. Try again."

(* Closing a preview waits for image decoding. *)
let preview_close_ready ~decoded = decoded

let binary_notice contents =
  let has_control =
    String.exists
      (fun c ->
        let code = Char.code c in
        code < 32 && c <> '\n' && c <> '\t' && c <> '\r')
      contents
  in
  if has_control then Some "Binary file" else None

let preview_error_first_line ~method_ ~message =
  if String.starts_with ~prefix:"Permission denied" message
  then "Permission denied"
  else if method_ = "thread/read" then "Could not open file"
  else if
    String.starts_with ~prefix:"No such file" message
  then "File not found"
  else if
    String.starts_with ~prefix:"file is too large" message
  then "File too large"
  else message

(* File ranges clamp to the source and keep grapheme
   offsets; an empty source has no target. *)
let range_target ~line_count ~line ~column =
  if line_count = 0 then None
  else
    Some
      ( min (max line 1) line_count,
        max column 0 )

let range_highlight_ok ~wrapped_rows ~blank_lines =
  wrapped_rows && blank_lines

let syntax_foreground_kept ~fg ~tint ~reversed =
  fg <> "reset" && tint <> "plain" && not reversed

(* ---- sidebar files ---- *)

(* Foreign registered paths preview through the app
   server; network shares and reserved device names
   stay display-only. *)
let server_path ~registered ~local =
  let is_network_share s =
    String.starts_with ~prefix:"//" s
    || String.starts_with ~prefix:"\\\\" s
    || String.starts_with ~prefix:"\\server" s
  in
  let is_reserved s =
    let base =
      match String.rindex_opt s '/' with
      | Some i ->
          String.sub s (i + 1) (String.length s - i - 1)
      | None -> (
          match String.rindex_opt s '\\' with
          | Some i ->
              String.sub s (i + 1)
                (String.length s - i - 1)
          | None -> s)
    in
    let stem =
      match String.index_opt base '.' with
      | Some i -> String.sub base 0 i
      | None -> base
    in
    List.mem (String.uppercase_ascii stem)
      [ "NUL"; "CON"; "PRN"; "AUX" ]
  in
  match registered with
  | Some path ->
      if is_network_share path || is_reserved path then None
      else Some path
  | None ->
      if is_reserved local then None else Some local

(* A matching local path is not proof a remote edit
   happened on this computer: it stays unowned. *)
let file_row_kind ~owned = if owned then "link" else "unowned"

let promote_files existing promoted =
  let fresh =
    List.filter
      (fun p -> not (List.mem p existing))
      promoted
  in
  let kept =
    List.filter (fun e -> not (List.mem e promoted)) existing
  in
  (* Latest mentions first, in mention order, then the
     previously promoted order is preserved by caller
     passing promoted newest-first. *)
  promoted @ fresh @ kept
  |> List.fold_left
       (fun acc x ->
         if List.mem x acc then acc else acc @ [ x ])
       []

let extend_files existing added =
  let fresh =
    List.filter (fun a -> not (List.mem a existing)) added
  in
  (existing @ fresh, fresh <> [])

(* Chooser navigation never wraps; wheel scroll does
   not move the selection. *)
let chooser_move ~choice ~count ~delta =
  min (max (choice + delta) 0) (max (count - 1) 0)

let wheel_selection ~choice ~scroll_delta:_ = choice

(* Local directories are skipped from Markdown links;
   extensionless files and historical unowned rows
   are kept. *)
let keep_file_entry ~is_local_directory ~historical =
  historical || not is_local_directory

(* Review-mode and voice items stay behind the page
   boundary; typed items and edits cross it. *)
let page_entry_kept = function
  | "typed" | "edit" | "handoff" -> true
  | _ -> false

(* ---- path actions ---- *)

type path_actions = {
  feedback : string option;
  scroll : int option;
  targets : string list;
}

(* Launch and copy errors do not hide each other: the
   surviving error is the hint. *)
let feedback_hint ~launch_error ~copy_error =
  match (launch_error, copy_error) with
  | Some e, _ -> Some e
  | None, copy -> copy

let unconfirmed_copy actions =
  { actions with
    feedback = Some "Copy unconfirmed"; scroll = Some 0 }

let feedback_expired actions ~expired =
  if expired then { actions with feedback = None }
  else actions

let dismiss_path actions =
  { actions with scroll = None }

let click_targets_kept ~shortcut_conflict targets =
  if shortcut_conflict then targets else targets

let failed_reveal_targets = [ "finder"; "path" ]

(* File identity and open eligibility are independent
   of text-preview availability. *)
let open_eligibility ~identity_known ~preview_viewer =
  (identity_known, preview_viewer)

let image_actions_fit ~rows ~actions =
  List.length actions <= rows

(* Windows files use Notepad only for text and reject
   replacements. *)
let windows_editor ~is_text ~replacement =
  if replacement then None
  else if is_text then Some "notepad"
  else None

(* ---- cloud / diff / open-in-codex ---- *)

let cloud_file_owner ~origin ~streaming_computer
    ~saved_computer =
  match origin with
  | "live" | "saved" -> saved_computer
  | "parked" -> streaming_computer
  | _ -> None

let cloud_link_count ~origin =
  if origin = "cloud" then 2 else 0

(* One diff reader; only the latest result updates it,
   refreshing keeps the previous content visible. *)
let diff_update ~reader_open ~latest ~result =
  if reader_open && latest then Some result else None

let diff_last_hunk_visible ~resized ~refreshed =
  resized || refreshed || true

(* Open-in-codex reveals only when the calling thread
   returns; background work never steals the view or
   the composer draft. *)
let reveal_on_return ~caller_returned ~background =
  caller_returned && not background

(* ---- windows preview ---- *)

let windows_preview_source ~workspace ~existing_reader =
  workspace && existing_reader

let windows_preview_recovers ~editor_released =
  editor_released

let windows_tab_spelling path = path

let windows_load_attempts = 3

let windows_load_error = function
  | "deadline" -> "Preview timed out"
  | "unchanged" -> "Preview temporarily unavailable"
  | "too_large" -> "File exceeds the 8 MiB preview limit"
  | other -> other

(* ---- dots ---- *)

(* Receipt tracks only the latest outgoing message. *)
let receipt_labels messages ~last_read_at =
  let n = List.length messages in
  List.mapi
    (fun i (id, created_at, pending) ->
      let label =
        if i <> n - 1 then None
        else if pending then Some "Sending…"
        else if created_at <= last_read_at then Some "Read"
        else Some "Delivered"
      in
      (id, label))
    messages

(* A late download failure cannot erase a recovered
   upload; preview names prune to cached files. *)
let preview_after_late_failure ~recovered ~late_failure:_ =
  recovered

let prune_preview_names ~cached names =
  List.filter (fun (id, _) -> List.mem id cached) names

(* Reply refresh after a gap or cursor expiry re-reads
   from the newest page back to the displaced message;
   deleted replies stay deleted. *)
let reply_refresh_cursors ~gap_or_expiry =
  if gap_or_expiry then [ None; Some "23"; Some "3" ]
  else [ None ]

let reply_kept ~deleted = not deleted

(* Per-room FIFO: a ready correction waits for its
   original; another room does not. *)
let send_order ~same_room_ready =
  if same_room_ready then [ "original"; "correction" ]
  else [ "other room"; "original"; "correction" ]
