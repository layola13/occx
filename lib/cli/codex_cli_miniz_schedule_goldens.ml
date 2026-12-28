(* Cli round-15 miniz goldens / schedule semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Deepens the round-13/14 registered long tail item "miniz byte
   identity at the crate's exact code-buffer schedule (goldens
   hand-derived not crate-captured)": the flate2 -> miniz_oxide
   level/flush/status constant tables, zlib/gzip header
   derivation, stored-block chunking, a token-granularity
   code-buffer flush schedule model, dictionary-window rules,
   and a second hand-derived golden set whose bytes are fully
   determined by the format (stored blocks, headers, checksums)
   rather than by match-search choices.  Byte identity for
   compressed (non-stored) blocks remains explicitly unclaimed:
   it needs crate-captured vectors, which the hard rule forbids
   producing this round.

   Reuse: in-library only -- Codex_cli_miniz_flush_huffman (flush
   kinds, code-buffer thresholds, byte_golden + verdict),
   Codex_cli_root_interpreter (tokenisation, miniz_gzip, golden
   comparator), Codex_cli_codec_hash_primitives (stored deflate,
   zlib_encode, crc32/adler32, inflate).  ococ lib/cli.ml,
   lib/platform.ml, lib/http_server.ml and sqrequest/ checked:
   no miniz/flate2 wording, nothing carried verbatim per lion
   criterion; no link to ocaml_opencode_lib.  New-write share:
   100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module Root_interp = Codex_cli_root_interpreter
module Miniz_flush = Codex_cli_miniz_flush_huffman

(* ================================================================ *)
(* 1. miniz C-API constant tables (mz_compat / tdefl shape)         *)
(* ================================================================ *)

(* Flush values as flate2's FlushCompress maps onto miniz:
   None -> MZ_NO_FLUSH, Sync -> MZ_SYNC_FLUSH, Full ->
   MZ_FULL_FLUSH, Finish -> MZ_FINISH.  MZ_PARTIAL_FLUSH and
   MZ_BLOCK exist in miniz but flate2 exposes no spelling for
   them, so codex (via flate2) can never request them. *)
let mz_no_flush = 0
let mz_partial_flush = 1
let mz_sync_flush = 2
let mz_full_flush = 3
let mz_finish = 4
let mz_block = 5

let mz_flush_of_kind = function
  | Miniz_flush.Flush_none -> mz_no_flush
  | Miniz_flush.Flush_partial -> mz_partial_flush
  | Miniz_flush.Flush_sync -> mz_sync_flush
  | Miniz_flush.Flush_full -> mz_full_flush
  | Miniz_flush.Flush_finish -> mz_finish

let flate2_exposes_flush = function
  | Miniz_flush.Flush_partial -> false
  | Miniz_flush.Flush_none | Miniz_flush.Flush_sync | Miniz_flush.Flush_full
  | Miniz_flush.Flush_finish ->
      true

(* Status codes returned across the miniz compat layer; flate2
   maps MZ_STREAM_END to Status::StreamEnd, MZ_OK to
   Status::Ok, MZ_BUF_ERROR to Status::BufError and the rest to
   DecompressError / CompressError.  MZ_NEED_DICT surfaces only
   on inflate of a zlib stream with FDICT set. *)
let mz_ok = 0
let mz_stream_end = 1
let mz_need_dict = 2
let mz_errno = -1
let mz_stream_error = -2
let mz_data_error = -3
let mz_mem_error = -4
let mz_buf_error = -5
let mz_version_error = -6
let mz_param_error = -10000

type flate2_status = Status_ok | Status_stream_end | Status_buf_error
  | Status_error of int

let flate2_status_of_mz = function
  | 0 -> Status_ok
  | 1 -> Status_stream_end
  | -5 -> Status_buf_error
  | other -> Status_error other

(* ================================================================ *)
(* 2. Level mapping: flate2 Compression -> miniz level              *)
(* ================================================================ *)

(* flate2 Compression is a 0..=9 newtype: none = 0, fast = 1,
   best = 9, default = 6; values above 9 are clamped by
   Compression::new.  miniz additionally defines level 10
   (MZ_UBER_COMPRESSION, exhaustive search) which flate2 cannot
   spell, so codex never reaches it.  Level 0 is stored-only;
   levels 1..=3 force static Huffman (round-13); the probe
   budget table is round-12's. *)
let mz_uber_compression = 10
let flate2_level_none = 0
let flate2_level_fast = 1
let flate2_level_default = 6
let flate2_level_best = 9

let flate2_clamp_level level = max 0 (min 9 level)
let miniz_level_of_flate2 level = flate2_clamp_level level
let level_is_stored_only level = flate2_clamp_level level = 0
let level_forces_static level =
  let level = flate2_clamp_level level in
  level >= 1 && level <= 3

(* ================================================================ *)
(* 3. zlib header derivation (RFC 1950, miniz tdefl spelling)       *)
(* ================================================================ *)

(* CMF = 0x78 (32K window, deflate).  FLG carries FLEVEL in the
   top two bits -- level < 2 -> 0, level < 6 -> 1, level = 6 ->
   2, level > 6 -> 3 -- plus FCHECK making (CMF<<8 | FLG) a
   multiple of 31.  FDICT is never set by the compressor; an
   inflater meeting FDICT must demand the dictionary
   (MZ_NEED_DICT) before producing output. *)
let zlib_flevel level =
  let level = flate2_clamp_level level in
  if level < 2 then 0 else if level < 6 then 1 else if level = 6 then 2
  else 3

let zlib_header level =
  let cmf = 0x78 in
  let flg_base = zlib_flevel level lsl 6 in
  let check = (31 - (((cmf lsl 8) lor flg_base) mod 31)) mod 31 in
  String.init 2 (fun i ->
      Char.chr (if i = 0 then cmf else flg_base lor check))

let zlib_header_table =
  [
    (0, "7801");
    (1, "7801");
    (2, "785e");
    (5, "785e");
    (6, "789c");
    (9, "78da");
  ]

let zlib_header_ok header =
  String.length header = 2
  && Char.code header.[0] land 0x0f = 8
  && Char.code header.[0] lsr 4 <= 7
  && ((Char.code header.[0] lsl 8) lor Char.code header.[1]) mod 31 = 0

let zlib_header_has_fdict header =
  String.length header = 2 && Char.code header.[1] land 0x20 <> 0

(* ================================================================ *)
(* 4. gzip header derivation (RFC 1952, flate2 GzEncoder shape)     *)
(* ================================================================ *)

(* Fixed 10-byte header as round-13's empty golden pins:
   1f 8b 08 00, MTIME = 0 (flate2 default header carries no
   timestamp unless GzBuilder::mtime is set), XFL by level
   (9 -> 2 maximum compression, 1 -> 4 fastest, else 0),
   OS = 255 (unknown; flate2 does not stamp the host OS).
   No FEXTRA/FNAME/FCOMMENT/FHCRC in the default shape.  The
   trailer is CRC-32 then ISIZE mod 2^32, both little-endian. *)
let gzip_xfl level =
  let level = flate2_clamp_level level in
  if level = 9 then 2 else if level = 1 then 4 else 0

let gzip_header level =
  "\x1f\x8b\x08\x00\x00\x00\x00\x00"
  ^ String.make 1 (Char.chr (gzip_xfl level))
  ^ "\xff"

let gzip_trailer data =
  let crc = P.crc32 data in
  let isize = String.length data mod 0x100000000 in
  String.init 8 (fun i ->
      if i < 4 then
        Char.chr
          (Int32.to_int
             (Int32.logand
                (Int32.shift_right_logical crc (8 * i))
                0xffl))
      else Char.chr ((isize lsr (8 * (i - 4))) land 0xff))

let gzip_stored data =
  gzip_header 0 ^ P.deflate_stored data ^ gzip_trailer data

(* ================================================================ *)
(* 5. Stored-block chunking and dictionary-window rules             *)
(* ================================================================ *)

(* A stored block carries at most 65535 bytes (16-bit LEN);
   longer stored output splits into consecutive stored blocks
   with BFINAL only on the last, each byte-aligned with its
   own LEN/NLEN pair.  Level 0 over 70000 bytes is therefore
   two blocks: 65535 + 4465. *)
let stored_block_max = 65535

let stored_block_sizes len =
  let rec go remaining acc =
    if remaining <= stored_block_max then List.rev (remaining :: acc)
    else go (remaining - stored_block_max) (stored_block_max :: acc)
  in
  if len < 0 then [] else go len []

(* Dictionary: 32K sliding window; match length 3..258, distance
   1..32768 and never reaching before the start of the stream
   or across a full-flush reset.  A sync flush keeps the
   dictionary (matches may span it); a full flush empties it
   (the next block tokenises standalone, round-13). *)
let miniz_window_size = 32768
let miniz_min_match = 3
let miniz_max_match = 258

let match_distance_ok ~position ~distance ~since_full_flush =
  distance >= 1 && distance <= miniz_window_size
  && distance <= position && distance <= since_full_flush

let match_length_ok length =
  length >= miniz_min_match && length <= miniz_max_match

(* ================================================================ *)
(* 6. Code-buffer flush schedule model (token granularity)          *)
(* ================================================================ *)

(* Round-13 pinned the thresholds (64K code-buffer entries,
   128K buffered input); this model runs them over a token
   stream: each literal and each match occupies one code-buffer
   entry, input bytes accumulate by token span, and a block
   boundary is predicted wherever miniz_should_flush fires
   under Flush_none.  Explicit flushes force a boundary at
   their position regardless of fill; finish marks the final
   boundary BFINAL.  This is the schedule the crate-captured
   goldens must eventually match; until then it is a model,
   labelled as such, not a byte-identity claim. *)
type schedule_token = Sched_literal | Sched_match of int
(* match span in input bytes *)

let schedule_token_entries = function
  | Sched_literal -> 1
  | Sched_match _ -> 1

let schedule_token_input = function
  | Sched_literal -> 1
  | Sched_match span -> span

type schedule_boundary = {
  sb_after_token : int; (* index of last token in the block *)
  sb_reason : string; (* "code-buffer" | "input" | flush kind *)
  sb_bfinal : bool;
  sb_resets_dictionary : bool;
}

(* [flushes] maps token index -> flush kind requested after
   that token.  Returns boundaries in order. *)
let schedule_boundaries tokens flushes =
  let rec go index entries input acc = function
    | [] ->
        List.rev
          ({
             sb_after_token = index - 1;
             sb_reason = "finish";
             sb_bfinal = true;
             sb_resets_dictionary = false;
           }
          :: acc)
    | token :: rest ->
        let entries = entries + schedule_token_entries token in
        let input = input + schedule_token_input token in
        let explicit = List.assoc_opt index flushes in
        let boundary reason resets =
          {
            sb_after_token = index;
            sb_reason = reason;
            sb_bfinal = false;
            sb_resets_dictionary = resets;
          }
        in
        (match explicit with
        | Some Miniz_flush.Flush_finish ->
            List.rev
              ({
                 sb_after_token = index;
                 sb_reason = "finish";
                 sb_bfinal = true;
                 sb_resets_dictionary = false;
               }
              :: acc)
        | Some flush ->
            go (index + 1) 0 0
              (boundary
                 (match flush with
                 | Miniz_flush.Flush_sync -> "sync-flush"
                 | Miniz_flush.Flush_full -> "full-flush"
                 | Miniz_flush.Flush_partial -> "partial-flush"
                 | Miniz_flush.Flush_none -> "explicit-none"
                 | Miniz_flush.Flush_finish -> "finish")
                 (Miniz_flush.miniz_flush_resets_dictionary flush)
              :: acc)
              rest
        | None ->
            if entries >= Miniz_flush.miniz_lz_code_buf_entries then
              go (index + 1) 0 0 (boundary "code-buffer" false :: acc) rest
            else if input >= Miniz_flush.miniz_flush_input_threshold then
              go (index + 1) 0 0 (boundary "input" false :: acc) rest
            else go (index + 1) entries input acc rest)
  in
  go 0 0 0 [] tokens

(* BFINAL discipline: exactly one boundary, the last, carries
   BFINAL; a stream that ends exactly on a code-buffer boundary
   still gets its finish boundary (possibly an empty final
   block), never a retroactively-finalised full block. *)
let schedule_bfinal_discipline boundaries =
  match List.rev boundaries with
  | [] -> false
  | last :: rest ->
      last.sb_bfinal
      && List.for_all (fun b -> not b.sb_bfinal) rest

(* ================================================================ *)
(* 7. Hand-derived goldens, format-determined bytes only            *)
(* ================================================================ *)

(* Every expected byte string below is forced by RFC 1950/1951/
   1952 framing, stored-block layout or the checksum
   definitions -- no match-search or Huffman choice is
   involved, so these goldens are exact, not approximate.
   Compared through the round-13 verdict / round-12 comparator. *)
let schedule_goldens () : Miniz_flush.byte_golden list =
  [
    {
      Miniz_flush.bg_case = "deflate-stored-empty";
      bg_expected_hex = "010000ffff";
      bg_actual = P.deflate_stored "";
    };
    {
      Miniz_flush.bg_case = "deflate-stored-abc";
      bg_expected_hex = "010300fcff616263";
      bg_actual = P.deflate_stored "abc";
    };
    {
      Miniz_flush.bg_case = "zlib-header-level0";
      bg_expected_hex = "7801";
      bg_actual = zlib_header 0;
    };
    {
      Miniz_flush.bg_case = "zlib-header-level2";
      bg_expected_hex = "785e";
      bg_actual = zlib_header 2;
    };
    {
      Miniz_flush.bg_case = "zlib-header-level6";
      bg_expected_hex = "789c";
      bg_actual = zlib_header 6;
    };
    {
      Miniz_flush.bg_case = "zlib-header-level9";
      bg_expected_hex = "78da";
      bg_actual = zlib_header 9;
    };
    {
      Miniz_flush.bg_case = "zlib-stored-abc";
      (* 7801 + stored abc + adler32("abc") = 024d0127 *)
      bg_expected_hex = "7801010300fcff616263024d0127";
      bg_actual =
        zlib_header 0 ^ P.deflate_stored "abc"
        ^ String.init 4 (fun i ->
              Char.chr
                (Int32.to_int
                   (Int32.logand
                      (Int32.shift_right_logical (P.adler32 "abc")
                         (8 * (3 - i)))
                      0xffl)));
    };
    {
      Miniz_flush.bg_case = "gzip-header-level9-xfl2";
      bg_expected_hex = "1f8b08000000000002ff";
      bg_actual = gzip_header 9;
    };
    {
      Miniz_flush.bg_case = "gzip-header-level1-xfl4";
      bg_expected_hex = "1f8b08000000000004ff";
      bg_actual = gzip_header 1;
    };
    {
      Miniz_flush.bg_case = "gzip-stored-abc";
      (* header + stored abc + crc32("abc")=352441c2 LE + isize 3 *)
      bg_expected_hex =
        "1f8b08000000000000ff010300fcff616263c241243503000000";
      bg_actual = gzip_stored "abc";
    };
    {
      Miniz_flush.bg_case = "crc32-abc";
      bg_expected_hex = "352441c2";
      bg_actual =
        String.init 4 (fun i ->
            Char.chr
              (Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical (P.crc32 "abc")
                       (8 * (3 - i)))
                    0xffl)));
    };
    {
      Miniz_flush.bg_case = "adler32-abc";
      bg_expected_hex = "024d0127";
      bg_actual =
        String.init 4 (fun i ->
            Char.chr
              (Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical (P.adler32 "abc")
                       (8 * (3 - i)))
                    0xffl)));
    };
  ]

let schedule_goldens_check () = List.map Miniz_flush.byte_golden_verdict (schedule_goldens ())

(* Round-trip shape over the schedule model inputs (asserted in
   selftest, not run under the hard rule): stored gzip/zlib
   framings inflate back, and the schedule model keeps BFINAL
   discipline on a synthetic token stream crossing both
   thresholds. *)
let stored_framing_roundtrip data =
  P.inflate (P.deflate_stored data) = Ok data

let schedule_model_check () =
  let tokens =
    List.init 70000 (fun _ -> Sched_literal)
    @ [ Sched_match 258; Sched_literal ]
  in
  let boundaries = schedule_boundaries tokens [ (10, Miniz_flush.Flush_sync) ] in
  schedule_bfinal_discipline boundaries
  && List.exists (fun b -> b.sb_reason = "sync-flush") boundaries
  && List.exists (fun b -> b.sb_reason = "code-buffer") boundaries
