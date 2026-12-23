(* Protocol round 14, part 1: live interpreter body (T2 protocol,
   2026-12-23; transcription only, hard rule until 2026-12-24
   07:36 CST: no network/login/dialogue testing, no debugging,
   no compare/golden execution; compile sanity only).

   Upstream: codex-rs/rollout/src/compression.rs and
   seekable_reader.rs drive the zstd crate (libzstd) stream
   decoder; rounds 6/7/12/13 transcribed the entropy layer
   (FSE/Huffman tables, literals/sequences headers, predefined
   distributions, frame/block headers, checksum) but left two
   registered gaps: the match-length base/extra-bits table and
   the sequence FSE bitstream itself (initial-state order,
   extra-bit order, state-update order), so compressed-block
   decode still went through the system zstd CLI child in
   Codex_rollout_filesystem. This module closes that gap as a live
   in-process interpreter: sequences-section decode/encode,
   compressed-block decode, whole-frame decode (raw/RLE/
   compressed blocks, skippable frames, concatenated frames,
   dictionary seeding, content-checksum verification, window
   prefix), and a spec-valid compressed-block/frame encoder
   (raw literals + RLE/predefined/FSE-described sequence
   tables). Wire order follows RFC 8878 section 3.1.1.3.2 and
   libzstd's ZSTD_decompressSequences / ZSTD_encodeSequences:
   initial FSE states are read literal-length, offset,
   match-length; per sequence the extra bits are read offset,
   match-length, literal-length; then the FSE states update
   literal-length, offset, match-length (the last sequence
   reads no transition bits). The encoder is the exact inverse
   (backward predecessor-cell walk per table, fields written
   in reverse read order through the round-6 reverse writer).

   Reuse (iron rule): all entropy primitives are round-6/7
   Codex_zstd_entropy (FSE tables/states, reverse bitstream,
   literals decode, repeat offsets, sequence execution,
   dictionary parse, XXH64); frame-header parsing is
   Codex_rollout_filesystem.zstd_parse_frame_header (the ococ
   sqlite_store CLI-child engine pattern's sibling). ococ has
   no zstd code to copy; no dune dependency on the ococ
   library. Encoder table/mode choices are spec-valid, not
   claimed byte-identical to libzstd at level 3. *)

module ZE = Codex_zstd_entropy
module Fs = Codex_rollout_filesystem

let ( >>= ) r f = match r with Ok v -> f v | Error e -> Error e
let ( >>| ) r f = match r with Ok v -> Ok (f v) | Error e -> Error e

(* ============ match-length / offset code tables ==============
   RFC 8878 section 3.1.1.3.2.1.2: match-length codes 0..52.
   Codes 0..31 are exact lengths 3..34 (no extra bits); from
   code 32 the base jumps and extra bits widen. The last code
   covers 65539..131074 (16 extra bits), so a single sequence
   match is at most 131074 bytes. *)

let ml_base =
  [|
    3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 17; 18; 19; 20; 21;
    22; 23; 24; 25; 26; 27; 28; 29; 30; 31; 32; 33; 34; 35; 37; 39; 41;
    43; 47; 51; 59; 67; 83; 99; 131; 259; 515; 1027; 2051; 4099; 8195;
    16387; 32771; 65539;
  |]

let ml_extra_bits =
  [|
    0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0;
    0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 3; 3; 4; 4; 5; 7; 8; 9;
    10; 11; 12; 13; 14; 15; 16;
  |]

let ml_min_length = 3
let ml_max_length = ml_base.(52) + ((1 lsl ml_extra_bits.(52)) - 1)

let ml_value code extra =
  if code < 0 || code > ZE.ml_max_code then Error ZE.err_corruption
  else if extra < 0 || extra >= 1 lsl ml_extra_bits.(code) then
    Error ZE.err_corruption
  else Ok (ml_base.(code) + extra)

let ml_code_of_length length =
  if length < ml_min_length || length > ml_max_length then
    Error ZE.err_parameter
  else
    let rec go code =
      if code = ZE.ml_max_code then code
      else if length < ml_base.(code + 1) then code
      else go (code + 1)
    in
    let code = go 0 in
    Ok (code, length - ml_base.(code), ml_extra_bits.(code))

(* Offset codes 0..31: value = (1 lsl code) + extra, extra read
   with [code] bits (ZE.offset_value). Inverse for the encoder:
   code is the position of the highest set bit. Values 1..3 are
   the repeat-offset codes (ZE.resolve_offset). *)
let of_code_of_value value =
  if value < 1 || value > (1 lsl 31) + ((1 lsl 31) - 1) then
    Error ZE.err_parameter
  else
    let code = ZE.highbit value in
    if code > ZE.of_max_code then Error ZE.err_parameter
    else Ok (code, value - (1 lsl code), code)

let ll_value_checked code extra =
  if code < 0 || code > ZE.ll_max_code then Error ZE.err_corruption
  else if extra < 0 || extra >= 1 lsl ZE.ll_extra_bits.(code) then
    Error ZE.err_corruption
  else ZE.ll_value code extra

(* One sequence in code form: the three FSE symbols plus their
   extra-bit field values. [sequence_of_codes] resolves lengths
   and the offset value; [codes_of_sequence] is the encoder
   inverse over ZE.sequence. *)
type sequence_codes = {
  sc_ll_code : int;
  sc_ml_code : int;
  sc_of_code : int;
  sc_ll_extra : int;
  sc_ml_extra : int;
  sc_of_extra : int;
}

let sequence_of_codes sc =
  ll_value_checked sc.sc_ll_code sc.sc_ll_extra >>= fun literal_length ->
  ml_value sc.sc_ml_code sc.sc_ml_extra >>| fun match_length ->
  {
    ZE.seq_literal_length = literal_length;
    ZE.seq_match_length = match_length;
    ZE.seq_offset_value = ZE.offset_value sc.sc_of_code sc.sc_of_extra;
  }

let codes_of_sequence (seq : ZE.sequence) =
  ZE.ll_code_of_length seq.seq_literal_length
  >>= fun (ll_code, ll_extra, _) ->
  ml_code_of_length seq.seq_match_length >>= fun (ml_code, ml_extra, _) ->
  of_code_of_value seq.seq_offset_value >>| fun (of_code, of_extra, _) ->
  {
    sc_ll_code = ll_code;
    sc_ml_code = ml_code;
    sc_of_code = of_code;
    sc_ll_extra = ll_extra;
    sc_ml_extra = ml_extra;
    sc_of_extra = of_extra;
  }

(* ============ sequences bitstream: decode ====================
   The bitstream is the remainder of the compressed block after
   the sequences header and table descriptions. RLE tables
   carry no state and read no bits; FSE tables initialize from
   accuracy_log bits in LL, OF, ML order. Per sequence: peek
   the three codes, read offset extra bits (of_code bits),
   match-length extra bits, literal-length extra bits, then
   (except after the last sequence) update the LL, OF, ML
   states in that order. Bits left over after the last
   sequence must be fewer than 8 and zero (libzstd tolerates
   the final-byte padding only; a longer tail is corruption
   surfaced as src-size by the block layer). *)

type table_state =
  | Ts_rle of int
  | Ts_fse of ZE.fse_decode_table * ZE.fse_state

let table_state_init table rr =
  match table with
  | ZE.Seq_table_rle code -> Ok (Ts_rle code)
  | ZE.Seq_table_fse fdt ->
      ZE.fse_init_state fdt rr >>| fun state -> Ts_fse (fdt, state)

let table_state_code = function
  | Ts_rle code -> code
  | Ts_fse (fdt, state) -> ZE.fse_peek_symbol fdt state

let table_state_update ts rr =
  match ts with
  | Ts_rle _ -> Ok ()
  | Ts_fse (fdt, state) -> ZE.fse_update_state fdt state rr

let decode_sequences_bitstream (tables : ZE.sequences_tables) data count =
  if count = 0 then Ok []
  else
    ZE.reverse_reader data >>= fun rr ->
    table_state_init tables.st_ll rr >>= fun ll_state ->
    table_state_init tables.st_of rr >>= fun of_state ->
    table_state_init tables.st_ml rr >>= fun ml_state ->
    let rec go i acc =
      if i = count then
        if ZE.reverse_remaining rr >= 8 then Error ZE.err_corruption
        else Ok (List.rev acc)
      else
        let ll_code = table_state_code ll_state in
        let of_code = table_state_code of_state in
        let ml_code = table_state_code ml_state in
        if ll_code > ZE.ll_max_code || ml_code > ZE.ml_max_code
           || of_code > ZE.of_max_code
        then Error ZE.err_corruption
        else
          ZE.reverse_read rr of_code >>= fun of_extra ->
          ZE.reverse_read rr ml_extra_bits.(ml_code) >>= fun ml_extra ->
          ZE.reverse_read rr ZE.ll_extra_bits.(ll_code) >>= fun ll_extra ->
          let sc =
            {
              sc_ll_code = ll_code;
              sc_ml_code = ml_code;
              sc_of_code = of_code;
              sc_ll_extra = ll_extra;
              sc_ml_extra = ml_extra;
              sc_of_extra = of_extra;
            }
          in
          if i = count - 1 then go (i + 1) (sc :: acc)
          else
            table_state_update ll_state rr >>= fun () ->
            table_state_update of_state rr >>= fun () ->
            table_state_update ml_state rr >>= fun () ->
            go (i + 1) (sc :: acc)
    in
    go 0 []

(* ============ sequences bitstream: encode ====================
   Exact inverse of the decode order. For each FSE table the
   backward walk picks, for sequence i, a cell carrying code_i
   whose transition range contains the state chosen for
   sequence i+1 (the last sequence's state is any cell carrying
   its code, first in table order); the transition field is
   state_{i+1} - base. All decoder-read fields are collected in
   read order (initial states LL/OF/ML, then per sequence OF
   extra, ML extra, LL extra, LL/OF/ML transitions) and written
   through the reverse writer in reverse order, so the reverse
   reader returns them in read order. *)

let table_cells_by_symbol (fdt : ZE.fse_decode_table) =
  let acc = Array.make (Array.length fdt.fdt_counts) [] in
  Array.iteri
    (fun index (entry : ZE.fse_decode_entry) ->
      if entry.fde_symbol < Array.length acc then
        acc.(entry.fde_symbol) <- (index, entry) :: acc.(entry.fde_symbol))
    fdt.fdt_entries;
  Array.map List.rev acc

(* Backward walk for one table over its code list. Returns
   (initial_state, transition fields in sequence order) where
   transition i is the (value, nbits) read after sequence i,
   for i < count - 1. *)
let fse_backward_walk (fdt : ZE.fse_decode_table) codes =
  let cells = table_cells_by_symbol fdt in
  let cell_for symbol follow =
    if symbol < 0 || symbol >= Array.length cells then None
    else
      List.find_opt
        (fun (_, (entry : ZE.fse_decode_entry)) ->
          follow >= entry.fde_base
          && follow < entry.fde_base + (1 lsl entry.fde_nb_bits))
        cells.(symbol)
  in
  match List.rev codes with
  | [] -> Ok (0, [])
  | last :: rest_rev ->
      if last < 0 || last >= Array.length cells || cells.(last) = [] then
        Error ZE.err_max_symbol_too_large
      else
        let initial_follow = fst (List.hd cells.(last)) in
        let rec go follow transitions = function
          | [] -> Ok (follow, transitions)
          | code :: rest -> (
              match cell_for code follow with
              | None -> Error ZE.err_corruption
              | Some (index, entry) ->
                  go index
                    ((follow - entry.fde_base, entry.fde_nb_bits)
                     :: transitions)
                    rest)
        in
        go initial_follow [] rest_rev

type table_plan =
  | Tp_rle of int
  | Tp_fse of {
      tp_initial_state : int;
      tp_accuracy_log : int;
      tp_transitions : (int * int) list;
    }

let table_plan_of table codes =
  match table with
  | ZE.Seq_table_rle code ->
      if List.exists (fun c -> c <> code) codes then
        Error ZE.err_parameter
      else Ok (Tp_rle code)
  | ZE.Seq_table_fse fdt ->
      fse_backward_walk fdt codes >>| fun (initial, transitions) ->
      Tp_fse
        {
          tp_initial_state = initial;
          tp_accuracy_log = fdt.fdt_accuracy_log;
          tp_transitions = transitions;
        }

let encode_sequences_bitstream (tables : ZE.sequences_tables) codes_list =
  match codes_list with
  | [] -> Ok ""
  | _ ->
      table_plan_of tables.st_ll (List.map (fun sc -> sc.sc_ll_code) codes_list)
      >>= fun ll_plan ->
      table_plan_of tables.st_of (List.map (fun sc -> sc.sc_of_code) codes_list)
      >>= fun of_plan ->
      table_plan_of tables.st_ml (List.map (fun sc -> sc.sc_ml_code) codes_list)
      >>= fun ml_plan ->
      (* decoder read-order field list *)
      let fields = ref [] in
      let push value nbits =
        if nbits > 0 then fields := (value, nbits) :: !fields
      in
      let push_initial = function
        | Tp_rle _ -> ()
        | Tp_fse p -> push p.tp_initial_state p.tp_accuracy_log
      in
      push_initial ll_plan;
      push_initial of_plan;
      push_initial ml_plan;
      let transitions_of = function
        | Tp_rle _ -> List.map (fun _ -> (0, 0)) codes_list
        | Tp_fse p -> p.tp_transitions @ [ (0, 0) ]
      in
      let ll_tr = transitions_of ll_plan in
      let of_tr = transitions_of of_plan in
      let ml_tr = transitions_of ml_plan in
      let rec per_sequence codes ll_tr of_tr ml_tr =
        match (codes, ll_tr, of_tr, ml_tr) with
        | [], _, _, _ -> ()
        | sc :: rest, (lv, ln) :: ll_rest, (ov, on) :: of_rest,
          (mv, mn) :: ml_rest ->
            push sc.sc_of_extra sc.sc_of_code;
            push sc.sc_ml_extra ml_extra_bits.(sc.sc_ml_code);
            push sc.sc_ll_extra ZE.ll_extra_bits.(sc.sc_ll_code);
            if rest <> [] then begin
              push lv ln;
              push ov on;
              push mv mn
            end;
            per_sequence rest ll_rest of_rest ml_rest
        | _ -> ()
      in
      per_sequence codes_list ll_tr of_tr ml_tr;
      (* fields accumulated reversed = encoder write order *)
      let rw = ZE.reverse_writer () in
      List.iter (fun (v, n) -> ZE.reverse_write rw v n) !fields;
      Ok (ZE.reverse_flush rw)

(* ============ sequences section ==============================
   Header + table descriptions (LL, OF, ML order, round 6) +
   bitstream occupying the rest of the block slice. *)

type sequences_section = {
  ss_sequences : ZE.sequence list;
  ss_codes : sequence_codes list;
  ss_tables : ZE.sequences_tables;
}

let sequences_section_decode ?previous_ll ?previous_of ?previous_ml data =
  ZE.sequences_parse_header data 0 >>= fun header ->
  ZE.sequences_parse_tables ?previous_ll ?previous_of ?previous_ml header
    data 0
  >>= fun tables ->
  let bitstream_start = header.sh_header_bytes + tables.st_tables_bytes in
  if bitstream_start > String.length data then Error ZE.err_src_size
  else
    let bitstream =
      String.sub data bitstream_start (String.length data - bitstream_start)
    in
    (if header.sh_num_sequences = 0 then Ok []
     else decode_sequences_bitstream tables bitstream header.sh_num_sequences)
    >>= fun codes ->
    let rec resolve acc = function
      | [] -> Ok (List.rev acc)
      | sc :: rest -> (
          match sequence_of_codes sc with
          | Ok seq -> resolve (seq :: acc) rest
          | Error e -> Error e)
    in
    resolve [] codes >>| fun sequences ->
    { ss_sequences = sequences; ss_codes = codes; ss_tables = tables }

(* Encoder table choice per symbol kind: RLE when every code is
   the same, predefined when every code has a cell in the
   predefined distribution, otherwise an FSE-described table
   from normalized frequencies (accuracy log capped per kind:
   LL/ML 9, OF 8). Returns (mode, table, description bytes). *)
let choose_sequence_table ~predefined_counts ~predefined_table
    ~max_accuracy_log ~max_symbol codes =
  match codes with
  | [] -> Ok (ZE.Mode_predefined, ZE.Seq_table_rle 0, "")
  | first :: _ ->
      if List.for_all (fun c -> c = first) codes then
        Ok (ZE.Mode_rle, ZE.Seq_table_rle first, String.make 1 (Char.chr first))
      else if
        List.for_all
          (fun c ->
            c < Array.length predefined_counts && predefined_counts.(c) <> 0)
          codes
      then
        predefined_table () >>| fun fdt ->
        (ZE.Mode_predefined, ZE.Seq_table_fse fdt, "")
      else
        let frequencies = Array.make (max_symbol + 1) 0 in
        List.iter (fun c -> frequencies.(c) <- frequencies.(c) + 1) codes;
        let distinct =
          Array.fold_left (fun acc f -> if f > 0 then acc + 1 else acc) 0
            frequencies
        in
        let accuracy_log =
          let rec go log =
            if log >= max_accuracy_log || (1 lsl log) >= distinct * 2 then log
            else go (log + 1)
          in
          go 5
        in
        ZE.fse_normalize_counts accuracy_log frequencies >>= fun counts ->
        ZE.fse_build_decode_table accuracy_log counts >>= fun fdt ->
        ZE.fse_write_counts accuracy_log counts >>| fun description ->
        (ZE.Mode_fse, ZE.Seq_table_fse fdt, description)

let mode_bits = function
  | ZE.Mode_predefined -> 0
  | ZE.Mode_rle -> 1
  | ZE.Mode_fse -> 2
  | ZE.Mode_repeat -> 3

let sequences_section_encode codes_list =
  match codes_list with
  | [] -> Ok "\x00"
  | _ ->
      choose_sequence_table ~predefined_counts:ZE.ll_predefined_counts
        ~predefined_table:ZE.ll_predefined_table
        ~max_accuracy_log:ZE.fse_max_accuracy_log ~max_symbol:ZE.ll_max_code
        (List.map (fun sc -> sc.sc_ll_code) codes_list)
      >>= fun (ll_mode, ll_table, ll_desc) ->
      choose_sequence_table ~predefined_counts:ZE.of_predefined_counts
        ~predefined_table:ZE.of_predefined_table
        ~max_accuracy_log:ZE.fse_offset_max_accuracy_log
        ~max_symbol:ZE.of_max_code
        (List.map (fun sc -> sc.sc_of_code) codes_list)
      >>= fun (of_mode, of_table, of_desc) ->
      choose_sequence_table ~predefined_counts:ZE.ml_predefined_counts
        ~predefined_table:ZE.ml_predefined_table
        ~max_accuracy_log:ZE.fse_max_accuracy_log ~max_symbol:ZE.ml_max_code
        (List.map (fun sc -> sc.sc_ml_code) codes_list)
      >>= fun (ml_mode, ml_table, ml_desc) ->
      ZE.sequences_encode_count (List.length codes_list) >>= fun count_bytes ->
      let modes_byte =
        (mode_bits ll_mode lsl 6) lor (mode_bits of_mode lsl 4)
        lor (mode_bits ml_mode lsl 2)
      in
      encode_sequences_bitstream
        {
          ZE.st_ll = ll_table;
          ZE.st_of = of_table;
          ZE.st_ml = ml_table;
          ZE.st_tables_bytes = 0;
        }
        codes_list
      >>| fun bitstream ->
      count_bytes ^ String.make 1 (Char.chr modes_byte) ^ ll_desc ^ of_desc
      ^ ml_desc ^ bitstream

(* ============ compressed block ===============================
   Literals section (round 6, Huffman table carried forward)
   followed by the sequences section; sequence execution
   against the window prefix with repeat offsets carried
   across blocks of a frame. *)

type block_carried = {
  bc_huffman : ZE.huffman_table option;
  bc_ll_table : ZE.sequence_table option;
  bc_of_table : ZE.sequence_table option;
  bc_ml_table : ZE.sequence_table option;
}

let block_carried_empty =
  {
    bc_huffman = None;
    bc_ll_table = None;
    bc_of_table = None;
    bc_ml_table = None;
  }

let block_carried_of_dictionary (dict : ZE.dictionary) =
  let wrap = Option.map (fun fdt -> ZE.Seq_table_fse fdt) in
  {
    bc_huffman = dict.dict_huffman;
    bc_ll_table = wrap dict.dict_literal_length_table;
    bc_of_table = wrap dict.dict_offset_table;
    bc_ml_table = wrap dict.dict_match_length_table;
  }

let compressed_block_decode ~prefix ~reps ~carried data =
  ZE.literals_decode ?previous_table:carried.bc_huffman data 0
  >>= fun (literals, huffman, literals_bytes) ->
  if literals_bytes > String.length data then Error ZE.err_src_size
  else
    let sequences_data =
      String.sub data literals_bytes (String.length data - literals_bytes)
    in
    sequences_section_decode ?previous_ll:carried.bc_ll_table
      ?previous_of:carried.bc_of_table ?previous_ml:carried.bc_ml_table
      sequences_data
    >>= fun section ->
    ZE.execute_sequences ~prefix ~literals ~reps section.ss_sequences
    >>| fun output ->
    ( output,
      {
        bc_huffman = huffman;
        bc_ll_table = Some section.ss_tables.st_ll;
        bc_of_table = Some section.ss_tables.st_of;
        bc_ml_table = Some section.ss_tables.st_ml;
      } )

(* Raw literals section header: size formats 0/2 (1 byte,
   size < 32), 1 (2 bytes, size < 4096), 3 (3 bytes,
   size < 1048576). Larger literal runs split across blocks at
   the frame layer (block maximum 128 KiB regenerated). *)
let literals_raw_section_encode literals =
  let size = String.length literals in
  if size < 32 then
    Ok (String.make 1 (Char.chr (size lsl 3)) ^ literals)
  else if size < 4096 then
    Ok
      (String.init 2 (fun i ->
           Char.chr
             (if i = 0 then ((size land 0xf) lsl 4) lor 0x04
              else size lsr 4))
       ^ literals)
  else if size < 1048576 then
    Ok
      (String.init 3 (fun i ->
           Char.chr
             (match i with
              | 0 -> ((size land 0xf) lsl 4) lor 0x0c
              | 1 -> (size lsr 4) land 0xff
              | _ -> size lsr 12))
       ^ literals)
  else Error ZE.err_parameter

let compressed_block_encode ~literals sequences =
  let rec codes acc = function
    | [] -> Ok (List.rev acc)
    | seq :: rest -> (
        match codes_of_sequence seq with
        | Ok sc -> codes (sc :: acc) rest
        | Error e -> Error e)
  in
  codes [] sequences >>= fun codes_list ->
  literals_raw_section_encode literals >>= fun literals_section ->
  sequences_section_encode codes_list >>| fun sequences_section ->
  literals_section ^ sequences_section

(* ============ frame decode (live) ============================
   Concatenated frames and skippable frames; per frame the
   repeat offsets and carried entropy tables reset (seeded
   from the dictionary when one is supplied and its ID
   matches), the window prefix is the dictionary content plus
   this frame's output so far, truncated to the window size.
   Block regenerated size is bounded by min(window, 128 KiB)
   (RFC 8878 block maximum); the content checksum, when
   present, is verified against XXH64 bits 11..42 (round 12
   correction). Frame content size, when present, must match
   the regenerated size exactly. *)

type frame_decode_result = {
  fdr_output : string;
  fdr_frames : int;
  fdr_skippable_frames : int;
}

let le_int data offset len =
  let acc = ref 0 in
  for i = len - 1 downto 0 do
    acc := (!acc lsl 8) lor Char.code data.[offset + i]
  done;
  !acc

let window_prefix ~dictionary_content ~window_size output_so_far =
  let combined = dictionary_content ^ output_so_far in
  let len = String.length combined in
  if window_size <= 0 || len <= window_size then combined
  else String.sub combined (len - window_size) window_size

let frame_decode ?dictionary data =
  let dict_content, dict_carried, dict_reps =
    match dictionary with
    | None -> ("", block_carried_empty, None)
    | Some dict ->
        ( dict.ZE.dict_content,
          block_carried_of_dictionary dict,
          Some dict.ZE.dict_repeat_offsets )
  in
  let total = String.length data in
  let rec frames pos output frames_done skippable_done =
    if pos = total then
      Ok
        {
          fdr_output = output;
          fdr_frames = frames_done;
          fdr_skippable_frames = skippable_done;
        }
    else if pos > total then Error ZE.err_src_size
    else
      match Fs.zstd_parse_frame_header (String.sub data pos (total - pos)) with
      | Error e -> Error e
      | Ok header ->
          if header.zfh_skippable then
            let payload_size = le_int data (pos + 4) 4 in
            let next = pos + 8 + payload_size in
            if next > total then Error ZE.err_src_size
            else frames next output frames_done (skippable_done + 1)
          else
            let dictionary_ok =
              ZE.dictionary_satisfies_frame dictionary
                header.zfh_dictionary_id
            in
            if not dictionary_ok then Error ZE.err_dict_mismatch
            else
              let window_size =
                match header.zfh_window_size with
                | Some w -> Int64.to_int w
                | None -> 0
              in
              let block_max =
                if window_size > 0 then min window_size (128 * 1024)
                else 128 * 1024
              in
              let reps =
                match dict_reps with
                | Some r ->
                    {
                      ZE.rep1 = r.rep1;
                      ZE.rep2 = r.rep2;
                      ZE.rep3 = r.rep3;
                    }
                | None ->
                    {
                      ZE.rep1 = ZE.repeat_offsets_init.rep1;
                      ZE.rep2 = ZE.repeat_offsets_init.rep2;
                      ZE.rep3 = ZE.repeat_offsets_init.rep3;
                    }
              in
              let rec blocks pos frame_output carried =
                if pos + 3 > total then Error ZE.err_src_size
                else
                  let block_header = le_int data pos 3 in
                  let last = block_header land 1 = 1 in
                  let block_type = (block_header lsr 1) land 3 in
                  let block_size = block_header lsr 3 in
                  let payload_start = pos + 3 in
                  let payload_len =
                    if block_type = 1 then 1 else block_size
                  in
                  if payload_start + payload_len > total then
                    Error ZE.err_src_size
                  else
                    let payload =
                      String.sub data payload_start payload_len
                    in
                    let decoded =
                      match block_type with
                      | 0 ->
                          if block_size > block_max then
                            Error ZE.err_corruption
                          else Ok (payload, carried)
                      | 1 ->
                          if block_size > block_max then
                            Error ZE.err_corruption
                          else
                            Ok
                              ( String.make block_size payload.[0],
                                carried )
                      | 2 ->
                          let prefix =
                            window_prefix
                              ~dictionary_content:dict_content
                              ~window_size frame_output
                          in
                          compressed_block_decode ~prefix ~reps ~carried
                            payload
                          >>= fun (block_output, carried') ->
                          if String.length block_output > block_max then
                            Error ZE.err_corruption
                          else Ok (block_output, carried')
                      | _ -> Error ZE.err_corruption
                    in
                    decoded >>= fun (block_output, carried') ->
                    let frame_output = frame_output ^ block_output in
                    let next = payload_start + payload_len in
                    if last then Ok (next, frame_output)
                    else blocks next frame_output carried'
              in
              blocks (pos + header.zfh_header_len) "" dict_carried
              >>= fun (next, frame_output) ->
              let size_ok =
                match header.zfh_frame_content_size with
                | None -> true
                | Some size ->
                    size = Int64.of_int (String.length frame_output)
              in
              if not size_ok then Error ZE.err_src_size
              else if header.zfh_content_checksum then
                if next + 4 > total then Error ZE.err_src_size
                else
                  ZE.frame_checksum_verify frame_output
                    (String.sub data next 4)
                  >>= fun () ->
                  frames (next + 4) (output ^ frame_output)
                    (frames_done + 1) skippable_done
              else
                frames next (output ^ frame_output) (frames_done + 1)
                  skippable_done
  in
  if total = 0 then Error ZE.err_src_size else frames 0 "" 0 0

(* Frame encode (spec-valid): single-segment header with FCS
   when the content fits the 1-byte FCS form is not assumed;
   the general form writes window descriptor for a 128 KiB
   window (descriptor 0x30: exponent 6, windowLog 16... the
   block maximum is min(window, 128 KiB), so windowLog 17
   covers full blocks), FCS flag by content size, optional
   checksum. Content is emitted as one compressed block when
   sequences are supplied and the regenerated size fits one
   block, otherwise raw blocks of at most 128 KiB. *)
let block_header_encode ~last ~block_type ~block_size =
  let value =
    (block_size lsl 3) lor (block_type lsl 1) lor if last then 1 else 0
  in
  String.init 3 (fun i -> Char.chr ((value lsr (8 * i)) land 0xff))

let frame_header_encode ~content_size ~checksum =
  (* FCS flag: 0 with single-segment for size < 256 uses the
     1-byte form; otherwise flag 1 (2 bytes, size-256) up to
     65791, flag 2 (4 bytes), flag 3 (8 bytes). Window
     descriptor omitted only in the single-segment form. *)
  let descriptor_base = if checksum then 0x04 else 0x00 in
  if content_size < 256 then
    Ok
      ("\x28\xb5\x2f\xfd"
      ^ String.make 1 (Char.chr (descriptor_base lor 0x20))
      ^ String.make 1 (Char.chr content_size))
  else if content_size <= 65791 then
    let stored = content_size - 256 in
    Ok
      ("\x28\xb5\x2f\xfd"
      ^ String.make 1 (Char.chr (descriptor_base lor 0x40))
      ^ String.make 1 '\x38' (* windowLog 17, mantissa 0 *)
      ^ String.init 2 (fun i -> Char.chr ((stored lsr (8 * i)) land 0xff)))
  else
    Ok
      ("\x28\xb5\x2f\xfd"
      ^ String.make 1 (Char.chr (descriptor_base lor 0x80))
      ^ String.make 1 '\x38'
      ^ String.init 4 (fun i ->
            Char.chr ((content_size lsr (8 * i)) land 0xff)))

let frame_encode_raw ?(checksum = false) content =
  frame_header_encode ~content_size:(String.length content) ~checksum
  >>| fun header ->
  let buf = Buffer.create (String.length content + 32) in
  Buffer.add_string buf header;
  let pos = ref 0 in
  let len = String.length content in
  if len = 0 then
    Buffer.add_string buf
      (block_header_encode ~last:true ~block_type:0 ~block_size:0)
  else
    while !pos < len do
      let chunk = min (128 * 1024) (len - !pos) in
      let last = !pos + chunk = len in
      Buffer.add_string buf
        (block_header_encode ~last ~block_type:0 ~block_size:chunk);
      Buffer.add_substring buf content !pos chunk;
      pos := !pos + chunk
    done;
  if checksum then
    Buffer.add_string buf (ZE.frame_checksum_bytes content);
  Buffer.contents buf

let frame_encode_compressed ?(checksum = false) ~literals ~sequences content =
  if String.length content > 128 * 1024 then
    Error ZE.err_parameter
  else
    compressed_block_encode ~literals sequences >>= fun block ->
    frame_header_encode ~content_size:(String.length content) ~checksum
    >>| fun header ->
    header
    ^ block_header_encode ~last:true ~block_type:2
        ~block_size:(String.length block)
    ^ block
    ^ if checksum then ZE.frame_checksum_bytes content else ""

(* Live-interpreter registry: which rollout compression paths
   now have an in-process body vs the CLI child. *)
let live_zstd_registry =
  [
    ("sequences bitstream decode", "live: decode_sequences_bitstream");
    ("sequences bitstream encode", "live: encode_sequences_bitstream");
    ("match-length code table", "live: ml_base/ml_extra_bits");
    ("compressed block decode", "live: compressed_block_decode");
    ("frame decode + checksum", "live: frame_decode");
    ("dictionary-seeded decode", "live: frame_decode ?dictionary");
    ("frame encode raw/compressed", "live: frame_encode_*");
    ( "rollout bulk decompress (production)",
      "CLI child in Codex_rollout_filesystem (unchanged; live body is \
       the semantic reference)" );
    ( "dictionary training (COVER)",
      "not transcribed: libzstd surface codex never calls" );
  ]
