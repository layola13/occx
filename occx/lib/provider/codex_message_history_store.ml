(* Message history persistence, transcribed 1:1 from upstream
   message-history/src/lib.rs and message-history/src/batch.rs
   (baseline 52baeae), with the History / HistoryPersistence
   config shapes from config/src/types.rs.

   The history is stored at ~/.codex/history.jsonl with one JSON
   object per line:
     {"session_id":"<uuid>","ts":<unix_seconds>,"text":"<message>"}
   Callers prepare the full line (record + trailing newline) and
   write it with a single write(2) while the descriptor is opened
   with O_APPEND, minimizing interleaved writes between processes.

   Reuse: Codex_json wire shapes and parser executed for the
   record codec (copy-style reuse, no ocaml_opencode_lib link);
   the sqrequest transport is not involved in this surface.
   Advisory locking is flock(2) (Rust std File::try_lock /
   try_lock_shared upstream), held by a flock(1) helper
   process for the critical section: OCaml stdlib only exposes
   POSIX fcntl locks (Unix.lockf), which live in a different
   lock domain and do not exclude a flock holder. The helper
   is the mechanism; lock semantics/wording are upstream's.
   Without flock(1) the lockf path remains as fallback. *)

module J = Codex_json

(* ---------- constants (lib.rs / batch.rs verbatim) ---------- *)

let history_filename = "history.jsonl"
let history_read_buffer_size = 8192

(* When history exceeds the hard cap, trim it down to this
   fraction of max_bytes. *)
let history_soft_cap_ratio = 0.8
let max_retries = 10
let retry_sleep_ms = 100


(* ---------- flock(2) via flock(1) helper ---------- *)

type flock_holder = {
  holder_pid : int;
  holder_stdin : Unix.file_descr;
  holder_stdout : Unix.file_descr;
}

type flock_acquire =
  | Flock_acquired of flock_holder
  | Flock_contended
  | Flock_unavailable

let flock_program () =
  let executable path =
    try
      Unix.access path [ Unix.X_OK ];
      true
    with Unix.Unix_error _ -> false
  in
  match Sys.getenv_opt "PATH" with
  | None -> None
  | Some path ->
      String.split_on_char ':' path
      |> List.find_map (fun dir ->
             let candidate = Filename.concat dir "flock" in
             if executable candidate then Some candidate else None)

(* Spawn `flock [-s] -n <path> sh -c 'echo ready; cat'`: the
   helper holds the flock while cat waits on stdin; readiness
   is the echoed line, contention is exit-before-ready.
   Closing stdin releases the lock. *)
let acquire_flock ~path ~shared =
  match flock_program () with
  | None -> Flock_unavailable
  | Some prog -> (
      let stdin_r, stdin_w = Unix.pipe () in
      let stdout_r, stdout_w = Unix.pipe () in
      List.iter Unix.set_close_on_exec [ stdin_w; stdout_r ];
      let args =
        (prog :: (if shared then [ "-s" ] else [])
        @ [ "-n"; path; "sh"; "-c"; "echo ready; cat" ])
        |> Array.of_list
      in
      match
        Unix.create_process prog args stdin_r stdout_w Unix.stderr
      with
      | exception Unix.Unix_error _ ->
          List.iter
            (fun fd -> try Unix.close fd with _ -> ())
            [ stdin_r; stdin_w; stdout_r; stdout_w ];
          Flock_unavailable
      | pid ->
          Unix.close stdin_r;
          Unix.close stdout_w;
          let buf = Bytes.create 64 in
          let rec read_ready acc =
            match Unix.read stdout_r buf 0 (Bytes.length buf) with
            | 0 -> acc
            | n -> (
                let acc = acc ^ Bytes.sub_string buf 0 n in
                if String.contains acc '\n' then acc else read_ready acc)
            | exception Unix.Unix_error (Unix.EINTR, _, _) -> read_ready acc
            | exception Unix.Unix_error _ -> acc
          in
          let ready = read_ready "" in
          if String.length ready >= 5 && String.sub ready 0 5 = "ready" then
            Flock_acquired
              { holder_pid = pid; holder_stdin = stdin_w; holder_stdout = stdout_r }
          else begin
            (try Unix.close stdin_w with _ -> ());
            (try Unix.close stdout_r with _ -> ());
            (try ignore (Unix.waitpid [] pid) with _ -> ());
            Flock_contended
          end)

let release_flock holder =
  (try Unix.close holder.holder_stdin with _ -> ());
  (try Unix.close holder.holder_stdout with _ -> ());
  try ignore (Unix.waitpid [] holder.holder_pid) with _ -> ()

let max_batch_rows = 128
let max_batch_bytes = 64 * 1024

(* u64 carried as int64 bits: serde ts / usize fields accept the
   full unsigned range, so decimal parsing/rendering is unsigned
   (a signed Int64 parse rejected ts above i64::MAX upstream
   accepts, and signed rendering printed it negative). *)
let u64_of_decimal raw =
  let n = String.length raw in
  if n = 0 || (n > 1 && raw.[0] = '0') then None
  else
    let rec go i acc =
      if i = n then Some acc
      else
        let c = raw.[i] in
        if c < '0' || c > '9' then None
        else
          let digit = Int64.of_int (Char.code c - Char.code '0') in
          (* acc * 10 + digit <= u64::MAX, checked unsigned *)
          if Int64.unsigned_compare acc 1844674407370955161L > 0
             || (Int64.unsigned_compare acc 1844674407370955161L = 0
                 && digit > 5L)
          then None
          else go (i + 1) Int64.(add (mul acc 10L) digit)
    in
    go 0 0L

let u64_to_decimal value =
  if value = 0L then "0"
  else
    let buf = Buffer.create 20 in
    let rec go v =
      if v <> 0L then begin
        go (Int64.unsigned_div v 10L);
        Buffer.add_char buf
          (Char.chr
             (Char.code '0'
              + Int64.to_int (Int64.unsigned_rem v 10L)))
      end
    in
    go value;
    Buffer.contents buf

(* ---------- config shapes (config/src/types.rs) ---------- *)

(* HistoryPersistence, serde rename_all = "kebab-case",
   default SaveAll. *)
type history_persistence =
  | Save_all
  | Persistence_none

let history_persistence_default = Save_all

let history_persistence_to_string = function
  | Save_all -> "save-all"
  | Persistence_none -> "none"

let history_persistence_of_string = function
  | "save-all" -> Some Save_all
  | "none" -> Some Persistence_none
  | _ -> None

(* History: serde(default), deny_unknown_fields at the schema
   layer; persistence defaults to SaveAll, max_bytes to None. *)
type history_settings = {
  settings_persistence : history_persistence;
  settings_max_bytes : int option;
}

let history_settings_default =
  { settings_persistence = Save_all; settings_max_bytes = None }

let history_settings_of_json json =
  (* serde History: #[serde(default)] only -- unknown fields are
     ignored by Deserialize (deny_unknown_fields is schemars-only
     upstream), duplicate known fields are rejected by the derive,
     persistence must be a kebab-case string, max_bytes null or a
     usize. *)
  match json with
  | J.Obj fields ->
      let rec go persistence max_bytes seen_p seen_m = function
        | [] ->
            Some
              {
                settings_persistence = persistence;
                settings_max_bytes = max_bytes;
              }
        | ("persistence", J.Str value) :: rest ->
            if seen_p then None
            else begin
              match history_persistence_of_string value with
              | Some parsed -> go parsed max_bytes true seen_m rest
              | None -> None
            end
        | ("persistence", _) :: _ -> None
        | ("max_bytes", J.Null) :: rest ->
            if seen_m then None
            else go persistence None seen_p true rest
        | ("max_bytes", J.Num raw) :: rest -> begin
            if seen_m then None
            else
              match u64_of_decimal raw with
              | Some value
                when Int64.unsigned_compare value
                       (Int64.of_int max_int)
                     <= 0 ->
                  go persistence (Some (Int64.to_int value)) seen_p true
                    rest
              | _ -> None
          end
        | ("max_bytes", _) :: _ -> None
        | _ :: rest -> go persistence max_bytes seen_p seen_m rest
      in
      go Save_all None false false fields
  | _ -> None

let history_settings_to_json settings =
  J.Obj
    [
      ( "persistence",
        J.Str (history_persistence_to_string settings.settings_persistence) );
      ( "max_bytes",
        match settings.settings_max_bytes with
        | None -> J.Null
        | Some value -> J.int value );
    ]

(* ---------- records ---------- *)

type history_entry = {
  session_id : string;
  ts : int64;
  text : string;
}

type history_config = {
  codex_home : string;
  persistence : history_persistence;
  max_bytes : int option;
}

let history_config_new codex_home history =
  {
    codex_home;
    persistence = history.settings_persistence;
    max_bytes = history.settings_max_bytes;
  }

let history_filepath config =
  if config.codex_home = "" then history_filename
  else if
    config.codex_home.[String.length config.codex_home - 1] = '/'
  then config.codex_home ^ history_filename
  else config.codex_home ^ "/" ^ history_filename

(* serde struct serialization: fields in declaration order
   session_id, ts, text. *)
let history_entry_to_json entry =
  J.Obj
    [
      ("session_id", J.Str entry.session_id);
      ("ts", J.Num (u64_to_decimal entry.ts));
      ("text", J.Str entry.text);
    ]

let history_entry_to_line entry =
  J.to_string (history_entry_to_json entry) ^ "\n"

(* serde Deserialize for HistoryEntry: all three fields required,
   ts is u64 (non-negative integer, no fraction/exponent spelling
   accepted by serde_json for an integer field), unknown fields
   ignored, duplicate fields rejected by serde derive. *)
let history_entry_of_json json =
  match json with
  | J.Obj fields ->
      let rec go session_id ts text = function
        | [] -> begin
            match (session_id, ts, text) with
            | Some session_id, Some ts, Some text ->
                Some { session_id; ts; text }
            | _ -> None
          end
        | ("session_id", J.Str value) :: rest ->
            if session_id <> None then None
            else go (Some value) ts text rest
        | ("session_id", _) :: _ -> None
        | ("ts", J.Num raw) :: rest -> begin
            if ts <> None then None
            else
              match u64_of_decimal raw with
              | Some value -> go session_id (Some value) text rest
              | None -> None
          end
        | ("ts", _) :: _ -> None
        | ("text", J.Str value) :: rest ->
            if text <> None then None else go session_id ts (Some value) rest
        | ("text", _) :: _ -> None
        | _ :: rest -> go session_id ts text rest
      in
      go None None None fields
  | _ -> None

let history_entry_of_string raw =
  match J.of_string raw with
  | Ok json -> history_entry_of_json json
  | Error _ -> None

let history_entry_debug entry =
  Printf.sprintf "HistoryEntry { session_id: %s, ts: %s, text: %s }"
    (J.to_string (J.Str entry.session_id))
    (u64_to_decimal entry.ts)
    (J.to_string (J.Str entry.text))

(* ---------- small filesystem helpers ---------- *)

let parent_dir path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some index -> Some (String.sub path 0 index)

let rec create_dir_all path =
  if path = "" || path = "/" || path = "." then Ok ()
  else
    match Unix.stat path with
    | stat ->
        if stat.Unix.st_kind = Unix.S_DIR then Ok ()
        else Error ("not a directory: " ^ path)
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> begin
        match parent_dir path with
        | Some parent -> begin
            match create_dir_all parent with
            | Error _ as error -> error
            | Ok () -> begin
                match Unix.mkdir path 0o777 with
                | () -> Ok ()
                | exception Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                | exception Unix.Unix_error (error, _, _) ->
                    Error (Unix.error_message error)
              end
          end
        | None -> begin
            match Unix.mkdir path 0o777 with
            | () -> Ok ()
            | exception Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
            | exception Unix.Unix_error (error, _, _) ->
                Error (Unix.error_message error)
          end
      end
    | exception Unix.Unix_error (error, _, _) ->
        Error (Unix.error_message error)

let sleep_ms ms = Unix.sleepf (float_of_int ms /. 1000.0)

let read_all_fd fd =
  let buffer = Buffer.create history_read_buffer_size in
  let chunk = Bytes.create history_read_buffer_size in
  let rec go () =
    match Unix.read fd chunk 0 history_read_buffer_size with
    | 0 -> Buffer.contents buffer
    | count ->
        Buffer.add_subbytes buffer chunk 0 count;
        go ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
  in
  go ()

let write_all_fd fd data =
  let length = String.length data in
  let rec go offset =
    if offset >= length then ()
    else
      let written =
        Unix.write fd (Bytes.of_string data) offset (length - offset)
      in
      go (offset + written)
  in
  go 0

(* log_identity: inode on Unix, creation time on Windows, None
   elsewhere. The Linux record is the inode. *)
let log_identity_of_stat stat = Some (Int64.of_int stat.Unix.st_ino)

(* On Unix, ensure permissions are 0o600 (rw-------); failure to
   change them propagates. On Windows this simply succeeds. *)
let ensure_owner_only_permissions fd =
  let stat = Unix.fstat fd in
  let current_mode = stat.Unix.st_perm land 0o777 in
  if current_mode <> 0o600 then Unix.fchmod fd 0o600

(* ---------- trimming (enforce_history_limit) ---------- *)

(* trim_target_bytes: soft cap is floor(max_bytes * 0.8) clamped
   to [1, max_bytes], but never below the newest entry length so
   the newest entry is always retained. *)
let trim_target_bytes max_bytes newest_entry_len =
  let soft_cap =
    int_of_float
      (Float.max 1.0
         (Float.min (float_of_int max_bytes)
            (Float.floor (float_of_int max_bytes *. history_soft_cap_ratio))))
  in
  max soft_cap newest_entry_len

(* Pure core of enforce_history_limit over the file contents:
   returns the retained tail, or None when no rewrite happens
   (no cap, zero cap, within cap, no lines, nothing to drop).
   Line lengths are measured with BufRead::read_line semantics:
   each line includes its newline except possibly the last. *)
let line_lengths_of_contents contents =
  let length = String.length contents in
  let rec go start acc =
    if start >= length then List.rev acc
    else
      match String.index_from_opt contents start '\n' with
      | Some index -> go (index + 1) (index + 1 - start :: acc)
      | None -> List.rev (length - start :: acc)
  in
  go 0 []

let enforce_history_limit_contents contents max_bytes =
  match max_bytes with
  | None -> Ok None
  | Some 0 -> Ok None
  | Some max_bytes when max_bytes < 0 -> Ok None
  | Some max_bytes ->
      let current_len = String.length contents in
      if current_len <= max_bytes then Ok None
      else
        (* BufRead::read_line validates UTF-8 per line and the
           error propagates before any rewrite; the append that
           triggered trimming is already written and flushed. *)
        let lengths = line_lengths_of_contents contents in
        let rec lines_utf8 start = function
          | [] -> true
          | len :: rest ->
              Codex_encoding_utilities.utf8_is_valid
                (String.sub contents start len)
              && lines_utf8 (start + len) rest
        in
        if not (lines_utf8 0 lengths) then
          Error "stream did not contain valid UTF-8"
        else begin
          match lengths with
          | [] -> Ok None
          | _ ->
              let last_index = List.length lengths - 1 in
              let newest_len = List.nth lengths last_index in
              let target = trim_target_bytes max_bytes newest_len in
              let rec drop remaining drop_bytes index = function
                | [] -> (remaining, drop_bytes)
                | _ when index >= last_index -> (remaining, drop_bytes)
                | line_len :: rest ->
                    if remaining > target then
                      drop (remaining - line_len) (drop_bytes + line_len)
                        (index + 1) rest
                    else (remaining, drop_bytes)
              in
              let _remaining, drop_bytes = drop current_len 0 0 lengths in
              if drop_bytes = 0 then Ok None
              else
                Ok
                  (Some
                     (String.sub contents drop_bytes
                        (current_len - drop_bytes)))
        end

let enforce_history_limit fd max_bytes =
  match max_bytes with
  | None -> ()
  | Some 0 -> ()
  | Some _ ->
      let current_len = (Unix.fstat fd).Unix.st_size in
      let cap = match max_bytes with Some value -> value | None -> 0 in
      if current_len > cap then begin
        ignore (Unix.lseek fd 0 Unix.SEEK_SET);
        let contents = read_all_fd fd in
        match enforce_history_limit_contents contents max_bytes with
        | Error message -> failwith message
        | Ok None -> ()
        | Ok (Some tail) ->
            Unix.ftruncate fd 0;
            ignore (Unix.lseek fd 0 Unix.SEEK_SET);
            write_all_fd fd tail
      end

(* ---------- append_entry ---------- *)

type append_outcome =
  | Appended
  | Skipped_no_persistence

(* The verdict half of append_entry, separated so the decision
   order is checkable without touching the filesystem: persistence
   gate first, then parent creation, timestamp, line preparation,
   open with mode 0o600, owner-only permissions, locked write. *)
type append_plan = {
  plan_path : string;
  plan_parent : string option;
  plan_line : string;
  plan_open_mode : int;
  plan_max_bytes : int option;
}

let append_plan_of text conversation_id ts config =
  match config.persistence with
  | Persistence_none -> None
  | Save_all ->
      let path = history_filepath config in
      let entry = { session_id = conversation_id; ts; text } in
      Some
        {
          plan_path = path;
          plan_parent = parent_dir path;
          plan_line = history_entry_to_line entry;
          plan_open_mode = 0o600;
          plan_max_bytes = config.max_bytes;
        }

let append_entry_at text conversation_id ts config =
  match append_plan_of text conversation_id ts config with
  | None -> Ok Skipped_no_persistence
  | Some plan -> begin
      let parent_result =
        match plan.plan_parent with
        | Some parent -> create_dir_all parent
        | None -> Ok ()
      in
      match parent_result with
      | Error _ as error -> error
      | Ok () -> begin
          match
            Unix.openfile plan.plan_path
              [ Unix.O_RDWR; Unix.O_CREAT; Unix.O_APPEND ]
              plan.plan_open_mode
          with
          | exception Unix.Unix_error (error, _, _) ->
              Error (Unix.error_message error)
          | fd ->
              let finish result =
                (try Unix.close fd with _ -> ());
                result
              in
              begin match ensure_owner_only_permissions fd with
              | exception Unix.Unix_error (error, _, _) ->
                  finish (Error (Unix.error_message error))
              | () ->
                  let run_append release =
                    let result =
                      match
                        ignore (Unix.lseek fd 0 Unix.SEEK_END);
                        write_all_fd fd plan.plan_line;
                        enforce_history_limit fd plan.plan_max_bytes
                      with
                      | () -> Ok Appended
                      | exception Unix.Unix_error (error, _, _) ->
                          Error (Unix.error_message error)
                      | exception Failure message -> Error message
                    in
                    release ();
                    result
                  in
                  let rec attempt remaining =
                    match
                      acquire_flock ~path:plan.plan_path ~shared:false
                    with
                    | Flock_acquired holder ->
                        run_append (fun () -> release_flock holder)
                    | Flock_contended ->
                        if remaining <= 1 then
                          Error
                            "could not acquire exclusive lock on history \
                             file after multiple attempts"
                        else begin
                          sleep_ms retry_sleep_ms;
                          attempt (remaining - 1)
                        end
                    | Flock_unavailable -> (
                        match Unix.lockf fd Unix.F_TLOCK 0 with
                        | () ->
                            run_append (fun () ->
                                try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ())
                        | exception
                            Unix.Unix_error
                              ((Unix.EACCES | Unix.EAGAIN), _, _) ->
                            if remaining <= 1 then
                              Error
                                "could not acquire exclusive lock on \
                                 history file after multiple attempts"
                            else begin
                              sleep_ms retry_sleep_ms;
                              attempt (remaining - 1)
                            end
                        | exception Unix.Unix_error (error, _, _) ->
                            Error (Unix.error_message error))
                  in
                  finish (attempt max_retries)
              end
        end
    end

let append_entry text conversation_id config =
  match config.persistence with
  | Persistence_none -> Ok Skipped_no_persistence
  | Save_all -> begin
      (* Upstream order: parent directory creation first, then
         the clock; a clock failure therefore still creates the
         parent but never the history file. *)
      let path = history_filepath config in
      let parent_result =
        match parent_dir path with
        | Some parent -> create_dir_all parent
        | None -> Ok ()
      in
      match parent_result with
      | Error _ as error -> error
      | Ok () ->
          let now = Unix.gettimeofday () in
          if now < 0.0 then
            Error
              "system clock before Unix epoch: system time before \
               Unix epoch"
          else
            append_entry_at text conversation_id (Int64.of_float now)
              config
    end

(* ---------- history_metadata ---------- *)

let count_newlines contents =
  let count = ref 0 in
  String.iter (fun c -> if c = '\n' then incr count) contents;
  !count

(* (0, 0) when the file does not exist or metadata cannot be
   read; (log_id, 0) when metadata succeeds but the file cannot
   be opened or scanned. *)
let history_metadata_for_file path =
  match Unix.stat path with
  | exception Unix.Unix_error _ -> (0L, 0)
  | stat -> begin
      let log_id =
        match log_identity_of_stat stat with Some id -> id | None -> 0L
      in
      match Unix.openfile path [ Unix.O_RDONLY ] 0 with
      | exception Unix.Unix_error _ -> (log_id, 0)
      | fd ->
          let result =
            match read_all_fd fd with
            | contents -> (log_id, count_newlines contents)
            | exception Unix.Unix_error _ -> (log_id, 0)
          in
          (try Unix.close fd with _ -> ());
          result
    end

let history_metadata config =
  history_metadata_for_file (history_filepath config)

(* ---------- lookup ---------- *)

(* Lines as BufRead::lines yields them: split on \n, a trailing
   \r is stripped, the final line without newline still counts,
   and a trailing newline does not produce an extra empty line. *)
let lines_of_contents contents =
  let length = String.length contents in
  let rec go start acc =
    if start >= length then List.rev acc
    else
      match String.index_from_opt contents start '\n' with
      | Some index ->
          let line = String.sub contents start (index - start) in
          let line =
            if line <> "" && line.[String.length line - 1] = '\r' then
              String.sub line 0 (String.length line - 1)
            else line
          in
          go (index + 1) (line :: acc)
      | None -> List.rev (String.sub contents start (length - start) :: acc)
  in
  go 0 []

let lookup_in_contents contents offset =
  (* BufRead::lines read_line-validates UTF-8 on every line it
     yields, so an invalid line at or before offset aborts the
     lookup even when the target row itself is well-formed;
     lines after offset are never read. *)
  let lines = lines_of_contents contents in
  let rec go index = function
    | [] -> None
    | line :: rest ->
        if not (Codex_encoding_utilities.utf8_is_valid line) then None
        else if index = offset then history_entry_of_string line
        else go (index + 1) rest
  in
  if offset < 0 then None else go 0 lines

(* Shared-lock retry loop shared by lookup and lookup_batch.
   Returns the lock verdict wording per caller. *)
let with_shared_lock ~path fd exhausted_message body =
  let run_body release =
    let result =
      match body () with
      | value -> Ok value
      | exception Unix.Unix_error (error, _, _) ->
          Error (Unix.error_message error)
      | exception Failure message -> Error message
    in
    release ();
    result
  in
  let rec attempt remaining =
    match acquire_flock ~path ~shared:true with
    | Flock_acquired holder -> run_body (fun () -> release_flock holder)
    | Flock_contended ->
        if remaining <= 1 then Error exhausted_message
        else begin
          sleep_ms retry_sleep_ms;
          attempt (remaining - 1)
        end
    | Flock_unavailable -> (
        match Unix.lockf fd Unix.F_RLOCK 0 with
        | () ->
            run_body (fun () ->
                try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ())
        | exception Unix.Unix_error ((Unix.EACCES | Unix.EAGAIN), _, _) ->
            if remaining <= 1 then Error exhausted_message
            else begin
              sleep_ms retry_sleep_ms;
              attempt (remaining - 1)
            end
        | exception Unix.Unix_error (error, _, _) ->
            Error (Unix.error_message error))
  in
  attempt max_retries

(* None on any mismatch, I/O error, or parse failure; each arm
   is logged at warn level upstream with these messages. *)
let lookup_warnings =
  [
    "failed to open history file";
    "failed to stat history file";
    "failed to read line from history file";
    "failed to parse history entry";
    "failed to acquire shared lock on history file";
  ]

let lookup_history_entry path log_id offset =
  match Unix.openfile path [ Unix.O_RDONLY ] 0 with
  | exception Unix.Unix_error _ -> None
  | fd ->
      let finish result =
        (try Unix.close fd with _ -> ());
        result
      in
      begin match Unix.fstat fd with
      | exception Unix.Unix_error _ -> finish None
      | stat -> begin
          match log_identity_of_stat stat with
          | None -> finish None
          | Some current_log_id ->
              if log_id <> 0L && current_log_id <> log_id then finish None
              else
                finish
                  (match
                     with_shared_lock ~path fd
                       "failed to acquire shared lock on history file"
                       (fun () ->
                         ignore (Unix.lseek fd 0 Unix.SEEK_SET);
                         lookup_in_contents (read_all_fd fd) offset)
                   with
                  | Ok entry -> entry
                  | Error _ -> None)
        end
      end

let lookup log_id offset config =
  lookup_history_entry (history_filepath config) log_id offset

(* ---------- batch lookup (batch.rs) ---------- *)

type history_byte_anchor = {
  anchor_position : int64;
  anchor_revision : history_file_revision;
}

and history_file_revision = {
  revision_len : int64;
  revision_modified : float option;
}

type history_batch_cursor = {
  cursor_end_offset : int;
  cursor_byte_anchor : history_byte_anchor option;
}

let history_batch_cursor_new end_offset =
  { cursor_end_offset = end_offset; cursor_byte_anchor = None }

let history_batch_cursor_end_offset cursor = cursor.cursor_end_offset

type history_batch_entry = {
  batch_offset : int;
  batch_entry : history_entry option;
}

type history_batch = {
  batch_entries : history_batch_entry list;
  batch_next_older_cursor : history_batch_cursor option;
}

let history_batch_default =
  { batch_entries = []; batch_next_older_cursor = None }

type raw_history_batch_entry = {
  raw_offset : int;
  raw_byte_position : int64;
  raw_byte_len : int;
  raw_bytes : string option;
}

let try_parse_entry raw =
  let strip_suffix suffix value =
    let suffix_len = String.length suffix in
    let value_len = String.length value in
    if value_len >= suffix_len
       && String.sub value (value_len - suffix_len) suffix_len = suffix
    then String.sub value 0 (value_len - suffix_len)
    else value
  in
  history_entry_of_string (strip_suffix "\r" (strip_suffix "\n" raw))

(* retain_row: forward-scan suffix retention under both caps.
   A single oversized row replaces the suffix so the newest
   requested record is always returned. The suffix is kept
   oldest-first here, mirroring the upstream VecDeque. *)
let retain_row suffix suffix_bytes entry =
  let row_bytes = entry.raw_byte_len in
  if row_bytes > max_batch_bytes then ([ entry ], row_bytes)
  else
    let suffix = suffix @ [ entry ] in
    let suffix_bytes = suffix_bytes + row_bytes in
    let rec trim suffix suffix_bytes =
      if List.length suffix > max_batch_rows
         || suffix_bytes > max_batch_bytes
      then
        match suffix with
        | [] -> (suffix, suffix_bytes)
        | removed :: rest -> trim rest (suffix_bytes - removed.raw_byte_len)
      else (suffix, suffix_bytes)
    in
    trim suffix suffix_bytes

(* retain_newest_row: backward-scan retention; false means the
   batch is complete. An oversized first row is retained alone;
   otherwise the row that would exceed a cap is left for the
   next batch. *)
let retain_newest_row entries entries_bytes entry =
  let row_bytes = entry.raw_byte_len in
  if entries = [] && row_bytes > max_batch_bytes then
    (entries @ [ entry ], entries_bytes, false)
  else if
    List.length entries = max_batch_rows
    || entries_bytes + row_bytes > max_batch_bytes
  then (entries, entries_bytes, false)
  else (entries @ [ entry ], entries_bytes + row_bytes, true)

let finish_batch entries revision =
  let next_older_cursor =
    match List.rev entries with
    | [] -> None
    | oldest :: _ ->
        if oldest.raw_offset <= 0 then None
        else
          Some
            {
              cursor_end_offset = oldest.raw_offset - 1;
              cursor_byte_anchor =
                (match revision.revision_modified with
                | None -> None
                | Some _ ->
                    Some
                      {
                        anchor_position = oldest.raw_byte_position;
                        anchor_revision = revision;
                      });
            }
  in
  let rec parse acc = function
    | [] -> Ok { batch_entries = List.rev acc; batch_next_older_cursor = next_older_cursor }
    | raw :: rest -> begin
        match raw.raw_bytes with
        | None -> Error "retained history row was not materialized"
        | Some bytes ->
            parse
              ({
                 batch_offset = raw.raw_offset;
                 batch_entry = try_parse_entry bytes;
               }
              :: acc)
              rest
      end
  in
  parse [] entries

(* Row spans over file contents: (offset, byte_position,
   byte_len) for each row, a row ending at its newline or at
   EOF; an empty file has no rows and a trailing newline does
   not start a new row. *)
let row_spans contents =
  let length = String.length contents in
  let rec go offset start acc =
    if start >= length then List.rev acc
    else
      match String.index_from_opt contents start '\n' with
      | Some index ->
          go (offset + 1) (index + 1)
            ((offset, start, index + 1 - start) :: acc)
      | None -> List.rev ((offset, start, length - start) :: acc)
  in
  go 0 0 []

let raw_entry_of_span contents (offset, position, byte_len) =
  {
    raw_offset = offset;
    raw_byte_position = Int64.of_int position;
    raw_byte_len = byte_len;
    (* Oversized rows remain unbuffered until the scan
       determines they belong in the result. *)
    raw_bytes =
      (if byte_len <= max_batch_bytes then
         Some (String.sub contents position byte_len)
       else None);
  }

let materialize_entries contents entries =
  List.map
    (fun entry ->
      match entry.raw_bytes with
      | Some _ -> entry
      | None ->
          {
            entry with
            raw_bytes =
              Some
                (String.sub contents
                   (Int64.to_int entry.raw_byte_position)
                   entry.raw_byte_len);
          })
    entries

(* scan_batch_forward over contents: stream rows 0..=end_offset,
   retaining only the bounded newest suffix, newest-first out. *)
let scan_batch_forward contents end_offset revision =
  let suffix, _suffix_bytes =
    List.fold_left
      (fun (suffix, suffix_bytes) span ->
        let offset, _, _ = span in
        if offset > end_offset then (suffix, suffix_bytes)
        else retain_row suffix suffix_bytes (raw_entry_of_span contents span))
      ([], 0) (row_spans contents)
  in
  finish_batch
    (materialize_entries contents (List.rev suffix))
    revision

(* scan_batch_backward over contents: rows are read backward
   from the validated exclusive byte boundary, which is the
   start of the row immediately newer than end_offset. The
   byte-level walk mirrors upstream: a newline closes the row
   being accumulated only once some bytes are held, the first
   row therefore carries no trailing newline of its own beyond
   the boundary, and each older row re-seeds with its newline. *)
let scan_batch_backward contents end_offset end_byte_position revision =
  let limit = Int64.to_int end_byte_position in
  let spans =
    List.filter
      (fun (offset, position, byte_len) ->
        offset <= end_offset && position + byte_len <= limit)
      (row_spans contents)
  in
  let newest_first = List.rev spans in
  let rec go entries entries_bytes = function
    | [] -> (entries, entries_bytes)
    | span :: rest ->
        let entries, entries_bytes, continue =
          retain_newest_row entries entries_bytes
            (raw_entry_of_span contents span)
        in
        if continue then go entries entries_bytes rest
        else (entries, entries_bytes)
  in
  let entries, _entries_bytes = go [] 0 newest_first in
  finish_batch (materialize_entries contents entries) revision

(* scan_batch: the anchored backward scan is selected only for
   an unchanged, uncapped history file; capped histories always
   use the forward scan and their continuation cursors carry no
   byte anchor. *)
let scan_batch_contents contents cursor config revision =
  match (config.max_bytes, cursor.cursor_byte_anchor) with
  | None, Some anchor when anchor.anchor_revision = revision ->
      scan_batch_backward contents cursor.cursor_end_offset
        anchor.anchor_position revision
  | _ -> begin
      match
        scan_batch_forward contents cursor.cursor_end_offset revision
      with
      | Error _ as error -> error
      | Ok batch ->
          if config.max_bytes <> None then
            Ok
              {
                batch with
                batch_next_older_cursor =
                  (match batch.batch_next_older_cursor with
                  | None -> None
                  | Some next ->
                      Some { next with cursor_byte_anchor = None });
              }
          else Ok batch
    end

let lookup_batch log_id cursor config =
  let path = history_filepath config in
  match Unix.openfile path [ Unix.O_RDONLY ] 0 with
  | exception Unix.Unix_error (error, _, _) ->
      Error (Unix.error_message error)
  | fd ->
      let finish result =
        (try Unix.close fd with _ -> ());
        result
      in
      begin match Unix.fstat fd with
      | exception Unix.Unix_error (error, _, _) ->
          finish (Error (Unix.error_message error))
      | stat ->
          let current_log_id =
            match log_identity_of_stat stat with
            | Some id -> id
            | None -> 0L
          in
          if log_id <> 0L && current_log_id <> log_id then
            finish (Ok history_batch_default)
          else
            finish
              (with_shared_lock ~path fd
                 "could not acquire shared history lock after multiple \
                  attempts"
                 (fun () ->
                   let stat = Unix.fstat fd in
                   let revision =
                     {
                       revision_len = Int64.of_int stat.Unix.st_size;
                       revision_modified = Some stat.Unix.st_mtime;
                     }
                   in
                   ignore (Unix.lseek fd 0 Unix.SEEK_SET);
                   let contents = read_all_fd fd in
                   match scan_batch_contents contents cursor config revision with
                   | Ok batch -> batch
                   | Error message -> failwith message))
      end

(* ---------- precision checks (registered, not executed) ---------- *)

let sample_contents =
  "{\"session_id\":\"a\",\"ts\":1,\"text\":\"one\"}\n\
   {\"session_id\":\"b\",\"ts\":2,\"text\":\"two\"}\n\
   not json\n\
   {\"session_id\":\"d\",\"ts\":4,\"text\":\"four\"}\n"

let sample_revision =
  {
    revision_len = Int64.of_int (String.length sample_contents);
    revision_modified = Some 1000.0;
  }

let sample_config =
  { codex_home = "/home/example/.codex"; persistence = Save_all; max_bytes = None }

let message_history_checks =
  [
    ( "history filepath joins filename",
      history_filepath sample_config = "/home/example/.codex/history.jsonl" );
    ( "entry line field order",
      history_entry_to_line { session_id = "a"; ts = 1L; text = "one" }
      = "{\"session_id\":\"a\",\"ts\":1,\"text\":\"one\"}\n" );
    ( "entry parse round trip",
      history_entry_of_string
        "{\"text\":\"x\",\"ts\":7,\"session_id\":\"s\",\"extra\":true}"
      = Some { session_id = "s"; ts = 7L; text = "x" } );
    ( "entry parse rejects negative ts",
      history_entry_of_string
        "{\"session_id\":\"s\",\"ts\":-1,\"text\":\"x\"}"
      = None );
    ( "entry parse rejects duplicate field",
      history_entry_of_string
        "{\"session_id\":\"s\",\"session_id\":\"t\",\"ts\":1,\"text\":\"x\"}"
      = None );
    ( "entry parse rejects missing field",
      history_entry_of_string "{\"session_id\":\"s\",\"ts\":1}" = None );
    ( "persistence kebab-case spellings",
      history_persistence_to_string Save_all = "save-all"
      && history_persistence_to_string Persistence_none = "none"
      && history_persistence_of_string "save-all" = Some Save_all );
    ( "settings default persistence",
      history_settings_of_json (J.Obj [])
      = Some history_settings_default );
    ( "settings ignore unknown field serde",
      history_settings_of_json (J.Obj [ ("bogus", J.int 1) ])
      = Some history_settings_default
      && history_settings_of_json
           (J.Obj
              [ ("max_bytes", J.int 5); ("max_bytes", J.int 6) ])
         = None );
    ( "append plan skipped when persistence none",
      append_plan_of "hi" "s" 1L
        { sample_config with persistence = Persistence_none }
      = None );
    ( "append plan open mode owner only",
      match append_plan_of "hi" "s" 1L sample_config with
      | Some plan -> plan.plan_open_mode = 0o600
      | None -> false );
    ( "trim target soft cap floor",
      trim_target_bytes 100 10 = 80 && trim_target_bytes 101 10 = 80 );
    ( "trim target keeps newest entry",
      trim_target_bytes 100 95 = 95 && trim_target_bytes 1 0 = 1 );
    ( "enforce limit none and zero caps",
      enforce_history_limit_contents sample_contents None = Ok None
      && enforce_history_limit_contents sample_contents (Some 0)
         = Ok None );
    ( "enforce limit within cap",
      enforce_history_limit_contents sample_contents
        (Some (String.length sample_contents))
      = Ok None );
    ( "enforce limit drops oldest to soft cap",
      match
        enforce_history_limit_contents "aaaa\nbbbb\ncccc\ndddd\n" (Some 14)
      with
      | Ok (Some tail) -> tail = "cccc\ndddd\n"
      | _ -> false );
    ( "enforce limit never drops newest",
      enforce_history_limit_contents "a\n0123456789\n" (Some 5)
      = Ok (Some "0123456789\n") );
    ( "line lengths include newlines",
      line_lengths_of_contents "ab\ncde\nf" = [ 3; 4; 1 ]
      && line_lengths_of_contents "" = []
      && line_lengths_of_contents "ab\n" = [ 3 ] );
    ( "lines strip carriage return",
      lines_of_contents "a\r\nb\nc" = [ "a"; "b"; "c" ]
      && lines_of_contents "a\n" = [ "a" ] );
    ( "lookup in contents malformed row",
      lookup_in_contents sample_contents 2 = None
      && lookup_in_contents sample_contents 1
         = Some { session_id = "b"; ts = 2L; text = "two" } );
    ( "count newlines is entry count",
      count_newlines sample_contents = 4 && count_newlines "" = 0 );
    ( "batch forward newest first with malformed offset kept",
      match scan_batch_forward sample_contents 3 sample_revision with
      | Ok batch ->
          List.map (fun e -> e.batch_offset) batch.batch_entries
          = [ 3; 2; 1; 0 ]
          && (List.nth batch.batch_entries 1).batch_entry = None
          && batch.batch_next_older_cursor = None
      | Error _ -> false );
    ( "batch forward end offset bounds rows",
      match scan_batch_forward sample_contents 1 sample_revision with
      | Ok batch ->
          List.map (fun e -> e.batch_offset) batch.batch_entries = [ 1; 0 ]
      | Error _ -> false );
    ( "batch continuation cursor anchors oldest retained row",
      let many =
        String.concat ""
          (List.init 200 (fun i ->
               Printf.sprintf
                 "{\"session_id\":\"s\",\"ts\":%d,\"text\":\"x\"}\n" i))
      in
      let revision =
        {
          revision_len = Int64.of_int (String.length many);
          revision_modified = Some 5.0;
        }
      in
      match scan_batch_forward many 199 revision with
      | Ok batch -> begin
          match batch.batch_next_older_cursor with
          | Some cursor ->
              List.length batch.batch_entries = max_batch_rows
              && cursor.cursor_end_offset = 71
              && cursor.cursor_byte_anchor <> None
          | None -> false
        end
      | Error _ -> false );
    ( "batch backward matches forward suffix",
      match
        scan_batch_backward sample_contents 2
          (Int64.of_int
             (String.length
                "{\"session_id\":\"a\",\"ts\":1,\"text\":\"one\"}\n\
                 {\"session_id\":\"b\",\"ts\":2,\"text\":\"two\"}\n\
                 not json\n"))
          sample_revision
      with
      | Ok batch ->
          List.map (fun e -> e.batch_offset) batch.batch_entries = [ 2; 1; 0 ]
      | Error _ -> false );
    ( "capped history cursor carries no byte anchor",
      let many =
        String.concat ""
          (List.init 200 (fun i ->
               Printf.sprintf
                 "{\"session_id\":\"s\",\"ts\":%d,\"text\":\"x\"}\n" i))
      in
      let revision =
        {
          revision_len = Int64.of_int (String.length many);
          revision_modified = Some 5.0;
        }
      in
      match
        scan_batch_contents many (history_batch_cursor_new 199)
          { sample_config with max_bytes = Some 100000 }
          revision
      with
      | Ok batch -> begin
          match batch.batch_next_older_cursor with
          | Some cursor -> cursor.cursor_byte_anchor = None
          | None -> false
        end
      | Error _ -> false );
    ( "oversized row retained alone forward",
      let big = String.make (max_batch_bytes + 10) 'x' ^ "\n" in
      let contents = "small\n" ^ big in
      let revision =
        {
          revision_len = Int64.of_int (String.length contents);
          revision_modified = Some 5.0;
        }
      in
      match scan_batch_forward contents 1 revision with
      | Ok batch ->
          List.map (fun e -> e.batch_offset) batch.batch_entries = [ 1 ]
      | Error _ -> false );
    ( "try parse strips crlf suffixes",
      try_parse_entry "{\"session_id\":\"s\",\"ts\":1,\"text\":\"x\"}\r\n"
      = Some { session_id = "s"; ts = 1L; text = "x" } );
    ( "row spans positions",
      row_spans "ab\ncde\nf" = [ (0, 0, 3); (1, 3, 4); (2, 7, 1) ]
      && row_spans "" = [] && row_spans "ab\n" = [ (0, 0, 3) ] );
  ]

let message_history_checks_pass =
  List.for_all (fun (_, ok) -> ok) message_history_checks

let message_history_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    message_history_checks
