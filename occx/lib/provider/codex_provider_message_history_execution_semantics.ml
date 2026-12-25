(* Completeness deepening round 53 (2026-12-25):
   message-history execution本体, semantic 1:1 at 52baeae.
   Transcribes message-history/src/lib.rs whole (HistoryEntry /
   HistoryConfig shapes, history_filepath join, append_entry:
   persistence gate, parent create_dir_all, clock, serialize +
   newline single line, open read/write/create with Unix
   append + mode 0o600, owner-only permissions fix-up, then
   spawn_blocking exclusive try_lock retry loop MAX_RETRIES=10
   with 100ms sleeps, seek-end/write_all/flush/enforce under
   the lock, WouldBlock exhaustion wording; enforce_history_
   limit: no/zero cap and within-cap no-ops, soft cap
   floor(max*0.8) clamped [1,max] and never below the newest
   entry, oldest lines dropped while over target but never
   the last line, read_line UTF-8 error propagates before any
   rewrite, tail rewrite set_len(0)/seek/write/flush;
   history_metadata: (0,0) on stat failure, identity
   unwrap_or(0), (log_id,0) on open/scan failure, 8192-byte
   newline counting with Interrupted retry, spawn_blocking
   join failure defaults (0,0); lookup: open/stat warn+None,
   identity None silent None, log_id 0 wildcard vs mismatch
   None, shared-lock retry loop, BufRead::lines iteration
   with read/parse warn+None and lines after offset unread,
   lock exhaustion silent None; log_identity inode/creation/
   none) and message-history/src/batch.rs whole (cursor/
   anchor/revision shapes, lookup_batch open/metadata error
   propagation, identity unwrap_or(0), mismatch default batch,
   shared-lock loop with distinct exhaustion wording,
   scan_batch anchored-backward selection only for uncapped
   unchanged revision, capped cursors stripped of anchors,
   forward suffix retention 128 rows / 64KiB with oversized
   row replacing the suffix, backward retention with oversized
   first row alone and cap row deferred, oversized rows
   unbuffered until materialized, finish_batch continuation
   anchor at oldest retained row only when modified time
   exists, malformed rows keep offset with entry None,
   try_parse_entry strips one \n then one \r).  Filesystem/
   lock/clock primitives are host callbacks with the same
   ordering.  Overlap registered only: shaping and the real
   file execution from Codex_message_history_store; nothing
   replaced.  ococ overlap unchanged. *)

module Store = Codex_message_history_store
module J = Codex_json

let registry =
  [
    "history filename and read buffer constants";
    "history soft cap ratio and retry constants";
    "history config new copies persistence max bytes";
    "history filepath join filename";
    "entry serde field order session ts text";
    "entry ts full u64 range unsigned render";
    "entry duplicate field rejected unknown ignored";
    "entry missing or mistyped field rejected";
    "settings serde default unknown ignored";
    "settings duplicate known field rejected";
    "append persistence none skips everything";
    "append parent create before clock";
    "append parent create error propagates first";
    "append clock before epoch wording";
    "append serialize line plus newline preopen";
    "append serialize error wording preopen";
    "append open read write create append mode 600";
    "append open error propagates";
    "append owner only permissions fixup order";
    "append permissions already 600 no set";
    "append permissions error propagates prelock";
    "append lock retry wouldblock sleep 100ms";
    "append lock other error immediate";
    "append lock exhausted wouldblock wording";
    "append seek end write flush enforce under lock";
    "append write error skips flush enforce";
    "append flush error skips enforce";
    "append enforce error after write propagates";
    "enforce no cap zero cap within cap noop";
    "enforce soft cap floor clamp one max";
    "enforce target never below newest entry";
    "enforce drops oldest while over target";
    "enforce never drops last line";
    "enforce drop zero bytes no rewrite";
    "enforce read line utf8 error before rewrite";
    "enforce metadata clone seek errors propagate";
    "enforce rewrite set len seek write flush";
    "metadata stat failure zero zero";
    "metadata identity none unwraps zero";
    "metadata open failure id zero";
    "metadata counts newlines 8192 chunks";
    "metadata interrupted read retries";
    "metadata scan error id zero discards count";
    "metadata spawn blocking join failure default";
    "lookup open failure warn none";
    "lookup stat failure warn none";
    "lookup identity none silent none";
    "lookup log id zero wildcard mismatch none";
    "lookup shared lock retry sleep";
    "lookup lock other error warn none";
    "lookup lock exhausted silent none";
    "lookup lines read error at or before offset";
    "lookup lines after offset never read";
    "lookup parse failure warn none";
    "lookup offset beyond end none";
    "lookup crlf stripped final cr kept";
    "log identity inode creation none platforms";
    "batch cursor new no anchor end offset";
    "batch caps 128 rows 64 kib";
    "batch open metadata errors propagate";
    "batch identity none unwraps zero mismatch default";
    "batch shared lock loop exhaustion wording";
    "batch anchor only uncapped unchanged revision";
    "batch capped cursor anchor stripped";
    "batch forward suffix row byte caps";
    "batch forward oversized replaces suffix";
    "batch backward oversized first alone";
    "batch backward cap row deferred next batch";
    "batch oversized unbuffered until materialized";
    "batch finish anchor oldest retained modified";
    "batch finish no anchor without modified";
    "batch malformed row offset kept entry none";
    "batch try parse strips newline then cr";
    "batch unmaterialized row error wording";
  ]

let registry_count = List.length registry

(* ---------- append_entry executed ---------- *)

type lock_outcome =
  | Lock_acquired
  | Lock_would_block
  | Lock_error of string

type append_input = {
  persistence_none : bool;
  has_parent : bool;
  create_parent : (unit, string) result;
  clock : (int64, string) result;
  serialize : (string, string) result;
  open_file : (unit, string) result;
  perm_mode : int;
  set_perms : (unit, string) result;
  lock_attempts : lock_outcome list;
  seek_end : (unit, string) result;
  write_line : (unit, string) result;
  flush : (unit, string) result;
  enforce : (unit, string) result;
}

let append_ok_input =
  {
    persistence_none = false;
    has_parent = true;
    create_parent = Ok ();
    clock = Ok 1L;
    serialize = Ok "{}\n";
    open_file = Ok ();
    perm_mode = 0o600;
    set_perms = Ok ();
    lock_attempts = [ Lock_acquired ];
    seek_end = Ok ();
    write_line = Ok ();
    flush = Ok ();
    enforce = Ok ();
  }

(* Returns (result, events in upstream order).  The lock loop
   runs at most MAX_RETRIES attempts; a short host list pads
   with WouldBlock, matching a contended file. *)
let append_run input =
  if input.persistence_none then (Ok (), [ "persistence_none_skip" ])
  else
    let events = ref [] in
    let log event = events := event :: !events in
    let finish result = (result, List.rev !events) in
    let parent_step =
      if input.has_parent then begin
        log "create_dir_all_parent";
        input.create_parent
      end
      else Ok ()
    in
    match parent_step with
    | Error _ as error -> finish error
    | Ok () -> begin
        log "clock_now";
        match input.clock with
        | Error _ as error -> finish error
        | Ok _ts -> begin
            log "serialize_entry_line";
            match input.serialize with
            | Error _ as error -> finish error
            | Ok _line -> begin
                log "open_rdwr_create_append_mode_600";
                match input.open_file with
                | Error _ as error -> finish error
                | Ok () -> begin
                    log "ensure_owner_only_permissions";
                    let perm_step =
                      if input.perm_mode land 0o777 <> 0o600 then begin
                        log "set_permissions_600";
                        input.set_perms
                      end
                      else Ok ()
                    in
                    match perm_step with
                    | Error _ as error -> finish error
                    | Ok () ->
                        log "spawn_blocking";
                        let rec attempt index attempts =
                          if index >= Store.max_retries then
                            Error
                              "could not acquire exclusive lock on \
                               history file after multiple attempts"
                          else
                            let outcome, rest =
                              match attempts with
                              | outcome :: rest -> (outcome, rest)
                              | [] -> (Lock_would_block, [])
                            in
                            log "try_lock_exclusive";
                            match outcome with
                            | Lock_acquired -> begin
                                log "seek_end";
                                match input.seek_end with
                                | Error _ as error -> error
                                | Ok () -> begin
                                    log "write_all_line";
                                    match input.write_line with
                                    | Error _ as error -> error
                                    | Ok () -> begin
                                        log "flush";
                                        match input.flush with
                                        | Error _ as error -> error
                                        | Ok () ->
                                            log "enforce_history_limit";
                                            input.enforce
                                      end
                                  end
                              end
                            | Lock_would_block ->
                                if index + 1 < Store.max_retries then
                                  log "sleep_100ms";
                                attempt (index + 1) rest
                            | Lock_error message -> Error message
                        in
                        finish (attempt 0 input.lock_attempts)
                  end
              end
          end
      end

let clock_error_wording =
  "system clock before Unix epoch: system time before Unix epoch"

let serialize_error_wording detail =
  "failed to serialise history entry: " ^ detail

(* ---------- enforce_history_limit executed ---------- *)

type enforce_outcome =
  | Enforce_no_rewrite
  | Enforce_rewrite of int (* drop_bytes *)
  | Enforce_failed of string

(* lines: (byte_len, utf8_valid) per read_line row. *)
let enforce_run ~max_bytes ~current_len ~lines =
  match max_bytes with
  | None -> (Enforce_no_rewrite, [])
  | Some 0 -> (Enforce_no_rewrite, [])
  | Some cap when current_len <= cap -> (Enforce_no_rewrite, [])
  | Some cap ->
      if List.exists (fun (_, valid) -> not valid) lines then
        ( Enforce_failed "stream did not contain valid UTF-8",
          [ "metadata_len"; "try_clone"; "seek_start"; "read_lines" ] )
      else begin
        match List.rev lines with
        | [] -> (Enforce_no_rewrite, [ "metadata_len"; "read_lines" ])
        | (newest_len, _) :: _ ->
            let target = Store.trim_target_bytes cap newest_len in
            let last_index = List.length lines - 1 in
            let rec drop remaining drop_bytes index = function
              | [] -> drop_bytes
              | _ when index >= last_index -> drop_bytes
              | (len, _) :: rest ->
                  if remaining > target then
                    drop (remaining - len) (drop_bytes + len)
                      (index + 1) rest
                  else drop_bytes
            in
            let drop_bytes = drop current_len 0 0 lines in
            if drop_bytes = 0 then
              (Enforce_no_rewrite, [ "metadata_len"; "read_lines" ])
            else
              ( Enforce_rewrite drop_bytes,
                [ "metadata_len"; "try_clone"; "seek_start";
                  "read_lines"; "seek_drop_bytes"; "read_tail";
                  "set_len_0"; "seek_start"; "write_tail"; "flush" ] )
      end

(* ---------- history_metadata executed ---------- *)

type metadata_chunk =
  | Chunk_newlines of int
  | Chunk_interrupted
  | Chunk_error
  | Chunk_eof

let metadata_run ~stat_ok ~identity ~open_ok ~chunks =
  if not stat_ok then (0L, 0)
  else
    let log_id = match identity with Some id -> id | None -> 0L in
    if not open_ok then (log_id, 0)
    else
      let rec go count = function
        | [] -> (log_id, count)
        | Chunk_eof :: _ -> (log_id, count)
        | Chunk_newlines n :: rest -> go (count + n) rest
        | Chunk_interrupted :: rest -> go count rest
        | Chunk_error :: _ -> (log_id, 0)
      in
      go 0 chunks

(* spawn_blocking join failure: unwrap_or_default. *)
let metadata_spawn_run ~join_ok ~inner =
  if join_ok then inner else (0L, 0)

(* ---------- lookup executed ---------- *)

type lookup_line =
  | Line_ok of string
  | Line_error of string

(* Returns (entry, warnings in order). *)
let lookup_run ~open_ok ~stat_ok ~identity ~log_id ~lock_attempts
    ~lines ~offset =
  if not open_ok then (None, [ "failed to open history file" ])
  else if not stat_ok then (None, [ "failed to stat history file" ])
  else
    match identity with
    | None -> (None, [])
    | Some current ->
        if log_id <> 0L && current <> log_id then (None, [])
        else
          let rec attempt index attempts =
            if index >= Store.max_retries then (None, [])
            else
              let outcome, rest =
                match attempts with
                | outcome :: rest -> (outcome, rest)
                | [] -> (Lock_would_block, [])
              in
              match outcome with
              | Lock_acquired ->
                  let rec go idx = function
                    | [] -> (None, [])
                    | Line_error _ :: _ ->
                        (None, [ "failed to read line from history file" ])
                    | Line_ok line :: rest ->
                        if idx = offset then
                          match Store.history_entry_of_string line with
                          | Some entry -> (Some entry, [])
                          | None ->
                              ( None,
                                [ "failed to parse history entry" ] )
                        else go (idx + 1) rest
                  in
                  go 0 lines
              | Lock_would_block -> attempt (index + 1) rest
              | Lock_error _ ->
                  (None, [ "failed to acquire shared lock on history file" ])
          in
          attempt 0 lock_attempts

(* ---------- batch executed ---------- *)

type scan_choice =
  | Scan_backward_anchored
  | Scan_forward_keep_anchor
  | Scan_forward_strip_anchor

let scan_choice ~capped ~has_anchor ~revision_equal =
  if (not capped) && has_anchor && revision_equal then
    Scan_backward_anchored
  else if capped then Scan_forward_strip_anchor
  else Scan_forward_keep_anchor

(* lookup_batch head: open/metadata errors propagate as io
   errors, identity mismatch is the default batch, the shared
   lock loop has its own exhaustion wording. *)
let batch_head_run ~open_result ~metadata_result ~identity ~log_id
    ~lock_attempts =
  match open_result with
  | Error _ as error -> error
  | Ok () -> begin
      match metadata_result with
      | Error _ as error -> error
      | Ok () ->
          let current = match identity with Some id -> id | None -> 0L in
          if log_id <> 0L && current <> log_id then Ok `Default_batch
          else
            let rec attempt index attempts =
              if index >= Store.max_retries then
                Error
                  "could not acquire shared history lock after \
                   multiple attempts"
              else
                let outcome, rest =
                  match attempts with
                  | outcome :: rest -> (outcome, rest)
                  | [] -> (Lock_would_block, [])
                in
                match outcome with
                | Lock_acquired -> Ok `Scan
                | Lock_would_block -> attempt (index + 1) rest
                | Lock_error message -> Error message
            in
            attempt 0 lock_attempts
    end

type raw_row = {
  row_offset : int;
  row_position : int;
  row_len : int;
  row_bytes : string option;
}

let raw_row ~offset ~position ~len ~contents =
  {
    row_offset = offset;
    row_position = position;
    row_len = len;
    row_bytes =
      (if len <= Store.max_batch_bytes then
         Some (String.sub contents position len)
       else None);
  }

(* retain_row over an oldest-first suffix. *)
let retain_forward suffix suffix_bytes row =
  if row.row_len > Store.max_batch_bytes then ([ row ], row.row_len)
  else
    let suffix = suffix @ [ row ] in
    let suffix_bytes = suffix_bytes + row.row_len in
    let rec trim suffix bytes =
      if
        List.length suffix > Store.max_batch_rows
        || bytes > Store.max_batch_bytes
      then
        match suffix with
        | [] -> (suffix, bytes)
        | removed :: rest -> trim rest (bytes - removed.row_len)
      else (suffix, bytes)
    in
    trim suffix suffix_bytes

(* retain_newest_row: (entries, bytes, continue). *)
let retain_backward entries entries_bytes row =
  if entries = [] && row.row_len > Store.max_batch_bytes then
    (entries @ [ row ], entries_bytes, false)
  else if
    List.length entries = Store.max_batch_rows
    || entries_bytes + row.row_len > Store.max_batch_bytes
  then (entries, entries_bytes, false)
  else (entries @ [ row ], entries_bytes + row.row_len, true)

let try_parse_row raw =
  let strip suffix value =
    let sl = String.length suffix and vl = String.length value in
    if vl >= sl && String.sub value (vl - sl) sl = suffix then
      String.sub value 0 (vl - sl)
    else value
  in
  Store.history_entry_of_string (strip "\r" (strip "\n" raw))

(* finish_batch over newest-first rows. *)
let finish_run rows ~modified =
  let next_cursor =
    match List.rev rows with
    | [] -> None
    | oldest :: _ ->
        if oldest.row_offset <= 0 then None
        else
          Some
            ( oldest.row_offset - 1,
              if modified then Some oldest.row_position else None )
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc, next_cursor)
    | row :: rest -> begin
        match row.row_bytes with
        | None -> Error "retained history row was not materialized"
        | Some bytes ->
            go ((row.row_offset, try_parse_row bytes) :: acc) rest
      end
  in
  go [] rows

(* ---------- production agreement ---------- *)

let production_agrees () =
  let sample = Store.sample_contents in
  let revision = Store.sample_revision in
  Store.history_filename = "history.jsonl"
  && Store.history_read_buffer_size = 8192
  && Store.history_soft_cap_ratio = 0.8
  && Store.max_retries = 10 && Store.retry_sleep_ms = 100
  && Store.max_batch_rows = 128 && Store.max_batch_bytes = 64 * 1024
  (* append order: parent before clock, clock before open *)
  && append_run
       { append_ok_input with
         create_parent = Error "mkdir";
         clock = Error clock_error_wording }
     = (Error "mkdir", [ "create_dir_all_parent" ])
  && append_run
       { append_ok_input with clock = Error clock_error_wording }
     = ( Error clock_error_wording,
         [ "create_dir_all_parent"; "clock_now" ] )
  && append_run { append_ok_input with persistence_none = true }
     = (Ok (), [ "persistence_none_skip" ])
  && (match
        append_run
          { append_ok_input with
            perm_mode = 0o644;
            lock_attempts =
              [ Lock_would_block; Lock_would_block; Lock_acquired ] }
      with
     | Ok (), events ->
         events
         = [ "create_dir_all_parent"; "clock_now";
             "serialize_entry_line"; "open_rdwr_create_append_mode_600";
             "ensure_owner_only_permissions"; "set_permissions_600";
             "spawn_blocking"; "try_lock_exclusive"; "sleep_100ms";
             "try_lock_exclusive"; "sleep_100ms"; "try_lock_exclusive";
             "seek_end"; "write_all_line"; "flush";
             "enforce_history_limit" ]
     | _ -> false)
  && (match append_run { append_ok_input with lock_attempts = [] } with
     | Error message, events ->
         message
         = "could not acquire exclusive lock on history file after \
            multiple attempts"
         && List.length
              (List.filter (fun e -> e = "try_lock_exclusive") events)
            = 10
         && List.length (List.filter (fun e -> e = "sleep_100ms") events)
            = 9
     | _ -> false)
  (* enforce: utf8 line error, soft cap, newest kept *)
  && enforce_run ~max_bytes:(Some 10) ~current_len:20
       ~lines:[ (10, false); (10, true) ]
     |> fst = Enforce_failed "stream did not contain valid UTF-8"
  && Store.enforce_history_limit_contents "\xff\xfe\n0123456789\n"
       (Some 5)
     = Error "stream did not contain valid UTF-8"
  && Store.enforce_history_limit_contents "aaaa\nbbbb\ncccc\ndddd\n"
       (Some 14)
     = Ok (Some "cccc\ndddd\n")
  (* metadata / lookup ladders *)
  && metadata_run ~stat_ok:false ~identity:(Some 7L) ~open_ok:true
       ~chunks:[ Chunk_newlines 3 ]
     = (0L, 0)
  && metadata_run ~stat_ok:true ~identity:None ~open_ok:false
       ~chunks:[]
     = (0L, 0)
  && metadata_run ~stat_ok:true ~identity:(Some 7L) ~open_ok:true
       ~chunks:
         [ Chunk_newlines 2; Chunk_interrupted; Chunk_newlines 1;
           Chunk_eof ]
     = (7L, 3)
  && metadata_run ~stat_ok:true ~identity:(Some 7L) ~open_ok:true
       ~chunks:[ Chunk_newlines 2; Chunk_error ]
     = (7L, 0)
  && metadata_spawn_run ~join_ok:false ~inner:(7L, 3) = (0L, 0)
  && lookup_run ~open_ok:true ~stat_ok:true ~identity:(Some 7L)
       ~log_id:0L ~lock_attempts:[ Lock_acquired ]
       ~lines:
         [ Line_error "utf8";
           Line_ok "{\"session_id\":\"b\",\"ts\":2,\"text\":\"two\"}" ]
       ~offset:1
     = (None, [ "failed to read line from history file" ])
  && Store.lookup_in_contents
       ("\xff\n{\"session_id\":\"b\",\"ts\":2,\"text\":\"two\"}\n") 1
     = None
  && Store.lookup_in_contents sample 1
     = Some { Store.session_id = "b"; ts = 2L; text = "two" }
  (* entry codec: full u64 ts, settings serde shape *)
  && Store.history_entry_of_string
       "{\"session_id\":\"s\",\"ts\":18446744073709551615,\"text\":\"x\"}"
     = Some { Store.session_id = "s"; ts = -1L; text = "x" }
  && Store.history_entry_to_line
       { Store.session_id = "s"; ts = -1L; text = "x" }
     = "{\"session_id\":\"s\",\"ts\":18446744073709551615,\"text\":\"x\"}\n"
  && Store.history_entry_of_string
       "{\"session_id\":\"s\",\"ts\":18446744073709551616,\"text\":\"x\"}"
     = None
  && Store.history_settings_of_json (J.Obj [ ("bogus", J.int 1) ])
     = Some Store.history_settings_default
  && Store.history_settings_of_json
       (J.Obj [ ("persistence", J.str "none");
                ("persistence", J.str "save-all") ])
     = None
  (* batch: scan choice, head ladder, forward/backward agree *)
  && scan_choice ~capped:false ~has_anchor:true ~revision_equal:true
     = Scan_backward_anchored
  && scan_choice ~capped:true ~has_anchor:true ~revision_equal:true
     = Scan_forward_strip_anchor
  && scan_choice ~capped:false ~has_anchor:true ~revision_equal:false
     = Scan_forward_keep_anchor
  && batch_head_run ~open_result:(Ok ()) ~metadata_result:(Ok ())
       ~identity:(Some 7L) ~log_id:9L
       ~lock_attempts:[ Lock_acquired ]
     = Ok `Default_batch
  && batch_head_run ~open_result:(Error "open")
       ~metadata_result:(Ok ()) ~identity:None ~log_id:0L
       ~lock_attempts:[]
     = Error "open"
  && (match Store.scan_batch_forward sample 3 revision with
     | Ok batch ->
         List.map (fun e -> e.Store.batch_offset) batch.Store.batch_entries
         = [ 3; 2; 1; 0 ]
         && (List.nth batch.Store.batch_entries 1).Store.batch_entry
            = None
     | Error _ -> false)
  && finish_run
       [ { row_offset = 2; row_position = 20; row_len = 9;
           row_bytes = Some "not json\n" };
         { row_offset = 1; row_position = 0; row_len = 20;
           row_bytes =
             Some "{\"session_id\":\"b\",\"ts\":2,\"text\":\"two\"}\n" } ]
       ~modified:true
     = Ok
         ( [ (2, None);
             (1, Some { Store.session_id = "b"; ts = 2L; text = "two" }) ],
           Some (0, Some 0) )
  && finish_run
       [ { row_offset = 0; row_position = 0; row_len = 70000;
           row_bytes = None } ]
       ~modified:false
     = Error "retained history row was not materialized"
