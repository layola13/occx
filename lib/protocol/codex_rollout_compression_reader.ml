(* compression.rs reader surface + blocking_reader.rs +
   read_diagnostics.rs + seekable_reader.rs + recorder.rs
   load/resume entry points (round 21), executable.

   Lines are consumed one at a time over the decoded bytes:
   UTF-8 is validated per delivered line, so metadata/preview/
   search readers that stop early never read an invalid tail,
   and a stream error is reported only when the scan reaches
   it (after a match, it is never reported). The decoded-byte
   bound counts delimiters and yields every in-budget byte
   before the FileTooLarge probe. Cancellation is a polled
   flag checked before and after each pull/chunk, as in prior
   rounds: a record whose read was cancelled in flight is not
   delivered, and cancellation is an error, never EOF, on the
   seekable surface. Image hydration on load stays with the
   state-DB surface (round 18); items without image references
   load identically. ococ overlap registered only: ococ has
   no codex rollout compression reader; nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem

type io_error = Fs.io_error

let error kind message : ('a, io_error) result =
  Error { Fs.io_kind = kind; io_message = message }

let cancelled_msg = "rollout read cancelled"

(* ---- RolloutLineReader (compression.rs reader::open_once) ---- *)

type line_reader = {
  lr_data : string;
  mutable lr_pos : int;
  lr_max_bytes : int option;
  lr_physical_path : string;
}

let resolve_physical ?max_bytes path =
  (* Only canonical rollouts may switch representations under a
     byte bound; a custom attachment names exactly one file. *)
  match max_bytes with
  | Some _ when Fs.rollout_id_from_path path = None ->
      if Fs.file_exists path then Some path else None
  | _ -> Fs.existing_rollout_path path

let open_line_reader ?max_bytes path =
  let rec attempt retries_left =
    match resolve_physical ?max_bytes path with
    | Some physical -> Ok physical
    | None ->
        if retries_left > 0 then begin
          Unix.sleepf
            (float_of_int Fs.open_rollout_line_reader_retry_delay_ms
             /. 1000.0);
          attempt (retries_left - 1)
        end
        else error "not_found" ("rollout not found: " ^ path)
  in
  match attempt Fs.max_not_found_retries with
  | Error e -> Error e
  | Ok physical -> (
      try
        let raw = Fs.read_file_bytes physical in
        let decoded =
          if Fs.is_compressed_path physical then Fs.zstd_decompress raw
          else Ok raw
        in
        match decoded with
        | Error e -> error "other" e
        | Ok data ->
            Ok
              { lr_data = data;
                lr_pos = 0;
                lr_max_bytes = max_bytes;
                lr_physical_path = physical }
      with Sys_error message -> error "other" message)

let open_rollout_line_reader path = open_line_reader path

let open_bounded_rollout_line_reader path max_bytes =
  open_line_reader ~max_bytes path

(* io::Lines next: strip a trailing \r, final unterminated line
   counts, invalid UTF-8 is InvalidData on that line only. *)
let next_line reader =
  let len = String.length reader.lr_data in
  if reader.lr_pos >= len then Ok None
  else begin
    let start = reader.lr_pos in
    let rec find_newline i =
      if i >= len then len
      else if reader.lr_data.[i] = '\n' then i
      else find_newline (i + 1)
    in
    let newline = find_newline start in
    let next_pos = if newline < len then newline + 1 else len in
    match reader.lr_max_bytes with
    | Some bound when next_pos > bound ->
        (* LimitedRead: in-budget bytes are yielded first; the
           excess probe errors instead of delivering a truncated
           record, even without a trailing newline. *)
        reader.lr_pos <- min bound len;
        error "file_too_large" "decoded rollout exceeds the size limit"
    | _ ->
        reader.lr_pos <- next_pos;
        let raw = String.sub reader.lr_data start (newline - start) in
        let line =
          let n = String.length raw in
          if n > 0 && raw.[n - 1] = '\r' then String.sub raw 0 (n - 1)
          else raw
        in
        if Fs.utf8_valid line then Ok (Some line)
        else error "invalid_data" "stream did not contain valid UTF-8"
  end

let collect_lines reader =
  let rec go acc =
    match next_line reader with
    | Ok None -> Ok (List.rev acc)
    | Ok (Some line) -> go (line :: acc)
    | Error e -> Error e
  in
  go []

(* blocking_reader.rs scan_lines: the consumer pulls records;
   cancellation is observed before and after each pull, so a
   record read while the caller was cancelled is discarded and
   the scan stops before the next record. *)
let scan_lines_source ~cancelled pull consumer =
  let next () =
    if !cancelled then None
    else
      match pull () with
      | None -> None
      | Some result -> if !cancelled then None else Some result
  in
  consumer next

let scan_lines ~cancelled path consumer =
  match open_line_reader path with
  | Error e -> Error e
  | Ok reader ->
      scan_lines_source ~cancelled
        (fun () ->
          match next_line reader with
          | Ok None -> None
          | Ok (Some line) -> Some (Ok line)
          | Error e -> Some (Error e))
        consumer

let read_rollout_lines_with path consumer =
  scan_lines ~cancelled:(ref false) path consumer

let read_bounded_rollout_lines_with path max_bytes consumer =
  match open_bounded_rollout_line_reader path max_bytes with
  | Error e -> Error e
  | Ok reader ->
      let next () =
        match next_line reader with
        | Ok None -> None
        | Ok (Some line) -> Some (Ok line)
        | Error e -> Some (Error e)
      in
      consumer next

let read_bounded_rollout_lines path max_bytes =
  read_bounded_rollout_lines_with path max_bytes (fun next ->
      let rec go acc =
        match next () with
        | None -> Ok (List.rev acc)
        | Some (Ok line) -> go (line :: acc)
        | Some (Error e) -> Error e
      in
      go [])

(* RolloutLineReader::find_map: stop between lines when
   cancelled; the consumer runs once per delivered line. *)
let find_map_cancellable reader ~cancelled find =
  let rec go () =
    if !cancelled then Ok None
    else
      match next_line reader with
      | Error e -> Error e
      | Ok None -> Ok None
      | Ok (Some line) -> (
          match find line with
          | Some found -> Ok (Some found)
          | None -> go ())
  in
  go ()

(* ---- recorder.rs load_rollout_items / get_rollout_history ---- *)

let load_rollout_items path =
  match open_line_reader path with
  | Error e -> Error e
  | Ok reader ->
      let items = ref [] in
      let thread_id = ref None in
      let parse_errors = ref 0 in
      let saw_non_empty = ref false in
      let rec go () =
        match next_line reader with
        | Error e -> Error e
        | Ok None ->
            if not !saw_non_empty then error "other" "empty session file"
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
                  match R.strip_legacy_ghost_snapshot value with
                  | None -> go ()
                  | Some value -> (
                      let history_check =
                        if !thread_id = None then
                          R.reject_unknown_history_mode value
                        else Ok ()
                      in
                      match history_check with
                      | Error e -> error "other" e
                      | Ok () -> (
                          match R.decode_rollout_line value with
                          | Error _ ->
                              incr parse_errors;
                              go ()
                          | Ok parsed ->
                              (match (!thread_id, parsed.R.item) with
                               | None, R.Item_session_meta meta_line ->
                                   thread_id := Some meta_line.meta.id
                               | _ -> ());
                              items := parsed.R.item :: !items;
                              go ())))
            end
      in
      go ()

let get_rollout_history path =
  match load_rollout_items path with
  | Error e -> Error e
  | Ok (items, thread_id, _parse_errors) -> (
      match thread_id with
      | None ->
          error "other" "failed to parse thread ID from rollout file"
      | Some conversation_id ->
          if items = [] then Ok R.Initial_new
          else
            Ok
              (R.Initial_resumed
                 { R.conversation_id;
                   history = items;
                   rollout_path = Some (Fs.plain_rollout_path path) }))

(* RolloutRecorder::new(resume): materialize the compressed
   representation and open it for append, which advances the
   plain file's mtime past the compressed file's. *)
let materialize_for_resume path =
  match Fs.materialize_rollout_for_append path with
  | Error e -> error "other" e
  | Ok plain ->
      let now = Unix.time () in
      (try Unix.utimes plain now now with Unix.Unix_error _ -> ());
      Ok plain

let append_rollout_item_to_path path item =
  match Fs.append_rollout_item path item with
  | Ok () -> Ok ()
  | Error e -> error "other" e

let read_session_meta_line path = Fs.read_session_meta_line_result path

(* ---- read_diagnostics.rs DiagnosticDecoder ---- *)

type diagnostic_decoder = {
  dd_path : string;
  dd_opened_len : int64;
  dd_opened_mtime : float;
  mutable dd_decoded_bytes : int64;
  mutable dd_failure : Fs.diagnostic_failure_details option;
}

let open_diagnostic_decoder path =
  try
    let st = Unix.stat path in
    Ok
      { dd_path = path;
        dd_opened_len = Int64.of_int st.Unix.st_size;
        dd_opened_mtime = st.Unix.st_mtime;
        dd_decoded_bytes = 0L;
        dd_failure = None }
  with Unix.Unix_error (e, _, _) ->
    error "other" (Unix.error_message e ^ ": " ^ path)

let diagnostic_read_to_end decoder =
  try
    let data = Fs.read_file_bytes decoder.dd_path in
    let partial, failure = Fs.zstd_decompress_partial data in
    decoder.dd_decoded_bytes <- Int64.of_int (String.length partial);
    match failure with
    | None -> Ok partial
    | Some message ->
        let current =
          try
            let st = Unix.stat decoder.dd_path in
            Some (Int64.of_int st.Unix.st_size, st.Unix.st_mtime)
          with Unix.Unix_error _ -> None
        in
        if decoder.dd_failure = None then
          decoder.dd_failure <-
            Some
              (Fs.diagnostic_failure_details
                 ~header:
                   (String.sub data 0
                      (min Fs.zstd_frame_header_max_bytes
                         (String.length data)))
                 ~compressed_bytes:
                   (Option.map fst current)
                 ~decoded_bytes:decoder.dd_decoded_bytes
                 ~opened_len_mtime:
                   (Some (decoder.dd_opened_len, decoder.dd_opened_mtime))
                 ~current_len_mtime:current);
        let kind =
          (* incomplete frame: truncated payload or an unfinished
             trailing frame header *)
          if
            let rec contains i =
              let needle = "premature end" in
              i + String.length needle <= String.length message
              && (String.sub message i (String.length needle) = needle
                  || contains (i + 1))
            in
            contains 0
            || String.length partial > 0
          then "unexpected_eof"
          else "other"
        in
        Error
          ( { Fs.io_kind = kind; io_message = message },
            partial )
  with Sys_error message ->
    Error ({ Fs.io_kind = "other"; io_message = message }, "")

(* ---- seekable_reader.rs ---- *)

type seekable_reader = {
  sr_bytes : string;
  mutable sr_pos : int;
  sr_is_cancelled : unit -> bool;
}

(* CancellableReader over both the compressed input and the
   decoded output: empty/skippable frames consume input without
   producing output, so both sides are checked in 64KiB chunks. *)
let decode_cancellable data is_cancelled =
  let chunk = 64 * 1024 in
  let rec check_input offset =
    if is_cancelled () then error "other" cancelled_msg
    else if offset >= String.length data then Ok ()
    else begin
      let next = min (offset + chunk) (String.length data) in
      if is_cancelled () then error "other" cancelled_msg
      else check_input next
    end
  in
  match check_input 0 with
  | Error e -> Error e
  | Ok () -> (
      match Fs.zstd_decompress data with
      | Error e -> error "other" e
      | Ok plain ->
          let rec check_output offset =
            if is_cancelled () then error "other" cancelled_msg
            else if offset >= String.length plain then Ok plain
            else begin
              let next = min (offset + chunk) (String.length plain) in
              if is_cancelled () then error "other" cancelled_msg
              else check_output next
            end
          in
          check_output 0)

let open_rollout_seekable_reader path is_cancelled =
  if is_cancelled () then error "other" cancelled_msg
  else
    match Fs.existing_rollout_path path with
    | None -> error "not_found" ("rollout not found: " ^ path)
    | Some physical -> (
        try
          let raw = Fs.read_file_bytes physical in
          let decoded =
            if Fs.is_compressed_path physical then
              decode_cancellable raw is_cancelled
            else Ok raw
          in
          match decoded with
          | Error e -> Error e
          | Ok bytes ->
              if is_cancelled () then error "other" cancelled_msg
              else Ok { sr_bytes = bytes; sr_pos = 0; sr_is_cancelled = is_cancelled }
        with Sys_error message -> error "other" message)

let seekable_read reader max_bytes =
  if reader.sr_is_cancelled () then error "other" cancelled_msg
  else begin
    let limit = min max_bytes (64 * 1024) in
    let available = String.length reader.sr_bytes - reader.sr_pos in
    let n = max 0 (min limit available) in
    let chunk = String.sub reader.sr_bytes reader.sr_pos n in
    reader.sr_pos <- reader.sr_pos + n;
    if reader.sr_is_cancelled () then error "other" cancelled_msg
    else Ok chunk
  end

let seekable_read_to_end reader =
  let buf = Buffer.create 8192 in
  let rec go () =
    match seekable_read reader (64 * 1024) with
    | Error e -> Error e
    | Ok "" -> Ok (Buffer.contents buf)
    | Ok chunk ->
        Buffer.add_string buf chunk;
        go ()
  in
  go ()

let seekable_seek reader pos =
  if reader.sr_is_cancelled () then error "other" cancelled_msg
  else begin
    reader.sr_pos <- max 0 (min pos (String.length reader.sr_bytes));
    Ok reader.sr_pos
  end

let seekable_rewind reader = seekable_seek reader 0

(* rollout_contains_prefix(path, end_byte_offset): a known
   first-frame content size is a lower bound even for
   concatenated frames; otherwise decode up to the bound. *)
let rollout_contains_prefix path end_byte_offset is_cancelled =
  if is_cancelled () then error "other" cancelled_msg
  else
    match Fs.existing_rollout_path path with
    | None -> error "not_found" ("rollout not found: " ^ path)
    | Some physical -> (
        try
          let raw = Fs.read_file_bytes physical in
          if not (Fs.is_compressed_path physical) then
            Ok (end_byte_offset <= Int64.of_int (String.length raw))
          else begin
            let header =
              String.sub raw 0
                (min Fs.zstd_frame_header_max_bytes (String.length raw))
            in
            match Fs.zstd_get_frame_content_size header with
            | Ok (Some size) when end_byte_offset <= size ->
                if is_cancelled () then error "other" cancelled_msg
                else Ok true
            | _ -> (
                match decode_cancellable raw is_cancelled with
                | Error e -> Error e
                | Ok plain ->
                    Ok
                      (end_byte_offset
                       <= Int64.of_int (String.length plain)))
          end
        with Sys_error message -> error "other" message)
