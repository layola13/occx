(* Rollout recorder + state-db listing bodies (completeness
   round 22, 2026-12-25). Upstream: codex-rs/rollout/src/
   recorder.rs (RolloutRecorder/RolloutWriterState deferred
   creation, pending-item retry suffix, realtime directory
   sync barrier, image externalization gate, list_threads
   DB-fallback orchestration, fill_missing_thread_item_
   metadata, resume_candidate_matches_cwd) and state_db.rs
   (init/try_init backfill gate, cursor_to_anchor,
   list_threads_db stale-path filtering, reconcile/read-
   repair entry points).
   Earlier rounds transcribed the pieces this module composes:
   ordinal state + ghost strip (Codex_rollout), materialize/
   image envelope/session index (Codex_rollout_filesystem),
   head summary + cursor (Codex_rollout_thread_list),
   filesystem listing + read-repair (Codex_rollout_thread_
   listing), image store + metadata fold + backfill
   (Codex_state_db) and the exact list_threads SQL plan
   (Codex_state_runtime_workers), which list_threads_db here
   executes verbatim through the sqlite3-CLI engine.
   Modelled deltas (engine, not semantics): async is its
   synchronous body -- the writer task is the writer state
   itself, commands apply in call order, flush_if_materialized
   runs on record exactly as the task's AddItems arm does;
   the startup-backfill poll/timeout are parameters whose
   defaults are upstream's production values (1s/30s), pins
   pass the cfg(test) values shortened further; a closed
   runtime handle fails queries the way a closed pool does
   (list -> None, state-db-only list -> Other error); git
   info collection on write is Captured None unless supplied
   (collect_session_git_info shells out upstream; no pin
   observes it and the header shape is unchanged).
   ococ overlap registered only: ococ has no codex rollout
   recorder; nothing reused. *)
module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Proto = Codex_protocol_types
module Db = Codex_state_db
module List_core = Codex_rollout_thread_list
module Listing = Codex_rollout_thread_listing
module Reader = Codex_rollout_compression_reader
module Workers = Codex_state_runtime_workers
module Stores = Codex_state_runtime_record_stores
type io_error = Fs.io_error
let io_error kind message : ('a, io_error) result =
  Error { Fs.io_kind = kind; Fs.io_message = message }
let kind_of_unix_error = function
  | Unix.ENOENT -> "not_found"
  | Unix.EACCES | Unix.EPERM -> "permission_denied"
  | Unix.EEXIST -> "already_exists"
  | Unix.EINVAL -> "invalid_input"
  | Unix.ENOTDIR -> "not_a_directory"
  | Unix.EISDIR -> "is_a_directory"
  | Unix.EPIPE -> "broken_pipe"
  | Unix.EINTR -> "interrupted"
  | Unix.EAGAIN -> "would_block"
  | Unix.ENOSPC -> "storage_full"
  | _ -> "other"
let wrap_io f =
  try Ok (f ())
  with
  | Unix.Unix_error (e, _, _) ->
      io_error (kind_of_unix_error e) (Unix.error_message e)
  | Sys_error message -> io_error "other" message
(* RolloutConfigView: codex_home/sqlite/cwd/provider/memories. *)
type config = {
  cfg_codex_home : string;
  cfg_sqlite_home : string;
  cfg_cwd : string;
  cfg_model_provider_id : string;
  cfg_generate_memories : bool;
  cfg_cli_version : string;
}
let config_new ~codex_home ?sqlite_home ?cwd ~model_provider_id
    ?(generate_memories = true) ?(cli_version = "0.0.0") () =
  {
    cfg_codex_home = codex_home;
    cfg_sqlite_home = Option.value sqlite_home ~default:codex_home;
    cfg_cwd = Option.value cwd ~default:codex_home;
    cfg_model_provider_id = model_provider_id;
    cfg_generate_memories = generate_memories;
    cfg_cli_version = cli_version;
  }
(* ---------- open_log_file / open_rollout_for_append ---------- *)
let ensure_rollout_is_newline_terminated fd =
  let len = (Unix.fstat fd).Unix.st_size in
  if len = 0 then Ok ()
  else
    wrap_io (fun () ->
        ignore (Unix.lseek fd (len - 1) Unix.SEEK_SET);
        let buf = Bytes.create 1 in
        let read = Unix.read fd buf 0 1 in
        if read = 1 && Bytes.get buf 0 <> '\n' then begin
          ignore (Unix.write fd (Bytes.of_string "\n") 0 1);
          Unix.fsync fd
        end)
(* refresh_rollout_modified_time: explicit timestamp changes
   may be denied by a preserved ACL while appending is allowed;
   the append itself updates mtime, so PermissionDenied is ok. *)
let refresh_rollout_modified_time path =
  match wrap_io (fun () -> Unix.utimes path (Unix.time ()) (Unix.time ())) with
  | Ok () -> Ok ()
  | Error e when e.Fs.io_kind = "permission_denied" -> Ok ()
  | Error e -> Error e
let open_log_file path =
  let refresh = not (Fs.file_exists (Fs.plain_rollout_path path)) in
  match Fs.materialize_rollout_for_append path with
  | Error message -> io_error "other" message
  | Ok plain -> (
      let parent = Filename.dirname plain in
      if parent = "" then
        io_error "other"
          (Printf.sprintf "rollout path has no parent: %s" plain)
      else
        match
          wrap_io (fun () ->
              R.mkdir_p parent;
              Unix.openfile plain
                [ Unix.O_RDWR; Unix.O_APPEND; Unix.O_CREAT ]
                0o644)
        with
        | Error e -> Error e
        | Ok fd -> (
            let refresh_result =
              if refresh then refresh_rollout_modified_time plain
              else Ok ()
            in
            match refresh_result with
            | Error e ->
                Unix.close fd;
                Error e
            | Ok () -> (
                match ensure_rollout_is_newline_terminated fd with
                | Ok () -> Ok (plain, fd)
                | Error e ->
                    Unix.close fd;
                    Error e)))
let open_rollout_for_append path =
  let refresh = not (Fs.file_exists (Fs.plain_rollout_path path)) in
  match Fs.materialize_rollout_for_append path with
  | Error message -> io_error "other" message
  | Ok plain -> (
      match
        wrap_io (fun () ->
            Unix.openfile plain [ Unix.O_RDWR; Unix.O_APPEND ] 0o644)
      with
      | Error e -> Error e
      | Ok fd -> (
          let steps =
            match
              if refresh then refresh_rollout_modified_time plain
              else Ok ()
            with
            | Error e -> Error e
            | Ok () -> ensure_rollout_is_newline_terminated fd
          in
          match steps with
          | Error e ->
              Unix.close fd;
              Error e
          | Ok () -> (
              match R.ordinal_state_for_rollout plain with
              | Ok ordinal_state -> Ok (plain, fd, ordinal_state)
              | Error message ->
                  Unix.close fd;
                  io_error "other" message)))
(* strip_legacy_ghost_snapshot_rollout_line: true = drop the
   whole line (legacy response_item ghost_snapshot); compacted
   histories are filtered in place with the metadata sidecar
   kept aligned, malformed sidecars left intact. *)
let strip_legacy_ghost_snapshot_rollout_line value =
  match (J.opt_string value "type", J.find "payload" value) with
  | Some "response_item", Some payload
    when R.is_legacy_ghost_snapshot payload ->
      (true, value)
  | _ -> (
      match R.strip_legacy_ghost_snapshot value with
      | Some stripped -> (false, stripped)
      | None -> (true, value))
(* ---------- image owner / home ---------- *)
type rollout_image_owner = Db.image_owner
let rollout_image_owner path =
  match Fs.read_session_meta_line_result path with
  | Error e -> Error e
  | Ok meta_line ->
      Ok
        {
          Db.session_id = meta_line.Proto.meta.Proto.session_id;
          Db.thread_id = meta_line.Proto.meta.Proto.id;
        }
let path_components path =
  String.split_on_char '/' path |> List.filter (fun c -> c <> "")
let is_prefix_path prefix path =
  let pc = path_components prefix and qc = path_components path in
  let rec go = function
    | [], _ -> true
    | _ :: _, [] -> false
    | a :: rest_a, b :: rest_b -> a = b && go (rest_a, rest_b)
  in
  go (pc, qc)
let parent_dir path =
  let dir = Filename.dirname path in
  if dir = path then None else Some dir
(* source_home_for_path: only archived_sessions/ or
   sessions/YYYY/MM/DD identifies a home from the path alone. *)
let source_home_for_path canonical_path =
  match parent_dir canonical_path with
  | None -> None
  | Some directory ->
      if Filename.basename directory = R.archived_sessions_subdir then
        parent_dir directory
      else
        let rec climb dir = function
          | [] -> Some dir
          | width :: rest ->
              let name = Filename.basename dir in
              let digits =
                String.length name = width
                && String.for_all
                     (fun c -> c >= '0' && c <= '9')
                     name
              in
              if not digits then None
              else
                match parent_dir dir with
                | None -> None
                | Some parent -> climb parent rest
        in
        (match climb directory [ 2; 2; 4 ] with
         | Some sessions_dir
           when Filename.basename sessions_dir = R.sessions_subdir ->
             parent_dir sessions_dir
         | _ -> None)
let canonicalize path =
  wrap_io (fun () -> Unix.realpath path)
let canonical_rollout_path path =
  if Fs.rollout_id_from_path path = None then
    match wrap_io (fun () -> Unix.stat path) with
    | Error e -> Error e
    | Ok st ->
        if st.Unix.st_kind <> Unix.S_REG then
          io_error "not_found" "rollout is not a regular file"
        else canonicalize path
  else
    let resolve () =
      match Fs.existing_rollout_path path with
      | None -> io_error "not_found" "rollout not found"
      | Some physical -> canonicalize physical
    in
    (match resolve () with
     | Error e when e.Fs.io_kind = "not_found" -> resolve ()
     | result -> result)
let rollout_image_home codex_home rollout_path =
  match canonical_rollout_path rollout_path with
  | Error e -> Error e
  | Ok canonical_path -> (
      match canonicalize codex_home with
      | Error e -> Error e
      | Ok canonical_home ->
          let source_home = source_home_for_path canonical_path in
          let rec check_roots = function
            | [] -> None
            | root_name :: rest -> (
                match canonicalize (Filename.concat canonical_home root_name) with
                | Ok root when is_prefix_path root canonical_path ->
                    let home =
                      match source_home with
                      | Some home when parent_dir root = Some home -> home
                      | _ -> canonical_home
                    in
                    Some (Ok (canonical_path, home))
                | Error e when e.Fs.io_kind <> "not_found" -> Some (Error e)
                | _ -> check_roots rest)
          in
          (match
             check_roots [ R.sessions_subdir; R.archived_sessions_subdir ]
           with
           | Some result -> result
           | None -> (
               match source_home with
               | Some home when not (is_prefix_path canonical_home canonical_path) ->
                   Ok (canonical_path, home)
               | _ ->
                   io_error "invalid_data"
                     "rollout is outside a recognized session directory")))
let image_db_path codex_home = Db.image_db_path ~codex_home
(* ---------- writer state / recorder ---------- *)
type rollout_image_mode = Image_inline | Image_blob_references
let image_mode_is_inline = function
  | Image_inline -> true
  | Image_blob_references -> false

(* RolloutImageMode serde rename_all = "snake_case", default
   Inline (recorder.rs; round 30 variant wire census). *)
let rollout_image_mode_default = Image_inline

let rollout_image_mode_to_wire = function
  | Image_inline -> "inline"
  | Image_blob_references -> "blob_references"

let rollout_image_mode_of_wire = function
  | "inline" -> Ok Image_inline
  | "blob_references" -> Ok Image_blob_references
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `inline` or \
            `blob_references`"
           other)
type rollout_git_info =
  | Git_collect_on_write
  | Git_captured of Proto.git_info option
(* RolloutWriterState: pending_items is the exact retry suffix;
   an item leaves the queue only after its append succeeds. *)
type writer_state = {
  mutable ws_writer : Unix.file_descr option;
  mutable ws_deferred_creation : bool;
  mutable ws_pending_items : J.t list;
  mutable ws_realtime_sync_pending : bool;
  mutable ws_directories_to_sync : string list;
  mutable ws_meta : (Proto.session_meta * rollout_git_info) option;
  ws_codex_home : string;
  ws_sqlite_home : string;
  ws_rollout_path : string;
  mutable ws_ordinal_state : R.ordinal_state;
  ws_image_owner : rollout_image_owner option;
  ws_creation_meta_flushed : bool ref option;
  mutable ws_last_logged_error : string option;
}
let rollout_directories_to_sync path =
  let rec climb dir acc =
    let acc = dir :: acc in
    if Fs.file_exists dir then List.rev acc
    else
      match parent_dir dir with
      | Some parent when parent <> dir -> climb parent acc
      | _ -> List.rev acc
  in
  match parent_dir path with
  | None -> []
  | Some parent -> climb parent []
let writer_state_deferred ~rollout_path ~meta ~git_info config image_owner =
  {
    ws_writer = None;
    ws_deferred_creation = true;
    ws_pending_items = [];
    ws_realtime_sync_pending = false;
    ws_directories_to_sync = [];
    ws_meta = Some (meta, git_info);
    ws_codex_home = config.cfg_codex_home;
    ws_sqlite_home = config.cfg_sqlite_home;
    ws_rollout_path = rollout_path;
    ws_ordinal_state =
      R.ordinal_state_for_new_rollout meta.Proto.history_mode
        meta.Proto.history_base;
    ws_image_owner = image_owner;
    ws_creation_meta_flushed = Some (ref false);
    ws_last_logged_error = None;
  }
let writer_is_deferred state =
  state.ws_writer = None && state.ws_deferred_creation
let realtime_observed item_json =
  J.opt_string item_json "type" = Some "realtime_item"
  &&
  match J.find "payload" item_json with
  | Some payload -> J.find "observed_at_ms" payload <> None
  | None -> false
let writer_add_items state items =
  let items = List.map Fs.discard_untrusted_references items in
  if List.exists realtime_observed items then
    state.ws_realtime_sync_pending <- true;
  state.ws_pending_items <- state.ws_pending_items @ items
let write_all fd text =
  let bytes = Bytes.of_string text in
  let rec go offset =
    if offset < Bytes.length bytes then begin
      let written =
        Unix.write fd bytes offset (Bytes.length bytes - offset)
      in
      go (offset + written)
    end
  in
  go 0
(* JsonlWriter::write_rollout_item: fresh millisecond
   timestamp; reference-bearing items go through the image
   envelope encode so older readers see inline fallbacks. *)
let write_rollout_item_json fd item_json ordinal =
  let timestamp = R.now_timestamp () in
  let item_json, images =
    if Fs.rollout_image_reference_slots item_json = [] then (item_json, None)
    else Fs.encode_rollout_line_images item_json
  in
  let fields =
    match item_json with J.Object fields -> fields | _ -> []
  in
  let line =
    J.Object
      ((("timestamp", J.String timestamp)
        :: (match ordinal with
            | Some o -> [ ("ordinal", R.ordinal_to_json o) ]
            | None -> [])
        @ (match images with
           | Some img -> [ ("images", img) ]
           | None -> []))
       @ fields)
  in
  wrap_io (fun () -> write_all fd (J.to_string line ^ "\n"))
let writer_ensure_open state =
  match state.ws_writer with
  | Some _ -> Ok ()
  | None -> (
      if state.ws_directories_to_sync = [] then
        state.ws_directories_to_sync <-
          rollout_directories_to_sync state.ws_rollout_path;
      match open_log_file state.ws_rollout_path with
      | Error e -> Error e
      | Ok (_plain, fd) ->
          state.ws_writer <- Some fd;
          state.ws_deferred_creation <- false;
          Ok ())
let writer_write_session_meta_if_needed state =
  match state.ws_meta with
  | None -> Ok ()
  | Some (meta, git_info) -> (
      let git =
        match git_info with
        | Git_captured git -> git
        | Git_collect_on_write -> None
      in
      let item =
        R.Item_session_meta { Proto.meta; Proto.git }
      in
      match R.ordinal_current state.ws_ordinal_state with
      | Error message -> io_error "other" message
      | Ok ordinal -> (
          let written =
            match state.ws_writer with
            | None -> Ok ()
            | Some fd ->
                write_rollout_item_json fd (R.rollout_item_to_json item)
                  ordinal
          in
          match written with
          | Error e -> Error e
          | Ok () ->
              state.ws_ordinal_state <-
                R.ordinal_advance state.ws_ordinal_state;
              state.ws_meta <- None;
              (match state.ws_creation_meta_flushed with
               | Some flushed -> flushed := true
               | None -> ());
              Ok ()))
(* The externalization gate: only the local writer whose
   configured home is the rollout's source home (standalone
   readers must locate the same database from the path) and
   whose image database is writable externalizes; failures
   preserve the inline record. *)
let writer_externalize state item_json =
  match state.ws_image_owner with
  | None -> item_json
  | Some owner ->
      if not (Fs.rollout_items_contain_externalizable_images [ item_json ])
      then item_json
      else
        let gate =
          match rollout_image_home state.ws_codex_home state.ws_rollout_path with
          | Ok (path, owner_home) ->
              source_home_for_path path = Some owner_home
              && (match canonicalize state.ws_codex_home with
                  | Ok home -> home = owner_home
                  | Error _ -> false)
          | Error _ -> false
        in
        if not gate then item_json
        else
          (match
             Db.externalize_rollout_images ~codex_home:state.ws_codex_home
               ~owner [ item_json ]
           with
           | Ok [ externalized ] -> externalized
           | _ -> item_json)
let writer_write_pending_once state =
  match writer_ensure_open state with
  | Error e -> Error e
  | Ok () -> (
      match writer_write_session_meta_if_needed state with
      | Error e -> Error e
      | Ok () -> (
          match state.ws_writer with
          | None -> io_error "other" "rollout writer is not open"
          | Some fd ->
              let rec go () =
                match state.ws_pending_items with
                | [] -> Ok ()
                | item :: rest -> (
                    match R.ordinal_current state.ws_ordinal_state with
                    | Error message -> io_error "other" message
                    | Ok ordinal ->
                        let item = writer_externalize state item in
                        state.ws_pending_items <- item :: rest;
                        (match write_rollout_item_json fd item ordinal with
                         | Error e -> Error e
                         | Ok () ->
                             state.ws_ordinal_state <-
                               R.ordinal_advance state.ws_ordinal_state;
                             state.ws_pending_items <- rest;
                             go ()))
              in
              go ()))
let writer_enter_recovery state err =
  state.ws_last_logged_error <- Some err.Fs.io_message;
  (match state.ws_writer with
   | Some fd -> (try Unix.close fd with Unix.Unix_error _ -> ())
   | None -> ());
  state.ws_writer <- None
let writer_write_pending_with_recovery state =
  match writer_write_pending_once state with
  | Ok () ->
      state.ws_last_logged_error <- None;
      Ok ()
  | Error first ->
      writer_enter_recovery state first;
      (match writer_write_pending_once state with
       | Ok () ->
           state.ws_last_logged_error <- None;
           Ok ()
       | Error second ->
           writer_enter_recovery state second;
           Error second)
let writer_flush_if_materialized state =
  if writer_is_deferred state then ()
  else
    match writer_write_pending_with_recovery state with
    | Ok () -> ()
    | Error _ -> ()
let writer_persist state = writer_write_pending_with_recovery state
let writer_flush state =
  if writer_is_deferred state && state.ws_pending_items = [] then Ok ()
  else
    match writer_write_pending_with_recovery state with
    | Error e -> Error e
    | Ok () ->
        if state.ws_realtime_sync_pending then
          match state.ws_writer with
          | None -> Ok ()
          | Some fd -> (
              match wrap_io (fun () -> Unix.fsync fd) with
              | Error e -> Error e
              | Ok () -> (
                  let rec sync_dirs = function
                    | [] -> Ok ()
                    | dir :: rest -> (
                        match
                          wrap_io (fun () ->
                              let dfd =
                                Unix.openfile dir [ Unix.O_RDONLY ] 0
                              in
                              Unix.fsync dfd;
                              Unix.close dfd)
                        with
                        | Ok () -> sync_dirs rest
                        | Error e -> Error e)
                  in
                  match sync_dirs state.ws_directories_to_sync with
                  | Error e -> Error e
                  | Ok () ->
                      state.ws_directories_to_sync <- [];
                      state.ws_realtime_sync_pending <- false;
                      Ok ()))
        else Ok ()
let writer_shutdown state =
  if writer_is_deferred state && state.ws_pending_items = [] then Ok ()
  else writer_write_pending_with_recovery state
type recorder = { rec_state : writer_state }
type create_params = {
  cp_session_id : string option;
  cp_thread_id : string;
  cp_rollout_id_override : string option;
  cp_forked_from_id : string option;
  cp_attached_thread : bool;
  cp_forked_from_ordinal_exclusive : int64 option;
  cp_parent_thread_id : string option;
  cp_source : Proto.session_source;
  cp_thread_source : Proto.thread_source option;
  cp_originator : string;
  cp_account_scoped : bool;
  cp_creator_user_id : string option;
  cp_creator_account_id : string option;
  cp_base_instructions : Codex_models.base_instructions option;
  cp_dynamic_tools : Proto.dynamic_tool_spec list;
  cp_selected_capability_roots : Proto.selected_capability_root list;
  cp_runtime_workspace_roots : string list option;
  cp_multi_agent_version : Proto.multi_agent_version option;
  cp_history_mode : Proto.thread_history_mode;
  cp_history_base : Proto.history_position option;
  cp_subagent_history_start_ordinal : int64 option;
  cp_initial_window_id : Codex_event_payloads.context_window_id option;
  cp_image_mode : rollout_image_mode;
  cp_git_info : rollout_git_info;
}
let create_params_new ~thread_id ~source ~originator =
  {
    cp_session_id = None;
    cp_thread_id = thread_id;
    cp_rollout_id_override = None;
    cp_forked_from_id = None;
    cp_attached_thread = false;
    cp_forked_from_ordinal_exclusive = None;
    cp_parent_thread_id = None;
    cp_source = source;
    cp_thread_source = None;
    cp_originator = originator;
    cp_account_scoped = false;
    cp_creator_user_id = None;
    cp_creator_account_id = None;
    cp_base_instructions = None;
    cp_dynamic_tools = [];
    cp_selected_capability_roots = [];
    cp_runtime_workspace_roots = None;
    cp_multi_agent_version = None;
    cp_history_mode = Proto.History_legacy;
    cp_history_base = None;
    cp_subagent_history_start_ordinal = None;
    cp_initial_window_id = None;
    cp_image_mode = Image_inline;
    cp_git_info = Git_collect_on_write;
  }
type recorder_params =
  | Params_create of create_params
  | Params_resume of { path : string; image_mode : rollout_image_mode }
let params_resume path =
  Params_resume { path; image_mode = Image_inline }
let params_with_image_mode mode = function
  | Params_create cp -> Params_create { cp with cp_image_mode = mode }
  | Params_resume r -> Params_resume { r with image_mode = mode }
(* precompute_new_rollout_path: sessions/YYYY/MM/DD in local
   time; the filename carries thread_id[_rollout_id]. *)
let precompute_new_rollout_path config thread_id rollout_id_override =
  let now = Unix.time () in
  let tm = Unix.localtime now in
  let dir =
    List.fold_left Filename.concat
      (Filename.concat config.cfg_codex_home R.sessions_subdir)
      [
        Printf.sprintf "%04d" (tm.Unix.tm_year + 1900);
        Printf.sprintf "%02d" (tm.Unix.tm_mon + 1);
        Printf.sprintf "%02d" tm.Unix.tm_mday;
      ]
  in
  let timestamp =
    Printf.sprintf "%04d-%02d-%02dT%02d-%02d-%02d" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
      tm.Unix.tm_sec
  in
  let rollout_id = Option.value rollout_id_override ~default:thread_id in
  Filename.concat dir
    (R.render_rollout_file_name
       { R.timestamp; R.thread_id; R.rollout_id })
let recorder_new config params =
  match params with
  | Params_create cp ->
      let path =
        precompute_new_rollout_path config cp.cp_thread_id
          cp.cp_rollout_id_override
      in
      let session_id =
        Option.value cp.cp_session_id ~default:cp.cp_thread_id
      in
      let meta =
        {
          (Proto.session_meta_default ()) with
          Proto.account_scoped = cp.cp_account_scoped;
          Proto.creator_user_id = cp.cp_creator_user_id;
          Proto.creator_account_id = cp.cp_creator_account_id;
          Proto.session_id;
          Proto.id = cp.cp_thread_id;
          Proto.forked_from_id = cp.cp_forked_from_id;
          Proto.attached_thread = cp.cp_attached_thread;
          Proto.forked_from_ordinal_exclusive =
            (match cp.cp_forked_from_id with
             | Some _ -> cp.cp_forked_from_ordinal_exclusive
             | None -> None);
          Proto.parent_thread_id = cp.cp_parent_thread_id;
          Proto.timestamp = R.now_timestamp ();
          Proto.cwd = config.cfg_cwd;
          Proto.runtime_workspace_roots = cp.cp_runtime_workspace_roots;
          Proto.originator = cp.cp_originator;
          Proto.cli_version = config.cfg_cli_version;
          Proto.source = cp.cp_source;
          Proto.thread_source = cp.cp_thread_source;
          Proto.model_provider = Some config.cfg_model_provider_id;
          Proto.base_instructions = cp.cp_base_instructions;
          Proto.dynamic_tools =
            (if cp.cp_dynamic_tools = [] then None
             else Some cp.cp_dynamic_tools);
          Proto.selected_capability_roots = cp.cp_selected_capability_roots;
          Proto.memory_mode =
            (if config.cfg_generate_memories then None else Some "disabled");
          Proto.history_mode = cp.cp_history_mode;
          Proto.history_base = cp.cp_history_base;
          Proto.subagent_history_start_ordinal =
            cp.cp_subagent_history_start_ordinal;
          Proto.multi_agent_version = cp.cp_multi_agent_version;
          Proto.context_window =
            Option.map
              (fun window_id ->
                { Codex_event_payloads.scw_window_id = window_id })
              cp.cp_initial_window_id;
        }
      in
      let image_owner =
        if
          cp.cp_image_mode = Image_blob_references
          && cp.cp_history_mode = Proto.History_paginated
        then
          Some { Db.session_id; Db.thread_id = cp.cp_thread_id }
        else None
      in
      Ok
        {
          rec_state =
            writer_state_deferred ~rollout_path:path ~meta
              ~git_info:cp.cp_git_info config image_owner;
        }
  | Params_resume { path; image_mode } -> (
      match open_rollout_for_append path with
      | Error e -> Error e
      | Ok (plain, fd, ordinal_state) -> (
          let owner_result =
            if
              image_mode = Image_blob_references
              && (match ordinal_state with
                  | R.Paginated _ -> true
                  | R.Legacy -> false)
            then
              match rollout_image_owner plain with
              | Ok owner -> Ok (Some owner)
              | Error e -> Error e
            else Ok None
          in
          match owner_result with
          | Error e ->
              Unix.close fd;
              Error e
          | Ok image_owner ->
              Ok
                {
                  rec_state =
                    {
                      ws_writer = Some fd;
                      ws_deferred_creation = false;
                      ws_pending_items = [];
                      ws_realtime_sync_pending = false;
                      ws_directories_to_sync =
                        rollout_directories_to_sync plain;
                      ws_meta = None;
                      ws_codex_home = config.cfg_codex_home;
                      ws_sqlite_home = config.cfg_sqlite_home;
                      ws_rollout_path = plain;
                      ws_ordinal_state = ordinal_state;
                      ws_image_owner = image_owner;
                      ws_creation_meta_flushed = None;
                      ws_last_logged_error = None;
                    };
                }))
let recorder_rollout_path recorder = recorder.rec_state.ws_rollout_path
let recorder_has_flushed_creation_meta recorder =
  match recorder.rec_state.ws_creation_meta_flushed with
  | Some flushed -> !flushed
  | None -> false
let recorder_unpersisted_session_meta recorder =
  let state = recorder.rec_state in
  if
    state.ws_creation_meta_flushed = None
    || recorder_has_flushed_creation_meta recorder
  then None
  else if writer_is_deferred state then
    Option.map fst state.ws_meta
  else None
let recorder_record_items recorder items =
  if items = [] then Ok ()
  else begin
    writer_add_items recorder.rec_state
      (List.map R.rollout_item_to_json items);
    writer_flush_if_materialized recorder.rec_state;
    Ok ()
  end
let recorder_record_json_items recorder items =
  if items = [] then Ok ()
  else begin
    writer_add_items recorder.rec_state items;
    writer_flush_if_materialized recorder.rec_state;
    Ok ()
  end
let recorder_persist recorder = writer_persist recorder.rec_state
let recorder_flush recorder = writer_flush recorder.rec_state
let recorder_shutdown recorder =
  match writer_shutdown recorder.rec_state with
  | Ok () ->
      (match recorder.rec_state.ws_writer with
       | Some fd ->
           (try Unix.close fd with Unix.Unix_error _ -> ());
           recorder.rec_state.ws_writer <- None
       | None -> ());
      Ok ()
  | Error e -> Error e
let recorder_discard recorder =
  (match recorder.rec_state.ws_writer with
   | Some fd ->
       (try Unix.close fd with Unix.Unix_error _ -> ());
       recorder.rec_state.ws_writer <- None
   | None -> ());
  Ok ()
(* append_rollout_item_to_path: offline append for unloaded
   threads; untrusted references are discarded first. *)
let append_rollout_item_to_path path item =
  match open_rollout_for_append path with
  | Error e -> Error e
  | Ok (_plain, fd, ordinal_state) -> (
      let result =
        match R.ordinal_current ordinal_state with
        | Error message -> io_error "other" message
        | Ok ordinal ->
            write_rollout_item_json fd
              (Fs.discard_untrusted_references
                 (R.rollout_item_to_json item))
              ordinal
      in
      Unix.close fd;
      result)
(* ---------- load / hydrate ---------- *)
(* load_stored_items: tolerant per line; the first session
   meta is canonical and only it validates history_mode. *)
let load_stored_items path =
  match Reader.open_rollout_line_reader path with
  | Error e -> Error e
  | Ok reader ->
      let items = ref [] in
      let thread_id = ref None in
      let parse_errors = ref 0 in
      let saw_non_empty = ref false in
      let rec go () =
        match Reader.next_line reader with
        | Error e -> Error e
        | Ok None ->
            if not !saw_non_empty then
              io_error "other" "empty session file"
            else Ok (List.rev !items, !thread_id, !parse_errors)
        | Ok (Some line) ->
            if String.trim line = "" then go ()
            else begin
              saw_non_empty := true;
              match J.of_string_result line with
              | Error _ ->
                  incr parse_errors;
                  go ()
              | Ok value -> (
                  let drop, value =
                    strip_legacy_ghost_snapshot_rollout_line value
                  in
                  if drop then go ()
                  else
                    let history_check =
                      if !thread_id = None then
                        R.reject_unknown_history_mode value
                      else Ok ()
                    in
                    match history_check with
                    | Error message -> io_error "other" message
                    | Ok () -> (
                        (* decode_rollout_line envelope decode:
                           discard untrusted in-payload references,
                           restore typed references from the images
                           envelope before item decode *)
                        let value =
                          match
                            (value, Fs.decode_rollout_line_json value)
                          with
                          | J.Object fields, J.Object item_fields ->
                              J.Object
                                (List.filter
                                   (fun (k, _) ->
                                     k = "timestamp" || k = "ordinal")
                                   fields
                                 @ item_fields)
                          | _ -> value
                        in
                        match R.decode_rollout_line value with
                        | Error _ ->
                            incr parse_errors;
                            go ()
                        | Ok parsed ->
                            (match (!thread_id, parsed.R.item) with
                             | None, R.Item_session_meta meta_line ->
                                 thread_id := Some meta_line.Proto.meta.Proto.id
                             | _ -> ());
                            items := parsed.R.item :: !items;
                            go ()))
            end
      in
      go ()
let item_jsons items = List.map R.rollout_item_to_json items
let items_of_jsons jsons =
  List.filter_map
    (fun json ->
      match R.rollout_item_of_json json with
      | Ok item -> Some item
      | Error _ -> None)
    jsons
(* hydrate_recorded_images: references resolve only against
   the source home's image store under the canonical header
   owner; an unavailable store replaces them, never errors. *)
let hydrate_recorded_images path items =
  let jsons = item_jsons items in
  let has_references =
    List.exists
      (fun json -> Fs.rollout_image_reference_slots json <> [])
      jsons
  in
  if not has_references then Ok items
  else
    match canonical_rollout_path path with
    | Error e -> Error e
    | Ok canonical -> (
        match rollout_image_owner canonical with
        | Error e -> Error e
        | Ok owner -> (
            match source_home_for_path canonical with
            | None ->
                let digests =
                  List.concat_map
                    (fun json ->
                      List.filter_map
                        (fun slot ->
                          match
                            Fs.rollout_image_ref_parse slot.Fs.slot_value
                              slot.Fs.slot_representation
                          with
                          | Ok (Some r) -> Some r.Fs.ref_digest
                          | _ -> None)
                        (Fs.rollout_image_reference_slots json))
                    jsons
                in
                let unavailable =
                  {
                    Fs.unavailable_digests = digests;
                    Fs.unavailable_invalid_replay_sources = 0;
                  }
                in
                Ok
                  (items_of_jsons
                     (List.map
                        (Fs.replace_unavailable_in_rollout_item unavailable)
                        jsons))
            | Some home -> (
                match
                  Db.hydrate_rollout_images ~codex_home:home ~owner jsons
                with
                | Ok (hydrated, _unavailable) -> Ok (items_of_jsons hydrated)
                | Error message -> io_error "other" message)))
let load_rollout_items path =
  match load_stored_items path with
  | Error e -> Error e
  | Ok (items, thread_id, parse_errors) -> (
      match hydrate_recorded_images path items with
      | Ok items -> Ok (items, thread_id, parse_errors)
      | Error e -> Error e)
let get_rollout_history path =
  match load_rollout_items path with
  | Error e -> Error e
  | Ok (items, thread_id, _errors) -> (
      match thread_id with
      | None ->
          io_error "other" "failed to parse thread ID from rollout file"
      | Some conversation_id ->
          if items = [] then Ok R.Initial_new
          else
            Ok
              (R.Initial_resumed
                 {
                   R.conversation_id;
                   R.history = items;
                   R.rollout_path = Some (Fs.plain_rollout_path path);
                 }))
(* ---------- state runtime handle / init gate ---------- *)
type state_runtime = {
  rt_sqlite_home : string;
  rt_provider : string;
  rt_closed : bool ref;
}
let runtime_init ~sqlite_home ~provider =
  match Db.init_db ~codex_home:sqlite_home Db.Db_state with
  | Error message -> io_error "other" message
  | Ok _db ->
      Ok
        {
          rt_sqlite_home = sqlite_home;
          rt_provider = provider;
          rt_closed = ref false;
        }
let runtime_close runtime = runtime.rt_closed := true
let runtime_is_closed runtime = !(runtime.rt_closed)
let runtime_guard runtime =
  if !(runtime.rt_closed) then
    io_error "other" "state database is closed"
  else Ok ()
let runtime_get_thread runtime thread_id =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match Db.get_thread ~codex_home:runtime.rt_sqlite_home thread_id with
      | Ok value -> Ok value
      | Error message -> io_error "other" message)
let runtime_upsert_thread runtime metadata =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match
        Db.upsert_thread
          (Db.db_path ~codex_home:runtime.rt_sqlite_home Db.Db_state)
          metadata
      with
      | Ok () -> Ok ()
      | Error message -> io_error "other" message)
let runtime_get_backfill_state runtime =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match Db.get_backfill_state ~codex_home:runtime.rt_sqlite_home with
      | Ok state -> Ok state
      | Error message -> io_error "other" message)
let runtime_try_claim_backfill runtime ~lease_seconds =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match
        Db.try_claim_backfill ~codex_home:runtime.rt_sqlite_home
          ~lease_seconds
      with
      | Ok claimed -> Ok claimed
      | Error message -> io_error "other" message)
let runtime_mark_backfill_complete runtime ~last_watermark =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match
        Db.mark_backfill_complete ~codex_home:runtime.rt_sqlite_home
          ~last_watermark
      with
      | Ok () -> Ok ()
      | Error message -> io_error "other" message)
let runtime_set_thread_memory_mode runtime thread_id mode =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match
        Db.set_thread_memory_mode ~codex_home:runtime.rt_sqlite_home
          thread_id mode
      with
      | Ok changed -> Ok changed
      | Error message -> io_error "other" message)
let runtime_get_thread_memory_mode runtime thread_id =
  match runtime_guard runtime with
  | Error e -> Error e
  | Ok () -> (
      match
        Db.get_thread_memory_mode ~codex_home:runtime.rt_sqlite_home
          thread_id
      with
      | Ok mode -> Ok mode
      | Error message -> io_error "other" message)
let runtime_find_rollout_path_by_id runtime thread_id archived_only =
  match runtime_guard runtime with
  | Error _ -> None
  | Ok () -> (
      match
        Db.find_rollout_path_by_id ~codex_home:runtime.rt_sqlite_home
          thread_id
      with
      | Ok (Some path) ->
          (match archived_only with
           | Some wanted -> (
               match runtime_get_thread runtime thread_id with
               | Ok (Some metadata) when metadata.Db.archived = wanted ->
                   Some path
               | _ -> None)
           | None -> Some path)
      | _ -> None)
let startup_backfill_poll_interval_ms = 1000
let startup_backfill_wait_timeout_ms = 30_000
let wait_for_backfill_gate runtime ~codex_home ~provider
    ~backfill_lease_seconds ~poll_ms ~timeout_ms =
  let started = Unix.gettimeofday () in
  let rec loop () =
    match runtime_get_backfill_state runtime with
    | Error e ->
        Error
          (Printf.sprintf "failed to read backfill state at %s: %s"
             codex_home e.Fs.io_message)
    | Ok state when state.Db.backfill_status = "complete" -> Ok ()
    | Ok _ -> (
        let lease =
          Option.value backfill_lease_seconds
            ~default:Db.backfill_lease_seconds
        in
        ignore
          (Db.backfill_sessions_with_lease ~codex_home
             ~sqlite_home:runtime.rt_sqlite_home ~default_provider:provider
             ~lease_seconds:lease);
        match runtime_get_backfill_state runtime with
        | Error e ->
            Error
              (Printf.sprintf
                 "failed to read backfill state at %s after startup \
                  backfill: %s"
                 codex_home e.Fs.io_message)
        | Ok state when state.Db.backfill_status = "complete" -> Ok ()
        | Ok state ->
            let elapsed_ms =
              int_of_float ((Unix.gettimeofday () -. started) *. 1000.0)
            in
            if elapsed_ms >= timeout_ms then
              Error
                (Printf.sprintf
                   "timed out waiting for state db backfill at %s after \
                    %dms (status: %s)"
                   codex_home timeout_ms state.Db.backfill_status)
            else begin
              Unix.sleepf (float_of_int poll_ms /. 1000.0);
              loop ()
            end)
  in
  loop ()
let try_init_with_lease config ~backfill_lease_seconds ~poll_ms ~timeout_ms =
  match
    runtime_init ~sqlite_home:config.cfg_sqlite_home
      ~provider:config.cfg_model_provider_id
  with
  | Error e -> Error e.Fs.io_message
  | Ok runtime -> (
      match
        wait_for_backfill_gate runtime ~codex_home:config.cfg_codex_home
          ~provider:config.cfg_model_provider_id ~backfill_lease_seconds
          ~poll_ms ~timeout_ms
      with
      | Ok () -> Ok runtime
      | Error message ->
          runtime_close runtime;
          Error message)
let try_init config =
  try_init_with_lease config ~backfill_lease_seconds:None
    ~poll_ms:startup_backfill_poll_interval_ms
    ~timeout_ms:startup_backfill_wait_timeout_ms
let state_db_init config =
  match try_init config with Ok runtime -> Some runtime | Error _ -> None
let get_state_db config =
  let state_path =
    Db.db_path ~codex_home:config.cfg_sqlite_home Db.Db_state
  in
  if not (Fs.file_exists state_path) then None
  else
    match
      runtime_init ~sqlite_home:config.cfg_sqlite_home
        ~provider:config.cfg_model_provider_id
    with
    | Error _ -> None
    | Ok runtime -> (
        match runtime_get_backfill_state runtime with
        | Ok state when state.Db.backfill_status = "complete" ->
            Some runtime
        | _ -> None)
(* reconcile_rollout / read_repair_rollout_path over a handle:
   the DB lives at the runtime's sqlite home, extraction and
   the name index at the rollout's codex home. *)
let reconcile_rollout runtime ~codex_home ~default_provider
    ?archived_only ?name_index_home rollout_path =
  match runtime with
  | None -> ()
  | Some runtime ->
      if not (runtime_is_closed runtime) then
        ignore
          (Db.reconcile_rollout ~codex_home
             ~sqlite_home:runtime.rt_sqlite_home ~default_provider
             ?archived_only ?name_index_home rollout_path)
let read_repair_rollout_path runtime ~codex_home thread_id archived_only
    rollout_path =
  match runtime with
  | None -> ()
  | Some runtime ->
      if not (runtime_is_closed runtime) then
        Listing.read_repair_rollout_path ~sqlite_home:runtime.rt_sqlite_home
          codex_home thread_id archived_only rollout_path
(* ---------- list_threads_db (state_db.rs) ---------- *)
type anchor = { anchor_ts_millis : int64; anchor_id : string option }
(* cursor_to_anchor: millis truncation, recency tie-breaker
   (the cursor's thread id) preserved. *)
let cursor_to_anchor = function
  | None -> None
  | Some cursor ->
      let ts = cursor.List_core.cursor_ts in
      let millis =
        Int64.add
          (Int64.mul ts.List_core.ts_secs 1000L)
          (Int64.of_int (ts.List_core.ts_nanos / 1_000_000))
      in
      Some { anchor_ts_millis = millis; anchor_id = cursor.List_core.cursor_id }
let cursor_of_anchor anchor =
  List_core.cursor_of_anchor
    (Int64.mul anchor.anchor_ts_millis 1_000_000L)
    anchor.anchor_id
(* One threads row as list_threads_db returns it: the metadata
   projection plus section/project/daybreak list fields. *)
type db_thread_row = {
  row_metadata : Db.thread_metadata;
  row_section : J.t option;
  row_project_id : string option;
  row_daybreak_enabled : bool option;
  row_parent_thread_id : string option;
}
type db_threads_page = {
  db_items : db_thread_row list;
  db_next_anchor : anchor option;
  db_num_scanned_rows : int;
}
let parse_quote_rows out =
  let n = String.length out in
  let rows = ref [] in
  let row = ref [] in
  let i = ref 0 in
  let push_value v = row := v :: !row in
  let push_row () =
    if !row <> [] then begin
      rows := List.rev !row :: !rows;
      row := []
    end
  in
  while !i < n do
    let c = out.[!i] in
    if c = '\n' then begin
      push_row ();
      incr i
    end
    else if c = ',' then incr i
    else if c = '\'' then begin
      incr i;
      let buf = Buffer.create 64 in
      let closed = ref false in
      while not !closed && !i < n do
        if out.[!i] = '\'' then begin
          if !i + 1 < n && out.[!i + 1] = '\'' then begin
            Buffer.add_char buf '\'';
            i := !i + 2
          end
          else begin
            closed := true;
            incr i
          end
        end
        else begin
          Buffer.add_char buf out.[!i];
          incr i
        end
      done;
      push_value (Some (Buffer.contents buf))
    end
    else begin
      let start = !i in
      while !i < n && out.[!i] <> ',' && out.[!i] <> '\n' do
        incr i
      done;
      let token = String.sub out start (!i - start) in
      push_value (if token = "NULL" then None else Some token)
    end
  done;
  push_row ();
  List.rev !rows
let workers_sort_key = function
  | List_core.Created_at -> Workers.Sort_created_at
  | List_core.Updated_at -> Workers.Sort_updated_at
  | List_core.Recency_at -> Workers.Sort_recency_at
let workers_sort_direction = function
  | List_core.Asc -> Workers.Sort_asc
  | List_core.Desc -> Workers.Sort_desc
let source_filter_string = function
  | J.String s -> s
  | other -> J.to_string other
let row_of_columns has_parent columns =
  let get index =
    match List.nth_opt columns index with Some v -> v | None -> None
  in
  let get_str index = Option.value (get index) ~default:"" in
  let get_i64 index =
    match get index with
    | Some s -> Option.value (Int64.of_string_opt s) ~default:0L
    | None -> 0L
  in
  let empty_none = function Some "" | None -> None | v -> v in
  let created_ms = get_i64 3 in
  let updated_ms = get_i64 4 in
  let recency_ms = get_i64 5 in
  let section =
    match get 28 with
    | None -> None
    | Some id ->
        Some
          (J.Object
             [
               ("id", J.String id);
               ( "name",
                 match get 29 with
                 | Some name -> J.String name
                 | None -> J.Null );
               ( "appearance",
                 match get 30 with
                 | Some appearance -> (
                     match J.of_string_result appearance with
                     | Ok value -> value
                     | Error _ -> J.String appearance)
                 | None -> J.Null );
             ])
  in
  {
    row_metadata =
      {
        Db.id = get_str 0;
        Db.rollout_path = get_str 2;
        Db.created_at = Int64.div created_ms 1000L;
        Db.updated_at = Int64.div updated_ms 1000L;
        Db.recency_at = Int64.div recency_ms 1000L;
        Db.created_at_ms = created_ms;
        Db.updated_at_ms = updated_ms;
        Db.recency_at_ms = recency_ms;
        Db.source = get_str 6;
        Db.history_mode =
          (match get 10 with Some s when s <> "" -> s | _ -> "legacy");
        Db.thread_source = empty_none (get 11);
        Db.agent_nickname = get 12;
        Db.agent_role = get 13;
        Db.agent_path = get 14;
        Db.originator = get 7;
        Db.creator_user_id = get 8;
        Db.creator_account_id = get 9;
        Db.attached_thread_parent_id = get 1;
        Db.model_provider = get_str 15;
        Db.model = get 16;
        Db.reasoning_effort = get 17;
        Db.cwd = get_str 18;
        Db.title = get_str 20;
        Db.name = get 21;
        Db.sandbox_policy = get_str 23;
        Db.approval_mode = get_str 24;
        Db.tokens_used = get_i64 25;
        Db.has_user_event = get_str 26 <> "";
        Db.archived = get 27 <> None;
        Db.archived_at = Option.map Int64.of_string (get 27);
        Db.first_user_message = empty_none (get 26);
        Db.preview = empty_none (get 22);
        Db.cli_version = empty_none (get 19);
        Db.memory_mode = None;
        Db.git_sha = get 35;
        Db.git_branch = get 36;
        Db.git_origin_url = get 37;
      };
    row_section = section;
    row_project_id = get 33;
    row_daybreak_enabled =
      (match get 34 with Some "1" -> Some true | Some _ -> Some false | None -> None);
    row_parent_thread_id = (if has_parent then get 38 else None);
  }
let sort_millis_of_row sort_key row =
  match sort_key with
  | List_core.Created_at -> row.row_metadata.Db.created_at_ms
  | List_core.Updated_at -> row.row_metadata.Db.updated_at_ms
  | List_core.Recency_at -> row.row_metadata.Db.recency_at_ms
(* One state list_threads page: page_size+1 fetch, overflow
   folds into next_anchor (workers plan verbatim). *)
let state_list_threads_page runtime ~page_size ~options ~relation_filter
    ~sort_key =
  let statement =
    Workers.push_list_threads_query options relation_filter (page_size + 1)
  in
  let db = Db.db_path ~codex_home:runtime.rt_sqlite_home Db.Db_state in
  match
    Db.exec_sql db
      (".mode quote\n" ^ Stores.render_statement statement ^ ";\n")
  with
  | Error _ -> None
  | Ok out ->
      let rows =
        List.map
          (row_of_columns (relation_filter <> None))
          (parse_quote_rows out)
      in
      let kept, scanned, overflow =
        Workers.fold_threads_page ~page_size rows
      in
      let next_anchor =
        if overflow then
          match List.rev kept with
          | last :: _ ->
              Some
                {
                  anchor_ts_millis = sort_millis_of_row sort_key last;
                  anchor_id = Some last.row_metadata.Db.id;
                }
          | [] -> None
        else None
      in
      Some
        {
          db_items = kept;
          db_next_anchor = next_anchor;
          db_num_scanned_rows = scanned;
        }
(* list_threads_db: mismatched sqlite config or a failed query
   is None (never a cleanup); stale rollout paths are dropped
   and the page refills from the next anchor. *)
let list_threads_db runtime ~sqlite_home ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~include_attached_threads ~archived ~search_term =
  match runtime with
  | None -> None
  | Some runtime ->
      if runtime_is_closed runtime || runtime.rt_sqlite_home <> sqlite_home
      then None
      else
        let relation_filter =
          if include_attached_threads then Some Workers.Include_attached
          else None
        in
        let rec collect items anchor scanned =
          if List.length items >= page_size then
            Some
              {
                db_items = items;
                db_next_anchor = anchor;
                db_num_scanned_rows = scanned;
              }
          else
            let options =
              {
                Workers.included_thread_ids = None;
                Workers.archived_only = archived;
                Workers.allowed_sources =
                  List.map source_filter_string allowed_sources;
                Workers.model_providers;
                Workers.cwd_filters =
                  Option.map
                    (List.map Db.normalize_cwd_for_state_db)
                    cwd_filters;
                Workers.section = None;
                Workers.project_id = None;
                Workers.anchor =
                  Option.map
                    (fun a ->
                      {
                        Workers.anchor_ts_millis = a.anchor_ts_millis;
                        Workers.anchor_id = a.anchor_id;
                      })
                    anchor;
                Workers.sort_key = workers_sort_key sort_key;
                Workers.sort_direction = workers_sort_direction sort_direction;
                Workers.search_term;
              }
            in
            (match
               state_list_threads_page runtime
                 ~page_size:(page_size - List.length items) ~options
                 ~relation_filter ~sort_key
             with
             | None -> None
             | Some page ->
                 let scanned = scanned + page.db_num_scanned_rows in
                 let items =
                   List.fold_left
                     (fun acc row ->
                       match
                         Fs.existing_rollout_path
                           row.row_metadata.Db.rollout_path
                       with
                       | Some existing ->
                           acc
                           @ [
                               {
                                 row with
                                 row_metadata =
                                   {
                                     row.row_metadata with
                                     Db.rollout_path = existing;
                                   };
                               };
                             ]
                       | None -> acc)
                     items page.db_items
                 in
                 if
                   List.length items = page_size
                   || page.db_next_anchor = None
                 then
                   Some
                     {
                       db_items = items;
                       db_next_anchor = page.db_next_anchor;
                       db_num_scanned_rows = scanned;
                     }
                 else collect items page.db_next_anchor scanned)
        in
        collect [] (cursor_to_anchor cursor) 0
(* thread_item_from_state_metadata *)
let format_secs_rfc3339 millis =
  List_core.format_rfc3339
    { List_core.ts_secs = Int64.div millis 1000L; List_core.ts_nanos = 0 }
let format_millis_rfc3339 millis =
  let secs = Int64.div millis 1000L in
  let rem = Int64.rem millis 1000L in
  let text =
    List_core.format_rfc3339
      {
        List_core.ts_secs = secs;
        List_core.ts_nanos = Int64.to_int rem * 1_000_000;
      }
  in
  if rem = 0L then
    String.sub text 0 (String.length text - 1) ^ ".000Z"
  else text
let thread_item_from_db_row row =
  let m = row.row_metadata in
  {
    List_core.ti_originator = m.Db.originator;
    List_core.ti_path = m.Db.rollout_path;
    List_core.ti_thread_id = Some m.Db.id;
    List_core.ti_first_user_message = m.Db.first_user_message;
    List_core.ti_preview = m.Db.preview;
    List_core.ti_section = row.row_section;
    List_core.ti_project_id = row.row_project_id;
    List_core.ti_daybreak_enabled = row.row_daybreak_enabled;
    List_core.ti_cwd = Some m.Db.cwd;
    List_core.ti_git_branch = m.Db.git_branch;
    List_core.ti_git_sha = m.Db.git_sha;
    List_core.ti_git_origin_url = m.Db.git_origin_url;
    List_core.ti_source =
      Some
        (match J.of_string_result m.Db.source with
         | Ok value -> value
         | Error _ -> J.String m.Db.source);
    List_core.ti_history_mode = m.Db.history_mode;
    List_core.ti_attached_to_thread_id = m.Db.attached_thread_parent_id;
    List_core.ti_parent_thread_id = row.row_parent_thread_id;
    List_core.ti_agent_nickname = m.Db.agent_nickname;
    List_core.ti_agent_role = m.Db.agent_role;
    List_core.ti_model_provider = Some m.Db.model_provider;
    List_core.ti_model = m.Db.model;
    List_core.ti_reasoning_effort = m.Db.reasoning_effort;
    List_core.ti_cli_version = m.Db.cli_version;
    List_core.ti_created_at = Some (format_secs_rfc3339 m.Db.created_at_ms);
    List_core.ti_updated_at = Some (format_millis_rfc3339 m.Db.updated_at_ms);
    List_core.ti_recency_at = Some (format_millis_rfc3339 m.Db.recency_at_ms);
  }
let threads_page_of_db_page page =
  {
    List_core.page_items = List.map thread_item_from_db_row page.db_items;
    List_core.page_next_cursor = Option.map cursor_of_anchor page.db_next_anchor;
    List_core.page_num_scanned_files = page.db_num_scanned_rows;
    List_core.page_reached_scan_cap = false;
  }
(* fill_missing_thread_item_metadata: identity (path/thread)
   stays filesystem; git fields prefer state; section/project/
   daybreak/model/effort overwrite; preview has the paginated
   inherited-preview arm. *)
let fill_missing_thread_item_metadata item state_item =
  let open List_core in
  let preview =
    if
      item.ti_preview = None
      || (item.ti_history_mode = "paginated"
          && (match state_item.ti_preview with
              | Some preview ->
                  preview <> ""
                  && Some preview <> state_item.ti_first_user_message
              | None -> false))
    then state_item.ti_preview
    else item.ti_preview
  in
  let or_else current fallback =
    match current with Some _ -> current | None -> fallback
  in
  let prefer_state current state =
    match state with Some _ -> state | None -> current
  in
  {
    item with
    ti_originator = or_else item.ti_originator state_item.ti_originator;
    ti_preview = preview;
    ti_first_user_message =
      or_else item.ti_first_user_message state_item.ti_first_user_message;
    ti_section = state_item.ti_section;
    ti_project_id = state_item.ti_project_id;
    ti_daybreak_enabled = state_item.ti_daybreak_enabled;
    ti_model = state_item.ti_model;
    ti_reasoning_effort = state_item.ti_reasoning_effort;
    ti_cwd = or_else item.ti_cwd state_item.ti_cwd;
    ti_git_branch = prefer_state item.ti_git_branch state_item.ti_git_branch;
    ti_git_sha = prefer_state item.ti_git_sha state_item.ti_git_sha;
    ti_git_origin_url =
      prefer_state item.ti_git_origin_url state_item.ti_git_origin_url;
    ti_source = or_else item.ti_source state_item.ti_source;
    ti_attached_to_thread_id =
      or_else item.ti_attached_to_thread_id
        state_item.ti_attached_to_thread_id;
    ti_parent_thread_id =
      or_else item.ti_parent_thread_id state_item.ti_parent_thread_id;
    ti_agent_nickname =
      or_else item.ti_agent_nickname state_item.ti_agent_nickname;
    ti_agent_role = or_else item.ti_agent_role state_item.ti_agent_role;
    ti_model_provider =
      or_else item.ti_model_provider state_item.ti_model_provider;
    ti_cli_version = or_else item.ti_cli_version state_item.ti_cli_version;
    ti_created_at = or_else item.ti_created_at state_item.ti_created_at;
    ti_updated_at = or_else item.ti_updated_at state_item.ti_updated_at;
    ti_recency_at = prefer_state item.ti_recency_at state_item.ti_recency_at;
  }
let fill_missing_from_state_db runtime page =
  match runtime with
  | None -> page
  | Some runtime ->
      {
        page with
        List_core.page_items =
          List.map
            (fun item ->
              match item.List_core.ti_thread_id with
              | None -> item
              | Some thread_id -> (
                  match runtime_get_thread runtime thread_id with
                  | Ok (Some metadata) ->
                      fill_missing_thread_item_metadata item
                        (thread_item_from_db_row
                           {
                             row_metadata = metadata;
                             row_section = None;
                             row_project_id = None;
                             row_daybreak_enabled = None;
                             row_parent_thread_id = None;
                           })
                  | _ -> item))
            page.List_core.page_items;
      }
(* ---------- list_threads orchestration (recorder.rs) ---------- *)
type archive_filter = Archive_active | Archive_archived
type repair_mode = Repair_scan_and_repair | Repair_state_db_only
let truncate_fs_page page page_size sort_key =
  if List.length page.List_core.page_items <= page_size then page
  else
    let items =
      List.filteri (fun i _ -> i < page_size) page.List_core.page_items
    in
    {
      page with
      List_core.page_items = items;
      List_core.page_next_cursor =
        (match List.rev items with
         | last :: _ -> List_core.filesystem_cursor last sort_key
         | [] -> None);
    }
let page_from_filesystem_scan page sort_direction page_size sort_key =
  match sort_direction with
  | List_core.Asc when sort_key <> List_core.Recency_at -> page
  | _ -> truncate_fs_page page page_size sort_key
let filter_by_search_term codex_home items search_term =
  match search_term with
  | None -> items
  | Some term ->
      let ids =
        List.filter_map (fun item -> item.List_core.ti_thread_id) items
      in
      let names = Fs.find_thread_names_by_ids codex_home ids in
      List.filter
        (fun item ->
          match item.List_core.ti_thread_id with
          | Some id -> (
              match List.assoc_opt id names with
              | Some title ->
                  let rec contains i =
                    i + String.length term <= String.length title
                    && (String.sub title i (String.length term) = term
                        || contains (i + 1))
                  in
                  contains 0
              | None -> false)
          | None -> false)
        items
let list_from_files_desc config ~page_size ~cursor ~sort_key ~file_config
    ~search_term =
  let root =
    Filename.concat config.cfg_codex_home
      (match file_config.List_core.tlc_layout with
       | List_core.Flat -> R.archived_sessions_subdir
       | List_core.Nested_by_date -> R.sessions_subdir)
  in
  match search_term with
  | None ->
      Listing.get_threads_in_root root page_size cursor sort_key file_config
  | Some _ ->
      let scan_page_size = max 256 (min 2048 (page_size * 8)) in
      let rec loop matching scanned reached_cap page_cursor =
        let page =
          Listing.get_threads_in_root root scan_page_size page_cursor
            sort_key file_config
        in
        let scanned = scanned + page.List_core.page_num_scanned_files in
        let reached_cap =
          reached_cap || page.List_core.page_reached_scan_cap
        in
        let matching =
          matching
          @ filter_by_search_term config.cfg_codex_home
              page.List_core.page_items search_term
        in
        if
          List.length matching > page_size
          || page.List_core.page_next_cursor = None
        then (matching, scanned, reached_cap, page.List_core.page_next_cursor)
        else loop matching scanned reached_cap page.List_core.page_next_cursor
      in
      let matching, scanned, reached_cap, page_cursor =
        loop [] 0 false cursor
      in
      let more =
        List.length matching > page_size || page_cursor <> None || reached_cap
      in
      let items = List.filteri (fun i _ -> i < page_size) matching in
      {
        List_core.page_items = items;
        List_core.page_next_cursor =
          (if more then
             match List.rev items with
             | last :: _ -> List_core.filesystem_cursor last sort_key
             | [] -> None
           else None);
        List_core.page_num_scanned_files = scanned;
        List_core.page_reached_scan_cap = reached_cap;
      }
let list_from_files_asc config ~page_size ~cursor ~sort_key ~file_config
    ~search_term =
  let scan_page_size = max 256 (min 2048 (page_size * 8)) in
  let rec collect all scanned reached_cap page_cursor =
    let page =
      list_from_files_desc config ~page_size:scan_page_size
        ~cursor:page_cursor ~sort_key ~file_config ~search_term:None
    in
    let all = all @ page.List_core.page_items in
    let scanned = scanned + page.List_core.page_num_scanned_files in
    let reached_cap = reached_cap || page.List_core.page_reached_scan_cap in
    match page.List_core.page_next_cursor with
    | None -> (all, scanned, reached_cap)
    | Some next -> collect all scanned reached_cap (Some next)
  in
  let all, scanned, reached_cap = collect [] 0 false None in
  let all = filter_by_search_term config.cfg_codex_home all search_term in
  let keyed =
    List.filter_map
      (fun item ->
        Option.map
          (fun key -> (key, item))
          (List_core.filesystem_sort_key item sort_key))
      all
  in
  let keyed =
    List.sort
      (fun ((ts_a, id_a), _) ((ts_b, id_b), _) ->
        match List_core.compare_timestamp ts_a ts_b with
        | 0 -> String.compare id_a id_b
        | c -> c)
      keyed
  in
  let all = List.map snd keyed in
  let all =
    match cursor with
    | None -> all
    | Some cursor ->
        List.filter
          (fun item ->
            match List_core.filesystem_sort_key item sort_key with
            | None -> false
            | Some (ts, id) -> (
                match cursor.List_core.cursor_id with
                | Some anchor_id ->
                    (match
                       List_core.compare_timestamp ts
                         cursor.List_core.cursor_ts
                     with
                     | 0 -> id > anchor_id
                     | c -> c > 0)
                | None ->
                    List_core.compare_timestamp ts cursor.List_core.cursor_ts
                    > 0))
          all
  in
  let more = List.length all > page_size || reached_cap in
  let items = List.filteri (fun i _ -> i < page_size) all in
  {
    List_core.page_items = items;
    List_core.page_next_cursor =
      (if more then
         match List.rev items with
         | last :: _ -> List_core.filesystem_cursor last sort_key
         | [] -> None
       else None);
    List_core.page_num_scanned_files = scanned;
    List_core.page_reached_scan_cap = reached_cap;
  }
let list_threads_with_db_fallback runtime config ~page_size ~cursor
    ~sort_key ~sort_direction ~allowed_sources ~model_providers
    ~cwd_filters ~default_provider ~archive_filter ~repair_mode
    ~search_term ~include_attached_threads =
  let archived = archive_filter = Archive_archived in
  let db_page () =
    list_threads_db runtime ~sqlite_home:config.cfg_sqlite_home ~page_size
      ~cursor ~sort_key ~sort_direction ~allowed_sources ~model_providers
      ~cwd_filters ~include_attached_threads ~archived ~search_term
  in
  if repair_mode = Repair_state_db_only then
    match db_page () with
    | Some page -> Ok (threads_page_of_db_page page)
    | None ->
        io_error "other" "failed to list threads from state database"
  else if cwd_filters = Some [] then Ok List_core.threads_page_empty
  else
    let listing_has_metadata_filters =
      allowed_sources <> [] || model_providers <> None
      || cwd_filters <> None || search_term <> None
    in
    let file_config =
      {
        List_core.tlc_allowed_sources = allowed_sources;
        List_core.tlc_model_providers = model_providers;
        List_core.tlc_cwd_filters = cwd_filters;
        List_core.tlc_default_provider = default_provider;
        List_core.tlc_layout =
          (if archived then List_core.Flat else List_core.Nested_by_date);
        List_core.tlc_include_attached_threads = include_attached_threads;
      }
    in
    let fs_page =
      match sort_direction with
      | List_core.Asc ->
          let scan_size =
            if sort_key = List_core.Recency_at && runtime <> None then
              page_size + 1
            else page_size
          in
          list_from_files_asc config ~page_size:scan_size ~cursor ~sort_key
            ~file_config ~search_term
      | List_core.Desc ->
          list_from_files_desc config ~page_size:(page_size * 2) ~cursor
            ~sort_key ~file_config ~search_term
    in
    match runtime with
    | None ->
        Ok
          (page_from_filesystem_scan fs_page sort_direction page_size
             sort_key)
    | Some _ ->
        let fs_ids =
          List.filter_map
            (fun item -> item.List_core.ti_thread_id)
            fs_page.List_core.page_items
        in
        List.iter
          (fun item ->
            if search_term <> None then
              reconcile_rollout runtime ~codex_home:config.cfg_codex_home
                ~default_provider ~archived_only:archived
                ~name_index_home:config.cfg_codex_home item.List_core.ti_path
            else
              read_repair_rollout_path runtime
                ~codex_home:config.cfg_codex_home item.List_core.ti_thread_id
                (Some archived) item.List_core.ti_path)
          fs_page.List_core.page_items;
        (match db_page () with
         | Some page ->
             if
               search_term <> None
               && (page.db_items <> [] || cursor <> None)
             then begin
               List.iter
                 (fun row ->
                   reconcile_rollout runtime
                     ~codex_home:config.cfg_codex_home ~default_provider
                     ~archived_only:archived
                     row.row_metadata.Db.rollout_path)
                 page.db_items;
               match db_page () with
               | Some repaired -> Ok (threads_page_of_db_page repaired)
               | None -> Ok (threads_page_of_db_page page)
             end
             else if listing_has_metadata_filters then begin
               List.iter
                 (fun row ->
                   if not (List.mem row.row_metadata.Db.id fs_ids) then
                     reconcile_rollout runtime
                       ~codex_home:config.cfg_codex_home ~default_provider
                       ~archived_only:archived
                       row.row_metadata.Db.rollout_path)
                 page.db_items;
               if sort_key = List_core.Recency_at then
                 match db_page () with
                 | Some repaired -> Ok (threads_page_of_db_page repaired)
                 | None -> Ok (threads_page_of_db_page page)
               else
                 Ok
                   (fill_missing_from_state_db runtime
                      (page_from_filesystem_scan fs_page sort_direction
                         page_size sort_key))
             end
             else Ok (threads_page_of_db_page page)
         | None ->
             if listing_has_metadata_filters then
               Ok
                 (fill_missing_from_state_db runtime
                    (page_from_filesystem_scan fs_page sort_direction
                       page_size sort_key))
             else
               Ok
                 (page_from_filesystem_scan fs_page sort_direction page_size
                    sort_key))
let list_threads runtime config ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider ~search_term ~include_attached_threads =
  list_threads_with_db_fallback runtime config ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider ~archive_filter:Archive_active
    ~repair_mode:Repair_scan_and_repair ~search_term
    ~include_attached_threads
let list_threads_from_state_db runtime config ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider ~search_term =
  list_threads_with_db_fallback runtime config ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider ~archive_filter:Archive_active
    ~repair_mode:Repair_state_db_only ~search_term
    ~include_attached_threads:false
let list_archived_threads runtime config ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider ~search_term ~include_attached_threads =
  list_threads_with_db_fallback runtime config ~page_size ~cursor ~sort_key
    ~sort_direction ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider ~archive_filter:Archive_archived
    ~repair_mode:Repair_scan_and_repair ~search_term
    ~include_attached_threads
(* resume_candidate_matches_cwd: cached cwd first, then the
   latest turn_context in the rollout, then extracted
   metadata cwd. *)
let resume_candidate_matches_cwd rollout_path cached_cwd cwd
    default_provider =
  let matches session_cwd =
    List_core.paths_match_after_normalization session_cwd cwd
  in
  match cached_cwd with
  | Some session_cwd when matches session_cwd -> true
  | _ -> (
      let latest_turn_cwd =
        match load_stored_items rollout_path with
        | Ok (items, _, _) ->
            List.rev items
            |> List.find_map (function
                 | R.Item_turn_context turn -> Some turn.Proto.cwd
                 | _ -> None)
        | Error _ -> None
      in
      match latest_turn_cwd with
      | Some session_cwd -> matches session_cwd
      | None -> (
          match
            Db.extract_metadata_from_rollout_outcome ~rollout_path
              ~default_provider ()
          with
          | Ok outcome -> matches outcome.Db.outcome_metadata.Db.cwd
          | Error _ -> false))
