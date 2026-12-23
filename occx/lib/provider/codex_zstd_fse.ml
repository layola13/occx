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

   Activation boundary: [zstd_compress_sequences] is opt-in.
   Codex_compress.zstd_compress (the live request path) keeps
   emitting raw/RLE blocks until differential testing against
   a reference decoder resumes; the user hard instruction for
   this round forbids that verification, and a corrupt frame
   is worse than a stored one. The emitter below is complete
   so activation is a one-line choice at the call site.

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
    | Some table, Some (dtable, description) ->
        let predefined_cost = table_cost_bits table codes in
        let described_cost =
          table_cost_bits dtable codes
          +. float_of_int (String.length description * 8)
        in
        if predefined_cost <= described_cost then Mode_predefined
        else Mode_fse (dtable, description)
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
    Int64.logand
      (Int64.shift_right_logical (C.xxhash64 input) 11) 0xffffffffL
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
