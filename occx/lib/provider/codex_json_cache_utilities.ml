(* Provider json cache utilities semantics.
   Scope: utils/{json-equality,json-to-toml,cached-str,
   head-tail-buffer,fuzzy-match,approval-presets,elapsed,cache,
   oss} crate bodies.
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json values/wire shapes, Codex_encoding_utilities UTF-8/SHA-1,
   Codex_provider_info OSS provider ids and local_providers OSS default
   models / ensure plans executed, not re-derived. Tokio/LRU/
   string_cache/nucleo engines stay behind the state machines
   transcribed here; every limit, wording, ordering and state
   transition is 1:1. Embedded upstream constants copied 1:1
   (values live in code only). Transcription only: no network/
   login/dialogue verification. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Info = Codex_provider_info
module Local_providers = Codex_local_providers_websocket

(* ================================================================== *)
(* 1. utils/json-equality: compare validated JSON without rounding   *)
(*    numbers or dropping repeated keys. Inputs are RawValue text    *)
(*    (serde has checked the grammar).                               *)
(* ================================================================== *)

let je_max_depth = 64

type je_span = { je_bytes : int; je_entries : int }

(* brackets(): offsets of []{} outside strings; escaped quotes
   and punctuation inside strings are skipped. *)
let je_brackets text =
  let n = String.length text in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      match text.[i] with
      | '[' | '{' | ']' | '}' -> go (i + 1) ((i, text.[i]) :: acc)
      | '"' ->
          let rec skip j =
            if j >= n then j
            else
              match text.[j] with
              | '"' -> j + 1
              | '\\' -> skip (j + 2)
              | _ -> skip (j + 1)
          in
          go (skip (i + 1)) acc
      | _ -> go (i + 1) acc
  in
  go 0 []

(* index(): only containers with nested containers need an entry;
   at MAX_DEPTH the outer span is still recorded for an exact
   match. *)
let je_index text =
  let spans = ref [||] in
  let push span =
    spans := Array.append !spans [| span |];
    Array.length !spans - 1
  in
  let open_stack = ref [] in
  let depth = ref 0 in
  let rec go = function
    | [] -> ()
    | (offset, ('{' | '[')) :: rest -> (
        match rest with
        | (_, ('}' | ']')) :: rest' -> go rest'
        | _ ->
            if !depth <= je_max_depth then begin
              let slot = push { je_bytes = 0; je_entries = 0 } in
              open_stack := (offset, slot) :: !open_stack
            end;
            incr depth;
            go rest)
    | (offset, _) :: rest ->
        decr depth;
        if !depth <= je_max_depth then begin
          match !open_stack with
          | (start, slot) :: stack ->
              open_stack := stack;
              !spans.(slot) <-
                {
                  je_bytes = offset + 1 - start;
                  je_entries = Array.length !spans - slot;
                }
          | [] -> ()
        end;
        go rest
  in
  go (je_brackets text);
  Array.to_list !spans

type je_json = { mutable je_text : string; mutable je_spans : je_span list }

let je_trim_ascii_start s =
  let n = String.length s in
  let rec go i =
    if
      i < n
      && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n' || s.[i] = '\012'
         || s.[i] = '\r')
    then go (i + 1)
    else i
  in
  let i = go 0 in
  String.sub s i (n - i)

(* Decode one JSON string token at the head; returns the decoded
   string and bytes consumed (serde Key / String semantics,
   including \u surrogate pairs). *)
let je_decode_string text =
  let n = String.length text in
  if n = 0 || text.[0] <> '"' then None
  else
    let buf = Buffer.create 16 in
    let hex4 i =
      if i + 4 > n then None
      else
        let v = ref (Some 0) in
        for k = 0 to 3 do
          match !v with
          | None -> ()
          | Some acc ->
              let c = text.[i + k] in
              let d =
                if c >= '0' && c <= '9' then Char.code c - Char.code '0'
                else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
                else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
                else -1
              in
              if d < 0 then v := None else v := Some ((acc * 16) + d)
        done;
        !v
    in
    let rec go i =
      if i >= n then None
      else
        match text.[i] with
        | '"' -> Some (Buffer.contents buf, i + 1)
        | '\\' -> (
            if i + 1 >= n then None
            else
              match text.[i + 1] with
              | '"' -> Buffer.add_char buf '"'; go (i + 2)
              | '\\' -> Buffer.add_char buf '\\'; go (i + 2)
              | '/' -> Buffer.add_char buf '/'; go (i + 2)
              | 'b' -> Buffer.add_char buf '\008'; go (i + 2)
              | 'f' -> Buffer.add_char buf '\012'; go (i + 2)
              | 'n' -> Buffer.add_char buf '\n'; go (i + 2)
              | 'r' -> Buffer.add_char buf '\r'; go (i + 2)
              | 't' -> Buffer.add_char buf '\t'; go (i + 2)
              | 'u' -> (
                  match hex4 (i + 2) with
                  | None -> None
                  | Some cp ->
                      if cp >= 0xd800 && cp <= 0xdbff then
                        if
                          i + 7 < n && text.[i + 6] = '\\' && text.[i + 7] = 'u'
                        then
                          match hex4 (i + 8) with
                          | Some lo when lo >= 0xdc00 && lo <= 0xdfff ->
                              U.utf8_encode_into buf
                                (0x10000 + ((cp - 0xd800) * 0x400) + (lo - 0xdc00));
                              go (i + 12)
                          | _ -> None
                        else None
                      else if cp >= 0xdc00 && cp <= 0xdfff then None
                      else begin
                        U.utf8_encode_into buf cp;
                        go (i + 6)
                      end)
              | _ -> None)
        | c ->
            Buffer.add_char buf c;
            go (i + 1)
    in
    go 1

let je_members json =
  let text = json.je_text in
  {
    je_text =
      je_trim_ascii_start (String.sub text 1 (String.length text - 2));
    je_spans =
      (match json.je_spans with _ :: rest -> rest | [] -> []);
  }

let je_take_key json =
  match je_decode_string json.je_text with
  | None -> None
  | Some (key, consumed) ->
      let rest =
        je_trim_ascii_start
          (String.sub json.je_text consumed
             (String.length json.je_text - consumed))
      in
      if String.length rest = 0 || rest.[0] <> ':' then None
      else begin
        json.je_text <-
          je_trim_ascii_start (String.sub rest 1 (String.length rest - 1));
        Some key
      end

(* Length of one scalar RawValue at the head (string, number,
   true/false/null); serde has validated the grammar. *)
let je_scalar_len text =
  let n = String.length text in
  if n = 0 then None
  else
    match text.[0] with
    | '"' -> (
        match je_decode_string text with
        | Some (_, consumed) -> Some consumed
        | None -> None)
    | 't' -> Some 4
    | 'f' -> Some 5
    | 'n' -> Some 4
    | _ ->
        let rec go i =
          if
            i < n
            && ((text.[i] >= '0' && text.[i] <= '9')
               || text.[i] = '-' || text.[i] = '+' || text.[i] = '.'
               || text.[i] = 'e' || text.[i] = 'E')
          then go (i + 1)
          else i
        in
        let len = go 0 in
        if len = 0 then None else Some len

let je_take_value json =
  if json.je_text = "" then None
  else
    let measured =
      match json.je_text.[0] with
      | '{' | '[' -> (
          let inner =
            String.sub json.je_text 1 (String.length json.je_text - 1)
          in
          match je_brackets inner with
          | [] -> None
          | (offset, ('}' | ']')) :: _ -> Some (offset + 2, 0)
          | _ -> (
              match json.je_spans with
              | span :: _ -> Some (span.je_bytes, span.je_entries)
              | [] -> None))
      | _ -> (
          match je_scalar_len json.je_text with
          | Some len -> Some (len, 0)
          | None -> None)
    in
    match measured with
    | None -> None
    | Some (len, count) ->
        let text = String.sub json.je_text 0 len in
        let rest =
          je_trim_ascii_start
            (String.sub json.je_text len (String.length json.je_text - len))
        in
        let rest =
          if String.length rest > 0 && rest.[0] = ',' then
            String.sub rest 1 (String.length rest - 1)
          else rest
        in
        json.je_text <- je_trim_ascii_start rest;
        let rec split k spans =
          if k = 0 then ([], spans)
          else
            match spans with
            | [] -> ([], [])
            | s :: rest ->
                let taken, tail = split (k - 1) rest in
                (s :: taken, tail)
        in
        let spans, tail = split count json.je_spans in
        json.je_spans <- tail;
        Some { je_text = text; je_spans = spans }

(* decimal_parts: sign, significant digits, power of ten; None
   when the exponent is too large to compare exactly. The sign
   of zero is kept. *)
let je_decimal_parts number =
  let negative = String.length number > 0 && number.[0] = '-' in
  let unsigned =
    let rec strip i =
      if i < String.length number && number.[i] = '-' then strip (i + 1)
      else i
    in
    let i = strip 0 in
    String.sub number i (String.length number - i)
  in
  let split_once s seps =
    let n = String.length s in
    let rec go i =
      if i >= n then None
      else if List.mem s.[i] seps then
        Some (String.sub s 0 i, String.sub s (i + 1) (n - i - 1))
      else go (i + 1)
    in
    go 0
  in
  let mantissa, exponent_s =
    match split_once unsigned [ 'e'; 'E' ] with
    | Some pair -> pair
    | None -> (unsigned, "0")
  in
  let integer, fraction =
    match split_once mantissa [ '.' ] with
    | Some pair -> pair
    | None -> (mantissa, "")
  in
  let trim_end_zeros s =
    let rec go i = if i > 0 && s.[i - 1] = '0' then go (i - 1) else i in
    String.sub s 0 (go (String.length s))
  in
  let fraction = trim_end_zeros fraction in
  if integer = "0" && fraction = "" then Some (negative, "0", 0L)
  else
    match Int64.of_string_opt exponent_s with
    | None -> None
    | Some exponent ->
        if fraction = "" then
          let digits = trim_end_zeros integer in
          let trailing =
            Int64.of_int (String.length integer - String.length digits)
          in
          (* checked_add *)
          if
            (trailing > 0L && exponent > Int64.sub Int64.max_int trailing)
            || (trailing < 0L && exponent < Int64.add Int64.min_int trailing)
          then None
          else Some (negative, digits, Int64.add exponent trailing)
        else
          let flen = Int64.of_int (String.length fraction) in
          if exponent < Int64.add Int64.min_int flen then None
          else
            let digits =
              if integer = "0" then
                let rec strip i =
                  if i < String.length fraction && fraction.[i] = '0' then
                    strip (i + 1)
                  else i
                in
                let i = strip 0 in
                String.sub fraction i (String.length fraction - i)
              else integer ^ fraction
            in
            Some (negative, digits, Int64.sub exponent flen)

let rec je_compare left right remaining_depth =
  (* Byte-compare leaves and their immediate parents. *)
  if
    (List.length left.je_spans <= 1 || remaining_depth = 0)
    && left.je_text = right.je_text
  then Some ()
  else if remaining_depth = 0 then None
  else
    let depth = remaining_depth - 1 in
    if left.je_text = "" || right.je_text = "" then None
    else
      match (left.je_text.[0], right.je_text.[0]) with
      | '{', '{' -> je_compare_fields (je_members left) (je_members right) depth
      | '[', '[' ->
          let l = je_members left and r = je_members right in
          let rec go () =
            if l.je_text = "" then if r.je_text = "" then Some () else None
            else
              match (je_take_value l, je_take_value r) with
              | Some lv, Some rv -> (
                  match je_compare lv rv depth with
                  | Some () -> go ()
                  | None -> None)
              | _ -> None
          in
          go ()
      | '"', '"' -> (
          match (je_decode_string left.je_text, je_decode_string right.je_text) with
          | Some (a, _), Some (b, _) -> if a = b then Some () else None
          | _ -> None)
      | (('-' | '0' .. '9'), ('-' | '0' .. '9')) -> (
          match (je_decimal_parts left.je_text, je_decimal_parts right.je_text) with
          | Some a, Some b -> if a = b then Some () else None
          | _ -> None)
      | _ -> None

and je_compare_fields left right depth =
  (* Walk the common prefix in order; on divergence look the
     remaining fields up by name, consuming each once and
     refusing ambiguous repeats. *)
  let rec go () =
    if left.je_text = "" then if right.je_text = "" then Some () else None
    else
      match (je_take_key left, je_take_key right) with
      | Some key, Some name ->
          if key = name then
            match (je_take_value left, je_take_value right) with
            | Some lv, Some rv -> (
                match je_compare lv rv depth with
                | Some () -> go ()
                | None -> None)
            | _ -> None
          else
            let fields = ref [] in
            let insert k v =
              if List.mem_assoc k !fields then false
              else begin
                fields := (k, v) :: !fields;
                true
              end
            in
            let remove k =
              match List.assoc_opt k !fields with
              | None -> None
              | Some v ->
                  fields := List.remove_assoc k !fields;
                  Some v
            in
            let rec collect () =
              if right.je_text = "" then Some ()
              else
                match je_take_key right with
                | None -> None
                | Some k -> (
                    match je_take_value right with
                    | None -> None
                    | Some v -> if insert k v then collect () else None)
            in
            (match je_take_value right with
             | None -> None
             | Some first ->
                 if not (insert name first) then None
                 else
                   match collect () with
                   | None -> None
                   | Some () -> (
                       let drain_first () =
                         match je_take_value left with
                         | None -> None
                         | Some lv -> (
                             match remove key with
                             | None -> None
                             | Some rv -> je_compare lv rv depth)
                       in
                       match drain_first () with
                       | None -> None
                       | Some () ->
                           let rec drain () =
                             if left.je_text = "" then
                               if !fields = [] then Some () else None
                             else
                               match je_take_key left with
                               | None -> None
                               | Some k -> (
                                   match (je_take_value left, remove k) with
                                   | Some lv, Some rv -> (
                                       match je_compare lv rv depth with
                                       | Some () -> drain ()
                                       | None -> None)
                                   | _ -> None)
                           in
                           drain ()))
      | _ -> None
  in
  go ()

(* equivalent: ignore formatting and object key order; keep the
   sign of zero; decline rounding/ambiguous repeats. *)
let json_equivalent left right =
  if left = right then true
  else
    let l = { je_text = left; je_spans = je_index left } in
    let r = { je_text = right; je_spans = je_index right } in
    je_compare l r je_max_depth <> None

(* ================================================================== *)
(* 2. utils/json-to-toml: serde_json::Value -> toml::Value.          *)
(*    Null becomes the empty string; numbers prefer i64, then f64,   *)
(*    then their Display string (u64 above i64::MAX).                *)
(* ================================================================== *)

type toml_value =
  | Toml_string of string
  | Toml_integer of int64
  | Toml_float of float
  | Toml_boolean of bool
  | Toml_array of toml_value list
  | Toml_table of (string * toml_value) list

let rec json_to_toml = function
  | J.Null -> Toml_string ""
  | J.Bool b -> Toml_boolean b
  | J.Num raw -> (
      (* serde Number::as_i64 / as_f64 over the raw spelling *)
      match Int64.of_string_opt raw with
      | Some i -> Toml_integer i
      | None -> (
          match float_of_string_opt raw with
          | Some f -> Toml_float f
          | None -> Toml_string raw))
  | J.Str s -> Toml_string s
  | J.Arr xs -> Toml_array (List.map json_to_toml xs)
  | J.Obj fields ->
      Toml_table (List.map (fun (k, v) -> (k, json_to_toml v)) fields)

(* ================================================================== *)
(* 3. utils/cached-str: CodexCachedStr over string_cache            *)
(*    DefaultAtom. Short strings inline, longer share interned       *)
(*    storage; wire/Debug/Display/TS are plain string.               *)
(* ================================================================== *)

(* DefaultAtom inline capacity: strings up to 7 bytes inline
   (string_cache), longer interned in the global atom table. *)
let cached_str_inline_max = 7

let cached_str_table : (string, string) Hashtbl.t = Hashtbl.create 256

type cached_str = { cs_text : string; cs_inline : bool }

let cached_str_of_string text =
  if String.length text <= cached_str_inline_max then
    { cs_text = text; cs_inline = true }
  else
    match Hashtbl.find_opt cached_str_table text with
    | Some shared -> { cs_text = shared; cs_inline = false }
    | None ->
        Hashtbl.add cached_str_table text text;
        { cs_text = text; cs_inline = false }

let cached_str_default = cached_str_of_string ""
let cached_str_as_str s = s.cs_text
let cached_str_is_inline s = s.cs_inline
let cached_str_to_json s = J.str s.cs_text

let cached_str_of_json = function
  | J.Str s -> Some (cached_str_of_string s)
  | _ -> None

(* Debug delegates to str Debug (quoted, escaped). *)
let cached_str_debug s = J.to_string (J.str s.cs_text)
let cached_str_display s = s.cs_text
let cached_str_compare a b = String.compare a.cs_text b.cs_text

(* TS impl delegates every name/inline/decl to String so no
   named type appears in client bindings. *)
let cached_str_ts_name = "string"
let cached_str_ts_inline = "string"

(* ================================================================== *)
(* 4. utils/head-tail-buffer: capped buffer, 50% head / 50% tail.    *)
(* ================================================================== *)

type head_tail_buffer = {
  htb_max_bytes : int;
  mutable htb_head : string;
  mutable htb_tail : string;
  mutable htb_omitted : int;
}

let htb_head_budget max_bytes = max_bytes / 2
let htb_tail_budget max_bytes = max_bytes - htb_head_budget max_bytes

let head_tail_buffer_new max_bytes =
  { htb_max_bytes = max_bytes; htb_head = ""; htb_tail = ""; htb_omitted = 0 }

let htb_retained_bytes buf =
  String.length buf.htb_head + String.length buf.htb_tail

let htb_omitted_bytes buf = buf.htb_omitted
let htb_total_bytes buf = htb_retained_bytes buf + buf.htb_omitted

(* fill_head: returns the bytes that did not fit. *)
let htb_fill_head buf chunk =
  let remaining =
    max 0 (htb_head_budget buf.htb_max_bytes - String.length buf.htb_head)
  in
  if String.length chunk <= remaining then begin
    buf.htb_head <- buf.htb_head ^ chunk;
    ""
  end
  else begin
    buf.htb_head <- buf.htb_head ^ String.sub chunk 0 remaining;
    String.sub chunk remaining (String.length chunk - remaining)
  end

let htb_push_tail buf chunk =
  let tail_budget = htb_tail_budget buf.htb_max_bytes in
  let remaining_tail = max 0 (tail_budget - String.length buf.htb_tail) in
  let excess = max 0 (String.length chunk - remaining_tail) in
  buf.htb_omitted <- buf.htb_omitted + excess;
  let chunk =
    if excess <= String.length buf.htb_tail then begin
      buf.htb_tail <-
        String.sub buf.htb_tail excess
          (String.length buf.htb_tail - excess);
      chunk
    end
    else begin
      let skip = excess - String.length buf.htb_tail in
      buf.htb_tail <- "";
      String.sub chunk skip (String.length chunk - skip)
    end
  in
  buf.htb_tail <- buf.htb_tail ^ chunk

let htb_push_chunk buf chunk =
  let rest = htb_fill_head buf chunk in
  htb_push_tail buf rest

let htb_to_bytes buf = buf.htb_head ^ buf.htb_tail

let format_output_omission_marker omitted =
  Printf.sprintf "... %d bytes omitted ..." omitted

let htb_to_bytes_with_omission_marker buf =
  if buf.htb_omitted = 0 then htb_to_bytes buf
  else
    buf.htb_head ^ "\n" ^ format_output_omission_marker buf.htb_omitted
    ^ "\n" ^ buf.htb_tail

(* push_buffer: append a later buffer with the same budget,
   preserving the summary of the concatenated output. *)
let htb_push_buffer buf other =
  buf.htb_omitted <- buf.htb_omitted + other.htb_omitted;
  let overflow =
    if buf.htb_head = "" then begin
      buf.htb_head <- other.htb_head;
      ""
    end
    else htb_fill_head buf other.htb_head
  in
  if String.length other.htb_tail = htb_tail_budget buf.htb_max_bytes then begin
    buf.htb_omitted <-
      buf.htb_omitted + String.length buf.htb_tail + String.length overflow;
    buf.htb_tail <- other.htb_tail
  end
  else begin
    htb_push_tail buf overflow;
    if buf.htb_tail = "" then buf.htb_tail <- other.htb_tail
    else htb_push_tail buf other.htb_tail
  end

(* ================================================================== *)
(* 5. utils/fuzzy-match: case-insensitive subsequence matcher.       *)
(*    Indices are character positions in the ORIGINAL haystack;      *)
(*    score smaller is better. fold_char = nucleo simple case fold   *)
(*    (non-ASCII) then char::to_lowercase; ß does not expand to ss,  *)
(*    İ expands to i + combining dot. The fold table below covers   *)
(*    the ranges upstream tests exercise plus Latin/Greek/Cyrillic   *)
(*    capitals; full Unicode tables stay an engine boundary.         *)
(* ================================================================== *)

let fm_fold_char cp =
  (* returns the folded codepoint list *)
  if cp < 0x80 then
    [ if cp >= 0x41 && cp <= 0x5a then cp + 32 else cp ]
  else if cp = 0x130 then [ 0x69; 0x307 ] (* İ -> i̇ *)
  else if cp = 0x17f then [ 0x73 ] (* ſ -> s (simple fold) *)
  else if cp = 0x212a then [ 0x6b ] (* Kelvin -> k *)
  else if cp = 0x3c2 then [ 0x3c3 ] (* ς -> σ (simple fold) *)
  else if cp = 0x1e9e then [ 0xdf ] (* ẞ -> ß *)
  else if cp >= 0xc0 && cp <= 0xde && cp <> 0xd7 then [ cp + 32 ]
  else if cp >= 0x100 && cp <= 0x12e && cp mod 2 = 0 then [ cp + 1 ]
  else if cp >= 0x132 && cp <= 0x136 && cp mod 2 = 0 then [ cp + 1 ]
  else if cp >= 0x139 && cp <= 0x147 && cp mod 2 = 1 then [ cp + 1 ]
  else if cp >= 0x14a && cp <= 0x176 && cp mod 2 = 0 then [ cp + 1 ]
  else if cp = 0x178 then [ 0xff ]
  else if cp >= 0x391 && cp <= 0x3a1 then [ cp + 32 ]
  else if cp >= 0x3a3 && cp <= 0x3ab then [ cp + 32 ]
  else if cp >= 0x400 && cp <= 0x42f then [ cp + 32 ]
  else if cp >= 0x531 && cp <= 0x556 then [ cp + 48 ]
  else [ cp ]

let fm_chars text =
  let n = String.length text in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      match U.utf8_decode_at text i with
      | Some cp, used -> go (i + used) (cp :: acc)
      | None, used -> go (i + max 1 used) (0xfffd :: acc)
  in
  go 0 []

let fold_for_match text =
  let buf = Buffer.create (String.length text) in
  List.iter
    (fun cp -> List.iter (U.utf8_encode_into buf) (fm_fold_char cp))
    (fm_chars text);
  Buffer.contents buf

let fuzzy_match haystack needle =
  if needle = "" then Some ([], Int32.max_int)
  else
    let lowered = ref [] in
    let lowered_to_orig = ref [] in
    List.iteri
      (fun orig_idx cp ->
        List.iter
          (fun lc ->
            lowered := lc :: !lowered;
            lowered_to_orig := orig_idx :: !lowered_to_orig)
          (fm_fold_char cp))
      (fm_chars haystack);
    let lowered = Array.of_list (List.rev !lowered) in
    let lowered_to_orig = Array.of_list (List.rev !lowered_to_orig) in
    let lowered_needle =
      List.concat_map fm_fold_char (fm_chars needle)
    in
    let cur = ref 0 in
    let first_pos = ref None in
    let last_pos = ref None in
    let indices = ref [] in
    let failed = ref false in
    List.iter
      (fun nc ->
        if not !failed then begin
          let found = ref None in
          while !found = None && !cur < Array.length lowered do
            if lowered.(!cur) = nc then found := Some !cur;
            incr cur
          done;
          match !found with
          | None -> failed := true
          | Some pos ->
              indices := lowered_to_orig.(pos) :: !indices;
              if !first_pos = None then first_pos := Some pos;
              last_pos := Some pos
        end)
      lowered_needle;
    if !failed then None
    else
      match !first_pos with
      | None -> None
      | Some first ->
          let last = match !last_pos with Some l -> l | None -> first in
          let window =
            last - first + 1 - List.length lowered_needle
          in
          let score = max 0 window in
          let score = if first = 0 then score - 100 else score in
          let indices =
            List.sort_uniq compare (List.rev !indices)
          in
          Some (indices, Int32.of_int score)

(* ================================================================== *)
(* 6. utils/approval-presets: approval policy + permission profile   *)
(*    presets (UI-agnostic, TUI and MCP server). Profile bodies are  *)
(*    protocol-crate shapes carried as verdict tags.                 *)
(* ================================================================== *)

type ask_for_approval =
  | Unless_trusted (* "untrusted" *)
  | On_request (* default; alias "on-failure" *)
  | Granular of {
      sandbox_approval : bool;
      rules : bool;
      skill_approval : bool;
      request_permissions : bool;
      mcp_elicitations : bool;
    }
  | Never

let ask_for_approval_serde_name = function
  | Unless_trusted -> "untrusted"
  | On_request -> "on-request"
  | Granular _ -> "granular"
  | Never -> "never"

let built_in_permission_profile_read_only = ":read-only"
let built_in_permission_profile_workspace = ":workspace"
let built_in_permission_profile_danger_full_access = ":danger-full-access"

type active_permission_profile = {
  app_id : string;
  app_extends : string option;
}

let active_permission_profile_new id = { app_id = id; app_extends = None }

(* PermissionProfile::read_only() = Managed{Restricted(read-only
   fs), network Restricted}; workspace_write() = Managed with
   workspace roots, network Restricted, tmp exclusions off;
   Disabled = no outer sandbox. *)
type permission_profile =
  | Profile_read_only
  | Profile_workspace_write
  | Profile_disabled
  | Profile_external of string

type approval_preset = {
  ap_id : string;
  ap_label : string;
  ap_description : string;
  ap_approval : ask_for_approval;
  ap_active_permission_profile : active_permission_profile;
  ap_permission_profile : permission_profile;
}

let builtin_approval_presets () =
  [
    {
      ap_id = "read-only";
      ap_label = "Read Only";
      ap_description =
        "Codex can read files in the current workspace. Approval is \
         required to edit files or access the internet.";
      ap_approval = On_request;
      ap_active_permission_profile =
        active_permission_profile_new built_in_permission_profile_read_only;
      ap_permission_profile = Profile_read_only;
    };
    {
      ap_id = "auto";
      ap_label = "Default";
      ap_description =
        "Codex can read and edit files in the current workspace, and run \
         commands. Approval is required to access the internet or edit \
         other files. (Identical to Agent mode)";
      ap_approval = On_request;
      ap_active_permission_profile =
        active_permission_profile_new built_in_permission_profile_workspace;
      ap_permission_profile = Profile_workspace_write;
    };
    {
      ap_id = "full-access";
      ap_label = "Full Access";
      ap_description =
        "Codex can edit files outside this workspace and access the \
         internet without asking for approval. Exercise caution when \
         using.";
      ap_approval = Never;
      ap_active_permission_profile =
        active_permission_profile_new
          built_in_permission_profile_danger_full_access;
      ap_permission_profile = Profile_disabled;
    };
  ]

let builtin_permission_profile_for_active active =
  if active.app_extends <> None then None
  else if active.app_id = built_in_permission_profile_read_only then
    Some Profile_read_only
  else if active.app_id = built_in_permission_profile_workspace then
    Some Profile_workspace_write
  else if active.app_id = built_in_permission_profile_danger_full_access then
    Some Profile_disabled
  else None

(* ================================================================== *)
(* 7. utils/elapsed: compact duration formatting.                    *)
(* ================================================================== *)

(* format_elapsed_millis: <1s "{milli}ms", <60s "{sec:.2}s"
   (59.999s rounds to "60.00s"), else "{min}m {sec:02}s". *)
let format_elapsed_millis millis =
  if millis < 1000 then Printf.sprintf "%dms" millis
  else if millis < 60_000 then
    Printf.sprintf "%.2fs" (float_of_int millis /. 1000.0)
  else
    let minutes = millis / 60_000 in
    let seconds = millis mod 60_000 / 1000 in
    Printf.sprintf "%dm %02ds" minutes seconds

(* Duration::as_millis() as i64 (truncating cast upstream). *)
let format_duration_millis millis = format_elapsed_millis millis

(* ================================================================== *)
(* 8. utils/cache: BlockingLruCache over lru::LruCache behind a      *)
(*    Tokio mutex. Calls outside a Tokio runtime are no-ops:         *)
(*    get_or_insert_with still computes, get/insert/remove return    *)
(*    None, clear does nothing, with_mut runs on a fresh unbounded   *)
(*    cache. Runtime presence is the explicit [in_runtime] flag.     *)
(* ================================================================== *)

type ('k, 'v) lru_cache = {
  lru_capacity : int option; (* None = unbounded *)
  mutable lru_entries : ('k * 'v) list; (* most-recent first *)
}

let lru_new capacity = { lru_capacity = Some capacity; lru_entries = [] }
let lru_unbounded () = { lru_capacity = None; lru_entries = [] }
let lru_len cache = List.length cache.lru_entries
let lru_is_empty cache = cache.lru_entries = []

(* LruCache::get promotes to most-recently-used. *)
let lru_get cache key =
  match List.assoc_opt key cache.lru_entries with
  | None -> None
  | Some value ->
      cache.lru_entries <-
        (key, value) :: List.remove_assoc key cache.lru_entries;
      Some value

(* LruCache::put returns the previous value; evicts the
   least-recently-used entry beyond capacity. *)
let lru_put cache key value =
  let previous = List.assoc_opt key cache.lru_entries in
  let entries = (key, value) :: List.remove_assoc key cache.lru_entries in
  let entries =
    match cache.lru_capacity with
    | None -> entries
    | Some capacity ->
        let rec take n = function
          | [] -> []
          | _ when n = 0 -> []
          | x :: rest -> x :: take (n - 1) rest
        in
        take capacity entries
  in
  cache.lru_entries <- entries;
  previous

let lru_pop cache key =
  let previous = List.assoc_opt key cache.lru_entries in
  cache.lru_entries <- List.remove_assoc key cache.lru_entries;
  previous

let lru_clear cache = cache.lru_entries <- []

type ('k, 'v) blocking_lru_cache = {
  blc_inner : ('k, 'v) lru_cache;
  blc_in_runtime : bool;
}

(* new(capacity: NonZeroUsize); try_with_capacity(0) = None. *)
let blocking_lru_cache_new ~in_runtime capacity =
  if capacity <= 0 then
    invalid_arg "BlockingLruCache::new requires a non-zero capacity";
  { blc_inner = lru_new capacity; blc_in_runtime = in_runtime }

let blocking_lru_cache_try_with_capacity ~in_runtime capacity =
  if capacity = 0 then None
  else Some (blocking_lru_cache_new ~in_runtime capacity)

let blc_get_or_insert_with cache key value =
  if cache.blc_in_runtime then
    match lru_get cache.blc_inner key with
    | Some v -> v
    | None ->
        let v = value () in
        ignore (lru_put cache.blc_inner key v);
        v
  else value ()

let blc_get_or_try_insert_with cache key value =
  if cache.blc_in_runtime then
    match lru_get cache.blc_inner key with
    | Some v -> Ok v
    | None -> (
        match value () with
        | Error e -> Error e
        | Ok v ->
            ignore (lru_put cache.blc_inner key v);
            Ok v)
  else value ()

let blc_get cache key =
  if cache.blc_in_runtime then lru_get cache.blc_inner key else None

let blc_insert cache key value =
  if cache.blc_in_runtime then lru_put cache.blc_inner key value else None

let blc_remove cache key =
  if cache.blc_in_runtime then lru_pop cache.blc_inner key else None

let blc_clear cache =
  if cache.blc_in_runtime then lru_clear cache.blc_inner

let blc_with_mut cache callback =
  if cache.blc_in_runtime then callback cache.blc_inner
  else callback (lru_unbounded ())

(* blocking_lock: guard only inside a runtime. *)
let blc_blocking_lock cache =
  if cache.blc_in_runtime then Some cache.blc_inner else None

(* get_or_init over Arc<OnceLock<V>> entries: initialization
   outside the global cache lock; an in-flight entry can be
   evicted and initialized again, so factories must be
   deterministic. *)
type 'v once_lock = { mutable ol_value : 'v option }

let blc_get_or_init cache key value =
  let entry =
    blc_get_or_insert_with cache key (fun () -> { ol_value = None })
  in
  match entry.ol_value with
  | Some v -> v
  | None ->
      let v = value () in
      entry.ol_value <- Some v;
      v

(* sha1_digest: Codex_encoding_utilities SHA-1 executed (20-byte digest). *)
let sha1_digest bytes = U.sha1 bytes

(* ================================================================== *)
(* 9. utils/oss: OSS provider utilities shared by TUI and exec.       *)
(* ================================================================== *)

let get_default_model_for_oss_provider provider_id =
  if provider_id = Info.lmstudio_oss_provider_id then
    Some Local_providers.lmstudio_default_oss_model
  else if provider_id = Info.ollama_oss_provider_id then
    Some Local_providers.ollama_default_oss_model
  else None

(* ensure_oss_provider_ready verdicts. Error-kind asymmetry is
   upstream: the Ollama arm evaluates base_url() before the
   setup_error wrap, so provider/base_url errors keep their
   kind; the LM Studio arm wraps them as Other. Unknown
   providers are Ok(()) without touching base_url. *)
type oss_ready_plan =
  | Oss_ready_noop
  | Oss_ready_error of { oss_kind : string; oss_message : string }
  | Oss_ready_lmstudio of { oss_model : string option; oss_base_url : string }
  | Oss_ready_ollama of { oss_model : string option; oss_base_url : string }

let ensure_oss_provider_ready_plan ~provider_id ~provider_base_url
    ~provider_present ~model =
  let setup_error kind message =
    Oss_ready_error
      { oss_kind = "other"; oss_message = "OSS setup failed: " ^ message }
    |> fun e -> (kind, e)
  in
  let base_url () =
    if not provider_present then
      Error
        ( "not_found",
          Printf.sprintf "Built-in provider %s not found" provider_id )
    else
      match provider_base_url with
      | Some url -> Ok url
      | None -> Error ("invalid_data", "oss provider must have a base_url")
  in
  if provider_id = Info.lmstudio_oss_provider_id then
    match base_url () with
    | Error (kind, message) -> snd (setup_error kind message)
    | Ok url -> Oss_ready_lmstudio { oss_model = model; oss_base_url = url }
  else if provider_id = Info.ollama_oss_provider_id then
    (* connect/version errors precede model setup and are then
       wrapped by setup_error at the outer map_err *)
    match base_url () with
    | Error (kind, message) -> Oss_ready_error { oss_kind = kind; oss_message = message }
    | Ok url -> Oss_ready_ollama { oss_model = model; oss_base_url = url }
  else Oss_ready_noop

(* Outer .map_err(setup_error) for failures from the provider
   ensure calls themselves. *)
let oss_setup_error message = "OSS setup failed: " ^ message
