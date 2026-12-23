(* Protocol round 18, part 2: utils-adjacent live bodies
   (T2 protocol, 2026-12-23; transcription only, hard rule
   until 2026-12-24 07:36 CST: compile sanity only, no
   network/login/dialogue testing, no debugging).

   Upstream transcribed 1:1 (codex 52baeae):
   - codex-rs/utils/string/src/{lib,truncate,json}.rs:
     take_bytes_at_char_boundary, sanitize_metric_tag_value,
     find_uuids, normalize_markdown_hash_location_suffix,
     TextTruncation/plan_token_truncation,
     truncate_middle_chars (alias of the round-5 body),
     truncate_middle_with_marker,
     truncate_middle_with_token_budget, approx_token_count,
     approx_bytes_for_tokens, approx_tokens_from_byte_count,
     serialized_json_bytes, to_ascii_json_string,
     to_json_string_bounded.
   - codex-rs/protocol/src/protocol.rs TruncationPolicy
     (Bytes/Tokens, token_budget/byte_budget, Mul<f64>
     ceil, From TruncationPolicyConfig).
   - codex-rs/utils/output-truncation/src/lib.rs:
     ErrorContextBudget, with_serialization_allowance,
     formatted_truncate_text, truncate_text,
     truncate_mcp_tool_result (incl. CallToolResult
     without_auth_challenge from protocol/src/models.rs),
     truncate_function_output_payload, OutputBoundary
     normalization + formatted/mixed token-boundary
     formatters, truncate_function_output_items_with_policy,
     truncate_measured_tool_output(_with_metadata),
     approx_tokens_from_byte_count_i64.
   - codex-rs/utils/json-equality/src/lib.rs: equivalent
     (formatting/key-order insensitive, sign-of-zero kept,
     repeated-key ambiguity declined, MAX_DEPTH 64,
     decimal_parts exact number comparison).

   Reuse (iron rule): truncate_middle_chars and
   utf8_decode_at from Codex_protocol_error_state_decisions (round 5,
   itself the utils/string body); JSON value/printer from
   Codex_json (ococ lib/json.ml shape); FCO item types
   from Codex_models; CallToolResult + plain_output_text
   from Codex_event_payloads; TruncationPolicyConfig from
   Codex_openai_models. ococ has no output-truncation /
   json-equality code with codex semantics; no dune
   dependency on the ococ library. Wording/constants
   verbatim (copy-first). *)

module J = Codex_json
module Sem = Codex_protocol_error_state_decisions
module M = Codex_models
module P = Codex_event_payloads

(* ============================================================
   1. utils/string: char boundaries + approx tokens.
   APPROX_BYTES_PER_TOKEN = 4 upstream. Saturating
   arithmetic mirrors Rust usize saturating_* on 64-bit;
   OCaml int is 63-bit, so saturation caps at max_int
   (documented width delta, same shape). *)

let approx_bytes_per_token = 4

let saturating_add a b =
  if a > max_int - b then max_int else a + b

let saturating_mul a b =
  if a = 0 || b = 0 then 0
  else if a > max_int / b then max_int
  else a * b

let saturating_sub a b = if a < b then 0 else a - b

(* Rust str::floor_char_boundary: largest boundary <= i,
   clamped to len. Invalid UTF-8 cannot occur in a Rust
   &str; here decode failure advances one byte. *)
let floor_char_boundary s i =
  let n = String.length s in
  let i = max 0 (min i n) in
  let rec go pos =
    if pos >= i then pos
    else
      match Sem.utf8_decode_at s pos with
      | None -> pos
      | Some (_, len) ->
          if pos + len > i then pos else go (pos + len)
  in
  go 0

let ceil_char_boundary s i =
  let n = String.length s in
  let i = max 0 (min i n) in
  let rec go pos =
    if pos >= i then pos
    else
      match Sem.utf8_decode_at s pos with
      | None -> pos
      | Some (_, len) -> go (min n (pos + len))
  in
  go 0

let take_bytes_at_char_boundary s maxb =
  String.sub s 0 (floor_char_boundary s maxb)

let approx_token_count text =
  saturating_add (String.length text) (approx_bytes_per_token - 1)
  / approx_bytes_per_token

let approx_bytes_for_tokens tokens =
  saturating_mul tokens approx_bytes_per_token

let approx_tokens_from_byte_count bytes =
  Int64.div
    (Int64.add (Int64.of_int bytes)
       (Int64.of_int (approx_bytes_per_token - 1)))
    (Int64.of_int approx_bytes_per_token)

let approx_tokens_from_byte_count_i64 bytes =
  if bytes <= 0L then 0L
  else
    let n =
      if bytes > Int64.of_int max_int then max_int
      else Int64.to_int bytes
    in
    approx_tokens_from_byte_count n

(* ============================================================
   2. utils/string truncate.rs: TextTruncation plan. *)

type text_truncation = {
  tt_removed_start : int;
  tt_removed_end : int;
  tt_marker : string;
}

let assemble_truncated_output prefix suffix marker =
  prefix ^ marker ^ suffix

let text_truncation_apply tt original =
  assemble_truncated_output
    (String.sub original 0 tt.tt_removed_start)
    (String.sub original tt.tt_removed_end
       (String.length original - tt.tt_removed_end))
    tt.tt_marker

let split_budget budget =
  let left = budget / 2 in
  (left, budget - left)

let plan_token_truncation s max_tokens =
  let max_bytes = approx_bytes_for_tokens max_tokens in
  if String.length s <= max_bytes then None
  else
    let left_budget, right_budget = split_budget max_bytes in
    let removed_start = floor_char_boundary s left_budget in
    let removed_end =
      ceil_char_boundary s (String.length s - right_budget)
    in
    let removed_tokens =
      approx_tokens_from_byte_count (String.length s - max_bytes)
    in
    Some
      { tt_removed_start = removed_start;
        tt_removed_end = removed_end;
        tt_marker =
          Printf.sprintf "\226\128\166%Ld tokens truncated\226\128\166"
            removed_tokens }

(* Round-5 body is this exact function; alias, not copy. *)
let truncate_middle_chars = Sem.truncate_middle_chars

let truncate_middle_with_marker s max_bytes marker =
  if String.length s <= max_bytes then s
  else if max_bytes < String.length marker then
    take_bytes_at_char_boundary s max_bytes
  else
    let content_budget = max_bytes - String.length marker in
    let left_budget, right_budget = split_budget content_budget in
    let prefix_end = floor_char_boundary s left_budget in
    let suffix_start =
      ceil_char_boundary s
        (saturating_sub (String.length s) right_budget)
    in
    assemble_truncated_output
      (String.sub s 0 prefix_end)
      (String.sub s suffix_start (String.length s - suffix_start))
      marker

let truncate_middle_with_token_budget s max_tokens =
  match plan_token_truncation s max_tokens with
  | None -> (s, None)
  | Some tt ->
      let truncated = text_truncation_apply tt s in
      if truncated = s then (truncated, None)
      else (truncated, Some (Int64.of_int (approx_token_count s)))

(* ============================================================
   3. utils/string lib.rs: metric tag / uuids / markdown
   hash location suffix. *)

let sanitize_metric_tag_value value =
  let max_len = 256 in
  let buf = Buffer.create (String.length value) in
  let rec go i =
    if i < String.length value then
      match Sem.utf8_decode_at value i with
      | None -> ()
      | Some (cp, len) ->
          let ok =
            (cp >= 0x30 && cp <= 0x39)
            || (cp >= 0x41 && cp <= 0x5A)
            || (cp >= 0x61 && cp <= 0x7A)
            || cp = 0x2E || cp = 0x5F || cp = 0x2D || cp = 0x2F
          in
          Buffer.add_char buf (if ok then Char.chr cp else '_');
          go (i + len)
  in
  go 0;
  let sanitized = Buffer.contents buf in
  (* trim_matches('_') both ends *)
  let n = String.length sanitized in
  let lo = ref 0 and hi = ref n in
  while !lo < !hi && sanitized.[!lo] = '_' do
    incr lo
  done;
  while !hi > !lo && sanitized.[!hi - 1] = '_' do
    decr hi
  done;
  let trimmed = String.sub sanitized !lo (!hi - !lo) in
  let has_alnum =
    let rec scan i =
      i < String.length trimmed
      &&
      (let c = trimmed.[i] in
       (c >= '0' && c <= '9')
       || (c >= 'A' && c <= 'Z')
       || (c >= 'a' && c <= 'z')
       || scan (i + 1))
    in
    scan 0
  in
  if trimmed = "" || not has_alnum then "unspecified"
  else if String.length trimmed <= max_len then trimmed
  else String.sub trimmed 0 max_len

(* regex_lite [0-9A-Fa-f]{8}-...{12}, leftmost non-overlapping
   find_iter semantics: scan every byte offset, on match
   jump past it. *)
let find_uuids s =
  let n = String.length s in
  let is_hex c =
    (c >= '0' && c <= '9')
    || (c >= 'A' && c <= 'F')
    || (c >= 'a' && c <= 'f')
  in
  let group_at i len =
    i + len <= n
    &&
    let rec all k = k = len || (is_hex s.[i + k] && all (k + 1)) in
    all 0
  in
  let match_at i =
    group_at i 8 && i + 36 <= n && s.[i + 8] = '-'
    && group_at (i + 9) 4 && s.[i + 13] = '-'
    && group_at (i + 14) 4 && s.[i + 18] = '-'
    && group_at (i + 19) 4 && s.[i + 23] = '-'
    && group_at (i + 24) 12
  in
  let rec go i acc =
    if i + 36 > n then List.rev acc
    else if match_at i then
      go (i + 36) (String.sub s i 36 :: acc)
    else go (i + 1) acc
  in
  go 0 []

let normalize_markdown_hash_location_suffix suffix =
  let strip_prefix p s =
    let lp = String.length p in
    if String.length s >= lp && String.sub s 0 lp = p then
      Some (String.sub s lp (String.length s - lp))
    else None
  in
  let split_once c s =
    match String.index_opt s c with
    | None -> None
    | Some i ->
        Some
          ( String.sub s 0 i,
            String.sub s (i + 1) (String.length s - i - 1) )
  in
  let parse_point point =
    match strip_prefix "L" point with
    | None -> None
    | Some rest -> (
        match split_once 'C' rest with
        | Some (line, column) -> Some (line, Some column)
        | None -> Some (rest, None))
  in
  match strip_prefix "#" suffix with
  | None -> None
  | Some fragment -> (
      let start, end_ =
        match split_once '-' fragment with
        | Some (a, b) -> (a, Some b)
        | None -> (fragment, None)
      in
      match parse_point start with
      | None -> None
      | Some (start_line, start_column) -> (
          let buf = Buffer.create 16 in
          Buffer.add_char buf ':';
          Buffer.add_string buf start_line;
          (match start_column with
           | Some c ->
               Buffer.add_char buf ':';
               Buffer.add_string buf c
           | None -> ());
          match end_ with
          | None -> Some (Buffer.contents buf)
          | Some e -> (
              match parse_point e with
              | None -> None
              | Some (end_line, end_column) ->
                  Buffer.add_char buf '-';
                  Buffer.add_string buf end_line;
                  (match end_column with
                   | Some c ->
                       Buffer.add_char buf ':';
                       Buffer.add_string buf c
                   | None -> ());
                  Some (Buffer.contents buf))))

(* ============================================================
   4. utils/string json.rs over Codex_json values.
   serialized_json_bytes counts compact serde_json bytes;
   to_ascii_json_string escapes non-ASCII string content
   as \uXXXX (surrogate pairs above BMP), keys included
   (serde formatter string fragments cover keys);
   to_json_string_bounded errors "JSON byte limit
   exceeded" (io WriteZero) past max_bytes. *)

let serialized_json_bytes (j : J.t) = String.length (J.to_string j)

let ascii_escape_into buf s =
  Buffer.add_char buf '"';
  let rec go i =
    if i < String.length s then
      match s.[i] with
      | '"' ->
          Buffer.add_string buf "\\\"";
          go (i + 1)
      | '\\' ->
          Buffer.add_string buf "\\\\";
          go (i + 1)
      | '\n' ->
          Buffer.add_string buf "\\n";
          go (i + 1)
      | '\r' ->
          Buffer.add_string buf "\\r";
          go (i + 1)
      | '\t' ->
          Buffer.add_string buf "\\t";
          go (i + 1)
      | '\b' ->
          Buffer.add_string buf "\\b";
          go (i + 1)
      | '\012' ->
          Buffer.add_string buf "\\f";
          go (i + 1)
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x" (Char.code c));
          go (i + 1)
      | c when Char.code c < 0x80 ->
          Buffer.add_char buf c;
          go (i + 1)
      | _ -> (
          match Sem.utf8_decode_at s i with
          | Some (cp, len) ->
              if cp < 0x10000 then
                Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
              else begin
                let v = cp - 0x10000 in
                Buffer.add_string buf
                  (Printf.sprintf "\\u%04x\\u%04x"
                     (0xD800 + (v lsr 10))
                     (0xDC00 + (v land 0x3FF)))
              end;
              go (i + len)
          | None -> go (i + 1))
  in
  go 0;
  Buffer.add_char buf '"'

let rec ascii_print_into buf = function
  | J.Null -> Buffer.add_string buf "null"
  | J.Bool b -> Buffer.add_string buf (if b then "true" else "false")
  | J.Number n -> Buffer.add_string buf n
  | J.String s -> ascii_escape_into buf s
  | J.Array xs ->
      Buffer.add_char buf '[';
      List.iteri
        (fun i x ->
          if i > 0 then Buffer.add_char buf ',';
          ascii_print_into buf x)
        xs;
      Buffer.add_char buf ']'
  | J.Object fields ->
      Buffer.add_char buf '{';
      List.iteri
        (fun i (k, v) ->
          if i > 0 then Buffer.add_char buf ',';
          ascii_escape_into buf k;
          Buffer.add_char buf ':';
          ascii_print_into buf v)
        fields;
      Buffer.add_char buf '}'

let to_ascii_json_string (j : J.t) =
  let buf = Buffer.create 256 in
  ascii_print_into buf j;
  Buffer.contents buf

let to_json_string_bounded (j : J.t) max_bytes :
    (string, string) result =
  let s = J.to_string j in
  if String.length s > max_bytes then
    Error "JSON byte limit exceeded"
  else Ok s

(* ============================================================
   5. protocol.rs TruncationPolicy. *)

type truncation_policy =
  | Truncation_bytes of int
  | Truncation_tokens of int

let truncation_policy_of_config
    (c : Codex_openai_models.truncation_policy_config) =
  match c.mode with
  | Codex_openai_models.Truncation_bytes ->
      Truncation_bytes (Int64.to_int c.limit)
  | Codex_openai_models.Truncation_tokens ->
      Truncation_tokens (Int64.to_int c.limit)

let truncation_policy_token_budget = function
  | Truncation_bytes bytes ->
      let t = approx_tokens_from_byte_count bytes in
      if t > Int64.of_int max_int then max_int else Int64.to_int t
  | Truncation_tokens tokens -> tokens

let truncation_policy_byte_budget = function
  | Truncation_bytes bytes -> bytes
  | Truncation_tokens tokens -> approx_bytes_for_tokens tokens

(* Mul<f64>: ceil(value * multiplier) as usize (Rust float
   to int saturates; negative/NaN become 0). *)
let truncation_policy_mul policy multiplier =
  let scale v =
    let f = ceil (float_of_int v *. multiplier) in
    if f <> f || f <= 0.0 then 0
    else if f >= float_of_int max_int then max_int
    else int_of_float f
  in
  match policy with
  | Truncation_bytes b -> Truncation_bytes (scale b)
  | Truncation_tokens t -> Truncation_tokens (scale t)

(* ============================================================
   6. utils/output-truncation lib.rs. *)

type error_context_budget = { mutable ecb_remaining : int }

let error_context_budget_max_detail = 256
let error_context_budget_max_total = 512

let error_context_budget_default () =
  { ecb_remaining = error_context_budget_max_total }

let error_context_budget_take budget error =
  let prefix =
    take_bytes_at_char_boundary error
      (min budget.ecb_remaining error_context_budget_max_detail)
  in
  budget.ecb_remaining <- budget.ecb_remaining - String.length prefix;
  prefix

let with_serialization_allowance policy =
  truncation_policy_mul policy 1.2

type output_boundary = {
  mutable ob_item_index : int;
  mutable ob_text_offset : int;
}

let rendered_offset (edit : text_truncation) boundary header_bytes =
  if boundary = 0 then 0
  else if boundary <= edit.tt_removed_start then header_bytes + boundary
  else
    header_bytes + edit.tt_removed_start
    + String.length edit.tt_marker
    + saturating_sub boundary edit.tt_removed_end

let truncate_text_with_plan content policy =
  match policy with
  | Truncation_bytes bytes -> (truncate_middle_chars content bytes, None)
  | Truncation_tokens tokens -> (
      match plan_token_truncation content tokens with
      | Some edit -> (text_truncation_apply edit content, Some edit)
      | None -> (content, None))

let truncate_text content policy =
  fst (truncate_text_with_plan content policy)

(* Rust str::lines().count(): split on \n, strip trailing
   \r per line, no final empty line. *)
let rust_lines_count s =
  if s = "" then 0
  else
    let n = String.length s in
    let rec count i acc =
      if i >= n then acc
      else if s.[i] = '\n' then
        if i = n - 1 then acc else count (i + 1) (acc + 1)
      else count (i + 1) acc
    in
    count 0 1

let format_truncated_text content policy boundaries =
  let original_token_count = approx_token_count content in
  let total_lines = rust_lines_count content in
  let header =
    Printf.sprintf
      "Warning: truncated output (original token count: %d)\n\
       Total output lines: %d\n\n"
      original_token_count total_lines
  in
  let snippet, edit = truncate_text_with_plan content policy in
  (match edit with
   | Some edit ->
       Array.iter
         (fun b ->
           b.ob_text_offset <-
             rendered_offset edit b.ob_text_offset
               (String.length header))
         boundaries
   | None -> ());
  header ^ snippet

let formatted_truncate_text content policy =
  if String.length content <= truncation_policy_byte_budget policy then
    content
  else format_truncated_text content policy [||]

(* models.rs CallToolResult::without_auth_challenge:
   remove _meta["mcp/www_authenticate"] if present. *)
let call_tool_result_without_auth_challenge (r : P.call_tool_result) :
    P.call_tool_result =
  match r.ctr_meta with
  | Some (J.Object fields)
    when List.mem_assoc "mcp/www_authenticate" fields ->
      { r with
        ctr_meta =
          Some
            (J.Object
               (List.filter
                  (fun (k, _) -> k <> "mcp/www_authenticate")
                  fields)) }
  | _ -> r

(* truncate_mcp_tool_result: returns the (possibly same)
   result; upstream Cow Borrowed = unchanged value here. *)
let truncate_mcp_tool_result (result : P.call_tool_result) max_bytes :
    P.call_tool_result =
  let serialized = J.to_string (P.call_tool_result_to_json result) in
  if String.length serialized <= max_bytes then result
  else
    let redacted = call_tool_result_without_auth_challenge result in
    let serialized =
      if redacted != result then
        J.to_string (P.call_tool_result_to_json redacted)
      else serialized
    in
    let serialized =
      if
        result.ctr_is_error <> Some true
        && result.ctr_structured_content = None
        && result.ctr_meta = None
      then
        let blocks = List.map P.mcp_plain_output_text result.ctr_content in
        if
          List.for_all Option.is_some blocks
          && List.exists
               (fun b -> Option.value b ~default:"" <> "")
               blocks
        then
          "Truncated tool output:"
          ^ String.concat ""
              (List.map
                 (fun b -> "\n" ^ Option.value b ~default:"")
                 blocks)
        else serialized
      else serialized
    in
    let link_budget = ref (max_bytes / 2) in
    let links = ref [] in
    List.iter
      (fun block ->
        if
          J.opt_string block "type" = Some "resource_link"
          && Option.is_some (J.opt_string block "uri")
        then
          let bytes = serialized_json_bytes block in
          if bytes < !link_budget then begin
            link_budget := !link_budget - (bytes + 1);
            links := block :: !links
          end)
      result.ctr_content;
    let links = List.rev !links in
    let rec loop preview_budget =
      let preview =
        if preview_budget = 0 then ""
        else
          truncate_text serialized (Truncation_bytes preview_budget)
      in
      let truncated : P.call_tool_result =
        { ctr_content =
            J.Object
              [ ("type", J.String "text"); ("text", J.String preview) ]
            :: links;
          ctr_structured_content = None;
          ctr_is_error = result.ctr_is_error;
          ctr_meta = None }
      in
      let truncated_len =
        String.length (J.to_string (P.call_tool_result_to_json truncated))
      in
      if truncated_len <= max_bytes || preview_budget = 0 then truncated
      else
        let next =
          min
            (saturating_mul preview_budget max_bytes / truncated_len)
            (saturating_sub preview_budget 1)
        in
        loop next
    in
    loop max_bytes

(* Mixed-output core: truncate_measured_output_iter.
   Items carry an audio token charge and metadata; emit
   shapes the retained tuple. Boundaries mutate in place. *)
let truncate_measured_output_iter items policy boundaries emit =
  let remaining =
    ref
      (match policy with
       | Truncation_bytes _ -> truncation_policy_byte_budget policy
       | Truncation_tokens _ -> truncation_policy_token_budget policy)
  in
  let omitted_text = ref 0 in
  let omitted_audio = ref 0 in
  let next_boundary = ref 0 in
  let out = ref [] in
  let out_len = ref 0 in
  let push v =
    out := v :: !out;
    incr out_len
  in
  List.iteri
    (fun index (item, audio_tokens, data) ->
      let item_out = !out_len in
      let item_policy =
        match policy with
        | Truncation_bytes _ -> Truncation_bytes !remaining
        | Truncation_tokens _ -> Truncation_tokens !remaining
      in
      let text_edit = ref None in
      let keep =
        match item with
        | M.Fco_input_text { text } when text = "" -> false
        | M.Fco_input_text _ when !remaining = 0 ->
            incr omitted_text;
            false
        | M.Fco_input_text { text } ->
            let cost =
              match policy with
              | Truncation_bytes _ -> String.length text
              | Truncation_tokens _ -> approx_token_count text
            in
            if cost <= !remaining then begin
              remaining := saturating_sub !remaining cost;
              true
            end
            else begin
              let snippet, edit =
                truncate_text_with_plan text item_policy
              in
              text_edit := edit;
              if snippet = "" then incr omitted_text
              else
                push
                  (emit
                     (M.Fco_input_text { text = snippet })
                     0 None);
              remaining := 0;
              false
            end
        | M.Fco_input_image _ | M.Fco_encrypted_content _ -> true
        | M.Fco_input_audio _ ->
            let cost =
              match policy with
              | Truncation_bytes _ ->
                  approx_bytes_for_tokens audio_tokens
              | Truncation_tokens _ -> audio_tokens
            in
            if cost <= !remaining then begin
              remaining := saturating_sub !remaining cost;
              true
            end
            else begin
              incr omitted_audio;
              false
            end
      in
      while
        !next_boundary < Array.length boundaries
        && boundaries.(!next_boundary).ob_item_index = index
      do
        let b = boundaries.(!next_boundary) in
        b.ob_item_index <- item_out;
        (match !text_edit with
         | Some edit ->
             b.ob_text_offset <- rendered_offset edit b.ob_text_offset 0
         | None -> if not keep then b.ob_text_offset <- 0);
        incr next_boundary
      done;
      if keep then push (emit item audio_tokens (Some data)))
    items;
  for i = !next_boundary to Array.length boundaries - 1 do
    boundaries.(i).ob_item_index <- !out_len;
    boundaries.(i).ob_text_offset <- 0
  done;
  if !omitted_text > 0 then
    push
      (emit
         (M.Fco_input_text
            { text =
                Printf.sprintf "[omitted %d text items ...]"
                  !omitted_text })
         0 None);
  if !omitted_audio > 0 then
    push
      (emit
         (M.Fco_input_text
            { text =
                Printf.sprintf "[omitted %d audio items ...]"
                  !omitted_audio })
         0 None);
  List.rev !out

let truncate_measured_tool_output items policy =
  truncate_measured_output_iter
    (List.map (fun (item, charge) -> (item, charge, ())) items)
    policy [||]
    (fun item charge _ -> (item, charge))

let truncate_measured_tool_output_with_metadata items policy =
  (* Metadata default for generated/omission items is the
     caller's M::default, modelled as None here; retained
     items carry Some data. *)
  truncate_measured_output_iter items policy [||]
    (fun item charge data -> (item, charge, data))

let truncate_output_items items policy estimate_audio boundaries =
  let measured =
    List.map
      (fun item ->
        let charge =
          match item with
          | M.Fco_input_audio { audio } -> estimate_audio audio
          | _ -> 0
        in
        (item, charge, ()))
      items
  in
  truncate_measured_output_iter measured policy boundaries
    (fun item _ _ -> item)

let truncate_function_output_items_with_policy items policy
    estimate_audio =
  truncate_output_items items policy estimate_audio [||]

let truncate_function_output_payload
    (output : M.function_call_output_payload) policy estimate_audio :
    M.function_call_output_payload =
  match output.body with
  | M.Fco_text text -> { output with body = M.Fco_text (truncate_text text policy) }
  | M.Fco_content_items items ->
      { output with
        body =
          M.Fco_content_items
            (truncate_function_output_items_with_policy items policy
               estimate_audio) }

let normalize_boundaries items boundaries =
  let previous = ref (0, 0) in
  Array.iter
    (fun b ->
      let item_index = min b.ob_item_index (List.length items) in
      let text_offset =
        match List.nth_opt items item_index with
        | Some (M.Fco_input_text { text }) ->
            floor_char_boundary text
              (min b.ob_text_offset (String.length text))
        | _ -> 0
      in
      previous := max !previous (item_index, text_offset);
      b.ob_item_index <- fst !previous;
      b.ob_text_offset <- snd !previous)
    boundaries

let formatted_output items policy estimate_audio boundaries =
  let combined_len = ref 0 in
  let all_text = ref true in
  List.iter
    (fun item ->
      match item with
      | M.Fco_input_text { text } ->
          combined_len :=
            !combined_len
            + (if !combined_len <> 0 then 1 else 0)
            + String.length text
      | _ -> all_text := false)
    items;
  if not !all_text then
    truncate_output_items items policy estimate_audio boundaries
  else if !combined_len <= truncation_policy_byte_budget policy then
    items
  else
    let combined = Buffer.create !combined_len in
    let next_boundary = ref 0 in
    List.iteri
      (fun index item ->
        match item with
        | M.Fco_input_text { text } ->
            if Buffer.length combined > 0 then
              Buffer.add_char combined '\n';
            while
              !next_boundary < Array.length boundaries
              && boundaries.(!next_boundary).ob_item_index = index
            do
              let b = boundaries.(!next_boundary) in
              b.ob_item_index <- 0;
              b.ob_text_offset <-
                b.ob_text_offset + Buffer.length combined;
              incr next_boundary
            done;
            Buffer.add_string combined text
        | _ -> ())
      items;
    let combined = Buffer.contents combined in
    for i = !next_boundary to Array.length boundaries - 1 do
      boundaries.(i).ob_item_index <- 0;
      boundaries.(i).ob_text_offset <- String.length combined
    done;
    [ M.Fco_input_text
        { text = format_truncated_text combined policy boundaries } ]

let formatted_truncate_function_output_items_with_policy items policy
    estimate_audio =
  formatted_output items policy estimate_audio [||]

let formatted_output_at_token_boundaries items max_tokens
    estimate_audio boundaries =
  normalize_boundaries items boundaries;
  formatted_output items (Truncation_tokens max_tokens) estimate_audio
    boundaries

let mixed_output_at_token_boundaries items max_tokens estimate_audio
    boundaries =
  normalize_boundaries items boundaries;
  truncate_output_items items (Truncation_tokens max_tokens)
    estimate_audio boundaries

(* ============================================================
   7. utils/json-equality equivalent. Inputs are validated
   JSON texts (serde RawValue upstream); comparison is
   formatting/key-order insensitive, keeps sign of zero,
   declines ambiguous repeated keys and exponents too
   large for exact i64 comparison, depth cap 64. *)

let json_equality_max_depth = 64

(* decimal_parts: (negative, digits, exponent) or None. *)
let decimal_parts number =
  let negative = String.length number > 0 && number.[0] = '-' in
  let unsigned =
    if negative then
      String.sub number 1 (String.length number - 1)
    else number
  in
  let mantissa, exponent_text =
    let rec find_e i =
      if i >= String.length unsigned then None
      else if unsigned.[i] = 'e' || unsigned.[i] = 'E' then Some i
      else find_e (i + 1)
    in
    match find_e 0 with
    | Some i ->
        ( String.sub unsigned 0 i,
          String.sub unsigned (i + 1)
            (String.length unsigned - i - 1) )
    | None -> (unsigned, "0")
  in
  let integer, fraction =
    match String.index_opt mantissa '.' with
    | Some i ->
        ( String.sub mantissa 0 i,
          String.sub mantissa (i + 1)
            (String.length mantissa - i - 1) )
    | None -> (mantissa, "")
  in
  let trim_end_zeros s =
    let hi = ref (String.length s) in
    while !hi > 0 && s.[!hi - 1] = '0' do
      decr hi
    done;
    String.sub s 0 !hi
  in
  let fraction = trim_end_zeros fraction in
  if integer = "0" && fraction = "" then Some (negative, "0", 0L)
  else
    match Int64.of_string_opt exponent_text with
    | None -> None
    | Some exponent ->
        if fraction = "" then
          let digits = trim_end_zeros integer in
          let trailing =
            Int64.of_int (String.length integer - String.length digits)
          in
          if
            exponent > Int64.sub Int64.max_int trailing
          then None
          else Some (negative, digits, Int64.add exponent trailing)
        else
          let flen = Int64.of_int (String.length fraction) in
          if exponent < Int64.add Int64.min_int flen then None
          else
            let digits =
              if integer = "0" then
                let lo = ref 0 in
                while
                  !lo < String.length fraction
                  && fraction.[!lo] = '0'
                do
                  incr lo
                done;
                String.sub fraction !lo
                  (String.length fraction - !lo)
              else integer ^ fraction
            in
            Some (negative, digits, Int64.sub exponent flen)

(* Recursive comparison over parsed values, preserving the
   upstream decline rules: repeated keys are ambiguous
   only when key order diverges (common-prefix walk
   consumes repeats in order); numbers compare by
   decimal_parts of their source text (Codex_json keeps
   source spelling, like RawValue). Depth beyond 64
   declines unless byte-identical (handled by caller
   equality on source text / identical subtrees). *)
let rec json_values_equivalent depth (a : J.t) (b : J.t) =
  if a = b then true
  else if depth <= 0 then false
  else
    match (a, b) with
    | J.Object fa, J.Object fb -> compare_fields depth fa fb
    | J.Array xa, J.Array xb ->
        List.length xa = List.length xb
        && List.for_all2 (json_values_equivalent (depth - 1)) xa xb
    | J.String x, J.String y -> x = y
    | J.Number x, J.Number y -> (
        match (decimal_parts x, decimal_parts y) with
        | Some p, Some q -> p = q
        | _ -> false)
    | _ -> false

and compare_fields depth fa fb =
  (* Common-prefix walk, then hash lookup of the rest
     with repeated-key refusal, mirroring compare_fields. *)
  let rec walk fa fb =
    match (fa, fb) with
    | [], [] -> true
    | [], _ | _, [] -> false
    | (ka, va) :: ra, (kb, vb) :: rb ->
        if ka = kb then
          json_values_equivalent (depth - 1) va vb && walk ra rb
        else
          let fields = ref [ (kb, vb) ] in
          let ambiguous = ref false in
          List.iter
            (fun (k, v) ->
              if List.mem_assoc k !fields then ambiguous := true
              else fields := (k, v) :: !fields)
            rb;
          if !ambiguous then false
          else
            let rec consume = function
              | [] -> !fields = []
              | (k, v) :: rest -> (
                  match List.assoc_opt k !fields with
                  | None -> false
                  | Some other ->
                      fields :=
                        List.filter (fun (k', _) -> k' <> k) !fields;
                      json_values_equivalent (depth - 1) v other
                      && consume rest)
            in
            consume ((ka, va) :: ra)
  in
  walk fa fb

let json_equivalent left_text right_text =
  if left_text = right_text then true
  else
    match
      ( (try Some (J.of_string left_text) with _ -> None),
        try Some (J.of_string right_text) with _ -> None )
    with
    | Some a, Some b ->
        json_values_equivalent json_equality_max_depth a b
    | _ -> false
