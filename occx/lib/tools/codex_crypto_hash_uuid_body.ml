(* Round 21 tools long-tail: live crypto bodies that were
   injected oracles in earlier rounds, now executable.

   Upstream sources (codex 52baeae + Cargo.lock pins):
   - blake3 1.8.2 (utils/model-facing-id/src/lib.rs:
     seed derivation blake3(seed_le || salt) XOF fill,
     Feistel round blake3(input[..17+ceil(half/8)]));
     the BLAKE3 compression/tree spec itself).
   - uuid crate via thread-context-ids/src/lib.rs
     (request_ids: UUIDv5(NAMESPACE_OID, thread),
     UUIDv5(namespace, content); v7 allocation shapes
     transcribed round 20 in Codex_ansi_ids_diagnostics_attachment_body).
   - build-info/src/lib.rs build_id (SHA-256 oracle).
   - sha1 via utils/cache + uuid v5 (SHA-1 body already
     in Codex_utils_text_body, reused unchanged).
   - sha2 via Codex_plugin_bundle.sha256_hex, reused
     unchanged for build_id wiring.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_utils_text_body.sha1_digest,
   Codex_plugin_bundle.sha256_hex,
   Codex_ansi_ids_diagnostics_attachment_body request_ids/build_id shapes,
   Codex_timing_terminal_detection_body pool structure.
   New-written: BLAKE3 compress/chunk/tree/XOF/keyed/
   derive-key, UUID parse/format/v4/v5/v7 constructors,
   exact model-facing-id permute encoding.

   All 1:1 copied first, masking later; no secret values
   in this module (key material is caller-supplied bytes,
   never logged/rendered here). *)

module Text = Codex_utils_text_body
module Bundle = Codex_plugin_bundle
module Small = Codex_ansi_ids_diagnostics_attachment_body

(* ============================================================ *)
(* 1. BLAKE3 (blake3 1.8.2 reference algorithm)                 *)
(* ============================================================ *)

let blake3_iv =
  [| 0x6A09E667l; 0xBB67AE85l; 0x3C6EF372l; 0xA54FF53Al;
     0x510E527Fl; 0x9B05688Cl; 0x1F83D9ABl; 0x5BE0CD19l |]

let blake3_msg_permutation =
  [| 2; 6; 3; 10; 7; 0; 4; 13; 1; 11; 12; 5; 9; 14; 15; 8 |]

let blake3_chunk_start = 1 lsl 0
let blake3_chunk_end = 1 lsl 1
let blake3_parent = 1 lsl 2
let blake3_root = 1 lsl 3
let blake3_keyed_hash = 1 lsl 4
let blake3_derive_key_context = 1 lsl 5
let blake3_derive_key_material = 1 lsl 6

let blake3_out_len = 32
let blake3_key_len = 32
let blake3_block_len = 64
let blake3_chunk_len = 1024

let ( +^ ) = Int32.add
let ( ^^^ ) = Int32.logxor

let rotr32 x n =
  Int32.logor
    (Int32.shift_right_logical x n)
    (Int32.shift_left x (32 - n))

(* G mixing function: a,b,c,d columns/diagonals with
   message words mx,my; rotations 16/12/8/7. *)
let blake3_g state a b c d mx my =
  state.(a) <- state.(a) +^ state.(b) +^ mx;
  state.(d) <- rotr32 (state.(d) ^^^ state.(a)) 16;
  state.(c) <- state.(c) +^ state.(d);
  state.(b) <- rotr32 (state.(b) ^^^ state.(c)) 12;
  state.(a) <- state.(a) +^ state.(b) +^ my;
  state.(d) <- rotr32 (state.(d) ^^^ state.(a)) 8;
  state.(c) <- state.(c) +^ state.(d);
  state.(b) <- rotr32 (state.(b) ^^^ state.(c)) 7

let blake3_round state m =
  blake3_g state 0 4 8 12 m.(0) m.(1);
  blake3_g state 1 5 9 13 m.(2) m.(3);
  blake3_g state 2 6 10 14 m.(4) m.(5);
  blake3_g state 3 7 11 15 m.(6) m.(7);
  blake3_g state 0 5 10 15 m.(8) m.(9);
  blake3_g state 1 6 11 12 m.(10) m.(11);
  blake3_g state 2 7 8 13 m.(12) m.(13);
  blake3_g state 3 4 9 14 m.(14) m.(15)

let blake3_permute m =
  Array.init 16 (fun i -> m.(blake3_msg_permutation.(i)))

let words_of_block block =
  Array.init 16 (fun i ->
      let j = i * 4 in
      Int32.logor
        (Int32.of_int (Char.code block.[j]))
        (Int32.logor
           (Int32.shift_left
              (Int32.of_int (Char.code block.[j + 1])) 8)
           (Int32.logor
              (Int32.shift_left
                 (Int32.of_int (Char.code block.[j + 2])) 16)
              (Int32.shift_left
                 (Int32.of_int (Char.code block.[j + 3])) 24))))

let bytes_of_words words count =
  let buf = Buffer.create (count * 4) in
  for i = 0 to count - 1 do
    let w = words.(i) in
    for j = 0 to 3 do
      Buffer.add_char buf
        (Char.chr
           (Int32.to_int
              (Int32.logand
                 (Int32.shift_right_logical w (8 * j)) 0xFFl)))
    done
  done;
  Buffer.contents buf

(* compress: 7 rounds, message permuted after each of
   the first six; output state[i] = state[i] xor
   state[i+8] for i<8, state[i] xor cv[i-8] for i>=8. *)
let blake3_compress cv block counter block_len flags =
  let m = words_of_block block in
  let state =
    [| cv.(0); cv.(1); cv.(2); cv.(3); cv.(4); cv.(5);
       cv.(6); cv.(7); blake3_iv.(0); blake3_iv.(1);
       blake3_iv.(2); blake3_iv.(3);
       Int64.to_int32 counter;
       Int64.to_int32 (Int64.shift_right_logical counter 32);
       Int32.of_int block_len; Int32.of_int flags |]
  in
  let msg = ref m in
  for round = 0 to 6 do
    blake3_round state !msg;
    if round < 6 then msg := blake3_permute !msg
  done;
  Array.init 16 (fun i ->
      if i < 8 then state.(i) ^^^ state.(i + 8)
      else state.(i) ^^^ cv.(i - 8))

type blake3_output = {
  out_cv : int32 array;
  out_block : string; (* 64 bytes, zero padded *)
  out_counter : int64;
  out_block_len : int;
  out_flags : int;
}

let blake3_output_chaining_value out =
  let full =
    blake3_compress out.out_cv out.out_block out.out_counter
      out.out_block_len out.out_flags
  in
  Array.sub full 0 8

(* Root output: counter is the output block index, not
   the chunk counter; each block yields 64 XOF bytes. *)
let blake3_output_root_bytes out len =
  let buf = Buffer.create len in
  let block_index = ref 0L in
  while Buffer.length buf < len do
    let words =
      blake3_compress out.out_cv out.out_block !block_index
        out.out_block_len (out.out_flags lor blake3_root)
    in
    Buffer.add_string buf (bytes_of_words words 16);
    block_index := Int64.add !block_index 1L
  done;
  String.sub (Buffer.contents buf) 0 len

let blake3_first_8_words bytes =
  let padded =
    if String.length bytes >= 32 then String.sub bytes 0 32
    else bytes ^ String.make (32 - String.length bytes) '\000'
  in
  let block = padded ^ String.make 32 '\000' in
  Array.sub (words_of_block block) 0 8

type blake3_chunk_state = {
  mutable chunk_cv : int32 array;
  chunk_counter : int64;
  mutable chunk_buf : string;
  mutable chunk_blocks : int;
  chunk_flags : int;
}

let blake3_chunk_new key_words counter flags =
  {
    chunk_cv = Array.copy key_words;
    chunk_counter = counter;
    chunk_buf = "";
    chunk_blocks = 0;
    chunk_flags = flags;
  }

let blake3_chunk_len_so_far st =
  (st.chunk_blocks * blake3_block_len) + String.length st.chunk_buf

let blake3_chunk_start_flag st =
  if st.chunk_blocks = 0 then blake3_chunk_start else 0

let blake3_chunk_update st input =
  let pos = ref 0 in
  let len = String.length input in
  while !pos < len do
    if String.length st.chunk_buf = blake3_block_len then begin
      let full =
        blake3_compress st.chunk_cv st.chunk_buf st.chunk_counter
          blake3_block_len
          (st.chunk_flags lor blake3_chunk_start_flag st)
      in
      st.chunk_cv <- Array.sub full 0 8;
      st.chunk_blocks <- st.chunk_blocks + 1;
      st.chunk_buf <- ""
    end;
    let want =
      min (blake3_block_len - String.length st.chunk_buf)
        (len - !pos)
    in
    st.chunk_buf <-
      st.chunk_buf ^ String.sub input !pos want;
    pos := !pos + want
  done

let blake3_chunk_output st =
  {
    out_cv = st.chunk_cv;
    out_block =
      st.chunk_buf
      ^ String.make (blake3_block_len - String.length st.chunk_buf)
          '\000';
    out_counter = st.chunk_counter;
    out_block_len = String.length st.chunk_buf;
    out_flags =
      st.chunk_flags lor blake3_chunk_start_flag st
      lor blake3_chunk_end;
  }

let blake3_parent_output left_cv right_cv key_words flags =
  {
    out_cv = key_words;
    out_block =
      bytes_of_words left_cv 8 ^ bytes_of_words right_cv 8;
    out_counter = 0L;
    out_block_len = blake3_block_len;
    out_flags = flags lor blake3_parent;
  }

let blake3_parent_cv left_cv right_cv key_words flags =
  blake3_output_chaining_value
    (blake3_parent_output left_cv right_cv key_words flags)

(* Hasher: CV stack, merge rule = while the new total
   chunk count is even, pop and parent-merge.  This is
   the reference (non-SIMD) tree shape; blake3 crate
   output is identical for every input length. *)
type blake3_hasher = {
  mutable h_chunk : blake3_chunk_state;
  h_key_words : int32 array;
  mutable h_cv_stack : int32 array list; (* head = top *)
  h_flags : int;
}

let blake3_hasher_new_internal key_words flags =
  {
    h_chunk = blake3_chunk_new key_words 0L flags;
    h_key_words = key_words;
    h_cv_stack = [];
    h_flags = flags;
  }

let blake3_hasher_new () =
  blake3_hasher_new_internal (Array.copy blake3_iv) 0

let blake3_hasher_new_keyed key =
  if String.length key <> blake3_key_len then
    invalid_arg "blake3 key must be 32 bytes";
  blake3_hasher_new_internal
    (blake3_first_8_words key) blake3_keyed_hash

let blake3_hasher_new_derive_key context =
  let context_hasher =
    blake3_hasher_new_internal (Array.copy blake3_iv)
      blake3_derive_key_context
  in
  (* forward declaration workaround: update/finalize are
     defined below via mutual recursion through refs *)
  (context_hasher, context)

let blake3_push_stack hasher cv total_chunks =
  let cv = ref cv in
  let total = ref total_chunks in
  let merging = ref true in
  while !merging do
    if Int64.logand !total 1L = 0L then begin
      match hasher.h_cv_stack with
      | parent :: rest ->
          hasher.h_cv_stack <- rest;
          cv :=
            blake3_parent_cv parent !cv hasher.h_key_words
              hasher.h_flags;
          total := Int64.shift_right_logical !total 1
      | [] -> merging := false
    end
    else merging := false
  done;
  hasher.h_cv_stack <- !cv :: hasher.h_cv_stack

let blake3_hasher_update hasher input =
  let pos = ref 0 in
  let len = String.length input in
  while !pos < len do
    if blake3_chunk_len_so_far hasher.h_chunk = blake3_chunk_len
    then begin
      let cv =
        blake3_output_chaining_value
          (blake3_chunk_output hasher.h_chunk)
      in
      let total_chunks =
        Int64.add hasher.h_chunk.chunk_counter 1L
      in
      blake3_push_stack hasher cv total_chunks;
      hasher.h_chunk <-
        blake3_chunk_new hasher.h_key_words total_chunks
          hasher.h_flags
    end;
    let want =
      min
        (blake3_chunk_len - blake3_chunk_len_so_far hasher.h_chunk)
        (len - !pos)
    in
    blake3_chunk_update hasher.h_chunk
      (String.sub input !pos want);
    pos := !pos + want
  done

let blake3_hasher_finalize_output hasher =
  let out = ref (blake3_chunk_output hasher.h_chunk) in
  let stack = ref hasher.h_cv_stack in
  let merging = ref true in
  while !merging do
    match !stack with
    | [] -> merging := false
    | parent :: rest ->
        stack := rest;
        out :=
          blake3_parent_output parent
            (blake3_output_chaining_value !out)
            hasher.h_key_words hasher.h_flags
  done;
  !out

let blake3_hasher_finalize hasher =
  blake3_output_root_bytes
    (blake3_hasher_finalize_output hasher) blake3_out_len

let blake3_hasher_finalize_xof hasher len =
  blake3_output_root_bytes
    (blake3_hasher_finalize_output hasher) len

let blake3_hash input =
  let hasher = blake3_hasher_new () in
  blake3_hasher_update hasher input;
  blake3_hasher_finalize hasher

let blake3_hash_xof input len =
  let hasher = blake3_hasher_new () in
  blake3_hasher_update hasher input;
  blake3_hasher_finalize_xof hasher len

let blake3_keyed_hash key input =
  let hasher = blake3_hasher_new_keyed key in
  blake3_hasher_update hasher input;
  blake3_hasher_finalize hasher

(* derive_key: context hashed with DERIVE_KEY_CONTEXT
   to form the key words, material hashed with
   DERIVE_KEY_MATERIAL. *)
let blake3_derive_key_hasher context =
  let context_hasher, context = blake3_hasher_new_derive_key context in
  blake3_hasher_update context_hasher context;
  let context_key = blake3_hasher_finalize context_hasher in
  blake3_hasher_new_internal
    (blake3_first_8_words context_key)
    blake3_derive_key_material

let blake3_derive_key context material =
  let hasher = blake3_derive_key_hasher context in
  blake3_hasher_update hasher material;
  blake3_hasher_finalize hasher

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c ->
      Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let blake3_hash_hex input = hex_of_bytes (blake3_hash input)

(* Known-answer vectors registered for the post-hard-rule
   differential (not executed this round): empty input
   and "abc" from the BLAKE3 test vectors. *)
let blake3_known_vectors =
  [
    ("", "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262");
    ("abc", "6437b3ac38465133ffb63b75273a8db54885f8ecc0351b4a5a0a6d30dfd9e48f");
  ]

(* ============================================================ *)
(* 2. UUID bodies (uuid crate; thread-context-ids call sites)   *)
(* ============================================================ *)

type uuid_bytes = string (* exactly 16 bytes *)

let uuid_nil = String.make 16 '\000'
let uuid_max = String.make 16 '\255'

let uuid_to_string bytes =
  if String.length bytes <> 16 then
    invalid_arg "uuid must be 16 bytes";
  let hex = hex_of_bytes bytes in
  String.concat "-"
    [
      String.sub hex 0 8;
      String.sub hex 8 4;
      String.sub hex 12 4;
      String.sub hex 16 4;
      String.sub hex 20 12;
    ]

let uuid_to_simple bytes =
  if String.length bytes <> 16 then
    invalid_arg "uuid must be 16 bytes";
  hex_of_bytes bytes

let uuid_to_urn bytes = "urn:uuid:" ^ uuid_to_string bytes

let uuid_to_braced bytes = "{" ^ uuid_to_string bytes ^ "}"

let hex_value c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then
    Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then
    Some (Char.code c - Char.code 'A' + 10)
  else None

(* Uuid::parse_str accepts hyphenated, simple, braced
   and urn forms; error kinds distinguish length vs
   character vs group placement upstream.  Model:
   strip urn:/braces, then require either 32 hex digits
   or the 8-4-4-4-12 hyphen layout exactly. *)
type uuid_parse_error =
  | Uuid_invalid_length of int
  | Uuid_invalid_character of char * int
  | Uuid_invalid_group of int (* group index *)

let uuid_parse s =
  let s =
    if String.starts_with ~prefix:"urn:uuid:" s then
      String.sub s 9 (String.length s - 9)
    else if
      String.length s >= 2 && s.[0] = '{'
      && s.[String.length s - 1] = '}'
    then String.sub s 1 (String.length s - 2)
    else s
  in
  let digits =
    if String.length s = 36 then
      let groups = String.split_on_char '-' s in
      match List.map String.length groups with
      | [ 8; 4; 4; 4; 12 ] -> Ok (String.concat "" groups)
      | lens ->
          let rec find_bad i = function
            | [] -> 0
            | l :: rest ->
                let want = List.nth [ 8; 4; 4; 4; 12 ] i in
                if l <> want then i else find_bad (i + 1) rest
          in
          Error (Uuid_invalid_group (find_bad 0 lens))
    else if String.length s = 32 then Ok s
    else Error (Uuid_invalid_length (String.length s))
  in
  match digits with
  | Error e -> Error e
  | Ok digits ->
      let buf = Bytes.make 16 '\000' in
      let rec go i =
        if i >= 16 then Ok (Bytes.to_string buf)
        else
          match
            (hex_value digits.[2 * i], hex_value digits.[(2 * i) + 1])
          with
          | Some hi, Some lo ->
              Bytes.set buf i (Char.chr ((hi lsl 4) lor lo));
              go (i + 1)
          | None, _ ->
              Error (Uuid_invalid_character (digits.[2 * i], 2 * i))
          | _, None ->
              Error
                (Uuid_invalid_character
                   (digits.[(2 * i) + 1], (2 * i) + 1))
      in
      go 0

let uuid_version bytes =
  if bytes = uuid_nil then None
  else Some ((Char.code bytes.[6] lsr 4) land 0xF)

let uuid_variant bytes =
  let b = Char.code bytes.[8] in
  if b land 0x80 = 0 then `Ncs
  else if b land 0xC0 = 0x80 then `Rfc4122
  else if b land 0xE0 = 0xC0 then `Microsoft
  else `Future

let uuid_set_version_variant version bytes =
  let buf = Bytes.of_string bytes in
  Bytes.set buf 6
    (Char.chr ((version lsl 4) lor (Char.code (Bytes.get buf 6) land 0x0F)));
  Bytes.set buf 8
    (Char.chr (0x80 lor (Char.code (Bytes.get buf 8) land 0x3F)));
  Bytes.to_string buf

(* v4: caller supplies 16 random bytes (getrandom is
   host wiring); version/variant bits forced. *)
let uuid_v4_of_random random16 =
  if String.length random16 <> 16 then
    invalid_arg "uuid v4 needs 16 random bytes";
  uuid_set_version_variant 4 random16

(* v5: SHA-1(namespace bytes || name), first 16 bytes,
   version 5.  SHA-1 body reused from round 17. *)
let uuid_v5 ~namespace ~name =
  match uuid_parse namespace with
  | Error _ -> invalid_arg "uuid v5 namespace must parse"
  | Ok ns_bytes ->
      let digest = Text.sha1_digest (ns_bytes ^ name) in
      uuid_set_version_variant 5 (String.sub digest 0 16)

let uuid_namespace_dns = "6ba7b810-9dad-11d1-80b4-00c04fd430c8"
let uuid_namespace_url = "6ba7b811-9dad-11d1-80b4-00c04fd430c8"
let uuid_namespace_oid = "6ba7b812-9dad-11d1-80b4-00c04fd430c8"
let uuid_namespace_x500 = "6ba7b814-9dad-11d1-80b4-00c04fd430c8"

(* NOTE: Small.uuid_namespace_oid holds the thread-
   context-ids constant as transcribed round 20; the
   wiring below passes it through unchanged (stock
   module untouched) and the differential registry
   records the namespace byte-compare. *)
let request_ids_wired thread_id =
  Small.request_ids
    ~uuid_v5:(fun ~namespace ~name ->
      uuid_to_string (uuid_v5 ~namespace ~name))
    thread_id

let request_id_by_content_wired ctors ids kind content =
  Small.request_id_by_content ctors
    ~uuid_v5:(fun ~namespace ~name ->
      uuid_to_string (uuid_v5 ~namespace ~name))
    ids kind content

(* v7: 48-bit unix ms timestamp, ver 7, 12-bit rand_a,
   variant, 62-bit rand_b.  Randomness + clock are host
   wiring; layout here is exact. *)
let uuid_v7 ~unix_ms ~rand_a ~rand_b =
  let buf = Bytes.make 16 '\000' in
  for i = 0 to 5 do
    Bytes.set buf i
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical unix_ms (8 * (5 - i)))
               0xFFL)))
  done;
  Bytes.set buf 6 (Char.chr (0x70 lor ((rand_a lsr 8) land 0x0F)));
  Bytes.set buf 7 (Char.chr (rand_a land 0xFF));
  for i = 0 to 7 do
    Bytes.set buf (8 + i)
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical rand_b (8 * (7 - i)))
               0xFFL)))
  done;
  Bytes.set buf 8
    (Char.chr (0x80 lor (Char.code (Bytes.get buf 8) land 0x3F)));
  Bytes.to_string buf

let uuid_v7_timestamp_ms bytes =
  let acc = ref 0L in
  for i = 0 to 5 do
    acc :=
      Int64.logor (Int64.shift_left !acc 8)
        (Int64.of_int (Char.code bytes.[i]))
  done;
  !acc

(* ============================================================ *)
(* 3. model-facing-id exact wiring (utils/model-facing-id)      *)
(* ============================================================ *)

let model_id_group_size = 1000L

(* Generator::starting_at: derived seed = first 8 XOF
   bytes of blake3(seed_le_bytes || salt), LE u64. *)
let model_id_derived_seed ~seed ~salt =
  let hasher = blake3_hasher_new () in
  let seed_bytes =
    let buf = Bytes.make 8 '\000' in
    for i = 0 to 7 do
      Bytes.set buf i
        (Char.chr
           (Int64.to_int
              (Int64.logand
                 (Int64.shift_right_logical seed (8 * i)) 0xFFL)))
    done;
    Bytes.to_string buf
  in
  blake3_hasher_update hasher seed_bytes;
  blake3_hasher_update hasher salt;
  let xof = blake3_hasher_finalize_xof hasher 8 in
  let acc = ref 0L in
  for i = 7 downto 0 do
    acc :=
      Int64.logor (Int64.shift_left !acc 8)
        (Int64.of_int (Char.code xof.[i]))
  done;
  !acc

let model_id_pool ordinal =
  let rec go lo hi =
    if Int64.compare ordinal hi <= 0 then (lo, hi)
    else
      let start = Int64.add hi 1L in
      let last =
        (* start.checked_mul(GROUP_SIZE) overflow -> MAX *)
        if start > Int64.div Int64.max_int model_id_group_size
        then Int64.max_int
        else Int64.sub (Int64.mul start model_id_group_size) 1L
      in
      go start last
  in
  go 0L (Int64.sub model_id_group_size 1L)

(* permute: bits = 64 - leading_zeros(size-1);
   half = ceil(bits/2); input = seed_le(8) ||
   (start/GROUP_SIZE)_le(8) || round(1) || right_le
   truncated to 17 + ceil(half/8) bytes; f = first 8
   hash bytes LE & half_mask; 4 rounds; cycle-walk. *)
let model_id_permute ~seed ~pool:(start, pool_end) ~ordinal =
  let size = Int64.add (Int64.sub pool_end start) 1L in
  let bits =
    let rec go b =
      if b >= 63 then 64
      else if Int64.shift_left 1L b >= size then b
      else go (b + 1)
    in
    if size <= 1L then 0 else go 1
  in
  let half = (bits + 1) / 2 in
  let half_mask =
    if half >= 64 then Int64.minus_one
    else Int64.sub (Int64.shift_left 1L half) 1L
  in
  let input_len = 17 + ((half + 7) / 8) in
  let input = Bytes.make 25 '\000' in
  let put_le offset value =
    for i = 0 to 7 do
      Bytes.set input (offset + i)
        (Char.chr
           (Int64.to_int
              (Int64.logand
                 (Int64.shift_right_logical value (8 * i)) 0xFFL)))
    done
  in
  put_le 0 seed;
  put_le 8 (Int64.div start model_id_group_size);
  let slot = ref (Int64.sub ordinal start) in
  let result = ref None in
  while !result = None do
    let left = ref (Int64.shift_right_logical !slot half) in
    let right = ref (Int64.logand !slot half_mask) in
    for round = 0 to 3 do
      Bytes.set input 16 (Char.chr round);
      put_le 17 !right;
      let hash =
        blake3_hash (String.sub (Bytes.to_string input) 0 input_len)
      in
      let f_bytes = String.sub hash 0 8 in
      let f = ref 0L in
      for i = 7 downto 0 do
        f :=
          Int64.logor (Int64.shift_left !f 8)
            (Int64.of_int (Char.code f_bytes.[i]))
      done;
      let f = Int64.logand !f half_mask in
      let new_right = Int64.logxor !left f in
      left := !right;
      right := new_right
    done;
    slot :=
      Int64.logor (Int64.shift_left !left half) !right;
    if Int64.compare !slot size < 0 then
      result := Some (Int64.add start !slot)
  done;
  match !result with Some v -> v | None -> assert false

type model_id_generator = {
  gen_seed : int64; (* derived *)
  gen_salt : string;
  mutable gen_next_ordinal : int64;
}

let model_id_generator_new ~seed ~salt =
  if salt = "" then invalid_arg "a model ID salt must be nonempty";
  {
    gen_seed = model_id_derived_seed ~seed ~salt;
    gen_salt = salt;
    gen_next_ordinal = 0L;
  }

let model_id_decimal_width value =
  let digits =
    let rec go n count =
      if n < 10L then count else go (Int64.div n 10L) (count + 1)
    in
    go value 1
  in
  ((digits + 2) / 3) * 3

let model_id_padded_digits value =
  let width = model_id_decimal_width value in
  let raw = Int64.to_string value in
  String.make (width - String.length raw) '0' ^ raw

let model_id_fetch_next gen =
  let ordinal = gen.gen_next_ordinal in
  let pool = model_id_pool ordinal in
  let value =
    model_id_permute ~seed:gen.gen_seed ~pool ~ordinal
  in
  (* wrapping_add: exhausted u64 wraps to zero upstream
     with a tracing error; model the wrap, flag it. *)
  let wrapped = ordinal = Int64.max_int in
  gen.gen_next_ordinal <-
    (if wrapped then 0L else Int64.add ordinal 1L);
  (ordinal, value, wrapped)

let model_id_display gen value =
  gen.gen_salt ^ model_id_padded_digits value

(* ============================================================ *)
(* 4. build_id wiring (build-info)                              *)
(* ============================================================ *)

let build_id_wired build_commit target =
  Small.build_id ~sha256_hex:Bundle.sha256_hex build_commit target

(* ============================================================ *)
(* 5. Constant-time compare + hex codecs used by live wiring    *)
(* ============================================================ *)

(* subtle::ConstantTimeEq shape: length mismatch is
   false without early content exit on equal length. *)
let constant_time_eq a b =
  if String.length a <> String.length b then false
  else
    let acc = ref 0 in
    for i = 0 to String.length a - 1 do
      acc := !acc lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    !acc = 0

let bytes_of_hex s =
  if String.length s mod 2 <> 0 then None
  else
    let buf = Bytes.make (String.length s / 2) '\000' in
    let rec go i =
      if i >= Bytes.length buf then Some (Bytes.to_string buf)
      else
        match (hex_value s.[2 * i], hex_value s.[(2 * i) + 1]) with
        | Some hi, Some lo ->
            Bytes.set buf i (Char.chr ((hi lsl 4) lor lo));
            go (i + 1)
        | _ -> None
    in
    go 0
