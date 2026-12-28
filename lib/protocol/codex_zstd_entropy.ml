(* zstd entropy layer semantics (round 6, transcription only).
   Upstream: codex-rs/rollout/src/compression.rs +
   compression/{read_diagnostics,read_metrics,blocking_reader}.rs and
   rollout/src/seekable_reader.rs, which drive the zstd crate 0.13
   (workspace Cargo.toml: zstd = "0.13") stream Encoder at level 3 /
   stream Decoder over rollout JSONL. The crate is a binding to
   libzstd; the wire semantics it exercises are RFC 8878 (Zstandard
   Compression Format): frame format, block format, literals and
   sequences sections, FSE table descriptions and state machines,
   Huffman tree descriptions and streams, and the dictionary format
   (magic, entropy tables, repeat offsets, content) that a decoder
   must accept even though codex itself never writes a dictionary.
   This module transcribes that entropy layer as pure OCaml: FSE
   normalized-count headers, decode/encode table construction,
   Huffman weight headers (direct and FSE-compressed), canonical
   code assignment, 1X1/4X1 stream decode/encode, dictionary
   entropy-section parsing, literals/sequences section headers,
   literal-length code table, offset/repeat-offset semantics,
   sequence execution against a window prefix, frame window/FCS
   precision, and the XXH64 content checksum.
   Reuse (iron rule): ococ has no zstd/FSE/Huffman code at all (the
   CLI-child engine pattern from ococ sqlite_store stays in
   Codex_rollout_filesystem for bulk decode); nothing here carries opencode
   names or semantics, so every surface is re-transcribed from the
   format specification the upstream crate implements. Encoder
   choices that the format leaves open (normalized-count rounding,
   FSE encoder state selection) produce spec-valid streams; they
   are not claimed byte-identical to libzstd's encoder, matching
   the existing CLI-child arrangement for actual rollout bytes.
   Error strings are libzstd's, as surfaced through the zstd crate
   into io::Error and classified by read_metrics.rs. *)

(* ================= errors (libzstd wording) ======================== *)

let err_corruption = "Data corruption detected"
let err_src_size = "Src size is incorrect"
let err_dict_corrupted = "Dictionary is corrupted"
let err_dict_mismatch = "Dictionary mismatch"
let err_checksum = "Restored data doesn't match checksum"
let err_frame_descriptor = "Unknown frame descriptor"
let err_frame_too_large = "Frame requires too much memory for decoding"
let err_parameter = "Unsupported parameter"
let err_table_log_too_large = "Table log is too large"
let err_max_symbol_too_large = "Max Symbol Value is too large"
let err_max_symbol_too_small = "Max Symbol Value is too small"

(* ================= bit utilities ================================== *)

(* floor(log2 n) for n >= 1; BIT_highbit32 in libzstd terms. *)
let highbit n =
  let rec go acc v = if v <= 1 then acc else go (acc + 1) (v lsr 1) in
  if n <= 0 then -1 else go 0 n

let bit_length n = highbit n + 1

let is_power_of_two n = n > 0 && n land (n - 1) = 0

let reverse_bits value nbits =
  let rec go acc i =
    if i >= nbits then acc
    else go ((acc lsl 1) lor ((value lsr i) land 1)) (i + 1)
  in
  go 0 0

let le_int data offset len =
  let acc = ref 0L in
  for i = len - 1 downto 0 do
    acc :=
      Int64.logor (Int64.shift_left !acc 8)
        (Int64.of_int (Char.code data.[offset + i]))
  done;
  !acc

let le_bytes value len =
  String.init len (fun i ->
      Char.chr
        (Int64.to_int
           (Int64.logand (Int64.shift_right_logical value (8 * i)) 0xffL)))

(* Forward bit reader: bits are consumed LSB-first within each byte,
   bytes in order. This is the FSE table-description direction. *)
type bit_reader = { br_data : string; mutable br_pos : int (* bits *) }

let bit_reader data = { br_data = data; br_pos = 0 }
let bit_reader_remaining br = (String.length br.br_data * 8) - br.br_pos

let bit_reader_read br nbits =
  if nbits = 0 then Ok 0
  else if bit_reader_remaining br < nbits then Error err_src_size
  else begin
    let value = ref 0 in
    for i = 0 to nbits - 1 do
      let pos = br.br_pos + i in
      let bit = (Char.code br.br_data.[pos / 8] lsr (pos mod 8)) land 1 in
      value := !value lor (bit lsl i)
    done;
    br.br_pos <- br.br_pos + nbits;
    Ok !value
  end

let bit_reader_peek br nbits =
  let saved = br.br_pos in
  match bit_reader_read br nbits with
  | Ok v ->
      br.br_pos <- saved;
      Ok v
  | Error e -> Error e

(* Forward bit writer: fields appended LSB-first. *)
type bit_writer = { mutable bw_fields : (int * int) list (* reversed *) }

let bit_writer () = { bw_fields = [] }

let bit_writer_write bw value nbits =
  if nbits > 0 then
    bw.bw_fields <- (value land ((1 lsl nbits) - 1), nbits) :: bw.bw_fields

let bit_writer_bits bw =
  List.fold_left (fun acc (_, n) -> acc + n) 0 bw.bw_fields

let bit_writer_flush bw =
  let total = bit_writer_bits bw in
  let bytes = Bytes.make ((total + 7) / 8) '\x00' in
  let pos = ref 0 in
  List.iter
    (fun (value, nbits) ->
      for i = 0 to nbits - 1 do
        if (value lsr i) land 1 = 1 then begin
          let p = !pos + i in
          Bytes.set bytes (p / 8)
            (Char.chr (Char.code (Bytes.get bytes (p / 8)) lor (1 lsl (p mod 8))))
        end
      done;
      pos := !pos + nbits)
    (List.rev bw.bw_fields);
  Bytes.to_string bytes

(* Reverse bitstream: the FSE/Huffman payload direction. The last
   byte's highest set bit is a sentinel marking the end of the
   stream; usable bits are everything below it. Reading takes the
   highest remaining bits as an integer field, so fields written by
   the encoder in reverse symbol order are read back in symbol
   order. A stream whose last byte is zero has no sentinel and is
   corruption; an empty stream is a size error. *)
type reverse_reader = {
  rr_data : string;
  mutable rr_remaining : int; (* usable bits not yet consumed *)
}

let reverse_reader data =
  let len = String.length data in
  if len = 0 then Error err_src_size
  else
    let last = Char.code data.[len - 1] in
    if last = 0 then Error err_corruption
    else
      Ok
        {
          rr_data = data;
          rr_remaining = ((len - 1) * 8) + highbit last;
        }

let reverse_remaining rr = rr.rr_remaining

let reverse_bit_at rr index =
  (Char.code rr.rr_data.[index / 8] lsr (index mod 8)) land 1

let reverse_read rr nbits =
  if nbits = 0 then Ok 0
  else if rr.rr_remaining < nbits then Error err_src_size
  else begin
    let base = rr.rr_remaining - nbits in
    let value = ref 0 in
    for i = 0 to nbits - 1 do
      value := !value lor (reverse_bit_at rr (base + i) lsl i)
    done;
    rr.rr_remaining <- base;
    Ok !value
  end

(* Peek without consuming; bits beyond the start of the stream read
   as zero (the decoder's table lookup near the end of a Huffman
   stream relies on this zero padding). *)
let reverse_peek rr nbits =
  let value = ref 0 in
  for i = 0 to nbits - 1 do
    let index = rr.rr_remaining - nbits + i in
    if index >= 0 then
      value := !value lor (reverse_bit_at rr index lsl i)
  done;
  !value

(* Reverse bit writer: fields are recorded in encoder write order
   (last symbol first); flushing lays them out so the reverse reader
   returns them in the opposite order, with the sentinel bit set
   just above the final field. *)
type reverse_writer = { mutable rw_fields : (int * int) list }

let reverse_writer () = { rw_fields = [] }

let reverse_write rw value nbits =
  if nbits > 0 then
    rw.rw_fields <- (value land ((1 lsl nbits) - 1), nbits) :: rw.rw_fields

let reverse_writer_bits rw =
  List.fold_left (fun acc (_, n) -> acc + n) 0 rw.rw_fields

let reverse_flush rw =
  let total = reverse_writer_bits rw in
  let bytes = Bytes.make ((total + 8) / 8) '\x00' in
  (* write order is the reverse of the recorded list; the first
     written field occupies the lowest bits of the stream integer *)
  let pos = ref 0 in
  List.iter
    (fun (value, nbits) ->
      for i = 0 to nbits - 1 do
        if (value lsr i) land 1 = 1 then begin
          let p = !pos + i in
          Bytes.set bytes (p / 8)
            (Char.chr (Char.code (Bytes.get bytes (p / 8)) lor (1 lsl (p mod 8))))
        end
      done;
      pos := !pos + nbits)
    (List.rev rw.rw_fields);
  (* sentinel *)
  Bytes.set bytes (total / 8)
    (Char.chr (Char.code (Bytes.get bytes (total / 8)) lor (1 lsl (total mod 8))));
  Bytes.to_string bytes

(* ================= FSE normalized counts ==========================
   RFC 8878 section 4.1.1: a table description starts with the
   accuracy log stored in 4 bits as (accuracy_log - 5), followed by
   normalized counts. Each count is stored as count+1 using a
   variable-length code driven by a threshold that halves as the
   remaining total shrinks; a zero count is followed by 2-bit
   repeat flags counting additional zero counts (a flag of 3 means
   another flag follows). The counts, with -1 (low probability)
   occupying one cell, sum to 2^accuracy_log; reading stops when
   the remaining total reaches 1, so trailing zero counts are not
   stored. *)

let fse_min_accuracy_log = 5
let fse_max_accuracy_log = 9 (* literal/match length tables *)
let fse_offset_max_accuracy_log = 8
let fse_huffman_weights_max_accuracy_log = 6

type fse_counts = {
  fc_accuracy_log : int;
  fc_counts : int array; (* per symbol, -1/0/positive *)
  fc_max_symbol : int; (* highest symbol with a nonzero count *)
  fc_header_bytes : int; (* bytes consumed by the description *)
}

let fse_counts_valid accuracy_log counts =
  if accuracy_log < fse_min_accuracy_log then Error err_table_log_too_large
  else
    let total =
      Array.fold_left
        (fun acc c -> acc + if c = -1 then 1 else c)
        0 counts
    in
    if Array.exists (fun c -> c < -1) counts then Error err_corruption
    else if total <> 1 lsl accuracy_log then Error err_corruption
    else Ok ()

let fse_parse_counts ?max_accuracy_log ?max_symbol data offset =
  let available = String.length data - offset in
  if available < 1 then Error err_src_size
  else
    let br = bit_reader (String.sub data offset available) in
    match bit_reader_read br 4 with
    | Error e -> Error e
    | Ok stored ->
        let accuracy_log = stored + fse_min_accuracy_log in
        if
          match max_accuracy_log with
          | Some limit -> accuracy_log > limit
          | None -> false
        then Error err_table_log_too_large
        else begin
          let table_size = 1 lsl accuracy_log in
          let symbol_limit =
            match max_symbol with Some m -> m | None -> 255
          in
          let counts = Array.make (symbol_limit + 1) 0 in
          let remaining = ref (table_size + 1) in
          let threshold = ref table_size in
          let nb_bits = ref (accuracy_log + 1) in
          let charnum = ref 0 in
          let previous_zero = ref false in
          let error = ref None in
          while !error = None && !remaining > 1 && !charnum <= symbol_limit do
            if !previous_zero then begin
              (* repeat flags: each 2-bit flag adds that many zero
                 counts; 3 means another flag follows *)
              let rec flags () =
                match bit_reader_read br 2 with
                | Error e -> error := Some e
                | Ok flag ->
                    charnum := !charnum + flag;
                    if flag = 3 then flags ()
              in
              flags ();
              previous_zero := false
            end;
            if !error = None then begin
              if !charnum > symbol_limit then error := Some err_max_symbol_too_large
              else begin
                let max_value = (2 * !threshold - 1) - !remaining in
                let read_value () =
                  match bit_reader_peek br (!nb_bits - 1) with
                  | Error e -> Error e
                  | Ok low ->
                      if low < max_value then
                        bit_reader_read br (!nb_bits - 1)
                      else
                        match bit_reader_read br !nb_bits with
                        | Error e -> Error e
                        | Ok v ->
                            Ok (if v >= !threshold then v - max_value else v)
                in
                match read_value () with
                | Error e -> error := Some e
                | Ok stored_value ->
                    let count = stored_value - 1 in
                    remaining := !remaining - abs count;
                    counts.(!charnum) <- count;
                    charnum := !charnum + 1;
                    previous_zero := count = 0;
                    while !remaining < !threshold && !threshold > 1 do
                      threshold := !threshold lsr 1;
                      nb_bits := !nb_bits - 1
                    done
              end
            end
          done;
          match !error with
          | Some e -> Error e
          | None ->
              if !remaining <> 1 then Error err_corruption
              else if !charnum > symbol_limit + 1 then
                Error err_max_symbol_too_large
              else
                let max_present = ref 0 in
                Array.iteri
                  (fun s c -> if c <> 0 then max_present := s)
                  counts;
                Ok
                  {
                    fc_accuracy_log = accuracy_log;
                    fc_counts = Array.sub counts 0 (!max_present + 1);
                    fc_max_symbol = !max_present;
                    fc_header_bytes = (br.br_pos + 7) / 8;
                  }
        end

(* Inverse of the header reader: same threshold state machine,
   emitting stored value count+1 in nb_bits-1 bits when it falls
   below the threshold split point, else in nb_bits bits offset by
   the split. Zero runs: first zero as a count, then repeat flags
   in chunks of at most 3 (a trailing flag of 0 terminates a run
   whose length is a multiple of 3). Trailing zeros are omitted
   because the reader stops at remaining = 1. *)
let fse_write_counts accuracy_log counts =
  match fse_counts_valid accuracy_log counts with
  | Error e -> Error e
  | Ok () ->
      let table_size = 1 lsl accuracy_log in
      let bw = bit_writer () in
      bit_writer_write bw (accuracy_log - fse_min_accuracy_log) 4;
      let remaining = ref (table_size + 1) in
      let threshold = ref table_size in
      let nb_bits = ref (accuracy_log + 1) in
      let emit_count count =
        let stored = count + 1 in
        let max_value = (2 * !threshold - 1) - !remaining in
        if stored < max_value then bit_writer_write bw stored (!nb_bits - 1)
        else if stored < !threshold then bit_writer_write bw stored !nb_bits
        else bit_writer_write bw (stored + max_value) !nb_bits;
        remaining := !remaining - abs count;
        while !remaining < !threshold && !threshold > 1 do
          threshold := !threshold lsr 1;
          nb_bits := !nb_bits - 1
        done
      in
      let n = Array.length counts in
      let rec go i =
        if i < n && !remaining > 1 then begin
          let count = counts.(i) in
          emit_count count;
          if count = 0 then begin
            let run = ref 0 in
            while i + 1 + !run < n && counts.(i + 1 + !run) = 0 do
              incr run
            done;
            let left = ref !run in
            let rec flags () =
              let flag = min 3 !left in
              bit_writer_write bw flag 2;
              left := !left - flag;
              if flag = 3 then flags ()
            in
            flags ();
            go (i + 1 + !run)
          end
          else go (i + 1)
        end
      in
      go 0;
      Ok (bit_writer_flush bw)

(* Normalize raw frequencies to counts summing to 2^accuracy_log.
   The format only requires the sum and that every present symbol
   gets a cell: symbols whose scaled share is below one cell are
   low-probability (-1); the rest share the remaining cells by
   largest remainder. This is an encoder choice, not libzstd's
   rounding table. *)
let fse_normalize_counts accuracy_log frequencies =
  let table_size = 1 lsl accuracy_log in
  let total = Array.fold_left ( + ) 0 frequencies in
  if total <= 0 then Error err_corruption
  else
    let present =
      Array.fold_left (fun acc f -> if f > 0 then acc + 1 else acc) 0 frequencies
    in
    if present > table_size then Error err_max_symbol_too_large
    else begin
      let counts = Array.make (Array.length frequencies) 0 in
      let lowprob = ref 0 in
      Array.iteri
        (fun s f ->
          if f > 0 && f * table_size < total then begin
            counts.(s) <- -1;
            incr lowprob
          end)
        frequencies;
      let cells = table_size - !lowprob in
      let shares =
        Array.mapi
          (fun s f ->
            if f = 0 || counts.(s) = -1 then (s, 0, 0)
            else
              let scaled = f * cells in
              (s, scaled / total, scaled mod total))
          frequencies
      in
      let assigned =
        Array.fold_left (fun acc (_, base, _) -> acc + base) 0 shares
      in
      Array.iter (fun (s, base, _) -> if counts.(s) <> -1 then counts.(s) <- base) shares;
      (* every non-lowprob present symbol needs at least one cell *)
      Array.iteri
        (fun s f ->
          if f > 0 && counts.(s) = 0 then counts.(s) <- 1)
        frequencies;
      let current =
        Array.fold_left
          (fun acc c -> acc + if c = -1 then 1 else c)
          0 counts
      in
      let sorted =
        Array.to_list shares
        |> List.filter (fun (s, _, _) -> frequencies.(s) > 0 && counts.(s) > 0)
        |> List.sort (fun (_, _, a) (_, _, b) -> compare b a)
      in
      let rec adjust delta = function
        | [] -> ()
        | (s, _, _) :: rest ->
            if delta > 0 then begin
              counts.(s) <- counts.(s) + 1;
              adjust (delta - 1) (rest @ [ (s, 0, 0) ])
            end
            else if delta < 0 && counts.(s) > 1 then begin
              counts.(s) <- counts.(s) - 1;
              adjust (delta + 1) (rest @ [ (s, 0, 0) ])
            end
            else adjust delta rest
      in
      let _ = assigned in
      adjust (table_size - current) sorted;
      match fse_counts_valid accuracy_log counts with
      | Ok () -> Ok counts
      | Error e -> Error e
    end

(* ================= FSE decode table ===============================
   Spread: low-probability symbols occupy the highest cells in
   symbol order; the remaining symbols are placed with step
   (size/2 + size/8 + 3) modulo size, skipping the low-probability
   tail. Each cell then gets nbBits = accuracy_log -
   highbit(next_state_rank) and base = (rank << nbBits) - size,
   where ranks for a symbol run from its count to 2*count-1 in
   cell order (1 for low-probability). *)

type fse_decode_entry = {
  fde_symbol : int;
  fde_nb_bits : int;
  fde_base : int; (* next state = base + read(nb_bits) *)
}

type fse_decode_table = {
  fdt_accuracy_log : int;
  fdt_entries : fse_decode_entry array;
  fdt_counts : int array;
}

let fse_spread accuracy_log counts =
  let size = 1 lsl accuracy_log in
  let table = Array.make size (-1) in
  let high_threshold = ref (size - 1) in
  Array.iteri
    (fun s c ->
      if c = -1 then begin
        table.(!high_threshold) <- s;
        decr high_threshold
      end)
    counts;
  let step = (size lsr 1) + (size lsr 3) + 3 in
  let mask = size - 1 in
  let pos = ref 0 in
  Array.iteri
    (fun s c ->
      for _ = 1 to c do
        table.(!pos) <- s;
        pos := (!pos + step) land mask;
        while !pos > !high_threshold do
          pos := (!pos + step) land mask
        done
      done)
    counts;
  table

let fse_build_decode_table accuracy_log counts =
  match fse_counts_valid accuracy_log counts with
  | Error e -> Error e
  | Ok () ->
      let size = 1 lsl accuracy_log in
      let spread = fse_spread accuracy_log counts in
      if Array.exists (fun s -> s < 0) spread then Error err_corruption
      else begin
        let symbol_next =
          Array.map (fun c -> if c = -1 then 1 else c) counts
        in
        let entries =
          Array.map
            (fun s ->
              let rank = symbol_next.(s) in
              symbol_next.(s) <- rank + 1;
              let nb_bits = accuracy_log - highbit rank in
              {
                fde_symbol = s;
                fde_nb_bits = nb_bits;
                fde_base = (rank lsl nb_bits) - size;
              })
            spread
        in
        Ok
          {
            fdt_accuracy_log = accuracy_log;
            fdt_entries = entries;
            fdt_counts = counts;
          }
      end

(* FSE decoder state: an index into the decode table, initialized
   by reading accuracy_log bits from the reverse bitstream. *)
type fse_state = { mutable fs_index : int }

let fse_init_state table rr =
  match reverse_read rr table.fdt_accuracy_log with
  | Ok index -> Ok { fs_index = index }
  | Error e -> Error e

let fse_peek_symbol table state =
  table.fdt_entries.(state.fs_index).fde_symbol

(* Emit the current symbol and transition, reading nbBits. The
   final symbol of a stream is emitted without a transition read
   by the caller (fse_peek_symbol), matching libzstd's
   FSE_decodeSymbol vs FSE_peekSymbol split. *)
let fse_decode_symbol table state rr =
  let entry = table.fdt_entries.(state.fs_index) in
  match reverse_read rr entry.fde_nb_bits with
  | Ok bits ->
      state.fs_index <- entry.fde_base + bits;
      Ok entry.fde_symbol
  | Error e -> Error e

let fse_update_state table state rr =
  let entry = table.fdt_entries.(state.fs_index) in
  match reverse_read rr entry.fde_nb_bits with
  | Ok bits ->
      state.fs_index <- entry.fde_base + bits;
      Ok ()
  | Error e -> Error e

(* Decode exactly [count] symbols from a reverse bitstream whose
   initial state is read first. *)
let fse_decode_sequence table rr count =
  if count = 0 then Ok []
  else
    match fse_init_state table rr with
    | Error e -> Error e
    | Ok state ->
        let rec go i acc =
          if i = count - 1 then Ok (List.rev (fse_peek_symbol table state :: acc))
          else
            match fse_decode_symbol table state rr with
            | Ok s -> go (i + 1) (s :: acc)
            | Error e -> Error e
        in
        go 0 []

(* FSE encoder derived as the inverse of the decode table: walking
   the symbol sequence backwards, the encoder holds the decoder
   state that will follow the current symbol, picks the cell for
   this symbol whose transition range contains that state, writes
   the offset within the range, and moves to that cell. The final
   write is the initial decoder state in accuracy_log bits. Any
   starting follow-state works; 0 is used. *)
let fse_encode_sequence table symbols =
  let rw = reverse_writer () in
  let cells_by_symbol =
    let acc = Array.make (Array.length table.fdt_counts) [] in
    Array.iteri
      (fun index entry ->
        acc.(entry.fde_symbol) <- (index, entry) :: acc.(entry.fde_symbol))
      table.fdt_entries;
    acc
  in
  let follow = ref 0 in
  let error = ref None in
  let first = ref true in
  List.iter
    (fun symbol ->
      if !error = None then
        if symbol < 0 || symbol >= Array.length cells_by_symbol then
          error := Some err_max_symbol_too_large
        else
          match
            List.find_opt
              (fun (_, entry) ->
                !follow >= entry.fde_base
                && !follow < entry.fde_base + (1 lsl entry.fde_nb_bits))
              cells_by_symbol.(symbol)
          with
          | None -> error := Some err_corruption
          | Some (index, entry) ->
              (* the last symbol is emitted by the decoder from its
                 state peek, so no transition bits are written for it *)
              if not !first then
                reverse_write rw (!follow - entry.fde_base) entry.fde_nb_bits;
              first := false;
              follow := index)
    (List.rev symbols);
  match !error with
  | Some e -> Error e
  | None ->
      reverse_write rw !follow table.fdt_accuracy_log;
      Ok (reverse_flush rw)

(* ================= Huffman weights ================================
   RFC 8878 section 4.2.1: a weight of 0 means the symbol is
   absent; otherwise nbBits = table_log + 1 - weight. The table
   log is recovered from the encoded weights (the last symbol's
   weight is implied): weight_total = sum 2^(weight-1) over
   encoded weights, table_log = highbit(weight_total) + 1, and the
   implied last weight satisfies 2^(last-1) = 2^table_log -
   weight_total, which must be a power of two. *)

let huffman_max_table_log = 11 (* literals/dictionary *)
let huffman_max_symbol = 255

type huffman_weights = {
  hw_weights : int array; (* per symbol, including implied last *)
  hw_table_log : int;
  hw_num_symbols : int;
  hw_header_bytes : int;
}

let huffman_table_log_of_encoded encoded =
  let total =
    Array.fold_left
      (fun acc w -> if w > 0 then acc + (1 lsl (w - 1)) else acc)
      0 encoded
  in
  if total = 0 then Error err_corruption
  else
    let table_log = highbit total + 1 in
    let rest = (1 lsl table_log) - total in
    if rest <= 0 || not (is_power_of_two rest) then Error err_corruption
    else if table_log > huffman_max_table_log then
      Error err_table_log_too_large
    else Ok (table_log, highbit rest + 1)

let huffman_weights_of_encoded encoded header_bytes =
  match huffman_table_log_of_encoded encoded with
  | Error e -> Error e
  | Ok (table_log, last_weight) ->
      if Array.exists (fun w -> w > table_log) encoded then
        Error err_corruption
      else
        Ok
          {
            hw_weights = Array.append encoded [| last_weight |];
            hw_table_log = table_log;
            hw_num_symbols = Array.length encoded + 1;
            hw_header_bytes = header_bytes;
          }

(* Direct weights: header byte >= 128, num_weights = byte - 127,
   weights packed as nibbles, high nibble first. *)
let huffman_parse_direct_weights data offset =
  let header = Char.code data.[offset] in
  let num_weights = header - 127 in
  let bytes_needed = 1 + ((num_weights + 1) / 2) in
  if offset + bytes_needed > String.length data then Error err_src_size
  else
    let encoded =
      Array.init num_weights (fun i ->
          let byte = Char.code data.[offset + 1 + (i / 2)] in
          if i mod 2 = 0 then byte lsr 4 else byte land 0x0f)
    in
    huffman_weights_of_encoded encoded bytes_needed

(* FSE-compressed weights: header byte < 128 is the size of the
   FSE stream that follows (table description + bitstream). The
   weight distribution uses accuracy log at most 6; weights are
   decoded with two interleaved FSE states, alternating symbols,
   until the bitstream is exhausted, then the two states emit
   their final symbols. *)
let huffman_parse_fse_weights data offset =
  let stream_size = Char.code data.[offset] in
  if stream_size = 0 || offset + 1 + stream_size > String.length data then
    Error err_src_size
  else
    match
      fse_parse_counts
        ~max_accuracy_log:fse_huffman_weights_max_accuracy_log
        ~max_symbol:(huffman_max_table_log + 1)
        data (offset + 1)
    with
    | Error e -> Error e
    | Ok counts -> (
        match fse_build_decode_table counts.fc_accuracy_log counts.fc_counts with
        | Error e -> Error e
        | Ok table -> (
            let bitstream_start = offset + 1 + counts.fc_header_bytes in
            let bitstream_len = stream_size - counts.fc_header_bytes in
            if bitstream_len < 1 then Error err_src_size
            else
              match
                reverse_reader (String.sub data bitstream_start bitstream_len)
              with
              | Error e -> Error e
              | Ok rr -> (
                  match fse_init_state table rr with
                  | Error e -> Error e
                  | Ok state1 -> (
                      match fse_init_state table rr with
                      | Error e -> Error e
                      | Ok state2 ->
                          let weights = ref [] in
                          let error = ref None in
                          while
                            !error = None && reverse_remaining rr > 0
                            && List.length !weights < huffman_max_symbol - 1
                          do
                            (match fse_decode_symbol table state1 rr with
                             | Ok w -> weights := w :: !weights
                             | Error e -> error := Some e);
                            if !error = None && reverse_remaining rr > 0 then
                              match fse_decode_symbol table state2 rr with
                              | Ok w -> weights := w :: !weights
                              | Error e -> error := Some e
                          done;
                          match !error with
                          | Some e -> Error e
                          | None ->
                              (* final symbols from both states *)
                              weights := fse_peek_symbol table state1 :: !weights;
                              weights := fse_peek_symbol table state2 :: !weights;
                              let encoded =
                                Array.of_list (List.rev !weights)
                              in
                              (* the two final symbols were appended in
                                 state order; drop the overshoot if the
                                 stream ended exactly on a pair *)
                              huffman_weights_of_encoded encoded
                                (1 + stream_size)))))

let huffman_parse_weights data offset =
  if offset >= String.length data then Error err_src_size
  else if Char.code data.[offset] >= 128 then
    huffman_parse_direct_weights data offset
  else huffman_parse_fse_weights data offset

(* Weight header writing: direct form when the encoded weights fit
   in 128 nibbles and that is not larger than the FSE form the
   caller supplies; here direct only, with the FSE form built by
   huffman_write_fse_weights below. *)
let huffman_write_direct_weights encoded =
  let num = Array.length encoded in
  if num < 1 || num > 128 then Error err_parameter
  else if Array.exists (fun w -> w < 0 || w > 15) encoded then
    Error err_corruption
  else
    let buf = Buffer.create (1 + ((num + 1) / 2)) in
    Buffer.add_char buf (Char.chr (num + 127));
    for i = 0 to (num + 1) / 2 - 1 do
      let hi = encoded.(2 * i) in
      let lo = if 2 * i + 1 < num then encoded.(2 * i + 1) else 0 in
      Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo))
    done;
    Ok (Buffer.contents buf)

(* FSE weight stream: two interleaved states over even/odd weight
   positions, mirroring the decoder. Each subsequence is encoded
   with the single-state FSE encoder but sharing one reverse
   bitstream is not possible through that API, so the weights are
   split and the two state machines are driven directly here. *)
let huffman_write_fse_weights encoded =
  let max_weight = Array.fold_left max 0 encoded in
  let frequencies = Array.make (max_weight + 1) 0 in
  Array.iter (fun w -> frequencies.(w) <- frequencies.(w) + 1) encoded;
  let accuracy_log =
    let rec go log =
      if (1 lsl log) >= Array.length encoded || log >= 6 then log
      else go (log + 1)
    in
    max fse_min_accuracy_log (go fse_min_accuracy_log)
  in
  match fse_normalize_counts accuracy_log frequencies with
  | Error e -> Error e
  | Ok counts -> (
      match fse_write_counts accuracy_log counts with
      | Error e -> Error e
      | Ok header -> (
          match fse_build_decode_table accuracy_log counts with
          | Error e -> Error e
          | Ok table ->
              (* encode even and odd subsequences into one reverse
                 stream: decoder reads state1, state2, then pairs;
                 encoder writes in exact reverse *)
              let symbols = Array.to_list encoded in
              let cells_by_symbol =
                let acc = Array.make (Array.length counts) [] in
                Array.iteri
                  (fun index entry ->
                    acc.(entry.fde_symbol) <-
                      (index, entry) :: acc.(entry.fde_symbol))
                  table.fdt_entries;
                acc
              in
              let step follow symbol =
                match
                  List.find_opt
                    (fun (_, entry) ->
                      follow >= entry.fde_base
                      && follow < entry.fde_base + (1 lsl entry.fde_nb_bits))
                    cells_by_symbol.(symbol)
                with
                | Some (index, entry) ->
                    Some (index, follow - entry.fde_base, entry.fde_nb_bits)
                | None -> None
              in
              (* split into the two decoder subsequences; the last
                 symbol of each is emitted from state peek, so the
                 encoder initializes each state from it *)
              let even, odd =
                List.fold_left
                  (fun (e, o) (i, s) ->
                    if i mod 2 = 0 then (s :: e, o) else (e, s :: o))
                  ([], [])
                  (List.mapi (fun i s -> (i, s)) symbols)
              in
              let even = List.rev even and odd = List.rev odd in
              let encode_subsequence subsequence =
                (* returns (initial_state, transition fields in
                   decoder order) *)
                match List.rev subsequence with
                | [] -> None
                | last :: rest_rev ->
                    let follow = ref 0 in
                    let fields = ref [] in
                    let ok = ref true in
                    let first = ref true in
                    List.iter
                      (fun symbol ->
                        if !ok then
                          match step !follow symbol with
                          | Some (index, bits, nb) ->
                              if not !first then
                                fields := (bits, nb) :: !fields;
                              first := false;
                              follow := index
                          | None -> ok := false)
                      (last :: rest_rev);
                    if !ok then Some (!follow, !fields) else None
              in
              match (encode_subsequence even, encode_subsequence odd) with
              | Some (state1, fields1), Some (state2, fields2) ->
                  let rw = reverse_writer () in
                  (* decoder order: state1, state2, then alternating
                     transitions (even symbol transition, odd, ...).
                     Encoder writes the reverse of that order. *)
                  let rec interleave a b =
                    match (a, b) with
                    | [], rest -> rest
                    | rest, [] -> rest
                    | x :: xs, y :: ys -> x :: y :: interleave xs ys
                  in
                  let decoder_fields =
                    (state1, accuracy_log) :: (state2, accuracy_log)
                    :: interleave fields1 fields2
                  in
                  List.iter
                    (fun (value, nb) -> reverse_write rw value nb)
                    (List.rev decoder_fields);
                  let stream = header ^ reverse_flush rw in
                  if String.length stream >= 128 then Error err_parameter
                  else
                    Ok (String.make 1 (Char.chr (String.length stream)) ^ stream)
              | _ -> Error err_corruption))

(* ================= Huffman code table =============================
   Codes are assigned by increasing weight (longest codes first),
   symbol order within a weight, occupying consecutive decode
   table slots; a symbol of weight w occupies 2^(w-1) slots of the
   2^table_log table and its code is the slot start shifted right
   by w-1. *)

type huffman_code = { hc_symbol : int; hc_code : int; hc_nb_bits : int }

type huffman_table = {
  ht_table_log : int;
  ht_codes : huffman_code option array; (* per symbol *)
  ht_decode : (int * int) array; (* slot -> (symbol, nb_bits) *)
  ht_num_symbols : int;
}

let huffman_build_table weights =
  let num_symbols = Array.length weights.hw_weights in
  let table_log = weights.hw_table_log in
  let size = 1 lsl table_log in
  let decode = Array.make size (-1, 0) in
  let codes = Array.make num_symbols None in
  let slot = ref 0 in
  let error = ref None in
  for w = 1 to table_log do
    Array.iteri
      (fun symbol weight ->
        if weight = w && !error = None then begin
          let nb_bits = table_log + 1 - w in
          let span = 1 lsl (w - 1) in
          if !slot + span > size then error := Some err_corruption
          else begin
            codes.(symbol) <-
              Some
                {
                  hc_symbol = symbol;
                  hc_code = !slot lsr (w - 1);
                  hc_nb_bits = nb_bits;
                };
            for i = 0 to span - 1 do
              decode.(!slot + i) <- (symbol, nb_bits)
            done;
            slot := !slot + span
          end
        end)
      weights.hw_weights
  done;
  match !error with
  | Some e -> Error e
  | None ->
      if !slot <> size then Error err_corruption
      else
        Ok
          {
            ht_table_log = table_log;
            ht_codes = codes;
            ht_decode = decode;
            ht_num_symbols = num_symbols;
          }

(* Length-limited Huffman code lengths from frequencies via
   package-merge, then weights = table_log + 1 - nbBits with
   table_log = max nbBits. A single present symbol gets nbBits 1
   (weight = table_log, implied-last arithmetic still closes
   because the encoded weights exclude the final symbol). *)
let huffman_weights_from_frequencies ~max_table_log frequencies =
  let present =
    Array.fold_left
      (fun acc f -> if f > 0 then acc + 1 else acc)
      0 frequencies
  in
  if present = 0 then Error err_corruption
  else if present = 1 then
    let weights =
      Array.map (fun f -> if f > 0 then 1 else 0) frequencies
    in
    Ok { hw_weights = weights; hw_table_log = 1;
         hw_num_symbols = Array.length frequencies; hw_header_bytes = 0 }
  else begin
    (* package-merge: items are (weight, symbol list) *)
    let leaves =
      Array.to_list frequencies
      |> List.mapi (fun s f -> (s, f))
      |> List.filter (fun (_, f) -> f > 0)
      |> List.sort (fun (_, a) (_, b) -> compare a b)
      |> List.map (fun (s, f) -> (f, [ s ]))
    in
    let rec packages level items =
      if level = 0 then items
      else
        let rec pair = function
          | (w1, s1) :: (w2, s2) :: rest ->
              (w1 + w2, s1 @ s2) :: pair rest
          | _ -> []
        in
        let merged =
          List.sort
            (fun (a, _) (b, _) -> compare a b)
            (leaves @ pair items)
        in
        packages (level - 1) merged
    in
    let final = packages max_table_log leaves in
    let needed = (2 * present) - 2 in
    let chosen = List.filteri (fun i _ -> i < needed) final in
    let nb_bits = Array.make (Array.length frequencies) 0 in
    List.iter
      (fun (_, symbols) ->
        List.iter (fun s -> nb_bits.(s) <- nb_bits.(s) + 1) symbols)
      chosen;
    let table_log = Array.fold_left max 0 nb_bits in
    if table_log = 0 || table_log > max_table_log then Error err_corruption
    else
      let weights =
        Array.map
          (fun nb -> if nb = 0 then 0 else table_log + 1 - nb)
          nb_bits
      in
      Ok
        {
          hw_weights = weights;
          hw_table_log = table_log;
          hw_num_symbols = Array.length frequencies;
          hw_header_bytes = 0;
        }
  end

(* ================= Huffman streams ================================ *)

let huffman_decode_1x1 table data count =
  match reverse_reader data with
  | Error e -> Error e
  | Ok rr ->
      let out = Bytes.make count '\x00' in
      let error = ref None in
      let i = ref 0 in
      while !error = None && !i < count do
        if reverse_remaining rr = 0 then error := Some err_src_size
        else begin
          let peek = reverse_peek rr table.ht_table_log in
          let symbol, nb_bits = table.ht_decode.(peek) in
          if symbol < 0 then error := Some err_corruption
          else
            match reverse_read rr nb_bits with
            | Ok _ ->
                Bytes.set out !i (Char.chr symbol);
                incr i
            | Error e -> error := Some e
        end
      done;
      match !error with
      | Some e -> Error e
      | None ->
          if reverse_remaining rr <> 0 then Error err_corruption
          else Ok (Bytes.to_string out)

let huffman_encode_1x1 table data =
  let rw = reverse_writer () in
  let error = ref None in
  for i = String.length data - 1 downto 0 do
    if !error = None then
      match table.ht_codes.(Char.code data.[i]) with
      | Some code -> reverse_write rw code.hc_code code.hc_nb_bits
      | None -> error := Some err_corruption
  done;
  match !error with Some e -> Error e | None -> Ok (reverse_flush rw)

(* 4X1: 6-byte jump table (three little-endian u16 stream sizes;
   the fourth stream takes the remainder), four independent
   reverse streams each decoding a quarter of the output, segment
   size rounded up, last segment taking the remainder. *)
let huffman_decode_4x1 table data count =
  if String.length data < 6 then Error err_src_size
  else
    let sizes =
      [
        Int64.to_int (le_int data 0 2);
        Int64.to_int (le_int data 2 2);
        Int64.to_int (le_int data 4 2);
      ]
    in
    let fourth =
      String.length data - 6 - List.fold_left ( + ) 0 sizes
    in
    if fourth < 0 then Error err_src_size
    else
      let sizes = sizes @ [ fourth ] in
      let segment = (count + 3) / 4 in
      let counts =
        [ segment; segment; segment; count - (3 * segment) ]
      in
      if List.exists (fun c -> c < 0) counts then Error err_corruption
      else
        let rec go offset sizes counts acc =
          match (sizes, counts) with
          | [], [] -> Ok (String.concat "" (List.rev acc))
          | size :: sizes', cnt :: counts' -> (
              match
                huffman_decode_1x1 table (String.sub data offset size) cnt
              with
              | Ok part -> go (offset + size) sizes' counts' (part :: acc)
              | Error e -> Error e)
          | _ -> Error err_corruption
        in
        go 6 sizes counts []

let huffman_encode_4x1 table data =
  let count = String.length data in
  if count < 4 then Error err_parameter
  else
  let segment = (count + 3) / 4 in
  let parts =
    [
      String.sub data 0 segment;
      String.sub data segment segment;
      String.sub data (2 * segment) segment;
      String.sub data (3 * segment) (count - (3 * segment));
    ]
  in
  let rec encode_all = function
    | [] -> Ok []
    | part :: rest -> (
        match huffman_encode_1x1 table part with
        | Ok encoded -> (
            match encode_all rest with
            | Ok others -> Ok (encoded :: others)
            | Error e -> Error e)
        | Error e -> Error e)
  in
  match encode_all parts with
  | Error e -> Error e
  | Ok streams ->
      if List.exists (fun s -> String.length s > 0xffff) (List.filteri (fun i _ -> i < 3) streams)
      then Error err_parameter
      else
        let jump =
          String.concat ""
            (List.map
               (fun s -> le_bytes (Int64.of_int (String.length s)) 2)
               (List.filteri (fun i _ -> i < 3) streams))
        in
        Ok (jump ^ String.concat "" streams)

(* ================= literals section ===============================
   RFC 8878 section 3.1.1.3.1: first byte holds literals block
   type (2 bits), size format (2 bits) and the low bits of the
   regenerated size; compressed/treeless forms also carry the
   compressed size. Regenerated size is at most the block maximum. *)

type literals_type =
  | Literals_raw
  | Literals_rle
  | Literals_compressed
  | Literals_treeless

type literals_header = {
  lh_type : literals_type;
  lh_regenerated_size : int;
  lh_compressed_size : int; (* section bytes after the header *)
  lh_header_bytes : int;
}

let literals_parse_header data offset =
  if offset >= String.length data then Error err_src_size
  else
    let byte0 = Char.code data.[offset] in
    let block_type =
      match byte0 land 3 with
      | 0 -> Literals_raw
      | 1 -> Literals_rle
      | 2 -> Literals_compressed
      | _ -> Literals_treeless
    in
    let size_format = (byte0 lsr 2) land 3 in
    let need n =
      if offset + n > String.length data then Error err_src_size else Ok ()
    in
    match (block_type, size_format) with
    | (Literals_raw | Literals_rle), 0 | (Literals_raw | Literals_rle), 2 ->
        (* 1-byte header, regenerated = byte >> 3 *)
        Ok
          {
            lh_type = block_type;
            lh_regenerated_size = byte0 lsr 3;
            lh_compressed_size =
              (if block_type = Literals_rle then 1 else byte0 lsr 3);
            lh_header_bytes = 1;
          }
    | (Literals_raw | Literals_rle), 1 -> (
        match need 2 with
        | Error e -> Error e
        | Ok () ->
            let regen =
              (byte0 lsr 4) lor (Char.code data.[offset + 1] lsl 4)
            in
            Ok
              {
                lh_type = block_type;
                lh_regenerated_size = regen;
                lh_compressed_size =
                  (if block_type = Literals_rle then 1 else regen);
                lh_header_bytes = 2;
              })
    | (Literals_raw | Literals_rle), _ -> (
        match need 3 with
        | Error e -> Error e
        | Ok () ->
            let regen =
              (byte0 lsr 4)
              lor (Char.code data.[offset + 1] lsl 4)
              lor (Char.code data.[offset + 2] lsl 12)
            in
            Ok
              {
                lh_type = block_type;
                lh_regenerated_size = regen;
                lh_compressed_size =
                  (if block_type = Literals_rle then 1 else regen);
                lh_header_bytes = 3;
              })
    | (Literals_compressed | Literals_treeless), 0
    | (Literals_compressed | Literals_treeless), 2 -> (
        (* 3-byte header, 10-bit sizes, single Huffman stream *)
        match need 3 with
        | Error e -> Error e
        | Ok () ->
            let regen =
              (byte0 lsr 4) lor ((Char.code data.[offset + 1] land 0x3f) lsl 4)
            in
            let comp =
              (Char.code data.[offset + 1] lsr 6)
              lor (Char.code data.[offset + 2] lsl 2)
            in
            Ok
              {
                lh_type = block_type;
                lh_regenerated_size = regen;
                lh_compressed_size = comp;
                lh_header_bytes = 3;
              })
    | (Literals_compressed | Literals_treeless), 1 -> (
        match need 4 with
        | Error e -> Error e
        | Ok () ->
            let regen =
              (byte0 lsr 4)
              lor (Char.code data.[offset + 1] lsl 4)
              lor ((Char.code data.[offset + 2] land 0x03) lsl 12)
            in
            let comp =
              (Char.code data.[offset + 2] lsr 2)
              lor (Char.code data.[offset + 3] lsl 6)
            in
            Ok
              {
                lh_type = block_type;
                lh_regenerated_size = regen;
                lh_compressed_size = comp;
                lh_header_bytes = 4;
              })
    | (Literals_compressed | Literals_treeless), _ -> (
        match need 5 with
        | Error e -> Error e
        | Ok () ->
            let regen =
              (byte0 lsr 4)
              lor (Char.code data.[offset + 1] lsl 4)
              lor ((Char.code data.[offset + 2] land 0x3f) lsl 12)
            in
            let comp =
              (Char.code data.[offset + 2] lsr 6)
              lor (Char.code data.[offset + 3] lsl 2)
              lor (Char.code data.[offset + 4] lsl 10)
            in
            Ok
              {
                lh_type = block_type;
                lh_regenerated_size = regen;
                lh_compressed_size = comp;
                lh_header_bytes = 5;
              })

(* Whether the Huffman payload is 4 streams: size format 0/2 with
   compressed form is single-stream; formats 1 and 3 are 4-stream.
   For treeless the same rule applies to the stream layout. *)
let literals_stream_count data offset =
  let byte0 = Char.code data.[offset] in
  match (byte0 lsr 2) land 3 with 1 | 3 -> 4 | _ -> 1

(* Decode a literals section. [previous_table] serves treeless
   sections and is also the dictionary Huffman table for the first
   block; the returned table is the one to carry forward. *)
let literals_decode ?previous_table data offset =
  match literals_parse_header data offset with
  | Error e -> Error e
  | Ok header ->
      let payload_start = offset + header.lh_header_bytes in
      if payload_start + header.lh_compressed_size > String.length data then
        Error err_src_size
      else
        let payload =
          String.sub data payload_start header.lh_compressed_size
        in
        let total = header.lh_header_bytes + header.lh_compressed_size in
        (match header.lh_type with
         | Literals_raw -> Ok (payload, previous_table, total)
         | Literals_rle ->
             if header.lh_compressed_size <> 1 then Error err_corruption
             else
               Ok
                 ( String.make header.lh_regenerated_size payload.[0],
                   previous_table,
                   total )
         | Literals_compressed -> (
             match huffman_parse_weights payload 0 with
             | Error e -> Error e
             | Ok weights -> (
                 match huffman_build_table weights with
                 | Error e -> Error e
                 | Ok table ->
                     let stream =
                       String.sub payload weights.hw_header_bytes
                         (String.length payload - weights.hw_header_bytes)
                     in
                     let decoded =
                       if literals_stream_count data offset = 4 then
                         huffman_decode_4x1 table stream
                           header.lh_regenerated_size
                       else
                         huffman_decode_1x1 table stream
                           header.lh_regenerated_size
                     in
                     (match decoded with
                      | Ok literals -> Ok (literals, Some table, total)
                      | Error e -> Error e)))
         | Literals_treeless -> (
             match previous_table with
             | None -> Error err_corruption
             | Some table ->
                 let decoded =
                   if literals_stream_count data offset = 4 then
                     huffman_decode_4x1 table payload
                       header.lh_regenerated_size
                   else
                     huffman_decode_1x1 table payload
                       header.lh_regenerated_size
                 in
                 (match decoded with
                  | Ok literals -> Ok (literals, previous_table, total)
                  | Error e -> Error e)))

(* ================= sequences section ==============================
   RFC 8878 section 3.1.1.3.2: number of sequences (1-3 bytes),
   symbol compression modes byte (literal-length, offset and
   match-length modes, 2 bits each, low 2 bits reserved and must
   be zero), then FSE table descriptions or RLE bytes for the
   tables in literal-length, offset, match-length order. Modes:
   0 predefined, 1 RLE, 2 FSE-described, 3 repeat previous table. *)

type symbol_mode =
  | Mode_predefined
  | Mode_rle
  | Mode_fse
  | Mode_repeat

let symbol_mode_of_int = function
  | 0 -> Mode_predefined
  | 1 -> Mode_rle
  | 2 -> Mode_fse
  | _ -> Mode_repeat

type sequences_header = {
  sh_num_sequences : int;
  sh_ll_mode : symbol_mode;
  sh_of_mode : symbol_mode;
  sh_ml_mode : symbol_mode;
  sh_header_bytes : int; (* count + modes byte, before tables *)
}

let sequences_parse_header data offset =
  if offset >= String.length data then Error err_src_size
  else
    let byte0 = Char.code data.[offset] in
    let count_and_len =
      if byte0 = 0 then Ok (0, 1)
      else if byte0 < 128 then Ok (byte0, 1)
      else if byte0 < 255 then
        if offset + 2 > String.length data then Error err_src_size
        else
          (* RFC 8878 3.1.1.3.2.1.1: the 2-byte form is
             ((byte0 - 0x80) lsl 8) + byte1 with NO additive
             bias; it covers counts below the 0x7F00 partition
             (canonically 128..0x7EFF, byte0 in 0x80..0xFE).
             The 0x7F00 bias belongs only to the 3-byte form. *)
          Ok
            ( ((byte0 - 0x80) lsl 8) + Char.code data.[offset + 1],
              2 )
      else if offset + 3 > String.length data then Error err_src_size
      else
        (* 3-byte form: 0xFF, then the little-endian 16-bit
           value (count - 0x7F00); partition point 0x7F00 =
           32512, maximum 0x7F00 + 0xFFFF = 0x17EFF. *)
        Ok
          ( Char.code data.[offset + 1]
            + (Char.code data.[offset + 2] lsl 8) + 0x7f00,
            3 )
    in
    match count_and_len with
    | Error e -> Error e
    | Ok (0, len) ->
        (* zero sequences: no modes byte follows *)
        Ok
          {
            sh_num_sequences = 0;
            sh_ll_mode = Mode_predefined;
            sh_of_mode = Mode_predefined;
            sh_ml_mode = Mode_predefined;
            sh_header_bytes = len;
          }
    | Ok (count, len) ->
        if offset + len >= String.length data then Error err_src_size
        else
          let modes = Char.code data.[offset + len] in
          if modes land 3 <> 0 then Error err_corruption
          else
            Ok
              {
                sh_num_sequences = count;
                sh_ll_mode = symbol_mode_of_int (modes lsr 6);
                sh_of_mode = symbol_mode_of_int ((modes lsr 4) land 3);
                sh_ml_mode = symbol_mode_of_int ((modes lsr 2) land 3);
                sh_header_bytes = len + 1;
              }

(* Canonical encoder inverse of the count field (libzstd
   ZSTD_seqStore... header write): 0..127 one byte (0 is the
   no-sequences form, no modes byte follows), 128..0x7EFF two
   bytes ((count lsr 8) + 0x80, count land 0xFF),
   0x7F00..0x17EFF three bytes (0xFF, LE16 (count - 0x7F00)).
   Counts above 0x17EFF cannot be represented in one block's
   sequences header. *)
let sequences_count_partition = 0x7f00
let sequences_count_max = 0x7f00 + 0xffff

let sequences_encode_count count =
  if count < 0 || count > sequences_count_max then
    Error err_parameter
  else if count < 128 then Ok (String.make 1 (Char.chr count))
  else if count < sequences_count_partition then
    Ok
      (String.init 2 (fun i ->
           Char.chr
             (if i = 0 then (count lsr 8) + 0x80
              else count land 0xff)))
  else
    let biased = count - sequences_count_partition in
    Ok
      (String.init 3 (fun i ->
           Char.chr
             (match i with
              | 0 -> 0xff
              | 1 -> biased land 0xff
              | _ -> (biased lsr 8) land 0xff)))

(* Partition boundary table, decoder side: (first byte range,
   header bytes, count formula, canonical count range). *)
let sequences_count_partitions =
  [ ("0x00", 1, "0 (no modes byte)", (0, 0));
    ("0x01..0x7F", 1, "byte0", (1, 127));
    ( "0x80..0xFE", 2, "((byte0 - 0x80) lsl 8) + byte1",
      (128, 0x7eff) );
    ( "0xFF", 3, "byte1 + (byte2 lsl 8) + 0x7F00",
      (0x7f00, 0x17eff) ) ]

(* Literal-length codes 0..35: base value and extra bits. *)
let ll_base =
  [|
    0; 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 18; 20; 22;
    24; 28; 32; 40; 48; 64; 128; 256; 512; 1024; 2048; 4096; 8192; 16384;
    32768; 65536;
  |]

let ll_extra_bits =
  [|
    0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 3;
    3; 4; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16;
  |]

let ll_max_code = 35
let ml_max_code = 52
let of_max_code = 31

let ll_value code extra =
  if code < 0 || code > ll_max_code then Error err_corruption
  else Ok (ll_base.(code) + extra)

let ll_code_of_length length =
  let rec go code =
    if code = ll_max_code then code
    else if length < ll_base.(code + 1) then code
    else go (code + 1)
  in
  if length < 0 then Error err_parameter
  else
    let code = go 0 in
    Ok (code, length - ll_base.(code), ll_extra_bits.(code))

(* Predefined distributions (RFC 8878 section 4.2.1, the tables
   libzstd names LL_defaultNorm / ML_defaultNorm / OF_defaultNorm
   with their default norm logs). A predefined table is used when
   the sequences header selects Mode_predefined for that symbol
   kind; it consumes no bytes in the block. Counts are normalized
   counts in the FSE sense: -1 is a low-probability symbol taking
   one cell at the high end of the table, and the cell total is
   exactly 1 lsl accuracy_log. *)
let ll_predefined_accuracy_log = 6

let ll_predefined_counts =
  [|
    4; 3; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 1; 1; 1; 2; 2; 2; 2; 2; 2; 2;
    2; 2; 3; 2; 1; 1; 1; 1; 1; -1; -1; -1; -1;
  |]

let ll_predefined_table () =
  fse_build_decode_table ll_predefined_accuracy_log ll_predefined_counts

(* Match-length predefined distribution, accuracy log 6, codes
   0..52: the short-match codes carry the mass (code 1, the
   minimum match, is the single most probable), codes 9..45 take
   one cell each, and the longest-match codes 46..52 are the
   low-probability -1 tail. *)
let ml_predefined_accuracy_log = 6

let ml_predefined_counts =
  [|
    1; 4; 3; 2; 2; 2; 2; 2; 2; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
    1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
    -1; -1; -1; -1; -1; -1; -1;
  |]

let ml_predefined_table () =
  fse_build_decode_table ml_predefined_accuracy_log ml_predefined_counts

(* Offset predefined distribution, accuracy log 5, codes 0..11:
   the repeat-offset codes 0..2 and the small literal offsets
   3..5 take one cell each, code 6 is the mode, and codes 7..11
   take four cells each. Offset codes above 11 have no cell in
   the predefined table, so a block whose sequences need them
   must carry an FSE-described, RLE, repeat, or dictionary offset
   table instead (the encoder's mode choice, not a decode error:
   Mode_predefined simply never yields a code above 11). *)
let of_predefined_accuracy_log = 5

let of_predefined_counts = [| 1; 1; 1; 1; 1; 1; 6; 4; 4; 4; 4; 4 |]

let of_predefined_table () =
  fse_build_decode_table of_predefined_accuracy_log of_predefined_counts

(* One sequence table as resolved from its mode. *)
type sequence_table =
  | Seq_table_fse of fse_decode_table
  | Seq_table_rle of int (* the single repeated code *)

type sequences_tables = {
  st_ll : sequence_table;
  st_of : sequence_table;
  st_ml : sequence_table;
  st_tables_bytes : int;
}

let sequences_parse_tables ?previous_ll ?previous_of ?previous_ml header data
    offset =
  let pos = ref (offset + header.sh_header_bytes) in
  let resolve mode previous predefined max_accuracy_log max_symbol =
    match mode with
    | Mode_rle ->
        if !pos >= String.length data then Error err_src_size
        else begin
          let code = Char.code data.[!pos] in
          incr pos;
          if code > max_symbol then Error err_corruption
          else Ok (Seq_table_rle code)
        end
    | Mode_fse -> (
        match
          fse_parse_counts ~max_accuracy_log ~max_symbol data !pos
        with
        | Error e -> Error e
        | Ok counts -> (
            pos := !pos + counts.fc_header_bytes;
            match
              fse_build_decode_table counts.fc_accuracy_log counts.fc_counts
            with
            | Ok table -> Ok (Seq_table_fse table)
            | Error e -> Error e))
    | Mode_repeat -> (
        match previous with
        | Some table -> Ok table
        | None -> Error err_corruption)
    | Mode_predefined -> (
        (* Predefined tables consume no bytes in the block. *)
        match predefined () with
        | Ok table -> Ok (Seq_table_fse table)
        | Error e -> Error e)
  in
  let ll_result =
    resolve header.sh_ll_mode previous_ll ll_predefined_table
      fse_max_accuracy_log ll_max_code
  in
  match ll_result with
  | Error e -> Error e
  | Ok st_ll -> (
      match
        resolve header.sh_of_mode previous_of of_predefined_table
          fse_offset_max_accuracy_log of_max_code
      with
      | Error e -> Error e
      | Ok st_of -> (
          match
            resolve header.sh_ml_mode previous_ml ml_predefined_table
              fse_max_accuracy_log ml_max_code
          with
          | Error e -> Error e
          | Ok st_ml ->
              Ok
                {
                  st_ll;
                  st_of;
                  st_ml;
                  st_tables_bytes = !pos - (offset + header.sh_header_bytes);
                }))

(* Offset semantics: offset value = (1 << code) + extra bits read
   with [code] bits. Values 1..3 are repeat-offset codes whose
   meaning depends on whether the literal length is zero; values
   >= 4 are literal offsets minus 3. Repeat offsets start at
   1, 4, 8 for a frame without a dictionary. *)
type repeat_offsets = { mutable rep1 : int; mutable rep2 : int; mutable rep3 : int }

let repeat_offsets_init = { rep1 = 1; rep2 = 4; rep3 = 8 }

let offset_value code extra = (1 lsl code) + extra

let resolve_offset reps ~literal_length value =
  if value < 1 then Error err_corruption
  else if value > 3 then begin
    let offset = value - 3 in
    reps.rep3 <- reps.rep2;
    reps.rep2 <- reps.rep1;
    reps.rep1 <- offset;
    Ok offset
  end
  else if literal_length = 0 then
    (* value 1 -> rep2, 2 -> rep3, 3 -> rep1 - 1 *)
    let offset =
      match value with
      | 1 -> reps.rep2
      | 2 -> reps.rep3
      | _ -> reps.rep1 - 1
    in
    if offset < 1 then Error err_corruption
    else begin
      if value <> 3 then begin
        if value = 2 then reps.rep3 <- reps.rep2;
        reps.rep2 <- reps.rep1
      end
      else begin
        reps.rep3 <- reps.rep2;
        reps.rep2 <- reps.rep1
      end;
      reps.rep1 <- offset;
      Ok offset
    end
  else
    (* value 1 -> rep1 (no rotation), 2 -> rep2, 3 -> rep3 *)
    let offset =
      match value with 1 -> reps.rep1 | 2 -> reps.rep2 | _ -> reps.rep3
    in
    if value > 1 then begin
      if value = 3 then reps.rep3 <- reps.rep2;
      reps.rep2 <- reps.rep1;
      reps.rep1 <- offset
    end;
    Ok offset

(* Sequence execution: copy [literal_length] literals, then copy
   [match_length] bytes from [offset] back in the combined
   dictionary-prefix + output window, byte by byte so overlapping
   matches repeat. The offset must not reach before the start of
   the prefix. *)
type sequence = {
  seq_literal_length : int;
  seq_match_length : int;
  seq_offset_value : int;
}

let execute_sequences ~prefix ~literals ~reps sequences =
  let out = Buffer.create 1024 in
  Buffer.add_string out prefix;
  let prefix_len = String.length prefix in
  let literal_pos = ref 0 in
  let error = ref None in
  List.iter
    (fun seq ->
      if !error = None then begin
        if !literal_pos + seq.seq_literal_length > String.length literals
        then error := Some err_corruption
        else begin
          Buffer.add_substring out literals !literal_pos
            seq.seq_literal_length;
          literal_pos := !literal_pos + seq.seq_literal_length;
          match
            resolve_offset reps ~literal_length:seq.seq_literal_length
              seq.seq_offset_value
          with
          | Error e -> error := Some e
          | Ok offset ->
              if offset > Buffer.length out then
                error := Some err_corruption
              else
                for _ = 1 to seq.seq_match_length do
                  let index = Buffer.length out - offset in
                  Buffer.add_char out (Buffer.nth out index)
                done
        end
      end)
    sequences;
  match !error with
  | Some e -> Error e
  | None ->
      (* trailing literals after the last sequence *)
      let remaining = String.length literals - !literal_pos in
      Buffer.add_substring out literals !literal_pos remaining;
      Ok
        (String.sub (Buffer.contents out) prefix_len
           (Buffer.length out - prefix_len))

(* ================= dictionary format ==============================
   RFC 8878 section 5: magic 0xEC30A437, dictionary ID (4 bytes
   LE), entropy tables in the order Huffman tree description,
   offset FSE table, match-length FSE table, literal-length FSE
   table, then three repeat offsets (4 bytes LE each), then the
   dictionary content that seeds the window. A dictionary without
   the magic is raw content: ID 0, no entropy tables, default
   repeat offsets. *)

let dictionary_magic = 0xEC30A437L

type dictionary = {
  dict_id : int64;
  dict_huffman : huffman_table option;
  dict_offset_table : fse_decode_table option;
  dict_match_length_table : fse_decode_table option;
  dict_literal_length_table : fse_decode_table option;
  dict_repeat_offsets : repeat_offsets;
  dict_content : string;
  dict_has_entropy : bool;
}

let dictionary_parse data =
  if String.length data >= 4 && le_int data 0 4 = dictionary_magic then
    if String.length data < 8 then Error err_dict_corrupted
    else
      let dict_id = le_int data 4 4 in
      let pos = ref 8 in
      let parse_fse max_accuracy_log max_symbol =
        match fse_parse_counts ~max_accuracy_log ~max_symbol data !pos with
        | Error _ -> Error err_dict_corrupted
        | Ok counts -> (
            pos := !pos + counts.fc_header_bytes;
            match
              fse_build_decode_table counts.fc_accuracy_log counts.fc_counts
            with
            | Ok table -> Ok table
            | Error _ -> Error err_dict_corrupted)
      in
      match huffman_parse_weights data !pos with
      | Error _ -> Error err_dict_corrupted
      | Ok weights -> (
          pos := !pos + weights.hw_header_bytes;
          match huffman_build_table weights with
          | Error _ -> Error err_dict_corrupted
          | Ok huffman -> (
              match parse_fse fse_offset_max_accuracy_log of_max_code with
              | Error e -> Error e
              | Ok offset_table -> (
                  match parse_fse fse_max_accuracy_log ml_max_code with
                  | Error e -> Error e
                  | Ok ml_table -> (
                      match parse_fse fse_max_accuracy_log ll_max_code with
                      | Error e -> Error e
                      | Ok ll_table ->
                          if !pos + 12 > String.length data then
                            Error err_dict_corrupted
                          else
                            let rep1 =
                              Int64.to_int (le_int data !pos 4)
                            in
                            let rep2 =
                              Int64.to_int (le_int data (!pos + 4) 4)
                            in
                            let rep3 =
                              Int64.to_int (le_int data (!pos + 8) 4)
                            in
                            let content =
                              String.sub data (!pos + 12)
                                (String.length data - !pos - 12)
                            in
                            if
                              rep1 < 1 || rep2 < 1 || rep3 < 1
                              || rep1 > String.length content
                              || rep2 > String.length content
                              || rep3 > String.length content
                            then Error err_dict_corrupted
                            else
                              Ok
                                {
                                  dict_id;
                                  dict_huffman = Some huffman;
                                  dict_offset_table = Some offset_table;
                                  dict_match_length_table = Some ml_table;
                                  dict_literal_length_table = Some ll_table;
                                  dict_repeat_offsets =
                                    { rep1; rep2; rep3 };
                                  dict_content = content;
                                  dict_has_entropy = true;
                                }))))
  else if data = "" then Error err_dict_corrupted
  else
    Ok
      {
        dict_id = 0L;
        dict_huffman = None;
        dict_offset_table = None;
        dict_match_length_table = None;
        dict_literal_length_table = None;
        dict_repeat_offsets = repeat_offsets_init;
        dict_content = data;
        dict_has_entropy = false;
      }

(* A frame naming a dictionary ID can only be decoded with a
   dictionary carrying that ID; a frame naming none accepts any
   dictionary (its content still seeds the window) or none. *)
let dictionary_satisfies_frame dict frame_dictionary_id =
  if frame_dictionary_id = 0L then true
  else
    match dict with
    | Some d -> d.dict_id = frame_dictionary_id
    | None -> false

(* ================= frame / block precision ========================
   Window descriptor: exponent = byte >> 3, mantissa = byte & 7,
   window_log = 10 + exponent, window_base = 1 << window_log,
   window_add = (window_base / 8) * mantissa, window size =
   base + add. Window log ranges 10..31; a decoder rejects frames
   whose window exceeds its configured maximum. *)

let window_log_min = 10
let window_log_max = 31
let block_max_size_cap = 128 * 1024

let window_size_of_descriptor byte =
  let exponent = byte lsr 3 in
  let mantissa = byte land 7 in
  let window_log = window_log_min + exponent in
  if window_log > window_log_max then Error err_frame_too_large
  else
    let base = Int64.shift_left 1L window_log in
    let add =
      Int64.mul (Int64.shift_right_logical base 3) (Int64.of_int mantissa)
    in
    Ok (window_log, Int64.add base add)

let window_descriptor_of_log window_log =
  if window_log < window_log_min || window_log > window_log_max then
    Error err_parameter
  else Ok ((window_log - window_log_min) lsl 3)

(* Block maximum size is min(window size, 128 KiB); for
   single-segment frames the window is the frame content size. *)
let block_maximum_size window_size =
  Int64.to_int (min window_size (Int64.of_int block_max_size_cap))

(* Frame content size field widths by FCS flag, and the +256 bias
   of the 2-byte form. With FCS flag 0 the field is present (1
   byte) only for single-segment frames. *)
let fcs_field_size ~fcs_flag ~single_segment =
  match fcs_flag with
  | 0 -> if single_segment then 1 else 0
  | 1 -> 2
  | 2 -> 4
  | _ -> 8

let fcs_value data offset size =
  if size = 0 then None
  else
    let raw = le_int data offset size in
    Some (if size = 2 then Int64.add raw 256L else raw)

let dictionary_id_field_size flag =
  match flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4

(* Skippable frame magics 0x184D2A50..0x184D2A5F. *)
let is_skippable_magic magic =
  Int64.logand magic 0xFFFFFFF0L = 0x184D2A50L

let zstd_magic = 0xFD2FB528L

(* ================= XXH64 content checksum =========================
   The optional 4-byte frame checksum is NOT the low 32 bits
   of XXH64(content, seed 0): RFC 8878 3.1.1 and libzstd
   (ZSTD_writeLE32(op, (U32)(xxh64 >> 11)) on encode, the
   same shift on decode) store bits 11..42 of the hash,
   i.e. (XXH64 lsr 11) land 0xFFFFFFFF, little-endian. The
   shift discards the low bits, whose avalanche is weakest. *)

let xxh64_prime1 = 0x9E3779B185EBCA87L
let xxh64_prime2 = 0xC2B2AE3D27D4EB4FL
let xxh64_prime3 = 0x165667B19E3779F9L
let xxh64_prime4 = 0x85EBCA77C2B2AE63L
let xxh64_prime5 = 0x27D4EB2F165667C5L

let xxh64_round acc input =
  let acc =
    Int64.add acc (Int64.mul input xxh64_prime2)
  in
  let acc =
    Int64.logor (Int64.shift_left acc 31)
      (Int64.shift_right_logical acc 33)
  in
  Int64.mul acc xxh64_prime1

let xxh64_merge acc value =
  let value = xxh64_round 0L value in
  let acc = Int64.logxor acc value in
  Int64.add (Int64.mul acc xxh64_prime1) xxh64_prime4

let xxh64 ?(seed = 0L) data =
  let len = String.length data in
  let pos = ref 0 in
  let acc =
    if len >= 32 then begin
      let v1 = ref (Int64.add seed (Int64.add xxh64_prime1 xxh64_prime2)) in
      let v2 = ref (Int64.add seed xxh64_prime2) in
      let v3 = ref seed in
      let v4 = ref (Int64.sub seed xxh64_prime1) in
      while !pos + 32 <= len do
        v1 := xxh64_round !v1 (le_int data !pos 8);
        v2 := xxh64_round !v2 (le_int data (!pos + 8) 8);
        v3 := xxh64_round !v3 (le_int data (!pos + 16) 8);
        v4 := xxh64_round !v4 (le_int data (!pos + 24) 8);
        pos := !pos + 32
      done;
      let acc =
        Int64.add
          (Int64.add
             (Int64.logor (Int64.shift_left !v1 1)
                (Int64.shift_right_logical !v1 63))
             (Int64.logor (Int64.shift_left !v2 7)
                (Int64.shift_right_logical !v2 57)))
          (Int64.add
             (Int64.logor (Int64.shift_left !v3 12)
                (Int64.shift_right_logical !v3 52))
             (Int64.logor (Int64.shift_left !v4 18)
                (Int64.shift_right_logical !v4 46)))
      in
      let acc = xxh64_merge acc !v1 in
      let acc = xxh64_merge acc !v2 in
      let acc = xxh64_merge acc !v3 in
      xxh64_merge acc !v4
    end
    else Int64.add seed xxh64_prime5
  in
  let acc = ref (Int64.add acc (Int64.of_int len)) in
  while !pos + 8 <= len do
    let k = xxh64_round 0L (le_int data !pos 8) in
    acc := Int64.logxor !acc k;
    acc :=
      Int64.add
        (Int64.mul
           (Int64.logor (Int64.shift_left !acc 27)
              (Int64.shift_right_logical !acc 37))
           xxh64_prime1)
        xxh64_prime4;
    pos := !pos + 8
  done;
  if !pos + 4 <= len then begin
    acc :=
      Int64.logxor !acc
        (Int64.mul (le_int data !pos 4) xxh64_prime1);
    acc :=
      Int64.add
        (Int64.mul
           (Int64.logor (Int64.shift_left !acc 23)
              (Int64.shift_right_logical !acc 41))
           xxh64_prime2)
        xxh64_prime3;
    pos := !pos + 4
  end;
  while !pos < len do
    acc :=
      Int64.logxor !acc
        (Int64.mul (Int64.of_int (Char.code data.[!pos])) xxh64_prime5);
    acc :=
      Int64.mul
        (Int64.logor (Int64.shift_left !acc 11)
           (Int64.shift_right_logical !acc 53))
        xxh64_prime1;
    incr pos
  done;
  (* avalanche *)
  let acc = Int64.logxor !acc (Int64.shift_right_logical !acc 33) in
  let acc = Int64.mul acc xxh64_prime2 in
  let acc = Int64.logxor acc (Int64.shift_right_logical acc 29) in
  let acc = Int64.mul acc xxh64_prime3 in
  Int64.logxor acc (Int64.shift_right_logical acc 32)

let frame_checksum_of_hash hash =
  Int64.logand (Int64.shift_right_logical hash 11) 0xFFFFFFFFL

let frame_checksum content = frame_checksum_of_hash (xxh64 content)

let frame_checksum_bytes content = le_bytes (frame_checksum content) 4

let frame_checksum_verify content stored =
  if String.length stored <> 4 then Error err_src_size
  else if le_int stored 0 4 = frame_checksum content then Ok ()
  else Error err_checksum
