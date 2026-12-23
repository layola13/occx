(* tar / gzip / DEFLATE codec semantics (round 7, transcription
   only).
   Upstream call sites (codex 52baeae) and the crates they pin in
   codex-rs/Cargo.toml: tar =0.4.45 (default-features = false) and
   flate2 1.1.8 (default rust_backend, i.e. miniz_oxide).
   - codex-rs/feedback/src/rollout_archive.rs: tar::Builder over
     flate2::write::GzEncoder(Compression::default()) writing
     "rollouts.tar.gz" (application/gzip); each entry is
     tar::Header::new_gnu() with set_size, set_mode(0o600),
     set_mtime(0), set_entry_type(EntryType::Regular), appended via
     append_data; filename sanitisation and the
     custom-rollout-<index>.jsonl renaming live in append_rollout.
   - codex-rs/feedback/src/upload.rs: GzEncoder(Compression::fast())
     for the Sentry envelope, with the raw-envelope fallback when
     gzip does not shrink the body, and the 0x1f 0x8b magic sniff
     for Content-Encoding: gzip.
   - codex-rs/feedback/src/archive.rs: BudgetWriter (FileTooLarge
     with a caller-supplied message, checked before writing).
   - codex-rs/plugin-materialization/src/plugin_bundle_archive.rs:
     pack via Builder + GzEncoder(Compression::default()) with
     append_dir / append_path_with_name in sorted order behind a
     SizeLimitedBuffer; unpack via GzDecoder + tar::Archive::entries,
     entry.header().entry_type() classification (is_dir / is_file /
     is_hard_link / is_symlink / unsupported), checked_tar_output_path
     escape rejection, and a total extracted-size budget.
   - Tests upstream additionally read archives back with
     flate2::read::GzDecoder + tar::Archive::unpack (feedback and
     plugin suites), so the decoder side must accept what other
     tar/gzip writers emit: ustar, GNU (longname/longlink, sparse,
     base-256 numerics), pax extended/global headers, multi-member
     gzip only through MultiGzDecoder (plain GzDecoder stops after
     the first member), and every DEFLATE block form.
   The wire formats are therefore transcribed from the specifications
   those crates implement: POSIX ustar + GNU tar extensions + pax
   (IEEE 1003.1 header layout, checksum, sparse maps), RFC 1952
   (gzip member header/trailer, CRC32, ISIZE), RFC 1951 (DEFLATE
   stored/fixed/dynamic blocks, LZ77 length/distance codes), and
   RFC 1950 (zlib wrapper, Adler-32) for the raw-deflate surfaces.
   Reuse (iron rule): ococ has no tar reader/writer and no inflate;
   its only gzip code is the stored-block stream in
   lib/http_server.ml (the gzip_stream functions), whose CRC32 table/update
   (polynomial 0xedb88320, reflected) and stored-block framing are
   carried over here unchanged in shape, and the Adler-32 loop from
   the same file's deflate_body. Everything with codex semantics
   (entry classification, filename rules, budgets, error wording)
   is re-transcribed from the upstream call sites above; no dune
   dependency on the ococ library. Encoder choices the formats
   leave open (LZ77 match search, block splitting, Huffman length
   limiting) produce spec-valid streams at the flate2 level
   mapping (none=0, fast=1, default=6, best=9); they are not
   claimed byte-identical to miniz_oxide's encoder. *)

(* ================= errors =======================================
   Classification mirrors how the upstream crates surface failures
   as io::Error: tar errors are InvalidData with the crate's
   message, flate2/miniz_oxide errors are InvalidData "corrupt
   deflate stream" family, budget overruns are FileTooLarge.
   The variant is the classification; the string is the wording. *)

type codec_error =
  | Invalid_data of string (* io::ErrorKind::InvalidData *)
  | Unexpected_eof of string (* io::ErrorKind::UnexpectedEof *)
  | File_too_large of string (* io::ErrorKind::FileTooLarge *)
  | Invalid_input of string (* io::ErrorKind::InvalidInput *)

let error_message = function
  | Invalid_data m | Unexpected_eof m | File_too_large m | Invalid_input m -> m

let error_kind_name = function
  | Invalid_data _ -> "InvalidData"
  | Unexpected_eof _ -> "UnexpectedEof"
  | File_too_large _ -> "FileTooLarge"
  | Invalid_input _ -> "InvalidInput"

type 'a codec_result = ('a, codec_error) result

let invalid_data m = Error (Invalid_data m)
let unexpected_eof m = Error (Unexpected_eof m)

(* ================= CRC32 / Adler-32 ==============================
   CRC32 table/update carried from ococ lib/http_server.ml
   (gzip_stream): reflected polynomial 0xedb88320, init/final XOR
   all-ones. Adler-32 loop from the same file's deflate_body
   (modulus 65521, initial a=1). *)

let crc32_table =
  Array.init 256 (fun i ->
      let c = ref (Int32.of_int i) in
      for _ = 1 to 8 do
        c :=
          if Int32.logand !c 1l <> 0l then
            Int32.logxor 0xedb88320l (Int32.shift_right_logical !c 1)
          else Int32.shift_right_logical !c 1
      done;
      !c)

(* Running CRC in the ococ shape: [crc32_update crc text] where the
   initial crc is 0 and the result is the finished CRC of all text
   fed so far (the complement is applied inside, per call). *)
let crc32_update crc text =
  let crc = ref (Int32.lognot crc) in
  String.iter
    (fun ch ->
      let idx =
        Int32.to_int
          (Int32.logand (Int32.logxor !crc (Int32.of_int (Char.code ch))) 0xffl)
      in
      crc :=
        Int32.logxor crc32_table.(idx) (Int32.shift_right_logical !crc 8))
    text;
  Int32.lognot !crc

let crc32 text = crc32_update 0l text

let adler32_update adler text =
  let a = ref (adler land 0xffff) and b = ref ((adler lsr 16) land 0xffff) in
  (* NMAX-style chunking is an optimisation only; the recurrence is
     a += byte, b += a, both mod 65521 (RFC 1950). *)
  String.iter
    (fun c ->
      a := (!a + Char.code c) mod 65521;
      b := (!b + !a) mod 65521)
    text;
  (!b lsl 16) lor !a

let adler32 text = adler32_update 1 text

(* ================= little-endian helpers ========================= *)

let get_u16le s off =
  Char.code s.[off] lor (Char.code s.[off + 1] lsl 8)

let get_u32le s off =
  Int32.logor (Int32.of_int (Char.code s.[off]))
    (Int32.logor
       (Int32.shift_left (Int32.of_int (Char.code s.[off + 1])) 8)
       (Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code s.[off + 2])) 16)
          (Int32.shift_left (Int32.of_int (Char.code s.[off + 3])) 24)))

let add_u16le buf v =
  Buffer.add_char buf (Char.chr (v land 0xff));
  Buffer.add_char buf (Char.chr ((v lsr 8) land 0xff))

let add_u32le buf v =
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical v (8 * i)) 0xffl)))
  done

(* ================= DEFLATE (RFC 1951) ============================
   Bit order: bits are packed LSB-first within bytes; Huffman codes
   are packed starting with the most-significant bit of the code.
   Blocks: BFINAL (1 bit), BTYPE (2 bits): 00 stored, 01 fixed
   Huffman, 10 dynamic Huffman, 11 reserved (error). *)

(* Length codes 257..285: base length and extra bits. Code 284 has
   base 227 with 5 extra bits (227..257 would overlap 285); code
   285 is length 258 with no extra bits. Codes 286, 287 are invalid. *)
let length_base =
  [|
    3; 4; 5; 6; 7; 8; 9; 10; 11; 13; 15; 17; 19; 23; 27; 31; 35; 43; 51; 59;
    67; 83; 99; 115; 131; 163; 195; 227; 258;
  |]

let length_extra =
  [|
    0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 2; 2; 3; 3; 3; 3; 4; 4; 4; 4; 5;
    5; 5; 5; 0;
  |]

(* Distance codes 0..29: base distance and extra bits. Codes 30, 31
   are invalid. Maximum distance 32768 (the window size). *)
let distance_base =
  [|
    1; 2; 3; 4; 5; 7; 9; 13; 17; 25; 33; 49; 65; 97; 129; 193; 257; 385; 513;
    769; 1025; 1537; 2049; 3073; 4097; 6145; 8193; 12289; 16385; 24577;
  |]

let distance_extra =
  [|
    0; 0; 0; 0; 1; 1; 2; 2; 3; 3; 4; 4; 5; 5; 6; 6; 7; 7; 8; 8; 9; 9; 10; 10;
    11; 11; 12; 12; 13; 13;
  |]

let deflate_window_size = 32768
let deflate_max_match = 258
let deflate_min_match = 3

(* Fixed Huffman code lengths (RFC 1951 section 3.2.6):
   literal/length 0-143: 8, 144-255: 9, 256-279: 7, 280-287: 8;
   distance 0-31: 5 (30, 31 never occur). *)
let fixed_lit_lengths =
  Array.init 288 (fun i ->
      if i < 144 then 8 else if i < 256 then 9 else if i < 280 then 7 else 8)

let fixed_dist_lengths = Array.make 32 5

(* Order in which code-length code lengths are stored in a dynamic
   block header (RFC 1951 section 3.2.7). *)
let code_length_order =
  [| 16; 17; 18; 0; 8; 7; 9; 6; 10; 5; 11; 4; 12; 3; 13; 2; 14; 1; 15 |]

(* --- bit reader (LSB-first) --- *)

type bit_reader = {
  br_data : string;
  br_len : int;
  mutable br_pos : int; (* byte position of next unread byte *)
  mutable br_bitbuf : int; (* pending bits, LSB = next *)
  mutable br_bitcnt : int;
}

let bit_reader_create data offset =
  { br_data = data; br_len = String.length data; br_pos = offset;
    br_bitbuf = 0; br_bitcnt = 0 }

let bit_reader_fill br need =
  while br.br_bitcnt < need && br.br_pos < br.br_len do
    br.br_bitbuf <-
      br.br_bitbuf lor (Char.code br.br_data.[br.br_pos] lsl br.br_bitcnt);
    br.br_pos <- br.br_pos + 1;
    br.br_bitcnt <- br.br_bitcnt + 8
  done

(* Read [n] bits (0..16). Running past the end is UnexpectedEof,
   matching miniz_oxide surfacing a truncated stream. *)
let read_bits br n =
  if n = 0 then Ok 0
  else begin
    bit_reader_fill br n;
    if br.br_bitcnt < n then
      unexpected_eof "unexpected end of file"
    else begin
      let v = br.br_bitbuf land ((1 lsl n) - 1) in
      br.br_bitbuf <- br.br_bitbuf lsr n;
      br.br_bitcnt <- br.br_bitcnt - n;
      Ok v
    end
  end

(* Discard bits up to the next byte boundary (stored blocks and the
   end of the final block). Returns the byte offset just past the
   last consumed byte. *)
let bit_reader_align br =
  let drop = br.br_bitcnt mod 8 in
  br.br_bitbuf <- br.br_bitbuf lsr drop;
  br.br_bitcnt <- br.br_bitcnt - drop;
  br.br_pos - (br.br_bitcnt / 8)

let bit_reader_byte_pos br = br.br_pos - (br.br_bitcnt / 8)

(* --- canonical Huffman decode table ---
   Built from code lengths exactly as zlib's inflate_table:
   oversubscribed length sets are an error; an incomplete set is
   an error except for the single-code (and empty distance) cases
   zlib permits, which miniz_oxide also accepts. *)

type huffman = {
  hf_counts : int array; (* number of codes per length, 1..15 *)
  hf_symbols : int array; (* symbols sorted by (length, symbol) *)
  hf_max_len : int;
}

let huffman_build lengths =
  let counts = Array.make 16 0 in
  Array.iter (fun l -> if l > 0 then counts.(l) <- counts.(l) + 1) lengths;
  let total = Array.fold_left ( + ) 0 counts in
  if total = 0 then
    (* No codes at all: only legal for a distance table that is
       never used; represented as an empty table and rejected at
       decode time if a symbol is actually read. *)
    Ok { hf_counts = counts; hf_symbols = [||]; hf_max_len = 0 }
  else begin
    (* Kraft check, zlib style: left starts at 1 and doubles per
       length; going negative means oversubscribed. *)
    let left = ref 1 in
    let oversubscribed = ref false in
    for len = 1 to 15 do
      left := (!left lsl 1) - counts.(len);
      if !left < 0 then oversubscribed := true
    done;
    if !oversubscribed then
      invalid_data "corrupt deflate stream: oversubscribed Huffman code"
    else if !left > 0 && total <> 1 then
      invalid_data "corrupt deflate stream: incomplete Huffman code"
    else begin
      let offsets = Array.make 16 0 in
      for len = 1 to 14 do
        offsets.(len + 1) <- offsets.(len) + counts.(len)
      done;
      let symbols = Array.make total 0 in
      Array.iteri
        (fun sym len ->
          if len > 0 then begin
            symbols.(offsets.(len)) <- sym;
            offsets.(len) <- offsets.(len) + 1
          end)
        lengths;
      let max_len = ref 15 in
      while !max_len > 0 && counts.(!max_len) = 0 do
        decr max_len
      done;
      Ok { hf_counts = counts; hf_symbols = symbols; hf_max_len = !max_len }
    end
  end

(* Decode one symbol, one bit at a time (puff.c algorithm): the
   code accumulates MSB-first while first/index walk the canonical
   ordering. *)
let huffman_decode br hf =
  if hf.hf_max_len = 0 then
    invalid_data "corrupt deflate stream: missing Huffman code"
  else begin
    let code = ref 0 and first = ref 0 and index = ref 0 in
    let result = ref None in
    let len = ref 1 in
    while !result = None && !len <= 15 do
      match read_bits br 1 with
      | Error e -> result := Some (Error e)
      | Ok bit ->
          code := !code lor bit;
          let count = hf.hf_counts.(!len) in
          if !code - !first < count then
            result := Some (Ok hf.hf_symbols.(!index + (!code - !first)))
          else begin
            index := !index + count;
            first := (!first + count) lsl 1;
            code := !code lsl 1;
            incr len
          end
    done;
    match !result with
    | Some r -> r
    | None -> invalid_data "corrupt deflate stream: invalid Huffman code"
  end

(* --- DEFLATE decode --- *)

type deflate_decode_result = {
  dd_output : string;
  dd_consumed : int; (* bytes of input consumed, byte-aligned *)
  dd_blocks : int;
}

(* Decode a raw DEFLATE stream starting at [offset]. [max_output]
   caps the produced bytes (FileTooLarge past the cap, checked
   before materialising a match copy) so untrusted plugin/feedback
   archives cannot expand without bound; [window] supplies up to
   32 KiB of history preceding the stream (zlib dictionary shape),
   distances may reach into it. *)
let deflate_decode ?(offset = 0) ?max_output ?(window = "") data =
  let br = bit_reader_create data offset in
  let out = Buffer.create 8192 in
  Buffer.add_string out window;
  let window_len = String.length window in
  let produced () = Buffer.length out - window_len in
  let check_budget extra =
    match max_output with
    | Some cap when produced () + extra > cap ->
        Error
          (File_too_large
             "decoded output exceeds the size limit")
    | _ -> Ok ()
  in
  let decode_stored () =
    let start = bit_reader_align br in
    if start + 4 > br.br_len then unexpected_eof "unexpected end of file"
    else begin
      let len = get_u16le data start in
      let nlen = get_u16le data (start + 2) in
      if len <> (lnot nlen land 0xffff) then
        invalid_data "corrupt deflate stream: invalid stored block length"
      else if start + 4 + len > br.br_len then
        unexpected_eof "unexpected end of file"
      else
        match check_budget len with
        | Error e -> Error e
        | Ok () ->
            Buffer.add_substring out data (start + 4) len;
            br.br_pos <- start + 4 + len;
            br.br_bitbuf <- 0;
            br.br_bitcnt <- 0;
            Ok ()
    end
  in
  let rec decode_compressed lit_hf dist_hf =
    match huffman_decode br lit_hf with
    | Error e -> Error e
    | Ok sym when sym < 256 -> (
        match check_budget 1 with
        | Error e -> Error e
        | Ok () ->
            Buffer.add_char out (Char.chr sym);
            decode_compressed lit_hf dist_hf)
    | Ok 256 -> Ok () (* end of block *)
    | Ok sym when sym <= 285 -> (
        let li = sym - 257 in
        match read_bits br length_extra.(li) with
        | Error e -> Error e
        | Ok extra -> (
            let length = length_base.(li) + extra in
            match huffman_decode br dist_hf with
            | Error e -> Error e
            | Ok dsym when dsym > 29 ->
                invalid_data
                  "corrupt deflate stream: invalid distance code"
            | Ok dsym -> (
                match read_bits br distance_extra.(dsym) with
                | Error e -> Error e
                | Ok dextra -> (
                    let dist = distance_base.(dsym) + dextra in
                    if dist > Buffer.length out then
                      invalid_data
                        "corrupt deflate stream: distance too far back"
                    else
                      match check_budget length with
                      | Error e -> Error e
                      | Ok () ->
                          (* Overlapping copy: byte by byte from
                             [dist] back, so runs repeat. *)
                          let start = Buffer.length out - dist in
                          for i = 0 to length - 1 do
                            Buffer.add_char out
                              (Buffer.nth out (start + i))
                          done;
                          decode_compressed lit_hf dist_hf))))
    | Ok _ ->
        invalid_data "corrupt deflate stream: invalid literal/length code"
  in
  let decode_dynamic () =
    match read_bits br 5 with
    | Error e -> Error e
    | Ok hlit_field -> (
        match read_bits br 5 with
        | Error e -> Error e
        | Ok hdist_field -> (
            match read_bits br 4 with
            | Error e -> Error e
            | Ok hclen_field ->
                let hlit = hlit_field + 257 in
                let hdist = hdist_field + 1 in
                let hclen = hclen_field + 4 in
                if hlit > 286 || hdist > 32 then
                  invalid_data
                    "corrupt deflate stream: too many length or distance symbols"
                else begin
                  let cl_lengths = Array.make 19 0 in
                  let rec read_cl i =
                    if i >= hclen then Ok ()
                    else
                      match read_bits br 3 with
                      | Error e -> Error e
                      | Ok v ->
                          cl_lengths.(code_length_order.(i)) <- v;
                          read_cl (i + 1)
                  in
                  match read_cl 0 with
                  | Error e -> Error e
                  | Ok () -> (
                      match huffman_build cl_lengths with
                      | Error e -> Error e
                      | Ok cl_hf ->
                          let lengths = Array.make (hlit + hdist) 0 in
                          let rec read_lengths i =
                            if i >= hlit + hdist then Ok ()
                            else
                              match huffman_decode br cl_hf with
                              | Error e -> Error e
                              | Ok sym when sym < 16 ->
                                  lengths.(i) <- sym;
                                  read_lengths (i + 1)
                              | Ok 16 -> (
                                  (* copy previous length 3-6 times *)
                                  if i = 0 then
                                    invalid_data
                                      "corrupt deflate stream: repeat with no previous length"
                                  else
                                    match read_bits br 2 with
                                    | Error e -> Error e
                                    | Ok extra ->
                                        let repeat = extra + 3 in
                                        if i + repeat > hlit + hdist then
                                          invalid_data
                                            "corrupt deflate stream: repeat overruns lengths"
                                        else begin
                                          for k = 0 to repeat - 1 do
                                            lengths.(i + k) <- lengths.(i - 1)
                                          done;
                                          read_lengths (i + repeat)
                                        end)
                              | Ok 17 -> (
                                  match read_bits br 3 with
                                  | Error e -> Error e
                                  | Ok extra ->
                                      let repeat = extra + 3 in
                                      if i + repeat > hlit + hdist then
                                        invalid_data
                                          "corrupt deflate stream: repeat overruns lengths"
                                      else read_lengths (i + repeat))
                              | Ok 18 -> (
                                  match read_bits br 7 with
                                  | Error e -> Error e
                                  | Ok extra ->
                                      let repeat = extra + 11 in
                                      if i + repeat > hlit + hdist then
                                        invalid_data
                                          "corrupt deflate stream: repeat overruns lengths"
                                      else read_lengths (i + repeat))
                              | Ok _ ->
                                  invalid_data
                                    "corrupt deflate stream: invalid code length symbol"
                          in
                          match read_lengths 0 with
                          | Error e -> Error e
                          | Ok () ->
                              if lengths.(256) = 0 then
                                invalid_data
                                  "corrupt deflate stream: missing end-of-block code"
                              else begin
                                let lit_lengths =
                                  Array.sub lengths 0 hlit
                                in
                                let dist_lengths =
                                  Array.sub lengths hlit hdist
                                in
                                (* zlib: a single distance code of
                                   length 1 with the other unused is
                                   incomplete-but-accepted; an all-zero
                                   distance table is accepted only if
                                   no match occurs (huffman_build
                                   empty case). Two or more incomplete
                                   is rejected there. *)
                                match huffman_build lit_lengths with
                                | Error e -> Error e
                                | Ok lit_hf -> (
                                    match huffman_build dist_lengths with
                                    | Error e -> Error e
                                    | Ok dist_hf ->
                                        decode_compressed lit_hf dist_hf)
                              end)
                end))
  in
  let rec blocks count =
    match read_bits br 1 with
    | Error e -> Error e
    | Ok bfinal -> (
        match read_bits br 2 with
        | Error e -> Error e
        | Ok btype -> (
            let step =
              match btype with
              | 0 -> decode_stored ()
              | 1 -> (
                  match huffman_build fixed_lit_lengths with
                  | Error e -> Error e
                  | Ok lit_hf -> (
                      match huffman_build fixed_dist_lengths with
                      | Error e -> Error e
                      | Ok dist_hf -> decode_compressed lit_hf dist_hf))
              | 2 -> decode_dynamic ()
              | _ ->
                  invalid_data "corrupt deflate stream: invalid block type"
            in
            match step with
            | Error e -> Error e
            | Ok () ->
                if bfinal = 1 then Ok (count + 1) else blocks (count + 1)))
  in
  match blocks 0 with
  | Error e -> Error e
  | Ok nblocks ->
      let consumed = bit_reader_align br - offset in
      let full = Buffer.contents out in
      Ok
        {
          dd_output =
            String.sub full window_len (String.length full - window_len);
          dd_consumed = consumed;
          dd_blocks = nblocks;
        }

(* --- DEFLATE encode ---
   flate2 Compression mapping: none=0, fast=1, default=6, best=9;
   levels are clamped to 0..9 as Compression::new does. Level 0 is
   stored blocks only. Other levels run an LZ77 hash-chain search
   (zlib configuration table shape: good/lazy/nice/chain per level)
   and emit, per block, whichever of stored/fixed/dynamic is
   smallest by exact bit accounting. *)

type compression_level = int

let compression_none = 0
let compression_fast = 1
let compression_default = 6
let compression_best = 9

let compression_clamp level = max 0 (min 9 level)

(* zlib deflate_slow/fast configuration: (good, max_lazy, nice,
   max_chain) for levels 1..9. *)
let level_config =
  [|
    (0, 0, 0, 0);
    (* 1 *) (4, 4, 8, 4);
    (* 2 *) (4, 16, 32, 32);
    (* 3 *) (4, 6, 32, 32);
    (* 4 *) (4, 4, 16, 256);
    (* 5 *) (8, 16, 32, 256);
    (* 6 *) (8, 16, 128, 256);
    (* 7 *) (8, 32, 128, 256);
    (* 8 *) (32, 128, 258, 1024);
    (* 9 *) (32, 258, 258, 4096);
  |]

type lz_token =
  | Literal of int
  | Match of { length : int; distance : int }

let length_code_of length =
  (* 258 is always code 285, never 284+31. *)
  if length = 258 then (285, 0, 0)
  else begin
    let rec go i =
      if i = 28 || length < length_base.(i + 1) then i else go (i + 1)
    in
    let i = go 0 in
    (257 + i, length - length_base.(i), length_extra.(i))
  end

let distance_code_of distance =
  let rec go i =
    if i = 29 || distance < distance_base.(i + 1) then i else go (i + 1)
  in
  let i = go 0 in
  (i, distance - distance_base.(i), distance_extra.(i))

(* Hash-chain LZ77 over the whole input. Positions are inserted as
   they are consumed (including inside matches, as zlib does for
   levels above fast, so later matches can anchor mid-match). *)
let lz77_tokenize level data =
  let n = String.length data in
  let tokens = ref [] in
  if level = 0 || n < deflate_min_match then begin
    for i = n - 1 downto 0 do
      tokens := Literal (Char.code data.[i]) :: !tokens
    done;
    !tokens
  end
  else begin
    let _good, max_lazy, nice, max_chain = level_config.(level) in
    let hash_bits = 15 in
    let hash_size = 1 lsl hash_bits in
    let head = Array.make hash_size (-1) in
    let prev = Array.make n (-1) in
    let hash_at i =
      let v =
        (Char.code data.[i] lsl 16)
        lor (Char.code data.[i + 1] lsl 8)
        lor Char.code data.[i + 2]
      in
      (v * 0x9e3779b1) lsr (32 - hash_bits) land (hash_size - 1)
    in
    let insert i =
      if i + 2 < n then begin
        let h = hash_at i in
        prev.(i) <- head.(h);
        head.(h) <- i
      end
    in
    let longest_match i =
      if i + deflate_min_match > n then (0, 0)
      else begin
        let max_len = min deflate_max_match (n - i) in
        let best_len = ref 0 and best_dist = ref 0 in
        let candidate = ref (if i + 2 < n then head.(hash_at i) else -1) in
        let chain = ref max_chain in
        while
          !candidate >= 0 && i - !candidate <= deflate_window_size
          && !chain > 0 && !best_len < nice
        do
          let c = !candidate in
          (* Quick reject on the byte past the current best, as
             zlib's longest_match does. *)
          if
            !best_len < max_len
            && data.[c + !best_len] = data.[i + !best_len]
            && data.[c] = data.[i]
            && data.[c + 1] = data.[i + 1]
            && data.[c + 2] = data.[i + 2]
          then begin
            let len = ref deflate_min_match in
            while !len < max_len && data.[c + !len] = data.[i + !len] do
              incr len
            done;
            if !len > !best_len then begin
              best_len := !len;
              best_dist := i - c
            end
          end;
          candidate := prev.(c);
          decr chain
        done;
        if !best_len >= deflate_min_match then (!best_len, !best_dist)
        else (0, 0)
      end
    in
    let i = ref 0 in
    while !i < n do
      let len, dist = longest_match !i in
      (* Lazy evaluation: if a match at i is short enough that a
         longer one might start at i+1, emit a literal instead
         (zlib deflate_slow; skipped past max_lazy). *)
      let use_match =
        if len = 0 then false
        else if len > max_lazy || !i + 1 >= n then true
        else begin
          insert !i;
          let len_next, _ = longest_match (!i + 1) in
          if len_next > len then false else true
        end
      in
      if use_match then begin
        tokens := Match { length = len; distance = dist } :: !tokens;
        for k = 0 to len - 1 do
          insert (!i + k)
        done;
        i := !i + len
      end
      else begin
        tokens := Literal (Char.code data.[!i]) :: !tokens;
        insert !i;
        incr i
      end
    done;
    List.rev !tokens
  end

(* Length-limited Huffman code lengths from frequencies, by
   package-merge (the algorithm zlib's gen_bitlen approximates with
   overflow redistribution; package-merge is exact for the limit).
   Zero-frequency symbols get length 0; a single used symbol gets
   length 1 (the incomplete-code case decoders accept). *)
let huffman_lengths_of_frequencies freq max_len =
  let n = Array.length freq in
  let lengths = Array.make n 0 in
  let used =
    Array.fold_left (fun acc f -> if f > 0 then acc + 1 else acc) 0 freq
  in
  if used = 0 then lengths
  else if used = 1 then begin
    Array.iteri (fun i f -> if f > 0 then lengths.(i) <- 1) freq;
    lengths
  end
  else begin
    (* Package-merge: each item is (weight, symbol list). *)
    let leaves =
      let acc = ref [] in
      Array.iteri (fun i f -> if f > 0 then acc := (f, [ i ]) :: !acc) freq;
      List.sort (fun (a, _) (b, _) -> compare a b) !acc
    in
    let rec package items =
      match items with
      | (w1, s1) :: (w2, s2) :: rest -> (w1 + w2, s1 @ s2) :: package rest
      | _ -> []
    in
    let rec merge a b =
      match (a, b) with
      | [], _ -> b
      | _, [] -> a
      | (w1, _) :: _, (w2, _) :: _ ->
          if w1 <= w2 then List.hd a :: merge (List.tl a) b
          else List.hd b :: merge a (List.tl b)
    in
    let current = ref leaves in
    for _round = 1 to max_len - 1 do
      current := merge leaves (package !current)
    done;
    (* The first 2*used-2 items of the final list determine the
       lengths: each occurrence of a symbol adds one bit. *)
    let take = (2 * used) - 2 in
    let rec count_items items k =
      if k > 0 then
        match items with
        | [] -> ()
        | (_, syms) :: rest ->
            List.iter (fun s -> lengths.(s) <- lengths.(s) + 1) syms;
            count_items rest (k - 1)
    in
    count_items !current take;
    lengths
  end

(* Canonical codes from lengths: returns (code, length) per symbol,
   code already bit-reversed for LSB-first emission. *)
let canonical_codes lengths =
  let bl_count = Array.make 16 0 in
  Array.iter (fun l -> if l > 0 then bl_count.(l) <- bl_count.(l) + 1) lengths;
  let next_code = Array.make 16 0 in
  let code = ref 0 in
  for bits = 1 to 15 do
    code := (!code + bl_count.(bits - 1)) lsl 1;
    next_code.(bits) <- !code
  done;
  let reverse v len =
    let acc = ref 0 in
    for i = 0 to len - 1 do
      acc := (!acc lsl 1) lor ((v lsr i) land 1)
    done;
    !acc
  in
  Array.mapi
    (fun _sym len ->
      if len = 0 then (0, 0)
      else begin
        let c = next_code.(len) in
        next_code.(len) <- c + 1;
        (reverse c len, len)
      end)
    lengths

type bit_writer = {
  bw_buf : Buffer.t;
  mutable bw_bitbuf : int;
  mutable bw_bitcnt : int;
}

let bit_writer_create () =
  { bw_buf = Buffer.create 8192; bw_bitbuf = 0; bw_bitcnt = 0 }

let write_bits bw value nbits =
  if nbits > 0 then begin
    bw.bw_bitbuf <- bw.bw_bitbuf lor (value lsl bw.bw_bitcnt);
    bw.bw_bitcnt <- bw.bw_bitcnt + nbits;
    while bw.bw_bitcnt >= 8 do
      Buffer.add_char bw.bw_buf (Char.chr (bw.bw_bitbuf land 0xff));
      bw.bw_bitbuf <- bw.bw_bitbuf lsr 8;
      bw.bw_bitcnt <- bw.bw_bitcnt - 8
    done
  end

let bit_writer_align bw =
  if bw.bw_bitcnt > 0 then begin
    Buffer.add_char bw.bw_buf (Char.chr (bw.bw_bitbuf land 0xff));
    bw.bw_bitbuf <- 0;
    bw.bw_bitcnt <- 0
  end

let bit_writer_contents bw =
  bit_writer_align bw;
  Buffer.contents bw.bw_buf

let write_stored_block bw ~final data offset len =
  write_bits bw (if final then 1 else 0) 1;
  write_bits bw 0 2;
  bit_writer_align bw;
  add_u16le bw.bw_buf len;
  add_u16le bw.bw_buf (lnot len land 0xffff);
  Buffer.add_substring bw.bw_buf data offset len

(* RLE encoding of a code-length sequence with symbols 16 (copy
   previous 3-6), 17 (zero 3-10), 18 (zero 11-138), zlib style. *)
let rle_code_lengths lengths =
  let n = Array.length lengths in
  let out = ref [] in (* (symbol, extra_value, extra_bits) reversed *)
  let i = ref 0 in
  while !i < n do
    let value = lengths.(!i) in
    let run = ref 1 in
    while !i + !run < n && lengths.(!i + !run) = value do
      incr run
    done;
    if value = 0 then begin
      let remaining = ref !run in
      while !remaining >= 11 do
        let take = min 138 !remaining in
        (* Avoid leaving 1-2 zeros that no symbol can express. *)
        let take =
          if !remaining - take = 1 || !remaining - take = 2 then take - 3
          else take
        in
        out := (18, take - 11, 7) :: !out;
        remaining := !remaining - take
      done;
      if !remaining >= 3 then begin
        out := (17, !remaining - 3, 3) :: !out;
        remaining := 0
      end;
      for _ = 1 to !remaining do
        out := (0, 0, 0) :: !out
      done
    end
    else begin
      out := (value, 0, 0) :: !out;
      let remaining = ref (!run - 1) in
      while !remaining >= 3 do
        let take = min 6 !remaining in
        let take =
          if !remaining - take = 1 || !remaining - take = 2 then take - 3
          else take
        in
        if take >= 3 then begin
          out := (16, take - 3, 2) :: !out;
          remaining := !remaining - take
        end
        else begin
          for _ = 1 to !remaining do
            out := (value, 0, 0) :: !out
          done;
          remaining := 0
        end
      done;
      for _ = 1 to !remaining do
        out := (value, 0, 0) :: !out
      done
    end;
    i := !i + !run
  done;
  List.rev !out

(* Exact bit cost of emitting [tokens] with the given tables,
   excluding the 3-bit block header. *)
let compressed_block_bits tokens lit_lengths dist_lengths =
  let bits = ref lit_lengths.(256) in
  List.iter
    (function
      | Literal sym -> bits := !bits + lit_lengths.(sym)
      | Match { length; distance } ->
          let lcode, _, lextra = length_code_of length in
          let dcode, _, dextra = distance_code_of distance in
          bits :=
            !bits + lit_lengths.(lcode) + lextra + dist_lengths.(dcode)
            + dextra)
    tokens;
  !bits

let emit_compressed_tokens bw tokens lit_codes dist_codes =
  List.iter
    (function
      | Literal sym ->
          let code, len = lit_codes.(sym) in
          write_bits bw code len
      | Match { length; distance } ->
          let lcode, lextra_val, lextra_bits = length_code_of length in
          let code, len = lit_codes.(lcode) in
          write_bits bw code len;
          write_bits bw lextra_val lextra_bits;
          let dcode, dextra_val, dextra_bits = distance_code_of distance in
          let code, len = dist_codes.(dcode) in
          write_bits bw code len;
          write_bits bw dextra_val dextra_bits)
    tokens;
  let code, len = lit_codes.(256) in
  write_bits bw code len

(* Encode one DEFLATE stream. Input is tokenised once and emitted
   as a single compressed block (or stored blocks at level 0 /
   when stored wins), which is format-valid at any size; block
   splitting for streaming flush points is the caller's concern
   (gzip_stream in ococ shows the sync-flush stored shape). *)
let deflate_encode ?(level = compression_default) data =
  let level = compression_clamp level in
  let bw = bit_writer_create () in
  let n = String.length data in
  if level = 0 || n = 0 then begin
    if n = 0 then write_stored_block bw ~final:true data 0 0
    else begin
      let rec go offset =
        let len = min 65535 (n - offset) in
        write_stored_block bw ~final:(offset + len = n) data offset len;
        if offset + len < n then go (offset + len)
      in
      go 0
    end;
    bit_writer_contents bw
  end
  else begin
    let tokens = lz77_tokenize level data in
    let lit_freq = Array.make 288 0 in
    let dist_freq = Array.make 32 0 in
    List.iter
      (function
        | Literal sym -> lit_freq.(sym) <- lit_freq.(sym) + 1
        | Match { length; distance } ->
            let lcode, _, _ = length_code_of length in
            let dcode, _, _ = distance_code_of distance in
            lit_freq.(lcode) <- lit_freq.(lcode) + 1;
            dist_freq.(dcode) <- dist_freq.(dcode) + 1)
      tokens;
    lit_freq.(256) <- lit_freq.(256) + 1;
    (* At least one distance code must exist even with no matches. *)
    if Array.fold_left ( + ) 0 dist_freq = 0 then dist_freq.(0) <- 1;
    let dyn_lit_lengths = huffman_lengths_of_frequencies lit_freq 15 in
    let dyn_dist_lengths = huffman_lengths_of_frequencies dist_freq 15 in
    (* Trim trailing zero lengths for the dynamic header: HLIT
       covers at least through 256, HDIST at least 1. *)
    let trim lengths minimum =
      let last = ref (Array.length lengths - 1) in
      while !last >= minimum && lengths.(!last) = 0 do
        decr last
      done;
      max minimum (!last + 1)
    in
    let hlit = trim dyn_lit_lengths 257 in
    let hdist = trim dyn_dist_lengths 1 in
    let header_lengths =
      Array.append (Array.sub dyn_lit_lengths 0 hlit)
        (Array.sub dyn_dist_lengths 0 hdist)
    in
    let rle = rle_code_lengths header_lengths in
    let cl_freq = Array.make 19 0 in
    List.iter (fun (sym, _, _) -> cl_freq.(sym) <- cl_freq.(sym) + 1) rle;
    let cl_lengths = huffman_lengths_of_frequencies cl_freq 7 in
    let hclen =
      let last = ref 18 in
      while !last >= 4 && cl_lengths.(code_length_order.(!last)) = 0 do
        decr last
      done;
      max 4 (!last + 1)
    in
    let dynamic_header_bits =
      5 + 5 + 4 + (3 * hclen)
      + List.fold_left
          (fun acc (sym, _, extra) -> acc + cl_lengths.(sym) + extra)
          0 rle
    in
    let fixed_bits =
      compressed_block_bits tokens fixed_lit_lengths fixed_dist_lengths
    in
    let dynamic_bits =
      dynamic_header_bits
      + compressed_block_bits tokens dyn_lit_lengths dyn_dist_lengths
    in
    let stored_bits = (n * 8) + (5 * 8 * ((n + 65534) / 65535)) in
    if stored_bits <= fixed_bits && stored_bits <= dynamic_bits then begin
      let rec go offset =
        let len = min 65535 (n - offset) in
        write_stored_block bw ~final:(offset + len = n) data offset len;
        if offset + len < n then go (offset + len)
      in
      go 0
    end
    else if fixed_bits <= dynamic_bits then begin
      write_bits bw 1 1;
      write_bits bw 1 2;
      emit_compressed_tokens bw tokens
        (canonical_codes fixed_lit_lengths)
        (canonical_codes fixed_dist_lengths)
    end
    else begin
      write_bits bw 1 1;
      write_bits bw 2 2;
      write_bits bw (hlit - 257) 5;
      write_bits bw (hdist - 1) 5;
      write_bits bw (hclen - 4) 4;
      for i = 0 to hclen - 1 do
        write_bits bw cl_lengths.(code_length_order.(i)) 3
      done;
      let cl_codes = canonical_codes cl_lengths in
      List.iter
        (fun (sym, extra_val, extra_bits) ->
          let code, len = cl_codes.(sym) in
          write_bits bw code len;
          write_bits bw extra_val extra_bits)
        rle;
      emit_compressed_tokens bw tokens
        (canonical_codes dyn_lit_lengths)
        (canonical_codes dyn_dist_lengths)
    end;
    bit_writer_contents bw
  end

(* ================= gzip (RFC 1952) ===============================
   Member: ID1 0x1f, ID2 0x8b, CM 8 (deflate), FLG, MTIME (LE32),
   XFL, OS, optional FEXTRA (XLEN LE16 + subfields SI1 SI2 LEN
   LE16 + data), FNAME and FCOMMENT (Latin-1, NUL-terminated),
   FHCRC (low 16 bits of the header CRC32), DEFLATE stream,
   CRC32 of the uncompressed data (LE32), ISIZE = input size
   mod 2^32 (LE32). FLG reserved bits (0xe0) must be zero.
   flate2's GzEncoder default header: no extra/name/comment,
   mtime 0, OS 255 (unknown), XFL 2 at best / 4 at fast / 0
   otherwise. GzDecoder reads exactly one member; trailing bytes
   are left to the caller. MultiGzDecoder concatenates members
   until EOF and rejects trailing garbage. *)

let gzip_magic_1 = 0x1f
let gzip_magic_2 = 0x8b

let gzip_flag_ftext = 0x01
let gzip_flag_fhcrc = 0x02
let gzip_flag_fextra = 0x04
let gzip_flag_fname = 0x08
let gzip_flag_fcomment = 0x10
let gzip_flag_reserved = 0xe0

type gzip_header = {
  gh_ftext : bool;
  gh_mtime : int32;
  gh_xfl : int;
  gh_os : int;
  gh_extra : string option;
  gh_filename : string option;
  gh_comment : string option;
  gh_header_bytes : int; (* offset of the DEFLATE stream *)
}

let gzip_xfl_of_level level =
  let level = compression_clamp level in
  if level = compression_best then 2
  else if level = compression_fast then 4
  else 0

(* Parse a member header at [offset]. Error wording follows
   flate2's GzDecoder header validation. *)
let gzip_parse_header data offset =
  let n = String.length data in
  if offset + 10 > n then unexpected_eof "unexpected end of file"
  else if Char.code data.[offset] <> gzip_magic_1
          || Char.code data.[offset + 1] <> gzip_magic_2
  then invalid_data "invalid gzip header"
  else if Char.code data.[offset + 2] <> 8 then
    invalid_data "unknown compression method"
  else begin
    let flg = Char.code data.[offset + 3] in
    if flg land gzip_flag_reserved <> 0 then
      invalid_data "invalid gzip header: reserved flag bits set"
    else begin
      let pos = ref (offset + 10) in
      let extra = ref None in
      let filename = ref None in
      let comment = ref None in
      let error = ref None in
      let read_cstring () =
        let start = !pos in
        let rec scan i =
          if i >= n then None
          else if data.[i] = '\000' then Some i
          else scan (i + 1)
        in
        match scan start with
        | None -> None
        | Some stop ->
            pos := stop + 1;
            Some (String.sub data start (stop - start))
      in
      if flg land gzip_flag_fextra <> 0 then begin
        if !pos + 2 > n then error := Some (Unexpected_eof "unexpected end of file")
        else begin
          let xlen = get_u16le data !pos in
          if !pos + 2 + xlen > n then
            error := Some (Unexpected_eof "unexpected end of file")
          else begin
            extra := Some (String.sub data (!pos + 2) xlen);
            pos := !pos + 2 + xlen
          end
        end
      end;
      if !error = None && flg land gzip_flag_fname <> 0 then begin
        match read_cstring () with
        | Some name -> filename := Some name
        | None -> error := Some (Unexpected_eof "unexpected end of file")
      end;
      if !error = None && flg land gzip_flag_fcomment <> 0 then begin
        match read_cstring () with
        | Some text -> comment := Some text
        | None -> error := Some (Unexpected_eof "unexpected end of file")
      end;
      if !error = None && flg land gzip_flag_fhcrc <> 0 then begin
        if !pos + 2 > n then error := Some (Unexpected_eof "unexpected end of file")
        else begin
          let stored = get_u16le data !pos in
          let actual =
            Int32.to_int (crc32 (String.sub data offset (!pos - offset)))
            land 0xffff
          in
          if stored <> actual then
            error := Some (Invalid_data "corrupt gzip stream: header CRC mismatch")
          else pos := !pos + 2
        end
      end;
      match !error with
      | Some e -> Error e
      | None ->
          Ok
            {
              gh_ftext = flg land gzip_flag_ftext <> 0;
              gh_mtime = get_u32le data (offset + 4);
              gh_xfl = Char.code data.[offset + 8];
              gh_os = Char.code data.[offset + 9];
              gh_extra = !extra;
              gh_filename = !filename;
              gh_comment = !comment;
              gh_header_bytes = !pos - offset;
            }
    end
  end

type gzip_member = {
  gm_header : gzip_header;
  gm_output : string;
  gm_consumed : int; (* total member bytes including trailer *)
}

(* Decode one member (flate2 read::GzDecoder semantics): CRC32 and
   ISIZE in the trailer are verified; bytes after the member are
   not consumed. *)
let gzip_decode_member ?(offset = 0) ?max_output data =
  match gzip_parse_header data offset with
  | Error e -> Error e
  | Ok header -> (
      let deflate_offset = offset + header.gh_header_bytes in
      match deflate_decode ~offset:deflate_offset ?max_output data with
      | Error e -> Error e
      | Ok decoded ->
          let trailer = deflate_offset + decoded.dd_consumed in
          if trailer + 8 > String.length data then
            unexpected_eof "unexpected end of file"
          else begin
            let stored_crc = get_u32le data trailer in
            let stored_isize = get_u32le data (trailer + 4) in
            let actual_crc = crc32 decoded.dd_output in
            let actual_isize =
              Int32.of_int (String.length decoded.dd_output)
            in
            if stored_crc <> actual_crc then
              invalid_data "corrupt gzip stream: CRC mismatch"
            else if stored_isize <> actual_isize then
              invalid_data "corrupt gzip stream: ISIZE mismatch"
            else
              Ok
                {
                  gm_header = header;
                  gm_output = decoded.dd_output;
                  gm_consumed = trailer + 8 - offset;
                }
          end)

(* Decode every concatenated member (flate2 MultiGzDecoder). Empty
   input is an error, as is trailing garbage after the last member;
   a member boundary exactly at EOF ends the stream. *)
let gzip_decode_multi ?max_output data =
  let n = String.length data in
  if n = 0 then unexpected_eof "unexpected end of file"
  else begin
    let out = Buffer.create 8192 in
    let rec go offset members =
      if offset = n then Ok (Buffer.contents out, members)
      else begin
        let remaining_cap =
          Option.map (fun cap -> cap - Buffer.length out) max_output
        in
        match gzip_decode_member ~offset ?max_output:remaining_cap data with
        | Error e -> Error e
        | Ok member ->
            Buffer.add_string out member.gm_output;
            go (offset + member.gm_consumed) (members + 1)
      end
    in
    go 0 0
  end

(* Single-member decode requiring the whole input to be the member
   (the plugin/feedback read_to_end shape: trailing bytes are an
   error, not silently ignored). *)
let gzip_decode ?max_output data =
  match gzip_decode_member ?max_output data with
  | Error e -> Error e
  | Ok member ->
      if member.gm_consumed <> String.length data then
        invalid_data "trailing data after gzip member"
      else Ok member.gm_output

type gzip_encode_options = {
  ge_level : int;
  ge_mtime : int32;
  ge_filename : string option;
  ge_comment : string option;
  ge_extra : string option;
  ge_os : int;
}

let gzip_encode_options_default =
  {
    ge_level = compression_default;
    ge_mtime = 0l;
    ge_filename = None;
    ge_comment = None;
    ge_extra = None;
    ge_os = 255;
  }

let gzip_encode_with options data =
  let buf = Buffer.create (String.length data + 64) in
  let flg =
    (if options.ge_extra <> None then gzip_flag_fextra else 0)
    lor (if options.ge_filename <> None then gzip_flag_fname else 0)
    lor (if options.ge_comment <> None then gzip_flag_fcomment else 0)
  in
  Buffer.add_char buf (Char.chr gzip_magic_1);
  Buffer.add_char buf (Char.chr gzip_magic_2);
  Buffer.add_char buf (Char.chr 8);
  Buffer.add_char buf (Char.chr flg);
  add_u32le buf options.ge_mtime;
  Buffer.add_char buf (Char.chr (gzip_xfl_of_level options.ge_level));
  Buffer.add_char buf (Char.chr (options.ge_os land 0xff));
  (match options.ge_extra with
   | Some extra ->
       add_u16le buf (String.length extra);
       Buffer.add_string buf extra
   | None -> ());
  (match options.ge_filename with
   | Some name ->
       Buffer.add_string buf name;
       Buffer.add_char buf '\000'
   | None -> ());
  (match options.ge_comment with
   | Some text ->
       Buffer.add_string buf text;
       Buffer.add_char buf '\000'
   | None -> ());
  Buffer.add_string buf (deflate_encode ~level:options.ge_level data);
  add_u32le buf (crc32 data);
  add_u32le buf (Int32.of_int (String.length data));
  Buffer.contents buf

let gzip_encode ?(level = compression_default) data =
  gzip_encode_with { gzip_encode_options_default with ge_level = level } data

(* The upload.rs envelope rule: gzip at fast level, but reuse the
   raw bytes when gzip does not make the body smaller. Returns
   (body, was_gzipped); the magic sniff decides Content-Encoding. *)
let gzip_encode_if_smaller ?(level = compression_fast) data =
  let gz = gzip_encode ~level data in
  if String.length gz >= String.length data then (data, false)
  else (gz, true)

let gzip_has_magic data =
  String.length data >= 2
  && Char.code data.[0] = gzip_magic_1
  && Char.code data.[1] = gzip_magic_2

(* ================= zlib (RFC 1950) ===============================
   CMF/FLG: CM=8, CINFO window size (7 = 32 KiB), FCHECK makes the
   16-bit big-endian value divisible by 31, FDICT announces a preset
   dictionary (its Adler-32 follows), FLEVEL is informational.
   Trailer is the Adler-32 of the data, big-endian. *)

let zlib_encode ?(level = compression_default) data =
  let level = compression_clamp level in
  let flevel =
    if level = 0 then 0 else if level = 1 then 1 else if level = 9 then 3
    else 2
  in
  let cmf = (7 lsl 4) lor 8 in
  let flg_base = flevel lsl 6 in
  let check = 31 - (((cmf lsl 8) lor flg_base) mod 31) in
  let flg = flg_base lor check in
  let buf = Buffer.create (String.length data + 16) in
  Buffer.add_char buf (Char.chr cmf);
  Buffer.add_char buf (Char.chr flg);
  Buffer.add_string buf (deflate_encode ~level data);
  let adler = adler32 data in
  for i = 3 downto 0 do
    Buffer.add_char buf (Char.chr ((adler lsr (8 * i)) land 0xff))
  done;
  Buffer.contents buf

let zlib_decode ?max_output ?dictionary data =
  let n = String.length data in
  if n < 2 then unexpected_eof "unexpected end of file"
  else begin
    let cmf = Char.code data.[0] and flg = Char.code data.[1] in
    if ((cmf lsl 8) lor flg) mod 31 <> 0 then
      invalid_data "corrupt zlib stream: header check failed"
    else if cmf land 0x0f <> 8 then
      invalid_data "unknown compression method"
    else if cmf lsr 4 > 7 then
      invalid_data "corrupt zlib stream: window size too large"
    else if flg land 0x20 <> 0 && dictionary = None then
      invalid_data "corrupt zlib stream: preset dictionary required"
    else begin
      let offset = if flg land 0x20 <> 0 then 6 else 2 in
      if offset > n then unexpected_eof "unexpected end of file"
      else begin
        let window =
          match dictionary with
          | None -> ""
          | Some dict ->
              let stored =
                (Char.code data.[2] lsl 24)
                lor (Char.code data.[3] lsl 16)
                lor (Char.code data.[4] lsl 8)
                lor Char.code data.[5]
              in
              if stored <> adler32 dict then "" else dict
        in
        if flg land 0x20 <> 0 && window = "" && dictionary <> Some "" then
          invalid_data "corrupt zlib stream: dictionary Adler-32 mismatch"
        else
          match deflate_decode ~offset ?max_output ~window data with
          | Error e -> Error e
          | Ok decoded ->
              let trailer = offset + decoded.dd_consumed in
              if trailer + 4 > n then unexpected_eof "unexpected end of file"
              else begin
                let stored =
                  (Char.code data.[trailer] lsl 24)
                  lor (Char.code data.[trailer + 1] lsl 16)
                  lor (Char.code data.[trailer + 2] lsl 8)
                  lor Char.code data.[trailer + 3]
                in
                if stored <> adler32 decoded.dd_output then
                  invalid_data "corrupt zlib stream: Adler-32 mismatch"
                else if trailer + 4 <> n then
                  invalid_data "trailing data after zlib stream"
                else Ok decoded.dd_output
              end
      end
    end
  end

(* ================= tar (ustar / GNU / pax) =======================
   One header is a 512-byte block:
     0   name[100]        100 mode[8]     108 uid[8]    116 gid[8]
     124 size[12]         136 mtime[12]   148 chksum[8] 156 typeflag
     157 linkname[100]    257 magic[6]    263 version[2]
     265 uname[32]        297 gname[32]   329 devmajor[8]
     337 devminor[8]      345 prefix[155] (ustar) / GNU fields below
     500 pad[12]
   ustar magic is "ustar\0" + "00"; GNU magic is "ustar " + " \0"
   and reuses 345.. for atime[12] ctime[12] offset[12]
   longnames[4] unused[1] sparse[4 x {offset[12], numbytes[12]}]
   isextended[1] realsize[12]. A header with no magic is V7.
   Numeric fields are ASCII octal, zero/space padded and NUL or
   space terminated; when the value does not fit, GNU base-256
   binary is used (first byte 0x80, remaining bytes big-endian,
   two's complement for negatives). The checksum is the unsigned
   sum of the header bytes with the chksum field counted as
   spaces; the signed-byte sum of old Sun tars is also accepted.
   Entry data follows, padded to a 512 multiple; the archive ends
   with two zero blocks (the tar crate's Builder::finish; it does
   not pad to a 20-block record the way GNU tar does). *)

let tar_block_size = 512

type tar_format =
  | Tar_v7
  | Tar_ustar
  | Tar_gnu
  | Tar_pax (* ustar header carrying pax extended entries *)

let tar_format_name = function
  | Tar_v7 -> "v7"
  | Tar_ustar -> "ustar"
  | Tar_gnu -> "gnu"
  | Tar_pax -> "pax"

type tar_entry_type =
  | Entry_regular (* '0' or '\0' *)
  | Entry_hard_link (* '1' *)
  | Entry_symlink (* '2' *)
  | Entry_char_device (* '3' *)
  | Entry_block_device (* '4' *)
  | Entry_directory (* '5' *)
  | Entry_fifo (* '6' *)
  | Entry_contiguous (* '7' *)
  | Entry_gnu_long_name (* 'L' *)
  | Entry_gnu_long_link (* 'K' *)
  | Entry_gnu_sparse (* 'S' *)
  | Entry_pax_extended (* 'x' *)
  | Entry_pax_global (* 'g' *)
  | Entry_other of char

let tar_entry_type_of_char = function
  | '0' | '\000' -> Entry_regular
  | '1' -> Entry_hard_link
  | '2' -> Entry_symlink
  | '3' -> Entry_char_device
  | '4' -> Entry_block_device
  | '5' -> Entry_directory
  | '6' -> Entry_fifo
  | '7' -> Entry_contiguous
  | 'L' -> Entry_gnu_long_name
  | 'K' -> Entry_gnu_long_link
  | 'S' -> Entry_gnu_sparse
  | 'x' -> Entry_pax_extended
  | 'g' -> Entry_pax_global
  | c -> Entry_other c

let tar_entry_type_to_char = function
  | Entry_regular -> '0'
  | Entry_hard_link -> '1'
  | Entry_symlink -> '2'
  | Entry_char_device -> '3'
  | Entry_block_device -> '4'
  | Entry_directory -> '5'
  | Entry_fifo -> '6'
  | Entry_contiguous -> '7'
  | Entry_gnu_long_name -> 'L'
  | Entry_gnu_long_link -> 'K'
  | Entry_gnu_sparse -> 'S'
  | Entry_pax_extended -> 'x'
  | Entry_pax_global -> 'g'
  | Entry_other c -> c

(* tar crate EntryType predicates, as plugin_bundle_archive.rs
   branches on them. *)
let tar_entry_type_is_file = function
  | Entry_regular | Entry_contiguous -> true
  | _ -> false

let tar_entry_type_is_dir = function Entry_directory -> true | _ -> false
let tar_entry_type_is_symlink = function Entry_symlink -> true | _ -> false
let tar_entry_type_is_hard_link = function
  | Entry_hard_link -> true
  | _ -> false

let tar_entry_type_debug = function
  | Entry_regular -> "Regular"
  | Entry_hard_link -> "Link"
  | Entry_symlink -> "Symlink"
  | Entry_char_device -> "CharDevice"
  | Entry_block_device -> "BlockDevice"
  | Entry_directory -> "Directory"
  | Entry_fifo -> "Fifo"
  | Entry_contiguous -> "Continuous"
  | Entry_gnu_long_name -> "GNULongName"
  | Entry_gnu_long_link -> "GNULongLink"
  | Entry_gnu_sparse -> "GNUSparse"
  | Entry_pax_extended -> "XHeader"
  | Entry_pax_global -> "XGlobalHeader"
  | Entry_other c -> Printf.sprintf "Other(%d)" (Char.code c)

type tar_sparse_segment = { sp_offset : int64; sp_size : int64 }

type tar_header = {
  th_format : tar_format;
  th_name : string; (* raw name field, prefix not yet joined *)
  th_prefix : string; (* ustar prefix, "" for GNU/V7 *)
  th_mode : int;
  th_uid : int64;
  th_gid : int64;
  th_size : int64; (* stored data size following the header *)
  th_mtime : int64;
  th_entry_type : tar_entry_type;
  th_linkname : string;
  th_uname : string;
  th_gname : string;
  th_dev_major : int64;
  th_dev_minor : int64;
  (* GNU oldgnu sparse fields; empty/false/None otherwise. *)
  th_gnu_atime : int64 option;
  th_gnu_ctime : int64 option;
  th_sparse : tar_sparse_segment list;
  th_sparse_extended : bool;
  th_real_size : int64 option;
}

let tar_header_path header =
  if header.th_prefix = "" then header.th_name
  else header.th_prefix ^ "/" ^ header.th_name

(* tar Header::new_gnu / new_ustar defaults: mode 0o644, uid/gid 0,
   size 0, mtime 0, Regular, empty names. Callers then set fields
   (feedback: size, mode 0o600, mtime 0, Regular). *)
let tar_header_new format =
  {
    th_format = format;
    th_name = "";
    th_prefix = "";
    th_mode = 0o644;
    th_uid = 0L;
    th_gid = 0L;
    th_size = 0L;
    th_mtime = 0L;
    th_entry_type = Entry_regular;
    th_linkname = "";
    th_uname = "";
    th_gname = "";
    th_dev_major = 0L;
    th_dev_minor = 0L;
    th_gnu_atime = None;
    th_gnu_ctime = None;
    th_sparse = [];
    th_sparse_extended = false;
    th_real_size = None;
  }

let tar_header_new_gnu () = tar_header_new Tar_gnu
let tar_header_new_ustar () = tar_header_new Tar_ustar

(* --- field codecs --- *)

let tar_field_string block offset width =
  let rec stop i =
    if i >= offset + width || block.[i] = '\000' then i else stop (i + 1)
  in
  let stop = stop offset in
  String.sub block offset (stop - offset)

(* Parse a numeric field: base-256 when the top bit of the first
   byte is set, else ASCII octal ignoring leading spaces/zeros and
   stopping at NUL/space. Empty/all-space fields read as 0. *)
let tar_parse_number block offset width =
  if width > 0 && Char.code block.[offset] land 0x80 <> 0 then begin
    (* Base-256: strip the marker bit; a set second bit marks a
       negative two's-complement value (GNU extension). *)
    let negative = Char.code block.[offset] land 0x40 <> 0 in
    let value = ref (Int64.of_int (Char.code block.[offset] land 0x3f)) in
    for i = offset + 1 to offset + width - 1 do
      value :=
        Int64.logor (Int64.shift_left !value 8)
          (Int64.of_int (Char.code block.[i]))
    done;
    if negative then
      (* Sign-extend from the field width. *)
      let bits = (width * 8) - 2 in
      if bits < 64 then
        Ok (Int64.sub !value (Int64.shift_left 1L bits))
      else Ok !value
    else Ok !value
  end
  else begin
    let i = ref offset in
    while
      !i < offset + width && (block.[!i] = ' ' || block.[!i] = '\000')
    do
      incr i
    done;
    let value = ref 0L in
    let digits = ref 0 in
    let bad = ref false in
    while !i < offset + width do
      let c = block.[!i] in
      if c >= '0' && c <= '7' then begin
        value := Int64.add (Int64.shift_left !value 3)
            (Int64.of_int (Char.code c - Char.code '0'));
        incr digits;
        incr i
      end
      else if c = ' ' || c = '\000' then i := offset + width
      else begin
        bad := true;
        i := offset + width
      end
    done;
    if !bad then
      invalid_data "invalid tar header: numeric field is not octal"
    else Ok !value
  end

(* Write a numeric field: octal zero-padded to width-1 plus NUL
   when it fits, else GNU base-256. Negative values always use
   base-256 two's complement. *)
let tar_write_number block offset width value =
  let octal_digits = width - 1 in
  let max_octal = Int64.shift_left 1L (3 * octal_digits) in
  if value >= 0L && value < max_octal then begin
    let text = Printf.sprintf "%0*Lo" octal_digits value in
    Bytes.blit_string text 0 block offset octal_digits;
    Bytes.set block (offset + octal_digits) '\000'
  end
  else begin
    (* Base-256 big-endian over the full width, marker bit set. *)
    let v = ref value in
    for i = offset + width - 1 downto offset do
      Bytes.set block i (Char.chr (Int64.to_int (Int64.logand !v 0xffL)));
      v := Int64.shift_right_logical !v 8
    done;
    let first = Char.code (Bytes.get block offset) in
    Bytes.set block offset (Char.chr (first lor 0x80))
  end

let tar_write_string block offset width text =
  let len = min width (String.length text) in
  Bytes.blit_string text 0 block offset len

let tar_checksum block =
  let sum = ref 0 in
  for i = 0 to tar_block_size - 1 do
    let byte =
      if i >= 148 && i < 156 then Char.code ' ' else Char.code block.[i]
    in
    sum := !sum + byte
  done;
  !sum

let tar_checksum_signed block =
  let sum = ref 0 in
  for i = 0 to tar_block_size - 1 do
    let byte =
      if i >= 148 && i < 156 then Char.code ' '
      else begin
        let b = Char.code block.[i] in
        if b >= 128 then b - 256 else b
      end
    in
    sum := !sum + byte
  done;
  !sum

let tar_is_zero_block data offset =
  let rec go i =
    i >= tar_block_size || (data.[offset + i] = '\000' && go (i + 1))
  in
  offset + tar_block_size <= String.length data && go 0

(* Parse one 512-byte header block at [offset], verifying the
   checksum (unsigned or signed). *)
let tar_parse_header data offset =
  if offset + tar_block_size > String.length data then
    unexpected_eof "unexpected end of file"
  else begin
    let block = String.sub data offset tar_block_size in
    match tar_parse_number block 148 8 with
    | Error e -> Error e
    | Ok stored ->
        let stored = Int64.to_int stored in
        if stored <> tar_checksum block && stored <> tar_checksum_signed block
        then invalid_data "invalid checksum for header"
        else begin
          let magic = String.sub block 257 6 in
          let version = String.sub block 263 2 in
          let format =
            if magic = "ustar\000" then Tar_ustar
            else if magic = "ustar " && version = " \000" then Tar_gnu
            else Tar_v7
          in
          let number off width =
            match tar_parse_number block off width with
            | Ok v -> v
            | Error _ -> 0L
          in
          let sparse, sparse_extended, real_size, atime, ctime =
            if format = Tar_gnu then begin
              let segments = ref [] in
              for k = 0 to 3 do
                let base = 386 + (k * 24) in
                let seg_offset = number base 12 in
                let seg_size = number (base + 12) 12 in
                if seg_size > 0L then
                  segments :=
                    { sp_offset = seg_offset; sp_size = seg_size }
                    :: !segments
              done;
              ( List.rev !segments,
                block.[482] <> '\000',
                (let r = number 483 12 in
                 if r > 0L then Some r else None),
                Some (number 345 12),
                Some (number 357 12) )
            end
            else ([], false, None, None, None)
          in
          Ok
            {
              th_format = format;
              th_name = tar_field_string block 0 100;
              th_prefix =
                (if format = Tar_ustar then tar_field_string block 345 155
                 else "");
              th_mode = Int64.to_int (number 100 8);
              th_uid = number 108 8;
              th_gid = number 116 8;
              th_size = number 124 12;
              th_mtime = number 136 12;
              th_entry_type = tar_entry_type_of_char block.[156];
              th_linkname = tar_field_string block 157 100;
              th_uname = tar_field_string block 265 32;
              th_gname = tar_field_string block 297 32;
              th_dev_major = number 329 8;
              th_dev_minor = number 337 8;
              th_gnu_atime = atime;
              th_gnu_ctime = ctime;
              th_sparse = sparse;
              th_sparse_extended = sparse_extended;
              th_real_size = real_size;
            }
        end
  end

(* Serialise a header. The caller is responsible for name/prefix
   fitting (see tar_prepare_path); fields are truncated to width
   here exactly as fixed-width header fields behave. The checksum
   field is written as six octal digits, NUL, space. *)
let tar_write_header header =
  let block = Bytes.make tar_block_size '\000' in
  tar_write_string block 0 100 header.th_name;
  tar_write_number block 100 8 (Int64.of_int header.th_mode);
  tar_write_number block 108 8 header.th_uid;
  tar_write_number block 116 8 header.th_gid;
  tar_write_number block 124 12 header.th_size;
  tar_write_number block 136 12 header.th_mtime;
  Bytes.set block 156 (tar_entry_type_to_char header.th_entry_type);
  tar_write_string block 157 100 header.th_linkname;
  (match header.th_format with
   | Tar_ustar | Tar_pax ->
       Bytes.blit_string "ustar\000" 0 block 257 6;
       Bytes.blit_string "00" 0 block 263 2;
       tar_write_string block 345 155 header.th_prefix
   | Tar_gnu ->
       Bytes.blit_string "ustar " 0 block 257 6;
       Bytes.blit_string " \000" 0 block 263 2;
       tar_write_number block 345 12
         (Option.value header.th_gnu_atime ~default:0L);
       tar_write_number block 357 12
         (Option.value header.th_gnu_ctime ~default:0L);
       tar_write_number block 369 12 0L;
       (* sparse[4] at 386, isextended at 482, realsize at 483 *)
       List.iteri
         (fun k seg ->
           if k < 4 then begin
             tar_write_number block (386 + (k * 24)) 12 seg.sp_offset;
             tar_write_number block (386 + (k * 24) + 12) 12 seg.sp_size
           end)
         header.th_sparse;
       if header.th_sparse_extended then Bytes.set block 482 '\001';
       tar_write_number block 483 12
         (Option.value header.th_real_size ~default:0L)
   | Tar_v7 -> ());
  tar_write_string block 265 32 header.th_uname;
  tar_write_string block 297 32 header.th_gname;
  tar_write_number block 329 8 header.th_dev_major;
  tar_write_number block 337 8 header.th_dev_minor;
  (* Checksum last, with its own field counted as spaces. *)
  for i = 148 to 155 do
    Bytes.set block i ' '
  done;
  let sum = tar_checksum (Bytes.to_string block) in
  let text = Printf.sprintf "%06o" sum in
  Bytes.blit_string text 0 block 148 6;
  Bytes.set block 154 '\000';
  Bytes.set block 155 ' ';
  Bytes.to_string block

(* --- tar builder (tar::Builder append_data / append_dir /
   append_path_with_name shapes, over an in-memory buffer) --- *)

type tar_builder = { tb_buf : Buffer.t; mutable tb_finished : bool }

let tar_builder_create () =
  { tb_buf = Buffer.create 8192; tb_finished = false }

let tar_padded_size size =
  let size = Int64.to_int size in
  ((size + tar_block_size - 1) / tar_block_size) * tar_block_size

let tar_builder_write_data builder data =
  Buffer.add_string builder.tb_buf data;
  let pad = tar_padded_size (Int64.of_int (String.length data)) - String.length data in
  for _ = 1 to pad do
    Buffer.add_char builder.tb_buf '\000'
  done

(* GNU longname/longlink pseudo-entry: name "././@LongLink", type
   'L'/'K', data is the long string plus a terminating NUL, mode
   and ids zeroed, mtime zero (tar crate prepare_long_name). *)
let tar_builder_write_long builder entry_type text =
  let header =
    {
      (tar_header_new_gnu ()) with
      th_name = "././@LongLink";
      th_mode = 0;
      th_size = Int64.of_int (String.length text + 1);
      th_entry_type = entry_type;
    }
  in
  Buffer.add_string builder.tb_buf (tar_write_header header);
  tar_builder_write_data builder (text ^ "\000")

(* Split a path into ustar (prefix, name): the name must fit 100
   bytes and the prefix 155, split at a '/'. Error wording follows
   the tar crate's set_path failure. *)
let tar_split_ustar_path path =
  if String.length path <= 100 then Ok ("", path)
  else begin
    let rec find_split i best =
      if i >= String.length path then best
      else if path.[i] = '/' then find_split (i + 1) (Some i)
      else find_split (i + 1) best
    in
    (* Try splits from the left so the name part fits first. *)
    let rec try_split i =
      if i >= String.length path then
        Error
          (Invalid_input
             "provided value is too long when setting path")
      else if path.[i] <> '/' then try_split (i + 1)
      else begin
        let prefix = String.sub path 0 i in
        let name =
          String.sub path (i + 1) (String.length path - i - 1)
        in
        if String.length prefix <= 155 && String.length name <= 100
           && name <> ""
        then Ok (prefix, name)
        else try_split (i + 1)
      end
    in
    ignore find_split;
    try_split 0
  end

(* append_data(header, path, data): the header's size is set from
   the data length by the caller upstream (feedback does
   set_size(buffer.len())); here a mismatch is an error, matching
   the tar crate refusing short/long writes. Long paths/linknames
   ride GNU 'L'/'K' entries for GNU headers and the prefix split
   for ustar headers. *)
let tar_builder_append_data builder header path data =
  if builder.tb_finished then
    Error (Invalid_input "cannot append to a finished tar archive")
  else if header.th_size <> Int64.of_int (String.length data) then
    Error
      (Invalid_input
         "header size does not match the data length when appending")
  else begin
    let out_header = ref header in
    let result = ref (Ok ()) in
    (match header.th_format with
     | Tar_gnu ->
         if String.length path > 100 then
           tar_builder_write_long builder Entry_gnu_long_name path;
         if String.length header.th_linkname > 100 then
           tar_builder_write_long builder Entry_gnu_long_link
             header.th_linkname;
         out_header :=
           {
             header with
             th_name =
               String.sub path 0 (min 100 (String.length path));
             th_linkname =
               String.sub header.th_linkname 0
                 (min 100 (String.length header.th_linkname));
           }
     | Tar_ustar | Tar_pax -> (
         match tar_split_ustar_path path with
         | Error e -> result := Error e
         | Ok (prefix, name) ->
             if String.length header.th_linkname > 100 then
               result :=
                 Error
                   (Invalid_input
                      "provided value is too long when setting link name")
             else
               out_header := { header with th_prefix = prefix; th_name = name })
     | Tar_v7 ->
         if String.length path > 100 then
           result :=
             Error
               (Invalid_input "provided value is too long when setting path")
         else out_header := { header with th_name = path });
    match !result with
    | Error e -> Error e
    | Ok () ->
        Buffer.add_string builder.tb_buf (tar_write_header !out_header);
        tar_builder_write_data builder data;
        Ok ()
  end

(* append_dir(path, metadata): directory entry, name normalised to
   end in '/', size 0, mode/mtime/ids from metadata. *)
let tar_builder_append_dir builder header path =
  let path =
    if path <> "" && path.[String.length path - 1] <> '/' then path ^ "/"
    else path
  in
  tar_builder_append_data builder
    {
      header with
      th_entry_type = Entry_directory;
      th_size = 0L;
      th_linkname = "";
    }
    path ""

(* Builder::finish writes two zero blocks; into_inner finishes
   implicitly. Finishing twice is a no-op. *)
let tar_builder_finish builder =
  if not builder.tb_finished then begin
    builder.tb_finished <- true;
    Buffer.add_string builder.tb_buf (String.make (2 * tar_block_size) '\000')
  end;
  Buffer.contents builder.tb_buf

(* --- pax extended headers ---
   Records are "<len> <key>=<value>\n" where len counts the whole
   record including its own digits, the space, and the newline.
   Recognised keys override header fields for the next entry ('x')
   or all following entries ('g'): path, linkpath, size, mtime,
   atime, ctime, uid, gid, uname, gname, and the GNU sparse keys
   GNU.sparse.major/minor/name/real_size/offset/numbytes. Unknown
   keys are preserved in the map. *)

type pax_records = (string * string) list

let pax_parse data =
  let n = String.length data in
  let rec go pos acc =
    if pos >= n then Ok (List.rev acc)
    else begin
      (* length digits, then a space *)
      let i = ref pos in
      while !i < n && data.[!i] >= '0' && data.[!i] <= '9' do
        incr i
      done;
      if !i = pos || !i >= n || data.[!i] <> ' ' then
        invalid_data "invalid pax extended header record"
      else begin
        let len =
          int_of_string_opt (String.sub data pos (!i - pos))
        in
        match len with
        | None -> invalid_data "invalid pax extended header length"
        | Some len ->
            if len < !i - pos + 2 || pos + len > n
               || data.[pos + len - 1] <> '\n'
            then invalid_data "invalid pax extended header record length"
            else begin
              let body =
                String.sub data (!i + 1) (pos + len - !i - 2)
              in
              match String.index_opt body '=' with
              | None -> invalid_data "invalid pax extended header record"
              | Some eq ->
                  let key = String.sub body 0 eq in
                  let value =
                    String.sub body (eq + 1) (String.length body - eq - 1)
                  in
                  go (pos + len) ((key, value) :: acc)
            end
      end
    end
  in
  go 0 []

let pax_encode records =
  let buf = Buffer.create 256 in
  List.iter
    (fun (key, value) ->
      let body = key ^ "=" ^ value in
      (* len = digits(len) + 1 space + body + 1 newline; iterate
         to the fixed point at digit boundaries. *)
      let rec len_with digits =
        let len = digits + 1 + String.length body + 1 in
        let actual = String.length (string_of_int len) in
        if actual = digits then len else len_with actual
      in
      let len = len_with 1 in
      Buffer.add_string buf (string_of_int len);
      Buffer.add_char buf ' ';
      Buffer.add_string buf body;
      Buffer.add_char buf '\n')
    records;
  Buffer.contents buf

let pax_lookup records key = List.assoc_opt key records

(* --- tar reader (tar::Archive::entries shape) --- *)

type tar_entry = {
  te_header : tar_header;
  te_path : string; (* longname/pax/prefix resolved *)
  te_link_path : string;
  te_size : int64; (* logical size (pax size / sparse real size) *)
  te_data : string; (* stored data, sparse holes expanded *)
  te_pax : pax_records;
  te_sparse : tar_sparse_segment list;
}

(* Expand sparse stored data: segments describe (offset, size)
   runs of real data in order; gaps are zero-filled to real_size. *)
let tar_expand_sparse segments real_size stored =
  let out = Bytes.make (Int64.to_int real_size) '\000' in
  let pos = ref 0 in
  List.iter
    (fun seg ->
      let size = Int64.to_int seg.sp_size in
      let offset = Int64.to_int seg.sp_offset in
      let available = min size (String.length stored - !pos) in
      if available > 0 && offset < Bytes.length out then
        Bytes.blit_string stored !pos out offset
          (min available (Bytes.length out - offset));
      pos := !pos + size)
    segments;
  Bytes.to_string out

(* Parse a whole archive. GNU longname/longlink and pax x/g
   entries are folded into the following entry and not returned;
   sparse entries (GNU 'S' with oldgnu maps and extended sparse
   header blocks, pax GNU.sparse keys) return expanded data. Reading
   stops at the first zero block (a second is customary); a
   truncated header or data run is UnexpectedEof, a bad checksum
   or pax record is InvalidData. *)
let tar_parse_entries ?max_total_bytes data =
  let n = String.length data in
  let entries = ref [] in
  let total = ref 0L in
  let pending_name = ref None in
  let pending_link = ref None in
  let pending_pax = ref [] in
  let global_pax = ref [] in
  let rec go offset =
    if offset = n then Ok (List.rev !entries)
    else if offset + tar_block_size > n then
      unexpected_eof "unexpected end of file"
    else if tar_is_zero_block data offset then Ok (List.rev !entries)
    else
      match tar_parse_header data offset with
      | Error e -> Error e
      | Ok header ->
          let data_offset = offset + tar_block_size in
          let stored_size = Int64.to_int header.th_size in
          if stored_size < 0 || data_offset + stored_size > n then
            unexpected_eof "unexpected end of file"
          else begin
            let stored = String.sub data data_offset stored_size in
            let next = data_offset + tar_padded_size header.th_size in
            match header.th_entry_type with
            | Entry_gnu_long_name ->
                let name =
                  match String.index_opt stored '\000' with
                  | Some i -> String.sub stored 0 i
                  | None -> stored
                in
                pending_name := Some name;
                go next
            | Entry_gnu_long_link ->
                let name =
                  match String.index_opt stored '\000' with
                  | Some i -> String.sub stored 0 i
                  | None -> stored
                in
                pending_link := Some name;
                go next
            | Entry_pax_extended -> (
                match pax_parse stored with
                | Error e -> Error e
                | Ok records ->
                    pending_pax := records;
                    go next)
            | Entry_pax_global -> (
                match pax_parse stored with
                | Error e -> Error e
                | Ok records ->
                    global_pax := records @ !global_pax;
                    go next)
            | _ ->
                (* Extended sparse header blocks follow a GNU sparse
                   header whose isextended flag is set: each is a
                   512 block of 21 {offset[12], numbytes[12]}
                   records plus an isextended byte at 504. They sit
                   between the header and the data, so the data
                   offset shifts; re-read from the shifted offset. *)
                let sparse_segments = ref header.th_sparse in
                let data_start = ref data_offset in
                let extended_error = ref None in
                if header.th_entry_type = Entry_gnu_sparse
                   && header.th_sparse_extended
                then begin
                  let rec read_extended pos =
                    if pos + tar_block_size > n then
                      extended_error :=
                        Some (Unexpected_eof "unexpected end of file")
                    else begin
                      for k = 0 to 20 do
                        let base = pos + (k * 24) in
                        let seg_offset =
                          match tar_parse_number data base 12 with
                          | Ok v -> v
                          | Error _ -> 0L
                        in
                        let seg_size =
                          match tar_parse_number data (base + 12) 12 with
                          | Ok v -> v
                          | Error _ -> 0L
                        in
                        if seg_size > 0L then
                          sparse_segments :=
                            !sparse_segments
                            @ [ { sp_offset = seg_offset; sp_size = seg_size } ]
                      done;
                      if data.[pos + 504] <> '\000' then
                        read_extended (pos + tar_block_size)
                      else data_start := pos + tar_block_size
                    end
                  in
                  read_extended data_offset
                end;
                match !extended_error with
                | Some e -> Error e
                | None ->
                    let stored =
                      if !data_start = data_offset then stored
                      else if !data_start + stored_size > n then ""
                      else String.sub data !data_start stored_size
                    in
                    let next =
                      !data_start + tar_padded_size header.th_size
                    in
                    let pax = !pending_pax @ !global_pax in
                    let path =
                      match pax_lookup pax "path" with
                      | Some p -> p
                      | None -> (
                          match !pending_name with
                          | Some p -> p
                          | None -> tar_header_path header)
                    in
                    let link_path =
                      match pax_lookup pax "linkpath" with
                      | Some p -> p
                      | None -> (
                          match !pending_link with
                          | Some p -> p
                          | None -> header.th_linkname)
                    in
                    (* pax GNU.sparse 1.0: the data begins with a
                       text map "offset\nsize\n...\n" terminated by
                       an empty line, then the segment bytes. 0.0
                       carries offset/numbytes key pairs in the pax
                       records themselves. *)
                    let sparse_segments, stored, real_size =
                      let major = pax_lookup pax "GNU.sparse.major" in
                      if major = Some "1" then begin
                        let lines = String.split_on_char '\n' stored in
                        let rec read_map lines acc consumed =
                          match lines with
                          | "" :: _ -> (List.rev acc, consumed + 1)
                          | offset_line :: size_line :: rest -> (
                              match
                                ( Int64.of_string_opt offset_line,
                                  Int64.of_string_opt size_line )
                              with
                              | Some o, Some s ->
                                  read_map rest
                                    ({ sp_offset = o; sp_size = s } :: acc)
                                    (consumed + String.length offset_line
                                   + 1 + String.length size_line + 1)
                              | _ -> (List.rev acc, consumed))
                          | _ -> (List.rev acc, consumed)
                        in
                        let segments, consumed = read_map lines [] 0 in
                        let body =
                          if consumed <= String.length stored then
                            String.sub stored consumed
                              (String.length stored - consumed)
                          else ""
                        in
                        let real =
                          match pax_lookup pax "GNU.sparse.real_size" with
                          | Some v -> (
                              match Int64.of_string_opt v with
                              | Some r -> r
                              | None -> header.th_size)
                          | None -> header.th_size
                        in
                        (segments, body, real)
                      end
                      else if !sparse_segments <> [] then begin
                        let real =
                          match header.th_real_size with
                          | Some r -> r
                          | None -> (
                              match pax_lookup pax "GNU.sparse.real_size" with
                              | Some v -> (
                                  match Int64.of_string_opt v with
                                  | Some r -> r
                                  | None -> header.th_size)
                              | None -> header.th_size)
                        in
                        (!sparse_segments, stored, real)
                      end
                      else begin
                        let size =
                          match pax_lookup pax "size" with
                          | Some v -> (
                              match Int64.of_string_opt v with
                              | Some s -> s
                              | None -> header.th_size)
                          | None -> header.th_size
                        in
                        ([], stored, size)
                      end
                    in
                    let entry_data =
                      if sparse_segments = [] then stored
                      else tar_expand_sparse sparse_segments real_size stored
                    in
                    total := Int64.add !total real_size;
                    (match max_total_bytes with
                     | Some cap when !total > cap ->
                         Error
                           (File_too_large
                              "extracted size exceeds the maximum total size")
                     | _ -> Ok ())
                    |> (function
                         | Error e -> Error e
                         | Ok () ->
                             entries :=
                               {
                                 te_header = header;
                                 te_path = path;
                                 te_link_path = link_path;
                                 te_size = real_size;
                                 te_data = entry_data;
                                 te_pax = pax;
                                 te_sparse = sparse_segments;
                               }
                               :: !entries;
                             pending_name := None;
                             pending_link := None;
                             pending_pax := [];
                             go next)
          end
  in
  go 0

(* ================= upstream archive semantics ====================
   Pure transcriptions of the codex call sites named in the module
   header, over the codecs above. *)

(* feedback/src/archive.rs BudgetWriter: the remaining budget is
   checked (checked_sub) before each write; an overrun is
   FileTooLarge with the caller's message and nothing is written
   for that chunk. *)
type budget_writer = {
  bw_inner : Buffer.t;
  mutable bw_remaining : int;
  bw_limit_error : string;
}

let budget_writer_create ~max_bytes ~limit_error =
  { bw_inner = Buffer.create 8192; bw_remaining = max_bytes;
    bw_limit_error = limit_error }

let budget_writer_write writer chunk =
  if String.length chunk > writer.bw_remaining then
    Error (File_too_large writer.bw_limit_error)
  else begin
    Buffer.add_string writer.bw_inner chunk;
    writer.bw_remaining <- writer.bw_remaining - String.length chunk;
    Ok (String.length chunk)
  end

let budget_writer_contents writer = Buffer.contents writer.bw_inner

(* plugin-materialization SizeLimitedBuffer: same checked-add
   shape, but the error carries (bytes, max_bytes) and renders as
   "archive would be {bytes} bytes, exceeding maximum size of
   {max_bytes} bytes" (ArchiveSizeLimitExceeded), which
   pack_plugin_bundle_tar_gz reclassifies to ArchiveTooLarge. *)
type size_limited_buffer = {
  slb_buf : Buffer.t;
  slb_max_bytes : int;
}

let size_limited_buffer_create max_bytes =
  { slb_buf = Buffer.create 8192; slb_max_bytes = max_bytes }

let size_limited_buffer_write buffer chunk =
  let next_len = Buffer.length buffer.slb_buf + String.length chunk in
  if next_len > buffer.slb_max_bytes then
    Error
      (File_too_large
         (Printf.sprintf
            "archive would be %d bytes, exceeding maximum size of %d bytes"
            next_len buffer.slb_max_bytes))
  else begin
    Buffer.add_string buffer.slb_buf chunk;
    Ok (String.length chunk)
  end

(* feedback/src/rollout_archive.rs append_rollout filename rules:
   an attachment whose buffer exceeds max_bytes is skipped; a
   filename that is empty, "." or "..", contains '/', '\\' or ':',
   or duplicates an earlier name is skipped unless its content
   type is the rollout content type, in which case it is renamed
   custom-rollout-<index>.jsonl starting the search at the current
   filename count. Entries are GNU headers, mode 0o600, mtime 0,
   Regular, size = buffer length. *)
let rollout_content_type = "application/jsonl"

type feedback_attachment = {
  fa_filename : string;
  fa_content_type : string option;
  fa_buffer : string;
}

type rollout_append_outcome =
  | Rollout_appended of string (* archive filename used *)
  | Rollout_skipped_size
  | Rollout_skipped_name

let feedback_append_rollout builder filenames ~max_bytes attachment =
  if String.length attachment.fa_buffer > max_bytes then
    Ok Rollout_skipped_size
  else begin
    let filename = attachment.fa_filename in
    let invalid =
      filename = "" || filename = "." || filename = ".."
      || String.contains filename '/'
      || String.contains filename '\\'
      || String.contains filename ':'
      || List.mem filename !filenames
    in
    let chosen =
      if not invalid then Some filename
      else if attachment.fa_content_type <> Some rollout_content_type then
        None
      else begin
        let index = ref (List.length !filenames) in
        let rec search () =
          let candidate =
            Printf.sprintf "custom-rollout-%d.jsonl" !index
          in
          if List.mem candidate !filenames then begin
            incr index;
            search ()
          end
          else candidate
        in
        Some (search ())
      end
    in
    match chosen with
    | None -> Ok Rollout_skipped_name
    | Some filename ->
        let header =
          {
            (tar_header_new_gnu ()) with
            th_size = Int64.of_int (String.length attachment.fa_buffer);
            th_mode = 0o600;
            th_mtime = 0L;
            th_entry_type = Entry_regular;
          }
        in
        match
          tar_builder_append_data builder header filename
            attachment.fa_buffer
        with
        | Error e -> Error e
        | Ok () ->
            filenames := filename :: !filenames;
            Ok (Rollout_appended filename)
  end

(* upload_archive: tar over GzEncoder(Compression::default())
   behind a BudgetWriter capped at max_bytes with the message
   "compressed rollout archive exceeds the size limit"; an archive
   with no entries is None. The envelope-framing size check
   (framing + archive + decimal digits of the archive length)
   stays with the Sentry layer; [rollout_archive_envelope_bytes]
   is its arithmetic. *)
let feedback_rollout_archive ~max_bytes attachments =
  let builder = tar_builder_create () in
  let filenames = ref [] in
  let rec go = function
    | [] -> Ok ()
    | attachment :: rest -> (
        match
          feedback_append_rollout builder filenames ~max_bytes attachment
        with
        | Error e -> Error e
        | Ok _ -> go rest)
  in
  match go attachments with
  | Error e -> Error e
  | Ok () ->
      if !filenames = [] then Ok None
      else begin
        let tar_bytes = tar_builder_finish builder in
        let gz =
          gzip_encode ~level:compression_default tar_bytes
        in
        let writer =
          budget_writer_create ~max_bytes
            ~limit_error:"compressed rollout archive exceeds the size limit"
        in
        match budget_writer_write writer gz with
        | Error e -> Error e
        | Ok _ ->
            Ok
              (Some
                 {
                   fa_filename = "rollouts.tar.gz";
                   fa_content_type = Some "application/gzip";
                   fa_buffer = budget_writer_contents writer;
                 })
      end

let rollout_archive_envelope_bytes ~framing_bytes ~archive_bytes =
  let digits =
    if archive_bytes <= 0 then 0
    else String.length (string_of_int archive_bytes) - 1
  in
  framing_bytes + archive_bytes + digits

(* plugin-materialization checked_tar_output_path: components must
   be Normal (and, on Windows, colon-free) or CurDir; ParentDir,
   RootDir and Prefix escape the extraction root; an all-CurDir
   path is empty. Returns the joined relative path. *)
let checked_tar_output_path ?(windows = false) entry_name =
  let components = String.split_on_char '/' entry_name in
  let rec go components acc has_component =
    match components with
    | [] ->
        if not has_component then
          Error
            (Invalid_data "plugin bundle tar entry has an empty path")
        else Ok (String.concat "/" (List.rev acc))
    | ("" | ".") :: rest -> go rest acc has_component
    | ".." :: _ ->
        Error
          (Invalid_data
             (Printf.sprintf
                "plugin bundle tar entry `%s` escapes extraction root"
                entry_name))
    | component :: rest ->
        if windows && String.contains component ':' then
          Error
            (Invalid_data
               (Printf.sprintf
                  "plugin bundle tar entry `%s` escapes extraction root"
                  entry_name))
        else go rest (component :: acc) true
  in
  if String.length entry_name > 0 && entry_name.[0] = '/' then
    Error
      (Invalid_data
         (Printf.sprintf
            "plugin bundle tar entry `%s` escapes extraction root"
            entry_name))
  else go components [] false

(* unpack_plugin_bundle_tar classification, as a pure plan:
   directories are created, regular files are extracted under a
   running total-size budget (checked add; overflow reports
   u64::MAX), links are rejected, every other type is unsupported.
   Error wording is PluginBundleUnpackError's. *)
type unpack_action =
  | Unpack_directory of string
  | Unpack_file of { up_path : string; up_size : int64; up_data : string }

let plugin_bundle_unpack_plan ?(windows = false) ~max_total_bytes entries =
  let extracted = ref 0L in
  let rec go entries acc =
    match entries with
    | [] -> Ok (List.rev acc)
    | entry :: rest -> (
        match checked_tar_output_path ~windows entry.te_path with
        | Error e -> Error e
        | Ok output_path ->
            let entry_type = entry.te_header.th_entry_type in
            if tar_entry_type_is_dir entry_type then
              go rest (Unpack_directory output_path :: acc)
            else if tar_entry_type_is_file entry_type then begin
              let next_total = Int64.add !extracted entry.te_size in
              if next_total < !extracted then
                Error
                  (File_too_large
                     (Printf.sprintf
                        "plugin bundle extracted size would be %Ld bytes, \
                         exceeding maximum total size of %Ld bytes"
                        Int64.max_int max_total_bytes))
              else if next_total > max_total_bytes then
                Error
                  (File_too_large
                     (Printf.sprintf
                        "plugin bundle extracted size would be %Ld bytes, \
                         exceeding maximum total size of %Ld bytes"
                        next_total max_total_bytes))
              else begin
                extracted := next_total;
                go rest
                  (Unpack_file
                     {
                       up_path = output_path;
                       up_size = entry.te_size;
                       up_data = entry.te_data;
                     }
                  :: acc)
              end
            end
            else if
              tar_entry_type_is_hard_link entry_type
              || tar_entry_type_is_symlink entry_type
            then
              Error
                (Invalid_data
                   (Printf.sprintf "plugin bundle tar entry `%s` is a link"
                      entry.te_path))
            else
              Error
                (Invalid_data
                   (Printf.sprintf
                      "plugin bundle tar entry `%s` has unsupported type %s"
                      entry.te_path
                      (tar_entry_type_debug entry_type))))
  in
  go entries []

(* Whole-buffer tar.gz helpers at the upstream level mapping:
   pack is Builder + GzEncoder(Compression::default()); unpack is
   GzDecoder (single member) + Archive::entries. *)
let tar_gz_pack ?(level = compression_default) entries =
  let builder = tar_builder_create () in
  let rec go = function
    | [] -> Ok ()
    | (header, path, data) :: rest -> (
        match tar_builder_append_data builder header path data with
        | Error e -> Error e
        | Ok () -> go rest)
  in
  match go entries with
  | Error e -> Error e
  | Ok () -> Ok (gzip_encode ~level (tar_builder_finish builder))

let tar_gz_unpack ?max_total_bytes bytes =
  match gzip_decode ?max_output:(Option.map Int64.to_int max_total_bytes) bytes with
  | Error e -> Error e
  | Ok tar_bytes -> tar_parse_entries ?max_total_bytes tar_bytes
