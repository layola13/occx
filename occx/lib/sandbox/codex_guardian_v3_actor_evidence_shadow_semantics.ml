(* Completeness deepening round 27 (sandbox): guardian-v3 actor /
   evidence / shadow / shadow-metrics bodies (2026-12-25).

   Census at b21ce32b vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  A non-test function-name sweep over the
   sandbox-adjacent crates found ext/guardian-v3's board-facing
   half transcribed in round 26, while actor.rs, evidence.rs,
   shadow.rs and shadow_metrics.rs were named by no sandbox
   module beyond the EvidenceCursor delegate and shadow metric
   names.  This module transcribes 55 bodies semantic 1:1 under
   upstream names: actor.rs 22 (PreparedReviewer::{thread_id,
   finish}, ActorReviewer::{is_persistent,
   shared_worker_for_feedback,new,shutdown,binding,
   schedule_root_prewarm,host_and_worker,start,
   persistent_session,fork,reserve}, AttachedReviewer for
   ActorReviewer::{subscribed_post_count,retrieval,root_thread,
   prepare}, PreparedAssessment for PreparedReviewer::{runtime,
   session_kind,has_prior_review_context,take_optional_inputs,
   finish}), evidence.rs 18 (EvidenceId::request_id,
   EvidenceSnapshot::{source_advanced,thread_id,cutoff,records},
   EvidenceCursor::{start,at_thread_ready,from_now,thread_id,
   position,capture,read_history,snapshot,pending,acknowledge},
   selected, without_image_attachments, review_original),
   shadow.rs 8 (Enrollment::new, Drop for IntakeGuard,
   Enrollment::{stop,retire,drain}, Host::on_config_changed as
   ConfigContributor, Host::{attach_shadow,
   start_shadow_if_needed}) and shadow_metrics.rs 7
   (ShadowMetrics::stopped, failure_reason, Display for
   PayloadLimit, BoardSize::{new,check_capacity,with_batch,
   record}).  Delegates transcribed where executed:
   ReviewPreparationError/SessionDisposition/ShadowVariant/
   ReviewRetrieval spellings, is_opening/closing_media_label over
   the protocol tag constants, EvidenceCursor pending/acknowledge
   extended from the round-26 delegate to full records.  The
   remaining guardian-v3 files (host, housekeeper family,
   persistent) stay for later rounds.

   Production deviation fixed in the round-26 module:
   session_kind collapsed TrunkNew/TrunkReused into Kind_other
   and conversation_kind was immutable, so PreparedReviewer::
   finish and persistent_session could not express the upstream
   TrunkReused transition; both are now verbatim/mutable.

   Host effects (thread manager/thread lookup, conversation
   start, fork snapshot, thread store reads, extension-data
   storage, config/settings/activate, metrics sinks, tracing)
   enter as injected inputs at the upstream call boundary;
   slot/active reservation, fork-point expiry, binding caching,
   evidence selection/stripping, cursor arithmetic, enrollment
   bucketing/state transitions, retire ordering and board-size
   accounting execute for real.  No platform arms;
   platform_verified = false per convention.  Approximations
   registered: async futures resolve synchronously at the
   injected boundary (tokio::select biased arms read ready-flags
   in upstream order; TaskTracker spawn queues thunks that
   wait/drain run FIFO, so spawn order is observable but not
   concurrent); Weak upgrade is an alive flag (actor reviewers,
   enrollments, fork checkpoints, intake root); Drop is explicit
   (suffixed _drop); Mutex poisoning never blocks access, exactly
   like PoisonError::into_inner; ThreadId/AgentPath/runtime/
   snapshot identities are their string spellings; anyhow/
   CodexErr/ApiError are typed projections keeping the variant
   callers branch on, with Display wording where upstream prints
   it.  ococ overlap registered only: no ococ guardian-v3 actor,
   evidence or shadow code. *)

let platform_verified = false
let deepened_count = 55

module B = Codex_guardian_v3_board_inbox_semantics

let sha256_hex = Codex_linux_helper_mounts.sha256_hex

(* ---- shared upstream spellings ---- *)

type review_preparation_error =
  | Evidence_unavailable
  | Preparation_timed_out
  | Reviewer_unavailable
  | Delivery_failed
  | Preparation_cancelled

let review_preparation_error_to_string = function
  | Evidence_unavailable -> "Guardian board evidence is unavailable"
  | Preparation_timed_out -> "timed out preparing Guardian review"
  | Reviewer_unavailable -> "reviewer is unavailable"
  | Delivery_failed -> "evidence delivery failed"
  | Preparation_cancelled -> "preparation was cancelled"

type session_disposition = Reusable | Rollback | Discard

type shadow_variant = Dedicated_turn | Persistent_variant

let shadow_variant_label = function
  | Dedicated_turn -> "dedicated_turn"
  | Persistent_variant -> "persistent"

type review_retrieval =
  | Retrieval_conversation_history
  | Retrieval_extension of string
  | Retrieval_persistent_shadow of string

type session_kind = B.session_kind =
  | Kind_trunk_new
  | Kind_trunk_reused
  | Kind_ephemeral_forked

(* CancellationToken / TaskTracker projections.  Spawn queues;
   wait runs the queue FIFO (close first, like upstream drain
   callers).  Child tokens cancel with their parent. *)
type cancellation_token = {
  token_cancelled : bool ref;
  token_parent : cancellation_token option;
}

let cancellation_token_new () =
  { token_cancelled = ref false; token_parent = None }

let cancellation_child_token parent =
  { token_cancelled = ref false; token_parent = Some parent }

let rec cancellation_is_cancelled token =
  !(token.token_cancelled)
  ||
  match token.token_parent with
  | Some parent -> cancellation_is_cancelled parent
  | None -> false

let cancellation_cancel token = token.token_cancelled := true

type task_tracker = {
  tasks_closed : bool ref;
  tasks_queue : (unit -> unit) list ref;
}

let task_tracker_new () = { tasks_closed = ref false; tasks_queue = ref [] }

let task_tracker_spawn tracker task =
  tracker.tasks_queue := !(tracker.tasks_queue) @ [ task ]

let task_tracker_close tracker = tracker.tasks_closed := true

let rec task_tracker_wait tracker =
  match !(tracker.tasks_queue) with
  | [] -> ()
  | task :: rest ->
      tracker.tasks_queue := rest;
      task ();
      task_tracker_wait tracker

type reviewer_tasks = {
  lifetime_cancellation : cancellation_token;
  lifetime_tasks : task_tracker;
}

let reviewer_tasks_new cancellation =
  { lifetime_cancellation = cancellation;
    lifetime_tasks = task_tracker_new () }

(* ---- host.rs types this cluster executes against (host bodies
   stay for a later round; only the shapes shadow/actor read) ---- *)

type root_worker = {
  worker_id : string;
  worker_shadow : bool;
  worker_reader : B.board;
  worker_lifetime : reviewer_tasks;
}

type published_board = {
  published_replay_actor_history : bool;
  published_delivery : B.live_delivery;
  published_retrieval : review_retrieval;
}

type tree_delivery = {
  tree_board : published_board option ref (* OnceLock *);
  tree_stop : cancellation_token;
  tree_actors : actor_reviewer option list ref (* Weak list *);
}

and actor_delivery = {
  delivery_tree : tree_delivery;
  mutable delivery_binding : B.live_retrieval_binding option;
}

(* PreparedGuardianContext projection: the predicates actor calls. *)
and prepared_setup = {
  setup_matches_session_configuration : string -> bool;
  setup_can_share_session : string -> bool;
  setup_history_reset : cancellation_token;
}

and actor_host = {
  (* Weak<ThreadManager> upgrade: manager identity when alive. *)
  host_manager_upgrade : unit -> string option;
  (* manager.get_thread: thread info or the CodexErr Display. *)
  host_get_thread : string -> (thread_info, string) result;
  host_prepare_review_prewarm :
    thread_info -> review_retrieval -> (prepared_setup, string) result;
  (* Conversation::start (round 26) at the host boundary. *)
  host_conversation_start :
    binding:B.live_retrieval_binding ->
    shadow:bool ->
    kind:session_kind ->
    snapshot:string option ->
    (B.conversation, string) result;
  host_estimate_item_tokens : B.response_item -> int;
  host_fork_snapshot : string -> string;
  host_new_inbox_id : unit -> string;
  host_thread_has_shutdown_status : string -> bool;
  host_thread_wait_until_terminated_ready : string -> bool;
  host_replies_of_thread : string -> string option;
  host_debug_log : string -> string -> unit (* actor, message *);
}

and thread_info = {
  info_thread_id : string;
  info_worker : root_worker option;
}

and fork_point = {
  fork_runtime : string;
  fork_snapshot : string option ref (* taken by the first fork *);
  fork_delivered : int;
  fork_alive : bool ref (* Weak<ForkPoint> upgrade *);
}

and main_reservation = {
  reservation_checkpoint : fork_point;
  reservation_slot : B.conversation option ref;
}

and prepared_reviewer = {
  prepared_unread : B.optional_review_inputs ref;
  prepared_conversation : B.conversation;
  prepared_has_prior_review_context : bool;
  prepared_main : main_reservation option;
  prepared_host : actor_host;
  prepared_owner : actor_reviewer;
}

and actor_reviewer = {
  actor_host : actor_host;
  actor_root : string;
  actor_actor : string;
  actor_path : string;
  actor_retrieval : review_retrieval;
  actor_post_count : int ref option ref (* OnceLock<Arc<AtomicU64>> *);
  actor_delivery : actor_delivery option ref;
  actor_slot : B.conversation option ref;
  actor_slot_locked : bool ref;
  actor_slot_waiters : (unit -> unit) list ref;
  actor_active : fork_point option ref (* Weak<ForkPoint> *);
  actor_active_locked : bool ref;
  actor_alive : bool ref (* Weak<ActorReviewer> upgrade *);
  actor_lifetime : reviewer_tasks;
}

type shutdown_reason = Thread_stop | Shadow_retirement

type persistent_session = {
  persistent_thread : string;
  persistent_stop : string;
  persistent_runtime : string;
  persistent_replies : string;
  persistent_kind : session_kind;
}

(* ---- actor.rs: PreparedReviewer ---- *)

let prepared_reviewer_thread_id prepared =
  prepared.prepared_conversation.B.conversation_thread

let slot_release owner =
  owner.actor_slot_locked := false;
  let waiters = !(owner.actor_slot_waiters) in
  owner.actor_slot_waiters := [];
  List.iter (fun waiter -> waiter ()) waiters

let prepared_reviewer_finish prepared disposition included =
  (match prepared.prepared_main with
   | Some main
     when disposition = Reusable
          && not
               (prepared.prepared_host.host_thread_has_shutdown_status
                  prepared.prepared_conversation.B.conversation_thread) ->
       prepared.prepared_conversation.B.conversation_delivered <-
         prepared.prepared_conversation.B.conversation_delivered + included;
       prepared.prepared_conversation.B.conversation_kind <- Kind_trunk_reused;
       main.reservation_slot := Some prepared.prepared_conversation
   | _ -> ());
  (* MainReservation drop: checkpoint Arc and slot guard release. *)
  (match prepared.prepared_main with
   | Some main ->
       main.reservation_checkpoint.fork_alive := false;
       slot_release prepared.prepared_owner
   | None -> ())

(* Drop without finish releases the reservation the same way. *)
let prepared_reviewer_drop prepared =
  match prepared.prepared_main with
  | Some main ->
      main.reservation_checkpoint.fork_alive := false;
      slot_release prepared.prepared_owner
  | None -> ()

(* ---- actor.rs: ActorReviewer ---- *)

let actor_is_persistent actor =
  match actor.actor_retrieval with
  | Retrieval_persistent_shadow _ -> true
  | Retrieval_conversation_history | Retrieval_extension _ -> false

let actor_new host ~root ~actor ~path ~retrieval ~tree ~cancellation =
  { actor_host = host;
    actor_root = root;
    actor_actor = actor;
    actor_path = path;
    actor_retrieval = retrieval;
    actor_post_count = ref None;
    actor_delivery =
      ref (Some { delivery_tree = tree; delivery_binding = None });
    actor_slot = ref None;
    actor_slot_locked = ref false;
    actor_slot_waiters = ref [];
    actor_active = ref None;
    actor_active_locked = ref false;
    actor_alive = ref true;
    actor_lifetime = reviewer_tasks_new cancellation }

let actor_root_thread actor =
  if actor.actor_actor = actor.actor_root then None
  else
    match actor.actor_host.host_manager_upgrade () with
    | None -> None
    | Some _manager -> (
        match actor.actor_host.host_get_thread actor.actor_root with
        | Ok info -> Some info
        | Error _ -> None)

let actor_shared_worker_for_feedback actor =
  match actor_root_thread actor with
  | None -> None
  | Some root -> (
      match root.info_worker with
      | None -> None
      | Some worker ->
          if cancellation_is_cancelled actor.actor_lifetime.lifetime_cancellation
          then None
          else Some worker)

let actor_shutdown actor reason =
  cancellation_cancel actor.actor_lifetime.lifetime_cancellation;
  task_tracker_close actor.actor_lifetime.lifetime_tasks;
  task_tracker_wait actor.actor_lifetime.lifetime_tasks;
  (match reason with
   | Thread_stop ->
       if not !(actor.actor_slot_locked) then actor.actor_slot := None
   | Shadow_retirement ->
       (* A reservation outlives its tracked preparation: wait for
          the slot so finish() cannot restore a retired board. *)
       if !(actor.actor_slot_locked) then
         actor.actor_slot_waiters :=
           !(actor.actor_slot_waiters)
           @ [ (fun () -> actor.actor_slot := None) ]
       else actor.actor_slot := None);
  let delivery = !(actor.actor_delivery) in
  actor.actor_delivery := None;
  match delivery with
  | Some { delivery_binding = Some binding; _ } ->
      B.actor_inbox_close binding.B.binding_inbox
  | _ -> ()

let actor_binding actor board =
  match !(actor.actor_delivery) with
  | None -> Error Preparation_cancelled
  | Some state -> (
      match state.delivery_binding with
      | Some binding -> Ok binding
      | None -> (
          match !(state.delivery_tree.tree_board) with
          | None -> Error Evidence_unavailable
          | Some published -> (
              match
                B.live_retrieval_binding_new ~board ~caller:actor.actor_actor
                  ~path:actor.actor_path
                  ~delivery:published.published_delivery
                  ~new_id:actor.actor_host.host_new_inbox_id
              with
              | Error _ -> Error Evidence_unavailable
              | Ok binding ->
                  (match !(actor.actor_post_count) with
                   | None ->
                       actor.actor_post_count :=
                         Some binding.B.binding_inbox.B.inbox_post_count
                   | Some _ -> ());
                  state.delivery_binding <- Some binding;
                  Ok binding)))

let actor_start actor setup worker =
  ignore setup;
  match actor_binding actor worker.worker_reader with
  | Error error -> Error error
  | Ok binding -> (
      match
        actor.actor_host.host_conversation_start ~binding
          ~shadow:worker.worker_shadow ~kind:Kind_trunk_new ~snapshot:None
      with
      | Ok conversation -> Ok conversation
      | Error _ -> Error Reviewer_unavailable)

let actor_schedule_root_prewarm actor =
  task_tracker_spawn actor.actor_lifetime.lifetime_tasks (fun () ->
      let warm () =
        match actor.actor_host.host_manager_upgrade () with
        | None -> Error "Guardian host stopped"
        | Some _manager -> (
            match actor.actor_host.host_get_thread actor.actor_actor with
            | Error message -> Error message
            | Ok root -> (
                match
                  actor.actor_host.host_prepare_review_prewarm root
                    actor.actor_retrieval
                with
                | Error message -> Error message
                | Ok setup -> (
                    match root.info_worker with
                    | None -> Error "Guardian board unavailable"
                    | Some worker ->
                        if
                          (not !(actor.actor_slot_locked))
                          && !(actor.actor_slot) = None
                        then
                          match actor_start actor setup worker with
                          | Ok conversation ->
                              actor.actor_slot := Some conversation;
                              Ok ()
                          | Error error ->
                              Error
                                (review_preparation_error_to_string error)
                        else Ok ())))
      in
      (* run_until_cancelled: None when cancelled, no log. *)
      if
        not
          (cancellation_is_cancelled actor.actor_lifetime.lifetime_cancellation)
      then
        match warm () with
        | Ok () -> ()
        | Error _ ->
            actor.actor_host.host_debug_log actor.actor_actor
              "Guardian prewarm failed; will start on demand")

let actor_host_and_worker actor =
  match actor.actor_host.host_manager_upgrade () with
  | None -> Error Reviewer_unavailable
  | Some manager -> (
      match actor.actor_host.host_get_thread actor.actor_root with
      | Error _ -> Error Evidence_unavailable
      | Ok root -> (
          match root.info_worker with
          | None -> Error Evidence_unavailable
          | Some worker -> Ok (manager, worker)))

let actor_persistent_session actor setup =
  actor.actor_slot_locked := true;
  let finish result =
    actor.actor_slot_locked := false;
    result
  in
  let reuse =
    match !(actor.actor_slot) with
    | Some conversation
      when not
             (actor.actor_host.host_thread_has_shutdown_status
                conversation.B.conversation_thread) ->
        (* biased select: terminated arm wins when ready. *)
        if
          actor.actor_host.host_thread_wait_until_terminated_ready
            conversation.B.conversation_thread
        then false
        else setup.setup_can_share_session conversation.B.conversation_runtime
    | _ -> false
  in
  let started =
    if reuse then Ok ()
    else
      match actor_host_and_worker actor with
      | Error error -> Error error
      | Ok (_manager, worker) -> (
          match actor_start actor setup worker with
          | Error error -> Error error
          | Ok conversation ->
              actor.actor_slot := Some conversation;
              Ok ())
  in
  finish
    (match started with
     | Error error -> Error error
     | Ok () -> (
         match !(actor.actor_slot) with
         | None -> Error Reviewer_unavailable
         | Some conversation -> (
             match
               actor.actor_host.host_replies_of_thread
                 conversation.B.conversation_thread
             with
             | None -> Error Reviewer_unavailable
             | Some replies ->
                 let session =
                   { persistent_thread = conversation.B.conversation_thread;
                     persistent_stop = conversation.B.conversation_stop;
                     persistent_runtime = conversation.B.conversation_runtime;
                     persistent_replies = replies;
                     persistent_kind = conversation.B.conversation_kind }
                 in
                 conversation.B.conversation_kind <- Kind_trunk_reused;
                 Ok session)))

let actor_fork actor setup worker point =
  match actor_binding actor worker.worker_reader with
  | Error error -> Error error
  | Ok binding -> (
      match B.live_retrieval_binding_for_fork binding with
      | Error _ -> Error Evidence_unavailable
      | Ok (binding, through) ->
          let compatible =
            setup.setup_matches_session_configuration point.fork_runtime
          in
          let snapshot, delivered =
            if compatible then begin
              let snapshot = !(point.fork_snapshot) in
              point.fork_snapshot := None;
              (snapshot, point.fork_delivered)
            end
            else (None, 0)
          in
          let has_prior_review_context = snapshot <> None in
          (match
             actor.actor_host.host_conversation_start ~binding
               ~shadow:worker.worker_shadow ~kind:Kind_ephemeral_forked
               ~snapshot
           with
           | Error _ -> Error Reviewer_unavailable
           | Ok conversation ->
               conversation.B.conversation_delivered <- delivered;
               (match
                  B.conversation_read_inbox conversation
                    ~actor:actor.actor_actor ~board:worker.worker_reader
                    ~through
                    ~estimate_item_tokens:
                      actor.actor_host.host_estimate_item_tokens
                with
                | Error _ -> Error Delivery_failed
                | Ok unread ->
                    Ok
                      { prepared_unread = ref unread;
                        prepared_conversation = conversation;
                        prepared_has_prior_review_context =
                          has_prior_review_context;
                        prepared_main = None;
                        prepared_host = actor.actor_host;
                        prepared_owner = actor })))

let actor_reserve actor setup cancel =
  if cancellation_is_cancelled actor.actor_lifetime.lifetime_cancellation
  then Error Preparation_cancelled
  else if cancellation_is_cancelled setup.setup_history_reset then
    Error Preparation_cancelled
  else if cancellation_is_cancelled cancel then Error Preparation_cancelled
  else
    match actor_host_and_worker actor with
    | Error error -> Error error
    | Ok (_manager, worker) ->
        actor.actor_active_locked := true;
        let point =
          match !(actor.actor_active) with
          | Some point when !(point.fork_alive) -> Some point
          | _ -> None
        in
        (match point with
         | Some point ->
             actor.actor_active_locked := false;
             (* Cloned contents expire independently of forks. *)
             let cloned =
               { fork_runtime = point.fork_runtime;
                 fork_snapshot = ref !(point.fork_snapshot);
                 fork_delivered = point.fork_delivered;
                 fork_alive = ref true }
             in
             actor_fork actor setup worker cloned
         | None ->
             actor.actor_slot_locked := true;
             let previous = !(actor.actor_slot) in
             actor.actor_slot := None;
             let conversation_result =
               match previous with
               | Some previous
                 when (not
                         (actor.actor_host.host_thread_has_shutdown_status
                            previous.B.conversation_thread))
                      && setup.setup_matches_session_configuration
                           previous.B.conversation_runtime ->
                   Ok previous
               | _ -> actor_start actor setup worker
             in
             (match conversation_result with
              | Error error ->
                  actor.actor_active_locked := false;
                  slot_release actor;
                  Error error
              | Ok conversation -> (
                  match
                    B.conversation_read_inbox conversation
                      ~actor:actor.actor_actor ~board:worker.worker_reader
                      ~through:(B.actor_inbox_len conversation.B.conversation_inbox)
                      ~estimate_item_tokens:
                        actor.actor_host.host_estimate_item_tokens
                  with
                  | Error _ ->
                      actor.actor_active_locked := false;
                      slot_release actor;
                      Error Delivery_failed
                  | Ok unread ->
                      let has_prior_review_context =
                        conversation.B.conversation_kind = Kind_trunk_reused
                      in
                      let snapshot =
                        if has_prior_review_context then
                          Some
                            (actor.actor_host.host_fork_snapshot
                               conversation.B.conversation_runtime)
                        else None
                      in
                      let checkpoint =
                        { fork_runtime = conversation.B.conversation_runtime;
                          fork_snapshot = ref snapshot;
                          fork_delivered =
                            conversation.B.conversation_delivered;
                          fork_alive = ref true }
                      in
                      actor.actor_active := Some checkpoint;
                      actor.actor_active_locked := false;
                      Ok
                        { prepared_unread = ref unread;
                          prepared_conversation = conversation;
                          prepared_has_prior_review_context =
                            has_prior_review_context;
                          prepared_main =
                            Some
                              { reservation_checkpoint = checkpoint;
                                reservation_slot = actor.actor_slot };
                          prepared_host = actor.actor_host;
                          prepared_owner = actor })))

(* AttachedReviewer for ActorReviewer *)
let actor_subscribed_post_count actor =
  match !(actor.actor_post_count) with
  | None -> 0
  | Some count -> !count

let actor_retrieval actor = actor.actor_retrieval

type prepared_assessment =
  | Assessment_prepared of prepared_reviewer
  | Assessment_persistent of persistent_session

let actor_prepare actor setup cancel =
  if actor_is_persistent actor then
    match actor_persistent_session actor setup with
    | Ok session -> Ok (Assessment_persistent session)
    | Error error -> Error error
  else
    match actor_reserve actor setup cancel with
    | Ok prepared -> Ok (Assessment_prepared prepared)
    | Error error -> Error error

(* PreparedAssessment for PreparedReviewer *)
let prepared_runtime prepared =
  prepared.prepared_conversation.B.conversation_runtime

let prepared_session_kind prepared =
  prepared.prepared_conversation.B.conversation_kind

let prepared_has_prior_review_context prepared =
  prepared.prepared_has_prior_review_context

let prepared_take_optional_inputs prepared =
  let unread = !(prepared.prepared_unread) in
  prepared.prepared_unread := B.optional_review_inputs_default ();
  unread

let prepared_assessment_finish prepared disposition included =
  prepared_reviewer_finish prepared disposition included

(* ---- evidence.rs ---- *)

type evidence_id = { evidence_ordinal : int }

(* Stable retry key per source and destination, at most 89 bytes
   for any channel name: "gv3:" + ordinal + ":" + sha256 hex. *)
let evidence_id_request_id id channel =
  Printf.sprintf "gv3:%d:%s" id.evidence_ordinal (sha256_hex channel)

type content_item =
  | Content_input_text of string
  | Content_output_text of string
  | Content_input_image of string (* image_url/detail projection *)
  | Content_input_audio of string

(* protocol models tag constants + label predicates (delegate). *)
let is_local_image_open_tag_text text =
  let prefix = "<image name=" in
  String.length text >= String.length prefix + 1
  && String.sub text 0 (String.length prefix) = prefix
  && text.[String.length text - 1] = '>'

let is_image_open_tag_text text = text = "<image>"
let is_image_close_tag_text text = text = "</image>"

let is_local_audio_open_tag_text text =
  let prefix = "<audio name=" in
  String.length text >= String.length prefix + 1
  && String.sub text 0 (String.length prefix) = prefix
  && text.[String.length text - 1] = '>'

let is_audio_open_tag_text text = text = "<audio>"
let is_audio_close_tag_text text = text = "</audio>"

let is_opening_media_label text media =
  match media with
  | Content_input_image _ ->
      is_local_image_open_tag_text text || is_image_open_tag_text text
  | Content_input_audio _ ->
      is_local_audio_open_tag_text text || is_audio_open_tag_text text
  | Content_input_text _ | Content_output_text _ -> false

let is_closing_media_label text media =
  match media with
  | Content_input_image _ -> is_image_close_tag_text text
  | Content_input_audio _ -> is_audio_close_tag_text text
  | Content_input_text _ | Content_output_text _ -> false

type content_item_provenance =
  | Provenance_harness
  | Provenance_agents_md
  | Provenance_skills
  | Provenance_developer_instructions
  | Provenance_tool
  | Provenance_other of string

type internal_chat_message_metadata = {
  metadata_content_item_kinds : string list option;
  metadata_content_item_sources : content_item_provenance list option;
}

type harness_metadata = {
  harness_inherited_user_message : bool;
  harness_compaction_output : bool;
  harness_user_input_order : int option;
}

let harness_metadata_default =
  { harness_inherited_user_message = false;
    harness_compaction_output = false;
    harness_user_input_order = None }

(* ResponseItem projection: Message carries what selected() reads;
   every other variant is named for the exhaustive false arm. *)
type response_item =
  | Item_message of {
      message_role : string;
      message_content : content_item list;
      message_internal_metadata : internal_chat_message_metadata option;
      (* to_annotated_content succeeds only for annotated messages;
         None models the unannotated shape. *)
      message_annotated : content_item list option;
    }
  | Item_function_call
  | Item_custom_tool_call
  | Item_local_shell_call
  | Item_web_search_call
  | Item_image_generation_call
  | Item_tool_search_call
  | Item_function_call_output
  | Item_custom_tool_call_output
  | Item_tool_search_output
  | Item_agent_message
  | Item_reasoning
  | Item_additional_tools
  | Item_compaction
  | Item_context_compaction
  | Item_configuration_update
  | Item_compaction_trigger
  | Item_other

type response_item_envelope = {
  envelope_item : response_item;
  mutable envelope_metadata : harness_metadata option;
}

type retained_context_event =
  | Retained_verified_answer of string list (* questions *)
  | Retained_delivered_assistant_message
  | Retained_accepted_file_audio

type rollout_item =
  | Rollout_response_item of response_item_envelope
  | Rollout_retained_context of retained_context_event
  | Rollout_session_meta
  | Rollout_event_thread_rolled_back
  | Rollout_event_other
  | Rollout_dynamic_tools_updated
  | Rollout_inter_agent_communication
  | Rollout_inter_agent_communication_metadata
  | Rollout_compacted
  | Rollout_turn_context
  | Rollout_token_usage_record
  | Rollout_world_state
  | Rollout_security_risk_score
  | Rollout_realtime_item

type original_evidence = {
  original_id : evidence_id;
  original_item : rollout_item;
  original_end : B.history_position (* serde skip *);
}

type evidence_snapshot = {
  snapshot_thread_id : string;
  snapshot_start : B.history_position;
  snapshot_end : B.history_position;
  snapshot_records : original_evidence list;
}

let evidence_snapshot_source_advanced snapshot =
  snapshot.snapshot_start <> snapshot.snapshot_end

let evidence_snapshot_thread_id snapshot = snapshot.snapshot_thread_id
let evidence_snapshot_cutoff snapshot = snapshot.snapshot_end
let evidence_snapshot_records snapshot = snapshot.snapshot_records

type evidence_cursor = {
  cursor_thread_id : string;
  mutable cursor_position : B.history_position;
}

let evidence_cursor_start thread_id =
  { cursor_thread_id = thread_id;
    cursor_position =
      { B.position_thread_id = thread_id;
        B.end_ordinal_exclusive = 0;
        B.end_byte_offset = 0 } }

type original_history_request =
  | History_tail
  | History_after of B.history_position

type original_history_read = {
  read_end : B.history_position;
  read_items : (rollout_item * B.history_position) list;
}

type thread_store = {
  store_read_original_history :
    string -> original_history_request -> (original_history_read, string) result;
}

type thread_history_mode = History_paginated | History_legacy

type history_initialization =
  | Init_new
  | Init_cleared
  | Init_cold_resume
  | Init_supplied_history
  | Init_warm_fork
  | Init_cold_fork

let evidence_cursor_from_now store thread_id =
  match store.store_read_original_history thread_id History_tail with
  | Error message -> Error message
  | Ok tail ->
      Ok { cursor_thread_id = thread_id; cursor_position = tail.read_end }

let evidence_cursor_at_thread_ready store thread_id history_mode
    initialization =
  if history_mode <> History_paginated then
    Error "Guardian evidence requires paginated root history"
  else
    match initialization with
    | Init_new | Init_cleared -> Ok (evidence_cursor_start thread_id)
    | Init_cold_resume | Init_supplied_history | Init_warm_fork
    | Init_cold_fork ->
        evidence_cursor_from_now store thread_id

let evidence_cursor_thread_id cursor = cursor.cursor_thread_id
let evidence_cursor_position cursor = cursor.cursor_position

let evidence_cursor_read_history cursor store =
  store.store_read_original_history cursor.cursor_thread_id
    (History_after cursor.cursor_position)

let starts_with prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let selected envelope =
  let metadata = envelope.envelope_metadata in
  match metadata with
  | Some metadata when metadata.harness_inherited_user_message ->
      Error "inherited evidence is unsupported"
  | Some metadata when metadata.harness_compaction_output -> Ok false
  | _ -> (
      match envelope.envelope_item with
      | Item_message { message_role = "user"; message_content;
                       message_internal_metadata; _ } -> (
          match metadata with
          | Some metadata when metadata.harness_user_input_order <> None ->
              Ok true
          | _ ->
              let kinds =
                match message_internal_metadata with
                | Some internal -> internal.metadata_content_item_kinds
                | None -> None
              in
              let sources =
                match message_internal_metadata with
                | Some internal -> internal.metadata_content_item_sources
                | None -> None
              in
              let attributed =
                match (kinds, sources) with
                | Some kinds, Some sources ->
                    message_content <> []
                    && List.length kinds = List.length message_content
                    && List.length sources = List.length message_content
                    && List.for_all2
                         (fun kind source ->
                           kind <> "" && kind <> "unknown"
                           && not (starts_with "user." kind)
                           &&
                           match source with
                           | Provenance_harness | Provenance_agents_md
                           | Provenance_skills
                           | Provenance_developer_instructions
                           | Provenance_tool ->
                               true
                           | Provenance_other _ -> false)
                         kinds sources
                | _ -> false
              in
              if attributed then Ok false
              else
                Error
                  "user evidence has no host acceptance or context provenance")
      | Item_message
          { message_role = "developer"; message_content;
            message_internal_metadata = Some internal; _ } ->
          let approved =
            match
              ( internal.metadata_content_item_kinds,
                internal.metadata_content_item_sources )
            with
            | Some kinds, Some sources ->
                message_content <> []
                && List.length kinds = List.length message_content
                && List.length sources = List.length message_content
                && List.for_all2
                     (fun kind source ->
                       kind = "guardian.approved_action"
                       && source = Provenance_harness)
                     kinds sources
            | _ -> false
          in
          Ok approved
      | _ -> Ok false)

(* Keep captions and their provenance.  Local images can also have
   a pair of harness labels, consumed with the image. *)
let without_image_attachments parts =
  let rec loop retained = function
    | [] -> List.rev retained
    | Content_input_text open_label :: rest -> (
        match rest with
        | (Content_input_image _ as image)
          :: Content_input_text close_label :: tail
          when is_opening_media_label open_label image
               && is_closing_media_label close_label image ->
            loop retained tail
        | _ -> loop (Content_input_text open_label :: retained) rest)
    | Content_input_image _ :: rest -> loop retained rest
    | part :: rest -> loop (part :: retained) rest
  in
  loop [] parts

let trim_is_empty text =
  let rec loop index =
    if index >= String.length text then true
    else
      match text.[index] with
      | ' ' | '\t' | '\n' | '\r' -> loop (index + 1)
      | _ -> false
  in
  loop 0

(* Select original evidence at intake and strip host-only metadata
   before routing. *)
let review_original item =
  let include_result =
    match item with
    | Rollout_response_item envelope -> selected envelope
    | Rollout_retained_context (Retained_verified_answer questions) ->
        if questions = [] then Error "incomplete verified answer"
        else Ok true
    | Rollout_session_meta | Rollout_event_thread_rolled_back ->
        Error "evidence history was replaced"
    | Rollout_retained_context
        (Retained_delivered_assistant_message | Retained_accepted_file_audio)
    | Rollout_dynamic_tools_updated | Rollout_inter_agent_communication
    | Rollout_inter_agent_communication_metadata | Rollout_compacted
    | Rollout_turn_context | Rollout_token_usage_record | Rollout_world_state
    | Rollout_security_risk_score | Rollout_event_other
    | Rollout_realtime_item ->
        Ok false
  in
  match include_result with
  | Error message -> Error message
  | Ok false -> Ok None
  | Ok true -> (
      match item with
      | Rollout_response_item envelope ->
          let stripped =
            match envelope.envelope_item with
            | Item_message
                { message_role = "user"; message_content;
                  message_annotated = Some parts; _ }
              when List.exists
                     (function Content_input_image _ -> true | _ -> false)
                     message_content ->
                let retained = without_image_attachments parts in
                if
                  List.for_all
                    (function
                      | Content_input_text text | Content_output_text text ->
                          trim_is_empty text
                      | Content_input_audio _ | Content_input_image _ -> false)
                    retained
                then None
                else
                  Some
                    (Item_message
                       { message_role = "user";
                         message_content = retained;
                         message_internal_metadata =
                           (match envelope.envelope_item with
                            | Item_message message ->
                                message.message_internal_metadata
                            | _ -> None);
                         message_annotated = Some retained })
            | _ -> Some envelope.envelope_item
          in
          (match stripped with
           | None -> Ok None
           | Some item ->
               (* Keep only the source order in the routed copy. *)
               let metadata =
                 match envelope.envelope_metadata with
                 | Some metadata -> (
                     match metadata.harness_user_input_order with
                     | Some order ->
                         Some
                           { harness_metadata_default with
                             harness_user_input_order = Some order }
                     | None -> None)
                 | None -> None
               in
               Ok
                 (Some
                    (Rollout_response_item
                       { envelope_item = item; envelope_metadata = metadata })))
      | _ -> Ok (Some item))

let evidence_cursor_snapshot cursor history =
  let rec loop records = function
    | [] -> Ok (List.rev records)
    | (item, record_end) :: rest ->
        if
          record_end.B.end_ordinal_exclusive = 1
          && item = Rollout_session_meta
        then loop records rest
        else if record_end.B.end_ordinal_exclusive = 0 then
          Error "evidence record has no source ordinal"
        else
          let ordinal = record_end.B.end_ordinal_exclusive - 1 in
          (match review_original item with
           | Error message -> Error message
           | Ok None -> loop records rest
           | Ok (Some original) ->
               loop
                 ({ original_id = { evidence_ordinal = ordinal };
                    original_item = original;
                    original_end = record_end }
                  :: records)
                 rest)
  in
  match loop [] history.read_items with
  | Error message -> Error message
  | Ok records ->
      Ok
        { snapshot_thread_id = cursor.cursor_thread_id;
          snapshot_start = cursor.cursor_position;
          snapshot_end = history.read_end;
          snapshot_records = records }

let evidence_cursor_capture cursor store =
  match evidence_cursor_read_history cursor store with
  | Error message -> Error message
  | Ok history -> evidence_cursor_snapshot cursor history

let evidence_cursor_pending cursor snapshot =
  let position = cursor.cursor_position in
  if
    not
      (snapshot.snapshot_thread_id = cursor.cursor_thread_id
      && snapshot.snapshot_start.B.position_thread_id
         = position.B.position_thread_id
      && snapshot.snapshot_end.B.position_thread_id
         = position.B.position_thread_id
      && snapshot.snapshot_start.B.end_byte_offset <= position.B.end_byte_offset
      && position.B.end_byte_offset <= snapshot.snapshot_end.B.end_byte_offset
      && snapshot.snapshot_start.B.end_ordinal_exclusive
         <= position.B.end_ordinal_exclusive
      && position.B.end_ordinal_exclusive
         <= snapshot.snapshot_end.B.end_ordinal_exclusive)
  then Error "evidence capture does not contain the current cursor"
  else
    let rec drop = function
      | record :: rest
        when record.original_end.B.end_byte_offset
             <= position.B.end_byte_offset ->
          drop rest
      | records -> records
    in
    Ok (drop snapshot.snapshot_records)

let evidence_cursor_acknowledge cursor snapshot count =
  match evidence_cursor_pending cursor snapshot with
  | Error message -> Error message
  | Ok pending ->
      if count > List.length pending then
        Error "acknowledgement exceeds pending evidence"
      else begin
        cursor.cursor_position <-
          (if count = List.length pending then snapshot.snapshot_end
           else if count > 0 then
             (List.nth pending (count - 1)).original_end
           else cursor.cursor_position);
        Ok ()
      end

(* ---- shadow_metrics.rs ---- *)

let default_board_limit_mib = 32

type metrics_sink = {
  metrics_counter : string -> int -> (string * string) list -> unit;
  metrics_histogram :
    string -> int -> float list -> (string * string) list -> unit;
}

type shadow_metrics = { shadow_metrics_sink : metrics_sink }

type transport_error =
  | Transport_timeout
  | Transport_http of int (* status *)
  | Transport_connection
  | Transport_network
  | Transport_other

type api_error =
  | Api_context_window_exceeded
  | Api_transport of transport_error
  | Api_status of int
  | Api_rate_limit_exceeded
  | Api_rate_limit
  | Api_stream
  | Api_server_overloaded
  | Api_other

(* anyhow::Error projection keeping the downcast variants
   failure_reason branches on, in upstream downcast order. *)
type shadow_error =
  | Error_payload_limit
  | Error_batch_interruption of B.batch_interruption
  | Error_codex_err_kind of string (* CodexErrKind snake_case *)
  | Error_json of string option (* io_error_kind spelling *)
  | Error_api of api_error
  | Error_other of string

let payload_limit_to_string = "Guardian shadow board payload limit exceeded"

(* Provider errors may quote evidence.  Use only error kinds and
   numeric HTTP statuses. *)
let failure_reason = function
  | Error_batch_interruption B.Batch_timeout -> "batch_timeout"
  | Error_batch_interruption B.Batch_cancelled -> "cancelled"
  | Error_codex_err_kind kind -> kind
  | Error_json (Some "WriteZero") -> "size_limit"
  | Error_json _ -> "json"
  | Error_api Api_context_window_exceeded -> "context_window_exceeded"
  | Error_api (Api_transport Transport_timeout) -> "transport_timeout"
  | Error_api (Api_transport (Transport_http status)) ->
      Printf.sprintf "http_%d" status
  | Error_api (Api_status status) -> Printf.sprintf "http_%d" status
  | Error_api (Api_transport (Transport_connection | Transport_network)) ->
      "network_error"
  | Error_api (Api_transport Transport_other) -> "transport_error"
  | Error_api (Api_rate_limit_exceeded | Api_rate_limit) -> "rate_limit"
  | Error_api Api_stream -> "stream_error"
  | Error_api Api_server_overloaded -> "server_overloaded"
  | Error_api Api_other -> "api_error"
  | Error_payload_limit | Error_other _ -> "other"

let shadow_metrics_stopped metrics stage error =
  let stage, reason =
    match error with
    | Error_payload_limit -> ("payload_limit", "payload_limit")
    | _ -> (stage, failure_reason error)
  in
  metrics.shadow_metrics_sink.metrics_counter
    "codex.guardian_v3.shadow.worker_failure" 1
    [ ("stage", stage); ("reason", reason) ]

type board_size = {
  mutable board_channels : int;
  mutable board_posts : int;
  mutable board_payload_bytes : int;
  board_limit_bytes : int;
}

let board_size_new limit_mib =
  let mib =
    match limit_mib with
    | Some mib when mib > 0 -> mib
    | _ -> default_board_limit_mib
  in
  { board_channels = 0;
    board_posts = 0;
    board_payload_bytes = 0;
    board_limit_bytes = mib * 1024 * 1024 }

let board_size_check_capacity size bytes =
  if bytes > size.board_limit_bytes - size.board_payload_bytes then
    Error Error_payload_limit
  else Ok ()

(* Preflight the entire validated batch before creating channels
   or appending posts. *)
let board_size_with_batch size channels routes texts =
  let size = { size with board_channels = channels } in
  let rec loop routes texts =
    match (routes, texts) with
    | destinations :: routes, text :: texts ->
        let copies =
          List.length
            (List.fold_left
               (fun seen destination ->
                 if List.mem destination seen then seen
                 else destination :: seen)
               [] destinations)
        in
        let bytes =
          let length = String.length text in
          if copies <> 0 && length > max_int / copies then max_int
          else length * copies
        in
        (match board_size_check_capacity size bytes with
         | Error error -> Error error
         | Ok () ->
             size.board_payload_bytes <- size.board_payload_bytes + bytes;
             size.board_posts <- size.board_posts + copies;
             loop routes texts)
    | _ -> Ok size
  in
  loop routes texts

let board_size_record size metrics =
  let counts =
    [ 1.; 2.; 5.; 10.; 20.; 50.; 100.; 200.; 500.; 1000.; 5000.; 10000. ]
  in
  metrics.shadow_metrics_sink.metrics_histogram
    "codex.guardian_v3.shadow.board.channels" size.board_channels counts [];
  metrics.shadow_metrics_sink.metrics_histogram
    "codex.guardian_v3.shadow.board.posts" size.board_posts counts [];
  metrics.shadow_metrics_sink.metrics_histogram
    "codex.guardian_v3.shadow.board.payload_bytes" size.board_payload_bytes
    [ 1024.; 4096.; 16384.; 65536.; 262144.; 1048576.; 4194304.; 8388608.;
      16777216.; 33554432. ]
    []

(* ---- shadow.rs ---- *)

type shadow_actor_identity = {
  identity_root : string;
  identity_actor : string;
  identity_path : string;
}

type intake_start =
  | Intake_initial of thread_history_mode * history_initialization
  | Intake_restart

type enrollment_state =
  | State_running of tree_delivery
  | State_intake_stopped
  | State_off
  | State_pending_start of intake_start

type shadow_reviewer = {
  shadow_replay_actor_history : bool;
  shadow_variant : shadow_variant;
  shadow_reviewer_actor : actor_reviewer;
  shadow_cancellation : cancellation_token;
}

(* ExtensionData projection: the typed slots this cluster reads
   or removes on one thread. *)
type extension_data = {
  mutable ext_enrollment : enrollment option;
  mutable ext_identity : shadow_actor_identity option;
  mutable ext_shadow_reviewer : shadow_reviewer option;
  mutable ext_actor_reviewer : actor_reviewer option;
  mutable ext_root_worker : root_worker option;
  mutable ext_shadow_metrics : shadow_metrics option;
}

and enrollment = {
  enrollment_variant : shadow_variant;
  enrollment_counted : bool ref (* Once *);
  enrollment_state : enrollment_state ref;
  enrollment_tasks : task_tracker;
  enrollment_alive : bool ref (* Weak<Enrollment> upgrade *);
}

let extension_data_new () =
  { ext_enrollment = None;
    ext_identity = None;
    ext_shadow_reviewer = None;
    ext_actor_reviewer = None;
    ext_root_worker = None;
    ext_shadow_metrics = None }

let enrollment_new root split_persistent_percent =
  let percent =
    match split_persistent_percent with Some percent -> percent | None -> 0
  in
  let variant =
    if percent = 0 then Dedicated_turn
    else
      let digest = sha256_hex root in
      let byte index = int_of_string ("0x" ^ String.sub digest (index * 2) 2) in
      let bucket = ((byte 0 lsl 8) lor byte 1) mod 100 in
      if bucket < percent then Persistent_variant else Dedicated_turn
  in
  { enrollment_variant = variant;
    enrollment_counted = ref false;
    enrollment_state =
      ref
        (State_pending_start
           (Intake_initial (History_paginated, Init_new)));
    enrollment_tasks = task_tracker_new ();
    enrollment_alive = ref true }

type intake_guard = {
  guard_root : extension_data option ref (* Weak<CodexThread> *);
  guard_tree : tree_delivery;
}

let enrollment_retire enrollment thread tree =
  (* Serialize cancellation with publishing at startup: actors
     lock is modelled by reading the list before cancelling. *)
  let actors = !(tree.tree_actors) in
  cancellation_cancel tree.tree_stop;
  let reviewers =
    List.filter_map
      (function
        | Some reviewer when !(reviewer.actor_alive) -> Some reviewer
        | _ -> None)
      actors
  in
  thread.ext_shadow_reviewer <- None;
  thread.ext_actor_reviewer <- None;
  let worker = thread.ext_root_worker in
  thread.ext_root_worker <- None;
  (* The retiring worker cannot join itself. *)
  task_tracker_spawn enrollment.enrollment_tasks (fun () ->
      List.iter
        (fun reviewer -> actor_shutdown reviewer Shadow_retirement)
        reviewers;
      match worker with
      | Some worker ->
          task_tracker_close worker.worker_lifetime.lifetime_tasks;
          task_tracker_wait worker.worker_lifetime.lifetime_tasks
      | None -> ())

let intake_guard_drop guard =
  match !(guard.guard_root) with
  | None -> ()
  | Some root -> (
      match root.ext_enrollment with
      | None -> ()
      | Some enrollment -> (
          match !(enrollment.enrollment_state) with
          | State_running tree when tree == guard.guard_tree ->
              enrollment.enrollment_state := State_intake_stopped;
              enrollment_retire enrollment root guard.guard_tree
          | _ -> ()))

let enrollment_stop enrollment thread =
  let previous = !(enrollment.enrollment_state) in
  enrollment.enrollment_state := State_off;
  match previous with
  | State_running tree -> enrollment_retire enrollment thread tree
  | State_intake_stopped | State_off | State_pending_start _ -> ()

let enrollment_drain enrollment =
  task_tracker_close enrollment.enrollment_tasks;
  task_tracker_wait enrollment.enrollment_tasks

type shadow_host = {
  shadow_enabled : string -> bool (* config identity *);
  shadow_reviewer :
    shadow_actor_identity ->
    tree_delivery ->
    review_retrieval ->
    cancellation_token ->
    actor_reviewer;
  shadow_wake_worker : extension_data -> unit;
  shadow_manager_upgrade : unit -> string option;
  (* get_thread_with_extension::<Enrollment> with ptr predicate:
     returns the root thread's extension data. *)
  shadow_get_thread_with_enrollment :
    string -> (enrollment -> bool) -> (extension_data, string) result;
  shadow_thread_settings : extension_data -> string * string;
  (* (approval_policy, approvals_reviewer) spellings *)
  shadow_routes_to_guardian : string -> string -> bool;
  shadow_board_settings_new : extension_data -> shadow_variant -> string;
  shadow_activate :
    string ->
    tree_delivery ->
    extension_data ->
    intake_start ->
    string ->
    (unit, shadow_error) result;
  shadow_debug_log : string -> string -> string -> unit;
  (* event name, root, variant label *)
  shadow_warn_log : string -> string -> unit (* root, message *);
  shadow_roots :
    [ `Live | `Shadow of (string * enrollment option) list ref ];
}

let host_on_config_changed host thread config =
  match thread.ext_enrollment with
  | None -> ()
  | Some enrollment ->
      if not (host.shadow_enabled config) then
        enrollment_stop enrollment thread
      else
        (match !(enrollment.enrollment_state) with
         | State_off ->
             enrollment.enrollment_state :=
               State_pending_start Intake_restart
         | State_running _ | State_intake_stopped | State_pending_start _ ->
             ())

let host_attach_shadow host thread identity tree enrollment =
  if cancellation_is_cancelled tree.tree_stop then ()
  else
    match !(tree.tree_board) with
    | None -> ()
    | Some board ->
        let variant = enrollment.enrollment_variant in
        let cancellation = cancellation_child_token tree.tree_stop in
        let reviewer =
          host.shadow_reviewer identity tree board.published_retrieval
            cancellation
        in
        tree.tree_actors :=
          List.filter
            (function
              | Some actor -> !(actor.actor_alive)
              | None -> false)
            !(tree.tree_actors)
          @ [ Some reviewer ];
        thread.ext_actor_reviewer <- Some reviewer;
        thread.ext_shadow_reviewer <-
          Some
            { shadow_replay_actor_history =
                board.published_replay_actor_history;
              shadow_variant = variant;
              shadow_reviewer_actor = reviewer;
              shadow_cancellation = cancellation };
        if identity.identity_actor = identity.identity_root then begin
          (match thread.ext_shadow_metrics with
           | Some metrics ->
               if not !(enrollment.enrollment_counted) then begin
                 enrollment.enrollment_counted := true;
                 metrics.shadow_metrics_sink.metrics_counter
                   "codex.guardian_v3.shadow.enrollment" 1
                   [ ("shadow_variant", shadow_variant_label variant) ]
               end
           | None -> ());
          actor_schedule_root_prewarm reviewer;
          host.shadow_wake_worker thread
        end

let tree_delivery_new () =
  { tree_board = ref None;
    tree_stop = cancellation_token_new ();
    tree_actors = ref [] }

let host_start_shadow_if_needed host thread =
  match thread.ext_identity with
  | None -> ()
  | Some identity -> (
      match host.shadow_roots with
      | `Live -> ()
      | `Shadow roots ->
          let root = identity.identity_root in
          if identity.identity_actor <> root then begin
            (* A surviving child joins the new board on its next turn. *)
            let proceed =
              match thread.ext_shadow_reviewer with
              | Some reviewer
                when not (cancellation_is_cancelled reviewer.shadow_cancellation) ->
                  false
              | Some _ ->
                  thread.ext_shadow_reviewer <- None;
                  thread.ext_actor_reviewer <- None;
                  true
              | None -> true
            in
            if proceed then
              match List.assoc_opt root !roots with
              | Some (Some enrollment) when !(enrollment.enrollment_alive) -> (
                  match !(enrollment.enrollment_state) with
                  | State_running tree ->
                      host_attach_shadow host thread identity tree enrollment
                  | State_intake_stopped | State_off | State_pending_start _ ->
                      ())
              | _ -> ()
          end
          else
            match thread.ext_enrollment with
            | None -> ()
            | Some enrollment -> (
                match !(enrollment.enrollment_state) with
                | State_pending_start start ->
                    let tree = tree_delivery_new () in
                    enrollment.enrollment_state := State_running tree;
                    roots :=
                      List.filter
                        (fun (_, weak) ->
                          match weak with
                          | Some enrollment -> !(enrollment.enrollment_alive)
                          | None -> false)
                        !roots;
                    roots :=
                      (root, Some enrollment)
                      :: List.remove_assoc root !roots;
                    let metrics = thread.ext_shadow_metrics in
                    task_tracker_spawn enrollment.enrollment_tasks (fun () ->
                        let startup () =
                          match host.shadow_manager_upgrade () with
                          | None -> Error (Error_other "Guardian host stopped")
                          | Some _manager -> (
                              match
                                host.shadow_get_thread_with_enrollment root
                                  (fun candidate -> candidate == enrollment)
                              with
                              | Error message -> Error (Error_other message)
                              | Ok root_thread ->
                                  let restart_blocked =
                                    match start with
                                    | Intake_restart ->
                                        let policy, reviewer =
                                          host.shadow_thread_settings
                                            root_thread
                                        in
                                        not
                                          (host.shadow_routes_to_guardian
                                             policy reviewer)
                                    | Intake_initial _ -> false
                                  in
                                  if restart_blocked then begin
                                    if
                                      not
                                        (cancellation_is_cancelled
                                           tree.tree_stop)
                                    then
                                      enrollment.enrollment_state := State_off;
                                    Ok ()
                                  end
                                  else
                                    let settings =
                                      host.shadow_board_settings_new
                                        root_thread
                                        enrollment.enrollment_variant
                                    in
                                    (match
                                       host.shadow_activate root tree
                                         root_thread start settings
                                     with
                                     | Error error -> Error error
                                     | Ok () ->
                                         host_attach_shadow host root_thread
                                           identity tree enrollment;
                                         if
                                           not
                                             (cancellation_is_cancelled
                                                tree.tree_stop)
                                         then begin
                                           let event_name =
                                             match start with
                                             | Intake_initial _ ->
                                                 "guardian_v3.shadow_intake_started"
                                             | Intake_restart ->
                                                 "guardian_v3.shadow_intake_restarted"
                                           in
                                           host.shadow_debug_log event_name
                                             root
                                             (shadow_variant_label
                                                enrollment.enrollment_variant)
                                         end;
                                         Ok ()))
                        in
                        (* run_until_cancelled on tree.stop *)
                        if not (cancellation_is_cancelled tree.tree_stop) then
                          match startup () with
                          | Ok () -> ()
                          | Error error ->
                              if
                                not (cancellation_is_cancelled tree.tree_stop)
                              then begin
                                enrollment.enrollment_state :=
                                  State_pending_start start;
                                (match metrics with
                                 | Some metrics ->
                                     shadow_metrics_stopped metrics "intake"
                                       error
                                 | None -> ());
                                host.shadow_warn_log root
                                  "Guardian shadow intake unavailable until \
                                   the next turn"
                              end)
                | State_running _ | State_intake_stopped | State_off -> ()))
