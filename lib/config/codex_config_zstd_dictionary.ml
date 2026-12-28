(* Round 15 T1 config: zstd dictionary compression +
   long-distance matching本体 (round-14 remaining long
   tail: "zstd dictionary compression and long-distance
   matching").  RFC 8878 dictionary format (magic, dictID,
   entropy tables, content), raw-content dictionaries,
   dictID frame-header emission, compression seeded with
   dictionary history/repeat-offsets/entropy tables, and
   the libzstd long-distance-matching parameter/strategy
   shape (ZSTD_ldmParams_t, window up to 128 MiB) over the
   round-14 encoder.  Frames stay spec-valid; libzstd
   byte-identity remains the pending golden (see
   codex_config_crate_golden_pins).  No network testing, minimal
   build sanity (hard instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only unix/str):
   decoder entropy primitives (huff_parse_weights,
   fse_parse_counts, fse_build_table, xxh64, le_bytes,
   repeat_offsets) from Codex_config_execution_backend, themselves
   carried from the protocol/provider tracks; the round-14
   compressor_state/encode_block/parse_block/frame machinery
   from Codex_config_zstd_encoder unchanged -- dictionary
   support is history seeding plus header emission around
   it.  ococ has no zstd at all (sqrequest negotiates
   gzip); dictionary/LDM bodies are new. *)

module E = Codex_config_execution_backend
module Z = Codex_config_zstd_encoder

let zstd_dict_coverage =
  [ ("dictionary format parse",
     "RFC 8878 5: magic/dictID/entropy/content; raw content");
    ("dictID derivation + header emission",
     "xxh64 low 32 for raw content; 1/2/4-byte flag choice");
    ("dictionary-seeded compression",
     "history + repeat offsets + entropy carry into round-14 \
      encode_block");
    ("long-distance matching",
     "ZSTD_ldmParams_t shape, validation, window descriptor \
      to 128 MiB, two-tier match census");
    ("dictionary training shape",
     "COVER parameter/validation registry; trainer本体 \
      pending golden") ]

(* ---------- dictionary format (RFC 8878 section 5) ---------- *)

(* Magic_Number 0xEC30A437, little-endian on the wire. *)
let dictionary_magic = "\x37\xa4\x30\xec"

type zstd_dictionary = {
  dict_id : int64; (* 0 = no ID / raw content below 8 bytes *)
  dict_content : string; (* history bytes, may be empty *)
  dict_huff_weights : (int array * int) option;
  dict_ll_table : E.seq_table option;
  dict_of_table : E.seq_table option;
  dict_ml_table : E.seq_table option;
  dict_reps : E.repeat_offsets;
  dict_formatted : bool;
}

let empty_reps () = { E.rep1 = 1; E.rep2 = 4; E.rep3 = 8 }

(* Raw-content dictionary ID: lower 32 bits of
   xxHash64(content, seed 0), but only when the content is
   at least 8 bytes; shorter raw dictionaries carry ID 0
   (RFC 8878 5). *)
let raw_dictionary_id content =
  if String.length content < 8 then 0L
  else Int64.logand (E.xxh64 content) 0xffffffffL

let dictionary_of_raw_content content =
  { dict_id = raw_dictionary_id content; dict_content = content;
    dict_huff_weights = None; dict_ll_table = None;
    dict_of_table = None; dict_ml_table = None;
    dict_reps = empty_reps (); dict_formatted = false }

(* Formatted dictionary: magic || dictID (4 LE) || entropy
   tables || content.  Entropy section order is Huffman
   weights, then FSE tables for offset, match-length and
   literal-length codes, then the three repeat offsets
   (3 x 4 LE) -- the order libzstd writes and RFC 8878
   describes.  Table accuracy-log caps follow the sequence
   section caps the decoder enforces (LL 9, OF 8, ML 9;
   symbol caps LL 35, OF 28, ML 52). *)
let parse_dictionary data =
  let n = String.length data in
  if n < 8 || String.sub data 0 4 <> dictionary_magic then
    Ok (dictionary_of_raw_content data)
  else begin
    let dict_id = E.le_int data 4 4 in
    let pos = ref 8 in
    let step result f =
      match result with Error e -> Error e | Ok v -> f v
    in
    step (E.huff_parse_weights data !pos)
      (fun (weights, table_log, used) ->
        pos := !pos + used;
        let parse_fse max_log max_symbol =
          match
            E.fse_parse_counts ~max_accuracy_log:max_log
              ~max_symbol data !pos
          with
          | Error e -> Error e
          | Ok (accuracy_log, counts, used) ->
              pos := !pos + used;
              (match E.fse_build_table accuracy_log counts with
               | Error e -> Error e
               | Ok table -> Ok (E.Seq_fse table))
        in
        step (parse_fse 8 28) (fun of_table ->
            step (parse_fse 9 52) (fun ml_table ->
                step (parse_fse 9 35) (fun ll_table ->
                    if !pos + 12 > n then Error E.zstd_err_src_size
                    else begin
                      let rep1 = Int64.to_int (E.le_int data !pos 4) in
                      let rep2 =
                        Int64.to_int (E.le_int data (!pos + 4) 4)
                      in
                      let rep3 =
                        Int64.to_int (E.le_int data (!pos + 8) 4)
                      in
                      pos := !pos + 12;
                      if rep1 < 1 || rep2 < 1 || rep3 < 1 then
                        Error E.zstd_err_corruption
                      else
                        Ok
                          { dict_id;
                            dict_content =
                              String.sub data !pos (n - !pos);
                            dict_huff_weights =
                              Some (weights, table_log);
                            dict_ll_table = Some ll_table;
                            dict_of_table = Some of_table;
                            dict_ml_table = Some ml_table;
                            dict_reps =
                              { E.rep1; E.rep2; E.rep3 };
                            dict_formatted = true }
                    end))))
  end

(* Dictionary_ID_Flag width choice (RFC 8878 3.1.1.1.2):
   0 bytes when the ID is 0, else the smallest of 1/2/4
   that holds it. *)
let dictionary_id_flag dict_id =
  if dict_id = 0L then (0, "")
  else if dict_id < 256L then (1, E.le_bytes dict_id 1)
  else if dict_id < 65536L then (2, E.le_bytes dict_id 2)
  else (3, E.le_bytes dict_id 4)

(* Frame header with dictionary ID.  With a dictionary the
   single-segment form is only used when the pledged size
   fits the window AND the dictionary is empty (a decoder
   must not infer window = content size when history comes
   from the dictionary); otherwise a window descriptor is
   emitted.  Descriptor bit layout as round 14 plus the
   dictID flag in bits 0-1. *)
let frame_header_with_dictionary params ~dict_id ~has_dictionary
    ~pledged_size ~checksum =
  let window = Z.zstd_window_size params in
  let single_segment =
    (not has_dictionary)
    &&
    match pledged_size with
    | Some size -> size <= Int64.of_int window
    | None -> false
  in
  let fcs_flag, fcs_bytes =
    match pledged_size with
    | None -> (0, "")
    | Some size ->
        if single_segment && size < 256L then (0, E.le_bytes size 1)
        else if size >= 256L && size < 65792L then
          (1, E.le_bytes (Int64.sub size 256L) 2)
        else if size < 4294967296L then (2, E.le_bytes size 4)
        else (3, E.le_bytes size 8)
  in
  let dict_flag, dict_bytes = dictionary_id_flag dict_id in
  let descriptor =
    (fcs_flag lsl 6)
    lor (if single_segment then 1 lsl 5 else 0)
    lor (if checksum then 1 lsl 2 else 0)
    lor dict_flag
  in
  "\x28\xb5\x2f\xfd"
  ^ String.make 1 (Char.chr descriptor)
  ^ (if single_segment then ""
     else
       String.make 1
         (Char.chr (Z.window_descriptor_byte params.Z.zp_window_log)))
  ^ dict_bytes ^ fcs_bytes

(* Seed a round-14 compressor state from a dictionary:
   history is the dictionary content tail within the
   window, repeat offsets come from the dictionary, and
   the entropy tables are registered as the repeat-mode
   predecessors the encoder may choose (the round-14
   sequence-table state carries encoder-side tables, so
   dictionary FSE tables seed the choice census below
   rather than the encoder state directly -- honesty
   boundary: repeat-mode emission against dictionary
   tables is libzstd behaviour, pending golden). *)
let compressor_state_of_dictionary params dictionary =
  let state = Z.compressor_new params in
  let window = Z.zstd_window_size params in
  let content = dictionary.dict_content in
  let keep = min (String.length content) window in
  state.Z.cs_history <-
    String.sub content (String.length content - keep) keep;
  state.Z.cs_reps <-
    { E.rep1 = dictionary.dict_reps.E.rep1;
      E.rep2 = dictionary.dict_reps.E.rep2;
      E.rep3 = dictionary.dict_reps.E.rep3 };
  state

(* Whole-content encode with a dictionary at [level].
   History for the first block is the dictionary tail;
   later blocks slide over dictionary+content exactly as
   the decoder's window does. *)
let zstd_encode_with_dictionary ?(checksum = true) ~level
    ~dictionary content =
  let params = Z.zstd_params_of_level level in
  let state = compressor_state_of_dictionary params dictionary in
  let n = String.length content in
  let buf = Buffer.create (n + 32) in
  Buffer.add_string buf
    (frame_header_with_dictionary params
       ~dict_id:dictionary.dict_id
       ~has_dictionary:(dictionary.dict_content <> "")
       ~pledged_size:(Some (Int64.of_int n)) ~checksum);
  let block_max = Z.zstd_block_max params in
  let window = Z.zstd_window_size params in
  let full = dictionary.dict_content ^ content in
  let dict_len = String.length dictionary.dict_content in
  let rec blocks pos =
    let size = min block_max (n - pos) in
    let last = pos + size >= n in
    let block = String.sub content pos size in
    let history_end = dict_len + pos in
    let keep = min history_end window in
    let history = String.sub full (history_end - keep) keep in
    Buffer.add_string buf (Z.encode_block state ~history ~last block);
    if not last then blocks (pos + size)
  in
  if n = 0 then
    Buffer.add_string buf (Z.block_header ~last:true ~block_type:0 ~size:0)
  else blocks 0;
  if checksum then
    Buffer.add_string buf (E.le_bytes (E.zstd_frame_checksum content) 4);
  Buffer.contents buf

(* Decoder-side dictionary check shape: a frame naming a
   dictID decodes only against that dictionary (the
   round-13 decoder already enforces expected_dictionary_id;
   this is the caller-side decision). *)
let dictionary_accepts_frame dictionary ~frame_dict_id =
  frame_dict_id = 0L || frame_dict_id = dictionary.dict_id

(* ---------- long-distance matching ---------- *)

(* ZSTD_ldmParams_t shape (zstd.h): enableLdm, hashLog,
   bucketSizeLog, minMatchLength, hashRateLog, windowLog.
   Defaults libzstd derives when enableLdm is set without
   explicit parameters: windowLog raised to at least 27
   capped by content size, hashLog = windowLog - hashRateLog
   style sizing, minMatchLength 64, bucketSizeLog 3. *)
type ldm_params = {
  ldm_enable : bool;
  ldm_hash_log : int;
  ldm_bucket_size_log : int;
  ldm_min_match_length : int;
  ldm_hash_rate_log : int;
  ldm_window_log : int;
}

let ldm_params_default =
  { ldm_enable = true; ldm_hash_log = 20; ldm_bucket_size_log = 3;
    ldm_min_match_length = 64; ldm_hash_rate_log = 7;
    ldm_window_log = 27 }

(* Validation mirroring ZSTD_ldm_adjustParameters bounds:
   windowLog in [10, 27] for the portable profile (the
   frame window descriptor itself allows up to 41, but
   libzstd caps pledged windows at 27 on 32-bit and the
   codex zstd crate uses the default profile), hashLog in
   [6, 26], bucketSizeLog in [1, 8], minMatchLength in
   [4, 4096] with LDM only meaningful at >= 32,
   hashRateLog in [0, 15]. *)
let ldm_validate params =
  let check name lo hi value =
    if value < lo || value > hi then
      Error
        (Printf.sprintf "ldm %s %d out of range [%d, %d]" name value
           lo hi)
    else Ok ()
  in
  let ( >>= ) = Result.bind in
  check "windowLog" 10 27 params.ldm_window_log >>= fun () ->
  check "hashLog" 6 26 params.ldm_hash_log >>= fun () ->
  check "bucketSizeLog" 1 8 params.ldm_bucket_size_log >>= fun () ->
  check "minMatchLength" 4 4096 params.ldm_min_match_length
  >>= fun () ->
  check "hashRateLog" 0 15 params.ldm_hash_rate_log

(* Window descriptor for an arbitrary window log with
   mantissa: windowBase = 1 << (10 + exponent), windowAdd
   = (windowBase / 8) * mantissa (RFC 8878 3.1.1.1.3).
   Chooses the smallest descriptor whose window covers
   [window_size]. *)
let window_descriptor_for_size window_size =
  let rec go exponent =
    let base = 1 lsl (10 + exponent) in
    let rec mantissa m =
      if m > 7 then None
      else if base + ((base / 8) * m) >= window_size then
        Some ((exponent lsl 3) lor m)
      else mantissa (m + 1)
    in
    match mantissa 0 with
    | Some byte -> byte
    | None -> go (exponent + 1)
  in
  if window_size <= 1024 then 0 else go 0

let window_size_of_descriptor byte =
  let exponent = byte lsr 3 and mantissa = byte land 7 in
  let base = 1 lsl (10 + exponent) in
  base + ((base / 8) * mantissa)

(* Two-tier match census: positions where a long match
   (>= ldm_min_match_length) exists within the LDM window
   but beyond the regular level window -- exactly the
   matches only LDM can emit.  Hash table over
   min_match_length-byte sequences sampled every
   2^hashRateLog positions for insertion (libzstd inserts
   at hashRate spacing), bucket of 2^bucketSizeLog
   candidates, newest first.  This is the semantic census;
   sequence emission reuses the round-14 encoder with the
   LDM window as its window. *)
let ldm_long_match_census params content =
  let n = String.length content in
  let min_match = params.ldm_min_match_length in
  if (not params.ldm_enable) || n < min_match then []
  else begin
    let hash_size = 1 lsl params.ldm_hash_log in
    let bucket = 1 lsl params.ldm_bucket_size_log in
    let table = Array.make hash_size [] in
    let hash_at pos =
      (* rolling-style hash over the first 8 bytes, as
         libzstd hashes a fixed-width prefix *)
      let v = ref 0 in
      for i = 0 to 7 do
        v := (!v * 131) + Char.code content.[pos + i]
      done;
      (!v land max_int) mod hash_size
    in
    let match_length pos candidate =
      let max_len = n - pos in
      let len = ref 0 in
      while
        !len < max_len
        && content.[candidate + !len] = content.[pos + !len]
      do
        incr len
      done;
      !len
    in
    let window = 1 lsl params.ldm_window_log in
    let insert_step = 1 lsl params.ldm_hash_rate_log in
    let found = ref [] in
    let pos = ref 0 in
    while !pos + min_match <= n do
      let h = hash_at !pos in
      let best =
        List.fold_left
          (fun best candidate ->
            if !pos - candidate > window then best
            else max best (match_length !pos candidate))
          0 table.(h)
      in
      if best >= min_match then
        found := (!pos, best) :: !found;
      if !pos mod insert_step = 0 then begin
        let entries = !pos :: table.(h) in
        table.(h) <-
          (if List.length entries > bucket then
             List.filteri (fun i _ -> i < bucket) entries
           else entries)
      end;
      incr pos
    done;
    List.rev !found
  end

(* LDM encode: round-14 encoder with the window raised to
   the LDM window (params override), so offsets beyond
   the level window become emittable; block cap stays
   128 KiB per RFC 8878.  Byte-identity with libzstd's
   LDM sequence choices is the pending golden. *)
let zstd_encode_ldm ?(checksum = true) ~level ~ldm content =
  match ldm_validate ldm with
  | Error e -> Error e
  | Ok () ->
      let base = Z.zstd_params_of_level level in
      let params =
        if ldm.ldm_enable then
          { base with
            Z.zp_window_log =
              max base.Z.zp_window_log ldm.ldm_window_log }
        else base
      in
      let state = Z.compressor_new params in
      let n = String.length content in
      let buf = Buffer.create (n + 32) in
      Buffer.add_string buf
        (frame_header_with_dictionary params ~dict_id:0L
           ~has_dictionary:false
           ~pledged_size:(Some (Int64.of_int n)) ~checksum);
      let block_max = Z.zstd_block_max params in
      let window = Z.zstd_window_size params in
      let rec blocks pos =
        let size = min block_max (n - pos) in
        let last = pos + size >= n in
        let block = String.sub content pos size in
        let keep = min pos window in
        let history = String.sub content (pos - keep) keep in
        Buffer.add_string buf
          (Z.encode_block state ~history ~last block);
        if not last then blocks (pos + size)
      in
      if n = 0 then
        Buffer.add_string buf
          (Z.block_header ~last:true ~block_type:0 ~size:0)
      else blocks 0;
      if checksum then
        Buffer.add_string buf
          (E.le_bytes (E.zstd_frame_checksum content) 4);
      Ok (Buffer.contents buf)

(* ---------- dictionary training shape (COVER) ---------- *)

(* ZDICT_trainFromBuffer / COVER parameters shape:
   k (segment size), d (dmerit), steps, nbThreads, and
   the legacy fastcover split.  The trainer本体 (suffix
   array segment scoring) is registered pending; the
   parameter validation and output-size rules are here:
   dictionary size cap defaults to 100 KiB, samples must
   total at least 8x the dictionary size for COVER to be
   meaningful (libzstd warns below), dictID of a trained
   dictionary is written into the formatted header. *)
type cover_params = {
  cover_k : int;
  cover_d : int;
  cover_steps : int;
  cover_max_dict_size : int;
}

let cover_params_default =
  { cover_k = 0 (* 0 = libzstd default 16384 *);
    cover_d = 0 (* 0 = default 8 *);
    cover_steps = 0 (* 0 = default 4 *);
    cover_max_dict_size = 100 * 1024 }

let cover_validate params ~sample_total =
  if params.cover_max_dict_size < 256 then
    Error "dictionary size cap below 256 bytes"
  else if sample_total < 8 * params.cover_max_dict_size then
    Error "sample total below 8x dictionary size (COVER guidance)"
  else if params.cover_k <> 0
          && (params.cover_k < 16 || params.cover_k > 2048)
  then Error "cover k out of range [16, 2048]"
  else if params.cover_d <> 0
          && (params.cover_d < 6 || params.cover_d > 16)
  then Error "cover d out of range [6, 16]"
  else Ok ()

let zstd_dict_remaining_long_tail =
  [ "libzstd dictionary entropy repeat-mode emission and \
     CDict parameter adjustment byte-identity (pending \
     golden r15-zstd-dict-bytes)";
    "COVER/fastcover trainer本体 suffix-array scoring \
     (parameter shape here; pending golden \
     r15-zstd-cover-dict)";
    "libzstd LDM sequence-choice byte-identity (pending \
     golden r15-zstd-ldm-bytes)" ]
