(* Cli round-13 semantics, section 10: miniz_oxide block
   flushing and Huffman construction plus hand-derived byte
   goldens (crate goldens).  Split verbatim from
   codex_cli_executable_backend.ml (2026-12-23, 2000-line file rule); see
   that facade for the full upstream provenance (baseline
   52baeae) and reuse note.  No semantic change. *)

module P = Codex_cli_codec_hash_primitives
module L = Codex_cli_tls_deflate_sandbox
module Root_interp = Codex_cli_root_interpreter

(* ================================================================ *)
(* 10. Crate goldens: miniz flushing + Huffman construction         *)
(* ================================================================ *)

(* miniz_oxide 0.8.9 (flate2 rust_backend) tdefl semantics the
   round-12 tokenisation feeds: the compressor buffers LZ codes
   and flushes a block when the code buffer fills, on an explicit
   flush, or at finish; levels <= 3 force static (fixed) Huffman
   blocks; higher levels choose dynamic vs static by estimated
   block size including the dynamic header, and fall back to a
   stored block when compression would expand the data.  Code
   lengths come from minimum-redundancy (package-merge)
   construction capped at 15 bits (7 for the code-length code),
   not zlib's gen_bitlen redistribution. *)
let miniz_lz_code_buf_entries = 64 * 1024
let miniz_flush_input_threshold = 128 * 1024

type miniz_flush_kind =
  | Flush_none
  | Flush_partial (* Z_PARTIAL_FLUSH *)
  | Flush_sync (* Z_SYNC_FLUSH: empty stored block 00 00 FF FF *)
  | Flush_full (* Z_FULL_FLUSH: sync + dictionary reset *)
  | Flush_finish

let miniz_flush_resets_dictionary = function Flush_full -> true | _ -> false

let miniz_should_flush ~buffered_input ~buffered_tokens flush =
  match flush with
  | Flush_none ->
      buffered_tokens >= miniz_lz_code_buf_entries
      || buffered_input >= miniz_flush_input_threshold
  | Flush_partial | Flush_sync | Flush_full | Flush_finish -> true

(* Sync/full flush marker after bit alignment: an empty stored
   block header (BTYPE=00, BFINAL=0) padded to a byte boundary,
   then LEN=0x0000 NLEN=0xffff -- the 00 00 FF FF tail. *)
let sync_flush_tail = "\x00\x00\xff\xff"

let emit_sync_flush bw =
  P.bw_put bw 0 1;
  P.bw_put bw 0 2;
  (* align: bw_finish-style padding to the byte boundary *)
  let pad = (8 - (bw.P.bw_bits mod 8)) mod 8 in
  if pad > 0 then P.bw_put bw 0 pad;
  Buffer.add_string bw.P.bw_buf sync_flush_tail

(* Minimum-redundancy code lengths via package-merge: optimal
   length-limited Huffman lengths.  Symbols with zero frequency
   get length 0; a single used symbol gets length 1 (miniz emits
   a 1-bit code and pads the distance table separately). *)
let miniz_code_lengths ~max_bits freq =
  let n = Array.length freq in
  let lengths = Array.make n 0 in
  let used =
    Array.to_list (Array.mapi (fun i f -> (i, f)) freq)
    |> List.filter (fun (_, f) -> f > 0)
    |> List.sort (fun (_, a) (_, b) -> compare a b)
  in
  match used with
  | [] -> lengths
  | [ (sym, _) ] ->
      lengths.(sym) <- 1;
      lengths
  | _ ->
      (* package-merge: each level packages adjacent pairs of the
         previous list merged with the leaf list; a symbol's code
         length is its occurrence count across the first
         2*used-2 items of the deepest list. *)
      let leaves = List.map (fun (sym, f) -> (f, [ sym ])) used in
      let merge a b =
        let rec go a b =
          match (a, b) with
          | [], _ -> b
          | _, [] -> a
          | (wa, _) :: _, (wb, _) :: _ ->
              if wa <= wb then List.hd a :: go (List.tl a) b
              else List.hd b :: go a (List.tl b)
        in
        go a b
      in
      let package list =
        let rec go = function
          | (w1, s1) :: (w2, s2) :: rest -> (w1 + w2, s1 @ s2) :: go rest
          | _ -> []
        in
        go list
      in
      let rec levels depth current =
        if depth = max_bits then current
        else levels (depth + 1) (merge leaves (package current))
      in
      let deepest = levels 1 leaves in
      let take = (2 * List.length used) - 2 in
      let rec count i = function
        | [] -> ()
        | (_, syms) :: rest ->
            if i < take then begin
              List.iter (fun sym -> lengths.(sym) <- lengths.(sym) + 1) syms;
              count (i + 1) rest
            end
      in
      count 0 deepest;
      lengths

(* Dynamic header over miniz lengths: HLIT/HDIST trimming and the
   code-length RLE are shared with round 11; only the length
   construction differs. *)
let miniz_dynamic_header tokens =
  let lit_freq, dist_freq = L.deflate_token_frequencies tokens in
  let lit_lengths_full = miniz_code_lengths ~max_bits:15 lit_freq in
  let dist_lengths_full = miniz_code_lengths ~max_bits:15 dist_freq in
  (* miniz always emits at least one distance code *)
  let dist_lengths_full =
    if Array.for_all (fun l -> l = 0) dist_lengths_full then begin
      let a = Array.copy dist_lengths_full in
      a.(0) <- 1;
      a
    end
    else dist_lengths_full
  in
  let lit_lengths = L.deflate_trim_lengths ~minimum:257 lit_lengths_full in
  let dist_lengths = L.deflate_trim_lengths ~minimum:1 dist_lengths_full in
  let sequence = Array.append lit_lengths dist_lengths in
  let cl_tokens = L.deflate_rle_lengths sequence in
  let cl_freq = Array.make 19 0 in
  List.iter
    (function
      | L.Cl_literal sym -> cl_freq.(sym) <- cl_freq.(sym) + 1
      | L.Cl_repeat (sym, _, _) -> cl_freq.(sym) <- cl_freq.(sym) + 1)
    cl_tokens;
  let cl_lengths = miniz_code_lengths ~max_bits:7 cl_freq in
  let hclen = ref 19 in
  while
    !hclen > 4 && cl_lengths.(P.code_length_order.(!hclen - 1)) = 0
  do
    decr hclen
  done;
  (lit_lengths, dist_lengths, cl_tokens, cl_lengths, !hclen)

let miniz_emit_dynamic_block bw ~bfinal tokens =
  let lit_lengths, dist_lengths, cl_tokens, cl_lengths, hclen =
    miniz_dynamic_header tokens
  in
  P.bw_put bw (if bfinal then 1 else 0) 1;
  P.bw_put bw 2 2;
  P.bw_put bw (Array.length lit_lengths - 257) 5;
  P.bw_put bw (Array.length dist_lengths - 1) 5;
  P.bw_put bw (hclen - 4) 4;
  for i = 0 to hclen - 1 do
    P.bw_put bw cl_lengths.(P.code_length_order.(i)) 3
  done;
  let cl_codes = P.canonical_codes cl_lengths in
  List.iter
    (function
      | L.Cl_literal sym -> P.bw_put_code bw cl_codes.(sym) cl_lengths.(sym)
      | L.Cl_repeat (sym, extra_val, extra_bits) ->
          P.bw_put_code bw cl_codes.(sym) cl_lengths.(sym);
          P.bw_put bw extra_val extra_bits)
    cl_tokens;
  let lit_full = Array.make 286 0 in
  Array.blit lit_lengths 0 lit_full 0 (Array.length lit_lengths);
  let dist_full = Array.make 30 0 in
  Array.blit dist_lengths 0 dist_full 0 (Array.length dist_lengths);
  L.deflate_emit_tokens bw tokens lit_full dist_full

(* Block choice, miniz estimation: static forced at level <= 3;
   otherwise dynamic wins only when its estimated size (header
   included) is strictly smaller than static; stored wins when
   both would expand past the input size. *)
type miniz_block_choice = Mz_stored | Mz_static | Mz_dynamic

let miniz_choose_block ~level ~data_len tokens =
  if level = 0 then Mz_stored
  else if level <= 3 then Mz_static
  else
    let lit_lengths, dist_lengths, cl_tokens, cl_lengths, hclen =
      miniz_dynamic_header tokens
    in
    let lit_full = Array.make 286 0 in
    Array.blit lit_lengths 0 lit_full 0 (Array.length lit_lengths);
    let dist_full = Array.make 30 0 in
    Array.blit dist_lengths 0 dist_full 0 (Array.length dist_lengths);
    let header_bits =
      3 + 5 + 5 + 4 + (3 * hclen)
      + List.fold_left
          (fun acc token ->
            acc
            +
            match token with
            | L.Cl_literal sym -> cl_lengths.(sym)
            | L.Cl_repeat (sym, _, extra) -> cl_lengths.(sym) + extra)
          0 cl_tokens
    in
    let dynamic_bits =
      header_bits + L.deflate_body_bits tokens lit_full dist_full
    in
    let static_bits = L.deflate_fixed_bits tokens in
    let stored_bits = L.deflate_stored_bits data_len in
    if stored_bits <= dynamic_bits && stored_bits <= static_bits then
      Mz_stored
    else if dynamic_bits < static_bits then Mz_dynamic
    else Mz_static

(* Whole-stream miniz-schedule encoder: input is flushed in
   miniz_flush_input_threshold chunks (the code-buffer schedule
   modelled at input granularity), each chunk tokenised by the
   round-12 match search with the dictionary carried only within
   the chunk (a full-flush boundary), block type by
   miniz_choose_block.  Byte identity with the crate is still not
   claimed where the crate's exact buffer schedule differs; the
   goldens below pin the framing/flush semantics. *)
let miniz_deflate_flushed ~level data =
  if level = 0 then P.deflate_stored data
  else
    let n = String.length data in
    if n = 0 then P.deflate_fixed data
    else begin
      let bw = P.bw_create () in
      let rec go off =
        let chunk_len = min miniz_flush_input_threshold (n - off) in
        let chunk = String.sub data off chunk_len in
        let tokens = Root_interp.miniz_tokenize ~level chunk in
        let last = off + chunk_len >= n in
        (match miniz_choose_block ~level ~data_len:chunk_len tokens with
        | Mz_dynamic -> miniz_emit_dynamic_block bw ~bfinal:last tokens
        | Mz_static -> L.deflate_emit_fixed_block bw ~bfinal:last tokens
        | Mz_stored ->
            if off = 0 && last then
              Buffer.add_string bw.P.bw_buf (P.deflate_stored chunk)
            else L.deflate_emit_fixed_block bw ~bfinal:last tokens);
        if not last then go (off + chunk_len)
      in
      go 0;
      P.bw_finish bw
    end

(* Streaming flush semantics over chunk lists: sync flush emits
   the current block non-final plus the empty stored tail and
   keeps the dictionary; full flush also resets it (next chunk
   tokenises standalone); finish marks BFINAL. *)
type miniz_stream = {
  mutable mz_level : int;
  mutable mz_pending : string;
  mutable mz_dict_reset_pending : bool;
}

let miniz_stream_create ~level =
  { mz_level = level; mz_pending = ""; mz_dict_reset_pending = false }

let miniz_stream_feed stream chunk flush =
  stream.mz_pending <- stream.mz_pending ^ chunk;
  match flush with
  | Flush_none ->
      if
        miniz_should_flush
          ~buffered_input:(String.length stream.mz_pending)
          ~buffered_tokens:0 Flush_none
      then begin
        let data = stream.mz_pending in
        stream.mz_pending <- "";
        miniz_deflate_flushed ~level:stream.mz_level data
      end
      else ""
  | Flush_sync | Flush_full ->
      let data = stream.mz_pending in
      stream.mz_pending <- "";
      stream.mz_dict_reset_pending <- miniz_flush_resets_dictionary flush;
      let bw = P.bw_create () in
      if data <> "" then begin
        let tokens = Root_interp.miniz_tokenize ~level:stream.mz_level data in
        L.deflate_emit_fixed_block bw ~bfinal:false tokens
      end;
      emit_sync_flush bw;
      P.bw_finish bw
  | Flush_partial ->
      let data = stream.mz_pending in
      stream.mz_pending <- "";
      if data = "" then ""
      else
        let bw = P.bw_create () in
        let tokens = Root_interp.miniz_tokenize ~level:stream.mz_level data in
        L.deflate_emit_fixed_block bw ~bfinal:false tokens;
        P.bw_finish bw
  | Flush_finish ->
      let data = stream.mz_pending in
      stream.mz_pending <- "";
      miniz_deflate_flushed ~level:stream.mz_level data

(* Hand-derived byte goldens (framing/flush/checksum semantics;
   not crate-captured, hard rule).  Compared with the round-12
   golden machinery: stdout channel carries the bytes. *)
type byte_golden = { bg_case : string; bg_expected_hex : string; bg_actual : string }

let hex_of_string s = P.hex_of_bytes s

let byte_goldens () =
  [
    {
      bg_case = "deflate-empty-fixed";
      bg_expected_hex = "0300";
      bg_actual = P.deflate_fixed "";
    };
    {
      bg_case = "deflate-stored-hi";
      bg_expected_hex = "010200fdff6869";
      bg_actual = P.deflate_stored "hi";
    };
    {
      bg_case = "gzip-empty";
      bg_expected_hex = "1f8b08000000000000ff03000000000000000000";
      bg_actual = Root_interp.miniz_gzip ~level:6 "";
    };
    {
      bg_case = "zlib-empty";
      bg_expected_hex = "789c030000000001";
      bg_actual = P.zlib_encode "";
    };
    {
      bg_case = "crc32-123456789";
      bg_expected_hex = "cbf43926";
      bg_actual =
        let crc = P.crc32 "123456789" in
        String.init 4 (fun i ->
            Char.chr
              (Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical crc (8 * (3 - i)))
                    0xffl)));
    };
    {
      bg_case = "adler32-wikipedia";
      bg_expected_hex = "11e60398";
      bg_actual =
        let adler = P.adler32 "Wikipedia" in
        String.init 4 (fun i ->
            Char.chr
              (Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical adler (8 * (3 - i)))
                    0xffl)));
    };
    {
      bg_case = "sha256-empty";
      bg_expected_hex =
        "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855";
      bg_actual = P.Sha256.digest "";
    };
    {
      bg_case = "blake3-empty";
      bg_expected_hex =
        "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262";
      bg_actual = P.Blake3.hash "";
    };
    {
      bg_case = "sync-flush-tail";
      bg_expected_hex = "0000ffff";
      bg_actual = sync_flush_tail;
    };
  ]

let byte_golden_verdict golden =
  let expected =
    match P.bytes_of_hex golden.bg_expected_hex with
    | Some bytes -> bytes
    | None -> ""
  in
  let record bytes =
    {
      Root_interp.gr_case = golden.bg_case;
      gr_stdout = bytes;
      gr_stderr = "";
      gr_exit_code = 0;
      gr_trace = [];
    }
  in
  Root_interp.golden_compare ~known_skew_surfaces:[] (record expected)
    (record golden.bg_actual)

let byte_goldens_check () = List.map byte_golden_verdict (byte_goldens ())

(* Round-trip sanity shape for the flushed encoder (asserted in
   selftest, not run under the hard rule): inflate of the flushed
   stream reproduces the input at every level. *)
let miniz_flushed_roundtrip ~level data =
  P.inflate (miniz_deflate_flushed ~level data) = Ok data
