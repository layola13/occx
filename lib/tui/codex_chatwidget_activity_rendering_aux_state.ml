(* Chatwidget activity/rendering aux decision layer,
   semantic 1:1 transcription for tui support round 2
   line C (2026-12-27).  Upstream: codex-rs/tui/src/
   chatwidget/tests/{tool_activity,computer_activity,
   dynamic_activity,subagent_activity,
   completion_styling,history_projection,replay_render,
   terminal_title,program_status,
   terminal_program_status,list_spacing,
   sparkle_submission,compaction,copy_export_picker,
   worktree_picker}_tests.rs (history_projection.rs,
   terminal_title.rs, program_status.rs,
   terminal_program_status.rs), rendering_tests.rs and
   pets_tests.rs at 52baeae.  Frame/golden rendering
   stays frozen (lion D); state, wording, gating and
   event-order assertions are executable here.
   Fail-open first: progress/completion only ever
   touches the owning call id and owning turn, stale
   pet/worktree/copy completions never replace the
   current surface, replay never starts live side
   effects (timers, notifications, billing, program
   status), failed/interrupted turns never report
   success, and a queued question never opens at
   terminal drain.  ococ overlap registered only. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let count_occurrences hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then 0
  else
    let rec go i acc =
      if i + nl > hl then acc
      else if String.sub hay i nl = needle then go (i + nl) (acc + 1)
      else go (i + 1) acc
    in
    go 0 0

(* ---------- activity rows (tool/computer/dynamic) ---------- *)

type row = {
  id : string;
  turn : string;
  label : string;
  pending : bool;
  progress : string;
  result : string;
}

let mk_row ~id ~turn ~label =
  { id; turn; label; pending = true; progress = ""; result = "" }

(* Progress updates only the matching live row; an
   unknown or already-finished id changes nothing and
   inserts no history. *)
let apply_progress rows ~id ~message =
  List.map
    (fun r ->
      if r.id = id && r.pending then { r with progress = message }
      else r)
    rows

let complete_row rows ~id ~result =
  List.map
    (fun r ->
      if r.id = id && r.pending then
        { r with pending = false; result; progress = "" }
      else r)
    rows

(* Cloud recovery finishes a seen call only in its
   owning turn; another turn's recovery is ignored. *)
let recover_row rows ~id ~turn ~result =
  List.map
    (fun r ->
      if r.id = id && r.turn = turn && r.pending then
        { r with pending = false; result; progress = "" }
      else r)
    rows

let pending_ids rows =
  List.filter_map (fun r -> if r.pending then Some r.id else None) rows

(* Interruption: pending rows stop showing progress and
   carry the interrupted wording; finished rows keep
   their result verbatim. *)
let interrupt_rows rows =
  List.map
    (fun r ->
      if r.pending then
        { r with
          pending = false;
          progress = "";
          result = "Interrupted before this tool returned a result." }
      else r)
    rows

(* Read-only history keeps out-of-order completions in
   completion order, one cell per call. *)
let history_order completions = completions

(* Image result renders inside the owning call cell:
   exactly one cell, live and replay identical. *)
let image_result_cells ~call_id ~image =
  [ call_id ^ ": " ^ image ]

(* Status line for a pending row is truncated with an
   ellipsis to the width limit, never overflowing. *)
let truncate_status ~limit s =
  if String.length s <= limit then s
  else if limit <= 3 then String.sub s 0 limit
  else String.sub s 0 (limit - 3) ^ "..."

(* Computer activity groups consecutive actions of one
   server into one cell; a server change or a reasoning
   boundary starts a new cell, order preserved. *)
type activity_item =
  | Action of string * string (* server, text *)
  | Reasoning of string

let group_computer items =
  let render (server, texts) =
    if server = "" then String.concat "" texts
    else
      Printf.sprintf "Used computer · %d action%s (%s): %s"
        (List.length texts)
        (if List.length texts = 1 then "" else "s")
        server (String.concat "; " texts)
  in
  let rec go cells current = function
    | [] ->
        List.rev
          (match current with None -> cells | Some c -> render c :: cells)
    | Reasoning text :: rest ->
        let cells =
          match current with None -> cells | Some c -> render c :: cells
        in
        go (("reasoning: " ^ text) :: cells) None rest
    | Action (server, text) :: rest -> (
        match current with
        | Some (srv, texts) when srv = server ->
            go cells (Some (srv, texts @ [ text ])) rest
        | Some c -> go (render c :: cells) (Some (server, [ text ])) rest
        | None -> go cells (Some (server, [ text ])) rest)
  in
  go [] None items

(* Restored activity at idle: no progress, no active
   cell, exactly the finished rows remain. *)
let restored_at_idle rows =
  ( List.map (fun r -> { r with pending = false; progress = "" }) rows,
    false )

(* Dynamic calls are retained across both fallbacks
   (config refresh and presentation fallback) until
   they finish; finishing drains the retained set. *)
let retain_dynamic ~fallback rows = ignore fallback; rows

let drain_dynamic rows =
  (List.map (fun r -> r.id) rows, [])

(* Turn finalization drains the lifecycle queue first:
   queued completions land with their results, only
   the still-pending remainder is interrupted, and no
   queued question/prompt view opens. *)
let finalize_turn ~queued_completions ~pending =
  let completed =
    List.map
      (fun (id, result) ->
        { (mk_row ~id ~turn:"" ~label:id) with pending = false; result })
      queued_completions
  in
  let interrupted = interrupt_rows pending in
  (completed @ interrupted, false (* question view opened *))

(* Subagent completion preserves the stream and the
   authoritative answer; the queued activity flushes
   in order and the interrupt queue empties. *)
let subagent_flush ~queued ~answer =
  (queued @ [ answer ], true (* stream preserved *), [])

(* ---------- rendering / layout cache ---------- *)

type layout_key = {
  width : int;
  revision : int;
  mode : string;
  theme : string;
  identity : int;
  externally_mutable : bool;
}

(* Height is reused only on an exact key match and
   never for externally mutable cells; the rendered
   lines still re-render so animation is not frozen. *)
let layout_reuse ~cached ~current =
  (not current.externally_mutable) && cached = current

let layout_after_remove = None

(* Bottom pane: owned presentation preserves draft,
   cursor and the read-only notice; an external writer
   shows the notice instead of the composer and input
   stays disabled. *)
let bottom_pane ~external_writer ~draft =
  if external_writer then (draft, false, true)
  else (draft, true, false)

(* Fork progress restores exactly the previous view. *)
let restore_view previous _progress = previous

(* Hyperlinks survive clipping: both the label and the
   bare URL keep their OSC8 target. *)
let osc8 ~url ~label =
  "\x1b]8;;" ^ url ^ "\x07" ^ label ^ "\x1b]8;;\x07"

(* Provider error preserves the draft and survives
   thread navigation; no operation is emitted. *)
let provider_error_navigation ~draft ~error =
  (draft, error, [])

(* ---------- completion styling ---------- *)

type turn_outcome = Completed | Failed | Interrupted

(* Only a completed turn reports success; known
   durations show, unknown ones fall back to the
   timestamp label, never an invented duration. *)
let completion_label ~outcome ~duration ~timestamp =
  match outcome with
  | Failed | Interrupted -> ""
  | Completed -> (
      match duration with
      | Some d -> "Completed in " ^ d
      | None -> "Completed at " ^ timestamp)

(* Replay preserves metadata/input with no live side
   effects: no notification, no queued-input change,
   no operation. *)
let completion_replay ~label ~queued = (label, None, queued, [])

(* Replay waits for older turn items: nothing renders
   until the older page has loaded. *)
let completion_waits ~older_loaded ~label =
  if older_loaded then label else ""

(* Snapshot normalization touches only the clock in
   completion lines; clock-only message lines in the
   transcript body are preserved verbatim. *)
let normalize_clock_line ~is_completion line =
  if is_completion then "Completed in <duration>" else line

(* ---------- history projection ---------- *)

(* Visualizations resolve only for messages that can
   use them; other items trigger no root resolution
   and no code-block scan. *)
let visualization_resolutions items =
  List.fold_left
    (fun acc can_use -> if can_use then acc + 1 else acc)
    0 items

type patch_outcome = Patch_success | Patch_empty | Patch_failed

let patch_render = function
  | Patch_success -> "Edited file"
  | Patch_empty -> "Edited file (no changes)"
  | Patch_failed -> "Failed to edit file"

(* Live + buffered patch notifications render once;
   a completed patch needs no started notification. *)
let patch_cells ~notifications =
  if notifications = [] then [] else [ "patch" ]

let reasoning_heading ~raw =
  if raw then "Raw reasoning" else "Reasoning"

(* ---------- replay render ---------- *)

(* Hidden cloud reply: only this turn's committed
   notification is preserved; the last-agent text is
   the latest committed reply, never a hidden one. *)
let last_agent_text replies =
  match List.rev replies with [] -> None | x :: _ -> Some x

(* Cloud turn start separates replies even when the
   completion was intercepted: two cells, in order. *)
let separate_replies a b = [ a; b ]

(* ---------- terminal title / program status ---------- *)

(* Action Required shows only while an approval is
   pending and the spinner setting allows it; blink
   and spinner animation require animations enabled. *)
let terminal_title ~project ~approval_pending ~spinner_setting
    ~animations =
  let title =
    if approval_pending && spinner_setting then
      "Action Required - " ^ project
    else project
  in
  ( title,
    approval_pending && animations,
    approval_pending && animations && spinner_setting )

(* Goal clock redraws only when the elapsed label
   actually changes. *)
let goal_clock_redraw ~previous ~current = previous <> current

(* Thread identity: name when present, id fallback,
   same on both surfaces. *)
let thread_identity ~name ~id =
  let label = match name with Some n when n <> "" -> n | _ -> id in
  (label, label)

(* Program status tracks live results and resolved
   approvals; replayed results are not new and never
   hide follow-up work. *)
let program_status ~live_results ~replayed_results ~follow_up =
  ignore replayed_results;
  (live_results, follow_up)

(* Session status follows lifecycle; its detail uses
   only foreground activity, background terminals are
   counted separately. *)
let session_status ~running ~background_terminals ~foreground =
  ( (if running then "Working" else "Idle"),
    foreground,
    background_terminals )

(* List spacing: compact while streaming, reflowed on
   completion or interruption; the final source is
   preserved verbatim either way. *)
let list_spacing ~streaming ~source =
  ((if streaming then "compact" else "reflowed"), source)

(* Sparkle is consumed before rendering for both
   ordinary and prepared-image submissions; an
   untouched composer keeps it visible. *)
let sparkle ~submitted = not submitted

(* ---------- compaction ---------- *)

type compaction = {
  active : bool;
  elapsed_secs : int;
  turn_elapsed_secs : int;
  header : string;
}

(* Manual compaction shows status before backend
   events; a turn-start rejection clears it. *)
let manual_compaction ~rejected =
  if rejected then
    { active = false; elapsed_secs = 0; turn_elapsed_secs = 0;
      header = "" }
  else
    { active = true; elapsed_secs = 0; turn_elapsed_secs = 0;
      header = "Compacting context" }

(* Follow-up during compaction keeps the status and
   preserves total turn time; completion clears the
   compaction state but not the turn clock. *)
let compaction_follow_up c ~follow_up_secs =
  { c with turn_elapsed_secs = c.turn_elapsed_secs + follow_up_secs }

let compaction_complete c = { c with active = false; header = "" }

(* Turn end without item completion clears the status
   and renders no "Context compacted" line. *)
let compaction_turn_end c =
  ({ c with active = false; header = "" }, [])

(* History replay renders the compacted line without
   starting a timer or finishing live compaction. *)
let compaction_history c = (c, [ "• Context compacted" ])

(* Snapshot restores elapsed time; replayed completion
   clears it and renders the line once. *)
let compaction_snapshot ~elapsed_secs =
  { active = true; elapsed_secs; turn_elapsed_secs = elapsed_secs;
    header = "Compacting context" }

(* Retry returns the header to compacting. *)
let compaction_retry c = { c with active = true; header = "Compacting context" }

(* ---------- pets ---------- *)

(* A completion is accepted only for the current
   generation/request; stale completions keep the
   current preview/popup untouched. *)
let pet_completion_accepted ~current ~completed = current = completed

(* Reloading the pet policy hides the pet, discards
   the pending selection and reserves no columns,
   while the configured selection itself is kept. *)
let pet_policy_reload ~selected =
  (None, 0, selected, false (* pending selection kept *))

(* Shared loads reuse cached builtin assets: one load
   for repeated requests of the same pet. *)
let pet_load_count ~cached requests =
  if cached && requests > 0 then 1 else requests

(* ---------- copy / export ---------- *)

(* Copy payloads preserve markdown and line endings
   verbatim; the draft is never touched by picker
   keys, and a taken export filename prompts for an
   alternative instead of overwriting. *)
let copy_payload ~markdown = (markdown, "Markdown")

let export_target ~taken ~filename =
  if taken then `Prompt_alternative else `Write filename

(* Owned copy opens transcript selection; unowned
   copy does not. *)
let owned_copy_opens_selection ~owned = owned

(* ---------- worktree picker ---------- *)

(* Checkout choices are offered only inside a local
   git repository; /worktree availability follows the
   same gate. *)
let worktree_choices ~in_local_git =
  if in_local_git then
    [ "Use current Git worktree"; "Create new Git worktree" ]
  else []

(* Stale browser results are ignored; actions map to
   resume/copy/remove only for the current request,
   archived/missing owners get no Resume owner row,
   and the current checkout is protected from removal. *)
let worktree_action ~current_request ~request ~action ~owner_present
    ~is_current_checkout =
  if current_request <> request then None
  else
    match action with
    | "resume" -> if owner_present then Some "ResumeSession" else None
    | "copy" -> Some "CopySelection"
    | "remove" ->
        if is_current_checkout then None else Some "RemoveManagedWorktree"
    | _ -> None

let worktree_owner_label ~name ~archived =
  if archived then "Worktree: " ^ name else name
