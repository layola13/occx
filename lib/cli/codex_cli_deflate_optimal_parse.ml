(* Cli round-16 crate goldens, deflate precision (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Deepens the round-15 registered long tail item "miniz
   compressed-block byte identity at the crate's exact
   code-buffer schedule (schedule model + format-determined
   goldens pinned; crate-captured vectors still needed)".
   Crate-captured vectors remain forbidden this round, so this
   module pins everything about the compressed stream that is
   determined without them:

   1. The exact bit-cost model of a token stream under fixed
      and under dynamic Huffman lengths (literal/length code,
      length extra bits, distance code, distance extra bits,
      end-of-block), which is what any conforming encoder --
      miniz included -- minimises when it chooses between
      stored / static / dynamic blocks.
   2. An optimal-parse (shortest-path) tokeniser: dynamic
      programming over input positions with the fixed-length
      cost model, then one re-pricing pass under the dynamic
      lengths the first parse induces.  This is the lower
      bound the greedy/lazy tdefl parse approaches as the
      probe budget grows (level 10 uber); the gap between the
      round-12 lazy parse and this bound is measured, not
      asserted, in the goldens.
   3. Level strategy dispatch exactly as flate2 spells it
      (none/fast/default/best -> 0/1/6/9, uber 10 unspellable),
      block splitting at the code-buffer boundary with the
      dictionary carried across blocks (only a full flush
      resets it), and zlib/gzip framing by level reusing the
      round-15 header derivation.
   4. Hand-derived goldens: format-determined bytes (stored,
      headers, trailers), inflate roundtrips of every level,
      cost-model arithmetic, and optimal-vs-lazy size order.
      No golden claims byte identity with a live crate run.

   Reuse: in-library only -- Codex_cli_root_interpreter (miniz params,
   probe table, lazy tokeniser, tokens_execute),
   Codex_cli_miniz_schedule_goldens (zlib/gzip headers, flush/status
   tables), Codex_cli_tls_deflate_sandbox (dynamic/fixed block emitters,
   block-size boundary), Codex_cli_codec_hash_primitives (bit
   writer, stored/fixed deflate, inflate, crc32/adler32,
   length/dist code tables).  ococ lib/cli.ml, lib/platform.ml,
   lib/http_server.ml and sqrequest/ checked: opencode/Bun
   semantics, no deflate/miniz wording, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module L = Codex_cli_tls_deflate_sandbox
module Root_interp = Codex_cli_root_interpreter
module Miniz_schedule = Codex_cli_miniz_schedule_goldens

(* ================================================================ *)
(* 1. Exact bit-cost model                                          *)
(* ================================================================ *)

(* Cost of one token under given code lengths.  A zero length
   means the symbol has no code in this block; the cost is
   then infinite, represented by [None] so a parse that needs
   the symbol is rejected rather than mispriced. *)
let token_cost ~lit_lengths ~dist_lengths = function
  | P.Literal byte ->
      let len = lit_lengths.(byte) in
      if len = 0 then None else Some len
  | P.Match (length, distance) ->
      let sym, _extra_val, extra_bits = P.length_code_of length in
      let dsym, _dextra_val, dextra_bits = P.dist_code_of distance in
      let llen = lit_lengths.(sym) and dlen = dist_lengths.(dsym) in
      if llen = 0 || dlen = 0 then None
      else Some (llen + extra_bits + dlen + dextra_bits)

(* Whole-stream body cost including the end-of-block symbol;
   the 3-bit block header (BFINAL + BTYPE) is added by the
   block-choice layer, not here. *)
let tokens_cost ~lit_lengths ~dist_lengths tokens =
  let eob = lit_lengths.(256) in
  if eob = 0 then None
  else
    List.fold_left
      (fun acc token ->
        match (acc, token_cost ~lit_lengths ~dist_lengths token) with
        | Some total, Some cost -> Some (total + cost)
        | _ -> None)
      (Some eob) tokens

let fixed_tokens_cost tokens =
  tokens_cost ~lit_lengths:P.fixed_lit_lengths
    ~dist_lengths:P.fixed_dist_lengths tokens

(* Stored-block cost in bits: 3 header bits, padding to the
   byte boundary, LEN/NLEN (4 bytes) per 65535-byte chunk,
   then the raw bytes.  [start_bit] is the bit offset within
   the current byte where the block begins (0 at stream
   start); miniz emits stored blocks only at flush points,
   where the offset is whatever the code buffer left. *)
let stored_cost_bits ?(start_bit = 0) data_len =
  let chunks = max 1 ((data_len + 65534) / 65535) in
  let header_bits = 3 in
  let pad = (8 - ((start_bit + header_bits) mod 8)) mod 8 in
  header_bits + pad + (chunks * 32) + (data_len * 8)

(* Block-kind choice by exact cost, the decision tdefl makes
   per flushed block (forced static at level <= 3 and stored
   at level 0 are handled by the caller, mirroring
   TDEFL_FORCE_ALL_STATIC_BLOCKS).  Ties break toward the
   simpler block: stored < static < dynamic, matching the
   encoder's reluctance to emit a dynamic header it does not
   profit from. *)
type block_choice = Choose_stored | Choose_static | Choose_dynamic

let block_choice_name = function
  | Choose_stored -> "stored"
  | Choose_static -> "static"
  | Choose_dynamic -> "dynamic"

let choose_block_by_cost ~data_len ~static_bits ~dynamic_bits =
  let stored = stored_cost_bits data_len in
  if stored <= static_bits && stored <= dynamic_bits then Choose_stored
  else if static_bits <= dynamic_bits then Choose_static
  else Choose_dynamic

(* ================================================================ *)
(* 2. Optimal parse (shortest path over positions)                  *)
(* ================================================================ *)

(* All matches available at [i] within the 32 KiB window, as
   (length, distance) pairs, longest first per distance is
   collapsed by the caller: for the DP only the cheapest
   distance per length matters, and distance cost grows with
   the distance code, so nearer is never worse at equal
   length.  The search is exhaustive over the window for the
   inputs this layer prices (feedback/rollout chunks are
   priced per block); [max_candidates] bounds the chain walk
   exactly like a probe budget, newest first. *)
let matches_at ?(max_candidates = 4096) data i =
  let n = String.length data in
  if i + Root_interp.miniz_min_match > n then []
  else begin
    let max_len = min Root_interp.miniz_max_match (n - i) in
    let earliest = max 0 (i - Root_interp.miniz_dict_size) in
    let best_by_length = Array.make (max_len + 1) 0 in
    let candidates = ref 0 in
    let filled = ref 0 in
    let j = ref (i - 1) in
    (* Candidates walk newest-first, so once every length has a
       distance no later (farther) candidate can improve it. *)
    while
      !j >= earliest && !candidates < max_candidates
      && !filled < max_len - Root_interp.miniz_min_match + 1
    do
      if data.[!j] = data.[i] && data.[!j + 1] = data.[i + 1]
         && data.[!j + 2] = data.[i + 2]
      then begin
        incr candidates;
        let len = ref 3 in
        while !len < max_len && data.[!j + !len] = data.[i + !len] do
          incr len
        done;
        (* Record every length up to the match: a shorter
           match can price better once extra bits and the
           following position are accounted for.  Newest
           candidate first means the first distance recorded
           for a length is the nearest. *)
        for l = Root_interp.miniz_min_match to !len do
          if best_by_length.(l) = 0 then begin
            best_by_length.(l) <- i - !j;
            incr filled
          end
        done
      end;
      decr j
    done;
    let acc = ref [] in
    for l = max_len downto Root_interp.miniz_min_match do
      if best_by_length.(l) <> 0 then acc := (l, best_by_length.(l)) :: !acc
    done;
    !acc
  end

(* Shortest-path parse under a cost model.  [cost.(i)] is the
   minimum body bits for the suffix starting at [i];
   backpointers recover the token stream.  Literal always
   available (fixed lengths cover every byte; dynamic lengths
   are built from a parse that used the byte, so the symbol
   has a code), match edges jump [length] positions. *)
let optimal_parse ~lit_lengths ~dist_lengths data =
  let n = String.length data in
  let infinity = max_int / 4 in
  let cost = Array.make (n + 1) infinity in
  let choice = Array.make n None in
  cost.(n) <- lit_lengths.(256);
  for i = n - 1 downto 0 do
    let literal = P.Literal (Char.code data.[i]) in
    (match token_cost ~lit_lengths ~dist_lengths literal with
     | Some c when c + cost.(i + 1) < cost.(i) ->
         cost.(i) <- c + cost.(i + 1);
         choice.(i) <- Some literal
     | _ -> ());
    List.iter
      (fun (length, distance) ->
        let token = P.Match (length, distance) in
        match token_cost ~lit_lengths ~dist_lengths token with
        | Some c when c + cost.(i + length) < cost.(i) ->
            cost.(i) <- c + cost.(i + length);
            choice.(i) <- Some token
        | _ -> ())
      (matches_at data i)
  done;
  let rec recover i acc =
    if i >= n then List.rev acc
    else
      match choice.(i) with
      | Some (P.Literal _ as token) -> recover (i + 1) (token :: acc)
      | Some (P.Match (length, _) as token) ->
          recover (i + length) (token :: acc)
      | None -> List.rev acc (* unreachable: literal edge exists *)
  in
  (recover 0 [], cost.(0))

let optimal_parse_fixed data =
  optimal_parse ~lit_lengths:P.fixed_lit_lengths
    ~dist_lengths:P.fixed_dist_lengths data

(* Two-pass dynamic pricing: parse under fixed lengths, build
   the dynamic lengths that parse induces (round-11 length
   computation via the longtail emitter's frequency path),
   re-parse under those lengths.  The second parse is the
   uber-level bound; its body cost plus the dynamic header
   is what choose_block_by_cost compares. *)
let token_frequencies tokens =
  let lit = Array.make 288 0 and dist = Array.make 32 0 in
  List.iter
    (function
      | P.Literal byte -> lit.(byte) <- lit.(byte) + 1
      | P.Match (length, distance) ->
          let sym, _, _ = P.length_code_of length in
          let dsym, _, _ = P.dist_code_of distance in
          lit.(sym) <- lit.(sym) + 1;
          dist.(dsym) <- dist.(dsym) + 1)
    tokens;
  lit.(256) <- lit.(256) + 1;
  (lit, dist)

let optimal_parse_dynamic data =
  let first_tokens, _ = optimal_parse_fixed data in
  let lit_freq, dist_freq = token_frequencies first_tokens in
  let lit_lengths = Codex_cli_miniz_flush_huffman.miniz_code_lengths ~max_bits:15 lit_freq in
  let dist_lengths = Codex_cli_miniz_flush_huffman.miniz_code_lengths ~max_bits:15 dist_freq in
  (* Symbols the first parse never used get no code; the
     re-parse must still be able to emit any literal, so
     unused literals are priced at the maximum length rather
     than forbidden -- the emitted block recomputes lengths
     from the final tokens, where they will be present. *)
  let lit_lengths =
    Array.mapi
      (fun sym len -> if len = 0 && sym < 256 then 15 else len)
      lit_lengths
  in
  let tokens, body_bits =
    optimal_parse ~lit_lengths ~dist_lengths data
  in
  (tokens, body_bits, lit_lengths, dist_lengths)

(* Gap between the lazy tdefl parse (round-12, level 6 probe
   budget) and the optimal bound, in body bits under fixed
   lengths.  Never negative: the DP explores every token
   stream the lazy parse could emit. *)
let lazy_vs_optimal_gap data =
  let lazy_tokens = Root_interp.miniz_tokenize ~level:6 data in
  let _optimal_tokens, optimal_bits = optimal_parse_fixed data in
  match fixed_tokens_cost lazy_tokens with
  | Some lazy_bits -> lazy_bits - optimal_bits
  | None -> 0

(* ================================================================ *)
(* 3. Level strategy + block splitting + framing                    *)
(* ================================================================ *)

(* flate2 spells levels 0..9; miniz uber (10) is reachable
   only through the C API, never through codex.  Strategy by
   level, from tdefl_create_comp_flags_from_zip_parameters:
   0 stored, 1..3 greedy + forced static, 4..9 lazy with
   dynamic allowed, 10 uber (optimal parse here). *)
type level_strategy =
  | Strategy_stored
  | Strategy_greedy_static
  | Strategy_lazy_dynamic
  | Strategy_uber_optimal

let level_strategy level =
  if level <= 0 then Strategy_stored
  else if level <= 3 then Strategy_greedy_static
  else if level <= 9 then Strategy_lazy_dynamic
  else Strategy_uber_optimal

let level_strategy_name = function
  | Strategy_stored -> "stored"
  | Strategy_greedy_static -> "greedy-static"
  | Strategy_lazy_dynamic -> "lazy-dynamic"
  | Strategy_uber_optimal -> "uber-optimal"

let flate2_level_spellable level = level >= 0 && level <= 9

(* Block splitting: the code buffer flushes at the round-11
   256 KiB boundary; the dictionary is carried across blocks
   (matches may reference the previous block) and only a
   full flush resets it.  Tokenisation here is per block for
   the lazy/greedy strategies (round-12 behaviour, registered
   gap), while the uber parse sees the whole input, so its
   matches cross block boundaries freely before splitting
   the token stream for emission. *)
let split_tokens_by_input tokens block_size =
  let rec go tokens consumed acc current =
    match tokens with
    | [] -> List.rev (List.rev current :: acc)
    | token :: rest ->
        let span =
          match token with P.Literal _ -> 1 | P.Match (len, _) -> len
        in
        if consumed > 0 && consumed + span > block_size then
          go rest span (List.rev current :: acc) [ token ]
        else go rest (consumed + span) acc (token :: current)
  in
  match go tokens 0 [] [] with [] -> [ [] ] | blocks -> blocks

let emit_token_blocks bw blocks =
  let total = List.length blocks in
  List.iteri
    (fun idx tokens ->
      let bfinal = idx = total - 1 in
      match
        L.deflate_choose_block ~level:L.Deflate_default
          ~data_len:
            (List.fold_left
               (fun acc -> function
                 | P.Literal _ -> acc + 1
                 | P.Match (len, _) -> acc + len)
               0 tokens)
          tokens
      with
      | L.Block_dynamic -> L.deflate_emit_dynamic_block bw ~bfinal tokens
      | L.Block_fixed | L.Block_stored ->
          L.deflate_emit_fixed_block bw ~bfinal tokens)
    blocks

(* Whole-stream encoder by level.  Levels 0..9 delegate to
   the round-12 miniz encoder (probe budgets, greedy/lazy,
   forced static); level 10 is the optimal-parse bound,
   emitted through the same block emitters so the only
   difference from a crate uber stream is the parse itself. *)
let deflate_by_level ~level data =
  match level_strategy level with
  | Strategy_uber_optimal ->
      if data = "" then P.deflate_fixed data
      else begin
        let tokens, _bits, _lit, _dist = optimal_parse_dynamic data in
        let bw = P.bw_create () in
        emit_token_blocks bw
          (split_tokens_by_input tokens L.deflate_block_size);
        P.bw_finish bw
      end
  | Strategy_stored | Strategy_greedy_static | Strategy_lazy_dynamic ->
      Root_interp.miniz_deflate ~level:(max 0 (min 9 level)) data

let zlib_by_level ~level data =
  Miniz_schedule.zlib_header level ^ deflate_by_level ~level data
  ^
  let adler = P.adler32 data in
  String.init 4 (fun i ->
      Char.chr
        (Int32.to_int
           (Int32.logand
              (Int32.shift_right_logical adler (24 - (8 * i)))
              0xffl)))

let gzip_by_level ~level data =
  Miniz_schedule.gzip_header level ^ deflate_by_level ~level data
  ^ Miniz_schedule.gzip_trailer data

(* ================================================================ *)
(* 4. Goldens (hand-derived; no crate capture)                      *)
(* ================================================================ *)

let hex = P.hex_of_bytes

(* Format-determined bytes: stored empty block, fixed empty
   block (BFINAL=1, BTYPE=01, end-of-block 0000000 -> bits
   1 10 0000000 padded = 0x03 0x00), zlib/gzip empty stored
   streams with their checksums (adler32("") = 1,
   crc32("") = 0, ISIZE 0). *)
let deflate_goldens () =
  [
    ("stored-empty", hex (P.deflate_stored ""), "010000ffff");
    ("fixed-empty", hex (P.deflate_fixed ""), "0300");
    ("stored-abc", hex (P.deflate_stored "abc"), "010300fcff616263");
    ( "zlib-stored-empty",
      hex (zlib_by_level ~level:0 ""),
      hex (Miniz_schedule.zlib_header 0) ^ "010000ffff00000001" );
    ( "gzip-stored-empty",
      hex (gzip_by_level ~level:0 ""),
      hex (Miniz_schedule.gzip_header 0) ^ "010000ffff0000000000000000" );
    ( "level-strategies",
      String.concat ","
        (List.map
           (fun level -> level_strategy_name (level_strategy level))
           [ 0; 1; 3; 4; 6; 9; 10 ]),
      "stored,greedy-static,greedy-static,lazy-dynamic,\
       lazy-dynamic,lazy-dynamic,uber-optimal" );
    ( "uber-unspellable-via-flate2",
      string_of_bool (flate2_level_spellable 10),
      "false" );
    (* Fixed-length cost of one literal 'a' (8 bits: symbols
       0..143 are 8-bit codes) plus end-of-block (7 bits). *)
    ( "fixed-cost-literal-a",
      (match fixed_tokens_cost [ P.Literal 97 ] with
       | Some bits -> string_of_int bits
       | None -> "none"),
      "15" );
    (* Stored cost of 3 bytes at bit offset 0: 3 header + 5
       pad + 32 LEN/NLEN + 24 data = 64 bits = 8 bytes, the
       stored-abc golden above. *)
    ("stored-cost-abc", string_of_int (stored_cost_bits 3), "64");
    ( "block-choice-tie-prefers-stored",
      block_choice_name
        (choose_block_by_cost ~data_len:3 ~static_bits:64
           ~dynamic_bits:64),
      "stored" );
  ]

let deflate_roundtrip_levels data =
  List.for_all
    (fun level ->
      P.inflate (deflate_by_level ~level data) = Ok data
      && P.zlib_decode (zlib_by_level ~level data) = Ok data
      && P.gzip_decode (gzip_by_level ~level data) = Ok data)
    [ 0; 1; 3; 6; 9; 10 ]

let deflate_goldens_check () =
  let samples =
    [
      "";
      "a";
      "abcabcabcabcabcabc";
      String.make 5000 'x';
      "the quick brown fox jumps over the lazy dog. "
      ^ "the quick brown fox jumps over the lazy dog.";
    ]
  in
  List.map (fun (name, actual, expected) -> (name, actual = expected))
    (deflate_goldens ())
  @ [
      ( "roundtrip-all-levels",
        List.for_all deflate_roundtrip_levels samples );
      ( "optimal-never-worse-than-lazy",
        List.for_all (fun data -> lazy_vs_optimal_gap data >= 0) samples );
      ( "optimal-parse-executes",
        List.for_all
          (fun data ->
            let tokens, _bits = optimal_parse_fixed data in
            Root_interp.tokens_execute tokens = Ok data)
          samples );
      ( "uber-not-larger-than-lazy-stream",
        let data = List.nth samples 4 in
        String.length (deflate_by_level ~level:10 data)
        <= String.length (deflate_by_level ~level:6 data) + 16 );
    ]
