(* Codec execution body semantics (tools side, round
   14): the DEFLATE bitstream and RSA verification host
   codecs registered as long tail after round 13, made
   executable, plus crate-goldens render/compare
   precision. Nothing is downloaded or verified against
   a live service here (hard rule to 2026-12-24 07:36
   CST); the codecs run over injected bytes.

   Upstream, by section:
   1. flate2 1.1.8 (miniz_oxide backend) GzEncoder/
      GzDecoder over RFC 1951 DEFLATE + RFC 1952 gzip,
      as used by plugin-materialization bundle archives
      (Compression::default = level 6). Inflate is a full
      executable transcription (stored/fixed/dynamic
      blocks, canonical Huffman, 32KiB window). Deflate
      emits valid stored/fixed-Huffman streams with
      greedy LZ77 matching; byte-identity with miniz's
      level-6 match choices is NOT claimed (registered
      for post-hard-rule differential verification) --
      round-trip and format validity are the contract.
   2. aws-lc-rs RSA_PKCS1_2048_8192_SHA256 verification
      (plugin-archive-verification): SPKI DER parse,
      bignum modexp, PKCS#1 v1.5 EM comparison.
   3. insta 1.46.3 snapshot render/compare precision
      over Codex_crate_goldens / Codex_precomputed_export_compare.

   ococ reuse: Codex_archive_manifest_body gzip header
   parse + CRC32 + DigestInfo prefix, Codex_plugin_bundle
   sha256_hex, Codex_fs_helper_image_codec_body base64, reused
   unchanged. ococ has no inflate/deflate/RSA codec. *)

module Archive = Codex_archive_manifest_body
module Bundle = Codex_plugin_bundle
module Fs_image = Codex_fs_helper_image_codec_body
module Goldens = Codex_crate_goldens

(* ============================================================ *)
(* 1. DEFLATE inflate (RFC 1951)                                *)
(* ============================================================ *)

type inflate_error =
  | Inflate_truncated
  | Inflate_reserved_block_type
  | Inflate_bad_stored_length
  | Inflate_bad_huffman_code
  | Inflate_oversubscribed_code
  | Inflate_incomplete_code
  | Inflate_bad_length_code
  | Inflate_bad_distance_code
  | Inflate_distance_too_far
  | Inflate_output_too_large
  | Inflate_bad_dynamic_header

let inflate_error_display = function
  | Inflate_truncated -> "deflate stream truncated"
  | Inflate_reserved_block_type -> "reserved deflate block type"
  | Inflate_bad_stored_length -> "stored block LEN/NLEN mismatch"
  | Inflate_bad_huffman_code -> "invalid huffman code"
  | Inflate_oversubscribed_code -> "oversubscribed huffman code"
  | Inflate_incomplete_code -> "incomplete huffman code"
  | Inflate_bad_length_code -> "invalid literal/length code"
  | Inflate_bad_distance_code -> "invalid distance code"
  | Inflate_distance_too_far -> "distance too far back"
  | Inflate_output_too_large -> "inflated output exceeds limit"
  | Inflate_bad_dynamic_header -> "invalid dynamic huffman header"

(* Bit reader: bits are packed LSB-first within bytes;
   Huffman codes are packed starting with the most
   significant bit of the code. *)
type bit_reader = {
  data : string;
  mutable byte_pos : int;
  mutable bit_buf : int;
  mutable bit_cnt : int;
}

let bit_reader data start =
  { data; byte_pos = start; bit_buf = 0; bit_cnt = 0 }

exception Inflate_fail of inflate_error

let fill_bits br need =
  while br.bit_cnt < need do
    if br.byte_pos >= String.length br.data then
      raise (Inflate_fail Inflate_truncated);
    br.bit_buf <-
      br.bit_buf lor (Char.code br.data.[br.byte_pos] lsl br.bit_cnt);
    br.byte_pos <- br.byte_pos + 1;
    br.bit_cnt <- br.bit_cnt + 8
  done

let read_bits br need =
  if need = 0 then 0
  else begin
    fill_bits br need;
    let value = br.bit_buf land ((1 lsl need) - 1) in
    br.bit_buf <- br.bit_buf lsr need;
    br.bit_cnt <- br.bit_cnt - need;
    value
  end

let align_to_byte br =
  let drop = br.bit_cnt mod 8 in
  br.bit_buf <- br.bit_buf lsr drop;
  br.bit_cnt <- br.bit_cnt - drop

(* Canonical Huffman decode table: counts per length and
   symbols sorted by (length, symbol). Construction
   rejects oversubscribed codes; incomplete codes are
   rejected except the two cases miniz/zlib accept: a
   single code of length 1, and an empty distance code
   (handled by the caller). *)
type huffman = { counts : int array; symbols : int array }

let huffman_build lengths =
  let counts = Array.make 16 0 in
  Array.iter
    (fun len ->
      if len < 0 || len > 15 then
        raise (Inflate_fail Inflate_bad_huffman_code);
      counts.(len) <- counts.(len) + 1)
    lengths;
  counts.(0) <- 0;
  let total = Array.fold_left ( + ) 0 counts in
  if total = 0 then { counts; symbols = [||] }
  else begin
    (* Kraft check: left starts at 1 and doubles per
       level; negative means oversubscribed, positive at
       the end means incomplete. *)
    let left = ref 1 in
    for len = 1 to 15 do
      left := (!left lsl 1) - counts.(len);
      if !left < 0 then raise (Inflate_fail Inflate_oversubscribed_code)
    done;
    if !left > 0 && not (total = 1 && counts.(1) = 1) then
      raise (Inflate_fail Inflate_incomplete_code);
    let offsets = Array.make 16 0 in
    for len = 1 to 14 do
      offsets.(len + 1) <- offsets.(len) + counts.(len)
    done;
    let symbols = Array.make total 0 in
    Array.iteri
      (fun symbol len ->
        if len <> 0 then begin
          symbols.(offsets.(len)) <- symbol;
          offsets.(len) <- offsets.(len) + 1
        end)
      lengths;
    { counts; symbols }
  end

let huffman_decode br table =
  if Array.length table.symbols = 0 then
    raise (Inflate_fail Inflate_bad_huffman_code);
  let code = ref 0 in
  let first = ref 0 in
  let index = ref 0 in
  let result = ref None in
  for len = 1 to 15 do
    if !result = None then begin
      code := (!code lsl 1) lor read_bits br 1;
      let count = table.counts.(len) in
      if !code - !first < count then
        result := Some table.symbols.(!index + (!code - !first))
      else begin
        index := !index + count;
        first := (!first + count) lsl 1
      end
    end
  done;
  match !result with
  | Some symbol -> symbol
  | None -> raise (Inflate_fail Inflate_bad_huffman_code)

(* Length codes 257..285: base lengths and extra bits.
   Code 285 is length 258 with no extra bits; 284 covers
   227..257 with 5 extra bits. *)
let length_base =
  [| 3; 4; 5; 6; 7; 8; 9; 10; 11; 13; 15; 17; 19; 23; 27; 31; 35; 43;
     51; 59; 67; 83; 99; 115; 131; 163; 195; 227; 258 |]

let length_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 2; 2; 3; 3; 3; 3; 4; 4;
     4; 4; 5; 5; 5; 5; 0 |]

let distance_base =
  [| 1; 2; 3; 4; 5; 7; 9; 13; 17; 25; 33; 49; 65; 97; 129; 193; 257;
     385; 513; 769; 1025; 1537; 2049; 3073; 4097; 6145; 8193; 12289;
     16385; 24577 |]

let distance_extra =
  [| 0; 0; 0; 0; 1; 1; 2; 2; 3; 3; 4; 4; 5; 5; 6; 6; 7; 7; 8; 8; 9; 9;
     10; 10; 11; 11; 12; 12; 13; 13 |]

let fixed_literal_lengths =
  Array.init 288 (fun i ->
      if i < 144 then 8
      else if i < 256 then 9
      else if i < 280 then 7
      else 8)

let fixed_distance_lengths = Array.make 32 5

(* Dynamic header: HLIT 5 bits (+257), HDIST 5 (+1),
   HCLEN 4 (+4), code-length code lengths in the order
   16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15 at
   3 bits each; then literal+distance lengths run-length
   coded with 16 (copy prev 3-6, 2 extra), 17 (zero 3-10,
   3 extra), 18 (zero 11-138, 7 extra). The end-of-block
   code (256) must have a nonzero length. *)
let code_length_order =
  [| 16; 17; 18; 0; 8; 7; 9; 6; 10; 5; 11; 4; 12; 3; 13; 2; 14; 1; 15 |]

let read_dynamic_tables br =
  let hlit = read_bits br 5 + 257 in
  let hdist = read_bits br 5 + 1 in
  let hclen = read_bits br 4 + 4 in
  if hlit > 286 || hdist > 32 then
    raise (Inflate_fail Inflate_bad_dynamic_header);
  let cl_lengths = Array.make 19 0 in
  for i = 0 to hclen - 1 do
    cl_lengths.(code_length_order.(i)) <- read_bits br 3
  done;
  let cl_table = huffman_build cl_lengths in
  let total = hlit + hdist in
  let lengths = Array.make total 0 in
  let i = ref 0 in
  while !i < total do
    let symbol = huffman_decode br cl_table in
    if symbol < 16 then begin
      lengths.(!i) <- symbol;
      incr i
    end
    else if symbol = 16 then begin
      if !i = 0 then raise (Inflate_fail Inflate_bad_dynamic_header);
      let prev = lengths.(!i - 1) in
      let repeat = 3 + read_bits br 2 in
      if !i + repeat > total then
        raise (Inflate_fail Inflate_bad_dynamic_header);
      for _ = 1 to repeat do
        lengths.(!i) <- prev;
        incr i
      done
    end
    else if symbol = 17 then begin
      let repeat = 3 + read_bits br 3 in
      if !i + repeat > total then
        raise (Inflate_fail Inflate_bad_dynamic_header);
      i := !i + repeat
    end
    else if symbol = 18 then begin
      let repeat = 11 + read_bits br 7 in
      if !i + repeat > total then
        raise (Inflate_fail Inflate_bad_dynamic_header);
      i := !i + repeat
    end
    else raise (Inflate_fail Inflate_bad_dynamic_header)
  done;
  if lengths.(256) = 0 then
    raise (Inflate_fail Inflate_bad_dynamic_header);
  let literal_table =
    huffman_build (Array.sub lengths 0 hlit)
  in
  let distance_lengths = Array.sub lengths hlit hdist in
  (* An all-zero distance code is legal only when no
     match is ever used; a single 1-bit distance code is
     the other incomplete case zlib accepts. huffman_
     build already allows the single-code case; empty
     stays empty and fails only if decoded. *)
  let distance_table = huffman_build distance_lengths in
  (literal_table, distance_table)

(* Inflate with an output cap (bundle unpack charges
   extracted size; the cap is enforced as bytes are
   produced, never after materializing unboundedly).
   Returns the output and the byte offset just past the
   deflate stream (for the gzip trailer). *)
let inflate ~max_output data start =
  let br = bit_reader data start in
  let out = Buffer.create 8192 in
  let emit byte =
    if Buffer.length out >= max_output then
      raise (Inflate_fail Inflate_output_too_large);
    Buffer.add_char out (Char.chr byte)
  in
  let rec blocks () =
    let bfinal = read_bits br 1 in
    let btype = read_bits br 2 in
    (match btype with
    | 0 ->
        align_to_byte br;
        (* LEN/NLEN are whole bytes after alignment; the
           bit buffer may already hold some of them. *)
        let read_byte () =
          if br.bit_cnt >= 8 then begin
            let v = br.bit_buf land 0xff in
            br.bit_buf <- br.bit_buf lsr 8;
            br.bit_cnt <- br.bit_cnt - 8;
            v
          end
          else if br.byte_pos < String.length br.data then begin
            let v = Char.code br.data.[br.byte_pos] in
            br.byte_pos <- br.byte_pos + 1;
            v
          end
          else raise (Inflate_fail Inflate_truncated)
        in
        let len = read_byte () lor (read_byte () lsl 8) in
        let nlen = read_byte () lor (read_byte () lsl 8) in
        if len lxor nlen <> 0xffff then
          raise (Inflate_fail Inflate_bad_stored_length);
        for _ = 1 to len do
          emit (read_byte ())
        done
    | 1 ->
        compressed
          (huffman_build fixed_literal_lengths)
          (huffman_build fixed_distance_lengths)
    | 2 ->
        let literal_table, distance_table = read_dynamic_tables br in
        compressed literal_table distance_table
    | _ -> raise (Inflate_fail Inflate_reserved_block_type));
    if bfinal = 0 then blocks ()
  and compressed literal_table distance_table =
    let rec loop () =
      let symbol = huffman_decode br literal_table in
      if symbol < 256 then begin
        emit symbol;
        loop ()
      end
      else if symbol = 256 then ()
      else if symbol <= 285 then begin
        let idx = symbol - 257 in
        let length =
          length_base.(idx) + read_bits br length_extra.(idx)
        in
        let dist_symbol = huffman_decode br distance_table in
        if dist_symbol > 29 then
          raise (Inflate_fail Inflate_bad_distance_code);
        let distance =
          distance_base.(dist_symbol)
          + read_bits br distance_extra.(dist_symbol)
        in
        let produced = Buffer.length out in
        if distance > produced then
          raise (Inflate_fail Inflate_distance_too_far);
        (* Overlapping copies replicate byte by byte. *)
        for k = 0 to length - 1 do
          let byte =
            Char.code
              (Buffer.nth out (Buffer.length out - distance))
          in
          ignore k;
          emit byte
        done;
        loop ()
      end
      else raise (Inflate_fail Inflate_bad_length_code)
    in
    loop ()
  in
  try
    blocks ();
    (* Stream ends at the next byte boundary after the
       final block; buffered whole bytes beyond it belong
       to the trailer. *)
    let consumed =
      br.byte_pos - (br.bit_cnt / 8)
    in
    Ok (Buffer.contents out, consumed)
  with Inflate_fail err -> Error err

(* ---- gzip member decode/encode over inflate/deflate ---- *)

type gzip_error =
  | Gzip_bad_header of string
  | Gzip_inflate of inflate_error
  | Gzip_truncated_trailer
  | Gzip_crc_mismatch
  | Gzip_isize_mismatch

let gzip_error_display = function
  | Gzip_bad_header msg -> msg
  | Gzip_inflate err -> inflate_error_display err
  | Gzip_truncated_trailer -> "gzip trailer truncated"
  | Gzip_crc_mismatch -> "gzip CRC32 mismatch"
  | Gzip_isize_mismatch -> "gzip ISIZE mismatch"

(* GzDecoder reads ONE member: header, deflate body,
   CRC32 + ISIZE trailer verified; trailing bytes are
   returned unconsumed (multi-member is MultiGzDecoder,
   not what the bundle code uses). *)
let gzip_decode ~max_output data =
  match Archive.gzip_parse_header data with
  | Error msg -> Error (Gzip_bad_header msg)
  | Ok header -> (
      match inflate ~max_output data header.Archive.header_len with
      | Error err -> Error (Gzip_inflate err)
      | Ok (output, consumed) ->
          if consumed + 8 > String.length data then
            Error Gzip_truncated_trailer
          else
            let le32 offset =
              Int32.logor
                (Int32.of_int (Char.code data.[offset]))
                (Int32.logor
                   (Int32.shift_left
                      (Int32.of_int (Char.code data.[offset + 1]))
                      8)
                   (Int32.logor
                      (Int32.shift_left
                         (Int32.of_int (Char.code data.[offset + 2]))
                         16)
                      (Int32.shift_left
                         (Int32.of_int (Char.code data.[offset + 3]))
                         24)))
            in
            let stored_crc = le32 consumed in
            let stored_isize = le32 (consumed + 4) in
            let crc, isize = Archive.gzip_trailer ~uncompressed:output in
            if stored_crc <> crc then Error Gzip_crc_mismatch
            else if stored_isize <> isize then Error Gzip_isize_mismatch
            else
              Ok
                ( output,
                  String.sub data (consumed + 8)
                    (String.length data - consumed - 8) ))

(* ============================================================ *)
(* 1b. DEFLATE encode (stored / fixed-Huffman, greedy LZ77)     *)
(* ============================================================ *)

type bit_writer = {
  buf : Buffer.t;
  mutable bit_buf : int;
  mutable bit_cnt : int;
}

let bit_writer () = { buf = Buffer.create 8192; bit_buf = 0; bit_cnt = 0 }

let write_bits bw value count =
  bw.bit_buf <- bw.bit_buf lor (value lsl bw.bit_cnt);
  bw.bit_cnt <- bw.bit_cnt + count;
  while bw.bit_cnt >= 8 do
    Buffer.add_char bw.buf (Char.chr (bw.bit_buf land 0xff));
    bw.bit_buf <- bw.bit_buf lsr 8;
    bw.bit_cnt <- bw.bit_cnt - 8
  done

let flush_bits bw =
  if bw.bit_cnt > 0 then begin
    Buffer.add_char bw.buf (Char.chr (bw.bit_buf land 0xff));
    bw.bit_buf <- 0;
    bw.bit_cnt <- 0
  end

(* Canonical codes from lengths: code values assigned in
   (length, symbol) order; written MSB-first, so the bit
   writer receives the reversed code. *)
let canonical_codes lengths =
  let counts = Array.make 16 0 in
  Array.iter (fun len -> if len > 0 then counts.(len) <- counts.(len) + 1) lengths;
  let next_code = Array.make 16 0 in
  let code = ref 0 in
  for len = 1 to 15 do
    code := (!code + counts.(len - 1)) lsl 1;
    next_code.(len) <- !code
  done;
  Array.mapi
    (fun _symbol len ->
      if len = 0 then (0, 0)
      else begin
        let c = next_code.(len) in
        next_code.(len) <- c + 1;
        (c, len)
      end)
    lengths

let reverse_bits value count =
  let rec go acc i =
    if i = count then acc
    else go ((acc lsl 1) lor ((value lsr i) land 1)) (i + 1)
  in
  go 0 0

let write_huffman bw codes symbol =
  let code, len = codes.(symbol) in
  write_bits bw (reverse_bits code len) len

let length_code_of length =
  (* 258 must use code 285, never 284+31. *)
  if length = 258 then (285, 0, 0)
  else
    let rec find idx =
      if
        idx < 28
        && length >= length_base.(idx + 1)
      then find (idx + 1)
      else idx
    in
    let idx = find 0 in
    (257 + idx, length - length_base.(idx), length_extra.(idx))

let distance_code_of distance =
  let rec find idx =
    if idx < 29 && distance >= distance_base.(idx + 1) then find (idx + 1)
    else idx
  in
  let idx = find 0 in
  (idx, distance - distance_base.(idx), distance_extra.(idx))

(* Greedy LZ77 over a 3-byte hash chain, window 32KiB,
   match 3..258. One fixed-Huffman block for the whole
   input; stored blocks (<=65535 each) when smaller.
   Empty input is a single final fixed block containing
   only end-of-block. *)
let deflate_fixed data =
  let n = String.length data in
  let bw = bit_writer () in
  write_bits bw 1 1;
  (* BFINAL *)
  write_bits bw 1 2;
  (* BTYPE=01 fixed *)
  let literal_codes = canonical_codes fixed_literal_lengths in
  let distance_codes = canonical_codes fixed_distance_lengths in
  let hash_size = 1 lsl 15 in
  let head = Array.make hash_size (-1) in
  let prev = Array.make (max 1 n) (-1) in
  let hash_at i =
    let v =
      (Char.code data.[i] lsl 16)
      lor (Char.code data.[i + 1] lsl 8)
      lor Char.code data.[i + 2]
    in
    (v * 0x9e3779b1) lsr 17 land (hash_size - 1)
  in
  let insert i =
    if i + 2 < n then begin
      let h = hash_at i in
      prev.(i) <- head.(h);
      head.(h) <- i
    end
  in
  let i = ref 0 in
  while !i < n do
    let best_len = ref 0 in
    let best_dist = ref 0 in
    if !i + 2 < n then begin
      let candidate = ref head.(hash_at !i) in
      let chain = ref 0 in
      while
        !candidate >= 0 && !i - !candidate <= 32768 && !chain < 128
      do
        let max_len = min 258 (n - !i) in
        let len = ref 0 in
        while
          !len < max_len
          && data.[!candidate + !len] = data.[!i + !len]
        do
          incr len
        done;
        if !len >= 3 && !len > !best_len then begin
          best_len := !len;
          best_dist := !i - !candidate
        end;
        candidate := prev.(!candidate);
        incr chain
      done
    end;
    if !best_len >= 3 then begin
      let symbol, extra_value, extra_bits = length_code_of !best_len in
      write_huffman bw literal_codes symbol;
      write_bits bw extra_value extra_bits;
      let dsymbol, dextra_value, dextra_bits =
        distance_code_of !best_dist
      in
      write_huffman bw distance_codes dsymbol;
      write_bits bw dextra_value dextra_bits;
      for k = 0 to !best_len - 1 do
        insert (!i + k)
      done;
      i := !i + !best_len
    end
    else begin
      write_huffman bw literal_codes (Char.code data.[!i]);
      insert !i;
      incr i
    end
  done;
  write_huffman bw literal_codes 256;
  flush_bits bw;
  Buffer.contents bw.buf

let deflate_stored data =
  let n = String.length data in
  let buf = Buffer.create (n + 5 * ((n / 65535) + 1)) in
  let pos = ref 0 in
  let rec blocks () =
    let remaining = n - !pos in
    let len = min 65535 remaining in
    let final = if !pos + len >= n then 1 else 0 in
    Buffer.add_char buf (Char.chr final);
    (* BFINAL in bit 0, BTYPE=00, then byte align: the
       header byte is exactly the final flag. *)
    Buffer.add_char buf (Char.chr (len land 0xff));
    Buffer.add_char buf (Char.chr ((len lsr 8) land 0xff));
    let nlen = len lxor 0xffff in
    Buffer.add_char buf (Char.chr (nlen land 0xff));
    Buffer.add_char buf (Char.chr ((nlen lsr 8) land 0xff));
    Buffer.add_substring buf data !pos len;
    pos := !pos + len;
    if final = 0 then blocks ()
  in
  blocks ();
  Buffer.contents buf

let deflate data =
  let fixed = deflate_fixed data in
  let stored = deflate_stored data in
  if String.length stored < String.length fixed then stored else fixed

(* GzEncoder default header: 1f 8b 08 00, MTIME 0, XFL
   0, OS 255 (unknown); no name/comment/extra. *)
let gzip_encode data =
  let buf = Buffer.create (String.length data + 64) in
  Buffer.add_string buf "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff";
  Buffer.add_string buf (deflate data);
  let crc, isize = Archive.gzip_trailer ~uncompressed:data in
  let put_le32 v =
    for i = 0 to 3 do
      Buffer.add_char buf
        (Char.chr
           (Int32.to_int
              (Int32.logand (Int32.shift_right_logical v (8 * i)) 0xffl)))
    done
  in
  put_le32 crc;
  put_le32 isize;
  Buffer.contents buf

(* ============================================================ *)
(* 2. RSA PKCS#1 v1.5 SHA-256 verify (aws-lc-rs parameters)     *)
(* ============================================================ *)

(* Bignum in base 2^30 limbs, little-endian, normalized
   (no leading zero limbs; zero is [||]). Products of two
   limbs fit in OCaml's 63-bit int with carry headroom
   when accumulated one product at a time. *)
type bignum = int array

let limb_bits = 30
let limb_mask = (1 lsl limb_bits) - 1

let bignum_normalize a =
  let len = ref (Array.length a) in
  while !len > 0 && a.(!len - 1) = 0 do
    decr len
  done;
  if !len = Array.length a then a else Array.sub a 0 !len

let bignum_of_bytes bytes =
  (* big-endian unsigned *)
  let n = String.length bytes in
  let limbs = Array.make (((n * 8) + limb_bits - 1) / limb_bits + 1) 0 in
  let acc = ref 0 in
  let acc_bits = ref 0 in
  let limb = ref 0 in
  for i = n - 1 downto 0 do
    acc := !acc lor (Char.code bytes.[i] lsl !acc_bits);
    acc_bits := !acc_bits + 8;
    if !acc_bits >= limb_bits then begin
      limbs.(!limb) <- !acc land limb_mask;
      incr limb;
      acc := !acc lsr limb_bits;
      acc_bits := !acc_bits - limb_bits
    end
  done;
  if !acc_bits > 0 then limbs.(!limb) <- !acc;
  bignum_normalize limbs

let bignum_bit_length a =
  if Array.length a = 0 then 0
  else
    let top = a.(Array.length a - 1) in
    let rec bits v acc = if v = 0 then acc else bits (v lsr 1) (acc + 1) in
    ((Array.length a - 1) * limb_bits) + bits top 0

let bignum_compare a b =
  let la = Array.length a and lb = Array.length b in
  if la <> lb then compare la lb
  else
    let rec go i =
      if i < 0 then 0
      else if a.(i) <> b.(i) then compare a.(i) b.(i)
      else go (i - 1)
    in
    go (la - 1)

let bignum_is_odd a = Array.length a > 0 && a.(0) land 1 = 1

(* a - b, requires a >= b *)
let bignum_sub a b =
  let result = Array.copy a in
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bi = if i < Array.length b then b.(i) else 0 in
    let v = result.(i) - bi - !borrow in
    if v < 0 then begin
      result.(i) <- v + (1 lsl limb_bits);
      borrow := 1
    end
    else begin
      result.(i) <- v;
      borrow := 0
    end
  done;
  bignum_normalize result

let bignum_shl_bits a shift =
  if Array.length a = 0 || shift = 0 then a
  else
    let limb_shift = shift / limb_bits in
    let bit_shift = shift mod limb_bits in
    let result =
      Array.make (Array.length a + limb_shift + 1) 0
    in
    for i = 0 to Array.length a - 1 do
      let v = a.(i) lsl bit_shift in
      result.(i + limb_shift) <-
        result.(i + limb_shift) lor (v land limb_mask);
      result.(i + limb_shift + 1) <-
        result.(i + limb_shift + 1) lor (v lsr limb_bits)
    done;
    bignum_normalize result

(* a mod m by binary long division: adequate for verify
   (exponent is small; the squarings dominate). *)
let bignum_mod a m =
  if bignum_compare a m < 0 then a
  else
    let shift = bignum_bit_length a - bignum_bit_length m in
    let rec go rem shift =
      if shift < 0 then rem
      else
        let shifted = bignum_shl_bits m shift in
        let rem =
          if bignum_compare rem shifted >= 0 then bignum_sub rem shifted
          else rem
        in
        go rem (shift - 1)
    in
    go a shift

let bignum_mul a b =
  if Array.length a = 0 || Array.length b = 0 then [||]
  else
    let result = Array.make (Array.length a + Array.length b) 0 in
    for i = 0 to Array.length a - 1 do
      let carry = ref 0 in
      for j = 0 to Array.length b - 1 do
        let idx = i + j in
        let v = result.(idx) + (a.(i) * b.(j)) + !carry in
        result.(idx) <- v land limb_mask;
        carry := v lsr limb_bits
      done;
      let idx = i + Array.length b in
      result.(idx) <- result.(idx) + !carry
    done;
    bignum_normalize result

let bignum_modmul a b m = bignum_mod (bignum_mul a b) m

(* Square-and-multiply over exponent bits, MSB first. *)
let bignum_modexp base exponent modulus =
  let bits = bignum_bit_length exponent in
  let result = ref (bignum_mod (bignum_of_bytes "\x01") modulus) in
  let base = bignum_mod base modulus in
  for i = bits - 1 downto 0 do
    result := bignum_modmul !result !result modulus;
    let limb = exponent.(i / limb_bits) in
    if limb lsr (i mod limb_bits) land 1 = 1 then
      result := bignum_modmul !result base modulus
  done;
  !result

let bignum_to_bytes_padded a length =
  let out = Bytes.make length '\000' in
  let pos = ref (length - 1) in
  let acc = ref 0 in
  let acc_bits = ref 0 in
  for i = 0 to Array.length a - 1 do
    acc := !acc lor (a.(i) lsl !acc_bits);
    acc_bits := !acc_bits + limb_bits;
    while !acc_bits >= 8 && !pos >= 0 do
      Bytes.set out !pos (Char.chr (!acc land 0xff));
      decr pos;
      acc := !acc lsr 8;
      acc_bits := !acc_bits - 8
    done
  done;
  if !acc_bits > 0 && !pos >= 0 then
    Bytes.set out !pos (Char.chr (!acc land 0xff));
  Bytes.to_string out

(* ---- DER / SPKI parsing ---- *)

type der_error =
  | Der_truncated
  | Der_bad_tag of int
  | Der_bad_length
  | Der_trailing_data
  | Der_bad_oid
  | Der_bad_bit_string
  | Der_bad_integer

let der_error_display = function
  | Der_truncated -> "DER truncated"
  | Der_bad_tag tag -> Printf.sprintf "unexpected DER tag %d" tag
  | Der_bad_length -> "invalid DER length"
  | Der_trailing_data -> "trailing data after DER value"
  | Der_bad_oid -> "not an rsaEncryption OID"
  | Der_bad_bit_string -> "invalid BIT STRING"
  | Der_bad_integer -> "invalid INTEGER"

exception Der_fail of der_error

(* One TLV: returns (tag, content, rest_offset). Lengths
   are short form or long form with up to 4 length bytes;
   indefinite length is not DER and rejects. *)
let der_read data offset =
  let n = String.length data in
  if offset + 2 > n then raise (Der_fail Der_truncated);
  let tag = Char.code data.[offset] in
  let first_len = Char.code data.[offset + 1] in
  let header_len, length =
    if first_len < 0x80 then (2, first_len)
    else
      let count = first_len land 0x7f in
      if count = 0 || count > 4 then raise (Der_fail Der_bad_length);
      if offset + 2 + count > n then raise (Der_fail Der_truncated);
      let length = ref 0 in
      for i = 0 to count - 1 do
        length := (!length lsl 8) lor Char.code data.[offset + 2 + i]
      done;
      (* DER requires the shortest length encoding. *)
      if !length < 0x80 then raise (Der_fail Der_bad_length);
      (2 + count, !length)
  in
  if offset + header_len + length > n then
    raise (Der_fail Der_truncated);
  ( tag,
    String.sub data (offset + header_len) length,
    offset + header_len + length )

let der_expect data offset expected_tag =
  let tag, content, next = der_read data offset in
  if tag <> expected_tag then raise (Der_fail (Der_bad_tag tag));
  (content, next)

(* rsaEncryption OID 1.2.840.113549.1.1.1 content bytes. *)
let rsa_encryption_oid =
  "\x2a\x86\x48\x86\xf7\x0d\x01\x01\x01"

type rsa_public_key = { modulus : bignum; exponent : bignum;
                        modulus_bytes : int }

(* SubjectPublicKeyInfo ::= SEQUENCE { algorithm
   AlgorithmIdentifier, subjectPublicKey BIT STRING }
   AlgorithmIdentifier ::= SEQUENCE { rsaEncryption OID,
   NULL } RSAPublicKey ::= SEQUENCE { modulus INTEGER,
   publicExponent INTEGER }. Integers are unsigned:
   a leading 0x00 is stripped, a set high bit without it
   is a negative integer and rejects. *)
let parse_spki_rsa der =
  try
    let outer, next = der_expect der 0 0x30 in
    if next <> String.length der then raise (Der_fail Der_trailing_data);
    let algorithm, after_algorithm = der_expect outer 0 0x30 in
    let oid, after_oid = der_expect algorithm 0 0x06 in
    if oid <> rsa_encryption_oid then raise (Der_fail Der_bad_oid);
    let null_content, after_null = der_expect algorithm after_oid 0x05 in
    if null_content <> "" || after_null <> String.length algorithm then
      raise (Der_fail Der_bad_oid);
    let bit_string, after_bits = der_expect outer after_algorithm 0x03 in
    if after_bits <> String.length outer then
      raise (Der_fail Der_trailing_data);
    if String.length bit_string = 0 || bit_string.[0] <> '\000' then
      raise (Der_fail Der_bad_bit_string);
    let key_der =
      String.sub bit_string 1 (String.length bit_string - 1)
    in
    let key_seq, after_key = der_expect key_der 0 0x30 in
    if after_key <> String.length key_der then
      raise (Der_fail Der_trailing_data);
    let read_integer offset =
      let content, next = der_expect key_seq offset 0x02 in
      if String.length content = 0 then raise (Der_fail Der_bad_integer);
      let content =
        if content.[0] = '\000' then begin
          if String.length content = 1 then content
          else if Char.code content.[1] land 0x80 = 0 then
            raise (Der_fail Der_bad_integer)
          else String.sub content 1 (String.length content - 1)
        end
        else if Char.code content.[0] land 0x80 <> 0 then
          raise (Der_fail Der_bad_integer)
        else content
      in
      (content, next)
    in
    let modulus_bytes_str, after_modulus = read_integer 0 in
    let exponent_bytes_str, after_exponent = read_integer after_modulus in
    if after_exponent <> String.length key_seq then
      raise (Der_fail Der_trailing_data);
    Ok
      { modulus = bignum_of_bytes modulus_bytes_str;
        exponent = bignum_of_bytes exponent_bytes_str;
        modulus_bytes = String.length modulus_bytes_str }
  with Der_fail err -> Error err

(* RSA_PKCS1_2048_8192_SHA256 parameter gate: modulus
   2048..8192 bits, exponent odd and >= 3 and < modulus. *)
let rsa_key_acceptable key =
  let bits = bignum_bit_length key.modulus in
  bits >= 2048 && bits <= 8192
  && bignum_is_odd key.exponent
  && bignum_compare key.exponent (bignum_of_bytes "\x03") >= 0
  && bignum_compare key.exponent key.modulus < 0

type rsa_verify_error =
  | Rsa_bad_key of der_error
  | Rsa_key_parameters
  | Rsa_bad_signature_length
  | Rsa_signature_out_of_range
  | Rsa_padding_mismatch

let rsa_verify_error_display = function
  | Rsa_bad_key err -> der_error_display err
  | Rsa_key_parameters -> "RSA key outside 2048..8192-bit parameters"
  | Rsa_bad_signature_length -> "signature length != modulus length"
  | Rsa_signature_out_of_range -> "signature representative >= modulus"
  | Rsa_padding_mismatch -> "PKCS#1 v1.5 encoded message mismatch"

let hex_to_bytes hex =
  let n = String.length hex in
  let buf = Buffer.create (n / 2) in
  let value c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else Char.code c - Char.code 'A' + 10
  in
  for i = 0 to n / 2 - 1 do
    Buffer.add_char buf
      (Char.chr ((value hex.[2 * i] lsl 4) lor value hex.[(2 * i) + 1]))
  done;
  Buffer.contents buf

(* verify_digest_sig: EM = s^e mod n must equal
   00 01 FF..FF 00 || DigestInfo(SHA-256) || SHA256(msg)
   exactly, PS at least 8 bytes of 0xff. The comparison
   folds over every byte. *)
let rsa_pkcs1_sha256_verify ~spki_der ~message ~signature =
  match parse_spki_rsa spki_der with
  | Error err -> Error (Rsa_bad_key err)
  | Ok key ->
      if not (rsa_key_acceptable key) then Error Rsa_key_parameters
      else if String.length signature <> key.modulus_bytes then
        Error Rsa_bad_signature_length
      else
        let s = bignum_of_bytes signature in
        if bignum_compare s key.modulus >= 0 then
          Error Rsa_signature_out_of_range
        else
          let em =
            bignum_to_bytes_padded
              (bignum_modexp s key.exponent key.modulus)
              key.modulus_bytes
          in
          let digest = hex_to_bytes (Bundle.sha256_hex message) in
          let tail = Archive.sha256_digest_info_prefix ^ digest in
          let k = key.modulus_bytes in
          let ps_len = k - String.length tail - 3 in
          if ps_len < 8 then Error Rsa_padding_mismatch
          else
            let expected =
              "\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ tail
            in
            let diff = ref 0 in
            for i = 0 to k - 1 do
              diff :=
                !diff lor (Char.code em.[i] lxor Char.code expected.[i])
            done;
            if !diff = 0 then Ok () else Error Rsa_padding_mismatch

(* SPKI arrives base64-encoded in the signing-key
   response (<= 16KiB, checked in round 13). *)
let rsa_verify_spki_base64 ~spki_base64 ~message ~signature =
  match Fs_image.base64_decode spki_base64 with
  | Error _ -> Error (Rsa_bad_key Der_bad_bit_string)
  | Ok der -> rsa_pkcs1_sha256_verify ~spki_der:der ~message ~signature

(* ============================================================ *)
(* 3. Crate-goldens render/compare precision                    *)
(* ============================================================ *)

(* insta .snap rendering: header block between --- lines
   (source, assertion_line, expression, ...), blank line,
   body. A multiline expression is rendered as a YAML
   block scalar indented two spaces under "expression: |"
   style keying in newer insta; the header parser in
   Codex_crate_goldens reads both. Render here emits the
   canonical single-line form and refuses expressions
   that would need block form, so a render/parse round
   trip is byte-stable for the registered surfaces. *)
let snap_render ~source ~expression ~body =
  if String.contains expression '\n' then None
  else
    Some
      (Printf.sprintf "---\nsource: %s\nexpression: %s\n---\n%s" source
         expression body)

(* Body compare is exact bytes after the header block;
   a trailing newline difference is a real diff (insta
   writes the body as-is). CRLF in the stored file is
   normalized by git checkout, not by insta: compare
   flags it instead of silently equating. *)
type snap_compare =
  | Snap_equal
  | Snap_body_differs of { first_diff_offset : int }
  | Snap_header_differs
  | Snap_crlf_body

let snap_compare ~expected ~actual =
  let expected_body =
    Option.value (Goldens.snap_body expected) ~default:expected
  in
  let actual_body =
    Option.value (Goldens.snap_body actual) ~default:actual
  in
  if String.contains expected_body '\r' || String.contains actual_body '\r'
  then Snap_crlf_body
  else if expected_body = actual_body then
    if expected = actual then Snap_equal else Snap_header_differs
  else
    let rec first_diff i =
      if
        i >= String.length expected_body
        || i >= String.length actual_body
        || expected_body.[i] <> actual_body.[i]
      then i
      else first_diff (i + 1)
    in
    Snap_body_differs { first_diff_offset = first_diff 0 }

(* Pending .snap.new acceptance: INSTA_UPDATE=always /
   cargo insta accept renames .snap.new over .snap;
   a .snap.new with no .snap is a new snapshot, with an
   identical body it is stale and deleted without
   touching the accepted file. *)
type snap_new_decision =
  | Snap_new_create
  | Snap_new_replace
  | Snap_new_stale_delete

let snap_new_decision ~existing ~pending =
  match existing with
  | None -> Snap_new_create
  | Some existing ->
      if Goldens.snap_body existing = Goldens.snap_body pending then
        Snap_new_stale_delete
      else Snap_new_replace

(* Codec precision edges as executable checks for the
   byte-verify pass: distance == produced length is
   legal, distance 32768 needs a full window, length
   258 uses code 285, stored LEN 65535 splits, gzip
   ISIZE wraps mod 2^32 (Archive.gzip_trailer). *)
let codec_precision_edges =
  [ ("distance_equals_produced", "legal");
    ("distance_32768_full_window", "legal");
    ("length_258_code_285", "no extra bits");
    ("length_257_code_284_extra_31", "5 extra bits");
    ("stored_len_65535", "single block");
    ("stored_len_65536", "two blocks");
    ("gzip_isize_wraps_mod_2_32", "trailer");
    ("rsa_ps_min_8_bytes", "em >= 11 + digestinfo");
    ("rsa_exponent_even", "rejected");
    ("rsa_modulus_2047_bits", "rejected") ]
