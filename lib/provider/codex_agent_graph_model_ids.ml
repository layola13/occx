(* Provider agent graph model ids semantics.
   Scope: agent-graph-store crate bodies (lib/types/error/store/
   local, plus the state-crate SQL/migration they delegate to)
   and utils/model-facing-id bodies (lib/environment/bindings).
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json wire shapes executed for ModelIdKey encoding;
   BLAKE3 engine carried in the same shape as the cli track's
   codex_cli_live_primitives Blake3 module (provider cannot
   link that library, so the engine is re-expressed here, not
   re-derived); sqrequest engine unchanged behind verdict
   records. SQLite execution stays behind the SQL verdicts;
   every limit, wording, ordering and state transition below
   is transcribed 1:1. Embedded upstream constants copied 1:1
   (values live in code only). Transcription only: no network/
   login/dialogue verification. *)
module J = Codex_json
module U = Codex_encoding_utilities

(* ================================================================== *)
(* 1. BLAKE3 (blake3 crate: Hasher::new/update/finalize_xof,        *)
(*    blake3::hash). Copy-style reuse of the cli track engine.       *)
(* ================================================================== *)

module Blake3 = struct
  let iv =
    [|
      0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
      0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l;
    |]

  let msg_permutation =
    [| 2; 6; 3; 10; 7; 0; 4; 13; 1; 11; 12; 5; 9; 14; 15; 8 |]

  let flag_chunk_start = 1
  let flag_chunk_end = 2
  let flag_parent = 4
  let flag_root = 8

  let block_len = 64
  let chunk_len = 1024

  let rotr x n =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))

  let g state a b c d mx my =
    state.(a) <- Int32.add state.(a) (Int32.add state.(b) mx);
    state.(d) <- rotr (Int32.logxor state.(d) state.(a)) 16;
    state.(c) <- Int32.add state.(c) state.(d);
    state.(b) <- rotr (Int32.logxor state.(b) state.(c)) 12;
    state.(a) <- Int32.add state.(a) (Int32.add state.(b) my);
    state.(d) <- rotr (Int32.logxor state.(d) state.(a)) 8;
    state.(c) <- Int32.add state.(c) state.(d);
    state.(b) <- rotr (Int32.logxor state.(b) state.(c)) 7

  let round state m =
    g state 0 4 8 12 m.(0) m.(1);
    g state 1 5 9 13 m.(2) m.(3);
    g state 2 6 10 14 m.(4) m.(5);
    g state 3 7 11 15 m.(6) m.(7);
    g state 0 5 10 15 m.(8) m.(9);
    g state 1 6 11 12 m.(10) m.(11);
    g state 2 7 8 13 m.(12) m.(13);
    g state 3 4 9 14 m.(14) m.(15)

  let permute m = Array.init 16 (fun i -> m.(msg_permutation.(i)))

  let words_of_block block offset =
    Array.init 16 (fun i ->
        let j = offset + (4 * i) in
        let byte k =
          if j + k < String.length block then Char.code block.[j + k] else 0
        in
        Int32.logor (Int32.of_int (byte 0))
          (Int32.logor
             (Int32.shift_left (Int32.of_int (byte 1)) 8)
             (Int32.logor
                (Int32.shift_left (Int32.of_int (byte 2)) 16)
                (Int32.shift_left (Int32.of_int (byte 3)) 24))))

  let compress cv block offset counter block_length flags =
    let state =
      [|
        cv.(0); cv.(1); cv.(2); cv.(3); cv.(4); cv.(5); cv.(6); cv.(7);
        iv.(0); iv.(1); iv.(2); iv.(3);
        Int64.to_int32 counter;
        Int64.to_int32 (Int64.shift_right_logical counter 32);
        Int32.of_int block_length; Int32.of_int flags;
      |]
    in
    let m = ref (words_of_block block offset) in
    for r = 0 to 6 do
      round state !m;
      if r <> 6 then m := permute !m
    done;
    for i = 0 to 7 do
      state.(i) <- Int32.logxor state.(i) state.(i + 8);
      state.(i + 8) <- Int32.logxor state.(i + 8) cv.(i)
    done;
    state

  type output = {
    o_cv : int32 array;
    o_block : string;
    o_block_offset : int;
    o_counter : int64;
    o_block_len : int;
    o_flags : int;
  }

  let output_chaining_value o =
    Array.sub
      (compress o.o_cv o.o_block o.o_block_offset o.o_counter o.o_block_len
         o.o_flags)
      0 8

  (* One chunk: chain blocks, last block carries CHUNK_END (and
     ROOT when this chunk output is the root). *)
  let chunk_output input offset length chunk_counter =
    let cv = ref (Array.copy iv) in
    let blocks = max 1 ((length + block_len - 1) / block_len) in
    let out = ref None in
    for b = 0 to blocks - 1 do
      let block_offset = offset + (b * block_len) in
      let remaining = length - (b * block_len) in
      let this_len = min block_len (max 0 remaining) in
      let flags =
        (if b = 0 then flag_chunk_start else 0)
        lor if b = blocks - 1 then flag_chunk_end else 0
      in
      if b = blocks - 1 then
        out :=
          Some
            {
              o_cv = !cv;
              o_block = input;
              o_block_offset = block_offset;
              o_counter = chunk_counter;
              o_block_len = this_len;
              o_flags = flags;
            }
      else
        cv :=
          Array.sub
            (compress !cv input block_offset chunk_counter this_len flags)
            0 8
    done;
    match !out with Some o -> o | None -> assert false

  let parent_output left_cv right_cv =
    let block = Bytes.make 64 '\000' in
    let put_word idx w =
      for k = 0 to 3 do
        Bytes.set block ((idx * 4) + k)
          (Char.chr
             (Int32.to_int
                (Int32.logand (Int32.shift_right_logical w (8 * k)) 0xffl)))
      done
    in
    Array.iteri put_word left_cv;
    Array.iteri (fun i w -> put_word (8 + i) w) right_cv;
    {
      o_cv = Array.copy iv;
      o_block = Bytes.to_string block;
      o_block_offset = 0;
      o_counter = 0L;
      o_block_len = block_len;
      o_flags = flag_parent;
    }

  (* Largest power-of-two chunk count strictly below the total,
     in bytes: the left subtree is always full. *)
  let left_len length =
    let full_chunks = (length - 1) / chunk_len in
    let rec pow2 n = if n * 2 <= full_chunks then pow2 (n * 2) else n in
    pow2 1 * chunk_len

  let rec subtree_output input offset length chunk_counter =
    if length <= chunk_len then chunk_output input offset length chunk_counter
    else
      let left = left_len length in
      let left_cv =
        output_chaining_value
          (subtree_output input offset left chunk_counter)
      in
      let right_cv =
        output_chaining_value
          (subtree_output input (offset + left) (length - left)
             (Int64.add chunk_counter (Int64.of_int (left / chunk_len))))
      in
      parent_output left_cv right_cv

  (* finalize_xof().fill(buf): root output expanded by counter. *)
  let hash_xof input out_len =
    let root = subtree_output input 0 (String.length input) 0L in
    let buf = Bytes.make out_len '\000' in
    let counter = ref 0L in
    let written = ref 0 in
    while !written < out_len do
      let words =
        compress root.o_cv root.o_block root.o_block_offset !counter
          root.o_block_len (root.o_flags lor flag_root)
      in
      for i = 0 to 15 do
        for k = 0 to 3 do
          if !written < out_len then begin
            Bytes.set buf !written
              (Char.chr
                 (Int32.to_int
                    (Int32.logand
                       (Int32.shift_right_logical words.(i) (8 * k))
                       0xffl)));
            incr written
          end
        done
      done;
      counter := Int64.add !counter 1L
    done;
    Bytes.to_string buf

  let hash input = hash_xof input 32

  let to_hex bytes =
    let buf = Buffer.create (String.length bytes * 2) in
    String.iter
      (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      bytes;
    Buffer.contents buf
end

(* ================================================================== *)
(* 2. agent-graph-store (types.rs / error.rs / store.rs / local.rs). *)
(*    ThreadId is the protocol crate's UUID string shape; the store  *)
(*    boundary carries it as its Display string, exactly what the    *)
(*    SQLite binds use (parent_thread_id.to_string()).               *)
(* ================================================================== *)

type thread_spawn_edge_status = Open | Closed

(* serde rename_all = "snake_case"; state crate as_ref() agrees. *)
let edge_status_to_string = function Open -> "open" | Closed -> "closed"

let edge_status_of_string = function
  | "open" -> Some Open
  | "closed" -> Some Closed
  | _ -> None

let edge_status_to_json s = J.str (edge_status_to_string s)

let edge_status_of_json = function
  | J.Str s -> edge_status_of_string s
  | _ -> None

(* to_state_status: identity mapping onto
   codex_state::DirectionalThreadSpawnEdgeStatus. *)
let to_state_status s = s

type agent_graph_store_error =
  | Invalid_request of string
  | Internal of string

let agent_graph_store_error_display = function
  | Invalid_request message ->
      "invalid agent graph store request: " ^ message
  | Internal message -> "agent graph store internal error: " ^ message

(* internal_error: every state-runtime failure maps to Internal
   with the Display text; InvalidRequest is never produced by
   the local implementation. *)
let internal_error message = Internal message

(* store.rs trait contract, as a record of operations. Stable
   ordering for list methods; child has at most one persisted
   parent; set-status on a missing child is a successful no-op;
   descendants breadth-first by depth then thread id, filter
   applied to every traversed edge. *)
type agent_graph_store = {
  upsert_thread_spawn_edge :
    parent:string ->
    child:string ->
    status:thread_spawn_edge_status ->
    (unit, agent_graph_store_error) result;
  set_thread_spawn_edge_status :
    child:string ->
    status:thread_spawn_edge_status ->
    (unit, agent_graph_store_error) result;
  list_thread_spawn_children :
    parent:string ->
    status_filter:thread_spawn_edge_status option ->
    (string list, agent_graph_store_error) result;
  list_thread_spawn_descendants :
    root:string ->
    status_filter:thread_spawn_edge_status option ->
    (string list, agent_graph_store_error) result;
}

(* ThreadId boundary: Uuid::parse_str accepts hyphenated,
   simple, braced and urn forms in any case, and Display (the
   SQLite bind) is lowercase hyphenated, so the same thread in
   different spellings is one edge key upstream. *)
let thread_id_normalize value =
  let lower = String.lowercase_ascii value in
  let body =
    if String.length lower >= 9 && String.sub lower 0 9 = "urn:uuid:"
    then String.sub value 9 (String.length value - 9)
    else if
      String.length value >= 2 && value.[0] = '{'
      && value.[String.length value - 1] = '}'
    then String.sub value 1 (String.length value - 2)
    else value
  in
  let hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let digits =
    if String.length body = 36 then
      if List.for_all (fun i -> body.[i] = '-') [ 8; 13; 18; 23 ]
      then
        Some
          (String.concat ""
             (List.map
                (fun (a, b) -> String.sub body a b)
                [ (0, 8); (9, 4); (14, 4); (19, 4); (24, 12) ]))
      else None
    else if String.length body = 32 then Some body
    else None
  in
  match digits with
  | Some d when String.for_all hex d ->
      let d = String.lowercase_ascii d in
      String.concat "-"
        [ String.sub d 0 8; String.sub d 8 4; String.sub d 12 4;
          String.sub d 16 4; String.sub d 20 12 ]
  | _ -> value

(* Executed in-memory store with the exact SQL semantics below
   (ON CONFLICT(child) replace, ORDER BY child_thread_id,
   recursive subtree ORDER BY depth, child_thread_id). *)
let memory_agent_graph_store () =
  let edges = ref [] in
  (* (child, parent, status) *)
  let upsert ~parent ~child ~status =
    let parent = thread_id_normalize parent in
    let child = thread_id_normalize child in
    edges :=
      (child, parent, status)
      :: List.filter (fun (c, _, _) -> c <> child) !edges;
    Ok ()
  in
  let set_status ~child ~status =
    let child = thread_id_normalize child in
    edges :=
      List.map
        (fun (c, p, s) -> if c = child then (c, p, status) else (c, p, s))
        !edges;
    Ok ()
  in
  let children_of parent status_filter =
    let parent = thread_id_normalize parent in
    !edges
    |> List.filter (fun (_, p, s) ->
           p = parent
           && (match status_filter with
               | None -> true
               | Some f -> s = f))
    |> List.map (fun (c, _, _) -> c)
    |> List.sort String.compare
  in
  let list_children ~parent ~status_filter =
    Ok (children_of parent status_filter)
  in
  let list_descendants ~root ~status_filter =
    (* WITH RECURSIVE ... UNION ALL: no visited set upstream, so
       a persisted cycle recurses forever there too. *)
    let rec walk depth parents acc =
      let next =
        List.concat_map (fun p -> children_of p status_filter) parents
      in
      match next with
      | [] -> acc
      | _ ->
          walk (depth + 1) next
            (List.map (fun c -> (depth, c)) next @ acc)
    in
    Ok
      (walk 1 [ root ] []
      |> List.sort (fun (d1, c1) (d2, c2) ->
             match compare d1 d2 with 0 -> String.compare c1 c2 | n -> n)
      |> List.map snd)
  in
  {
    upsert_thread_spawn_edge = upsert;
    set_thread_spawn_edge_status = set_status;
    list_thread_spawn_children = list_children;
    list_thread_spawn_descendants = list_descendants;
  }

(* local.rs + state/src/runtime/threads.rs delegation verdicts:
   verbatim SQL and bind order; execute_with_busy_retry on the
   writes; rows decoded via ThreadId::try_from (a malformed id
   is an Internal error at this boundary). *)
let ags_migration_sql =
  "CREATE TABLE thread_spawn_edges (\n\
  \    parent_thread_id TEXT NOT NULL,\n\
  \    child_thread_id TEXT NOT NULL PRIMARY KEY,\n\
  \    status TEXT NOT NULL\n\
   );\n\n\
   CREATE INDEX idx_thread_spawn_edges_parent_status\n\
  \    ON thread_spawn_edges(parent_thread_id, status);"

let ags_upsert_sql =
  "\n\
   INSERT INTO thread_spawn_edges (\n\
  \    parent_thread_id,\n\
  \    child_thread_id,\n\
  \    status\n\
   ) VALUES (?, ?, ?)\n\
   ON CONFLICT(child_thread_id) DO UPDATE SET\n\
  \    parent_thread_id = excluded.parent_thread_id,\n\
  \    status = excluded.status\n\
  \            "

let ags_set_status_sql =
  "UPDATE thread_spawn_edges SET status = ? WHERE child_thread_id = ?"

let ags_insert_if_absent_sql =
  "\n\
   INSERT INTO thread_spawn_edges (\n\
  \    parent_thread_id,\n\
  \    child_thread_id,\n\
  \    status\n\
   ) VALUES (?, ?, ?)\n\
   ON CONFLICT(child_thread_id) DO NOTHING\n\
  \            "

type ags_query_plan = {
  ags_sql : string;
  ags_binds : string list;
  ags_busy_retry : bool;
}

let ags_upsert_plan ~parent ~child ~status =
  {
    ags_sql = ags_upsert_sql;
    ags_binds = [ parent; child; edge_status_to_string (to_state_status status) ];
    ags_busy_retry = true;
  }

let ags_set_status_plan ~child ~status =
  {
    ags_sql = ags_set_status_sql;
    ags_binds = [ edge_status_to_string (to_state_status status); child ];
    ags_busy_retry = true;
  }

(* list_thread_spawn_children_matching: QueryBuilder assembly;
   status bind is status.to_string(), the upsert bind as_ref(). *)
let ags_children_plan ~parent ~status_filter =
  let base =
    "SELECT child_thread_id FROM thread_spawn_edges WHERE parent_thread_id = "
  in
  match status_filter with
  | None ->
      { ags_sql = base ^ "? ORDER BY child_thread_id";
        ags_binds = [ parent ]; ags_busy_retry = false }
  | Some status ->
      {
        ags_sql = base ^ "? AND status = ? ORDER BY child_thread_id";
        ags_binds = [ parent; edge_status_to_string (to_state_status status) ];
        ags_busy_retry = false;
      }

(* list_thread_spawn_descendants_matching: the recursive arm's
   bare `status` resolves to edge.status (subtree has no status
   column). *)
let ags_descendants_plan ~root ~status_filter =
  let head =
    "\n\
     WITH RECURSIVE subtree(child_thread_id, depth) AS (\n\
    \    SELECT child_thread_id, 1\n\
    \    FROM thread_spawn_edges\n\
    \    WHERE parent_thread_id ="
  in
  let tail =
    "\n\
     )\n\
     SELECT child_thread_id\n\
     FROM subtree\n\
     ORDER BY depth ASC, child_thread_id ASC\n\
    \            "
  in
  match status_filter with
  | None ->
      {
        ags_sql =
          head
          ^ " ?\n\
            \    UNION ALL\n\
            \    SELECT edge.child_thread_id, subtree.depth + 1\n\
            \    FROM thread_spawn_edges AS edge\n\
            \    JOIN subtree ON edge.parent_thread_id = \
             subtree.child_thread_id"
          ^ tail;
        ags_binds = [ root ];
        ags_busy_retry = false;
      }
  | Some status ->
      let s = edge_status_to_string (to_state_status status) in
      {
        ags_sql =
          head
          ^ " ? AND status = ?\n\
            \    UNION ALL\n\
            \    SELECT edge.child_thread_id, subtree.depth + 1\n\
            \    FROM thread_spawn_edges AS edge\n\
            \    JOIN subtree ON edge.parent_thread_id = \
             subtree.child_thread_id\n\
            \    WHERE status = ?"
          ^ tail;
        ags_binds = [ root; s; s ];
        ags_busy_retry = false;
      }

(* LocalAgentGraphStore Debug: debug_struct with the sqlite
   field, finish_non_exhaustive. *)
let local_agent_graph_store_debug ~sqlite_debug =
  "LocalAgentGraphStore { sqlite: " ^ sqlite_debug ^ ", .. }"

(* ================================================================== *)
(* 3. utils/model-facing-id (lib.rs). Salt + shuffled decimal IDs:   *)
(*    000-999, then 001000-999999, ... Four-round Feistel with       *)
(*    BLAKE3 and cycle-walking; u64 values carried as int64 bits.    *)
(* ================================================================== *)

let mf_version = 1l
let mf_group_size = 1000L

type model_facing_id = {
  mf_salt : string;
  mf_ordinal : int64;
  mf_value : int64;
}

let mf_decimal_width value =
  (* (checked_ilog10().unwrap_or(0) + 1).next_multiple_of(3) *)
  let rec digits v n =
    if Int64.unsigned_compare v 10L < 0 then n
    else digits (Int64.unsigned_div v 10L) (n + 1)
  in
  let d = digits value 1 in
  ((d + 2) / 3) * 3

let mf_padded_digits value =
  let width = mf_decimal_width value in
  let digits =
    if value = 0L then "0"
    else
      let buf = Buffer.create 20 in
      let rec go v =
        if v <> 0L then begin
          go (Int64.unsigned_div v 10L);
          Buffer.add_char buf
            (Char.chr
               (Char.code '0'
               + Int64.to_int (Int64.unsigned_rem v 10L)))
        end
      in
      go value;
      Buffer.contents buf
  in
  String.make (width - String.length digits) '0' ^ digits

let mf_display id = id.mf_salt ^ mf_padded_digits id.mf_value
let mf_digits id = mf_padded_digits id.mf_value

type mf_generator_state = {
  mf_state_version : int32;
  mf_state_seed : int64;
  mf_state_salt : string;
  mf_state_next_ordinal : int64;
}

let mf_state_new ~version ~seed ~salt ~next_ordinal =
  {
    mf_state_version = version;
    mf_state_seed = seed;
    mf_state_salt = salt;
    mf_state_next_ordinal = next_ordinal;
  }

type mf_restore_error =
  | Unsupported_version of int32
  | Invalid_salt

let mf_restore_error_display = function
  | Unsupported_version v ->
      Printf.sprintf "unsupported model-facing ID generator version %ld" v
  | Invalid_salt -> "a model ID salt must be nonempty"

(* permute: smallest balanced Feistel domain covering the pool;
   seed, pool index and round occupy 17 bytes, pool width fixes
   the right half's length. Input encoding is snapshot format. *)
let mf_permute ~seed ~pool_start ~pool_end ~ordinal =
  let size = Int64.add (Int64.sub pool_end pool_start) 1L in
  let bits =
    (* u64::BITS - (size - 1).leading_zeros() *)
    let x = Int64.sub size 1L in
    let rec lz i =
      if i < 0 then 64
      else if Int64.logand x (Int64.shift_left 1L i) <> 0L then 63 - i
      else lz (i - 1)
    in
    64 - lz 63
  in
  let half_bits = (bits + 1) / 2 in
  let half_mask =
    if half_bits >= 64 then -1L
    else Int64.sub (Int64.shift_left 1L half_bits) 1L
  in
  let input_len = 17 + ((half_bits + 7) / 8) in
  let input = Bytes.make 25 '\000' in
  let put_le offset v =
    for k = 0 to 7 do
      Bytes.set input (offset + k)
        (Char.chr
           (Int64.to_int
              (Int64.logand (Int64.shift_right_logical v (8 * k)) 0xffL)))
    done
  in
  put_le 0 seed;
  put_le 8 (Int64.unsigned_div pool_start mf_group_size);
  let slot = ref (Int64.sub ordinal pool_start) in
  let result = ref None in
  while !result = None do
    let left = ref (Int64.shift_right_logical !slot half_bits) in
    let right = ref (Int64.logand !slot half_mask) in
    for round = 0 to 3 do
      Bytes.set input 16 (Char.chr round);
      put_le 17 !right;
      let hash =
        Blake3.hash (Bytes.sub_string input 0 input_len)
      in
      let f =
        let acc = ref 0L in
        for k = 7 downto 0 do
          acc :=
            Int64.logor (Int64.shift_left !acc 8)
              (Int64.of_int (Char.code hash.[k]))
        done;
        Int64.logand !acc half_mask
      in
      let new_right = Int64.logxor !left f in
      left := !right;
      right := new_right
    done;
    slot := Int64.logor (Int64.shift_left !left half_bits) !right;
    if Int64.unsigned_compare !slot size < 0 then
      result := Some (Int64.add pool_start !slot)
  done;
  match !result with Some v -> v | None -> assert false

type mf_generator = { mutable mf_gen_state : mf_generator_state }

(* starting_at: assert nonempty salt (panic wording verbatim);
   derived seed = first 8 XOF bytes of BLAKE3(seed_le || salt). *)
let mf_generator_starting_at ~seed ~salt ~next_ordinal =
  if salt = "" then invalid_arg "a model ID salt must be nonempty";
  let seed_bytes = Bytes.make 8 '\000' in
  for k = 0 to 7 do
    Bytes.set seed_bytes k
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical seed (8 * k)) 0xffL)))
  done;
  let xof = Blake3.hash_xof (Bytes.to_string seed_bytes ^ salt) 8 in
  let derived = ref 0L in
  for k = 7 downto 0 do
    derived :=
      Int64.logor (Int64.shift_left !derived 8)
        (Int64.of_int (Char.code xof.[k]))
  done;
  {
    mf_gen_state =
      mf_state_new ~version:mf_version ~seed:!derived ~salt ~next_ordinal;
  }

let mf_generator_new ~seed ~salt =
  mf_generator_starting_at ~seed ~salt ~next_ordinal:0L

(* fetch_next: pool walk 0..=999, 1000..=999999, ...; final pool
   ends at u64::MAX; ordinal wraps to zero after exhaustion
   (tracing::error wording kept as the wrap marker). *)
let mf_wrap_log_message =
  "model-facing ID generator exhausted all u64 values and wrapped to zero"

let mf_fetch_next gen =
  let ordinal = gen.mf_gen_state.mf_state_next_ordinal in
  let pool_start = ref 0L in
  let pool_end = ref (Int64.sub mf_group_size 1L) in
  while Int64.unsigned_compare ordinal !pool_end > 0 do
    let start = Int64.add !pool_end 1L in
    let last =
      (* start.checked_mul(GROUP_SIZE).map_or(MAX, |end| end - 1) *)
      if
        Int64.unsigned_compare start
          (Int64.unsigned_div (-1L) mf_group_size)
        > 0
      then -1L
      else Int64.sub (Int64.mul start mf_group_size) 1L
    in
    pool_start := start;
    pool_end := last
  done;
  let id =
    mf_permute ~seed:gen.mf_gen_state.mf_state_seed ~pool_start:!pool_start
      ~pool_end:!pool_end ~ordinal
  in
  gen.mf_gen_state <-
    {
      gen.mf_gen_state with
      mf_state_next_ordinal = Int64.add ordinal 1L;
    };
  {
    mf_salt = gen.mf_gen_state.mf_state_salt;
    mf_ordinal = ordinal;
    mf_value = id;
  }

let mf_next_ordinal gen = gen.mf_gen_state.mf_state_next_ordinal
let mf_snapshot gen = gen.mf_gen_state

let mf_restore state =
  if state.mf_state_version <> mf_version then
    Error (Unsupported_version state.mf_state_version)
  else if state.mf_state_salt = "" then Error Invalid_salt
  else Ok { mf_gen_state = state }

let mf_state_id_at state ordinal =
  match mf_restore { state with mf_state_next_ordinal = ordinal } with
  | Error e -> Error e
  | Ok gen -> Ok (mf_fetch_next gen)

(* Serde shapes: ModelFacingId {salt, ordinal, value} in
   declaration order; generator state {version, seed, salt,
   next_ordinal}. u64 fields print unsigned. *)
let mf_u64_json v =
  if Int64.compare v 0L >= 0 then J.int64 v
  else
    J.Num
      (Int64.to_string (Int64.unsigned_div v 10L)
      ^ string_of_int (Int64.to_int (Int64.unsigned_rem v 10L)))

let mf_id_to_json id =
  J.obj
    [
      ("salt", J.str id.mf_salt);
      ("ordinal", mf_u64_json id.mf_ordinal);
      ("value", mf_u64_json id.mf_value);
    ]

let mf_state_to_json state =
  J.obj
    [
      ("version", J.Num (Int32.to_string state.mf_state_version));
      ("seed", mf_u64_json state.mf_state_seed);
      ("salt", J.str state.mf_state_salt);
      ("next_ordinal", mf_u64_json state.mf_state_next_ordinal);
    ]

(* ================================================================== *)
(* 4. utils/model-facing-id environment.rs.                          *)
(* ================================================================== *)

type registered_environment_id = string

let registered_environment_id_new id = id
let registered_environment_id_as_str id = id
let registered_environment_id_to_json id = J.str id

type model_environment_id = int64

let model_environment_id_prefix = "env"

let model_environment_id_display id =
  model_environment_id_prefix ^ mf_padded_digits id

let model_environment_id_of_model_facing_id id = id.mf_value

(* FromStr: strip the 3-byte prefix, parse u64 (a leading '+'
   parses in Rust), then require ASCII-case-insensitive equality
   with the canonical display, which rejects leading zeros,
   '+' and padding while accepting an upper-case prefix. *)
let model_environment_id_of_string value =
  let invalid = "expected a model environment name such as env731" in
  if String.length value < 3 then Error invalid
  else
    let digits = String.sub value 3 (String.length value - 3) in
    let digits =
      if String.length digits > 0 && digits.[0] = '+' then
        String.sub digits 1 (String.length digits - 1)
      else digits
    in
    let parsed =
      if digits = "" then None
      else
        let acc = ref (Some 0L) in
        String.iter
          (fun c ->
            match !acc with
            | None -> ()
            | Some v ->
                if c < '0' || c > '9' then acc := None
                else
                  let d = Int64.of_int (Char.code c - Char.code '0') in
                  (* checked mul/add against u64::MAX *)
                  if
                    Int64.unsigned_compare v
                      (Int64.unsigned_div (Int64.sub (-1L) d) 10L)
                    > 0
                  then acc := None
                  else acc := Some (Int64.add (Int64.mul v 10L) d))
          digits;
        !acc
    in
    match parsed with
    | None -> Error invalid
    | Some id ->
        if
          String.lowercase_ascii value
          = String.lowercase_ascii (model_environment_id_display id)
        then Ok id
        else Error invalid

(* ================================================================== *)
(* 5. utils/model-facing-id bindings.rs. ModelIdKind is the trait    *)
(*    (PREFIX, Key, Alias, from_parts); here a kind is its prefix     *)
(*    plus the key's JSON encoding.                                  *)
(* ================================================================== *)

(* serde_json Value::sort_all_objects, recursively. *)
let rec mf_sort_all_objects = function
  | J.Obj fields ->
      J.Obj
        (fields
        |> List.map (fun (k, v) -> (k, mf_sort_all_objects v))
        |> List.sort (fun (a, _) (b, _) -> String.compare a b))
  | J.Arr xs -> J.Arr (List.map mf_sort_all_objects xs)
  | other -> other

type model_id_key = { mik_kind : string; mik_key : string }

let model_id_key_new ~kind key_json =
  { mik_kind = kind; mik_key = J.to_string (mf_sort_all_objects key_json) }

type model_id_map = {
  mim_initial : mf_generator_state;
  mutable mim_keys : string list;
}

let model_id_map_new ~seed ~kind =
  {
    mim_initial = mf_snapshot (mf_generator_new ~seed ~salt:kind);
    mim_keys = [];
  }

let model_id_map_lookup map key =
  let rec position i = function
    | [] -> None
    | k :: rest -> if k = key then Some i else position (i + 1) rest
  in
  match position 0 map.mim_keys with
  | None -> Ok None
  | Some ordinal -> (
      match mf_state_id_at map.mim_initial (Int64.of_int ordinal) with
      | Ok id -> Ok (Some id)
      | Error e -> Error e)

let model_id_key_lookup key maps =
  match
    List.find_opt (fun map -> map.mim_initial.mf_state_salt = key.mik_kind) maps
  with
  | None -> Ok None
  | Some map -> model_id_map_lookup map key.mik_key

(* get_or_assign: seed is consumed only on the first write to a
   namespace; later IDs follow insertion order. The maps vector
   is mutated in place upstream; here the (possibly extended)
   list is returned with the ID. *)
let model_id_key_get_or_assign key maps ~seed =
  let existing =
    List.find_opt (fun map -> map.mim_initial.mf_state_salt = key.mik_kind) maps
  in
  let map, maps =
    match existing with
    | Some map -> (map, maps)
    | None ->
        let map = model_id_map_new ~seed:(seed ()) ~kind:key.mik_kind in
        (map, maps @ [ map ])
  in
  match model_id_map_lookup map key.mik_key with
  | Error e -> Error e
  | Ok (Some id) -> Ok (id, maps)
  | Ok None -> (
      match
        mf_state_id_at map.mim_initial
          (Int64.of_int (List.length map.mim_keys))
      with
      | Error e -> Error e
      | Ok id ->
          map.mim_keys <- map.mim_keys @ [ key.mik_key ];
          Ok (id, maps))

let model_id_map_to_json map =
  J.obj
    [
      ("initial", mf_state_to_json map.mim_initial);
      ("keys", J.arr (List.map J.str map.mim_keys));
    ]
