(* rollout_reference_index.rs (round 19): RolloutReferenceIndex,
   executable. Indexes direct fork references (history_base)
   and attached children from local rollout metadata, keyed
   by immutable rollout ID. Scan order is the upstream stack
   order (roots popped last-first, so active storage wins a
   duplicate rollout ID over the archive); directory entries
   are visited sorted for determinism where upstream leaves
   read_dir order unspecified. A compressed sibling hidden
   by an existing plain file is skipped (RolloutFile::
   from_path), filename thread IDs only nominate candidates
   for the filtered scans, and session metadata decides
   ownership. Async is its synchronous body. ococ overlap
   registered only: ococ has no codex rollout reference
   index; nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem

type history_position = {
  hp_thread_id : string;
  hp_end_ordinal_exclusive : int64;
  hp_end_byte_offset : int64;
}

type indexed_rollout = {
  ir_thread_id : string;
  ir_path : string;
  ir_history_base : history_position option;
  ir_attached_to_thread_id : string option;
}

type index = {
  rollouts_by_id : (string * indexed_rollout) list;
  reference_counts_by_rollout : (string * int) list;
}

(* RolloutFile::from_path: loose rollout name, compressed
   sibling hidden by an existing plain file is skipped.
   Returns the physical path and its plain file name. *)
let rollout_file_from_path path =
  let name = Filename.basename path in
  match Fs.parse_rollout_file_name name with
  | None -> None
  | Some plain_name ->
      if
        Fs.is_compressed_path path
        && Fs.file_exists (Fs.plain_rollout_path path)
      then None
      else Some (path, plain_name)

(* read_session_meta_line: the canonical first session_meta
   payload; unreadable or meta-less rollouts are skipped by
   the scan. *)
let read_session_meta_payload path =
  match Fs.read_rollout_lines path with
  | Error _ -> None
  | Ok lines ->
      List.find_map
        (fun line ->
          match J.of_string_result (String.trim line) with
          | Ok value
            when J.opt_string value "type" = Some "session_meta" ->
              J.find "payload" value
          | _ -> None)
        lines

let history_position_of_json = function
  | Some (J.Object _ as base) -> (
      match J.opt_string base "thread_id" with
      | Some thread_id ->
          Some
            { hp_thread_id = thread_id;
              hp_end_ordinal_exclusive =
                J.int64_or base "end_ordinal_exclusive" 0L;
              hp_end_byte_offset =
                J.int64_or base "end_byte_offset" 0L }
      | None -> None)
  | _ -> None

let scan_paths roots thread_ids =
  let rollouts = ref [] in
  (* Upstream Vec::pop takes the last root first, so the
     active root (pushed last) is scanned before the
     archive and wins duplicate rollout IDs. *)
  let stack = ref (List.rev roots) in
  while !stack <> [] do
    match !stack with
    | [] -> ()
    | directory :: rest ->
        stack := rest;
        (match Sys.readdir directory with
         | exception Sys_error _ -> ()
         | entries ->
             let entries = Array.to_list entries in
             let entries = List.sort String.compare entries in
             List.iter
               (fun name ->
                 let path = Filename.concat directory name in
                 let is_dir =
                   try Sys.is_directory path with Sys_error _ -> false
                 in
                 if is_dir then stack := path :: !stack
                 else
                   match rollout_file_from_path path with
                   | None -> ()
                   | Some (physical, plain_name) -> (
                       match R.parse_rollout_file_name plain_name with
                       | None -> ()
                       | Some file_name ->
                           let nominated =
                             match thread_ids with
                             | None -> true
                             | Some ids ->
                                 List.mem file_name.R.thread_id ids
                           in
                           if nominated then
                             let rollout_id = file_name.R.rollout_id in
                             if not (List.mem_assoc rollout_id !rollouts)
                             then
                               match
                                 read_session_meta_payload physical
                               with
                               | None -> ()
                               | Some payload -> (
                                   match J.opt_string payload "id" with
                                   | None -> ()
                                   | Some thread_id ->
                                       let attached =
                                         match
                                           ( J.opt_string payload
                                               "forked_from_id",
                                             J.find "attached_thread"
                                               payload )
                                         with
                                         | Some parent, Some (J.Bool true)
                                           ->
                                             Some parent
                                         | _ -> None
                                       in
                                       rollouts :=
                                         ( rollout_id,
                                           { ir_thread_id = thread_id;
                                             ir_path = physical;
                                             ir_history_base =
                                               history_position_of_json
                                                 (J.find "history_base"
                                                    payload);
                                             ir_attached_to_thread_id =
                                               attached } )
                                         :: !rollouts)))
               entries)
  done;
  let counts = ref [] in
  List.iter
    (fun (rollout_id, rollout) ->
      match rollout.ir_history_base with
      | None -> ()
      | Some base ->
          if base.hp_thread_id <> rollout_id then
            let current =
              Option.value
                (List.assoc_opt base.hp_thread_id !counts)
                ~default:0
            in
            counts :=
              (base.hp_thread_id, current + 1)
              :: List.remove_assoc base.hp_thread_id !counts)
    !rollouts;
  { rollouts_by_id = !rollouts;
    reference_counts_by_rollout = !counts }

let scan codex_home =
  scan_paths
    [ Filename.concat codex_home R.archived_sessions_subdir;
      Filename.concat codex_home R.sessions_subdir ]
    None

let scan_unarchived codex_home =
  scan_paths [ Filename.concat codex_home R.sessions_subdir ] None

let scan_unarchived_threads codex_home thread_ids =
  scan_paths
    [ Filename.concat codex_home R.sessions_subdir ]
    (Some thread_ids)

let scan_archived_threads codex_home thread_ids =
  scan_paths
    [ Filename.concat codex_home R.archived_sessions_subdir ]
    (Some thread_ids)

let reference_count index rollout_id =
  Option.value
    (List.assoc_opt rollout_id index.reference_counts_by_rollout)
    ~default:0

let history_base index rollout_id =
  match List.assoc_opt rollout_id index.rollouts_by_id with
  | Some rollout -> rollout.ir_history_base
  | None -> None

let external_attached_child index thread_ids =
  List.find_map
    (fun (_, rollout) ->
      match rollout.ir_attached_to_thread_id with
      | Some parent
        when List.mem parent thread_ids
             && not (List.mem rollout.ir_thread_id thread_ids) ->
          Some rollout.ir_thread_id
      | _ -> None)
    index.rollouts_by_id

let rollouts_for_thread index thread_id =
  List.filter_map
    (fun (rollout_id, rollout) ->
      if rollout.ir_thread_id = thread_id then
        Some (rollout_id, rollout.ir_path)
      else None)
    index.rollouts_by_id
