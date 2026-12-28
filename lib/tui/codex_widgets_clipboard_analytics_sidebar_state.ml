(* Widgets/top-level misc remainder decision surfaces
   (tui support round 9 line E, 2026-12-27).  Semantic
   1:1 transcription of the decision logic behind the
   upstream tests in clipboard_copy routing/worker/wsl,
   clipboard_paste text/macos/windows/wsl_image,
   analytics client/navigation/activity_chart/chat_panel,
   sidebar_file linux/macos/windows and tui
   terminal_stderr.  Fail-open first: account or user
   changes reject analytics before any request and also
   mid-response, expired clipboard work is never copied
   or pasted, unavailable chat titles never render,
   guarded sidebar files refuse changed replacements,
   stderr is suppressed only while the terminal is
   owned.  Registered unwired gap: live TUI loops do
   not yet delegate here (pin/live dual count 84/0,
   one platform-blocked X11 case ledgered, not
   fake-green).  ococ overlap registered only. *)

(* ---- clipboard copy routing ---- *)

type copy_mode =
  | Client_buffer
  | Osc52_mode
  | Prefer_terminal of {
      client_buffer : bool;
      native_for_large : bool;
    }

type copy_status = Confirmed | Unconfirmed | Pending of int | Busy

let osc52_max_raw_bytes = 100_000

(* Rex selects OSC 52 without ssh or tmux; other known
   terminals keep their detected mode. *)
let mode_for_terminal = function
  | "rex" -> Osc52_mode
  | "tmux" -> Client_buffer
  | _ -> Prefer_terminal { client_buffer = false; native_for_large = false }

type copy_step = Native | Tmux | Osc52 | Powershell

(* Ordered backend attempts.  Native runs first so its
   lease/HTML survive a silently-rejecting terminal;
   terminal forwarding still runs after native success;
   oversized payloads skip tmux for OSC 52 (which then
   reports too-large) and keep native ownership. *)
let copy_steps ~mode ~size ~forwarded_x11 ~wsl =
  if size = 0 then []
  else
    match mode with
    | Client_buffer ->
        if size > osc52_max_raw_bytes then [ Native; Osc52 ]
        else [ Native; Tmux ]
    | Osc52_mode -> [ Native; Osc52 ]
    | Prefer_terminal { client_buffer; native_for_large } ->
        if client_buffer && native_for_large then
          if size > osc52_max_raw_bytes then [ Native; Tmux ]
          else [ Tmux ]
        else if forwarded_x11 || wsl then [ Osc52 ]
        else [ Osc52 ]

(* Fallback only when the terminal leg actually fails;
   a silent success never triggers OSC 52. *)
let copy_fallback ~mode ~terminal_ok =
  match (mode, terminal_ok) with
  | Client_buffer, false -> Some Osc52
  | _ -> None

let copy_outcome_status ~mode ~terminal_ok ~native_lease =
  match mode with
  | Prefer_terminal { client_buffer = false; _ } ->
      if terminal_ok then Some Unconfirmed else None
  | Prefer_terminal { client_buffer = true; _ } -> Some Unconfirmed
  | Client_buffer | Osc52_mode ->
      if native_lease then Some Confirmed
      else if terminal_ok then Some Unconfirmed
      else None

(* Storing a confirmed outcome without a new lease
   preserves the existing native ownership. *)
let store_lease ~existing ~incoming =
  match incoming with Some _ -> incoming | None -> existing

let empty_copy_error = "Nothing to copy"

(* Chunked DCS passthrough: every chunk stays below
   256 bytes and concatenation reproduces the direct
   OSC 52 sequence exactly. *)
let osc52_direct text = "\027]52;c;" ^ text ^ "\007"

let chunk_passthrough seq =
  let n = String.length seq in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let len = min 200 (n - i) in
      go (i + len) (String.sub seq i len :: acc)
  in
  go 0 []

let screen_forward text =
  let chunks = chunk_passthrough (osc52_direct text) in
  ( List.for_all (fun c -> String.length c < 256) chunks,
    String.concat "" chunks = osc52_direct text )

(* ---- clipboard worker lifecycle ---- *)

type worker = {
  busy : bool;
  backlog : int;
  pending_id : int option;
  expired : bool;
  deferred : bool;
}

let worker_idle =
  { busy = false; backlog = 0; pending_id = None; expired = false;
    deferred = false }

(* A blocked copy still lets overlays exit, rejects new
   backlog instead of queueing unboundedly, and wakes
   completion exactly once. *)
let submit_copy w id =
  if w.busy then (w, Busy)
  else
    ( { w with busy = true; pending_id = Some id; expired = false },
      Pending id )

let complete_copy w id =
  if w.pending_id = Some id && not w.expired then
    ({ w with busy = false; pending_id = None }, Some Confirmed)
  else if w.expired then
    (* Expired setup discards delivery but the worker
       stays busy until the backend returns. *)
    (w, None)
  else (w, None)

let backend_returned w = { w with busy = false; pending_id = None; expired = false }

let expire_setup w = { w with expired = true }

(* Dropping the worker never waits for a blocked
   backend, but drop does wait for the response
   channel to disconnect. *)
let drop_waits ~backend_blocked ~response_connected =
  ignore backend_blocked;
  response_connected

(* A delivery claim, once begun, cannot be abandoned
   or revoked by backend fallback checks. *)
type delivery_claim = Not_begun | Begun | Delivered

let begin_delivery = function
  | Not_begun -> Ok Begun
  | Begun -> Ok Begun
  | Delivered -> Error "already delivered"

let abandon_delivery = function
  | Begun -> Error "delivery claim cannot be abandoned"
  | c -> Ok c

(* Right-click paste uses normal input routing and
   discards stale reads; a fresh read is delivered. *)
let paste_read_fresh ~started_at ~now ~deadline =
  now <= deadline && started_at <= now

(* Expired text reads reject backlog and discard the
   late completion; harvesting by a non-draw event
   retains the acceptance deadline. *)
let text_result_accepted ~now ~deadline ~harvested_by_draw =
  now <= deadline || (not harvested_by_draw && now <= deadline)

(* Cloud handoff keeps an owned read until completion
   or explicit input; config completion never waits
   for the clipboard. *)
let handoff_keeps_read ~completed ~explicit_input =
  not (completed || explicit_input)

let config_waits_for_clipboard = false

(* Latest primary selection is published before a read
   but never preempts an explicit copy; cancelling
   owners after poll drops deferred work without
   releasing the worker early. *)
let primary_preempts_copy ~explicit_copy_active = not explicit_copy_active

let cancel_owners w =
  { w with deferred = false; backlog = 0 (* busy unchanged *) }

(* Each TUI pastes only its own clipboard/primary
   selection; selections never leak across sessions. *)
let own_selection ~session ~owner = session = owner

(* ---- clipboard paste providers ---- *)

let max_user_input_text_chars = 1_000_000

let validate_paste_text ~now ~deadline text =
  if now > deadline then Error "clipboard read timed out"
  else if String.length text > max_user_input_text_chars then
    Error "clipboard text too large"
  else Ok text (* whitespace preserved verbatim *)

(* Framed command reads drain large output fully and
   bound waiting by the deadline. *)
let framed_read ~bytes ~deadline_ok =
  if not deadline_ok then Error "clipboard read timed out"
  else Ok bytes

(* macOS pasteboard: the first image-bearing item
   wins in item order; an undecodable first item
   (e.g. TIFF owned by arboard) yields no image
   rather than falling through to a later PNG. *)
type pasteboard_item = Text_item | Tiff | Jpeg of int | Png of int

let first_image items =
  let rec go = function
    | [] -> None
    | Text_item :: rest -> go rest
    | Tiff :: _ -> None
    | Jpeg w :: _ -> Some w
    | Png w :: _ -> Some w
  in
  go items

(* Windows DIBv5: bottom-up BGRA rows flip to RGBA,
   allocation limits reject before decode. *)
let dibv5_rgba ~width ~height ~max_alloc pixels =
  let needed = width * height * 4 in
  if needed > max_alloc || List.length pixels < needed then None
  else
    let rows =
      List.init height (fun r ->
          List.init width (fun x ->
              let i = ((height - 1 - r) * width + x) * 4 in
              let b = List.nth pixels i in
              let g = List.nth pixels (i + 1) in
              let r' = List.nth pixels (i + 2) in
              let a = List.nth pixels (i + 3) in
              [ r'; g; b; a ]))
    in
    Some (List.concat (List.concat rows))

(* WSL image provider: interrupted reads (timeout or
   cancel) reap the provider; binary output is
   complete at the limit or rejected below it. *)
let provider_reaped cause = cause = "timed out" || cause = "cancelled"

let binary_at_limit ~size ~limit = if size <= limit then Some size else None

(* ---- WSL clipboard writer ---- *)

(* clip.exe input compatibility: only ASCII graphic /
   space / tab text is compatible (clip.exe normalizes
   newlines and guesses UTF-16 for some even-length
   ASCII); an odd byte count forces OEM text, so
   even-length input gains a trailing NUL that does
   not enter the clipboard. *)
let clip_input text =
  let compatible =
    let ok = ref true in
    String.iter
      (fun c ->
        let code = Char.code c in
        if not ((code >= 33 && code <= 126) || c = ' ' || c = '\t')
        then ok := false)
      text;
    !ok
  in
  if not compatible then None
  else if String.length text mod 2 = 0 then Some (text ^ "\000")
  else Some text

(* Expired work is never copied; stalled input, stalled
   exit and stalled subprocesses are reaped before
   returning, within budget. *)
let wsl_write ~now ~deadline =
  if now > deadline then Error "Windows clipboard writer timed out"
  else Ok ()

let stalled_reaped stage =
  List.mem stage [ "input"; "exit"; "subprocess" ]

(* ---- analytics client ---- *)

type identity = { account : string; user : string; plan : string }

let account_changed_error = "Account changed. Press R to refresh Analytics."

let identity_matches a b = a.account = b.account && a.user = b.user

(* Account/user change rejects before any request. *)
let history_allowed ~session ~current =
  if identity_matches session current then Ok ()
  else Error account_changed_error

(* Current server credentials are used; exactly one
   retry on 401, never a second. *)
let retry_on_unauthorized ~status ~attempts =
  status = 401 && attempts < 1

(* Session init retries after sign-in: missing
   workspace, apikey auth, missing token or missing
   user all fail closed until a real sign-in. *)
let session_init_ok ~workspace ~auth_method ~token ~user =
  workspace && auth_method = "chatgpt" && token && user

let account_kind_of_plan = function
  | "plus" | "pro" -> "consumer"
  | "team" | "business" | "edu" | "sci_plus" -> "business"
  | _ -> "unknown"

(* Route table: plan/report/grouping -> endpoint and
   extra query params (dates appended except for
   credit-usage-events). *)
let analytics_route ~plan ~report ~grouping =
  let business = account_kind_of_plan plan = "business" in
  match (report, grouping) with
  | "usage", "token_type" when business ->
      ( "usage/daily-workspace-user-token-usage-breakdown",
        [ ("group_by", "day"); ("breakdown_by", "model");
          ("modes", "codex"); ("modes", "work") ] )
  | "usage", _ when business ->
      ("usage/daily-workspace-user-token-usage-breakdown",
       [ ("group_by", "day") ])
  | "usage", _ ->
      ("usage/daily-token-usage-breakdown", [ ("group_by", "day") ])
  | "messages", _ ->
      ( "analytics/daily-workspace-usage-counts",
        [ ("group_by", "day"); ("workspace_user", "true") ] )
  | "plugins", _ ->
      ( "analytics/daily-plugin-usage-metrics",
        [ ("group_by", "day"); ("workspace_user", "true");
          ("top_plugin_limit", if business then "8" else "10") ] )
  | "skills", _ ->
      ( "analytics/daily-skill-usage-metrics",
        [ ("group_by", "day"); ("workspace_user", "true");
          ("top_skill_limit", if business then "6" else "10") ] )
  | "credits", "speed" when business ->
      ("usage/daily-workspace-user-token-usage-breakdown",
       [ ("group_by", "day") ])
  | "credits", g when business ->
      ( "usage/daily-workspace-user-credit-usage",
        [ ("breakdown",
           if g = "reasoning" then "reasoning_effort" else g) ] )
  | "credits", _ -> ("usage/credit-usage-events", [])
  | _ -> ("", [])

let route_has_dates endpoint = endpoint <> "usage/credit-usage-events"

(* Availability comes from the API response: 403 and
   404 map to distinct guidance, for usage and turns. *)
let availability_error = function
  | 403 -> Some "Access denied for this report."
  | 404 -> Some "This report endpoint is unavailable. Press R to retry."
  | _ -> None

(* Payload reuse across groupings and model filters:
   one account-scoped response serves all, totals are
   per-model sums, models rank by total descending. *)
let filtered_total groups model =
  List.fold_left
    (fun acc (m, v) -> if model = None || model = Some m then acc +. v else acc)
    0.0 groups

let rank_models groups =
  groups
  |> List.sort (fun (_, a) (_, b) -> compare b a)
  |> List.map fst

(* Legacy payloads fall back to surface for
   attribution-only groupings and report attribution
   unavailable; out-of-range legacy rows do not
   disable attribution from in-range rows. *)
let legacy_fallback ~has_attribution ~grouping =
  (not has_attribution)
  && List.mem grouping [ "feature"; "task_start" ]

let attribution_available rows =
  List.exists (fun (in_range, has) -> in_range && has) rows

let invalid_range days = days = 0 || days = 4_294_967_295

let invalid_range_error = "Invalid analytics date range."

(* Unknown plans expose no credit breakdowns and make
   no request. *)
let credit_groups plan =
  if account_kind_of_plan plan = "unknown" then [] else [ "surface"; "model" ]

(* In-flight account switch and plan-history account
   change during the response retain refresh guidance
   for every status, including errors. *)
let response_identity_ok ~session ~current ~status =
  ignore status;
  identity_matches session current

(* Missing breakdowns remain unavailable (None), not
   zero-filled. *)
let breakdown_or_none present = if present then Some () else None

(* Invalid reports retry without recreating the
   session; invalid cached breakdowns are evicted
   before retry so the second attempt refetches. *)
let retry_without_new_session ~first_valid = not first_valid

let cache_evicted_before_retry ~cached_valid = not cached_valid

(* Closing aborts pending loads; account identity is
   visible while live. *)
let closing_aborts_loads ~pending = pending

(* ---- analytics navigation ---- *)

type nav_key = H | J | K | L | Left | Right | Up | Down | Other_key

(* Vim aliases share arrow behavior in focused and
   dashboard views, for charts, plan, summary scroll
   and chats alike. *)
let alias_of = function
  | H -> Left
  | L -> Right
  | J -> Down
  | K -> Up
  | k -> k

let move_cursor cursor key =
  match alias_of key with
  | Left | Up -> max 0 (cursor - 1)
  | Right | Down -> cursor + 1
  | _ -> cursor

(* Chart navigation: h h l j k from cursor/detail 3
   lands at 2 with detail following. *)
let chart_nav cursor keys =
  List.fold_left move_cursor cursor keys

(* Plan windows keep independent cursors; moving
   collapses expanded details in both windows. *)
let plan_nav (window, cursors) keys =
  let step (w, cs) key =
    match alias_of key with
    | Right -> (1 - w, cs)
    | Left -> (1 - w, cs)
    | Down ->
        (w, List.mapi (fun i c -> if i = w then c + 1 else c) cs)
    | Up ->
        (w, List.mapi (fun i c -> if i = w then max 0 (c - 1) else c) cs)
    | _ -> (w, cs)
  in
  List.fold_left step (window, cursors) keys

let summary_scroll offset keys =
  List.fold_left
    (fun o k ->
      match alias_of k with
      | Down -> o + 1
      | Up -> max 0 (o - 1)
      | _ -> o)
    offset keys

(* Chat navigation: l expands, h collapses, j/k move
   and collapse; l j l k ends at cursor 0, no detail. *)
let chat_nav (cursor, detail) keys =
  List.fold_left
    (fun (c, d) k ->
      match alias_of k with
      | Right -> (c, Some c)
      | Left -> (c, None)
      | Down -> (c + 1, None)
      | Up -> (max 0 (c - 1), None)
      | _ -> (c, d))
    (cursor, detail) keys

(* Configured bindings win: dashboard accept precedes
   report shortcuts, configured vim keys beat aliases,
   removed arrows disable aliases, remapped arrows
   redirect them. *)
let configured_action_wins ~configured ~alias =
  if configured then `Configured else if alias then `Alias else `None

let alias_enabled ~arrow_bound = arrow_bound

let remapped_cursor cursor ~move_up_is_right ~move_down_is_left key =
  match (key, move_up_is_right, move_down_is_left) with
  | H, _, true -> cursor + 1 (* h = left = move_down *)
  | L, true, _ -> max 0 (cursor - 1) (* l = right = move_up *)
  | _ -> move_cursor cursor key

(* Horizontal aliases ignore modifiers and release
   events but accept repeat. *)
let alias_accepted ~modifiers ~kind =
  modifiers = [] && kind <> "release"

(* A configured '?' keeps its action and hides the
   help hint and toggle-help line. *)
let help_hint_visible ~question_configured = not question_configured

(* ---- analytics activity chart ---- *)

(* Duplicate dates sum, negatives clamp to zero,
   out-of-window/invalid dates are ignored, extreme
   totals saturate instead of wrapping. *)
let daily_total buckets =
  List.fold_left
    (fun acc (in_window, v) ->
      if not in_window then acc
      else
        let v = max 0 v in
        if acc > max_int - v then max_int else acc + v)
    0 buckets

(* Bar levels fill from the bottom: empty columns are
   level 0, the maximum column is level 4. *)
let bar_level ~value ~max_value =
  if value <= 0 || max_value <= 0 then 0
  else
    (* Ratio via float: value * 4 overflows at extreme
       saturated totals. *)
    let ratio = float_of_int value /. float_of_int max_value in
    max 1 (min 4 (int_of_float (ratio *. 4.0)))

let token_activity_view = function
  | "" | "day" -> Some "daily"
  | "week" -> Some "weekly"
  | "cumulative" -> Some "cumulative"
  | _ -> None

let chart_caption = function
  | "weekly" -> "Each column = 1 week"
  | "cumulative" -> "Running total"
  | _ -> "Less □ ■ ■ ■ ■ More"

(* Wide terminals keep the graph left-aligned at its
   natural width; u16::MAX width saturates. *)
let graph_width width =
  if width = 65_535 then 65_535 else min width 107

(* ---- analytics chat panel ---- *)

(* Range controls: 'r' is inert on the chats section
   until a range group is selected; visible rows are
   labelled with their exact showing range and no
   range hint renders for fixed-period data. *)
let range_toggle ~section_is_chats ~group_selected =
  if section_is_chats && not group_selected then `Inert else `Toggle

let showing_label ~first ~last ~total =
  Printf.sprintf "Showing %d–%d of %d chats" first last total

(* Breakdown ranks nonzero groups descending, hides
   zero-credit groups behind an explicit toggle, and
   keeps negative (refund) groups visible. *)
let ranked_groups groups =
  groups
  |> List.filter (fun (_, v) -> v <> 0)
  |> List.sort (fun (_, a) (_, b) -> compare b a)
  |> List.map fst

let zero_groups_hidden_label n =
  Printf.sprintf "%d zero-credit group hidden · a show all" n

(* Missing estimates are counted, not hidden. *)
let missing_estimates_label n =
  Printf.sprintf "%d chat estimates unavailable" n

(* Unavailable chats never open invisible details and
   their titles never render; esc still closes. *)
let detail_opens ~available = available

let title_visible ~available = available

let unavailable_label = "Chat usage unavailable"

(* Moving selection collapses details before they
   leave the viewport. *)
let detail_after_move ~moved = if moved then None else Some 0

(* Help and the zero-credit action follow account
   kind and detail state. *)
let zero_credit_action ~business ~detail_open = business && detail_open

let sort_metric_action ~business = not business

(* ---- sidebar file guards ---- *)

(* Linux portal: success and user cancellation do not
   request fallback; failure does; malformed replies
   are unavailable. *)
let portal_outcome = function
  | Some 0 -> Ok ()
  | Some 1 -> Ok () (* user cancelled: no fallback *)
  | Some _ -> Error "Desktop could not open file"
  | None -> Error "unavailable"

(* A guarded descriptor stays bound to the observed
   file: rename/replace/symlink-alias all read as
   changed, sibling edits do not invalidate, moving
   a resolved ancestor does. *)
let guard_still_valid ~same_inode ~ancestor_moved ~sibling_edited =
  ignore sibling_edited;
  same_inode && not ancestor_moved

let changed_error = "File changed. Reopen preview."

(* macOS viewers: system Safari counts, project-local
   app bundles never do. *)
let installed_viewer path =
  let prefix = "/System/" in
  String.length path >= String.length prefix
  && String.sub path 0 (String.length prefix) = prefix

(* Transcript clicks recheck before open/reveal:
   executable bits, symlink aliases and wrong actions
   refuse; reveal uses open -R with a file-reference
   URL and never opens the file. *)
let transcript_open_allowed ~executable ~symlink_alias ~action_matches =
  (not executable) && (not symlink_alias) && action_matches

let reveal_command reference = [ "/usr/bin/open"; "-R"; "--"; reference ]

let canceled_error = "Request canceled"

(* Windows handoff pins documents and parents until
   canceled; the desktop handle excludes writes and
   replacement during dispatch; preview holds parents
   and file until the server read finishes while a
   second reader still opens; oversize and
   reveal-only files reject preview. *)
let pin_blocks ~pinned ~operation =
  pinned && List.mem operation [ "rename_parent"; "write"; "replace" ]

let preview_allowed ~size ~reveal_only =
  (not reveal_only) && size <= 8 lsl 20

let second_reader_allowed ~pinned = pinned (* share-read *)

(* ---- terminal stderr guard ---- *)

(* Stderr is suppressed only while the terminal is
   owned: pause/finish reveal it, resume and caught
   -panic recovery suppress again, and an already
   -redirected stderr is preserved untouched. *)
type stderr_state = Owned | Paused | Finished | Redirected

let stderr_visible = function
  | Owned -> false
  | Paused | Finished | Redirected -> true

let stderr_transition state event =
  match (state, event) with
  | Owned, "pause" -> Paused
  | Paused, "resume" -> Owned
  | (Owned | Paused), "finish" -> Finished
  | Finished, "recover_after_caught_panic" -> Owned
  | Redirected, _ -> Redirected
  | s, _ -> s
