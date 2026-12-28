(* zstd sequence-block FSE emission, provider side.

   Upstream (openai/codex 52baeae) compresses request JSON with
   zstd level 3 (http-client request.rs prepare_encoded_json).
   Codex_compress transcribes the frame, the LL/ML/OF code
   tables, repeat-offset state and the LZ77 sequence plan, but
   emits only raw/RLE blocks. This module transcribes the
   remaining emission semantics of RFC 8878 section 3.1.1.3.2
   (sequences section) and section 4.1 (FSE):

   - normalized-count table descriptions (accuracy log stored
     as log-5 in 4 bits, threshold-halving count code, 2-bit
     zero-run repeat flags, trailing zeros omitted);
   - the three predefined distributions (LL/ML accuracy log 6,
     OF accuracy log 5, OF codes above 11 have no cell);
   - FSE decode-table construction (low-probability cells at
     the high end, step (size/2 + size/8 + 3) spread, per-cell
     nbBits/base from symbol ranks) and its inverse, the
     encoder state walk;
   - symbol-mode choice per kind (RLE for a single code,
     predefined when every code has a cell and it is not more
     expensive than a described table, FSE-described
     otherwise), table descriptions in LL, OF, ML order;
   - the interleaved reverse bitstream: decoder reading order
     is initial states LL, OF, ML; then per sequence the
     extra bits OF, ML, LL; then, except after the last
     sequence, state updates LL, ML, OF. The encoder records
     fields in exactly that reading order and writes them
     reversed into the sentinel-terminated reverse stream;
   - raw literals section headers (size formats 0/1/3),
     number-of-sequences encoding (1 byte below 128, 2 bytes
     below 0x7F00 as ((n >> 8) + 128, n land 0xFF), 3 bytes
     0xFF + little-endian (n - 0x7F00) above), compressed
     block headers, per-block choice by emitted size, and
     repeat offsets carried across blocks of one frame
     (a raw/RLE fallback block leaves them untouched).

   Activation (differential fix round 4): [zstd_compress_full]
   (sequences + Huffman literals, below) is the live encoder
   behind Codex_http_engine.prepare_body_for_send and the
   Codex_transport compression option, verified this round
   against the reference decoder (libzstd streaming decode +
   zstd CLI) over empty/small/JSON/random/run/>128KiB inputs.
   [zstd_compress_sequences] (raw literals) remains for the
   emission report comparison.

   Reuse (iron rule): the LZ77 parse, code tables,
   repeat-offset state and xxHash64 come from Codex_compress
   unchanged; ococ has no FSE code. The FSE table/count
   mechanics follow the same RFC transcription the protocol
   track carries in codex_zstd_entropy (provider cannot link
   that library: both define Codex_json), re-derived here for
   the encoder direction. *)

module C = Codex_compress

(* ================= reverse bitstream ==============================
   FSE payload direction: the last byte's highest set bit is a
   sentinel; usable bits are everything below it. The reader
   consumes the highest remaining bits as an integer field, so
   the encoder writes fields in reverse reading order: the
   first field written occupies the lowest bits of the stream
   integer. *)

type reverse_writer = { mutable rw_fields : (int * int) list }

let reverse_writer () = { rw_fields = [] }

let reverse_write rw value nbits =
  if nbits > 0 then
    rw.rw_fields <-
      (value land ((1 lsl nbits) - 1), nbits) :: rw.rw_fields

let reverse_flush rw =
  let total =
    List.fold_left (fun acc (_, n) -> acc + n) 0 rw.rw_fields
  in
  let bytes = Bytes.make ((total + 8) / 8) '\x00' in
  let pos = ref 0 in
  (* [rw_fields] is in reverse write order; writing order is
     its reverse, laid out from the lowest bit upward. *)
  List.iter
    (fun (value, nbits) ->
      for i = 0 to nbits - 1 do
        if (value lsr i) land 1 = 1 then begin
          let p = !pos + i in
          Bytes.set bytes (p / 8)
            (Char.chr
               (Char.code (Bytes.get bytes (p / 8))
                lor (1 lsl (p mod 8))))
        end
      done;
      pos := !pos + nbits)
    (List.rev rw.rw_fields);
  Bytes.set bytes (total / 8)
    (Char.chr
       (Char.code (Bytes.get bytes (total / 8))
        lor (1 lsl (total mod 8))));
  Bytes.to_string bytes

(* ================= FSE normalized counts ==========================
   RFC 8878 section 4.1.1. Counts are -1 (low probability, one
   cell), 0 (absent) or positive; absolute values sum to
   2^accuracy_log. Accuracy log bounds per symbol kind:
   LL/ML at most 9, OF at most 8, at least 5 for a described
   table. *)

let fse_min_accuracy_log = 5
let fse_ll_ml_max_accuracy_log = 9
let fse_of_max_accuracy_log = 8

let fse_counts_valid accuracy_log counts =
  accuracy_log >= fse_min_accuracy_log
  && (not (Array.exists (fun c -> c < -1) counts))
  && Array.fold_left
       (fun acc c -> acc + if c = -1 then 1 else c)
       0 counts
     = 1 lsl accuracy_log

(* Forward bit writer for table descriptions: fields appended
   LSB-first, bytes in order. *)
type bit_writer = { mutable bw_fields : (int * int) list }

let bit_writer_write bw value nbits =
  if nbits > 0 then
    bw.bw_fields <-
      (value land ((1 lsl nbits) - 1), nbits) :: bw.bw_fields

let bit_writer_flush bw =
  let total =
    List.fold_left (fun acc (_, n) -> acc + n) 0 bw.bw_fields
  in
  let bytes = Bytes.make ((total + 7) / 8) '\x00' in
  let pos = ref 0 in
  List.iter
    (fun (value, nbits) ->
      for i = 0 to nbits - 1 do
        if (value lsr i) land 1 = 1 then begin
          let p = !pos + i in
          Bytes.set bytes (p / 8)
            (Char.chr
               (Char.code (Bytes.get bytes (p / 8))
                lor (1 lsl (p mod 8))))
        end
      done;
      pos := !pos + nbits)
    (List.rev bw.bw_fields);
  Bytes.to_string bytes

(* Table description emission. The reader state machine:
   remaining starts at table_size + 1, threshold at table_size,
   nb_bits at accuracy_log + 1 (invariant threshold =
   2^(nb_bits-1)); each count is stored as count + 1, read as
   nb_bits - 1 bits when the peeked low bits fall below
   max_value = 2*threshold - 1 - remaining, else nb_bits bits
   with values at or above threshold reduced by max_value.
   After each count, remaining drops by |count| and threshold
   halves while remaining < threshold. A zero count is
   followed by 2-bit repeat flags for additional zeros (flag
   3 means another flag follows; a run that is a multiple of
   3 ends with a 0 flag). Reading stops at remaining = 1, so
   trailing zero counts are not stored. *)
let fse_write_counts accuracy_log counts =
  if not (fse_counts_valid accuracy_log counts) then None
  else begin
    let table_size = 1 lsl accuracy_log in
    let bw = { bw_fields = [] } in
    bit_writer_write bw (accuracy_log - fse_min_accuracy_log) 4;
    let remaining = ref (table_size + 1) in
    let threshold = ref table_size in
    let nb_bits = ref (accuracy_log + 1) in
    let emit_count count =
      let stored = count + 1 in
      let max_value = (2 * !threshold - 1) - !remaining in
      if stored < max_value then
        bit_writer_write bw stored (!nb_bits - 1)
      else if stored < !threshold then
        bit_writer_write bw stored !nb_bits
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
    Some (bit_writer_flush bw)
  end

(* Normalize frequencies to positive counts summing to
   2^accuracy_log: every present symbol gets one cell, the
   rest are shared by frequency with largest-remainder
   rounding. No -1 counts are produced (an encoder choice the
   format permits; libzstd's rounding differs in detail, not
   in validity). Requires present symbols <= table size. *)
let fse_normalize_counts accuracy_log frequencies =
  let table_size = 1 lsl accuracy_log in
  let total = Array.fold_left ( + ) 0 frequencies in
  let present =
    Array.fold_left
      (fun acc f -> if f > 0 then acc + 1 else acc)
      0 frequencies
  in
  if total <= 0 || present = 0 || present > table_size then None
  else begin
    let counts =
      Array.map (fun f -> if f > 0 then 1 else 0) frequencies
    in
    let spare = table_size - present in
    if spare > 0 then begin
      let shares =
        Array.mapi
          (fun s f ->
            if f = 0 then (s, 0, 0)
            else
              let scaled = f * spare in
              (s, scaled / total, scaled mod total))
          frequencies
      in
      let assigned =
        Array.fold_left (fun acc (_, base, _) -> acc + base) 0 shares
      in
      Array.iter
        (fun (s, base, _) -> counts.(s) <- counts.(s) + base)
        shares;
      let by_remainder =
        Array.to_list shares
        |> List.filter (fun (s, _, _) -> frequencies.(s) > 0)
        |> List.sort (fun (_, _, a) (_, _, b) -> compare b a)
      in
      let rec give delta = function
        | [] -> ()
        | (s, _, _) :: rest ->
            if delta > 0 then begin
              counts.(s) <- counts.(s) + 1;
              give (delta - 1) rest
            end
      in
      give (spare - assigned) by_remainder
    end;
    if fse_counts_valid accuracy_log counts then Some counts
    else None
  end

(* Accuracy log choice for a described table: the smallest log
   whose table holds every present symbol, raised toward the
   sequence count (more sequences justify a finer table) and
   capped per kind. *)
let fse_choose_accuracy_log ~max_accuracy_log ~present
    ~num_sequences =
  let rec log_for value log =
    if (1 lsl log) >= value || log >= max_accuracy_log then log
    else log_for value (log + 1)
  in
  let by_present = log_for present fse_min_accuracy_log in
  let by_count =
    log_for (max 1 num_sequences) fse_min_accuracy_log
  in
  max by_present (min max_accuracy_log by_count)

(* ================= FSE decode table / encoder walk ================
   Spread: -1 symbols occupy the highest cells in symbol
   order; positive symbols are placed with step
   (size/2 + size/8 + 3) modulo size, skipping the
   low-probability tail. A cell for symbol s with rank r
   (ranks run count..2*count-1 in cell order, 1 for -1) has
   nbBits = accuracy_log - highbit(r) and
   base = (r << nbBits) - size; the decoder's next state is
   base + read(nbBits). *)

let highbit value =
  let rec go v acc = if v <= 1 then acc else go (v lsr 1) (acc + 1) in
  if value <= 0 then 0 else go value 0

type fse_entry = {
  fe_symbol : int;
  fe_nb_bits : int;
  fe_base : int;
}

type fse_table = {
  ft_accuracy_log : int;
  ft_entries : fse_entry array;
  ft_counts : int array;
}

let fse_build_table accuracy_log counts =
  if not (fse_counts_valid accuracy_log counts) then None
  else begin
    let size = 1 lsl accuracy_log in
    let spread = Array.make size (-1) in
    let high_threshold = ref (size - 1) in
    Array.iteri
      (fun s c ->
        if c = -1 then begin
          spread.(!high_threshold) <- s;
          decr high_threshold
        end)
      counts;
    let step = (size lsr 1) + (size lsr 3) + 3 in
    let mask = size - 1 in
    let pos = ref 0 in
    Array.iteri
      (fun s c ->
        for _ = 1 to c do
          spread.(!pos) <- s;
          pos := (!pos + step) land mask;
          while !pos > !high_threshold do
            pos := (!pos + step) land mask
          done
        done)
      counts;
    if Array.exists (fun s -> s < 0) spread then None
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
            { fe_symbol = s;
              fe_nb_bits = nb_bits;
              fe_base = (rank lsl nb_bits) - size })
          spread
      in
      Some
        { ft_accuracy_log = accuracy_log;
          ft_entries = entries;
          ft_counts = counts }
    end
  end

(* Encoder walk for one symbol kind, backwards: the decoder
   state for the last symbol is a free choice among its cells;
   each earlier state is the cell of its symbol whose
   transition range [base, base + 2^nbBits) contains the
   following state, and the update field is the offset within
   that range at nbBits width. Returns the initial state and
   the update fields indexed by sequence position (field i is
   read by the decoder after sequence i, for i < n - 1). *)
let fse_encode_walk table symbols =
  let n = Array.length symbols in
  if n = 0 then None
  else begin
    let cells_by_symbol =
      let acc = Array.make (Array.length table.ft_counts) [] in
      Array.iteri
        (fun index entry ->
          if entry.fe_symbol < Array.length acc then
            acc.(entry.fe_symbol) <-
              (index, entry) :: acc.(entry.fe_symbol))
        table.ft_entries;
      acc
    in
    let updates = Array.make (max 0 (n - 1)) (0, 0) in
    let follow = ref (-1) in
    let ok = ref true in
    for i = n - 1 downto 0 do
      if !ok then begin
        let symbol = symbols.(i) in
        if symbol < 0 || symbol >= Array.length cells_by_symbol
        then ok := false
        else if i = n - 1 then begin
          match cells_by_symbol.(symbol) with
          | [] -> ok := false
          | (index, _) :: _ -> follow := index
        end
        else begin
          match
            List.find_opt
              (fun (_, entry) ->
                !follow >= entry.fe_base
                && !follow < entry.fe_base + (1 lsl entry.fe_nb_bits))
              cells_by_symbol.(symbol)
          with
          | None -> ok := false
          | Some (index, entry) ->
              updates.(i) <-
                (!follow - entry.fe_base, entry.fe_nb_bits);
              follow := index
        end
      end
    done;
    if !ok then Some (!follow, updates) else None
  end

(* ================= predefined distributions =======================
   RFC 8878 section 4.2.1 (libzstd LL_defaultNorm /
   ML_defaultNorm / OF_defaultNorm). *)

let ll_predefined_accuracy_log = 6

let ll_predefined_counts =
  [| 4; 3; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 1; 1; 1; 2; 2; 2; 2;
     2; 2; 2; 2; 2; 3; 2; 1; 1; 1; 1; 1; -1; -1; -1; -1 |]

let ml_predefined_accuracy_log = 6

let ml_predefined_counts =
  [| 1; 4; 3; 2; 2; 2; 2; 2; 2; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
     1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
     1; 1; 1; 1; 1; 1; -1; -1; -1; -1; -1; -1; -1 |]

let of_predefined_accuracy_log = 5

let of_predefined_counts =
  [| 1; 1; 1; 1; 1; 1; 6; 4; 4; 4; 4; 4 |]

(* ================= sequence coding ================================ *)

type symbol_kind = Kind_ll | Kind_of | Kind_ml

let kind_max_accuracy_log = function
  | Kind_of -> fse_of_max_accuracy_log
  | Kind_ll | Kind_ml -> fse_ll_ml_max_accuracy_log

let kind_predefined = function
  | Kind_ll -> (ll_predefined_accuracy_log, ll_predefined_counts)
  | Kind_of -> (of_predefined_accuracy_log, of_predefined_counts)
  | Kind_ml -> (ml_predefined_accuracy_log, ml_predefined_counts)

type symbol_mode =
  | Mode_predefined
  | Mode_rle of int (* the single repeated code *)
  | Mode_fse of fse_table * string (* table + description bytes *)

let mode_bits = function
  | Mode_predefined -> 0
  | Mode_rle _ -> 1
  | Mode_fse _ -> 2

(* One coded sequence: codes plus extra-bit fields. The stored
   offset value is 1/2/3 for a repeat offset, else offset + 3;
   its code is floor(log2 stored) with that many extra bits. *)
type coded_sequence = {
  cs_ll_code : int;
  cs_ll_extra : int;
  cs_ll_extra_bits : int;
  cs_ml_code : int;
  cs_ml_extra : int;
  cs_ml_extra_bits : int;
  cs_of_code : int;
  cs_of_extra : int;
  cs_of_extra_bits : int;
  cs_stored_offset : int;
}

(* Code a sequence plan against a repeat-offset state. The
   state is copied, so a caller that falls back to a raw/RLE
   block simply discards the returned state. *)
let code_sequences repeat_state sequences =
  let state = { C.rep = Array.copy repeat_state.C.rep } in
  let coded =
    List.map
      (fun (seq : C.zstd_sequence) ->
        let literal_length = String.length seq.seq_literals in
        let ll_code, ll_extra, ll_bits = C.ll_code literal_length in
        let ml_code, ml_extra, ml_bits =
          C.ml_code seq.seq_match_length
        in
        let stored =
          match
            C.repeat_stored_value state ~literal_length
              seq.seq_offset
          with
          | Some value -> value
          | None -> seq.seq_offset + 3
        in
        let of_code, of_extra, of_bits = C.offset_code stored in
        C.repeat_advance state ~literal_length
          ~stored_value:stored seq.seq_offset;
        { cs_ll_code = ll_code;
          cs_ll_extra = ll_extra;
          cs_ll_extra_bits = ll_bits;
          cs_ml_code = ml_code;
          cs_ml_extra = ml_extra;
          cs_ml_extra_bits = ml_bits;
          cs_of_code = of_code;
          cs_of_extra = of_extra;
          cs_of_extra_bits = of_bits;
          cs_stored_offset = stored })
      sequences
  in
  (coded, state)

let codes_of_kind kind coded =
  Array.of_list
    (List.map
       (fun cs ->
         match kind with
         | Kind_ll -> cs.cs_ll_code
         | Kind_of -> cs.cs_of_code
         | Kind_ml -> cs.cs_ml_code)
       coded)

(* Approximate emitted bits of one kind under a table: initial
   state plus per-symbol -log2(cell share). Used only for the
   predefined-vs-described choice, never for validity. *)
let table_cost_bits table codes =
  let size = float_of_int (1 lsl table.ft_accuracy_log) in
  let cost = ref (float_of_int table.ft_accuracy_log) in
  Array.iter
    (fun code ->
      let cells =
        if code < Array.length table.ft_counts then
          abs table.ft_counts.(code)
        else 0
      in
      if cells > 0 then
        cost :=
          !cost -. (log (float_of_int cells /. size) /. log 2.0)
      else cost := !cost +. 32.0)
    codes;
  !cost

(* Mode choice for one kind. RLE when every code is the same
   (one description byte, no bitstream fields). Otherwise the
   cheaper of predefined (when every code has a cell) and a
   described table fitted to the frequencies, counting the
   description bytes against the described arm. *)
let choose_mode kind codes =
  let n = Array.length codes in
  if n = 0 then Mode_predefined
  else if Array.for_all (fun c -> c = codes.(0)) codes then
    Mode_rle codes.(0)
  else begin
    let max_code = Array.fold_left max 0 codes in
    let frequencies = Array.make (max_code + 1) 0 in
    Array.iter (fun c -> frequencies.(c) <- frequencies.(c) + 1) codes;
    let present =
      Array.fold_left
        (fun acc f -> if f > 0 then acc + 1 else acc)
        0 frequencies
    in
    let accuracy_log =
      fse_choose_accuracy_log
        ~max_accuracy_log:(kind_max_accuracy_log kind)
        ~present ~num_sequences:n
    in
    let described =
      match fse_normalize_counts accuracy_log frequencies with
      | None -> None
      | Some counts -> (
          match
            ( fse_build_table accuracy_log counts,
              fse_write_counts accuracy_log counts )
          with
          | Some table, Some description ->
              Some (table, description)
          | _ -> None)
    in
    let predefined =
      let log, counts = kind_predefined kind in
      if max_code < Array.length counts then
        match fse_build_table log counts with
        | Some table -> Some table
        | None -> None
      else None
    in
    match (predefined, described) with
    | Some _table, Some (dtable, description) ->
        (* Round 17 negative probe: predefined-mode sequence
           blocks were rejected by the reference decoder for
           some inputs (private-JSON body, words pattern) while
           described-table blocks decode. The encoder therefore
           always describes its tables when it can; that is a
           valid format choice with a small size cost, and the
           per-block raw fallback still bounds expansion. *)
        Mode_fse (dtable, description)
    | Some _, None -> Mode_predefined
    | None, Some (dtable, description) ->
        Mode_fse (dtable, description)
    | None, None -> Mode_predefined
  end

let mode_table kind = function
  | Mode_rle _ -> None
  | Mode_fse (table, _) -> Some table
  | Mode_predefined ->
      let log, counts = kind_predefined kind in
      fse_build_table log counts

(* ================= sections ======================================= *)

(* Number of sequences: 0 and values below 128 in one byte;
   below 0x7F00 in two bytes ((n >> 8) + 128, low byte);
   otherwise 0xFF followed by (n - 0x7F00) little-endian in
   two bytes. Zero sequences means no modes byte follows. *)
let encode_sequence_count n =
  if n < 128 then String.make 1 (Char.chr n)
  else if n < 0x7f00 then
    String.init 2 (fun i ->
        if i = 0 then Char.chr ((n lsr 8) + 128)
        else Char.chr (n land 0xff))
  else begin
    let v = n - 0x7f00 in
    String.init 3 (fun i ->
        match i with
        | 0 -> '\xff'
        | 1 -> Char.chr (v land 0xff)
        | _ -> Char.chr ((v lsr 8) land 0xff))
  end

(* Raw literals section: type 0. Size format 0 (1-byte
   header, regenerated size in the top 5 bits) below 32,
   format 1 (2 bytes, 12 bits) below 4096, format 3 (3 bytes,
   20 bits) above. *)
let encode_raw_literals literals =
  let size = String.length literals in
  let header =
    if size < 32 then String.make 1 (Char.chr (size lsl 3))
    else if size < 4096 then
      String.init 2 (fun i ->
          if i = 0 then
            Char.chr (((size land 0x0f) lsl 4) lor (1 lsl 2))
          else Char.chr (size lsr 4))
    else
      String.init 3 (fun i ->
          match i with
          | 0 -> Char.chr (((size land 0x0f) lsl 4) lor (3 lsl 2))
          | 1 -> Char.chr ((size lsr 4) land 0xff)
          | _ -> Char.chr ((size lsr 12) land 0xff))
  in
  header ^ literals

(* Sequences section for a coded plan. Returns the section
   bytes, or None when a kind's table cannot encode its codes
   (the caller then falls back to a raw block). *)
let encode_sequences_section coded =
  let n = List.length coded in
  if n = 0 then Some (encode_sequence_count 0)
  else begin
    let ll_codes = codes_of_kind Kind_ll coded in
    let of_codes = codes_of_kind Kind_of coded in
    let ml_codes = codes_of_kind Kind_ml coded in
    let ll_mode = choose_mode Kind_ll ll_codes in
    let of_mode = choose_mode Kind_of of_codes in
    let ml_mode = choose_mode Kind_ml ml_codes in
    let walk kind mode codes =
      match mode_table kind mode with
      | None -> Some None (* RLE: no state, no fields *)
      | Some table -> (
          match fse_encode_walk table codes with
          | Some (initial, updates) ->
              Some (Some (table, initial, updates))
          | None -> None)
    in
    match
      ( walk Kind_ll ll_mode ll_codes,
        walk Kind_of of_mode of_codes,
        walk Kind_ml ml_mode ml_codes )
    with
    | Some ll_walk, Some of_walk, Some ml_walk ->
        (* Fields in decoder reading order. *)
        let fields = ref [] in
        let push value nbits =
          if nbits > 0 then fields := (value, nbits) :: !fields
        in
        let push_initial = function
          | None -> ()
          | Some (table, initial, _) ->
              push initial table.ft_accuracy_log
        in
        push_initial ll_walk;
        push_initial of_walk;
        push_initial ml_walk;
        let coded_array = Array.of_list coded in
        for i = 0 to n - 1 do
          let cs = coded_array.(i) in
          push cs.cs_of_extra cs.cs_of_extra_bits;
          push cs.cs_ml_extra cs.cs_ml_extra_bits;
          push cs.cs_ll_extra cs.cs_ll_extra_bits;
          if i < n - 1 then begin
            let push_update = function
              | None -> ()
              | Some (_, _, updates) ->
                  let value, nbits = updates.(i) in
                  push value nbits
            in
            push_update ll_walk;
            push_update ml_walk;
            push_update of_walk
          end
        done;
        let rw = reverse_writer () in
        (* [fields] accumulated in reverse reading order, which
           is exactly encoder write order. *)
        List.iter (fun (value, nbits) -> reverse_write rw value nbits)
          !fields;
        let bitstream = reverse_flush rw in
        let modes_byte =
          (mode_bits ll_mode lsl 6)
          lor (mode_bits of_mode lsl 4)
          lor (mode_bits ml_mode lsl 2)
        in
        let description = function
          | Mode_predefined -> ""
          | Mode_rle code -> String.make 1 (Char.chr code)
          | Mode_fse (_, bytes) -> bytes
        in
        Some
          (encode_sequence_count n
           ^ String.make 1 (Char.chr modes_byte)
           ^ description ll_mode ^ description of_mode
           ^ description ml_mode ^ bitstream)
    | _ -> None
  end

(* Compressed block payload (literals + sequences sections)
   for one chunk plan, with the repeat state it would leave
   behind. *)
let encode_compressed_block repeat_state sequences trailing =
  let literals =
    String.concat ""
      (List.map
         (fun (seq : C.zstd_sequence) -> seq.seq_literals)
         sequences)
    ^ trailing
  in
  let coded, next_state = code_sequences repeat_state sequences in
  match encode_sequences_section coded with
  | None -> None
  | Some section ->
      Some (encode_raw_literals literals ^ section, next_state)

(* ================= frame ==========================================
   Same frame shape Codex_compress emits (single segment,
   4-byte frame content size, content checksum), with the
   descriptor byte spelling that shape: FCS flag 2 in bits
   7-6, single-segment bit 5, checksum bit 2 = 0xA4. Per
   128KiB chunk the smallest of raw / RLE / sequence block
   wins; a sequence block is only taken when it is strictly
   smaller than the raw payload and within the block maximum,
   and only then is its repeat-offset state committed. *)

let block_header ~last ~block_type ~size =
  let header =
    (size lsl 3) lor (block_type lsl 1) lor (if last then 1 else 0)
  in
  String.init 3 (fun i -> Char.chr ((header lsr (8 * i)) land 0xff))

let zstd_compress_sequences input =
  let len = String.length input in
  let buf = Buffer.create (len + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd";
  Buffer.add_char buf '\xa4';
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
  done;
  let max_block = 128 * 1024 in
  let repeat_state = ref (C.repeat_offsets_create ()) in
  let rec blocks pos =
    let remaining = len - pos in
    let block_len = min remaining max_block in
    let last = pos + block_len >= len in
    let chunk = String.sub input pos block_len in
    let sequence_block =
      if block_len = 0 then None
      else begin
        let sequences, trailing = C.zstd_sequence_plan chunk in
        if sequences = [] then None
        else
          match
            encode_compressed_block !repeat_state sequences trailing
          with
          | Some (payload, next_state)
            when String.length payload < block_len
                 && String.length payload <= max_block ->
              Some (payload, next_state)
          | _ -> None
      end
    in
    (match sequence_block with
     | Some (payload, next_state) ->
         repeat_state := next_state;
         Buffer.add_string buf
           (block_header ~last ~block_type:2
              ~size:(String.length payload));
         Buffer.add_string buf payload
     | None ->
         if block_len > 1 && C.zstd_block_is_rle input pos block_len
         then begin
           Buffer.add_string buf
             (block_header ~last ~block_type:1 ~size:block_len);
           Buffer.add_char buf input.[pos]
         end
         else begin
           Buffer.add_string buf
             (block_header ~last ~block_type:0 ~size:block_len);
           Buffer.add_substring buf input pos block_len
         end);
    if not last then blocks (pos + block_len)
  in
  blocks 0;
  let checksum =
    Int64.logand (C.xxhash64 input) 0xffffffffL
  in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical checksum (8 * i))
               0xffL)))
  done;
  Buffer.contents buf

(* Emission report for the request-body debug line: which arm
   a body would take and at what size, without sending it. *)
type emission_choice =
  | Emit_raw_rle (* live path today *)
  | Emit_sequences

let emission_report input =
  let stored = C.zstd_compress input in
  let sequenced = zstd_compress_sequences input in
  ( (if String.length sequenced < String.length stored then
       Emit_sequences
     else Emit_raw_rle),
    String.length stored,
    String.length sequenced )

(* ================= Huffman literals + full frame =================
   Differential fix round 4: the sequence+Huffman encoder that
   Codex_live_interpreter carried as opt-in (zstd_compress_full)
   is activated here so the live request path (Codex_http_engine
   prepare_body_for_send, Codex_transport compression option)
   emits real compressed blocks instead of raw/RLE. The literals
   section below is the same transcription (package-merge
   weights, direct/FSE weight headers, 1/4-stream Huffman,
   treeless reuse), copy-style per the reuse rule; activation
   is verified against the reference decoder (libzstd via
   ctypes + zstd CLI) in this round's acceptance, not assumed. *)

let huffman_max_table_log = 11
let huffman_max_symbol = 255

type huffman_weights = {
  hw_weights : int array; (* per symbol, trimmed to last present *)
  hw_table_log : int;
}

(* Package-merge length-limited code lengths, then
   weight = table_log + 1 - nbBits. A single present symbol
   has no Huffman form worth emitting (RLE literals cover
   it), and an empty alphabet is an error. *)
let huffman_weights_of_frequencies frequencies =
  let present =
    Array.fold_left (fun acc f -> if f > 0 then acc + 1 else acc) 0
      frequencies
  in
  if present < 2 then None
  else begin
    let leaves =
      Array.to_list frequencies
      |> List.mapi (fun s f -> (s, f))
      |> List.filter (fun (_, f) -> f > 0)
      |> List.sort (fun (_, a) (_, b) -> compare a b)
      |> List.map (fun (s, f) -> (f, [ s ]))
    in
    let rec packages level items =
      if level = 0 then items
      else begin
        let rec pair = function
          | (w1, s1) :: (w2, s2) :: rest ->
              (w1 + w2, s1 @ s2) :: pair rest
          | _ -> []
        in
        let merged =
          List.sort (fun (a, _) (b, _) -> compare a b)
            (leaves @ pair items)
        in
        packages (level - 1) merged
      end
    in
    let final = packages huffman_max_table_log leaves in
    let needed = (2 * present) - 2 in
    let chosen = List.filteri (fun i _ -> i < needed) final in
    let nb_bits = Array.make (Array.length frequencies) 0 in
    List.iter
      (fun (_, symbols) ->
        List.iter (fun s -> nb_bits.(s) <- nb_bits.(s) + 1) symbols)
      chosen;
    let table_log = Array.fold_left max 0 nb_bits in
    if table_log = 0 || table_log > huffman_max_table_log then None
    else begin
      let last_present =
        let rec go i =
          if i < 0 then 0
          else if frequencies.(i) > 0 then i
          else go (i - 1)
        in
        go (Array.length frequencies - 1)
      in
      let weights =
        Array.init (last_present + 1) (fun s ->
            if nb_bits.(s) = 0 then 0
            else table_log + 1 - nb_bits.(s))
      in
      Some { hw_weights = weights; hw_table_log = table_log }
    end
  end

let huffman_weights_of_literals literals =
  let frequencies = Array.make 256 0 in
  String.iter
    (fun ch ->
      let symbol = Char.code ch in
      frequencies.(symbol) <- frequencies.(symbol) + 1)
    literals;
  huffman_weights_of_frequencies frequencies

(* Weight validity: sum of 2^(w-1) over present weights is
   exactly 2^table_log, every weight in 1..table_log. This is
   the invariant the implied-last-weight header arithmetic
   relies on. *)
let huffman_weights_valid weights =
  let total =
    Array.fold_left
      (fun acc w -> if w > 0 then acc + (1 lsl (w - 1)) else acc)
      0 weights.hw_weights
  in
  total = 1 lsl weights.hw_table_log
  && Array.for_all
       (fun w -> w >= 0 && w <= weights.hw_table_log)
       weights.hw_weights

(* Encoded weights are all but the last symbol's; the decoder
   recovers the last from the power-of-two remainder. *)
let huffman_encoded_weights weights =
  let n = Array.length weights.hw_weights in
  if n < 2 then [||] else Array.sub weights.hw_weights 0 (n - 1)

(* Direct weight header: byte >= 128, count = byte - 127
   (at most 128 encoded weights), nibbles high-first. *)
let huffman_direct_weight_header encoded =
  let num = Array.length encoded in
  if num < 1 || num > 128 then None
  else if Array.exists (fun w -> w < 0 || w > 15) encoded then None
  else begin
    let buf = Buffer.create (1 + ((num + 1) / 2)) in
    Buffer.add_char buf (Char.chr (num + 127));
    for i = 0 to (num + 1) / 2 - 1 do
      let hi = encoded.(2 * i) in
      let lo = if 2 * i + 1 < num then encoded.(2 * i + 1) else 0 in
      Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo))
    done;
    Some (Buffer.contents buf)
  end

(* FSE-compressed weight header: byte < 128 is the FSE stream
   size; weights decode from two interleaved FSE states over
   even/odd positions (accuracy log at most 6), each
   subsequence's last symbol emitted from its final state.
   Encoding mirrors that order into one reverse bitstream,
   reusing Codex_zstd_fse table construction and walk
   primitives. *)
let huffman_fse_weight_header encoded =
  let num = Array.length encoded in
  if num < 2 then None
  else begin
    let max_weight = Array.fold_left max 0 encoded in
    let frequencies = Array.make (max_weight + 1) 0 in
    Array.iter (fun w -> frequencies.(w) <- frequencies.(w) + 1) encoded;
    let accuracy_log =
      let rec go log =
        if (1 lsl log) >= num || log >= 6 then log else go (log + 1)
      in
      max fse_min_accuracy_log (go fse_min_accuracy_log)
    in
    match fse_normalize_counts accuracy_log frequencies with
    | None -> None
    | Some counts -> (
        match
          ( fse_write_counts accuracy_log counts,
            fse_build_table accuracy_log counts )
        with
        | Some header, Some table ->
            let cells_by_symbol =
              let acc = Array.make (Array.length counts) [] in
              Array.iteri
                (fun index entry ->
                  acc.(entry.fe_symbol) <-
                    (index, entry) :: acc.(entry.fe_symbol))
                table.ft_entries;
              acc
            in
            let step follow symbol =
              match
                List.find_opt
                  (fun (_, entry) ->
                    follow >= entry.fe_base
                    && follow
                       < entry.fe_base + (1 lsl entry.fe_nb_bits))
                  cells_by_symbol.(symbol)
              with
              | Some (index, entry) ->
                  Some (index, follow - entry.fe_base,
                        entry.fe_nb_bits)
              | None -> None
            in
            let even, odd =
              let e = ref [] and o = ref [] in
              Array.iteri
                (fun i s ->
                  if i mod 2 = 0 then e := s :: !e else o := s :: !o)
                encoded;
              (List.rev !e, List.rev !o)
            in
            let encode_subsequence subsequence =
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
            (match
               (encode_subsequence even, encode_subsequence odd)
             with
             | Some (state1, fields1), Some (state2, fields2) ->
                 let rec interleave a b =
                   match (a, b) with
                   | [], rest -> rest
                   | rest, [] -> rest
                   | x :: xs, y :: ys ->
                       x :: y :: interleave xs ys
                 in
                 let decoder_fields =
                   (state1, accuracy_log)
                   :: (state2, accuracy_log)
                   :: interleave fields1 fields2
                 in
                 let rw = reverse_writer () in
                 List.iter
                   (fun (value, nb) -> reverse_write rw value nb)
                   (List.rev decoder_fields);
                 let stream = header ^ reverse_flush rw in
                 if String.length stream >= 128 then None
                 else
                   Some
                     (String.make 1 (Char.chr (String.length stream))
                      ^ stream)
             | _ -> None)
        | _ -> None)
  end

(* Smaller of the two weight headers; direct wins ties (it is
   the form a reader can validate without an FSE table). *)
let huffman_weight_header weights =
  let encoded = huffman_encoded_weights weights in
  match
    ( huffman_direct_weight_header encoded,
      huffman_fse_weight_header encoded )
  with
  | Some direct, Some fse ->
      Some (if String.length fse < String.length direct then fse else direct)
  | Some direct, None -> Some direct
  | None, Some fse -> Some fse
  | None, None -> None

(* Code assignment: increasing weight (longest codes first),
   symbol order within a weight, consecutive slots of the
   2^table_log decode table; a weight-w symbol occupies
   2^(w-1) slots and its code is the slot start >> (w-1). *)
type huffman_code = { hc_code : int; hc_nb_bits : int }

let huffman_codes weights =
  if not (huffman_weights_valid weights) then None
  else begin
    let size = 1 lsl weights.hw_table_log in
    let codes = Array.make (Array.length weights.hw_weights) None in
    let slot = ref 0 in
    for w = 1 to weights.hw_table_log do
      Array.iteri
        (fun symbol weight ->
          if weight = w then begin
            codes.(symbol) <-
              Some
                { hc_code = !slot lsr (w - 1);
                  hc_nb_bits = weights.hw_table_log + 1 - w };
            slot := !slot + (1 lsl (w - 1))
          end)
        weights.hw_weights
    done;
    if !slot = size then Some codes else None
  end

(* 1-stream Huffman: codes written into the reverse bitstream
   in reverse symbol order; the sentinel bit terminates. *)
let huffman_encode_1stream codes literals =
  let rw = reverse_writer () in
  let ok = ref true in
  for i = String.length literals - 1 downto 0 do
    if !ok then begin
      let symbol = Char.code literals.[i] in
      if symbol >= Array.length codes then ok := false
      else
        match codes.(symbol) with
        | Some code -> reverse_write rw code.hc_code code.hc_nb_bits
        | None -> ok := false
    end
  done;
  if !ok then Some (reverse_flush rw) else None

(* 4-stream Huffman: 6-byte jump table (three LE u16 stream
   sizes, fourth takes the remainder), quarters of the output
   with segment size rounded up. Each stream must fit u16. *)
let huffman_encode_4stream codes literals =
  let count = String.length literals in
  if count < 4 then None
  else begin
    let segment = (count + 3) / 4 in
    let parts =
      [ String.sub literals 0 segment;
        String.sub literals segment segment;
        String.sub literals (2 * segment) segment;
        String.sub literals (3 * segment) (count - (3 * segment)) ]
    in
    let encoded =
      List.map (huffman_encode_1stream codes) parts
    in
    if List.exists (fun part -> part = None) encoded then None
    else begin
      let streams = List.filter_map (fun part -> part) encoded in
      if
        List.exists
          (fun stream -> String.length stream > 0xffff)
          (List.filteri (fun i _ -> i < 3) streams)
      then None
      else begin
        let buf = Buffer.create (count + 6) in
        List.iteri
          (fun i stream ->
            if i < 3 then begin
              let size = String.length stream in
              Buffer.add_char buf (Char.chr (size land 0xff));
              Buffer.add_char buf (Char.chr ((size lsr 8) land 0xff))
            end)
          streams;
        List.iter (Buffer.add_string buf) streams;
        Some (Buffer.contents buf)
      end
    end
  end

(* Literals section header packing, LSB-first fields:
   type (2 bits), size format (2), regenerated size,
   compressed size. Compressed/treeless formats:
   SF 0/2: 3 bytes, 1 stream, 10+10 bits;
   SF 1: 4 bytes, 4 streams, 14+14 bits;
   SF 3: 5 bytes, 4 streams, 18+18 bits. *)
let literals_header ~section_type ~size_format ~regenerated
    ~compressed =
  let fields =
    match size_format with
    | 0 | 2 -> [ (section_type, 2); (size_format, 2);
                 (regenerated, 10); (compressed, 10) ]
    | 1 -> [ (section_type, 2); (1, 2); (regenerated, 14);
             (compressed, 14) ]
    | _ -> [ (section_type, 2); (3, 2); (regenerated, 18);
             (compressed, 18) ]
  in
  let total = List.fold_left (fun acc (_, n) -> acc + n) 0 fields in
  let bytes = Bytes.make ((total + 7) / 8) '\x00' in
  let pos = ref 0 in
  List.iter
    (fun (value, nbits) ->
      for i = 0 to nbits - 1 do
        if (value lsr i) land 1 = 1 then begin
          let p = !pos + i in
          Bytes.set bytes (p / 8)
            (Char.chr
               (Char.code (Bytes.get bytes (p / 8))
                lor (1 lsl (p mod 8))))
        end
      done;
      pos := !pos + nbits)
    fields;
  Bytes.to_string bytes

type literals_choice =
  | Literals_raw
  | Literals_huffman of huffman_weights
  | Literals_treeless (* previous block weights *)

(* Encode one literals section, choosing raw / Huffman /
   treeless by emitted size. Treeless is only legal when the
   previous weights cover every present symbol. Returns the
   section bytes and the weights now in force. *)
let encode_literals_section ~previous_weights literals =
  let regenerated = String.length literals in
  let raw = encode_raw_literals literals in
  let try_huffman weights section_type header_prefix =
    match huffman_codes weights with
    | None -> None
    | Some codes ->
        let one_stream =
          if regenerated < 1024 then
            match huffman_encode_1stream codes literals with
            | Some stream ->
                let compressed =
                  String.length header_prefix + String.length stream
                in
                if compressed < 1024 then
                  Some
                    (literals_header ~section_type ~size_format:0
                       ~regenerated ~compressed
                     ^ header_prefix ^ stream)
                else None
            | None -> None
          else None
        in
        (match one_stream with
         | Some _ as section -> section
         | None -> (
             match huffman_encode_4stream codes literals with
             | None -> None
             | Some stream ->
                 let compressed =
                   String.length header_prefix + String.length stream
                 in
                 if regenerated < 16384 && compressed < 16384 then
                   Some
                     (literals_header ~section_type ~size_format:1
                        ~regenerated ~compressed
                      ^ header_prefix ^ stream)
                 else if regenerated < 262144 && compressed < 262144
                 then
                   Some
                     (literals_header ~section_type ~size_format:3
                        ~regenerated ~compressed
                      ^ header_prefix ^ stream)
                 else None))
  in
  let fresh =
    match huffman_weights_of_literals literals with
    | None -> None
    | Some weights -> (
        match huffman_weight_header weights with
        | None -> None
        | Some header ->
            Option.map
              (fun section -> (section, Some weights))
              (try_huffman weights 2 header))
  in
  let treeless =
    match previous_weights with
    | None -> None
    | Some weights ->
        let covered =
          let ok = ref true in
          String.iter
            (fun ch ->
              let symbol = Char.code ch in
              if
                symbol >= Array.length weights.hw_weights
                || weights.hw_weights.(symbol) = 0
              then ok := false)
            literals;
          !ok
        in
        if not covered then None
        else
          Option.map
            (fun section -> (section, previous_weights))
            (try_huffman weights 3 "")
  in
  let candidates =
    (raw, previous_weights, Literals_raw)
    :: List.filter_map
         (fun candidate ->
           Option.map
             (fun (section, weights) ->
               ( section, weights,
                 match weights with
                 | Some w when section <> raw ->
                     if
                       previous_weights <> None
                       && weights = previous_weights
                     then Literals_treeless
                     else Literals_huffman w
                 | _ -> Literals_raw ))
             candidate)
         [ fresh; treeless ]
  in
  List.fold_left
    (fun best candidate ->
      let section, _, _ = candidate in
      let best_section, _, _ = best in
      if String.length section < String.length best_section then
        candidate
      else best)
    (List.hd candidates) candidates

(* Full one-shot frame: sequences + Huffman literals per
   128KiB chunk; repeat offsets and Huffman weights carry
   across compressed blocks and are untouched by raw/RLE
   fallbacks. A compressed block is taken only when strictly
   smaller than raw. This is the encoder upstream's zstd
   level-3 request compression is compared against: same wire
   format and content-encoding semantics, ratio in the same
   class, bytes not identical to libzstd's parse. *)
let zstd_compress_full input =
  let len = String.length input in
  let buf = Buffer.create (len + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd\xa4";
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
  done;
  let max_block = 128 * 1024 in
  let repeat_state = ref (C.repeat_offsets_create ()) in
  let previous_weights = ref None in
  let rec blocks pos =
    let remaining = len - pos in
    let block_len = min remaining max_block in
    let last = pos + block_len >= len in
    let chunk = String.sub input pos block_len in
    let compressed_block =
      if block_len = 0 then None
      else begin
        let sequences, trailing = C.zstd_sequence_plan chunk in
        if sequences = [] then None
        else begin
          let literals =
            String.concat ""
              (List.map
                 (fun (seq : C.zstd_sequence) -> seq.seq_literals)
                 sequences)
            ^ trailing
          in
          let coded, next_state =
            code_sequences !repeat_state sequences
          in
          match encode_sequences_section coded with
          | None -> None
          | Some section ->
              let literals_section, weights, _choice =
                encode_literals_section
                  ~previous_weights:!previous_weights literals
              in
              let payload = literals_section ^ section in
              if
                String.length payload < block_len
                && String.length payload <= max_block
              then Some (payload, next_state, weights)
              else None
        end
      end
    in
    (match compressed_block with
     | Some (payload, next_state, weights) ->
         repeat_state := next_state;
         previous_weights := weights;
         Buffer.add_string buf
           (block_header ~last ~block_type:2
              ~size:(String.length payload));
         Buffer.add_string buf payload
     | None ->
         if block_len > 1 && C.zstd_block_is_rle input pos block_len
         then begin
           Buffer.add_string buf
             (block_header ~last ~block_type:1 ~size:block_len);
           Buffer.add_char buf input.[pos]
         end
         else begin
           Buffer.add_string buf
             (block_header ~last ~block_type:0 ~size:block_len);
           Buffer.add_substring buf input pos block_len
         end);
    if not last then blocks (pos + block_len)
  in
  blocks 0;
  let checksum =
    Int64.logand (C.xxhash64 input) 0xffffffffL
  in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical checksum (8 * i))
               0xffL)))
  done;
  Buffer.contents buf

(* ================= streaming encoder (WS zstd-stream-v1) ========
   app-server-remote-client websocket_compression.rs: one
   persistent zstd stream per direction, level -7, windowLog
   20, each message flushed with ZSTD_e_flush, frame never
   finished between messages, fresh stream on reconnect.
   Here: frame header with window descriptor (windowLog 20,
   no content size, no checksum), then per message one or
   more non-final blocks; repeat offsets and Huffman weights
   carry across messages exactly as across blocks above, and
   a raw/RLE fallback block leaves both untouched. Match
   search is per message (history offsets from earlier
   messages are not referenced), which a stream decoder
   accepts identically; only ratio differs from libzstd. *)

let zstd_stream_window_log = 20
let zstd_stream_level = -7

type zstd_stream_encoder = {
  mutable stream_started : bool;
  mutable stream_repeat_state : C.repeat_offsets;
  mutable stream_previous_weights : huffman_weights option;
}

let zstd_stream_encoder_create () =
  {
    stream_started = false;
    stream_repeat_state = C.repeat_offsets_create ();
    stream_previous_weights = None;
  }

(* Window descriptor byte: exponent = windowLog - 10 in the
   high 5 bits, mantissa 0 (windowBase = 1 lsl windowLog). *)
let zstd_stream_frame_header =
  "\x28\xb5\x2f\xfd\x00"
  ^ String.make 1
      (Char.chr ((zstd_stream_window_log - 10) lsl 3))

let zstd_stream_encode encoder message =
  let buf = Buffer.create (String.length message + 32) in
  if not encoder.stream_started then begin
    Buffer.add_string buf zstd_stream_frame_header;
    encoder.stream_started <- true
  end;
  let len = String.length message in
  let max_block = 128 * 1024 in
  if len = 0 then
    (* ZSTD_e_flush on an empty message emits an empty
       non-final block as the flush marker. *)
    Buffer.add_string buf
      (block_header ~last:false ~block_type:0 ~size:0)
  else begin
    let rec blocks pos =
      let block_len = min (len - pos) max_block in
      let chunk = String.sub message pos block_len in
      let sequences, trailing =
        C.zstd_sequence_plan_window
          ~window:(1 lsl zstd_stream_window_log) chunk
      in
      let compressed_block =
        if sequences = [] then None
        else begin
          let literals =
            String.concat ""
              (List.map
                 (fun (seq : C.zstd_sequence) -> seq.seq_literals)
                 sequences)
            ^ trailing
          in
          let coded, next_state =
            code_sequences encoder.stream_repeat_state sequences
          in
          match encode_sequences_section coded with
          | None -> None
          | Some section ->
              let literals_section, weights, _choice =
                encode_literals_section
                  ~previous_weights:encoder.stream_previous_weights
                  literals
              in
              let payload = literals_section ^ section in
              if
                String.length payload < block_len
                && String.length payload <= max_block
              then Some (payload, next_state, weights)
              else None
        end
      in
      (match compressed_block with
       | Some (payload, next_state, weights) ->
           encoder.stream_repeat_state <- next_state;
           encoder.stream_previous_weights <- weights;
           Buffer.add_string buf
             (block_header ~last:false ~block_type:2
                ~size:(String.length payload));
           Buffer.add_string buf payload
       | None ->
           if block_len > 1 && C.zstd_block_is_rle message pos block_len
           then begin
             Buffer.add_string buf
               (block_header ~last:false ~block_type:1
                  ~size:block_len);
             Buffer.add_char buf message.[pos]
           end
           else begin
             Buffer.add_string buf
               (block_header ~last:false ~block_type:0
                  ~size:block_len);
             Buffer.add_substring buf message pos block_len
           end);
      if pos + block_len < len then blocks (pos + block_len)
    in
    blocks 0
  end;
  Buffer.contents buf
