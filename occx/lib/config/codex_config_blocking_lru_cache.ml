(* Blocking LRU cache, SHA-1 cache-key digest, elapsed
   duration formatting, and OSS provider readiness: the
   utils/cache, utils/elapsed and utils/oss crate bodies,
   which earlier config rounds only met through injected
   cache/clock/provider facts.

   Upstream correspondence (baseline 52baeae):
   - utils/cache/src/lib.rs (167 lines): BlockingLruCache
     over lru::LruCache (Cargo.lock lru 0.18.2) behind a
     Tokio mutex; calls outside a Tokio runtime are no-ops;
     get_or_init over Arc<OnceLock<V>> cells initializing
     outside the global cache lock; sha1_digest.
   - utils/elapsed/src/lib.rs (71 lines): format_duration.
   - utils/oss/src/lib.rs (114 lines):
     get_default_model_for_oss_provider,
     ensure_oss_provider_ready, with the lmstudio/ollama
     default-model constants and the model-provider-info
     provider ids they key on.

   Tokio runtime presence, block_in_place and the provider
   HTTP readiness probes are injected/modelled as state,
   exactly as upstream splits the runtime from the cache
   decisions; nothing here touches the network or a real
   runtime (hard instruction to 2026-12-24 07:36 CST:
   transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): io error shape from
   Codex_config_home_directory, provider-id spellings follow
   Codex_config_model_provider.  ococ has no runtime-gated
   blocking LRU, no OnceLock-cell cache initialization, no
   elapsed formatter with these arms and no OSS provider
   readiness gate; those are new, transcribed from upstream.
   SHA-1 is written out here (ococ sqrequest carries SHA-256
   shapes only in this track).  照抄登记: provider ids and
   default model names, error wordings and kinds, duration
   format arms live in code only. *)

module Home = Codex_config_home_directory

let blocking_lru_cache_coverage =
  [ ("LruCache core",
     "get promotes, put returns previous, eviction drops LRU");
    ("BlockingLruCache runtime gate",
     "outside a Tokio runtime every call is a no-op");
    ("get_or_insert_with / get_or_try_insert_with",
     "compute-on-miss, failure never cached");
    ("with_mut disabled arm",
     "callback runs over a fresh unbounded cache");
    ("get_or_init OnceLock cells",
     "init outside the lock, evicted cell re-initializes");
    ("sha1_digest", "20-byte SHA-1 over the input bytes");
    ("format_duration", "ms / two-decimal s / m ss arms");
    ("OSS provider readiness",
     "default models, base_url gate, setup-error wrapping") ]

type io_error = Home.io_error

(* ---------- lru::LruCache core (lru 0.18.2 semantics) ---------- *)

(* Entries are kept most-recently-used first, matching
   LruCache::iter order upstream.  Capacity None is
   LruCache::unbounded. *)
type ('key, 'value) lru_cache = {
  lru_capacity : int option;
  mutable lru_entries : ('key * 'value) list;
}

let lru_new capacity =
  (* NonZeroUsize upstream: capacity is at least 1 *)
  { lru_capacity = Some (max 1 capacity); lru_entries = [] }

let lru_unbounded () = { lru_capacity = None; lru_entries = [] }
let lru_len cache = List.length cache.lru_entries
let lru_is_empty cache = cache.lru_entries = []

let lru_cap cache =
  match cache.lru_capacity with Some capacity -> Some capacity | None -> None

let lru_iter cache = cache.lru_entries

let lru_contains cache key =
  List.exists (fun (entry_key, _) -> entry_key = key) cache.lru_entries

(* get promotes the entry to most-recently-used. *)
let lru_get cache key =
  match List.find_opt (fun (entry_key, _) -> entry_key = key) cache.lru_entries with
  | None -> None
  | Some ((_, value) as entry) ->
      cache.lru_entries <-
        entry
        :: List.filter
             (fun (entry_key, _) -> entry_key <> key)
             cache.lru_entries;
      Some value

(* peek reads without promoting (lru crate surface the
   blocking wrapper does not expose, kept for goldens). *)
let lru_peek cache key =
  match List.find_opt (fun (entry_key, _) -> entry_key = key) cache.lru_entries with
  | None -> None
  | Some (_, value) -> Some value

(* put inserts/promotes and returns the previous value for
   the key; inserting a new key at capacity evicts the
   least-recently-used entry, whose value is dropped (not
   returned). *)
let lru_put cache key value =
  let previous = lru_peek cache key in
  let rest =
    List.filter (fun (entry_key, _) -> entry_key <> key) cache.lru_entries
  in
  let entries = (key, value) :: rest in
  let entries =
    match cache.lru_capacity with
    | None -> entries
    | Some capacity ->
        let rec trim kept count = function
          | [] -> List.rev kept
          | _ when count >= capacity -> List.rev kept
          | entry :: tail -> trim (entry :: kept) (count + 1) tail
        in
        trim [] 0 entries
  in
  cache.lru_entries <- entries;
  previous

(* pop removes and returns the entry; clear drops all. *)
let lru_pop cache key =
  let previous = lru_peek cache key in
  cache.lru_entries <-
    List.filter (fun (entry_key, _) -> entry_key <> key) cache.lru_entries;
  previous

let lru_clear cache = cache.lru_entries <- []

(* ---------- BlockingLruCache (utils/cache) ---------- *)

(* runtime_available models Handle::try_current().is_ok();
   lock_if_runtime additionally wraps blocking_lock in
   block_in_place upstream.  With no runtime, lock_if_runtime
   is None and every operation degrades as transcribed. *)
type ('key, 'value) blocking_lru_cache = {
  blocking_inner : ('key, 'value) lru_cache;
  mutable blocking_runtime_available : bool;
}

let blocking_lru_new capacity =
  { blocking_inner = lru_new capacity; blocking_runtime_available = true }

let blocking_lru_with_runtime capacity runtime_available =
  { blocking_inner = lru_new capacity;
    blocking_runtime_available = runtime_available }

(* try_with_capacity: zero capacity builds nothing. *)
let blocking_lru_try_with_capacity capacity =
  if capacity = 0 then None else Some (blocking_lru_new capacity)

let blocking_lock cache =
  if cache.blocking_runtime_available then Some cache.blocking_inner
  else None

(* get_or_insert_with: hit returns the cached clone without
   calling the factory; miss computes, inserts a clone and
   returns the computed value.  Disabled: the factory runs
   on every call and nothing is stored. *)
let blocking_get_or_insert_with cache key factory =
  match blocking_lock cache with
  | Some inner -> (
      match lru_get inner key with
      | Some value -> value
      | None ->
          let value = factory () in
          ignore (lru_put inner key value);
          value)
  | None -> factory ()

(* get_or_try_insert_with: a factory error propagates and is
   never inserted; the disabled arm just runs the factory. *)
let blocking_get_or_try_insert_with cache key factory =
  match blocking_lock cache with
  | Some inner -> (
      match lru_get inner key with
      | Some value -> Ok value
      | None -> (
          match factory () with
          | Error error -> Error error
          | Ok value ->
              ignore (lru_put inner key value);
              Ok value))
  | None -> factory ()

let blocking_get cache key =
  match blocking_lock cache with
  | Some inner -> lru_get inner key
  | None -> None

(* insert/remove return the previous entry, or None when
   disabled (the value is dropped, never stored). *)
let blocking_insert cache key value =
  match blocking_lock cache with
  | Some inner -> lru_put inner key value
  | None -> None

let blocking_remove cache key =
  match blocking_lock cache with
  | Some inner -> lru_pop inner key
  | None -> None

let blocking_clear cache =
  match blocking_lock cache with
  | Some inner -> lru_clear inner
  | None -> ()

(* with_mut: disabled runs the callback over a fresh
   unbounded cache that is discarded afterwards, so writes
   inside the callback never reach the real cache. *)
let blocking_with_mut cache callback =
  match blocking_lock cache with
  | Some inner -> callback inner
  | None -> callback (lru_unbounded ())

(* ---------- get_or_init over OnceLock cells ---------- *)

type 'value once_cell = { mutable once_value : 'value option }

let once_cell_new () = { once_value = None }
let once_cell_get cell = cell.once_value

let once_cell_get_or_init cell factory =
  match cell.once_value with
  | Some value -> value
  | None ->
      let value = factory () in
      cell.once_value <- Some value;
      value

(* get_or_init: the cell is fetched/inserted under the cache
   lock, then initialized outside it (block_in_place +
   OnceLock::get_or_init upstream), so other keys stay
   available during a slow initialization.  An in-flight
   entry can be evicted and a fresh cell initialized again
   for the same key, so factories must be deterministic;
   the evicted initializer still returns its own value. *)
let blocking_get_or_init cache key factory =
  let cell =
    blocking_get_or_insert_with cache key (fun () -> once_cell_new ())
  in
  match once_cell_get cell with
  | Some value -> value
  | None -> once_cell_get_or_init cell factory

(* State-transition model of the upstream initialization
   test: capacity 2, "hot" resident; "busy" initialization
   in flight (cell inserted, value unset) while "hot" is
   read and "other" initializes, evicting the busy cell; a
   second "busy" call initializes a fresh resident cell;
   the original initializer then completes with its value.
   Resident order afterwards is MRU-first [busy; other]. *)
let get_or_init_eviction_trace () =
  let cache = blocking_lru_new 2 in
  let hot = blocking_get_or_init cache "hot" (fun () -> 3) in
  let busy_cell =
    blocking_get_or_insert_with cache "busy" (fun () -> once_cell_new ())
  in
  let hot_again = blocking_get_or_init cache "hot" (fun () -> -1) in
  let other = blocking_get_or_init cache "other" (fun () -> 5) in
  let busy_resident = blocking_get cache "busy" in
  let busy_second = blocking_get_or_init cache "busy" (fun () -> 7) in
  let busy_first = once_cell_get_or_init busy_cell (fun () -> 7) in
  let resident =
    blocking_with_mut cache (fun inner ->
        List.map
          (fun (key, cell) -> (key, once_cell_get cell))
          (lru_iter inner))
  in
  (hot, hot_again, other, busy_resident, busy_second, busy_first, resident)

(* ---------- sha1_digest (utils/cache, sha1 crate) ---------- *)

(* SHA-1 (FIPS 180-1) written out over Int32 words: content
   cache keys upstream, 20-byte digest. *)
let sha1_digest input =
  let length = String.length input in
  let bit_length = Int64.mul (Int64.of_int length) 8L in
  let padded_length =
    let with_marker = length + 1 in
    let rem = with_marker mod 64 in
    let zeros = if rem <= 56 then 56 - rem else 120 - rem in
    with_marker + zeros + 8
  in
  let padded = Bytes.make padded_length '\x00' in
  Bytes.blit_string input 0 padded 0 length;
  Bytes.set padded length '\x80';
  for index = 0 to 7 do
    let shift = 56 - (index * 8) in
    Bytes.set padded (padded_length - 8 + index)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_length shift)
               0xffL)))
  done;
  let h =
    Array.of_list
      [ 0x67452301l; 0xEFCDAB89l; 0x98BADCFEl; 0x10325476l; 0xC3D2E1F0l ]
  in
  let rotate_left value bits =
    Int32.logor (Int32.shift_left value bits)
      (Int32.shift_right_logical value (32 - bits))
  in
  let word_at offset =
    let byte index = Int32.of_int (Char.code (Bytes.get padded (offset + index))) in
    Int32.logor (Int32.shift_left (byte 0) 24)
      (Int32.logor (Int32.shift_left (byte 1) 16)
         (Int32.logor (Int32.shift_left (byte 2) 8) (byte 3)))
  in
  let block_count = padded_length / 64 in
  for block = 0 to block_count - 1 do
    let w = Array.make 80 0l in
    for index = 0 to 15 do
      w.(index) <- word_at ((block * 64) + (index * 4))
    done;
    for index = 16 to 79 do
      w.(index) <-
        rotate_left
          (Int32.logxor w.(index - 3)
             (Int32.logxor w.(index - 8)
                (Int32.logxor w.(index - 14) w.(index - 16))))
          1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) in
    for index = 0 to 79 do
      let f, k =
        if index < 20 then
          ( Int32.logor (Int32.logand !b !c)
              (Int32.logand (Int32.lognot !b) !d),
            0x5A827999l )
        else if index < 40 then
          (Int32.logxor !b (Int32.logxor !c !d), 0x6ED9EBA1l)
        else if index < 60 then
          ( Int32.logor (Int32.logand !b !c)
              (Int32.logor (Int32.logand !b !d) (Int32.logand !c !d)),
            0x8F1BBCDCl )
        else (Int32.logxor !b (Int32.logxor !c !d), 0xCA62C1D6l)
      in
      let temp =
        Int32.add (rotate_left !a 5)
          (Int32.add f (Int32.add !e (Int32.add k w.(index))))
      in
      e := !d;
      d := !c;
      c := rotate_left !b 30;
      b := !a;
      a := temp
    done;
    h.(0) <- Int32.add h.(0) !a;
    h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c;
    h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e
  done;
  let digest = Bytes.make 20 '\x00' in
  Array.iteri
    (fun index word ->
      for byte = 0 to 3 do
        Bytes.set digest ((index * 4) + byte)
          (Char.chr
             (Int32.to_int
                (Int32.logand
                   (Int32.shift_right_logical word (24 - (byte * 8)))
                   0xffl)))
      done)
    h;
  Bytes.to_string digest

let sha1_hex input =
  let digest = sha1_digest input in
  let buffer = Buffer.create 40 in
  String.iter
    (fun byte -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code byte)))
    digest;
  Buffer.contents buffer

(* ---------- format_duration (utils/elapsed) ---------- *)

(* duration.as_millis() as i64: sub-millisecond remainder
   truncates, and a millis count beyond i64 wraps in the
   cast upstream. *)
let duration_millis_of_secs_nanos secs nanos =
  Int64.add (Int64.mul secs 1000L) (Int64.of_int (nanos / 1_000_000))

(* Arms: < 1s "{millis}ms"; < 60s "{sec:.2}s" (59_999ms
   rounds to "60.00s"); >= 60s "{min}m {sec:02}s" with
   minutes unbounded (3_601_000ms is "60m 01s", no hour
   arm).  Negative millis cannot arise from a Duration but
   the helper's first arm would render them as-is. *)
let format_elapsed_millis millis =
  if millis < 1000L then Printf.sprintf "%Ldms" millis
  else if millis < 60_000L then
    Printf.sprintf "%.2fs" (Int64.to_float millis /. 1000.0)
  else
    let minutes = Int64.div millis 60_000L in
    let seconds = Int64.div (Int64.rem millis 60_000L) 1000L in
    Printf.sprintf "%Ldm %02Lds" minutes seconds

let format_duration_secs_nanos secs nanos =
  format_elapsed_millis (duration_millis_of_secs_nanos secs nanos)

(* ---------- OSS provider readiness (utils/oss) ---------- *)

let lmstudio_oss_provider_id = "lmstudio"
let ollama_oss_provider_id = "ollama"
let lmstudio_default_oss_model = "openai/gpt-oss-20b"
let ollama_default_oss_model = "gpt-oss:20b"

let get_default_model_for_oss_provider provider_id =
  if provider_id = lmstudio_oss_provider_id then
    Some lmstudio_default_oss_model
  else if provider_id = ollama_oss_provider_id then
    Some ollama_default_oss_model
  else None

type oss_provider_facts = {
  oss_provider_present : bool;
  oss_base_url : string option;
}

type oss_readiness_ops = {
  lmstudio_ensure_ready :
    string option -> string -> (unit, io_error) result;
  ollama_connect : string -> (string, io_error) result;
      (* yields a client token *)
  ollama_ensure_responses_supported :
    string -> (unit, io_error) result;
  ollama_ensure_ready :
    string option -> string -> (unit, io_error) result;
}

let oss_setup_error error =
  Home.io_error Home.Kind_other
    (Printf.sprintf "OSS setup failed: %s" error.Home.message)

(* ensure_oss_provider_ready order, transcribed with its
   asymmetry: the base_url closure reports a missing
   provider as NotFound and a missing base_url as
   InvalidData.  LM Studio maps that error through
   setup_error and returns early (single prefix); Ollama
   returns it bare, because connection/version errors are
   reported before model setup.  Readiness failures proper
   are wrapped once by the outer setup_error map.  An
   unknown provider id is Ok without ever evaluating the
   base_url gate.  Ollama order: connect, responses-support
   check, then ensure ready. *)
let ensure_oss_provider_ready ops provider_id provider model =
  let base_url () =
    if not provider.oss_provider_present then
      Error
        (Home.io_error Home.Kind_not_found
           (Printf.sprintf "Built-in provider %s not found" provider_id))
    else
      match provider.oss_base_url with
      | Some url -> Ok url
      | None ->
          Error
            (Home.io_error Home.Kind_invalid_input
               "oss provider must have a base_url")
  in
  let wrap result =
    match result with
    | Ok () -> Ok ()
    | Error error -> Error (oss_setup_error error)
  in
  if provider_id = lmstudio_oss_provider_id then
    match base_url () with
    | Error error -> Error (oss_setup_error error)
    | Ok url -> wrap (ops.lmstudio_ensure_ready model url)
  else if provider_id = ollama_oss_provider_id then
    match base_url () with
    | Error error -> Error error
    | Ok url -> (
        (* connect and the responses-support check use ?
           inside the arm: their errors also return bare,
           only the final ensure-ready result is wrapped *)
        match ops.ollama_connect url with
        | Error error -> Error error
        | Ok client -> (
            match ops.ollama_ensure_responses_supported client with
            | Error error -> Error error
            | Ok () -> wrap (ops.ollama_ensure_ready model client)))
  else Ok ()

let blocking_lru_cache_remaining_long_tail =
  [ "Tokio runtime detection, block_in_place and mutex \
     contention behind the runtime_available flag; \
     concurrent same-key initialization waits modelled as \
     state transitions, not threads";
    "lru crate resize/peek_lru/iter-reverse surfaces the \
     blocking wrapper never exposes (crate golden)";
    "lmstudio/ollama HTTP readiness probes behind the \
     injected ops (provider track); HttpClientFactory \
     proxy policy construction" ]
