(* Output truncation budgets: 1:1 semantic transcription of
   upstream utils/output-truncation/src/lib.rs plus the
   protocol shapes it budgets over (TruncationPolicy in
   protocol/src/protocol.rs, CallToolResult / plain_output_text
   / without_auth_challenge in protocol/src/mcp.rs and
   models.rs, FunctionCallOutputContentItem variants) at
   52baeae. Copy-style reuse: Codex_string_truncation plans,
   markers and approx counters executed, Codex_json wire
   shapes for MCP blocks; no ocaml_opencode_lib link;
   sqrequest engine unchanged. Embedded upstream constants
   (budgets, header/omission wording, auth-challenge key)
   copied 1:1. Transcription only: no network/login/dialogue
   verification. *)

module J = Codex_json
module S = Codex_string_truncation

(* ================================================================== *)
(* TruncationPolicy (protocol.rs)                                     *)
(* ================================================================== *)

type truncation_policy = Bytes of int | Tokens of int

(* token_budget: Bytes converts through approx tokens
   (usize::try_from of the i64 count, saturating to MAX). *)
let truncation_policy_token_budget = function
  | Bytes bytes ->
      let tokens = S.approx_tokens_from_byte_count bytes in
      if tokens > Int64.of_int max_int then max_int
      else Int64.to_int tokens
  | Tokens tokens -> tokens

let truncation_policy_byte_budget = function
  | Bytes bytes -> bytes
  | Tokens tokens -> S.approx_bytes_for_tokens tokens

(* Mul<f64>: ceil of value * multiplier, cast to usize
   (negative/NaN saturate to 0, overflow to MAX). *)
let truncation_policy_mul policy multiplier =
  let scaled value =
    let product = ceil (float_of_int value *. multiplier) in
    if product <= 0.0 then 0
    else if product >= float_of_int max_int then max_int
    else int_of_float product
  in
  match policy with
  | Bytes bytes -> Bytes (scaled bytes)
  | Tokens tokens -> Tokens (scaled tokens)

(* From<TruncationPolicyConfig>: mode selects the variant,
   limit cast i64 -> usize (negative wraps upstream; the
   config layer validates non-negative limits). *)
type truncation_mode = Truncation_mode_bytes | Truncation_mode_tokens

let truncation_policy_of_config mode limit =
  match mode with
  | Truncation_mode_bytes -> Bytes limit
  | Truncation_mode_tokens -> Tokens limit

(* ================================================================== *)
(* ErrorContextBudget: 256 per detail, 512 total                      *)
(* ================================================================== *)

type error_context_budget = { mutable remaining_bytes : int }

let error_context_max_detail_bytes = 256
let error_context_max_total_bytes = 512

let error_context_budget_default () =
  { remaining_bytes = error_context_max_total_bytes }

(* Charge only the returned prefix so later errors can use
   any leftover bytes. *)
let error_context_budget_take budget error =
  let prefix =
    S.take_bytes_at_char_boundary error
      (min budget.remaining_bytes error_context_max_detail_bytes)
  in
  budget.remaining_bytes <- budget.remaining_bytes - String.length prefix;
  prefix

(* Adds the existing 20% allowance for serialization and
   headers. Saved history budgets already include it. *)
let with_serialization_allowance policy = truncation_policy_mul policy 1.2

(* ================================================================== *)
(* Text truncation with plans and boundaries                          *)
(* ================================================================== *)

(* An uncharged boundary in the original logical output.
   Token-boundary formatters update item index and UTF-8 text
   offset to the rendered position, including when content at
   that position was omitted. *)
type output_boundary = {
  mutable boundary_item_index : int;
  mutable boundary_text_offset : int;
}

let output_boundary item_index text_offset =
  { boundary_item_index = item_index; boundary_text_offset = text_offset }

(* rendered_offset: boundary 0 stays 0 (before the header);
   inside the kept prefix it shifts by the header; inside or
   after the removed span it lands after prefix + marker plus
   the surviving suffix offset. *)
let rendered_offset (edit : S.text_truncation) boundary header_bytes =
  if boundary = 0 then 0
  else if boundary <= edit.removed_start then header_bytes + boundary
  else
    header_bytes + edit.removed_start + String.length edit.marker
    + max 0 (boundary - edit.removed_end)

(* truncate_text_with_plan: Bytes policies middle-truncate by
   chars with no plan; Tokens policies apply the token plan
   when one exists, else keep the content whole. Only
   token-budget callers supply boundaries needing remapping. *)
let truncate_text_with_plan content policy =
  match policy with
  | Bytes bytes -> (S.truncate_middle_chars content bytes, None)
  | Tokens tokens -> begin
      match S.plan_token_truncation content tokens with
      | Some edit -> (S.text_truncation_apply edit content, Some edit)
      | None -> (content, None)
    end

let truncate_text content policy = fst (truncate_text_with_plan content policy)

(* lines().count(): newline-separated, a trailing newline
   does not add a line, empty string has none. *)
let count_lines content =
  if content = "" then 0
  else begin
    let newlines = ref 0 in
    String.iter (fun c -> if c = '\n' then incr newlines) content;
    if content.[String.length content - 1] = '\n' then !newlines
    else !newlines + 1
  end

(* format_truncated_text: warning header with original token
   count and total lines, then the snippet; boundaries remap
   through the plan edit past the header. *)
let format_truncated_text content policy boundaries =
  let original_token_count = S.approx_token_count content in
  let total_lines = count_lines content in
  let header =
    Printf.sprintf
      "Warning: truncated output (original token count: %d)\n\
       Total output lines: %d\n\n"
      original_token_count total_lines
  in
  let snippet, edit = truncate_text_with_plan content policy in
  (match edit with
   | Some edit ->
       List.iter
         (fun boundary ->
           boundary.boundary_text_offset <-
             rendered_offset edit boundary.boundary_text_offset
               (String.length header))
         boundaries
   | None -> ());
  header ^ snippet

let formatted_truncate_text content policy =
  if String.length content <= truncation_policy_byte_budget policy then
    content
  else format_truncated_text content policy []

(* approx_tokens_from_byte_count_i64: non-positive is 0;
   otherwise the full i64 byte count converts through the
   u64 approx count (ceil bytes / ratio) before the i64
   cast, so counts above the OCaml int range keep their
   magnitude instead of being capped before dividing. *)
let approx_tokens_from_byte_count_i64 bytes =
  if bytes <= 0L then 0L
  else begin
    let ratio = Int64.of_int S.approx_bytes_per_token in
    let quotient = Int64.div bytes ratio in
    if Int64.rem bytes ratio = 0L then quotient
    else Int64.add quotient 1L
  end

(* ================================================================== *)
(* Function-call output items                                         *)
(* ================================================================== *)

(* FunctionCallOutputContentItem variants; image/audio payloads
   ride as their flattened wire JSON (detail / references are
   not budgeted, only preserved). *)
type function_call_output_content_item =
  | Input_text of string
  | Input_image of J.t
  | Input_audio of J.t
  | Encrypted_content of string

type function_call_output_body =
  | Body_text of string
  | Body_content_items of function_call_output_content_item list

type function_call_output_payload = {
  mutable payload_body : function_call_output_body;
  payload_success : bool option;
}

(* normalize_boundaries: item indices clamp to the end of the
   input, text offsets round down to an in-bounds UTF-8
   boundary, offsets on non-text items zero; positions
   preceding an earlier boundary move to that position,
   preserving caller order. *)
let normalize_boundaries items boundaries =
  let items_arr = Array.of_list items in
  let previous = ref (0, 0) in
  List.iter
    (fun boundary ->
      let item_index = min boundary.boundary_item_index (Array.length items_arr) in
      let text_offset =
        if item_index < Array.length items_arr then begin
          match items_arr.(item_index) with
          | Input_text text ->
              S.floor_char_boundary text
                (min boundary.boundary_text_offset (String.length text))
          | Input_image _ | Input_audio _ | Encrypted_content _ -> 0
        end
        else 0
      in
      let prev_index, prev_offset = !previous in
      let chosen =
        if
          item_index > prev_index
          || (item_index = prev_index && text_offset > prev_offset)
        then (item_index, text_offset)
        else (prev_index, prev_offset)
      in
      previous := chosen;
      boundary.boundary_item_index <- fst chosen;
      boundary.boundary_text_offset <- snd chosen)
    boundaries

(* truncate_measured_output_iter: the shared budgeting core.
   Items arrive with an audio token charge (0 for non-audio)
   and preparation metadata; emit pairs each retained item
   with its charge and metadata (truncated text and omission
   notices emit charge 0 with default metadata).
   Budget rules in input order: empty text dropped uncharged;
   text at zero remaining budget omitted; text within budget
   kept and charged (bytes: raw length, tokens: approx
   count); oversized text snippet-truncated against the
   remaining budget (empty snippet counts as omitted) and the
   budget zeroes; images and encrypted content always kept
   uncharged; audio kept iff its charge fits (bytes policies
   convert the token charge through approx bytes). Omission
   notices append after end boundaries are placed. *)
let truncate_measured_output_iter items policy boundaries emit
    default_metadata =
  let remaining_budget =
    ref
      (match policy with
       | Bytes _ -> truncation_policy_byte_budget policy
       | Tokens _ -> truncation_policy_token_budget policy)
  in
  let omitted_text_items = ref 0 in
  let omitted_audio_items = ref 0 in
  let out = ref [] in
  let out_len = ref 0 in
  let push value =
    out := value :: !out;
    incr out_len
  in
  let next_boundary = ref 0 in
  let boundaries_arr = Array.of_list boundaries in
  List.iteri
    (fun index (item, audio_tokens, data) ->
      let item_out = !out_len in
      let item_policy =
        match policy with
        | Bytes _ -> Bytes !remaining_budget
        | Tokens _ -> Tokens !remaining_budget
      in
      let text_edit = ref None in
      let keep =
        match item with
        | Input_text "" -> false
        | Input_text _ when !remaining_budget = 0 ->
            incr omitted_text_items;
            false
        | Input_text text ->
            let cost =
              match policy with
              | Bytes _ -> String.length text
              | Tokens _ -> S.approx_token_count text
            in
            if cost <= !remaining_budget then begin
              remaining_budget := max 0 (!remaining_budget - cost);
              true
            end
            else begin
              let snippet, edit = truncate_text_with_plan text item_policy in
              text_edit := edit;
              if snippet = "" then incr omitted_text_items
              else push (emit (Input_text snippet) 0 default_metadata);
              remaining_budget := 0;
              false
            end
        | Input_image _ | Encrypted_content _ -> true
        | Input_audio _ ->
            let cost =
              match policy with
              | Bytes _ -> S.approx_bytes_for_tokens audio_tokens
              | Tokens _ -> audio_tokens
            in
            if cost <= !remaining_budget then begin
              remaining_budget := max 0 (!remaining_budget - cost);
              true
            end
            else begin
              incr omitted_audio_items;
              false
            end
      in
      while
        !next_boundary < Array.length boundaries_arr
        && boundaries_arr.(!next_boundary).boundary_item_index = index
      do
        let boundary = boundaries_arr.(!next_boundary) in
        boundary.boundary_item_index <- item_out;
        (match !text_edit with
         | Some edit ->
             boundary.boundary_text_offset <-
               rendered_offset edit boundary.boundary_text_offset 0
         | None -> if not keep then boundary.boundary_text_offset <- 0);
        incr next_boundary
      done;
      if keep then push (emit item audio_tokens data))
    items;
  (* End boundaries precede generated omission counts. *)
  for i = !next_boundary to Array.length boundaries_arr - 1 do
    boundaries_arr.(i).boundary_item_index <- !out_len;
    boundaries_arr.(i).boundary_text_offset <- 0
  done;
  if !omitted_text_items > 0 then
    push
      (emit
         (Input_text
            (Printf.sprintf "[omitted %d text items ...]" !omitted_text_items))
         0 default_metadata);
  if !omitted_audio_items > 0 then
    push
      (emit
         (Input_text
            (Printf.sprintf "[omitted %d audio items ...]"
               !omitted_audio_items))
         0 default_metadata);
  List.rev !out

(* truncate_output_iter: audio charge estimated per item. *)
let truncate_output_items items policy estimate_audio_token_count boundaries =
  let measured =
    List.map
      (fun item ->
        let charge =
          match item with
          | Input_audio audio -> estimate_audio_token_count audio
          | Input_text _ | Input_image _ | Encrypted_content _ -> 0
        in
        (item, charge, ()))
      items
  in
  truncate_measured_output_iter measured policy boundaries
    (fun item _charge () -> item)
    ()

let truncate_function_output_items_with_policy items policy
    estimate_audio_token_count =
  truncate_output_items items policy estimate_audio_token_count []

(* Budget in input order even if a caller previously dropped
   every media item. *)
let mixed_output_at_token_boundaries items max_tokens
    estimate_audio_token_count boundaries =
  normalize_boundaries items boundaries;
  truncate_output_items items (Tokens max_tokens) estimate_audio_token_count
    boundaries

(* Apply the mixed-output policy to owned, premeasured parts.
   Audio keeps its original token charge through truncation
   and storage; the charge for other parts is zero. *)
let truncate_measured_tool_output items policy =
  let measured = List.map (fun (item, charge) -> (item, charge, ())) items in
  truncate_measured_output_iter measured policy []
    (fun item charge () -> (item, charge))
    ()

(* Keep each retained part paired with its preparation data. *)
let truncate_measured_tool_output_with_metadata items policy
    default_metadata =
  truncate_measured_output_iter items policy []
    (fun item charge data -> (item, charge, data))
    default_metadata

(* formatted_output: text-only output formats as a whole
   observation (items joined with single newlines, warning
   header) when the combined length exceeds the byte budget;
   any non-text item routes to the mixed budgeting core.
   Boundaries on merged text shift by the join offset; a
   boundary after the last item belongs at the merged end. *)
let formatted_output items policy estimate_audio_token_count boundaries =
  let combined_len = ref 0 in
  let all_text = ref true in
  List.iter
    (fun item ->
      match item with
      | Input_text text ->
          combined_len :=
            !combined_len
            + (if !combined_len <> 0 then 1 else 0)
            + String.length text
      | Input_image _ | Input_audio _ | Encrypted_content _ ->
          all_text := false)
    items;
  if not !all_text then
    truncate_output_items items policy estimate_audio_token_count boundaries
  else if !combined_len <= truncation_policy_byte_budget policy then items
  else begin
    let combined = Buffer.create !combined_len in
    let boundaries_arr = Array.of_list boundaries in
    let next_boundary = ref 0 in
    List.iteri
      (fun index item ->
        match item with
        | Input_text text ->
            if Buffer.length combined > 0 then Buffer.add_char combined '\n';
            while
              !next_boundary < Array.length boundaries_arr
              && boundaries_arr.(!next_boundary).boundary_item_index = index
            do
              let boundary = boundaries_arr.(!next_boundary) in
              boundary.boundary_item_index <- 0;
              boundary.boundary_text_offset <-
                boundary.boundary_text_offset + Buffer.length combined;
              incr next_boundary
            done;
            Buffer.add_string combined text
        | Input_image _ | Input_audio _ | Encrypted_content _ -> ())
      items;
    for i = !next_boundary to Array.length boundaries_arr - 1 do
      boundaries_arr.(i).boundary_item_index <- 0;
      boundaries_arr.(i).boundary_text_offset <- Buffer.length combined
    done;
    [
      Input_text
        (format_truncated_text (Buffer.contents combined) policy boundaries);
    ]
  end

(* Format text-only output as a whole observation, including
   the truncation warning. Charge mixed text and audio
   against the budget in order while preserving images. *)
let formatted_truncate_function_output_items_with_policy items policy
    estimate_audio_token_count =
  formatted_output items policy estimate_audio_token_count []

let formatted_output_at_token_boundaries items max_tokens
    estimate_audio_token_count boundaries =
  normalize_boundaries items boundaries;
  formatted_output items (Tokens max_tokens) estimate_audio_token_count
    boundaries

(* Applies the existing byte/token budget without changing
   success metadata or media ordering. *)
let truncate_function_output_payload output policy
    estimate_audio_token_count =
  match output.payload_body with
  | Body_text text -> output.payload_body <- Body_text (truncate_text text policy)
  | Body_content_items items ->
      output.payload_body <-
        Body_content_items
          (truncate_function_output_items_with_policy items policy
             estimate_audio_token_count)

(* ================================================================== *)
(* MCP tool result truncation                                         *)
(* ================================================================== *)

(* CallToolResult wire shape: content blocks, optional
   structuredContent / isError / _meta (skip_serializing_if
   none, in declaration order). *)
type call_tool_result = {
  result_content : J.t list;
  result_structured_content : J.t option;
  result_is_error : bool option;
  result_meta : J.t option;
}

let call_tool_result_to_json result =
  let fields = [ ("content", J.Arr result.result_content) ] in
  let fields =
    match result.result_structured_content with
    | Some value -> fields @ [ ("structuredContent", value) ]
    | None -> fields
  in
  let fields =
    match result.result_is_error with
    | Some value -> fields @ [ ("isError", J.Bool value) ]
    | None -> fields
  in
  let fields =
    match result.result_meta with
    | Some value -> fields @ [ ("_meta", value) ]
    | None -> fields
  in
  J.Obj fields

(* serde_json::to_string over Value content respells numbers
   (1e2 -> 100.0, 1.50 -> 1.5, -0 -> 0); normalize before
   printing so lengths and preview text match the Value
   serializer, as serialized_json_bytes already does. *)
let call_tool_result_serialized result =
  J.to_string (S.normalize_value_numbers (call_tool_result_to_json result))

(* floor (a * b / divisor) for positive a, b, divisor in
   OCaml int range, computed bit by bit over b with an
   Int64 remainder so the product never wraps: upstream
   scales the preview budget with saturating_mul, and a
   wrapping product here would shrink the budget to a
   wrong (possibly negative) value at large budgets. *)
let mul_div_floor a b divisor =
  let a64 = Int64.of_int a in
  let divisor64 = Int64.of_int divisor in
  let quotient = ref 0L in
  let remainder = ref 0L in
  for bit = 61 downto 0 do
    (* Double the accumulated value quotient * divisor +
       remainder; remainder < divisor <= max_int, so the
       doubled remainder fits Int64. *)
    let doubled = Int64.mul !remainder 2L in
    quotient :=
      Int64.add (Int64.mul !quotient 2L) (Int64.div doubled divisor64);
    remainder := Int64.rem doubled divisor64;
    if b land (1 lsl bit) <> 0 then begin
      quotient := Int64.add !quotient (Int64.div a64 divisor64);
      remainder := Int64.add !remainder (Int64.rem a64 divisor64);
      if !remainder >= divisor64 then begin
        quotient := Int64.add !quotient 1L;
        remainder := Int64.sub !remainder divisor64
      end
    end
  done;
  if !quotient > Int64.of_int max_int then max_int
  else Int64.to_int !quotient

(* without_auth_challenge: drop the mcp/www_authenticate key
   from an object _meta; borrowed (unchanged) otherwise. The
   boolean reports whether an owned redacted copy was made. *)
let mcp_auth_challenge_key = "mcp/www_authenticate"

let without_auth_challenge result =
  match result.result_meta with
  | Some (J.Obj fields)
    when List.exists (fun (key, _) -> key = mcp_auth_challenge_key) fields ->
      ( {
          result with
          result_meta =
            Some
              (J.Obj
                 (List.filter
                    (fun (key, _) -> key <> mcp_auth_challenge_key)
                    fields));
        },
        true )
  | _ -> (result, false)

(* plain_output_text: display text from an unannotated MCP
   text block (exactly type+text fields); JSON/fenced-looking
   text is not plain and history must keep it inline. The
   trim skips Unicode whitespace and U+FEFF. *)
let plain_output_text block =
  match block with
  | J.Obj fields when List.length fields = 2 -> begin
      match (J.get_string "type" block, J.get_string "text" block) with
      | Some "text", Some text ->
          let trimmed =
            let n = String.length text in
            let rec go i =
              if i >= n then ""
              else if
                Codex_assistant_stream_parsing.starts_with_at text i
                  "\xef\xbb\xbf"
              then go (i + 3)
              else begin
                match
                  Codex_encoding_utilities.utf8_decode_at text i
                with
                | Some cp, used
                  when Codex_assistant_stream_parsing.is_unicode_whitespace cp
                  ->
                    go (i + used)
                | _ -> String.sub text i (n - i)
              end
            in
            go 0
          in
          if
            Codex_assistant_stream_parsing.starts_with_at trimmed 0 "{"
            || Codex_assistant_stream_parsing.starts_with_at trimmed 0 "["
            || Codex_assistant_stream_parsing.starts_with_at trimmed 0 "```"
            || Codex_assistant_stream_parsing.starts_with_at trimmed 0 "~~~"
          then None
          else Some text
      | _ -> None
    end
  | _ -> None

(* truncate_mcp_tool_result: an oversized serialized result
   becomes a bounded text preview, preserving error status,
   small resource links and (here: no) metadata. Returns the
   result plus whether it was replaced (Cow::Owned). *)
let truncate_mcp_tool_result result max_bytes =
  let serialized = call_tool_result_serialized result in
  if String.length serialized <= max_bytes then (result, false)
  else begin
    (* Once metadata becomes preview text, history writers can
       no longer identify the authentication challenge by its
       key, so the challenge is stripped before previewing. *)
    let redacted, was_redacted = without_auth_challenge result in
    let serialized =
      if was_redacted then call_tool_result_serialized redacted
      else serialized
    in
    (* Keep plain output recognizable after truncation. Rich
       results retain their serialized preview so history can
       distinguish them from plain output. *)
    let plain_blocks =
      if
        result.result_is_error <> Some true
        && result.result_structured_content = None
        && result.result_meta = None
      then begin
        let rec collect acc = function
          | [] -> Some (List.rev acc)
          | block :: rest -> begin
              match plain_output_text block with
              | Some text -> collect (text :: acc) rest
              | None -> None
            end
        in
        collect [] result.result_content
      end
      else None
    in
    let serialized =
      match plain_blocks with
      | Some blocks when List.exists (fun text -> text <> "") blocks ->
          "Truncated tool output:"
          ^ String.concat "" (List.map (fun text -> "\n" ^ text) blocks)
      | _ -> serialized
    in
    (* Live events and replay both need typed links to recover
       the originating account. Reserve at least half the
       budget for the preview and metadata: links are admitted
       while their serialized bytes stay under the remaining
       half, charged bytes + 1 each. *)
    let link_budget = ref (max_bytes / 2) in
    let links = ref [] in
    List.iter
      (fun block ->
        let is_link =
          J.get_string "type" block = Some "resource_link"
          && (match J.get "uri" block with Some (J.Str _) -> true | _ -> false)
        in
        if is_link then begin
          let bytes = S.serialized_json_bytes block in
          if bytes < !link_budget then begin
            link_budget := !link_budget - (bytes + 1);
            links := block :: !links
          end
        end)
      result.result_content;
    let links = List.rev !links in
    (* Preview loop: JSON string escaping can exceed the raw
       byte budget, so scale the next budget by the observed
       size of the complete replacement, always shrinking. *)
    let preview_budget = ref max_bytes in
    let rec loop () =
      let preview =
        if !preview_budget = 0 then ""
        else truncate_text serialized (Bytes !preview_budget)
      in
      let truncated =
        {
          result_content =
            J.Obj [ ("type", J.Str "text"); ("text", J.Str preview) ]
            :: links;
          result_structured_content = None;
          result_is_error = result.result_is_error;
          result_meta = None;
        }
      in
      let truncated_len =
        String.length (call_tool_result_serialized truncated)
      in
      if truncated_len <= max_bytes || !preview_budget = 0 then
        (truncated, true)
      else begin
        preview_budget :=
          min
            (mul_div_floor !preview_budget max_bytes truncated_len)
            (!preview_budget - 1);
        loop ()
      end
    in
    loop ()
  end

(* ================================================================== *)
(* Precision checks (registered, not executed this round)             *)
(* ================================================================== *)

let output_truncation_budget_checks =
  [
    ( "allowance ceil",
      with_serialization_allowance (Bytes 100) = Bytes 120
      && with_serialization_allowance (Tokens 3) = Tokens 4 );
    ( "error budget charges prefix only",
      let budget = error_context_budget_default () in
      let first = error_context_budget_take budget (String.make 300 'a') in
      String.length first = 256 && budget.remaining_bytes = 256 );
    ( "formatted header",
      Codex_assistant_stream_parsing.starts_with_at
        (formatted_truncate_text (String.make 100 'x') (Bytes 10))
        0 "Warning: truncated output (original token count: 25)\n" );
    ( "within budget unchanged",
      formatted_truncate_text "short" (Bytes 100) = "short" );
    ( "omitted notices",
      truncate_function_output_items_with_policy
        [ Input_text "aaaa"; Input_text "bbbb" ]
        (Bytes 4) (fun _ -> 0)
      = [ Input_text "aaaa"; Input_text "[omitted 1 text items ...]" ] );
    ( "empty text dropped uncharged",
      truncate_function_output_items_with_policy
        [ Input_text ""; Input_text "ab" ]
        (Bytes 2) (fun _ -> 0)
      = [ Input_text "ab" ] );
    ( "image preserved uncharged",
      truncate_function_output_items_with_policy
        [ Input_image (J.Obj []); Input_text "abcd" ]
        (Bytes 0) (fun _ -> 0)
      = [
          Input_image (J.Obj []);
          Input_text "[omitted 1 text items ...]";
        ] );
    ( "plain text gate",
      plain_output_text
        (J.Obj [ ("type", J.Str "text"); ("text", J.Str " {json}") ])
      = None
      && plain_output_text
           (J.Obj [ ("type", J.Str "text"); ("text", J.Str "hello") ])
         = Some "hello" );
    ( "i64 token count floor",
      approx_tokens_from_byte_count_i64 (-5L) = 0L
      && approx_tokens_from_byte_count_i64 9L = 3L );
  ]

let output_truncation_budget_checks_pass =
  List.for_all snd output_truncation_budget_checks
