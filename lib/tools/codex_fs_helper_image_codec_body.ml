(* fs-helper + image codec body semantics (tools side, round
   12): the interpreter-adjacent host bodies beneath round 9's
   live objects, round 10's wiring and round 11's execution
   machines -- the fs sandbox helper protocol/serve loop/pool
   and the prompt-image codec cache/data-url/sanitizer bodies,
   transcribed 1:1 as pure steps over injected results.
   Nothing is spawned, opened, decoded or encoded here (hard
   rule to 2026-12-24 07:36 CST).

   Upstream, by section:
   1. exec-server/src/fs_helper.rs -- FsHelperRequest/Payload/
      Response wire, is_read_only, expect_* , run_direct_request
      defaults, metadata batch, map_fs_error.
   2. exec-server/src/fs_helper_main.rs -- serve loop, Linux
      mount handshake, reusable rule, fd/handle handoff.
   3. exec-server/src/fs_helper_pool.rs -- HelperPool slots,
      LRU reserve/checkout/admit, capacity budget, try_read.
   4. utils/image/src/lib.rs -- cache key/resolve/cost/evict,
      data-url parse/decode caps, header dimensions, legacy
      prepare/encode bodies.
   5. utils/image/src/sanitizer.rs + error.rs -- sanitizer
      stage order, ICC conversion gate, error wording/class.

   ococ reuse: Codex_json and Codex_image_decision (format,
   preserve, resize math) reused unchanged; ococ
   lib/image_resize.ml (ffmpeg engine, opencode shapes) and
   lib/sqlite_store.ml are not reused for codec/helper bodies,
   per the reuse criterion. *)

module Json = Codex_json
module Decision = Codex_image_decision

(* ============================================================ *)
(* 1. fs_helper.rs wire                                         *)
(* ============================================================ *)

let codex_fs_helper_arg1 = "--codex-run-as-fs-helper"

(* FsHelperRequest: serde tag="operation" content="params".
   Operation spellings are the exec-server method names,
   except the two capability operations. *)
type helper_operation =
  | Load_capability_discoveries
  | Discover_capability_roots
  | Fs_open
  | Fs_read_file
  | Fs_write_file
  | Fs_create_directory
  | Fs_get_metadata
  | Fs_get_metadata_batch
  | Fs_canonicalize
  | Fs_read_directory
  | Fs_walk
  | Fs_remove
  | Fs_copy
  | Plugin_changed_during_discovery (* payload-only *)

let operation_name = function
  | Load_capability_discoveries -> "capabilities/loadDiscoveries"
  | Discover_capability_roots -> "capabilityRoots/discoverV1"
  | Fs_open -> "fs/open"
  | Fs_read_file -> "fs/readFile"
  | Fs_write_file -> "fs/writeFile"
  | Fs_create_directory -> "fs/createDirectory"
  | Fs_get_metadata -> "fs/getMetadata"
  | Fs_get_metadata_batch -> "fs/getMetadataBatch"
  | Fs_canonicalize -> "fs/canonicalize"
  | Fs_read_directory -> "fs/readDirectory"
  | Fs_walk -> "fs/walk"
  | Fs_remove -> "fs/remove"
  | Fs_copy -> "fs/copy"
  | Plugin_changed_during_discovery -> "capabilities/pluginChanged"

let operation_of_name name =
  List.find_opt
    (fun op -> operation_name op = name)
    [ Load_capability_discoveries; Discover_capability_roots; Fs_open;
      Fs_read_file; Fs_write_file; Fs_create_directory; Fs_get_metadata;
      Fs_get_metadata_batch; Fs_canonicalize; Fs_read_directory; Fs_walk;
      Fs_remove; Fs_copy; Plugin_changed_during_discovery ]

(* is_read_only: only replayable reads share a helper; handle
   transfers (Open) and every mutation stay one-shot. *)
let is_read_only = function
  | Fs_read_file | Fs_read_directory | Fs_get_metadata
  | Fs_get_metadata_batch | Fs_canonicalize | Fs_walk
  | Load_capability_discoveries | Discover_capability_roots ->
      true
  | Fs_open | Fs_write_file | Fs_create_directory | Fs_remove | Fs_copy
  | Plugin_changed_during_discovery ->
      false

(* Request/response envelopes: {"operation":..,"params":..},
   {"status":"ok","payload":{"operation":..,"response":..}},
   {"status":"error","payload":{code,message}}. Paths travel
   as file: PathUris, never host paths; params keep their
   sandbox field (null when unset). *)
let encode_request operation params =
  Json.Object
    [ ("operation", Json.String (operation_name operation));
      ("params", params) ]

let encode_ok operation response =
  Json.Object
    [ ("status", Json.String "ok");
      ( "payload",
        Json.Object
          [ ("operation", Json.String (operation_name operation));
            ("response", response) ] ) ]

let encode_error ~code ~message =
  Json.Object
    [ ("status", Json.String "error");
      ( "payload",
        Json.Object
          [ ("code", Json.Int code); ("message", Json.String message) ] ) ]

type decoded_response =
  | Resp_ok of helper_operation * Json.t
  | Resp_error of int * string
  | Resp_malformed of string

let decode_response json =
  match Json.member "status" json with
  | Some (Json.String "ok") -> (
      match Json.member "payload" json with
      | Some payload -> (
          match Json.member "operation" payload with
          | Some (Json.String name) -> (
              match operation_of_name name with
              | Some op ->
                  let response =
                    Option.value (Json.member "response" payload)
                      ~default:Json.Null
                  in
                  Resp_ok (op, response)
              | None -> Resp_malformed ("unknown operation: " ^ name))
          | _ -> Resp_malformed "missing operation")
      | None -> Resp_malformed "missing payload")
  | Some (Json.String "error") -> (
      match Json.member "payload" json with
      | Some payload ->
          let code =
            Option.value (Option.bind (Json.member "code" payload) Json.to_int_opt)
              ~default:0
          in
          let message =
            Option.value
              (Option.bind (Json.member "message" payload) Json.to_string_opt)
              ~default:""
          in
          Resp_error (code, message)
      | None -> Resp_malformed "missing payload")
  | _ -> Resp_malformed "missing status"

(* expect_*: exact operation match or internal_error
   "unexpected fs sandbox helper response: expected {e}, got
   {a}". PluginChangedDuringDiscovery is Ok-shaped on the
   wire and only expect_capability_discoveries maps it to
   DiscoveryError::PluginChanged; every other expect_* sees
   it as an unexpected operation. *)
let unexpected_response ~expected ~actual =
  Printf.sprintf
    "unexpected fs sandbox helper response: expected %s, got %s"
    (operation_name expected) (operation_name actual)

type expect_outcome =
  | Expect_ok of Json.t
  | Expect_plugin_changed
  | Expect_unexpected of string

let expect_operation ~expected actual response =
  match (expected, actual) with
  | Load_capability_discoveries, Plugin_changed_during_discovery ->
      Expect_plugin_changed
  | _ when expected = actual -> Expect_ok response
  | _ -> Expect_unexpected (unexpected_response ~expected ~actual)

(* map_fs_error: NotFound -> not_found, InvalidInput |
   PermissionDenied -> invalid_request, everything else ->
   internal_error; the io error Display is the message. *)
type fs_error_kind =
  | Not_found
  | Invalid_input
  | Permission_denied
  | Other_io of string

type rpc_error_class = Rpc_not_found | Rpc_invalid_request | Rpc_internal

let map_fs_error = function
  | Not_found -> Rpc_not_found
  | Invalid_input | Permission_denied -> Rpc_invalid_request
  | Other_io _ -> Rpc_internal

(* run_direct_request defaults (DirectFileSystem::
   SANDBOX_HELPER, sandbox=None on every call):
   follow_symlinks unwrap_or(true) on read/write/create/
   metadata/batch/remove; recursive unwrap_or(true) on
   create/remove; force unwrap_or(true) on remove; copy
   recursive passes through as-is (no default). Open via the
   direct path is invalid_request "opening a file requires
   descriptor handoff". DiscoverCapabilityRoots errors are
   invalid_request(error.to_string()) regardless of kind.
   LoadCapabilityDiscoveries: PluginChanged -> Ok payload,
   Io -> map_fs_error. *)
let open_requires_handoff = "opening a file requires descriptor handoff"
let default_follow_symlinks = true
let default_recursive = true
let default_force = true

let unwrap_or_default default = function Some v -> v | None -> default

(* WriteFile: base64 STANDARD decode first; failure is
   invalid_request "fs/writeFile requires valid base64
   dataBase64: {err}" before any FS touch. ReadFile returns
   dataBase64 STANDARD-encoded. Empty string is valid empty
   data both ways. *)
let write_file_base64_error err =
  Printf.sprintf "fs/writeFile requires valid base64 dataBase64: %s" err

(* Base64 STANDARD codec (padding required on decode of
   canonical input; whitespace is an error, matching the
   base64 crate's STANDARD engine). *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let n = String.length bytes in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec loop i =
    if i < n then begin
      let b0 = Char.code bytes.[i] in
      let b1 = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[b0 lsr 2];
      Buffer.add_char buf base64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[b2 land 63] else '=');
      loop (i + 3)
    end
  in
  loop 0;
  Buffer.contents buf

let base64_value c =
  match c with
  | 'A' .. 'Z' -> Char.code c - Char.code 'A'
  | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
  | '0' .. '9' -> Char.code c - Char.code '0' + 52
  | '+' -> 62
  | '/' -> 63
  | _ -> -1

let base64_decode text =
  let n = String.length text in
  if n mod 4 <> 0 then Error "Invalid padding"
  else begin
    let buf = Buffer.create (n / 4 * 3) in
    let rec loop i =
      if i >= n then Ok (Buffer.contents buf)
      else begin
        let pad =
          if text.[i + 3] = '=' then if text.[i + 2] = '=' then 2 else 1
          else 0
        in
        if pad > 0 && i + 4 <> n then Error "Invalid padding"
        else begin
          let v j = if text.[i + j] = '=' then 0 else base64_value text.[i + j] in
          let vs = [ v 0; v 1; v 2; v 3 ] in
          if List.exists (fun x -> x < 0) vs then Error "Invalid symbol"
          else begin
            let a = List.nth vs 0 and b = List.nth vs 1 in
            let c = List.nth vs 2 and d = List.nth vs 3 in
            Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
            if pad < 2 then
              Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
            if pad < 1 then
              Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
            loop (i + 4)
          end
        end
      end
    in
    loop 0
  end

let base64_encoded_len n = (n + 2) / 3 * 4

(* GetMetadata response fields, in wire order; batch results
   are per-path Result values encoded in request order.
   decode_metadata_batch: length mismatch is InvalidData
   "invalid metadata batch response"; per-item errors map
   through map_sandbox_error. *)
let metadata_fields =
  [ "isDirectory"; "isFile"; "isSymlink"; "size"; "createdAtMs";
    "modifiedAtMs" ]

let invalid_metadata_batch = "invalid metadata batch response"

let decode_metadata_batch ~expected results =
  if List.length results <> expected then Error invalid_metadata_batch
  else Ok results

(* ReadDirectory entries project to {fileName,isDirectory,
   isFile} -- symlink-ness is dropped at this layer. Walk
   passes options through untouched. *)
let read_directory_entry_fields = [ "fileName"; "isDirectory"; "isFile" ]

(* FsHelperOpenParams: {path, mode default}; open response is
   empty on Unix (fd transferred out of band) and
   {processId,fileHandle} on Windows. *)
let open_response_fields_unix = []
let open_response_fields_windows = [ "processId"; "fileHandle" ]

(* ============================================================ *)
(* 2. fs_helper_main.rs serve loop                              *)
(* ============================================================ *)

(* main: current_thread runtime enable_all; serve(stdin
   BufReader, stdout); Ok -> exit 0; Err -> eprintln
   "fs sandbox helper failed: {err}", exit 1; runtime build
   Err -> "failed to start fs sandbox helper runtime: {err}",
   exit 1; process::exit always (no destructors). *)
let helper_failed_prefix = "fs sandbox helper failed: "
let helper_runtime_failed_prefix = "failed to start fs sandbox helper runtime: "

type serve_line =
  | Serve_eof
  | Serve_mount_handshake (* Linux '!' prefix *)
  | Serve_request of { newline_terminated : bool; read_only : bool }

type serve_action =
  | Serve_exit_ok
  | Serve_verify_mounts_reply_newline
  | Serve_respond_then_continue
  | Serve_respond_then_exit

(* Loop: read_line 0 bytes -> Ok exit. Linux '!' line:
   VerifiedMounts::verify(checks), reply "\n", flush,
   continue (mounts stored). Before every later request,
   mounts.recheck() -- failure aborts serve with Err.
   Request JSON parse failure aborts serve (the ? on
   from_str), it is NOT an error response. reusable =
   newline-terminated && is_read_only: older executors send
   one EOF-terminated request and get one response then exit,
   even for reads. Open: to_abs_path, regular_file::open,
   Unix transfer_file(fd) BEFORE the response is written,
   Windows keeps the file alive until the parent acks by
   closing stdin (read_to_end). Response is one JSON line +
   flush. drop(opened_file) after the ack; !reusable exits. *)
let serve_step = function
  | Serve_eof -> Serve_exit_ok
  | Serve_mount_handshake -> Serve_verify_mounts_reply_newline
  | Serve_request { newline_terminated; read_only } ->
      if newline_terminated && read_only then Serve_respond_then_continue
      else Serve_respond_then_exit

let serve_steps =
  [ "read_line"; "mount_handshake_or_recheck"; "parse_request";
    "reusable_check"; "open_or_direct"; "write_response_line";
    "flush"; "windows_ack_wait"; "drop_opened_file";
    "continue_or_exit" ]

(* ============================================================ *)
(* 3. fs_helper_pool.rs                                         *)
(* ============================================================ *)

(* Capacity: 64, on Unix min(64, RLIMIT_NOFILE soft / 16) --
   a quarter of the soft limit budgeted at 4 fds per idle
   helper (3 pipes + possible process descriptor); floored
   at NonZeroUsize::MIN = 1. Ready and pending LRU caches
   each get the full capacity. *)
let pool_capacity_default = 64

let pool_capacity ~nofile_soft =
  let capacity =
    match nofile_soft with
    | Some limit -> min pool_capacity_default (limit / 16)
    | None -> pool_capacity_default
  in
  max 1 capacity

(* Slots::get: ready hit promotes in ready, else pending hit,
   else reserve(pending) then get_or_insert default slot.
   reserve: only when full; evict the least-recently-used
   slot whose Arc strong_count == 1 (no active reader/waiter
   owns it); none evictable -> None (caller falls back to
   one-shot). checkout: ready slot moves to pending (reserve
   first) so a cancelled/failed read leaves it pending, never
   ready; admit: pending -> ready (reserve ready first),
   waiters may still reference the promoted slot. *)
type slot_location = Slot_ready | Slot_pending | Slot_absent

type slots_action =
  | Slots_hit of slot_location
  | Slots_insert_pending
  | Slots_no_room

let slots_get ~in_ready ~in_pending ~pending_full ~evictable =
  if in_ready then Slots_hit Slot_ready
  else if in_pending then Slots_hit Slot_pending
  else if pending_full && not evictable then Slots_no_room
  else Slots_insert_pending

let slots_checkout ~in_ready_same_slot ~pending_full ~evictable =
  if not in_ready_same_slot then `Stay
  else if pending_full && not evictable then `No_room
  else `Move_to_pending

let slots_admit ~in_pending ~ready_full ~evictable =
  if not in_pending then `No_room
  else if ready_full && not evictable then `No_room
  else `Move_to_ready

(* try_read gates, in order: sandbox must be MacosSeatbelt,
   or LinuxSeccomp on Linux; request must be read-only; slot
   lookup; queue wait bounded by completed count -- cold
   (0 completed) 2s for sandbox launch + mount verify, warm
   250ms -- the bound covers the whole queue wait even as
   earlier reads complete; semaphore(1) per slot serializes
   reads per launch plan. Any failure is None = one-shot
   fallback, never an error to the caller. *)
let cold_wait_ms = 2000
let warm_wait_ms = 250

let try_read_wait_ms ~completed =
  if completed = 0 then cold_wait_ms else warm_wait_ms

let try_read_supported ~sandbox ~read_only =
  read_only
  && (sandbox = `Macos_seatbelt || sandbox = `Linux_seccomp)

(* Linux mount view: prepare runs on spawn_blocking with a
   cancellation token dropped-guard (dropping the handle alone
   would leave the walk running); the cached entry is kept
   only when mounts equal AND (helper present OR completed
   not multiple of 64) -- a rejected handshake is a negative
   entry re-probed every 64th completed read, not every read.
   A replaced mount retires the old helper even if the path
   later resolves back. *)
let negative_entry_reprobe_every = 64

let entry_reusable ~mounts_equal ~helper_present ~completed =
  mounts_equal
  && (helper_present || completed mod negative_entry_reprobe_every <> 0)

(* Entry::spawn: Linux configure_launch prepends '!' to the
   checks frame; spawn_command piped stdin; stderr drained
   (handle dropped); handshake exchange must reply exactly
   "\n" or helper=None (negative entry); non-Linux helper is
   the child unconditionally. exchange_frame: write frame,
   write "\n", flush, read_helper_response; any failure None.
   After exchange: completed += 1 (Relaxed) even on failure;
   entry stored back when response is None (negative entry
   kept) or admit succeeds; if admit fails with a response,
   the entry (and child) is dropped. Response JSON parse
   failure is None. Only complete responses return a child
   to the cache: cancellation/broken pipe retire it. *)
let handshake_reply = "\n"

let entry_stored_back ~response_present ~admit_ok =
  (not response_present) || admit_ok

let exchange_frame_steps =
  [ "write_frame"; "write_newline"; "flush"; "read_helper_response" ]

(* ============================================================ *)
(* 4. utils/image lib.rs body                                   *)
(* ============================================================ *)

let image_header_bytes = Decision.image_header_bytes
let max_image_cache_bytes = Decision.max_image_cache_bytes
let image_cache_entries = 32
let data_url_prefix = "data:"

(* data_url_from_bytes: "data:{mime};base64," + STANDARD
   encode appended into the same buffer, capacity reserved
   via encoded_len(padding=true); no decode or validation. *)
let data_url_from_bytes ~mime bytes =
  "data:" ^ mime ^ ";base64," ^ base64_encode bytes

(* Cache key: blake3 digest of the exact input bytes + mode +
   decoder -- a hit authorizes reusing supplied bytes, so the
   key must resist collisions; mode/decoder are part of the
   key, path is not. *)
type cache_key = { digest : string; mode : string; decoder : string }

(* PreparedImage::Source keeps a Weak to the caller's buffer
   plus format/dims/encoded_len; resolve upgrades the Weak or
   takes the caller's Vec (mem::take, leaving empty) and
   downgrades the new Arc. Encoded clones the Arc. Source
   cost = encoded_len even after the caller drops the bytes;
   Encoded cost = bytes.capacity(), not len. *)
type prepared =
  | Prepared_source of { format : string; width : int; height : int; encoded_len : int }
  | Prepared_encoded of { capacity : int; len : int }

let cache_cost = function
  | Prepared_source { encoded_len; _ } -> encoded_len
  | Prepared_encoded { capacity; _ } -> capacity

(* cache_image: cost > byte_capacity -> resolve uncached.
   Else under the lock: existing entry wins (another caller
   inserted while we decoded) and resolves against our
   source; else resolve ours, put, then evict LRU while
   total cost > capacity (pop_lru until fit or empty).
   Lookup path resolves under with_mut so a Source hit can
   adopt the caller's buffer. *)
type cache_insert_outcome =
  | Cache_too_big_uncached
  | Cache_existing_wins
  | Cache_inserted of int (* evictions *)

let cache_insert ~cost ~byte_capacity ~existing ~total_after_put ~lru_costs =
  if cost > byte_capacity then Cache_too_big_uncached
  else if existing then Cache_existing_wins
  else begin
    let rec evict total evictions = function
      | _ when total <= byte_capacity -> evictions
      | [] -> evictions
      | c :: rest -> evict (total - c) (evictions + 1) rest
    in
    Cache_inserted (evict total_after_put 0 lru_costs)
  end

(* load paths: cached bytes entry hashes before lookup;
   data-url path decodes then joins the bytes path with path
   "<data-url-image>"; uncached variant prepares + resolves
   without touching the cache. *)
let data_url_image_path = "<data-url-image>"

(* encoded_dimensions: base64 prefix bounded to
   IMAGE_HEADER_BYTES/3*4 chars, decode, header dimensions;
   any failure None. image_dimensions: header bounded to
   96KiB, guessed format, zero width/height -> None,
   orientation error -> None, Rotate90/270 (+FlipH variants)
   swap. No pixel decode. *)
let encoded_dimensions_prefix_chars = image_header_bytes / 3 * 4

let header_dimensions_decision ~width ~height ~orientation =
  if width = 0 || height = 0 then None
  else
    match orientation with
    | None -> None
    | Some (`Rotate90 | `Rotate270 | `Rotate90_flip_h | `Rotate270_flip_h) ->
        Some (height, width)
    | Some _ -> Some (width, height)

(* parse_base64_data_url: case-insensitive "data:" prefix
   (split_at_checked, so a multi-byte boundary is missing
   prefix, not a panic), first comma splits metadata/payload,
   some ';' part case-insensitively "base64". Errors verbatim:
   "missing data: prefix" / "missing comma separator" /
   "only base64 data URLs are supported".
   parse_base64_image_data_url additionally requires metadata
   to start case-insensitively "image/". *)
let missing_data_prefix = "missing data: prefix"
let missing_comma_separator = "missing comma separator"
let only_base64_supported = "only base64 data URLs are supported"

let starts_with_ci s prefix =
  let n = String.length prefix in
  String.length s >= n
  && String.lowercase_ascii (String.sub s 0 n) = String.lowercase_ascii prefix

let parse_base64_data_url url =
  if not (starts_with_ci url data_url_prefix) then Error missing_data_prefix
  else begin
    let rest =
      String.sub url 5 (String.length url - 5)
    in
    match String.index_opt rest ',' with
    | None -> Error missing_comma_separator
    | Some i ->
        let metadata = String.sub rest 0 i in
        let payload =
          String.sub rest (i + 1) (String.length rest - i - 1)
        in
        let parts = String.split_on_char ';' metadata in
        if
          List.exists
            (fun p -> String.lowercase_ascii p = "base64")
            parts
        then Ok (metadata, payload)
        else Error only_base64_supported
  end

let parse_base64_image_data_url url =
  match parse_base64_data_url url with
  | Ok (metadata, payload) when starts_with_ci metadata "image/" ->
      Some payload
  | _ -> None

(* decode_data_url caps: Legacy both caps 1GiB (the base64
   cap is NOT scaled up, so a maximal legacy payload decodes
   to ~768MiB); Sanitizer decoded cap 79MiB, base64 cap
   ceil(79MiB/3)*4. Encoded length checked before decode
   ("base64 payload"), decoded length after ("decoded
   input"); invalid base64 is InvalidDataUrl "invalid base64
   payload: {source}". *)
let data_url_caps decoder =
  match decoder with
  | Decision.Legacy_decoder ->
      ( Decision.max_prompt_image_input_bytes,
        Decision.max_prompt_image_input_bytes )
  | Decision.Sanitizer_decoder ->
      let max_bytes = Decision.max_sanitized_image_bytes in
      (max_bytes, ((max_bytes + 2) / 3) * 4)

let invalid_base64_payload err =
  Printf.sprintf "invalid base64 payload: %s" err

(* Legacy prepare order: guess_format, into_decoder, metadata
   (ICC filtered to RGB signature bytes 16..20 == "RGB ",
   EXIF kept, both ok().flatten() so metadata errors are
   silent), from_decoder (full pixel validation even when
   source bytes will be preserved), dimensions, resize,
   preserve check, encode. Encode: Jpeg stays Jpeg q85,
   WebP stays WebP lossless RGBA8, everything else Png RGBA8;
   metadata applied ICC then EXIF before write_image, an
   unsupported-metadata error becomes Encode{format,
   Unsupported(source)}. format_to_mime: jpeg/gif/webp named,
   default png. *)
let icc_rgb_signature = "RGB "
let icc_signature_offset = 16

let icc_profile_kept profile =
  String.length profile >= 20
  && String.sub profile icc_signature_offset 4 = icc_rgb_signature

let legacy_prepare_steps =
  [ "guess_format"; "into_decoder"; "icc_rgb_filter"; "exif_metadata";
    "from_decoder_validate_pixels"; "dimensions"; "resize_for_prompt";
    "preserve_or_encode" ]

let encode_metadata_order = [ "icc_profile"; "exif" ]

(* ============================================================ *)
(* 5. sanitizer.rs + error.rs                                   *)
(* ============================================================ *)

let max_decoded_pixels = Decision.max_decoded_pixels

(* Sanitizer stage order: input byte cap ("input") before any
   parse; guessed format gate Png|Gif -> Png out, Jpeg|WebP
   -> Jpeg out, anything else UnsupportedImageFormat with the
   format's mime or "unknown"; catch_unwind around decoder
   construction + dimension pixel cap (10,240,000, checked
   from header dims BEFORE pixel decode) + ICC read +
   orientation read (JPEG only) + from_decoder; panic ->
   Decoding error "image decoder rejected malformed data"
   mapped through decode_error; apply orientation;
   source dims taken AFTER orientation; WebP alpha dropped
   via into_rgb8 before resize; resize; ICC convert; encode
   Png Fast+Adaptive or Jpeg q90; output cap ("sanitized
   output"); sanitized_color = final color type. Fresh bytes
   carry no source metadata. *)
let sanitizer_steps =
  [ "input_byte_cap"; "guessed_format_gate"; "catch_unwind_decode";
    "pixel_cap_from_header"; "icc_read"; "jpeg_orientation_read";
    "apply_orientation"; "source_dimensions"; "webp_alpha_drop";
    "resize_for_prompt"; "icc_convert"; "encode_fresh";
    "output_byte_cap" ]

let sanitizer_output_format = function
  | Decision.Png | Decision.Gif -> Some Decision.Png
  | Decision.Jpeg | Decision.Webp -> Some Decision.Jpeg
  | Decision.Bmp | Decision.Other_format _ -> None

let decoder_malformed = "image decoder rejected malformed data"

(* convert_color_profile: only Rgba8/Rgb8 layouts; ICC parse,
   sRGB destination, 8-bit transform prefer_fixed_point=false;
   every failure is None (image kept unconverted), never an
   error. Output buffer is zero-filled same length; from_raw
   failure is None. *)
type color_type =
  | Rgba8
  | Rgb8
  | Rgba16
  | Rgb16
  | L8
  | La8
  | Other_color

let icc_convert_layout = function
  | Rgba8 -> Some `Rgba
  | Rgb8 -> Some `Rgb
  | _ -> None

let icc_prefer_fixed_point = false

(* error.rs Display wording, verbatim; decode_error splits
   Decoding(_) -> Decode{path,source} from every other
   ImageError -> UnsupportedImageFormat{mime from path
   extension essence or "unknown"}; is_invalid_image is true
   only for the Decode/Decoding case. *)
type image_error =
  | Read_error of string * string
  | Decode_error of string * string
  | Encode_error of string * string
  | Unsupported_format of string
  | Invalid_data_url of string
  | Too_many_pixels of int * int
  | Too_large of string * int * int

let image_error_text = function
  | Read_error (path, source) ->
      Printf.sprintf "failed to read image at %s: %s" path source
  | Decode_error (path, source) ->
      Printf.sprintf "failed to decode image at %s: %s" path source
  | Encode_error (format, source) ->
      Printf.sprintf "failed to encode image as %s: %s" format source
  | Unsupported_format mime -> Printf.sprintf "unsupported image `%s`" mime
  | Invalid_data_url reason ->
      Printf.sprintf "invalid image data URL: %s" reason
  | Too_many_pixels (pixels, max) ->
      Printf.sprintf "image has too many decoded pixels (%d; max %d)" pixels
        max
  | Too_large (representation, size, max) ->
      Printf.sprintf "image %s is too large (%d bytes; max %d bytes)"
        representation size max

let decode_error_class ~is_decoding ~path_mime =
  if is_decoding then `Decode
  else `Unsupported (Option.value path_mime ~default:"unknown")

let is_invalid_image = function Decode_error _ -> true | _ -> false

(* EncodedImage: sanitized_color set by the sanitizer only;
   legacy encodes and unchanged sources have None.
   into_data_url consumes and wraps mime+bytes. *)
let sanitized_color_claim = function
  | Decision.Sanitizer_decoder -> `Set
  | Decision.Legacy_decoder -> `None_claim
