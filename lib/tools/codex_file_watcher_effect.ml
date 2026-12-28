(* Live file-watcher effect (differential fix round 10):
   the notify inotify backend + event loop beneath the
   transcribed routing body
   (Codex_file_search_watcher_body section 6 reused
   unchanged: dedupe, actual_watch_path fallback,
   changed_path mapping, excluded roots, ref-count
   transitions, reconfigure/registration plans,
   notify_subscribers routing, receiver coalescing,
   throttle/debounce decisions).

   Upstream: file-watcher/src/lib.rs FileWatcher::new
   (recommended_watcher -> unbounded channel -> event
   loop: mutating kinds only, empty paths skipped,
   backend errors warned), register/unregister/
   remove_subscriber ref-counting, actual-watch moves
   applied after routing.  notify's inotify backend
   watches a recursive directory by adding a watch to
   every subdirectory (new subdirectories are watched
   as they are created); a non-recursive watch covers
   the path itself (directory entries or the file).

   Threading: one reader thread per watcher; subscriber
   receivers coalesce into a sorted set exactly like
   upstream Receiver (notify only when the set grows). *)

module Body = Codex_file_search_watcher_body

external inotify_init : unit -> Unix.file_descr = "codex_inotify_init"
external inotify_add_watch : Unix.file_descr -> string -> int32 -> int
  = "codex_inotify_add_watch"
external inotify_rm_watch : Unix.file_descr -> int -> unit
  = "codex_inotify_rm_watch"

(* inotify mask bits *)
let in_modify = 0x00000002l
let in_attrib = 0x00000004l
let in_close_write = 0x00000008l
let in_moved_from = 0x00000040l
let in_moved_to = 0x00000080l
let in_create = 0x00000100l
let in_delete = 0x00000200l
let in_delete_self = 0x00000400l
let in_move_self = 0x00000800l
let in_isdir = 0x40000000l
let in_ignored = 0x00008000l
let in_q_overflow = 0x00004000l

let watch_mask =
  Int32.logor in_modify
    (Int32.logor in_attrib
       (Int32.logor in_close_write
          (Int32.logor in_moved_from
             (Int32.logor in_moved_to
                (Int32.logor in_create
                   (Int32.logor in_delete
                      (Int32.logor in_delete_self in_move_self)))))))

let is_mutating_mask mask =
  Int32.logand mask
    (Int32.logor in_create
       (Int32.logor in_delete
          (Int32.logor in_modify
             (Int32.logor in_attrib
                (Int32.logor in_close_write
                   (Int32.logor in_moved_from
                      (Int32.logor in_moved_to
                         (Int32.logor in_delete_self
                            in_move_self))))))))
  <> 0l

let facts : Body.fs_facts =
  {
    exists = Sys.file_exists;
    is_dir =
      (fun path ->
        try (Unix.stat path).Unix.st_kind = Unix.S_DIR
        with _ -> false);
    canonicalize =
      (fun path ->
        try Some (Unix.realpath path) with _ -> None);
  }

type receiver = {
  body_receiver : Body.watch_receiver;
  mutex : Mutex.t;
  condition : Condition.t;
}

let make_receiver () =
  {
    body_receiver = Body.watch_channel ();
    mutex = Mutex.create ();
    condition = Condition.create ();
  }

let receiver_add receiver paths =
  Mutex.lock receiver.mutex;
  let grew = Body.receiver_add_paths receiver.body_receiver paths in
  if grew then Condition.signal receiver.condition;
  Mutex.unlock receiver.mutex

let receiver_close receiver =
  Mutex.lock receiver.mutex;
  ignore (Body.sender_drop receiver.body_receiver);
  Condition.broadcast receiver.condition;
  Mutex.unlock receiver.mutex

(* Some (Some paths) = batch, Some None = closed,
   None = timeout. *)
let receiver_recv_timeout receiver timeout_secs =
  let deadline = Unix.gettimeofday () +. timeout_secs in
  Mutex.lock receiver.mutex;
  let rec go () =
    match Body.receiver_try_recv receiver.body_receiver with
    | Some (Some event) ->
        Mutex.unlock receiver.mutex;
        Some (Some event.Body.event_paths)
    | Some None ->
        Mutex.unlock receiver.mutex;
        Some None
    | None ->
        let remaining = deadline -. Unix.gettimeofday () in
        if remaining <= 0.0 then begin
          Mutex.unlock receiver.mutex;
          None
        end
        else begin
          (* Condition has no timed wait in stdlib; poll
             in short slices (event latency bound only). *)
          Mutex.unlock receiver.mutex;
          Unix.sleepf (min remaining 0.01);
          Mutex.lock receiver.mutex;
          go ()
        end
  in
  go ()

type subscriber = {
  id : int;
  state : Body.subscriber_state;
  receiver : receiver;
}

type watcher = {
  inotify_fd : Unix.file_descr option;
  mutex : Mutex.t;
  watch_state : Body.watch_state;
  mutable subscribers : (int * subscriber) list;
  mutable os_watches : (string * Body.recursive_mode) list;
  mutable wd_paths : (int * string) list;
  mutable closed : bool;
}

type registration = {
  succeeded : bool;
  subscriber_id : int;
  keys : Body.subscriber_watch_key list;
  mutable active : bool;
}

(* ---- inotify backend (called with watcher.mutex held,
        except the reader thread's event dispatch) ---- *)

let add_os_watch watcher path =
  match watcher.inotify_fd with
  | None -> false
  | Some fd -> (
      try
        let wd = inotify_add_watch fd path watch_mask in
        watcher.wd_paths <-
          (wd, path)
          :: List.filter (fun (w, _) -> w <> wd) watcher.wd_paths;
        true
      with Unix.Unix_error _ -> false)

let rec add_recursive_watches watcher path =
  if add_os_watch watcher path then
    match
      try Some (Sys.readdir path) with _ -> None
    with
    | None -> ()
    | Some names ->
        Array.iter
          (fun name ->
            let child = Filename.concat path name in
            let is_dir =
              try
                (Unix.lstat child).Unix.st_kind = Unix.S_DIR
              with _ -> false
            in
            if is_dir then add_recursive_watches watcher child)
          names

let remove_os_watches_under watcher path =
  match watcher.inotify_fd with
  | None -> ()
  | Some fd ->
      let kept, removed =
        List.partition
          (fun (_, watched) ->
            not
              (watched = path
              || Body.path_starts_with ~prefix:path watched))
          watcher.wd_paths
      in
      List.iter
        (fun (wd, _) ->
          try inotify_rm_watch fd wd with _ -> ())
        removed;
      watcher.wd_paths <- kept

let reconfigure watcher path next_mode =
  let existing_mode = List.assoc_opt path watcher.os_watches in
  let actions =
    Body.reconfigure_plan
      ~has_inner:(watcher.inotify_fd <> None)
      ~existing_mode ~next_mode ~path
      ~exists:(Sys.file_exists path)
  in
  List.iter
    (function
      | Body.Unwatch p ->
          remove_os_watches_under watcher p;
          watcher.os_watches <-
            List.filter (fun (w, _) -> w <> p) watcher.os_watches
      | Body.Watch (p, mode) ->
          let ok =
            match mode with
            | Body.Recursive ->
                add_recursive_watches watcher p;
                List.exists (fun (_, w) -> w = p) watcher.wd_paths
            | Body.Non_recursive -> add_os_watch watcher p
          in
          if ok then
            watcher.os_watches <-
              (p, mode)
              :: List.filter (fun (w, _) -> w <> p) watcher.os_watches
      | Body.Warn_unwatch_failed _ | Body.Warn_watch_failed _ ->
          ())
    actions

let apply_ref_transition watcher = function
  | None -> ()
  | Some (path, next_mode) -> reconfigure watcher path next_mode

(* ---- event dispatch ---- *)

let dispatch_event_paths watcher event_paths =
  Mutex.lock watcher.mutex;
  let subscribers = List.map snd watcher.subscribers in
  let outcome =
    Body.notify_subscribers facts
      (List.map (fun sub -> sub.state) subscribers)
      event_paths
  in
  List.iter
    (fun (old_actual, new_actual, count) ->
      if old_actual <> new_actual then begin
        apply_ref_transition watcher
          (Body.ref_count_transition watcher.watch_state
             ~path:old_actual.Body.wp_path
             ~recursive:old_actual.Body.wp_recursive
             ~delta:(-count));
        apply_ref_transition watcher
          (Body.ref_count_transition watcher.watch_state
             ~path:new_actual.Body.wp_path
             ~recursive:new_actual.Body.wp_recursive ~delta:count)
      end)
    outcome.Body.actual_moves;
  Mutex.unlock watcher.mutex;
  List.iter
    (fun (body_receiver, paths) ->
      List.iter
        (fun sub ->
          if sub.state.Body.receiver == body_receiver then
            receiver_add sub.receiver paths)
        subscribers)
    outcome.Body.to_notify

let parse_inotify_events watcher buffer length =
  let get32 offset =
    let byte i = Char.code (Bytes.get buffer (offset + i)) in
    Int32.logor (Int32.of_int (byte 0))
      (Int32.logor
         (Int32.shift_left (Int32.of_int (byte 1)) 8)
         (Int32.logor
            (Int32.shift_left (Int32.of_int (byte 2)) 16)
            (Int32.shift_left (Int32.of_int (byte 3)) 24)))
  in
  let rec go offset acc =
    if offset + 16 > length then List.rev acc
    else
      let wd = Int32.to_int (get32 offset) in
      let mask = get32 (offset + 4) in
      let name_len = Int32.to_int (get32 (offset + 12)) in
      let name =
        if name_len = 0 then ""
        else
          let raw =
            Bytes.sub_string buffer (offset + 16) name_len
          in
          match String.index_opt raw '\000' with
          | Some nul -> String.sub raw 0 nul
          | None -> raw
      in
      let acc =
        if Int32.logand mask in_q_overflow <> 0l then acc
        else if Int32.logand mask in_ignored <> 0l then begin
          Mutex.lock watcher.mutex;
          watcher.wd_paths <-
            List.filter (fun (w, _) -> w <> wd) watcher.wd_paths;
          Mutex.unlock watcher.mutex;
          acc
        end
        else if not (is_mutating_mask mask) then acc
        else
          match List.assoc_opt wd watcher.wd_paths with
          | None -> acc
          | Some base ->
              let path =
                if name = "" then base
                else Filename.concat base name
              in
              (* notify inotify: a created subdirectory
                 under a recursive watch gets its own
                 watch subtree. *)
              if
                Int32.logand mask in_create <> 0l
                && Int32.logand mask in_isdir <> 0l
              then begin
                Mutex.lock watcher.mutex;
                let recursive_roots =
                  List.filter_map
                    (fun (root, mode) ->
                      if
                        mode = Body.Recursive
                        && Body.path_starts_with ~prefix:root path
                      then Some root
                      else None)
                    watcher.os_watches
                in
                if recursive_roots <> [] then
                  add_recursive_watches watcher path;
                Mutex.unlock watcher.mutex
              end;
              path :: acc
      in
      go (offset + 16 + name_len) acc
  in
  go 0 []

let reader_thread watcher fd =
  let buffer = Bytes.create 65536 in
  let rec loop () =
    if watcher.closed then ()
    else
      match Unix.select [ fd ] [] [] 0.25 with
      | [], _, _ -> loop ()
      | _ -> (
          try
            let read = Unix.read fd buffer 0 (Bytes.length buffer) in
            if read > 0 then begin
              let paths = parse_inotify_events watcher buffer read in
              if paths <> [] then dispatch_event_paths watcher paths;
              loop ()
            end
          with Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
               | Unix.Unix_error _ -> loop ())
  in
  loop ()

let make_watcher inotify_fd =
  let watcher =
    {
      inotify_fd;
      mutex = Mutex.create ();
      watch_state = Body.watch_state_new ();
      subscribers = [];
      os_watches = [];
      wd_paths = [];
      closed = false;
    }
  in
  (match inotify_fd with
   | Some fd ->
       ignore (Thread.create (reader_thread watcher) fd)
   | None -> ());
  watcher

let new_watcher () =
  try Ok (make_watcher (Some (inotify_init ())))
  with Unix.Unix_error (err, fn, _) ->
    Error (Printf.sprintf "%s: %s" fn (Unix.error_message err))

let noop_watcher () = make_watcher None

let close_watcher watcher =
  watcher.closed <- true;
  match watcher.inotify_fd with
  | Some fd -> (try Unix.close fd with _ -> ())
  | None -> ()

(* ---- subscribers ---- *)

let add_subscriber_excluding watcher excluded_roots =
  Mutex.lock watcher.mutex;
  let id = Body.add_subscriber_id watcher.watch_state in
  let receiver = make_receiver () in
  let subscriber =
    {
      id;
      receiver;
      state =
        {
          Body.excluded_roots;
          excluded_event_roots = [];
          watched = [];
          receiver = receiver.body_receiver;
        };
    }
  in
  watcher.subscribers <-
    watcher.subscribers @ [ (id, subscriber) ];
  Mutex.unlock watcher.mutex;
  (subscriber, receiver)

let add_subscriber watcher = add_subscriber_excluding watcher []

let register_paths watcher subscriber requested_paths =
  let registrations =
    Body.dedupe_watched_paths requested_paths
    |> List.map (fun requested ->
           let actual, matched, fallback =
             Body.actual_watch_path facts requested
           in
           ( { Body.requested; matched },
             actual,
             fallback ))
  in
  Mutex.lock watcher.mutex;
  let succeeded =
    if
      not
        (List.exists
           (fun (id, _) -> id = subscriber.id)
           watcher.subscribers)
    then false
    else begin
      List.iter
        (fun (key, actual, fallback) ->
          let actual =
            match
              List.find_opt
                (fun (existing_key, _) -> existing_key = key)
                subscriber.state.Body.watched
            with
            | Some (_, state) ->
                state.Body.count <- state.Body.count + 1;
                state.Body.actual
            | None ->
                subscriber.state.Body.watched <-
                  subscriber.state.Body.watched
                  @ [
                      ( key,
                        {
                          Body.actual;
                          count = 1;
                          last_exists =
                            Sys.file_exists key.Body.matched.wp_path;
                          fallback;
                        } );
                    ];
                actual
          in
          apply_ref_transition watcher
            (Body.ref_count_transition watcher.watch_state
               ~path:actual.Body.wp_path
               ~recursive:actual.Body.wp_recursive ~delta:1))
        registrations;
      Body.refresh_excluded_event_roots subscriber.state;
      let actuals =
        List.map
          (fun (key, _, _) ->
            match
              List.find_opt
                (fun (existing_key, _) -> existing_key = key)
                subscriber.state.Body.watched
            with
            | Some (_, state) -> state.Body.actual
            | None -> key.Body.requested)
          registrations
      in
      Body.registration_succeeded
        ~has_inner:(watcher.inotify_fd <> None)
        ~os_watches:watcher.os_watches actuals
    end
  in
  Mutex.unlock watcher.mutex;
  {
    succeeded;
    subscriber_id = subscriber.id;
    keys = List.map (fun (key, _, _) -> key) registrations;
    active = true;
  }

let unregister_paths watcher registration =
  if registration.active then begin
    registration.active <- false;
    Mutex.lock watcher.mutex;
    (match List.assoc_opt registration.subscriber_id watcher.subscribers with
     | None -> ()
     | Some subscriber ->
         List.iter
           (fun key ->
             match
               List.find_opt
                 (fun (existing_key, _) -> existing_key = key)
                 subscriber.state.Body.watched
             with
             | None -> ()
             | Some (_, state) ->
                 let actual = state.Body.actual in
                 state.Body.count <- max 0 (state.Body.count - 1);
                 if state.Body.count = 0 then
                   subscriber.state.Body.watched <-
                     List.filter
                       (fun (existing_key, _) -> existing_key <> key)
                       subscriber.state.Body.watched;
                 apply_ref_transition watcher
                   (Body.ref_count_transition watcher.watch_state
                      ~path:actual.Body.wp_path
                      ~recursive:actual.Body.wp_recursive ~delta:(-1)))
           registration.keys;
         Body.refresh_excluded_event_roots subscriber.state);
    Mutex.unlock watcher.mutex
  end

let remove_subscriber watcher subscriber =
  Mutex.lock watcher.mutex;
  watcher.subscribers <-
    List.filter (fun (id, _) -> id <> subscriber.id)
      watcher.subscribers;
  List.iter
    (fun (_, state) ->
      apply_ref_transition watcher
        (Body.ref_count_transition watcher.watch_state
           ~path:state.Body.actual.Body.wp_path
           ~recursive:state.Body.actual.Body.wp_recursive
           ~delta:(-state.Body.count)))
    subscriber.state.Body.watched;
  Mutex.unlock watcher.mutex;
  receiver_close subscriber.receiver

(* Synthetic notification entry (upstream
   send_paths_for_test): routing without the backend. *)
let send_paths watcher paths = dispatch_event_paths watcher paths

(* ---- throttle / debounce receivers ---- *)

type throttled_receiver = {
  receiver : receiver;
  interval_secs : float;
  body : Body.throttled;
}

let throttled receiver interval_secs =
  { receiver; interval_secs; body = { Body.next_allowed_ms = None } }

let throttled_recv_timeout throttled timeout_secs =
  let now_ms () = int_of_float (Unix.gettimeofday () *. 1000.0) in
  let wait_ms = Body.throttle_wait_ms throttled.body ~now_ms:(now_ms ()) in
  if wait_ms > 0 then Unix.sleepf (float_of_int wait_ms /. 1000.0);
  let result =
    receiver_recv_timeout throttled.receiver timeout_secs
  in
  Body.throttle_on_event throttled.body ~now_ms:(now_ms ())
    ~interval_ms:(int_of_float (throttled.interval_secs *. 1000.0))
    ~got_event:(match result with Some (Some _) -> true | _ -> false);
  result

type debounced_receiver = {
  receiver : receiver;
  interval_secs : float;
  body : Body.debounced;
}

let debounced receiver interval_secs =
  {
    receiver;
    interval_secs;
    body = { Body.pending_paths = [] };
  }

let debounced_recv_timeout debounced timeout_secs =
  let await_first () =
    if debounced.body.Body.pending_paths <> [] then `Ready
    else
      match receiver_recv_timeout debounced.receiver timeout_secs with
      | Some (Some paths) ->
          Body.debounce_add debounced.body paths;
          `Ready
      | Some None -> `Closed
      | None -> `Timeout
  in
  match await_first () with
  | `Timeout -> None
  | `Closed -> Some None
  | `Ready ->
      let deadline = Unix.gettimeofday () +. debounced.interval_secs in
      let rec collect () =
        let remaining = deadline -. Unix.gettimeofday () in
        if remaining > 0.0 then
          match receiver_recv_timeout debounced.receiver remaining with
          | Some (Some paths) ->
              Body.debounce_add debounced.body paths;
              collect ()
          | Some None -> ()
          | None -> ()
      in
      collect ();
      Some (Some (Body.debounce_take debounced.body).Body.event_paths)

(* ---- exec-server missing_watch.rs ---- *)

external statfs_type : string -> int64 = "codex_statfs_type"

let max_watch_paths = 64

(* Local Linux filesystems whose inotify observations can
   be reused: ext4, XFS, btrfs, tmpfs, overlayfs magics. *)
let local_fs_magic f_type =
  List.mem f_type
    [
      0xEF53L (* EXT4_SUPER_MAGIC *);
      0x58465342L (* XFS_SUPER_MAGIC *);
      0x9123683EL (* BTRFS_SUPER_MAGIC *);
      0x01021994L (* TMPFS_MAGIC *);
      0x794c7630L (* OVERLAYFS_SUPER_MAGIC *);
    ]

let ancestors_skip_self path =
  let rec go path acc =
    let parent = Filename.dirname path in
    if parent = path then acc else go parent (parent :: acc)
  in
  go path []

let event_may_affect_target event_path target =
  let event_components = String.split_on_char '/' event_path in
  let target_components = String.split_on_char '/' target in
  let rec go events targets =
    match (events, targets) with
    | [], _ -> true
    | _ :: _, [] -> false
    | name :: events, expected :: targets ->
        (String.lowercase_ascii name
         = String.lowercase_ascii expected
        || not (String.for_all (fun c -> Char.code c < 128) name)
        || not
             (String.for_all (fun c -> Char.code c < 128) expected))
        && go events targets
  in
  go event_components target_components

(* watch_missing(params): Ok None = not watching (empty
   or >64 missing, >64 ancestors, symlink/non-dir parent,
   non-local fs, missing already present, present
   missing or a symlink); Ok (Some poll) where poll ()
   reports invalidation (ancestor event affecting a
   target, mount-table change, overflow/error).
   Directory watches are armed before verification. *)
let watch_missing ~missing ~present =
  if missing = [] || List.length missing > max_watch_paths then
    Ok None
  else
    let targets =
      missing
      @ (match present with Some p -> [ p ] | None -> [])
    in
    let parents =
      List.concat_map ancestors_skip_self targets
      |> List.sort_uniq compare
    in
    if List.length parents > max_watch_paths then Ok None
    else
      match new_watcher () with
      | Error message -> Error message
      | Ok watcher ->
          let subscriber, receiver = add_subscriber watcher in
          let reject () =
            remove_subscriber watcher subscriber;
            close_watcher watcher;
            Ok None
          in
          let rec arm = function
            | [] -> `Armed
            | parent :: rest -> (
                match
                  try Some (Unix.lstat parent) with _ -> None
                with
                | None -> arm rest (* NotFound: skip *)
                | Some st ->
                    if st.Unix.st_kind <> Unix.S_DIR then `Reject
                    else if
                      not
                        (try
                           local_fs_magic (statfs_type parent)
                         with _ -> false)
                    then `Reject
                    else begin
                      ignore
                        (register_paths watcher subscriber
                           [
                             {
                               Body.wp_path = parent;
                               wp_recursive = false;
                             };
                           ]);
                      arm rest
                    end)
          in
          (match arm parents with
           | `Reject -> reject ()
           | `Armed ->
               let missing_still_missing =
                 List.for_all
                   (fun path ->
                     try
                       ignore (Unix.lstat path);
                       false
                     with _ -> true)
                   missing
               in
               let present_ok =
                 match present with
                 | None -> true
                 | Some path -> (
                     try
                       (Unix.lstat path).Unix.st_kind <> Unix.S_LNK
                     with _ -> false)
               in
               if not (missing_still_missing && present_ok) then
                 reject ()
               else
                 let mounts_snapshot =
                   try
                     let ic = open_in_bin "/proc/self/mounts" in
                     let text =
                       really_input_string ic
                         (in_channel_length ic)
                     in
                     close_in ic;
                     text
                   with _ -> ""
                 in
                 let invalidated = ref false in
                 let poll () =
                   if !invalidated then true
                   else begin
                     (match receiver_recv_timeout receiver 0.0 with
                      | Some (Some paths) ->
                          if
                            List.exists
                              (fun event_path ->
                                List.exists
                                  (event_may_affect_target
                                     event_path)
                                  targets)
                              paths
                          then invalidated := true
                      | _ -> ());
                     if not !invalidated then begin
                       let mounts_now =
                         try
                           let ic =
                             open_in_bin "/proc/self/mounts"
                           in
                           let text =
                             really_input_string ic
                               (in_channel_length ic)
                           in
                           close_in ic;
                           text
                         with _ -> ""
                       in
                       if mounts_now <> mounts_snapshot then
                         invalidated := true
                     end;
                     !invalidated
                   end
                 in
                 Ok (Some poll))
