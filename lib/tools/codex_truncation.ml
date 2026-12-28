(* Output truncation.
   Upstream: codex-rs/utils/string/src/truncate.rs
   (approx_token_count, plan_token_truncation,
   truncate_middle_chars), codex-rs/utils/output-truncation/src/lib.rs
   (formatted_truncate_text, with_serialization_allowance),
   codex-rs/protocol/src/protocol.rs (TruncationPolicy). *)

let approx_bytes_per_token = 4

type policy = Bytes of int | Tokens of int

let approx_token_count text =
  (String.length text + approx_bytes_per_token - 1) / approx_bytes_per_token

let approx_bytes_for_tokens tokens = tokens * approx_bytes_per_token

let approx_tokens_from_byte_count bytes =
  (bytes + approx_bytes_per_token - 1) / approx_bytes_per_token

let byte_budget = function
  | Bytes bytes -> bytes
  | Tokens tokens -> approx_bytes_for_tokens tokens

let token_budget = function
  | Bytes bytes -> approx_tokens_from_byte_count bytes
  | Tokens tokens -> tokens

(* with_serialization_allowance: policy * 1.2 *)
let with_serialization_allowance = function
  | Bytes bytes -> Bytes (int_of_float (float_of_int bytes *. 1.2))
  | Tokens tokens -> Tokens (int_of_float (float_of_int tokens *. 1.2))

(* UTF-8 boundary helpers mirroring Rust str::floor_char_boundary /
   ceil_char_boundary. *)
let is_continuation_byte s i =
  i < String.length s && Char.code s.[i] land 0xC0 = 0x80

let floor_char_boundary s i =
  let i = min i (String.length s) in
  let rec go i = if i > 0 && is_continuation_byte s i then go (i - 1) else i in
  go i

let ceil_char_boundary s i =
  let len = String.length s in
  let i = min i len in
  let rec go i = if i < len && is_continuation_byte s i then go (i + 1) else i in
  go i

let split_budget budget =
  let left = budget / 2 in
  (left, budget - left)

(* plan_token_truncation + TextTruncation::apply *)
let truncate_middle_with_token_budget s max_tokens =
  let max_bytes = approx_bytes_for_tokens max_tokens in
  if String.length s <= max_bytes then (s, None)
  else begin
    let left_budget, right_budget = split_budget max_bytes in
    let removed_start = floor_char_boundary s left_budget in
    let removed_end =
      ceil_char_boundary s (String.length s - right_budget)
    in
    let removed_tokens =
      approx_tokens_from_byte_count (String.length s - max_bytes)
    in
    let marker = Printf.sprintf "\xe2\x80\xa6%d tokens truncated\xe2\x80\xa6" removed_tokens in
    let truncated =
      String.sub s 0 removed_start
      ^ marker
      ^ String.sub s removed_end (String.length s - removed_end)
    in
    if truncated = s then (truncated, None)
    else (truncated, Some (approx_token_count s))
  end

(* split_string: count removed chars between prefix/suffix budgets *)
let split_string s beginning_bytes end_bytes =
  if s = "" then (0, "", "")
  else begin
    let len = String.length s in
    let tail_start_target = max 0 (len - end_bytes) in
    let prefix_end = ref 0 in
    let suffix_start = ref len in
    let removed_chars = ref 0 in
    let suffix_started = ref false in
    let i = ref 0 in
    while !i < len do
      let char_len =
        let c = Char.code s.[!i] in
        if c < 0x80 then 1
        else if c < 0xE0 then 2
        else if c < 0xF0 then 3
        else 4
      in
      let char_end = min len (!i + char_len) in
      if char_end <= beginning_bytes then prefix_end := char_end
      else if !i >= tail_start_target then begin
        if not !suffix_started then begin
          suffix_start := !i;
          suffix_started := true
        end
      end
      else incr removed_chars;
      i := char_end
    done;
    if !suffix_start < !prefix_end then suffix_start := !prefix_end;
    ( !removed_chars,
      String.sub s 0 !prefix_end,
      String.sub s !suffix_start (len - !suffix_start) )
  end

(* truncate_middle_chars *)
let truncate_middle_chars s max_bytes =
  if String.length s <= max_bytes then s
  else begin
    let left_budget, right_budget = split_budget max_bytes in
    let removed_chars, left, right = split_string s left_budget right_budget in
    Printf.sprintf "%s\xe2\x80\xa6%d chars truncated\xe2\x80\xa6%s" left
      removed_chars right
  end

(* truncate_text (output-truncation) *)
let truncate_text content policy =
  match policy with
  | Bytes bytes -> truncate_middle_chars content bytes
  | Tokens tokens -> fst (truncate_middle_with_token_budget content tokens)

let count_lines s =
  (* Rust str::lines().count() *)
  if s = "" then 0
  else begin
    let n = ref 0 in
    String.iter (fun c -> if c = '\n' then incr n) s;
    if s.[String.length s - 1] = '\n' then !n else !n + 1
  end

(* formatted_truncate_text *)
let formatted_truncate_text content policy =
  if String.length content <= byte_budget policy then content
  else begin
    let original_token_count = approx_token_count content in
    let total_lines = count_lines content in
    let header =
      Printf.sprintf
        "Warning: truncated output (original token count: %d)\n\
         Total output lines: %d\n\n"
        original_token_count total_lines
    in
    header ^ truncate_text content policy
  end
