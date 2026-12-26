(* Utils text/cache bodies, round 17 (tools side).
   Upstream: codex-rs/utils/{fuzzy-match,head-tail-buffer,
   cache,string,cached-str,redacted-string,elapsed,
   output-truncation}. Rounds 1-16 transcribed
   truncate.rs + formatted_truncate_text (Codex_truncation);
   this module transcribes the remaining bodies: the
   subsequence fuzzy matcher, head/tail capped buffer,
   BlockingLruCache + SHA-1, string helpers + JSON byte
   counting / ASCII / bounded serialization, cached and
   redacted strings, duration formatting, and the
   output-truncation remainder (error-context budget, MCP
   result truncation, mixed-item budget + boundaries).

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   ococ lib/fuzzy.ml + lib/fuzzy_accents.ml folding
   discipline as semantic reference (opencode scoring
   shapes not carried); Codex_truncation policy/boundary
   helpers, Codex_json serializer and
   Codex_file_search_watcher_body fold/decode reused
   unchanged. No ococ LRU/SHA-1/head-tail equivalent. *)

module Trunc = Codex_truncation
module Fs = Codex_file_search_watcher_body

(* ============================================================ *)
(* 1. utils/fuzzy-match                                         *)
(* ============================================================ *)

(* Case-insensitive subsequence match. Indices are
   ORIGINAL haystack character positions (lowercasing
   expansions map back); score = extra span between
   first/last lowered hit, minus 100 for a prefix hit;
   smaller is better. Empty needle: ([], i32::MAX).
   ß does not expand to ss. *)
let fuzzy_match haystack needle =
  if needle = "" then Some ([], 2147483647)
  else
    let lowered = ref [] and to_orig = ref [] in
    List.iteri
      (fun orig_idx cp ->
        List.iter
          (fun lc ->
            lowered := lc :: !lowered;
            to_orig := orig_idx :: !to_orig)
          (Fs.fold_codepoint cp))
      (Fs.decode_utf8 haystack);
    let lowered = Array.of_list (List.rev !lowered) in
    let to_orig = Array.of_list (List.rev !to_orig) in
    let lowered_needle =
      Fs.decode_utf8 needle |> List.concat_map Fs.fold_codepoint
    in
    let cur = ref 0 in
    let indices = ref [] in
    let first = ref None and last = ref None in
    let ok = ref true in
    List.iter
      (fun nc ->
        let found = ref None in
        while !cur < Array.length lowered && !found = None do
          if lowered.(!cur) = nc then found := Some !cur;
          incr cur
        done;
        match !found with
        | None -> ok := false
        | Some pos ->
            indices := to_orig.(pos) :: !indices;
            if !first = None then first := Some pos;
            last := Some pos)
      lowered_needle;
    if not !ok then None
    else
      match (!first, !last) with
      | Some first_pos, Some last_pos ->
          let window =
            last_pos - first_pos + 1 - List.length lowered_needle
          in
          let score = max 0 window in
          let score = if first_pos = 0 then score - 100 else score in
          Some (List.sort_uniq compare !indices, score)
      | _ -> None

let fold_for_match text = Fs.fold_string text

(* ============================================================ *)
(* 2. utils/head-tail-buffer                                    *)
(* ============================================================ *)

(* Symmetric cap: head budget MAX/2, tail the rest.
   Retained bytes never exceed MAX. *)
type head_tail_buffer = {
  max_bytes : int;
  mutable head : string;
  mutable tail : string;
  mutable omitted : int;
}

let head_tail_new max_bytes =
  { max_bytes; head = ""; tail = ""; omitted = 0 }

let head_budget b = b.max_bytes / 2
let tail_budget b = b.max_bytes - head_budget b
let retained_bytes b = String.length b.head + String.length b.tail
let omitted_bytes b = b.omitted
let total_bytes b = retained_bytes b + b.omitted

let fill_head b chunk =
  let remaining = max 0 (head_budget b - String.length b.head) in
  if String.length chunk <= remaining then (
    b.head <- b.head ^ chunk;
    "")
  else (
    b.head <- b.head ^ String.sub chunk 0 remaining;
    String.sub chunk remaining (String.length chunk - remaining))

let push_tail b chunk =
  let remaining = max 0 (tail_budget b - String.length b.tail) in
  let excess = max 0 (String.length chunk - remaining) in
  b.omitted <- b.omitted + excess;
  let chunk =
    if excess <= String.length b.tail then (
      b.tail <-
        String.sub b.tail excess (String.length b.tail - excess);
      chunk)
    else (
      let skip = excess - String.length b.tail in
      b.tail <- "";
      String.sub chunk skip (String.length chunk - skip))
  in
  b.tail <- b.tail ^ chunk

let push_chunk b chunk =
  let rest = fill_head b chunk in
  push_tail b rest

let head_tail_to_bytes b = b.head ^ b.tail

let format_output_omission_marker omitted =
  Printf.sprintf "... %d bytes omitted ..." omitted

let head_tail_to_bytes_with_marker b =
  if b.omitted = 0 then head_tail_to_bytes b
  else
    b.head ^ "\n" ^ format_output_omission_marker b.omitted ^ "\n"
    ^ b.tail

(* push_buffer: omitted counts add; empty destination
   head adopts the source head; a full source tail
   displaces old tail + unused source head wholesale;
   otherwise overflow then source tail push through. *)
let push_buffer dst src =
  dst.omitted <- dst.omitted + src.omitted;
  let overflow =
    if dst.head = "" then (
      dst.head <- src.head;
      "")
    else fill_head dst src.head
  in
  if String.length src.tail = tail_budget dst then (
    dst.omitted <-
      dst.omitted + String.length dst.tail + String.length overflow;
    dst.tail <- src.tail)
  else (
    push_tail dst overflow;
    if dst.tail = "" then dst.tail <- src.tail else push_tail dst src.tail)

(* ============================================================ *)
(* 3. utils/cache: BlockingLruCache + SHA-1                     *)
(* ============================================================ *)

(* LRU: get promotes; put returns previous and evicts
   least-recently-used beyond capacity. *)
type ('k, 'v) lru = {
  capacity : int option; (* None = unbounded (disabled path) *)
  mutable entries : ('k * 'v) list; (* most-recent first *)
}

let lru_new capacity = { capacity = Some capacity; entries = [] }
let lru_unbounded () = { capacity = None; entries = [] }

let lru_get cache key =
  match List.assoc_opt key cache.entries with
  | None -> None
  | Some value ->
      cache.entries <-
        (key, value)
        :: List.filter (fun (k, _) -> k <> key) cache.entries;
      Some value

let lru_put cache key value =
  let previous = List.assoc_opt key cache.entries in
  let entries =
    (key, value) :: List.filter (fun (k, _) -> k <> key) cache.entries
  in
  cache.entries <-
    (match cache.capacity with
     | None -> entries
     | Some cap -> List.filteri (fun i _ -> i < cap) entries);
  previous

let lru_pop cache key =
  let previous = List.assoc_opt key cache.entries in
  cache.entries <- List.filter (fun (k, _) -> k <> key) cache.entries;
  previous

let lru_clear cache = cache.entries <- []
let lru_len cache = List.length cache.entries

(* BlockingLruCache: outside a Tokio runtime every call
   is a no-op / computes fresh. lock_if_runtime =
   Handle::try_current + block_in_place(blocking_lock). *)
type ('k, 'v) blocking_lru = {
  inner : ('k, 'v) lru;
  in_runtime : unit -> bool;
}

let blocking_lru_new ~in_runtime capacity =
  { inner = lru_new capacity; in_runtime }

let blocking_try_with_capacity ~in_runtime capacity =
  if capacity = 0 then None
  else Some (blocking_lru_new ~in_runtime capacity)

let blocking_get_or_insert_with cache key value =
  if cache.in_runtime () then
    match lru_get cache.inner key with
    | Some v -> v
    | None ->
        let v = value () in
        ignore (lru_put cache.inner key v);
        v
  else value ()

let blocking_get_or_try_insert_with cache key value =
  if cache.in_runtime () then
    match lru_get cache.inner key with
    | Some v -> Ok v
    | None -> (
        match value () with
        | Ok v ->
            ignore (lru_put cache.inner key v);
            Ok v
        | Error _ as e -> e)
  else value ()

let blocking_get cache key =
  if cache.in_runtime () then lru_get cache.inner key else None

let blocking_insert cache key value =
  if cache.in_runtime () then lru_put cache.inner key value else None

let blocking_remove cache key =
  if cache.in_runtime () then lru_pop cache.inner key else None

let blocking_clear cache =
  if cache.in_runtime () then lru_clear cache.inner

(* with_mut outside a runtime runs the callback on a
   fresh unbounded throwaway cache. *)
let blocking_with_mut cache callback =
  if cache.in_runtime () then callback cache.inner
  else callback (lru_unbounded ())

let blocking_lock_available cache = cache.in_runtime ()

(* get_or_init (OnceLock values): entry inserted first,
   initialization outside the cache lock via
   block_in_place; an evicted in-flight entry may
   initialize again, so factories must be deterministic. *)
type 'v once_cell = { mutable once_value : 'v option }

let once_get_or_init cell value =
  match cell.once_value with
  | Some v -> v
  | None ->
      let v = value () in
      cell.once_value <- Some v;
      v

let blocking_get_or_init cache key value =
  let entry =
    blocking_get_or_insert_with cache key (fun () ->
        { once_value = None })
  in
  match entry.once_value with
  | Some v -> v
  | None -> once_get_or_init entry value

(* SHA-1 (FIPS 180-1), pure: content cache keys. *)
let sha1_digest input =
  let open Int32 in
  let ( <<< ) x n = logor (shift_left x n) (shift_right_logical x (32 - n)) in
  let len = String.length input in
  let bit_len = Int64.mul (Int64.of_int len) 8L in
  let padded_len =
    let rem = (len + 9) mod 64 in
    if rem = 0 then len + 9 else len + 9 + (64 - rem)
  in
  let msg = Bytes.make padded_len '\000' in
  Bytes.blit_string input 0 msg 0 len;
  Bytes.set msg len '\128';
  for i = 0 to 7 do
    Bytes.set msg (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_len (8 * i))
               0xFFL)))
  done;
  let h =
    [| 0x67452301l; 0xEFCDAB89l; 0x98BADCFEl; 0x10325476l; 0xC3D2E1F0l |]
  in
  let w = Array.make 80 0l in
  for block = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = (block * 64) + (i * 4) in
      w.(i) <-
        logor
          (shift_left (of_int (Char.code (Bytes.get msg o))) 24)
          (logor
             (shift_left (of_int (Char.code (Bytes.get msg (o + 1)))) 16)
             (logor
                (shift_left (of_int (Char.code (Bytes.get msg (o + 2)))) 8)
                (of_int (Char.code (Bytes.get msg (o + 3))))))
    done;
    for i = 16 to 79 do
      w.(i) <- (logxor (logxor w.(i - 3) w.(i - 8))
                  (logxor w.(i - 14) w.(i - 16))) <<< 1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) in
    for i = 0 to 79 do
      let f, k =
        if i < 20 then
          (logor (logand !b !c) (logand (lognot !b) !d), 0x5A827999l)
        else if i < 40 then (logxor (logxor !b !c) !d, 0x6ED9EBA1l)
        else if i < 60 then
          ( logor (logand !b !c) (logor (logand !b !d) (logand !c !d)),
            0x8F1BBCDCl )
        else (logxor (logxor !b !c) !d, 0xCA62C1D6l)
      in
      let tmp = add (add (add (add (!a <<< 5) f) !e) k) w.(i) in
      e := !d;
      d := !c;
      c := !b <<< 30;
      b := !a;
      a := tmp
    done;
    h.(0) <- add h.(0) !a;
    h.(1) <- add h.(1) !b;
    h.(2) <- add h.(2) !c;
    h.(3) <- add h.(3) !d;
    h.(4) <- add h.(4) !e
  done;
  let out = Bytes.create 20 in
  Array.iteri
    (fun i v ->
      for j = 0 to 3 do
        Bytes.set out ((i * 4) + j)
          (Char.chr
             (to_int
                (logand (shift_right_logical v (24 - (8 * j))) 0xFFl)))
      done)
    h;
  Bytes.to_string out

let sha1_hex input =
  let digest = sha1_digest input in
  let buf = Buffer.create 40 in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  Buffer.contents buf

(* ============================================================ *)
(* 4. utils/string lib.rs + json.rs                             *)
(* ============================================================ *)

let take_bytes_at_char_boundary s max_bytes =
  String.sub s 0 (Trunc.floor_char_boundary s max_bytes)

(* Metric tag sanitize: keep [A-Za-z0-9._/-], others
   become '_', trim '_' both ends; empty or no
   alphanumeric -> "unspecified"; cap 256 bytes. *)
let sanitize_metric_tag_value value =
  let sanitized =
    Fs.decode_utf8 value
    |> List.map (fun cp ->
           if
             (cp >= 0x30 && cp <= 0x39)
             || (cp >= 0x41 && cp <= 0x5A)
             || (cp >= 0x61 && cp <= 0x7A)
             || List.mem cp [ 0x2E; 0x5F; 0x2D; 0x2F ]
           then cp
           else 0x5F)
    |> Fs.encode_utf8
  in
  let trimmed =
    let n = String.length sanitized in
    let rec lo i = if i < n && sanitized.[i] = '_' then lo (i + 1) else i in
    let rec hi i =
      if i > 0 && sanitized.[i - 1] = '_' then hi (i - 1) else i
    in
    let a = lo 0 and b = hi n in
    if b <= a then "" else String.sub sanitized a (b - a)
  in
  let has_alnum =
    String.exists
      (fun c ->
        (c >= '0' && c <= '9')
        || (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z'))
      trimmed
  in
  if trimmed = "" || not has_alnum then "unspecified"
  else if String.length trimmed <= 256 then trimmed
  else String.sub trimmed 0 256

(* find_uuids: 8-4-4-4-12 hex groups, non-overlapping
   left-to-right (regex_lite find_iter). *)
let find_uuids s =
  let is_hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let groups = [ 8; 4; 4; 4; 12 ] in
  let match_at i =
    let pos = ref i and ok = ref true in
    List.iteri
      (fun gi count ->
        if gi > 0 then (
          if !pos < String.length s && s.[!pos] = '-' then incr pos
          else ok := false);
        for _ = 1 to count do
          if !pos < String.length s && is_hex s.[!pos] then incr pos
          else ok := false
        done)
      groups;
    if !ok then Some !pos else None
  in
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      match match_at i with
      | Some stop -> go stop (String.sub s i (stop - i) :: acc)
      | None -> go (i + 1) acc
  in
  go 0 []

(* "#L74C3-L76C9" -> ":74:3-76:9"; no validation of the
   digits themselves upstream. *)
let normalize_markdown_hash_location_suffix suffix =
  let parse_point point =
    if not (String.starts_with ~prefix:"L" point) then None
    else
      let rest = String.sub point 1 (String.length point - 1) in
      match String.index_opt rest 'C' with
      | None -> Some (rest, None)
      | Some i ->
          Some
            ( String.sub rest 0 i,
              Some (String.sub rest (i + 1) (String.length rest - i - 1))
            )
  in
  if not (String.starts_with ~prefix:"#" suffix) then None
  else
    let fragment = String.sub suffix 1 (String.length suffix - 1) in
    let start, finish =
      match String.index_opt fragment '-' with
      | None -> (fragment, None)
      | Some i ->
          ( String.sub fragment 0 i,
            Some
              (String.sub fragment (i + 1)
                 (String.length fragment - i - 1)) )
    in
    match parse_point start with
    | None -> None
    | Some (line, column) -> (
        let base =
          ":" ^ line
          ^ (match column with None -> "" | Some c -> ":" ^ c)
        in
        match finish with
        | None -> Some base
        | Some end_point -> (
            match parse_point end_point with
            | None -> None
            | Some (eline, ecolumn) ->
                Some
                  (base ^ "-" ^ eline
                  ^ (match ecolumn with
                     | None -> ""
                     | Some c -> ":" ^ c))))

(* json.rs: byte counting without retaining output;
   ASCII escaping of non-ASCII string fragments as
   \uXXXX UTF-16 units (surrogate pairs for astral);
   bounded serialization fails WriteZero "JSON byte
   limit exceeded" once a write would exceed the cap. *)
let serialized_json_bytes value =
  String.length (Codex_json.to_string value)

let ascii_escape_fragment fragment =
  let buf = Buffer.create (String.length fragment) in
  List.iter
    (fun cp ->
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp <= 0xFFFF then
        Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      else
        let v = cp - 0x10000 in
        Buffer.add_string buf
          (Printf.sprintf "\\u%04x\\u%04x" (0xD800 + (v lsr 10))
             (0xDC00 + (v land 0x3FF))))
    (Fs.decode_utf8 fragment);
  Buffer.contents buf

(* Apply ASCII escaping inside JSON string literals
   only (formatter write_string_fragment scope). *)
let to_ascii_json_string value =
  let json = Codex_json.to_string value in
  let buf = Buffer.create (String.length json) in
  let n = String.length json in
  let rec go i in_string =
    if i < n then
      let c = json.[i] in
      if in_string && c = '\\' && i + 1 < n then (
        Buffer.add_char buf c;
        Buffer.add_char buf json.[i + 1];
        go (i + 2) true)
      else if c = '"' then (
        Buffer.add_char buf c;
        go (i + 1) (not in_string))
      else if in_string && Char.code c >= 0x80 then
        let width =
          if Char.code c >= 0xF0 then 4
          else if Char.code c >= 0xE0 then 3
          else 2
        in
        Buffer.add_string buf
          (ascii_escape_fragment (String.sub json i width));
        go (i + width) true
      else (
        Buffer.add_char buf c;
        go (i + 1) in_string)
  in
  go 0 false;
  Buffer.contents buf

type bounded_json_error = Json_byte_limit_exceeded

let to_json_string_bounded value max_bytes =
  let json = Codex_json.to_string value in
  if String.length json <= max_bytes then Ok json
  else Error Json_byte_limit_exceeded

let bounded_json_error_display = function
  | Json_byte_limit_exceeded -> "JSON byte limit exceeded"

(* ============================================================ *)
(* 5. cached-str / redacted-string / elapsed                    *)
(* ============================================================ *)

(* CodexCachedStr: transparent serde (plain string on
   the wire), Debug/Display as the string, TS name/
   inline/decl all delegate to String (no named type
   in client bindings). Interning identity is a host
   property; equality/ordering are stringwise. *)
type cached_str = string

let cached_str_of_string s = s
let cached_str_as_str s = s
let cached_str_wire s = Codex_json.to_string (Codex_json.String s)
let cached_str_ts_name = "string"
let cached_str_compare = compare

(* RedactedString: Debug is "<redacted>", serde
   transparent; SerdeRedactedString serializes always
   as the placeholder, Debug derives through. *)
type redacted_string = string

let redacted_debug _ = "<redacted>"
let redacted_wire s = Codex_json.to_string (Codex_json.String s)
let serde_redacted_placeholder = "[redacted]"

let serde_redacted_wire _ =
  Codex_json.to_string (Codex_json.String serde_redacted_placeholder)

(* format_duration: <1s "{ms}ms"; <60s "{:.2}s" (59.999
   rounds to 60.00s); else "{min}m {sec:02}s". Millis
   are duration.as_millis() truncated to i64. *)
let format_elapsed_millis millis =
  if millis < 1000 then Printf.sprintf "%dms" millis
  else if millis < 60_000 then
    Printf.sprintf "%.2fs" (float_of_int millis /. 1000.0)
  else
    Printf.sprintf "%dm %02ds" (millis / 60_000)
      (millis mod 60_000 / 1000)

let format_duration_ms = format_elapsed_millis

(* ============================================================ *)
(* 6. utils/output-truncation remainder                         *)
(* ============================================================ *)

(* ErrorContextBudget: 256 bytes per detail, 512 total;
   only the returned prefix is charged. *)
type error_context_budget = { mutable remaining_bytes : int }

let error_budget_max_detail = 256
let error_budget_max_total = 512

let error_context_budget_new () =
  { remaining_bytes = error_budget_max_total }

let error_context_take budget error =
  let prefix =
    take_bytes_at_char_boundary error
      (min budget.remaining_bytes error_budget_max_detail)
  in
  budget.remaining_bytes <-
    budget.remaining_bytes - String.length prefix;
  prefix

(* truncate_middle_with_marker: whole result incl.
   marker fits max_bytes; marker alone too big -> longest
   fitting original prefix. *)
let truncate_middle_with_marker s max_bytes marker =
  if String.length s <= max_bytes then s
  else if max_bytes < String.length marker then
    take_bytes_at_char_boundary s max_bytes
  else
    let content_budget = max_bytes - String.length marker in
    let left_budget, right_budget = Trunc.split_budget content_budget in
    let prefix_end = Trunc.floor_char_boundary s left_budget in
    let suffix_start =
      Trunc.ceil_char_boundary s
        (max 0 (String.length s - right_budget))
    in
    String.sub s 0 prefix_end ^ marker
    ^ String.sub s suffix_start (String.length s - suffix_start)

(* TextTruncation plan (removed range + marker), the
   edit form behind truncate_middle_with_token_budget. *)
type text_truncation = {
  removed_start : int;
  removed_end : int;
  marker : string;
}

let plan_token_truncation s max_tokens =
  let max_bytes = Trunc.approx_bytes_for_tokens max_tokens in
  if String.length s <= max_bytes then None
  else
    let left_budget, right_budget = Trunc.split_budget max_bytes in
    let removed_tokens =
      Trunc.approx_tokens_from_byte_count (String.length s - max_bytes)
    in
    Some
      {
        removed_start = Trunc.floor_char_boundary s left_budget;
        removed_end =
          Trunc.ceil_char_boundary s (String.length s - right_budget);
        marker =
          Printf.sprintf "\xe2\x80\xa6%d tokens truncated\xe2\x80\xa6"
            removed_tokens;
      }

let apply_text_truncation edit original =
  String.sub original 0 edit.removed_start ^ edit.marker
  ^ String.sub original edit.removed_end
      (String.length original - edit.removed_end)

let truncate_text_with_plan content policy =
  match policy with
  | Trunc.Bytes bytes -> (Trunc.truncate_middle_chars content bytes, None)
  | Trunc.Tokens tokens -> (
      match plan_token_truncation content tokens with
      | Some edit -> (apply_text_truncation edit content, Some edit)
      | None -> (content, None))

(* rendered_offset: boundary 0 stays 0 (before header);
   inside retained prefix shifts by header; inside or
   past the removed range lands after the marker. *)
let rendered_offset edit boundary header_bytes =
  if boundary = 0 then 0
  else if boundary <= edit.removed_start then header_bytes + boundary
  else
    header_bytes + edit.removed_start + String.length edit.marker
    + max 0 (boundary - edit.removed_end)

let approx_tokens_from_byte_count_i64 bytes =
  if bytes <= 0 then 0
  else Trunc.approx_tokens_from_byte_count bytes

(* ---- MCP result truncation ---- *)

type mcp_result = {
  content : Codex_json.t list;
  structured_content : Codex_json.t option;
  is_error : bool option;
  meta : Codex_json.t option;
  has_auth_challenge : bool;
}

let mcp_result_to_json r =
  let fields =
    [ ("content", Codex_json.Array r.content) ]
    @ (match r.structured_content with
       | Some v -> [ ("structuredContent", v) ]
       | None -> [])
    @ (match r.is_error with
       | Some b -> [ ("isError", Codex_json.Bool b) ]
       | None -> [])
    @ (match r.meta with Some v -> [ ("_meta", v) ] | None -> [])
  in
  Codex_json.Object fields

let plain_output_text block =
  match
    ( Codex_json.member "type" block,
      Codex_json.member "text" block )
  with
  | Some (Codex_json.String "text"), Some (Codex_json.String text) ->
      Some text
  | _ -> None

(* truncate_mcp_tool_result: fits -> borrowed unchanged;
   auth challenge stripped before previewing (metadata
   becoming preview text hides the challenge key);
   plain non-error output previews as
   "Truncated tool output:\n<blocks>"; resource_link
   blocks with string uri are retained while each costs
   < remaining half-budget (charged bytes+1); preview
   budget shrinks by observed serialized ratio, at
   least by 1, until the replacement fits or budget 0.
   meta/structuredContent always dropped. *)
let truncate_mcp_tool_result result max_bytes =
  let serialized = Codex_json.to_string (mcp_result_to_json result) in
  if String.length serialized <= max_bytes then `Borrowed result
  else
    let serialized =
      if result.has_auth_challenge then
        Codex_json.to_string
          (mcp_result_to_json { result with has_auth_challenge = false })
      else serialized
    in
    let plain_blocks =
      if
        result.is_error <> Some true
        && result.structured_content = None && result.meta = None
      then
        let blocks = List.map plain_output_text result.content in
        if List.for_all Option.is_some blocks then
          Some (List.filter_map Fun.id blocks)
        else None
      else None
    in
    let serialized =
      match plain_blocks with
      | Some blocks when List.exists (fun t -> t <> "") blocks ->
          "Truncated tool output:"
          ^ String.concat "" (List.map (fun t -> "\n" ^ t) blocks)
      | _ -> serialized
    in
    let link_budget = ref (max_bytes / 2) in
    let links =
      List.filter
        (fun block ->
          match
            ( Codex_json.member "type" block,
              Codex_json.member "uri" block )
          with
          | Some (Codex_json.String "resource_link"),
            Some (Codex_json.String _) ->
              let bytes = serialized_json_bytes block in
              if bytes < !link_budget then (
                link_budget := !link_budget - bytes - 1;
                true)
              else false
          | _ -> false)
        result.content
    in
    let preview_budget = ref max_bytes in
    let rec loop () =
      let preview =
        if !preview_budget = 0 then ""
        else
          Trunc.truncate_text serialized (Trunc.Bytes !preview_budget)
      in
      let truncated =
        {
          content =
            Codex_json.Object
              [
                ("type", Codex_json.String "text");
                ("text", Codex_json.String preview);
              ]
            :: links;
          structured_content = None;
          is_error = result.is_error;
          meta = None;
          has_auth_challenge = false;
        }
      in
      let truncated_len =
        String.length (Codex_json.to_string (mcp_result_to_json truncated))
      in
      if truncated_len <= max_bytes || !preview_budget = 0 then
        `Owned truncated
      else (
        preview_budget :=
          min
            (!preview_budget * max_bytes / truncated_len)
            (!preview_budget - 1);
        loop ())
    in
    loop ()

(* ---- mixed function-output items ---- *)

type output_item =
  | Input_text of string
  | Input_image
  | Input_audio of int (* pre-estimated token charge *)
  | Encrypted_content

type output_boundary = {
  mutable item_index : int;
  mutable text_offset : int;
}

(* normalize_boundaries: clamp item index to len, floor
   text offset to a char boundary (non-text -> 0),
   monotone non-decreasing in caller order. *)
let normalize_boundaries items boundaries =
  let previous = ref (0, 0) in
  List.iter
    (fun boundary ->
      let item_index = min boundary.item_index (List.length items) in
      let text_offset =
        match List.nth_opt items item_index with
        | Some (Input_text text) ->
            Trunc.floor_char_boundary text
              (min boundary.text_offset (String.length text))
        | _ -> 0
      in
      let normalized = max !previous (item_index, text_offset) in
      previous := normalized;
      boundary.item_index <- fst normalized;
      boundary.text_offset <- snd normalized)
    boundaries

(* truncate_measured_output_iter core: budget in input
   order (bytes or tokens); empty text dropped free;
   text at zero budget omitted+counted; oversized text
   truncated to the remaining budget then budget=0
   (empty snippet counts as omitted); images/encrypted
   always kept uncharged; audio kept iff its charge
   fits; omission notices appended after end
   boundaries. Returns items with charges. *)
(* Payload-carrying form: callers whose items hold more
   than the budget shape (MCP image/audio references) keep
   their original item; [text_payload] builds the payload
   for generated snippet/notice text items. *)
let truncate_measured_items_gen ~text_payload items policy boundaries =
  let remaining =
    ref
      (match policy with
       | Trunc.Bytes _ -> Trunc.byte_budget policy
       | Trunc.Tokens _ -> Trunc.token_budget policy)
  in
  let omitted_text = ref 0 and omitted_audio = ref 0 in
  let out = ref [] in
  let boundary_queue = ref boundaries in
  List.iteri
    (fun index (item, audio_tokens, payload) ->
      let item_out = List.length !out in
      let item_policy =
        match policy with
        | Trunc.Bytes _ -> Trunc.Bytes !remaining
        | Trunc.Tokens _ -> Trunc.Tokens !remaining
      in
      let text_edit = ref None in
      let keep =
        match item with
        | Input_text "" -> false
        | Input_text _ when !remaining = 0 ->
            incr omitted_text;
            false
        | Input_text text ->
            let cost =
              match policy with
              | Trunc.Bytes _ -> String.length text
              | Trunc.Tokens _ -> Trunc.approx_token_count text
            in
            if cost <= !remaining then (
              remaining := max 0 (!remaining - cost);
              true)
            else
              let snippet, edit =
                truncate_text_with_plan text item_policy
              in
              text_edit := edit;
              if snippet = "" then incr omitted_text
              else
                out :=
                  !out @ [ (Input_text snippet, 0, text_payload snippet) ];
              remaining := 0;
              false
        | Input_image | Encrypted_content -> true
        | Input_audio _ ->
            let cost =
              match policy with
              | Trunc.Bytes _ ->
                  Trunc.approx_bytes_for_tokens audio_tokens
              | Trunc.Tokens _ -> audio_tokens
            in
            if cost <= !remaining then (
              remaining := max 0 (!remaining - cost);
              true)
            else (
              incr omitted_audio;
              false)
      in
      let rec drain_boundaries () =
        match !boundary_queue with
        | boundary :: rest when boundary.item_index = index ->
            boundary.item_index <- item_out;
            (match !text_edit with
             | Some edit ->
                 boundary.text_offset <-
                   rendered_offset edit boundary.text_offset 0
             | None -> if not keep then boundary.text_offset <- 0);
            boundary_queue := rest;
            drain_boundaries ()
        | _ -> ()
      in
      drain_boundaries ();
      if keep then out := !out @ [ (item, audio_tokens, payload) ])
    items;
  List.iter
    (fun boundary ->
      boundary.item_index <- List.length !out;
      boundary.text_offset <- 0)
    !boundary_queue;
  let notices =
    (if !omitted_text > 0 then
       [
         (let notice =
            Printf.sprintf "[omitted %d text items ...]" !omitted_text
          in
          (Input_text notice, 0, text_payload notice));
       ]
     else [])
    @
    if !omitted_audio > 0 then
      [
        (let notice =
           Printf.sprintf "[omitted %d audio items ...]" !omitted_audio
         in
         (Input_text notice, 0, text_payload notice));
      ]
    else []
  in
  !out @ notices

let truncate_measured_items items policy boundaries =
  truncate_measured_items_gen
    ~text_payload:(fun text -> Input_text text)
    (List.map (fun (item, charge) -> (item, charge, item)) items)
    policy boundaries
  |> List.map (fun (item, charge, _) -> (item, charge))

let truncate_output_items items policy boundaries =
  let measured =
    List.map
      (fun item ->
        let charge =
          match item with Input_audio tokens -> tokens | _ -> 0
        in
        (item, charge))
      items
  in
  truncate_measured_items measured policy boundaries
  |> List.map fst

(* formatted_output: all-text items merge with '\n'
   joins (combined length charges one byte per join)
   and format as one observation when over the byte
   budget; any non-text item takes the mixed path.
   Boundaries remap into the merged item, end boundary
   at merged end, then through the header/truncation. *)
let formatted_output items policy boundaries =
  let all_text =
    List.for_all
      (function Input_text _ -> true | _ -> false)
      items
  in
  if not all_text then truncate_output_items items policy boundaries
  else
    let texts =
      List.map (function Input_text t -> t | _ -> "") items
    in
    let combined_len =
      List.fold_left
        (fun acc text ->
          acc + (if acc <> 0 then 1 else 0) + String.length text)
        0 texts
    in
    if combined_len <= Trunc.byte_budget policy then items
    else
      let combined = String.concat "\n" texts in
      (* boundary remap: offset += bytes before its item
         in the merged text (joins included) *)
      let starts =
        let acc = ref 0 in
        List.map
          (fun text ->
            let start = !acc in
            acc := !acc + String.length text + 1;
            start)
          texts
      in
      List.iter
        (fun boundary ->
          let offset =
            match List.nth_opt starts boundary.item_index with
            | Some start -> start + boundary.text_offset
            | None -> String.length combined
          in
          boundary.item_index <- 0;
          boundary.text_offset <- offset)
        boundaries;
      let original_token_count = Trunc.approx_token_count combined in
      let total_lines = Trunc.count_lines combined in
      let header =
        Printf.sprintf
          "Warning: truncated output (original token count: %d)\n\
           Total output lines: %d\n\n"
          original_token_count total_lines
      in
      let snippet, edit = truncate_text_with_plan combined policy in
      (match edit with
       | Some edit ->
           List.iter
             (fun boundary ->
               boundary.text_offset <-
                 rendered_offset edit boundary.text_offset
                   (String.length header))
             boundaries
       | None -> ());
      [ Input_text (header ^ snippet) ]

let formatted_truncate_items items policy =
  formatted_output items policy []

let formatted_output_at_token_boundaries items max_tokens boundaries =
  normalize_boundaries items boundaries;
  formatted_output items (Trunc.Tokens max_tokens) boundaries

let mixed_output_at_token_boundaries items max_tokens boundaries =
  normalize_boundaries items boundaries;
  truncate_output_items items (Trunc.Tokens max_tokens) boundaries

(* truncate_function_output_payload: text body truncates
   in place; content items take the mixed path. *)
type function_output_body =
  | Body_text of string
  | Body_items of output_item list

let truncate_function_output_payload body policy =
  match body with
  | Body_text text -> Body_text (Trunc.truncate_text text policy)
  | Body_items items ->
      Body_items (truncate_output_items items policy [])
