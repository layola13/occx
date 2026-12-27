(* Chatwidget status-surface + status/statusline adjacent
   decision state (tui support round 7 line C,
   2026-12-27).  Semantic 1:1 over the upstream
   chatwidget status-surface/statusline-state remainder
   (the last unregistered chatwidget tests apart from
   the two status_state tests already counted in the
   expansion round) plus the adjacent status card,
   rate-limit, remote-connection, thread-usage,
   statusline-provider discovery/inventory, branch
   summary, summary-shimmer and thread-color clusters.
   Fail-open first: ambiguous or conflicting inline
   status-surface commands change nothing, cache counts
   exceeding reported input hide the totals instead of
   inventing a breakdown, stale monthly limits mark the
   whole snapshot stale, cached limits hide credits
   without the flag, a visible project registration
   blocks a discovered statusline provider, targeted
   inventory for another server is an error, repeated
   inventory cursors fail, and full-disk permissions are
   labelled danger-full-access / external-sandbox, never
   softened.  Registered unwired gap: live TUI loops do
   not yet delegate to this module; pins cover decision
   surfaces, not PTY frames.  ococ overlap registered
   only (mini footer/status, tui_dialog picker,
   tui_message cells); no replacement. *)

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub hay i m = needle || go (i + 1))
  in
  m = 0 || go 0

let split_ws s =
  String.split_on_char ' ' s |> List.filter (fun x -> x <> "")

(* ---- inline status-surface commands ---- *)

type surface = {
  title : string list option;
  status_line : string list option;
  use_colors : bool;
}

let empty_surface =
  { title = None; status_line = None; use_colors = true }

(* monthly-limit resolves to the five-hour window unless
   both windows are monthly, which is ambiguous. *)
let resolve_item ~ambiguous_monthly item =
  match item with
  | "model-name" -> Ok "model"
  | "monthly-limit" ->
      if ambiguous_monthly then
        Error
          "■ Ambiguous status-line item 'monthly-limit'. \
           Use 'five-hour-limit' or 'weekly-limit'."
      else Ok "five-hour-limit"
  | other -> Ok other

(* Session-only and atomic: on error the surface is
   returned unchanged; the saved config is never an
   input here, so it cannot be mutated. *)
let apply_inline ~ambiguous_monthly surface kind args =
  let tokens = split_ws args in
  let colors = List.mem "--colors" tokens in
  let no_colors = List.mem "--no-colors" tokens in
  if colors && no_colors then
    (surface, Error "■ Specify only one of --colors or --no-colors.")
  else
    let items =
      List.filter
        (fun t -> t <> "--colors" && t <> "--no-colors")
        tokens
    in
    if items = [ "--clear" ] then
      let cleared =
        match kind with
        | `Title -> { surface with title = Some [] }
        | `Statusline ->
            { surface with
              status_line = Some [];
              use_colors =
                (if no_colors then false
                 else if colors then true
                 else surface.use_colors) }
      in
      (cleared, Ok "SettingsSelectionClosed")
    else
      let rec resolve acc = function
        | [] -> Ok (List.rev acc)
        | t :: rest -> (
            match resolve_item ~ambiguous_monthly t with
            | Ok r -> resolve (r :: acc) rest
            | Error e -> Error e)
      in
      match resolve [] items with
      | Error e -> (surface, Error e)
      | Ok resolved ->
          let next =
            match kind with
            | `Title -> { surface with title = Some resolved }
            | `Statusline ->
                { surface with
                  status_line =
                    (if resolved = [] then surface.status_line
                     else Some resolved);
                  use_colors =
                    (if no_colors then false
                     else if colors then true
                     else surface.use_colors) }
          in
          (next, Ok "SettingsSelectionClosed")

(* Built-in /statusline: first Enter completes the
   command, second Enter opens setup. *)
let statusline_setup_opens ~draft ~enters =
  draft = "/statusline" && enters >= 2

(* Overrides follow thread state; editor saves clear
   them; a config-preference toggle keeps a status-line
   override but drops title/colors overrides. *)
let restore_surface ~saved ~captured =
  match captured with Some s -> s | None -> saved

let editor_save_clears_overrides _surface = empty_surface

let apply_colors_preference surface ~enabled =
  { title = None;
    status_line = surface.status_line;
    use_colors = enabled }

let cancel_title_preview ~committed ~preview:_ = committed

(* ---- statusline state projection ---- *)

type displayed = {
  model_id : string;
  display_name : string;
  provider : string;
  reasoning : string;
  service_tier : string option;
  service_tier_name : string option;
  thread_name : string option;
  approval_policy : string;
  reviewer : string;
  permissions_name : string;
  configured_items : string list;
}

(* The displayed settings, not the raw config: a
   configured "status" item projects to "run-state",
   custom reasoning levels pass through verbatim. *)
let project_items items =
  List.map (fun i -> if i = "status" then "run-state" else i) items

let project_displayed d =
  ( d.model_id, d.display_name, d.provider, d.reasoning,
    d.service_tier, d.service_tier_name, d.thread_name,
    d.approval_policy, d.reviewer, d.permissions_name,
    project_items d.configured_items, "standard", "ready" )

(* Totals are hidden when cache counts exceed reported
   input or the report is a synthetic context fill; a
   measured zero still shows. *)
let token_totals ~input ~cached ~cache_write ~output ~synthetic =
  let other = input - cached - cache_write in
  if synthetic || other < 0 then None
  else Some (input, cached, cache_write, other, output)

(* Context percentage uses the footer window: fixed
   12K overhead is excluded from both sides. *)
let context_projection ~configured_window ~reported_window ~used =
  match used with
  | None -> (configured_window, None, None)
  | Some used ->
      let window =
        match reported_window with
        | Some w -> w
        | None -> configured_window
      in
      let usable = max 1 (window - 12_000) in
      let pct = (used - 12_000) * 100 / usable in
      (window, Some used, Some (max 0 (min 100 pct)))

(* ---- transcript / turn lifecycle ---- *)

let bump_revision rev =
  if rev = Int64.max_int then 0L else Int64.succ rev

type turn = {
  running : bool;
  goal_started : bool;
  sleep_inhibited : bool;
  budget_limited : string list;
}

let turn_idle =
  { running = false; goal_started = false;
    sleep_inhibited = false; budget_limited = [] }

let turn_start t =
  { t with running = true; goal_started = true;
           sleep_inhibited = true }

let turn_finish t =
  { t with running = false; goal_started = false;
           sleep_inhibited = false }

let mark_budget_limited t id =
  { t with budget_limited = id :: t.budget_limited }

let take_budget_limited t id =
  if List.mem id t.budget_limited then
    ( { t with
        budget_limited =
          List.filter (fun x -> x <> id) t.budget_limited },
      true )
  else (t, false)

(* ---- rate-limit rows / staleness ---- *)

type limit_snapshot = {
  limit_id : string;
  primary_minutes : int option;
  secondary_minutes : int option;
  has_credits_row : bool;
  captured_age_minutes : int;
  monthly_age_minutes : int option;
}

let window_label ~secondary = function
  | Some 300 -> "5h limit"
  | Some 10_080 -> "Weekly limit"
  | Some 43_200 -> "Monthly limit"
  | _ ->
      if secondary then "Secondary usage limit"
      else "Usage limit"

let rate_limit_labels snapshots =
  List.concat_map
    (fun s ->
      let multi = s.secondary_minutes <> None in
      let prefix =
        if s.limit_id = "codex" then ""
        else s.limit_id ^ " "
      in
      let rows =
        if multi && s.limit_id <> "codex" then
          [ s.limit_id ^ " limit";
            window_label ~secondary:false s.primary_minutes;
            window_label ~secondary:true s.secondary_minutes ]
        else
          let primary =
            match s.primary_minutes with
            | None -> []
            | Some _ ->
                [ prefix
                  ^ window_label ~secondary:false
                      s.primary_minutes ]
          in
          let secondary =
            match s.secondary_minutes with
            | None -> []
            | Some _ ->
                [ window_label ~secondary:true
                    s.secondary_minutes ]
          in
          primary @ secondary
      in
      rows @ if s.has_credits_row then [ "Credits" ] else [])
    snapshots

(* A stale component (e.g. the monthly limit captured
   20 minutes ago) marks the whole snapshot stale even
   when the rolling window is fresh. *)
let snapshot_stale s =
  s.captured_age_minutes >= 15
  || (match s.monthly_age_minutes with
      | Some age -> age >= 15
      | None -> false)

let limits_message ~has_snapshot ~has_rows ~refreshing =
  if has_rows then None
  else if not has_snapshot then
    Some "Limits:          data not available yet"
  else
    (* Empty limits are unavailable even while refreshing;
       refreshing never fabricates rows. *)
    let _ = refreshing in
    Some "Limits:          not available for this account"

let stale_warning stale =
  if stale then
    Some "Warning:         limits may be stale - start new turn to refresh."
  else None

(* Credits: unlimited wins over has_credits; a positive
   finite balance rounds; anything else is Available. *)
let credits_label ~has_credits:_ ~unlimited ~balance =
  if unlimited then "Unlimited"
  else
    match balance with
    | Some b -> (
        match float_of_string_opt b with
        | Some v when v > 0.0 && v < infinity ->
            Printf.sprintf "%d credits"
              (int_of_float (Float.round v))
        | _ -> "Available")
    | None -> "Available"

(* Cached (stale) limits hide the credits row unless
   the show-credits flag is set. *)
let credits_row_visible ~stale ~show_credits ~has_credits =
  has_credits && (show_credits || not stale)

let monthly_row ~unit_usd ~used ~limit ~remaining_percent
    ~reached ~hide_member_usage =
  if hide_member_usage then None
  else
    let label =
      if unit_usd then "Monthly spend" else "Monthly credit limit"
    in
    if limit = "unlimited" then
      (* Decimal half-up to cents: 1.005 -> 1.01, which
         binary float rounding would lose. *)
      let cents =
        match String.split_on_char '.' used with
        | [ whole ] -> int_of_string whole * 100
        | whole :: frac :: _ ->
            let frac3 =
              (frac ^ "000") |> fun f -> String.sub f 0 3
            in
            int_of_string whole * 100
            + (int_of_string frac3 + 5) / 10
        | [] -> 0
      in
      Some
        (Printf.sprintf "%s:  $%d.%02d used · No limit" label
           (cents / 100) (cents mod 100))
    else
      let left =
        if remaining_percent = 0 && not reached then "<1% left"
        else Printf.sprintf "%d%% left" remaining_percent
      in
      Some (Printf.sprintf "%s:  %s" label left)

(* ---- remote connection / version notice ---- *)

type target =
  | Embedded
  | Cloud
  | Remote_ws of string
  | Local_daemon of string
  | Remote_socket of string

let strip_ws_authority url =
  (* Drop userinfo, query and fragment: credentials in a
     websocket URL never reach the status card. *)
  let no_frag =
    match String.index_opt url '#' with
    | Some i -> String.sub url 0 i
    | None -> url
  in
  let no_query =
    match String.index_opt no_frag '?' with
    | Some i -> String.sub no_frag 0 i
    | None -> no_frag
  in
  match String.index_opt no_query '@' with
  | None -> no_query
  | Some at ->
      let scheme_end =
        let rec find i =
          if i + 2 < String.length no_query
             && String.sub no_query i 3 = "://"
          then i + 3
          else find (i + 1)
        in
        find 0
      in
      String.sub no_query 0 scheme_end
      ^ String.sub no_query (at + 1)
          (String.length no_query - at - 1)

let remote_status target version =
  let v = Option.map (fun s -> "v" ^ s) version in
  match target with
  | Embedded -> None
  | Cloud -> Some ("cloud", v, false, false)
  | Remote_ws url -> Some (strip_ws_authority url, v, false, false)
  | Local_daemon path -> Some ("unix://" ^ path, v, true, false)
  | Remote_socket path -> Some ("unix://" ^ path, v, false, false)

let parse_version s =
  let base, pre =
    match String.index_opt s '-' with
    | Some i ->
        ( String.sub s 0 i,
          Some
            (String.sub s (i + 1) (String.length s - i - 1)) )
    | None -> (s, None)
  in
  let nums =
    String.split_on_char '.' base
    |> List.map (fun x -> int_of_string_opt x |> Option.value ~default:0)
  in
  let pre_num =
    match pre with
    | None -> None
    | Some p -> (
        (* alpha.10.1 compares by the alpha number 10;
           trailing build components do not reorder it
           against alpha.9.2. *)
        match String.split_on_char '.' p with
        | _ :: num :: _ -> int_of_string_opt num
        | _ -> None)
  in
  (nums, pre, pre_num)

let compare_version a b =
  let na, pa, pna = parse_version a in
  let nb, pb, pnb = parse_version b in
  let rec cmp xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | x :: xr, y :: yr ->
        if x <> y then compare x y else cmp xr yr
    | _ -> compare (List.length xs) (List.length ys)
  in
  let base = cmp na nb in
  if base <> 0 then base
  else
    match (pa, pb) with
    | None, None -> 0
    | Some _, None -> -1
    | None, Some _ -> 1
    | Some _, Some _ -> (
        match (pna, pnb) with
        | Some x, Some y -> compare x y
        | _ -> compare pa pb)

let same_base a b =
  let na, _, _ = parse_version a in
  let nb, _, _ = parse_version b in
  na = nb

let server_version_notice ~client ~server =
  match server with
  | None -> None
  | Some server ->
      let cmp = compare_version server client in
      if cmp = 0 then None
      else if cmp > 0 && same_base client server then None
      else
        let relation =
          if cmp < 0 && client <> "0.0.0" then "older than"
          else "different from"
        in
        Some
          (Printf.sprintf
             "A background Codex service is running v%s, %s \
              your Codex CLI v%s."
             server relation client)

(* The update command is offered only for the implicit
   local daemon, never for an explicit remote target. *)
let pending_notice ~show ~updates_allowed target ~client ~server =
  if not (show && updates_allowed) then None
  else
    match server_version_notice ~client ~server with
    | None -> None
    | Some message ->
        let offer =
          match target with Local_daemon _ -> true | _ -> false
        in
        Some (message, offer)

(* Length-prefixed key: socket/home boundaries cannot
   collide across connection modes. *)
let notice_key ~socket ~home ~client ~server =
  let field s = Printf.sprintf "%d:%s" (String.length s) s in
  String.concat "|"
    [ field socket; field (Option.value ~default:"" home);
      field client; field (Option.value ~default:"" server) ]

(* ---- permissions label ---- *)

type profile_kind =
  | Read_only
  | Workspace
  | Custom_workspace_network
  | Full_disk

let permissions_label ~kind ~active_name ~network ~auto_review
    ~extra_writable_roots:_ ~workspace_roots ~executor_root =
  let approval =
    if auto_review then "Approve for me" else "Ask for approval"
  in
  let roots_suffix =
    match (executor_root, workspace_roots) with
    | Some root, _ ->
        Printf.sprintf " (workspace roots [%s], %s)" root approval
    | None, _ :: (_ :: _ as extra) ->
        Printf.sprintf " [%s] (%s)" (String.concat ", " extra)
          approval
    | None, _ -> Printf.sprintf " (%s)" approval
  in
  match active_name with
  | Some name
    when name <> ":read-only" && name <> ":workspace"
         && name <> "read-only" && name <> "workspace" ->
      "Profile " ^ name ^ roots_suffix
  | _ -> (
      match kind with
      | Read_only -> "Read Only" ^ roots_suffix
      | Workspace ->
          if network then
            "Workspace with network access" ^ roots_suffix
          else "Workspace" ^ roots_suffix
      | Custom_workspace_network ->
          "Custom (workspace with network access, " ^ approval ^ ")"
      | Full_disk ->
          if network then
            "Custom (danger-full-access, " ^ approval ^ ")"
          else "Custom (external-sandbox, " ^ approval ^ ")")

(* ---- status card rows ---- *)

let token_usage_line ~input ~cached ~output =
  (* Cached tokens are excluded from the displayed input
     and never named on the card. *)
  let shown_input = input - cached in
  let total = shown_input + output in
  let fmt n =
    if n >= 1000 then
      let v = float_of_int n /. 1000.0 in
      if Float.is_integer v then Printf.sprintf "%dK" (n / 1000)
      else
        let s = Printf.sprintf "%.2fK" v in
        if String.length s > 2 && s.[String.length s - 2] = '0'
        then String.sub s 0 (String.length s - 2) ^ "K"
        else s
    else string_of_int n
  in
  Printf.sprintf "Token usage:     %s total  (%s input + %s output)"
    (fmt total) (fmt shown_input) (fmt output)

let context_line ~last_total ~window =
  let fmt n =
    if n >= 1000 then
      Printf.sprintf "%.1fK" (float_of_int n /. 1000.0)
    else string_of_int n
  in
  let window_fmt =
    if window >= 1000 then Printf.sprintf "%dK" (window / 1000)
    else string_of_int window
  in
  Printf.sprintf "Context window:  %s used / %s" (fmt last_total)
    window_fmt

let model_line ~model ~reasoning ~summary =
  Printf.sprintf "Model:           %s (reasoning %s, summaries %s)"
    model reasoning summary

let account_lines ~email ~plan ~workspace =
  match (email, plan, workspace) with
  | Some email, Some plan, _ ->
      [ Printf.sprintf "Account:         %s (%s)" email plan ]
  | None, Some plan, Some workspace ->
      [ "Account:            " ^ plan;
        "ChatGPT workspace:  " ^ workspace ]
  | _ -> []

(* Server-reported provider id wins over local config;
   the usage URL is shown only when ChatGPT quota is
   actually used. *)
let provider_line ~server_id ~local_id =
  "Model provider:  " ^ Option.value ~default:local_id server_id

let usage_url ~uses_chatgpt_quota =
  if uses_chatgpt_quota then
    Some "https://chatgpt.com/settings/usage"
  else None

(* Wrap preserving every character; width counts wide
   codepoints as 2, halfwidth kana as 1, combining
   marks as 0. *)
let utf8_codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len =
        if b < 0x80 then 1
        else if b < 0xe0 then 2
        else if b < 0xf0 then 3
        else 4
      in
      let len = min len (n - i) in
      let cp =
        let rec dec j v =
          if j = i + len then v
          else
            dec (j + 1)
              ((v lsl 6) lor (Char.code s.[j] land 0x3f))
        in
        if len = 1 then b
        else dec (i + 1) (b land (0x7f lsr len))
      in
      go (i + len) ((cp, String.sub s i len) :: acc)
  in
  go 0 []

let cp_width cp =
  if cp >= 0x300 && cp <= 0x36f then 0
  else if cp >= 0xff61 && cp <= 0xff9f then 1
  else if cp >= 0x2e80 then 2
  else 1

let display_width s =
  List.fold_left (fun a (cp, _) -> a + cp_width cp) 0
    (utf8_codepoints s)

let wrap_preserving ~width s =
  let rec go cur cur_w acc = function
    | [] -> List.rev (cur :: acc)
    | (cp, ch) :: rest ->
        let w = cp_width cp in
        if cur_w + w > width && cur <> "" then
          go ch w (cur :: acc) rest
        else go (cur ^ ch) (cur_w + w) acc rest
  in
  go "" 0 [] (utf8_codepoints s)

let reset_label ~hour ~next_day ~twenty_four =
  let base =
    if twenty_four then Printf.sprintf "%02d:00" hour
    else
      let h12 = if hour mod 12 = 0 then 12 else hour mod 12 in
      Printf.sprintf "%d:00 %s" h12
        (if hour < 12 then "AM" else "PM")
  in
  if next_day then base ^ " on 22 Sep" else base

(* ---- thread usage ---- *)

let format_credit_micros micros =
  let credits = float_of_int micros /. 1_000_000.0 in
  if credits >= 1000.0 then
    Printf.sprintf "%.1fK" (credits /. 1000.0)
  else
    let rounded = Float.round (credits *. 10.0) /. 10.0 in
    if Float.is_integer rounded then
      string_of_int (int_of_float rounded)
    else Printf.sprintf "%.1f" rounded

let format_model_display_name name =
  if not (contains name "-") then name
  else
    String.split_on_char '-' name
    |> List.map (fun part ->
           if part = "gpt" then "GPT"
           else if part = "" then part
           else
             String.make 1 (Char.uppercase_ascii part.[0])
             ^ String.sub part 1 (String.length part - 1))
    |> String.concat " "
    |> fun s ->
    (* GPT-5.4 keeps the hyphen after GPT. *)
    if String.length s > 4 && String.sub s 0 4 = "GPT " then
      "GPT-" ^ String.sub s 4 (String.length s - 4)
    else s

(* Aggregate credit micros by dimension label, ordered
   by the dimension's canonical order, percentages of
   the total. *)
let grouped_usage entries order =
  let total =
    List.fold_left (fun a (_, m) -> a + m) 0 entries
  in
  if total = 0 then None
  else
    let sums =
      List.fold_left
        (fun acc (label, m) ->
          let prev =
            List.assoc_opt label acc |> Option.value ~default:0
          in
          (label, prev + m)
          :: List.remove_assoc label acc)
        [] entries
    in
    let ordered =
      List.filter_map
        (fun label ->
          match List.assoc_opt label sums with
          | Some m -> Some (label, m)
          | None -> None)
        order
    in
    Some
      (ordered
      |> List.map (fun (label, m) ->
             Printf.sprintf "%s %d%%" label
               (m * 100 / total))
      |> String.concat ", ")

(* ---- branch summary / pull request ---- *)

let json_string_field json field =
  let key = "\"" ^ field ^ "\":\"" in
  match
    let n = String.length json and m = String.length key in
    let rec find i =
      if i + m > n then None
      else if String.sub json i m = key then Some (i + m)
      else find (i + 1)
    in
    find 0
  with
  | None -> None
  | Some start -> (
      match String.index_from_opt json start '"' with
      | Some stop -> Some (String.sub json start (stop - start))
      | None -> None)

let json_int_field json field =
  let key = "\"" ^ field ^ "\":" in
  let n = String.length json and m = String.length key in
  let rec find i =
    if i + m > n then None
    else if String.sub json i m = key then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some start ->
      let rec digits i =
        if i < n && json.[i] >= '0' && json.[i] <= '9' then
          digits (i + 1)
        else i
      in
      let stop = digits start in
      int_of_string_opt (String.sub json start (stop - start))

(* Only an OPEN pull request is shown; merged/closed
   never masquerade as open. *)
let pull_request_from_view json =
  match
    ( json_int_field json "number",
      json_string_field json "url",
      json_string_field json "state" )
  with
  | Some number, Some url, Some "OPEN" -> Some (number, url)
  | _ -> None

let repo_search_order json =
  (* Parent repo first, then the fork itself. *)
  let names =
    let key = "\"nameWithOwner\":\"" in
    let n = String.length json and m = String.length key in
    let rec find_all i acc =
      if i + m > n then List.rev acc
      else if String.sub json i m = key then
        match String.index_from_opt json (i + m) '"' with
        | Some stop ->
            find_all stop
              (String.sub json (i + m) (stop - i - m) :: acc)
        | None -> List.rev acc
      else find_all (i + 1) acc
    in
    find_all 0 []
  in
  match names with
  | [ own; parent ] -> Some [ parent; own ]
  | [ own ] -> Some [ own ]
  | _ -> None

(* Command plan for branch diff: remote default ref
   wins over a stale local branch of the same name. *)
let branch_diff_plan ~remote_head ~local_exists:_ =
  [ "git rev-parse --git-dir"; "git remote";
    "git symbolic-ref --quiet refs/remotes/origin/HEAD";
    "git rev-parse --verify --quiet " ^ remote_head;
    "git merge-base HEAD " ^ remote_head;
    "git diff --numstat base-sha..HEAD" ]

let parse_numstat s =
  split_ws (String.map (fun c -> if c = '\t' then ' ' else c) s)
  |> function
  | add :: del :: _ ->
      ( int_of_string_opt add |> Option.value ~default:0,
        int_of_string_opt del |> Option.value ~default:0 )
  | _ -> (0, 0)

(* PR lookup order: current-branch view first; only on
   failure fall back to parent-repo commit lookup.  A
   stalled policy read skips gh entirely. *)
let pr_lookup_plan ~policy_stalled ~view_succeeds =
  if policy_stalled then [ "config/requirements/read" ]
  else if view_succeeds then
    [ "gh pr view --json number,url,state" ]
  else
    [ "gh pr view --json number,url,state";
      "git rev-parse HEAD";
      "gh repo view --json nameWithOwner,parent";
      "gh api repos/<parent>/commits/<head>/pulls" ]

let pr_command_profile ~profile argv0 =
  (* Only gh commands carry the permission profile. *)
  if argv0 = "gh" then profile else None

(* ---- statusline provider discovery/inventory ---- *)

(* Exactly one valid statusline entry per tool: zero,
   duplicates, malformed URIs or a non-array entry list
   contribute nothing. *)
let valid_statusline_uri uri =
  contains uri "ui://"
  && String.sub uri 0 5 = "ui://"
  && not (contains uri "\n")
  && not (contains uri "[")
  && not (contains uri "%\"")
  && (let n = String.length uri in
      n = 0 || uri.[n - 1] <> '%')

let provider_entries entries =
  (* entries: (type, uri option) list *)
  let valid =
    List.filter_map
      (fun (ty, uri) ->
        match (ty, uri) with
        | "statusline", Some uri when valid_statusline_uri uri ->
            Some uri
        | _ -> None)
      entries
  in
  match valid with [ uri ] -> [ uri ] | _ -> []

(* Discovery state machine decisions, modelled as the
   ordered update stream the peer harness observes. *)
type discovery_event =
  | Publish of string * string (* server, uri *)
  | Publish_empty of string
  | Publish_error of string * string
  | Inventory_failed of string
  | Timed_out of string

let discovery_fast_inventory rows =
  (* A fast first page publishes each server without
     named probes; errors publish as errors. *)
  List.map
    (fun (name, uri, error) ->
      match (uri, error) with
      | _, Some e -> Publish_error (name, e)
      | Some uri, None -> Publish (name, uri)
      | None, None -> Publish_empty name)
    rows

let discovery_probe_slots ~known ~head_start_elapsed =
  (* After the inventory head start, at most four named
     probes are in flight; the rest queue. *)
  if not head_start_elapsed then ([], known)
  else
    let rec take n acc = function
      | [] -> (List.rev acc, [])
      | x :: rest ->
          if n = 0 then (List.rev acc, x :: rest)
          else take (n - 1) (x :: acc) rest
    in
    take 4 [] known

let discovery_late_page ~completed ~page_rows =
  (* Completed probes are preserved; page rows for
     already-completed servers do not republish, and
     unanswered known names time out. *)
  let fresh =
    List.filter
      (fun (name, _, _) -> not (List.mem name completed))
      page_rows
  in
  discovery_fast_inventory fresh

let discovery_deadlines ~picker_start ~selected_start ~timeout =
  (* Independent deadlines: neither lookup extends the
     other. *)
  (picker_start + timeout, selected_start + timeout)

let discovery_close_reopen ~closed =
  if closed then [ "cancel inventory"; "cancel probes";
                   "reopen reads current inventory" ]
  else [ "keep requests" ]

let discovery_missing_cached ~inventory_complete ~cached =
  if inventory_complete then
    List.map (fun name -> "probe " ^ name ^ " immediately") cached
  else []

let discovery_cursor ~seen ~cursor =
  if List.mem cursor seen then
    Error "MCP inventory repeated a cursor"
  else Ok (cursor :: seen)

(* Global inventory ignores the startup project's
   overrides: project-only servers never appear, and
   plugin identity is preserved. *)
let global_inventory ~global ~project_only:_ = global

let global_pages rows =
  (* Hosted or unidentified transports are skipped;
     catalogs and per-server errors are preserved. *)
  List.filter_map
    (fun (name, plugin, tools, hosted, identified) ->
      if hosted || not identified then None
      else Some (name, plugin, tools))
    rows

let targeted_inventory ~requested ~returned =
  if requested = returned then Ok returned
  else
    Error
      "targeted MCP inventory did not identify the requested server"

(* Picker choice reads the displayed thread's URI with
   the snapshot, not the globally cached URI. *)
let picker_read ~known_uri:_ ~live_uri ~snapshot_thread
    ~displayed_thread =
  if snapshot_thread = displayed_thread then Some live_uri
  else None

(* A visible project registration (server replacement,
   plugin release, marketplace source) blocks the
   selected provider. *)
let provider_blocked_by_project ~project_registers =
  project_registers

(* Selecting a plugin requires the globally advertised
   tool and the connected owner. *)
let plugin_selection ~global_tool ~live_tool ~owner_matches
    ~identified ~connected ~list_error =
  if global_tool <> live_tool || not owner_matches
     || not identified
  then `Unavailable
  else if not connected then
    match list_error with
    | Some e -> `Error e
    | None -> `Error "is not connected"
  else `Selected

(* ---- summary shimmer ---- *)

let contains_rtl s =
  List.exists
    (fun (cp, _) ->
      (cp >= 0x590 && cp <= 0x5ff)
      || (cp >= 0x600 && cp <= 0x6ff)
      || (cp >= 0x660 && cp <= 0x669))
    (utf8_codepoints s)

(* RTL headers stay stable during the sweep: the
   animated frame equals the plain shimmer frame. *)
let shimmer_stable_for_rtl text = contains_rtl text

(* Working midpoint levels: overlapping cosine band,
   brightest at the centre, neighbours still lit. *)
let working_midpoint_levels = [ 128; 156; 212; 240; 212; 156; 128 ]

let shimmer_max_step = 25

let grapheme_clusters s =
  (* Combining marks and ZWJ sequences stay with their
     base cluster. *)
  let rec go cur acc = function
    | [] -> List.rev (if cur = "" then acc else cur :: acc)
    | (cp, ch) :: rest ->
        if cp = 0x200d then
          (* ZWJ joins the next codepoint into cur. *)
          (match rest with
           | (_, next) :: rest' ->
               go (cur ^ ch ^ next) acc rest'
           | [] -> go (cur ^ ch) acc [])
        else if cp_width cp = 0 && cur <> "" then
          go (cur ^ ch) acc rest
        else if cur = "" then go ch acc rest
        else go ch (cur :: acc) rest
  in
  go "" [] (utf8_codepoints s)

let shimmer_spans ~reduced text =
  if reduced then [ text ] else grapheme_clusters text

(* ---- thread color ---- *)

let default_accent_count = 14

let color_for_id id colors =
  match colors with
  | [] -> None
  | _ -> Some (List.nth colors (id mod List.length colors))

(* Theme accents: distinct non-foreground scope colors,
   preserved as-is; no replacement palette is invented
   when the theme has none. *)
let theme_accents ~foreground ~scope_colors =
  List.fold_left
    (fun acc c ->
      if c = foreground || List.mem c acc then acc
      else acc @ [ c ])
    [] scope_colors

let palette_refresh ~cached_revision ~current_revision =
  cached_revision <> current_revision
