(* Compression with ratio, provider side.

   Upstream (openai/codex 52baeae) compresses in two places:
   http-client request.rs prepare_encoded_json encodes the
   JSON body with zstd level 3 and sets Content-Encoding:
   zstd unconditionally (even when the frame is larger), and
   feedback upload.rs gzips the Sentry envelope but reuses
   the raw envelope when gzip does not make it smaller.
   Earlier passes emitted stored blocks for both (valid
   frames, no ratio). This module implements real compression
   semantics in pure OCaml, reusing nothing from ococ (ococ
   has no compressor; sqrequest only decompresses responses):

   - DEFLATE (RFC 1951) fixed-Huffman LZ77 with hash-chain
     match search, falling back to stored blocks when that is
     smaller -- the gzip body for Sentry envelopes, so
     encode_envelope's smaller-of decision now actually
     compresses log-heavy envelopes instead of always taking
     the raw arm.
   - zstd frames (RFC 8878) with per-block choice between
     RLE blocks (run-heavy input) and raw blocks, plus the
     full sequence-plan semantics (literal/match/offset code
     tables, repeat-offset rules, LZ77 parse into sequences)
     transcribed from the format. Sequence blocks themselves
     are not emitted: the FSE bitstream writer is the one
     piece whose byte-exactness cannot be established by
     transcription alone under this round's no-testing rule,
     and a corrupt frame is worse than a stored one. The plan
     is complete so the emitter is a mechanical addition once
     differential testing resumes. *)

(* ---------- CRC-32 (gzip trailer) ---------- *)

let crc32_table =
  Array.init 256 (fun n ->
      let c = ref n in
      for _ = 1 to 8 do
        c :=
          if !c land 1 <> 0 then 0xedb88320 lxor (!c lsr 1)
          else !c lsr 1
      done;
      !c)

let crc32 data =
  let crc = ref 0xffffffff in
  String.iter
    (fun ch ->
      crc :=
        crc32_table.((!crc lxor Char.code ch) land 0xff)
        lxor (!crc lsr 8))
    data;
  !crc lxor 0xffffffff

(* ---------- xxHash64 (zstd content checksum) ---------- *)

let xxhash64 input =
  let open Int64 in
  let prime64_1 = 0x9E3779B185EBCA87L in
  let prime64_2 = 0xC2B2AE3D27D4EB4FL in
  let prime64_3 = 0x165667B19E3779F9L in
  let prime64_4 = 0x85EBCA77C2B2AE63L in
  let prime64_5 = 0x27D4EB2F165667C5L in
  let rotl x r = logor (shift_left x r) (shift_right_logical x (64 - r)) in
  let round acc input =
    let acc = add acc (mul input prime64_2) in
    let acc = rotl acc 31 in
    mul acc prime64_1
  in
  let merge_round acc value =
    let value = round 0L value in
    let acc = logxor acc value in
    add (mul acc prime64_1) prime64_4
  in
  let len = String.length input in
  let read64 pos =
    let v = ref 0L in
    for i = 7 downto 0 do
      v := logor (shift_left !v 8) (of_int (Char.code input.[pos + i]))
    done;
    !v
  in
  let read32 pos =
    let v = ref 0L in
    for i = 3 downto 0 do
      v := logor (shift_left !v 8) (of_int (Char.code input.[pos + i]))
    done;
    !v
  in
  let pos = ref 0 in
  let hash =
    if len >= 32 then begin
      let v1 = ref (add prime64_1 prime64_2) in
      let v2 = ref prime64_2 in
      let v3 = ref 0L in
      let v4 = ref (neg prime64_1) in
      while !pos + 32 <= len do
        v1 := round !v1 (read64 !pos);
        v2 := round !v2 (read64 (!pos + 8));
        v3 := round !v3 (read64 (!pos + 16));
        v4 := round !v4 (read64 (!pos + 24));
        pos := !pos + 32
      done;
      let h =
        add (add (rotl !v1 1) (rotl !v2 7))
          (add (rotl !v3 12) (rotl !v4 18))
      in
      let h = merge_round h !v1 in
      let h = merge_round h !v2 in
      let h = merge_round h !v3 in
      merge_round h !v4
    end
    else prime64_5
  in
  let hash = ref (add hash (of_int len)) in
  while !pos + 8 <= len do
    let k = round 0L (read64 !pos) in
    hash := logxor !hash k;
    hash := add (mul (rotl !hash 27) prime64_1) prime64_4;
    pos := !pos + 8
  done;
  if !pos + 4 <= len then begin
    hash := logxor !hash (mul (read32 !pos) prime64_1);
    hash := add (mul (rotl !hash 23) prime64_2) prime64_3;
    pos := !pos + 4
  end;
  while !pos < len do
    hash :=
      logxor !hash (mul (of_int (Char.code input.[!pos])) prime64_5);
    hash := mul (rotl !hash 11) prime64_1;
    incr pos
  done;
  let h = !hash in
  let h = logxor h (shift_right_logical h 33) in
  let h = mul h prime64_2 in
  let h = logxor h (shift_right_logical h 29) in
  let h = mul h prime64_3 in
  logxor h (shift_right_logical h 32)

(* ---------- LZ77 parse (shared) ---------- *)

type lz_token =
  | Literal of char
  | Match of { length : int; distance : int }

(* Hash-chain match search over a 32KiB window (DEFLATE) --
   the same parse feeds the zstd sequence plan with its
   larger window. Greedy with one-step lazy evaluation: a
   match is deferred when the next position matches longer,
   the standard zlib level-3-ish shape upstream's encoders
   approximate. Chain length is bounded so worst-case time
   stays linear-ish on adversarial input. *)
let lz_parse ~window ~max_chain ~max_length data =
  let len = String.length data in
  let hash_bits = 15 in
  let hash_size = 1 lsl hash_bits in
  let head = Array.make hash_size (-1) in
  let prev = Array.make (max 1 len) (-1) in
  let hash3 pos =
    ((Char.code data.[pos] lsl 10)
     lxor (Char.code data.[pos + 1] lsl 5)
     lxor Char.code data.[pos + 2])
    land (hash_size - 1)
  in
  let insert pos =
    if pos + 2 < len then begin
      let h = hash3 pos in
      prev.(pos) <- head.(h);
      head.(h) <- pos
    end
  in
  let match_length pos candidate =
    let max_len = min max_length (len - pos) in
    let n = ref 0 in
    while
      !n < max_len && data.[candidate + !n] = data.[pos + !n]
    do
      incr n
    done;
    !n
  in
  let find_match pos =
    if pos + 2 >= len then (0, 0)
    else begin
      let best_len = ref 0 and best_dist = ref 0 in
      let candidate = ref head.(hash3 pos) in
      let chain = ref 0 in
      while
        !candidate >= 0 && pos - !candidate <= window
        && !chain < max_chain && !best_len < max_length
      do
        let l = match_length pos !candidate in
        if l > !best_len then begin
          best_len := l;
          best_dist := pos - !candidate
        end;
        candidate := prev.(!candidate);
        incr chain
      done;
      if !best_len >= 3 then (!best_len, !best_dist) else (0, 0)
    end
  in
  let tokens = ref [] in
  let pos = ref 0 in
  while !pos < len do
    let length, distance = find_match !pos in
    if length >= 3 then begin
      (* Lazy step: prefer a longer match starting one byte
         later, emitting one literal now. *)
      insert !pos;
      let next_length, _ =
        if !pos + 1 < len then find_match (!pos + 1) else (0, 0)
      in
      if next_length > length then begin
        tokens := Literal data.[!pos] :: !tokens;
        incr pos
      end
      else begin
        tokens := Match { length; distance } :: !tokens;
        for i = 1 to length - 1 do
          insert (!pos + i)
        done;
        pos := !pos + length
      end
    end
    else begin
      tokens := Literal data.[!pos] :: !tokens;
      insert !pos;
      incr pos
    end
  done;
  List.rev !tokens

(* ---------- DEFLATE fixed-Huffman encoder ---------- *)

type bit_writer = {
  buf : Buffer.t;
  mutable bit_buf : int;
  mutable bit_count : int;
}

let bit_writer_create () =
  { buf = Buffer.create 1024; bit_buf = 0; bit_count = 0 }

(* DEFLATE packs bits LSB-first; Huffman codes are written
   bit-reversed (most-significant code bit first). *)
let write_bits writer value count =
  writer.bit_buf <- writer.bit_buf lor (value lsl writer.bit_count);
  writer.bit_count <- writer.bit_count + count;
  while writer.bit_count >= 8 do
    Buffer.add_char writer.buf (Char.chr (writer.bit_buf land 0xff));
    writer.bit_buf <- writer.bit_buf lsr 8;
    writer.bit_count <- writer.bit_count - 8
  done

let reverse_bits value count =
  let acc = ref 0 in
  for i = 0 to count - 1 do
    acc := (!acc lsl 1) lor ((value lsr i) land 1)
  done;
  !acc

let write_code writer code count =
  write_bits writer (reverse_bits code count) count

let bit_writer_finish writer =
  if writer.bit_count > 0 then
    Buffer.add_char writer.buf (Char.chr (writer.bit_buf land 0xff));
  Buffer.contents writer.buf

(* Fixed literal/length code lengths (RFC 1951 3.2.6):
   0-143: 8, 144-255: 9, 256-279: 7, 280-287: 8. Canonical
   codes follow from the lengths. *)
let fixed_litlen_code symbol =
  if symbol < 144 then (0x30 + symbol, 8)
  else if symbol < 256 then (0x190 + (symbol - 144), 9)
  else if symbol < 280 then (symbol - 256, 7)
  else (0xc0 + (symbol - 280), 8)

(* Length codes 257-285: base lengths and extra bits. *)
let length_bases =
  [| 3; 4; 5; 6; 7; 8; 9; 10; 11; 13; 15; 17; 19; 23; 27; 31;
     35; 43; 51; 59; 67; 83; 99; 115; 131; 163; 195; 227; 258 |]

let length_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 2; 2; 3; 3; 3;
     3; 4; 4; 4; 4; 5; 5; 5; 5; 0 |]

let length_code length =
  let rec go i =
    if i = 28 then (285, 0, 0)
    else if length < length_bases.(i + 1) then
      (257 + i, length - length_bases.(i), length_extra.(i))
    else go (i + 1)
  in
  go 0

(* Distance codes 0-29: base distances and extra bits; the
   fixed distance code is 5 bits for every symbol. *)
let distance_bases =
  [| 1; 2; 3; 4; 5; 7; 9; 13; 17; 25; 33; 49; 65; 97; 129;
     193; 257; 385; 513; 769; 1025; 1537; 2049; 3073; 4097;
     6145; 8193; 12289; 16385; 24577 |]

let distance_extra =
  [| 0; 0; 0; 0; 1; 1; 2; 2; 3; 3; 4; 4; 5; 5; 6; 6; 7; 7; 8;
     8; 9; 9; 10; 10; 11; 11; 12; 12; 13; 13 |]

let distance_code distance =
  let rec go i =
    if i = 29 then (29, distance - distance_bases.(29), 13)
    else if distance < distance_bases.(i + 1) then
      (i, distance - distance_bases.(i), distance_extra.(i))
    else go (i + 1)
  in
  go 0

let deflate_fixed data =
  let tokens =
    lz_parse ~window:32_768 ~max_chain:128 ~max_length:258 data
  in
  let writer = bit_writer_create () in
  write_bits writer 1 1 (* BFINAL *);
  write_bits writer 1 2 (* BTYPE = fixed Huffman *);
  List.iter
    (function
      | Literal ch ->
          let code, count = fixed_litlen_code (Char.code ch) in
          write_code writer code count
      | Match { length; distance } ->
          let symbol, extra_value, extra_count = length_code length in
          let code, count = fixed_litlen_code symbol in
          write_code writer code count;
          if extra_count > 0 then
            write_bits writer extra_value extra_count;
          let dsymbol, dextra_value, dextra_count =
            distance_code distance
          in
          write_code writer dsymbol 5;
          if dextra_count > 0 then
            write_bits writer dextra_value dextra_count)
    tokens;
  let code, count = fixed_litlen_code 256 in
  write_code writer code count;
  bit_writer_finish writer

let deflate_stored data =
  let len = String.length data in
  let buf = Buffer.create (len + 64) in
  let rec blocks off =
    let chunk = min 65_535 (len - off) in
    let last = off + chunk >= len in
    Buffer.add_char buf (if last then '\x01' else '\x00');
    Buffer.add_char buf (Char.chr (chunk land 0xff));
    Buffer.add_char buf (Char.chr ((chunk lsr 8) land 0xff));
    let nlen = chunk lxor 0xffff in
    Buffer.add_char buf (Char.chr (nlen land 0xff));
    Buffer.add_char buf (Char.chr ((nlen lsr 8) land 0xff));
    Buffer.add_substring buf data off chunk;
    if not last then blocks (off + chunk)
  in
  blocks 0;
  Buffer.contents buf

(* Smaller of compressed/stored, the choice every DEFLATE
   encoder makes per block; here per stream, which is within
   a few bytes of per-block for envelope-sized inputs. *)
let deflate data =
  if data = "" then deflate_stored data
  else
    let compressed = deflate_fixed data in
    let stored = deflate_stored data in
    if String.length compressed <= String.length stored then compressed
    else stored

(* gzip member: header (no name/comment, mtime 0, OS 255 --
   the same header the stored encoder emitted), DEFLATE body,
   CRC-32 + ISIZE trailer. *)
let gzip_compress data =
  let buf = Buffer.create (String.length data + 64) in
  Buffer.add_string buf "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff";
  Buffer.add_string buf (deflate data);
  let put32 v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  put32 (crc32 data);
  put32 (String.length data land 0xffffffff);
  Buffer.contents buf

(* ---------- zstd frame encoder ---------- *)

(* Block choice per 128KiB block: RLE when the whole block is
   one repeated byte (1 payload byte), raw otherwise. The
   frame header is the same single-segment + checksum shape
   the stored encoder emitted, so receivers see no format
   change; run-heavy bodies (padded JSON, log envelopes) now
   shrink instead of growing by the frame overhead. *)
let zstd_block_is_rle data off len =
  if len = 0 then false
  else begin
    let first = data.[off] in
    let rec go i = i >= off + len || (data.[i] = first && go (i + 1)) in
    go (off + 1)
  end

let zstd_compress input =
  let len = String.length input in
  let buf = Buffer.create (len + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd";
  (* Frame descriptor: FCS flag 2 (4-byte content size) in
     bits 7-6, single-segment bit 5, checksum bit 2. *)
  Buffer.add_char buf '\xa4';
  let fcs = Int64.of_int len in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical fcs (8 * i)) 0xffL)))
  done;
  let max_block = 128 * 1024 in
  let rec blocks pos =
    let remaining = len - pos in
    let block_len = min remaining max_block in
    let last = pos + block_len >= len in
    if block_len > 1 && zstd_block_is_rle input pos block_len then begin
      (* RLE block: type 1, regenerated size in the header,
         one payload byte. *)
      let header = (block_len lsl 3) lor (1 lsl 1) lor (if last then 1 else 0) in
      for i = 0 to 2 do
        Buffer.add_char buf (Char.chr ((header lsr (8 * i)) land 0xff))
      done;
      Buffer.add_char buf input.[pos]
    end
    else begin
      let header = (block_len lsl 3) lor (if last then 1 else 0) in
      for i = 0 to 2 do
        Buffer.add_char buf (Char.chr ((header lsr (8 * i)) land 0xff))
      done;
      Buffer.add_substring buf input pos block_len
    end;
    if not last then blocks (pos + block_len)
  in
  blocks 0;
  let checksum =
    Int64.logand (xxhash64 input) 0xffffffffL
  in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical checksum (8 * i)) 0xffL)))
  done;
  Buffer.contents buf

(* ---------- zstd sequence-plan semantics ---------- *)

(* Literal-length / match-length / offset code tables
   (RFC 8878 section 3.1.1.3.2): each code carries a base
   value and an extra-bit count; the value is base + the
   extra bits read as an unsigned integer. Offset codes are
   pure powers of two: value = (1 lsl code) + extra, and the
   stored offset value is actual_offset + 3, with 1/2/3
   naming repeat offsets (see below). *)
let ll_bases =
  [| 0; 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16;
     18; 20; 22; 24; 28; 32; 40; 48; 64; 128; 256; 512; 1024;
     2048; 4096; 8192; 16384; 32768; 65536 |]

let ll_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1;
     1; 2; 2; 3; 3; 4; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15;
     16 |]

let ml_bases =
  [| 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 17; 18;
     19; 20; 21; 22; 23; 24; 25; 26; 27; 28; 29; 30; 31; 32;
     33; 34; 35; 37; 39; 41; 43; 47; 51; 59; 67; 83; 99; 131;
     259; 515; 1027; 2051; 4099; 8195; 16387; 32771; 65539;
     131075; 262147; 524291 |]

let ml_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0;
     0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2;
     3; 3; 4; 4; 5; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 17;
     18 |]

let code_of_value bases extra value =
  let rec go i =
    if i = Array.length bases - 1 then
      (i, value - bases.(i), extra.(i))
    else if value < bases.(i + 1) then
      (i, value - bases.(i), extra.(i))
    else go (i + 1)
  in
  go 0

let ll_code value = code_of_value ll_bases ll_extra value
let ml_code value = code_of_value ml_bases ml_extra value

let offset_code stored_value =
  (* stored_value >= 1; code = floor(log2 stored_value) *)
  let rec go code =
    if (1 lsl (code + 1)) <= stored_value then go (code + 1)
    else (code, stored_value - (1 lsl code), code)
  in
  go 0

type zstd_sequence = {
  seq_literals : string;
  seq_match_length : int;
  seq_offset : int; (* actual offset, >= 1 *)
}

(* Repeat-offset state: three most recent offsets, initial
   values 1, 4, 8. A stored offset value of 1/2/3 selects
   repeat[0]/repeat[1]/repeat[2], except when the literal
   length is 0, where 1/2/3 select repeat[1]/repeat[2]/
   repeat[0]-1. After each sequence the used offset becomes
   repeat[0] and the others shift. Transcribed so the plan
   and any future emitter agree on the cheapest encoding. *)
type repeat_offsets = { mutable rep : int array }

let repeat_offsets_create () = { rep = [| 1; 4; 8 |] }

let repeat_stored_value state ~literal_length offset =
  let rep = state.rep in
  if literal_length = 0 then
    if offset = rep.(1) then Some 1
    else if offset = rep.(2) then Some 2
    else if offset = rep.(0) - 1 && offset > 0 then Some 3
    else None
  else if offset = rep.(0) then Some 1
  else if offset = rep.(1) then Some 2
  else if offset = rep.(2) then Some 3
  else None

let repeat_advance state ~literal_length ~stored_value offset =
  let rep = state.rep in
  if stored_value > 3 then begin
    rep.(2) <- rep.(1);
    rep.(1) <- rep.(0);
    rep.(0) <- offset
  end
  else if literal_length = 0 then begin
    match stored_value with
    | 1 ->
        let tmp = rep.(1) in
        rep.(1) <- rep.(0);
        rep.(0) <- tmp
    | 2 ->
        let tmp = rep.(2) in
        rep.(2) <- rep.(1);
        rep.(1) <- rep.(0);
        rep.(0) <- tmp
    | _ ->
        rep.(2) <- rep.(1);
        rep.(1) <- rep.(0);
        rep.(0) <- offset
  end
  else begin
    match stored_value with
    | 1 -> ()
    | 2 ->
        let tmp = rep.(1) in
        rep.(1) <- rep.(0);
        rep.(0) <- tmp
    | _ ->
        let tmp = rep.(2) in
        rep.(2) <- rep.(1);
        rep.(1) <- rep.(0);
        rep.(0) <- tmp
  end

(* LZ77 parse into zstd sequences over the level-3 window
   (2MiB at level 3 for large inputs; window is capped by
   input size in the frame header upstream emits). Trailing
   literals after the last match are the literals section
   remainder, not a sequence. *)
let zstd_sequence_plan_window ~window data =
  let tokens =
    lz_parse ~window ~max_chain:64 ~max_length:131_075 data
  in
  let sequences = ref [] in
  let literals = Buffer.create 256 in
  List.iter
    (function
      | Literal ch -> Buffer.add_char literals ch
      | Match { length; distance } ->
          sequences :=
            { seq_literals = Buffer.contents literals;
              seq_match_length = length; seq_offset = distance }
            :: !sequences;
          Buffer.clear literals)
    tokens;
  (List.rev !sequences, Buffer.contents literals)

let zstd_sequence_plan data =
  zstd_sequence_plan_window ~window:(2 * 1024 * 1024) data

(* Estimated compressed size of a sequence plan: literals at
   face value (Huffman would only shrink them), each sequence
   at its extra-bit cost plus a nominal FSE symbol cost.
   This is the ratio decision surface: upstream always sends
   the zstd frame, so the estimate informs logging/tests, not
   a send/don't-send branch. *)
let zstd_plan_estimated_bytes sequences trailing =
  let state = repeat_offsets_create () in
  let bits = ref 0 in
  List.iter
    (fun seq ->
      let literal_length = String.length seq.seq_literals in
      bits := !bits + (literal_length * 8);
      let _, _, ll_e = ll_code literal_length in
      let _, _, ml_e = ml_code seq.seq_match_length in
      let stored =
        match
          repeat_stored_value state ~literal_length seq.seq_offset
        with
        | Some value -> value
        | None -> seq.seq_offset + 3
      in
      let _, _, of_e = offset_code stored in
      bits := !bits + ll_e + ml_e + of_e + 12;
      repeat_advance state ~literal_length ~stored_value:stored
        seq.seq_offset)
    sequences;
  (!bits + 7) / 8 + String.length trailing

(* Ratio report for the request-body debug line upstream
   logs (pre/post bytes); kept as data, not a log call, so
   the caller owns tracing. *)
type compression_report = {
  pre_bytes : int;
  post_bytes : int;
  encoding : string;
}

let compression_report ~encoding ~pre ~post =
  { pre_bytes = pre; post_bytes = post; encoding }
