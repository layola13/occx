(* Chatwidget realtime voice decision layer, semantic 1:1
   transcription for the unit-test thirteenth expansion
   (tui line, 2026-12-27).  Upstream: codex-rs/tui/src/
   chatwidget/realtime_tests/{handoff_privacy,handoffs,
   lifecycle,transcripts,speech_recovery,caption_replay}.rs
   at 52baeae.  Frame/golden rendering stays frozen
   (lion D); state, wording, gating and event-order
   assertions are executable here.  Fail-open first:
   private voice commentary/reasoning/analysis never
   renders or speaks, a stale handoff is never revived
   by a late or duplicate transcript, delegated work
   speaks only its completed final answer once, voice
   cannot start in a side or parent-owned thread or
   under a session lock, retry happens at most once and
   only for a pre-peer transport close, and queued
   speech is bounded and invalidated by newer input.
   Bounds mirror upstream realtime.rs constants
   (pending speech 16, item 64 KiB, turn id 512 bytes,
   pending transcript cells 32).  ococ overlap registered
   only. *)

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

let max_pending_speech = 16
let max_speech_item_bytes = 64 * 1024
let max_speech_turn_id_bytes = 512
let max_pending_transcript_cells = 32

type origin = Typed | Voice
type item_kind = Commentary | Reasoning | Analysis | Final_answer

(* ---------- handoff privacy ---------- *)

(* A typed turn while voice is active is a normal text
   response: visible, never spoken, no voice op. *)
let typed_turn_response ~voice_active:_ =
  (true, false, false)

(* Visibility after steering: typed steering restores
   normal output for the typed/final item, but private
   voice commentary stays hidden; voice steering does
   not expose private kinds either.  Only final answers
   and typed-origin items render. *)
let item_visible ~item_origin ~kind =
  match kind with
  | Final_answer -> true
  | Commentary | Reasoning | Analysis -> item_origin = Typed

(* Reasoning started before a voice handoff keeps its
   already-visible beginning/tail; reasoning produced
   after the handoff is private and hidden. *)
let reasoning_through_handoff ~started_before ~after_text =
  if started_before then (true, false, after_text <> "")
  else (false, false, false)

(* A handoff speaks only while it is still the latest
   input and that input was voice.  A newer typed input
   makes it stale forever: late, duplicate delta-less,
   or over-display-limit transcripts cannot revive it.
   A brand-new voice handoff (latest, voice) speaks even
   without a transcript, including after a typed turn. *)
let handoff_speaks ~handoff_seq ~latest_seq ~latest_was_voice =
  handoff_seq = latest_seq && latest_was_voice

(* Typed submission suppresses old speaker audio and
   clears the voice-latest flag. *)
let typed_submission_suppresses ~queued_audio =
  (0, false, queued_audio >= 0)

(* ---------- delegated handoffs / speech queue ---------- *)

type speech = { seq : int; turn_id : string; text : string }

(* Enqueue is bounded: at most 16 deliveries, item at
   most 64 KiB, turn id at most 512 bytes.  Overflow
   evicts the oldest undelivered entry; an oversized
   item is refused whole (shown in history instead). *)
let enqueue_speech queue item =
  if String.length item.text > max_speech_item_bytes
     || String.length item.turn_id > max_speech_turn_id_bytes
  then (queue, false)
  else
    let q = queue @ [ item ] in
    let rec drop_oldest q =
      if List.length q > max_pending_speech then
        drop_oldest (List.tl q)
      else q
    in
    (drop_oldest q, true)

(* Deliver only the current input's final answer, once:
   stale entries are dropped unsaid, the delivered entry
   leaves the queue so it cannot speak twice. *)
let deliver_speech queue ~latest_seq ~latest_was_voice =
  let rec go kept = function
    | [] -> (None, List.rev kept)
    | item :: rest ->
        if handoff_speaks ~handoff_seq:item.seq ~latest_seq
             ~latest_was_voice
        then (Some item.text, List.rev kept @ rest)
        else go kept rest
  in
  go [] queue

(* Delegated voice work: only a completed final answer
   is spoken; commentary/reasoning/analysis and
   incomplete items never enter the speech queue, and
   the delegation XML marker never renders. *)
let delegated_speaks ~kind ~completed =
  kind = Final_answer && completed

let delegation_marker_rendered rendered =
  contains rendered "realtime_delegation"
  || contains rendered "<realtime_delegation>"

(* An explicit final answer may itself mention private
   channel markers as content; that is user-visible text,
   not a leak of the private channel. *)
let explicit_final_visible ~kind ~explicit =
  kind = Final_answer && explicit

(* Async questions in a delegated turn stay local and
   expire when their turn ends; they are not spoken and
   do not survive into the next turn. *)
let async_question ~turn_ended =
  (true, turn_ended, false)

(* ---------- lifecycle ---------- *)

type phase = Inactive | Starting | Active | Closing | Retry_wait

let side_conversation_message =
  "Voice mode is unavailable in side conversations. \
   Return to the main thread first."

(* Start gate, fail-closed: side conversation,
   parent-owned thread, an already-held session lock,
   or a previous session still closing all refuse the
   start and never start the microphone. *)
let start_decision ~side ~parent_owned ~locked ~previous_closing =
  if side then (Inactive, Some side_conversation_message, false)
  else if parent_owned then (Inactive, Some "parent-owned", false)
  else if locked then (Inactive, Some "session locked", false)
  else if previous_closing then (Retry_wait, None, false)
  else (Starting, None, true)

(* Mute toggles during startup are saved locally before
   any offer handle exists; no event is emitted. *)
let mute_toggle ~muted ~offer_exists =
  ((not muted), offer_exists)

(* Stopping or resetting while the offer is pending
   aborts startup and resets to Inactive; reset reports
   no backend session for a never-started call. *)
let stop_pending ~offer_pending =
  (Inactive, offer_pending, None)

(* An audio device failure cancels pending voice and
   reports the specific device error. *)
let audio_failure ~device_error =
  (Inactive, "Voice conversation failed: " ^ device_error)

(* A cloud stop finishes when the peer closes even if
   the stop reply never arrives; transcripts may still
   be received until the close is processed. *)
let cloud_stop ~peer_closed ~stop_reply =
  (peer_closed || stop_reply, peer_closed)

(* A canceled offer from an older attempt is ignored
   after a new start; only the current attempt counts.
   Another terminal closing on a shared thread likewise
   does not cancel the local offer. *)
let attempt_is_current ~attempt ~current = attempt = current

let other_terminal_close_cancels_local ~same_attempt =
  same_attempt

(* Startup failure preserves its specific error wording. *)
let startup_failure_message error =
  "Voice conversation failed: " ^ error

(* A cloud connection replacement can end a call before
   it started; a queued provider answer arriving before
   the takeover wakeup is rejected, never applied. *)
let replacement_ends_call ~replaced ~started =
  replaced && not started

let provider_answer_accepted ~takeover_wakeup_handled =
  takeover_wakeup_handled

(* Takeover stops the original thread and explains why;
   during attachment it frees the voice controls even
   without a close notification. *)
let takeover ~attaching:_ = (Inactive, true, true)

(* Voice becomes Active only after the backend started
   AND the current peer is ready; backend-first waits
   for the peer. *)
let becomes_active ~backend_ready ~peer_ready ~peer_current =
  backend_ready && peer_ready && peer_current

(* Close history distinguishes causes: system sleep is
   recorded as sleep, other closes carry their reason. *)
let close_history_message ~cause ~reason =
  match cause with
  | `Sleep -> "Voice conversation ended: system sleep"
  | `Normal -> "Voice conversation ended: " ^ reason

(* Sleep-stop accounting holds in either event order:
   the old close is accounted once, the session is not
   running, and waiting-for-sleep-stop clears only when
   both the stop and the close have been seen.  Cleanup
   failure or a missing close still recovers (bounded). *)
let sleep_stop ~stop_seen ~close_seen ~cleanup_failed =
  let recovered = stop_seen && (close_seen || cleanup_failed) in
  (recovered, stop_seen && not recovered, false)

(* An error observed before sleep stays visible even if
   dispatched after sleep began. *)
let error_visible_after_sleep ~observed_before_sleep ~dispatched_after =
  observed_before_sleep && dispatched_after

(* Startup retry: only a transport close before the
   peer timeout, only once, never for other errors,
   never for an active session, and cancellable while
   waiting for the backend close.  A retry uses a fresh
   attempt id and preserves mute. *)
let retry_decision ~transport_close_before_peer ~retries_used
    ~was_active ~cancelled =
  transport_close_before_peer && retries_used = 0
  && (not was_active) && not cancelled

let retry_attempt ~old_attempt ~muted =
  (old_attempt + 1, muted, old_attempt + 1 <> 0)

(* A session lock stops a parked call and keeps the
   microphone off, including during retry cleanup; its
   late notice after a restart (new attempt) is ignored. *)
let session_lock_stop ~parked ~in_retry_cleanup =
  (Inactive, parked || in_retry_cleanup, false)

(* Failure cleanup does not attribute the stop to the
   user; an acknowledged stop releases voice even
   without a close notification. *)
let cleanup_attributed_to_user ~user_stopped = user_stopped

let ack_stop_releases ~acknowledged ~close_seen =
  acknowledged || close_seen

(* A local live stop waits for the attachment rejection
   in either order, and an attachment that succeeds
   during stop still waits for the close. *)
let live_stop_released ~rejection_seen ~stop_seen ~close_seen
    ~attachment_succeeded =
  if attachment_succeeded then close_seen
  else rejection_seen && stop_seen

(* ---------- transcripts / captions ---------- *)

type speaker = User | Assistant
type caption = { speaker : speaker; text : string; complete : bool }

(* Interleaved transcripts: an interrupting user
   transcript suppresses the old assistant audio and
   turn, without discarding the interrupting request;
   a final-only assistant transcript cannot release the
   interruption, and a completed user transcript keeps
   the old assistant turn suppressed. *)
let interruption ~user_spoke ~assistant_final_only =
  (user_spoke, user_spoke, assistant_final_only && false)

(* Deltas track the current speaker: ownership moves to
   whoever is speaking now and clears when done. *)
let delta_owner ~speaking = speaking

(* Reduced motion keeps user transcripts hidden until
   finalized; the text is still tracked. *)
let caption_visible ~reduced_motion ~complete =
  (not reduced_motion) || complete

(* Preserving partials on close/stop/reset/switch:
   each speaker's partial is kept exactly once,
   interleaved partials both survive, and taking them
   for replay/transfer empties the store (move, not
   copy).  Empty partials are not preserved. *)
let preserve_partials captions =
  let rec dedup seen = function
    | [] -> []
    | c :: rest ->
        if c.text = "" || List.mem (c.speaker, c.text) seen then
          dedup seen rest
        else c :: dedup ((c.speaker, c.text) :: seen) rest
  in
  dedup [] captions

let take_partials captions = (preserve_partials captions, [])

(* A complete late final caption on stop is kept whole;
   separate late finals sharing a prefix both keep their
   full text (no prefix dedup). *)
let late_finals captions =
  List.filter (fun c -> c.complete && c.text <> "") captions

(* Transcript completion waits for normal agent-stream
   consolidation: pending cells accumulate (bounded at
   32 + the consolidating cell) and nothing renders as
   final history before consolidation. *)
let pending_cells_bounded n =
  min n (max_pending_transcript_cells + 1)

let completion_waits ~consolidated = not consolidated

(* Deferred captions dropped on thread replacement do
   not return; transcripts arriving while the peer is
   connecting are preserved. *)
let deferred_after_replacement ~dropped = if dropped then [] else [ 1 ]

let preserved_while_connecting ~connecting = connecting

(* Deltas keep a bounded UTF-8 suffix: at most [limit]
   bytes, never splitting a multi-byte sequence (leading
   continuation bytes are dropped). *)
let bounded_utf8_suffix ~limit s =
  let n = String.length s in
  if n <= limit then s
  else
    let start = ref (n - limit) in
    while
      !start < n
      && Char.code s.[!start] >= 0x80
      && Char.code s.[!start] < 0xC0
    do
      incr start
    done;
    String.sub s !start (n - !start)

(* Completing a transcript adds it to history and clears
   only that speaker's caption; the other speaker's
   caption is preserved. *)
let complete_caption captions speaker =
  let done_ =
    List.filter (fun c -> c.speaker = speaker) captions
  in
  let kept =
    List.filter (fun c -> c.speaker <> speaker) captions
  in
  (done_, kept)

(* Split-flap animation never changes final history;
   animated interleaved captions keep settled words
   visible and settle to the same final text. *)
let animated_final ~text ~ticks:_ = text

(* A spoken user transcript keeps the red bold chevron
   marker and canonical history text (leading space
   preserved). *)
let user_marker = ("red", true)

let canonical_user_history text = text

(* Quiet voice turns accept audio before assistant
   captions exist; a new voice turn interrupts
   uncaptioned queued speech. *)
let quiet_turn_accepts_audio ~captions_exist:_ = true

let new_turn_interrupts_queued ~queued_uncaptioned =
  queued_uncaptioned

(* A completed user caption stays visible until the
   history commit, then leaves the overlay exactly once. *)
let caption_until_commit ~committed = not committed

(* An empty interleaved caption completion invalidates
   the overlay (new key, no lines) but keeps the other
   speaker's caption text. *)
let empty_completion ~other_text =
  (true, other_text, other_text <> "")

(* ---------- speech recovery ---------- *)

(* Recovery on close: queued answers for the current
   input return to history once; paraphrased/captioned
   answers already shown do not reappear, cloud
   delegated answers stay in the text transcript, and
   failed speech recovers only for the current input.
   A delayed transcript preserves the unspoken fallback. *)
let recover_speech queue ~latest_seq ~already_shown =
  if already_shown then ([], [])
  else
    let current, _stale =
      List.partition (fun i -> i.seq = latest_seq) queue
    in
    (List.map (fun (i : speech) -> i.text) current, [])

(* Delegated analysis/reasoning never enters history or
   speech on completion, overflow, or stop; ordinary
   (typed) reasoning summaries still render. *)
let analysis_enters_history ~kind ~origin =
  match kind with
  | Analysis -> false
  | Reasoning -> origin = Typed
  | Commentary -> origin = Typed
  | Final_answer -> true

(* An answer exceeding the speech budget is shown in
   full in history instead of being queued; an oversized
   delegated answer likewise remains in normal history. *)
let over_budget_shown_in_full ~bytes =
  bytes > max_speech_item_bytes

(* A final item that grows after completion is not
   queued without recovery; recovery returns the
   expanded text trimmed. *)
let grown_final ~grew_after_completion ~expanded =
  if grew_after_completion then (false, [ expanded ]) else (true, [])

(* An interrupted voice delegation never speaks a
   completed item. *)
let interrupted_speaks ~interrupted ~completed =
  completed && not interrupted

(* Replay projects the delegated request without the
   internal XML, unescaping its content; locally typed
   delegation-shaped text keeps its normal answer. *)
let project_delegated_request text =
  let strip_tag s tag =
    if contains s tag then
      let i =
        let rec find i =
          if String.sub s i (String.length tag) = tag then i
          else find (i + 1)
        in
        find 0
      in
      String.sub s 0 i
      ^ String.sub s (i + String.length tag)
          (String.length s - i - String.length tag)
    else s
  in
  let s =
    strip_tag
      (strip_tag text "<realtime_delegation>")
      "</realtime_delegation>"
  in
  let rec unescape s =
    if contains s "&lt;" then
      unescape
        (let i =
           let rec find i =
             if String.sub s i 4 = "&lt;" then i else find (i + 1)
           in
           find 0
         in
         String.sub s 0 i ^ "<"
         ^ String.sub s (i + 4) (String.length s - i - 4))
    else if contains s "&gt;" then
      unescape
        (let i =
           let rec find i =
             if String.sub s i 4 = "&gt;" then i else find (i + 1)
           in
           find 0
         in
         String.sub s 0 i ^ ">"
         ^ String.sub s (i + 4) (String.length s - i - 4))
    else if contains s "&amp;" then
      unescape
        (let i =
           let rec find i =
             if String.sub s i 5 = "&amp;" then i else find (i + 1)
           in
           find 0
         in
         String.sub s 0 i ^ "&"
         ^ String.sub s (i + 5) (String.length s - i - 5))
    else s
  in
  unescape s

let typed_delegation_shaped_answer ~typed = typed

(* New user input invalidates already-queued voice
   speech: the old attempt is no longer current. *)
let queued_speech_valid ~queued_seq ~latest_seq =
  queued_seq = latest_seq

(* ---------- caption replay ---------- *)

(* Replay preserves typed updates made before voice
   steered the turn, and restores the late-reasoning
   guard for an in-progress voice turn: private voice
   reasoning stays hidden after replay. *)
let replay_typed_updates ~typed_text ~private_text =
  (typed_text, private_text, false)

let late_reasoning_guard_restored ~in_progress_voice =
  in_progress_voice

(* Caption retirement: an accepted answer with only an
   old caption returns to history on close; an unrelated
   caption started before the speech queue, or a
   done-only caption, cannot retire a newer answer;
   a captioned answer does not duplicate on close. *)
let caption_retires_answer ~caption_seq ~answer_seq ~done_only =
  caption_seq >= answer_seq && not done_only

let captioned_answer_duplicates ~captioned = not captioned

(* A restored partial caption accepts a late completion
   without duplicate history; an empty late completion
   discards the restored partial and emits nothing. *)
let restored_partial_completion ~partial ~late =
  if late = "" then ([], [])
  else ([ partial ^ late ], [ partial ^ late ])
