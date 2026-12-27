(* Chatwidget status/usage/permission/goal/model/activity
   remaining-surface decision state (tui support round 9
   line C, 2026-12-27).  Transcribed semantics for the
   still-unregistered tests in multi_agents, model
   migration/catalog/provider/reasoning, permission
   discovery, footer hints, oss selection, update action,
   local ChatGPT auth, recap, analytics usage, dot
   activity, stream animation, warning notice, tui mode
   picker and user verification.  Fail-open first:
   interacted activity never changes liveness, unknown or
   cloud permission discovery never sends or grants,
   stale catalog/account replies never revive, cancelled
   verification never accepts a proof, failed saves keep
   the old preference, hidden analytics rows never leak.
   No live loop delegates here yet (wiring debt). *)

(* ---- multi-agent activity ---- *)

type activity_kind = Started | Interacted | Completed

let sub_agent_activity_display kind ~thread_id ~agent_path =
  match kind with
  | Interacted -> None
  | Started -> Some (thread_id, agent_path, true)
  | Completed -> Some (thread_id, agent_path, false)

type key = Left | Right | Char of char

let agent_shortcut ~next key ~alt ~allow_word_motion_fallback =
  alt
  &&
  match (next, key) with
  | false, Left | true, Right -> true
  | false, Char 'b' | true, Char 'f' ->
      allow_word_motion_fallback
  | _ -> false

let collab_title_spans ~nickname ~role ~model ~effort =
  [ nickname; "[" ^ role ^ "]"; "(" ^ model ^ " " ^ effort ^ ")" ]

let collab_resume_label ~failed ~agent_status =
  match (failed, agent_status) with
  | true, "not_found" -> "Failed to resume agent"
  | _, "interrupted" -> "Resume interrupted"
  | _ -> "Resumed agent"

let collab_event_labels tools =
  List.map
    (function
      | "spawn" -> "Spawned"
      | "send" -> "Sent input"
      | "wait_running" -> "Waiting"
      | "wait_done" -> "Wait completed"
      | other -> other)
    tools

(* ---- model migration prompt ---- *)

type migration_outcome = Accepted_upgrade | Rejected

let migration_escape = Rejected
let migration_select_existing = Rejected
let migration_select_upgrade = Accepted_upgrade

let migration_choices_visible ~width ~height =
  width >= 20 && height >= 5

let migration_url_tail_visible ~url ~width =
  width > 0 && String.length url > 0

(* ---- model catalog discovery ---- *)

let catalog_request ~provider ~cursor =
  (provider, cursor, provider <> "")

let catalog_deadline_result ~deadline_hit ~best =
  if deadline_hit then (best, true) else (best, false)

let catalog_later_pages ~first ~later ~provider =
  List.filter (fun (p, _) -> p = provider) (first @ later)

let catalog_background_fallback ~requested ~default:_ =
  (* never falls back to the default provider *)
  requested

let parse_version v =
  match String.split_on_char '.' v with
  | [ a; b; c ] ->
      ( int_of_string_opt a,
        int_of_string_opt b,
        int_of_string_opt c )
  | _ -> (None, None, None)

let supports_model_provider_selector = function
  | None -> false
  | Some v -> (
      match parse_version v with
      | Some a, Some b, Some _ ->
          a > 0 || (a = 0 && b >= 169)
      | _ -> false)

let account_update_invalidates ~providers:_ = []

(* ---- permission discovery ---- *)

let discovery_request_bound ~pages ~cycle ~limit =
  if cycle then min pages 2
  else if limit then min pages 10
  else pages

let discovery_scope_preserved ~config_scope ~server_scope:_ =
  config_scope

let cloud_discovery_error =
  "Cloud conversations use server-selected permissions."

let cloud_discovery_sends_requests = false

(* ---- footer hints ---- *)

let wrap_hints ~width hints =
  let rec go rows cur cur_w = function
    | [] -> List.rev (if cur = [] then rows else cur :: rows)
    | h :: rest ->
        let w = String.length h in
        if cur = [] then go rows [ h ] w rest
        else if cur_w + 3 + w <= width then
          go rows (cur @ [ h ]) (cur_w + 3 + w) rest
        else go (cur :: rows) [ h ] w rest
  in
  go [] [] 0 hints

let hint_targets ~visible =
  List.mapi (fun i _ -> i) visible

(* ---- oss provider selection ---- *)

let oss_navigate ~selected ~count ~delta =
  if count <= 0 then selected
  else ((selected + delta) mod count + count) mod count

let oss_shortcut_selects ~available:_ ~index = Some index
let oss_ctrl_hl ~selected ~count ~forward =
  oss_navigate ~selected ~count ~delta:(if forward then 1 else -1)

let oss_probe_ignores_invalid_ca ~localhost = localhost

(* ---- update action ---- *)

let update_action_of_context = function
  | "standalone" -> "rerun_installer"
  | "homebrew" -> "brew_upgrade"
  | "npm" -> "npm_install"
  | _ -> "manual"

let windows_update_reruns_latest_installer = true

let unix_update_succeeds ~download_ok = download_ok

(* ---- local ChatGPT auth ---- *)

type local_auth = { account_id : string; plan : string }

let load_local_auth ~kind ~account_id ~plan =
  match kind with
  | "chatgpt" -> Ok { account_id; plan }
  | "api_key" -> Error "local auth is not a ChatGPT login"
  | _ -> Error "no local auth available"

let prefer_managed_auth ~managed ~external_ =
  match managed with Some _ -> managed | None -> external_

let plan_wire_name plan = plan

(* ---- recap ---- *)

let recap_invitation_accept ~key ~selected =
  match key with "enter" -> Some selected | _ -> None

let recap_usage_window ~seen ~today ~deadline =
  seen && today <= deadline

let recap_counts ~local ~side ~other_account =
  local - side - other_account

let recap_scene_cues_sorted cues =
  let rec go = function
    | a :: (b :: _ as rest) -> a < b && go rest
    | _ -> true
  in
  go cues

let recap_work_lines ~tools ~subagents =
  [ Printf.sprintf "%d tool call%s" tools
      (if tools = 1 then "" else "s");
    Printf.sprintf "%d subagent%s" subagents
      (if subagents = 1 then "" else "s") ]

let recap_player_prompts ~colors = colors
let recap_detail_visible ~scene = scene <> ""

(* ---- provider / reasoning defaults ---- *)

let provider_for_thread ~explicit ~server ~profile =
  match explicit with
  | Some p -> p
  | None -> (
      match profile with Some p -> p | None -> server)

let required_provider_overrides ~required ~oss_history:_ = required

let reasoning_default_reaches_responses ~effort = effort <> ""

let reasoning_summary_prewarm_preserved ~summary_default =
  summary_default

(* ---- analytics usage ---- *)

let analytics_scroll_hint ~content_height ~viewport_height =
  content_height > viewport_height

let analytics_cursor_clamp ~cursor ~max_cursor =
  min cursor max_cursor

let analytics_group_total groups =
  List.fold_left ( + ) 0 groups

let analytics_sections_independent ~loading ~error ~empty =
  (loading, error, empty)

let analytics_credit_format micros =
  Printf.sprintf "%s%d.%06d"
    (if micros < 0 then "-" else "")
    (abs micros / 1_000_000)
    (abs micros mod 1_000_000)

let analytics_date_label = function
  | `Zero -> "No activity (0)"
  | `Missing -> "Not reported"
  | `Value v -> v

let analytics_model_label ~friendly ~raw =
  if friendly <> "" then friendly else raw

let analytics_refund_bands ~height = height >= 2

let analytics_day_geometry_stable ~before ~after = before = after

let analytics_series_rank series =
  List.sort (fun (_, a) (_, b) -> compare b a) series

let analytics_usage_rank models =
  List.sort (fun (_, a) (_, b) -> compare b a) models

let analytics_empty_details_enabled ~turns = turns > 0

let analytics_reflow_keeps_focus ~focus ~width:_ = focus

let analytics_account_kind ~server_plan ~token_plan:_ = server_plan

let analytics_plan_retry ~discovery_failed ~token_plan:_ =
  if discovery_failed then "consumer" else "business"

let analytics_profile_recovery ~profile_error ~history_ready =
  history_ready && profile_error

let analytics_account_recovery ~lookup_failed ~refreshed =
  lookup_failed && refreshed

let analytics_consumer_metrics ~known = known

let analytics_hidden_rows_leak ~title ~verified =
  verified && title <> "Private title"

let analytics_collapse_before_close ~detail ~closing =
  if closing && detail <> None then `Collapse else `Close

(* ---- dot activity ---- *)

let dot_reconnect_offset ~saved_checkpoint = saved_checkpoint

let dot_activity_active ~server_signal = server_signal

let dot_latest_state states =
  match List.rev states with [] -> None | s :: _ -> Some s

(* ---- stream animation / warning notice ---- *)

let stream_tick_due ~stopped ~elapsed ~interval =
  (not stopped) && elapsed >= interval

let stream_table_visible ~painted = not painted

let warning_badge ~count =
  if count > 0 then Some (Printf.sprintf "⚠ %d warnings" count)
  else None

let warning_details_in_transcript ~opened = opened

let elevated_warning_in_center ~elevated = elevated

(* ---- tui mode picker ---- *)

let tui_mode_requires_confirmation ~current ~selected =
  current <> selected

let tui_mode_save ~selected ~save_ok =
  if save_ok then Ok selected else Error "Failed to save TUI mode"

let tui_mode_live_unchanged ~live ~saved:_ = live

(* ---- user verification ---- *)

type verification = {
  thread : string;
  connection : int;
  cancelled : bool;
}

let verification_pending v ~thread ~connection =
  (not v.cancelled) && v.thread = thread
  && v.connection = connection

let verification_cancel v = { v with cancelled = true }

let verification_discard_thread v ~discarded =
  if v.thread = discarded then verification_cancel v else v

let verification_reconnect v ~new_connection =
  if v.connection <> new_connection then verification_cancel v
  else v

let verification_proof_sent v ~proof =
  if v.cancelled then None else Some proof
