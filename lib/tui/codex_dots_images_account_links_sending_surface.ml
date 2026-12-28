(* Dot room image previews/uploads, account lifecycle,
   task/automation link resolution and ordered sending
   surface.  Upstream: app/dots/images.rs (8 residual
   declarations), app/dots/account.rs (7), app/dots/links.rs
   (7) and app/dots/sending.rs (7) non-test bodies at
   52baeae.  Host client/transport effects are explicit
   plans; cache bounds, guard order and wording follow
   upstream.  ococ overlap: mini message shapes registered
   only; Dot room policy is codex surface. *)

(* Upstream declarations transcribed: MAX_PREVIEWS, request_dot_previews, finish_dot_preview,
   prune_preview_names, upload_images, report_progress, uploading,
   update_upload, check_queued_login, close_room, dot_is_active,
   revoke_dot_access, restart_dot_subscription, recheck_dot_login,
   forget_dot_login, REFRESH_INTERVAL, cancel_refresh, embedded_task,
   has_automation, decorate_automations, resolve_automations,
   resolve_dot_links, reconcile_dot_retry_draft, restore_next_dot_send,
   confirm_send, retain_unconfirmed_sends,
   retain_unconfirmed_dot_sends, send_dot_message, finish_dot_send *)

(* ---- app/dots/images.rs ---- *)

let max_previews = 64
let max_preview_jobs = 2

type previews = {
  pv_files : (string * string option) list; (* id, name *)
  pv_names : (string * string) list;
  pv_names_changed : bool;
  pv_failed : string list;
  pv_jobs : (string * string) list; (* id, job *)
  pv_order : string list;
}

let empty_previews =
  { pv_files = []; pv_names = []; pv_names_changed = false;
    pv_failed = []; pv_jobs = []; pv_order = [] }

let previews_pause previews =
  { previews with pv_jobs = []; pv_failed = [] }

(* insert: a recovered upload cancels the in-flight job;
   failure marks the id; success moves it to the newest
   end and evicts beyond 64, keeping the evicted name as a
   label for history that holds only a file id. *)
let previews_insert previews ~id ~preview_name ~has_preview =
  let previews =
    { previews with
      pv_jobs = List.remove_assoc id previews.pv_jobs }
  in
  if not has_preview then
    { previews with
      pv_failed =
        (if List.mem id previews.pv_failed then previews.pv_failed
         else id :: previews.pv_failed) }
  else
    let order =
      List.filter (fun key -> key <> id) previews.pv_order @ [ id ]
    in
    let names =
      if preview_name <> None then
        List.remove_assoc id previews.pv_names
      else previews.pv_names
    in
    let files =
      (id, preview_name) :: List.remove_assoc id previews.pv_files
    in
    let previews =
      { previews with
        pv_failed = List.filter (fun f -> f <> id) previews.pv_failed;
        pv_order = order; pv_names = names; pv_files = files }
    in
    if List.length order > max_previews then
      match order with
      | old :: rest ->
          let evicted_name =
            match List.assoc_opt old files with
            | Some name -> name
            | None -> None
          in
          { previews with
            pv_order = rest;
            pv_files = List.remove_assoc old files;
            pv_names =
              (match evicted_name with
               | Some name -> (old, name) :: previews.pv_names
               | None -> previews.pv_names);
            pv_names_changed =
              previews.pv_names_changed || evicted_name <> None }
      | [] -> previews
    else previews

(* request_dot_previews gates: active Dot, current room
   matches the widget, visible files only from an owned
   screen or transcript overlay with no modal/popup and no
   covering panel.  Misses stay while visible without
   consuming the raster budget; at most 64 visible, two
   concurrent jobs, cached ids refresh recency. *)
let request_dot_previews_gate ~active ~room_matches ~visible_source =
  active && room_matches && visible_source <> `Hidden

let preview_request_plan previews ~visible =
  let failed =
    if List.length previews.pv_failed > max_previews then
      List.filter (fun id -> List.mem id visible) previews.pv_failed
    else previews.pv_failed
  in
  let visible =
    visible
    |> List.filter (fun id -> not (List.mem id failed))
    |> List.fold_left
         (fun acc id -> if List.mem id acc then acc else acc @ [ id ])
         []
  in
  let visible =
    let rec take n = function
      | [] -> []
      | x :: xs -> if n = 0 then [] else x :: take (n - 1) xs
    in
    take max_previews visible
  in
  let jobs =
    List.filter (fun (id, _) -> List.mem id visible) previews.pv_jobs
  in
  let rec plan running = function
    | [] -> []
    | id :: rest ->
        if List.mem_assoc id previews.pv_files then
          `Refresh_recency id :: plan running rest
        else if running >= max_preview_jobs
                || List.mem_assoc id jobs
        then plan running rest
        else `Download id :: plan (running + 1) rest
  in
  plan (List.length jobs) visible

(* finish_dot_preview: only the still-current job for the
   visible room lands; a label-only result records the
   name and still inserts a failure marker for pixels. *)
let finish_dot_preview_gate ~room_matches ~job_matches =
  room_matches && job_matches

type received_file = Received_image | Received_label of string
  | Received_none

let finish_dot_preview previews ~id received =
  match received with
  | Received_image ->
      previews_insert previews ~id ~preview_name:None
        ~has_preview:true
  | Received_label name ->
      let previews =
        { previews with
          pv_names = (id, name) :: List.remove_assoc id previews.pv_names;
          pv_names_changed = true }
      in
      previews_insert previews ~id ~preview_name:None
        ~has_preview:false
  | Received_none ->
      previews_insert previews ~id ~preview_name:None
        ~has_preview:false

(* prune_preview_names: only when names changed; labels are
   bounded by unnamed file attachments still held in room
   messages and reply histories. *)
let prune_preview_names previews ~missing_ids =
  if not previews.pv_names_changed then previews
  else
    { previews with
      pv_names_changed = false;
      pv_names =
        List.filter
          (fun (id, _) -> List.mem id missing_ids)
          previews.pv_names }

(* caption strips image placeholder elements, then trims *)
let dot_caption ~text ~placeholders =
  let text =
    List.fold_left
      (fun acc placeholder ->
        let n = String.length placeholder in
        let rec strip s =
          let m = String.length s in
          let rec find i =
            if i + n > m then None
            else if String.sub s i n = placeholder then Some i
            else find (i + 1)
          in
          match find 0 with
          | None -> s
          | Some i ->
              strip
                (String.sub s 0 i
                 ^ String.sub s (i + n) (m - i - n))
        in
        if n = 0 then acc else strip acc)
      text placeholders
  in
  Codex_markdown_table_render.trim_whitespace text

(* upload_images: progress 0 first when images exist, each
   upload numbered from 1 in errors, progress after each;
   early pixels attach to the pending send, late pixels
   find the confirmed file. *)
let upload_images_plan ~image_count =
  if image_count = 0 then []
  else
    `Report_progress 0
    :: List.concat_map
         (fun i -> [ `Upload i; `Report_progress (i + 1) ])
         (List.init image_count (fun i -> i))

let upload_image_error ~index ~error =
  Printf.sprintf "Could not upload image %d: %s" (index + 1) error

(* report_progress persists each completed prefix for
   retry; a dropped confirmation cancels the send. *)
let dot_send_cancelled_error = "Dot send cancelled"

(* uploading label *)
let uploading ~image_count ~completed =
  match completed with
  | None when image_count > 0 -> Some "Queued"
  | Some done_ when done_ < image_count ->
      Some
        (Printf.sprintf "Uploading image %d of %d\xe2\x80\xa6"
           (done_ + 1) image_count)
  | _ -> None

(* update_upload: the just-completed image's preview moves
   into the cache; completion of all images verifies them
   and stamps the request id on the pending message. *)
let update_upload_decision ~completed ~image_count =
  ( (if completed > 0 then Some (completed - 1) else None),
    completed = image_count )

(* ---- app/dots/account.rs ---- *)

(* check_queued_login reuses every room's viewer first *)
let check_queued_login_plan ~room_count =
  (`Reuse_viewers room_count, `Check_login)

(* close_room releases history and workers; only
   same-account drafts (unconfirmed sends) survive. *)
let close_room_effects =
  [ `Drop_membership; `Retain_unconfirmed_sends;
    `Invalidate_history; `New_generation; `Reset_sync;
    `Clear_paging; `Clear_reply_histories; `Clear_reactions;
    `Clear_messages; `Reset_previews; `Reset_links;
    `Clear_viewer; `Clear_member; `Clear_before_bookmark ]

(* dot_is_active: room present and feature enabled --
   settings can disable one event before widget swap. *)
let dot_is_active ~has_room ~feature_enabled =
  has_room && feature_enabled

(* revoke_dot_access: cancel a matching opening job, drop
   directory/primary, leave+error when visible, else close
   quietly and resync. *)
let revoke_dot_access_plan ~opening_matches ~is_primary
    ~visible_room_matches =
  [ (if opening_matches then `Cancel_opening else `Keep_opening);
    `Remove_directory; `Repaint_overview;
    (if is_primary then `Clear_primary else `Keep_primary);
    (if visible_room_matches then `Leave_close_and_error
     else `Close_room_and_sync) ]

let dot_unavailable_message = "This Dot is unavailable."

(* restart_dot_subscription: closed rooms (no poll, no
   viewer) skip; pending reaction writes interrupt; link
   refresh cancels; disabled invalidates queued reads but
   keeps the unsent draft; enabled starts a subscription
   from saved offsets. *)
let restart_dot_subscription_plan ~has_poll ~viewer_empty ~enabled =
  if (not has_poll) && viewer_empty then `Skip_closed_room
  else if not enabled then
    `Invalidate_keep_draft
      [ `Interrupt_reactions; `Restart_sync; `Cancel_link_refresh;
        `New_generation; `Invalidate_history; `Clear_paging;
        `Pause_previews; `Observe_subscribed_gap;
        `Retain_unconfirmed_sends ]
  else
    `Subscribe
      [ `Interrupt_reactions; `Restart_sync; `Cancel_link_refresh;
        `Start_from_offsets ]

(* recheck_dot_login: directory resets, discovery reruns
   when the overview is selected, an opening job forces
   redraw, identity failure raises IdentityChanged. *)
let recheck_dot_login_plan ~overview_selected ~had_opening
    ~has_room =
  [ `Reset_directory; `Repaint_overview;
    (if overview_selected then `Discover else `No_discover);
    (if had_opening then `Request_redraw else `No_redraw);
    (if has_room then `Spawn_recheck else `No_recheck) ]

(* forget_dot_login: stale generations are ignored; a
   visible room leaves with guidance, all Dot state resets,
   discovery rechecks after the event. *)
let forget_dot_login_plan ~generation_known ~visible
    ~overview_selected =
  if not generation_known then `Ignore
  else
    `Forget
      [ (if visible then `Leave_close_with_info else `No_leave);
        `Reset_state; `Sync_side_thread; `Repaint_overview;
        (if overview_selected then `Discover else `No_discover) ]

let dot_connection_closed_message =
  "Your Dot connection closed. Use /dot to reconnect with the current account."

(* ---- app/dots/links.rs ---- *)

let refresh_interval_secs = 30
let link_lookup_concurrency = 4

(* cancel_refresh also resets automations *)
let cancel_refresh_effects =
  [ `Drop_job; `Clear_last_refresh; `Reset_automations ]

(* embedded_task: undeleted parent by the member, with
   automation ids, not being verified in a reply history. *)
let embedded_task_gate ~has_parent_content ~deleted ~author_is_member
    ~has_automation_ids ~verifying =
  has_parent_content && not deleted && author_is_member
  && has_automation_ids && not verifying

(* has_automation: own message with a resolved label *)
let has_automation ~author_is_member ~labels =
  author_is_member
  && List.exists (fun label -> label <> None) labels

(* decorate_automations stamps labels (or clears them) *)
let decorate_automations ~labels attachment_ids =
  List.map
    (fun id ->
      (id, match List.assoc_opt id labels with
           | Some label -> label
           | None -> None))
    attachment_ids

(* resolve_automations: one job at a time; fresh cache with
   all ids known skips; no ids skips; errors never display
   a partial list -- permanent failures complete with
   cleared labels, transient ones keep a saved reply. *)
let resolve_automations_decision ~job_running ~fresh ~all_known
    ~id_count =
  if job_running then `Already_running
  else if fresh && all_known then `Fresh_cache
  else if id_count = 0 then `No_ids
  else `Start_job

let automation_lookup_outcome ~error_kind ~status =
  match error_kind with
  | `Room_unavailable | `Login_changed -> `Complete_cleared
  | `Response_error
    when status >= 400 && status < 500 && status <> 408
         && status <> 429 ->
      `Complete_cleared
  | _ -> `Transient_cleared

(* resolve_dot_links: automations resolve independently;
   thread links refresh fully every 30s, otherwise only
   unresolved ids; a new-task lookup must not postpone the
   refresh stamp; lookups run 4-wide unordered. *)
let resolve_dot_links_plan ~room_matches ~job_running
    ~last_refresh_age_secs ~unresolved_count ~total_count =
  if not room_matches then `No_room
  else if job_running then `Automations_only
  else
    let full =
      match last_refresh_age_secs with
      | None -> true
      | Some age -> age >= refresh_interval_secs
    in
    let ids = if full then total_count else unresolved_count in
    if ids = 0 then `Automations_only
    else
      `Lookup
        (ids, full, link_lookup_concurrency)

(* ---- app/dots/sending.rs ---- *)

(* reconcile_dot_retry_draft: a confirmed retry (no local
   images, own message with the request id) clears the
   composer only when revision, reply and draft all still
   match exactly. *)
let reconcile_dot_retry_draft_gate ~room_matches ~no_local_images
    ~confirmed ~revision_matches ~reply_matches ~text_matches
    ~draft_empty =
  room_matches && no_local_images && confirmed && revision_matches
  && reply_matches && text_matches && draft_empty

(* restore_next_dot_send: empty composer, no reply, first
   restore-flagged retry; the flag clears before restore. *)
let restore_next_dot_send_gate ~room_matches ~composer_empty
    ~no_reply ~has_restore_retry =
  room_matches && composer_empty && no_reply && has_restore_retry

(* confirm_send: own confirmed request drops the pending
   send and, unless images are unverified, its retry. *)
let confirm_send_decision ~author_is_viewer ~request_matches
    ~unverified_images =
  if not (author_is_viewer && request_matches) then `Keep
  else if unverified_images then `Drop_pending_keep_retry
  else `Drop_pending_and_retry

(* retain_unconfirmed_sends: pause previews, fresh queue,
   pending retries keep original request ids so an accepted
   delivery deduplicates on retry. *)
let retain_unconfirmed_sends_effects =
  [ `Pause_previews; `Fresh_send_queue; `Drain_pending_to_retries ]

(* retain_unconfirmed_dot_sends across rooms also clears
   paging, cancels link refresh and bumps generation. *)
let retain_unconfirmed_dot_sends_effects =
  retain_unconfirmed_sends_effects
  @ [ `Clear_paging; `Cancel_link_refresh; `New_generation ]

(* send_dot_message decisions: an already-confirmed
   imageless retry just restores the next draft; previous
   retry matching is by request id when restored, else by
   identical draft+reply in an open room; closed room or
   missing reply target queues the retry (with guidance
   when visible); attempt id differs from request only
   when images upload. *)
let send_dot_message_decision ~has_images ~restored_confirmed
    ~closed ~missing_reply ~visible =
  if (not has_images) && restored_confirmed then
    `Already_confirmed_restore_next
  else if closed || missing_reply then
    if visible && missing_reply then `Queue_and_error_reply
    else `Queue_retry
  else `Queue_send

let reply_target_unavailable_message =
  "Reply target unavailable. Choose another message or press Esc to clear the reply."

let dot_connect_error = "Could not connect to Dot messaging"
let dot_account_changed_error = "The signed-in account changed"
let dot_delivery_unconfirmed_error = "Delivery unconfirmed"

let pending_message_id attempt = "local:" ^ attempt

(* finish_dot_send: unknown generation or attempt is
   ignored (history already confirmed); success appends,
   failure requeues the retry and reports where the draft
   went when visible. *)
let finish_dot_send_decision ~generation_known ~attempt_known
    ~succeeded ~visible ~restored =
  if not generation_known || not attempt_known then `Ignore
  else if succeeded then `Append_and_repaint
  else if not visible then `Requeue_quietly
  else
    `Requeue_and_report
      (if restored then "Your message is back in the composer."
       else "Your draft is queued behind the current draft.")
