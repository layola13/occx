(* Split from codex_config_execution_backend.ml (5790 lines) to satisfy the
   <=2000-line source-file rule; code moved verbatim, semantics
   unchanged.  Upstream sources for the whole exec body are noted
   in the codex_config_execution_backend.ml facade header; this part covers:
   the zstd crate encode_all/decode_all surface (RFC 8878
   frame codec: raw/RLE encode, raw/RLE/Huffman/FSE decode,
   xxHash64 content checksum).
   Parts form an include chain in original order, so every name
   stays in scope unqualified exactly as in the single file, and
   the facade re-exports the last part. *)

include Codex_config_route_aware_client_pool

(* ---------- zstd本体 (RFC 8878, zstd crate encode_all/decode_all) ---------- *)

(* Frame codec: encode emits spec-valid frames (raw/RLE blocks,
   single-segment, optional xxHash64 content checksum) -- the
   level-3 encoder choices libzstd makes are a pending golden,
   not claimed byte-identical.  Decode is the full format:
   skippable frames, window descriptor, dictionary-ID check,
   raw/RLE/compressed blocks, literals (raw/RLE/Huffman
   compressed/treeless, 1X1/4X1, direct + FSE weight headers),
   sequences (predefined/RLE/FSE/repeat tables, repeat offsets,
   window history across blocks).  Entropy-layer semantics
   copy-style carried from the protocol track's
   codex_zstd_entropy.ml and provider track's codex_compress.ml
   ML table (read, not linked; config links only unix/str). *)

let zstd_err_corruption = "Data corruption detected"
let zstd_err_src_size = "Src size is incorrect"
let zstd_err_checksum = "Restored data doesn't match checksum"
let zstd_err_dict_mismatch = "Dictionary mismatch"

let highbit n =
  let rec go acc v = if v <= 1 then acc else go (acc + 1) (v lsr 1) in
  if n <= 0 then -1 else go 0 n

let le_int data offset len =
  let acc = ref 0L in
  for i = len - 1 downto 0 do
    acc :=
      Int64.logor (Int64.shift_left !acc 8)
        (Int64.of_int (Char.code data.[offset + i]))
  done;
  !acc

let le_bytes value len =
  String.init len (fun i ->
      Char.chr
        (Int64.to_int
           (Int64.logand (Int64.shift_right_logical value (8 * i)) 0xffL)))

(* xxHash64 (seed 0), the frame content checksum hash. *)
let xxh64 ?(seed = 0L) data =
  let open Int64 in
  let p1 = 0x9E3779B185EBCA87L and p2 = 0xC2B2AE3D27D4EB4FL in
  let p3 = 0x165667B19E3779F9L and p4 = 0x85EBCA77C2B2AE63L in
  let p5 = 0x27D4EB2F165667C5L in
  let rotl x r = logor (shift_left x r) (shift_right_logical x (64 - r)) in
  let round acc input = mul (rotl (add acc (mul input p2)) 31) p1 in
  let merge acc value =
    let acc = logxor acc (round 0L value) in
    add (mul acc p1) p4
  in
  let len = String.length data in
  let read64 offset = le_int data offset 8 in
  let read32 offset = le_int data offset 4 in
  let pos = ref 0 in
  let h =
    if len >= 32 then begin
      let v1 = ref (add seed p1 |> fun x -> add x p2) in
      let v2 = ref (add seed p2) in
      let v3 = ref seed in
      let v4 = ref (sub seed p1) in
      while !pos + 32 <= len do
        v1 := round !v1 (read64 !pos);
        v2 := round !v2 (read64 (!pos + 8));
        v3 := round !v3 (read64 (!pos + 16));
        v4 := round !v4 (read64 (!pos + 24));
        pos := !pos + 32
      done;
      let h =
        add (add (rotl !v1 1) (rotl !v2 7))
          (add (rotl !v3 12) (rotl !v4 18))
      in
      merge (merge (merge (merge h !v1) !v2) !v3) !v4
    end
    else add seed p5
  in
  let h = ref (add h (of_int len)) in
  while !pos + 8 <= len do
    let k = round 0L (read64 !pos) in
    h := add (mul (rotl (logxor !h k) 27) p1) p4;
    pos := !pos + 8
  done;
  if !pos + 4 <= len then begin
    h := add (mul (rotl (logxor !h (mul (read32 !pos) p1)) 23) p2) p3;
    pos := !pos + 4
  end;
  while !pos < len do
    h :=
      mul (rotl (logxor !h (mul (of_int (Char.code data.[!pos])) p5)) 11) p1;
    incr pos
  done;
  let h = logxor !h (shift_right_logical !h 33) in
  let h = mul h p2 in
  let h = logxor h (shift_right_logical h 29) in
  let h = mul h p3 in
  logxor h (shift_right_logical h 32)

let zstd_frame_checksum content =
  Int64.logand (Int64.shift_right_logical (xxh64 content) 11) 0xffffffffL

(* Encoder: single-segment frame, FCS in 4 bytes (flag 2) or
   1 byte for tiny inputs, blocks of at most 128 KiB, RLE block
   when a block is one repeated byte. *)
let zstd_encode ?(checksum = true) content =
  let n = String.length content in
  let buf = Buffer.create (n + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd";
  let fcs_flag, fcs_bytes =
    if n < 256 then (0, le_bytes (Int64.of_int n) 1)
    else (2, le_bytes (Int64.of_int n) 4)
  in
  let descriptor =
    (fcs_flag lsl 6) lor (1 lsl 5) lor (if checksum then 1 lsl 2 else 0)
  in
  Buffer.add_char buf (Char.chr descriptor);
  Buffer.add_string buf fcs_bytes;
  let rec blocks pos =
    let remaining = n - pos in
    let size = min remaining (128 * 1024) in
    let last = pos + size >= n in
    let all_same =
      size > 1
      && (let c = content.[pos] in
          let rec go i = i >= pos + size || (content.[i] = c && go (i + 1)) in
          go (pos + 1))
    in
    if all_same then begin
      let header =
        (if last then 1 else 0) lor (1 lsl 1) lor (size lsl 3)
      in
      Buffer.add_string buf (le_bytes (Int64.of_int header) 3);
      Buffer.add_char buf content.[pos]
    end
    else begin
      let header = (if last then 1 else 0) lor (size lsl 3) in
      Buffer.add_string buf (le_bytes (Int64.of_int header) 3);
      Buffer.add_substring buf content pos size
    end;
    if not last then blocks (pos + size)
  in
  blocks 0;
  if checksum then
    Buffer.add_string buf (le_bytes (zstd_frame_checksum content) 4);
  Buffer.contents buf

(* --- bit readers --- *)

type fwd_reader = { fr_data : string; mutable fr_pos : int }

let fwd_read br nbits =
  if br.fr_pos + nbits > String.length br.fr_data * 8 then
    Error zstd_err_src_size
  else begin
    let value = ref 0 in
    for i = 0 to nbits - 1 do
      let index = br.fr_pos + i in
      let bit = (Char.code br.fr_data.[index / 8] lsr (index mod 8)) land 1 in
      value := !value lor (bit lsl i)
    done;
    br.fr_pos <- br.fr_pos + nbits;
    Ok !value
  end

let fwd_peek br nbits =
  let value = ref 0 in
  for i = 0 to nbits - 1 do
    let index = br.fr_pos + i in
    if index < String.length br.fr_data * 8 then begin
      let bit = (Char.code br.fr_data.[index / 8] lsr (index mod 8)) land 1 in
      value := !value lor (bit lsl i)
    end
  done;
  if br.fr_pos + nbits > String.length br.fr_data * 8 then
    Error zstd_err_src_size
  else Ok !value

type rev_reader = { rr_data : string; mutable rr_remaining : int }

let rev_reader data =
  let len = String.length data in
  if len = 0 then Error zstd_err_src_size
  else
    let last = Char.code data.[len - 1] in
    if last = 0 then Error zstd_err_corruption
    else
      Ok { rr_data = data; rr_remaining = ((len - 1) * 8) + highbit last }

let rev_bit_at rr index =
  (Char.code rr.rr_data.[index / 8] lsr (index mod 8)) land 1

let rev_read rr nbits =
  if nbits = 0 then Ok 0
  else if rr.rr_remaining < nbits then Error zstd_err_src_size
  else begin
    let base = rr.rr_remaining - nbits in
    let value = ref 0 in
    for i = 0 to nbits - 1 do
      value := !value lor (rev_bit_at rr (base + i) lsl i)
    done;
    rr.rr_remaining <- base;
    Ok !value
  end

let rev_peek rr nbits =
  let value = ref 0 in
  for i = 0 to nbits - 1 do
    let index = rr.rr_remaining - nbits + i in
    if index >= 0 then value := !value lor (rev_bit_at rr index lsl i)
  done;
  !value

(* --- FSE --- *)

type fse_table = {
  ft_accuracy_log : int;
  ft_symbols : int array;
  ft_nb_bits : int array;
  ft_base : int array;
  ft_counts : int array;
}

let fse_parse_counts ~max_accuracy_log ~max_symbol data offset =
  let available = String.length data - offset in
  if available < 1 then Error zstd_err_src_size
  else
    let br =
      { fr_data = String.sub data offset available; fr_pos = 0 }
    in
    match fwd_read br 4 with
    | Error e -> Error e
    | Ok stored ->
        let accuracy_log = stored + 5 in
        if accuracy_log > max_accuracy_log then
          Error "Table log is too large"
        else begin
          let table_size = 1 lsl accuracy_log in
          let counts = Array.make (max_symbol + 1) 0 in
          let remaining = ref (table_size + 1) in
          let threshold = ref table_size in
          let nb_bits = ref (accuracy_log + 1) in
          let charnum = ref 0 in
          let previous_zero = ref false in
          let error = ref None in
          while
            !error = None && !remaining > 1 && !charnum <= max_symbol
          do
            if !previous_zero then begin
              let rec flags () =
                match fwd_read br 2 with
                | Error e -> error := Some e
                | Ok flag ->
                    charnum := !charnum + flag;
                    if flag = 3 then flags ()
              in
              flags ();
              previous_zero := false
            end;
            if !error = None then begin
              if !charnum > max_symbol then
                error := Some "Max Symbol Value is too large"
              else begin
                let max_value = (2 * !threshold - 1) - !remaining in
                let read_value () =
                  match fwd_peek br (!nb_bits - 1) with
                  | Error e -> Error e
                  | Ok low ->
                      if low < max_value then fwd_read br (!nb_bits - 1)
                      else
                        match fwd_read br !nb_bits with
                        | Error e -> Error e
                        | Ok v ->
                            Ok (if v >= !threshold then v - max_value else v)
                in
                match read_value () with
                | Error e -> error := Some e
                | Ok stored_value ->
                    let count = stored_value - 1 in
                    remaining := !remaining - abs count;
                    counts.(!charnum) <- count;
                    charnum := !charnum + 1;
                    previous_zero := count = 0;
                    while !remaining < !threshold && !threshold > 1 do
                      threshold := !threshold lsr 1;
                      nb_bits := !nb_bits - 1
                    done
              end
            end
          done;
          match !error with
          | Some e -> Error e
          | None ->
              if !remaining <> 1 then Error zstd_err_corruption
              else
                let max_present = ref 0 in
                Array.iteri
                  (fun s c -> if c <> 0 then max_present := s)
                  counts;
                Ok
                  ( accuracy_log,
                    Array.sub counts 0 (!max_present + 1),
                    (br.fr_pos + 7) / 8 )
        end

let fse_build_table accuracy_log counts =
  let total =
    Array.fold_left (fun acc c -> acc + if c = -1 then 1 else c) 0 counts
  in
  if total <> 1 lsl accuracy_log then Error zstd_err_corruption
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
    if Array.exists (fun s -> s < 0) spread then Error zstd_err_corruption
    else begin
      let symbol_next =
        Array.map (fun c -> if c = -1 then 1 else c) counts
      in
      let nb_bits_arr = Array.make size 0 in
      let base_arr = Array.make size 0 in
      Array.iteri
        (fun index s ->
          let rank = symbol_next.(s) in
          symbol_next.(s) <- rank + 1;
          let nb = accuracy_log - highbit rank in
          nb_bits_arr.(index) <- nb;
          base_arr.(index) <- (rank lsl nb) - size)
        spread;
      Ok
        { ft_accuracy_log = accuracy_log; ft_symbols = spread;
          ft_nb_bits = nb_bits_arr; ft_base = base_arr; ft_counts = counts }
    end
  end

type fse_state = { mutable fs_index : int }

let fse_init table rr =
  match rev_read rr table.ft_accuracy_log with
  | Ok index -> Ok { fs_index = index }
  | Error e -> Error e

let fse_peek table state = table.ft_symbols.(state.fs_index)

let fse_update table state rr =
  match rev_read rr table.ft_nb_bits.(state.fs_index) with
  | Ok bits ->
      state.fs_index <- table.ft_base.(state.fs_index) + bits;
      Ok ()
  | Error e -> Error e

let fse_decode_symbol table state rr =
  let symbol = fse_peek table state in
  match fse_update table state rr with
  | Ok () -> Ok symbol
  | Error e -> Error e

(* --- Huffman --- *)

type huff_table = {
  ht_table_log : int;
  ht_decode : (int * int) array; (* slot -> symbol, nb_bits *)
}

let huff_build weights table_log =
  let size = 1 lsl table_log in
  let decode = Array.make size (-1, 0) in
  let slot = ref 0 in
  let error = ref None in
  for w = 1 to table_log do
    Array.iteri
      (fun symbol weight ->
        if weight = w && !error = None then begin
          let nb_bits = table_log + 1 - w in
          let span = 1 lsl (w - 1) in
          if !slot + span > size then error := Some zstd_err_corruption
          else begin
            for i = 0 to span - 1 do
              decode.(!slot + i) <- (symbol, nb_bits)
            done;
            slot := !slot + span
          end
        end)
      weights
  done;
  match !error with
  | Some e -> Error e
  | None ->
      if !slot <> size then Error zstd_err_corruption
      else Ok { ht_table_log = table_log; ht_decode = decode }

let huff_weights_of_encoded encoded =
  let total =
    Array.fold_left
      (fun acc w -> if w > 0 then acc + (1 lsl (w - 1)) else acc)
      0 encoded
  in
  if total = 0 then Error zstd_err_corruption
  else
    let table_log = highbit total + 1 in
    let rest = (1 lsl table_log) - total in
    if rest <= 0 || rest land (rest - 1) <> 0 then
      Error zstd_err_corruption
    else if table_log > 11 then Error "Table log is too large"
    else
      let last_weight = highbit rest + 1 in
      if Array.exists (fun w -> w > table_log) encoded then
        Error zstd_err_corruption
      else Ok (Array.append encoded [| last_weight |], table_log)

let huff_parse_weights data offset =
  if offset >= String.length data then Error zstd_err_src_size
  else
    let header = Char.code data.[offset] in
    if header >= 128 then begin
      let num_weights = header - 127 in
      let bytes_needed = 1 + ((num_weights + 1) / 2) in
      if offset + bytes_needed > String.length data then
        Error zstd_err_src_size
      else
        let encoded =
          Array.init num_weights (fun i ->
              let byte = Char.code data.[offset + 1 + (i / 2)] in
              if i mod 2 = 0 then byte lsr 4 else byte land 0x0f)
        in
        match huff_weights_of_encoded encoded with
        | Ok (weights, table_log) -> Ok (weights, table_log, bytes_needed)
        | Error e -> Error e
    end
    else if header = 0 || offset + 1 + header > String.length data then
      Error zstd_err_src_size
    else
      match
        fse_parse_counts ~max_accuracy_log:6 ~max_symbol:12 data (offset + 1)
      with
      | Error e -> Error e
      | Ok (accuracy_log, counts, header_bytes) -> (
          match fse_build_table accuracy_log counts with
          | Error e -> Error e
          | Ok table -> (
              let bitstream_start = offset + 1 + header_bytes in
              let bitstream_len = header - header_bytes in
              if bitstream_len < 1 then Error zstd_err_src_size
              else
                match
                  rev_reader (String.sub data bitstream_start bitstream_len)
                with
                | Error e -> Error e
                | Ok rr -> (
                    match fse_init table rr with
                    | Error e -> Error e
                    | Ok state1 -> (
                        match fse_init table rr with
                        | Error e -> Error e
                        | Ok state2 ->
                            let weights = ref [] in
                            let error = ref None in
                            while
                              !error = None && rr.rr_remaining > 0
                              && List.length !weights < 254
                            do
                              (match fse_decode_symbol table state1 rr with
                               | Ok w -> weights := w :: !weights
                               | Error e -> error := Some e);
                              if !error = None && rr.rr_remaining > 0 then
                                match fse_decode_symbol table state2 rr with
                                | Ok w -> weights := w :: !weights
                                | Error e -> error := Some e
                            done;
                            match !error with
                            | Some e -> Error e
                            | None ->
                                weights :=
                                  fse_peek table state1 :: !weights;
                                weights :=
                                  fse_peek table state2 :: !weights;
                                let encoded =
                                  Array.of_list (List.rev !weights)
                                in
                                (match huff_weights_of_encoded encoded with
                                 | Ok (weights, table_log) ->
                                     Ok (weights, table_log, 1 + header)
                                 | Error e -> Error e)))))

let huff_decode_1x1 table data count =
  match rev_reader data with
  | Error e -> Error e
  | Ok rr ->
      let out = Bytes.make count '\x00' in
      let error = ref None in
      let i = ref 0 in
      while !error = None && !i < count do
        if rr.rr_remaining = 0 then error := Some zstd_err_src_size
        else begin
          let peek = rev_peek rr table.ht_table_log in
          let symbol, nb_bits = table.ht_decode.(peek) in
          if symbol < 0 then error := Some zstd_err_corruption
          else
            match rev_read rr nb_bits with
            | Ok _ ->
                Bytes.set out !i (Char.chr symbol);
                incr i
            | Error e -> error := Some e
        end
      done;
      (match !error with
       | Some e -> Error e
       | None ->
           if rr.rr_remaining <> 0 then Error zstd_err_corruption
           else Ok (Bytes.to_string out))

let huff_decode_4x1 table data count =
  if String.length data < 6 then Error zstd_err_src_size
  else
    let sizes =
      [ Int64.to_int (le_int data 0 2); Int64.to_int (le_int data 2 2);
        Int64.to_int (le_int data 4 2) ]
    in
    let fourth = String.length data - 6 - List.fold_left ( + ) 0 sizes in
    if fourth < 0 then Error zstd_err_src_size
    else
      let sizes = sizes @ [ fourth ] in
      let segment = (count + 3) / 4 in
      let counts = [ segment; segment; segment; count - (3 * segment) ] in
      if List.exists (fun c -> c < 0) counts then Error zstd_err_corruption
      else
        let rec go offset sizes counts acc =
          match (sizes, counts) with
          | [], [] -> Ok (String.concat "" (List.rev acc))
          | size :: sizes', cnt :: counts' -> (
              match
                huff_decode_1x1 table (String.sub data offset size) cnt
              with
              | Ok part -> go (offset + size) sizes' counts' (part :: acc)
              | Error e -> Error e)
          | _ -> Error zstd_err_corruption
        in
        go 6 sizes counts []

(* --- literals section --- *)

type literals_result = {
  lr_literals : string;
  lr_table : huff_table option;
  lr_consumed : int;
}

let literals_decode previous_table data offset =
  if offset >= String.length data then Error zstd_err_src_size
  else
    let byte0 = Char.code data.[offset] in
    let block_type = byte0 land 3 in
    let size_format = (byte0 lsr 2) land 3 in
    let byte_at i =
      if offset + i < String.length data then Char.code data.[offset + i]
      else 0
    in
    let header =
      match (block_type, size_format) with
      | (0 | 1), (0 | 2) ->
          let regen = byte0 lsr 3 in
          Ok (regen, (if block_type = 1 then 1 else regen), 1, 1)
      | (0 | 1), 1 ->
          let regen = (byte0 lsr 4) lor (byte_at 1 lsl 4) in
          Ok (regen, (if block_type = 1 then 1 else regen), 2, 1)
      | (0 | 1), _ ->
          let regen =
            (byte0 lsr 4) lor (byte_at 1 lsl 4) lor (byte_at 2 lsl 12)
          in
          Ok (regen, (if block_type = 1 then 1 else regen), 3, 1)
      | _, (0 | 2) ->
          let regen = (byte0 lsr 4) lor ((byte_at 1 land 0x3f) lsl 4) in
          let comp = (byte_at 1 lsr 6) lor (byte_at 2 lsl 2) in
          Ok (regen, comp, 3, 1)
      | _, 1 ->
          let regen =
            (byte0 lsr 4) lor (byte_at 1 lsl 4)
            lor ((byte_at 2 land 0x03) lsl 12)
          in
          let comp = (byte_at 2 lsr 2) lor (byte_at 3 lsl 6) in
          Ok (regen, comp, 4, 4)
      | _, _ ->
          let regen =
            (byte0 lsr 4) lor (byte_at 1 lsl 4)
            lor ((byte_at 2 land 0x3f) lsl 12)
          in
          let comp =
            (byte_at 2 lsr 6) lor (byte_at 3 lsl 2) lor (byte_at 4 lsl 10)
          in
          Ok (regen, comp, 5, 4)
    in
    match header with
    | Error e -> Error e
    | Ok (regen, comp, header_bytes, streams) ->
        let payload_start = offset + header_bytes in
        if payload_start + comp > String.length data then
          Error zstd_err_src_size
        else
          let payload = String.sub data payload_start comp in
          let consumed = header_bytes + comp in
          (match block_type with
           | 0 -> Ok { lr_literals = payload; lr_table = previous_table;
                       lr_consumed = consumed }
           | 1 ->
               if comp <> 1 then Error zstd_err_corruption
               else
                 Ok
                   { lr_literals = String.make regen payload.[0];
                     lr_table = previous_table; lr_consumed = consumed }
           | 2 -> (
               match huff_parse_weights payload 0 with
               | Error e -> Error e
               | Ok (weights, table_log, weights_bytes) -> (
                   match huff_build weights table_log with
                   | Error e -> Error e
                   | Ok table ->
                       let stream =
                         String.sub payload weights_bytes
                           (String.length payload - weights_bytes)
                       in
                       let decoded =
                         if streams = 4 then
                           huff_decode_4x1 table stream regen
                         else huff_decode_1x1 table stream regen
                       in
                       (match decoded with
                        | Ok literals ->
                            Ok
                              { lr_literals = literals;
                                lr_table = Some table;
                                lr_consumed = consumed }
                        | Error e -> Error e)))
           | _ -> (
               match previous_table with
               | None -> Error zstd_err_corruption
               | Some table ->
                   let decoded =
                     if streams = 4 then huff_decode_4x1 table payload regen
                     else huff_decode_1x1 table payload regen
                   in
                   (match decoded with
                    | Ok literals ->
                        Ok
                          { lr_literals = literals;
                            lr_table = previous_table;
                            lr_consumed = consumed }
                    | Error e -> Error e)))

(* --- sequences section --- *)

let ll_bases =
  [| 0; 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 18; 20; 22;
     24; 28; 32; 40; 48; 64; 128; 256; 512; 1024; 2048; 4096; 8192; 16384;
     32768; 65536 |]

let ll_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 3;
     3; 4; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16 |]

let ml_bases =
  [| 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 17; 18; 19; 20; 21;
     22; 23; 24; 25; 26; 27; 28; 29; 30; 31; 32; 33; 34; 35; 37; 39; 41;
     43; 47; 51; 59; 67; 83; 99; 131; 259; 515; 1027; 2051; 4099; 8195;
     16387; 32771; 65539; 131075; 262147; 524291 |]

let ml_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0;
     0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 3; 3; 4; 4; 5; 7; 8; 9;
     10; 11; 12; 13; 14; 15; 16; 17; 18 |]

let ll_predefined_counts =
  [| 4; 3; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 1; 1; 1; 2; 2; 2; 2; 2; 2; 2;
     2; 2; 3; 2; 1; 1; 1; 1; 1; -1; -1; -1; -1 |]

let ml_predefined_counts =
  [| 1; 4; 3; 2; 2; 2; 2; 2; 2; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
     1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
     -1; -1; -1; -1; -1; -1; -1 |]

let of_predefined_counts = [| 1; 1; 1; 1; 1; 1; 6; 4; 4; 4; 4; 4 |]

type seq_table = Seq_fse of fse_table | Seq_rle of int

type seq_tables = {
  st_ll : seq_table;
  st_of : seq_table;
  st_ml : seq_table;
}

type repeat_offsets = {
  mutable rep1 : int;
  mutable rep2 : int;
  mutable rep3 : int;
}

let resolve_offset reps ~literal_length value =
  if value < 1 then Error zstd_err_corruption
  else if value > 3 then begin
    let offset = value - 3 in
    reps.rep3 <- reps.rep2;
    reps.rep2 <- reps.rep1;
    reps.rep1 <- offset;
    Ok offset
  end
  else if literal_length = 0 then
    let offset =
      match value with 1 -> reps.rep2 | 2 -> reps.rep3 | _ -> reps.rep1 - 1
    in
    if offset < 1 then Error zstd_err_corruption
    else begin
      reps.rep3 <- reps.rep2;
      reps.rep2 <- reps.rep1;
      reps.rep1 <- offset;
      Ok offset
    end
  else
    let offset =
      match value with 1 -> reps.rep1 | 2 -> reps.rep2 | _ -> reps.rep3
    in
    if value > 1 then begin
      if value = 3 then reps.rep3 <- reps.rep2;
      reps.rep2 <- reps.rep1;
      reps.rep1 <- offset
    end;
    Ok offset

(* Decode one compressed block's sequences against [history]
   (window bytes before this block) and [literals]; returns the
   block output and the tables to carry forward. *)
let sequences_decode previous data offset block_end literals history reps =
  if offset >= block_end then Error zstd_err_src_size
  else
    let byte0 = Char.code data.[offset] in
    let count, count_bytes =
      if byte0 = 0 then (0, 1)
      else if byte0 < 128 then (byte0, 1)
      else if byte0 < 255 then
        if offset + 2 > block_end then (-1, 2)
        else (((byte0 - 0x80) lsl 8) + Char.code data.[offset + 1], 2)
      else if offset + 3 > block_end then (-1, 3)
      else
        ( Char.code data.[offset + 1]
          + (Char.code data.[offset + 2] lsl 8) + 0x7f00,
          3 )
    in
    if count < 0 then Error zstd_err_src_size
    else if count = 0 then Ok (literals, previous)
    else if offset + count_bytes >= block_end then Error zstd_err_src_size
    else
      let modes = Char.code data.[offset + count_bytes] in
      if modes land 3 <> 0 then Error zstd_err_corruption
      else
        let ll_mode = modes lsr 6 in
        let of_mode = (modes lsr 4) land 3 in
        let ml_mode = (modes lsr 2) land 3 in
        let pos = ref (offset + count_bytes + 1) in
        let resolve mode previous_table predefined max_log max_symbol =
          match mode with
          | 1 ->
              if !pos >= block_end then Error zstd_err_src_size
              else begin
                let code = Char.code data.[!pos] in
                incr pos;
                if code > max_symbol then Error zstd_err_corruption
                else Ok (Seq_rle code)
              end
          | 2 -> (
              match
                fse_parse_counts ~max_accuracy_log:max_log
                  ~max_symbol data !pos
              with
              | Error e -> Error e
              | Ok (accuracy_log, counts, header_bytes) ->
                  pos := !pos + header_bytes;
                  (match fse_build_table accuracy_log counts with
                   | Ok table -> Ok (Seq_fse table)
                   | Error e -> Error e))
          | 3 -> (
              match previous_table with
              | Some table -> Ok table
              | None -> Error zstd_err_corruption)
          | _ -> (
              match predefined () with
              | Ok table -> Ok (Seq_fse table)
              | Error e -> Error e)
        in
        let prev_ll = Option.map (fun t -> t.st_ll) previous in
        let prev_of = Option.map (fun t -> t.st_of) previous in
        let prev_ml = Option.map (fun t -> t.st_ml) previous in
        (match
           resolve ll_mode prev_ll
             (fun () -> fse_build_table 6 ll_predefined_counts) 9 35
         with
         | Error e -> Error e
         | Ok st_ll -> (
             match
               resolve of_mode prev_of
                 (fun () -> fse_build_table 5 of_predefined_counts) 8 31
             with
             | Error e -> Error e
             | Ok st_of -> (
                 match
                   resolve ml_mode prev_ml
                     (fun () -> fse_build_table 6 ml_predefined_counts) 9 52
                 with
                 | Error e -> Error e
                 | Ok st_ml ->
                     let tables = { st_ll; st_of; st_ml } in
                     let bitstream =
                       String.sub data !pos (block_end - !pos)
                     in
                     (match rev_reader bitstream with
                      | Error e -> Error e
                      | Ok rr ->
                          let init table =
                            match table with
                            | Seq_rle _ -> Ok None
                            | Seq_fse t -> (
                                match fse_init t rr with
                                | Ok state -> Ok (Some state)
                                | Error e -> Error e)
                          in
                          (* initial states: LL, OF, ML order *)
                          (match init st_ll with
                           | Error e -> Error e
                           | Ok ll_state -> (
                               match init st_of with
                               | Error e -> Error e
                               | Ok of_state -> (
                                   match init st_ml with
                                   | Error e -> Error e
                                   | Ok ml_state ->
                                       let peek table state =
                                         match (table, state) with
                                         | Seq_rle code, _ -> code
                                         | Seq_fse t, Some s -> fse_peek t s
                                         | Seq_fse _, None -> -1
                                       in
                                       let update table state =
                                         match (table, state) with
                                         | Seq_rle _, _ -> Ok ()
                                         | Seq_fse t, Some s ->
                                             fse_update t s rr
                                         | Seq_fse _, None ->
                                             Error zstd_err_corruption
                                       in
                                       let out = Buffer.create 4096 in
                                       Buffer.add_string out history;
                                       let history_len =
                                         String.length history
                                       in
                                       let literal_pos = ref 0 in
                                       let error = ref None in
                                       for seq_index = 1 to count do
                                         if !error = None then begin
                                           (* extra bits order:
                                              OF, ML, LL *)
                                           let of_code =
                                             peek st_of of_state
                                           in
                                           let ml_code =
                                             peek st_ml ml_state
                                           in
                                           let ll_code =
                                             peek st_ll ll_state
                                           in
                                           if
                                             of_code < 0 || of_code > 31
                                             || ml_code < 0 || ml_code > 52
                                             || ll_code < 0 || ll_code > 35
                                           then
                                             error :=
                                               Some zstd_err_corruption
                                           else
                                             match rev_read rr of_code with
                                             | Error e -> error := Some e
                                             | Ok of_extra -> (
                                                 match
                                                   rev_read rr
                                                     ml_extra.(ml_code)
                                                 with
                                                 | Error e ->
                                                     error := Some e
                                                 | Ok ml_extra_v -> (
                                                     match
                                                       rev_read rr
                                                         ll_extra.(ll_code)
                                                     with
                                                     | Error e ->
                                                         error := Some e
                                                     | Ok ll_extra_v ->
                                                         let lit_len =
                                                           ll_bases.(ll_code)
                                                           + ll_extra_v
                                                         in
                                                         let match_len =
                                                           ml_bases.(ml_code)
                                                           + ml_extra_v
                                                         in
                                                         let offset_value =
                                                           (1 lsl of_code)
                                                           + of_extra
                                                         in
                                                         if
                                                           !literal_pos
                                                           + lit_len
                                                           > String.length
                                                               literals
                                                         then
                                                           error :=
                                                             Some
                                                               zstd_err_corruption
                                                         else begin
                                                           Buffer.add_substring
                                                             out literals
                                                             !literal_pos
                                                             lit_len;
                                                           literal_pos :=
                                                             !literal_pos
                                                             + lit_len;
                                                           (match
                                                              resolve_offset
                                                                reps
                                                                ~literal_length:
                                                                  lit_len
                                                                offset_value
                                                            with
                                                            | Error e ->
                                                                error :=
                                                                  Some e
                                                            | Ok offset ->
                                                                if
                                                                  offset
                                                                  > Buffer.length
                                                                      out
                                                                then
                                                                  error :=
                                                                    Some
                                                                      zstd_err_corruption
                                                                else
                                                                  for
                                                                    _ =
                                                                      1
                                                                    to
                                                                    match_len
                                                                  do
                                                                    let index =
                                                                      Buffer.length
                                                                        out
                                                                      - offset
                                                                    in
                                                                    Buffer.add_char
                                                                      out
                                                                      (Buffer.nth
                                                                         out
                                                                         index)
                                                                  done);
                                                           if
                                                             seq_index < count
                                                             && !error = None
                                                           then begin
                                                             (* state updates:
                                                                LL, ML, OF *)
                                                             (match
                                                                update st_ll
                                                                  ll_state
                                                              with
                                                              | Error e ->
                                                                  error :=
                                                                    Some e
                                                              | Ok () -> ());
                                                             (match
                                                                update st_ml
                                                                  ml_state
                                                              with
                                                              | Error e ->
                                                                  error :=
                                                                    Some e
                                                              | Ok () -> ());
                                                             (match
                                                                update st_of
                                                                  of_state
                                                              with
                                                              | Error e ->
                                                                  error :=
                                                                    Some e
                                                              | Ok () -> ())
                                                           end
                                                         end))
                                         end
                                       done;
                                       (match !error with
                                        | Some e -> Error e
                                        | None ->
                                            let remaining =
                                              String.length literals
                                              - !literal_pos
                                            in
                                            Buffer.add_substring out literals
                                              !literal_pos remaining;
                                            let whole = Buffer.contents out in
                                            Ok
                                              ( String.sub whole history_len
                                                  (String.length whole
                                                   - history_len),
                                                Some tables )))))))))

(* --- frame decode --- *)

type zstd_frame_info = {
  zf_window_size : int;
  zf_content_size : int64 option;
  zf_dictionary_id : int64;
  zf_checksum : bool;
  zf_single_segment : bool;
}

let zstd_window_size_of_descriptor byte =
  let exponent = byte lsr 3 in
  let mantissa = byte land 7 in
  let window_log = 10 + exponent in
  let window_base = 1 lsl window_log in
  window_base + ((window_base / 8) * mantissa)

let zstd_decode_frame ?(expected_dictionary_id = 0L) data offset =
  let n = String.length data in
  if offset + 4 > n then Error zstd_err_src_size
  else
    let magic = le_int data offset 4 in
    if magic >= 0x184D2A50L && magic <= 0x184D2A5FL then begin
      (* skippable frame *)
      if offset + 8 > n then Error zstd_err_src_size
      else
        let size = Int64.to_int (le_int data (offset + 4) 4) in
        if offset + 8 + size > n then Error zstd_err_src_size
        else Ok ("", offset + 8 + size, None)
    end
    else if magic <> 0xFD2FB528L then Error zstd_err_corruption
    else if offset + 5 > n then Error zstd_err_src_size
    else
      let descriptor = Char.code data.[offset + 4] in
      if descriptor land 0x08 <> 0 then Error "Unknown frame descriptor"
      else
        let fcs_flag = descriptor lsr 6 in
        let single_segment = descriptor land 0x20 <> 0 in
        let checksum = descriptor land 0x04 <> 0 in
        let dict_id_flag = descriptor land 0x03 in
        let pos = ref (offset + 5) in
        let window_size =
          if single_segment then 0
          else begin
            let w = zstd_window_size_of_descriptor (Char.code data.[!pos]) in
            incr pos;
            w
          end
        in
        let dict_id_size =
          match dict_id_flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4
        in
        let dictionary_id =
          if dict_id_size = 0 then 0L
          else begin
            let id = le_int data !pos dict_id_size in
            pos := !pos + dict_id_size;
            id
          end
        in
        if dictionary_id <> 0L && dictionary_id <> expected_dictionary_id
        then Error zstd_err_dict_mismatch
        else
          let fcs_size =
            match fcs_flag with
            | 0 -> if single_segment then 1 else 0
            | 1 -> 2
            | 2 -> 4
            | _ -> 8
          in
          let content_size =
            if fcs_size = 0 then None
            else begin
              let raw = le_int data !pos fcs_size in
              pos := !pos + fcs_size;
              Some (if fcs_flag = 1 then Int64.add raw 256L else raw)
            end
          in
          let window_size =
            if single_segment then
              match content_size with
              | Some size -> Int64.to_int size
              | None -> 0
            else window_size
          in
          let info =
            { zf_window_size = window_size; zf_content_size = content_size;
              zf_dictionary_id = dictionary_id; zf_checksum = checksum;
              zf_single_segment = single_segment }
          in
          let out = Buffer.create 4096 in
          let reps = { rep1 = 1; rep2 = 4; rep3 = 8 } in
          let huff_table = ref None in
          let seq_tables = ref None in
          let error = ref None in
          let last = ref false in
          while !error = None && not !last do
            if !pos + 3 > n then error := Some zstd_err_src_size
            else begin
              let header = Int64.to_int (le_int data !pos 3) in
              pos := !pos + 3;
              last := header land 1 = 1;
              let block_type = (header lsr 1) land 3 in
              let block_size = header lsr 3 in
              match block_type with
              | 0 ->
                  if !pos + block_size > n then
                    error := Some zstd_err_src_size
                  else begin
                    Buffer.add_substring out data !pos block_size;
                    pos := !pos + block_size
                  end
              | 1 ->
                  if !pos + 1 > n then error := Some zstd_err_src_size
                  else begin
                    Buffer.add_string out
                      (String.make block_size data.[!pos]);
                    pos := !pos + 1
                  end
              | 2 ->
                  if !pos + block_size > n then
                    error := Some zstd_err_src_size
                  else begin
                    let block_end = !pos + block_size in
                    (match literals_decode !huff_table data !pos with
                     | Error e -> error := Some e
                     | Ok literals ->
                         huff_table := literals.lr_table;
                         let history =
                           let whole = Buffer.contents out in
                           let keep =
                             min (String.length whole)
                               (max window_size (128 * 1024))
                           in
                           String.sub whole (String.length whole - keep) keep
                         in
                         (match
                            sequences_decode !seq_tables data
                              (!pos + literals.lr_consumed) block_end
                              literals.lr_literals history reps
                          with
                          | Error e -> error := Some e
                          | Ok (block_out, tables) ->
                              seq_tables := tables;
                              Buffer.add_string out block_out));
                    pos := block_end
                  end
              | _ -> error := Some zstd_err_corruption
            end
          done;
          (match !error with
           | Some e -> Error e
           | None ->
               let content = Buffer.contents out in
               let size_ok =
                 match content_size with
                 | None -> true
                 | Some size -> size = Int64.of_int (String.length content)
               in
               if not size_ok then Error zstd_err_corruption
               else if checksum then
                 if !pos + 4 > n then Error zstd_err_src_size
                 else
                   let stored = le_int data !pos 4 in
                   if stored <> zstd_frame_checksum content then
                     Error zstd_err_checksum
                   else Ok (content, !pos + 4, Some info)
               else Ok (content, !pos, Some info))

(* decode_all: concatenated frames, skippable frames dropped. *)
let zstd_decode_all ?expected_dictionary_id data =
  let rec go offset acc =
    if offset >= String.length data then
      Ok (String.concat "" (List.rev acc))
    else
      match zstd_decode_frame ?expected_dictionary_id data offset with
      | Error e -> Error e
      | Ok (content, next, _) -> go next (content :: acc)
  in
  if data = "" then Error zstd_err_src_size else go 0 []

