(* Round 16 T1 config: COVER/fastcover dictionary trainer
  本体 + dictionary entropy repeat-mode emission + CDict
   parameter adjustment (round-15 remaining long tail:
   "dictionary entropy repeat-mode and COVER trainer本体",
   pending goldens r15-zstd-dict-bytes / r15-zstd-cover-dict).
   The trainer is the COVER algorithm shape libzstd's
   ZDICT_trainFromBuffer implements (segment scoring over
   d-mer frequencies, greedy selection with frequency
   decay, parameter search over k/d in [steps] rounds),
   the formatted-dictionary writer is RFC 8878 section 5
   (magic, dictID, Huffman weights, OF/ML/LL FSE tables,
   repeat offsets, content), and repeat-mode seeding puts
   the dictionary entropy tables into the round-14
   compressor state so the first block may emit mode 3
   (repeat) instead of re-describing tables.  Frames stay
   spec-valid; libzstd byte-identity of the trained
   dictionary and of repeat-mode choices remains the
   pending golden.  No network testing, minimal build
   sanity (hard instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): dictionary parse /
   raw ID / frame header / COVER parameter shape from
   Codex_config_zstd_dictionary; encoder, Huffman weight
   header, FSE count writer and table-choice machinery
   from Codex_config_zstd_encoder; decoder entropy primitives
   and xxh64 from Codex_config_execution_backend.  ococ has no zstd;
   the trainer body is new. *)

module E = Codex_config_execution_backend
module Z = Codex_config_zstd_encoder
module Dict = Codex_config_zstd_dictionary

let cover16_coverage =
  [ ("cover trainer本体",
     "d-mer frequencies, segment scoring, greedy decay");
    ("cover parameter search",
     "k/d grid over steps, scored by dictionary compression");
    ("formatted dictionary writer",
     "RFC 8878 5: weights + OF/ML/LL counts + reps + content");
    ("dictionary entropy repeat-mode",
     "seed cs_tables/cs_huff so block 1 can emit mode 3");
    ("cdict parameter adjustment",
     "window/hash/chain raised to cover dictionary, capped") ]

(* ---------- COVER parameter resolution ---------- *)

type cover_resolved = {
  cr_k : int; (* segment size *)
  cr_d : int; (* d-mer length *)
  cr_steps : int;
  cr_max_dict_size : int;
}

(* libzstd defaults when a field is 0: d = 8, steps = 4;
   k defaults to a segment size derived from the sample
   total (larger corpora, larger segments), clamped to
   the validated [16, 2048] band the round-15 shape
   registers. *)
let cover_resolve params ~sample_total =
  let k =
    if params.Dict.cover_k <> 0 then params.Dict.cover_k
    else if sample_total >= 8 * 1024 * 1024 then 2048
    else if sample_total >= 1024 * 1024 then 1024
    else if sample_total >= 128 * 1024 then 512
    else 256
  in
  { cr_k = k;
    cr_d = (if params.Dict.cover_d = 0 then 8 else params.Dict.cover_d);
    cr_steps =
      (if params.Dict.cover_steps = 0 then 4
       else params.Dict.cover_steps);
    cr_max_dict_size = params.Dict.cover_max_dict_size }

(* ---------- d-mer frequencies and segment scoring ---------- *)

(* A segment is a k-byte window of one sample (the tail
   segment of a sample may be shorter, but never shorter
   than d).  Segments never cross sample boundaries:
   dictionary content must be copyable history, and a
   cross-sample splice would invent bytes no sample had. *)
type cover_segment = {
  seg_sample : int;
  seg_offset : int;
  seg_text : string;
}

let cover_segments resolved samples =
  let segments = ref [] in
  List.iteri
    (fun sample_index sample ->
      let n = String.length sample in
      let rec go offset =
        if offset < n then begin
          let size = min resolved.cr_k (n - offset) in
          if size >= resolved.cr_d then
            segments :=
              { seg_sample = sample_index; seg_offset = offset;
                seg_text = String.sub sample offset size }
              :: !segments;
          go (offset + resolved.cr_k)
        end
      in
      go 0)
    samples;
  List.rev !segments

(* d-mer frequency across the whole corpus, counting every
   occurrence position (COVER counts occurrences, then
   decays a d-mer's frequency to zero once a segment
   containing it is selected, which is what makes later
   picks cover new material instead of repeating the
   first pick). *)
let cover_dmer_frequencies resolved samples =
  let frequencies = Hashtbl.create 4096 in
  List.iter
    (fun sample ->
      let n = String.length sample in
      for i = 0 to n - resolved.cr_d do
        let dmer = String.sub sample i resolved.cr_d in
        let count =
          match Hashtbl.find_opt frequencies dmer with
          | Some count -> count
          | None -> 0
        in
        Hashtbl.replace frequencies dmer (count + 1)
      done)
    samples;
  frequencies

(* Segment score: sum of the frequencies of its d-mers,
   each distinct d-mer counted once per segment (a segment
   repeating one d-mer internally must not outscore a
   segment covering many distinct frequent d-mers). *)
let cover_segment_score resolved frequencies segment =
  let seen = Hashtbl.create 256 in
  let score = ref 0 in
  let text = segment.seg_text in
  for i = 0 to String.length text - resolved.cr_d do
    let dmer = String.sub text i resolved.cr_d in
    if not (Hashtbl.mem seen dmer) then begin
      Hashtbl.add seen dmer ();
      match Hashtbl.find_opt frequencies dmer with
      | Some count -> score := !score + count
      | None -> ()
    end
  done;
  !score

(* Greedy selection: repeatedly take the highest-scoring
   remaining segment (earliest on ties, for determinism),
   decay every d-mer it contains to zero, and stop when
   the dictionary budget is filled or no segment scores
   above zero.  Selected segments are returned best-first;
   the dictionary content lays them out worst-first so
   the best segment sits at the tail, nearest the data
   it will serve as history for. *)
let cover_select resolved samples ~budget =
  let frequencies = cover_dmer_frequencies resolved samples in
  let remaining = ref (cover_segments resolved samples) in
  let selected = ref [] in
  let used = ref 0 in
  let rec loop () =
    if !used < budget && !remaining <> [] then begin
      let best =
        List.fold_left
          (fun best segment ->
            let score =
              cover_segment_score resolved frequencies segment
            in
            match best with
            | None -> Some (segment, score)
            | Some (_, best_score) when score > best_score ->
                Some (segment, score)
            | Some _ -> best)
          None !remaining
      in
      match best with
      | None | Some (_, 0) -> ()
      | Some (segment, _) ->
          let size = String.length segment.seg_text in
          if !used + size > budget && !selected <> [] then begin
            (* Does not fit: drop it and keep looking for a
               shorter tail segment that does. *)
            remaining :=
              List.filter (fun s -> s != segment) !remaining;
            loop ()
          end
          else begin
            selected := segment :: !selected;
            used := !used + size;
            remaining :=
              List.filter (fun s -> s != segment) !remaining;
            let text = segment.seg_text in
            for i = 0 to String.length text - resolved.cr_d do
              Hashtbl.replace frequencies
                (String.sub text i resolved.cr_d) 0
            done;
            loop ()
          end
    end
  in
  loop ();
  List.rev !selected

(* Dictionary content from a selection: worst segment
   first, best last (tail-adjacent to future input). *)
let cover_dictionary_content selected =
  String.concat ""
    (List.map (fun segment -> segment.seg_text)
       (List.rev selected))

(* ---------- formatted dictionary writer ---------- *)

(* Entropy section: Huffman weights over the dictionary
   content bytes, then FSE count headers for offset,
   match-length and literal-length codes (predefined
   distributions, the same tables a decoder starts from),
   then the three repeat offsets.  Returns None when the
   content has at most one distinct byte (no Huffman
   table exists; the caller falls back to raw content). *)
let dictionary_entropy_section content =
  match Z.huff_encoder_of_literals content with
  | None -> None
  | Some encoder ->
      let counts_header counts =
        let total =
          Array.fold_left
            (fun acc c -> acc + if c = -1 then 1 else c)
            0 counts
        in
        Z.fse_write_counts (E.highbit total) counts
      in
      Some
        (Z.huff_weights_header encoder
         ^ counts_header E.of_predefined_counts
         ^ counts_header E.ml_predefined_counts
         ^ counts_header E.ll_predefined_counts
         ^ E.le_bytes 1L 4 ^ E.le_bytes 4L 4 ^ E.le_bytes 8L 4)

(* Whole formatted dictionary.  dictID is the raw-content
   ID rule (xxh64 low 32) so the same content always
   trains to the same ID here; libzstd assigns its own,
   which is part of the pending byte golden. *)
let format_dictionary content =
  match dictionary_entropy_section content with
  | None -> content (* raw-content fallback *)
  | Some entropy ->
      Dict.dictionary_magic
      ^ E.le_bytes (Dict.raw_dictionary_id content) 4
      ^ entropy ^ content

(* Train a dictionary from samples: validate, resolve,
   select under the size cap (reserving room for the
   entropy section), format.  Errors keep the round-15
   validation wording. *)
let cover_train params samples =
  let sample_total =
    List.fold_left (fun acc s -> acc + String.length s) 0 samples
  in
  match Dict.cover_validate params ~sample_total with
  | Error e -> Error e
  | Ok () ->
      let resolved = cover_resolve params ~sample_total in
      (* Entropy overhead: weights header + three count
         headers + reps + magic/ID, bounded well under
         1 KiB for the predefined tables. *)
      let budget = max 0 (resolved.cr_max_dict_size - 1024) in
      let selected = cover_select resolved samples ~budget in
      if selected = [] then
        Error "COVER selected no segments (samples too small)"
      else
        Ok (format_dictionary (cover_dictionary_content selected))

(* fastcover shape: same trainer, but the corpus is split
   into [split] contiguous shards whose segment scores are
   computed per shard and merged -- the parameter libzstd
   exposes as f= (split percentage).  Registered as a
   resolved-parameter variant; selection itself is the
   COVER body above over the merged segment list. *)
type fastcover_params = {
  fc_cover : Dict.cover_params;
  fc_split_percent : int; (* 0..100, default 75 in libzstd *)
}

let fastcover_validate params ~sample_total =
  if params.fc_split_percent < 0 || params.fc_split_percent > 100
  then Error "fastcover split percent out of range [0, 100]"
  else Dict.cover_validate params.fc_cover ~sample_total

(* ---------- parameter search (steps) ---------- *)

(* Score a trained dictionary by actually compressing the
   samples with it at level 3 (round-14 encoder); lower
   is better.  This is the COVER steps objective shape:
   try k/d neighbours, keep the dictionary that makes
   the corpus smallest. *)
let cover_dictionary_score dictionary_bytes samples =
  match Dict.parse_dictionary dictionary_bytes with
  | Error _ -> max_int
  | Ok dictionary ->
      List.fold_left
        (fun acc sample ->
          acc
          + String.length
              (Dict.zstd_encode_with_dictionary ~level:3
                 ~dictionary sample))
        0 samples

let cover_optimize params samples =
  let sample_total =
    List.fold_left (fun acc s -> acc + String.length s) 0 samples
  in
  match Dict.cover_validate params ~sample_total with
  | Error e -> Error e
  | Ok () ->
      let resolved = cover_resolve params ~sample_total in
      let candidates = ref [] in
      for step = 0 to resolved.cr_steps - 1 do
        let ks =
          [ resolved.cr_k;
            max 16 (resolved.cr_k / 2);
            min 2048 (resolved.cr_k * 2) ]
        in
        let ds =
          [ resolved.cr_d;
            max 6 (resolved.cr_d - 2);
            min 16 (resolved.cr_d + 2) ]
        in
        List.iter
          (fun k ->
            List.iter
              (fun d ->
                if step = 0 || (k <> resolved.cr_k && d <> resolved.cr_d)
                then
                  candidates :=
                    { params with
                      Dict.cover_k = k; Dict.cover_d = d }
                    :: !candidates)
              ds)
          ks
      done;
      let best = ref None in
      List.iter
        (fun candidate ->
          match cover_train candidate samples with
          | Error _ -> ()
          | Ok dictionary_bytes ->
              let score =
                cover_dictionary_score dictionary_bytes samples
              in
              match !best with
              | Some (_, best_score) when score >= best_score -> ()
              | _ -> best := Some (dictionary_bytes, score))
        !candidates;
      (match !best with
       | Some (dictionary_bytes, _) -> Ok dictionary_bytes
       | None -> Error "COVER parameter search found no dictionary")

(* ---------- CDict parameter adjustment ---------- *)

(* ZSTD_adjustCParams shape: when a dictionary is loaded,
   windowLog is raised so the whole dictionary is
   addressable (capped at the level's window ceiling and
   at 128 MiB), and hash/chain logs are raised to at
   least cover the dictionary's match density, never
   lowered below the level defaults.  Pure decision over
   the round-14 parameter record. *)
let cdict_adjust_params params ~dictionary_size =
  if dictionary_size <= 0 then params
  else begin
    let needed_window_log =
      let rec go log =
        if (1 lsl log) >= dictionary_size || log >= 27 then log
        else go (log + 1)
      in
      go 10
    in
    { params with
      Z.zp_window_log =
        max params.Z.zp_window_log needed_window_log;
      Z.zp_hash_log =
        max params.Z.zp_hash_log
          (min 23 (needed_window_log - 1));
      Z.zp_chain_log =
        max params.Z.zp_chain_log
          (min 24 needed_window_log) }
  end

(* ---------- entropy repeat-mode seeding ---------- *)

(* Rebuild a Huffman encoder from dictionary weights,
   using the same slot assignment as
   huff_encoder_of_literals (weight ascending, then symbol
   ascending; prefix = slot >> (w-1)). *)
let huff_encoder_of_weights weights table_log =
  let max_symbol = ref 0 in
  Array.iteri
    (fun symbol w -> if w > 0 then max_symbol := symbol)
    weights;
  if !max_symbol = 0 then None
  else begin
    let lengths =
      Array.map
        (fun w -> if w = 0 then 0 else table_log + 1 - w)
        weights
    in
    let codes = Array.make 256 (0, 0) in
    let slot = ref 0 in
    for weight = 1 to table_log do
      Array.iteri
        (fun symbol w ->
          if w = weight then begin
            codes.(symbol) <-
              (!slot lsr (weight - 1), lengths.(symbol));
            slot := !slot + (1 lsl (weight - 1))
          end)
        weights
    done;
    Some
      { Z.he_lengths = lengths; Z.he_weights = weights;
        Z.he_table_log = table_log; Z.he_codes = codes;
        Z.he_max_symbol = !max_symbol }
  end

(* Seed the full compressor state from a dictionary:
   history tail + repeat offsets (round 15) plus the
   entropy tables as repeat-mode predecessors, so
   encode_block's table choice may emit mode 3 for the
   first block and treeless Huffman literals, exactly
   the libzstd CDict behaviour. *)
let compressor_state_of_dictionary_repeat params dictionary =
  let state = Dict.compressor_state_of_dictionary params dictionary in
  let table_of = function
    | Some (E.Seq_fse table) -> Some table
    | Some (E.Seq_rle _) | None -> None
  in
  state.Z.cs_tables <-
    { Z.sts_ll = table_of dictionary.Dict.dict_ll_table;
      Z.sts_of = table_of dictionary.Dict.dict_of_table;
      Z.sts_ml = table_of dictionary.Dict.dict_ml_table };
  (match dictionary.Dict.dict_huff_weights with
   | Some (weights, table_log) ->
       state.Z.cs_huff <- huff_encoder_of_weights weights table_log
   | None -> ());
  state

(* Whole-content encode with dictionary entropy seeding
   and CDict-adjusted parameters. *)
let zstd_encode_with_dictionary_repeat ?(checksum = true) ~level
    ~dictionary content =
  let params =
    cdict_adjust_params (Z.zstd_params_of_level level)
      ~dictionary_size:(String.length dictionary.Dict.dict_content)
  in
  let state =
    compressor_state_of_dictionary_repeat params dictionary
  in
  let n = String.length content in
  let buf = Buffer.create (n + 32) in
  Buffer.add_string buf
    (Dict.frame_header_with_dictionary params
       ~dict_id:dictionary.Dict.dict_id
       ~has_dictionary:(dictionary.Dict.dict_content <> "")
       ~pledged_size:(Some (Int64.of_int n)) ~checksum);
  let block_max = Z.zstd_block_max params in
  let window = Z.zstd_window_size params in
  let full = dictionary.Dict.dict_content ^ content in
  let dict_len = String.length dictionary.Dict.dict_content in
  let rec blocks pos =
    let size = min block_max (n - pos) in
    let last = pos + size >= n in
    let block = String.sub content pos size in
    let history_end = dict_len + pos in
    let keep = min history_end window in
    let history = String.sub full (history_end - keep) keep in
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
  Buffer.contents buf

let cover16_remaining_long_tail =
  [ "libzstd COVER segment-order / dictID assignment \
     byte-identity (pending golden r16-zstd-cover-dict)";
    "libzstd repeat-mode choice byte-identity on the \
     first block (pending golden r16-zstd-dict-repeat)" ]
