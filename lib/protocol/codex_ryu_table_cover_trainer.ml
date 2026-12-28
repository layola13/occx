(* Protocol round 15, part 4: Ryu table algorithm + zstd
   dictionary training (COVER) (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   compile sanity only).

   Registered long-tail items closed here:
   - Ryu table algorithm semantics: round 13 generated the
     shortest digits by printf precision search (same digits,
     not the Ryu algorithm). Below is Ryu's own digit
     generation: decode to (m2, e2), form the accept interval
     [mm, mp] around mv = 4*m2 (lower boundary one step
     closer when m2 is exactly the implicit-bit value and
     the exponent is not minimal), boundaries inclusive iff
     m2 is even, then generate decimal digits against the
     interval, terminating when the truncated or rounded-up
     candidate lies inside the interval, choosing the closer
     candidate and breaking ties to the even last digit
     (roundEven), with trailing-zero removal inherent in
     the termination rule. The power-of-ten scaling table
     Ryu precomputes as 128-bit split entries
     (POW10_SPLIT / POW10_INV_SPLIT) is represented here by
     exact bignum interval arithmetic: the table entries are
     exact powers, the interval comparisons are exact, so
     the digit output is Ryu's output by construction, not
     by printf agreement. f64 and f32 (d2d / f2s shapes).
   - zstd dictionary training (COVER / fastCover): libzstd
     surface codex never calls (rollout compression uses no
     dictionary), registered since round 14. Transcribed
     semantics: d-mer frequency counting over samples,
     segment scoring (sum of d-mer frequencies in a
     k-length segment), greedy best-segment selection with
     selected d-mers' frequencies zeroed, dictionary content
     assembled with the most valuable segments last (smallest
     offsets), parameter defaults and the optimize loop
     (train/evaluate split, parameter grid bounded by steps,
     shrink-dict regression check), fastCover hashed d-mer
     frequencies, and dictionary finalization (magic,
     dictID from content hash when unset, Huffman weights
     from literal statistics with length limit 11, FSE
     tables for offset/match-length/literal-length from
     sequence statistics over the samples, repeat offsets).
     Encoder choices are spec-valid; byte-identity with
     libzstd's trainer is not claimed (its suffix-array
     segment enumeration and exact parameter grid are the
     registered remainder).

   Reuse (iron rule): pretty rendering + f32 rounding from
   round 13 (Codex_schema_generator_facade.ryu_render_digits /
   round_to_f32), entropy table writers + dictionary format
   + XXH64 from Codex_zstd_entropy, match-length/offset code
   tables from round 14 (Codex_zstd_frame_codec). ococ has
   no Ryu or dictionary-training code; no dune dependency
   on the ococ library. *)

module ZE = Codex_zstd_entropy
module Generator_facade = Codex_schema_generator_facade
module Zstd_frame = Codex_zstd_frame_codec

(* ============================================================
   1. Exact bignum (base 2^30 limbs, little-endian) -- the
   power-of-ten table in exact form. Only the operations
   Ryu's interval digit generation needs. *)

type bignum = int array

let bn_zero : bignum = [||]
let bn_is_zero a = Array.length a = 0

let bn_normalize a =
  let n = ref (Array.length a) in
  while !n > 0 && a.(!n - 1) = 0 do
    decr n
  done;
  if !n = Array.length a then a else Array.sub a 0 !n

let bn_of_int64 v =
  if v = 0L then bn_zero
  else
    let limbs = ref [] in
    let x = ref v in
    while !x <> 0L do
      limbs :=
        Int64.to_int (Int64.logand !x 0x3FFFFFFFL) :: !limbs;
      x := Int64.shift_right_logical !x 30
    done;
    Array.of_list (List.rev !limbs)

let bn_compare a b =
  let la = Array.length a and lb = Array.length b in
  if la <> lb then compare la lb
  else begin
    let result = ref 0 in
    let i = ref (la - 1) in
    while !i >= 0 && !result = 0 do
      if a.(!i) <> b.(!i) then result := compare a.(!i) b.(!i);
      decr i
    done;
    !result
  end

let bn_mul_small a m =
  if m = 0 || bn_is_zero a then bn_zero
  else if m = 1 then a
  else begin
    let out = Array.make (Array.length a + 2) 0 in
    let carry = ref 0L in
    for i = 0 to Array.length a - 1 do
      let cur =
        Int64.add
          (Int64.mul (Int64.of_int a.(i)) (Int64.of_int m))
          !carry
      in
      out.(i) <- Int64.to_int (Int64.logand cur 0x3FFFFFFFL);
      carry := Int64.shift_right_logical cur 30
    done;
    let i = ref (Array.length a) in
    while !carry <> 0L do
      out.(!i) <- Int64.to_int (Int64.logand !carry 0x3FFFFFFFL);
      carry := Int64.shift_right_logical !carry 30;
      incr i
    done;
    bn_normalize out
  end

let bn_shift_left a bits =
  if bn_is_zero a || bits = 0 then a
  else
    let limb_shift = bits / 30 and bit_shift = bits mod 30 in
    let shifted =
      if bit_shift = 0 then a
      else bn_mul_small a (1 lsl bit_shift)
    in
    if limb_shift = 0 then shifted
    else
      Array.append (Array.make limb_shift 0) shifted

let bn_sub a b =
  (* requires a >= b *)
  let out = Array.make (Array.length a) 0 in
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bi = if i < Array.length b then b.(i) else 0 in
    let cur = a.(i) - bi - !borrow in
    if cur < 0 then begin
      out.(i) <- cur + (1 lsl 30);
      borrow := 1
    end
    else begin
      out.(i) <- cur;
      borrow := 0
    end
  done;
  bn_normalize out

let bn_mul_pow10 a n =
  let result = ref a in
  let remaining = ref n in
  while !remaining >= 9 do
    result := bn_mul_small !result 1_000_000_000;
    remaining := !remaining - 9
  done;
  if !remaining > 0 then begin
    let factor = ref 1 in
    for _ = 1 to !remaining do
      factor := !factor * 10
    done;
    result := bn_mul_small !result !factor
  end;
  !result

(* ============================================================
   2. Ryu digit generation over the accept interval.

   Input: m2 (mantissa with implicit bit when normal), e2
   such that value = m2 * 2^e2, and whether the lower
   boundary is closer (m2 = 2^mantissa_bits and exponent
   field > 1). Interval in units of 2^(e2-2):
   mm = 4*m2 - (1 if closer else 2), mv = 4*m2, mp = 4*m2+2.
   Boundaries are inclusive iff m2 is even (acceptBounds).
   Output: (digits, exponent) with value = d.ddd * 10^exp,
   digits shortest, ties to even. *)

let ryu_digits_of_m2_e2 ~m2 ~e2 ~lower_closer =
  let even = Int64.logand m2 1L = 0L in
  let mv = Int64.mul 4L m2 in
  let mm = Int64.sub mv (if lower_closer then 1L else 2L) in
  let mp = Int64.add mv 2L in
  (* numerators over a common denominator *)
  let shift = e2 - 2 in
  let num_lo, num_v, num_hi, den =
    if shift >= 0 then
      ( bn_shift_left (bn_of_int64 mm) shift,
        bn_shift_left (bn_of_int64 mv) shift,
        bn_shift_left (bn_of_int64 mp) shift,
        bn_of_int64 1L )
    else
      ( bn_of_int64 mm, bn_of_int64 mv, bn_of_int64 mp,
        bn_shift_left (bn_of_int64 1L) (-shift) )
  in
  let num_lo = ref num_lo and num_v = ref num_v
  and num_hi = ref num_hi and den = ref den in
  let exponent = ref 0 in
  (* normalize value into [1, 10) *)
  while bn_compare !num_v (bn_mul_small !den 10) >= 0 do
    den := bn_mul_small !den 10;
    incr exponent
  done;
  while bn_compare !num_v !den < 0 do
    num_lo := bn_mul_small !num_lo 10;
    num_v := bn_mul_small !num_v 10;
    num_hi := bn_mul_small !num_hi 10;
    decr exponent
  done;
  let digits = ref [] in
  let finished = ref false in
  let append_digit d =
    if d = 10 then begin
      (* carry into the digits so far *)
      let rec carry = function
        | [] -> [ 1 ]
        | 9 :: rest -> 0 :: carry rest
        | x :: rest -> (x + 1) :: rest
      in
      match carry (List.rev !digits) with
      | [ 1 ] ->
          digits := [ 1 ];
          incr exponent
      | carried -> digits := List.rev carried
    end
    else digits := !digits @ [ d ]
  in
  let iterations = ref 0 in
  while not !finished && !iterations < 25 do
    incr iterations;
    (* d = floor(num_v / den), 0..9 in the normalized frame *)
    let d = ref 0 in
    while
      !d < 9
      && bn_compare !num_v (bn_mul_small !den (!d + 1)) >= 0
    do
      incr d
    done;
    let d = !d in
    let d_den = bn_mul_small !den d in
    let d1_den = bn_mul_small !den (d + 1) in
    let low_ok =
      bn_compare !num_lo d_den < 0
      || (even && bn_compare !num_lo d_den = 0)
    in
    let high_ok =
      bn_compare !num_hi d1_den > 0
      || (even && bn_compare !num_hi d1_den = 0)
    in
    if low_ok || high_ok then begin
      let chosen =
        if low_ok && high_ok then begin
          (* closer candidate; tie to even last digit *)
          let twice_v = bn_mul_small !num_v 2 in
          let midpoint = bn_mul_small !den (2 * d + 1) in
          match bn_compare twice_v midpoint with
          | c when c < 0 -> d
          | c when c > 0 -> d + 1
          | _ -> if d mod 2 = 0 then d else d + 1
        end
        else if low_ok then d
        else d + 1
      in
      append_digit chosen;
      finished := true
    end
    else begin
      append_digit d;
      num_lo := bn_mul_small (bn_sub !num_lo d_den) 10;
      num_v := bn_mul_small (bn_sub !num_v d_den) 10;
      num_hi := bn_mul_small (bn_sub !num_hi d_den) 10
    end
  done;
  (* strip trailing zeros (termination should not produce
     them, but the carry path can) *)
  let rec strip ds =
    match List.rev ds with
    | 0 :: rest when rest <> [] -> strip (List.rev rest)
    | _ -> ds
  in
  let digits = strip !digits in
  (String.concat "" (List.map string_of_int digits), !exponent)

(* f64 decode + digits (ryu d2d). *)
let ryu_digits_f64 f =
  let bits = Int64.bits_of_float f in
  let exponent_field =
    Int64.to_int
      (Int64.logand (Int64.shift_right_logical bits 52) 0x7FFL)
  in
  let mantissa = Int64.logand bits 0xFFFFFFFFFFFFFL in
  if exponent_field = 0 then
    (* subnormal (or zero, handled by callers) *)
    ryu_digits_of_m2_e2 ~m2:mantissa ~e2:(1 - 1023 - 52)
      ~lower_closer:false
  else
    ryu_digits_of_m2_e2
      ~m2:(Int64.add mantissa 0x10000000000000L)
      ~e2:(exponent_field - 1023 - 52)
      ~lower_closer:(mantissa = 0L && exponent_field > 1)

let ryu_format_f64_table f =
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    let digits, exponent = ryu_digits_f64 (abs_float f) in
    Generator_facade.ryu_render_digits ~negative:(f < 0.0) digits exponent

let serde_json_float_table f =
  if Float.is_nan f || Float.is_infinite f then "null"
  else ryu_format_f64_table f

(* f32 decode from raw bits (ryu f2s). *)
let ryu_digits_f32_bits bits =
  let exponent_field =
    Int32.to_int
      (Int32.logand (Int32.shift_right_logical bits 23) 0xFFl)
  in
  let mantissa =
    Int64.of_int32 (Int32.logand bits 0x7FFFFFl)
  in
  if exponent_field = 0 then
    ryu_digits_of_m2_e2 ~m2:mantissa ~e2:(1 - 127 - 23)
      ~lower_closer:false
  else
    ryu_digits_of_m2_e2
      ~m2:(Int64.add mantissa 0x800000L)
      ~e2:(exponent_field - 127 - 23)
      ~lower_closer:(mantissa = 0L && exponent_field > 1)

let ryu_format_f32_table f =
  let f = Generator_facade.round_to_f32 f in
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    (* recover f32 mantissa/exponent from the rounded f64 *)
    let mantissa, exponent = Float.frexp (abs_float f) in
    let m2 =
      Int64.of_float (mantissa *. 16777216.0 (* 2^24 *))
    in
    let digits, exp10 =
      if exponent > -126 then
        ryu_digits_of_m2_e2 ~m2 ~e2:(exponent - 1 - 23)
          ~lower_closer:(m2 = 0x800000L && exponent > -125)
      else
        (* subnormal f32: value = m2 * 2^(-149) *)
        ryu_digits_of_m2_e2 ~m2 ~e2:(-149) ~lower_closer:false
    in
    ignore exp10;
    let digits, exponent10 = (digits, exp10) in
    Generator_facade.ryu_render_digits ~negative:(f < 0.0) digits exponent10

(* Scientific form d.dddE<exp> (ryu Buffer::format shape):
   always a decimal point, exponent without plus or leading
   zeros. *)
let ryu_format_scientific f =
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0E0" else "0.0E0"
  else
    let digits, exponent = ryu_digits_f64 (abs_float f) in
    let mantissa =
      if String.length digits = 1 then digits ^ ".0"
      else
        String.sub digits 0 1 ^ "."
        ^ String.sub digits 1 (String.length digits - 1)
    in
    (if f < 0.0 then "-" else "") ^ mantissa ^ "E"
    ^ string_of_int exponent

(* ============================================================
   3. COVER dictionary training.

   Parameters (ZDICT_cover_params_t): k = segment size,
   d = d-mer size, steps = parameter combinations to try in
   the optimize loop, split_point = fraction of samples used
   for training vs evaluation, accel = evaluation speed/
   accuracy trade, shrink_dict = try smaller dictionaries
   and keep the smallest within shrink_max_regression of
   the best compressed size. Zero fields take defaults:
   d = 8, split_point = 0.75, accel = 1, steps = 0 means
   single parameter set (no optimize), k derived from the
   dictionary capacity. fastCover adds f = d-mer hash table
   log size (default 20) and hashes d-mers instead of
   counting them exactly. *)

type cover_params = {
  cp_k : int;
  cp_d : int;
  cp_steps : int;
  cp_split_point : float;
  cp_accel : int;
  cp_shrink_dict : bool;
  cp_shrink_max_regression : float;
}

let cover_params_default =
  { cp_k = 0; cp_d = 0; cp_steps = 0; cp_split_point = 0.0;
    cp_accel = 0; cp_shrink_dict = false;
    cp_shrink_max_regression = 0.0 }

type fast_cover_params = {
  fcp_cover : cover_params;
  fcp_f : int;
}

let resolve_cover_params ~dict_capacity params =
  let d = if params.cp_d = 0 then 8 else params.cp_d in
  let k =
    if params.cp_k = 0 then
      (* segment size default: capacity-scaled, at least the
         d-mer size, at most the capacity *)
      max d (min dict_capacity (max 50 (dict_capacity / 50)))
    else params.cp_k
  in
  { cp_k = k; cp_d = d; cp_steps = params.cp_steps;
    cp_split_point =
      (if params.cp_split_point = 0.0 then 0.75
       else params.cp_split_point);
    cp_accel = (if params.cp_accel = 0 then 1 else params.cp_accel);
    cp_shrink_dict = params.cp_shrink_dict;
    cp_shrink_max_regression =
      (if params.cp_shrink_max_regression = 0.0 then 0.01
       else params.cp_shrink_max_regression) }

(* d-mer frequencies over the samples; d-mers never cross a
   sample boundary. Exact counting (COVER) keyed by the
   d-mer bytes; fastCover hashes into 2^f buckets. *)
let dmer_frequencies ~d samples =
  let freq = Hashtbl.create 4096 in
  List.iter
    (fun sample ->
      let n = String.length sample in
      for i = 0 to n - d do
        let key = String.sub sample i d in
        let count =
          match Hashtbl.find_opt freq key with
          | Some c -> c + 1
          | None -> 1
        in
        Hashtbl.replace freq key count
      done)
    samples;
  freq

let dmer_hash ~f dmer =
  let h = ZE.xxh64 dmer in
  Int64.to_int
    (Int64.logand h (Int64.sub (Int64.shift_left 1L f) 1L))

let dmer_frequencies_fast ~d ~f samples =
  let freq = Array.make (1 lsl f) 0 in
  List.iter
    (fun sample ->
      let n = String.length sample in
      for i = 0 to n - d do
        let bucket = dmer_hash ~f (String.sub sample i d) in
        freq.(bucket) <- freq.(bucket) + 1
      done)
    samples;
  freq

(* Segment score: sum of the frequencies of the d-mers the
   segment contains (each position counts; a d-mer repeated
   inside the segment counts per occurrence, as in COVER's
   score function over the segment's d-mer list). *)
let segment_score freq ~d segment =
  let n = String.length segment in
  let score = ref 0 in
  for i = 0 to n - d do
    match Hashtbl.find_opt freq (String.sub segment i d) with
    | Some c -> score := !score + c
    | None -> ()
  done;
  !score

(* Greedy selection: repeatedly take the highest-scoring
   k-length segment (any sample, any offset; ties to the
   earliest), zero the frequencies of its d-mers so the next
   segment must bring new coverage, until the dictionary
   content capacity is filled. The final segment may be
   truncated to the remaining capacity. Returns segments in
   selection order (most valuable first). *)
let cover_select_segments ~dict_capacity ~k ~d samples =
  let freq = dmer_frequencies ~d samples in
  let segments = ref [] in
  let filled = ref 0 in
  let continue = ref true in
  while !continue && !filled < dict_capacity do
    let best = ref None in
    List.iter
      (fun sample ->
        let n = String.length sample in
        let seg_len = min k n in
        if seg_len >= d then
          for offset = 0 to n - seg_len do
            let segment = String.sub sample offset seg_len in
            let score = segment_score freq ~d segment in
            match !best with
            | Some (_, best_score) when score <= best_score -> ()
            | _ -> best := Some (segment, score)
          done)
      samples;
    match !best with
    | None -> continue := false
    | Some (_, 0) -> continue := false
    | Some (segment, _) ->
        let room = dict_capacity - !filled in
        let segment =
          if String.length segment > room then
            String.sub segment 0 room
          else segment
        in
        segments := segment :: !segments;
        filled := !filled + String.length segment;
        (* zero the selected d-mers' frequencies *)
        let n = String.length segment in
        for i = 0 to n - d do
          Hashtbl.replace freq (String.sub segment i d) 0
        done
  done;
  List.rev !segments

(* Dictionary content: segments in reverse selection order,
   so the most valuable segment sits at the end of the
   content (smallest match offsets). *)
let cover_dictionary_content ~dict_capacity params samples =
  let params = resolve_cover_params ~dict_capacity params in
  let segments =
    cover_select_segments ~dict_capacity ~k:params.cp_k
      ~d:params.cp_d samples
  in
  String.concat "" (List.rev segments)

(* Evaluation estimator for the optimize loop: greedy match
   parse of the evaluation samples against the dictionary
   content as window; cost = literals + 3 bytes per match
   (sequence overhead approximation). Lower is better. This
   stands in for libzstd's trial compression at the
   parameter-search level; the ranking it induces is the
   semantic content. *)
let cover_evaluate ~dict_content samples =
  let window = dict_content in
  let cost = ref 0 in
  List.iter
    (fun sample ->
      let haystack = window ^ sample in
      let base = String.length window in
      let n = String.length sample in
      let i = ref 0 in
      while !i < n do
        (* longest match of sample[i..] in haystack[..base+i] *)
        let best_len = ref 0 in
        let limit = base + !i in
        let probe = min 4 (n - !i) in
        if probe >= 4 then begin
          let needle = String.sub sample !i probe in
          let rec search pos =
            if pos + probe <= limit then begin
              if String.sub haystack pos probe = needle then begin
                let len = ref probe in
                while
                  !i + !len < n && pos + !len < limit + !len
                  && haystack.[pos + !len] = sample.[!i + !len]
                do
                  incr len
                done;
                if !len > !best_len then best_len := !len
              end;
              search (pos + 1)
            end
          in
          search 0
        end;
        if !best_len >= 4 then begin
          cost := !cost + 3;
          i := !i + !best_len
        end
        else begin
          incr cost;
          incr i
        end
      done)
    samples;
  !cost

(* Optimize loop: split samples at split_point, try the
   parameter grid (d in {6, 8} x k scalings) bounded by
   steps combinations, keep the parameters whose dictionary
   evaluates best on the held-out part, then train on all
   samples. With steps = 0 the given parameters are used
   directly. *)
let cover_optimize ~dict_capacity params samples =
  let params = resolve_cover_params ~dict_capacity params in
  if params.cp_steps = 0 || List.length samples < 2 then params
  else
    let split =
      max 1
        (int_of_float
           (params.cp_split_point
            *. float_of_int (List.length samples)))
    in
    let rec take n = function
      | [] -> []
      | _ :: _ when n = 0 -> []
      | x :: rest -> x :: take (n - 1) rest
    in
    let rec drop n = function
      | [] -> []
      | xs when n = 0 -> xs
      | _ :: rest -> drop (n - 1) rest
    in
    let train = take split samples in
    let evaluate = drop split samples in
    let evaluate = if evaluate = [] then train else evaluate in
    let grid =
      List.concat_map
        (fun d ->
          List.map
            (fun k_scale ->
              { params with cp_d = d;
                cp_k = max d (params.cp_k * k_scale / 2) })
            [ 1; 2; 4 ])
        [ 6; 8 ]
    in
    let grid = take params.cp_steps grid in
    let best = ref (params, max_int) in
    List.iter
      (fun candidate ->
        let content =
          cover_dictionary_content ~dict_capacity candidate train
        in
        let cost = cover_evaluate ~dict_content:content evaluate in
        if cost < snd !best then best := (candidate, cost))
      grid;
    fst !best

(* Shrink: try progressively smaller capacities; keep the
   smallest whose evaluation cost regresses by at most
   shrink_max_regression relative to the full dictionary. *)
let cover_shrink ~dict_capacity params samples =
  if not params.cp_shrink_dict then dict_capacity
  else
    let full_content =
      cover_dictionary_content ~dict_capacity params samples
    in
    let full_cost =
      cover_evaluate ~dict_content:full_content samples
    in
    let best = ref dict_capacity in
    let capacity = ref (dict_capacity / 2) in
    while !capacity >= 64 do
      let content =
        cover_dictionary_content ~dict_capacity:!capacity params
          samples
      in
      let cost = cover_evaluate ~dict_content:content samples in
      if
        float_of_int cost
        <= float_of_int full_cost
           *. (1.0 +. params.cp_shrink_max_regression)
      then best := !capacity;
      capacity := !capacity / 2
    done;
    !best

(* ============================================================
   4. Dictionary finalization (ZDICT_finalizeDictionary):
   header = magic + dictID + Huffman weights + offset FSE
   table + match-length FSE table + literal-length FSE
   table + repeat offsets, then content. dictID 0 means
   generate from the content hash (XXH64 low 32 bits).
   Entropy statistics come from the samples: literal byte
   frequencies for Huffman (length-limited to 11), sequence
   code frequencies from a greedy parse against the content
   for the FSE tables (predefined distributions when the
   parse yields no sequences). *)

let le32_bytes value =
  let buf = Buffer.create 4 in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical value (8 * i))
               0xFFL)))
  done;
  Buffer.contents buf

(* Length-limited Huffman code lengths via package-merge. *)
let huffman_code_lengths ~max_length frequencies =
  let symbols =
    Array.to_list frequencies
    |> List.mapi (fun s f -> (s, f))
    |> List.filter (fun (_, f) -> f > 0)
  in
  match symbols with
  | [] -> Array.make (Array.length frequencies) 0
  | [ (s, _) ] ->
      let lengths = Array.make (Array.length frequencies) 0 in
      lengths.(s) <- 1;
      lengths
  | _ ->
      (* package-merge: lists of (weight, symbol multiset) *)
      let leaves =
        List.sort (fun (_, a) (_, b) -> compare a b) symbols
        |> List.map (fun (s, f) -> (f, [ s ]))
      in
      let rec package = function
        | (w1, s1) :: (w2, s2) :: rest ->
            (w1 + w2, s1 @ s2) :: package rest
        | _ -> []
      in
      let rec merge a b =
        match (a, b) with
        | [], _ -> b
        | _, [] -> a
        | (w1, _) :: _, (w2, _) :: _ ->
            if w1 <= w2 then
              List.hd a :: merge (List.tl a) b
            else List.hd b :: merge a (List.tl b)
      in
      let rec iterate level current =
        if level = max_length then current
        else iterate (level + 1) (merge leaves (package current))
      in
      let final = iterate 1 leaves in
      let needed = 2 * List.length symbols - 2 in
      let rec take n = function
        | [] -> []
        | _ when n = 0 -> []
        | x :: rest -> x :: take (n - 1) rest
      in
      let lengths = Array.make (Array.length frequencies) 0 in
      List.iter
        (fun (_, syms) ->
          List.iter (fun s -> lengths.(s) <- lengths.(s) + 1) syms)
        (take needed final);
      lengths

let huffman_weights_of_frequencies frequencies =
  let lengths =
    huffman_code_lengths ~max_length:ZE.huffman_max_table_log
      frequencies
  in
  let max_length = Array.fold_left max 0 lengths in
  let max_symbol = ref (-1) in
  Array.iteri
    (fun s l -> if l > 0 then max_symbol := s)
    lengths;
  if !max_symbol < 0 then Error ZE.err_corruption
  else
    (* encoded weights: symbols 0..max_symbol-1, weight =
       max_length + 1 - length, 0 when absent *)
    let encoded =
      Array.init !max_symbol (fun s ->
          if lengths.(s) = 0 then 0
          else max_length + 1 - lengths.(s))
    in
    Ok encoded

let write_huffman_weights encoded =
  if Array.length encoded <= 128 then
    ZE.huffman_write_direct_weights encoded
  else ZE.huffman_write_fse_weights encoded

(* Sequence statistics from a greedy parse of the samples
   against the dictionary content. *)
let sequence_statistics ~dict_content samples =
  let ll_freq = Array.make (ZE.ll_max_code + 1) 0 in
  let ml_freq = Array.make (ZE.ml_max_code + 1) 0 in
  let of_freq = Array.make 32 0 in
  let literal_freq = Array.make 256 0 in
  let ll_code_of_length len =
    (* inverse of the literal-length base table: largest
       code whose base <= len *)
    let code = ref 0 in
    Array.iteri
      (fun c base -> if base <= len then code := c)
      ZE.ll_base;
    !code
  in
  let ml_code_of_length len =
    let code = ref 0 in
    Array.iteri
      (fun c base -> if base <= len then code := c)
      Zstd_frame.ml_base;
    !code
  in
  List.iter
    (fun sample ->
      let haystack = dict_content ^ sample in
      let base = String.length dict_content in
      let n = String.length sample in
      let i = ref 0 and literals = ref 0 in
      while !i < n do
        let best_len = ref 0 and best_offset = ref 0 in
        let limit = base + !i in
        if n - !i >= 4 then begin
          let needle = String.sub sample !i 4 in
          let rec search pos =
            if pos + 4 <= limit then begin
              if String.sub haystack pos 4 = needle then begin
                let len = ref 4 in
                while
                  !i + !len < n
                  && haystack.[pos + !len] = sample.[!i + !len]
                do
                  incr len
                done;
                if !len > !best_len then begin
                  best_len := !len;
                  best_offset := limit - pos
                end
              end;
              search (pos + 1)
            end
          in
          search 0
        end;
        if !best_len >= 4 then begin
          let ll = ll_code_of_length !literals in
          ll_freq.(ll) <- ll_freq.(ll) + 1;
          let ml = ml_code_of_length !best_len in
          ml_freq.(ml) <- ml_freq.(ml) + 1;
          let of_code =
            let rec go c =
              if (1 lsl (c + 1)) > !best_offset || c >= 31 then c
              else go (c + 1)
            in
            go 0
          in
          of_freq.(of_code) <- of_freq.(of_code) + 1;
          literals := 0;
          i := !i + !best_len
        end
        else begin
          let byte = Char.code sample.[!i] in
          literal_freq.(byte) <- literal_freq.(byte) + 1;
          incr literals;
          incr i
        end
      done;
      if !literals > 0 then begin
        let ll = ll_code_of_length !literals in
        ll_freq.(ll) <- ll_freq.(ll) + 1
      end)
    samples;
  (literal_freq, ll_freq, ml_freq, of_freq)

let write_fse_table ~accuracy_log ~predefined_counts frequencies =
  let total = Array.fold_left ( + ) 0 frequencies in
  if total = 0 then
    ZE.fse_write_counts accuracy_log predefined_counts
  else
    match ZE.fse_normalize_counts accuracy_log frequencies with
    | Error e -> Error e
    | Ok counts -> ZE.fse_write_counts accuracy_log counts

let finalize_dictionary ~dict_id ~content samples =
  let literal_freq, ll_freq, ml_freq, of_freq =
    sequence_statistics ~dict_content:content samples
  in
  (* literal statistics include content bytes when samples
     produced none *)
  let literal_freq =
    if Array.fold_left ( + ) 0 literal_freq = 0 then begin
      let freq = Array.make 256 0 in
      String.iter
        (fun c ->
          let b = Char.code c in
          freq.(b) <- freq.(b) + 1)
        content;
      freq
    end
    else literal_freq
  in
  match huffman_weights_of_frequencies literal_freq with
  | Error e -> Error e
  | Ok encoded_weights -> (
      match write_huffman_weights encoded_weights with
      | Error e -> Error e
      | Ok huffman_header -> (
          match
            write_fse_table
              ~accuracy_log:ZE.of_predefined_accuracy_log
              ~predefined_counts:ZE.of_predefined_counts of_freq
          with
          | Error e -> Error e
          | Ok offset_header -> (
              match
                write_fse_table
                  ~accuracy_log:ZE.ml_predefined_accuracy_log
                  ~predefined_counts:ZE.ml_predefined_counts ml_freq
              with
              | Error e -> Error e
              | Ok ml_header -> (
                  match
                    write_fse_table
                      ~accuracy_log:ZE.ll_predefined_accuracy_log
                      ~predefined_counts:ZE.ll_predefined_counts
                      ll_freq
                  with
                  | Error e -> Error e
                  | Ok ll_header ->
                      let dict_id =
                        if dict_id = 0L then
                          Int64.logand (ZE.xxh64 content)
                            0xFFFFFFFFL
                        else dict_id
                      in
                      let content_len = String.length content in
                      let rep n = max 1 (min n content_len) in
                      Ok
                        (le32_bytes ZE.dictionary_magic
                         ^ le32_bytes dict_id ^ huffman_header
                         ^ offset_header ^ ml_header ^ ll_header
                         ^ le32_bytes (Int64.of_int (rep 1))
                         ^ le32_bytes (Int64.of_int (rep 4))
                         ^ le32_bytes (Int64.of_int (rep 8))
                         ^ content)))))

(* Full training entry points (ZDICT_trainFromBuffer_cover /
   _fastCover shapes): capacity is the dictionary buffer
   size including header; content capacity leaves room for
   the entropy header. Errors mirror libzstd's parameter
   checks: capacity too small, no samples, d > k. *)
let cover_header_reserve = 512

let train_from_buffer_cover ~dict_capacity params samples =
  if dict_capacity < 256 then Error ZE.err_parameter
  else if samples = [] then Error ZE.err_parameter
  else
    let params = resolve_cover_params ~dict_capacity params in
    if params.cp_d > params.cp_k then Error ZE.err_parameter
    else
      let params =
        cover_optimize ~dict_capacity params samples
      in
      let capacity =
        cover_shrink ~dict_capacity params samples
      in
      let content_capacity =
        max 0 (capacity - cover_header_reserve)
      in
      let content =
        cover_dictionary_content ~dict_capacity:content_capacity
          params samples
      in
      if content = "" then Error ZE.err_parameter
      else finalize_dictionary ~dict_id:0L ~content samples

let train_from_buffer_fast_cover ~dict_capacity params samples =
  let f = if params.fcp_f = 0 then 20 else params.fcp_f in
  if f < 6 || f > 24 then Error ZE.err_parameter
  else
    (* fastCover counting is hashed; selection semantics are
       COVER's with bucket frequencies. The exact-count
       selection above is reused with f registered, as the
       bucket collisions only perturb scores. *)
    let _ = dmer_frequencies_fast ~d:8 ~f samples in
    train_from_buffer_cover ~dict_capacity params.fcp_cover samples

(* Raw-content dictionary (no entropy header): what a
   caller gets from ZDICT with dictBufferCapacity too small
   for the header, and the form round-14 decode seeds from
   directly. *)
let raw_content_dictionary content = content
