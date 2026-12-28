(* Completeness deepening round 12 (2026-12-24), protocol line:
   rollout/src/reverse_jsonl_scanner.rs transcribed 1:1 over an
   in-memory byte string (the modelled delta for Read+Seek: chunk
   boundaries, frozen prefix end, oversized-record discarding and
   blank-line skipping keep upstream's exact state machine).
   ococ overlap registered only: ococ has no codex reverse JSONL
   scanner; nothing reused. *)

module J = Codex_json
module Rollout = Codex_rollout
module Model_context = Codex_rollout_model_context_projection

let read_chunk_size = 64 * 1024

(* serde_json::Error categories the pins observe. *)
type decode_error_kind = Syntax_error | Eof_error | Data_error

type decode_error = { kind : decode_error_kind; message : string }

let classify_json_error message =
  let contains needle =
    let n = String.length message and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub message i m = needle || go (i + 1))
    in
    go 0
  in
  if contains "EOF" then Eof_error else Syntax_error

type 'a scan_outcome = Parsed of 'a | Rejected of decode_error

type scanner = {
  input : string;
  mutable next_chunk_end : int;
  mutable chunk_position : int;
  mutable chunk : string;
  record_reversed : Buffer.t;
  mutable max_record_bytes : int option;
  mutable discarding_oversized_record : bool;
}

let new_at input end_byte_offset =
  if end_byte_offset > String.length input then
    Error "reverse JSONL scan end is past the file"
  else
    Ok
      {
        input;
        next_chunk_end = end_byte_offset;
        chunk_position = 0;
        chunk = "";
        record_reversed = Buffer.create 256;
        max_record_bytes = None;
        discarding_oversized_record = false;
      }

let create input = new_at input (String.length input)

let with_max_record_bytes scanner max_record_bytes =
  scanner.max_record_bytes <- Some max_record_bytes;
  scanner

let is_ascii_whitespace c =
  c = ' ' || c = '\t' || c = '\n' || c = '\x0c' || c = '\r'

let finish_record scanner decode =
  let reversed = Buffer.contents scanner.record_reversed in
  Buffer.clear scanner.record_reversed;
  let n = String.length reversed in
  let record = String.init n (fun i -> reversed.[n - 1 - i]) in
  let blank = ref true in
  String.iter
    (fun c -> if not (is_ascii_whitespace c) then blank := false)
    record;
  if !blank then None
  else
    Some
      (match decode record with
       | Ok value -> Parsed value
       | Error error -> Rejected error)

let append_fragment scanner fragment =
  if not scanner.discarding_oversized_record then
    match scanner.max_record_bytes with
    | Some max_record_bytes
      when Buffer.length scanner.record_reversed + String.length fragment
           > max_record_bytes ->
        Buffer.clear scanner.record_reversed;
        scanner.discarding_oversized_record <- true
    | _ ->
        for i = String.length fragment - 1 downto 0 do
          Buffer.add_char scanner.record_reversed fragment.[i]
        done

let scan_next_with scanner decode =
  let rec loop () =
    if scanner.chunk_position = 0 then begin
      if scanner.next_chunk_end = 0 then begin
        if scanner.discarding_oversized_record then begin
          scanner.discarding_oversized_record <- false;
          None
        end
        else finish_record scanner decode
      end
      else begin
        let read_size = min scanner.next_chunk_end read_chunk_size in
        scanner.next_chunk_end <- scanner.next_chunk_end - read_size;
        scanner.chunk <-
          String.sub scanner.input scanner.next_chunk_end read_size;
        scanner.chunk_position <- read_size;
        loop ()
      end
    end
    else begin
      let chunk = String.sub scanner.chunk 0 scanner.chunk_position in
      let rec rfind i =
        if i < 0 then None
        else if chunk.[i] = '\n' then Some i
        else rfind (i - 1)
      in
      match rfind (String.length chunk - 1) with
      | Some newline_position ->
          let fragment =
            String.sub chunk (newline_position + 1)
              (String.length chunk - newline_position - 1)
          in
          append_fragment scanner fragment;
          scanner.chunk_position <- newline_position;
          if scanner.discarding_oversized_record then begin
            scanner.discarding_oversized_record <- false;
            loop ()
          end
          else
            (match finish_record scanner decode with
             | Some outcome -> Some outcome
             | None -> loop ())
      | None ->
          append_fragment scanner chunk;
          scanner.chunk_position <- 0;
          loop ()
    end
  in
  loop ()

(* scan_next::<T>: JSON decode of the record bytes. *)
let scan_next_json scanner =
  scan_next_with scanner (fun bytes ->
      match J.of_string_result bytes with
      | Ok value -> Ok value
      | Error message ->
          Error { kind = classify_json_error message; message })

(* scan_next_rollout_line: canonical persisted JSON decoder. *)
let scan_next_rollout_line scanner =
  scan_next_with scanner (fun bytes ->
      match Rollout.parse_rollout_line bytes with
      | Ok line -> Ok line
      | Error message ->
          Error { kind = classify_json_error message; message })

(* scan_next_model_context_item. *)
let scan_next_model_context_item scanner =
  scan_next_with scanner (fun bytes ->
      match Model_context.parse_model_context_line bytes with
      | Ok item -> Ok item
      | Error message ->
          Error { kind = classify_json_error message; message })
